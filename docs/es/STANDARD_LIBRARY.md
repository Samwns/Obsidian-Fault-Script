# Referencia de la biblioteca estándar de OFS

Los módulos de la biblioteca estándar de OFS están ubicados en el directorio `ofs/stdlib/`. Los módulos instalados en el sistema se importan por nombre con la directiva `attach`:

```ofs
attach {math}
attach {string}
attach {io}
```

Durante el desarrollo o en proyectos locales, un archivo específico puede importarse mediante ruta relativa o absoluta usando el prefijo `F:`:

```ofs
attach {F:../modulos/meu_modulo.ofs}
```

---

## 1. Módulos fundamentales

### `math.ofs`

Operaciones y funciones matemáticas implementadas en OFS puro:

- `square(x)`: Devuelve el cuadrado del número (`x * x`).
- `cube(x)`: Devuelve el cubo del número (`x * x * x`).
- `sum_range(inicio, fim)`: Calcula la suma del intervalo inclusivo de enteros.
- `is_prime(n)`: Comprueba la primalidad verificando divisores impares.
- `count_digits(n)`: Devuelve la cantidad de dígitos del entero.
- `sum_digits(n)`: Devuelve la suma de los dígitos decimales del número.
- `reverse_number(n)`: Invierte el orden de los dígitos decimales.
- `is_palindrome_number(n)`: Comprueba si el número es idéntico a su inverso.

```ofs
attach {math}

core main() {
    echo(square(12));
    echo(is_prime(97));
}
```

### `string.ofs`

Rutinas auxiliares para manipular cadenas sobre las primitivas del runtime:

- `repeat_str(texto, vezes)`: Devuelve la cadena repetida el número de veces indicado.
- `starts_with_char(texto, codigo_char)`: Comprueba si el primer carácter de la cadena coincide con el código ASCII indicado.
- `is_empty(texto)`: Devuelve verdadero si la cadena tiene longitud cero.

El runtime nativo ofrece además las rutinas `ofs_str_len`, `ofs_str_char_at`, `ofs_str_substr`, `ofs_str_concat`, `ofs_str_eq`, `ofs_str_contains` y conversiones numéricas.

### `strbuf.ofs`

Búfer de texto cuya capacidad se duplica al llenarse (anexar es O(1) amortizado). Úselo cuando el texto se arma en muchos pasos o pasa por varias funciones:

- `strbuf.create(capacidad)`: crea un `StrBuf` vacío.
- `strbuf.append(b, texto)`, `strbuf.append_char(b, codigo_byte)`, `strbuf.append_int(b, n)`: anexan al final.
- `strbuf.to_obsidian(b)`: devuelve una **copia** del contenido (la cadena no cambia si el búfer sigue creciendo).
- `strbuf.length(b)`, `strbuf.clear(b)` (lo vacía y conserva la capacidad), `strbuf.release(b)` (libera la memoria).

```ofs
attach {strbuf}

core main() {
    fog b: StrBuf = strbuf.create(64);
    strbuf.append(b, "total: ");
    strbuf.append_int(b, 42);
    echo(strbuf.to_obsidian(b));
    strbuf.release(b);
}
```

Funciona igual en `ofs build` y en `ofs run` (usa memoria cruda del runtime, que el intérprete alcanza por el Rift).

**Cadenas y memoria.** Las cadenas no tienen GC ni conteo de referencias: `t = s` hace que ambas variables apunten al mismo texto. El compilador nativo solo reutiliza o libera memoria cuando demuestra que nadie más ve el valor: `s = s + x` / `s += x` en una variable local que nunca se copia a otro lugar crecen en el lugar; las partes intermedias de `a + b + c` y un `f(a + b)` cuyo parámetro no se guarda se liberan; los arrays locales que no escapan se liberan al final de su ámbito. Si la variable se copia, se guarda en un campo/array o se pasa a una función que la guarda, todo funciona como antes (una copia nueva en cada `+`).

### `io.ofs`

Entrada y salida en la terminal:

- `etch(mensaje = "", defecto = "")`: Muestra el mensaje **en la misma línea** y lee una línea (sin el `\r` de Windows). Una línea vacía o solo con espacios devuelve `defecto`; los espacios escritos se mantienen.
- `etch_stone(mensaje = "", error = "Digite um numero inteiro.", intentos = 5, defecto = 0)`: Lee un entero (`[+/-]digitos`, ignora espacios en los extremos). Una respuesta inválida muestra `error` y vuelve a preguntar; tras `intentos` inválidos (o el fin de la entrada) devuelve `defecto`.
- `etch_crystal(mensaje = "", error = "Digite um numero.", intentos = 5, defecto = 0.0)`: Lee un decimal (acepta `1.75` y `1,75`), con las mismas reglas.
- `etch_split(mensaje = "")`: Lee una línea y devuelve los valores separados por espacio o tab (`Array<obsidian>`; `"1 2  3"` da tres textos). Con la entrada terminada, devuelve una lista vacía.
- `etch_eof()`: `true` cuando la última lectura llegó al fin de la entrada (Ctrl+D o archivo redirigido). Con la entrada terminada, `etch_stone` y `etch_crystal` devuelven el valor por defecto de inmediato, sin repetir la pregunta hasta agotar los intentos.
- Auxiliares: `etch_raw()`, `etch_trim(s)`, `etch_is_stone(s)`, `etch_is_crystal(s)`, `etch_to_crystal(s)`, `etch_is_space(c)`.
- `prompt(mensagem)`: Imprime el mensaje (con salto de línea) y lee una línea de la entrada estándar (stdin). Se mantiene igual; para código nuevo, use `etch`.

```ofs
attach {io}

core main() {
    fog nombre = etch("Nombre: ");
    fog ciudad = etch("Ciudad: ", "Cabedelo");
    fog edad   = etch_stone("Edad: ");
    fog altura = etch_crystal("Altura: ");
    echo(nombre + " tiene " + edad + " años");
}
```
- `print_separator(caractere, tamanho)`: Imprime una línea repetida con el carácter delimitador.
- `print_header(titulo)`: Imprime un encabezado con formato en la terminal.

### `terminal_colors.ofs`

Declaración de constantes de control ANSI y utilidades para dar formato a texto con colores en emuladores de terminal compatibles.

### `wasm.ofs`

Capa OFS para salida, reloj, aleatoriedad y finalización en módulos WebAssembly:

- `wasm.write(texto)` y `wasm.println(texto)`: escriben en stdout.
- `wasm.write_err(texto)` y `wasm.error(texto)`: escriben en stderr.
- `wasm.now_ms()`: milisegundos desde el epoch Unix.
- `wasm.random()`: valor pseudoaleatorio en `[0, 1)`.
- `wasm.exit(codigo)`: termina la ejecución a través del host.

```ofs
claim rift
attach {wasm}

core main() {
    wasm.println("OFS dentro de WebAssembly");
    wasm.error("mensaje de diagnóstico");
}
```

El módulo está implementado en OFS e importa `env.js_write`, `env.js_write_err`,
`env.js_exit`, `env.agora` y `env.aleatorio`. El host debe proporcionar estos
imports. `wasm.ofs` define la API del host; generar y enlazar el `.wasm` sigue
siendo responsabilidad del flujo de compilación y del host.

---

### `sort.ofs`

Ordenación estable y búsqueda binaria para `Array<stone>`, `Array<crystal>` y `Array<obsidian>`. Todavía no hay genéricos: hay un trío de funciones por tipo, con el sufijo `stones`, `crystals` u `obsidians`. El módulo es `ofs/stdlib/sort.ofs`.

- **Ordenar:** `sort.stones(a)` (y `crystals`, `obsidians`) ordena en el sitio, en orden creciente, de forma estable y en O(n log n). `sort.stones_by(a, cmp)` usa un comparador propio `cmp: vein(T, T) -> stone`, que devuelve negativo, cero o positivo (también `crystals_by` y `obsidians_by`).
- **Comprobar:** `sort.is_sorted_stones(a)` (y `is_sorted_crystals`, `is_sorted_obsidians`) devuelve `bool`.
- **Buscar:** `sort.search_stones(a, clave)` devuelve el índice del primer elemento igual a la clave, o `-1`. `sort.lower_bound_stones(a, clave)` devuelve el primer índice cuyo elemento no es menor que la clave (de `0` a `len`), útil para insertar en orden. Las versiones `_by` reciben el comparador como último argumento.
- **Comparadores por defecto:** `sort.cmp_stone`, `sort.cmp_crystal` y `sort.cmp_obsidian`. `obsidian` compara por bytes (como `strcmp`).

Para ordenar `stone` por una clave, use `stones_by` con un comparador que mire la clave. Se aceptan un array vacío o con un elemento.

```ofs
attach {sort}

vein por_len(a: rune, b: rune) -> ingot { return ofs_str_len(a) - ofs_str_len(b); }

core main() {
    fog v: Array<ingot> = [5, 3, 9, 1];
    sort.stones(v);  // [1, 3, 5, 9]
    echo(sort.search_stones(v, 5));  // 2
    echo(sort.search_stones(v, 4));  // -1
    echo(sort.lower_bound_stones(v, 4));  // 2
    fog nombres: Array<rune> = ["gnaisse", "mica", "xisto"];
    sort.obsidians_by(nombres, por_len);  // mica, xisto, gnaisse (los empates mantienen su orden)
}
```

La prueba `ofs/tests/regress/sort_basic.ofs` cubre toda la API, en modo nativo e interpretado.

### `json.ofs`

Lectura y escritura de JSON en OFS puro. Un valor es un id (`stone`) en un pool de nodos (`-1` = ausente/inválido). Un nodo pertenece a un único padre; para reutilizarlo use `json.clone`.

- `json.parse(texto) -> stone`: devuelve la raíz o `-1`; `json.last_error()` da el mensaje y la posición (en bytes). Acepta BOM; rechaza basura al final.
- `json.stringify(h)` (compacto) y `json.stringify_indent(h, "  ")` (una línea por hijo, como `JSON.stringify`).
- Constructores: `json.nul()`, `json.boolean(b)`, `json.int(n)`, `json.num(x)` (los enteros exactos siguen siendo enteros; el resto usa `%.15g`; NaN/infinito pasan a `null`), `json.str(s)`, `json.arr()`, `json.obj()`.
- Lectura: `kind(h)` (constantes `json.K_NULL`, `K_FALSE`, `K_TRUE`, `K_INT`, `K_FLOAT`, `K_STR`, `K_ARR`, `K_OBJ`), `get(o, clave)`, `has(o, clave)`, `at(a, i)`, `len(h)`, `keys(o)`, `key(h)`, `first/next` (lista de hijos), `as_str`, `as_num` (crystal), `as_int`, `as_bool`, `is_obj/is_arr/is_str/is_num/is_bool/is_null`.
- Escritura: `put(o, clave, v)` (reemplaza en el lugar, mantiene la posición), `push(a, v)`, `remove(o, clave)`, `clone(h)`.
- `json.reset()` vacía todo el pool.

Notas: las cadenas de OFS no admiten NUL, así que `\u0000` se descarta; un surrogate suelto pasa a U+FFFD; los escapes desconocidos y los caracteres de control crudos dentro de una cadena son error; los números siguen la gramática JSON (enteros de hasta 18 dígitos son enteros; los demás se guardan como texto de coma flotante y salen como se escribieron). Las claves duplicadas se mantienen (`get` devuelve la primera). `get`/`put` son lineales en el número de hijos del objeto.

