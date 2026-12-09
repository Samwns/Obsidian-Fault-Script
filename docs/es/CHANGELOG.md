# Registro de cambios

Todos los cambios notables de este proyecto se registran aquí.

> **Esquema de versiones.** Las versiones oficiales son las etiquetas `vMAJOR.MINOR.PATCH` de GitHub (`v1.0.0` ... `v1.0.191`, luego `v2.0.0`). La base viene del archivo `VERSION` en la raíz: si la última etiqueta tiene `MAJOR.MINOR` menor que el del archivo, el flujo `release.yml` crea exactamente la etiqueta del archivo (`v2.0.0`); si no, suma 1 al parche, como antes. Ese es el número que muestra `ofs version` en un paquete instalado. El `OFS_VERSION="2.0.0"` del wrapper `src/packaging/linux/ofs` es solo el valor de checkout local (el release cambia `__OFS_VERSION__`). Las etiquetas `1.1.0`, `1.1.1` y `1.2.0` que aparecen más abajo son hitos históricos de abril de 2026 que **nunca fueron etiquetas**; las entradas se mantuvieron por tema, no por versión. La sección `[2.0.0]` cubre todo lo que llegó después de `v1.0.151`.

## [Unreleased]
- **ES** — OFS Libs pasa a ser el registro predeterminado de Quarry; el registro anterior sigue disponible con `--registry ofs-core`.
- **ES** — Quarry integra el catálogo comunitario firmado OFS Libs mediante `--registry ofs-libs`, con verificación de firma y SHA-256. El catálogo añade un tema oscuro opcional y conserva el tema claro como predeterminado. Se corrigió el paso por la puente de cristalización de monoliths con campos `Array` anidados.
- **ES** — OAL integrada al lenguaje: `attach {F:app.oal}` en un programa OFS compila la interfaz junto, dentro del `ofscc` (el compilador de la OAL pasó a ser la biblioteca `tools/oalc_lib.ofs`, usada también por la CLI `oalc`, con la misma salida). `ofs run main.ofs` compila y abre la ventana cuando el programa tiene interfaz; sin `core main` el `ofscc` crea uno que abre la ventana; con `core main` corre y la ventana se abre al final, salvo que haya llamado a `oal.abrir()` (`oal.aberta()` dice si ya se abrió). Las formas antiguas (`ofs run app.oal`, `ofs build app.oal`, `oalc`) siguen iguales. El `ofs run` nativo pasa los argumentos al programa.
- **ES** — Paquetes de Linux (Debian/Ubuntu, Fedora, Arch): traían el `magma.o`, pero no el runtime sin libc. El `ofs build` instalado volvía siempre a la libc, y `--nolibc` se detenía con "runtime no encontrado". El release ahora genera `magma_nolibc.o` y `magma_nolibc_aarch64.o` (`src/packaging/linux/regen_magma_nolibc.sh`) y los instala en `/usr/lib/ofs` en los tres paquetes; el CI instala el `.deb` y exige `Independencia: 100% OFS (sem libc)` en el `ofs build --relatorio` del hello. Corregido también: con clang 14 (Ubuntu 22.04) `ofs` compilaba el objeto con `llc`, que allí no existe, y también volvía a la libc; ahora usa `clang -O0`.
- **ES** — OAL, app empaquetada: el icono y las fuentes del bloque `desktop` también se buscan junto al ejecutable (`icon "../assets/x.png"` encuentra `<carpeta del exe>/assets/x.png`), así la app instalada encuentra sus archivos desde cualquier carpeta actual. Nuevo `ofswin.exe_dir()` (Linux, Windows, macOS). Windows: `process` crea los hijos con `CREATE_NO_WINDOW` (una app GUI abría una ventana negra por proceso hijo); `zip` ya no usa `localtime_r`, que msvcrt no tiene (el enlace del destino Windows fallaba en programas que escriben zip): la fecha viene de `chrono`.
- **ES** — OAL, escritorio: `frame ... scroll` (área con desplazamiento propio que se estira hasta el final de la pantalla, como el `ScrollArea` de egui: rueda, arrastre y barra fina); `editor` con estilo de clase (`fill`, `border`, `curve`, `ink`, `size`, `pad`); `editor` dentro de `each` con un editor por fila (`oal.each_eid`; la fila llega en `oal.edit_row`); `oal.focus_next_editor()`. La rueda sobre un editor sin nada que desplazar pasa al frame `scroll` de fuera.
- **ES** — Windows: `ofs build --target android` (y todo build en el propio Windows) fallaba al enlazar `oalc` con `opendir`/`readdir`/`closedir` sin símbolo. Sin `OFSCC_TARGET`, `ofscc` no tomaba las variantes `_windows` de la stdlib, y `fs` (que `magma` incluye) caía en el `fs_sys` POSIX. `ofs.ps1` ahora define el objetivo del host (`x86_64-pc-windows-msvc`, o `aarch64` en ARM64) cuando el usuario no lo define.
- **ES** — OAL, escritorio: `progress bar permil= text=` (barra animada como la de egui: el relleno pulsa, con 0 toda la barra pulsa despacio y el texto va en la punta del relleno); `desktop { icon "x.png" }` ahora funciona (antes se leía y se ignoraba): icono de la ventana en X11 (`_NET_WM_ICON`, ahora con alfa), en Wayland (`xdg-toplevel-icon-v1`, generado por `wlscan`) y en Windows (`CreateIcon` + `WM_SETICON`); `desktop { app_id "..." }` define el app_id de Wayland (el compositor encuentra el `.desktop`). Nuevos `oal.icon_canvas(ruta, n)` y `ofswin.set_app_id(id)`. `wlscan` vuelve a generar `wl_xdg_shell.ofs` igual al del repositorio (con el `_wlxdg_dl` de F3).
- **ES** — OAL, escritorio: `desktop { font, font_bold, font_mono }` (fuente propia de la app), `table ... console` (log mono con color por línea, sin encabezado, sigue el final), `row gap` negativo, `screen ... modal height=N` (altura máxima con desplazamiento) y `OAL_PERF=1`. La sombra de `frame` (`shadow N`) y la de la modal pasan a ser difusas, como la de egui, en lugar de anillos superpuestos. Con la ventana maximizada o sin alfa, el marco de la ventana sin borde queda recto. Corregido: un `row` dentro de otro `row` recibía parte del espacio sobrante y empujaba (o cubría) a sus vecinos.
- **ES** — OAL, ventana sin borde: las esquinas redondeadas y la sombra del marco mostraban un borde negro porque la ventana no tenía canal alfa. En Wayland la ventana ahora usa un búfer ARGB (alfa premultiplicado) cuando la app pide fondo transparente (`oal.window_transparent(true)`); el canvas conserva el alfa al mezclar colores. En X11, Windows y macOS el fondo se pinta con el color del tema hasta que esos backends tengan alfa.
- **ES** — stdlib `fs`: operaciones de carpetas y rutas en POSIX y Windows (`list`/`walk`, creación/eliminación recursiva, cambio de nombre y copia binaria, carpetas temporales, búsqueda en PATH y permisos de ejecución). En el runtime sin libc, `chmod` usa `fchmodat`.
- **ES** — Windows sin C runtime: la lista de APIs de `KERNEL32` ahora incluye `GetTempPathW` y `SetFileAttributesW`, necesarias para `fs` y `zip`; toda la suite Wine sin libc pasa.
- **ES** — Paquete de Arch (`.pkg.tar.zst`): `pacman -U` lo rechazaba con "faltan metadatos del paquete" porque los miembros del tar empezaban con `./` (`./.PKGINFO`). Ahora el paquete sale como el de `makepkg`: nombres sin `./`, `.MTREE` (gzip, md5 y sha256) y `.PKGINFO` primero, archivos de `root`. Comprobado con el pacman de Arch: `-Qip`, `-U` y `-Qk`.
- **ES** — OAL, escritorio (AnyVisual, controles): `input` (campo de una línea editable en el lugar: cursor, selección, Ctrl+A/C/X/V, deshacer, Enter ejecuta la acción; `password`; `hint=` como marcador; en Android abre el teclado del sistema); `select value=expr from fuente -> acción(item)` (lista desplegable con `fuente_count()`/`fuente_nome(i)`, popup con desplazamiento y teclado; hoja inferior en Android); `row wrap` y anchos naturales de botones y campos dentro de `row` (solo en apps con bloque `desktop`; `width=` sigue valiendo); `enabled=expr` (atenuado y sin reacción) y `hint="texto"` (aviso tras ~600 ms con el mouse quieto; solo escritorio); `icon="archivo.svg"` (icono SVG incrustado en la compilación, en button, tab, item, card y bar logo); `oal.open_url(url)`. Las expresiones con espacio en atributos (`selected=app.pestana == 1`) y las llamadas con coma en la etiqueta (`button app.L("k", "v")`) ya funcionan. Nuevo módulo `svg.ofs` (rasterización de SVG de icono con `raster.ofs`, tintado, con caché).
- **ES** — Windows: `ofs` ya no se rompe sin clang (incluso `ofs run` y `ofs update` paraban con "clang no se reconoce"); el instalador trae LLVM por `winget` cuando falta, como el paquete de Linux trae `clang`, y el primer `ofs build` intenta instalarlo si aún falta. Guías: todos los ejemplos con `;` (el estándar de la 3.0) y con los nombres temáticos (`fog`, `ingot`, `rune`, `molten`, `dull`, `glyph`, `flux`, `bast`, `shatter`, `erode`, `quake`, `assay`; los antiguos siguen valiendo y aparecen entre paréntesis en el texto), y la sección de Windows actualizada.
- **ES** — OAL y ventanas, límites resueltos: el editor parte la línea por palabra; el menú ⋮ de Android muestra los separadores (`popup_sep`) y una línea entre los menús; en macOS `ofswin.scale()` lee el `backingScaleFactor` (Retina a resolución completa, sin desenfoque) y `set_min_size` usa `setContentMinSize:`; en Windows el filtro de `desktop.pick_file` se vuelve la lista de tipos del diálogo (`Código OFS | *.ofs *.oal` + "Todos los archivos"). Comprobado: separadores en el teléfono, filtro en wine; macOS solo por el CI (`INFO scale=` en la prueba de humo).
- **ES** — OAL: el aviso (`oal.toast`) usa el reloj real (en Android podía nacer vencido y no aparecer); los bucles de escritorio (X11/Wayland, Windows, macOS y el del bloque `desktop`) llaman `oal.frame()` en cada vuelta, así el aviso desaparece en el PC y la pulsación larga cuenta el tiempo. En Android el ⋮ del `menubar` pasa a la esquina de abajo y abre como hoja (arriba tapaba la cabecera). Comprobado en un moto g(8) power.
- **ES** — macOS: un archivo soltado en la ventana se vuelve `ofswin.EV_DROP` (subclase `OFSDropView` de la vista de contenido, creada en tiempo de ejecución, con `draggingEntered:` y `performDragOperation:`; si algún paso falla, la ventana sigue sin drop). La prueba de humo de Cocoa en el CI avisa si la subclase no entró (`cocoa_macos.drop_ready()`).
- **ES** — OAL, editor y tabla: el editor gana deshacer y rehacer (Ctrl+Z, Ctrl+Y, Ctrl+Shift+Z; escribir o borrar seguido es un solo paso) y es rápido con texto grande (caché de líneas por versión del texto y tabla de anchos ASCII: 40 teclas en un texto de 570 KB con salto de línea en ~240 ms, antes pasaba de 2 min); la tabla dibuja las filas cortadas arriba y abajo, recortadas al cuerpo.
- **ES** — Diálogos y portapapeles del módulo `desktop`: `save_file(titulo, nombre)` con nombre sugerido (zenity `--filename`, kdialog, Windows); en Windows los diálogos y el portapapeles pasan a la API Unicode (`GetOpenFileNameW`/`GetSaveFileNameW`, `CF_UNICODETEXT`: rutas y textos con acentos), `pick_dir` ya existe (`SHBrowseForFolderW`) y se corrigió la estructura `OPENFILENAMEW` (título, búfer y flags iban en posiciones equivocadas). Comprobado en wine con los diálogos reales.
- **ES** — Corrección: un entero literal en un parámetro fijo de una función C variádica (`open(ruta, 1)`) se convierte al tipo declarado (i32); antes iba como i64 y clang rechazaba el IR.
- **ES** — OAL, modo escritorio (etapas 4 y 5 de la OAL AnyVisual): `key "Ctrl+S" -> accion` (atajos, nivel superior o pantalla); `menubar`/`menu`/`item`/`separator` (barra de menús en escritorio, botón ⋮ en Android); `table from fuente` + `col` (tabla con selección por clic, Shift, Ctrl y flechas, desplazamiento, solo las filas visibles, doble clic y `select=`); `editor value=expr -> accion(item)` (editor de varias líneas con cursor, selección, portapapeles, `wrap` y `mono`); `on drop`, `oal.open_file`/`save_file`/`pick_folder`, `oal.key_event`, `oal.drop_file`; bloques `compact`/`medium`/`expanded` por ancho. Sin las declaraciones, el dibujo y el comportamiento son los de antes (Moon con las mismas 21 pantallas).
- **ES** — Arrastrar y soltar y portapapeles en las ventanas (30/11): un archivo soltado en la ventana se vuelve `ofswin.EV_DROP` (ruta en `ev_text`, posición en `ev_x`/`ev_y`, un evento por archivo) en X11 (protocolo XDND v5), Wayland (`wl_data_device`) y Windows (`WM_DROPFILES`). `ofswin.clipboard()` lee y `ofswin.set_clipboard(texto)` escribe el portapapeles por la propia ventana (Wayland `wl_data_device`/`wl_data_source`, X11 `CLIPBOARD`/`UTF8_STRING`, Windows `CF_UNICODETEXT`, macOS `NSPasteboard`).
- **ES** — Ventanas y OAL en el escritorio (30/11): `ofswin.dpi()` (X11 lee `Xft.dpi`, Windows `GetDpiForWindow`; Wayland y macOS 96, con la escala en `scale()`; `OFS_DPI` la fuerza) y `ofswin.set_min_size(w, h)` (X11 `XSetWMNormalHints`, Wayland `xdg_toplevel.set_min_size`/libdecor, Windows `WM_GETMINMAXINFO`; en macOS aún sin efecto). La OAL en el PC dibuja con la densidad de la pantalla (ventana del tamaño físico correcto, escala de Wayland en el canvas y el ratón, reacciona si la escala cambia) y usa una fuente mejor: Inter, Noto Sans, DejaVu y Droid en Linux; Segoe UI, Arial y Tahoma en Windows; Inter o Arial en macOS (`OAL_FONT`/`OAL_FONT_BOLD` la cambian). Con `OAL_FONT` en Droid Sans y `OFS_DPI=96`, el dibujo es idéntico byte a byte al de antes. El `min` del bloque `desktop` pasa a ser el tamaño mínimo de la ventana.
- **ES** — OAL (etapa 3, decisiones del coordinador): (1) en una pantalla del bloque OLL, `-> f` sin la función `f` en la lógica de la app ya no rompe el build: oalc avisa `ação f não definida (tela vinda da OLL); o botão não faz nada` (build, run y ui). (2) La migración `.oll` -> `.oal` renombra solo en `build`/`run`, y solo si ningún `.ofs`/`.oal`/`.sh` de la carpeta o de la carpeta padre menciona el archivo (los instaladores usan `oll.load`); si no, convierte en memoria y avisa `app.oll é usado por X; não renomeado`; `ofs ui` nunca renombra. (3) La ventana de escritorio (`oal_desk_run`) aplica DPI (`OFS_DPI` fuerza), escala de Wayland (canvas y ratón), fuente (`OAL_FONT`/`OAL_FONT_BOLD`, luego la lista de cada sistema); `min` todavía no (falta `ofswin.set_min`).
- **ES** — OAL (etapa 3 de la OAL AnyVisual): bloque `desktop` (tamaño, mínimo, `fixed`/`resizable`, `icon`), `theme` (temas de OLL), piezas `column`/`stack`/`panel`/`badge` y atributos OLL en cualquier pieza, dibujados por el núcleo `oll.ofs`. `build`, `run` y `ofs ui` convierten un `.oll` a `.oal` (renombrado; con verificación de árbol, `OFS_MIGRAR=off` solo en memoria).
- **ES** — OAL: motor de animación declarativo, válido en todos los sistemas (`transition` entre pantallas, `enter` en cascada, `transition`/`pressed scale`/`hover`/`ripple`/`shadow` en los estilos, `scroll inertia` con resorte, `popup ... blur`); sin las declaraciones el dibujo es el de siempre.
- **ES** — Windows (30/11): ventana nativa Win32 (`win32win.ofs`; en el objetivo Windows `attach {ofswin}` toma `ofswin_windows.ofs`): canvas en la ventana, teclado con texto UTF-8, ratón, rueda, redimensionar, cursor y cerrar con confirmación; funciona con el C runtime y con `--nolibc` (solo `KERNEL32`). Las apps OAL abren en Windows (`oal_windows.ofs`). Corregido en el launcher: `--target windows` con el C runtime generaba el IR sin el objetivo Windows, y el `attach` tomaba las variantes de Linux.
- **ES** — CI de la 3.0 (30/11):
  - **Linux (clang 14):** el compilador generado daba segfault en Ubuntu 22.04. El SimplifyCFG de LLVM 14 (punteros opacos) junta el `getelementptr i64` de la ruta rápida de `a[i]` con el `getelementptr i8` de la ruta lenta y pierde la escala de 8 (bug de LLVM, corregido en la 15). La ruta rápida ahora sale en bytes cuando hay ruta lenta al lado; el binario del bench sale idéntico con clang 22. Comprobado en un contenedor Ubuntu 22.04 con clang 14: el compilador se recompila con IR idéntico y el job Linux del CI pasa.
  - **macOS:** nuevo `ofs/dist/magma_macos.ll` (runtime del objetivo Apple, sin la syscall directa en asm de x86-64 de Linux), usado por los jobs de macOS; `src/packaging/macos/regen_magma_macos.sh` lo regenera. Los runners `macos-13`/`macos-14`, retirados por GitHub, cambiados por `macos-15-intel`/`macos-latest`.
  - **clang 14:** los punteros opacos aún eran experimentales y los pases de -O1/-O2 compilan mal (offset de struct `layout(packed)`, entre otros). Con clang 14 y sin `OFS_OPT` explícito, `ofs build` (y las pruebas) usan -O0; desde clang 15 nada cambia.
  - **Windows:** el runtime con el C runtime del sistema usa `plume_win32.ofs` (hilos con `CreateThread`, `SRWLOCK` y `CONDITION_VARIABLE` de kernel32) en vez de pthread, que MSVC no tiene; el enlace ya no pide `pthread.lib`/`-lwinpthread`.

