# OFS en Android (aarch64)

OFS genera apps Android nativas **100% en OFS**: el APK lleva una `lib<nombre>.so` compilada de tu código y de la stdlib, sin Java, sin Gradle y sin archivos `.c`. Solo se llaman bibliotecas del sistema (libc/bionic, libandroid, liblog) mediante `extern vein`/`rift vein`, igual que la libc en el escritorio.

Probado en un Moto G8 Power (arm64-v8a, Android 11) el 2026-11-06.

---

## Requisitos

| Elemento | Versión usada | Para qué |
|---|---|---|
| Android SDK | `platforms/android-*` con `android.jar` | `aapt2 link` |
| build-tools | 37.0.0 (`aapt2`, `zipalign`, `apksigner`) | empaquetar y firmar |
| NDK | 29.0.14206865 | `clang --target=aarch64-linux-android26` |
| `keytool` (JDK) | cualquiera | clave de debug |
| `adb` | cualquiera | `--install` |

Define `ANDROID_SDK` (o `ANDROID_HOME`/`ANDROID_SDK_ROOT`) con la carpeta que contiene `ndk/`, `build-tools/` y `platforms/` (por defecto `~/Android/Sdk`). Si el `ofscc` instalado no entiende `OFSCC_TARGET`, la CLI compila uno desde el código fuente (`OFS_SOURCE=<repo>/ofs`) en `~/.cache/ofs/android/`.

`ofscc` necesita entender `OFSCC_TARGET` (versiones a partir de esta). Si el `ofscc` instalado es anterior, la CLI compila uno desde el código fuente del repositorio (`OFS_SOURCE=<repo>/ofs`) y lo guarda en `~/.cache/ofs/android/`.

---

## Generar el APK

```bash
# a partir de un .oal (manifiesto generado por oalc)
ofs build --target android app.oal -o app-debug.apk

# a partir de un .ofs que define android_event (manifiesto: --manifest, o
# AndroidManifest.xml junto al fuente, o uno generado con org.ofs.<nombre>)
ofs build --target android juego.ofs --manifest AndroidManifest.xml

# instalar y abrir
ofs build --target android app.oal --install --serial 0064380838
```

Lo que hace la CLI (`src/packaging/linux/ofs`, función `android_build`):

1. `.oal` → `oalc` → `AndroidManifest.xml` + `<nombre>_oal.ofs` (ver [OAL_REFERENCE.md](OAL_REFERENCE.md));
2. `OFSCC_TARGET=android ofscc` → LLVM IR con `target triple = "aarch64-unknown-linux-android26"` de la app y del runtime `magma` (el runtime queda en caché);
3. `clang` del NDK → `lib<nombre>.so` con `-shared -Wl,-init,__ofs_init_globals -u ANativeActivity_onCreate -Wl,-z,max-page-size=16384 -landroid -llog -lm`;
4. `aapt2 link` + `zip` de `lib/arm64-v8a/` + `zipalign -P 16` + `apksigner` (clave `~/.android/debug.keystore` o una generada en la caché).

El nombre de la `.so` viene de `android.app.lib_name` en el manifiesto. La CLI conserva el APK y elimina los archivos intermedios. Para guardar el manifiesto, las bibliotecas y los recursos para otro empaquetador, defina `OFS_ANDROID_BUILD`.

## Edición en vivo en el dispositivo (Fault Refract L3)

Con el celular por USB (depuración USB activa), la app corre en el dispositivo y cada edición guardada en el PC entra en ella **sin reinstalar ni reiniciar el proceso**: las veins editadas se cambian en su próxima llamada y los globales conservan sus valores.

```bash
ofs refract --remote app.oal                   # build --refract, instala, abre, conecta y observa
ofs refract --remote app.oal --serial 0064380838
ofs build --target android app.oal --refract --install   # solo el APK con celdas y agente
```

Ejemplo: `ofs/examples/refract_android/` (un contador por segundo; edite `painel.texto()` en `painel.ofs` y guarde). Salida en el PC:

```text
refract: conectado a org.ofs.refract.demo (pid 16109, geracao 0, porta 7341 -> localabstract:ofs-refract.org.ofs.refract.demo)
refract: alteradas: painel.texto
refract: geracao 1 aplicada no app em 1 ms: painel__texto (6272 bytes, pid 16109)
```

**Cómo funciona.**

