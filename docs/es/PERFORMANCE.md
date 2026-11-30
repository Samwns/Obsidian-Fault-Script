# Análisis de rendimiento de OFS

El trabajo de rendimiento de OFS se reparte entre el rendimiento del compilador y el tiempo de ejecución del programa generado.

Los puntos calientes identificados actualmente son:

1. asignación de subcadenas al materializar tokens;
2. concatenación repetida de cadenas en la expansión de imports y en el escape;
3. tablas de búsqueda lineales para símbolos, campos, variables y cadenas internadas;
4. llamadas de longitud repetidas dentro de bucles cuyas colecciones no cambian.

La función pública `ofs_str_char_at` sigue validando los límites. El lexer ahora usa una lectura interna de byte de longitud conocida, pero solo después de comparar `_pos` con `_len`. En mediciones de siete procesos del 14 de junio de 2026, la mediana de generación de IR para la carga pequeña pasó de 8,11 ms a 7,54 ms. La compilación de `ofscc.ofs` pasó de 4.610,40 ms a 3.694,08 ms. Las etapas dos y tres del bootstrap emitieron IR idéntico.

El orden planeado es:

1. reparar y ampliar las pruebas de autohospedaje del lexer;
2. añadir medición detallada del lexer, del parser, del verificador de tipos y de la IR de LLVM;
3. medir fuentes de 10 KB, 100 KB y 1 MB;
4. introducir cortes de tokens o una arena de compilación;
5. añadir un constructor de cadenas nativo (`strbuf` ya existe en la stdlib);
6. medir tablas de símbolos indexadas;
7. evaluar LTO y las banderas de LLVM.

## Enlazado y optimización del runtime

El runtime distribuido se compila con `-ffunction-sections` y `-fdata-sections`. El launcher activa `--gc-sections` en ELF, `dead_strip` en Mach-O y `OPT:REF` en PE/COFF, para que las funciones del runtime que no se usan no permanezcan en cada aplicación.

En la carga publicada el 14 de junio de 2026, esto redujo el ejecutable de OFS de 28.224 a 16.056 bytes sin cambiar su checksum. El launcher guarda en caché las rutas de CRT y los binarios de la toolchain nativa (llc y ld), en lugar de sondear el sistema de archivos lentamente en cada compilación. La mediana del build de la misma carga pasó de 320,81 ms a 208,78 ms en la máquina medida.

Son mejoras del pipeline de distribución: no cambian la sintaxis, la verificación de tipos ni la semántica de los programas.

## Objetivo

El objetivo es reducir costos concretos de compilación y ejecución del compilador y del runtime sin alterar la semántica del lenguaje, sin comprometer la integridad de la memoria y sin introducir regresiones silenciosas. El tiempo total de build debe seguir siendo competitivo frente a toolchains nativas equivalentes, eliminando trabajo redundante y no quitando funciones del lenguaje.

## Flujo de compilación

```text
Código fuente OFS
  -> resolución y expansión de módulos (attach)
  -> lexer
  -> parser
  -> verificador de tipos
  -> generación de IR de LLVM (llvmgen.ofs)
  -> compilador estático de LLVM (llc -filetype=obj)
  -> enlazado nativo con el runtime nativo (ld / ld.lld)
  -> ejecutable nativo (ELF / Mach-O / PE)
```

Cada etapa se mide de forma aislada: optimizar el binario generado no reduce necesariamente el tiempo del lexer, y las mejoras del lexer no cambian el consumo de CPU del programa resultante.

## Puntos calientes y oportunidades de optimización

### 1. Lectura de caracteres en el lexer

`ofs_str_char_at` comprueba los límites con la longitud de la cadena. El lexer ya controla `_pos` frente a `_len`, así que la variante `ofs_str_char_at_known` evita un `strlen` redundante por carácter y mantiene el procesamiento de fuentes grandes en tiempo lineal, O(N).

### 2. Asignación de subcadenas

El lexer corta texto para identificadores, números y literales. La estrategia optimizada consiste en:
- guardar tuplas `(inicio, longitud)` que apunten al búfer original del archivo durante el análisis;
- materializar cadenas en el heap solo cuando un nodo del árbol sintáctico o la tabla de símbolos necesiten persistirlas;
- usar un asignador de arena por unidad de compilación, liberado de una vez al final.

### 3. Concatenación de cadenas

Las concatenaciones sucesivas en bucles copian los prefijos repetidamente. En el generador de LLVM, `cg_emit` escribe directamente en el archivo de salida y evita búferes temporales.

### 4. Tablas de símbolos y búsqueda por ámbito

Para programas pequeños y medianos, las listas lineales de símbolos tienen buena localidad de caché y son simples y deterministas. En bases de código grandes, las tablas hash o las estructuras indexadas por ámbito reducen el costo asintótico de buscar variables y tipos.

## Metodología de medición

1. Conjunto controlado de pruebas léxicas y sintácticas con fuentes de 10 KB a 1 MB.
2. Aislamiento de tiempos por fase: frontend (lexer, parser, tipos), emisión de IR de LLVM y enlazado nativo.
3. Métricas reales del sistema mediante llamadas `wait4`: tiempo de usuario (CPU), tiempo de sistema y pico de memoria residente (RSS).
4. Verificación estricta de integridad mediante checksum de la salida generada, para garantizar que ninguna optimización introduzca cambios semánticos.

## Benchmarks de ejecución (medidos)

Programas equivalentes en OFS, Rust y Python (y una referencia local en C) están en [`bench/`](../../bench/). Para reproducirlos: `bash bench/run.sh` (mide el compilador del repositorio, `ofs/dist`, y genera [`bench/RESULTADOS.md`](../../bench/RESULTADOS.md)). Medido el 17 de noviembre de 2026 en un AMD Ryzen 5 5600GT, OFS 1.0.169, mediana de 3 ejecuciones (interpretado: 1 ejecución, límite de 60 s), límite de 2.048 MB de memoria por proceso, tiempo de pared en ms. La columna "cristalizado" es `ofs run` con la cristalización automática activada (el valor por defecto); "interpretado" es `ofs run` con `OFS_CRYSTALLIZE=0`:

| Benchmark | OFS nativo | OFS interpretado | OFS cristalizado | C -O2 | Rust | Python |
|---|---|---|---|---|---|---|
| empty (arranque) | 4 | 43 | 43 | 2 | 2 | 13 |
| fib (n=35) | 43 | 6.435 | 79 | 23 | 24 | 897 |
| loop (10^8) | 404 | 18.295 | 318 | 273 | 273 | 11.664 |
| strings (1 MB) | 16 | 601 | 299 | 196 | 197 | 279 |
| sort (100 mil) | 16 | 989 | 123 | 7 | 8 | 172 |
| alloc (1 millón) | 18 | 838 | 70 | 7 | 9 | 152 |