## [3.0.0] - 2026-11-30 — sin libc por defecto, xenolith y OFS por delante de C/C++/Rust/Go/Zig en el bench
- **ES** — `ofs fmt --semi` (30/11): `bind(...)` y `plume(...)` dentro de una expresión (`forge b = bind(s, a, 16)`) se tomaban como inicio de sentencia y el `;` salía en medio (`forge b =; bind(...)`). Ahora son llamadas; prueba `ofs/tests/fmt/semi/bind_chamada`.
- **ES** — Android sobre xenolith (30/11): `android.ofs`, `oal_android`, `audio_android`, `android_http` y `geophone` toman `memcpy`, `memset`, `strdup`, `socket`, `read`, `dlopen`, `ALooper_*` etc. por `attach {xenolith:...}` (los wrappers `_nombre` conservan la firma). Quedaron a mano, con motivo: `open` (variádica), `mkdir` (choca con `zip`), `bind` (`ofs fmt` rompe la llamada), `accept4` y `dladdr` (el host no las ve), y `clock_gettime`/`memcpy` de `oal_runtime` (también lo usa macOS). La reserva sin NDK tiene las firmas nuevas. Detalles en [ANDROID.md](ANDROID.md).
- **ES** — Termux sin libc (30/11): `ofs build` en Termux enlaza sin libc por defecto (`OFS_LIBC=auto`), salvo que el programa use `getaddrinfo`, `localtime`, `mktime` o `strftime` (Android no tiene `/etc/resolv.conf` ni zoneinfo: medido en el moto g(8), `localtime` dio UTC y la resolución externa falló). El runtime también se busca en `$PREFIX/lib/ofs`. Probado en el teléfono por adb (binarios de línea de comando); la prueba en la app Termux queda para el usuario.
- **ES** — conocido: `ofs fmt` rompe la llamada `bind(...)` en sentencia (trata `bind` como palabra clave); afecta a `net.ofs` y `geophone.ofs`. A corregir en `ofs/tools/ofsfmt.ofs`.
- **ES** — cargador ELF en el runtime sin libc (30/11): `dlopen`, `dlsym`, `dlclose` y `dlerror` con `--nolibc` (`ofs/stdlib/runtime/nolibc/dl_elf.ofs`) cargan bibliotecas ELF64 de x86-64 y aarch64 sin libc: segmentos, relocaciones RELA y RELR, DT_NEEDED recursivo (LD_LIBRARY_PATH, RUNPATH con `$ORIGIN` y carpetas por defecto), símbolos por GNU hash y SysV hash, `init`/`fini`, y `__ofs_init_globals` de las bibliotecas generadas por OFS. Las bibliotecas que dependen de la libc (o con TLS e IFUNC) se rechazan con el motivo en `dlerror`. El valor por defecto (`OFS_LIBC=auto`) sigue mandando `dlopen` con ruta a la libc. Prueba: `ofs/tests/nolibc/dl/run.sh` (x86-64 y aarch64 con qemu).
- **ES** — `wlwin`: `memfd_create` llega desde xenolith por `wl_gnu_mman.h` (el `_GNU_SOURCE` está en el archivo, no en `OFS_XENOLITH_CFLAGS`); el IR del módulo no cambia.
- **ES** — `process.ofs` ya no llama `dlopen(null, 1)` (rama que solo corría si `dlsym(null, "environ")` fallaba): antes arrastraba el cargador al enlace de todo programa con `process`.
- **ES** — error de campo inexistente y F3 final, parcial (30/11): `p.campo` con `p` de un monolith que no declara el campo es `[ERRO DE TIPO archivo:línea:columna]` en los dos modos, con el nombre del monolith y sus campos en la pista (antes el llvmgen derivaba `stone` en silencio y `p.z` leía basura: `null` en `ofs run`). Prueba `type_err_field_missing`. Corpus de 1197 archivos (stdlib, ejemplos, pruebas, Moon y Migmatite): ningún uso de campo inexistente. Por eso `th.accent_primary` de los `oll_*` (que caía al índice 0 sin aviso) pasó a ser `th.accent`: el IR de `oll_x11` y `oll_macos` cambia solo en los 8 GEP de ese campo (índice 9 en vez de 0). El llvmgen pone la anotación del typeck como resultado de los cuerpos de array literal, `ofs_array_pop` e índice (`ann_or_derived`), sin cambiar el IR de 366 programas. Censo `OFSCC_TDIFF=2`: de 264 líneas a 4 (1 `ofs_alloc` sin anotación, a propósito; 3 `==` sintéticos de `w2c_strata_box_loop`, aún abiertos). F3 sigue `[ ]` en el roadmap.
- **ES** — `readonly` en los parámetros y residuos de F3 (30/11): el llvmgen pone `readonly` en el parámetro puntero cuando la vein, y todo lo que llama, no escribe memoria que no sea variable local (punto fijo sobre el grafo de llamadas; `OFSCC_READONLY=0` lo desactiva, `OFSCC_NOALIAS=0` lo desactiva junto con `nocapture`). IR de 366 programas: el atributo en 171, y `call void` en 5 (4 procedimientos y `ofs_free`), nada más. Asignar al propio parámetro cuenta como escritura (monolith por referencia). Bench sin ganancia medible ni regresión. Correcciones: `pop` de un campo (`ofs_array_pop(p.itens)`) devolvía la dirección y no el valor; un campo de monolith declarado después del uso quedaba `unknown`; literal de array sin anotación; procedimiento llamado como `call ptr` contra `define void`; `ofs_array_new` y `ofs_free` con tipo. Diagnóstico nuevo `OFSCC_TDIFF=2` (estricto): sin `guarda`; 8 `sem_anotacao` vienen de un campo que no existe en los `oll_*` de la stdlib (error de la stdlib). Pruebas `readonly_params` y `f3_residuos`. Suite: regress 448 ok, paridad 0 difiere, Moon aarch64 y Migmatite x86 ok, nolibc ok. Residuo: `_expr_type` sigue como respaldo donde no hay anotación (F3 final sigue abierto).
- **ES** — F3 final, parcial (30/11): el llvmgen usa la anotación del typeck como tipo de cada expresión cuando es concreta y tiene la misma representación LLVM (`emit_expr`); el resultado entero de `+ - * / % & | ^ << >>` en u64 es `u64` (`bin_int_type`). El typeck tipa `p.campo` con `p: *P` (antes `unknown`) y `echo` con varios argumentos como `void`. Corregido: `echo` con varios argumentos y u64 por encima de 2^63 salía con signo (`-16` en vez de `18446744073709551600`), en los dos modos. IR de 366 programas del corpus igual que antes; prueba `f3_tipo_anotado`. Residuos: `_expr_type` sigue como respaldo donde no hay anotación o la representación difiere (`Array<Array>`, `ofs_array_pop`).
- **ES** — `process.args()` en Android (30/11): el kernel del moto g(8) (4.14) no termina `/proc/self/cmdline` en `\0`, y el último argumento se perdía (`w3_process` daba `false` solo en el aparato). `process` y `process_android` ahora aceptan el trozo final sin terminador. Hallado corriendo el regress sin libc en el aparato: 125 de 129 iguales al `.expected` (los demás: `dlopen` y una prueba de red intermitente).
- **ES** — IR, F3 parcial y `nocapture` (30/11): llvmgen pone `nocapture` en los parámetros puntero (obsidian, Array, monolith, punteros) que el análisis de escape prueba que no escapan ni se devuelven; `OFSCC_NOALIAS=0` lo desactiva. `noalias` y `readonly` quedaron fuera (ver PERFORMANCE). Medido: sin ganancia medible en los 5 benchmarks (dentro del ruido). El tipo de campo (`FIELD`) pasa a venir de la anotación del typeck, con respaldo en el derivado cuando la anotación falta o es `unknown`; el IR del corpus de pruebas quedó idéntico (310 programas). `OFSCC_TDIFF=1` compara, expresión a expresión, el tipo del llvmgen con el del typeck. Pruebas: `nocapture_params` y `f3_field_annot`.
- **ES** — L0 macOS, lector del dyld shared cache: `ofs/stdlib/xenolith_macho.ofs` y `ofs/tools/xenolith_macho.ofs` leen la cache (`XMO_DSC`, `XMO_IMAGEM`): cabecera nueva o Old, mappings, imágenes, sub-cachés `.01` (v1 o v2), y el export trie y los stubs de `libsystem_kernel.dylib` con direcciones virtuales. Prueba `ofs/tests/xenolith_macho` con cache sintética (`gera_dsc.py`, arm64 y x86-64, cuatro combinaciones de formato), exports, stubs y números BSD comprobados. Los offsets de la cabecera salen de la lectura del texto de `dyld_cache_format.h`: solo el CI de macOS (paso opcional en `build-macos`) valida la cache real. Stdlib en xenolith: `net.ofs` y `net_windows.ofs` usan `attach {xenolith:string.h}` en vez de `memcpy`/`memset` escritos a mano (IR idéntico, ordenado); `wlwin.ofs` mantiene `memfd_create` como `extern`.
- **ES** — sin libc, L7 (30/11): `ofs build` en Linux x86-64/aarch64 enlaza **sin libc por defecto** cuando el programa solo usa lo que tiene el runtime sin libc (`OFS_LIBC=auto`; `OFS_LIBC=on`/`--libc` fuerza la libc; Termux, macOS y Windows siguen con la libc/C runtime). Con el `push` por `realloc` también en el runtime sin libc, la vía sin libc gana en las 5 del bench (fib 3,5 × 3,8, loop 219 × 220, strings 11,0 × 11,4, sort 7,0 × 7,4, alloc 4,6 × 5,0 ms). `ofs build --relatorio` muestra la vía.
- **ES** — sin libc, lote 9 de la sección 6 (30/11): el asignador sin libc usa la cabecera que reconoce la ruta inline del llvmgen (alloc 10,2 → 4,6 ms, frente a 5,1 de la libc); `strlen` con AVX2 (elegido por `cpuid`) y `memcpy` con SSE2 dejan `strings` por delante de la libc (11,2 contra 11,7 ms); fib y alloc también van por delante, loop empata. `OFS_LIBC=auto` sigue opcional: `sort` aún queda 1 a 3% por detrás. Requiere el `magma_nolibc.o` nuevo en `ofs/dist`.
- **ES** — rendimiento (30/11): `ofs_array_push` hace crecer el bloque del heap con `ofs_realloc` (la libc usa `mremap` en los bloques grandes) en vez de asignar, copiar y liberar: sort 8,0 → 7,7 ms (C 7,2). El bucle de partición ya igualaba a C; la diferencia estaba en construir el array. La dirección de los elementos puede cambiar cuando el array crece, como antes. xenolith con destino Windows: el `errno` de las cabeceras ahora declara `__errno_location` (msvcrt llama a `_errno`; el runtime sin C runtime ya lo tenía).
- **ES** — sin libc, lote 7 de la sección 6 (30/11): `OFS_LIBC=auto` elige la vía en `ofs build` (sin libc cuando el programa solo usa lo que tiene el runtime sin libc; si no, libc); `--relatorio` muestra la vía ("100% OFS" o "com libc: ..."), `--libc` fuerza libc y `OFS_PROGRESS` la muestra por stderr. Por defecto sigue con libc: el `alloc` de `bench/` es 2× más lento sin libc y `strings` ~5%. `OFS_TEST_LIBC=auto` en `tests/parity/run.sh`. Siguen en libc: `dlopen` con ruta, `dlsym` de función C y los símbolos de `ofs_webserver`.
- **ES** — sin libc, lote 8 de la sección 6 (30/11): Windows sin C runtime gana red por Winsock (`ws2_32`: sockets, `bind`/`listen`/`accept`, `getaddrinfo`, loopback y http), procesos (`CreateProcessW` con pipes, `system()`), archivos y directorios en UTF-16 (`mkdir`, `rmdir`, `unlink`, `rename`, `stat`, `opendir`/`readdir`, `getcwd`), hora local (`localtime_r`, `mktime`, `strftime` sobre `GetTimeZoneInformation`), `random` (`bcrypt`), `dlopen`/`dlsym` (`LoadLibraryA`/`GetProcAddress`) y el enlace sin mingw (`lld-link` o `ld.lld -m i386pep`, con import libs de `nocrt_win/api_sistema.txt`). El `.exe` solo importa DLLs del sistema (`KERNEL32`, `WS2_32`, `BCRYPT`). `ofs build --target windows --nolibc` ahora genera el IR con el destino Windows, así que `attach` toma las variantes `_windows`. Pruebas: `ofs/tests/windows_nocrt` (wine). L6 sigue abierto (ver roadmap).
- **ES** — rendimiento (29/11, perf3): el heap gana un pool por clase (de 16 en 16 bytes hasta 256, lista libre `thread_local`, cabecera de 16 bytes con marca) y el llvmgen emite pop/push inline para tamaño constante ≤ 256 (`emit_alloc_inline`/`emit_free_inline`), sin símbolo nuevo para `--nolibc`; `alloc` 8,3 → 6,1 ms (Zig 7,1, C 7,6). `loop` empata con g++ (227 ms). `sort` sigue ~8 % detrás de C (ver PERFORMANCE). Pruebas: `ofs/tests/regress/pool_alloc.ofs` y `pool_threads.ofs`.
- **ES** — sin libc, lote 6 de la sección 6 (29/11): `ofs build --target windows --nolibc` genera un `.exe` sin C runtime, que solo importa `KERNEL32.dll` (sin msvcrt/ucrt): runtime `magma_windows_nocrt.ofs` (heap por `HeapAlloc`, archivos y salida por `WriteFile`/`ReadFile`/`CreateFileA`, argv en UTF-8 con las reglas de `CommandLineToArgvW`, entrada `mainCRTStartup`, directorio TLS propio), con `printf`/`fmt`/`libm` de Linux sin libc; hilos (`plume`, `conduit`, `clasp`) sobre `CreateThread` y `SRWLOCK`/`CONDITION_VARIABLE` (L3 cerrado en Windows). Lectores del sistema (L0): `ofs/tools/xenolith_pe` (PE/COFF: exports, forwarders, stubs `Nt*` con el número de syscall, búsqueda por PEB de `ntdll`/`kernel32` dentro del proceso) y `ofs/tools/xenolith_macho` (Mach-O de 64 bits, fat, load commands, export trie, stubs de libsystem_kernel); pruebas contra `llvm-readobj`, `llvm-nm`, `llvm-objdump` y los números BSD/Win10 conocidos (`ofs/tests/xenolith_pe`, `xenolith_macho`, `windows_nocrt`). Pendiente: dyld shared cache, resolución de nombres, procesos, `fs` y `chrono` en Windows sin C runtime (L5/L6).
- **ES** — sin libc, L5 (29/11, lote 5): `ofs build --nolibc` gana resolución de nombres propia (`getaddrinfo`: `/etc/hosts`, DNS por UDP con `resolv.conf`, A/AAAA, timeout e intentos, `localhost`), tiempo (`localtime_r`, `gmtime_r`, `mktime`, `timegm`, `strftime` con tzdata TZif y regla POSIX, idéntico a glibc en 17 husos), procesos (`fork`, `waitpid`, `pipe`, `posix_spawn`/`posix_spawnp`, `setenv`/`unsetenv`) y archivos (`stat`, `opendir`/`readdir` por `getdents64`, `mkdir`/`rmdir`/`unlink`/`rename`, `getcwd`). El límite del regress nolibc baja de 8 a 0 (x86-64 y aarch64); `dlopen` sigue sin cargador ELF, con error claro (el entorno de `process` funciona). Pruebas: `ofs/tests/nolibc/` (`net_dns`, `tz_diff`, `process_nolibc`, `fs_nolibc`, http).
- **ES** — rendimiento (29/11): el llvmgen prueba, por función, que las variables locales `stone` quedan en `[0, B]` (literales, `const`, `x % D`, contador `while (x < K)` con el incremento al inicio del cuerpo) y emite `urem`/`udiv` para `%` y `/` con dividendo no negativo y divisor literal o `const` ≥ 1, sin la guarda de cero (`OFSCC_RANGE=0` lo desactiva; `loop` 276 → 221 ms, misma semántica que `srem`); y `a[i]`/`a[i] = v` en `Array<stone>` dejan de probar `elem_size` y de generar el camino lento dentro del bucle (`sort` 8,3 → 8,1 ms). Prueba: `ofs/tests/regress/range_urem.ofs`. `sort` y `alloc` siguen por detrás de C (ver PERFORMANCE).
- **ES** — sin libc, L2/L3 (29/11, lote 4): `ofs build --nolibc` gana hilos en Linux x86-64 y aarch64 (`plume`, `conduit`, `clasp` sobre `clone` + `futex`, TLS por hilo, pilas por `mmap` con página de guarda, join por `CLONE_CHILD_CLEARTID`), `printf`/`snprintf`/`sprintf`/`sscanf`, `qsort`/`bsearch` con comparador C, y `sin`/`cos`/`tan`/`exp`/`log`/`pow` (con las variantes f32, `exp2`, `exp10`, `log2`, `log10`) hasta 1 ulp de glibc (prueba `math_diff`). El asignador del `--nolibc` baja de 8,3 a 6,7 ms (meta ≤ 7,2). `plume_err` pasa a `plume_nolibc` (ahora enlaza y ejecuta).
- **ES** — rendimiento (29/11): las funciones pequeñas con recursión directa reciben 2 copias internas encadenadas en el IR y el LLVM inlina la recursión (`OFSCC_UNROLL=0|1|2|3`, por defecto 2; apagado con refract y `magma.cast`): fib 19,6 → ~4 ms, por delante de g++ (13,6) y C (22,9).
- **ES** — sin libc, L2/L4 (29/11): `ofs build --nolibc` (o `OFS_LIBC=off`) genera un ejecutable estático sin libc en Linux x86-64 y aarch64 (`_start`, memoria, asignador por `mmap`, salida por `write`, `%.15g`/`strtod` exactos en OFS, comparados con glibc en ~1 millón de valores cada uno); hola mundo ~20 KB con `nm -u` vacío; hilos, red por nombre y `dlopen` dan un error claro (L3/L5). `OFS_LTO=1` enlaza con el runtime por LTO (alloc ~8 → ~4 ms).
- **ES** — `ofs.ps1` (Windows) gana `OFS_OPT=0|1|2|3|s` (por defecto 2; `--debug` = 0) y `OFS_ALIGN` (por defecto 6), con la misma semántica que el launcher de Linux. Las pruebas de paridad y regress compilan los binarios nativos con `-O2` y `-align-all-functions=6` por defecto (`OFS_TEST_OPT`, `OFS_TEST_ALIGN`); `-O1` deja de ser su valor por defecto.
- **ES** — `ofs build` alinea las funciones del programa a 64 bytes (`OFS_ALIGN`, 0 lo desactiva): fib ya no varía ~18% con el tamaño del runtime (23,0 → 19,6 ms).
- **ES** — sin libc, vDSO (29/11, L1b): `xen_vdso.ofs` lee el vDSO de Linux (auxv, ELF, símbolos) y el `clock_gettime` de la vía directa usa el vDSO (`__vdso_clock_gettime` / `__kernel_clock_gettime`), con la syscall como reserva (`OFS_VDSO=off` fuerza la reserva); medido: reloj 22,7 → 20,7 ms en x86-64 y 536 → 515 ns/llamada en el moto g(8), gana a la libc; prueba `vdso`.
- sin libc, L0/L1 (29/11): `ofs/tools/xenolith_sys.ofs` genera la reserva de syscalls de Linux (x86-64 y aarch64) desde las cabeceras del sistema; `xen_sys` gana la vía directa (syscall por `quartz`) y la Metamorfosis (`OFS_METAMORFOSE=libc|direta|sombra`, `ofs metamorfose relatorio`); `attach` elige variantes por arquitectura.
- xenolith (29/11, cierre): un parámetro de puntero a función pasa a `stone` (callback); los punteros a tipo opaco, las funciones con `()` y los nombres con `__` entran; la stdlib Android ya no declara a mano `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` y `__system_property_get`; caché del xenolith con archivos auxiliares por proceso (builds simultáneos de la misma cabecera), con prueba de 4 builds a la vez.
- compilador (29/11, pendientes F3): un entero (literal, negativo o expresión) pasado a un parámetro `u8`/`i8`/`i16`/`i32`/`u32` de `extern`/`rift` se convierte al tipo declarado (antes el IR llamaba con `i64` frente a la declaración); prueba `extern_arg_estreito`.
- compilador (29/11, F3 (a)): un entero guardado en `*T` sin `as` pasa a `[AVISO DE PONTEIRO]` (se vuelve error el 2027-03-16; `[ERRO DE PONTEIRO]` con `OFS_STRICT_FAULT=1`); la stdlib se corrigió (13 archivos, 134 puntos, con `as *T` dentro de `fracture` o un helper local de `dlsym`); la comprobación estricta de la stdlib ya no lo reporta.
- compilador (29/11, F3 (b)): los tipos de los literales en llvmgen se leen de la anotación del verificador de tipos (`lit_annot_type`), con la constante antigua solo si falta la anotación; IR idéntico en los 268 archivos del corpus (regress, ejemplos, bench, Moon y Migmatite).
- `ofs run` aarch64 (29/11, item 4): struct mayor que 16 bytes devuelto por memoria (sret) en el FFI del intérprete, por el trampolín `__ofs_ffi_sret` (puntero del resultado en `x8`); comprobado en el dispositivo con `ofs/tests/abi/struct_c.ofs` (igual a `.expected`).
- fossil (29/11, item 5): `ir <línea>` sin ocurrencia por delante queda en el paso de la petición con aviso (ya no llega al final del programa); `estrato` muestra Array y monolith de varias líneas (elementos con 8 espacios, cierre con 4) y el parser del DAP lee el bloque; pruebas `fossil` (5b, 5c) y `dap_test` (`checkEstrato`).
- xenolith (29/11): `net` lee las cabeceras de sockets con los tipos de C (`int` → `i32`, `htons` en OFS como `port_be`); `android`, `audio_android` y `android_http` leen el sysroot del NDK (ALooper y Choreographer quedan a mano); `process` en Android usa `fork` + `execvp` (`process_android.ofs`, sin `posix_spawn`); `xen_wall_ns` y `chrono` sobre la capa de sistema (200 mil llamadas: 4,6 ms frente a 4,8 ms).
- compilador (29/11): el destino `arm64-apple` usa la ABI AAPCS64 y `zeroext`/`signext` en extern `i8`/`i16`, como clang; en un Mac sin `OFSCC_TARGET`, `attach {ofswin}` toma `_macos`; `attach {F:x.ofs}` toma variantes por plataforma; `net_none.ofs` para `-none`.
- xenolith (29/11): `xen_sys` gana IPv6 (POSIX y Windows): `getaddrinfo` con `AF_UNSPEC`, `connect`/`bind` por la familia del fd, y `xen_connect_host`/`xen_listen_host` (prueba `xenolith_net6`); `fs` lee y escribe por la capa `xen_*`, sin empeorar (50 MB, mediana de 5); `wlwin` toma la libc por `attach {xenolith:...}` (`close` sigue como `_c_close`).
- Windows (29/11): `plume`/`conduit`/`clasp` pasan en wine (winpthreads enlazado estáticamente; condición de `conduit` inicializada en la primera espera); backend `waveout` de `audio_desktop` (`winmm.dll` por `dlopen`, automático en Windows), probado en wine; `ofs/tests/windows_wine/run.sh`.
- macOS (29/11): `ofswin` gana la variante `ofswin_macos.ofs` (solo cocoa, sin `x11win`/`wlwin`; `attach {ofswin}` con `OFSCC_TARGET` apple); `cocoa_macos` sin `strdup` por tecla, `set_cursor` con `NSCursor`; `audio_desktop` gana el backend `audioqueue` (AudioToolbox por `dlopen`, elegido solo en Apple); el job `test-macos-cocoa` ejecuta el smoke de ofswin y el audio null.
- Android (29/11): la presentación de Vulkan usa MAILBOX cuando el dispositivo lo ofrece (si no, FIFO), y la esfera de 51 200 triángulos deja de esperar el vsync en `acquire` (cuadro medido de ~10,9 a ~1,6 ms de CPU); el caché de contenido de la OAL copia el bloque con un solo `memcpy`; Moon con p99 de 10,1 ms en 5 min sin carga.
- Compilador (29/11): struct por valor en la ABI de C (`monolith layout(c)`, SysV x86-64 y AAPCS64, nativo y `ofs run`); `etch_split` y `etch_eof()`; EOF de `ofs_read_line` corregido; `inet_addr` y resolución de nombres (IPv4) en xenolith.
- Compilador y runtime (29/11): `attach {x}` elige variantes por plataforma (`_macos`/`_darwin`, `_android`, `_none`) según `OFSCC_TARGET`; el contrato de la runtime en `-none` está documentado y probado; el caché de `char_at` se invalida entre hilos; `OFSCC_MODE=build-ir` respeta `OFS_OPT`; xenolith: `spawn.h` para `process`, filtro de nombres que ignora comentarios, escritura atómica del caché.
- Sistema (29/11): red e hilos en la capa de sistema de xenolith (`xen_socket`, `xen_bind`, `xen_connect`, `xen_send`, `xen_recv`, `xen_thread_create`, `xen_mutex_*`), audio_desktop.ofs con ALSA/PulseAudio y `OFS_AUDIO`, literal `flux` decimal corregido, reglas de deadlock de plumes y de `join` en `ofs run`, Vulkan con 2 cuadros en vuelo.
- X4b (xenolith, Termux y Android sin clang): el lector propio lee Linux aarch64 y Android aarch64 (Termux y bionic), con macros propias (`__ANDROID__`, `__BIONIC__`, `__ANDROID_API__` 26) y las carpetas `$PREFIX/include` y `$PREFIX/include/aarch64-linux-android`; `stddef.h`, `stdarg.h`, `stdbool.h`, `limits.h` y `float.h` van incorporadas. Reserva por cabecera (`ofs/stdlib/xenolith_reserva/`): si ni el lector ni clang leen una cabecera, sale `AVISO DE XENOLITH` y se usan las declaraciones de la reserva, así que `chrono`, `random`, `process` y `tls` compilan sin clang. `OFS_XENOLITH_HOST` finge el host. Las cabeceras de Android aarch64 coinciden con el clang del NDK (`aarch64-linux-android26`) en las declaraciones que usa la stdlib; las diferencias del retorno `size_t` están en `LANGUAGE_REFERENCE.md`. Paquete Termux probado en el moto g(8) con el binario del paquete, sin clang (no había Termux en el dispositivo).
- Migración (29/11, xenolith): `tls`, `chrono`, `random` y `process` leen libc por los cabeceras del sistema (`attach {xenolith:...}`), sin `extern` a mano; lo que el cabecero no da sigue a mano, y `net` sigue a mano porque el runtime lo usa. El `throw` no capturado va a stderr (rc 1) en los dos modos; `echo(a, b, ...)` en nativo concatena como `ofs run`; el `onde` del fossil muestra la ruta completa y la pila de marcos, y el DAP usa esa pila; xenolith: el destino Android lee el sysroot del NDK, el lector propio solo lee en Linux x86_64, un puntero a typedef opaco pasa a `*stone`, un cabecero repetido entra una sola vez.
- Herramientas (29/11): LSP con referencias y renombrar por los archivos que anexan el archivo, diagnósticos de anexados combinados (el abierto no se sobrescribe) y `x.m()` con definición; DAP con `next`, `stepIn` y `stepOut` distintos, pila inferida de los pasos, breakpoint por ruta y `args` (`ofs run` y `ofs fossil` aceptan `-- args`); `ofs.ps1` con `OFS_OPT`, `--debug`, `lsp`, `symbols` y `translate` de C; formateador con `habit`, `plume` y genéricos de usuario (`Caixa<T>` ya no sale como `Caixa < T >`); resaltado OLL con las palabras de `lang.js`; refract rechaza `plume` con prueba.

