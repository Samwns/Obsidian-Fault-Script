# Referencia OAL (v1)

OAL (**Obsidian AnyVisual Language**, `.oal`): un lenguaje visual para cualquier plataforma. Describe la interfaz de una app OFS (pantallas, estilos, acciones, animación y ciclo de vida) y corre en Android, Linux, macOS y Windows con el mismo archivo; en Android, el bloque `app` también genera el manifiesto. La lógica sigue en `.ofs`. Es hermana de ODL (documento → HTML) y de OES (estilo → CSS), y está absorbiendo la OLL (UI de escritorio) en un solo motor. Hasta la versión 3.0 el nombre era "Obsidian Android Language"; la sigla y los archivos no cambiaron.

```
app.oal ──oalc──► AndroidManifest.xml
                └► app_oal.ofs ──ofscc (aarch64)──► libapp.so ──► APK
```

- Compilador: `ofs/tools/oalc.ofs` (`OALC_INPUT`, `OALC_OUT_DIR`, `OALC_TARGET=android|desktop`).
- Runtime: `ofs/stdlib/oal_runtime.ofs` (núcleo neutro) + `oal_android.ofs` (backend). El usuario no importa la OAL: el archivo generado ya enlaza el runtime y `android.ofs`.
- Build: `ofs build --target android app.oal [-o app.apk] [--install] [--serial ID]` (ver [ANDROID.md](ANDROID.md)).

---

## Ejemplo

```oal
// lógica en OFS: las dos formas de abajo tienen el mismo efecto
use "biblioteca.ofs"
// attach {F:biblioteca.ofs}

app "M.O.O.N" "com.fixedseat.moon"
  version "0.1.0"
  orientation any
  permission internet

style button.primario
  fill #8b6cff
  ink #101020
  curve 24
  pressed fill #5f45c8
  pressed ink #ffffff

screen biblioteca
  bar "M.O.O.N"
    button.icon "plugins" -> abrir_plugins
  title "Biblioteca"
  text biblioteca.resumen()
  button.primario "Importar juego" icon=import -> importar
  list juegos from biblioteca.juegos
    item title=item.nombre sub=item.motor -> abrir_juego(item)
    empty "Aún no hay juegos."

screen plugins
  bar "Plugins"
    button.icon "back" -> @back
  list from biblioteca.plugins
    item title=item.nombre sub=item.estado
    empty "Ningún plugin registrado."

on back -> volver
on pause -> quick_save
```

```ofs
// biblioteca.ofs
namespace biblioteca {
    vein juegos_count() -> ingot { return 0; }
    vein juegos_nombre(i: ingot) -> rune { return ""; }
    vein juegos_motor(i: ingot) -> rune { return ""; }
    vein resumen() -> rune { return "0 juegos instalados"; }
}
vein abrir_plugins() -> dull { oal.go(1); }
vein volver() -> dull { oal.back(); }
```

---

## Reglas generales

- Una declaración por línea; la jerarquía la da la **indentación** (2 espacios o tab).
- Comentarios: `// ...` o `# ...` en línea propia.
- Textos entre comillas `"..."` (con `\"`, `\n`). Fuera de comillas, un valor es una **expresión OFS** (`biblioteca.resumen()`).
- `clave=valor` sin espacios alrededor del `=` (`title=item.nombre`, `corner=bottom_left`).
- También valen las palabras en portugués: `tela`, `barra`, `botao`, `texto`, `titulo`, `lista`, `grade`, `cartao`, `linha`, `vazio`, `retrato`, `paisagem`, `estilo`, `usa`, `ao`.
- Los errores salen como `oalc: linha N: ...` y no se genera nada.

## Nivel superior

| Declaración | Efecto |
|---|---|
| `use "archivo.ofs"` | incluye la lógica (ruta relativa al `.oal`) |
| `attach {F:archivo.ofs}` | igual que `use`, con la sintaxis del `attach` de OFS |
| `attach {modulo}` | forma corta de OFS: `modulo.ofs` junto al `.oal`, si no del stdlib (el guion pasa a `_`) |
| `app "Nombre" "paquete"` + propiedades | genera el `AndroidManifest.xml` |
| `style destino` + propiedades | estilo (ver abajo) |
| `screen nombre` + widgets | una pantalla; la primera es la inicial |
| `on evento -> acción` | ciclo de vida |

En apps de escritorio, `screen nombre modal width=480 title="Título"` abre esa pantalla como una ventana modal centrada sobre la pantalla anterior. `width` está en dp (480 por defecto); `title` acepta texto o una expresión OFS. El botón × y Esc/Back la cierran mediante la pila normal de pantallas OAL. Android ignora esta declaración y mantiene la pantalla a tamaño completo.

### `app`

| Propiedad | Ejemplo | Manifiesto |
|---|---|---|
| `version "a.b.c"` | `version "0.1.0"` | `versionName`; `versionCode = a*10000 + b*100 + c` |
| `code N` | `code 7` | `versionCode` explícito |
| `icon "archivo.png"` | | `@mipmap/ic_launcher` (solo PNG; la CLI copia a `res/mipmap/`) |
| `orientation any\|portrait\|landscape` | | `screenOrientation` (`sensorLandscape` para horizontal) |
| `permission a b ...` | `permission internet vibrate` | `android.permission.INTERNET`... (`storage` = lectura + escritura; un nombre con punto pasa tal cual) |
| `fullscreen` | | tema `NoTitleBar.Fullscreen` |
| `assets "carpeta"` | `assets "../android/assets"` | la carpeta va al `assets/` del APK (leer con `android.asset_read`) |

El nombre de la `.so` (`android.app.lib_name`) es el último segmento del paquete. La activity siempre declara `configChanges` de orientación/tamaño: girar **no** recrea la app, solo dispara `on rotate`.