```ofs
attach {json}

core main() {
    fog v = json.parse("{\"a\": [1, 2.5, \"x\\u00e9\"]}");
    echo(json.stringify(v));
    echo(json.as_num(json.at(json.get(v, "a"), 1)));
    json.reset();
}
```

### `textmap.ofs`

Mapa y conjunto con clave de texto (FNV-1a, sondeo lineal con lápidas, crece al pasar de 3/4 de ocupación). Los mapas viven en un pool global: `textmap.new()` devuelve el id.

- `textmap.set(m, clave, v)` (entero), `set_str(m, clave, texto)`.
- `get(m, clave)` (`-1` si no existe), `get_or(m, clave, por_defecto)`, `get_str(m, clave)` (`""` si no existe), `has`, `remove`, `len`, `clear` (mantiene la capacidad).
- `keys(m) -> Array<obsidian>`: claves vivas en el orden de la tabla (no el de inserción).

`textset` (mismo archivo): `textset.new()`, `add`, `has`, `remove`, `len`, `clear`, `items` (array de claves).

```ofs
attach {textmap}

core main() {
    fog m = textmap.new();
    textmap.set(m, "ana", 31);
    textmap.set_str(m, "ciudad", "Recife");
    echo(textmap.get(m, "ana"));
    echo(textmap.get_or(m, "bia", -1));
    echo(textmap.get_str(m, "ciudad"));
    textmap.remove(m, "ana");
}
```

### `map.ofs`

Mapa genérico `Map<K, V>` sobre `textmap` y `hashmap`, tipado en tiempo de compilación:

- `map.new<K, V>() -> Map<K, V>`
- Métodos: `set(k, v)`, `get(k, fallback)`, `get_or(k, fallback)`, `has(k)`, `remove(k)`, `len()`, `clear()`, `keys() -> Array<K>`, `values() -> Array<V>`.

### `conduit.ofs` (canales entre plumes) y `clasp` (traba)

```
attach {conduit}
forge c = conduit.new<stone>(8)           // Conduit<T>, capacidad fija
forge t = plume(geode () -> void { c.send(10); c.close() })
forge v = c.recv()                         // 10
t.join()
forge m = clasp.new()                      // Clasp
m.lock()
m.unlock()
```

- `conduit.new<T>(cap) -> Conduit<T>` (capacidad mínima 1). Es una cola circular:
  - `send(v)` espera si la cola está llena;
  - `recv()` espera si está vacía y no cerrada; cerrada y vacía, da `throw`;
  - `try_recv(out: Array<T>) -> bool` no espera: si hay un valor, lo apila en `out` y devuelve `true`;
  - `close()` cierra el canal; `len()` devuelve la cantidad de valores.
- `clasp.new() -> Clasp`: `lock()` y `unlock()`. La traba no es reentrante.
- La espera y la traba usan las primitivas `fault_plume_*` del runtime. En nativo son `pthread_mutex`/`pthread_cond`: un deadlock con plumes vivas y bloqueadas cuelga el proceso; el error de deadlock solo aparece cuando no hay ninguna plume viva. En `ofs run`, vea `plume`.
- `Conduit<T>` y `Clasp` siguen el patrón de `Map<K, V>` y `map.new`.

### `sieve.ofs`

Expresiones regulares en OFS puro. El patrón se convierte en un NFA de Thompson y la búsqueda corre en una VM Pike: tiempo lineal en el texto, sin retroceso (`(a*)*b` contra 30 `a` es instantáneo). Coincidencia *leftmost-first*, como en Perl/Python. Las coincidencias avanzan por caracteres UTF-8: `.`, clases y literales acentuados casan un carácter completo.

- `sieve.compile(patron)`: devuelve un handle (stone) reutilizable, o `-1` si el patrón tiene error. El texto del error está en `sieve.crack()` (vacío tras una compilación correcta).
- `sieve.test(re, s)`: ¿hay coincidencia en `s`?
- `sieve.find(re, s)` / `sieve.find_from(re, s, pos)`: inicio (byte) de la primera coincidencia, o `-1`. Guardan la última coincidencia en el handle.
- `sieve.match_end(re)`: fin (byte, exclusivo) de la última coincidencia, o `-1`.
- `sieve.group(re, n)`: texto del grupo `n` de la última coincidencia (`0` = coincidencia completa); grupo sin captura o inexistente da `""`.
- `sieve.find_all(re, s)`: `Array<obsidian>` con todas las coincidencias (incluye las vacías, como `findall` de Python).
- `sieve.replace(re, s, rep)`: sustituye todas las coincidencias; `$0`..`$9` son grupos y `$$` da `$`.
- `sieve.split(re, s)`: `Array<obsidian>` con las partes entre coincidencias; una coincidencia vacía no divide.

Sintaxis: literales; `.` (cualquier carácter menos salto de línea); clases `[a-z]`, `[^...]`, `[]x]`; escapes `\d \w \s \D \W \S`, `\n \t \r \f \v` y `\` + puntuación literal; cuantificadores `* + ? {m} {m,} {m,n}`, con `?` después para la versión perezosa (`*?`, `{m,n}?`); anclas `^` y `$` (inicio y fin del texto, sin multilínea); alternativa `|`; grupos capturadores `( )` y no capturadores `(?: )`. `\w` es ASCII más las letras de Latin-1 y Latin Extended-A. Sin backreferences, `\b` ni lookaround: usarlos es error de compilación. Límites: `{m,n}` hasta 1000 y 200000 instrucciones por patrón.

Los handles viven en un registro global del módulo: compilar el mismo patrón en un bucle acumula handles (compila una vez y reutiliza).

```ofs
attach {sieve}

core main() {
    fog re = sieve.compile("(\\d+)-(\\d+)");
    if (sieve.test(re, "tel 12-34")) {
        echo(sieve.group(re, 2));                       // 34
    }
    echo(sieve.replace(sieve.compile("(\\w+)@(\\w+)"), "joao@casa", "$2:$1"));  // casa:joao
    fog partes = sieve.split(sieve.compile(",\\s*"), "a, b,c");  // [a, b, c]
}
```

Funciona igual en `ofs build` y `ofs run` (prueba `sieve_basic`).

### `regex.ofs`

Fachada de nombres cortos sobre `sieve`, para proyectos que prefieren el nombre convencional `regex`. Usa el mismo motor, sintaxis, comportamiento UTF-8, límites y registro global de handles documentados arriba. Usa `attach {sieve}` para acceder directamente a la API completa.

- `regex.compile(patron)`, `regex.crack()`: compilar y leer el último mensaje de error.
- `regex.test(re, texto)`: comprobar si existe una coincidencia.
- `regex.find(re, texto)` / `regex.find_from(re, texto, inicio)`: posición inicial en bytes o `-1`.
- `regex.match_end(re)` / `regex.group(re, n)`: fin exclusivo y grupo de la última coincidencia.
- `regex.find_all(re, texto)`, `regex.replace(re, texto, reemplazo)`, `regex.split(re, texto)`: operaciones en lote.

```ofs
attach {regex}

core main() {
    fog re = regex.compile("(\\d+)-(\\d+)");
    if (regex.test(re, "tel 12-34")) {
        echo(regex.group(re, 2));  // 34
    }
}
```

### `utf8.ofs`

Caracteres UTF-8 sobre cadenas de bytes. Un byte que no inicia una secuencia válida (suelto, truncado, overlong, surrogate, por encima de U+10FFFF) cuenta como un carácter propio con el valor del byte, así que ninguna función falla con entrada inválida.

- `utf8.len(s)`: número de caracteres.
- `utf8.next(s, i)`: índice (byte) del siguiente carácter; fuera del texto devuelve `i`.
- `utf8.cp_at(s, i)`: code point del carácter en `i` (`-1` fuera del texto).
- `utf8.encode(cp)`: texto UTF-8 del code point (fuera de 0..U+10FFFF o surrogate pasa a U+FFFD).
- `utf8.valid(s)`: ¿el texto es UTF-8 válido?
- `utf8.chars(s)`: `Array<obsidian>`, un carácter por posición.
- `utf8.sub(s, inicio, cantidad)`: recorte por caracteres.
- `utf8.upper(s)` / `utf8.lower(s)`: cubren ASCII, Latin-1 Supplement (ç→Ç, ã→Ã, é→É, ñ→Ñ, ÿ→Ÿ) y Latin Extended-A (ő→Ő, ł→Ł). Los demás caracteres (ß, µ, ı, İ, ŉ, ſ...) quedan igual.

```ofs
attach {utf8}

core main() {
    echo(utf8.len("João ação"));        // 9
    echo(utf8.sub("João", 1, 2));       // oã
    echo(utf8.upper("ação"));           // AÇÃO
    echo(utf8.valid("ok"));             // true
}
```

Funciona igual en `ofs build` y `ofs run` (prueba `utf8_basic`).

### `chrono.ofs`

Tiempo, fechas y duraciones. La API es la misma en Linux, Android y macOS (`chrono.ofs`) y en Windows (`chrono_windows.ofs`): `attach {chrono}` elige `chrono_windows.ofs` solo en un destino Windows, así que el código no cambia; el namespace `chrono` es el mismo.

- **Relojes:** `now_ms()` (milisegundos desde 1970-01-01 UTC), `unix()` (segundos), `mono_ns()` y `mono_ms()` (monotónicos: nunca retroceden; úsalos solo para diferencias), `sleep_ms(ms)`.
- **Fechas:** `utc(t)` y `local(t)` devuelven un `DateTime` con los campos `year`, `month` (1-12), `day`, `hour`, `min`, `sec`, `wday` (0 = domingo), `yday` (1 a 366) y `offset` (segundos al este de UTC; 0 en `utc`). `make_utc(y, mo, d, h, mi, s)` es la inversa; día, hora, minuto y segundo fuera de límite se normalizan solos.
- **Texto:** `format(t, fmt)` formatea `t` en UTC y `format_tm(dt, fmt)` formatea un `DateTime` (por ejemplo `local(t)`). Especificadores: `%Y %y %m %d %e %H %I %M %S %p %j %a %A %b %B %w %z %F %T %%`, con nombres en inglés. Un especificador desconocido sale tal cual. OFS no tiene sobrecarga de funciones, por eso son dos nombres.
- **Parse:** `parse_iso(s)` devuelve segundos y `parse_iso_ms(s)` milisegundos, para `YYYY-MM-DD` o `YYYY-MM-DDTHH:MM:SS[.fff][Z|+HH:MM|-HH:MM]` (acepta `T`, `t` o espacio). Sin zona horaria, se toma UTC. Texto mal formado o una fecha que no existe (30 de febrero, mes 13, hora 24, segundo 60) devuelve `chrono.BAD_TIME`.
- **Duraciones** (siempre en milisegundos): `ms(n)`, `sec(n)`, `min(n)`, `hours(n)`, `days(n)` y `fmt_duration(ms)`, que devuelve `1h 02m 03s`, `2m 03s`, `3s` o `250ms` (un negativo lleva `-` delante).

`utc`, `make_utc`, `format`, `parse_iso` y las duraciones dan el mismo resultado en cualquier máquina, con `ofs run` y con `ofs build`. `local`, `now_ms`, `unix` y los relojes monotónicos dependen de la máquina y de su zona horaria. En Windows, `local()` aplica la regla de horario de verano actual a cualquier `t`.

```ofs
attach {chrono}