- G3 (Android): `debug.ofs.autoscroll` genera el desplazamiento desde la propia app; G5 (3D): backend Vulkan (`OFS_GPU=vulkan`) para `gpu3d` con profundidad, buffers y constantes de empuje, hashes Vulkan en `gpu3d.sh` y la esfera de 51 200 triángulos a 59–60 FPS en el móvil.
- Pendientes del compilador (28/11): `p.campo`, `(*p).x` y `p.campo = v` con puntero a monolith (nativo y `ofs run`); `(f()) as T;` ejecuta la llamada; un `forge p: *T;` global sin valor es `null`; los retornos de vein estrechos (`-> i32`, `u8`...) truncan en `ofs run`; FFI variádica y genérica con hasta 16 argumentos (`printf` con más extras); `ofs_alloc`/`ofs_free` llamables en `ofs run` sin `extern`; un `extern` sin símbolo solo falla cuando se llama; `ofs translate` con `->` y `&s` en punteros a struct; `target triple` antes de las globales de error (Android y freestanding, `thread_local`); la columna de los diagnósticos al inicio del token, en caracteres (LSP ajustado); caché de `ofs_str_char_at` invalidada en las llamadas FFI con `obsidian`; `OFS_PROGRESS=json` en `run`, `tokens`, `ast` y `refract`; `ofs symbols` con llamadas de método e instancias de genérico. Pendientes: struct por valor en Rift y anexo condicional por objetivo.
- Cargador glTF 2.0 (`gltf.ofs`: `.gltf` con buffer incrustado o externo, y `.glb`; malla, normales, UV y textura base PNG), `gpu3d.mesh_new`/`mesh_put_*`, `gpu_gles.get_proc`, `png.pixels`; ejemplo `gltf_viewer.ofs` (ventana X11). Móvil: 51 200 triángulos a 59–60 FPS en el moto g(8). Pruebas: `ofs/tests/gpu/gltf_malha.ofs`, `gltf_textura.ofs`.
- Optimización del IR, 3.ª etapa (roadmap, sección 5): la ruta lenta de `a[i]` y `a[i] = v` (`elem_size` distinto de 8) sale en línea, sin llamada al runtime, y la copia del `set` es un bucle de bytes `volatile`; así LLVM saca `len`/`data` del bucle de `sort`. `sort` 9,1 → 7,5 ms (1,08x de C), `alloc` 1,09x. Un índice fuera del límite en medio de un bucle caliente mantiene el mismo mensaje y rc 1 en ambos modos. Pruebas: `ofs/tests/regress/arr_esz_slow.ofs`, `arr_oob_hot_loop.ofs`, `arr_oob_esz_hot_loop.ofs`.
- Optimización del IR, 2.ª etapa (roadmap, sección 5): la asignación y liberación de arrays `[...]` salen en línea en el nativo (malloc/free directos; las arenas de `bedrock` siguen por `ofs_alloc`); `elem_size` de la cabecera de array es invariante (el bucle de `sort` pierde la comprobación). `alloc` 11,2 → 8,1 ms (1,09x de C), `sort` 10,4 → 9,0 ms (1,27x). Las pruebas de paridad y regress compilan el nativo con `-O2` (`OFS_TEST_OPT`, por defecto 2). Prueba: `ofs/tests/regress/opt_alloc_inline.ofs`.
- Optimización del IR (roadmap, sección 5): `OFS_OPT=0|1|2|3|s` en `ofs build` (por defecto `2`; `--debug` = `OFS_OPT=0`); TBAA de arrays, rutas de error `noreturn`, guardas de división con `select` (`INT_MIN / -1` da `INT_MIN`, `% -1` da `0`, sin SIGFPE), contador de desplazamiento enmascarado por el ancho del tipo, conversión float-entero saturante (NaN da `0`); runtime `magma` en `-O2`. Ruptura: cambió el resultado de conversión fuera de rango (antes era el de x86, p. ej. `INT_MIN`). También: `i++`/`i--` en una variable `i32`, `u8`, `crystal` etc. usaba `i64` y escribía 8 bytes (con `-O2` el valor se leía como indefinido); ahora usa el tipo declarado. El acceso a array nulo en `ofs run` sale con el mensaje del nativo (`ofs: acesso a array nulo`, código 1). Pruebas: `ofs/tests/opt/opt_semantica.ofs`.
- X4 (xenolith, lector propio): `ofs/ofscc/cread.ofs` lee las cabeceras de C sin clang (preprocesador con `#include`, `#define` con `#` y `##`, `#if`/`#elif`/`defined()`, guardas y `#pragma once`, `__has_include`; `typedef`, `struct`/`union`/`enum`, prototipos y variádicas). `OFS_XENOLITH_READER=own|clang|auto` (por defecto `auto`: el lector propio y, si falla, clang), `OFS_XENOLITH_INCDIRS` con las carpetas de sistema. Las 15 cabeceras de la libc probadas dan las mismas funciones y constantes que clang; `ofs translate` (X3) sigue con clang.
- X3 (xenolith, traductor): `ofs translate archivo.c [-o salida.ofs]` traduce C a OFS mediante el AST de clang; `attach {xenolith:c:lib.c}` traduce un `.c` al compilar (caché de X1). Pruebas en `ofs/tests/translate/`.
- X2 (xenolith nativo, parte 2): conflictos de `extern` con las cabeceras de la libc resueltos. La stdlib, las herramientas y `ofscc/fileio.ofs` usan la firma del C real (`int` = `i32`, `FILE *` y `void *` = `*stone`, `size_t`/`long` = `stone`), y `dlopen(...) == 0` pasó a `== null`. Nueva capa de sistema: `xen_open`, `xen_read`, `xen_write`, `xen_close`, `xen_seek`, `xen_size`, `xen_now_ns`, `xen_time` y `xen_sleep_ns`, en `runtime/xen_sys.ofs` (POSIX: Linux y macOS, con los wrappers de la libc, no `syscall()`) y `runtime/xen_sys_windows.ofs` (kernel32). Prueba `extern_xen_todos_modulos`: toda la stdlib junto con las cabeceras, sin AVISO DE EXTERN. Quedaron fuera `ofscc/interpreter.ofs` (dlsym, dlopen, write, memset), que no se anexa a programas, y red e hilos.
- X2 (xenolith nativo, parte 1): módulo `xenolith` con `xen_memcpy`, `xen_memmove`, `xen_memset`, `xen_memcmp`, `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr`, `xen_strdup`, `xen_alloc`, `xen_realloc` y `xen_free`, escritos en OFS dentro de magma (Linux y Windows), sin código copiado de libc. Medido en el bench: el runtime sigue en libc (las versiones en OFS pierden en el magma de Linux, montado con -O0). `memset` alineado a `i32` (como en C), y `stdio.h`/`string.h` junto con `fs`, `process`, `net` y `sort` compilan sin AVISO DE EXTERN. Un `*T` guardado o devuelto como `obsidian` sin `as` pasa a ser AVISO DE PUNTERO (error con `OFS_STRICT_FAULT=1`), en los dos modos.
- X1 (xenolith): `#attach {xenolith:stdio.h}` lee la cabecera de C con clang y genera `extern vein` y `const` (solo las usadas, con caché, igual en build/run/check); dos declaraciones del mismo símbolo C con firmas distintas son un error de compilación (aviso hasta 2027-03-16); la stdlib se alineó.
- Onda 6 (docs y herramientas): ejemplos de genéricos (`monolith Caja<T>`) y de `webserver` corregidos y verificados con `ofs check` y `ofs run`; `docs/es/PERFORMANCE.md` creado; bloque trilingüe de navegación eliminado de `OAL_REFERENCE.md`; páginas HTML regeneradas con `src/site/src/build_site.ofs`; extensión con `Map`, `Conduit` y `Clasp` en la gramática y en `lang.js`, documentación de los módulos `http` y `zip`, y snippets de `habit`, `impl`, `plume`, `seismic`, `layout`, `conduit`, `clasp` y genéricos
- Onda 5 (herramientas, editores): servidor de lenguaje `ofs lsp` por stdio (diagnósticos con `check` en JSON, definición, referencias, renombrar, completar y hover); cliente mínimo tras `ofs.lsp.enabled` (desactivado por defecto); depurador DAP `ofs` sobre el fossil con `stepBack` y `reverseContinue`
- Onda 6 (F3, punteros tipados): un puntero guardado en otro tipo de puntero sin `as` es `[AVISO DE PONTEIRO]` (aviso, fecha de cambio 2027-03-16; `OFS_STRICT_FAULT=1` da `[ERRO DE PONTEIRO]`); un entero guardado en `obsidian` lo convierte el typeck en ambos modos (el nativo caía con SIGSEGV); pruebas `ptr_*`, `text_store_stone`.
- Onda 5 (herramientas): diagnósticos en JSON de verdad con `OFS_PROGRESS=json`; `ofs symbols` (índice JSON de definiciones y referencias); fossil acepta varios alvos de `--to`; firma de paquetes en quarry (`--sign`, `--allow-unsigned`) e instalación por proyecto (`--project`, `./.ofs/libs`).
- Onda 5 (macOS): backend de ventana `cocoa` (`cocoa_macos.ofs`, AppKit por `dlopen`/`dlsym` y `objc_msgSend` tipado, sin `-framework`), elegido por `ofswin` en macOS o con `OFS_WINDOW=cocoa`; `oll_macos.ofs` y `oal_macos.ofs` (sin audio aún); fuentes de macOS como respaldo en `oll_x11`; job `test-macos-cocoa` en el CI (x86_64 y arm64) con smoke sin pantalla.
- Concurrencia (Onda 4): `plume(geode)` crea hilos pthread, `t.join()` relanza el `throw` del hilo; estado del runtime por hilo (`thread_local`); `conduit.ofs` y `clasp`; atómicos `fault_atomic_*`; en `ofs run` la plume corre en `join()` y una espera sin productor es un error de deadlock (rc 1).
- Expresividad y sistema (Onda 3): genéricos `<T>` (`monolith`, `vein`, `impl`) monomorfizados en compilación con límite de 64 instancias y alias canónicos (`Caja<ingot>`); interfaces `habit` e `impl Habit for T` con despacho dinámico (`{datos, vtable}`) en ambos modos y estático con restricciones `<T: Habit>`; `Map<K, V>` en `map.ofs`; módulos de sistema `process.ofs`/`process_windows.ofs`, `http.ofs` reescrito (DNS v4/v6, redirecciones, chunked, HTTPS), `tls.ofs` por `dlopen` y `tls_windows.ofs` por SChannel, `zip.ofs` con escritura deflate (`method = 8`), `sqlite.ofs` (`dlopen`), `desktop.ofs`/`desktop_windows.ofs`. Pruebas: `w3_generics`, `w3_generics_limit_err`, `w3_habit`, `w3_habit_incomplete_err`, `w3_map`, `w3_process`, `w3_zip_deflate`, `w3_sqlite`, `w3_http_unit`, `w3_http_loopback`.