1. **Build `--refract`.** Las veins del usuario (el archivo principal y los `attach` locales; la stdlib queda fuera) reciben una **celda de despacho** exportada (`@__ofs_cell.<vein>`, un puntero) y cada llamada directa a ellas lee la celda. El `.so` lleva el manifiesto (`@__ofs_refract_manifest`: hash del árbol tipado y firma de cada vein, tipos de los globales, layout de los `monolith`, `extern`, variantes) y el agente `geophone` (stdlib `geophone.ofs`, anexado por el `ofscc`). La lib recibe `-soname lib<nombre>.so` para que el parche enlace contra ella. **Sin `--refract` nada de esto existe**: el IR es idéntico al de antes.
2. **Agente (`geophone`).** Arranca como constructor de la lib, en el hilo principal, y escucha en el socket Unix abstracto `ofs-refract.<paquete>`. El socket entra en el looper del hilo principal (`ALooper_addFd`), así que el parche se aplica **entre dos eventos** y el runtime (que no es thread-safe) no ve otro hilo. Log: `adb logcat -s ofs-refract`.
3. **PC (`ofs refract --remote`).** Compila con `--refract`, instala y abre, `adb forward tcp:7341 localabstract:ofs-refract.<paquete>`, conecta, pide el manifiesto y observa el `.oal` y los `.ofs` del usuario. Al guardar: `oalc` (si es `.oal`), `ofscc` en modo parche (`OFSCC_REFRACT=patch`: diff vein a vein contra el manifiesto de la app y las reglas de abajo), `clang` del NDK (`--target=aarch64-linux-android26 -shared -fPIC -Wl,-Bsymbolic -Wl,--no-undefined`, enlazado contra la `lib<nombre>.so` de la app), envía el `.so` y muestra la respuesta de la app.
4. **En la app.** El `.so` va a `code_cache/ofs-refract/`, se abre con `dlopen` y `__ofs_refract_install` escribe en las celdas la dirección de las veins nuevas. Los globales del parche son los de la app (`external`, misma dirección): el estado continúa. Después el agente llama a `oal.refresh()` (apps OAL) o pide un cuadro.

**Qué entra y qué se rechaza.** Vein cambiada con la misma firma: cambiada. Vein nueva: va en el parche (sin celda en la app); ella y quien la llama se reenvían en cada parche siguiente. Vein eliminada: queda en la app, sin uso. `monolith` nuevo, `extern` nueva y variantes añadidas al final: aceptados. **Rechazo** (la app sigue con la versión anterior; el mensaje dice el motivo y pide reinstalar): firma nueva de una vein con celda, global nuevo o con tipo nuevo, layout cambiado de un `monolith` existente (la app nativa no migra instancias), `extern` con firma nueva, variantes eliminadas o reordenadas. Error de compilación: no se envía nada. Un parche que usa un símbolo que la app no tiene (un `attach` nuevo de la stdlib) falla al enlazar en el PC, con el nombre del símbolo. Cambios en la cabecera del `.oal` (`app`/`version`/`permission`) piden reinstalar.

**Límites.** Una vein en ejecución termina en la versión antigua (sin OSR en nativo). Un valor de vein guardado (callback entregado a C, `fault_addr`) apunta a la versión del build: el PC avisa. El `.so` de cada parche queda cargado hasta que termina el proceso. Solo aarch64/API 26+.

**Seguridad.** El agente solo existe en builds `--refract` (nunca en el build normal ni en el de release). El socket es abstracto y local: desde fuera del dispositivo solo lo alcanza `adb`, y el agente solo acepta conexiones con el uid de `adb` (shell, 2000), root o la propia app (`SO_PEERCRED`); las demás se rechazan y se registran. Cualquiera con acceso a `adb` puede inyectar código en la app: es la misma frontera de confianza de `adb`/`run-as`; no distribuya un APK `--refract`.

**Protocolo v1** (líneas de texto terminadas en `\n`): al conectar la app manda `OFS-REFRACT 1 <paquete> <pid> <generación>`; `MANIFEST` → las líneas del manifiesto y `END`; `PATCH <generación> <n>` seguido de `n` bytes del `.so` → `OK <generación> <ms> <veins>` o `ERR <generación> <motivo>`; `PING` → `PONG`; `BYE` cierra. Manifiesto: un registro por línea, campos separados por tab (`V <símbolo> <hash> <firma> <1|0 celda>`, `G <global> <tipo>`, `M <monolith> <campos>`, `X <extern> <forma>`, `S - <variantes>`); la app junta los registros de cada parche (clave = los dos primeros campos), así el PC siempre compara con lo que está corriendo.

Variables: `OFS_REFRACT_PORT` (puerto en el PC, 7341), `OFS_REFRACT_PERIOD` (ms entre verificaciones, 300), `OFS_REFRACT_ONCE=1` (sale tras el primer parche aplicado o rechazado). Prueba en el dispositivo: `ofs/tests/refract/android.sh` (se omite sin dispositivo).

## Windows

El mismo comando funciona en Windows (`src/packaging/windows/ofs.ps1`, `Invoke-AndroidBuild`; mismos pasos que en Linux). Requisitos además de OFS:

| Elemento | Dónde / cómo instalar |
|---|---|
| LLVM (`clang` en el PATH) | `winget install LLVM.LLVM` (compila `oalc` en el host) |
| Android SDK | por defecto `%LOCALAPPDATA%\Android\Sdk` (Android Studio) o `ANDROID_SDK`/`ANDROID_HOME`/`ANDROID_SDK_ROOT` |
| NDK | `ndk\<versión>\toolchains\llvm\prebuilt\windows-x86_64\bin\clang.exe` (`sdkmanager "ndk;29.0.14206865"`; o `ANDROID_NDK`) |
| build-tools | `build-tools\<versión>\aapt2.exe`, `zipalign.exe`, `apksigner.bat` (`sdkmanager "build-tools;37.0.0"`) |
| `platforms` | `platforms\android-*\android.jar` (`sdkmanager "platforms;android-34"`) |
| JDK 17+ | `keytool`, `jar` y `apksigner`; se busca en `JAVA_HOME`, `Program Files\Android\Android Studio\jbr`, Adoptium/Microsoft/Zulu o PATH |

```powershell
ofs build --target android app.oal -o app-debug.apk
ofs build --target android app.oal --install --serial <dispositivo>
```

Diferencias con Linux: la caché (`ofscc` con `OFSCC_TARGET` si el instalado es antiguo, `oalc.exe`, `magma-aarch64.o`) está en `%LOCALAPPDATA%\ofs\android\`; la clave de debug es `%USERPROFILE%\.android\debug.keystore` (o una generada en la caché con `keytool`); `lib/` se guarda sin compresión con el `jar` del JDK (sin `zip`). El instalador incluye `tools\`, `stdlib\runtime\` y las fuentes de `ofscc\`; `OFS_SOURCE=<repo>\ofs` usa un checkout. Los errores indican qué falta y el comando `sdkmanager`. Estado: verificado por revisión contra el flujo de Linux y por un job de CI informativo (`android-windows` en `build.yml`).

---

## Modelo de ejecución (stdlib `android.ofs`)

- **Entrada:** `android.ofs` exporta `vein ANativeActivity_onCreate(...)`, que `NativeActivity` encuentra por `dlsym`. Llena `activity->callbacks` con la dirección de veins OFS usando `fault_addr` (ver [LANGUAGE_REFERENCE.md](LANGUAGE_REFERENCE.md)).
- **Un solo hilo:** todo corre en el hilo principal de Android, sin pthread. El runtime magma no es thread-safe, así que es intencional.
  - ciclo de vida: callbacks `onStart/Resume/Pause/Stop/Destroy`, `onWindowFocusChanged`, `onNativeWindow*`, `onInputQueue*`, `onContentRectChanged`, `onConfigurationChanged`, `onLowMemory`;
  - entrada: `AInputQueue_attachLooper` en el looper del hilo principal, con callback OFS;
  - cuadros: `AChoreographer_postFrameCallback` (API 24+), reprogramado solo cuando hay pedido (`android.request_frame()` o `android.continuous = true`).
  - El trabajo largo debe dividirse en trozos, uno por `EV_FRAME`.
- **Contrato:** el programa define `vein android_event(ev: stone) -> void` y lee el estado en `android.*`:

```ofs
attach {F:android.ofs}