core main() {
    echo(chrono.format(951782400, "%Y-%m-%d %H:%M:%S %a"));   // 2000-02-29 00:00:00 Tue
    echo(chrono.parse_iso("2024-03-01T12:00:00-03:00"));      // 1709305200
    echo(chrono.fmt_duration(chrono.hours(1) + chrono.sec(2)));  // 1h 00m 02s
    fog t0 = chrono.mono_ns();
    chrono.sleep_ms(20);
    echo((chrono.mono_ns() - t0) >= 20000000);                // true
}
```

### `random.ofs`

Números pseudoaleatorios con xoshiro256** (estado expandido desde la semilla con splitmix64) y entropía del sistema. Con `random.seed(n)` la secuencia es fija e igual en `ofs build` y en `ofs run`. Sin `seed`, la semilla sale del reloj y del pid. En Windows, `attach {random}` usa `random_windows.ofs` (`BCryptGenRandom`) solo.

- **Generador:** `seed(n)`, `next_u64()` (u64), `int(lo, hi)` (stone en `[lo, hi]`, sin sesgo: descarta el rango que sobra del módulo), `float()` (crystal en `[0, 1)`, con 53 bits), `chance(p)` (bool), `shuffle(arr)` (baraja un `Array<stone>` en el lugar, Fisher-Yates) y `choice(arr)` (un elemento; `0` si el array está vacío).
- **Entropía del sistema** (no reproducible): `secure_u64()` (u64), `secure_bytes(n)` (obsidian con `2n` dígitos hexadecimales en minúscula; `obsidian` es texto terminado en NUL y no guarda el byte 0) y `secure_fill(p, n)` (rellena `n` bytes crudos desde `p` y devuelve `bool`). Usa `getrandom(2)` y recurre a `/dev/urandom`. Si el sistema no da entropía, el programa termina con código 1.

Linux y Android usan `random.ofs`. Windows usa `random_windows.ofs`, con la misma API: la entropía viene de `BCryptGenRandom` y la semilla de `GetSystemTimeAsFileTime` más el id del proceso. La secuencia del generador es la misma en las dos versiones.

```ofs
attach {random}

core main() {
    random.seed(42);
    echo(random.int(1, 6));                  // dado con semilla fija
    fog mazo: Array<ingot> = [1, 2, 3, 4, 5];
    random.shuffle(mazo);
    echo(random.chance(0.25));
    echo(ofs_str_len(random.secure_bytes(16)));   // 32
}
```

## 2. Módulos de la stack web

### `odl.ofs`

API programática en OFS para construir y generar árboles de documentos ODL/HTML:

- **Nivel estructural**: `document`, `meta`, `css`, `icon`, `script`, `script_module`.
- **Contenedores semánticos**: `div`, `section`, `article`, `nav`, `header`, `main`, `footer`.
- **Tipografía y contenido**: `a`, `img`, `p`, `h1`, `h2`, `h3`, `strong`, `span`.
- **Formularios y listas**: `ul`, `ol`, `li`, `form`, `label`, `input`, `button`.
- **Tablas y bloques de código**: `table`, `table_id`, `code_block`.
- **Primitivas de bajo nivel**: `tag`, `void_tag`, `attr`, `text`.

### `oes.ofs`

API programática para crear hojas de estilo y reglas OES/CSS:

- `prop(nome, valor)`: Emisión de propiedades de estilo individuales.
- `rule(seletor, corpo)`: Declaración de bloques selectores con propiedades.
- `media(consulta, corpo)` / `supports(consulta, corpo)` / `layer(nome, corpo)`: Agrupaciones condicionales y capas.
- `keyframes(nome, frames)` / `frame(etapa, corpo)`: Definición de líneas de tiempo de animación.
- `var(nome, valor)` / `use(nome)`: Declaración y uso de tokens visuales.
- `transition(...)` / `animation(...)`: Auxiliares de movimiento.

### `webserver.ofs`

Servidor HTTP de alto rendimiento y utilidades de protocolo:

- Constantes de métodos HTTP (`GET`, `POST`, `PUT`, `DELETE`).
- Definiciones de códigos de estado HTTP (200, 201, 400, 404, 500) y textos de estado (`status_text`).
- Detección y asignación de tipos MIME (`get_mime_type`) para HTML, CSS, JS, JSON, texto, ODL y OES.
- Construcción de respuestas HTTP (`http_response`) con las cabeceras adecuadas.
- Emisión de fragmentos JSON estructurados (`json_string`, `json_number`).
- Registro estructurado de solicitudes (`log_request`).
- Bucles de ejecución: `serve_once`, `serve_forever`, `serve_html_once`, `serve_html_forever`.

### `webui.ofs`

Biblioteca de componentes para interfaces web construida sobre ODL y OES:

- Temas predeterminados: `theme_dark()`, `theme_light()`.
- Componentes de layout: `page`, `nav`, `hero`, `panel`, `grid`, `card`, `stack`.
- Controles: `button`.
- Servidor rápido: `serve`.

---

## 3. Módulos gráficos nativos

### `canvas.ofs`

API para renderizado gráfico 2D directo sobre un búfer de píxeles raster:

- Creación y liberación de superficies raster (`canvas.create`, `canvas.destroy`).
- Limpieza de superficie (`canvas.clear`).
- Dibujo de primitivas: píxeles (`set_pixel`), rectángulos sólidos y vacíos, líneas y texto bitmap.
- Exportación de imágenes al formato PPM binario sin dependencias externas.
- **Formato del buffer** (`cv.buffer`): 1 píxel = `u32` (4 bytes), ya en el orden de canales de la ventana y con alfa `0xFF`. El orden por defecto (X11) es `0xFFRRGGBB`; con `canvas.set_rgba_order(true)` (lo activa `oal_android`) es `0xFFBBGGRR`, el `RGBA_8888` de Android. Las funciones reciben y devuelven colores `0xRRGGBB`. Quien escribe directo en el buffer usa `canvas.pixel_of(rgb)`/`rgb_of(px)`, `canvas.read_px`/`write_px`/`px_ptr`, y `canvas.alloc_pixels(w, h)`. Antes eran 8 bytes (un `stone`) por píxel.

### `gpu.ofs`

Dibujo acelerado por GPU con una sola API (fase G1 del plan de GPU; ver `plans/pendente/atualizaçoes/README-pendencias-gpu.md`). Dos backends con los mismos nombres:

- `gles`: OpenGL ES 3 + EGL, en `ofs/stdlib/gpu_gles.ofs`. Las bibliotecas (`libEGL.so.1`, `libGLESv2.so.2`; en Android `libEGL.so`/`libGLESv3.so`, y `libX11.so.6` para la ventana) se abren con `dlopen` en la primera llamada. No hay dependencia de enlace: sin la biblioteca, nada se rompe.
- `cpu`: el `canvas` (dibujo por CPU), que se usa cuando la GPU no abre.

```ofs
attach {gpu}

core main() {
fog g = gpu.open("Juego", 800, 600);    // ventana (X11 con DISPLAY); sin pantalla: headless
fog tex = gpu.texture_png(g, "heroe.png"); // PNG (png.ofs) -> textura
while (gpu.frame_begin(g)) {              // false cuando se cierra la ventana
    gpu.clear(g, 0x202030);
    gpu.triangle(g, 10.0, 10.0, 200.0, 10.0, 10.0, 200.0, 0xFF0000);
    gpu.sprite(g, tex, 100.0, 100.0, 1.0, 0.0);   // x, y, escala, grados (gira en el centro)
    gpu.frame_end(g);                     // lote enviado, cambio de búfer (vsync)
}
fog st = gpu.stats(g);                  // st.frames, st.avg_us, st.p99_us, st.max_us, st.draws
gpu.close(g);
}
```

**Elección del backend.** Variable de entorno `OFS_GPU`:

| Valor | Efecto |
|---|---|
| (vacío) | intenta GLES; si EGL/GLES no abre, usa `cpu` |
| `gles` | exige GLES: sin él, `gpu.ok(g)` es falso y `gpu.crack()` dice el motivo |
| `cpu` | fuerza el `canvas` |

`OFS_GPU_HUD=1` escribe en stderr, cada segundo, los cuadros, la media, el máximo (en µs) y las llamadas de dibujo.

**API**

- Apertura: `gpu.open(titulo, w, h)` (ventana si hay `DISPLAY`, si no headless), `gpu.open_headless(w, h)` (sin pantalla: EGL surfaceless + FBO, para pruebas), `gpu.open_native(disp, win, w, h)` (ventana nativa existente: es el punto de enlace de la fase G3 en Android, ver abajo).
- Estado: `gpu.ok(g)`, `gpu.backend(g)` (`"gles"`, `"cpu"` o `"nenhum"`), `gpu.is_window(g)`, `gpu.width(g)`, `gpu.height(g)`, `gpu.crack()`, `gpu.exige_gles()`.
- Cuadro: `gpu.frame_begin(g) -> bool`, `gpu.frame_end(g)`, `gpu.clear(g, rgb)`.
- Shader propio: `gpu.shader(g, vs, fs) -> stone` (0 = error, ver `gpu.crack()`), `gpu.use_shader(g, sh)` (0 vuelve al padrón). Contrato del vértice (GLSL ES 3.00, `#version 300 es`): `layout(location = 0) in vec2 a_pos` (NDC), `location = 1 in vec2 a_uv`, `location = 2 in vec4 a_col`; el fragmento usa `uniform sampler2D u_tex`. En `cpu` devuelve 0.
- Dibujo: `gpu.triangle(g, x0, y0, x1, y1, x2, y2, rgb)` y `gpu.sprite(g, tex, x, y, escala, grados)`. Coordenadas en píxeles, origen arriba a la izquierda, valores `crystal` (`10.0`). Sprites y triángulos acumulan vértices y cada textura produce **una** llamada de dibujo (flush al cambiar de textura, en `clear` y en `frame_end`).
- Texturas: `gpu.texture_rgba(g, w, h, px)` (píxeles `0xAARRGGBB`, `u32`, fila 0 arriba), `gpu.texture_png(g, ruta)` (0 = error), `gpu.canvas_texture(g, cv, tex)` (tex = 0 crea; tex > 0 actualiza con `glTexSubImage2D`, mismo tamaño).
- Lectura: `gpu.read_pixels(g) -> Canvas` (fila 0 arriba; en `cpu` devuelve el propio canvas del cuadro).
- Estadísticas: `gpu.stats(g) -> GpuStats` con `frames`, `avg_us`, `p99_us`, `max_us`, `draws` (llamadas de dibujo del último cuadro). El tiempo se mide entre `frame_begin` y `frame_end`.
- Cierre: `gpu.close(g)`.
- Superficie Android (G3, solo `gles`): `gpu.surface_attach(g, anw, w, h) -> bool` crea la superficie EGL sobre el `ANativeWindow` y la hace actual con el contexto existente; `gpu.surface_drop(g)` libera la superficie (mantiene contexto y texturas); `gpu.surface_ok(g) -> bool` indica si la superficie está presa y el último swap salió bien.
- Dibujo de pantalla completa: `gpu.sprite_rect(g, tex, x, y, w, h)` estira la textura entera en el rectángulo (ancho y alto independientes); `gpu.texture_filter(g, tex, linear)` elige el filtro de ampliación (`true` = lineal, `false` = nearest).
- `gpu.canvas_texture` con tamaño distinto rehace la misma textura (`glTexImage2D` con el mismo nombre), sin crear otra.