## Widgets (`screen`)

| Widget | Forma | Genera |
|---|---|---|
| `bar "Título"` | hijos: `button` | barra fija arriba |
| `title "texto"` | | título |
| `text "texto"` / `text expr()` | | texto secundario |
| `button "etiqueta" -> acción` | `icon=nombre`, `.clase` | botón |
| `button.icon "nombre" -> acción` | | botón solo con icono |
| `card "título" "sub" -> acción` | `title=`, `sub=` | tarjeta |
| `list [id] [from fuente]` | hijos: `item`, `empty` | lista |
| `grid [id] [from fuente] [columns=2] [landscape=4] [height=dp]` | hijos: `card`, `empty` | cuadrícula con columnas por orientación y altura opcional de tarjeta |
| `row [wrap]` | hijos | widgets lado a lado; `wrap` pasa a la línea siguiente cuando no caben |
| `portrait` / `landscape` | hijos | solo aparecen en esa orientación |
| `fab "etiqueta" -> acción` / `fab.icon "nombre" -> acción` | `corner=` | botón flotante (capa encima, no se desplaza) |
| `dpad -> acción(item)` | `corner=` | D-pad virtual (capa flotante) |
| `diamond -> acción(item)` | `corner=`, `look=` | 4 botones de acción en rombo (capa flotante); `item` = botón tocado (`oal.SLOT_TOP/RIGHT/BOTTOM/LEFT`); `look` = `oal.PAD_KEYS` (teclas), `PAD_XBOX` (A B X Y), `PAD_PLAY` (✕ ○ □ △ en vectores, sin logotipos), `PAD_NINTENDO` (A B X Y espejado) |
| `image expr` | `height=` (dp; 0 = proporcional) | imagen PNG (ruta) ajustada al ancho |
| `canvas [full] draw=f touch=g` | `height=` | área dibujada por la app (ver abajo) |
| `tabs` | hijos: `tab "etiqueta" icon= selected=expr -> acción` | pestañas / segmentos lado a lado |
| `slider "etiqueta" value=expr min= max= -> acción(item)` | `icon=` | control deslizante; `item` = nuevo valor |
| `colorpicker value=expr -> acción(item)` | | selector de color (táctil): cuadrado saturación/valor, barra de matiz, vista previa y hex; `value`/`item` = `0xRRGGBB`; la acción corre mientras se arrastra |
| `toggle "etiqueta" value=expr -> acción(item)` | `icon=` | interruptor; `item` = 1 (encender) o 0 |
| `progress "etiqueta" value=expr` | | barra de progreso 0-100 |
| `field "pista" value=expr -> acción` | `icon=` | campo de texto (el toque llama a la acción) |
| `keyboard -> acción(item)` | | teclado en pantalla; `item` = código Unicode, 8 = borrar, 10 = confirmar. Capa hex (`oal.kb_layer = 2`): teclas 0-9, A-F, borrar, `#` (abc) y ↵. |
| `input value=expr -> acción(item)` | `hint=`, `width=`, `password`, `enabled=` | campo de **una línea** editable en el lugar (escritorio): cursor, selección, Ctrl+A/C/X/V, Inicio/Fin, Ctrl+Z y Ctrl+Y; Enter ejecuta la acción con el texto en `item`. En Android abre el teclado del sistema. Ver [Campo, lista desplegable y anchos](#campo-de-una-línea-lista-desplegable-y-anchos). |
| `select value=expr from fuente -> acción(item)` | `hint=`, `enabled=` | lista desplegable con las opciones de `fuente_count()`/`fuente_nome(i)` (como `table`); `value` es el índice actual e `item` el índice elegido. |

**Entrada de texto del sistema (`oal.edit_open`).** `oal.edit_open(título, texto, multilínea) -> bool` abre un Dialog de Android con un `EditText` nativo (stdlib `android_input.ofs`, solo JNI): teclado predeterminado del dispositivo (Gboard), cursor, desplazamiento del texto, pegar y autocompletar. Botones OK/Cancelar (`oal.edit_ok_label`/`edit_cancel_label`). El resultado llega en `on frame`: `oal.edit_state` 2 = confirmado, 3 = cancelado, con `oal.edit_text`; llama a `oal.edit_done()` al tratarlo. Devuelve `false` fuera de Android: usa `keyboard`, que sigue disponible como alternativa (p. ej. gamepad).

**Selector de color (`colorpicker`).** Widget táctil reutilizable: arrastra en el cuadrado (saturación × valor) y en la barra de matiz; la vista previa y el código `#RRGGBB` aparecen abajo. `value=` es el color actual (`0xRRGGBB`, entero) y `-> acción(item)` recibe el nuevo color en cada movimiento. El hex escrito queda a cargo de la app (un `field` + `keyboard` que llaman a la misma acción). Altura fija (~280 dp). Tema: `oal.set_palette_full(fondo, barra, superficie, superficie_realzada, texto, secundario, acento, botón, botón_pulsado, borde, sello)`; el texto sobre acento/botón se elige por contraste (`oal.contrast_ink`). El botón de la barra con icono `back` se coloca en el **lado izquierdo**, antes del título.

| Widget | Forma | Genera |
|---|---|---|
| `if expr` / `else` | hijos | bloques condicionales (expresión OFS) |

`corner`: `bottom_right` (predeterminado del `fab`), `bottom_left` (predeterminado del `dpad`), `top_right`, `top_left`, `bottom_row` (fila centrada abajo), `top_row`, `right_column`, `left_column` (columnas centradas) o una **expresión OFS** (`corner=app.lado_dpad()`). Las esquinas de abajo quedan sobre la `bottom_row`.

Las etiquetas, títulos, textos de `empty` y nombres de icono pueden ser expresiones: `button tr("jugar") icon=play`, `fab.icon player.icono_auto()`, `bar app.nombre()`. Clase e icono juntos: `fab.ctrl.icon "save"`.

`text` se parte en varias líneas al ancho de la pantalla (respeta `\n`); el aviso `empty` también.

### Navegación: barra inferior, menú desplegable, bottom sheet y mantener pulsado

| Widget / atributo | Efecto |
| --- | --- |
| `navbar` con hijos `tab "etiqueta" icon=nombre selected=expr -> acción` | barra de navegación inferior fija (icono + etiqueta; la pestaña `selected` se resalta con el color de acento del tema). El contenido se desplaza encima y los `fab` suben con ella. |
| `popup menu -> cerrar` / `popup sheet title=expr -> cerrar`, hijos `item title=... icon=... [show=cond] -> acción` | `menu`: menú desplegable bajo la barra, a la derecha (⋮); `sheet`: bottom sheet con título. Un fondo oscuro cubre la pantalla; tocar fuera llama a la acción de cerrar. Se muestra con `if app.menu_abierto()`. Clase: `item.perigo`. |
| `card ... long=acción(item)` / `item ... long=acción(item)` | mantener pulsado (~0,45 s) el card/item llama a la acción (el toque normal sigue en `-> acción`). Mover el dedo lo cancela. |
| `bar "" logo=nombre` | un icono (de `icons.ofs`) en lugar del texto del título de la barra. |

Runtime: `oal.nav_begin/nav_tab/nav_end`, `oal.popup_begin(sheet, título, cerrar)/popup_item/popup_end`, `oal.use_long(acción)`, `oal.bar_logo(nombre)`. La pila de pantallas y el botón atrás son de la app (`on back`); `oal.reset_to(pantalla)` cambia de pestaña vaciando la pila. Las pilas de `fab` superiores (`top_left`/`top_right`) se encogen para no tapar el D-pad/rombo del mismo lado.

### Listas y cuadrículas con datos (`from`)

`list juegos from biblioteca.juegos` llama a funciones del usuario por nombre:

- `biblioteca.juegos_count() -> stone`;
- por cada atributo `x=item.campo` del modelo, `biblioteca.juegos_campo(i) -> obsidian`;
- sin modelo, `biblioteca.juegos_item(i)`.

El modelo es el hijo `item` (lista) o `card` (cuadrícula). `empty "texto"` aparece cuando la cuenta es 0. En la acción, `item` es el índice (`-> abrir(item)`). Sin `from`, los hijos son ítems fijos: `item "título" "sub" -> acción`.

Atributos extra de `item`/`card` (literal o `item.campo`):

| Atributo | Efecto |
|---|---|
| `image=item.portada` | portada del card (PNG, recortada para llenar) o miniatura a la izquierda del ítem |
| `icon=item.icono` | icono (nombre de `icons.ofs`); en el card sin imagen pasa a ser la "portada" |
| `size=dp` | tamaño del título del card en dp |
| `badge=item.motor` / `badge_icon=item.icono` | sello (icono + texto corto) en la esquina del card o a la derecha del ítem |

Las imágenes quedan en un caché (hasta 40, reducidas a 480 px); `oal.image_forget(ruta)` olvida una imagen regrabada.

Tras cambiar los datos, llama a `oal.refresh()` para reconstruir la pantalla.

### Iconos

`button.icon "nombre"`, `fab.icon "nombre"` e `icon=nombre` usan los iconos vectoriales del stdlib `icons.ofs`: `back`, `forward`, `reload`, `home`, `plus`, `close`, `lock`, `info`, `star`, `menu` (tres puntos), `hamburger`, `search`, `globe`, `download`/`import`, `history`, `settings`/`config`, `profile`, `stop`, `file`, `bookmark`, `shield`, `plugin`/`plugins`, `save`, `folder`/`load`, `play`, `gamepad`.

### Iconos SVG y atributos nuevos

Ver [Campo de una línea, lista desplegable y anchos](#campo-de-una-línea-lista-desplegable-y-anchos): `icon="archivo.svg"`, `enabled=`, `hint=`.

## Acciones (`->`)

| Acción | Efecto |
|---|---|
| `funcion` | llama a `funcion()` del `.ofs` |
| `funcion(args)` / `ns.funcion(item)` | llama con argumentos (`item` = índice del ítem) |
| `@pantalla` | abre la pantalla (apila) |
| `@back` | vuelve una pantalla; en la primera, cierra la app |
| `@quit` | cierra la app |
| `@portrait` / `@landscape` / `@auto` | fuerza la orientación en tiempo de ejecución |

## Ciclo de vida (`on`)

`on start|back|pause|resume|rotate|low_memory|frame|key -> acción`. `key` (tecla/botón): el runtime solo reenvía teclas de control (D-pad, A/B/X/Y, START/SELECT, Enter, Espacio, Esc, M, H); la app lee `oal.key_code` (códigos Android) y se filtran las repeticiones de tecla mantenida. El sistema trata las demás (volumen, etc.). Las teclas de **mando físico** (fuente gamepad) o el analógico marcan `oal.pad_connected = true` (se limpia al reanudar la app), para ocultar el gamepad virtual. `start` corre una vez, después de los estilos. `frame` corre en cada cuadro mientras `oal.set_animating(true)` (trabajo en trozos sin congelar la pantalla, animaciones, reloj del player). Sin `on back`, el atrás desapila la pantalla o cierra la app. Con `on back`, la app decide (llama a `oal.back()` o `oal.quit()`).

## Estilos (`style`)

```oal
style button.primario      // clase: se usa como button.primario / fab.primario / dpad.primario
  fill #8b6cff             // fondo
  ink #101020              // texto e icono
  curve 24                 // radio en dp
  opacity 60               // 0-100
  pressed fill #5f45c8     // estado pulsado
  pressed ink #ffffff
```

Los destinos sin clase cambian el valor predeterminado del tipo: `style button`, `style card`, `style list`, `style bar` (color de la barra), `style screen` (`fill` = fondo de la app, `ink` = texto). `style nombre` sin tipo crea la clase `nombre`. Colores: `#rgb`, `#rrggbb` o decimal.

## API del runtime (para el `.ofs`)

| Llamada | Efecto |
|---|---|
| `oal.refresh()` / `oal.redraw()` | reconstruye / redibuja |
| `oal.go(n)`, `oal.back()`, `oal.quit()` | navegación (índice de la pantalla en el orden del archivo) |
| `oal.set_orientation(oal.ORIENT_PORTRAIT\|ORIENT_LANDSCAPE\|ORIENT_AUTO)` | fuerza la orientación (JNI `setRequestedOrientation`) |
| `oal.pad_label(estilo, slot)`, `oal.pad_shape(estilo, slot)` | texto (A/B/Enter...) o icono (`icons.BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`) de cada botón del `diamond` |
| `oal.set_overlay_opacity(0..100)` | opacidad de la capa flotante (`fab`, `dpad`) |
| `oal.dpad_dir`, `oal.dpad_x`, `oal.dpad_y` | dirección (`DIR_NONE/UP/RIGHT/DOWN/LEFT`) y vector (-100..100) del D-pad |
| `oal.width`, `oal.height`, `oal.is_portrait()`, `oal.dp(v)` | tamaño en px y conversión dp → px |
| `oal.log(texto)` | logcat (tag `oal`) |
| `oal.open_url(url)` | abre la dirección en el navegador (escritorio o Intent VIEW en Android); `false` si no lo consigue |
| `oal.toast(texto)` | mensaje corto por encima de todo (desaparece solo) |
| `oal.set_animating(bool)`, `oal.now_ms` | cuadros continuos (`on frame`) y reloj en ms |
| `oal.reset_to(n)`, `oal.replace(n)`, `oal.stack_depth()` | navegación sin apilar / vaciando la pila |
| `oal.set_text_scale(%)`, `oal.set_overlay_scale(%)` | tamaño del texto; tamaño de `fab`/`dpad` |
| `oal.set_palette(bg, barra, superficie, superficie_alta, texto, apagado, acento, texto_acento)` | tema completo en tiempo de ejecución |
| `oal.image_get(ruta)`, `oal.image_forget(ruta)` | caché de PNG decodificado |
| `oal.cv()`, `oal.font()`, `oal.font_bold()`, `oal._fs(dp)` | para dibujar dentro de un `canvas` |
| `oal.kb_shift`, `oal.kb_layer` | estado del teclado en pantalla |

### `canvas`

```oal
screen player
  canvas full draw=player.paint touch=player.touch
  fab.icon "menu" corner=bottom_row -> abrir_menu
```

El `.ofs` define `paint(x, y, w, h)` (dibuja en `oal.cv()` en el área dada) y `touch(kind, dedo, x, y)` (`kind` 0 baja, 1 mueve, 2 sube; coordenadas relativas al canvas). `full` ocupa toda el área bajo la barra (no se desplaza; `fab`/`dpad` quedan encima). Llama a `oal.redraw()` cuando cambie el dibujo. El oalc genera `oal_app_paint`/`oal_app_touch`.

El D-pad llama a la acción en cada cambio de dirección, con `item` = dirección, y con `DIR_NONE` al soltar.

## Multitáctil

Cada dedo se sigue por separado (`android.touch_id`): se puede mantener el D-pad y tocar un `fab` a la vez. Solo el primer dedo desplaza el contenido. Los botones disparan al soltar; slider y D-pad acompañan el arrastre; el `canvas` recibe todos los dedos.

## Dibujo

Todo se dibuja por software en un buffer RGBA (`canvas` + `raster` + `ttf` + `icons`) y se copia al `ANativeWindow`. La fuente es la Roboto del sistema. El layout usa el núcleo neutro de OLL (`oll.new_node`/`add_child`/`layout_node`); las medidas son en dp (densidad leída de `AConfiguration`). Se respeta el área de las barras del sistema (`onContentRectChanged`) en vertical y horizontal. El contenido se desplaza arrastrando.

## La interfaz dentro del programa (`attach {F:app.oal}`)

La OAL es parte del lenguaje: un programa OFS adjunta la interfaz como cualquier archivo, y el `ofscc` compila el `.oal` junto (el mismo compilador de la CLI `oalc`, dentro del proceso).

```ofs
// main.ofs
attach {F:app.oal}
```

`ofs run main.ofs` compila y abre la ventana (el intérprete no abre ventanas, así que el `run` de un programa con interfaz es nativo, como el de un `.oal`); `ofs build main.ofs -o app` genera el ejecutable, también con `--target windows`. El `main`:

| Programa | Qué pasa |
|---|---|
| sin `core main` | el `ofscc` crea un `main` que solo abre la ventana |
| con `core main()` | el `main` corre y, al final, la ventana se abre si él no la abrió |
| con `core main() -> stone` | igual; un código distinto de 0 sale sin abrir la ventana |

En el código, `oal.abrir()` abre la ventana en el momento (una sola vez: la segunda llamada no hace nada) y `oal.aberta()` dice si ya se abrió. Un programa tiene una sola interfaz `.oal`; adjuntar el mismo `.oal` otra vez se ignora, y un segundo `.oal` es un error. Los errores del `.oal` salen como `app.oal:12: erro de OAL: ...`. Las formas antiguas siguen valiendo: `ofs run app.oal`, `ofs build app.oal` y la CLI `oalc`. El destino Android sigue por el `.oal` (`ofs build --target android app.oal`).

## Escritorio

`ofs run app.oal` abre la app en una ventana del tamaño de un móvil (`oal_x11.ofs`): en Wayland si `WAYLAND_DISPLAY` está definido, si no en X11 (`OFS_WINDOW=wayland` u `x11` fuerza la elección). Sin bloque `desktop`, la ventana tiene el tamaño de un móvil; con el bloque `desktop` (sección abajo), la app es de escritorio de verdad (Linux X11/Wayland, Windows Win32, macOS). Lo mismo vale para un programa con `attach {F:app.oal}` (sección de arriba).

## Animación

Motor declarativo, válido en todos los sistemas: el dibujo es del `oal_runtime` (canvas), y los backends solo presentan el cuadro. Sin ninguna de estas declaraciones el resultado es el de siempre. La demostración es `ofs/examples/oal/animacao.oal` (con `animacao.ofs`).

| Declaración | Dónde | Efecto |
|---|---|---|
| `transition slide\|fade\|zoom 250ms [ease=x]` | arriba del archivo (valor del app) o `screen` (solo esa pantalla) | cambio de pantalla (`@pantalla`, `go`, `reset_to`); la pantalla que entra define la transición; `back` la hace al revés. La pantalla vieja y la nueva se componen en un cuadro fuera de pantalla. |
| `enter slide_up\|fade\|scale 300ms ease=out stagger=40ms` | `screen` | cada elemento de primer nivel (widget de la pantalla, tarjeta de la cuadrícula, elemento de la lista) entra con un retardo creciente de `stagger` |
| `transition 180ms ease=spring` | `style` | los colores de fondo y de texto, y la escala por estado, se interpolan en vez de cambiar de golpe |
| `pressed scale 96` | `style` | escala mientras se presiona |
| `hover scale 103` / `hover glow #color` / `hover fill #color` | `style` | con el ratón sobre el widget (`glow` es un halo; `fill` cambia el fondo). Solo con ratón: el backend de escritorio envía el movimiento; en el móvil no hay hover. |
| `ripple` | `style` | onda que crece desde el punto tocado (450 ms) |
| `shadow 8` | `style` | sombra suave bajo el widget (en dp) |
| `scroll inertia` | arriba o `screen` | el desplazamiento continúa al soltar el dedo y se frena; al pasar el límite vuelve con resorte. Sin la declaración, el desplazamiento es el de siempre. |
| `popup sheet ... blur` / `popup menu ... blur` | `popup` | desenfoca el fondo tras el popup (desenfoque aproximado y barato, a 1/4 de resolución) |

Curvas: `ease=linear|in|out|in_out|spring|bounce` (valor por defecto `out`). `spring` pasa del destino y se asienta; `bounce` rebota al final.

```oal
transition fade 240ms ease=out
scroll inertia

screen vitrina
  transition slide 280ms ease=out
  enter slide_up 300ms ease=out stagger=40ms
  grid juegos from datos.juegos columns=2 landscape=3 height=110
    card title=item.nombre sub=item.sub -> demo.abrir(item)

style card
  transition 180ms ease=spring
  hover scale 103
  hover glow #8b6cff
  pressed scale 96
  shadow 8
  ripple
```

Runtime (para el `.ofs`, además de `oal.go`/`back`/`reset_to`): `oal.app_transition(tipo, ms, curva)`, `oal.screen_transition(pantalla, tipo, ms, curva)`, `oal.screen_enter(pantalla, tipo, ms, curva, stagger)`, `oal.style_fx(estilo, aperto, hover_escala, hover_brillo, hover_fondo, ms, curva, onda, sombra)`, `oal.scroll_inertia(on)`, `oal.screen_inertia(pantalla, on)`, `oal.popup_blur(on)`. Escalas en %, tiempos en ms, colores `0xRRGGBB`; `-1` = no definido.

Reloj: el motor usa el reloj del sistema. `oal.anim_clock(ms)` fija el instante (`-1` vuelve al real); con él, el mismo cuadro sale siempre igual (útil para pruebas y para grabar video cuadro a cuadro).

El motor pide cuadros solo mientras hay una animación en curso; después la app vuelve a quedarse quieta (ahorro de batería).

## Escritorio, tema y piezas OLL (AnyVisual)

OAL absorbe OLL (etapa 3 de [plans/pendente/OAL_ANYVISUAL.md](../../plans/pendente/OAL_ANYVISUAL.md)). Declaraciones nuevas:

| Declaración | Efecto |
|---|---|
| `desktop "Título"` + `size W H`, `min W H`, `fixed` o `resizable`, `icon "archivo.png"` | ventana de escritorio; en Android el bloque se ignora |
| `theme NOMBRE` | tema de OLL: `dark_modern`, `gtk`, `windows`, `neon` (vale para el bloque OLL) |
| `window "Título"` | dialecto OLL: `desktop` + la pantalla `principal` con el contenido |

Piezas del bloque OLL: `column`, `stack`, `panel`, `badge "x"`, además de `row`, `text` (etiqueta), `title` (encabezado), `button`, `field`, `tabs`/`tab` y `progress`.

Atributos (en cualquier pieza del bloque): `width`, `height`, `padding`, `margin`, `gap`, `bg`/`fill`, `fg`/`ink`, `border`, `border_color`, `radius`/`curve`, `elevation`, `hover_bg`, `hover_fg`, `hover_border`, `variant`, `icon`, `id`, `bind`, `center`, `state`, `value` (progreso) y `selected` (pestaña). Colores `#rrggbb`; medidas en píxeles (en escritorio 1 dp = 1 px).

- Una pantalla con pieza nueva, atributo de arriba o dentro de un `desktop` pasa a ser un **bloque OLL**: toda la pantalla es un layout del núcleo `oll.ofs` (el mismo dibujo que `ofs ui`). Las pantallas sin estas declaraciones no cambian.
- Dentro del bloque valen solo las piezas OLL; `bar`, `list`, `grid`, `card`, `fab`, `dpad` y las demás de la OAL de móvil todavía no entran.
- `on_click` se dispara al soltar el toque; `field` dispara su `-> acción` al tocarlo.
- La ventana de escritorio (`oal_desk_run`) abre con el tamaño físico correcto: aplica el DPI (96 = 100%; `OFS_DPI` fuerza el valor) y la escala de Wayland (canvas y ratón), y reacciona si la escala cambia con la ventana abierta.
- Fuente: `OAL_FONT` y `OAL_FONT_BOLD` (si el archivo existe); si no, en Linux, Inter, Noto Sans, DejaVu y Droid; en Windows, Segoe UI, Arial y Tahoma (en wine, la Tahoma de wine); en macOS, Inter y Arial.
- `min` pasa a ser el tamaño mínimo de la ventana e `icon`, el icono de la ventana (ver [Ventana sin borde, fuentes de la app y consola](#ventana-sin-borde-fuentes-de-la-app-y-consola)). El runtime recibe el título y el tamaño como `oal.desk_title`, `oal.desk_w`, `oal.desk_h`, `oal.desk_minw`, `oal.desk_minh` y `oal.desk_resizable` (dp; 0 = no definido).

**Migración automática de `.oll`.** `ofs build` y `ofs run` reciben un `.oll`, lo convierten con `oll2oal` y comparan el árbol del `.oal` generado con el del `.oll` (volcado `OLL2OAL_DUMP` frente a `OALC_TREE`). Si coinciden, el archivo se reescribe en OAL y se **renombra** a `app.oal` (no queda `.oll` al lado) y sale `app.oll convertido para app.oal (OLL -> OAL AnyVisual)`. Si no coinciden, el `.oll` queda como está y la conversión se compila en memoria, con aviso. `OFS_MIGRAR=off` convierte solo en memoria. Si ya existe `app.oal` y piden `app.oll`, se usa `app.oal`.

- El renombrado solo ocurre cuando ningún archivo `.ofs`, `.oal` o `.sh` de la carpeta del `.oll` o de la carpeta padre menciona su nombre (p. ej., los instaladores cargan el `.oll` con `oll.load`). Si alguien lo menciona, el `.oll` se queda, la conversión se hace en memoria y sale `app.oll é usado por X; não renomeado`.
- `ofs ui` nunca renombra: convierte solo en memoria.

- Las acciones de OLL (`on_click: f`, `on_change: f`) pasan a `-> f`. Si `f` no existe en la lógica de la app (`vein f(` o `vein ns.f(` en un archivo de `use`, `attach {F:...}` o `attach {módulo}` local junto al `.oal`), el build no se rompe: oalc avisa `ação f não definida (tela vinda da OLL); o botão não faz nada` y el botón no hace nada. Vale para `build`, `run` y `ui`.
- `ofs ui app.oal -o salida.ppm` dibuja la app de escritorio con OAL (necesita ventana, X11 o Wayland). El `ofs ui` de `.oll` sigue en el motor de OLL hasta que ocurra la migración.

## Modo escritorio: teclas, menús, tabla, editor y diseño

Declaraciones nuevas. En escritorio funcionan como se describe; en Android la barra de menús se vuelve el botón ⋮ en la esquina de abajo, que abre el mismo menú como hoja, y los atajos valen como teclas de hardware.

| Declaración | Dónde | Efecto |
|---|---|---|
| `key "Ctrl+S" -> accion` | nivel superior o `screen` | atajo. Modificadores `Ctrl`, `Shift`, `Alt`, `Super`; teclas: letra, dígito, `F1`–`F12`, `Enter`, `Esc`, `Tab`, flechas, `Home`, `End`, `PageUp`, `PageDown`, `Delete`, `BackSpace`, `Space` |
| `menubar` / `menu "Título"` / `item "Rótulo" key="Ctrl+O" -> accion` / `separator` | `screen` | barra de menús arriba. Ratón: el clic abre; F10 abre el primer menú; Alt+letra abre el menú cuyo título empieza con la letra; flechas, Enter y Esc en el teclado |
| `table from fuente` + `col "Título" field=item.campo width=200` | `screen` | tabla con encabezado fijo. Selección por clic, Shift+clic (rango), Ctrl+clic (alterna), flechas, PageUp/PageDown, Home/End, Ctrl+A y Ctrl+C (copia las filas con Tab). Desplazamiento; solo se leen las filas visibles. Atributos: `height=` (dp, por defecto 240), `width=` (dp; la última columna se estira), `-> accion(item)` (doble clic o Enter), `select=accion(item)` (cambia la selección) |
| `editor value=expr -> accion(item)` | `screen` | editor de varias líneas, dibujado por el motor: cursor, selección con ratón y Shift+flechas, Ctrl+A/C/X/V, Ctrl+Z (deshace; escribir seguido es un solo paso) y Ctrl+Y o Ctrl+Shift+Z (rehace), Home/End, PageUp/PageDown, desplazamiento. Atributos: `height=` (dp, por defecto 200), `width=`, `wrap`, `mono` (fuente monoespaciada). En la acción, `item` pasa a ser el texto nuevo (`oal.edit_value`). `value=` solo se vuelve a aplicar cuando cambia, así que lo escrito no se pierde al reconstruir la pantalla |
| `on drop -> accion(item)` | nivel superior | archivo soltado en la ventana; `item` es la ruta (`oal.drop_path`) |
| `compact` / `medium` / `expanded` | `screen` | bloques por ancho: menos de 600 dp, de 600 a 1024 dp y más de 1024 dp. Se reevalúan al cambiar el tamaño de la ventana |

Las pantallas con estas piezas usan la ruta nativa de la OAL aunque tengan bloque `desktop` (el bloque OLL no tiene tabla ni editor).

```oal
desktop "TBX Translator"
  size 1100 700

key "Ctrl+Q" -> @quit
on drop -> tbx.soltar(item)

screen principal
  menubar
    menu "Archivo"
      item "Abrir..." key="Ctrl+O" -> tbx.abrir
      separator
      item "Guardar" key="Ctrl+S" -> tbx.guardar
  expanded
    row
      table from tbx.lineas width=640 height=520 select=tbx.seleccionar(item) -> tbx.abrir_linea(item)
        col "Original" field=item.original width=260
        col "Traducción" field=item.traduccion width=260
      editor value=tbx.traduccion_actual() height=520 wrap -> tbx.cambiar(item)
  compact
    table from tbx.lineas height=240 -> tbx.abrir_linea(item)
      col "Original" field=item.original
```

Funciones del runtime (para el `.ofs` y para el backend):

| Llamada | Efecto |
|---|---|
| `oal.key_event(keysym, mods, texto) -> bool` | el bucle de escritorio la llama con cada tecla; devuelve `true` si alguien usó la tecla. Esc y BackSpace no usados vuelven a la pantalla anterior |
| `oal.set_mods(mods)` | modificadores del ratón (Shift y Ctrl para la selección de la tabla) |
| `oal.drop_file(ruta) -> bool` | archivo soltado en la ventana; ejecuta el `on drop` |
| `oal.open_file(titulo, filtro)`, `oal.save_file(titulo, nombre)`, `oal.pick_folder(titulo)` | diálogos del sistema (módulo `desktop`); devuelven la ruta, o `""` si se cancela. En Android devuelven `""` |
| `oal.clipboard_get()`, `oal.clipboard_set(texto)` | portapapeles |
| `oal.width_class()` | 0 compact, 1 medium, 2 expanded |
| `oal.set_font_mono(ruta)` | fuente de la opción `mono` (por defecto: `OAL_FONT_MONO` o DejaVu Sans Mono) |
| `oal.clip_sim_on`, `oal.clip_sim` | portapapeles simulado (para pruebas) |

Modificadores: Shift 1, Ctrl 4, Alt 8, Super 64. Demostración: `ofs/examples/oal/tbx_demo.oal`.

El editor parte la línea por palabra (una palabra más larga que la línea se parte por carácter); en Android el menú ⋮ muestra los separadores y una línea entre un menú y otro.

## Campo de una línea, lista desplegable y anchos

Estos widgets valen en el escritorio. En Android, el campo abre el teclado del sistema y la lista se abre como hoja inferior.

### `input` (campo de una línea)

```oal
input value=tbx.termino() hint="Escribe el término" -> tbx.buscar(item)
input value=boveda.clave() hint="Contraseña" password -> boveda.guardar(item)
```

- Edición en el lugar: un clic pone el cursor; arrastrar o Shift+flechas seleccionan; Ctrl+A selecciona todo; Ctrl+C, Ctrl+X y Ctrl+V usan el portapapeles (al pegar se quitan los saltos de línea); Inicio y Fin; Ctrl+Z deshace y Ctrl+Y (o Ctrl+Shift+Z) rehace.
- La acción **no** se ejecuta con cada tecla: se ejecuta con **Enter**, y `item` pasa a ser el texto (`oal.edit_value`). Un `value=` que cambia desde fuera actualiza el campo sin perder lo escrito.
- `hint=` es el texto de fondo mientras el campo está vacío.
- `password` muestra puntos y no copia ni corta.
- Android: tocar abre el teclado del sistema (`oal.edit_open`); la acción se ejecuta con el texto al confirmar el diálogo.

### `select` (lista desplegable)

```oal
select value=cfg.motor from cfg.motores -> cfg.trocar_motor(item)
```

- Las opciones salen de `cfg.motores_count()` y `cfg.motores_nome(i)`, como en `table`.
- `value=` es el índice actual; `item` es el índice elegido.
- Escritorio: la caja abre un popup justo debajo (encima, si no hay espacio), con desplazamiento. Las flechas mueven el destacado; también PageUp, PageDown, Inicio y Fin. Una letra salta al siguiente elemento que empieza con ella. Enter elige; Esc, o un clic afuera, cierra sin elegir.
- Android: se abre como hoja inferior.

### Anchos en `row` y `wrap`

Dentro de `row`, los botones y campos tienen el ancho de su contenido y no se estiran. `width=N` (dp) sigue valiendo. `row wrap` pasa a la línea de abajo los widgets que no caben. Fuera de `row`, nada cambia.

El ancho natural vale para apps con bloque `desktop`. En apps de celular, la `row` sigue repartiendo el ancho por igual, para no cambiar lo que ya existe.

### Atributos comunes

| Atributo | Dónde | Efecto |
|---|---|---|
| `enabled=expr` | `button`, `field`, `input`, `select`, `toggle`, `item` | verdadero: habilitado; falso: atenuado y sin reacción |
| `hint="texto"` | `button`, `toggle`, `select`; `input` (marcador) | escritorio: una cajita con el texto tras ~600 ms con el mouse quieto sobre el widget; mover el mouse la oculta |
| `icon="archivo.svg"` | `button`, `tab`, `item`, `card`, `bar logo=` y donde ya vale `icon=` | icono SVG (ruta relativa al `.oal` o absoluta) |

### Iconos SVG

Un SVG simple de icono (dibujo monocromo con `path`, `rect`, `circle`, `ellipse`, `line`, `polyline`, `polygon`, `g`, `transform` y `viewBox`, con `fill`, `stroke`, `stroke-width` y opacidad) se lee en la compilación y se incrusta en la app. Así funciona en escritorio y en Android, sin ruta en tiempo de ejecución. Como los iconos de `icons.ofs`, se dibuja en el color del tema: el SVG solo define la forma y la opacidad. No hay degradados, máscaras, recortes, texto ni imágenes dentro del SVG, y los extremos y uniones de los trazos son siempre redondeados.

### Abrir enlaces

`oal.open_url(url) -> bool` abre la dirección en el navegador: en escritorio, por `desktop.open_url`; en Android, por un Intent VIEW. Devuelve `false` si no lo consigue.

### Ventana sin borde, fuentes de la app y consola

- `desktop` acepta `font "arch.ttf"`, `font_bold "arch.ttf"` y `font_mono "arch.ttf"` (ruta relativa al `.oal`, a la carpeta actual o a la carpeta del ejecutable). Sin `font_bold`, la negrita usa la fuente de `font`. `OAL_FONT`, `OAL_FONT_BOLD` y `OAL_FONT_MONO` siguen teniendo prioridad.
- `table from fuente console [size=N] [ink=item.campo]`: tabla sin encabezado ni líneas, en fuente mono (`size` en dp, 12 por defecto). El color de cada línea viene de `fuente_campo(i)` (`0xRRGGBB`); sin `ink`, es el color de texto del tema. El desplazamiento sigue el final mientras el usuario esté en el final. Solo se usa la primera `col`.
- `row gap=N` acepta un número negativo: los hijos se superponen (pestañas con `border 1` y `gap=-1` comparten la misma línea de borde).
- Un `row` dentro de otro `row` tiene el ancho de su contenido (antes recibía parte del espacio sobrante, como un `spacer`).
- `screen nombre modal height=N`: altura máxima del contenido de la modal, en dp; lo que sobre se desplaza.
- `oal.window_transparent(true)` deja transparente el fondo fuera de los widgets (esquinas redondeadas y `shadow` del marco). Funciona donde la ventana muestra alfa (por ahora en Wayland). En X11, Windows y macOS, y con la ventana maximizada, el marco de la ventana (el `frame` con `shadow` directamente en la pantalla) queda recto: sin margen de pantalla, esquinas, borde ni sombra.
- `shadow N` en un `frame` dibuja una sombra difusa (desenfoque de N dp, desplazada 4 dp hacia abajo).
- `OAL_PERF=1` registra los cuadros que tardan más de 8 ms.
- `desktop` + `icon "archivo.png"`: icono de la ventana (barra de tareas, Alt+Tab), reducido a 128×128. Funciona en X11 (`_NET_WM_ICON`), en Wayland (protocolo `xdg-toplevel-icon-v1`: KWin 6.1+, wlroots) y en Windows. Solo PNG. En `ofs`: `ofswin.set_icon(oal.icon_canvas(ruta, 128))`.
- App empaquetada: el icono y las fuentes del bloque `desktop` también se buscan junto al ejecutable, sin los `../` y `./` del principio (`icon "../assets/x.png"` encuentra `<carpeta del exe>/assets/x.png`). Así la app instalada (`/opt/app`, AppImage, carpeta de Windows) encuentra sus archivos desde cualquier carpeta actual, sin script de lanzamiento. Orden: ruta absoluta de la compilación, relativa a la carpeta actual, junto al ejecutable.
- `desktop` + `app_id "com.ejemplo.app"`: app_id de la ventana en Wayland (por defecto `ofs`). El compositor busca el archivo `.desktop` con ese nombre y agrupa la ventana con él en la barra de tareas. En `ofs`: `ofswin.set_app_id(id)` antes de `ofswin.open`.
- `frame.x scroll`: área con desplazamiento propio (como el `ScrollArea` de egui). El frame se estira hasta el final del área visible y el contenido que pase de eso se desplaza dentro de él: rueda del ratón, arrastre y una barra fina en el borde derecho. Para los frames de fuera cuenta solo 40 dp, así que una lista larga no hace desplazar toda la pantalla.
- `editor.clase`: el editor acepta estilo (`fill`, `border`, `curve`, `ink`, `size`, `pad`); con foco, el borde pasa al color de acento.
- `editor` dentro de `each`: un editor por fila, cada uno con su propio texto, cursor y desplazamiento. La acción recibe el texto nuevo en `item` y la fila en `oal.edit_row` (ej.: `-> datos.cambiar(oal.edit_row, item)`). La rueda sobre un editor sin nada que desplazar desplaza el frame `scroll` de fuera.
- `oal.focus_next_editor()`: el próximo `editor` construido recibe el foco, con el cursor al final.
- `progress bar [permil=expr | value=expr] [text=expr]`: barra de progreso animada (24 dp). `permil` va de 0 a 1000 (`value`, de 0 a 100). El relleno pulsa en el color de acento; con 0 toda la barra pulsa despacio (esperando). El `text` (ej.: `"12.3%"`) va en la punta del relleno, en blanco, o fuera de él mientras el relleno es estrecho.

## Límites

- Texto: campo de texto del sistema con `oal.edit_open` (`keyboard` + `field` como alternativa); sin fuentes CJK (la Roboto del sistema no tiene japonés).
- Gestos: solo toque, arrastrar (desplazamiento) y mantener pulsado (`long=`); sin `swipe`/`pinch`. Sin `intent` ni `storage` declarativos (usa `android.start_intent` y las rutas de `android.ofs`).
- Capas: contenido (se desplaza), barra, flotante y `canvas full`; un `canvas full` por pantalla.
- Render por software: las pantallas con muchas imágenes grandes son más lentas la primera vez (decodificación PNG en OFS).