vein android_event(ev: ingot) -> dull {
    if (ev == android.EV_FRAME) {
        if (android.lock()) {
            android.fill_rect(0, 0, android.buf_w, android.buf_h, 1052704);
            android.unlock_post();
        }
    }
    if (ev == android.EV_TOUCH_DOWN) { android.request_frame(); }
    if (ev == android.EV_BACK) { android.finish(); }
}
```

| Eventos | Estado |
|---|---|
| `EV_CREATE`, `EV_START`, `EV_RESUME`, `EV_PAUSE`, `EV_STOP`, `EV_DESTROY` | `activity`, `sdk_version`, `resumed` |
| `EV_WINDOW_CREATED`, `EV_WINDOW_DESTROYED`, `EV_RESIZE`, `EV_ROTATE`, `EV_FRAME` | `window`, `win_w`, `win_h`, `orientation`, `content_*`, `frame_ns` |
| `EV_TOUCH_DOWN/UP/MOVE/CANCEL`, `EV_POINTER_DOWN/UP` (otros dedos) | `touch_id`, `touch_x`, `touch_y`, `touch_count`; todos los dedos en `ptr_count`, `ptr_id[]`, `ptr_x[]`, `ptr_y[]` |
| `EV_BACK` (tecla atrás soltada), `EV_KEY` | `key_code`, `key_action` |
| `EV_FOCUS`, `EV_CONFIG`, `EV_LOW_MEMORY` | `has_focus` |

Funciones: `lock()`/`unlock_post()` (buffer RGBA_8888 del `ANativeWindow`: `buf_w`, `buf_h`, `buf_stride`, `buf_bits`), `fill_rect`, `blit(pixels, w, h)` (copia un buffer del `Canvas`, u32 RGBA, una copia de memoria por línea; `blit_stone` para un buffer antiguo de 1 `stone` por píxel), `request_frame()`, `finish()`, `set_orientation(ORIENT_REQ_*)` (JNI `setRequestedOrientation`), `call_activity_void_int(nombre, valor)`, `internal_data_path()`, `external_data_path()`, `log(texto)`, `log_tag(tag, texto)`, `s32(v)`, `peek`/`poke`.

**Multitáctil:** cada evento vale para el dedo `touch_id` (`AMotionEvent_getPointerId`). El primer dedo genera `EV_TOUCH_DOWN`, los siguientes `EV_POINTER_DOWN`; al soltar, `EV_POINTER_UP` (aún hay dedos) o `EV_TOUCH_UP` (el último). `EV_TOUCH_MOVE` llega una vez por dedo.

**JNI (hilo principal, por la tabla del `JNIEnv` con `fault_call`):** `jni_env()`, `jni_activity()`, `jni_fn(i)`, `jni_find_class(nombre)`, `jni_string(s)`, `jni_to_text(jstring)`, `jni_delete(ref)`, `jni_check()` (limpia la excepción), `jni_args(a, b, c, d)` (jvalue), `jni_static_bool(clase, método)`, `package_name()`, `start_intent(acción, uri)`.

- `android.is_external_storage_manager()`: `Environment.isExternalStorageManager()` (Android 11+; antes devuelve true).
- `android.open_all_files_settings()`: abre `Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION` con `package:<paquete>` (con alternativas). En el `.oal`: `permission android.permission.MANAGE_EXTERNAL_STORAGE`.
- `android.keep_screen_on(bool)`: `FLAG_KEEP_SCREEN_ON`.
- `android.set_immersive(bool)`: pantalla completa inmersiva (oculta barras de estado y navegación; `setSystemUiVisibility` con `IMMERSIVE_STICKY` vía JNI); se reaplica sola cuando la ventana recupera el foco.
- `android.set_cutout_short_edges(bool)`: Android 9+: dibujar también en la franja del recorte de la cámara (`layoutInDisplayCutoutMode = SHORT_EDGES`), sin la franja negra en horizontal.
- `android.jni_call_object(obj, nombre, firma)` / `jni_call_void1(obj, nombre, firma, arg)`: llamadas genéricas sin argumento / con 1 argumento.
- `android.asset_read("archivo")`: lee `assets/` del APK (`AAssetManager`); tamaño en `android.asset_len`.
- `android.redraw_needed`: la ventana fue creada/redimensionada/redibujada: el programa debe copiar el cuadro de nuevo (el backend de OAL solo copia cuando algo cambió).

**Audio (`audio_android.ofs` + `wav.ofs`):** `audio.open()` abre un stream AAudio 44,1 kHz estéreo i16 con callback; `audio.play(canal, wav.load(...) o wav.decode(ptr, n), loop)`, `stop`, `stop_all`, `set_volume(canal, %)`, `set_master(%)`, `playing(canal)`, `pause`/`resume`/`close`, `pump()` una vez por cuadro. El mixer corre en el hilo de audio y solo toca memoria cruda (nada de Array/strings); el PCM reemplazado se libera con un retraso seguro. `wav.ofs` decodifica PCM de 8/16 bits y **Microsoft ADPCM** (salida idéntica a la de ffmpeg). La CLI enlaza `-laaudio`.

El botón atrás se entrega como `EV_BACK` y **no** cierra la app solo: llama a `android.finish()` (la OAL lo hace por defecto).

---

### Entrada de texto con el teclado del sistema (`android_input.ofs`)

`ainput.open(título, texto, multilínea)` abre un `android.app.Dialog` con un `EditText` creado por JNI (sin Java propio): teclado predeterminado (Gboard), cursor, pegar y autocompletar. Sin listeners: los botones son `ToggleButton` (alternan al tocar; `ainput.poll()` lee `isChecked()`), y volver/tocar fuera cierra el Dialog (`isShowing()`). `poll()` devuelve 0 abierto, 1 OK, 2 cancelado; `ainput.text()` lee el texto. OAL lo expone como `oal.edit_open`.

## Dibujo por GPU (fase G3)

En Android el camino predeterminado es la GPU. `oal_android` abre una superficie EGL sobre el `ANativeWindow` (`gpu.open_native`), sube el canvas de la OAL a una textura (`gpu.canvas_texture`), lo dibuja como un rectángulo de toda la ventana (`gpu.sprite_rect`) y llama `eglSwapBuffers` una vez por cuadro modificado. La ampliación de `oal.render_scale` la hace la GPU, no el compositor.

- **Selección del camino:** GPU cuando EGL/GLES abre en el dispositivo; si no (o si la GPU falla al dibujar durante el uso), el camino anterior: `ANativeWindow_lock` y copia por filas (`android.blit`).
- **Forzar el camino cpu:** `adb shell setprop debug.ofs.gpu cpu` y reabrir la app (sin root, sin perder datos), o la variable de entorno `OFS_GPU=cpu`, o en tiempo de ejecución `oal_android.set_gpu(false)`. `oal_android.set_gpu(true)` vuelve a la GPU; ambas devuelven si el camino GPU quedó activo. `oal_android.backend()` indica el camino en uso (`"gpu"` o `"cpu"`).
- **Medición:** `adb shell setprop debug.ofs.perf 1` (una segunda línea, `perf fases`, da picos y medias por etapa: `render`, `up`, `dr`, `fim`, `lat` y `moves`; una tercera, `perf toque ate_quadro_us`, es el tiempo desde el DOWN hasta el primer cuadro presentado) hace que `oal` escriba una línea por segundo con la etiqueta `oal`: `perf gpu quadros=... int_avg_us=... int_p99_us=... int_max_us=... >16.7ms=... >33ms=... desenho_avg_us=...`. El intervalo se mide solo entre cuadros seguidos (hasta 100 ms), para que las pausas ociosas no entren en el p99.
- **Ritmo de cuadros:** el bucle es el `AChoreographer` (un cuadro por vsync), sin `sleep`. El bucle sigue continuo mientras la OAL anima o hay un dedo en la pantalla; fuera de eso no hay cuadros ociosos. Solo se dibuja cuando el canvas cambió. El siguiente `postFrameCallback` se marca **antes** del trabajo del cuadro (y otra vez al final, sin duplicar), porque marcarlo solo al final hacía que los cuadros perdieran el vsync siguiente y cayeran a ~30 Hz. El scroll ahora va a ~60 Hz (intervalo medio 16,66 ms).
- **Caché del contenido (`oal.content_cache`, activa por defecto en Android):** los nodos de la capa 0 se dibujan una vez en un búfer de la altura del layout; el desplazamiento solo copia las filas visibles (memcpy) y la zona fuera del contenido recibe el fondo. Un toque que solo aprieta/suelta un nodo redibuja solo su rectángulo (con clip). Cualquier otro cambio (`redraw`, `refresh`, una nueva construcción, el campo de texto) rehace el búfer. Los canvas de app (`oal.canvas`) y el contenido mayor de unos 6 M píxeles usan el camino directo. `adb shell setprop debug.ofs.cc 0` lo desactiva (para comparar); se mide con `debug.ofs.perf=1`, que también registra `perf render_lento` (tiempo por tipo de nodo) en cuadros de más de 8 ms.
- **Ciclo de vida:** la superficie se crea en `EV_WINDOW_CREATED` y se libera antes de `EV_WINDOW_DESTROYED` (pausa, salir de la app). La rotación o un cambio de tamaño recrea la superficie al tamaño nuevo. El contexto EGL y la textura del canvas siguen vivos; la textura se actualiza en su lugar.
- **Entrada:** la cola de toques se drena al inicio de cada cuadro. En `MOVE`, las muestras históricas (`AMotionEvent_getHistoricalX/Y/EventTime`) se entregan antes de la actual.
- **Memoria:** el camino GPU no reserva memoria por cuadro (textura, buffers y `Gpu` se reutilizan).
- **Escala:** con `oal.render_scale` por debajo de 100 la textura usa filtro lineal (imagen suavizada); en 100 usa nearest, que es exacto al tamaño nativo.

### Fluidez: cómo medir y resultados (G3)

- **Desplazamiento de prueba (`debug.ofs.autoscroll`):** `1` genera un gesto de 250 ms cada 1 s (mismo ritmo que `input swipe`); `2` genera gestos seguidos. Los gestos salen de la propia app por el mismo camino de toque (DOWN/MOVE/UP), sin proceso externo. Se lee al crear la ventana; con `2` el bucle de cuadros queda siempre activo. Use `setprop debug.ofs.autoscroll 0` para volver a lo normal. Sirve para separar el costo del controlador de toque (`input swipe` abre un `app_process` por gesto) del costo de la app.
- **Métrica:** la meta "99% de los cuadros por debajo de 16,7 ms" no se alcanza midiendo los intervalos de vsync: en el panel de 60 Hz, cerca de la mitad de los intervalos supera 16,7 ms por la oscilación del vsync, incluso sin atasco. Mida el trabajo del cuadro (`perf fases`, campo `tot`), los vsync perdidos (intervalo mayor a ~25 ms) y los cuadros por encima de 33 ms.

Medido en un moto g(8) power (Adreno 610, Android 11), con Moon 0.4.1 en la pestaña Configuración, `debug.ofs.perf=1` y 5 minutos:

| Escenario | Cuadros | Cuadros > 33 ms | Toque hasta el cuadro (p50 / p95) |
|---|---|---|---|
| `input swipe` (línea base anterior) | 4780 | 15 | 30,1 / 37,5 ms |
| `input swipe`, mismo build del autoscroll | 4776 | 0 | 27,9 / 36,0 ms |
| autoscroll `1` (un gesto por segundo) | 18032 (con cuadros ociosos) | 0 | 16,8 / 19,5 ms |
| autoscroll `2` (continuo) | 18194 | 2 | 11,7 / 13,5 ms |

- El toque baja a la mitad sin `input swipe`: la diferencia es el camino de inyección, no la app.
- Los picos por encima de 33 ms con `input swipe` no se repitieron en el segundo run, así que la causa no quedó confirmada. En el atrace de 30 s del autoscroll `2`, el hilo principal nunca esperó más de 4 ms listo para ejecutar, y el mayor tiempo fuera de la CPU fue de 9,9 ms (dormido, esperando el vsync). Los dos cuadros de 33 ms quedaron fuera de esa ventana.
- El trabajo del cuadro (`tot`) tuvo un p99 de unos 13 ms por segundo en el autoscroll `2`.
- **Medición final (29/11, 5 min, sin carga, Moon):** p99 de la ventana de 256 cuadros de 10,1 ms (mediana; 10,3 en el peor caso), 0 cuadros por encima de 16,7 ms, 0 por encima de 33 ms y 0 vsync perdidos. Con cuatro procesos de CPU de fondo en el dispositivo (`yes`), el p99 sube a ~16,4 ms y el 0,4% de los cuadros pasa de 16,7 ms: la cola viene del planificador (el hilo pierde su núcleo frente a otros procesos), no del trabajo del cuadro. Quitar la subida de textura, solo como diagnóstico, no redujo la cola, y `debug.ofs.gpu=cpu` la empeoró (~19,7 ms).

## 3D en el móvil (fase G5)

`gpu3d` corre sobre la superficie EGL del `ANativeWindow` (`gpu.open_native`), igual que la ruta 2D. Medido en un moto g(8) (Adreno, Android 11) con un APK de prueba propio (`com.ofs.teste.g5`, armado con `ofs build --target android --manifest`): una esfera de 51 200 triángulos (`gpu3d.mesh_sphere(160, 160)`) con textura de ajedrez, girando.

- 59 a 60 FPS, una línea por segundo en el log (etiqueta `g5`, 60 cuadros por línea).
- Tiempo medio de cuadro de ~10,8 ms (CPU, incluye `eglSwapBuffers`); el cuadro más lento de cada segundo quedó entre ~12 y 14 ms.

Fuente: `ofs/examples/gpu/gltf_viewer.ofs` para el modelo glTF; el bucle de la escena es el de `ofs/examples/gpu/cena.ofs`, pasado a `android_event`.

**Backend Vulkan (`OFS_GPU=vulkan`).** El 3D también corre sobre Vulkan (`gpu3d_vulkan.ofs`), con pasada de profundidad D32, buffers de vértice e índice en memoria del host, pipeline con prueba de profundidad, 128 bytes de constantes de empuje (matriz, normal, color y luz) y la textura base por conjunto de descriptores. En un moto g(8) (Adreno), la esfera de 51 200 triángulos va a 59–60 FPS. La presentación usa MAILBOX cuando el dispositivo lo ofrece (si no, FIFO), así que `acquire` no espera el vsync: el tiempo de cuadro medido baja de ~10,9 ms (FIFO) a ~1,6 ms. Es tiempo de reloj de la CPU, no costo de GPU; GLES se queda en ~10,6 ms porque espera la cola de buffers del compositor, así que los dos números no miden lo mismo.

## Límites actuales

- Solo `arm64-v8a` (aarch64) y API 26+. Sin x86/armv7.
- Render por software (`ANativeWindow_lock`), sin OpenGL/Vulkan.
- Audio: solo WAV (PCM/MS-ADPCM); sin Ogg/MP3; sin remuestreo de calidad (paso entero 16.16).
- Sin `onSaveInstanceState` (la app guarda su propio estado en `on pause`).
- Los offsets de structs C (`ANativeActivity`, `ANativeWindow_Buffer`, `ARect`, `struct stat`/`statfs`, tabla del `JNIEnv`) están fijos para aarch64.
- Los enteros C de 32 bits llegan como `stone` con la parte alta indefinida: usa `android.s32()`.
- `fault_call` solo pasa enteros y punteros (sin `float`/`double`).
- El `ofs/dist/magma.o` y el `ofscc` instalados aún son anteriores al objetivo Android: hasta el próximo release, la CLI compila el `ofscc` desde el código fuente.

## JNI genérico, WebView, HTTP (stdlib)

- **JNI genérico** (`android.ofs`): `jni_call(obj, nombre, firma, a..f)` (el tipo de retorno sale de la firma: `V`, `Z`, `I`, `J`, objeto), `jni_new(clase, firma, a..d)`, `jni_scall(clase, nombre, firma, a..d)` (estático), `jni_static_int_field`, `jni_global`/`jni_delete_global`, `jni_new_byte_array`/`jni_get_bytes`/`jni_set_bytes`, `jni_new_object_array`/`jni_set_object_elem`; `android.jni_failed` indica si hubo excepción Java. Solo en el hilo principal.
- **`android_webview.ofs`**: `webview.open(base_url, html)` abre un `WebView` (JS, DOM storage, acceso a archivos, medios sin gesto) en un `android.app.Dialog` a pantalla completa inmersiva; `poll()` (Atrás cierra el Dialog), `eval(js)`, `title()`, `pause(on)`, `close()`. **Por qué un Dialog:** `NativeActivity` toma la superficie de la ventana principal (`takeSurface`), así que una `View` añadida a su ventana no se dibuja; el Dialog tiene ventana propia y recibe el toque directamente (sin pasar por `AInputQueue`). Sin subclase Java: el shim entra como `<script>` en el HTML (`loadDataWithBaseURL("file:///carpeta/", html)`) y el retorno del JS al OFS va por `document.title` (Chromium corta el título en 4096 caracteres y colapsa espacios/controles: envía en trozos y con `encodeURIComponent`). `EV_FRAME` sigue llegando con la ventana principal tapada. `ofs_str_char_at` es O(n): en textos grandes lee bytes por puntero.
- **`android_http.ofs`**: `ahttp.open(url)`/`read(buf)`/`close()` y `get_text(url)` sobre `HttpURLConnection` (HTTPS con verificación de certificado y redirecciones; el OpenSSL de `tls.ofs` no se puede enlazar en un APK). Bloquea hasta ~4 s por llamada en el hilo principal (usa pasos cortos por cuadro; `StrictMode` se relaja). Necesita `permission INTERNET` en el `.oal`. Acepta `file:///...` y rutas absolutas.