**Límites de esta fase.** Un contexto GLES por proceso. Wayland es la fase G2 (por ahora la ventana X11 funciona por XWayland, si está). En Android la superficie EGL sobre el `ANativeWindow` es la fase G3. El backend `cpu` no rota con la misma precisión (muestreo por vecino más próximo) y `draws` vale 0.

**Android (G3).** `gpu_gles.open_native(0, anw, w, h)` abre el display por defecto (`eglGetDisplay(EGL_DEFAULT_DISPLAY)`), la configuración GLES 3 y la superficie con `eglCreateWindowSurface(dpy, cfg, anw, 0)`, y `gpu.open_native` (con `disp = 0`) devuelve el handle. Lo que falta en G3: obtener el `ANativeWindow*` desde `android.ofs` y llamar a `gpu.open_native` en `onWindowCreated`, y recrear la superficie en `onPause`/`onResume` (el contexto y las texturas se pierden al desaparecer la superficie; recargar las texturas).

**Pruebas.** `bash ofs/tests/gpu/run.sh` ejecuta `gpu_basico.ofs` (triángulo, lote de 200 sprites en una llamada de dibujo, PNG, textura de canvas, lectura de píxeles) en los dos backends, como build nativo y con `ofs run`, y compara con `gpu_basico.<backend>.expected`. Sin EGL/GLES, la prueba GLES imprime `skip` y sale con código 0. Los ejemplos `ofs/examples/gpu/triangulo.ofs` y `sprites.ofs` abren ventana si hay `DISPLAY`; sin pantalla corren headless e imprimen el resultado.

#### Vulkan (`gpu_vulkan.ofs`, fase G4)

Backend Vulkan 1.0 con la misma superficie que `gpu_gles` (mismos nombres y firmas), en `ofs/stdlib/gpu_vulkan.ofs`. `libvulkan.so.1` (Android: `libvulkan.so`) se abre con `dlopen`, y las funciones llegan por `vkGetInstanceProcAddr` / `vkGetDeviceProcAddr`. Sin la biblioteca, `open_*` devuelve falso y `gpu_vulkan.crack()` dice el motivo. El módulo `gpu` todavía no despacha a él (ver el plan de GPU).

```ofs
attach {gpu_vulkan}

core main() {
    if (!gpu_vulkan.open_headless(128, 96)) { echo(gpu_vulkan.crack()); return; }
    gpu_vulkan.begin();
    gpu_vulkan.clear(0x202030);
    gpu_vulkan.triangle(4.0, 4.0, 60.0, 4.0, 4.0, 50.0, 0xFF0000);
    gpu_vulkan.end();                     // devuelve las llamadas de dibujo del cuadro
    gpu_vulkan.close();
}
```

- Apertura: `open_headless(w, h)` (fuera de pantalla), `open_window(título, w, h)` (X11 con swapchain FIFO), `open_native(disp, win, w, h)` (X11, ventana existente), `open_wayland(disp, surf, w, h)` y `open_android(anw, w, h)` (compilan; sin probar).
- Cuadro y dibujo: `begin() -> bool` (falso = ventana cerrada), `clear(rgb)`, `triangle(...)`, `sprite(tex, x, y, escala, grados)`, `end() -> stone` (llamadas de dibujo), `draws()`, `read_rgba(buf)` (RGBA, fila 0 abajo, como GL).
- Texturas: `texture_pixels(w, h, px)`, `texture_canvas(w, h, px, rgba_order)`, `texture_update(tex, px)`, `tex_width(tex)`, `tex_height(tex)`.
- Programas: `shader(vs, fs) -> stone` (0 = error), `use_shader(p)` (0 = por defecto).
- Estado: `ok()`, `width()`, `height()`, `is_window()`, `device_name()`, `crack()`, `close()`.
- Extras (mismos nombres que `gpu_gles`): `sprite_rect(tex, x, y, w, h)`, `texture_filter(tex, linear)`, `texture_respec(tex, w, h, px, rgba_order)` (mismo handle, otro tamaño), `has_surface()`, `swap_ok()`, `surface_attach(anw, w, h)` (solo con `open_android` y el tamaño del contexto; si no, devuelve `false` y `crack()` dice el motivo) y `surface_drop()` (libera el swapchain y la superficie; el dispositivo y las texturas se quedan).

**Elegir la GPU.** `OFS_VK_DEVICE=<parte del nombre>` (por ejemplo `llvmpipe` para lavapipe en CI, `RADV` para AMD). Sin la variable: discreta > integrada > virtual > CPU.

**Shaders.** El programa por defecto usa SPIR-V embebido en `ofs/stdlib/gpu_vulkan_spv.ofs`, generado por `ofs/tools/spirvc.ofs` a partir de `ofs/stdlib/shaders/sprite.vert` y `sprite.frag` (compilados con `libshaderc_shared.so.1`). Para regenerar:

```sh
OFS_SEMI=off OFS_STDLIB_PATH=$PWD/ofs/stdlib bash src/packaging/linux/ofs run ofs/tools/spirvc.ofs
```

`shader(vs, fs)` acepta el mismo GLSL ES 3.00 que GLES, pero lo compila en tiempo de ejecución con `libshaderc`; sin ella devuelve 0 y `crack()`. En Android, use solo el programa por defecto.

**Pruebas.** `bash ofs/tests/gpu/vulkan.sh`: `vulkan_basico.ofs` rehace las escenas de `gpu_basico` en lavapipe y en la GPU real (nativo y `ofs run` iguales; la única línea que cambia es `backend=`), `vulkan_janela.ofs` presenta cuadros en una ventana X11 (necesita `DISPLAY`) y el script comprueba que el SPIR-V embebido esté al día. Sin Vulkan o sin dispositivo, las pruebas salen con `skip`.

**Rendimiento** (5000 sprites por cuadro, 200 cuadros, build nativo, RADV): Vulkan ~580 µs por cuadro; GLES con el mismo EGL sin pantalla ~650 µs.

**Límites.** Un contexto por proceso. El swapchain no se recrea (no se maneja redimensionar la ventana). `read_rgba` es lento (bucle por byte en OFS). Un lote por encima de 65536 vértices se envía a mitad del cuadro, sin costo para el programa. Wayland y Android no se probaron en hardware.

### `vecmath.ofs`

Vectores y matrices 3D (fase G5). Un vector es un `Array<crystal>` de 3 o 4 valores; una matriz es un `Array<crystal>` de 16 valores en **orden columna-mayor** (como OpenGL: el elemento (fila `r`, columna `c`) está en `m[c * 4 + r]`). Todo es `crystal` (f64); `gpu3d` convierte a f32 al subir a la GPU.

- Vectores: `v3(x, y, z)`, `v4(x, y, z, w)`, `v3_add`, `v3_sub`, `v3_scale`, `v3_dot`, `v3_cross`, `v3_len`, `v3_norm` (el cero sigue siendo cero).
- Matrices: `mat4_identity()`, `mat4_mul(a, b)` (a * b: aplica `b` antes que `a`), `mat4_translate(x, y, z)`, `mat4_scale(x, y, z)`, `mat4_rotate(eje_x, eje_y, eje_z, radianes)` (rotación alrededor del eje, normalizado), `mat4_perspective(fovy, aspecto, cerca, lejos)` (clip de OpenGL, z en -1..1), `mat4_ortho(izq, der, abajo, arriba, cerca, lejos)`, `mat4_look_at(ojo, objetivo, arriba)`, `mat4_transpose(m)`, `mat4_inverse(m)` (Gauss-Jordan; una matriz singular devuelve la identidad), `mat4_det(m)`, `mat4_normal(m)` (inversa-transpuesta, para normales), `mat4_mul_v4(m, v)`, `mat4_point(m, x, y, z)` (punto dividido por w).
- Constante: `vecmath.PI`.

```
attach {vecmath}
forge m = vecmath.mat4_mul(vecmath.mat4_perspective(0.9, 1.33, 0.1, 100.0),
                           vecmath.mat4_translate(0.0, 0.0, -5.0));
```

No cambia `math.ofs`. Usa `sin`, `cos`, `tan`, `sqrt` y `fabs` de libm.

### `gpu3d.ofs`

3D sobre el módulo `gpu` (fase G5): mallas, cámara, luz, texturas y dibujo con profundidad. Backends: **GLES 3** (`gpu3d_gles.ofs`, el predeterminado cuando EGL abre) y **Vulkan** (`gpu3d_vulkan.ofs`, con `OFS_GPU=vulkan`). Con `OFS_GPU=cpu` o sin ninguno de los dos, `gpu3d.begin` devuelve `false` y `gpu3d.crack()` explica el motivo. Vulkan usa una pasada de profundidad D32 sobre el mismo offscreen del 2D, buffers de vértice e índice en memoria del host, pipeline con prueba de profundidad, 128 bytes de constantes de empuje (matriz, normal, color y luz) y la textura base por conjunto de descriptores; la matriz de GL se corrige (y hacia abajo, profundidad 0..1) antes del envío. Ambos backends dan la misma imagen, con diferencias de redondeo de 1 unidad en algunos píxeles.

- **Mallas** (ids enteros; `-1` en error): `mesh_cube()` (24 vértices, 12 triángulos), `mesh_plane(n)` (plano en XY de -1 a 1, `n x n` cuadrados), `mesh_sphere(pilas, rebanadas)` (radio 1), `mesh_vertices(id)`, `mesh_triangles(id)`, `mesh_hash(id)`.
- **Archivo `.o3d`** (little-endian): `mesh_save(id, ruta)` y `mesh_load(ruta)`. Cabecera `O3D1`, `u32` nv, `u32` ni, luego nv × (posición, normal, uv en f32) y ni × `u32`.
- **Cámara y luz**: `camera(g, ex, ey, ez, tx, ty, tz, fovy, cerca, lejos)` (proporción según el tamaño del cuadro), `set_camera(view, proj)` (matrices listas), `light(dx, dy, dz, ambiente, difusa)` (dirección *hacia* la luz; Lambert + ambiente).
- **Texturas** (ids; `0` = blanca): `texture_rgba(g, w, h, bytes)` (R,G,B,A por píxel, fila 0 arriba; `0` en error), `texture_checker(g, w, h, color1, color2, cuadro)`. Muestreo por vecino más cercano.
- **Cuadro**: dentro de `gpu.frame_begin` / `gpu.frame_end`:

```
gpu3d.begin(g);                       // después de gpu.frame_begin(g)
gpu3d.clear(g, 0x202030);             // color y profundidad
gpu3d.camera(g, 0.0, 1.6, 4.0, 0.0, 0.0, 0.0, 0.9, 0.1, 100.0);
gpu3d.draw_mesh(g, cubo, modelo, tex);            // tono blanco
gpu3d.draw_mesh_rgb(g, esfera, modelo, 0, 0xFF0000);  // tono rojo
gpu3d.end(g);                         // antes de gpu.frame_end(g)
```

`gpu3d.end` vuelca la imagen 3D al destino del cuadro (el FBO del headless o la ventana). Por eso `gpu.read_pixels` devuelve la imagen 3D, y el 2D (`gpu.triangle`, `gpu.sprite`) puede dibujarse después de `gpu3d.end` en el mismo cuadro.

Mallas armadas a mano: `gpu3d.mesh_new(nv, ni)` devuelve un id con `nv` vértices e `ni` índices; `gpu3d.mesh_put_vertex(id, i, px, py, pz, nx, ny, nz, u, v)` y `gpu3d.mesh_put_index(id, i, v)` la rellenan (los índices fuera de rango se ignoran). Así arma `gltf.ofs` sus mallas.

