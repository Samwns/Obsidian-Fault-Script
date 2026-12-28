# Herramientas de OFS

## Limpieza automática

Cada ejecución de `ofs build`, `ofs run` (incluido `--native`) y `ofs refract` usa su propia carpeta temporal. Al iniciar, la CLI elimina las carpetas marcadas de procesos terminados. Al salir, incluso con errores, elimina los archivos intermedios y conserva el resultado final. Tras una interrupción abrupta, la siguiente ejecución u `ofs clean` recoge los restos. Se conservan los procesos activos y los archivos del proyecto. Defina `OFS_QUARTZ_CACHE` u `OFS_MAGMA_CACHE` para compartir cachés entre ejecuciones.

## `ofs doc`: documentación generada del código

`ofs doc` lee archivos `.ofs` y genera una referencia HTML estática (como `rustdoc` o `godoc`): una página por módulo, con tarjetas de función, búsqueda y un informe de cobertura. La herramienta está escrita en OFS (`ofs/tools/ofsdoc.ofs`) y funciona en cualquier proyecto OFS.

```bash
ofs doc                          # ofs/stdlib, ofs/tools y ofs/ofscc del repositorio -> docs_api/
ofs doc mi_carpeta -o docs_api/  # cualquier carpeta (recursivo) o un solo .ofs
ofs doc --check                  # solo verifica: imprime la cobertura, no genera HTML
```

Opciones: `-o <carpeta>` (salida, por defecto `docs_api`), `--check`, `--docs <carpeta>` (los `.md` del proyecto; por defecto `docs/` si existe), `--title <nombre>`, `--repo <URL de GitHub>` (enlaza "Fuente" a la línea en GitHub), `--lang pt|en|es` (idioma de la interfaz; por defecto `OFS_LANG`). Para verlo: `cd docs_api && python3 -m http.server 8765`.

En el sitio, `build_site.ofs` ejecuta el mismo generador en cada build y une la API con la Guía en una sola navegación en `docs/ref/` (Referencia).

### Qué muestra cada módulo

- `namespace`, `monolith` (campos y tipos), `impl` (métodos), `vein`, `rift vein` (sello **exportada · abi c**), `extern vein` (sello **externa: libc/NDK**), `core` y constantes/globales.
- Firma completa: parámetros, tipos y retorno. Los nombres de `monolith` en los tipos son enlaces.
- **Llama a** (funciones conocidas usadas en el cuerpo) y **Usado por** (lo inverso, en todo el código analizado).
- **Véase también**: secciones de los `.md` de `docs/` que citan la función o el módulo.
- **Fuente**: enlace a la línea en GitHub.
- **Estrato y permisos** (A5.4 + Idea 4): sellos `stratum ...`, `claim ...` y `caprock ...` arriba de la página del módulo, leídos de la cabecera del archivo (también en la forma `//! claim`); `stratum abyss` recibe el sello "pide todo". En `--dump`, una línea `modulo|stratum ...|claim ...` por módulo que declara algo.
- Las funciones que empiezan con `_` son internas: van en una sección plegada y no cuentan para la cobertura.

### Cómo comentar el código

El comentario de una declaración son las líneas `//` contiguas inmediatamente encima (sin línea en blanco en medio), o un bloque `/** ... */`. El primer bloque del archivo, separado por una línea en blanco, describe el módulo.

```ofs
// hashmap: tabla hash entero -> entero (comentario del módulo).
//
//   forge m = hashmap.new(64)
//   hashmap.set(m, 42, 7)

namespace hashmap {
    // Crea una tabla con capacidad inicial `cap`.
    //
    // El primer párrafo es el resumen (aparece en la búsqueda y los índices).
    // Las líneas con 2+ espacios de sangría se vuelven bloque de código;
    // `nombre` se vuelve enlace cuando existe en el código.
    // @param cap capacidad inicial (una potencia de 2 es mejor)
    // @returns el identificador de la tabla
    // @example
    //   forge m = hashmap.new(64)
    vein new(cap: ingot) -> ingot {
        return _alloc(cap);
    }
}
```

| Marca | Efecto |
|---|---|
| `@param nombre texto` | descripción en la tabla de parámetros |
| `@returns texto` | descripción del retorno |
| `@example` | el resto del comentario se vuelve bloque de código |
| `` `nombre` `` | enlace a la función, tipo o módulo, si existe |
| `// ──── título ────` / `// ----` | línea decorativa, ignorada |

Limitaciones: las llaves `{` de `namespace`, `impl`, `monolith` y del cuerpo de `vein` deben estar en la misma línea que la declaración (estilo del stdlib).

### Cobertura ("qué falta documentar")

La página **Cobertura** (y la salida de `ofs doc --check`) muestra:

1. cuántas funciones públicas (`vein`/`rift vein` sin `_`) tienen comentario, por módulo y en total, con el porcentaje y la lista de lo que falta;
2. las funciones **citadas en `docs/*.md` que no existen en el código**: `modulo.funcion(` cuando `modulo` es un módulo o namespace conocido, y un nombre con `_` citado entre comillas invertidas con paréntesis de apertura que no existe en ningún lugar. Los nombres `fault_*`, las funciones definidas como ejemplo en los bloques de código de los propios `.md` y las firmas de ejemplo (`` `f(x) -> T` ``) no cuentan.

`ofs doc --check` sale con código **1** si hay una función citada inexistente, para usar en CI:

```bash
ofs doc --check || exit 1
```

### Prueba

`ofs/tests/ofsdoc/run.sh` compara el extractor con `ofs/tests/ofsdoc/expected.txt` (nombres, firmas, comentarios, llama a/usado por) y verifica el código de salida de `--check`.

## `ofs fmt`: formateador

`ofs fmt` formatea código `.ofs` (herramienta escrita en OFS, `ofs/tools/ofsfmt.ofs`).

```bash
ofs fmt archivo.ofs     # reescribe en el sitio
ofs fmt src/            # carpeta, recursivo (solo .ofs); sin destino = carpeta actual
ofs fmt --check [rutas] # CI: lista lo que cambiaría y sale con código 1
ofs fmt --diff [rutas]  # muestra el diff, no escribe
ofs fmt --stdin         # lee la entrada estándar, escribe en la salida (editores)
ofs fmt --semi [rutas]   # añade solo el `;` que falta (sin reformatear)
ofs fmt --semi --fmt [rutas] # `;` que falta y formateo normal juntos
```

Reglas: sangría de 4 espacios (las líneas de continuación dentro de `(`/`[` o tras un operador reciben +4), `{` en la misma línea, espacio alrededor de operadores binarios y después de `,` y `:`, como máximo una línea en blanco seguida, sin espacios al final de línea, un `\n` al final del archivo. Se mantienen los saltos de línea del autor, y los comentarios, las cadenas y las líneas `attach` nunca se modifican.

Garantías (probadas en `ofs/tests/fmt/run.sh`): formatear dos veces da el mismo archivo y el IR de `ofscc` del original y del formateado es idéntico (el programa no cambia). Pendiente: salto automático de líneas de más de 100 columnas y ordenación de `attach`.

**`--semi`: el `;` que falta.** Añade el `;` al final de cada instrucción que el compilador exige (`forge`/`const`, `return`, `break`, `continue`, `throw` y expresiones), sin compilar y sin tocar nada más: el texto queda igual y solo gana los `;`. Sirve para bibliotecas que no compilan solas (`attach` relativo). Las reglas son las del parser de ofscc: no entran en cabeceras de `cycle`, en la `}` de un bloque, en líneas `attach`/`extern`/`claim` ni en campos de `monolith`/`strata`; `-`, `*` y `&` al inicio de una línea nueva empiezan otro comando. Dentro de `namespace`, los `forge` del cuerpo también llevan `;`. Con `--check --semi` lista los archivos que aún les falta `;` y sale con código 1. `--fmt` junto aplica también el formateo normal. Probado en `ofs/tests/fmt/run.sh`: quitados los `;`, `--semi` restaura el original en archivos reales, y el número de `;` añadidos es el que el compilador reporta con `OFS_SEMI=warn`.

En VS Code la extensión registra `ofs fmt --stdin` como formateador; para formatear al guardar: `"[ofs]": { "editor.formatOnSave": true }`.

## `ofs test`, `ofs twin`, `ofs polish`

```bash
ofs test [--run] [--twin] [carpeta]   # por defecto: ./tests
ofs twin archivo.ofs
ofs polish [--check] [--diff] [destinos]
```

- `ofs test`: busca los `*.ofs` con un `.expected` al lado, compila y ejecuta cada uno (nativo; `--run` usa el interpretado; `--twin` también compara ambos modos) y compara la salida con el `.expected`. Imprime `ok`/`FAIL` por archivo y un resumen; sale con 1 si alguno falla. Los `.ofs` sin `.expected` se ignoran.
- `ofs twin`: ejecuta el programa interpretado y nativo en directorios temporales y compara stdout, código de salida y stderr normalizado. Imprime `iguais` (iguales, código 0) o la primera diferencia (código 1). `OFS_TEST_TIMEOUT` fija el límite por ejecución (30 s por defecto).
- `ofs polish`: alias de `ofs fmt`, mismas opciones.