## Modo motor: alojar otro código/View en la NativeActivity (stdlib `android.ofs`)

Para ejecutar un motor de juego (SDL, Godot) **dentro** de la app, sin instalar APK y sin Java en el APK (`hasCode=false`):

- `release_window()`: llama a `getWindow().takeSurface(null)` y `takeInputQueue(null)`. **Llámela en `EV_CREATE`** (la ventana se adjunta solo después de `onResume`). Desde ahí la `NativeActivity` ya no reserva la superficie ni la cola de entrada: `set_content_view(view)` (o el `setContentView` de un adaptador Java) dibuja normalmente y recibe toque/teclado por Java. OFS deja de recibir `EV_WINDOW_*` y toques; el ciclo de vida sigue llegando. Probado en Android 11 (Moto G8 Power). En el `NativeActivity.java` de AOSP, `onCreate` hace `takeSurface(this)`/`takeInputQueue(this)` antes de `ANativeActivity_onCreate`; `ViewRootImpl` lee esos callbacks al adjuntar la ventana, así que el `null` vale.
- `dex_load_class(dex, carpeta_libs, "paquete.Clase")`: `DexClassLoader` (padre: el class loader de la activity) + `loadClass`; devuelve referencia **global** de la clase o 0 (motivo en `jni_error`). `dex` acepta varios archivos separados por `:`. El `.dex` debe estar en el almacenamiento interno de la app y, en Android 14+, ser de solo lectura (`set_read_only(ruta)`). `carpeta_libs` es la ruta de búsqueda de `System.loadLibrary` de ese loader.
- `jni_scall_cls(clase, nombre, firma, a..d)`: método estático sobre una `jclass` ya obtenida (p. ej. de `dex_load_class`).
- `jni_take_error()`: si hay una excepción Java pendiente, guarda su `toString()` en `jni_error`, imprime la pila en logcat (`System.err`) y la limpia.
- `intent_extra(clave)`: `getIntent().getStringExtra(clave)` ("" si no hay).
- `self_intent(claves, valores)` / `restart_process(claves, valores)`: `Intent` para esta misma activity con extras `String` y `FLAG_ACTIVITY_NEW_TASK|CLEAR_TASK`; `restart_process` hace `startActivity` y termina el proceso (`Process.killProcess(myPid)`): el sistema abre la activity en un proceso nuevo (~60 ms en un Moto G8). M.O.O.N lo usa para entrar y salir del "modo motor" (un motor por proceso).