**Límites de esta fase:** sin liberar memoria de malla o textura, sin varias cámaras por cuadro. glTF es parcial: ver `gltf.ofs`. La ventana X11 con 3D funciona: el ejemplo `ofs/examples/gpu/gltf_viewer.ofs` abre la ventana y gira el modelo (600 cuadros). Ver `ofs/tests/gpu/gpu3d.sh` y los ejemplos `ofs/examples/gpu/cubo.ofs`, `cena.ofs` y `gltf_viewer.ofs`.

### `gltf.ofs`

Carga mallas y la textura base de glTF 2.0 (`.gltf` y `.glb`) para `gpu3d` (fase G5). Usa `json.ofs`, `png.ofs` y `gpu3d`.

```ofs
attach {gpu}
attach {gpu3d}
attach {gltf}
fog g = gpu.open("modelo", 640, 480);
fog malla = gltf.mesh("modelo.glb");       // id de gpu3d, o -1
fog tex = gltf.texture(g, "modelo.glb");   // id de gpu3d; 0 = sin textura base
if (malla < 0) { echo(gltf.last_error()); }
```

- `gltf.mesh(ruta)`: une en una sola malla todas las primitivas de triángulos de las mallas del archivo. Lee `POSITION` (VEC3 float), `NORMAL` (VEC3 float; ausente = `(0,0,1)`), `TEXCOORD_0` (VEC2 float; ausente = `(0,0)`) y los índices `u8`, `u16` o `u32`.
- `gltf.texture(g, ruta)`: la textura base (`baseColorTexture`) de la primera primitiva, en PNG (archivo externo, `data:` o `bufferView` del `.glb`). Devuelve el id de `gpu3d`, o 0 si el modelo no tiene textura base (el dibujo usa blanco).
- Buffers: incrustados en base64 (`data:`), externos (ruta relativa a la carpeta del `.gltf`) o el chunk BIN del `.glb`.
- `gltf.last_error()`: el motivo del último fallo (archivo ausente, JSON inválido, recurso no soportado).

**Límites:** sin animación, skins, morph targets ni sparse accessors; las transformaciones de nodo se ignoran (la malla sale en las coordenadas del archivo); solo textura base PNG; las URI con `%XX` no se decodifican. El ejemplo es `ofs/examples/gpu/gltf_viewer.ofs`. Pruebas: `ofs/tests/gpu/gltf_malha.ofs` (sin GPU; el `.gltf` incrustado, el externo y el `.glb` dan la misma malla) y `ofs/tests/gpu/gltf_textura.ofs` (EGL headless, con checksum).

### `window.ofs`

Gestión de ventanas nativas del sistema operativo:

- Creación y destrucción de ventanas (`window.create`, `window.destroy`).
- Gestión del bucle de eventos y mensajes (`window.poll`).
- Integración nativa con X11 en Linux y Win32 en Windows.

### `ui.ofs`

Controles de interfaz de usuario en modo inmediato:

- Estructuras de cajas delimitadoras (`UiRect`).
- Estilización temática (`UiStyle`, `ui.dark()`, `ui.light()`).
- Controles básicos: botones, etiquetas y medición tipográfica.

---

### `raster.ofs`
Rasterizador vectorial con antialiasing (acumulación de área firmada). Trayectorias (`move_to`, `line_to`, `quad_to`, `cubic_to`, `close`), formas (`add_round_rect`, `add_circle`, `add_capsule`, `add_arc_stroke`) y atajos (`fill_round_rect`, `fill_circle`, `stroke_line`, `stroke_round_rect`). Compone en el Canvas respetando el alfa y el clip.

### `ttf.ofs`
Fuentes TrueType en OFS puro: `ttf.load(caminho)`, `ttf.draw(cv, fonte, tamanho, x, linha_base, texto, cor)`, `ttf.width`, `ttf.ascent`/`descent`/`line_height`, `ttf.ellipsize`, `ttf.draw_centered`. UTF-8, glifos compuestos (acentos), caché y posicionamiento subpíxel. Texto en varias líneas: `ttf.wrap(fonte, tamanho, texto, largura_max)` divide por palabras y devuelve `Array<obsidian>` (respeta `\n`); `ttf.draw_wrapped(cv, fonte, tamanho, x, y, largura_max, altura_linha, texto, cor, max_chars)` dibuja el texto dividido desde la parte superior `y` y devuelve el número de líneas (`max_chars < 0` dibuja todo; útil para el efecto de máquina de escribir). Contornos **CFF** (OpenType/PostScript, charstrings Type 2 con subrutinas locales/globales y fuentes CID con FDArray/FDSelect, sugerencias ignoradas) además de `glyf`. **Colecciones TTC**: `ttf.load_face(caminho, i)`, `ttf.load_face_named(caminho, "CJK JP")` (busca en el nombre de la cara), `ttf.face_count`. **Fallback por glifo**: `ttf.set_fallback(fonte)` o `ttf.set_fallback_file(caminho, nome_da_face)` (se carga solo cuando falta el primer glifo); `draw`/`width`/`wrap`/`ellipsize` usan el fallback cuando la fuente no tiene el carácter; `ttf.has_glyph(fonte, cp)`. La caché de glifos rasterizados se reinicia al superar `ttf.pool_limit` píxeles (`ttf.clear_cache()`). Ej.: Roboto + `/system/fonts/NotoSansCJK-Regular.ttc` en Android para japonés y flechas.

### `x11win.ofs`
Ventana X11 nativa: `open`, `present(canvas)`, `poll()` → `EV_KEY`/`EV_MOUSE_DOWN`/`EV_MOUSE_UP`/`EV_MOUSE_MOVE`/`EV_WHEEL`/`EV_RESIZE`/`EV_CLOSE`, campos `ev_x`, `ev_y`, `ev_button`, `ev_key` (keysym), `ev_text` (UTF-8, con teclas muertas pt-BR), `ev_mods`; `set_cursor`, `set_icon`, `set_title`, `now_ms`, `sleep_ms`.

Para que el programa elija X11 o Wayland por sí mismo, use `ofswin.ofs` (sección propia, después de `wlwin.ofs`).

**MIT-SHM:** `present` envía el cuadro por memoria compartida con el servidor X (`XShmPutImage`), sin copiar los píxeles por el socket. La extensión se abre con `dlopen("libXext")`. Si no existe, si el `DISPLAY` es remoto (distinto de `:N` o `unix:`) o si el servidor X rechaza el `XShmAttach`, `present` cambia solo a `XPutImage`. `OFS_X11_SHM=0` fuerza `XPutImage` (para depurar o comparar). `x11win.shm_active()` indica qué camino está en uso. La imagen compartida se recrea cuando el canvas cambia de tamaño y se libera en `close()`. Medición: `ofs/tests/gpu/perf.sh`.

### `wlwin.ofs`
Ventana Wayland nativa, con la misma interfaz pública que `x11win`: `open(título, w, h)`, `present(canvas)`, `poll()` → `EV_*`, campos `ev_x`, `ev_y`, `ev_button`, `ev_key`, `ev_text`, `ev_mods`, `width()`, `height()`, `set_title`, `set_cursor`, `set_icon`, `now_ms`, `sleep_ms`, `is_open`, `mouse_x`, `mouse_y`, `close`. Las bibliotecas se cargan con `dlopen` (nada se enlaza en el binario): `libwayland-client.so.0` (obligatoria), `libxkbcommon.so.0` (teclado), `libwayland-egl.so.1` (EGL) y `libwayland-cursor.so.0`. Las tablas de xdg-shell vienen de `ofs/stdlib/wl_xdg_shell.ofs`, generado por `ofs/tools/wlscan.ofs` a partir del XML del protocolo (las tablas `wl_interface`/`wl_message` se montan en memoria en la primera apertura).

- **Presentación:** buffers `wl_shm` (memfd + mmap) con dos ranuras. `present` no espera al compositor: si las dos ranuras están en manos del compositor, el cuadro se descarta (`skipped()` lo cuenta). `presented()` y `frames_done()` dan los contadores (callbacks de cuadro).
- **Escala (HiDPI):** `width()`/`height()` y las coordenadas del ratón son lógicas. `scale()` viene de `wl_output`. Para salir nítido, cree el canvas con `width()*scale()` por `height()*scale()`: en ese caso `present` aplica `set_buffer_scale`.
- **Decoración:** pide la decoración del servidor (`xdg-decoration`, usada por KDE y wlroots); `server_decorations()` indica si el servidor la aceptó. Sin `xdg-decoration` (GNOME), usa **libdecor** (`libdecor-0.so.0`, cargada con `dlopen`) si existe: libdecor crea el rol xdg y dibuja la barra. Sin libdecor, la ventana no tiene barra de título. `decor()` indica el camino en uso: `"server"`, `"libdecor"` o `"none"`. Para forzar: `OFS_WL_DECOR=libdecor` usa libdecor y `OFS_WL_DECOR=xdg` usa el camino xdg.
- **Teclado:** el keymap viene del compositor (xkbcommon); las teclas muertas y el texto siguen las mismas reglas que `x11win`. Wayland no repite teclas en el servidor: la repetición la hace el cliente con `repeat_info`.
- **libc:** `dlfcn`, `stdlib`, `time`, `unistd` y `sys/mman` entran por `attach {xenolith:...}`; `close` va como `_c_close` (el nombre `close` choca con `wlwin.close()`), y `memfd_create` llega por `wl_gnu_mman.h` (un cabecera de apoyo en `ofs/stdlib/` que define `_GNU_SOURCE`, sin variable de entorno). Las `wl_*` siguen por `dlsym`.
- **net** (Linux/macOS): `memcpy` y `memset` entran por `attach {xenolith:string.h}` (antes eran `extern`); `net_windows` hace lo mismo en el destino Windows. `memfd_create` en `wlwin` llega por `wl_gnu_mman.h` (define `_GNU_SOURCE` en el archivo).
- **GPU (EGL):** `wlwin.wl_display_ptr()` devuelve el `wl_display*` y `wlwin.egl_window(w, h)` crea un `wl_egl_window` sobre la superficie (0 si falta `libwayland-egl`). Pensado para el backend de GPU.
- **Cursor:** `set_cursor(forma)` cambia el cursor visible con `libwayland-cursor`: carga el tema (`XCURSOR_THEME`, o el del sistema) con tamaño `XCURSOR_SIZE` (por defecto 24) y envía `wl_pointer.set_cursor` con el serial del último `enter`. Las formas son las de `x11win`: `CURSOR_ARROW` (`left_ptr`), `CURSOR_HAND` (`hand2`, o `pointer`) y `CURSOR_TEXT` (`xterm`, o `text`). Con el puntero fuera de la ventana, la forma se guarda y vale en el próximo `enter`.
- **Rueda y foco:** cada paso discreto de la rueda (`axis_discrete`) genera un `EV_WHEEL`; el touchpad, que no manda pasos, acumula el valor de `axis` y sale un `EV_WHEEL` cada 10 unidades. Los botones son los de X11 (vertical 1 hacia abajo, horizontal 2 a la derecha). Cada `configure` del compositor (al mapear, redimensionar o activar la ventana) genera `EV_EXPOSE`, como el `Expose` de X11, para que el dibujo por evento reciba el primer cuadro.
- **Limitaciones:** `set_icon` no tiene efecto (en Wayland el icono viene del archivo `.desktop`). Sin `xdg-decoration` y sin libdecor, la ventana no tiene barra de título. La barra de libdecor depende del plugin instalado (`libdecor-gtk` o `libdecor-cairo`).