## Optimización del IR: `OFS_OPT` y `ofs build --debug`

Llamar a `ofscc` directamente (`OFSCC_MODE=build-ir`, sin el launcher) sigue el mismo `OFS_OPT`: `0` va a `llc`; `1`, `2`, `3` y `s` pasan por `clang -O<n>` (o `opt` + `llc` sin clang). Diferencia: el launcher pone `OFSCC_LAA_GUARD=0` solo con clang 15 o más nuevo; al llamar al driver directamente, defina la variable a mano para obtener el mismo objeto.

```bash
ofs build app.ofs              # OFS_OPT=2 (por defecto): optimiza el IR y clang con -O2
OFS_OPT=s ofs build app.ofs    # optimiza por tamaño (-Os)
ofs build app.ofs --debug      # igual que OFS_OPT=0: el IR sale sin optimizar, para depurar
```

- `OFS_OPT=0|1|2|3|s` elige el nivel de optimización del IR y de clang en `ofs build`. Por defecto es `2`. `--debug` equivale a `OFS_OPT=0`. Otro valor muestra `ofs: OFS_OPT deve ser 0, 1, 2, 3 ou s` y sale con código 2.
- **Recomendación para kernels (medida en Migmatite, 29/11):** mantenga la guarda de LLVM activa, es decir, no defina `OFSCC_LAA_GUARD=0` para un kernel. Con la guarda por defecto, `make verify` pasó en 3 de 3 ejecuciones (prueba "Ring 3 timer preemption" con 33 y 34 preempciones). Con `OFSCC_LAA_GUARD=0`, la misma prueba falló en 3 de 3 (`laps=6`, exige 10; la barrera de bucle baja de 473 a 50 en el IR del kernel). El programa no da un resultado incorrecto; la prueba de tiempo es la que se vuelve sensible.
- Con optimización, el programa solo se enlaza con las bibliotecas que usa (`--as-needed`). Con `OFS_OPT>0` y clang 15 o más nuevo, la guarda de LLVM 14 queda desactivada (`OFSCC_LAA_GUARD=0`), salvo que definas `OFSCC_LAA_GUARD` por tu cuenta.
- `ofs build --target windows` genera un `.exe` x86-64 (mingw): winpthreads se enlaza estáticamente (el `.exe` no necesita `libwinpthread-1.dll`) y el runtime es `magma_win.o`. Para probar en wine: `ofs/tests/windows_wine/run.sh` (hilos, asignación en línea y audio). La ruta `lld-link` (sin mingw) no está validada.
- `OFS_TEST_OPT=0|1|2|3|s` (solo para `tests/parity/run.sh` y `ofs/tests/regress/run.sh`) elige el nivel `-O` con que se compilan los binarios nativos y el runtime de prueba. El valor por defecto es `2`, igual que `ofs build`; `0` vuelve al `-O0` anterior.
- `OFS_TEST_ALIGN=0..12` (mismas pruebas) es la alineación de las funciones del programa, como exponente de 2. Por defecto es `6`, igual que `OFS_ALIGN` en `ofs build`; `0` lo desactiva. Solo aplica al IR del programa: el runtime de prueba no cambia.
- En Windows, `ofs.ps1` tiene el mismo `OFS_OPT` (por defecto 2; `--debug` = 0) y el mismo `OFS_ALIGN` (por defecto 6; `0` lo desactiva), con el mismo mensaje y código de salida 2 para un valor inválido.
- La salida del programa es la misma en todos los niveles (prueba: `ofs/tests/opt/run.sh`). Cambian el tiempo de ejecución y el tamaño del binario. Usa `--debug` para revisar el IR que genera el compilador, sin el trabajo del optimizador.
- Los errores de ejecución (división entre cero, índice fuera de límite, array nulo) salen con el mismo mensaje y código 1 en ambos niveles.

## `ofs assay` y `ofs build --release`: contratos

```bash
ofs assay archivo.ofs          # casos limite de las veins con contrato
ofs build --release app.ofs    # binario sin las comprobaciones de contrato en ejecucion
```

- `ofs assay`: para cada vein con `bearing`/`settle` (o parámetro `mineral`) y solo parámetros enteros, llama a la vein en los límites de las reglas (el valor de la frontera y ±1; un parámetro sin límite usa -1, 0 y 1; hasta 64 casos por vein), interpretado. Los casos fuera del `bearing`/`grain` se listan con `--` y no se ejecutan; los demás muestran `ok` después de que `settle` compruebe el resultado. La primera violación se detiene con `ofs: [CONTRATO VIOLADO ...]` en stderr y código 1. Sin ninguna vein elegible, lo dice y sale con 0. El `core main` del programa no se ejecuta.
- Comprobaciones de contrato en ejecución: activas en `ofs run` y en `ofs build` por defecto; `ofs build --release` (u `OFS_CONTRACTS=0` en cualquier modo) las quita. La comprobación estática (`[ERRO DE CONTRATO]`) vale siempre. Reglas en `docs/es/LANGUAGE_REFERENCE.md`, sección 4.
- `ofs doc` muestra los contratos: la página de la vein gana la tabla **Contratos** (`bearing`/`settle`) y cada `mineral` aparece entre los tipos, con la base en la firma y las `grain` en la misma tabla.

## `ofs check`: estrato y permisos de los módulos

Después de verificar, `ofs check` lista cada módulo que declara o usa bajo nivel (el principal y cada `attach`), con el estrato y los claims (regla en `docs/es/LANGUAGE_REFERENCE.md`, sección 12, "Estrato y permisos por módulo"):

```
Estrato e permissoes (stratum / claim) por modulo:
  app.ofs (principal): stratum fault (padrao), claim abyss
  stdlib/fs.ofs: stratum fault (padrao), claim rift
  plugins/cru.ofs: stratum fault (padrao), sem claim  [usa sem claim: rift]
  caprock do principal: os anexados podem pedir rift, abyss
```

`[usa sem claim: ...]` es lo que produce `[AVISO DE PERMISSAO]` (error con `OFS_STRICT_FAULT=1`); `[claim sem uso: ...]` es un claim que el módulo no usa. No aparece con `OFS_PROGRESS=json` (el JSON de la extensión no cambia).

## `ofs refract`: edición en vivo (Fault Refract)

`ofs refract` ejecuta el programa interpretado y aplica cada edición guardada **sin reiniciar y sin perder el estado**: la vein editada reemplaza a la antigua en su próxima llamada, y globales, arrays y objetos conservan los valores que ya tenían.

```bash
ofs refract app.ofs            # ejecuta y observa app.ofs y sus attach locales
ofs refract --quiet app.ofs    # sin avisos de cambio (errores y rechazos se siguen mostrando)
ofs refract ofs/examples/refract_demo.ofs   # ejemplo: edite desenhar/atualizar y guarde
```