Memoria máxima (RSS, MB) y binario vacío:

| Lenguaje | Binario vacío (bytes) | empty | fib | loop | strings | sort | alloc |
|---|---|---|---|---|---|---|---|
| OFS | 37.656 | 5,0 | 5,4 | 5,3 | 5,6 | 6,4 | 4,9 |
| C | 12.568 | 2,0 | 1,9 | 1,9 | 3,4 | 2,3 | 2,0 |
| Rust | 10.440.304 | 2,1 | 2,0 | 2,0 | 4,1 | 2,8 | 1,9 |
| Python | n/a (intérprete) | 9,5 | 9,5 | 9,5 | 11,7 | 13,3 | 9,5 |

Todas las salidas del modo interpretado coinciden con las del nativo. La cristalización ayuda donde hay veins calientes que se llaman muchas veces (`fib`: de 6.435 a 79 ms; `sort`: de 989 a 123 ms) y, con la OSR (sustitución de un bucle que ya se está ejecutando por código nativo, véase [COMPILED_LANGUAGE.md](COMPILED_LANGUAGE.md)), también dentro de un único bucle largo: `loop` de 18.295 a 318 ms (más rápido que el AOT nativo, 404 ms), `alloc` de 838 a 70 ms, `strings` de 601 a 299 ms.

Historial: antes de la optimización de memoria "A6", `strings` tardaba 223 ms y 520 MB, `alloc` 116 ms y 97 MB, `sort` 86 ms, y `ofs run` superaba el límite de 2.048 MB en todo, excepto en el programa vacío. Una ronda aún más antigua midió por error un compilador instalado y viejo, lo que produjo un `strings` de 10.404 ms; eso no aplica al compilador del repositorio.

Lectura honesta (máquina: AMD Ryzen 5 5600GT, Linux, OFS 1.0.169, medido el 17/11/2026):

- El OFS nativo **todavía pierde frente a C y Rust en pruebas de cálculo y asignación**: alrededor de 1,5x en `loop`, 1,8x en `fib`, 2,3x en `sort` y 2,4x en `alloc`.
- **`strings` es un caso especial y no una comparación con un C optimizado.** La referencia en C (`bench/c/strings.c`) hace `malloc` + `memcpy` en cada concatenación, copiando todo (O(n²)), y eso era lo que hacía OFS antes (223 ms, 520 MB). Ahora OFS hace crecer la cadena en el mismo lugar (`realloc`) cuando el compilador demuestra, mediante análisis de escape por función, que nadie más ve el valor antiguo; los alias como `t = s` siguen siendo correctos. Por eso OFS (16 ms, 5,6 MB) supera a C (200 ms, 3,4 MB) en esta prueba, unas 12x. Un C con búfer creciente haría lo mismo; la stdlib tiene `strbuf` para quien quiera ese control explícito.
- `alloc` bajó de 116 ms / 97 MB a 17 ms / 4,9 MB (C: 7 ms): los arreglos locales se liberan al final del ámbito y la asignación es inline. `sort` bajó de 86 a 16 ms (C: 7 ms): `a[i]` y `a[i] = v` son inline en el código generado.
- Supera a Python en `fib` (22x), `loop` (27x), `strings` (17x), `sort` (11x) y `alloc` (9x).
- Arranque de 3 ms (Python: 13 ms) y binario vacío de 37.656 bytes (Rust: unos 10 MB). La memoria base es mayor que la de C: 5,0 MB frente a 2,0 MB.
- El modo interpretado (`ofs run`) ahora ejecuta todos los benchmarks dentro del límite de memoria (la fuga de unos 3 KB por llamada se corrigió; el intérprete se reescribió con registros y tablas del AST). Sigue siendo mucho más lento que el nativo y, en general, más lento que Python: 7,2x más lento en `fib`, 1,7x en `loop`, 2,2x en `strings`, 5,7x en `sort` y 5,3x en `alloc` (con la cristalización activada, `fib` es 12x más rápido que Python). Use `ofs run` para scripts y desarrollo; use `ofs build` para rendimiento.
- Compilar el propio compilador (autohospedaje) bajó de 197 MB a 45 MB de RAM.
- `ofs run` con cristalización y OSR (el valor por defecto) llega al mismo orden que el nativo tras el calentamiento: `fib` 79 ms (nativo 43), `sort` 123 ms (16), `alloc` 70 ms (18), y `loop` queda **más rápido que el AOT nativo** (318 × 404 ms), porque el bucle caliente se recompila en `-O2` con el estado real.

Para reproducir: `bash bench/run.sh`. Los números completos están en [`bench/RESULTADOS.md`](../../bench/RESULTADOS.md).

### Optimización del IR (sección 5 del roadmap): OFS × C

Medido el 29/11/2026 con `taskset -c 2`, mediana de 5 ejecuciones, en la misma ronda, con `ofs build` del compilador del árbol de trabajo (`OFS_OPT=2`, runtime `magma` en `-O2`). C es `clang -O2`. La columna "antes" es la línea base de la misma ronda, antes de este paso.

| Prueba | OFS antes (ms) | OFS ahora (ms) | C -O2 (ms) | OFS / C |
|---|---|---|---|---|
| fib | 21,7 | 21,9 | 22,1 | 0,99 |
| loop | 272,0 | 272,2 | 272,3 | 1,00 |
| strings | 11,2 | 11,2 | 186,7 | 0,06 |
| sort | 10,4 | 9,0 | 7,1 | 1,27 |
| alloc | 11,2 | 8,1 | 7,4 | 1,09 |

Secuencia medida (misma máquina, mediana de 5; cada línea parte de la anterior):

- `elem_size` invariante (`!invariant.load` en la palabra 3 de la cabecera, que solo escribe `ofs_array_new`): `sort` 10,4 → 9,1 ms;
- asignación inline de `[...]` con `calloc` directo, sin la llamada a `ofs_alloc` (las arenas de `bedrock` siguen por `ofs_alloc`): `alloc` 11,2 → 10,4 ms;
- liberación inline de arrays (`free` directo cuando el puntero no es la caché de texto y no hay arena): `alloc` 10,4 → 10,2 ms;
- `malloc` en lugar de `calloc`, escribiendo solo la cabecera (los elementos más allá de `len` no se leen antes de escribirse; el `calloc` de glibc no usa el `tcache`): `alloc` 10,2 → 7,7 ms;
- puesta a cero de los datos del literal con un `memset` de tamaño fijo (para que `ofs_array_data` siga leyendo ceros): 7,7 → 7,9 ms. Ronda final: 8,1 ms.