- Runtime e intérprete (Onda 2c): caché de 2 ranuras para `ofs_str_len`/`ofs_str_substr` en `facet.ofs`/`reservoir.ofs` (sin cambiar la ABI) y `json.ofs` usando `ofs_str_char_at_known`; `0.0/0.0` normalizado a `"nan"` en ambos modos; `ofs_str_char_at_known` y `ofs_obsidian_to_crystal` añadidos al intérprete; corregido `arr_col_array`/`arr_native_ptr_typed` en OSR para `Array<obsidian>`/`Array<crystal>` con > 300 mil `push`; cajas de `strata` con payload internadas en el intérprete; documentada la copia superficial de `ofs_array_get` en `Array<monolith>`. Pruebas: `w2c_str_perf`, `w2c_array_push_large`, `w2c_nan_parity`, `w2c_strata_box_loop`, `w2c_array_monolith_copy`.

- `monolith` con `layout(packed|c|align N)` en ambos modos (`<{...}>` y accesos `align 1` en LLVM, alineación en pila/heap, `fault_step` con tamaño real y error claro si `N` no es potencia de 2 positiva); `tremor`/`seismic` captura `throw`/`quake` entre llamadas de `vein` (incluso por valor de `vein`/`geode`, ejecutando `seal`/`anchor` al desenrollar, con `catch (e: T)` aceptando solo `obsidian`/`rune`); guarda de división por cero completada en `/=` y `%=` (array y campo). Pruebas: `layout_packed`, `layout_align_err`, `tremor_cross_vein`, `tremor_catch_type_err`, `w2b_div_zero_compound`.
- Aritmética y literales: la división y el resto enteros por cero son un error fatal `erro: divisao por zero (archivo:linea)` con rc 1 en los dos modos (`llvm.trap` en destinos `-none`; los floats siguen IEEE); el desbordamiento da la vuelta; los literales con exponente `1e3`/`2.5E-3` se corrigieron en los dos modos; escapes `\xHH` y `\uXXXX` (UTF-8); `(x != 0)` comparado con bool (LLVM); `namespace X {}` partido en bloques; `getenv` de variable ausente vale `""` en los dos modos; `ofs_stone_to_obsidian(bool)` da "1"/"0"; redeclarar `ofs_array_get`/`ofs_array_set`/`ofs_array_len`/`ofs_array_push`/`ofs_stone_to_obsidian` como extern se ignora; `attach {x}` en un destino Windows toma el `x_windows.ofs` de la stdlib (chrono, random, net).
- `strata` con payload en los dos modos (`Solid(stone)`, `Crack(obsidian)`): la etiqueta es la posición de la variante dentro de su propia strata; en nativo la strata con payload es una caja; `echo` imprime `Nombre(valor)`; `?` devuelve el payload; `match` real con patrones (variante con binds, literal, monolith, `_`), guardas `if` y la advertencia `[AVISO DE MATCH]` cuando falta una variante; dar un valor a una variante sin tipo de payload declarado es un error de compilación.
- Windows (`ofs.ps1`) recibió los subcomandos de Linux (`refract`, `fossil`, `test`, `twin`, `fmt`/`polish` con `--semi`, `doc`, `quarry`, `ui`, `clean`, `language`); el enlace añade `ws2_32` (y `bcrypt` con `random_windows`) más `OFS_LINK_LIBS`; `net_windows.ofs` usa el namespace `net` (cambiar de plataforma solo cambia el `attach`); `magma_windows.ll`/`magma_win.o` regenerados; el `win_cmd` de Linux enlaza el runtime de Windows y falla en vez de no generar nada cuando no hay linker.
- extensión de VS Code: los diagnósticos en vivo volvieron (se restauró `runOfsCheck`: ejecuta `ofscc` en `OFSCC_MODE=check` con `OFS_SEMI=off`, sin reescribir el archivo); los `;` faltantes aparecen como advertencias con `ofs.semicolonWarnings`; el autocompletado de `attach {..}` lista todos los módulos de la stdlib.
- stdlib: `json.ofs` (parse/stringify con escapes, \u y pares sustitutos, números y errores con posición), `textmap.ofs` (mapa y conjunto con clave de texto, FNV-1a con lápidas) y `hashmap.remove`.
- **`sieve.ofs` (regex) y `utf8.ofs`:** regex en OFS puro (NFA de Thompson + VM Pike, tiempo lineal, sin retroceso; grupos, `{m,n}`, perezosos, `$1` en `replace`, `split`, errores con `sieve.crack()`) y utilidades UTF-8 (`len`, `sub`, `upper`/`lower` de Latin-1 y Latin Extended-A, bytes inválidos preservados). Pruebas `sieve_basic` y `utf8_basic` en ambos modos.
- **Biblioteca estándar:** nuevos `chrono.ofs` (relojes, `utc`/`local`/`make_utc`, `format`/`format_tm` al estilo strftime con nombres en inglés, `parse_iso` con zona horaria, duraciones y `fmt_duration`) y `random.ofs` (xoshiro256** con semilla splitmix64, `int` sin sesgo, `shuffle`/`choice`, entropía por `getrandom` con respaldo en `/dev/urandom`). Versiones de Windows: `chrono_windows.ofs` y `random_windows.ofs` (Win32 y BCryptGenRandom), con la misma API; cambiar de plataforma es solo el `attach`. Pruebas: `chrono_basic` y `random_basic` (nativo, intérprete y Windows bajo wine, contra una referencia en C y Python).
- **Formateador:** `ofs fmt --semi` añade solo el `;` que falta (al final de `forge`/`const`, `return`, `break`, `continue`, `throw` y expresiones), sin compilar y sin reformatear; `--fmt` junto aplica también el formateo normal. Mismas reglas de colocación que el parser de ofscc; probado con archivos reales (quitar los `;` y `--semi` restaura el original, y `OFS_SEMI=warn` no acusa nada después). Además: `ofs fmt` dejó de separar `%=`, `&=`, `|=`, `^=`, `<<=` y `>>=` en dos tokens. **Biblioteca estándar:** la prueba de regresión `sort_basic` cubre la API de `sort.ofs` (ordenación, búsqueda, límite inferior, comparadores) en modo nativo e interpretado. **Documentación:** `docs/PERFORMANCE.md` en portugués alineado con la versión en inglés.

- **Nombres temáticos de los tipos:** `ingot` (= `stone`), `flux` (= `f32`), `molten` (= `bool`), `glyph` (= `u8`), `rune` (= `obsidian`) y `dull` (= `void`); `crystal` conserva su nombre. Los nombres antiguos siguen valiendo. Los nuevos valen en toda posición de tipo (declaración, parámetro, retorno, campo, `as`, `Array<T>`, tipo de función, `extern`, `mineral`), se convierten al nombre antiguo en el parser (IR idéntico) y no son reservados: una variable puede llamarse `rune`. Además: se acepta un `;` suelto a nivel de archivo y dentro de `namespace` (p. ej. `extern vein f() -> stone;`). Pruebas: `type_aliases` (en los dos modos, IR igual al de los nombres antiguos) y `type_alias_names`.
- **`seismic`**: sinónimo temático de `tremor` (la zona sísmica donde se espera el `quake`): `seismic { quake "x"; } catch (e) { ... }`. `tremor` sigue valiendo. Lexer, `ofs fmt`, editor OLL, gramática y extensión de VS Code; reservado como los otros sinónimos. Pruebas: `seismic_catch`, `seismic_reserved_name`, `seismic = tremor` (mismo IR).

- **`tremor`/`catch` funcionando:** antes el bloque `tremor` entero se ignoraba en silencio (ni su cuerpo se ejecutaba, en el intérprete ni en nativo). Ahora un `throw`/`quake` en el texto del bloque sale de los bloques ejecutando sus `seal`/`anchor` y cae en el `catch` con el mensaje; sin `catch`, el error se descarta. Un `throw` de otra vein llamada dentro del `tremor` sigue terminando el programa. Pruebas: `tremor_catch`, `tremor_uncaught`. **Mensajes del `;`** con acentos y la columna en caracteres, como en el editor. `ofscc` llamado directo respeta el `LANG` del sistema (antes quedaba en inglés sin `OFS_LANG`). **Extensión de VS Code:** `intent`, `layout`, `quartz`, `i64`, `f32`, `f64`, `fault_vload`/`fault_vstore` en el autocompletado y el hover; resaltado de `#attach`/`$attach`, `intent`/`layout` y de los operadores `<<= >>= &= |= ^= =>`; snippets con `;`; textos de `throw`/`tremor`/`catch` corregidos. La gramática de `src/grammar` quedó igual a la de la extensión.
- **Compilador** (bugs reportados por M.O.O.N y Migmatite OS):
  - `forge l = ["a", "b"]` infiere `Array<obsidian>` (antes `ofs_array_get(l, i)` concatenado en texto se volvía un número o una dirección).
  - Llamar a una vein inexistente (`a.nao_existe()`, `println`) es un error de compilación `[ERRO SEMANTICO arch:l:c]`; antes solo fallaba en llc, señalando el `.ll`. Hay una pista para un `rift vein` fuera del namespace.
  - Los globales con inicializador no literal (`const X: stone = 32 + 8 * 256`) reciben su valor en nativo; antes quedaban en `0` sin aviso, y `crystal` generaba IR inválido.
  - Los tipos sin signo son realmente sin signo en los dos modos: `>>`/`>>=` lógicos; en `u64` también comparaciones, `/`, `%` y el texto/`echo` por encima de 2^63. `u64` se mantiene en las operaciones.
  - `*p as T` es `(*p) as T`.
  - `/*` dentro de `//` en la cabecera ya no abre un bloque.
  - `;` después de `}` es un separador.
  - Existen `%= &= |= ^= <<= >>=`.
  - Se aceptan `Array<Array<T>>` y `Array<T>= x`.
  - `fault_vload(p)`/`fault_vstore(p, v)`: acceso volátil (MMIO).
  - El mismo módulo adjuntado por `{F:ruta}` y por `{nombre}` entra una sola vez (antes se duplicaba, con IR inválido).
  - La línea `[typeck trace]` solo sale con `OFSCC_TRACE=1` (antes iba a la salida de `ofs run`).
  - Los `alloca` de los bucles van al bloque de entrada, sin `stacksave`/`stackrestore` por vuelta. La barrera de LAA (LLVM 14) solo se emite fuera de Android; `OFSCC_LAA_GUARD=0/1` la controla.