## Xenolith y NDK (29/11)

Los módulos `android.ofs`, `audio_android.ofs` y `android_http.ofs` leen las cabeceras del NDK con `attach {xenolith:...}` usando el sysroot del propio NDK (`OFSCC_TARGET=android`), sin `extern` escrito a mano para las funciones de `native_activity.h`, `input.h`, `native_window.h`, `asset_manager.h`, `aaudio/AAudio.h` y `stdio.h`. Los wrappers `_nombre` mantienen las firmas antiguas, así que quien usa el módulo no cambia. Quedan a mano, con motivo: `ALooper_*` y `AChoreographer_*` (tipo opaco y callback), `AConfiguration_new` (retorno opaco), `AAudioStreamBuilder_setDataCallback` (callback), `__android_log_write` y `__system_property_get` (nombres con `__`). Sin el NDK o clang, el `attach` usa `xenolith_reserva/`.

`process` en Android no usa `posix_spawn` (solo existe en bionic desde la API 28, y minSdk 26 no puede referenciarlo): `process_android.ofs` hace `fork` + `execvp` con un pipe de error. La prueba en el aparato (moto g8, Android 11) ejecutó `ls`, `sh -c "...; exit 3"`, un comando inexistente (-1) y `cat` con entrada por pipe, con el binario nativo aarch64 del NDK; `llvm-nm` confirma que no hay símbolo `posix_spawn`.