Rechazados en este paso: `malloc` + `memset` dentro de `ofs_alloc` en el runtime (`alloc` 12,7 ms, peor que `calloc`); `xen_alloc`/`xen_free` en lugar de `malloc`/`free` (9,9 ms frente a 7,8 ms en el laboratorio); desenrollado del bucle con `-unswitch-threshold` (sin ganancia en `sort`).

Lectura: `fib`, `loop` y `strings` igualan o superan a C. `alloc` está en 1,09x. `sort` está en 1,27x: la meta de 1,1x **no** se alcanzó. Lo que quedaba era el LICM bloqueado por las llamadas de la ruta lenta (`ofs_array_get`/`ofs_array_set`, que pueden escribir memoria), que recargaban `len` y `data` en cada iteración. Desenrollar el bucle con un umbral mayor no cambió nada. Esto se resolvió en la tercera etapa, abajo.

- **Tiempo de compilación** (`ofs build` de `ofs/examples/vitrine/vitrine.ofs`, mediana de 5): `OFS_OPT=0` (`--debug`) 126 ms antes y 129 ms ahora; `OFS_OPT=2` (por defecto) 154 ms antes y 154 ms ahora. El asignador inline hace crecer el IR cerca de un 3% (Moon pasa de 240 mil a 248 mil líneas).
- **Cobertura de `-O2` en las pruebas:** `tests/parity/run.sh` y `ofs/tests/regress/run.sh` compilan el nativo con `OFS_TEST_OPT` (por defecto `2`, igual que `ofs build`; `OFS_TEST_OPT=0` vuelve a `-O0`). Con clang 15 o más nuevo, el IR sale con `OFSCC_LAA_GUARD=0`, como el launcher. El runtime de las pruebas también sale en `-O2`. Con `-O2` la paridad quedó en 0 difiere, 0 solo nativo y 0 solo interpretado, y la regress pasa tanto en `-O2` como en `-O0`.
- **Flags:** `OFS_OPT=0|1|2|3|s` (por defecto `2`); `ofs build --debug` es `OFS_OPT=0`. Detalles en [TOOLS.md](TOOLS.md). `OFS_TEST_OPT` vale solo para los scripts de prueba.
- **Lo que ganó el IR (acumulado):** TBAA en los accesos a array; rutas de error de array (`ofs_array_nil`, `ofs_array_oob`) marcadas como `noreturn`; comprobación de división con `select` y máscara de desplazamiento solo cuando el contador no es constante; `elem_size` invariante; asignación y liberación inline de arrays en los objetivos con libc (fuera de `-none`); `OFSCC_LAA_GUARD=0` con `OFS_OPT>0` y clang 15 o más nuevo; enlace con `--as-needed`; runtime en `-O2`.
- **Pendiente:** PGO (anotado en [PENDENCIAS](../../plans/pendente/PENDENCIAS_ATUALIZACAO_2026-11-28.md)). Los parámetros `noalias`/`readonly` se midieron y no dieron ganancia (ver abajo). No se adoptó LTO: el asignador inline dio la ganancia sin él.

#### Tercera etapa: bucle de `sort` (medido el 29/11/2026)

Misma máquina y método (`taskset -c 2`, mediana de 5, misma ronda; `ofs build` con `OFS_OPT=2` y runtime `magma` en `-O2`; C es `clang -O2`). "Antes" es el compilador de la etapa anterior:

| Prueba | OFS antes (ms) | OFS ahora (ms) | C -O2 (ms) | OFS / C |
|---|---|---|---|---|
| fib | 22,0 | 21,9 | 21,9 | 1,00 |
| loop | 272,5 | 272,0 | 272,3 | 1,00 |
| strings | 11,1 | 11,1 | 185,2 | 0,06 |
| sort | 9,1 | 7,5 | 7,0 | 1,08 |
| alloc | 7,9 | 7,9 | 7,2 | 1,09 |

La meta de la sección 5 (hasta 1,1x de C) se alcanza en `sort` y `alloc`. Ganancia de cada cambio:

- **Ruta lenta sin llamada.** Para `a[i]` y `a[i] = v` con `elem_size` distinto de 8, la dirección es `data + i * elem_size` en línea, y la escritura del `set` es una copia de bytes en línea, en lugar de `ofs_array_get`/`ofs_array_set`. Las llamadas, que pueden escribir memoria, impedían que el LICM elevara `len` y `data`. Medido: `sort` 9,25 → 8,73 ms. En ese punto LLVM convirtió la copia en un `memcpy`, que también bloquea el LICM.
- **Copia de bytes `volatile`.** Impide que LLVM convierta el bucle de bytes en `memcpy` (una llamada sin TBAA dentro del bucle vuelve a bloquear el LICM). Medido en dos rondas: `sort` 8,73 → 7,55 ms y 8,84-9,07 → 7,53-7,57 ms. Es una ruta poco frecuente (`elem_size` distinto de 8), sin efecto observable.
- **`may_throw`:** ya existía (punto fijo por vein; los nombres del runtime quedan fuera). Solo añade comprobaciones en programas con `throw` o `plume`; los benchmarks no los tienen, y su IR no tiene ningún `__ofs_err_pending`. Ganancia en los benchmarks: 0.
- **`fastcc` e `internal` en las veins:** probados a mano en el IR de `fib` y `sort`: `fib` 21,7 → 21,7 ms y `sort` 7,7 → 7,6 ms (dentro del ruido). **Rechazado**: cambia la convención de llamada de toda vein, con riesgo para `refract`, `quartz` y `magma.cast`, sin una ganancia que lo justifique.
- **`noalias`/`readonly` en los parámetros: medido, sin ganancia.** Micro-benchmark: una `vein` que solo lee un `Array<stone>` de 1 millón de elementos, 200 veces (`soma`). Con `noalias nocapture readonly` en la cabecera del array, el ensamblado de `soma` sale **idéntico** al que no tiene los atributos (el bucle lee los elementos por el puntero de datos, las variables locales ya son registros, y la memoria del array nunca se escribe). Medianas de 5 ejecuciones con `taskset -c 2`: 61 a 66 ms sin los atributos, 60 a 61 ms con ellos, es decir, ruido. Por eso el compilador no emite los atributos: probar `noalias` exige análisis de alias (una cabecera puede alcanzarse por otro nombre, como un global), y la ganancia medida es cero.

Costo: el IR de Moon (`app_oal.ofs`) pasó de 248 mil a 257 mil líneas (+3,8%), por la ruta lenta en línea. `ofs build` de vitrine: `OFS_OPT=0` 127 → 128 ms; `OFS_OPT=2` 156 → 154 ms. El IR de Migmatite (`kernel/main.ofs`) quedó idéntico.