- **stdlib:** el canvas usa 4 bytes por píxel en el orden de canales de la ventana (antes 8). `android.blit` pasa a ser una copia de memoria por línea y `x11win.present` una sola copia. Quien escribe en el buffer usa `canvas.pixel_of`/`rgb_of`/`read_px`/`write_px`/`alloc_pixels`; `android.blit_stone` atiende el formato antiguo. `canvas.clear`/`draw_rect`/`fill_rounded_rect` ya no llaman a una función por píxel. `audio_android.position()` interpolada. `io.etch`, `etch_stone`, `etch_crystal` (entrada de datos), con `prompt` igual que antes; se quitaron los builtins `etch`/`etchln` del intérprete. Los símbolos `echo_*` del runtime no piden `claim`. `avi`/`mpeg4v` válidos en modo estricto. **Paquetes:** `ir_hoist.awk` va junto al wrapper. Pruebas: `ofs/tests/regress/run.sh`. Punto fijo del self-host mantenido.
- **Palabras clave temáticas** (sinónimos; los nombres antiguos siguen valiendo): `fog` = `forge`, `basalt`/`bast` = `const`, `grotto` = `namespace`, `inlay` = `impl`, `quake` = `throw`. Lexer, `ofs fmt`, `ofs doc`, resaltado del editor OLL, gramática y extensión de VS Code. Los nombres nuevos pasan a ser reservados. Pruebas: `keyword_aliases`, `keyword_quake`, `fog_reserved_name`, `basalt_reserved_name`.
- **`;` como estándar y `#attach`/`$attach`:** sin `;` sigue compilando, pero el compilador avisa en stderr (`[;] olvidaste el ';' en arch:l:c`) y agrega el `;` en todos los archivos del programa, incluidos los anexados (`OFS_SEMI=warn` solo avisa, `OFS_SEMI=off` lo apaga). `attach` es directiva y no lleva `;`. `#attach {..}` y `$attach {..}` valen como `attach`; `ofs fmt` deja esas líneas como están. Pruebas: `hash_attach`, `semi/`, `fmt/cases/hash_attach`. Al convertir todo el repositorio con el compilador nuevo, el IR del compilador y del runtime queda idéntico byte a byte.

## [2.0.0] - 2026-11-17 — Fault Refract, cristalización y bajo nivel seguro

Resumen de lo destacado (el detalle está en las secciones de abajo):

- **Fault Refract** (`ofs refract`): edición en vivo, sin reiniciar y sin perder el estado; con OSR de bucles, migración de `monolith` y Refract en Android.
- **Cristalización y OSR**: las veins calientes pasan a código nativo en segundo plano, incluidos los bucles activos.
- **Contratos**: `mineral`, `grain`, `bearing`, `settle` y `ofs assay`.
- **Arena y `geode`**: `bedrock { }` como arena, aviso de fuga y closures por valor.
- **Seguridad gradual**: `stratum crust|fault|abyss` por archivo, con `claim`/`caprock`.
- **`magma.cast`**: cargar y ejecutar OFS en ejecución.
- **`ofs fossil`**: grabar una ejecución y volver en el tiempo.
- **`ofs quarry`**: gestor de paquetes (`ofs.lode`).
- **`quartz`**: ensamblador en línea, y Rift en el intérprete.
- **Android en Windows**: la app Android también se compila desde Windows.

### Añadido — Idea 2: `ofs fossil` (grabar y volver en el tiempo) (2026-11-16)

- `ofs fossil app.ofs` ejecuta interpretado y graba en un `.fossil` (formato versionado) las llamadas externas: entrada estándar, reloj, aleatorio, entorno, archivos, red y Rift, con el retorno y los bytes que C escribió en el buffer. `ofs fossil replay app.fossil` reproduce con salida idéntica sin tocar el mundo (archivo/red se vuelven no-op comprobado), avisa si el fuente cambió y diverge con código 3. `--to <paso|L<linea>|archivo:linea|vein>` muestra locales y globales; `--back N` y el modo `--dig` (`segue`, `cava`, `ir`, `ver`, `estrato`, `onde`) vuelven en el tiempo con capas de `fork`. VS Code: `OFS: Fossil` (ir a un punto, siguiente, anterior). Cristalización/OSR apagadas durante el fossil; el intérprete sin fossil no se volvió más lento. Prueba `ofs/tests/fossil/run.sh`.

### Añadido — A5.3 arena `bedrock { }` y `geode` (closures) (2026-11-15)

- Un `bedrock { }` que asigna memoria es una arena: lo que el propio bloque asigna (texto, `[...]`, `monolith`, `ofs_alloc`) se libera de una vez en cualquier salida del bloque. El texto que escapa se copia afuera; un `Array`/`monolith`/puntero/geode que escapa es `[ERRO DE ARENA]` (dentro de `abyss` vale). Arena léxica (las veins llamadas desde dentro usan el heap), igual en los dos modos, en la cristalización y en la Refract. Un bucle de 200 mil vueltas: 258 MB → 1,9 MB, mismo tiempo.
- `[AVISO DE VAZAMENTO]` para `ofs_alloc` (y `malloc`/`calloc`/`realloc`) sin `seal`/`ofs_free`, return o dueño; `OFS_LEAK_WARN=0` lo silencia.
- `geode (x: T) -> R { ... }`: vein sin nombre que captura por valor, con el tipo `vein(T)->R` de la F6; sin captura va al C como callback, con captura es un error claro en el C. El análisis de escape de la A6 trata los geodes (ya no se apaga). Extensión de VS Code (resaltado, tooltip, snippets) y `ofs fmt`.

### Añadido — A5.1 contratos y tipos con regla (2026-11-15)

- `mineral UserId = stone grain value > 0` (tipo con regla; `value` = el valor; forma corta `grain contains("@")`), `bearing` (precondición) y `settle` (poscondición; `result` = el retorno) en las veins. Una violación probada con literales/constantes es `[ERRO DE CONTRATO archivo:línea:col]`; en ejecución, `ofs: [CONTRATO VIOLADO ...]` con la regla y los valores en stderr y código 1, igual en los dos modos. `ofs build --release`/`OFS_CONTRACTS=0` quita las comprobaciones de ejecución. `ofs assay` prueba las veins en los límites de las reglas. `ofs doc` muestra contratos y minerales; en Fault Refract, un contrato cambiado es edición de la vein y una `grain` cambiada es cambio de tipo. Los programas sin contrato generan el mismo IR.
- Un error de sintaxis dentro de un `attach` indica ese archivo y su línea (`[ERRO SINTATICO archivo:línea:col]`). `OFS_LIB_PATH` usa `;` en Windows (como el `PATH`).

### Añadido — Fault Refract L0/L1: `ofs refract` (2026-11-15)

- `ofs refract app.ofs` ejecuta el programa y aplica cada edición guardada sin reiniciar y sin perder el estado: observa el archivo y sus attach locales, recompila y verifica el programa en el mismo proceso y reemplaza solo las veins que cambiaron (celda de despacho por vein); la vein en ejecución termina en la versión antigua. Las veins cristalizadas (nativas) se recompilan en un `.so` nuevo en segundo plano. Un error de compilación mantiene la versión en ejecución; el cambio de firma de una vein en uso, el cambio de layout de un `monolith` con instancias, la eliminación de una vein en uso, el cambio de tipo de un global, una `extern` modificada y las variantes reordenadas se rechazan con un mensaje. Los globales nuevos empiezan con su valor inicial; los existentes conservan el suyo. `--quiet`, `OFS_REFRACT_PERIOD`. Ejemplo `ofs/examples/refract_demo.ofs`, prueba `ofs/tests/refract/run.sh`. Sin OSR (ola 4).
- Lava (2026-11-17): la Refract (local y `--remote`) aplica la edición **sin guardar** en VS Code: la extensión escribe el contenido del editor (~250 ms, `ofs.refract.liveEdits`) en un borrador en `${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>/lava/` (Windows: `%TEMP%\ofs-refract`), que vale mientras sea el último en cambiar; guardar/cerrar/deshacer todo vuelve al disco; un error de escritura solo aparece quieto por ~1 s y sin repetirse; `OFS_REFRACT_DRAFT=0` lo apaga; fuera de VS Code, guardar (o autosave).

### Añadido — F5/F6/F7: quartz, ejecución híbrida y tipos de vein (2026-11-12)

- `quartz` sustituye el nombre planeado del ensamblador en línea: instrucciones AT&T o Intel, entradas y una salida escalar con restricciones LLVM, entradas de memoria y clobbers `melt`. Requiere `abyss` y emite LLVM `asm sideeffect`. El comando CLI `ofs asm` sigue generando un archivo `.s`.
- `ofs run` carga las veins que contienen `quartz` como biblioteca nativa en el mismo proceso, con cierre de dependencias, caché por hash, llamadas tipadas y sincronización de globales y callbacks. Sin caché se necesita `clang`. Siguen documentados los límites de Rift para aridad, `f32` y callbacks de punto flotante.
- Tipos `vein(T1, T2) -> R` (F6): valores de función, llamadas indirectas tipadas, parámetros, retornos, campos y arrays; aridad y firma verificadas, error claro al llamar una vein nula. Las direcciones crudas siguen requiriendo `abyss`.
- Cristalización automática: calor por llamadas, umbral configurable (`OFS_CRYSTALLIZE_THRESHOLD`), compilación de biblioteca en segundo plano y despacho nativo en lote; `OFS_CRYSTALLIZE=0` desactiva. La generación de IR sigue siendo síncrona; la OSR de bucles activos llegó después (onda 4, arriba). Si falla la compilación opcional, continúa la interpretación.
- F7: modelo de ejecución y bajo nivel seguro en pt/en/es, regla de oro vinculada a la matriz de paridad, referencia y arquitectura de quartz, tooltip, resaltado y snippet de VS Code. El libro usa los mismos capítulos Markdown.

### Cambiado — F3/F4: tipos y bloques de bajo nivel (2026-11-09)

- El verificador de tipos anota tipos y conversiones implícitas en la AST; los backends ejecutan esas conversiones. Las combinaciones aritméticas inválidas producen errores de tipo; se alinearon anchuras y signo de enteros y nombres de variantes en ambos modos.
- `fracture`, `bedrock` y `tectonic` autorizan operaciones de puntero; `abyss` también autoriza direcciones y llamadas crudas. `OFS_STRICT_FAULT=1` ya exige estos bloques; la migración predeterminada avisa hasta 2027-01-09.
- `ofs fmt` conserva `*p`, `&x` y `-x` como operadores unarios al inicio de una nueva instrucción y conserva las continuaciones reales de expresiones.

### Cambiado — F3 (primer paso): nombres resueltos en el verificador de tipos (2026-11-09)

- **ES** — Identificador indefinido es error de compilación (archivo:línea reales, "¿quiso decir?"); `attach` de módulo inexistente es error y `attach {x}` también busca en `$OFS_LIB_PATH` y `~/.ofs/libs`; `seal { … }` es sinónimo de `anchor`. Corregidos: `monolith` anidado en nativo, `(cond) as stone`, salida muda fuera del límite y globales en mayúscula leídos como variantes en `ofs run`.

### Corregido — compilador, memoria y paridad (2026-11-08/09)

- `a[i] = v` y `a[i] op= v` ahora guardan en el binario nativo (antes la asignación desaparecía). `xs[i]` con `Array<obsidian>` como parámetro o campo se lee como texto. Una palabra reservada usada como nombre (`anchor`, `core`…) da un error claro. `snprintf` y otras funciones C variádicas se declaran con `...` (un `crystal` a veces salía como basura). Intrínsecos `fault_count`, `fault_lead`, `fault_trail`, `fault_spin_*`, `fault_weave`, `fault_memcpy`, `fault_memset`, `fault_unreachable` implementados (nativo e interpretado). `?` con la misma semántica en los dos modos. Un error de ejecución del intérprete sale con código 1.
- Memoria: la concatenación de cadenas crece en el lugar cuando el compilador prueba que es seguro, los arrays y cadenas locales se liberan al final del ámbito, `a[i]` en línea. Benchmark `strings` 223 ms / 520 MB → 15 ms / 6 MB; `alloc` 116 ms / 97 MB → 17 ms / 5 MB; `sort` 86 → 15 ms; compilar el propio compilador 197 → 45 MB. El intérprete (`ofs run`) dejó de perder ~3 KB por llamada: `fib(35)` interpretado corre con 2,3 MB. El runtime imprime `ofs: sem memoria` cuando falla una asignación de memoria.

### Añadido — `ofs fmt`, `strbuf` y verificación de paridad

- **`ofs fmt`** (`ofs/tools/ofsfmt.ofs`): formateador con `--check`, `--diff`, `--stdin` y carpetas recursivas; conserva los comentarios y no cambia el IR generado; formatear al guardar en VS Code. **`strbuf`** en el stdlib (búfer de texto que crece). **`tests/parity/run.sh`**: ejecuta los programas en los dos modos (`ofs run` × nativo) y genera `tests/parity/MATRIZ.md`. **`bench/run.sh`** mide el compilador del repositorio con límite de memoria; el sitio lee `bench/results.json`.

### Added — `ofs doc` (documentación generada del código) y la Referencia del sitio

- **ES** — nuevo comando **`ofs doc`** (`ofs/tools/ofsdoc.ofs`, escrito en OFS): documentación HTML generada del código fuente (módulos, `vein`/`rift vein`/`extern vein`, `monolith`/`impl`, llama a/usado por, véase también, enlace a la línea en GitHub, búsqueda `search.json`) e informe de cobertura (`ofs doc --check` sale con 1 si un `.md` cita una función inexistente). La wiki del sitio fue reemplazada por la **Referencia** (`docs/ref/`, tema obsidiana): Guía + API generada + Cobertura en una sola navegación; `docs/wiki/` solo redirige. Ver `docs/es/TOOLS.md`.

### Added / Adicionado — Termux

- **ES** — **Termux**: OFS ahora corre en el teléfono (`ofs run`, `ofs build`, herramientas); el wrapper detecta Termux, paquete `ofs-termux-aarch64.tar.gz` (`src/packaging/termux/build_termux.sh`, adjuntado a la release por CI) e `install_termux.sh`. Ver `docs/es/GETTING_STARTED.md`.

### Added — entrada de texto con el teclado del sistema (`android_input.ofs`, `oal.edit_open`)

- **ES** — nuevo stdlib `android_input.ofs` (Dialog + `EditText` por JNI, sin Java propio) y `oal.edit_open`/`edit_state`/`edit_text`: teclado predeterminado de Android (Gboard) con cursor, desplazamiento, pegar y autocompletar en los campos de texto; el `keyboard` de OAL sigue como alternativa. Documentado en `docs/OAL_REFERENCE.md` y `docs/ANDROID.md`.

### Added — OAL: barra de navegación inferior, menú desplegable, bottom sheet y pulsación larga

- **ES** — **oalc + `oal_runtime`**: nuevos widgets genéricos `navbar` (pestañas abajo con icono y etiqueta; el contenido y los `fab` respetan su altura) y `popup menu|sheet` (menú desplegable ⋮ o bottom sheet, fondo oscurecido, tocar fuera cierra); atributo `long=acción(item)` en `card`/`item` (pulsación larga ~0,45 s, se cancela al arrastrar) y `bar "" logo=icono`. Las pilas de `fab` superiores se encogen para no tapar el D-pad/rombo del mismo lado. Documentado en `docs/OAL_REFERENCE.md`.

### Fixed — compilador y runtime (`core`, `as crystal`, `ofs_str_char_at`, `impl`)

- **ES** — **parser**: `core` como nombre de función (`vein core()`, también dentro de un `namespace`) descartaba el cuerpo en silencio; ahora es un error de compilación claro ("`core` e palavra reservada…"), y **cualquier error sintáctico termina `ofscc` con código 1** (antes los mensajes salían por stdout y el build seguía). Se corrigió el ejemplo `showcase.ofs`, que usaba un bloque `if (...): ... obsid` inexistente. **llvmgen**: `ofs_array_get(a, i) as crystal` (y `a[i] as T`) lee el elemento con el tipo de `Array<T>` y lo convierte (`sitofp` para `stone`), como `(x: stone) as crystal`; antes los bits del entero se leían como `double` (ya no hace falta pasar por una función con parámetro `stone`). **runtime (`facet.ofs`)**: la caché de `ofs_str_char_at` comparaba la cadena con `==` entre `obsidian`, que es `strcmp` (O(n) por llamada; un bucle sobre 1 MB causaba ANR en Android, cuyo runtime se compila desde este fuente); ahora compara punteros, O(1) amortizado. El índice es de byte. **typeck/intérprete**: `r.metodo(args)` de `impl T` pasa a `T__metodo(r, args)`; el build nativo generaba `@r__metodo` indefinido (`09_impl_methods`, ahora en la prueba diferencial). Pruebas: `ofs/tests/regress/run.sh`. Punto fijo del self-host mantenido (IR gen1 == gen2).

### Added — hex keyboard (OAL)

- **ES** — OAL: capa hex del `keyboard`, con `oal.kb_layer = 2` (teclas 0-9, A-F, borrar, `#` y ↵). Usada en el campo hex del selector de color de M.O.O.N.

### Added — gamepad en pantalla con estilos de botones (OAL)

- OAL: widget `diamond -> acción(item) corner= look=` (4 botones de acción en rombo; estilos `PAD_KEYS` teclas, `PAD_XBOX`, `PAD_PLAY` con formas vectoriales ✕ ○ □ △ sin logotipos, `PAD_NINTENDO`), evento `on key` (teclas de control/teclado reenviadas con filtro y sin repetición), `oal.pad_connected` (control físico detectado por la fuente del evento). `icons.ofs`: `BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`, `KEY_ENTER`. `android.ofs`: `key_source`, `key_handled` (la tecla consumida no llega al sistema) y el analógico ya no actúa como toque.

### Added — fuentes CFF/TTC con fallback, video AVI (M.O.O.N)