### `ofswin.ofs`
Selector de ventana con la misma interfaz que `x11win` y `wlwin`, para que el programa no necesite saber qué servidor gráfico está en uso. Elección del backend:

1. `OFS_WINDOW=x11`, `OFS_WINDOW=wayland` u `OFS_WINDOW=cocoa` fuerzan la elección;
2. si no, macOS (AppKit instalado): cocoa (`cocoa_macos.ofs`), antes de `DISPLAY`, porque XQuartz puede definir `DISPLAY` en un Mac;
3. si no, `WAYLAND_DISPLAY` definido: Wayland;
4. si no, `DISPLAY` definido: X11.

Si Wayland falla sin elección forzada y `DISPLAY` existe, usa X11. `ofswin.backend()` devuelve `"x11"`, `"wayland"`, `"cocoa"` o `"none"`. Funciones: `open`, `close`, `is_open`, `width`, `height`, `scale` (1 en X11; en macOS el `backingScaleFactor`, 2 en una pantalla Retina), `dpi` (puntos por pulgada: 96 = escala 1; X11 lee `Xft.dpi`, Windows `GetDpiForWindow`; `OFS_DPI` lo fuerza), `set_min_size` (tamaño mínimo de la ventana; puntos en macOS), `clipboard` (texto del portapapeles, leído por la propia ventana: Wayland `wl_data_device`, X11 selección `CLIPBOARD`, Windows `CF_UNICODETEXT`, macOS `NSPasteboard`), `set_clipboard` (pone el texto; en X11 y Wayland la ventana se vuelve dueña y entrega el texto dentro de `poll()`, así que el bucle de eventos debe seguir corriendo), `mouse_x`, `mouse_y`, `set_title`, `set_cursor`, `set_icon`, `exe_dir` (carpeta del ejecutable: `/proc/self/exe` en Linux, `GetModuleFileNameW` en Windows, `_NSGetExecutablePath` en macOS; "" si falla), `shm_active`, `present`, `poll`, `now_ms`, `sleep_ms`. Los campos `ofswin.ev_*` se copian en cada `poll()`: léalos desde `ofswin`, no desde `x11win`/`wlwin`. Un archivo arrastrado a la ventana se vuelve `EV_DROP` (10): la ruta en `ev_text` (UTF-8) y la posición en `ev_x`/`ev_y`, un evento por archivo (X11 por el protocolo XDND, Wayland por `wl_data_device`, Windows por `WM_DROPFILES`, macOS por una subclase de la vista con `performDragOperation:`).

**Quién lo usa:** `oal_x11.ofs` (ventana de móvil de la OAL) abre por `ofswin`, en Wayland o X11 según la elección de arriba. `oll_x11.ofs` (editor/IDE de escritorio, y también el visor de `.oll` de `ofs run`) dibuja con `canvas`, `raster` y `ttf` y presenta por `ofswin`: Wayland nativo o X11, según la elección de arriba. Fuentes: Inter y DejaVu por las rutas del sistema (Droid como último recurso); `OFS_OLL_FONT`, `OFS_OLL_FONT_BOLD` y `OFS_OLL_FONT_MONO` las cambian por un `.ttf`. `OFS_OLL_BACKEND=xlib` vuelve a la ruta antigua (Xlib/Xft; necesita `DISPLAY`, o XWayland). `OFS_OLL_SHOT=<archivo.ppm>` guarda un cuadro y sale (solo en canvas). Límites: el `oll_path` de `run_window` aún no se lee (todo `.oll` abre el mismo IDE); la rueda del ratón se ignora en canvas (en la ruta X11 antigua también hacía de clic); el build aún enlaza `libX11`. Pruebas: `bash ofs/tests/oll/run.sh`. `ofswin.decor()` devuelve `"wm"` en X11 (el gestor de ventanas dibuja la barra).

```
ofswin.open("Mi App", 1280, 800)
while (ofswin.is_open()) {
    forge ev = ofswin.poll()
    while (ev != 0) { ... ev = ofswin.poll() }
    ofswin.present(cv)
    ofswin.sleep_ms(8)
}
```

**Atención:** `ofswin` enlaza `x11win`, así que la compilación necesita `libX11` (`ofs build` añade `-lX11` cuando existe el paquete de desarrollo). En un sistema solo con Wayland y sin los archivos de desarrollo de X11, el enlace falla aunque se ejecute en Wayland. Cargar X11 también con `dlopen` queda para más adelante, porque exige cambiar `x11win.ofs`.

**macOS:** en macOS la compilación no necesita `libX11`: `ofs build` pasa `-Wl,-undefined,dynamic_lookup` (solo en Darwin), porque los símbolos de X11 y Wayland que enlaza `ofswin` no se usan allí. La ventana cocoa no usa `-framework`: AppKit y objc se cargan con `dlopen`/`dlsym` (ver `cocoa_macos.ofs`). **Variante de macOS:** con `OFSCC_TARGET` apple, darwin o macos, `attach {ofswin}` (nombre corto) elige `ofswin_macos.ofs`: la misma API, solo con cocoa, sin `x11win` ni `wlwin` (así la compilación no pide cabeceras de X11). `attach {F:ofswin.ofs}` siempre toma el archivo base. Sin `OFSCC_TARGET`, vale el archivo base. `oal_x11`, `oll_x11` y `oal_macos` usan `attach {ofswin}`.

#### En Windows: `win32win.ofs` y `ofswin_windows.ofs`

En el objetivo Windows (`ofs build --target windows`), `attach {ofswin}` toma la variante `ofswin_windows.ofs`, con el backend Win32 (`win32win.ofs`): la misma API, sin X11, Wayland ni cocoa. `ofswin.backend()` devuelve `"win32"`. user32, gdi32 y kernel32 entran por `LoadLibraryA`/`GetProcAddress` (nada nuevo en el enlace; funciona con el C runtime del sistema y con `--nolibc`, que importa solo `KERNEL32`). `present` copia el `Canvas` (`0xFFRRGGBB` es el DIB de 32 bits de Windows) y lo dibuja con `SetDIBitsToDevice`; el mismo cuadro repinta la ventana cuando se descubre. Teclas en el estándar X11 (`ev_key` es un keysym, letras en minúscula) y texto en UTF-8 (`ev_text`, con acentos, AltGr, teclas muertas y pares sustitutos); botones del ratón 1/2/3, rueda en `EV_WHEEL` y `EV_LEAVE`. Cerrar con la X se vuelve `EV_CLOSE` y la ventana solo se cierra con `close()` (la app puede preguntar "¿guardar?"). El proceso es DPI-aware (`scale()` = 1: un píxel del canvas por píxel de pantalla). Límites: `set_icon` no hace nada; arrastrar el borde muestra el último cuadro hasta soltar.

Las apps OAL también abren en Windows: `ofs build --target windows app.oal` usa `oal_windows.ofs` (por la variante `oal_x11_windows.ofs` del código generado), con la fuente Segoe UI (Arial o Tahoma de reserva; `OAL_FONT` y `OAL_FONT_BOLD` la cambian).


### `cocoa_macos.ofs`
Ventana nativa de macOS (AppKit), con la misma interfaz que `x11win` y `wlwin`. `ofswin` la usa en el backend `cocoa`. No necesita `-framework`: AppKit, libobjc y CoreGraphics se abren con `dlopen`, y los mensajes Objective-C salen por `dlsym` y llamadas `objc_msgSend` tipadas (las structs como `NSRect` nunca se pasan por valor: la ventana se crea con `NSInvocation` y el tamaño sale de `NSValue`; la ABI de struct por valor de Rift vale solo para `extern`/`rift` declarados por nombre, no para la llamada por dirección de `dlsym`). Funciones: `open`, `close`, `is_open`, `width`, `height`, `mouse_x`, `mouse_y`, `set_title`, `set_cursor`, `set_icon`, `present`, `poll`, `now_ms`, `sleep_ms` y `selftest()` (comprueba las llamadas tipadas, sin abrir ventana). `present` copia el `Canvas` (0xFFRRGGBB) al `CALayer` de la ventana como `CGImage`. Eventos: teclado (las teclas de macOS se convierten en keysym de X11 en `ev_key`; `ev_text` trae el texto, sin malloc por tecla, y Ctrl o Cmd no generan texto), ratón (y medido desde la parte superior del área de contenido, porque AppKit mide desde abajo), rueda, cerrar y redimensionar. `set_cursor` cambia el `NSCursor` (flecha, mano o I-beam). Retina: `scale()` devuelve el `backingScaleFactor` (2), el programa dibuja el canvas en `width()*scale()` × `height()*scale()` y la capa lo encaja en puntos (`contentsScale`); `set_min_size` usa `setContentMinSize:`. Límites: `set_icon` no hace nada y la barra de título es la de macOS (`decor()` = `"wm"`). No hay Mac en esta máquina de desarrollo: la validación es el job `test-macos-cocoa` del CI (`.github/workflows/release.yml`).

### `oll_macos.ofs`
Entrada del IDE OLL en macOS: `oll_macos.run_window(oll_path)` llama a `oll_x11.run_window`, que dibuja con `canvas` y presenta por `ofswin` (en macOS, por el backend cocoa). Las fuentes son las de Linux cuando existen; si no, `oll_x11` usa las fuentes del sistema de macOS (Arial y Courier New en `/System/Library/Fonts/Supplemental/`).

### `oal_macos.ofs`
Backend de escritorio de la OAL en macOS: la misma ventana de móvil que `oal_x11.ofs`, con las fuentes de macOS y la ventana cocoa (`OFS_WINDOW=cocoa` la fuerza). Sin audio: el oal de escritorio todavía no tiene salida de sonido en ninguna plataforma de escritorio.

### `icons.ofs`
Iconos vectoriales de 24×24: `icons.draw(cv, icons.BACK, x, y, tamanho, cor)` e `icons.draw_centered`. Constantes `BACK`, `FORWARD`, `RELOAD`, `HOME`, `PLUS`, `CLOSE`, `LOCK`, `INFO`, `STAR`, `MENU`, `SEARCH`, `GLOBE`, `DOWNLOAD`, `HISTORY`, `SETTINGS`, `PROFILE`, `STOP`, `FILE`, `BOOKMARK`, `SHIELD`, `PLUGIN`, `SAVE`, `FOLDER`, `PLAY`, `HAMBURGER`, `GAMEPAD`; `icons.by_name("plugins")` acepta nombres y alias (`import`, `load`, `config`...). Iconos de interfaz añadidos para OAL y Moon: `AUTO`, `SKIP`, `BACKLOG`, `EYE`, `EYE_OFF`, `ROTATE`, `PORTRAIT`, `LANDSCAPE`, `TRASH`, `EDIT`, `IMAGE`, `VOLUME`, `TEXT`, `PALETTE`, `CHECK`, `STORAGE`, `KEYBOARD`, `BACKSPACE`, `SHIFT`, `PAUSE`, `JOYSTICK`, `SPACE`, `CHEVRON`, `RESIZE`, `TABS`. Iconos de **motor/engine** de juegos: `WINDOWS` (ventana de programa de PC), `RENPY` (globo de diálogo: novela visual), `UNITY` (cubo isométrico: motor 3D), `MOON`, `UNKNOWN`. `icons.by_name` también acepta nombres en portugués (`lixeira`, `retrato`, `paisagem`, `teclado`, `joystick`...).