Pruebas nuevas (`ofs/tests/regress/`): `arr_esz_slow` (`elem_size` 1, en ambos modos y con `-O2`), `arr_oob_hot_loop` y `arr_oob_esz_hot_loop` (un índice que sale del límite en medio de un bucle caliente: mensaje en stderr, rc 1 y solo lo anterior al error en stdout, en ambos modos).

### X2 (xenolith nativo): lo que ganó el runtime y lo que no: lo que el runtime ganó y lo que no ganó

Medido el 28/11/2026, en la misma máquina, con `taskset -c 2`, mediana de 5 ejecuciones, `ofs build` del compilador del árbol de trabajo (en esa fecha el runtime `magma` de Linux aún estaba en `-O0`; desde la sección 5 sale en `-O2`). `bench/RESULTADOS.md` no se modificó.

| Prueba | OFS nativo antes | OFS nativo después | C -O2 |
|---|---|---|---|
| fib | 42 | 40 | 22 |
| loop | 407 | 403 | 276 |
| sort | 16 | 15 | 7 |
| alloc | 16 | 16 | 7 |
| strings | 18 | 19 | 191 |

No se cambió ninguna función del runtime: las versiones en OFS del módulo `xenolith` se midieron y perdieron, así que el runtime sigue en libc. Los experimentos (todos con la misma salida del programa):

| Experimento | Resultado |
|---|---|
| `ofs_alloc`/`ofs_free`/`ofs_realloc` con el asignador propio (`xen_alloc`) | alloc de 16 a 34 ms |
| solo `ofs_free`/`ofs_realloc` pasando por `xen_free`/`xen_realloc` (con `ofs_alloc` en libc) | alloc de 16 a 21 ms |
| magma en `-O2` (solo diagnóstico): `calloc`/`free` contra `xen_alloc` | alloc de 14 contra 16 ms |
| `ofs_str_len` por `xen_strlen` y la copia del concat por `xen_memcpy` | strings de 18 a 106 ms |

Lectura: con el runtime de Linux en `-O0`, cada paso del código escrito en OFS se convierte en varias cargas y escrituras en la pila, así que las rutinas propias son de 2 a 6 veces más lentas que la libc, que tiene `memcpy` y `strlen` vectorizados y cachés por hilo en `malloc`. La distancia con C en `fib`, `loop`, `sort` y `alloc` está en el código generado (IR más limpio, `fastcc`, `-O2` con magma, puntos de la sección 5 de la hoja de ruta), no en el runtime. `strings` ya supera a C porque OFS hace crecer la cadena en el lugar (véase arriba).

## Vía directa de `xen_sys` (L1): syscall contra libc

Medición de L1 en Linux x86-64 (`taskset -c 2`, mediana de 5 ejecuciones). La meta de la sección 6 es que la vía OFS empate o gane.

| Función | libc | directa (syscall) | Resultado |
|---|---|---|---|
| `getpid`, 1 millón de llamadas | 262,5 ms (262 ns/llamada) | 257,2 ms (257 ns/llamada) | empata (−2 %) |
| lectura de 50 MB en bloques de 64 KB | 4,64 ms | 4,34 ms | empata (archivo en la caché de páginas) |
| `clock_gettime` (`xen_now_ns`), 1 millón | 24,9 ms (25 ns/llamada, vDSO) | 336,3 ms (336 ns/llamada) | pierde (unas 13 veces) |

El reloj se queda en la libc: la syscall sin el vDSO pierde frente a la función de la libc, que lee la hora de la página compartida del kernel. La Metamorfosis solo cambia una función cuando la directa empata o gana, así que el reloj no se cambia. Para cambiarlo sin pérdida se usa el vDSO (sección siguiente).

## Vía del vDSO (L1b): reloj sin libc

El `clock_gettime` de la vía directa lee el vDSO de Linux: la dirección sale de `AT_SYSINFO_EHDR` del auxv (leído de `/proc/self/auxv`), el ELF de la imagen lo lee en OFS `xen_vdso.ofs` (program headers, `DT_HASH`/`DT_GNU_HASH`, `DT_SYMTAB`, `DT_STRTAB`, `DT_VERSYM`) y la función se llama por puntero (`fault_call`). El símbolo es `__vdso_clock_gettime` en x86-64 y `__kernel_clock_gettime` en aarch64 (y en Android). Sin vDSO, entra la syscall en su lugar. Medición (mediana de 5, 1 millón de llamadas de `_sd_clock_ns`, en ns por llamada):

| Máquina | libc | directa (vDSO) | Resultado |
|---|---|---|---|
| Linux x86-64 (`taskset -c 2`) | 22,7 ms (23 ns/llamada) | 20,7 ms (21 ns/llamada) | gana (−9 %) |
| Android aarch64, moto g(8) (sin `taskset`, indicativo) | 535,9 ms (536 ns/llamada) | 515,4 ms (515 ns/llamada) | gana (−4 %) |
| directa sin vDSO (syscall, medida de L1) | 24,9 ms | 336 ms | pierde (unas 13 veces) |

La reserva funciona: con `OFS_VDSO=off` el reloj vuelve a la syscall y la salida es la misma. La sombra compara el vDSO con la libc (32 comparaciones, ninguna divergencia, en x86-64, en qemu aarch64 y en el moto g(8)). Prueba: `ofs/tests/vdso`. `_sd_clock_ns` es el mismo en las dos mediciones (reserva 16 bytes y los libera en cada llamada), así que la diferencia es solo la vía del reloj.

## Recursión desenrollada (29/11)

Las funciones pequeñas (hasta 200 líneas de IR) con recursión directa reciben 2 copias internas en cadena (`nombre.ur1`, `nombre.ur2`); el LLVM no inlina la recursión, pero sí la cadena. fib: 19,6 → ~4 ms (g++ 13,6, C 22,9 en la misma sesión). `OFSCC_UNROLL=0` lo apaga; 3 copias fue peor; con tope de 1000 líneas el sort empeoró (8,4 → 9,0 ms). Sin ganancia medida: `internal`/`dso_local`/`nounwind`/`memory(none)` en fib. Falta para la meta: loop (el `%` con signo cuesta ~50 ms contra g++; `urem` empata), sort (push y partición) y alloc (LTO opcional da ~4 ms).

## Rango no negativo y acceso a `Array<stone>` (29/11)

Misma sesión, `taskset -c 2`, mediana de 5 (ms). "Antes" es el compilador sin estos dos cambios (`rb_base`); "ahora" es el compilador del repositorio con ellos. Cada lenguaje se compila con `-O2`, como en `bench/run.sh`:

| Prueba | OFS antes | OFS ahora | C -O2 | g++ -O2 | clang++ -O2 | Rust | Zig | Go |
|---|---|---|---|---|---|---|---|---|
| fib | 4,18 | 4,12 | 23,06 | 13,89 | 23,84 | 22,91 | 19,50 | 38,79 |
| loop | 275,79 | 220,90 | 275,21 | 221,83 | 275,85 | 275,01 | 268,66 | 265,73 |
| strings | 12,34 | 12,29 | 192,37 | 191,22 | 190,49 | 188,33 | 188,91 | 30,37 |
| sort | 8,33 | 8,11 | 7,63 | 7,97 | 8,11 | 7,71 | 7,79 | 8,76 |
| alloc | 8,53 | 8,60 | 7,91 | 8,59 | 8,64 | 9,22 | 7,52 | 15,34 |

- **Rango no negativo (`loop`).** El `%` con signo (`srem`) costaba unos 50 ms más que `urem` en `s = (s + i*i) % 1000000007`. Ahora el llvmgen prueba, por función, un invariante en `[0, B]` para variables locales `stone`: toda escritura (y la inicialización) cae en `[0, B]`, con `+`, `*`, `%` y `/` contados sin desbordamiento (tope 2^62). Las fuentes de cota son: literales, `const` con literal, `x % D` (B = D-1) y el contador `while (x < K)` (o `cycle (...; x < K; x++)`) cuyo único incremento está al inicio del cuerpo (B = K). Con dividendo demostrablemente ≥ 0 y divisor literal (o `const`) ≥ 1, `%` y `/` pasan a `urem` y `udiv`, sin la guarda de cero ni el caso -1. Un divisor variable sigue por el camino antiguo. Cualquier cuenta que pueda desbordar queda desconocida y el `%` sigue como `srem`. Las funciones con `match`, `lambda` o `quartz` quedan fuera; `refract` y `magma.cast` desactivan el análisis, y `OFSCC_RANGE=0` lo desactiva en cualquier caso. La semántica no cambia: el desbordamiento da la vuelta, `INT_MIN / -1` y `% -1` siguen iguales, y la división por cero sigue con error. Prueba: `ofs/tests/regress/range_urem.ofs`, comparada con el intérprete.
- **Acceso a `Array<stone>` sin la rama de `elem_size` (`sort`).** Un `Array<stone>` siempre tiene `elem_size` 8: solo `ofs_array_new(cap, 8)` crea estos arrays en el código generado, y `matrix.create` devuelve un puntero crudo, no un `Array`. Con el tipo estático exacto `Array<stone>`, el llvmgen deja de probar `elem_size` y de generar el camino lento (un bucle de bytes) en `a[i]` y `a[i] = v`. Con el camino lento dentro del bucle, LLVM no sacaba `len` y `data` del bucle. Los caminos lentos que quedan en `sort` bajaron de 48 a 3. Medido intercalado (9 ejecuciones): 8,47 → 7,82 ms, y el C en el mismo intervalo dio 7,33 ms.
- **Aún no alcanzado:** `sort` (8,11 frente a 7,63 del C) y `alloc` (8,60 frente a 7,52 del Zig). En `sort` lo que queda son las comprobaciones de límite de `a[i]` y la recarga de la cabecera en el bucle de partición. Un experimento que quitó la prueba de `elem_size` de `push` no ganó nada, y quitar las llamadas de error (`ofs_array_oob`, `ofs_array_nil`) del bucle tampoco (dentro del ruido). En `alloc`, el camino de liberación hace tres pruebas de TLS (caché de texto, arena), y el `malloc` de 64 bytes de la cabecera queda algo por encima del de 16 bytes del C. `OFS_LTO=1` sigue siendo más rápido en `alloc` (~4 ms), pero es opcional.
- **Tiempo de compilación:** no medido de nuevo en esta etapa; el análisis es lineal por función sobre el AST.

## Pool del heap y asignación inline (perf3)

Misma sesión, `taskset -c 2`, mediana de 5 (ms). "Antes" es el compilador y el runtime sin esta etapa; "ahora" es el del repositorio. Cada lenguaje se compila con `-O2`, como en `bench/run.sh`:

| Teste | OFS antes | OFS agora | C -O2 | g++ -O2 | Rust | Zig | Go |
|---|---|---|---|---|---|---|---|
| fib | 4,13 | 3,83 | 23,11 | 13,28 | 23,23 | 19,64 | 39,69 |
| loop | 230,48 | 227,35 | 284,34 | 227,36 | 282,30 | 276,23 | 276,60 |
| strings | 11,87 | 11,55 | 190,20 | 192,22 | 190,22 | 190,29 | 28,68 |
| sort | 7,84 | 7,75 | 7,16 | 7,78 | 7,64 | 7,35 | 8,48 |
| alloc | 8,31 | 6,09 | 7,63 | 8,48 | 9,28 | 7,05 | 15,31 |

Con esto, `alloc` pasa a ser el más rápido del grupo (6,09 contra 7,05 de Zig) y `loop` empata con g++ (227 ms). `sort` sigue por detrás: 7,75 contra 7,16 de C, cerca de 8 %, en esta sesión y en las medidas anteriores (entre 6 y 8 %).