## Xenolith en Android y Termux sin libc (30/11)

**Módulos Android migrados a `attach {xenolith:...}`** (cabeceras del sysroot del NDK; los wrappers `_nombre` conservan la firma anterior):
- `android.ofs`: `memcpy` y `strdup` desde `string.h` (el wrapper `_android_strdup` sigue igual para quien llama).
- `oal_android.ofs`: `strdup` (`_prop_strdup`) desde `string.h`.
- `audio_android.ofs`: `memset` desde `string.h`.
- `android_http.ofs`: `memcpy` desde `string.h`.
- `geophone.ofs` (solo con `--refract`): `socket`, `listen`, `getsockopt`, `read`, `write`, `close`, `getpid`, `getuid`, `usleep`, `clock_gettime`, `strdup`, `strndup`, `dlopen`, `dlsym`, `dlerror`, `ALooper_forThread`, `ALooper_addFd` y `ALooper_removeFd`.

**Siguen a mano, y por qué:**
- `open` (`geophone`): es variádica (`mode`); el xenolith generaría solo los parámetros fijos.
- `mkdir` (`geophone`): `zip.ofs` lo declara como `(obsidian, stone)`; el xenolith daría `(obsidian, u32)`, y en el mismo programa las dos firmas no pueden coexistir (regress `extern_xen_todos_modulos`).
- `bind` (`geophone`): `ofs fmt` trata `bind` como palabra clave y rompe una llamada `bind(...)` en sentencia (`net.ofs` tiene el mismo problema con el formateador, un defecto de `ofs/tools/ofsfmt.ofs` a corregir).
- `accept4` y `dladdr` (`geophone`): la lectura del host (glibc sin `_GNU_SOURCE`) no las ve, y el check del host pasaba solo con ellas a mano. El NDK las tiene.
- `oal_runtime.ofs`: `clock_gettime` y `memcpy`. El módulo también lo usan `oal_macos` y `oal_x11`; sin cabeceras de macOS aquí, cambiarlo rompería la compilación para macOS.
- `process_android.ofs` (fuera de este lote): `read`, `write` y `close` siguen a mano.
- `ofs_*`, `android_event` y `oal_*` son el runtime y el contrato de OFS, no libc.