### `svg.ofs`
Lee un SVG simple de icono y lo rasteriza con `raster.ofs`, tintado en el color pedido (como `icons.ofs`), con caché por (icono, tamaño). `svg.load(texto) -> ic` lee un SVG (devuelve `-1` si no es un SVG); `svg.draw(cv, ic, x, y, tamaño, color)` y `svg.draw_centered(cv, ic, bx, by, bw, bh, tamaño, color)` lo dibujan; `svg.alpha(ic, tamaño, dst)` escribe la cobertura en `tamaño*tamaño`; `svg.count()` dice cuántos iconos se leyeron. Admite `path` (`M L H V C S Q T A Z`, absolutos y relativos, con comando implícito), `rect` (con `rx`), `circle`, `ellipse`, `line`, `polyline`, `polygon`, `g`, `transform` (`translate`, `scale`, `matrix`, `rotate`), `style="fill:…;stroke:…"`, `none` y herencia de `svg` y `g`. Los colores se ignoran (vale el color pedido); `opacity`, `fill-opacity` y `stroke-opacity` valen. Los degradados, máscaras, texto e imágenes se ignoran, igual que `defs`, `metadata` y los bloques de Inkscape. `oal_runtime.ofs` usa `svg.ofs` para `icon="archivo.svg"` (ver [OAL_REFERENCE.md](OAL_REFERENCE.md)).

### `android.ofs`
Backend de Android en OFS puro (NativeActivity, aarch64, API 26+): exporta `ANativeActivity_onCreate`, conecta los callbacks con `fault_addr`, entrada mediante `AInputQueue_attachLooper`, frames mediante `AChoreographer`. El programa define `android_event(ev)`. Funciones: `lock`/`unlock_post`/`fill_rect`/`blit` (ANativeWindow RGBA), `request_frame`, `finish`, `set_orientation` (JNI), `internal_data_path`, `external_data_path`, `log`/`log_tag`. Ver [ANDROID.md](ANDROID.md).

### `oal_runtime.ofs`, `oal_android.ofs`, `oal_x11.ofs`, `oal_macos.ofs`
Runtime de la OAL: widgets táctiles (barra, botón, icono, lista, cuadrícula, tarjeta, `fab`, D-pad), estilos con estado presionado y opacidad, desplazamiento, navegación, retrato/paisaje, dibujados en `canvas`/`raster`/`ttf`/`icons` sobre el núcleo de layout de `oll.ofs`. `oal_android.ofs` es el backend de Android; `oal_x11.ofs` (ventana de móvil en escritorio) es experimental; abre por `ofswin` (Wayland o X11; `OFS_WINDOW` fuerza la elección). Ver [OAL_REFERENCE.md](OAL_REFERENCE.md).

### `wav.ofs`
Decodificador WAV (RIFF) en OFS puro, sin dependencia de plataforma: `wav.load(caminho)` (`-1` si falla), `wav.decode(ptr, tamanho)`, `wav.pcm(s)` (puntero a las muestras i16 intercaladas), `wav.frames`, `wav.channels`, `wav.rate`, `wav.free`. Admite PCM de 8/16 bits y Microsoft ADPCM. `wav.from_pcm(ptr, quadros, canais, hz)` registra un PCM i16 que ya está en memoria.

### `audio_android.ofs`
Salida de sonido con AAudio (Android 8+): `audio.open()` (44,1 kHz, estéreo, i16), `audio.play(canal, som, loop)`, `stop`, `stop_all`, `set_volume(canal, 0-100)`, `set_master`, `playing`, `pause`/`resume`/`close` y `audio.pump()` una vez por cuadro. El mezclador corre en el hilo de audio y solo usa memoria cruda; la CLI enlaza con `-laaudio` mediante `ofs build --target android`. Ver [ANDROID.md](ANDROID.md). `audio.position(canal)`: cuadros ya reproducidos del sonido del canal (reloj para sincronizar el video).

### `avi.ofs`
Lector AVI (RIFF/OpenDML) y decodificador **Microsoft Video 1** (CRAM/MSVC, 16 bits) en OFS puro: `avi.open(caminho)`, `codec` (FourCC), `supported`, `width`/`height`/`frames`/`us_per_frame`, `avi.decode(v, quadro, dst)` (0xRRGGBB por píxel; secuencial, cuadros delta), `audio_format`/`audio_channels`/`audio_rate`/`audio_bits`, `read_audio` (PCM de todos los bloques `##wb`) + `audio_bytes`, `close`. Cada cuadro se lee del disco en el momento. La salida es idéntica bit a bit a la de ffmpeg. Otros códecs (Xvid/MPEG-4, Indeo) no se decodifican.

### `hashmap.ofs`
Tabla hash entero→entero: `hashmap.new(cap)`, `set`, `get(m, chave, padrao)`, `has`, `count`, `clear`.

`hashmap.remove(m, clave)` elimina la clave (el slot pasa a lápida; la búsqueda la salta y la inserción la reutiliza). `count` baja al momento. No use `_empty()` ni `_tomb()` (valores reservados) como clave.

### `tls.ofs` y `tls_windows.ofs`
Conexiones TLS/HTTPS con verificación de certificado y SNI: en Linux carga OpenSSL del sistema dinámicamente por `dlopen`/`dlsym` (`libssl.so.3` / `libcrypto.so.3`, sin requerir `-lssl -lcrypto` extras al enlazar); en Windows (`tls_windows.ofs`) usa Win32 SChannel mediante `secur32.dll`. API unificada: `tls.connect(fd, host)`, `tls.send`, `tls.recv_all` (`tls.last_len`), `tls.close`, `tls.last_error`.

### `http.ofs`
Cliente HTTP/1.1 y HTTPS (`attach {net}`, `attach {tls}`): `http.request(method, url, headers, body)` y `http.fetch(url)` devuelven `HttpResponse` (`status`, `headers`, `content_type`, `body`, `body_ptr`, `body_len`, `error`), con soporte a DNS IPv4/IPv6, redirecciones (`resolve_redirect`, 301/302/303/307/308), `Transfer-Encoding: chunked` (`decode_chunked`, `decode_chunked_buf`) y `header_get`. También expone `parse_url` y `response`/`parse_status_code`/`extract_body`. En `net.ofs`/`net_windows.ofs`, `tcp_connect_host` resuelve DNS IPv4/IPv6 y `tcp_send_bytes` envía buffers binarios.

### Android y vídeo

`android_input.ofs` abre el teclado del sistema con `ainput.open(titulo, texto, multiline)`. Llame a `ainput.poll()` en cada cuadro. Devuelve 0 mientras está abierto, 1 al confirmar y 2 al cancelar. El compilador incluye `geophone.ofs` automáticamente para la edición en vivo con `ofs build --target android --refract`.

`mpeg4v.ofs` decodifica MPEG-4 Part 2. Compruebe la cabecera con `mpeg4v.probe`, envíe bloques AVI a `mpeg4v.decode_chunk`, extraiga los cuadros disponibles con `mpeg4v.take` y convierta con `mpeg4v.to_rgb`.

Módulos internos de portabilidad — `net_none.ofs`, `fs_abi_macos.ofs`, `fs_abi_macos_x86_64.ofs`, `fs_sys_windows.ofs`, `xenolith_macho.ofs`, `xenolith_pe.ofs`, `xenolith_pe_win.ofs`.

### `websocket.ofs` / `discord.ofs`

En Linux, compile el [ejemplo del Gateway](../../ofs/examples/discord_events.ofs) con `--libc` e instale OpenSSL. Defina `DISCORD_TOKEN` en el entorno y active Server Members Intent para recibir entradas. Espere READY tras `discord.connect`. Llame regularmente a `discord.next_event(1000)` para atender los latidos. Consuma cada índice JSON (≥ 0) antes de la próxima llamada. El resultado -2 indica espera y -1 requiere consultar `discord.fatal` antes de reintentar con `discord.reconnect`. Para `discord.webhook_png`, pase JSON serializado con `allowed_mentions` explícito y use `attachment://welcome.png`.

El Gateway ocupa la única conexión WebSocket del proceso. Al usar WebSocket directamente, `websocket.receive(ms)` devuelve 1 para texto, 2 para binario, 0 para control o espera y -1 al desconectar. Lea `websocket.data` y `websocket.size` antes de recibir de nuevo.

### `png.ofs`
Decodificador PNG en OFS puro (inflate/zlib propio): `png.load(caminho)`, `png.width`, `png.height`, `png.draw(cv, img, x, y, w, h)`, `png.draw_cover`, `png.draw_region`. Píxeles en `0xAARRGGBB`.

### `zip.ofs`
Leer y crear `.zip` en OFS puro (inflate de `png.ofs`): `zip.open(caminho)`, `count`, `name(i)`, `size(i)`, `comp_size(i)`, `method(i)`, `is_dir(i)`, `find(nome)`, `read(i)` (`zip.data_ptr`/`data_len`, `free_data`), `read_text(nome)`, `extract(i, destino)`, `extract_all(pasta)` (rechaza `..` y rutas absolutas; verifica el CRC), `close`; escritura con compresión DEFLATE (`method = 8`, LZ77 + Huffman fijo con respaldo sin compresión): `set_compress(on)`, `create`, `add_file`, `add_text`, `add_bytes`, `finish`. Sin zip64/cifrado. `png.inflate_raw` expone el deflate crudo.
**Extracción por bloques** (no bloquea la interfaz): `zip.xbegin(i, destino, hash)` abre la entrada; llame a `zip.xstep(bytes)` o `zip.xstep_ms(ms)` (uno por cuadro) hasta que devuelva `1` (escrito, CRC verificado, `zip.x_sha` con el sha256 si `hash`) o `-1` (`zip.last_error`; el archivo parcial se elimina); `zip.xpct()` devuelve 0..100 y `zip.xabort()` cancela. El inflate reanuda desde donde se detuvo (`png.inflate_begin/inflate_step/inflate_take/inflate_abort`) y tiene estado propio, por lo que `png.load` puede ejecutarse entre los pasos.

### `sha256.ofs`
`sha256.file(caminho)` y `sha256.bytes(ptr, n)` (64 hex en minúsculas; bloques de 64 KB), `sha256.crc32_update(crc, ptr, n)`.

### `android_http.ofs`, `android_webview.ofs`
HTTP/HTTPS mediante `HttpURLConnection` vía JNI y WebView a pantalla completa en un `Dialog`, sin Java propio. Ver [ANDROID.md](ANDROID.md). `icons.ofs` incorporó `RPGM` y `TYRANO`; `oal_runtime.ofs` incorporó `colorpicker`, `set_palette_full`, `hsv_to_rgb`.

## 4. Módulos de bajo nivel y sistema

### `xenolith.ofs` (memoria, texto y asignador nativos, X2)

Funciones de memoria, texto y asignación escritas en OFS, dentro del runtime `magma` (`ofs/stdlib/runtime/xen_mem.ofs`, `xen_str.ofs` y `xen_alloc.ofs`), sin copiar código de glibc, musl ni de otra libc. `attach {xenolith}` solo declara las firmas:

- Memoria: `xen_memcpy` (sin solapamiento), `xen_memmove` (admite solapamiento), `xen_memset` (`c` es un byte) y `xen_memcmp` (bytes sin signo: 200 es mayor que 100).
- Texto (terminado en 0): `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr` (devuelve `null` si no lo encuentra) y `xen_strdup`.
- Asignador: `xen_alloc` (siempre a cero), `xen_realloc` y `xen_free`. Un bloque de `xen_alloc` solo se libera con `xen_free` (o `xen_realloc`). `xen_free` y `xen_realloc` también aceptan bloques de la libc, y `xen_strdup` devuelve un bloque de la libc, que puede liberarse con `ofs_free`.

```
attach {xenolith}

core main() {
    forge p: *stone = xen_alloc(64)
    echo(xen_memcmp(p, p, 64))
    xen_free(p)
}
```

Las funciones nativas no entraron en el camino caliente del runtime: `ofs_alloc`, `ofs_str_len` y `ofs_str_concat` siguen usando la libc. En los builds de Linux y Windows el runtime se compila con `-O0` (Android usa `-O2`), y las versiones en OFS salieron más lentas en ese build (véase [PERFORMANCE](PERFORMANCE.md)).

**Capa de sistema (X2, parte 2).** Archivos y tiempo, en `ofs/stdlib/runtime/xen_sys.ofs` (POSIX: Linux y macOS) y `xen_sys_windows.ofs` (API Win32, kernel32). El runtime `magma` carga la versión de la plataforma; la interfaz es la misma:

- `xen_open(path, mode)`: `mode` 0 lee, 1 crea o trunca. Devuelve el descriptor, o `-1`.
- `xen_read(fd, buf, n)` y `xen_write(fd, buf, n)`: bytes leídos o escritos, o `-1`.
- `xen_seek(fd, off, whence)`: `whence` 0 es el inicio, 1 la posición actual y 2 el final; devuelve la nueva posición.
- `xen_close(fd)`, y `xen_size(path)` (tamaño del archivo, o `-1` si no se puede abrir).
- `xen_now_ns()`: reloj monótono en nanosegundos (solo importan las diferencias); `xen_time()`: segundos desde 1970; `xen_sleep_ns(ns)`.

En Linux y macOS la capa llama a los wrappers POSIX con nombre propio (`read`, `open`, `lseek`, `clock_gettime`...), y no a la `syscall()` de libc, que es variádica. Una syscall directa por `quartz` se probó en x86-64 y funciona, pero no se adoptó: `attach` no elige el archivo por arquitectura, y un `quartz` de x86 no compila en aarch64 (Android y Termux). En macOS, `clock_gettime` prueba el reloj 1 (Linux) y, si falla, el 6 (macOS). `fs`, `chrono` y `pulse` todavía no usan la capa: el cambio solo se hace si no empeora el rendimiento.

**Android y Termux (30/11).** En Termux `ofs build` también enlaza sin libc (`OFS_LIBC=auto`), salvo cuando el programa usa resolución por nombre o zona horaria (`getaddrinfo`, `localtime`, `mktime`, `strftime`...): Android no tiene `/etc/resolv.conf` ni zoneinfo, y esos casos siguen con la libc de bionic. Los módulos Android leen las cabeceras del NDK con `xenolith`; lo que quedó a mano, y por qué, está en [ANDROID.md](ANDROID.md).

**Red e hilos (X2, parte 3).** En `xen_sys.ofs` (POSIX) y `xen_sys_windows.ofs` (Winsock y Win32), con la misma interfaz:

- `xen_socket(dominio, tipo, proto)`, `xen_reuse(fd)` (SO_REUSEADDR), `xen_bind(fd, host, puerto)`, `xen_listen(fd, cola)`, `xen_accept(fd)`, `xen_connect(fd, host, puerto)`, `xen_send(fd, buf, n)` y `xen_recv(fd, buf, n)`. `xen_close(fd)` cierra sockets y archivos. IPv4 e IPv6: `host` es `"a.b.c.d"`, `"::1"` o `"localhost"`; en `xen_connect` y `xen_bind` la familia es la del propio `fd`. El error es `-1`.
- `xen_connect_host(host, puerto)` y `xen_listen_host(host, puerto, cola)` crean el socket y prueban las direcciones de `getaddrinfo` en orden (IPv6 e IPv4); devuelven el descriptor, o `-1`.
- `xen_thread_create(fault_addr(vein), arg)` ejecuta una vein `vein(stone) -> stone` en un hilo y devuelve el identificador; `xen_thread_join(h)` espera y libera. Solo en nativo: `ofs run` no crea hilos sobre veins interpretadas.
- `xen_mutex_new()`, `xen_mutex_lock(m)`, `xen_mutex_unlock(m)` y `xen_mutex_free(m)`.

Límites: el `sockaddr_in`/`sockaddr_in6` de macOS (con `sin_len`) y su `SO_REUSEADDR` no se validaron, porque no hay Mac aquí; `xen_send` puede disparar SIGPIPE en una conexión cerrada. Probado: `ofs/tests/regress/xenolith_net` y `xenolith_net6` (IPv6 en `::1` y `localhost`) en los dos modos en Linux, `xenolith_thread` en nativo; en Windows, `xenolith_net6` se compiló y enlazó con mingw, sin ejecutarse en wine (el `ulimit -v` impide que wine arranque).

### `audio_desktop.ofs` (salida de sonido en escritorio)

La misma API que `audio_android.ofs`, en el espacio de nombres `audio`: `open`, `play`, `stop`, `stop_all`, `set_volume`, `set_master`, `playing`, `position`, `pump`, `pause`, `resume` y `close`. Extras: `backend()` (nombre del backend), `frames_mixed()` y `checksum()` (suma de las muestras mezcladas, para pruebas).

El backend sale de `OFS_AUDIO`: `audioqueue` (macOS: AudioToolbox por `dlopen`, AudioQueue con 3 buffers de 1/60 s), `pulse` (libpulse-simple por `dlopen`), `alsa` (libasound por `dlopen`), `waveout` (Windows: `winmm.dll` por `dlopen`, `waveOutOpen` con un anillo de 8 cabeceras `WAVEHDR`), `wav` (escribe en `OFS_AUDIO_FILE`, por defecto `ofs_audio.wav`) o `null`. Sin la variable, el orden es audioqueue (solo en Apple), waveout (solo donde existe `winmm.dll`, es decir, Windows), pulse, alsa y null. Cada `pump()` mezcla 1/60 s de sonido. Con pulse, alsa y waveout la escritura bloquea y marca el ritmo (waveout espera a que vuelva la cabecera); con wav y null no hay reloj, y la salida es igual en cada ejecución. En macOS la escritura espera un buffer libre de la cola, así que también marca el ritmo. WASAPI todavía no tiene backend, y el `oal` de X11 y macOS no llama a `pump()` por sí solo: lo llama la aplicación.

### `bedrock.ofs`

Primitivas de gestión explícita de memoria:

- Asignación y liberación manual de bloques de memoria y celdas (`bedrock_cell_new`, `bedrock_cell_drop`).
- Operaciones de lectura y escritura directa en direcciones de memoria.
- Creación y reciclaje de regiones y arenas de asignación.

### `bedrock_packet.ofs`

Estructuras utilitarias para armar y analizar paquetes de datos binarios en protocolos de red.

### `rift.ofs`

Capa del Rift: declarar y llamar funciones nativas de bibliotecas del sistema con la convención de llamada del sistema (conocida técnicamente como ABI C; no involucra código C).

### `magma.ofs` (Idea 5: `magma.cast`)
Compilar y cargar un mod OFS con el programa en ejecución (en `ofs run` y en nativo): `magma.cast(fuente_o_ruta)` → handle; `magma.cooled(m)`, `magma.crack(m)` (el error del compilador como valor), `magma.vent(m, "nombre")` con el tipo de destino (`forge f: vein(stone) -> stone = magma.vent(m, "f")`; firma comprobada, `null` si no coincide), `magma.veins(m)`, `magma.release(m)` (el código queda cargado), `magma.caprock(techo)`. Quien llama a `magma.cast` declara `claim magma`. Necesita `ofscc` y clang en la máquina; caché de los `.so` por hash del IR en `~/.cache/ofs/magma`. Ver [LANGUAGE_REFERENCE.md](LANGUAGE_REFERENCE.md) y `ofs/examples/magma_cast_demo.ofs`.

### `memory_modes.ofs`

Declaración de interfaces experimentales para controlar patrones de acceso a búferes y asignaciones del sistema.

### `fs.ofs` y `fs_sys*.ofs`

Operaciones con archivos y carpetas: `fs.exists`, `size`, `read`, `write`, `append`; `is_dir`, `is_file`, `join`, `list` (nombres ordenados) y `walk` (rutas completas de archivos, recursivo y sin seguir enlaces a carpetas); `mkdir`, `mkdir_all`, `remove`, `remove_all`, `rename`, `copy` (binaria) y `copy_all`; `cwd`, `is_abs`, `temp_dir(prefix)`, `executable`, `set_executable` y `which`. `attach {fs}` incluye la capa del sistema: POSIX en Linux/Android/macOS, kernel32 y rutas UTF-16 en Windows. `fs_abi*.ofs` elige los offsets de `dirent` según la plataforma. En Linux sin libc, `set_executable` usa `chmod` mediante `fchmodat`.

### `process.ofs` y `process_windows.ofs`

Subprocesos, argumentos y variables de entorno (POSIX `posix_spawnp`/pipes en Linux y `CreateProcessW` en Windows): `process.spawn(cmd, argv)`, `write`, `close_in`, `read_out`, `read_err`, `wait`, `run(cmd, argv, stdin_data = "") -> ProcResult`, `process.args()`; `env.get`, `env.set`, `env.unset`. En Windows el hijo se crea con `CREATE_NO_WINDOW`: un programa de consola no abre ventana (la salida llega por los pipes), también cuando la app es GUI.

En Android (`OFSCC_TARGET=android`) `attach {process}` toma `process_android.ofs`: la misma API, pero `spawn` usa `fork` + `execvp` con un pipe de error, porque `posix_spawn` solo existe desde la API 28. Un comando que no existe devuelve `exit_code` -1, como en Linux.

### `sqlite.ofs`

Binding de SQLite 3 mediante `dlopen`/`dlsym` (`libsqlite3.so.0`): `sqlite.available()`, `open`, `close`, `exec`, `prepare`, `bind_int`, `bind_double`, `bind_text`, `bind_null`, `step` (`sqlite.ROW` / `sqlite.DONE`), `reset`, `finalize`, `col_count`, `col_name`, `col_type`, `col_int`, `col_double`, `col_text`, `last_insert_rowid`, `changes`, `errmsg`.

### `desktop.ofs` y `desktop_windows.ofs`

Utilidades de escritorio: portapapeles (`clipboard_set`, `clipboard_get`), selectores de archivo/carpeta (`pick_file`, `pick_dir`, `save_file(titulo, nombre)`, con el nombre sugerido), notificaciones (`notify`) y apertura de URL (`open_url`) — Wayland/X11/zenity/kdialog/notify-send/xdg-open en Linux y API Win32 (`user32`/`comdlg32`/`shell32`) en Windows.

---

## 5. Módulos de apoyo y compatibilidad

### `test_lib.ofs`

Módulo auxiliar para validar pruebas unitarias y ejemplos del lenguaje.

### `ofshtml.ofs`

Módulo heredado mantenido por compatibilidad hacia atrás con código que usaba generadores HTML anteriores a ODL. Los proyectos nuevos deben usar `odl.ofs`.