- **Causa de `alloc`.** Cada `forge a: Array<stone> = []` del bucle hacía un `malloc` inline y un `free` directo a la libc (o un `calloc` en `ofs_array_new`). El par `malloc`/`free` de 64 bytes cuesta ~5,5 ns en glibc; una lista libre por clase cuesta ~1,4 ns en la misma prueba.
- **Pool del heap (`reservoir.ofs`).** Todo bloque fuera de arena tiene una cabecera de 16 bytes justo antes del puntero: la clase (1 a 16, de 16 en 16 bytes hasta 256; 0 para bloque grande) y una marca. Los bloques pequeños vuelven a una lista libre por clase, `thread_local` (la misma idea que `xen_alloc`, sin contención entre hilos). La lista tiene un tope de 4096 bloques por hilo; por encima, el bloque vuelve a la libc. Cada bloque es un `malloc` propio, así que `free(ptr - 16)` siempre es válido. Los bloques entregados van a cero, como el `calloc` que sustituyen. Un puntero sin la marca (creado por la libc) sigue hacia `free`/`realloc` como antes.
- **Camino inline.** Cuando el tamaño es constante y hasta 256 bytes, el llvmgen emite en el propio código generado el pop/push de la lista (`emit_alloc_inline`, `emit_free_inline`). Cada módulo tiene su lista interna (`__ofs_plm_heads`), así que el código generado no necesita ningún símbolo nuevo del runtime: `--nolibc` sigue enlazando con `magma_nolibc.o` sin cambios. El camino inline solo actúa sin arena de `bedrock`, sin hilos (`__ofs_gen_cell` nulo) y fuera de la caché de texto; cualquier otro caso llama a `ofs_alloc`/`ofs_free`. Los objetivos `-none` (sin libc) no cambian.
- **Bootstrap.** El código generado por el compilador antiguo llama a `free` directamente sobre bloques del pool, que la libc no acepta. La construcción de transición enlaza la etapa 1 con el runtime del dist y genera el runtime nuevo con la etapa 1; las etapas siguientes usan ese runtime. El fixpoint (s2 = s3 y magma) sigue exacto.
- **`sort`.** Lo que queda en el bucle de partición son las comprobaciones de límite de `a[i]` y `a[s]` y la recarga de la cabecera, que LLVM ya saca del bucle. Medido con el IR de `bench/ofs/sort.ofs` tal cual y sin esas comprobaciones (solo para medir): ~1,5 %, dentro del ruido. No hay prueba de rango para el `while (i < hi)` de esta prueba, porque `hi` no es el `len` del array; una prueba así exigiría versionar el bucle, y la ganancia medida no lo justifica. La barrera de alias (`OFSCC_LAA_GUARD`) ya sale con clang >= 15 desde el lanzador. No se mantuvo ningún cambio en `sort`.
- **Pruebas.** `ofs/tests/regress/pool_alloc.ofs` (tamaños en los bordes de las clases, un bloque reutilizado que debe volver a cero, crecimiento de 4 a 4096 elementos cruzando 256 bytes, alias, textos que nacen y mueren en el bucle, un array de textos) y `ofs/tests/regress/pool_threads.ofs` (cuatro plumes con churn de arrays y strings; la suma no depende del planificador). Ambas se comparan con el intérprete.

## Sort: crecimiento del array por realloc (30/11)

El bucle de partición de OFS sale casi igual al de C en ensamblador (datos y longitud en registros; sin la comprobación de límite: 7,50 × 7,47 ms; `OFS_ALIGN` 0/4/6 sin efecto). La diferencia estaba en el `push` de 100 mil elementos (OFS 2,85 × C 2,27 ms): crecer asignando + copiando + liberando cuesta ~0,5 ms; con `realloc`, ~0,15. Ahora `ofs_array_push` usa `ofs_realloc` en el bloque del heap: sort 8,0 → 7,7 ms (C 7,2 en la misma sesión).

## Sin libc (L2/L4): `ofs build --nolibc`

Mediana de 5, `taskset -c 2`, misma sesión (ms):

| Prueba | por defecto (libc) | `--nolibc` |
|---|---|---|
| empty | 2,32 | 2,08 |
| fib | 19,80 | 19,40 |
| loop | 279,85 | 280,35 |
| strings | 12,34 | 13,16 |
| sort | 8,43 | 8,41 |
| alloc | 8,73 | 8,28 |

Lote 4 (29/11), mediana de 5, `taskset -c 2`, misma sesión (ms, media de dos rondas):

| Prueba | por defecto (libc) | `--nolibc` |
|---|---|---|
| empty | 2,3 | 2,0 |
| fib | 3,95 | 3,75 |
| loop | 272,9 | 272,4 |
| strings | 11,9 | 12,1 |
| sort | 8,1 | 7,9 |
| alloc | 8,4 | 6,7 |

Hola mundo: 87.232 bytes (por defecto, dinámico) × 20.048 bytes (`--nolibc`, estático, `--gc-sections`). Se alcanzó la meta del alloc (≤ 7,2 ms) en su momento (medido antes de la ruta inline de perf3; hoy el `alloc` sin libc es de 10,2 ms contra 4,9 de libc, ver la sección siguiente): el `--nolibc` tiene listas libres por clase en el camino sin hilos (sin llamadas extra), `memcpy` con copias de 1 a 32 bytes solapadas y `free` embebido en `ofs_free`. Queda ~1,5% detrás en `strings` (12,1 × 11,9). Con `OFS_LTO=1` (programa + runtime en un módulo) el alloc baja de ~8 a ~4 ms.

## Elección de la vía sin libc (L7): `OFS_LIBC=auto` (opcional)

Mediana de 5 ejecuciones (ms, `taskset -c 2`), salida comprobada con `bench/expected`; cada columna es un `ofs build`: `OFS_LIBC=auto` (sin libc) y la vía por defecto, con libc:

| Prueba | `OFS_LIBC=auto` (sin libc) | por defecto (libc) |
|---|---|---|
| fib | 3,32 | 3,72 |
| loop | 223,7 | 225,5 |
| strings | 11,2 | 11,7 |
| sort | 7,79 | 7,58 |
| alloc | 4,61 | 5,07 |

Con 41 ejecuciones intercaladas y cuartiles: loop empata (−0,2%); fib, strings y alloc van por delante (fib −11%, alloc −8%, strings −3%). **sort sigue 1 a 3% por detrás** (+1,0% por cuartiles; +2,8% en la mediana de 5 de la tabla; +1 a +1,5% en rondas anteriores), lo que no es empate; por eso el valor por defecto sigue con libc y `OFS_LIBC=auto` es opcional. La causa de `alloc` era la cabecera: la ruta inline del llvmgen solo reconoce la cabecera del pool de la libc (clase en −16, marca `5712344846200426316` en −8), y el runtime sin libc escribía `[capacidad, marca]`. Ahora usa el mismo formato (los bloques grandes siguen `[tamaño, NL_BIG]`). En `strings` el costo estaba en el `strlen` de `ofs_str_concat`, que recorre toda la cadena en cada concatenación: el `strlen` sin libc ganó una ruta AVX2 (bloques alineados de 32 bytes, 128 por paso, alineada a 128 antes del bucle), elegida una vez al arrancar por `cpuid`/`xgetbv`, con SSE2 de reserva. El `memcpy` entre 33 bytes y 4 MiB pasó de `rep movsb` a un bucle SSE2 de 64 bytes por paso (más rápido en esta CPU). `calloc` de bloques grandes reutilizados pone a cero solo los bytes pedidos.

**30/11, por defecto:** con el `push` creciendo por `realloc` también en el runtime sin libc (`nolibc/matrix.ofs`), la vía sin libc pasó a ganar en las 5 (3 rondas, mediana de 5; última ronda):

| Prueba | sin libc (por defecto) | `OFS_LIBC=on` |
|---|---|---|
| fib | 3,49 | 3,76 |
| loop | 218,8 | 219,8 |
| strings | 10,99 | 11,43 |
| sort | 6,99 | 7,35 |
| alloc | 4,56 | 4,98 |

Por eso `OFS_LIBC=auto` pasó a ser el valor por defecto en Linux x86-64/aarch64 (fuera de Termux).