**Reserva sin NDK** (`ofs/stdlib/xenolith_reserva/`): se añadieron firmas copiadas del clang del NDK: `memset`, `strdup`, `strndup` (`string.h.ofs`), `getuid` (`unistd.h.ofs`), `accept4` y `getsockopt` (`sys_socket.h.ofs`), `dladdr` y `dlerror` (`dlfcn.h.ofs`).

**Comprobado:** check estricto de los 8 módulos Android en el host, en el destino android con NDK y sin NDK (reserva), todo con rc 0; `ofs fmt --check` limpio en los módulos modificados; regress 449 ok. El APK del Moon se montó desde una copia e se instaló con `adb install -r` (versión 0.4.1, código 401, datos conservados): abre en la biblioteca, desplaza y toca la tarjeta (pantalla de detalle) sin errores en logcat. El IR de la app es igual al anterior salvo desplazamientos de línea y numeración, y dos wrappers pasaron a ser funciones con el mismo comportamiento (`_android_strdup`, `_prop_strdup`).

### Termux sin libc (`OFS_LIBC=auto`)

- `ofs build` en Termux ahora intenta la vía sin libc. Si el programa usa `getaddrinfo`, `freeaddrinfo`, `getnameinfo`, `gethostbyname*`, `gethostbyaddr`, `localtime*`, `mktime`, `timegm`, `strftime` o `tzset`, sigue con la libc de bionic (`OFS_VIA` dice `com libc: usa ...`).
- Motivo: en Android no existen `/etc/resolv.conf`, `/etc/localtime` ni zoneinfo. Medido en el moto g(8) (por adb): `localtime_r(1800000000)` dio hora 8, es decir UTC (el teléfono está en America/Fortaleza, UTC-3), y `getaddrinfo("example.com")` dio `-3` (sin servidor DNS). `localhost` resolvió por `/etc/hosts`.
- El runtime también se busca en `$PREFIX/lib/ofs/`.
- Los binarios de línea de comando sin libc (hello, argv, alloc, arquivo, plume) corrieron en el teléfono con la salida igual a su `.expected`.
- `ofs build --target android` solo genera APK (NativeActivity), no ejecutable de línea de comando; en la app las bibliotecas del sistema siguen cargándose por `dlopen`, sin cambios.
- **Solo tú puedes probarlo:** ejecutar `ofs build` dentro de la app Termux (Termux no está instalado en el teléfono y no instalé una app nueva), revisar `ofs build --relatorio` y ejecutar el binario allí. La prueba en el teléfono ejecuta el binario desde la shell de adb, que no tiene el contexto SELinux de la app Termux.