- **Observa** el archivo principal y los `attach` locales (la stdlib instalada y el runtime quedan fuera). La comprobación ocurre entre llamadas de vein, cada `OFS_REFRACT_PERIOD` ms (200 por defecto), y solo recompila cuando el contenido queda igual durante un período (el editor puede estar guardando).
- **Ediciones sin guardar (lava).** En VS Code el cambio vale **sin guardar**: con la extensión (configuración `ofs.refract.liveEdits`, activada por defecto), ~250 ms después de la última tecla el contenido del editor va a un borrador, la *lava*, en `${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>/lava/<ruta absoluta del archivo sin la primera barra>` (en Windows, `%TEMP%\ofs-refract\lava\C\...`). Para cada archivo observado, la Refract usa el que cambió por último: la lava o el archivo del disco. Guardar, cerrar el archivo o deshacer todo borra la lava y la Refract vuelve al disco; una lava que ya existía cuando la Refract empezó solo vale si cambia. No hay nada que configurar: la Refract crea la carpeta (0700, del propio usuario) y deja `pulse/<pid>` mientras corre, y la extensión solo escribe la lava si hay un `pulse` de un proceso vivo (sin Refract corriendo, no se escribe nada). `OFS_REFRACT_DRAFT=0` apaga la lava (en la Refract; en la extensión, `ofs.refract.liveEdits: false`). Fuera de VS Code hay que **guardar** (o activar el guardado automático del editor: para la Refract es igual que guardar).
- **Escritura incompleta.** Con la fuente viniendo de la lava, el código pasa por estados inválidos mientras escribes: la versión en ejecución sigue y el error **solo aparece si el contenido se queda quieto con el error por ~1 s**, una vez (el mismo error no se repite; `erro de compilacao no rascunho do editor (acima); a versao em execucao continua`). Cuando vuelve a compilar, el cambio es normal. La estabilidad de siempre (solo recompila con el contenido igual por un período) sigue valiendo.
- **Error de compilación** (sintaxis, tipo, attach): el diagnóstico va a stderr y la versión en ejecución continúa. Corrija y guarde de nuevo.
- **Solo cambia lo que cambió**: cada vein se compara con la versión en ejecución. Entran veins y globales nuevos (un global nuevo empieza con su valor inicial; los existentes conservan su valor aunque el inicializador cambie en el texto).
- **Veins nativas** (cristalizadas o con `quartz`) se recompilan en un `.so` nuevo en segundo plano, junto con las veins nativas que las llaman; hasta que el `.so` esté listo, la versión nueva se ejecuta interpretada. Las veins con `quartz` se compilan antes del cambio (no pueden interpretarse).
- **Una firma compatible se acepta** aunque la vein esté en uso (ola 4): parámetros antiguos iguales y al principio, un parámetro nuevo al final **con valor por defecto** (`vein versao(k: stone = 7)`), el mismo retorno, un retorno que era `void`, un entero estrecho donde era `stone` o `f32` donde era `crystal`. Las llamadas antiguas reciben el valor por defecto. Mensaje: `a assinatura de 'versao' mudou de ()->stone para (stone)->stone: compativel (1 parametro novo com padrao: k)`.
- **Un `monolith` con instancias vivas migra** (ola 4): un campo nuevo recibe el valor por defecto del tipo, un campo eliminado desaparece, el orden puede cambiar y un campo numérico puede cambiar de tipo convirtiendo el valor (`stone`↔`crystal`↔enteros estrechos↔`bool`). Las instancias se reescriben en su lugar (los punteros a ellas siguen valiendo): en la Refract cada instancia nace con 64 bytes de holgura. Mensaje: `monolith 'Ponto' migrado ao vivo (2 instancias); campo(s) novo(s) com o valor padrao: z; convertido(s): y stone->crystal`.
- **Rechazos** (el programa sigue con la versión antigua y el mensaje dice qué requiere reinicio): firma incompatible de una vein que una vein en ejecución todavía llama (o entregada a C como callback, o usada como valor), vein eliminada que alguien en ejecución todavía llama, campo de `monolith` vivo que cambia a un tipo que no se convierte (p. ej. `stone` → `obsidian`) o que crece más allá de la holgura, global que cambió de tipo, `extern` con firma nueva, variantes de `strata` eliminadas o reordenadas.
- **Los bucles cambian en medio (OSR, ola 4).** Un bucle en ejecución en una vein editada (incluido el `while` de `main`, que nunca retorna) pasa a la versión nueva en su próxima cabecera, con las variables locales como están; el resto de la vein después del bucle también es el nuevo. Una variable nueva antes del bucle recibe su valor inicial en el momento del cambio, una eliminada desaparece; si una cambió de tipo, o el bucle está dentro de `cycle`/`match`/`bedrock`, el bucle termina en la versión antigua (mensaje `o laco de 'main' segue na versao antiga: ...`). Un bucle que pasó a nativo por OSR vuelve al intérprete por la cabecera cuando el archivo cambia (el bucle nativo pregunta cada 65536 vueltas) y después vuelve a ser nativo con la versión nueva. Fuera de un bucle, la vein en ejecución termina en la versión antigua y la nueva vale en la próxima llamada.

Mensajes en stderr (cortos, con prefijo `ofs refract:`): `observando app.ofs; salve (ou so edite, no VS Code) para refratar`, `2 veins refratadas (desenhar, atualizar)`, `1 vein nova (pulsar)`, `1 global novo (bonus)`, `recristalizando em segundo plano: desenhar`, `desenhar: cristalizada(s) de novo (.so novo)`, `laco de 'main' continua na versao nova (OSR)`, `variavel(is) nova(s) antes do laco, com o valor inicial: extra`, `erro de compilacao (acima); a versao em execucao continua`, `troca recusada: ...`.

Variables: `OFS_REFRACT_PERIOD` (ms, 10 a 60000), `OFS_REFRACT_DRAFT=0` (ignora la lava), `OFS_REFRACT_QUIET=1` (igual que `--quiet`), y las de la cristalización (`OFS_CRYSTALLIZE`, `OFS_CRYSTALLIZE_THRESHOLD`, `OFS_OSR=0` para desactivar la OSR nativa, `OFS_QUARTZ_CACHE`, `OFS_VERBOSE=1`). Sin el wrapper: `OFS_REFRACT=1 OFSCC_MODE=run OFSCC_INPUT=app.ofs ofscc`. Disponible en Linux y macOS (la parte nativa necesita un `ofscc` enlazado con `-rdynamic`); para el celular, ver `ofs refract --remote` abajo.

Prueba: `ofs/tests/refract/run.sh` (cambio interpretado, cambio de vein cristalizada, error de compilación, firma rechazada, vein y global nuevos, wrapper `--quiet`, contratos, geode; ola 4: OSR en el bucle de `main`, OSR de un bucle nativo, migración de `monolith`, firma compatible aceptada; lava: el borrador cambia la vein con el disco intacto, un borrador con error no cambia ni habla antes de ~1 s, borrar el borrador vuelve al disco, `OFS_REFRACT_DRAFT=0`, y la parte del PC del `--remote` sin dispositivo).

### `ofs refract --remote`: en el celular (L3)

```bash
ofs refract --remote app.oal               # o un app.ofs con android_event
ofs refract --remote app.oal --serial <id>
ofs build --target android app.oal --refract --install   # solo el APK de depuración
```