## Consistencia entre `ofs run` y `ofs build`

El intérprete y el generador de LLVM comparten el lexer, el parser y el verificador de tipos, y `ofs run` acepta `extern`/`rift vein` (a través del Rift) y punteros reales. La regla es la misma en ambos modos: una diferencia en la salida es un error o una limitación documentada. Verifique con `ofs twin` y con `bash tests/parity/run.sh` (véase la [matriz de paridad](COMPILED_LANGUAGE.md)); en caso de duda, `ofs build` es la referencia.

## IR: `nocapture` en los parámetros y F3 parcial (30/11)

- **`nocapture`.** El llvmgen marca `nocapture` en todo parámetro puntero (`obsidian`, `Array`, monolith y `*T`) que el análisis de escape prueba que no escapa: no se guarda, no se devuelve y no pasa a una llamada desconocida. Para funciones del propio módulo la prueba usa un punto fijo optimista (empieza con "ningún parámetro escapa" y quita hechos hasta estabilizar; si no converge en 64 pasadas, cae en el análisis pesimista). Así la recursión que solo reenvía el puntero (`soma`, `zera`, el `quick` del `sort`) también se prueba. Las máscaras que deciden la asignación en la pila no cambian. Para desactivarlo: `OFSCC_NOALIAS=0`.
- **`noalias` no se aplicó.** En OFS, `f(a, a)` con dos `Array` es válido y no hay análisis de alias que demuestre lo contrario; `noalias` ahí sería una miscompilación.
- **`readonly` se aplicó el 30/11** (con análisis de efectos de escritura; ver la sección siguiente).
- **`nounwind` no se aplicó.** OFS no genera `invoke`, `landingpad` ni `personality`, y `tremor`/`catch` es un salto, no un desenrollado. LLVM 22 ya infiere `nounwind` donde es demostrable (5 ocurrencias en el `-O2` de los benchmarks); añadirlo a todos los `define` no cambiaría nada medido.
- **Por qué `nocapture` y no `captures(none)`.** clang 22 acepta los dos y convierte `nocapture` en `captures(none)` al leer el IR (`llvm-as | llvm-dis`). `nocapture` es además la forma que leen LLVM más antiguos (y el NDK).
- **Medición** (`bench/ofs`, `bench_ofs.sh`, mediana de 5 ejecuciones por ronda, µs de reloj con `taskset`, dos rondas intercaladas, `OFS_LIBC=on`, ms):

| bench | base (ronda 1 / 2) | nocapture (ronda 1 / 2) |
|---|---|---|
| fib | 4,18 / 4,59 | 4,42 / 4,45 |
| loop | 224,9 / 227,5 | 228,0 / 222,0 |
| sort | 8,42 / 8,31 | 8,74 / 8,15 |
| alloc | 7,72 / 5,89 | 6,11 / 5,41 |
| strings | 15,05 / 12,70 | 12,79 / 12,02 |

  Ninguna ganancia medible, y ningún empeoramiento por encima del ruido (la variación entre rondas llega a 3 ms en `loop` y `strings`). El IR confirma que el atributo llega a `sort` (`quick`); fib y loop no tienen parámetro puntero, así que no podían cambiar. Se mantiene porque no empeora nada y como base para análisis futuros; no es una mejora de rendimiento medida.
- **Pruebas.** `ofs/tests/regress/nocapture_params.ofs`: parámetros que no escapan (lectura, escritura por índice, recursión, monolith leído por campo) mezclados con los que escapan (guardado en un `Array` global, devuelto). `regress/run.sh` comprueba el IR: atributo donde no escapa (`soma`, `zera`, `nome_de`, `dobra`), ausente donde escapa (`guarda`, `primeiro`), y ninguno con `OFSCC_NOALIAS=0`.

### F3 parcial: el llvmgen lee el tipo del typeck

El typeck anota casi toda expresión con `node_set_type`. El llvmgen ya leía esa anotación en literales, identificadores (`IDENT`) y acceso a elemento (`INDEX`). Este paso hace que también el acceso a campo (`FIELD`) use la anotación, con respaldo en el tipo derivado cuando la anotación falta o es `unknown` (helper `ann_type_or`). `bool1` (el i1 de las comparaciones) sigue siendo tipo del llvmgen.

- **Verificación.** IR de todos los programas de `ofs/tests/regress`, `ofs/tests/*`, `ofs/examples` y `bench/ofs` que generan IR en modo `ir` (312 de 600 entradas; las demás son solo `check` o `run`): idéntico al compilador anterior, con el atributo `nocapture` quitado para aislar el cambio de F3.
- **Diagnóstico.** `OFSCC_TDIFF=1` compara, en cada `emit_expr`, el tipo derivado con el de la anotación e imprime `TDIFF`.
- **Lo que muestra el censo.** `ofscc.ofs` (el propio compilador): 10.535 divergencias, casi todas `BIN_OP` y `UNARY_OP` con `bool1` frente a `bool` (representación del i1, no otro tipo). En todo el corpus (35.859 líneas) las divergencias reales son pocas: `BIN_OP` con `u64` frente a `stone` (135), `CALL` con `void` frente a `unknown` (133, la anotación no conoce el tipo), `BIN_OP` con `Item` (6), `CALL` con `*stone` frente a `ptr` (8), y algunas `BIN_OP`/`FIELD` con `unknown`.
- **Lo que falta.** `CALL` (tabla de tipos de retorno por nombre de builtin, en decenas de ramas), `BIN_OP` (cambiar a la anotación alteraría el IR de las operaciones `u64`, división y comparación sin signo, así que necesita un paso propio con el IR comparado), `coerce_for_store` y unos 200 usos de `_expr_type`. `UNARY_OP` se evaluó y no entró: el censo lo muestra divergiendo solo en `bool1`/`bool`, que el helper ya conserva, así que el cambio no alteraría nada.

## IR: `readonly` en los parámetros y residuos de F3 (30/11)