- `ttf.ofs`: contornos **CFF** (charstrings Type 2, subrutinas locales/globales, fuentes CID con FDArray/FDSelect), colecciones **TTC** (`load_face`, `load_face_named`, `face_count`), **fallback por glifo** (`set_fallback`, `set_fallback_file` con carga diferida, `has_glyph`), límite de la caché de glifos (`pool_limit`, `clear_cache`). El texto TrueType sale idéntico bit a bit al anterior. Nuevo `avi.ofs`: lector AVI + decodificador Microsoft Video 1 (16 bits), idéntico bit a bit a ffmpeg. `wav.from_pcm`, `audio.position`. Workaround del compilador: `ofs_array_get(...) as crystal` lee el elemento como `double` sin convertir (pase por una función con parámetro `stone`).

### Added — plugins `.moonpack`, WebView, zip, selector de color (OAL)

- `zip.ofs`: extracción por bloques (`xbegin`/`xstep`/`xstep_ms`/`xpct`/`xabort`) sobre el nuevo inflate reanudable de `png.ofs` (`inflate_begin/step/take/abort`); CRC y sha256 se calculan mientras se extrae. Instalar el `.so` de 76 MB de Godot en M.O.O.N ya no genera ANR con los toques durante la extracción.

- `zip.ofs` (leer/extraer zip con el inflate de `png.ofs`, crear zip sin compresión, CRC-32), `sha256.ofs` (SHA-256 y CRC-32), `png.inflate_raw`/`out_ptr`/`out_len`; `android.ofs`: JNI genérico (`jni_call`, `jni_new`, `jni_scall`, `jni_static_int_field`, referencias globales, arrays de bytes/objetos); `android_http.ofs` (HTTPS con `HttpURLConnection` por JNI, por pasos, también `file://`; OpenSSL no se puede enlazar en un APK); `android_webview.ofs` (WebView a pantalla completa en un `Dialog` por JNI, sin Java propio: HTML con el shim inyectado por `loadDataWithBaseURL`, canal de vuelta por `document.title`); `icons.ofs`: `RPGM`, `TYRANO`. OAL: widget **`colorpicker value=expr -> acción(item)`** (cuadrado saturación/valor, barra de matiz, vista previa y hex), `oal.set_palette_full` (botón, botón pulsado, borde, sello; texto sobre acento/botón por contraste), `oal.hsv_to_rgb`/`contrast_ink`; el botón `back` de la barra ahora va a la **izquierda**, antes del título (`oll.move_child_first`). Aviso del compilador: `core` es palabra reservada (el cuerpo de la función desaparece en silencio).

### Added — Android (aarch64) y OAL v0

- **Destino Android**: `OFSCC_TARGET=android` emite `aarch64-unknown-linux-android26`; el runtime `magma` compila para aarch64 sin cambios (solo usa libc/bionic). `net.resolve` ahora lee el `struct addrinfo` de bionic (el orden de `ai_addr`/`ai_canonname` es el inverso al de glibc). Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`ofs build --target android app.ofs|app.oal`**: genera el APK sin Gradle/Java (`clang` del NDK, `-Wl,-init,__ofs_init_globals`, `aapt2`, `zipalign -P 16`, `apksigner`), con `--install`, `--serial` y `--manifest`. Si el `ofscc` instalado no tiene `OFSCC_TARGET`, compila uno desde el código fuente (`~/.cache/ofs/android/`). El wrapper que corre desde el repo usa la stdlib del repo.
- **`fault_addr(vein)` y `fault_call(endereco, args...)`**: dirección de una vein como `stone` (`ptrtoint`) y llamada indirecta con la convención de llamada del sistema (`inttoptr` + `call`). Permite callbacks nativos (`qsort`, NativeActivity, ALooper, AChoreographer) y tablas de funciones (JNI). Prueba: `ofs/tests/runtime/test_fault_addr_qsort.ofs`. Punto fijo del self-host mantenido (IR gen1 == gen2).
- **stdlib `android.ofs`**: backend NativeActivity **100% OFS, sin ningún `.c`** (se eliminó el `android_native_app_glue`): exporta `ANativeActivity_onCreate`, rellena `activity->callbacks` con `fault_addr`, entrada por `AInputQueue_attachLooper`, frames por `AChoreographer_postFrameCallback`, todo en el hilo principal; ciclo de vida, toque, atrás, rotación, áreas de las barras del sistema, `ANativeWindow` RGBA, `set_orientation` por JNI, rutas de la app, log.
- **OAL v0 (Obsidian Android Language, `.oal`)**: `ofs/tools/oalc.ofs` genera `AndroidManifest.xml` + `<nombre>_oal.ofs`; `app`, `use`/`attach`, `style` (`fill`, `ink`, `curve`, `opacity`, `pressed`), `screen` con `bar`, `button`, `button.icon`, `title`, `text`, `list`/`grid` con `from`, `card`, `row`, `portrait`/`landscape`, `fab`, `dpad`; acciones `-> funcao(item)`, `@tela`, `@back`, `@quit`, `@portrait`/`@landscape`/`@auto`; `on back/pause/resume/rotate/low_memory`. Runtime `oal_runtime.ofs` (núcleo de layout de `oll.ofs`, `canvas`/`raster`/`ttf`/`icons`) + `oal_android.ofs`; `oal_x11.ofs` es experimental. Doc: `docs/OAL_REFERENCE.md` (+ `en/`, `es/`); prueba: `ofs/tests/oal/run.sh`.
- **`icons.ofs`**: iconos `PLUGIN`, `SAVE`, `FOLDER`, `PLAY`, `HAMBURGER`, `GAMEPAD` y alias en `by_name` (`plugins`, `import`, `load`, `config`...).
- **stdlib**: nuevos `wav.ofs` (decodificador WAV PCM de 8/16 bits y Microsoft ADPCM) y `audio_android.ofs` (salida AAudio con el mezclador en el hilo de audio); `ttf.ofs` ganó texto en varias líneas (`ttf.wrap`, `ttf.draw_wrapped`); `icons.ofs` ganó iconos de interfaz (`AUTO`, `SKIP`, `EYE`, `ROTATE`, `TRASH`, `VOLUME`, `KEYBOARD`, `JOYSTICK`, `TABS` ...) y de motor (`WINDOWS`, `RENPY`, `UNITY`, `MOON`, `UNKNOWN`).

- **OAL v1**: widgets `image`, `canvas [full] draw= touch=` (área dibujada por la app, con toques por dedo), `tabs`/`tab`, `slider`, `toggle`, `progress`, `field`, `keyboard` (teclado en pantalla), bloques `if`/`else`; `item`/`card` con `image=`, `icon=` dinámico, `badge=`/`badge_icon=`; `text`/`empty` en varias líneas; etiquetas e iconos como expresiones; `fab.classe.icon`; esquinas `bottom_row`/`top_row`/`right_column`/`left_column` o expresión; eventos `on start` y `on frame`; `app` con `assets "carpeta"` e icono PNG copiado a `res/mipmap/`. Runtime: **multitoque por dedo**, caché de PNG, `oal.toast`, `set_animating`, `reset_to`/`replace`, `set_text_scale`, `set_overlay_scale`, `set_palette` (tema), copia a la ventana solo cuando algo cambia. Doc: `docs/OAL_REFERENCE.md` (+ `en/`, `es/`).
- **`android.ofs`**: multitoque (`touch_id`, `EV_POINTER_DOWN/UP`, `ptr_*`), auxiliares JNI (`jni_find_class`, `jni_string`, `jni_call_object`, `jni_call_void1`, `jni_static_bool`, `package_name`, `start_intent`), `is_external_storage_manager`/`open_all_files_settings` (`MANAGE_EXTERNAL_STORAGE`), **pantalla completa inmersiva** (`set_immersive`, reaplicada al recuperar el foco), dibujo en el área del recorte de la cámara (`set_cutout_short_edges`), `keep_screen_on`, `asset_read`, `redraw_needed`. La CLI enlaza con `-laaudio`. Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`android.ofs` — modo motor** (alojar SDL/Godot en la propia `NativeActivity`, sin Java en el APK): `release_window` (`Window.takeSurface(null)`/`takeInputQueue(null)` en `EV_CREATE`), `set_content_view`, `dex_load_class` (`DexClassLoader`, varios `.dex` separados por `:`), `jni_scall_cls`, `jni_take_error`/`jni_error`, `set_read_only`, `intent_extra`, `self_intent`, `restart_process` (reabre la activity en un proceso nuevo). Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`icons.ofs`**: 30 iconos nuevos (auto, saltar, historial, ojo/ocultar, girar, retrato, paisaje, papelera, editar, imagen, volumen, texto, paleta, ok, almacenamiento, motores `windows`/`renpy`/`unity`/`moon`/`unknown`, teclado, borrar, shift, pausa, joystick, espacio, flecha, tamaño, pestañas) y alias en `by_name`.

### Fixed — compilador

- **runtime**: `ofs_array_pop` ahora devuelve el elemento eliminado (antes devolvía basura/0 a quien usaba el valor).
- **driver (`attach`)**: la ruta de `attach {F:...}` se normaliza (`./`, `../`, barras duplicadas) antes de comprobar duplicados, así el mismo archivo ya no se incluye dos veces.
- **net**: `net.resolve` lee el `struct addrinfo` de bionic (Android), donde `ai_addr`/`ai_canonname` están en un orden distinto al de glibc.
- **llvmgen**: un `extern vein` definido en el propio módulo ya no se vuelve a declarar (`invalid redefinition of 'ofs_alloc'` en `magma.ofs` y en `test_magma_full`).

### Added — stack gráfico 100% OFS (base de Catalyst Browser)