La app corre **nativa en el dispositivo** y el PC envía solo las veins editadas: el build `--refract` pone una celda de despacho por vein y el agente `geophone` (socket abstracto `ofs-refract.<paquete>`, alcanzado con `adb forward`); en cada guardado el PC compara vein a vein con el manifiesto que mandó la app, aplica las reglas de seguridad, compila el parche con el clang del NDK (`-shared -fPIC`, enlazado contra la lib de la app) y lo envía; la app hace `dlopen`, cambia las celdas entre dos eventos del hilo principal y responde. Mismo proceso, globales en la misma dirección. Mensajes (prefijo `refract:`): `conectado a <pacote> (pid N, geracao G, ...)`, `alteradas: painel.texto`, `novas: painel.rotulo`, `religadas (chamam uma vein sem celula): ...`, `geracao 2 aplicada no app em 3 ms: ...`, `recusada: a assinatura de 'painel.somar' mudou (()->void -> ()->stone): ...`, `o programa nao compila; o app segue como estava`, `o app recusou o remendo: dlopen: ...`. Detalles, reglas, protocolo y seguridad (el agente solo existe en builds `--refract` y solo acepta el uid de `adb`, root o la propia app) en [ANDROID.md](ANDROID.md#edición-en-vivo-en-el-dispositivo-fault-refract-l3). Prueba en el dispositivo: `ofs/tests/refract/android.sh` (se omite sin dispositivo; mismo PID antes y después, contador conservado, vein nueva, rechazo, error de compilación). La lava también vale aquí: el PC lee el borrador del editor de los archivos observados (el `.oal` y los `.ofs` locales) con la misma regla y el mismo silencio de ~1 s para errores de escritura.

## `ofs fossil`: grabar una ejecución y volver en el tiempo

`ofs fossil` ejecuta el programa interpretado y graba en un archivo `.fossil` todo lo que viene de fuera y no es determinista. `ofs fossil replay` lo ejecuta de nuevo devolviendo los valores grabados en lugar de esas llamadas, sin tocar el mundo real, y la salida sale idéntica. Con `--to`, `--back` y `--dig` se puede parar en cualquier punto de la ejecución y volver en el tiempo.

```bash
ofs fossil app.ofs                       # ejecuta y graba app.fossil (-o otro.fossil)
ofs fossil replay app.fossil             # reproduce: misma salida, sin leer entrada, reloj, archivos...
ofs fossil replay app.fossil --to 120    # para antes del paso 120 y muestra locales y globales
ofs fossil replay app.fossil --to L42    # primera vez que se ejecuta la linea 42 del principal
ofs fossil replay app.fossil --to util.ofs:7   # linea de un attach local
ofs fossil replay app.fossil --to pesar  # entrada en la vein pesar
ofs fossil replay app.fossil --to L42 --back 10   # 10 pasos antes de ese punto
ofs fossil replay app.fossil --back 5    # 5 pasos antes del final
ofs fossil replay app.fossil --dig       # modo interactivo (abajo)
ofs fossil replay app.fossil --to L42,pesar  # varios alvos: un replay por alvo, con encabezado '== --to <alvo>'
```

**Qué se graba.** Toda llamada externa pasa por el Rift del intérprete (`extern vein`, `rift vein` y las veins nativas del runtime, como `ofs_read_line`), y cada símbolo tiene una política:

- **mundo** (grabado; en el replay no se llama): entrada (`read`, `fgets`, `fread`, `getchar`, `ofs_read_line`, `recv`, `SSL_read`, `getrandom`), reloj (`time`, `clock_gettime`, `gettimeofday`, `clock`, `localtime(_r)`, `pulse.now_ms`, `sleep`/`usleep`, que en el replay no esperan), aleatorio (`rand`, `random`, `drand48`, `srand`, `arc4random`...), entorno (`getenv`, `ofs_getenv`), proceso (`getpid`), archivos y red (`fopen`, `fclose`, `fseek`, `open`, `close`, `stat`, `socket`, `connect`, `accept`, `system`, `remove`...). Graba el retorno y **los bytes que C escribió en el buffer del programa** (`read` → `r` bytes, `fgets` → el texto, `fread` → `r * tamaño`, `clock_gettime` → 16 bytes...). En el replay los bytes van al buffer actual (la dirección cambia de una ejecución a otra; el argumento es el mismo). El texto devuelto por C (`getenv`, `ofs_read_line`) vuelve como copia; `FILE*`/`DIR*` vuelven como valor opaco que solo sirve a las llamadas grabadas.
- **salida** (`write`, `fwrite`, `fputs`, `fputc`, `fprintf`, `fflush`, `printf`, `puts`, `putchar`, `send`, `SSL_write`): graba el retorno y un hash de los datos. En el replay, la salida a la consola (fd 1/2, `stdout`/`stderr`) se ejecuta de verdad; a archivo o red se vuelve un **no-op comprobado**: si los datos cambiaron, `ofs fossil: aviso: a saida de 'fputs' (evento 13) difere da gravada`.
- **lo demás** (funciones puras de C, `strlen`, `snprintf`, `malloc`, `memcpy`, matemática): se ejecuta de verdad en los dos modos. `OFS_FOSSIL_WORLD="mi_fn:otra"` trata funciones propias como mundo (solo el retorno).
- `echo` es del intérprete y se repite solo. Argumentos de línea de comandos: el lenguaje todavía no lee `argv`, así que no hay nada que grabar.

**La cristalización y la OSR quedan apagadas** durante `ofs fossil` y el replay: el código nativo no pasa por el gancho de las llamadas externas ni cuenta pasos. Las veins con `quartz` siguen nativas (aviso: las llamadas externas hechas dentro de ellas no se graban).

**Formato** (versión 1, texto con cargas brutas prefijadas por el tamaño; ver `ofs/ofscc/fossil.ofs`):

```
OFS-FOSSIL 1
S <hash del fuente> <n>\n<ruta del programa>
E <simbolo> <rk> <valor> [<bits float> [<hash de la salida>]]   una llamada
<n>\n<bytes>                     texto devuelto (rk 1) o bloque nuevo (rk 3)
M <arg> <n>\n<bytes>             memoria escrita por C en el argumento
F <pasos> <eventos> <codigo>     fin
```

`rk`: 0 = valor bruto, 1 = texto, 2 = el propio argumento (`fgets` devuelve el buffer), 3 = bloque de memoria nuevo (`localtime`). Los ceros del final de la línea `E` se omiten. Un programa con 200 mil `rand()` graba 3,9 MB.

**Programa modificado.** La cabecera guarda el hash del contenido del principal y de los `attach` locales. Si cambió: `ofs fossil: aviso: o programa mudou desde a gravacao (o hash do fonte difere); o replay pode divergir`. Si el programa hace otra llamada externa distinta de la grabada, el replay para con código 3: `o replay divergiu no evento 1 (passo 2): a gravacao tem 'time', o programa chamou 'rand'`. Al final se compara el número de pasos con el grabado. Sin `OFSCC_INPUT`, el replay usa la ruta de la cabecera.

**Volver en el tiempo.** Un *paso* es un statement ejecutado (los del `main`, de las veins llamadas y de la inicialización de los globales), contado igual al grabar y al reproducir. `--to` para **antes** del paso y muestra dónde está y las variables (locales de la vein y globales declarados en los archivos del programa; arrays y `monolith` por dentro):

```
fossil: passo 28 | mundo.ofs:22 | vein pesar
  22 |     acumulado = acumulado + peso
  locais:
    nome: obsidian = "samuel"
    sorte: stone = 769
    peso: stone = 1369
  globais:
    acumulado: stone = 0
```

La salida del programa no aparece hasta ese punto. Para volver, el replay guarda **capas**: cada `--layer N` pasos (por defecto 2000) el proceso entero se duplica con `fork` (copia bajo demanda: variables, heap del intérprete, memoria cruda y la de C) y la copia duerme. Ir a un paso anterior despierta la capa más cercana antes de él, que reejecuta (sin salida) hasta el paso; la línea de tiempo actual termina. Hay como máximo 32 capas: al pasar de eso se queda una sí y otra no, y el intervalo se duplica. El proceso que espera el shell se vuelve un supervisor que solo recibe el código de salida (en Linux es "subreaper", así que nota si la ejecución se cae: `ofs fossil: o replay caiu (sinal 9)`).

**Modo interactivo** (`--dig`, o `-i`): empieza en el paso 1 (o en el `--to`) y lee comandos del terminal (las palabras son en portugués, con el tema del lenguaje; los atajos de una letra son los de siempre):

| comando | atajo | qué |
|---|---|---|
| `segue [n]` | `n` | avanza n pasos mostrando la salida del programa |
| `cava [n]` | `b` | vuelve n pasos en el tiempo ("cavar") |
| `ir <destino>` | `g` | va a un paso (antes o después), `L<linea>`, `archivo.ofs:<linea>` o vein (linea y vein buscan hacia adelante; sin ocurrencia por delante, queda en el paso de la petición con el aviso `o alvo nao aparece depois do passo N; ficou no passo N`) |
| `ver <nombre>` | `p` | muestra una variable (local y después global) |
| `estrato` | `e` | locales y globales; los Array y monolith con elementos ocupan varias líneas (elementos con 8 espacios, cierre con 4), que el DAP lee como un solo valor |
| `onde` | `w` | paso, ruta completa del archivo:linea, vein, el texto de la linea y la pila (una linea `fossil: quadro N | archivo:linea | vein nombre` por marco, 0 = la cima) |
| `sai` | `q` | termina |

Al final del programa el modo sigue (`fossil: fim do programa (passo 47, codigo 0)`) y `cava`/`ir <paso>` siguen funcionando; un error de ejecución también cae en el prompt.

**Costo** (Ryzen 5 5600GT, `bench/ofs/fib.ofs` interpretado, `fib(35)`, 74,6 millones de pasos): puro 6,21 s (antes de este cambio: 6,42 s, o sea, el intérprete sin grabación no se volvió más lento); grabando 6,40 s (+3%); replay 6,43 s. Con muchas llamadas externas el costo es por llamada: 200 mil `rand()` tardan 0,05 s puro, 0,32 s grabando (cada evento va al disco en el momento, para que un programa que se cae deje la grabación hasta la caída) y 0,14 s con `OFS_FOSSIL_SYNC=0` (graba al final); el replay tarda 0,12 s.

Variables (sin el wrapper): `OFS_FOSSIL=record|replay`, `OFS_FOSSIL_FILE=arch.fossil`, `OFS_FOSSIL_TO`, `OFS_FOSSIL_BACK`, `OFS_FOSSIL_DIG=1`, `OFS_FOSSIL_LAYER`, `OFS_FOSSIL_SYNC=0`, `OFS_FOSSIL_WORLD`; p. ej.: `OFS_FOSSIL=record OFS_FOSSIL_FILE=app.fossil OFSCC_MODE=run OFSCC_INPUT=app.ofs ofscc`. Grabar y reproducir funcionan donde funciona `ofs run`; volver en el tiempo (`--back`, `--dig`, `cava`) necesita `fork` (Linux, Android/Termux, macOS; en Windows solo `--to` hacia adelante).

**VS Code:** los comandos `OFS: Fossil: Go to a Point of a Recording`, `Fossil: Next Step` y `Fossil: Previous Step` ejecutan `ofs fossil replay --to`, muestran el estado en el canal "OFS Fossil" y marcan la línea del paso en el editor. El depurador (DAP) usa esta grabación: ver "Depurador (DAP) sobre el `fossil`" más adelante.

Límites conocidos: `scanf`/`fscanf` (salidas por punteros variádicos) y funciones que llenan estructuras fuera de la tabla no restauran la memoria (use `read`/`fgets` + `sscanf`, que es puro); las apps de UI (eventos X11/Android) no se graban; las llamadas por valor de vein que viene de C (`call_native_sig`) se ejecutan de verdad.

Prueba: `ofs/tests/fossil/run.sh` (graba un programa con entrada estándar, reloj, aleatorio, entorno, archivo y `rift vein` con `bind`; reproduce con todo cambiado y comprueba la salida idéntica y el archivo no reescrito; `--to` por paso, línea, `archivo:linea` y vein con el valor de las variables; `--back` con capas cada 7 y 2000 pasos; `--dig` con `ir`/`ver`/`segue`/`cava`/`estrato`; programa modificado avisa y diverge; no queda ninguna capa; varios alvos (`--to a,b` y `--to` repetido) por el wrapper, un replay por alvo, en orden).

## Diagnósticos en JSON y `ofs symbols` (para editores)

**Diagnósticos en JSON.** Con `OFS_PROGRESS=json`, cada error y aviso de compilación (sintaxis, tipos, `attach`, estrato, permiso, contrato, arena, geode...) sale como **una línea JSON** en la salida estándar, en cuanto se encuentra. Sin `OFS_PROGRESS=json`, el texto es el de siempre (las pruebas de `regress` comparan esos mensajes). Con `OFS_PROGRESS=json` las etapas también salen en JSON en `ofs run` (antes de la salida del programa, que no cambia), `ofs tokens` y `ofs ast` (antes de la lista de tokens o del AST) y en `ofs refract`.

```json
{"kind":"diagnostic","level":"fault","category":"ERRO SINTATICO","file":"indice_erro.ofs","line":6,"col":19,"msg":"expected expression","hint":"confira delimitadores ({}, (), []), pontuacao ou palavras reservadas.","context":"  --> token encontrado: ';'"}
```

| Campo | Significado |
|---|---|
| `kind` | siempre `"diagnostic"` |
| `level` | `"fault"` (error), `"warn"` (aviso) o `"note"` |
| `category` | la etiqueta del texto: `ERRO SINTATICO`, `ERRO SEMANTICO`, `ERRO DE TIPO`, `AVISO DE PERMISSAO`... |
| `file`, `line`, `col` | archivo, línea y columna (1-based; la columna es el inicio del token, en caracteres; `0` cuando no hay). `file` es `""` cuando no hay archivo |
| `msg` | el mensaje |
| `hint` | la sugerencia, si la hay (sin el prefijo `dica:`) |
| `context` | líneas extra que el texto muestra antes de la sugerencia, si las hay (por ejemplo, el token encontrado) |

Los textos salen con escape JSON de verdad: comillas, barra invertida y caracteres de control (`\\n`, `\\t`, `\\u00XX`); los acentos (UTF-8) pasan tal cual. Cada línea es JSON válido (`json.loads` línea por línea). Los eventos de etapa (`stage_start`, `stage_end`, `finished`) siguen como antes. Los diagnósticos salen en el momento, así que un error de sintaxis sale antes del resumen final.

**Nota sobre la columna.** La columna es la del **inicio** del token, contada en caracteres (no en bytes UTF-8), desde 1. El `;` automático sigue usando el fin del token en bytes (campo interno `ecol` del lexer).

**`ofs symbols`: índice de definiciones y referencias.** `ofs symbols archivo.ofs` (o `OFSCC_MODE=symbols`) imprime **un documento JSON** con lo que el programa define y usa, incluidos los módulos anexados. Es la base de un servidor LSP (ir a la definición, referencias, renombrar, completar y ver información al pasar el ratón).

```json
{"kind":"symbols","version":1,
 "files": ["indice.ofs"],
 "definitions": [
  {"id":"indice.ofs:16:6:soma","name":"soma","kind":"vein","signature":"(a: stone, b: stone) -> stone","container":"","file":"indice.ofs","line":16,"col":6,"length":4,"local":false},
  ...
 ],
 "references": [
  {"name":"total","file":"indice.ofs","line":18,"col":5,"length":5,"role":"write","def":"indice.ofs:17:11:total"},
  ...
 ],
 "diagnostics": []
}
```

- `definitions`: `id` (`archivo:línea:columna:nombre`, el mismo para el mismo fuente), `name`, `kind` (`vein`, `core`, `forge`, `const`, `monolith`, `field`, `strata`, `variant`, `habit`, `method`, `namespace`, `extern`, `rift`, `attach`, `param`), `signature`, `container` (monolith, strata, namespace o impl), `file`, `line`, `col` (inicio del nombre), `length`, `local` (`true` para parámetros y locales, con alcance léxico). Las llamadas de método (`r.area()`) salen con la definición del método (`Rect__area`), y las instancias de genérico (`Caixa<stone>`) como `Caixa__stone`, con el nombre que usa el compilador en el IR.
- `references`: `name`, `file`, `line`, `col` (inicio del uso), `length`, `role` (`read`, `write`, `call`, `field`, `type`) y `def` (el `id` de la definición, o `null` cuando no resuelve, como las funciones integradas del `echo`).
- `diagnostics`: los mismos objetos de la sección anterior.
- Los miembros de namespace salen sin el prefijo (`util.dobro` aparece como `dobro`, con `container` `util`).

Límites: la resolución es por alcance léxico y por nombre, con el comprobador de tipos para métodos y genéricos. Lo que no tiene definición en el código (como `echo`) queda con `def: null`. Con un error de sintaxis, el índice sale con el diagnóstico y con lo que el parser pudo leer (en un error dentro de una vein, el resto de esa vein puede faltar). Sale con código 0: el error está en `diagnostics`. La fixture es `ofs/tests/symbols/indice.ofs`.

Prueba: `ofs/tests/symbols/run.sh` (JSON válido en todo archivo de error de `regress`; escape de comillas, barra, tab y UTF-8; definiciones, firmas, alcances y referencias; archivo con error de sintaxis; `./.ofs/libs` del proyecto).

## `ofs lsp`: servidor de lenguaje para editores

`ofs lsp` inicia el servidor de lenguaje (LSP) de OFS por stdio: el editor habla el protocolo y el servidor analiza el código con el compilador. Necesita Node.js 18 o más nuevo. El servidor es `src/vscode-extension/src/lsp/server.js`, sin dependencias.

```bash
ofs lsp        # lee y escribe LSP en stdin/stdout (quien lo inicia es el editor)
```

- **Diagnósticos:** `ofs check` en JSON (sintaxis, semántica y tipos), también para el texto sin guardar. La columna del compilador es en caracteres y apunta al inicio del token; el servidor la convierte a índices UTF-16 y marca el token entero. Cada archivo abierto muestra su propio análisis; un archivo anexado que no está abierto muestra lo que reportan los archivos que lo anexan (unión, sin repetir).
- **Definición, referencias y renombrar:** `renombrar` rechaza símbolos sin definición en el código (como `echo`), definiciones de la stdlib y palabras reservadas. Referencias y renombrar cubren el proyecto: los archivos del workspace que anexan el archivo (`attach {F:...}`, directo o indirecto, hasta 4 niveles) entran con su `symbols` (el texto del editor, si está abierto). Antes de editar, renombrar comprueba que el texto de cada posición es el nombre antiguo; si no lo es, rechaza.
- **Completar:** definiciones visibles (locales por encima del cursor), campos después de `x.`, palabras clave, tipos y, después de `attach {`, los módulos.
- **Hover:** la firma (de `ofs symbols`) y la documentación: el bloque `//` justo encima de la declaración, con `@param`, `@returns` y `@example` (ver "Cómo comentar el código").

En cada cambio (con 350 ms de pausa) el servidor ejecuta `check` y `symbols` sobre el fuente. El texto sin guardar va a un archivo temporal `.<nombre>.lsp-<pid>-<n>.ofs` junto al original (para que los `attach` relativos se resuelvan) y se borra enseguida. Un análisis a la vez.

**Límites:** el escaneo de anexos conoce solo `attach {F:ruta}` (no `attach {módulo}`), hasta 3000 archivos fuera de `stdlib`, `dist`, `bootstrap` y `node_modules`; renombrar un genérico instanciado se rechaza (el compilador no da la posición exacta en el fuente).

**En la extensión:** la opción `ofs.lsp.enabled` (por defecto `false`). Activada, la extensión inicia el servidor (cliente mínimo en `src/lsp/client.js`, sin `vscode-languageclient`) y apaga los proveedores por regex (diagnóstico con `check`, hover y completar); si el servidor se cae, vuelven. Cambiar la opción pide recargar la ventana.

## Depurador (DAP) sobre el `fossil`

El adaptador de depuración (`src/vscode-extension/src/dap/adapter.js`, Node puro) ejecuta el programa como grabación de `ofs fossil` y lo recorre con `ofs fossil replay --dig`. Por eso se puede viajar en el tiempo.

En la extensión, el tipo `ofs` (en `launch.json`, "OFS: Depurar con viajar en el tiempo"). Configuración: `program` (obligatorio), `cwd`, `stopOnEntry` (por defecto `true`), `stdinFile` (entrada estándar de la grabación) y `ofsPath` (launcher; por defecto el del paquete o el del repositorio).

| Petición | Qué hace |
|---|---|
| `launch` | graba la ejecución con `ofs fossil` en una carpeta temporal (con `args`, que llegan al programa como `ofs fossil archivo.ofs -- args`) y arranca el replay |
| `setBreakpoints` | breakpoints por archivo y línea; el archivo casa por la ruta completa cuando el fossil la da, si no por el nombre base (`ir archivo.ofs:línea`) |
| `continue` | avanza hasta el siguiente breakpoint, o hasta el final (sin breakpoints va directo al final) |
| `next` | paso por encima: se detiene cuando la pila no es más profunda que al inicio (una llamada entera en un paso) |
| `stepIn` | un paso; entra en la llamada si empieza en ese paso |
| `stepOut` | avanza hasta que la pila sea menos profunda que al inicio (sale de la vein actual) |
| `stepBack` | un paso hacia atrás (`cava 1`), con la pila de ese paso |
| `reverseContinue` | vuelve al breakpoint anterior |
| `stackTrace` | la pila inferida de los pasos: un marco por vein (primero el tope), con la línea de cada llamada |
| `scopes`, `variables` | locales y globales del marco del tope (`estrato`) |
| `threads` | un hilo (`main`) |
| `disconnect` | termina el replay y borra la grabación |

**Límites:** un hilo. La pila viene del `onde` del fossil, marco a marco (archivo y línea de cada llamada), también en la recursión. Solo aparecen las variables del marco de la cima. Al final del programa la parada dice "fim do programa" y aún se puede volver atrás. `continue` con puntos de parada avanza paso a paso (lento en programas largos). Volver atrás en el tiempo necesita `fork` (Linux, Android/Termux, macOS), así que en Windows `stepBack` no funciona. Argumentos: `args` va a la grabación (`ofs fossil arq.ofs -- args`; `ofs run arq.ofs -- args` también). El programa los lee con `process.args()`, cuyo primer elemento es el ejecutable. El adaptador DAP solo infiere la pila de los pasos cuando el fossil no muestra los marcos (versión antigua).

**Pruebas:** `bash ofs/tests/lsp/run.sh` (servidor, cliente con `vscode` simulado, adaptador DAP y `ofs lsp` por el launcher).

**Prueba en el VS Code de verdad:** `npm run test:vscode`, dentro de `src/vscode-extension`. Arranca VS Code (`code`, o lo que esté en `OFS_VSCODE_BIN`) con `--extensionDevelopmentPath` y `--extensionTestsPath=test/vscode/index.js`, sin descargar nada. El perfil de usuario, la carpeta de extensiones y la copia del workspace de ejemplo (`test/vscode/workspace`) son temporales y se borran al final; el `ofs.path` de la copia apunta a `src/packaging/linux/ofs` y `ofs.lsp.enabled` queda activado. Cubre diagnóstico con línea y columna, definición (vein, método y símbolo de archivo anexado), referencias, hover, completar, renombrar con un archivo que anexa el módulo, texto sin guardar, y la sesión de depuración `ofs` (breakpoints, pila con recursión, pasos, `stepBack`, `reverseContinue`, fin del programa, `disconnect`). Al final comprueba que no quedó ningún proceso de la ejecución (LSP, adaptador, fossil, ofscc). Necesita sesión gráfica (`DISPLAY`). Con `OFS_VSCODE_KEEP=1` el perfil se conserva para depurar.

## `ofs quarry`: paquetes

`ofs quarry` es el gestor de paquetes (la cantera de donde se extraen las bibliotecas). Está escrito en OFS (`ofs/tools/quarry.ofs` + `quarry_json.ofs`), y el wrapper lo compila y lo guarda en caché como `ofs fmt`/`ofs doc`.

```bash
ofs quarry add granito            # rango ^<última>; también granito@1.2.3, granito@^1.2, granito@beta (canal); --project: ./.ofs/libs del proyecto
ofs quarry remove granito         # lo quita del proyecto y borra las dependencias huérfanas
ofs quarry list                   # lo instalado, con versión
ofs quarry search texto           # busca en nombre, descripción y tags del registro
ofs quarry update [granito]       # sube versiones dentro de los rangos de ofs.claim
ofs quarry install                # reproduce el proyecto: instala lo que dice ofs.lode, verificando el sha256
ofs quarry publish [--out dist] [--origin <url>] [--deposit registry.json] [--sign <clave>]
```

### Catálogo comunitario OFS Libs

Usa directamente el catálogo comunitario firmado desde Quarry:

```bash
ofs quarry add regex
ofs quarry search regex --registry ofs-libs
ofs quarry add regex --registry ofs-libs --project
ofs quarry update --registry ofs-libs --project
ofs quarry install --project
```

`OFS_QUARRY_REGISTRY=ofs-libs` selecciona el catálogo durante la sesión. Quarry verifica las firmas del registro y de las versiones con la clave pública de OFS Libs, comprueba el SHA-256 de cada paquete y guarda las URL de las versiones en `ofs.lode` para reinstalaciones reproducibles. OpenSSH (`ssh-keygen`) es necesario para verificar las firmas.

**Dónde instala:** en `$OFS_LIB_HOME`, o en `~/.ofs/libs`, donde `attach` ya busca. Cada paquete va a `~/.ofs/libs/<paquete>/` (el contenido del `.tar.gz` más `.assay`, con la versión y el hash verificados) y recibe una "veta" de una línea, `~/.ofs/libs/<modulo>.ofs` (`attach {F:<paquete>/<main>}`). Así `attach {granito}` lo encuentra sin configuración, tanto en `ofs build` como en `ofs run` (el guion pasa a guion bajo: `terminal-colors` → `attach {terminal_colors}`). La instalación es por usuario, con `--project` va a `./.ofs/libs` de la carpeta actual (el proyecto), y `attach` busca allí **antes** que en la biblioteca global: sube por las carpetas padre del archivo que hace el `attach` y toma el primer `.ofs/libs/<módulo>.ofs`. Sin `--project`, la instalación es por usuario; proyectos con versiones distintas del mismo paquete usan `--project` o alternan con `ofs quarry install`. Si el stdlib tiene un módulo con el mismo nombre (`core`, `fmt`, `io`...), ese gana la búsqueda; `quarry` avisa y sugiere `attach {F:<paquete>/<main>}`.

**De dónde descarga:** del registro en `OFS_QUARRY_REGISTRY` (o `--registry`): una URL `http(s)://`, `file://` o una ruta (archivo `.json` o carpeta con `registry.json`). Por defecto: el catálogo comunitario OFS Libs en `https://adamgabriel1.github.io/ofs-libs/registry.json`. Usa `--registry ofs-core` para el registro anterior de OFS. Cada versión apunta a una release de GitHub `quarry-<paquete>-<versión>` (la publica el workflow `publish-libraries.yml`, sin npm ni `NPM_TOKEN`); si falla, prueba `<carpeta del registro>/dist/<archivo>`. Con un registro local, el archivo de al lado va primero, así que no hace falta red. La descarga usa el `curl` del sistema (el `tls.ofs` del stdlib no sigue redirecciones y requiere `-lssl`), y la extracción usa `tar`. El sha256 se calcula en OFS (`sha256.ofs`).

### Firma e instalación por proyecto

Los paquetes pueden firmarse con `ssh-keygen -Y sign` (namespace `ofs-quarry`):

- `ofs quarry publish --sign <clave-privada>` (o `OFS_QUARRY_SIGN_KEY`) genera `dist/<nombre>-<versión>.tar.gz.sig` junto al paquete. Publique el `.sig` junto con el `.tar.gz`: al instalar se busca en `<URL del paquete>.sig`.
- `add`, `install` y `update` comprueban la firma con `ssh-keygen -Y verify` contra el archivo **allowed_signers** (`--allowed-signers <archivo>`, o `OFS_QUARRY_ALLOWED_SIGNERS`, o `~/.config/ofs/allowed_signers`; formato de OpenSSH: `principal tipo-de-clave clave`).
- Un paquete **sin** `.sig` se rechaza. La opción `--allow-unsigned` (o `OFS_QUARRY_ALLOW_UNSIGNED=1`) lo acepta con aviso. Una firma de una clave que no está en allowed_signers, o que no coincide con el paquete (incluido un `.sig` de otra versión), es un error, y no se instala nada.
- Un paquete descargado de nuevo pierde el `.sig` de la caché: la firma se busca otra vez.

### Manifiesto `ofs.claim` y lock `ofs.lode`

El manifiesto es un archivo clave = valor (el ODL describe documentos HTML, no sirve para esto). Comentarios con `#`:

```ini
name = meu-app
version = 0.1.0
description = Exemplo
main = libs/meu_app.ofs          # para publish; por defecto libs/<nombre>.ofs
# opcionales para publish: author, license, tags = a, b, channel = beta, include = libs, assets

[deps]
granito = ^1.2      # >=1.2.0 <2.0.0  (^0.3 = >=0.3.0 <0.4.0)
basalto = ~1.0.3    # >=1.0.3 <1.1.0
xisto = 1.x         # cualquier 1.*.*
ardosia = 2.0.1     # exacta (también >=1.0 <2.0, *)
```

`ofs.lode` se genera: una sección por paquete (directos y transitivos) con `version` exacta, `sha256` del `.tar.gz`, `url` de donde vino, `main` y `deps`. `install` usa solo el lock cuando este cubre el manifiesto (no necesita el registro) y **rechaza** el paquete si el sha256 no coincide; lo mismo vale si el registro trae, para la versión fijada, un hash distinto del lock. Una versión del registro sin `sha256` no es instalable.

**Dependencias entre paquetes:** un paquete publicado con `[deps]` en su `ofs.claim` lleva esos rangos a la entrada del registro. La resolución elige, para cada paquete, la mayor versión que satisface todos los rangos pedidos (la del lock, si todavía sirve) y sigue sus dependencias. Si ninguna versión satisface todos, hay conflicto: no se escribe nada y el mensaje lista quién pidió qué (`conflito: nenhuma versao de basalto satisfaz ^1.0 (pedido por granito@1.0.0); ^2.0 (pedido por xisto@1.0.0)`).

**Publicar:** `ofs quarry publish` (en la carpeta del paquete) genera `dist/<nombre>-<versión>.tar.gz` reproducible (orden por nombre, fechas y dueños en cero, `gzip -n`: el mismo fuente da el mismo sha256) con `include` (por defecto: la carpeta del `main`), el manifiesto, `README.md` y `LICENSE`, y muestra la entrada de registro con el hash. No envía nada. `--origin` define la URL (`{name}`, `{version}`, `{file}` se sustituyen; sin él la URL es el nombre del archivo, relativo al registro) y `--deposit registry.json` escribe la entrada en el registro. `src/packages/build_packages.sh` hace esto para las 19 bibliotecas de `src/packages/src/` (que todavía usan el antiguo `ofspkg.json`, también aceptado).

Prueba: `ofs/tests/quarry/run.sh` (registro local temporal; `HOME`/`OFS_LIB_HOME` temporales; claves `ssh-keygen` temporales para la firma; `--project` y el `attach` del proyecto). Pendiente: el envío de la release desde `publish`.

## `ofs metamorfose`: el informe de la vía directa de `xen_sys` (L1)

`xen_sys` ejecuta cada función por la libc o por la syscall directa, según `OFS_METAMORFOSE` (`libc`, `direta` o `sombra`; ver la sección de sistema sin libc de `LANGUAGE_REFERENCE`). Con `OFS_METAMORFOSE_RELATORIO=archivo`, el programa graba lo que pasó; `ofs metamorfose relatorio` lo resume:

```
OFS_METAMORFOSE=sombra OFS_METAMORFOSE_RELATORIO=rel.txt ./programa
ofs metamorfose relatorio -o rel.txt   # o: OFS_METAMORFOSE_RELATORIO=rel.txt ofs metamorfose relatorio
```

`OFS_VDSO=off` desactiva el vDSO del reloj en la vía directa: el reloj pasa a la syscall (la reserva), con la misma salida.

`OFS_ALIGN=n` (por defecto 6) alinea las funciones del programa a 2^n bytes en `ofs build` (6 = 64 bytes); `OFS_ALIGN=0` lo desactiva. El `ofs.ps1` de Windows funciona igual. Sin él, el tiempo de las funciones calientes varía hasta ~18% según el tamaño del runtime desplace el código.

### Sin libc: `ofs build --nolibc`

El módulo `fs.ofs` también crea, lista, copia y elimina carpetas y comprueba permisos de ejecución sin libc; `fs.set_executable()` usa `chmod` mediante `fchmodat` en el runtime Linux.

`ofs build --nolibc arch.ofs` (o `OFS_LIBC=off`) genera, en Linux x86-64 y aarch64, un ejecutable estático **sin libc**: `_start` propio, memoria, asignador sobre `mmap`, salida por `write` y conversión número↔texto escritos en OFS (runtime `magma_nolibc.o` / `magma_nolibc_aarch64.o`). El hola mundo queda en ~20 KB con `nm -u` vacío. Para aarch64 desde un x86-64: `OFSCC_TARGET=aarch64-unknown-linux-gnu` (enlaza con `ld.lld`; `OFS_LLD` elige otro). `OFS_RUNTIME_NOLIBC` apunta a otro runtime.

Ya disponible sin libc en Linux x86-64 y aarch64 (sección 6, lote 4): hilos (`plume`, `conduit`, `clasp` sobre `clone` + `futex`, TLS por hilo, pilas por `mmap` con página de guarda); `printf`, `snprintf`, `sprintf` y `sscanf` (`%d %i %u %x %X %o %c %s %p %f %e %g %%`, con ancho, precisión, `*` y los modificadores `hh h l ll z j t L`); `qsort` y `bsearch` (comparador C); `sin`, `cos`, `tan`, `exp`, `log`, `pow`, las variantes `f32`, y `exp2`, `exp10`, `log2`, `log10`, `sincos`, `fmax`, `fmin`, `fabs` (hasta 1 ulp de glibc, probado en 550 mil entradas: `ofs/tests/nolibc/math_diff.ofs`). Lote 5 (L5), también sin libc en Linux x86-64 y aarch64: resolución de nombres (`getaddrinfo` y `freeaddrinfo` propios: `/etc/hosts`, luego DNS por UDP con los servidores y opciones de `/etc/resolv.conf`, A y AAAA, `timeout` y `attempts`, literales IPv4/IPv6 y `localhost`; los sockets van por syscall directa); husos horarios (`localtime_r`, `gmtime_r`, `mktime`, `timegm`, `strftime` leyendo el tzdata del sistema: TZif v1 a v3 y la regla POSIX del pie; salida idéntica a glibc en 17 husos × 3016 instantes); procesos (`fork`, `waitpid`, `pipe`, `dup2`, `posix_spawn` y `posix_spawnp`, `setenv`/`unsetenv`); archivos (`stat`, `access`, `rename`, `opendir`/`readdir`/`closedir` por `getdents64`, `unlink`, `rmdir`, `getcwd`); `random` (`getrandom`). `dlopen` no tiene cargador ELF: `dlsym(NULL, "environ")` funciona (lo usa `process`), y cargar otra biblioteca da un error claro. Limitaciones conocidas: `mktime` en huecos de hora local y en horas repetidas sin `tm_isdst` no se comparó con glibc; sin expansión por sufijo de búsqueda (`search`), sin `getnameinfo` y sin los modificadores `%E`/`%O` de `strftime`. El camino de Windows sin C runtime: ver la sección siguiente.

### Elección de la vía (L7): `OFS_LIBC` y `--relatorio`

En Linux (x86-64 y aarch64) `ofs build` elige la vía solo (`OFS_LIBC=auto`, el valor por defecto desde el 30/11): enlaza **sin libc** cuando el programa solo usa lo que tiene el runtime sin libc (todos los símbolos indefinidos están en `magma_nolibc`) y no usa bibliotecas del usuario (`OFS_LINK_LIBS`), `magma.cast` ni `dlopen` con ruta de biblioteca del sistema (`dlopen(NULL)` y `dlsym(NULL, "environ")`, usados por `process`, quedan sin libc); si no, enlaza con libc. `OFS_LIBC=on` (o `--libc`) fuerza libc; `OFS_LTO=1` usa el enlace con libc; `--nolibc` (o `OFS_LIBC=off`) fuerza sin libc y da un error claro si no puede. `ofs build --relatorio arq.ofs` muestra `Independencia: 100% OFS (sem libc)` o `Independencia: com libc: usa <bibliotecas y símbolos>` (el informe conserva la palabra en portugués); con `OFS_PROGRESS` la vía sale por stderr. El `magma_nolibc.o` usado debe ser el de esta versión (el asignador nuevo usa la cabecera que reconoce la ruta inline del llvmgen). La vía sin libc gana o empata en las 5 pruebas del bench (ver [PERFORMANCE.md](PERFORMANCE.md)). En Termux (Android, aarch64) el `auto` también enlaza sin libc, pero solo cuando el programa no usa resolución por nombre (`getaddrinfo`, `gethostbyname`...) ni zona horaria (`localtime`, `mktime`, `strftime`, `tzset`...): en Android no hay `/etc/resolv.conf` ni `/etc/localtime`/zoneinfo, y la versión sin libc daría UTC en silencio y fallaría la resolución externa (medido en el moto g(8)); esos programas siguen con la libc de bionic. El destino `--target android` (APK NativeActivity) no cambia. En macOS y Windows el valor por defecto sigue con la libc/C runtime del sistema. Con `--nolibc` (u `OFS_LIBC=off`), `dlopen`/`dlsym`/`dlclose`/`dlerror` cargan bibliotecas ELF con el cargador propio del runtime (`dl_elf.ofs`) cuando no dependen de la libc; las que dependen de la libc (`libc.so`, `libm.so`, `libsqlite3.so` y similares), TLS o IFUNC se rechazan con el motivo en `dlerror`. Con el valor por defecto (`auto`), `dlopen` de una biblioteca con ruta sigue yendo a la libc.

### Windows sin C runtime: `ofs build --target windows --nolibc`

Con `--nolibc` (o `OFS_LIBC=off`) y destino Windows x86-64, el `.exe` enlaza con `magma_windows_nocrt.o` (fuente: `ofs/stdlib/runtime/magma_windows_nocrt.ofs`) y `tls_win64.o` (el directorio TLS que el loader exige sin CRT), con entrada `mainCRTStartup` y sin msvcrt ni ucrt. El programa importa solo DLLs del sistema: `KERNEL32.dll`, `WS2_32.dll` (red) y `BCRYPT.dll` (entropia); `llvm-readobj --coff-imports` lo confirma. Lo que puede importarse esta en `nocrt_win/api_sistema.txt`; cualquier otro simbolo de libc detiene el enlace con error. La memoria va por `HeapAlloc`; la salida y los archivos por `WriteFile`/`ReadFile`; las rutas en UTF-16 (`CreateDirectoryW`, `DeleteFileW`, `MoveFileExW`, `FindFirstFileW`, `GetFileAttributesExW`...) con los layouts de `stat` y `dirent` de Linux x86-64; los argumentos por `GetCommandLineW` con las reglas de `CommandLineToArgvW`; los hilos por `CreateThread`, con mutex en `SRWLOCK`; la red por Winsock (`socket`, `connect`, `bind`, `listen`, `accept`, `getaddrinfo`, `WSAStartup`); los procesos por `CreateProcessW` con pipes; la hora local por `GetTimeZoneInformation` con las reglas de verano del año (`localtime_r`, `mktime`, `strftime`), solo con el huso configurado en Windows (sin historial de tzdata); `random` por `BCryptGenRandom`; `dlopen`/`dlsym` por `LoadLibraryA`/`GetProcAddress`; `system()` por `CreateProcessW` con `cmd /d /s /c`. Sin mingw, el enlace usa `lld-link` (o `ld.lld -m i386pep`) con import libs generadas por `llvm-dlltool` desde `api_sistema.txt`; `OFS_WIN_LINKER=lld` o `ld.lld` fuerza esa vía. Límites: `dlerror` no da el motivo; `getaddrinfo` es el del sistema (sin `OFS_HOSTS`/`OFS_RESOLV_CONF`). `OFS_RUNTIME_WIN_NOCRT` apunta al runtime listo; sin él, el runtime se compila una vez en `~/.cache/ofs`. Pruebas: `ofs/tests/windows_nocrt/run.sh` (wine; argv comparado con el `CommandLineToArgvW` del sistema, red, procesos, archivos, hora, random, dlopen y el enlace lld).

### Lectores del sistema (L0): `xenolith_pe` y `xenolith_macho`

`ofs/tools/xenolith_pe.ofs` (`XPE_ARQ`, `XPE_MODO=exports` o `stubs`) lee un PE/COFF x86-64 (DLL o EXE): exports por nombre, ordinal y forwarder, y el número de syscall de cada stub `Nt*`/`Zw*` (`4C 8B D1 B8 <N>` ... `0F 05`; sin esa forma, `-1`, nunca una suposición). Dentro de un proceso Windows, `ofs/stdlib/xenolith_pe_win.ofs` encuentra `ntdll` y `kernel32` por el PEB (`gs:[0x60]`, la lista de módulos cargados) y resuelve `GetProcAddress`, `LoadLibraryA` y los forwarders, sin import table; prueba `ofs/tests/xenolith_pe` (en wine). `ofs/tools/xenolith_macho.ofs` (`XMO_ARQ`, `XMO_ARCH=arm64|x86_64`, `XMO_MODO=exports|stubs`) lee Mach-O de 64 bits, incluido el universal (fat): load commands, `LC_SYMTAB`, el export trie (`LC_DYLD_EXPORTS_TRIE` o `LC_DYLD_INFO`) y los stubs de libsystem_kernel (`mov x16, #N; svc #0x80` en arm64; `mov eax, 0x2000000+N; syscall` en x86-64). El dyld shared cache también se lee (`XMO_DSC=<archivo principal>`, con `XMO_IMAGEM`, por defecto `libsystem_kernel.dylib`): cabecera (tabla de imágenes nueva o Old), mappings, sub-cachés `.01` (formato v1 o v2) y el export trie y los stubs de la imagen, con las direcciones virtuales convertidas por los mappings de cada archivo. La prueba (`ofs/tests/xenolith_macho`) monta una cache sintética con `gera_dsc.py` a partir de dylibs de clang y `ld64.lld` (arm64 y x86-64, cuatro combinaciones de formato) y comprueba exports, stubs y los números BSD. Los offsets de la cabecera salen de la lectura del texto de `dyld_cache_format.h` (no de un compilador): la cache real de Apple solo la valida el CI de macOS (paso opcional `Leitor do dyld shared cache` en el job `build-macos`), y sin macOS aquí no se prueba. Los números se comparan con `llvm-readobj`/`llvm-nm`/`llvm-objdump` y con la tabla BSD (exit 1, read 3, write 4, open 5, close 6, getpid 20).

`OFS_LTO=1` enlaza el programa con el runtime por LTO (el `magma.ll` junto al `magma.o`): el alloc del bench baja de ~8 a ~4 ms, pero `ofs build` queda ~3x más lento. Apagado por defecto; no se usa con `--debug` ni con `magma.cast`.

Cada función muestra el modo (`direta` o `sombra`), cuántas comparaciones de la sombra coincidieron y cuántas divergieron. La línea final dice cuántas funciones usaron la vía directa y cuántas pasaron la sombra sin divergencia.

## Cabeceras de C (`attach {xenolith:...}`)

El compilador lee la cabecera con el lector propio (o con clang) la primera vez y guarda el resultado en una caché. Después, la compilación no vuelve a leer la cabecera mientras no cambien la cabecera, el destino, las opciones ni el lector (ver la sección de xenolith en la referencia del lenguaje).

| Variable | Efecto |
|---|---|
| `OFS_XENOLITH_READER` | `auto` (por defecto): el lector propio y, si falla, clang (el aviso aparece con `OFS_VERBOSE=1`); `own`: solo el lector propio, sin clang; `clang`: solo clang |
| `OFS_XENOLITH_INCDIRS` | carpetas de sistema del lector propio, separadas por `:` (reemplazan las de por defecto). Las de por defecto son la carpeta de cabeceras de clang (o la de gcc, sin clang), `/usr/local/include`, `/usr/include/x86_64-linux-gnu` (si existe; en Linux aarch64, `/usr/include/aarch64-linux-gnu`) y `/usr/include`. En Android con `$PREFIX` (Termux): `$PREFIX/lib/clang/*/include`, `$PREFIX/include/aarch64-linux-android` y `$PREFIX/include` |
| `OFS_XENOLITH_HOST` | finge el host del lector propio (pruebas y cruces): `linux-x86_64`, `linux-aarch64` o `android-aarch64`. Sin ella, el host sale de `uname` (con `/system/build.prop`, el `$PREFIX` de Termux o `uname -o` = Android indicando Android) |
| `OFS_XENOLITH_CLANG` | ruta del clang usado por el lector clang (por defecto: `clang` del PATH) |
| `OFS_XENOLITH_NDK` | NDK del destino android (por defecto: `OFS_XENOLITH_NDK`, `ANDROID_NDK_HOME`, `ANDROID_NDK`, o el NDK más nuevo bajo `ANDROID_SDK`/`ANDROID_HOME`/`ANDROID_SDK_ROOT`/`~/Android/Sdk`). Con `OFSCC_TARGET=android` el cabecero sale de su sysroot; sin NDK, el `attach {xenolith:...}` se detiene con un error |
| `OFS_XENOLITH_CFLAGS` | opciones extra de clang (`-I`, `-D`, `--sysroot=...`), usadas solo por el lector clang; por ejemplo para destinos cruzados |
| `OFS_XENOLITH_CACHE` | carpeta de la caché (por defecto: `$XDG_CACHE_HOME/ofs/xenolith` o `~/.cache/ofs/xenolith`) |
| `OFS_VERBOSE=1` | muestra cuántas declaraciones de cada cabecera entraron y cuántas se omitieron |

Borrar la carpeta de la caché fuerza a releer todo. Sin clang instalado, el lector propio cubre las cabeceras comunes; el error pide clang solo cuando el lector propio también falla (`OFS_XENOLITH_READER=clang`, o `OFS_XENOLITH_CLANG` para indicar otro clang). Con la reserva de `ofs/stdlib/xenolith_reserva/` (ver `LANGUAGE_REFERENCE.md`), la stdlib compila incluso sin ninguna cabecera.

## `ofs translate`: de C a OFS (X3)

`ofs translate archivo.c [-o salida.ofs]` lee el C por el AST de clang (`-Xclang -ast-dump=json`) y genera OFS legible: los nombres se conservan, la cabecera dice de qué `.c` vino, todas las instrucciones llevan `;` y la salida sale formateada (`ofs fmt`). Sin `-o`, la salida va a la pantalla. El mismo traductor sirve a `attach {xenolith:c:lib.c}` (con la caché de X1).

**Traducido:** funciones (parámetros, retorno, variables locales); enteros, `float`, `double`, `char`, `_Bool`; punteros y aritmética de punteros (la función pasa a `fracture vein`); arrays locales de tamaño fijo (memoria de `calloc`, liberada al salir del bloque); `struct` (`monolith layout(c)`, copiada por valor); `enum` y `#define` numéricos (`const`); `if`/`else`, `while`, `do`-`while`, `for` (un `continue` repite el paso), `break`, `continue`, `return`; `switch` simple (cadena de if; el `break` final de cada grupo se quita); operadores, incluidos los compuestos, `++`/`--` y `?:` (se convierte en un temporal antes de la instrucción); llamadas a funciones del mismo archivo y a libc (los `#include` del `.c` pasan a `attach {xenolith:...}`); cadenas literales y casts. `main` pasa a `core main()`, y `return n` pasa a `exit(n)`.

**No traducido:** lo que no cabe se convierte en `// xenolith: nao traduzido: <motivo> (archivo.c:línea)` y un aviso en stderr. El resto sigue, y las funciones que llaman a una función no traducida también quedan fuera (con el motivo). Ejemplos: `goto`/etiquetas, `union`, funciones variádicas definidas por el usuario, bitfields, VLA, arrays de más de una dimensión, punteros a `struct` (`->`, `&s`), punteros a función, variables `static` locales, `switch` con fallthrough o `break` en medio de un `case`, `struct` con campo de array, globales de array.

**Límites de lectura:** la lectura la hace clang (X4 la sustituye por un lector propio). Las cabeceras incluidas con `#include "x.h"` solo pasan a `attach` si declaran funciones que el `.c` no define. Para `ofs run`, una llamada `printf` con más de 4 argumentos extra choca con el límite de la FFI variádica del intérprete.

Uso: `ofs translate lib.c -o lib.ofs`, y luego `ofs build lib.ofs`. O, sin generar archivo: `attach {xenolith:c:lib.c}` en el programa. Pruebas: `ofs/tests/translate/run.sh` (cada `.c` corre como C, `ofs build` y `ofs run`, con la misma salida).