- **`readonly`.** El llvmgen marca `readonly` en el parámetro puntero cuando la `vein`, y todo lo que llama, no escribe memoria que no sea variable local (`wr_compute`). Es un punto fijo monótono sobre el grafo de llamadas: empieza con "ninguna vein escribe" y marca como escritora la que tiene una escritura directa o llama a una escritora, hasta estabilizar. Cuentan como escritura: `=`, `op=`, `++`/`--` con destino que no sea variable local (índice, campo, `*p`, global); `ofs_array_push`/`set`/`pop`; llamada indirecta (vein guardada en variable); llamada a extern o a builtin fuera de la lista pura; asm (`quartz`) y lambda. La asignación (`ofs_alloc`, `ofs_array_new`, variante, monolith) y los builtins puros (`echo`, `ofs_str_*`, `ofs_array_len`/`get`, `strlen`...) no cuentan.
- **Por qué es seguro.** Un parámetro solo es `readonly` si ningún camino de la llamada escribe en su memoria, incluso por un global o por otro nombre. Asignar al propio parámetro (`p = q`) también cuenta, porque un monolith pasado por referencia se escribe en el objeto del llamador (sin copia local; `copia` en la prueba). Una vein que escribe en un global no gana `readonly` aunque no toque el parámetro, porque el global puede ser el mismo objeto (`readonly_params` lo cubre con `le_global`). Las llamadas indirectas, los externs y la recursión mutua son conservadores.
- **Desactivar.** `OFSCC_READONLY=0` quita solo `readonly`; `OFSCC_NOALIAS=0` quita `readonly` y `nocapture` juntos.
- **Verificación.** IR de 366 programas del corpus: 171 ganan el atributo. Frente al compilador instalado, nada más cambia salvo 5 programas con `call void` (4 llamadas a procedimiento y `ofs_free`; ítem F3 abajo). `regress/run.sh` comprueba positivos y negativos (`readonly_params`) y los dos desactivadores.
- **Medición** (`bench/ofs`, `bench_ofs.sh`, mediana de 5 ejecuciones por ronda, `taskset -c 2`, dos rondas intercaladas, ms; base = `ofs/dist` antes de este paso, ambos con el runtime sin libc):

| bench | base (ronda 1 / 2) | readonly (ronda 1 / 2) |
|---|---|---|
| empty | 2,00 / 1,93 | 2,16 / 2,06 |
| fib | 3,70 / 3,87 | 3,82 / 3,85 |
| loop | 220,18 / 219,71 | 221,81 / 219,96 |
| sort | 7,87 / 7,69 | 7,65 / 7,47 |
| alloc | 6,08 / 5,27 | 4,94 / 4,91 |
| strings | 11,42 / 11,06 | 11,53 / 11,17 |

  Ninguna ganancia medible. Los seis binarios de los benchmarks son idénticos (mismo md5) entre la base y el `readonly`: el atributo no cambia ningún programa medido, así que la variación entre rondas es solo ruido del entorno (llega a 2 ms en `empty` y `alloc`). No es una mejora medida, y la medición no muestra regresión. El `-O2` ya trataba las funciones internas, y los benchmarks que más usan punteros (`sort`, `alloc`) escriben en los arrays, así que no cambian. Se mantiene porque es el efecto correcto y no empeora; no es una mejora medida.
- **No hecho.** `noalias` (sigue fuera: `f(a, a)` muestra que no hay prueba sin análisis de alias). `writeonly` (exigiría análisis de lectura, sin ganancia prevista).

### F3: anotación del typeck en los residuos

- **Literal de `Array<T>`.** El nodo `NK_ARRAY_LIT` ahora tiene tipo (`Array<T>`, o `Array` si los elementos no son del mismo tipo básico). No había divergencia de representación: faltaba la anotación.
- **`ofs_array_pop`.** El runtime devuelve la dirección del elemento. El tipo del valor sale del `Array<T>` del receptor, sea cual sea la expresión; sin él, `*stone`. **Error corregido:** `pop` de un campo (`forge tope = ofs_array_pop(p.items)`) devolvía la dirección e imprimía `1041429440`; ahora imprime el valor.
- **Campos de monolith en el pre-paso.** Los campos se registran antes de revisar cualquier cuerpo. Antes, una `vein` revisada antes del `monolith` (otro archivo del `attach`) veía `p.campo` como `unknown`; en Migmatite eso dejaba 159 asignaciones `unknown`.
- **Procedimiento** (`vein` sin `->`) tiene tipo `void`: la llamada sale como `call void`. Antes salía `call ptr` contra `define void`, IR mal tipado que clang aceptaba.
- **Builtins.** `ofs_array_new` tiene tipo `Array` y `ofs_free` tiene tipo `void`. `ofs_alloc` sigue `unknown` a propósito: es un puntero genérico, como `void*` en C.
- **Diagnóstico estricto `OFSCC_TDIFF=2`.** Imprime solo `sem_anotacao` (typeck sin tipo concreto), `guarda` (anotación rechazada por la guarda de representación) y `diff` (tipo distinto con la misma representación). Censo final del corpus (490 entradas): `guarda` 0; `sem_anotacao` 9, de ellas 8 de `th.accent_primary` en `oll_x11.ofs` y `oll_macos.ofs` (campo que no existe en ningún monolith de la stdlib; error de la stdlib) y 1 de `ofs_alloc`. Migmatite: 0. Los `diff` restantes son de la misma representación (`ptr`/`*stone`, `stone`/`u64`, `stone`/`Item`) y el IR no cambia.
- **Residuo.** `_expr_type` sigue calculándose en cada rama del llvmgen (223 usos) y existe `coerce_for_store`. El tipo derivado solo decide donde no hay anotación, pero F3 final solo se cierra cuando esa lectura salga del código. `bool1` (i1 de comparación) es la excepción documentada: es representación del llvmgen, no tipo del typeck.
- **IR.** Frente al compilador instalado (366 programas): `readonly` en 171 programas y, además, `call void` en 5 (4 procedimientos y `ofs_free`); ninguna otra diferencia.
- **Pruebas.** `readonly_params` (nativo, intérprete e IR), `f3_residuos` (Array anidado, pop de campo, monolith usado antes de declararse, asignadores, procedimiento).

## Cargador ELF en el runtime sin libc (dlopen con `--nolibc`)

El `dlopen` del runtime sin libc es un cargador ELF propio (`ofs/stdlib/runtime/nolibc/dl_elf.ofs`). Solo entra en el enlace de los programas que usan `dlopen` (`--gc-sections` quita el resto), así que el hello no cambia: **28.584 bytes**, con y sin el cargador. Un programa con `process` pasó de 47.344 a 47.384 bytes (40 bytes más, del hook de `dlsym`). Bench (`bench/ofs`, mediana de 5, `taskset -c 2`), `--nolibc` con la dist instalada (antes) y con el runtime nuevo (después):

| Prueba | antes (ms) | después (ms) |
|---|---|---|
| empty | 2,05 | 2,17 |
| fib | 4,02 | 3,96 |
| loop | 224,62 | 224,73 |
| strings | 11,68 | 11,44 |
| sort | 8,96 | 7,86 |
| alloc | 6,10 | 5,54 |

Variación de una ronda, dentro del ruido: ninguna peor medida. La prueba funcional es `ofs/tests/nolibc/dl/run.sh` (x86-64 y aarch64 con qemu).