- **`raster.ofs`**: rasterizador vectorial con antialiasing por acumulación de área (estilo font-rs): `move_to`/`line_to`/`quad_to`/`cubic_to`/`close`, rectángulos redondeados, círculos, cápsulas (trazos), arcos, anillos, y composición sobre el Canvas con alfa.
- **`ttf.ofs`**: lector TrueType (cmap 4/12, glifos simples y compuestos, hhea/hmtx) con UTF-8, caché de glifos, posicionamiento subpíxel (1/4 px), oscurecimiento de trazos, `width`, `ellipsize`, `draw_centered`. Texto real (Inter, Noto, DejaVu) con acentos.
- **`x11win.ofs`**: ventana X11 nativa en OFS puro (Xlib mediante `extern`): presentación del Canvas por `XPutImage`, eventos de teclado con texto UTF-8 y teclas muertas pt-BR (´ ` ^ ~ ¨ ç), ratón, rueda, redimensionado, cierre (`WM_DELETE_WINDOW`), cursores (flecha/mano/texto), icono de ventana (`_NET_WM_ICON`), `now_ms`/`sleep_ms`.
- **`icons.ofs`**: 20 iconos vectoriales de interfaz (atrás, adelante, recargar, inicio, +, cerrar, candado, info, estrella, menú, búsqueda, globo, descarga, historial, engranaje, perfil, detener, archivo, favorito, escudo) con caché por tamaño.
- **`hashmap.ofs`**: tabla hash entero→entero con direccionamiento abierto y crecimiento automático.

### Fixed — compilador (`ofscc`), verificado por bootstrap con punto fijo (vN.ll == vN+1.ll)

- **parser**: `*`, `-` o `&` al inicio de una nueva línea ahora inician un nuevo comando. Antes, `v = *p` seguido de `*p = 0` se convertía en `v = *p * p = 0`.
- **parser**: los operadores unarios se aplican a la expresión postfija completa — `!ns.fn(x)` es `!(ns.fn(x))`, no `(!ns).fn(x)` (generaba una llamada a `@fn` inexistente).
- **llvmgen**: los globales de `namespace` son accesibles desde fuera (`raster._acc`, `cfg.contador = ...`, `cfg.contador++`); antes generaban un GEP sobre `%unknown`.
- **llvmgen**: los globales con literal negativo (`forge x: stone = -1`) se emitían como `0`. Afectaba al propio compilador (`interpreter___ret_ref`).
- **typeck**: `ofs_array_get`/`ofs_array_pop`/`ofs_array_len`/`ofs_array_push`/`ofs_array_set` sin `extern` declarado ahora tienen tipo inferido de `Array<T>` (antes `unknown` → puntero → IR inválido).
- **canvas**: `_sin_deg`/`_cos_deg` con reducción de ángulo a [-π/2, π/2] y serie de 6 términos (un error de ~20% cerca de 180° deformaba los arcos).
- **dist**: `ofs/dist/ofscc`, `ofs/dist/ofscc.ll` y `ofs/dist/stdlib/` estaban desincronizados del fuente — el driver usaba un `canvas.ofs` antiguo sin `draw_shadow` (segfault en Catalyst) y un `ofscc` sin `stacksave` en los bucles. Regenerados desde el fuente.
- **runtime (`ofs_str_char_at`)**: llamaba a `strlen` en cada carácter (O(n²) en bucles sobre cadenas). Ahora guarda en caché (puntero, longitud) de la última cadena, validado por el terminador NUL. Bucle sobre 164 KB: 0,203 s → 0,014 s. Aplicado a mano en `ofs/dist/magma.ll` y `ofs/dist/magma_windows.ll` (que tienen ajustes manuales) y reflejado en `stdlib/runtime/facet.ofs`; `magma.o` regenerado.
- **typeck**: los builtins de cadenas sin `extern` (`ofs_str_len`, `ofs_str_char_at`, `ofs_str_eq`, `ofs_str_contains`, `ofs_str_concat`, `ofs_str_substr`, `ofs_stone_to_obsidian`) tienen tipo inferido (antes `unknown` → IR inválido en `forge n = ofs_str_len(s)`).
- **typeck/interpreter (`ofs run`)**: los globales de `namespace` se predeclaran con el nombre mangled y `ns.global` se reescribe a `ns__global` antes de los backends — desaparece la falsa advertencia "identificador desconocido" y `ofs run` pasa a leer/escribir esos globales. El intérprete también pasa a inicializar los globales declarados dentro de `namespace` (antes quedaban nulos incluso para el propio namespace).
- **bootstrap**: `ofs/bootstrap/*.ofs` sincronizado con `ofs/ofscc/` (era una foto antigua sin `interpreter`, `events`, `reporter`); los scripts apuntaban a `ofs/ofs/bootstrap/ofscc.ofs` (inexistente — `bootstrap-minimal.sh` fallaba en la Fase 2) y ahora usan `ofs/ofscc/ofscc.ofs`. `OFS_BOOTSTRAP_SELFHOST=1 bootstrap-minimal.sh --validate` pasa con determinismo validado.

- **driver (`attach {modulo}`)**: la forma corta documentada (`attach {canvas}`, `attach {terminal-colors}`) nunca cargaba el módulo — solo funcionaba `attach {F:archivo.ofs}`. Ahora resuelve `modulo.ofs` en la stdlib (guion → guion bajo), con prioridad sobre un archivo local del mismo nombre; vale para `build` y `run`.
- **lexer (literales hexadecimales)**: `0xFF`, `0x1A1A2E` iban sin procesar al LLVM IR (leídos como punto flotante → "floating point constant invalid") y no funcionaban en el intérprete. Ahora se convierten a decimal en el lexer; `0xFFFFFFFFFFFFFFFF == -1` como en C.
- **llvmgen (enteros pequeños)**: `u8`/`u16`/`u32`/`i8`/`i16`/`i32` se extienden a `i64` (zext/sext) en operaciones binarias y en `echo` — `(r as u32 << 16) | ...` generaba IR inválido y `echo(pixel: u32)` llamaba a `echo_obsidian` con un entero.
- **examples**: 28 de 33 compilan (antes 21). Quedan 3 exclusivos de Windows, `attach_local_lib.ofs` (biblioteca sin `main`) y `hybrid_fault_console.ofs` (`fault_count` sin implementación en llvmgen).
- **VS Code (1.0.10)**: autocompletado, hover y mapa de archivos con `fs`, `net`, `http`, `oll`, `ui`, `raster`, `ttf`, `x11win`, `icons`, `hashmap`; snippets `x11win-app` y `hashmap`; toolchain empaquetado (`bin/linux-x64`: `ofs`, `ofscc`, `magma.o`, stdlib) actualizado.
- **sitio/docs**: páginas de stdlib (PT/EN/ES) regeneradas por `build_site.ofs` con los nuevos módulos; `docs/en/STANDARD_LIBRARY.md` y `VISUAL_UI.md` (PT/EN) con el stack gráfico 100% OFS.

- **lexer (`\r` y `\t` en cadenas)**: el caso existía, pero usaba los literales `"\r"`/`"\t"`, que dependen del compilador anterior; como la semilla no los convertía, el error se perpetuaba en el bootstrap y `"\r\n"` generaba los bytes `\` `r`. Las cabeceras HTTP de `http.ofs`/`webserver.ofs` salían inválidas (los servidores respondían 400). Ahora los bytes se construyen por código.
- **llvmgen (bool en arrays)**: `ofs_array_set/push(a, i, x || y)` escribía un `i1` en un slot `i32` (IR inválido); el valor ahora se extiende.
- **llvmgen**: `ofs_str_char_at_known` ahora se declara automáticamente como las demás funciones de cadenas.
- **driver**: `attach {F:/ruta/absoluta.ofs}` acepta ruta absoluta.
- **net.ofs**: `net.resolve(host)` — DNS mediante `getaddrinfo` en OFS (`net.is_ipv4`).
- **Catalyst 3.0.0**: reescrito sobre el stack gráfico de OFS — interfaz estilo Chrome, pestañas con historial propio, omnibox editable, favoritos, menú, nuevo parser HTML/CSS, layout con salto de línea, flex, enlaces, desplazamiento, DNS y redirecciones HTTP.

- **net.ofs**: `net.recv_all(fd)` (recepción binaria segura, `net.last_len`), `net.set_timeout` y `net.timeout_s` (15 s por defecto en `tcp_connect`; antes un servidor mudo bloqueaba el programa para siempre).
- **Catalyst 3.1.0**: historial y descargas persistentes en `~/.catalyst` / `~/Downloads` (descargas binarias reales), sistema de plugins `.cai` (estilos, bloqueo, redirección, búsqueda, páginas `ofs://ext/`, botones, atajos, página de inicio), página `ofs://plugins`, Google como buscador predeterminado, icono de cristal (`assets/catalyst.svg`).

- **llvmgen (`&&` / `||`)**: el código nativo evaluaba siempre ambos lados (sin cortocircuito); `i >= 0 && arr[i]` leía fuera del array. Ahora el lado derecho solo se ejecuta cuando hace falta, como en el intérprete y en C.
- **parser (sombreado)**: los parámetros y las variables locales de funciones dentro de un `namespace` se renombraban al global homónimo (`forge bg = ...` leía y sobrescribía `ns__bg`). Ahora las locales sombrean a los globales.
- **stdlib**: `icons.by_name(nome)`.
- **Catalyst 3.2.0**: configuración rediseñada (barra lateral estilo Chrome, búsqueda estilo Firefox, tarjetas, interruptores, opciones y botones con iconos), tema claro/oscuro, tamaño de fuente, barra de favoritos opcional, idiomas pt/en/es, elección del motor de búsqueda, nueva pestaña con caja de búsqueda, formularios (`<input>`, `<button>`, envío GET) y la etiqueta `<icon name>` en las páginas.

- **Catalyst 3.3.0**: Catalyst Shield (bloqueo nativo de anuncios/rastreadores: red, cosmético estilo EasyList, heurística, filtros del usuario, excepciones por sitio, contador y panel en la omnibox), Visión Esencia (páginas que dependen de JavaScript mostradas a partir de JSON-LD, `__NEXT_DATA__`, OpenGraph y enlaces, sin ejecutar scripts), 6 colores de acento, tema dinámico mediante `theme-color`, familias tipográficas (Inter, Noto Sans, DejaVu, Serif), favoritos persistentes con gestor `ofs://bookmarks`.

- **stdlib `tls.ofs`**: HTTPS mediante el OpenSSL del sistema (SNI, verificación de certificado y de nombre); enlazar con `OFS_LINK_LIBS="-lssl -lcrypto"`.
- **stdlib `png.ofs`**: decodificador PNG 100% OFS con inflate/zlib propio (gris, RGB, paleta de 1–8 bits, alfa); decodificación idéntica píxel a píxel en las pruebas; `draw`, `draw_cover`, `draw_region`.
- **driver `ofs`**: variable `OFS_LINK_LIBS` para bibliotecas extra del sistema en el enlace.
- **stdlib `x11win.now_ms`**: funciona sin ventana abierta (antes se bloqueaba en modo headless).
- **CI**: el runner `macos-14` fue retirado por GitHub ("configuration 'macos-14-arm64-us-default' is not supported"); `build.yml` y `release.yml` pasan a usar `macos-latest`.
- **Catalyst 3.4.0**: HTTPS, HTTP/1.1 con chunked, CSS externo con caché, `@media`/`@supports`, cascada indexada por selector (G1: CSS de 40 ms), parser HTML 20× más rápido en páginas con JS inline, perfilador `CATALYST_PROFILE=1`, salto de palabras largas, `flex-shrink`, usuarios con exportar/importar (`.catprofile`), colores libres de acento y fondo, papel tapiz PNG/degradado en la nueva pestaña.

### Known issues

- Un global de tipo `monolith` (`forge cv: Canvas` en ámbito de namespace) reserva solo un puntero; asignar la estructura completa corrompe la memoria. Use una variable local o páselo por parámetro.
- `stdlib/runtime/frame.ofs` (la ventana de `magma.o`) es un stub; use `x11win.ofs` para ventanas reales.

### Added

- **Reporter Fases 2–5 (ofscc)**:
  - **Fase 2 — i18n**: catálogo integrado en/pt/es con detección automática de locale (`OFS_LANG` > `LANG` > `en`) y TOML espejo en `ofs/ofscc/locale/` para traductores y CI de paridad.
  - **Fase 3 — Reporter Fancy**: verbos alineados en columna fija, símbolos ANSI, colores con degradación automática (`NO_COLOR` / `TERM=dumb`).
  - **Fase 4 — animación**: spinner de un solo hilo entre etapas, `\r` + borrado de línea, desactivable con `OFS_ANIM=0`.
  - **Fase 5 — Json NDJSON**: eventos extra (`locale`, `msg_key` + `args[]`, `duration_ms_total`) y stub de salida `twin` en NDJSON.
- **Archivos golden de CI**: el flujo `golden.yml` vuelve a arrancar el compilador (bootstrap) y compara las salidas Plain/Fancy/Json y de locale contra el binario recién generado.

### Added

- **canvas (capa de pintura)**: mezcla alfa ARGB (`argb`, `blend_pixel`), antialiasing por SDF de 1 px (`fill_rounded_rect_aa`, `stroke_rounded_rect_aa`, `fill_circle_aa`, `stroke_arc`), pila de recorte rectangular (`push_clip`/`pop_clip`/`clear_clips`), sombra suave en capas (`draw_shadow`) y degradado vertical (`fill_gradient_v`). `set_pixel` respeta el recorte y normaliza los colores ARGB.
- **OLL**: constantes con nombre `OLL_WINDOW…OLL_PROGRESS`, `tabs` ahora usa layout horizontal, `stack`/`container` superponen a sus hijos, campo `progress: stone` propio en `OllNode` (`value:`/`progress:`), barras de progreso dibujadas de verdad (pista + relleno AA), render con bordes redondeados antialiased y sombra suave mediante `elevation`, y colores `#RRGGBBAA` con canal alfa.
- **CI**: golden de render (`tests/render/run.sh`) compara el PPM de la escena (`attach {canvas}` + `attach {oll}`) bit a bit en el job de Linux.

### Fixed

- **llvmgen**: la constante entera `0` en un global con tipo puntero (p. ej. `forge x: Array<T> = []`) emitía `global ptr 0`, rechazado por llc — ahora emite `global ptr null`.
- **llvmgen (`emit_global_init`)**: los globales con tipo genérico `Array<T>` nunca pasaban la prueba `ofs_str_eq(gt, "Array")`, así que el buffer interno no se reservaba en `__ofs_init_globals` y cada `ofs_array_push` era un no-op (el parser/lexer del compilador autohospedado perdía el estado). Ahora se reconoce el prefijo `Array<` y se inicializan los elementos literales. Corrige el bootstrap v3→v4 y la compilación nativa de `installer_wizard_linux.ofs` en el release.
- **llvmgen (bucles)**: cada iteración de `while`/`cycle` ahora envuelve el cuerpo con `llvm.stacksave`/`llvm.stackrestore` — las allocas de variables locales al cuerpo ya no se acumulan en la pila en compilaciones sin optimizar (`llc -O0`). Corrige el desbordamiento de pila al renderizar rectángulos grandes en el Canvas (p. ej. Catalyst Browser) y en cualquier bucle con miles de iteraciones.
- **cli (`ofs run --native`)**: la salida del reporter de compilación se redirige a stderr, dejando limpia la stdout del programa (paridad con `ofs run` interpretado).
- **tests/golden**: el caso Fancy ANSI neutraliza explícitamente `NO_COLOR`/`OFS_LANG`, que se filtraban desde las variables del paso de CI; el bootstrap de la semilla vuelve a generar IR válido (82 buffers de arrays globales restaurados).
- **bootstrap**: corregidos `ofs_str_substr` sin terminación NUL, el conteo de límites de `attach {F:...}` y los tamaños de asignación de `monolith`.
- **portabilidad**: `snprintf` y `ofs_stone_to_obsidian` reescritos en OFS puro; `crystal` se formatea como `%.15g` con sufijo `.0` (paridad).
- **CI**: `clang -no-pie` (Linux) y `-Wl,-no_pie` (macOS) al enlazar `ofscc.ll` generado por llc non-PIE; `-Wl,/force:multiple` (Windows).

### Changed

- **Licencia v1.0.151**: adopción de **Apache-2.0** (`LICENSE`, `docs/legal/LICENSE`) y **Política de marca** (`TRADEMARK.md`).
- **`docs/pt/STATUS_REPORT.md`** movido a `src/archive/STATUS_REPORT.md`; el sitio apunta solo al CHANGELOG.

### Self-Hosted Compiler — Hitos 5–6 (Fixed)

- **Hito 5**: el typechecker ya no se queda sin memoria en rutas profundas del AST — las funciones de acceso frecuentes se extrajeron para mantener acotada la presión de pila durante los recorridos de diagnóstico.
- **Hito 6a (bucles de mina)**: las sentencias `anchor` diferidas se emitían al salir del ámbito en orden FIFO, rompiendo la semántica tipo `defer`. El generador LLVM ahora recorre la pila de anchors en orden inverso (LIFO) para que el anchor registrado más recientemente se ejecute primero, como en las convenciones de Go/Zig.
- **Hito 6b (assay / strata)**: las variantes de `strata` no tenían representación de objeto, lo que producía `icmp eq i64` inválidos contra cargas `ptr` y símbolos indefinidos al llamar constructores como `Crack("boom")`. Ahora las variantes son etiquetas globales `i64` registradas en `_variant_names`/`_variant_tags`, y los constructores de variantes se reducen a la constante de la etiqueta.
- **Codegen**: las cargas de elementos de `Array<T>` ahora infieren el tipo escalar correcto (`ptr` para `Array<obsidian>`, `double` para `Array<crystal>`, `i1` para `Array<bool>`), evitando patrones inválidos `call i64 @ofs_str_eq(ptr %x)` tras leer de un slot de tipo stone.
- **Typeck**: `is_variant_name` se restringió a PascalCase estricto (empieza en mayúscula, contiene al menos una minúscula, sin guiones bajos). Así `EXEC_OK`, `NK_CORE_DECL` y otras constantes SCREAMING_SNAKE no se tipan como variantes (lo que antes forzaba una alloca `ptr` y corrompía el código posterior).
- **Typeck / Codegen**: `type_node_name` ahora conserva la grafía genérica completa (`Array<obsidian>` en lugar de `Array` a secas), lo que permite a los consumidores posteriores (collect_globals, emisión de VAR_DECL, indexación de arrays) elegir el tipo de valor correcto.

### Self-Hosted Compiler — Hitos 5–6 (Validated)

- `ofs/tests/interpreter/10_geological_flow.ofs` → imprime `1 2 3 4 5 40 30 8 50 7 20 10` (orden LIFO exacto de los anchors entre ámbitos anidados y bucles).
- `ofs/tests/interpreter/11_assay_basic.ofs` → imprime `20`.
- `ofs/tests/interpreter/12_outcome_lode.ofs` → imprime `7` y `2` (variantes de strata usadas en `assay`).
- `ofs/tests/interpreter/13_question_propagation.ofs` → imprime `0` y `1` (semántica básica de propagación con `?`).

## [Unreleased — track 1 & low-level]
### Added
- Actualización del lenguaje Track 1 documentada y disponible en el compilador: enteros pequeños (`u8`, `u16`, `u32`, `u64`, `i8`, `i32`), `impl`, namespaces, valores de función/lambdas y el puente de runtime `window`.
- Módulo de biblioteca estándar `window.ofs` y entrada de paquete `window` para el acceso nativo a ventana/entrada.
- Módulo de biblioteca estándar `canvas.ofs` y entrada de paquete `canvas` para dibujo en búfer de píxeles sobre `window`.
- Gramática, snippets, documentación de hover y README de la extensión de VS Code actualizados para cubrir la sintaxis de Track 1 y el flujo canvas/window.
- Nuevo intrínseco `fault_unreachable()`: marca la ruta de código actual como inalcanzable; se reduce a `llvm.trap` seguido de la instrucción `unreachable` de LLVM, permitiendo que el optimizador elimine ramas muertas.
- Nuevo intrínseco `fault_memcpy(dst, src, len)`: se reduce a `llvm.memcpy` para copias masivas de memoria dentro de bloques `fracture`/`abyss`/`bedrock`.
- Nuevo intrínseco `fault_memset(dst, val, len)`: se reduce a `llvm.memset` para inicialización masiva de memoria dentro de bloques de bajo nivel.
- Sintaxis variádica `...` en las declaraciones `extern vein`: `extern vein printf(fmt: obsidian, ...) -> stone` ahora compila correctamente. Se añadió el token `ELLIPSIS` (`...`) al lexer y al parser.
- Implementados `ofs_webserver_serve_once` y `ofs_webserver_serve_forever` en el runtime (sockets POSIX en Linux/macOS; Winsock en Windows). Antes estaban declarados en la cabecera pero sin implementación, lo que causaba errores de enlace en cualquier programa que los llamara.

### Changed
- La generación de código de la sentencia `match` ahora está completa. Antes solo se generaba la rama `default`; todas las ramas `case` se compilan ahora como una cadena de instrucciones de comparación y salto. Las ramas de cadenas usan `ofs_str_eq`, las numéricas comparación de enteros/flotantes.
- El ensamblador en línea (`asm "..."`) ahora se reduce correctamente a `InlineAsm` de LLVM. Antes existía el manejador `gen_inline_asm`, pero nunca lo llamaba `gen_expr`, así que todas las sentencias `asm` se descartaban en silencio. Los operandos de entrada ahora se reenvían con restricciones de registro por defecto.
- El tipo del símbolo `fault_step` en la tabla de símbolos integrada se corrigió de `stone` a `*stone` (shard de stone), coincidiendo con lo que ya devolvía `check_call` en los puntos de llamada.
- `register_builtin_symbols` reescrito para mayor claridad: cada intrínseco ahora tiene su tipo de retorno exacto registrado en una tabla, en lugar de un `stone` genérico por defecto.

### Fixed
- El actualizador de Windows ahora resuelve la última etiqueta de release de forma más robusta, siguiendo redirecciones y recurriendo a la API de GitHub cuando hace falta.
- **Crítico**: la igualdad (`==`) y desigualdad (`!=`) de valores `obsidian` ahora usan `ofs_str_eq` (comparación de contenido). Antes comparaban direcciones de puntero, por lo que dos literales de cadena con el mismo contenido podían resultar distintos.
- **Crítico**: las expresiones `asm "..."` nunca se reducían a IR (faltaba el caso de despacho en `gen_expr`). Se corrigió añadiendo la rama `InlineAsmExpr` en `gen_expr` y en `check_expr` del analizador semántico.
- La comprobación semántica de una función `void` que devuelve un valor ahora lanza un error apropiado (`void function cannot return a value`) en lugar de generar en silencio IR inválido que falla en los verificadores de LLVM.
- `gen_return` ahora tiene una protección a nivel de codegen: si una función `void` llegara a pasar el análisis semántico con una expresión de retorno, codegen evalúa la expresión por sus efectos y emite `ret void`, evitando un fallo del verificador de LLVM.
- Corregido `examples/baremetal_minimal.ofs`: `vein main()` (void, sin entrada core) con `return 42` se sustituyó por una estructura apropiada de `core main()` + función auxiliar.
- `gen_inline_asm` antes ignoraba por completo `inputs` (cadena de restricciones vacía) y usaba solo el primer nombre de salida como restricción. Ahora construye la cadena de restricciones a partir de las salidas, restricciones `"r"` por entrada y secciones de clobber.

### Added
- Nuevo comando `ofs asm <file.ofs>` para emitir ensamblador nativo del destino desde el backend LLVM actual.
- Documento de hoja de ruta de bajo nivel centrado en la coexistencia nativa de OFS entre código de alto y bajo nivel en el mismo programa.
- Módulo de biblioteca estándar `bedrock` con auxiliares de celdas de heap de primer nivel OFS para el manejo manual de estado.
- Comando de la extensión de VS Code para emitir ensamblador nativo desde el archivo OFS activo.
- Documentación de dirección del lenguaje ampliada, que cubre los objetivos de bajo nivel nativos de OFS y la hoja de ruta de interoperabilidad externa.
- Nuevo bloque tipado de bajo nivel `bedrock { ... }` en el lenguaje.
- Nueva forma de declaración `rift vein` para los límites de interoperabilidad externa nativos de OFS.
- Nuevos intrínsecos `fault_*` para operaciones de bajo nivel parecidas a las de máquina, con nombres nativos de OFS.
- Nuevo intrínseco `fault_step` para el avance tipado de punteros.
- Nuevos auxiliares `bedrock_region_*` para regiones de almacenamiento explícitas de bajo nivel.
- Nuevo módulo `rift.ofs` con envoltorios nativos de OFS alrededor de los límites de runtime externo.
- Nuevos intrínsecos `fault_cut` y `fault_patch` para extracción y reemplazo de campos.
- Nuevos auxiliares `bedrock_view_*` para vistas de bajo nivel sobre regiones.
- Nuevos intrínsecos `fault_fence` y `fault_trap` para ganchos de barrera/trampa a nivel de máquina.
- Nuevo intrínseco `fault_prefetch` y auxiliar `bedrock_prefetch` para la preparación de punteros con caché en código OFS de bajo nivel.
- Nuevos auxiliares de carriles como `bedrock_lane8_get` y `bedrock_lane8_set`.
- Nuevos auxiliares de carriles sensibles al endianness como `bedrock_lane16_le_get`, `bedrock_lane16_be_get`, `bedrock_lane32_le_set` y `bedrock_lane32_be_set`.
- Nuevo módulo `bedrock_packet.ofs` para vistas de paquete/cabecera sobre regiones de bajo nivel.
- Nuevos auxiliares de paquete para ventanas de cabecera sensibles al endianness, como `bedrock_packet_opcode_be16` y `bedrock_packet_tail_le16`.
- Nuevos metadatos `bind`/`abi` en las declaraciones `rift vein` y `extern vein` para límites de interoperabilidad más explícitos.
- Nuevo soporte de `layout native|packed|c` en las declaraciones `monolith`.
## [1.2.0] - 2026-04-13 — Compilador C++ eliminado

### Hito principal: implementación puramente OFS

**El código fuente del compilador C++ se eliminó del repositorio. El lenguaje ahora es 100% self-hosted.**

Toda la implementación del lenguaje y el pipeline de compilación usan únicamente OFS.

### Removed

- `ofs/src/` - Código fuente heredado del compilador C++ (main.cpp, lexer, parser, codegen, semantic, runtime, ast)
- `ofs/CMakeLists.txt` - configuración de compilación CMake
- Todas las dependencias de C++ del código base

### Estructura del repositorio (simplificada)

```
ofs/
  ├── ofscc/           # Compilador de OFS escrito en OFS (~4500 LOC)
  ├── stdlib/          # Biblioteca estándar de OFS
  ├── examples/        # Programas de ejemplo
  ├── tests/           # Suite de pruebas
  └── docs/            # Documentación
```

### Notas

- El compilador se distribuye en los releases como el binario `ofs`
- Instalación para usuarios: `sudo mv ofs/bin/ofscc /usr/local/bin/ofs`
- Arranque del lenguaje: `bash ofs/bootstrap/scripts/bootstrap-minimal.sh`
- No se necesita runtime ni compilador de C++ para compilar OFS

---


## [1.1.1] - 2024-12-XX — Releases automatizados solo nativos

### Hito principal: automatización de CI/CD y cero dependencias de C++

**¡Pipeline de automatización completo! Los releases se generan en ~30 segundos usando solo el compilador nativo de OFS.**

### Added - CI/CD y automatización de releases

- **Flujo de GitHub Actions** (`.github/workflows/release-native.yml`):
  - Trabajos multiplataforma: Linux, macOS, Windows
  - Disparadores automáticos: etiquetas Git (`v*`) + `workflow_dispatch` manual
  - Scripts de release por plataforma (solo nativos, sin paso de compilación C++)
  - Integración automática de build de la extensión de VS Code
  - Checksums (SHA256) + metadatos de versión generados automáticamente

- **Scripts de bootstrap** (`ofs/bootstrap/scripts/`):
  - `bootstrap-minimal.sh`: recompilación del compilador solo nativo (~2 s, determinista)
  - `release-native-only.sh`: empaquetado de release Linux/macOS (~5 s)
  - `release-native-only-windows.ps1`: empaquetado de release Windows (~5 s)
  - Validación de determinismo integrada (compila dos veces, verifica que los binarios son idénticos)

- **Actualizaciones de documentación**:
  - `docs/GETTING_STARTED.md` — Reescritura completa para el compilador nativo
  - `docs/BOOTSTRAP.md` — Actualizado con el flujo de bootstrap-minimal.sh
  - `ofs/docs/README_BAREMETAL.md` — Instrucciones del compilador nativo
  - `ofs/docs/BAREMETAL_PROFILE.md` — Instrucciones del compilador nativo
  - `README.md` — Todos los comandos actualizados de `ofs build` al enfoque nativo

- **Extensión de VS Code** (v1.0.8):
  - Nombre visible actualizado: "Obsidian Fault Script (Native)"
  - Destacados: "(C++-free)" y "self-hosted native compiler"
  - Detección automática del compilador nativo en `ofs/dist/ofscc`

### Performance Improvements

- **Generación de release**: 5-15 minutos → ~30 segundos (¡300x más rápido!)
- **Verificación de bootstrap**: comprobación completa de determinismo en 2-5 segundos
- **Tiempo total de CI/CD**: 15+ minutos → ~30 segundos

### Removed

- Paso de compilación de C++ del pipeline de release
- Dependencias de LLVM/Clang en CI/CD
- Requisitos de compilación CMake para los releases
- Referencias al comando `ofs` antiguo (sustituidas por el enfoque nativo)

### Technical Details

**Nuevo pipeline de release:**
```
Etiqueta Git → GitHub Actions → (bootstrap-minimal en paralelo para Linux/macOS/Windows)
→ (scripts de release por plataforma) → Artefactos consolidados + GitHub Release
```

**Cero dependencias:**
- No se necesita compilador de C++ para los releases
- No se requiere CMake
- Solo Bash + GCC/Clang nativos

---


## [1.1.0] - 2026-04-12 — Compilador autohospedado

### Hito principal: el compilador de OFS es self-hosting

**¡El compilador de OFS ahora está escrito enteramente en OFS!**

Tras implementar un pipeline de compilación completo en OFS puro (lexer, parser, verificador de tipos, generador de código), el lenguaje alcanzó un hito crítico: puede compilarse a sí mismo. Es el mismo logro que Go (2015), Rust (2011) y C (1972).

### Added - Compilador autohospedado

- **`ofs/ofscc/`** — Compilador completo de OFS escrito en OFS (~4.500 LOC, 13 archivos)
  - `chars.ofs` — Constantes ASCII y clasificación de caracteres
  - `tokens.ofs` — Tipos de token (más de 80 tipos) + búsqueda de palabras clave
  - `lexer.ofs` — Analizador léxico (tokenizador)
  - `nodes.ofs` — Tipos de nodo del AST (más de 60)
  - `ast.ofs` — Pool del AST + gestión de nodos
  - `symbols.ofs` — Definiciones de la tabla de símbolos
  - `parser.ofs` — Descenso recursivo + Pratt parser
  - `typeck.ofs` — Verificador de tipos con pila de ámbitos
  - `codegen.ofs` — Generador de código C
  - `fileio.ofs` — E/S de archivos + declaraciones FFI
  - `ofscc.ofs` — Driver principal (pipeline de 6 fases)
  - Archivos de prueba: `test_lexer_units.ofs`, `test_lexer_parser.ofs`
  - Script de bootstrap: `test_bootstrap.sh`

- **Verificación del bootstrap**:
  - `ofs build ofs/ofscc/ofscc.ofs -o ofscc_v1` (C++ → OFS)
  - `./ofscc_v1 ofs/ofscc/ofscc.ofs -o ofscc_v2` (OFS → OFS pasada 1)
  - `./ofscc_v2 ofs/ofscc/ofscc.ofs -o ofscc_v3` (OFS → OFS pasada 2)
  - Cuando `ofscc_v2 === ofscc_v3`, el compilador de C++ pasa a ser opcional

- **Documentación**:
  - `docs/BOOTSTRAP.md` — Guía completa de bootstrap (paso a paso)
  - `docs/COMPILER_ARCHITECTURE.md` — Internals del compilador (fases, estructuras de datos)
  - `ofs/ofscc/README.md` — README del proyecto del compilador + instrucciones de pruebas

### Changed

- **El compilador C++ ahora está marcado como heredado**
  - `src/` se mantiene por compatibilidad de compilación
  - Las versiones futuras podrían eliminar C++ por completo
  - Todo el desarrollo nuevo usa el compilador OFS

- **Sistema de compilación**:
  - `ofs build` sigue disponible para el bootstrap
  - Nueva ruta: `ofscc input.ofs -o output`
  - Ambos compiladores funcionan en paralelo (por ahora)

### Added - Incremento de implementación Fase B (2026-04-12)

- **Mejoras de Parser/Verificador de tipos/Codegen en `ofs/ofscc/`**
  - Parseo de `tremor/catch` y bloque de codegen rebajado
  - Parseo de `monolith` + emisión de struct C
  - Parseo de `impl` + aplanado de métodos (`Type__method`)
  - Parseo de `namespace` + emisión de miembros anidados
  - Parseo de `strata` + base de codegen de etiquetas de enum

- **Puente CLI para `ofscc`**
  - `OFSCC_INPUT`, `OFSCC_OUTPUT`, `OFSCC_C_OUT`, `OFSCC_MODE`, `OFSCC_OPT`
  - soporte para los niveles de optimización `-O0`, `-O2`, `-O3`

- **Expansión de CI/CD**
  - `build.yml` ahora incluye build de macOS
  - corregido el comando stat de determinismo en Linux (`stat -c%s`)
  - la instalación de LLVM en Windows ya no fija una versión exacta de Chocolatey

- **Flujo de release autohospedado (preparación Fase D/E)**
  - `.github/workflows/selfhosted-release.yml`
  - descarga el compilador de bootstrap desde Releases
  - compila `ofscc.ofs` y genera los activos del instalador con las herramientas de OFS

- **Actualización de la extensión de VS Code**
  - detecta automáticamente los binarios autohospedados (`ofscc`, `ofscc_v2`) en el workspace
  - el comando de ejecución se adapta cuando el compilador es `ofscc`

### Technical Details

**Arquitectura del compilador**:
- **Fase 1: Lexer** — Tokeniza el código fuente (80 tipos de token)
- **Fase 2: Parser** — Descenso recursivo + precedencia Pratt
- **Fase 3: Verificador de tipos** — Pila de ámbitos + inferencia de tipos
- **Fase 4: Codegen** — Emite código C válido
- **Fase 5: Compilación C** — Invoca `gcc -O2`
- **Fase 6: Salida** — Ejecutable nativo

**Características soportadas**:
- Todos los tipos primitivos (stone, crystal, obsidian, bool, u8-u64, i32)
- Funciones, variables, constantes
- Arrays, monoliths (structs)
- Control de flujo (if/else, while, cycle, match, break, continue, return)
- Operadores (aritméticos, lógicos, a nivel de bits, comparación)
- Literales de cadena con secuencias de escape
- Comentarios (//, /* */)
-  Inferencia de tipos (básica)
-  Mensajes de error (simples)

**Limitaciones (abordadas en v1.2)**:
- Análisis de argumentos de línea de comandos
- impl/namespace/strata (solo parseo)
- Recuperación completa de errores
- Diagnósticos más allá de stderr

### Performance

| Fase | Tiempo |
|---|---|
| Lexer | <1ms |
| Parser | ~10ms |
| Verificación de tipos | ~5ms |
| Codegen | ~10ms |
| GCC | ~100ms |
| **Total** | ~150ms |

### Files Changed

```
Creados:
  docs/BOOTSTRAP.md
  docs/COMPILER_ARCHITECTURE.md
  ofs/ofscc/*.ofs (13 archivos)
  ofs/ofscc/*.sh (scripts de prueba)
  ofs/ofscc/README.md

Modificados:
  (Actualizado abajo en la sección "Changed")
```

### Next Steps (v1.2)

- [ ] Implementar el análisis de argumentos de línea de comandos
- [ ] Añadir soporte completo de impl/namespace/strata
- [ ] Mejorar los mensajes de error con línea/columna
- [ ] Optimizar el código C generado
- [ ] Portar a Linux/macOS/Windows
- [ ] Extensión de VS Code usando ofscc

### Breaking Changes

Ninguno. El compilador C++ sigue siendo el predeterminado. Optar por el compilador OFS:

```bash
# Antiguo (sigue funcionando)
ofs build input.ofs -o output

# Nuevo (opt-in)
./ofscc input.ofs -o output
```

---



## [1.0.151] - 2026-10-01 — Licencia Apache-2.0 y política de marca

### Changed

- Licencia actualizada a **Apache-2.0** (Apache License, Version 2.0), alineando OFS con los principales lenguajes de sistemas (Rust/LLVM), con protección explícita de patentes y requisitos de atribución.
- Se añadió la **Política de marca** (`TRADEMARK.md`), que protege los nombres oficiales del proyecto ("Obsidian Fault Script", "OFS") y la marca frente a reutilizaciones comerciales no autorizadas y bifurcaciones confusas.

## [1.0.148] - 2026-09-30 — Backend de intérprete híbrido y pruebas diferenciales

### Added

- **Backend de intérprete AST (`interpreter.ofs`)**: OFS es ahora un lenguaje híbrido real. Ejecutar `ofs <file.ofs>` o `ofs run <file.ofs>` evalúa directamente el AST tipado sin invocar las fases de LLVM, Clang o el linker, ofreciendo ejecución en sub-milisegundos para scripting y prototipado.
- **Value Monolith y heap dinámico**: soporte completo en runtime para primitivos (`stone`, `crystal`, `obsidian`, `bool`), manejadores para `Array<T>`, structs `monolith` en heap con semántica de copia por valor, y punteros con la tabla `Location`.
- **Ámbito lexico de marcos de llamada**: seguimiento de la base del marco (`_current_frame_base` y `_globals_count`) que garantiza que las variables locales de las funciones llamadoras nunca se filtren ni oculten las declaraciones globales de las funciones llamadas.
- **Despacho de métodos mediante `impl`**: soporte para métodos declarados en `impl Type { vein method(self: Type) ... }` llamados directamente sobre instancias (`instance.method()`).
- **Suite de pruebas diferenciales**: ejecutor automático `ofs/tests/interpreter/test_differential.sh` con 9 suites de prueba de extremo a extremo que verifican la equivalencia 1 a 1 de la salida entre el modo interpretado y los builds nativos de LLVM.
- **Integración CI**: validación de pruebas diferenciales añadida a los flujos de GitHub Actions en Linux y macOS.

### Changed

- `ofs run <file.ofs>` ejecuta por defecto de forma interpretada e instantánea; `ofs run --native <file.ofs>` está disponible para compilación temporal + ejecución.
- El ejecutor de PowerShell para Windows `src/packaging/windows/ofs.ps1` se actualizó con el modo interpretado y el flag `--native` para la paridad completa entre Linux, macOS y Windows.

---


## [1.0.101] - 2026-05-31 — Endurecimiento de los instaladores nativos

### Fixed

- Corregido el manejo de punteros opacos de LLVM 14 en CI y en los builds de release.
- Corregido el comportamiento del wrapper de Bash 3/macOS cuando los flags de LLVM IR están vacíos.
- Corregidas las comprobaciones de ejemplos para que las rutas relativas de `attach {F:...}` se ejecuten desde el directorio de cada ejemplo.
- Corregida la colisión de empaquetado del release de Windows usando un directorio de staging dedicado `windows-dist`.

### Release

- La automatización del release ahora produce instaladores nativos para Debian/Ubuntu, Fedora, Arch, macOS y Windows.
- El empaquetado de la extensión de VS Code se incluye en los activos del release.
- El CI de Windows valida el binario del compilador nativo y el paquete del instalador; Linux/macOS siguen ejecutando las pruebas de humo completas de ejemplos y stdlib.

---


## [1.0.3] - 2026-04-01
### Added
- Nuevas palabras clave: `match`, `case`, `default`, `const`, `strata`, `tremor`, `catch`, `throw`.
- Nuevos operadores: `<<`, `>>`, `%=`.
- Soporte de operadores a nivel de bits en expresiones binarias (`&`, `|`, `^`, `<<`, `>>`).
- Nuevos nodos del AST para:
  - Pattern matching (`MatchStmt`, `MatchArm`)
  - Variables inmutables (`ConstStmt`)
  - Enumeraciones (`StrataDecl`)
  - Manejo de errores (`TremorStmt`, `ThrowStmt`)

### Changed
- El parser reconoce ahora `strata`, `const`, `match/case/default`, `tremor/catch`, `throw`.
- Analizador semántico con stubs y validación básica para las nuevas construcciones.
- Stubs de codegen para las nuevas construcciones y soporte de expresiones de bits/desplazamiento.
- Pruebas de lexer y parser ampliadas para los nuevos tokens y la nueva sintaxis.
- CI/CD de release mejorado para Linux/Windows/macOS con mejor detección de LLVM.

### Fixed
- Flujo de Windows: ya no falla cuando hay una versión más nueva de LLVM instalada y se intenta un downgrade.
- Flujo de Linux: `LLVM_DIR` ahora se fija explícitamente para evitar tomar una versión antigua de LLVM del runner.
- CMake: el backend de LLVM se elige según la arquitectura (x86_64 vs arm64).
- Codegen: compatibilidad con LLVM 15/17+ para `Reloc::Model` (`llvm::Optional` vs `std::optional`).


## [1.0.2] - 2026-04-01
### Added
- Pipeline de release automatizado con binarios para Linux, Windows y macOS.


## [1.0.1] - 2026-04-01
### Changed
- README simplificado para una instalación y uso rápidos.


## [1.0.0] - 2026-04-01
### Added
- Primera versión estable del lenguaje OFS (lexer, parser, análisis semántico, codegen LLVM, runtime y ejemplos).
