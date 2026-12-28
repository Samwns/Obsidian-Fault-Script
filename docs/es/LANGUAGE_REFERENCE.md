# Obsidian Fault Script — Referencia del lenguaje

Referencia práctica del lenguaje soportado actualmente por el compilador de OFS.

---

## Índice

1. Estructura de programa
2. Tipos
3. Variables y constantes
4. Funciones e intents
5. `monolith`, `impl` y layouts
6. `namespace`
7. Arrays y colecciones
8. Control de flujo
9. Operadores y casts
10. `attach`
11. `extern vein` y `rift vein`
12. Bloques de bajo nivel
13. Biblioteca estándar y paquetes
14. Comandos del compilador

---

## 1. Estructura de programa

Todo programa ejecutable necesita un `core main()`:

```ofs
core main() {
    echo("inicio");
}
```

`core` es palabra reservada: solo marca el punto de entrada. Usarla como nombre (`vein core()`, `core(1)`, también dentro de un `namespace`) es **error de compilación** ("`core` e palavra reservada…"); renombre la función (p. ej. `core_fn`). Cualquier error sintáctico detiene la compilación con código 1.

Un archivo `.ofs` puede contener:

- `attach { ... }`
- `extern vein` y `rift vein`
- `vein` y `core`
- `monolith`
- `impl`
- `namespace`
- `strata`
- `forge` global

---

### Comentarios

```ofs
// Comentario de una línea

/* Comentario
   de varias líneas */

fog x = 42;  // comentario al final de la línea
```

### Terminación de instrucciones

Las instrucciones terminan con un **salto de línea** o un **punto y coma**. Los saltos de línea dentro de `()`, `[]` y `{}` se ignoran (continuación implícita).

```ofs
fog x = 10; fog y = 20;

fog resultado = soma(
    10,
    20
);
```

Un `;` suelto (por ejemplo justo después de `}`) es un separador vacío, así que se pueden escribir varias instrucciones en la misma línea después de un bloque:

```ofs
while (q < n) { o = f(o); if (o > 0) { o = o + 4; }; q++; }
```

**`;` es el estándar.** El compilador sigue aceptando la instrucción sin `;`, pero avisa y agrega el `;` al archivo, en todos los archivos del programa, incluidos los anexados. Llevan `;`: `forge`/`fog`/`const`/`basalt`/`bast`, instrucción de expresión (llamada, asignación, `x++`), `return`, `break`/`shatter`, `continue`/`erode` y `throw`/`quake`. Los bloques (`vein`, `if`, `while`, `monolith`...) y las directivas (`attach`, `claim`, `stratum`) no.

```text
[;] olvidaste el ';' en app.ofs:12:31 (agregado)
[;] 3 ';' agregado(s) en 1 archivo(s). Para solo avisar: OFS_SEMI=warn
```

El aviso va a stderr, así que no se mezcla con la salida del programa. Un archivo que no se puede escribir (por ejemplo la stdlib instalada en el sistema) solo recibe el aviso. `OFS_SEMI=warn` solo avisa y no cambia nada; `OFS_SEMI=off` apaga incluso el aviso.

### Palabras reservadas

| Palabra | Token | Finalidad |
|---|---|---|
| `core` | `KW_CORE` | Función de entrada |
| `vein` | `KW_VEIN` | Definición de función |
| `forge` / `fog` | `KW_FORGE` | Declaración de variable (`fog` es la forma corta) |
| `monolith` | `KW_MONOLITH` | Definición de struct |
| `fracture` | `KW_FRACTURE` | Bloque de punteros seguro |
| `abyss` | `KW_ABYSS` | Bloque de memoria insegura |
| `cycle` | `KW_CYCLE` | Bucle |
| `if` | `KW_IF` | Condicional |
| `else` | `KW_ELSE` | Rama else |
| `return` | `KW_RETURN` | Retorno desde función |
| `echo` | `KW_ECHO` | Impresión (integrada) |
| `in` | `KW_IN` | Bucle por rango |
| `shard` | `KW_SHARD` | Tipo puntero |
| `true` | `KW_TRUE` | Booleano verdadero |
| `false` | `KW_FALSE` | Booleano falso |
| `null` | `KW_NULL` | Valor nulo |
| `break` | `KW_BREAK` | Salir del bucle |
| `continue` | `KW_CONTINUE` | Omitir iteración |
| `stone` | `KW_STONE` | Tipo entero (i64) |
| `crystal` | `KW_CRYSTAL` | Tipo flotante (f64) |
| `obsidian` | `KW_OBSIDIAN` | Tipo cadena (i8*) |
| `bool` | `KW_BOOL` | Tipo booleano (i1) |
| `void` | `KW_VOID` | Tipo void |
| `attach` / `#attach` / `$attach` | `KW_IMPORT` | Adjuntar módulo |
| `while` | `KW_WHILE` | Bucle solo con condición |
| `extern` | `KW_EXTERN` | Función nativa del Rift (biblioteca del sistema) |
| `rift` | `KW_RIFT` | Declaración de función nativa mediante el Rift |
| `as` | `KW_AS` | Cast de tipo |
| `match` | `KW_MATCH` | Coincidencia de patrones |
| `case` | `KW_CASE` | Rama de match |
| `default` | `KW_DEFAULT` | Rama de respaldo de match |
| `basalt` / `bast` / `const` | `KW_CONST` | Constante (`basalt`: lava que se endureció; `bast` es la forma corta; `const` sigue valiendo) |
| `strata` | `KW_STRATA` | Declaración de enum |
| `tremor` / `seismic` | `KW_TREMOR` | Bloque de manejo de errores (`seismic`: la zona sísmica donde se espera el `quake`) |
| `catch` | `KW_CATCH` | Manejador de errores |
| `throw` / `quake` | `KW_THROW` | Lanzar valor de error (`quake`: el terremoto que captura el `tremor`) |
| `tectonic` | `KW_TECTONIC` | Prefijo de directiva de modo |
| `bedrock` | `KW_BEDROCK` | Bloque de bajo nivel tipado; arena cuando asigna memoria (sección 12) |
| `anchor` / `seal` | `TOK_ANCHOR` | Acción que se ejecuta al salir del ámbito (los dos nombres son el mismo token) |
| `quartz` | `TOK_QUARTZ` | Ensamblador en línea, requiere `abyss` |
| `namespace` / `grotto` | `TOK_NAMESPACE` | Agrupa veins y globales (`ns.nombre`); `grotto` es la gruta donde se guardan las veins |
| `impl` / `inlay` | `TOK_IMPL` | Métodos de un `monolith` (`inlay`: incrusta los métodos) |
| `assay` | `TOK_MATCH` | Sinónimo de `match` |
| `intent` | `TOK_INTENT` | Declaración de intent (sección 4) |
| `layout` | `TOK_LAYOUT` | Layout explícito de `monolith` |
| `shatter` | `TOK_SHATTER` | Sinónimo de `break` |
| `erode` | `TOK_ERODE` | Sinónimo de `continue` |
| `mine` | `TOK_MINE` | Bucle `mine (item in iterable)` |

Ninguna sirve como nombre de vein, variable o parámetro: el parser responde `` `seal` e palavra reservada e nao pode ser usada como nome ``. Los sinónimos temáticos (`fog`, `basalt`, `bast`, `grotto`, `inlay`, `quake`, `seismic`) también son reservados. Las que más aparecen por error son `seal` (p. ej. `aead.seal`), `mine` (`forge mine: bool`), `layout`, `intent` y `default`.

Palabras de contexto (no reservadas; valen como nombre fuera de ahí): `mineral`, `grain`, `bearing`, `settle`, `value` y `result` (contratos, sección 4) y `geode` (función que captura, sección 4: solo cuando viene `geode (...)` seguido de `->` o `{`).

---

## 2. Tipos

### Tipos primitivos

| Tipo | También vale | Uso | Representación general |
|---|---|---|---|
| `stone` | `ingot` | entero principal | 64 bits |
| `crystal` | — | punto flotante | 64 bits |
| `f32` | `flux` | punto flotante corto | 32 bits |
| `obsidian` | `rune` | cadena de texto | puntero |
| `bool` | `molten` | booleano | lógico |
| `u8` | `glyph` | carácter (byte) | 8 bits |
| `void` | `dull` | sin retorno | retorno de función |

**Nombres temáticos de los tipos.** Los nombres de la columna "también vale" son el mismo tipo, y ambos pueden usarse en el mismo archivo:

- `ingot` es el lingote, la barra entera que sale de la forja (`fog`);
- `flux` es el fundente, el valor que "fluye" con coma;
- `molten` es fundido o sólido, verdadero o falso;
- `glyph` es la letra grabada en la piedra;
- `rune` es la runa, la inscripción hecha de `glyph`;
- `dull` es lo opaco, sin brillo: la nada.

El `crystal` conserva su nombre. Los nombres nuevos valen en toda posición de tipo: declaración, parámetro, retorno, campo de `monolith`, `as`, `Array<rune>`, tipo de función (`vein(ingot) -> dull`), `extern`/`rift vein` y `mineral`. Como solo valen en posición de tipo, **no son palabras reservadas**: una variable o vein puede llamarse `rune` o `glyph`. Los mensajes de error muestran el nombre antiguo (`stone`, `obsidian`).

```ofs
fog vida: ingot = 100;
fog escala: flux = 0.5 as flux;
fog altura: crystal = 1.75;
fog vivo: molten = true;
fog letra: glyph = 65 as glyph;
fog nombre: rune = "Samuel";
vein limpiar() -> dull { }
```

### Tipos enteros pequeños

| Tipo | Signo | Tamaño |
|---|---|---|
| `u8` | sin signo | 8 bits |
| `u16` | sin signo | 16 bits |
| `u32` | sin signo | 32 bits |
| `u64` | sin signo | 64 bits |
| `i8` | con signo | 8 bits |
| `i32` | con signo | 32 bits |
| `i16` | con signo | 16 bits |
| `i64` | con signo | 64 bits |

Ejemplo:

```ofs
fog r: glyph = 255;
fog g: glyph = 128;
fog pixel: u32 = (r as u32 << 16) | (g as u32 << 8);
```

Los tipos `uN` son realmente **sin signo**, en el intérprete y en nativo:

- `>>` y `>>=` son desplazamiento lógico (entran ceros por la izquierda); en `stone`/`iN` siguen siendo aritméticos (`-16 >> 2` es `-4`).
- En `u64`, las comparaciones (`<`, `<=`, `>`, `>=`), `/`, `%`, `/=` y `%=` son sin signo, y también el texto (`echo` con uno o varios argumentos, `"" + x`): `0xFFFFFFFFFFFFFFFF as u64` aparece como `18446744073709551615`.
- `u8`/`u16`/`u32` se extienden con ceros a 64 bits en las cuentas; `u64` sigue siendo `u64` en `+ - * / %` y en los operadores de bits, para que `(a ^ b) >> k` siga siendo lógico.

### Tipos compuestos

| Tipo | Ejemplo |
|---|---|
| `Array<T>` | `Array<stone>` |
| tipo de función | `vein(stone) -> stone` |
| `monolith` | `monolith Player { ... }` |

Los tipos genéricos anidados pueden cerrar con `>>` junto, y el `=` puede ir pegado al `>`: `forge m: Array<Array<stone>>= []`.

### Inferencia

```ofs
fog n = 42;
fog nome = "Ana";
fog ativo = true;
fog nums = [1, 2, 3];
```

Una lista literal cuyos elementos son todos del mismo tipo básico (`stone`, `obsidian`, `crystal` o `bool`) pasa a ser `Array<T>`: `nums` arriba es `Array<stone>`, y `ofs_array_get(nombres, i)` de `forge nombres = ["a", "b"]` es `obsidian`. Una lista vacía o con tipos mezclados necesita el tipo declarado (`forge l: Array<crystal> = [1, 2.5]`).

### Conversiones implícitas y operaciones (regla única)

El verificador de tipos (`typeck`) calcula el tipo final de cada expresión y escribe las conversiones implícitas en el propio árbol del programa. El código nativo (`ofs build`) y el intérprete (`ofs run`) solo ejecutan esas conversiones, así que el mismo programa da el mismo resultado en los dos modos.

**Tipo de cada expresión**

| Expresión | Tipo |
|---|---|
| `a[i]` con `a: Array<T>` | `T` (sin `T` declarado: `stone`) |
| `p.campo` | el tipo declarado del campo |
| `f(...)`, `x.metodo(...)` | el retorno declarado de la `vein` |
| `ofs_array_get(a, i)` / `ofs_array_pop(a)` | el elemento de `Array<T>` |
| `cycle (x in a)` con `a: Array<T>` escalar | `x: T` |
| `a op b` entero con entero | `stone` |
| nombre de una `vein`/`extern` usado como valor (`forge f = dobro`) | `vein(T1, T2) -> R`, su firma (sección 4) |
| `f(...)` con `f: vein(...) -> R` | `R` |

**Conversiones implícitas (aceptadas)**

| Dónde | De → a | Cómo |
|---|---|---|
| aritmética y comparación mixtas | entero → `crystal` | `c + 1` vale `c + 1.0`; `2 * c` es `crystal` |
| aritmética de enteros | `u8`…`i64` → `stone` | la cuenta se hace en 64 bits (`iN` extiende con signo, `uN` con cero) y el resultado es `stone` |
| `forge x: T = v`, `x = v`, argumento, `return`, elemento de `Array<T>` | entero → `crystal` | `forge c: crystal = 1` vale `1.0` |
| ídem | `crystal` → entero | trunca hacia cero, igual que `as` |
| ídem | `bool` → entero | `true` → 1, `false` → 0 |
| ídem | entero → entero de otro ancho | trunca o extiende al guardar (`forge u: u8 = 300` vale 44) |
| comparación con número | `bool`/variante → `stone` | `ok == 1`; `Azul == 2` compara la etiqueta |
| `stone == null` | `null` → 0 | dirección guardada en `stone` |
| `"texto" + v` | `stone`, `crystal`, `bool`, variante → `obsidian` | `"c=" + 1.5` da `c=1.5`; `"ok=" + true` da `ok=true`; una variante da su nombre |
| `x op= v` | igual a `x = x op v` | `c += 1` con `c: crystal` suma `1.0` |
| idem | entero → `obsidian` | `forge s: obsidian = 5` guarda `"5"`; pasar `7` a un parámetro `obsidian` recibe `"7"` |

**Combinaciones sin sentido: error de compilación**

Salen como `[ERRO DE TIPO archivo:línea:columna]` con una pista, en los dos modos, antes de ejecutar nada:

| Ejemplo | Por qué |
|---|---|
| `p + 1`, `p * 2` con `p: *u8` | aritmética de punteros: use `fault_step(p, n)` o `(p as stone) + n` |
| `s + b` con `b: bool` | `bool` no es número: `(b as stone)` |
| `nombre * c`, `nombre - 1` con `nombre: obsidian` | `obsidian` solo acepta `+` (concatenación) |
| `c % 2` con `c: crystal` | `%` solo vale para enteros |
| `c & 1`, `b \| b` | los bits solo existen en enteros (para `bool` use `&&`/`\|\|`) |
| `"a" < "b"`, `p < q` (punteros) | `<`, `<=`, `>`, `>=` solo valen para números |
| `s == 0` con `s: obsidian` | comparación entre tipos distintos: convierta con `as` |
| `-texto`, `~c` | signo solo en números, `~` solo en enteros |
| `s += 0.5` con `s: stone` | escriba `s = (s + 0.5) as stone` |
| `forge f: vein(stone) -> stone = nome` con `nome(x: stone) -> obsidian` | la firma tiene que ser igual (parámetros y retorno) |
| `f(1, 2)` o `f("dez")` con `f: vein(stone) -> stone` | aridad y tipo de argumento se verifican en la llamada de valor de vein |
| `f + 1`, `f < g` con `f: vein(...)` | un valor de vein solo acepta `==`/`!=` (misma firma o `null`) y la llamada |

**Avisos (no bloquean el programa)**

`[AVISO DE TIPO]` aparece cuando un valor se guarda en un tipo sin conversión definida, por ejemplo `forge x: stone = "abc"` o `forge c: crystal = true`. En esos casos el nativo reinterpreta los bits (o la dirección) y el intérprete guarda el valor tal cual. Sigue siendo aviso porque el código de bajo nivel a veces quiere justamente esa reinterpretación: use `as T` para dejar clara la intención.

Cuando el `typeck` no conoce el tipo de un lado (una llamada sin firma conocida, por ejemplo), no convierte ni marca error.

**Variantes en `echo`**: `echo(v)` de una variante (tipo `strata` o literal `Verde`) imprime el **nombre** en los dos modos (`Verde`). Con payload, imprime `Nombre(valor)` (`Pronto(7)`). La etiqueta numérica sale con `v as stone`.

---

### Punteros tipados (F3)

Cada puntero tiene el tipo de lo que apunta: `*u8`, `*stone`, `*Monolith`, `*Array<stone>`. Dos tipos de puntero distintos no se mezclan sin `as`:

```
fracture {
    forge n: stone = 16
    forge a: *u8 = n as *u8
    forge b: *stone = a            // [AVISO DE PONTEIRO]: ponteiro *u8 guardado como *stone
    forge c: *stone = a as *stone  // correcto: conversión explícita
}
```

| Caso | Resultado |
|---|---|
| mismo tipo, o `null` | sin aviso |
| `*u8` guardado como `*stone` (declaración, `=`, argumento, `return`, `push`, elemento de `Array`, `op=`) | `[AVISO DE PONTEIRO archivo:línea:columna]`; el programa compila y corre igual |
| lo mismo, con `OFS_STRICT_FAULT=1` | `[ERRO DE PONTEIRO archivo:línea:columna]`; la compilación para con código 1 |
| entero (`stone`, `i32`...) guardado como `*T` sin `as` (declaración, `=`, argumento, `return`) | `[AVISO DE PONTEIRO archivo:línea:columna]` con `inteiro stone guardado como *u8 (sem conversão)`; con `OFS_STRICT_FAULT=1`, `[ERRO DE PONTEIRO ...]`. Para usar el número como dirección, `(n as *T)` dentro de `fracture` |
| `as` explícito (`a as *stone`) | permitido; fuera de bloque sigue exigiendo `fracture`/`bedrock`/`abyss` (sección 12) |
| `*T` (cualquier puntero tipado) guardado, asignado o devuelto como `obsidian` (texto), sin `as` | `[AVISO DE PONTEIRO archivo:línea:columna]` con `ponteiro *stone usado como obsidian (texto) sem conversão`; con `OFS_STRICT_FAULT=1`, `[ERRO DE PONTEIRO ...]`. Igual en `ofs run` y `ofs build`, porque la comprobación la hace el verificador de tipos. Para tratar la dirección como texto real, use `as obsidian` dentro de `fracture` |
| entero guardado como puntero | fuera de esta regla: use `as` (sección 12) |

- La regla vale dentro y fuera de `fracture`, `bedrock` y `abyss`: el bloque permite el `as`, no la mezcla implícita de tipos.
- Cuando el `typeck` no conoce el tipo de un lado (una llamada sin firma conocida), no comprueba.
- Dos declaraciones `extern` del mismo símbolo C con tipos distintos (también punteros) son un error de compilación: vea "Declaraciones en conflicto" en la sección 11.

**Migración (igual que la de F4).** Hasta el **2027-03-16** es solo un aviso en stderr, y el programa compila igual. A partir de esa fecha, el modo estricto pasa a ser el predeterminado. Con `OFS_STRICT_FAULT=1` (el modo de las pruebas del repositorio) ya es error. La stdlib, el runtime, el compilador, las herramientas y los ejemplos no tienen aviso de puntero. Pruebas: `ofs/tests/regress/ptr_*.ofs`.

### Aritmética: división por cero, desbordamiento y literales

- La **división entera por cero** (`/`, `%`, `/=` y `%=`) es un error fatal en ejecución: `erro: divisao por zero (archivo.ofs:linea)` en stderr (`error: division by zero` con `OFS_LANG=en`; por defecto `en`) y código de salida 1, igual en `ofs run` y `ofs build`. El mensaje sigue `OFS_LANG` (`pt`, `es` o `en`; por defecto `en`). Un divisor constante distinto de cero no se verifica (sin costo en los bucles).
- En destinos **freestanding** (`*-none-*`, como el kernel de Migmatite) la verificación pasa a ser `llvm.trap`, sin mensaje.
- El **desbordamiento** de entero **da la vuelta** (complemento a dos, 64 bits): `9223372036854775807 + 1` vale `-9223372036854775808`. No hay error de desbordamiento.
- **Desplazamientos** (`<<`, `>>`, `<<=`, `>>=`): la cuenta se enmascara con el ancho del tipo del operando izquierdo (`& 63` en `stone` y `u64`, `& 31` en `i32` y `u32`, `& 15` en `i16` y `u16`, `& 7` en `i8` y `u8`). Por eso `1 << 64` vale `1` y `1 << 65` vale `2`, sin error. Lo mismo en `ofs run`, `ofs build` y `ofs build --debug`.
- **INT_MIN dividido entre -1**: `/`, `%`, `/=` y `%=` dan `INT_MIN` y `0`, sin error y sin trampa de punto flotante. `(-9223372036854775807 - 1) / -1` vale `-9223372036854775808`, y el resto vale `0`. La división entre cero sigue siendo error.
- **De punto flotante a entero** (`as stone`, `as i32`, `as u8`...) **satura**: `NaN` pasa a `0`; un valor por encima del máximo pasa al máximo; por debajo del mínimo, al mínimo (en un tipo sin signo, un negativo pasa a `0`). La parte fraccionaria se descarta (hacia cero). Antes, el valor fuera de rango era lo que devolvía x86 (por ejemplo `INT_MIN`).
- El **punto flotante** (`crystal`) sigue IEEE 754: `1.0 / 0.0` vale `inf`, y `0.0 / 0.0` imprime `"nan"` (sin signo negativo), igual en los dos modos.
- Los **literales con exponente** valen en los dos modos: `1e3`, `1.0e3`, `2.5E-3`, `1e20`.
- **Escapes en texto**: `\n`, `\t`, `\r`, `\"`, `\\`, `\0`, `\xHH` (un byte) y `\uXXXX` (codepoint Unicode en UTF-8, `\u00e9` = `é`). `\x00` y `\u0000` son error de compilación, porque el texto `obsidian` termina en NUL.

---

## 3. Variables y constantes

### `forge`

```ofs
fog nome = "Rex";
fog idade: ingot = 20;
fog saldo: crystal = 42.5;
fog canal: glyph = 255;
```

### `const`

```ofs
bast limite: ingot = 10;
```

El inicializador de un global (`const` o `forge`, dentro o fuera de un `namespace`) puede ser una expresión; se calcula cuando el programa empieza, antes de `core main`:

```ofs
namespace ipc {
    bast BOX_BYTES: ingot = 32 + 8 * 256;    // 2080
}
fog NOMBRE: rune = "o" + "fs";
```

### Asignaciones comunes

```ofs
x = 10;
x += 2;
x -= 1;
x *= 3;
x /= 2;
x++;
x--;
```

---

## 4. Funciones e intents

### Funciones normales

```ofs
vein soma(a: ingot, b: ingot) -> ingot {
    return a + b;
}
```

**Valor por defecto de parámetro:** `vein escala(x: stone, k: stone = 2) -> stone`. El valor por defecto es un literal (número, texto, `bool`, `null` o `-número`) y los parámetros con valor por defecto van al final (`[ERRO SEMANTICO]` si no). La llamada que omite los últimos argumentos recibe el valor por defecto (`escala(5)` = `escala(5, 2)`), igual en nativo y en el intérprete; vale también para métodos de `impl`. Un tipo de función `vein(...)` no guarda valores por defecto: la llamada por valor de vein pasa todos los argumentos. En la Fault Refract, añadir un parámetro con valor por defecto a una vein en uso es un cambio aceptado (las llamadas antiguas reciben el valor por defecto).

### Entrada del programa

```ofs
core main() {
    echo("ok");
}
```


`echo(a, b, ...)` con varios argumentos imprime todos en secuencia, sin separador, y termina con un salto de línea. Cada argumento sale como saldría en un `echo` solo (`null` aparece como `null`, `bool` como `true`/`false`), y todos se evalúan antes de que salga cualquier texto. Igual en los dos modos (`ofs build` y `ofs run`).

### Intent

```ofs
vein square(x: ingot) -> ingot intent pure {
    return x * x;
}
```

Intents aceptados:

- `pure`
- `impure`
- `fractal`

### Composición de funciones

Las funciones pueden invocar a otras funciones y admiten recursión directa:

```ofs
vein quadrado(n: ingot) -> ingot {
    return n * n;
}

vein soma_quadrados(a: ingot, b: ingot) -> ingot {
    return quadrado(a) + quadrado(b);
}

core main() {
    echo(soma_quadrados(3, 4));
}
```

### Tipos de función y valores de vein

Una `vein` declarada también es un **valor**: su nombre (sin llamarla) tiene el tipo de función `vein(T1, T2) -> R`, escrito con la misma palabra que declara funciones. Sin `-> R`, el retorno es `void`. El tipo vale en variable, parámetro, retorno, campo de `monolith` y `Array<...>`, y no necesita bloque de bajo nivel: es seguro y tipado.

```ofs
monolith Operacao {
    nome: rune
    calc: vein(ingot, ingot) -> ingot
}

vein dobro(x: ingot) -> ingot { return x * 2; }
vein triplo(x: ingot) -> ingot { return x * 3; }
vein soma(a: ingot, b: ingot) -> ingot { return a + b; }

// vein como argumento y como retorno
vein aplicar(f: vein(ingot) -> ingot, x: ingot) -> ingot { return f(x); }
vein escolher(grande: molten) -> vein(ingot) -> ingot {
    if (grande) { return triplo; }
    return dobro;
}

core main() {
    fog f: vein(ingot) -> ingot = dobro;   // o: forge f = dobro
    echo(f(21));                  // 42
    echo(aplicar(triplo, 4));     // 12
    echo(escolher(true)(10));     // 30

    fog op: Operacao;
    op.calc = soma;
    echo(op.calc(3, 4));          // 7

    fog ops: Array<vein(ingot, ingot) -> ingot> = [soma];
    echo(ops[0](6, 7));           // 13

    echo(f == dobro);             // true
    echo(f);                      // dobro
}
```

- **Valor:** el nombre de una `vein` del módulo, de `ns.vein`, de un método (`Rect__area`) o de una `extern`/`rift vein` (con `bind`, el símbolo nativo) es un valor del tipo de su firma. Una `extern` variádica (`printf`) no se vuelve valor (error claro).
- **Llamada:** `f(x)` con `f` variable, parámetro, global, campo (`s.cb(x)`), elemento (`a[i](x)`) o resultado (`escolher(true)(10)`) es una llamada indirecta tipada. El `typeck` verifica la aridad y los argumentos con las conversiones de la sección 2 (`f(5)` con parámetro `crystal` vale `f(5.0)`); un argumento sin conversión definida (`obsidian` donde el tipo pide `stone`) es `[ERRO DE TIPO]`, no aviso. El resultado tiene el tipo `R`.
- **Firma exacta:** guardar una vein en un lugar de tipo de función (`forge`, `=`, argumento, `return`, campo, `push`) exige la misma firma, parámetro por parámetro y en el retorno; el error dice qué difiere (`retorno: obsidian onde o tipo pede stone`). `null` cabe en cualquier tipo de función y es el valor inicial de variable y campo sin inicializador.
- **Igualdad:** `==` y `!=` entre valores de la misma firma o con `null`. Dos valores de la misma vein son iguales en los dos modos.
- **`echo` y texto:** `echo(f)` y `"x" + f` dan el nombre de la vein (`dobro`; `ns.f` para `ns__f`), `null` si es nulo y `<vein>` para una dirección que vino de C y no tiene nombre en el programa. Igual en los dos modos.
- **Llamar `null`:** error de ejecución `ofs: chamada de vein nula (o valor de vein e null)` en stderr y código de salida 1, en los dos modos.
- **Nativo:** el valor es el puntero de la función (`ptr @dobro`) y la llamada es `call R (T1, T2) %f(...)` con la firma LLVM exacta del tipo, incluido `crystal`.
- **Intérprete (`ofs run`):** el valor de una vein interpretada es la propia vein (llamada directa, sin pasar por C). Cuando el valor va a C (argumento de `extern`/`rift vein`) se convierte en el trampolín de callback de la sección 11; cuando viene de C (retorno de `extern`, parámetro de callback, memoria cruda) la firma del tipo elige el trampolín del Rift. Un trampolín que vuelve de C se reconoce como la vein de origen.
- **Dirección cruda:** `f as stone`, `f as *u8`, `direccion as vein(...)` y `fault_addr(f)` convierten entre valor de vein y dirección; solo dentro de `abyss` (sección 12). `fault_call(f, args...)` con `f` de tipo de función verifica la firma y vale `f(args...)`.
- En el árbol el tipo es un `NK_TYPE_FN` cuyo `val` es el texto canónico sin espacios (`vein(stone,crystal)->stone`), el mismo `type_str` de toda expresión de ese tipo; la llamada indirecta es un `NK_CALL` `__vein_call` con la vein en `c0`.
- Pruebas: `ofs/tests/regress/vein_type_*.ofs`.

### `geode`: vein que captura (closure)

`geode (parámetros) -> R { cuerpo }` es una **expresión**: una vein sin nombre que lee las variables del ámbito de fuera. El valor tiene el tipo de función `vein(T...) -> R` de arriba y se usa como cualquier valor de vein: guardarlo en variable, campo o `Array`, pasarlo, devolverlo y llamarlo. Sin `-> R`, el retorno es `void`. El nombre viene de la geoda, la piedra hueca que guarda lo que capturó.

```ofs
vein somador(base: ingot) -> vein(ingot) -> ingot {
    return geode (x: ingot) -> ingot { return x + base; };
}

core main() {
    fog k = 10;
    fog mais_k = geode (x: ingot) -> ingot { return x + k; };
    k = 100;
    echo(mais_k(5));             // 15: k se copió cuando nació el geode
    fog s7 = somador(7);
    echo(s7(1));                // 8
    echo(mais_k);                // <geode>
}
```

- **Captura por valor.** Toda variable local (o parámetro) de fuera que el cuerpo lee se vuelve una captura, copiada en el momento en que se crea el geode; cambiar la variable después no cambia el geode. Los globales no se capturan (el geode lee el global actual, como una vein). Un geode dentro de otro captura en cadena.
- **Qué significa la copia:** lo mismo que pasar la variable como argumento de una vein. Números, `bool` y etiquetas de `strata` se copian; `obsidian` es un valor inmutable (la copia es el texto); `Array` y `monolith` son el mismo objeto (el geode ve los `push` y campos cambiados después, y lo que él cambia en elementos/campos se ve fuera). Para un `monolith` independiente, cópielo antes (`forge c: P = m`) y capture `c`.
- **Asignar a una captura** dentro del geode (`n = n + 1`, `n++`, `&n`) es `[ERRO DE GEODE]`: la captura es una copia y la asignación no cambiaría la variable de fuera. Use una local (`forge v = n`) o devuelva el valor. `shatter`/`erode` en el cuerpo sin un bucle del propio geode también es error (el cuerpo es otra vein).
- **Igualdad y texto:** cada creación de un geode con captura es un valor distinto (`==` solo es `true` consigo mismo); un geode sin captura es siempre el mismo valor. `echo(g)` y `"x" + g` dan `<geode>` en los dos modos.
- **Rift (C):** un geode **sin captura** es una vein común y va al C como callback (`qsort(v, n, 8, geode (a: *stone, b: *stone) -> i32 { ... })`). Un geode **con captura** no puede ir al C (el C solo llama la dirección de una función): pasar un geode literal con captura a una `extern` es `[ERRO DE GEODE]` en compilación; si llega al C por una variable, o se vuelve dirección (`as stone`, `fault_addr`), el programa se detiene con `ofs: geode com captura nao pode ir para o C (Rift) nem virar endereco; ...` en stderr y código 1, en los dos modos.
- **Cómo funciona:** el `typeck` encuentra las capturas y saca el cuerpo a una vein `__geode_<vein>_<k>(capturas..., parámetros...)` al final del programa. En el nativo, sin captura el valor es `ptr @__geode_...`; con captura es un entorno en el heap `[adaptador, marca, captura 0, ...]` (8 bytes cada una) y el valor es esa dirección con el bit 0 encendido; la llamada indirecta prueba el bit (solo en los módulos que tienen geode con captura, así que el IR de los demás programas no cambia) y llama `adaptador(entorno, args)`. En el intérprete el valor es la vein del cuerpo con un entorno (array interpretado con las capturas). El entorno vive hasta el fin del programa.
- **Cristalización y Fault Refract:** en un programa con geode, la vein que maneja valores de vein (o llama a quien los maneja) queda interpretada; el cuerpo de un geode es una vein común y puede cristalizar. En `ofs refract`, editar el cuerpo de un geode (mismas capturas y parámetros) se cambia en vivo, incluso en los geodes ya creados; si las capturas cambian, los geodes ya creados siguen con el cuerpo antiguo y los creados después usan el nuevo.
- Pruebas: `ofs/tests/regress/geode_*.ofs`, caso `geode` en `ofs/tests/refract/run.sh`.


### `plume`: hilos (Onda 4)

`plume(geode () -> void { ... })` crea un hilo y devuelve un manejador de tipo `plume`. `t.join()` espera al hilo; si lanzó un `throw`, el error reaparece en el `join` y un `tremor` alrededor lo atrapa.

```
forge r: Array<stone> = [0, 0]
forge t0 = plume(geode () -> void { ofs_array_set(r, 0, 1) })
forge t1 = plume(geode () -> void { ofs_array_set(r, 1, 2) })
t0.join()
t1.join()
```

- El geode no recibe parámetros ni devuelve valor. La captura es por valor, como en cualquier geode. Para compartir estado, use un `Array`, un `Map` o los tipos `conduit`/`clasp` de la biblioteca estándar.
- **Nativo:** cada `plume` es un hilo pthread. El estado del runtime es por hilo (`thread_local`): la arena de `bedrock`, la caché de `char_at`, el error pendiente y el estado de ventana (`frame`/`impulse`). Por eso una plume empieza con el estado de ventana en cero y no ve el del hilo principal. El caché de `char_at` es por hilo, pero cada `free` (y cada realloc o cierre de arena) en un hilo invalida el caché de los demás: un contador atómico se verifica en cada acierto, y solo existe después de crear el primer hilo, así que un programa sin hilos no paga nada.
- **`ofs run` (intérprete):** la plume va a una cola y se ejecuta entera en `join()`. Una espera de `conduit` con la cola vacía, o un `clasp` ocupado, ejecuta antes las plumes pendientes. Si nada cambia, el programa termina con `erro: deadlock: ...` y código 1; el mismo mensaje en los dos modos.
- **Límite de `ofs run`:** como la plume se ejecuta sin intercalarse con el hilo que la llamó, una plume que llena un `conduit` lleno mientras `main` espera no puede terminar. El intérprete informa un deadlock. Use capacidad suficiente.
- **Deadlock con plumes vivas:** el nativo cuenta los hilos bloqueados (`main` y las plumes en espera de un `conduit` o en `join()`). Si todos están bloqueados, el programa termina con `erro: deadlock: ...` y código 1, igual que en `ofs run`.
- **Plume sin `join()`:** en `ofs run` se ejecuta al final del programa, después de `main`. En nativo el proceso puede terminar antes que el hilo, así que haga siempre `join()`.
- Con `ofs refract`, `plume` da un error claro: Fault Refract todavía no ejecuta hilos.
- Destino freestanding (`*-none-*`, kernel): sin TLS ni `plume`.
- Windows: pthread viene de winpthreads (mingw), enlazado estáticamente (el `.exe` no necesita `libwinpthread-1.dll`). La validación se hace con wine (`ofs/tests/windows_wine/run.sh`) y en CI.

### Contrato de la runtime en el destino `-none`

En un destino `*-none-*` (kernel, sin libc ni sistema), el programa no enlaza por sí solo: el kernel debe proveer los símbolos de abajo. La lista es lo que el compilador deja indefinido en un programa que usa arrays (literal, lectura, escritura y `push`), cadenas (concatenación, igualdad y longitud), asignación y un `throw` sin captura. Es la misma con el `ofscc` instalado y con el nuevo, y `ofs/tests/none_contract/run.sh` la confronta con el `nm -u` de un programa sintético: si el contrato crece sin que esta sección se actualice, la prueba falla.

Lo que el kernel tiene que implementar:

<!-- contrato-none:inicio -->
- `echo_err`: escribe una cadena en el descriptor 2 (lo usa un `throw` sin captura).
- `exit`: termina el proceso con el código dado (un `throw` sin captura sale con 1).
- `ofs_alloc`: asigna `n` bytes en cero (cadenas y arrays). Dentro de `bedrock`, sale de la arena.
- `ofs_array_nil`: acceso a array nulo. No retorna.
- `ofs_array_oob`: índice fuera del límite (índice y longitud). No retorna.
- `ofs_array_push`: agrega un elemento al array, creciendo el bloque cuando hace falta.
- `ofs_free`: libera un bloque de `ofs_alloc`.
  La memoria de `ofs_alloc` tiene una cabecera de 16 bytes antes del puntero (pool del heap): libérela solo con `ofs_free`/`ofs_realloc`, nunca con el `free`/`realloc` de C. Para entregar memoria a una biblioteca C que la liberará con `free`, asigne con su `malloc`/`calloc` (por `extern`).
- `ofs_str_concat`: concatena dos cadenas y devuelve una nueva.
- `ofs_str_eq`: compara dos cadenas (1 si son iguales, 0 si no).
- `ofs_str_len`: longitud de una cadena en bytes.
- `ofs_str_release`: libera una cadena solo cuando el compilador probó que es exclusiva (`own` != 0).
<!-- contrato-none:fim -->

La prueba cubre solo ese programa sintético. Otras construcciones pueden traer más símbolos (por ejemplo `echo`, división por cero o funciones de `ofs/stdlib`): antes de usar una de ellas en un destino `-none`, ejecute `nm -u` sobre el objeto y agregue el símbolo a esta lista.

### Contratos y tipos con regla (`mineral`, `grain`, `bearing`, `settle`)

Un **`mineral`** es un tipo con regla: un tipo base más una o más **`grain`** (en la regla, `value` es el valor comprobado). Una vein puede tener **`bearing`** (precondición: quien llama la garantiza) y **`settle`** (poscondición: vale para el retorno; `result` es el valor devuelto), tantos como quiera, entre la firma y el cuerpo.

```ofs
mineral UserId = ingot grain value > 0
mineral Email = rune grain contains("@")
mineral Nota = ingot grain value >= 0 grain value <= 10

vein dividir(a: ingot, b: ingot) -> ingot
    bearing b != 0
    settle result * b + a % b == a
{
    return a / b;
}
```

- **Compatibilidad:** el mineral es el tipo base para el typeck, el llvmgen y el intérprete. Base → mineral comprueba la regla (`forge x: UserId = e`, `x = e`, `x += e`, `x++`, campo `obj.f = e` de un monolith con campo mineral, argumento de un parámetro mineral, `return` de una vein `-> UserId`); mineral → base es libre. `Array<UserId>`, `*UserId`, `as UserId` y `vein(UserId)->T` valen como el base, sin comprobación.
- **Mineral de mineral:** `mineral Pequeno = UserId grain value < 100` suma las reglas (las del base primero).
- **Forma corta de `grain`:** una llamada sin `value` en los argumentos recibe `value` como 1.er argumento; `contains`/`len` sin vein con ese nombre son las de texto: `contains("@")` = `ofs_str_contains(value, "@")`, `len() >= 2` = `ofs_str_len(value) >= 2`.
- **`result`** solo vale en `settle` (en `bearing` es error). En `settle`, los parámetros valen como a la entrada, aunque el cuerpo los cambie. En una vein sin retorno, `settle` se comprueba en cada `return` y al llegar al final.
- **`mineral`, `grain`, `bearing`, `settle`, `value` y `result` son palabras de contexto**, no reservadas: siguen valiendo como nombres fuera de esas posiciones.

**Cuándo se comprueba la regla**

| Situación | Comprobación |
|---|---|
| Violación probada en compilación: literal, `const` o cuentas con ellos (`forge e: Email = "x"`, `dividir(1, 0)`, `return -1` en `-> UserId`, `settle` que solo depende de `result`) | `[ERRO DE CONTRATO archivo:línea:col]` con la regla y los valores, en los dos modos; también en release |
| En ejecución (`ofs run` y `ofs build` por defecto) | `ofs: [CONTRATO VIOLADO archivo:línea:col]: bearing de 'dividir' falhou: b != 0 (b = 0)` en stderr y **código de salida 1**; el mismo texto en los dos modos |
| Release: `ofs build --release` u `OFS_CONTRACTS=0` | sin comprobación en ejecución (la estática queda); el IR no tiene las comprobaciones |

Un valor probado correcto en compilación no recibe comprobación en ejecución. La falla de contrato no es un `throw`: `tremor`/`catch` no la atrapa. Una salida por `?` (propagación) no comprueba `settle`.

**Casos límite: `ofs assay archivo.ofs`.** Para cada vein con contrato y solo parámetros enteros (`stone`, `iN`, `uN` o mineral de base entera), genera casos en los límites de las reglas: cada comparación de un parámetro con una constante (`b != 0`, `n <= 10`, grain `value > 0`) da el valor de la frontera y ±1; un parámetro sin límite usa -1, 0 y 1 (hasta 64 casos por vein). Los casos fuera del `bearing`/la `grain` solo se listan (`--`); los demás se llaman (`ok`) y `settle` comprueba el resultado. La primera violación se detiene con el mensaje del contrato y código 1. Una regla que depende de algo más que constantes y parámetros deja la vein fuera (`pulada`). Veins de `impl`, parámetros no enteros e intervalos de bucle quedan para después.

```
$ ofs assay metade.ofs
assay metade(n: stone)
  --   metade(-1): fora do bearing n >= 0
  ok   metade(0)
ofs: [CONTRATO VIOLADO metade.ofs:3:5]: settle de 'metade' falhou: result * 2 == n (result = 0, n = 1)
```

**Fault Refract:** cambiar un `bearing`/`settle` es editar la vein (se cambia en vivo); cambiar la `grain` de un mineral usado en una firma es cambio de tipo (cambio rechazado si la vein está en uso).

Pruebas: `ofs/tests/regress/contract_*.ofs`. Pendiente: comprobación de mineral en `Array<Mineral>`, en `as` y en globales con valor no literal; intervalos de bucle en la comprobación estática; `ofs assay` con parámetros no enteros y sin detenerse en la primera violación.

---

## 5. `monolith`, `impl` y layouts

### Estructura

```ofs
monolith Rect {
    w: ingot
    h: ingot
}
```

Un campo puede ser otro `monolith`. El campo guarda una **referencia** al subobjeto (8 bytes en el layout del sistema); `forge c: Corpo` ya crea el subobjeto a cero, así que `c.pos.x = 1` funciona directamente. `c.pos = v` hace que el campo apunte a `v`; `forge w: Vec3 = c.pos` copia. Igual en nativo y en `ofs run` (prueba: `ofs/tests/regress/monolith_nested.ofs`).

Un campo que el monolith no declara (`r.z` con `r: Rect`, que solo tiene `w` y `h`) es `[ERRO DE TIPO archivo:línea:columna]` en los dos modos, con el nombre del monolith y la lista de sus campos en la pista (prueba: `ofs/tests/regress/type_err_field_missing.ofs`).

```ofs
monolith Vec3 {
    x: ingot
    y: ingot
    z: ingot
}

monolith Corpo {
    id: ingot
    pos: Vec3
    massa: ingot
}

core main() {
    fog c: Corpo;
    c.pos.z = 3;
    echo(c.pos.z);   // 3
}
```

### Paso a una `vein`

Un `monolith` pasado como argumento va **por referencia**: la `vein` recibe el mismo objeto del llamador, así que `p.x = 5` dentro de ella cambia el objeto de quien llamó. Asignar el parámetro entero (`p = q`) también escribe en el objeto del llamador. Para trabajar con una copia, cree un `monolith` nuevo y copie los campos. Igual en nativo y en `ofs run` (prueba: `ofs/tests/regress/readonly_params.ofs`).

```ofs
vein zera(r: Rect) {
    r.w = 0;
}

core main() {
    fog r: Rect;
    r.w = 7;
    zera(r);
    echo(r.w);   // 0
}
```

### Métodos con `impl`

```ofs
impl Rect {
    vein area(self: Rect) -> ingot {
        return self.w * self.h;
    }
}
```

Uso:

```ofs
fog r: Rect;
r.w = 10;
r.h = 5;
echo(r.area());
```

### Layout explícito

Un `monolith` puede declarar su disposición en memoria entre paréntesis justo después del nombre:

```ofs
monolith Paquete layout(packed) {
    tipo: glyph
    valor: ingot
}

monolith Cabecera layout(c) {
    tag: glyph
    tamano: ingot
}

monolith Pagina layout(align 64) {
    cabeza: glyph
}
```

Layouts soportados en ambos modos (`ofs run` y `ofs build`):

- `layout(c)`: alineación natural de C (predeterminado; cada campo alineado a su tamaño hasta 8 bytes).
- `layout(packed)`: sin relleno entre campos (`<{...}>` en LLVM IR; tamaño = suma de los campos). Los offsets, lecturas crudas por puntero, `fault_step` y FFI siguen el layout empaquetado.
- **aarch64 en `ofs run`:** un struct mayor que 16 bytes devuelto por memoria (sret) pasa por el trampolín `__ofs_ffi_sret`, con el puntero del resultado en `x8`, como en el nativo. Comprobado en el dispositivo (aarch64, Android) con `ofs/tests/abi/struct_c.ofs`: la salida coincide con `.expected`. qemu no sirve aquí: el binario estático no tiene `dlsym` del propio runtime.
- **Struct por valor en la ABI de C:** un `monolith layout(c)` puede pasarse y devolverse por valor a un `extern`/`rift vein` (con `abi c`), en `ofs run` y en la compilación nativa. La clasificación es la de clang: x86-64 SysV clasifica cada eightbyte (INTEGER o SSE) y usa hasta 16 bytes en registros (si se agotan los registros enteros, el struct entero va a la pila); más de 16 bytes pasan por memoria (`byval`, y `sret` en el retorno). AAPCS64 (Linux y Android): HFA de 1 a 4 miembros `crystal` o `flux` en `v0`..`v3`, hasta 16 bytes en `x0`..`x7`, el resto por puntero. **No soportado:** Windows (`[ERRO DE ABI]`, la ABI de Microsoft es otra), un `monolith` con un campo que es otro `monolith` y structs en callbacks de C. Prueba: `ofs/tests/abi`. En Apple arm64 (`arm64-apple-macosx`) usa el mismo plan AAPCS64 (como hace clang), y los `i8`/`i16` de argumento y retorno de `extern`/`rift` salen con `zeroext`/`signext`, como hace clang en ese destino (no en Linux). Comprobado solo por IR (`ofs/tests/abi/apple_arm.sh`): aquí no hay Mac.
- `layout(align N)`: exige que `N` sea una potencia de 2 positiva; eleva la alineación de la instancia (pila y heap) y redondea el tamaño de la estructura a múltiplo de `N` (acompañado por `fault_step` y FFI). Una alineación inválida produce un error de compilación.

Pruebas: `ofs/tests/regress/layout_packed.ofs`, `ofs/tests/regress/layout_align_err.ofs`.

### Genéricos (`<T>`)

`monolith`, `vein` e `impl` admiten parámetros de tipo (`<T>`, `<K, V>`), monomorfizados en compilación (mangling `Nombre__Tipo`, límite de 64 instancias por genérico con error claro si se supera):

```ofs
monolith Caja<T> { val: T }
impl Caja<T> {
    vein get(self) -> T { return self.val; }
}
vein id<T>(x: T) -> T { return x; }

core main() {
    forge b: Caja<stone>;
    b.val = 7;
    forge n = id<ingot>(b.get());
    echo(n);
}
```

Los alias temáticos (`ingot`, `rune`, `molten`, etc.) se resuelven a su tipo canónico antes de la monomorfización (`Caja<ingot>` es idéntico a `Caja<stone>`). Las restricciones `<T: Habit>` verifican en compilación que `T` implemente `Habit`. La stdlib ofrece `Map<K, V>` en `map.ofs`.

### Interfaces `habit` (despacho estático y dinámico)

`habit` declara una interfaz de métodos que `monolith` o tipos primitivos implementan mediante `impl Habit for Objetivo`:

```ofs
habit Forma {
    vein area(self) -> ingot;
    vein nombre(self) -> rune;
}

impl Forma for Rect {
    vein area(self) -> ingot { return self.w * self.h; }
    vein nombre(self) -> rune { return "rect"; }
}
```

Una variable o elemento de tipo `Forma` envuelve valores en una referencia `{datos, vtable}`, permitiendo colecciones heterogéneas (`Array<Forma>`) y despacho virtual idéntico en binario nativo e intérprete; las implementaciones incompletas son errores de compilación. En genéricos acotados (`vein f<T: Forma>(x: T)`), el despacho es estático.

Pruebas: `ofs/tests/regress/w3_generics.ofs`, `ofs/tests/regress/w3_habit.ofs`, `ofs/tests/regress/w3_map.ofs`.

---

## 6. `namespace`

Use namespace para agrupar funciones y evitar colisiones de nombres.

```ofs
namespace mathx {
    vein square(x: ingot) -> ingot {
        return x * x;
    }
}

core main() {
    echo(mathx.square(4));
}
```

---

## 7. Arrays y colecciones

```ofs
fog nums = [1, 2, 3];
echo(nums[0]);
```

Ejemplo con paso de función:

```ofs
vein map_array(arr: Array<ingot>, fn: vein(ingot) -> ingot) -> Array<ingot> {
    fog result: Array<ingot> = [];
    cycle (n in arr) {
        ofs_array_push(result, fn(n));
    }
    return result;
}
```

---

La indexación es **base cero** y tiene **verificación de límites** en tiempo de ejecución:

```ofs
fog nums = [10, 20, 30, 40, 50];
fog primeiro = nums[0];   // 10
nums[2] = 99;               // modifica un elemento
```

Fuera de límites (`nums[7]`, `ofs_array_get`/`ofs_array_set`), el programa se detiene con código 1 y un mensaje en stderr, igual en los dos modos:

```
ofs: indice 7 fora do limite do array (tamanho 5)
```

La comprobación vale en `ofs run`, en el `ofs build` predeterminado y en `ofs build --release`: el camino rápido en línea de los arrays (A6) ya compara el índice con el tamaño antes del acceso directo y cae en el runtime cuando está fuera de límites. Costo medido (A5.4, `bench/`): ninguna diferencia perceptible en los 6 programas del benchmark (sort 14 × 13 ms); en un bucle que solo lee y escribe `a[k]` (100 millones de accesos) 137 × 126 ms (~9%). Por eso el release mantiene la comprobación (el IR del release no cambia).

**Elementos `monolith` en `Array<T>`:** `forge x: T = a[i]` u `ofs_array_get(a, i)` devuelve una **copia superficial** del `monolith` (igual que `forge y: T = x`): los campos escalares se copian y los campos de referencia (`Array`, otro `monolith`) siguen compartidos. Para guardar cambios en los campos escalares de vuelta en el array, use `a[i] = x` u `ofs_array_set(a, i, x)` (prueba: `ofs/tests/regress/w2c_array_monolith_copy.ofs`).

---

## 8. Control de flujo

### `if / else`

```ofs
if (x > 10) {
    echo("alto");
} else {
    echo("baixo");
}
```

### `while`

```ofs
while (energia > 0) {
    energia -= 1;
}
```

### `cycle`

Forma tipo C:

```ofs
cycle (fog i = 0; i < 10; i++) {
    echo(i);
}
```

Forma iterativa:

```ofs
cycle (n in nums) {
    echo(n);
}
```

### Selección de múltiples caminos

La selección de múltiples ramas se realiza mediante cadenas de `if / else if`:

```ofs
if (code == 200) {
    echo("ok");
} else if (code == 404) {
    echo("nao encontrado");
} else {
    echo("erro");
}
```

O con `match` (sinónimo: `assay`). El valor se compara con cada rama en orden; la primera que casa se ejecuta, y `_` es el caso por defecto:

```ofs
core main() {
    fog code: ingot = 404;
    assay (code) {
        200 => { echo("ok"); }
        404 => { echo("nao encontrado"); }
        _ => { echo("erro"); }
    }
}
```

Patrones de una rama:

- **literal** (`stone`, `obsidian`, `bool`): se compara con `==`;
- **variante** de `strata`: `Nombre` (sin payload) o `Nombre(v)`, que enlaza `v` al payload de la rama;
- **monolith**: `Ponto { x: 0, y }` prueba los campos con un valor literal y enlaza la variable `y` al campo `y`;
- **`_`**: cualquier valor.

Una rama puede tener una **guarda** (`if`): `Solid(v) if v > 3 => ...`. La guarda ve el `v` de la rama; si falla, el `match` pasa a la siguiente rama.

```ofs
strata Resposta { Pronto(ingot), Falhou }

core main() {
    fog r = Pronto(42);
    assay (r) {
        Pronto(v) if v > 40 => { echo("muito pronto " + v); }
        Pronto(v) => { echo("pronto " + v); }
        Falhou => { echo("falhou"); }
    }
}
```

El discriminante se evalúa una vez. Un `break`/`continue` dentro de una rama vale para el bucle que lo contiene. `match` es una instrucción (no produce valor). Si un `match` sobre una `strata` no cubre todas las variantes y no tiene `_`, el compilador da una **advertencia** (`[AVISO DE MATCH ...]` en stderr), no un error.

### Manejo de errores e interrupción (`throw`)

La instrucción `throw` termina la ejecución con código de salida 1. Cuando ningún `tremor` la captura, el mensaje va a la **salida de error** (stderr), y no a la salida estándar, en los dos modos (`ofs build` y `ofs run`). Lo que el programa imprimió antes sigue en la salida estándar:

```ofs
vein dividir(dividendo: ingot, divisor: ingot) -> ingot {
    if (divisor == 0) {
        quake "divisao por zero indefinida";
    }
    return dividendo / divisor;
}

core main() {
    echo(dividir(10, 2));
}
```

### Capturar errores con `tremor` / `catch`

`seismic` es el mismo bloque que `tremor` (la zona sísmica donde se espera el `quake`); los dos nombres valen:

```ofs
core main() {
    seismic {
        quake "falhou";
    } catch (e: rune) {
        echo(e);
    }
}
```

Dentro de un `tremor`, el `throw` (o `quake`) no termina el programa: sale de los bloques en los que está, ejecutando sus `seal`/`anchor`, y cae en el `catch` con el mensaje en la variable (siempre `obsidian`; el tipo anotado es opcional):

```ofs
vein dividir(a: ingot, b: ingot) -> ingot {
    fog r = 0;
    tremor {
        if (b == 0) { quake "division por cero"; }
        r = a / b;
    } catch (e: rune) {
        echo("error: " + e);
        r = -1;
    }
    return r;
}
```

- El `catch` solo se ejecuta si hubo `throw`. Sin `catch`, el error se descarta y el programa sigue después del `tremor`.
- `return`, `break` y `continue` atraviesan el `tremor` normalmente.
- Un `throw`/`quake` lanzado en otra `vein` llamada dentro del `tremor` (incluso por valor de `vein` o `geode`) **sube** hasta el `tremor`/`seismic` más cercano en la pila de llamadas, ejecutando los `seal`/`anchor` de cada `vein` en el camino. Si llega a `core main` sin ningún `tremor`, imprime el mensaje y termina el programa con código 1, en los dos modos (`ofs run` y `ofs build`).
- `catch (e: T)` solo acepta `obsidian` (o su sinónimo `rune`); cualquier otro tipo es un error de compilación.
- Pruebas: `ofs/tests/regress/tremor_catch.ofs`, `tremor_cross_vein.ofs`, `tremor_uncaught.ofs`, `tremor_catch_type_err.ofs`.

### `strata` (enumeraciones de variantes)

```ofs
strata Status { Idle, Running, Failed(ingot) }
```

Cada variante tiene una **etiqueta**: su posición dentro de su propia `strata` (`Idle` = 0, `Running` = 1, `Failed` = 2; `v as stone` da la etiqueta). Los nombres de variante son únicos en el programa. Una variante puede llevar **un** valor (payload), declarado en el tipo: `Failed(stone)`, `Texto(obsidian)`, `Peso(crystal)` o `Ativo(bool)`. Por ahora los tipos de payload son `stone`, `crystal`, `bool` y `obsidian`. Dar un valor a una variante sin tipo declarado es un error de compilación: con `strata X { Solid }`, `Solid(7)` no compila; declare `Solid(stone)`.

- `Failed(7)` comprueba el tipo del valor. `Failed` sin valor, en una variante con payload, es un error.
- `echo(v)` imprime `Idle` (sin payload) o `Failed(7)` (con payload), igual en los dos modos; la concatenación usa el mismo texto.
- `==` compara la variante y, si hay payload, el valor (`obsidian` por contenido).
- Un valor de la strata, con o sin payload, puede ir a variable, parámetro, retorno, `Array<Status>` y campo de `monolith` sin perder el payload.

> **Nota (nativo)**: una `strata` sin ninguna variante con payload sigue siendo un entero (la etiqueta). Una `strata` con payload es una **caja**: el valor es la dirección de 16 bytes con la etiqueta y el payload. En `extern`/`rift`, esa strata pasa al C como esa dirección (`i64`), no como etiqueta. Sin payload, nada cambia.

### Propagación `?`

`expr?` desenvuelve una variante de resultado:

- Variante de éxito con payload: `Solid(v)?` vale `v`. En `f()?`, la `strata` que devuelve `f` decide: todas las variantes de éxito deben tener el mismo tipo de payload; si no, es un error de compilación (use `match`).
- Variante de éxito sin payload: `expr?` vale la propia variante.
- `Crack(e)?` y `Barren?` salen de la `vein` actual al instante (los `anchor` pendientes se ejecutan), propagando el fallo. Las variantes de fallo son las de nombre `Crack` y `Barren`; cualquier otra cuenta como éxito.

El valor propagado es igual en los dos modos:

- Si el retorno declarado es el propio tipo `strata` (`-> Outcome`), se devuelve la variante entera, con payload: `echo` muestra `Crack(boom)`.
- Con otro retorno, vuelve la **etiqueta** de la variante de fallo (su posición en su `strata`: con `strata Outcome { Solid(stone), Crack(obsidian) }`, `Crack` = 1), convertida al tipo de retorno: `echo` imprime `1` en un `-> stone`; con `obsidian`, el texto de la etiqueta; con `crystal`, el número; en `core main`, se convierte en el código de salida.

```ofs
strata Outcome { Solid(ingot), Crack(rune) }

vein ok() -> ingot {
    fog v = Solid(7)?;      // 7
    return v;
}

vein bad() -> ingot {
    fog v = Crack("boom")?; // sale aquí devolviendo 1
    return v;
}

core main() {
    echo(ok());   // 7
    echo(bad());  // 1
}
```

Pruebas: `ofs/tests/regress/question_propagation.ofs`, `question_payload.ofs`, `strata_payload.ofs`, `strata_echo.ofs`, `match_patterns.ofs`, `match_guard.ofs`.

### `break` y `continue`

```ofs
cycle (fog i = 0; i < 100; i++) {
    if (i == 50) {
        shatter;       // sale del bucle
    }
    if (i % 2 == 0) {
        erode;    // salta los números pares
    }
    echo(i);
}
```

`break` y `continue` funcionan en `cycle` y en `while`. `while` es azúcar sintáctico para un `cycle` solo con condición.

### `seal` y `anchor` (ejecutar al salir del ámbito)

`seal { … }` y `anchor { … }` son **lo mismo** (el mismo token): registran una acción que se ejecuta cuando termina el ámbito actual, en cualquier salida (fin del bloque, `return`, `break`/`shatter`, `continue`/`erode`, propagación `?`). Varias acciones se ejecutan en orden inverso (la última registrada se ejecuta primero). `seal` es el nombre temático ("sella el recurso al salir"); `anchor` sigue siendo válido. Aceptan un bloque o un solo comando.

```ofs
vein copiar(origem: rune) -> ingot {
    fog f = fopen(origem, "r");
    seal { fclose(f); }          // se ejecuta en cualquier return de abajo
    anchor echo("fim de copiar"); // igual que seal; se ejecuta antes de fclose (LIFO)
    if (f == null) { return 1; }
    // ...
    return 0;
}
```

- La acción se evalúa **en la salida**, con los valores de ese momento.
- `return`, `break`, `continue` y `throw` **dentro** de `seal`/`anchor` están prohibidos (error `E0042`).
- Funciona igual en nativo y en `ofs run`. Prueba: `ofs/tests/regress/seal_defer.ofs`.

---

## 9. Operadores y casts

### Operadores principales

- aritméticos: `+`, `-`, `*`, `/`, `%`
- comparación: `==`, `!=`, `<`, `<=`, `>`, `>=`
- lógicos: `&&`, `||`, `!`
- bit a bit: `&`, `|`, `^`, `<<`, `>>`
- asignación compuesta: `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`

### Cast con `as`

```ofs
fog r: glyph = 255;
fog x: u32 = r as u32;
fog y: ingot = x as ingot;
fog z: glyph = y as glyph;
```

También funciona en conversiones entre entero y flotante:

```ofs
fog c: crystal = 10.5;
fog n: glyph = c as glyph;
```

### Precedencia de operadores (de menor a mayor)

| Nivel | Operadores | Asociatividad |
|---|---|---|
| 1 | `\|\|` | Izquierda |
| 2 | `&&` | Izquierda |
| 3 | `==` `!=` | Izquierda |
| 4 | `<` `<=` `>` `>=` | Izquierda |
| 5 | `\|` | Izquierda |
| 6 | `^` | Izquierda |
| 7 | `&` | Izquierda |
| 8 | `<<` `>>` | Izquierda |
| 9 | `+` `-` | Izquierda |
| 10 | `*` `/` `%` | Izquierda |
| 11 | Unarios: `-` `!` `&` `*` `++` `--` `~` | Derecha |

`as` es posfijo y liga más fuerte que los operadores binarios (`a + b as T` es `a + (b as T)`). Con `*` y `&` unarios el cast queda afuera, como en C/Rust: `*p as T` es `(*p) as T` y `&x as T` es `(&x) as T`. Con `-`, `!` y `~` el cast se aplica al operando (`-x as crystal` es `-(x as crystal)`). Use paréntesis para el otro sentido: `*(p as *u8)`.

### Casts permitidos

| De | A | Resultado |
|---|---|---|
| `stone` | `crystal` | Entero a float |
| `crystal` | `stone` | Float a entero (trunca) |
| `bool` | `stone` | `true` → 1, `false` → 0 |
| `stone` | `bool` | 0 → `false`, distinto de cero → `true` |
| `bool` | `crystal` | `true` → 1.0, `false` → 0.0 |
| `crystal` | `bool` | 0.0 → `false`, distinto de cero → `true` |

Las conversiones de cadena (`obsidian`) requieren funciones de runtime (`ofs_stone_to_obsidian` etc.).

---

## 10. `attach`

`attach` es una directiva: va al principio de la línea y **no lleva `;`** (un `;` al final se acepta y se ignora). Las formas cortas **`#attach`** y **`$attach`** equivalen a `attach`, y las tres se pueden mezclar:

```ofs
#attach {io}
$attach {F:util.ofs}
attach {core}
```

### Biblioteca estándar o paquete instalado

```ofs
attach {core}
attach {window}
attach {terminal-colors}
```

### Archivo local

```ofs
attach {F:modulos/minha_lib.ofs}
```

En Windows también funciona con ruta absoluta:

```ofs
attach {F:G:\projeto\minha_lib.ofs}
```

`attach` incrusta el código OFS del otro archivo en el proceso de compilación. No carga ninguna DLL nativa.

### Dónde busca `attach`

Gana la primera opción que exista:

| Forma | Orden de búsqueda |
|---|---|
| `attach {modulo}` | 1. `$OFS_STDLIB_PATH/modulo.ofs` · 2. la carpeta del archivo que hace el `attach` · 3. cada carpeta de `$OFS_LIB_PATH` (separadas por `:`; en Windows por `;`, como el `PATH`, porque `:` aparece en la letra de unidad `C:\libs`) · 4. `$OFS_LIB_HOME`, o `~/.ofs/libs` (donde instala `src/packages/install_library.sh`) |
| `attach {F:ruta}` | 1. ruta absoluta, o relativa a la carpeta del archivo · 2. `$OFS_STDLIB_PATH/ruta` · 3. y 4. como arriba |

En `attach {modulo}`, el guion se vuelve guion bajo (`terminal-colors` → `terminal_colors.ofs`). Un módulo que no existe en ninguno de esos lugares es **error de compilación**, con la lista de las rutas probadas:

**Windows:** en un destino Windows (`OFSCC_TARGET` con `windows`, `mingw` o `msvc`), `attach {modulo}` (y `#attach`/`$attach`) usa el `modulo_windows.ofs` de la stdlib si existe, si no `modulo.ofs`. `chrono`, `random` y `net` toman su versión Win32 solos; los `attach {F:...}` no cambian.

**Variantes por plataforma:** `attach {modulo}` (y `#attach`/`$attach`) elige el archivo según `OFSCC_TARGET`, en este orden: `windows`, `mingw` o `msvc` -> `modulo_windows.ofs`; `android` (antes del `linux` del triple) -> `modulo_android.ofs`; `apple`, `darwin` o `macos` -> `modulo_macos.ofs` y luego `modulo_darwin.ofs`; `none` (freestanding, como `x86_64-unknown-none-elf`) -> `modulo_none.ofs`. Sin variante, vale `modulo.ofs`; sin `OFSCC_TARGET`, vale el archivo base. La búsqueda es en la stdlib (`OFS_STDLIB_PATH`). Sin `OFSCC_TARGET` decide el host: en un Mac (`OFS_HOST_OS=Darwin`, que el launcher fija con `uname -s`; sin él, la existencia de `/System/Library/CoreServices/SystemVersion.plist`) se usa `_macos` y luego `_darwin`; en Linux no cambia nada. `attach {F:archivo.ofs}` también elige la variante junto al archivo (`archivo_none.ofs` en el destino `-none`), y nunca apunta al propio archivo. Por eso el runtime, que anexa `F:../net.ofs`, toma `net_none.ofs` en `-none` (sin red: las conexiones devuelven error).

**Variantes por arquitectura (L1):** además de la plataforma, el archivo puede llevar la arquitectura en el nombre: `modulo_x86_64.ofs`, `modulo_aarch64.ofs` y las combinaciones `modulo_linux_x86_64.ofs` o `modulo_android_aarch64.ofs`. El orden de elección, del primero que exista al último, es: (1) `<plataforma>_<arquitectura>`; (2) `<plataforma>`; (3) `_<arquitectura>`; (4) el archivo base. La arquitectura sale de `OFSCC_TARGET` (`x86_64`, `amd64` y `x86-64` pasan a `x86_64`; `aarch64` y `arm64` pasan a `aarch64`; `android` sin otro nombre es `aarch64`) o, con el destino vacío, del host (`OFS_HOST_ARCH`, que el lanzador pone con `uname -m`; en Windows, `PROCESSOR_ARCHITECTURE`). La plataforma `linux` vale para Linux y para Android (que es el kernel Linux): `android` prueba `_android_<arq>`, `_android`, luego `_linux_<arq>` y `_linux`. Por eso un archivo `_linux_x86_64` nunca se toma en Windows ni en `-none`, y `_x86_64` solo entra cuando no existe ningún archivo de plataforma. Con el destino vacío en Linux, `_linux` y `_linux_<arq>` ya valen (antes, solo el archivo base); en Windows no hay sufijo de plataforma, como antes.

```
[ERRO DE ATTACH app.ofs:2]: modulo 'graficos' nao encontrado
  procurado em (nesta ordem):
    /usr/lib/ofs/stdlib/graficos.ofs
    ./graficos.ofs
    /home/voce/.ofs/libs/graficos.ofs
```

(Antes, `attach {x}` de un módulo inexistente se ignoraba en silencio.)

Un error de sintaxis dentro de un archivo adjunto indica el archivo y su propia línea: `[ERRO SINTATICO lib/util.ofs:4:11]: expected ')'` (antes salía solo `4:11`, la línea del fuente ya expandido).

### Sistema sin libc: reserva de syscalls, vía directa y Metamorfosis (L0 y L1)

`xen_sys` es la única parte del runtime que habla con el sistema. Tiene dos vías para las mismas funciones: la **libc** (la de siempre, con los wrappers POSIX) y la **directa** (la syscall del kernel por `quartz`, sin libc), solo en Linux (x86-64 y aarch64).

- **Reserva de syscalls (L0).** Los números vienen de las cabeceras del sistema, no de una tabla escrita a mano. `ofs/tools/xenolith_sys.ofs` ejecuta `clang -dM -E` sobre `<sys/syscall.h>` (el host para x86-64; el sysroot del NDK para aarch64) y escribe `ofs/stdlib/xenolith_reserva/sys_linux_<arq>.ofs`, con una `const SYS_<nombre>: stone = <número>;` por syscall. La generación es reproducible (`ofs/tests/xenolith_sys/run.sh` genera de nuevo y compara, y comprueba los números con el clang y con los 30 que usa `xen_sys`). Sin cabeceras, la reserva del repositorio se queda como está. La herramienta es un programa OFS (`OFSCC_MODE=run OFSCC_INPUT=ofs/tools/xenolith_sys.ofs`), no un modo del compilador: el despacho de `OFSCC_MODE` es grande, y así no se toca el bootstrap.
- **Vía directa (L1).** `xen_sys_direta_linux_<arq>.ofs` tiene `_sd_sc6`, la syscall con hasta 6 argumentos: en x86-64, `syscall` con el número en `rax`, los argumentos en `rdi`, `rsi`, `rdx`, `r10`, `r8`, `r9`, y `rcx`/`r11` destruidos; en aarch64, `svc #0` con el número en `x8` y los argumentos en `x0`..`x5`. Encima, `xen_sys_direta_wrap.ofs` tiene una función por syscall (`read`, `write`, `openat`, `close`, `lseek`, `mmap`, `munmap`, `clock_gettime`, `nanosleep`, `exit_group`, `getrandom`, `socket`, `connect`, `bind`, `listen`, `accept4`, `sendto`, `recvfrom`, `setsockopt`, `getsockname`, `futex`, `wait4`, `execve`, `pipe2`, `dup3`, `fcntl`, `ioctl`, `getpid`). `clone` tiene solo el número (`SYS_clone`); crear hilos es L3. Fuera de Linux, `xen_sys_direta.ofs` tiene las mismas funciones como stubs que devuelven `-38` (ENOSYS), y `xen_sys` queda en la libc. El error de la syscall es `-errno`; las funciones públicas `xen_*` lo convierten en `-1`, como antes.
- **Metamorfosis.** `OFS_METAMORFOSE` elige la vía, leída **una sola vez** por proceso: `libc` (por defecto), `direta` (la syscall en todas las funciones con vía directa) o `sombra`. En la sombra, las dos vías se ejecutan en las primeras `OFS_METAMORFOSE_N` llamadas (por defecto 16) de cada función **sin efecto colateral** (el reloj; la posición del archivo, solo en la consulta con desplazamiento 0 y `SEEK_CUR`), el resultado se compara (reloj: diferencia menor que 1 s; posición: igual), y la sombra devuelve el de la libc. Nada va a la salida estándar: los eventos van al archivo de `OFS_METAMORFOSE_RELATORIO`, una línea por evento (`uso <función> <modo>` en el primer uso, `sombra <función> ok` o `sombra <función> difere ...`). `ofs metamorfose relatorio [-o archivo]` resume el archivo: las funciones que usaron la vía directa, las comparaciones de la sombra y las divergencias. La sombra nunca ejecuta `write`, `read`, `open`, `close`, `socket` ni `exit_group`, porque repetir esas llamadas cambia algo. Para el reloj de la vía directa, el vDSO de Linux va antes que la syscall (`OFS_VDSO=off` lo desactiva; ver PERFORMANCE, vDSO).
- **Lo que aún usa la libc:** `connect`, `bind` y las búsquedas de dirección (`getaddrinfo`, el DNS de la libc hasta L5), los hilos (pthread, hasta L3) y `time`. La meta de L1 sigue incompleta, y el informe lo dice.

Medición (L1, Linux x86-64, mediana de 5 ejecuciones con `taskset -c 2`, 1 millón de llamadas o 50 MB en bloques de 64 KB, archivo en la caché de páginas): `getpid` 257 ns por la directa contra 262 ns por la libc (empata); lectura de 50 MB 4,34 ms contra 4,64 ms (empata); `clock_gettime` 336 ns por la directa contra 25 ns por la libc (la libc usa el vDSO, la syscall no). La meta de la sección 6 ("empatar o ganar") vale para `getpid` y la lectura, y no vale para el reloj: por eso el reloj se queda en la libc. La tabla completa está en `docs/PERFORMANCE.md`.

### Cabecera de C: `attach {xenolith:...}` (X1)

OFS consume la cabecera de C directamente, sin `extern` escritos a mano:

```ofs
#attach {xenolith:stdio.h}
#attach {xenolith:string.h}
#attach {xenolith:math.h}
#attach {xenolith:./mi.h}       // relativo a la carpeta del archivo que hace el attach

core main() {
    puts("hola");
    echo(strlen("abc"));
    echo(sqrt(16.0));
    echo(EOF);
}
```

El compilador lee la cabecera con su **lector propio** (`ofs/ofscc/cread.ofs`, escrito en OFS, sin necesidad de clang) y, cuando no logra leer algo, con **clang** (`-Xclang -ast-dump=json` para funciones y enums; `-dM -E` para los `#define`). La elección está en `OFS_XENOLITH_READER` (`auto`, por defecto; `own`; `clang`; ver `TOOLS.md`). Se convierten en `extern vein` (con la convención de C) y en `const`. Solo entran las declaraciones cuyo nombre aparece en el programa, así que el IR no recibe declaraciones sin uso. El resultado se guarda en caché (ver `TOOLS.md`). Funciona igual en `ofs build`, `ofs run` y `ofs check`.

Un `attach {xenolith:...}` cuenta como `claim rift` (es código C), así que aplican las mismas reglas de permisos que en `extern`.

#### Lector propio (X4)

- **Preprocesador:** `#include <...>` y `"..."`, con `#include_next`, `#pragma once` y guardas de inclusión; `#define` y `#undef` de objeto y de función (con `#` y `##`); `#if`, `#ifdef`, `#ifndef`, `#elif`, `#else` y `#endif` con `defined()` y expresiones enteras con la precedencia de C; `__has_include`, `__has_include_next`, `__has_attribute` y `__has_builtin`.
- **Declaraciones:** `typedef`, `struct`/`union`/`enum` (anidados y anónimos), prototipos (incluidos los variádicos) y `extern` de variables (que no generan nada). `__attribute__`, `__asm__`, `__extension__`, `restrict`, `__inline` y `_Noreturn` se ignoran. Los punteros a función quedan fuera del mapeo, como con clang.
- **Predefinidos y hosts:** el lector propio lee tres hosts, cada uno con las macros de su destino (de clang 22, con sus valores de ABI): Linux x86_64 (LP64), Linux aarch64 (AAPCS64, `char` sin signo) y Android aarch64 (Termux y otros, bionic: `__ANDROID__`, `__BIONIC__` y `__ANDROID_API__` 26). Android se detecta por `/system/build.prop`, por el `$PREFIX` de Termux o por `uname -o` = Android. Windows, macOS y el destino `none` no los lee el lector propio: en `auto` van a clang; en `own` dan error. Linux aarch64 sigue el camino de Android (macros propias y `/usr/include/aarch64-linux-gnu`), pero sus cabeceras no se han comprobado: esta máquina no tiene sysroot de glibc aarch64.
- **Rutas:** empiezan con `./`, `../` o `/`, o existen junto al archivo que hace el attach. Cualquier otro nombre con `/` (`sys/stat.h`) es una cabecera de sistema.

Verificado: en 15 cabeceras de la libc (`stdio`, `stdlib`, `string`, `unistd`, `dlfcn`, `time`, `fcntl`, `errno`, `ctype`, `stdint`, `signal`, `sys/stat`, `sys/socket`, `pthread`, `math`), el lector propio da el mismo conjunto de funciones y constantes que clang. La única diferencia es el orden de las constantes de `#define`, que clang no publica en orden de definición.

Verificado en Android aarch64 (`OFS_XENOLITH_HOST=android-aarch64`, carpetas del sysroot del NDK, destino `aarch64-linux-android26`): `stdio.h`, `unistd.h`, `sys/wait.h`, `fcntl.h`, `errno.h`, `sys/socket.h` y `dlfcn.h` dan la misma caché que el clang del NDK. En `string.h`, `stdlib.h`, `time.h` y `pthread.h` la única diferencia es el retorno `size_t` (ver Límites). Todas las declaraciones que usa la stdlib coinciden.

Límites: las expresiones de `#if` con punto flotante no se evalúan (en `auto` caen a clang); `__VA_OPT__` no es compatible (se lee como un identificador común). Las funciones de la libc que clang conoce como builtin (por ejemplo `strlen`) salen con el tipo del builtin cuando la cabecera las redeclara con otro tipo; el lector propio usa el tipo escrito, así que, para el mismo IR, declárelas con el tipo del builtin (`size_t`). La caché comprueba la fecha y el tamaño de la cabecera pedida, como la de clang: tras cambiar una cabecera incluida por otra, borre la carpeta de caché.

En Android (bionic) clang imprime el retorno `size_t` como `unsigned long` en `strlen`, `fread`, `strcspn`, `strlcat` y otras, y como `size_t` en `strftime`, `strnlen`, `mbstowcs`, `wcstombs`, `malloc_usable_size` y `strxfrm_l`. El lector propio da u64 a todo retorno `size_t` en Android, así que esos últimos salen distintos (ninguno lo usa la stdlib). En glibc el retorno `__size_t` sigue a clang (stone).

#### Reserva de cabecera (X4)

Cuando ni el lector propio ni clang pueden leer una cabecera de sistema, el archivo que hace el `attach` puede tener una **reserva**: `xenolith_reserva/<cabecera>.ofs` en la carpeta de ese archivo, con `/` cambiado por `_` (`sys/wait.h` pasa a `sys_wait.h.ofs`). Con la reserva, el error del lector se convierte en el aviso `AVISO DE XENOLITH` (en stderr) y las declaraciones de la reserva ocupan su lugar. Sin reserva, el `attach` sigue con `ERRO DE XENOLITH`, como antes. La reserva tiene el formato de la caché (`extern vein` y `const`) y solo necesita los nombres que usa el módulo; el filtro por uso también vale para ella. La stdlib tiene reserva para `time.h`, `unistd.h`, `sys/wait.h`, `stdio.h`, `stdlib.h`, `string.h` y `dlfcn.h` en `ofs/stdlib/xenolith_reserva/`, generadas del clang del NDK y comprobadas contra el lector propio. Para probar el fallo: `OFS_XENOLITH_READER=clang OFS_XENOLITH_CLANG=/nao/existe/clang` (ver `ofs/tests/xenolith/run.sh`, secciones 13 y 14).

#### Android, host y la stdlib (X2 y migración)

- **Android:** con `OFSCC_TARGET=android`, la cabecera sale del **sysroot del NDK** (nunca de las cabeceras del host). El NDK se encuentra con `OFS_XENOLITH_NDK`, `ANDROID_NDK_HOME`, `ANDROID_NDK` o con el NDK más nuevo bajo `ANDROID_SDK`/`ANDROID_HOME`/`ANDROID_SDK_ROOT`/`~/Android/Sdk`, y el clang es el del propio NDK (salvo `OFS_XENOLITH_CLANG`). Sin NDK, el `attach` se detiene con `ERRO DE XENOLITH`. Cada destino tiene su propia clave de caché.
- **Lector propio:** lee las cabeceras de Linux x86_64, Linux aarch64 y Android aarch64 (ver Predefinidos). En otro host (macOS, Windows) lee el clang, con las cabeceras de ese host.
- **Tipos opacos y repeticiones:** un puntero a un tipo con nombre que el mapeador no conoce (como `FILE *` sin la forma desugarizada) pasa a `*stone`. Un parámetro de puntero a función (callback, como `ALooper_callbackFunc`) pasa a `stone` (la dirección, que se pasa con `fault_addr`); el retorno de puntero a función no entra. Una función declarada con `()` sin prototipo entra con cero parámetros, como en clang. La misma cabecera pedida por más de un `attach` del programa entra una sola vez, y las constantes que dos cabeceras traen (como `SOCK_STREAM`, de `sys/socket.h` y de `netdb.h`) también entran una sola vez.
- **Stdlib:** `tls` (`dlfcn.h`, `string.h`), `chrono` (`time.h`, `unistd.h`; el reloj de pared viene de `xen_wall_ns`, en la capa `xen_sys`), `random` (`unistd.h`, `time.h`), `process` (`unistd.h`, `sys/wait.h`, `stdio.h`, `stdlib.h`, `string.h`, `dlfcn.h`, `spawn.h`; en Android la variante `process_android.ofs` usa `fork` + `execvp` con `fcntl.h`, porque `posix_spawn` solo existe en bionic desde la API 28), `net` (`sys/socket.h`, `netinet/in.h`, `arpa/inet.h`, `netdb.h`, `unistd.h`, con `int` → `i32`; `htons` queda en OFS como `port_be`, porque es inline en bionic) y los módulos Android `android` (`android/native_activity.h`, `android/input.h`, `android/native_window.h`, `android/asset_manager.h`, `android/looper.h`, `android/choreographer.h`, `android/log.h`), `oal_android` (`android/configuration.h`, `sys/system_properties.h`), `audio_android` (`aaudio/AAudio.h`, `time.h`) y `android_http` (`stdio.h`), con el sysroot del NDK cuando `OFSCC_TARGET=android`. Ya no quedan a mano (el callback y los nombres `__` se leen ahora): `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` y `__system_property_get`; los envoltorios `_nombre` de la stdlib solo reenvían a ellas. `posix_spawn*` y `posix_spawn_file_actions_*` vienen de `spawn.h`. `inet_addr` sigue en xenolith (retorno `i32`, enmascarado en el uso). Fuera de xenolith: los módulos compartidos sin variante `_windows` (fs, json, sort, zip, png, wav, avi, gpu, sqlite...), porque Windows los compila hoy y el host no tiene cabeceras de Windows; X11, Wayland, EGL/GLES/Vulkan (por `dlopen`), Win32 y AppKit; y el runtime `-none`, que usa `net_none.ofs` (sin cabeceras). Con la reserva (arriba), `chrono`, `random`, `process`, `tls`, `net` y los módulos Android también compilan cuando no se puede leer ningún cabecero.

### Módulo C completo: `attach {xenolith:c:...}` (X3)

`attach {xenolith:c:lib.c}` traduce el archivo C en el momento de compilar, con la misma caché que X1 (la clave incluye el contenido y la fecha del `.c` y la versión del traductor). Las funciones del `.c` pasan a ser funciones OFS y se llaman como las demás. El `main` del `.c` no entra. La ruta es relativa a la carpeta del archivo que hace el attach.

```ofs
attach {xenolith:c:lib.c}

core main() {
    echo(fat(5));
}
```

Si el programa usa una función que el traductor no cubrió, la compilación se detiene con `ERRO DE XENOLITH` y el motivo. Las demás funciones siguen disponibles. Subconjunto y límites: `ofs translate` en `docs/es/TOOLS.md`.

**Mapeo de tipos** (C → OFS):

| C | OFS |
|---|---|
| `int`, `unsigned` | `i32`, `u32` (un retorno negativo sigue negativo) |
| `long`, `long long`, `size_t`, `ssize_t`, `ptrdiff_t`, `time_t`, `off_t`, `int64_t` | `stone` (`unsigned long` → `u64`) |
| `short`, `unsigned short`, `signed char`, `unsigned char` | `i16`, `u16`, `i8`, `u8` |
| `_Bool` | `u8` (C solo escribe el byte `al`; `bool` pasa a `u8`) |
| `float`, `double` | `flux` (f32), `crystal` (f64) |
| `char *`, `const char *` | `obsidian` |
| `void *` | `*stone` |
| puntero a función (parámetro) | `stone` (la dirección; pásala con `fault_addr`) |
| `FILE *`, puntero a `struct`/`union` | `*stone` (opaco, como los manejadores de la stdlib) |
| otro `T *` | `*T` (por ejemplo `int *` → `*i32`) |
| `uint8_t`…`uint64_t`, `int8_t`…`int32_t` | `u8`…`u64`, `i8`…`i32` |
| `enum` (tipo) | `i32` |
| enumeradores y `#define` numéricos (enteros y reales, con `( )`, `-`, hexadecimal, `<<` y nombres de otras macros) | `const NOMBRE: stone` o `const NOMBRE: crystal` |

En Windows (LLP64) `long` y `unsigned long` son `i32` y `u32`.

**No se mapea** (se omite; `OFS_VERBOSE=1` muestra el recuento): punteros a función en el **retorno**, `struct`/`union` por valor, `va_list`, `long double`, `char` como valor, funciones `static` o `inline`, nombres `__builtin...` y `__ofs...`, y nombres que son palabras del lenguaje (un nombre con `__` que es una función declarada, como `__errno_location`, sí entra). Las **variádicas** solo entran si están en la tabla del compilador (`printf`, `sprintf`, `snprintf`, `sscanf` y otras pocas), con la aridad fija de la tabla; `printf("%d", n)` funciona.

Aún no cubierto: `struct` por valor (un `monolith` con `layout(c)` en una fase posterior), y destinos cruzados que necesitan sysroot fuera de Android (pase las opciones con `OFS_XENOLITH_CFLAGS`; Android usa el sysroot del NDK por sí solo).

### Nombres indefinidos

Usar un nombre que no fue declarado (variable, global, constante) es **error de compilación**, en los dos modos, con el archivo y la línea reales y una sugerencia cuando hay un nombre parecido:

```
[ERRO SEMANTICO calc.ofs:5:12]: identificador indefinido 'contadr'
  voce quis dizer 'contador'?
```

Los globales de nivel superior pueden usarse en una `vein` antes de la línea que los declara. Un módulo verificado solo (`ofs check modulo.ofs`) no ve los nombres de quien lo adjunta: verifique el archivo principal. Los tipos incompatibles en una operación (`[AVISO DE TIPO]`) siguen siendo solo un aviso.

Llamar a una vein que no existe también es un error de compilación (antes pasaba y solo `llc`/`clang` se quejaba, señalando el `.ll` temporal):

```
[ERRO SEMANTICO app.ofs:5:23]: funcao 'a.nao_existe' nao existe
```

Si la vein existe fuera del namespace usado (por ejemplo un `rift vein`, que va a nivel de archivo), el mensaje lo dice: `'_c_labs' esta declarada fora do namespace: chame '_c_labs(...)' sem o prefixo`.

---

## 11. `extern vein` y `rift vein`

El **Rift** (la grieta) es la frontera por la que OFS alcanza las bibliotecas nativas del sistema (libc, libm, X11, JNI de Android, kernel32). `extern vein` y `rift vein` declaran una función que vive en una biblioteca nativa. No hay código C en OFS. (La convención de llamada del sistema se conoce técnicamente como ABI C; no involucra código C.)

### `extern vein`

```ofs
extern vein puts(s: rune) -> ingot
```

### `rift vein`

```ofs
rift vein ofs_window_create(title: rune, w: ingot, h: ingot) -> dull abi c
```

### Metadatos de enlace

```ofs
rift vein text_size(s: rune) -> ingot bind "strlen" abi c
```

### Dirección de función y llamada indirecta (`fault_addr`, `fault_call`)

**Nombres que LLVM conoce (`memcmp`, `memcpy`, `strlen`...).** Una `vein` del usuario con uno de estos nombres puede convertirse en llamada a biblioteca o en código en línea, incluso con `-fno-builtin` (LLVM reconoce el nombre). Por eso, de `memcmp` solo se garantiza el **signo** del resultado, como en C: la magnitud puede diferir entre la compilación nativa y `ofs run` (`ofs twin`). Ejemplo: con `a = 0x80` y `b = 0x01` y tamaño constante `1`, nativo da `127` y el intérprete da `1`; ambos son positivos.

La forma tipada de pasar una vein a C es el tipo de función (sección 4): declare el parámetro de la `rift vein` con la firma y pase el nombre de la vein, sin `abyss`:

```ofs
rift vein c_qsort(base: *ingot, n: ingot, size: ingot, cmp: vein(*ingot, *ingot) -> ingot) -> dull bind "qsort" abi c

core main() {
    fog v: Array<ingot> = [42, 7, 19];
    c_qsort(ofs_array_data(v), ofs_array_len(v), 8, crescente);   // crescente: abajo
}
```

El caso crudo sigue existiendo: obtener la dirección de una `vein` como `stone` y llamar a una dirección mediante la convención de llamada del sistema. Sirve para tablas de funciones nativas (JNI) y para código antiguo con el parámetro declarado como `stone` (`ANativeActivity`, `ALooper`, `AChoreographer`).

```ofs
rift vein c_qsort(base: *ingot, n: ingot, size: ingot, cmp: ingot) -> dull bind "qsort" abi c

vein crescente(a: *ingot, b: *ingot) -> ingot {
    fog x = 0;
    fog y = 0;
    fracture { x = *a; y = *b; }
    if (x < y) { return -1; }
    if (x > y) { return 1; }
    return 0;
}

core main() {
    fog buf = ofs_alloc(64);
    // ...llena 8 valores...
    abyss {
        c_qsort(buf, 8, 8, fault_addr(crescente));
        fog r = fault_call(fault_addr(crescente), buf, fault_step(buf, 1));
    }
}
```

- `fault_addr(nome)` → `stone`: dirección de la vein. Acepta `vein` del módulo, `ns.vein` y `extern`/`rift vein` (con `bind`, devuelve el símbolo nativo). En IR: `ptrtoint ptr @simbolo to i64`. `fault_addr(f)` con `f` valor de vein vale `f as stone`. Otra cosa es un error semántico.
- `fault_call(endereco, args...)` → `stone`: llamada indirecta mediante la convención de llamada del sistema (`inttoptr` + `call i64`). Argumentos enteros, punteros y `obsidian`; el retorno se lee como `i64` (las funciones `void` devuelven basura, ignórela). Sin `float`/`double`. Cuando el primer argumento tiene tipo de función (`fault_call(f, a, b)` con `f: vein(...)`), la firma se verifica (aridad y argumentos, como en `f(a, b)`) y la llamada es la tipada, con el retorno `R`.
- La vein usada como callback debe tener parámetros compatibles con la convención de llamada del sistema: `stone` para enteros (los enteros de 32 bits llegan con la parte superior indefinida; enmascárelos con `& 4294967295`) y `*stone` para punteros.
- En el intérprete (`ofs run`), `fault_addr` de un `extern`/`rift vein` devuelve la dirección nativa y `fault_addr` de una vein interpretada devuelve un trampolín nativo que reentra en el intérprete (el `qsort` de arriba funciona igual). Ver "En el intérprete (`ofs run`): el Rift".
- Prueba: `ofs/tests/runtime/test_fault_addr_qsort.ofs`.


Campos importantes:

- `bind "..."` define el símbolo nativo real
- `abi c` selecciona la convención de llamada del sistema
- `...` se acepta en una función variádica nativa

### En el intérprete (`ofs run`): el Rift

`ofs run` llama a las mismas funciones nativas de las bibliotecas del sistema que enlazaría la compilación nativa, sin código C y sin libffi:

- **Resolución al cargar.** Cada `extern vein`/`rift vein` llamada por el programa (o pasada a `fault_addr`) se convierte en una dirección con `dlsym(RTLD_DEFAULT, "símbolo")`, usando el `bind` cuando existe. Antes, el intérprete abre `libm` (la compilación enlaza `-lm`) y las bibliotecas de `OFS_FFI_LIBS` (`libfoo.so:/ruta/libbar.so`); si falta algún símbolo, prueba también `libX11`/`libXft` (`ofs build` enlaza ambas cuando existen). Un símbolo ausente da el mismo error del enlazador (`undefined reference to 'x'`) antes de ejecutar, con código de salida 1. Un símbolo ausente solo da error cuando se alcanza la llamada: el mismo `undefined reference to 'x'` del enlazador, con código de salida 1 (una rama que nunca se ejecuta no detiene el programa). Los símbolos `ofs_*` del propio runtime (como `ofs_alloc` y `ofs_free`) se pueden llamar sin `extern`, por el `dlsym` del binario.
- **Runtime OFS.** `ofscc` se enlaza con `-rdynamic`, así que `ofs_alloc`, `ofs_echo_color` etc. también se encuentran. Las veins definidas en `stdlib/runtime/*.ofs` (incluidas con `attach`) ejecutan la versión nativa enlazada en `ofscc`, como los builtins, cuando la firma cabe en el Rift; `OFS_RUN_RUNTIME=interp` lo desactiva.
- **Parámetro estrecho de extern.** Un entero pasado a un parámetro `u8`, `i8`, `i16`, `i32` o `u32` de `extern`/`rift` se convierte al tipo declarado (truncamiento o extensión), también literal y expresión (`su(200, -3)` con `i16`). Antes, la llamada salía con `i64` frente a la declaración.
- **Conversión.** `stone`, `bool`, enteros (`i8`..`u64`, ajustados al ancho y al signo), punteros y `obsidian` (el `char*` del propio valor) van como `i64`; `crystal` va en registro FP. El retorno sigue el tipo declarado: `char*` pasa a `obsidian` sin copia (como en nativo, donde `obsidian` es el puntero; `NULL` pasa a `null`), `*T` pasa a la dirección (puede volver a la función nativa, compararse con `null`, convertirse con `as` y desreferenciarse), `monolith` al bloque y `Array` al propio `ofs_array`.
- **Trampolines.** La llamada pasa por `__ofs_ffi_dispatch`, generada por `llvmgen` dentro de `ofscc`: un caso con el tipo LLVM exacto por clase de firma (hasta 4 argumentos con cualquier mezcla `stone`/`crystal` y retorno entero o `crystal`; hasta 12 solo enteros; variádicas con 1 a 3 fijos y hasta 4 extras). Fuera de eso, el camino genérico `__ofs_ffi_generic` acepta hasta 16 argumentos de cualquier clase: 6 enteros en los registros, 8 `crystal` en los registros de punto flotante y el resto en la pila, en orden; así cabe `printf` con más extras.
- **Variádicas** (`printf`, `snprintf`, `open`...): las que `llvmgen` conoce por nombre; los extras van en el tipo declarado (o en el del valor), con la convención correcta (`%al` en x86-64).
- `fault_addr(extern)` devuelve la dirección nativa y `fault_call(direccion, ...)` llama con los argumentos en el tipo del valor (como en nativo). `fault_step` suma sobre un puntero nativo.
- **Memoria cruda (F2).** El intérprete corre nativo, así que un puntero es una dirección real. `*p` y `*p = v` leen y escriben con el ancho del tipo apuntado (`u8`/`i8`/`u16`/`i16`/`u32`/`i32`/`u64`/`i64`/`stone`/`f32`/`f64`/`crystal`/`bool` (4 bytes)/`obsidian`/`*T`), con el tipo estático del `typeck` (el mismo que usa el `llvmgen`); los enteros estrechos quedan con signo extendido (`iN`) o ceros (`uN`), como en el nativo. Un `p` nulo falla como en el nativo (dirección 0). `fault_memcpy`/`fault_memset` usan `memcpy`/`memset` reales, de cualquier tamaño; `fault_step(p, i)` suma `i * sizeof(*p)` con el tipo estático de `p`.
- **`as`** sigue la regla del `llvmgen`: mismo tipo LLVM solo cambia el tipo; `ptrtoint`/`inttoptr` (incluido `obsidian`, que es el propio `char*`); `fptosi`; `sitofp` desde `iN`/`stone` y `uitofp` desde `uN` (`(255 as u8) as crystal` da 255.0); `fpext`/`fptrunc` (`f32` redondea); `trunc` si el origen es más ancho, si no `sext` desde `iN` y `zext` desde `uN`/`bool` (`(0 - 1) as i8 as stone` da -1). `forge x: u8 = 300` y `x = v` en un `u8`/`i32`/`f32` truncan como el `store` del nativo.
- **`&x`.** La dirección de una variable del intérprete es real: en el primer `&x` la variable pasa a vivir en un slot de memoria cruda de 8 bytes (la función nativa puede leerlo y escribirlo: `sscanf(s, "%d", &n)`, `strtol(s, &fin, 10)`, `modf(x, &entera)`), liberado cuando la variable sale de alcance, como la `alloca` del nativo. `&x` de un `monolith` es el propio bloque. Solo existe dirección de variable (el nativo tampoco tiene `&s.campo`/`&a[i]`: use `(&s) as stone + offset`); `&x` de una variable `Array` es un error claro.
- **`monolith` con layout del sistema.** Las instancias viven en memoria cruda con el layout de `llvmgen.struct_layout` (el mismo del código nativo: campos en orden, cada uno alineado a su propio tamaño, hasta 8; `bool` ocupa 4 bytes; `Array` y `monolith` anidado ocupan 8). `s` o `&s` pasado a una función nativa (`memcpy`, `qsort` de structs...) ve los mismos bytes que el build nativo. Como en el nativo, un `monolith` pasado a una vein es por referencia y `forge y: T = x`/`y = x` copian. Un campo `Array` guarda el array del intérprete (la función nativa no debe leerlo).
- **`Array` y strings.** Un `Array` pasado a una función nativa es el propio `ofs_array` nativo (cabecera `[data, len, cap, elem_size]` + datos) de la columna de valores del intérprete; la función nativa escribe los elementos en el lugar y la longitud se sincroniza a la vuelta. Elementos de un solo tipo (enteros/punteros, `crystal`, `bool`, `obsidian` o `monolith`); tipos mezclados son un error claro. Un `Array` devuelto por una función nativa usa el mismo bloque, sin copia. `obsidian` ya es el `char*`. Use `ofs_array_data(a)` para pasar solo los datos (ej.: `qsort`).
- **Callbacks nativos → OFS.** `fault_addr(vein)` de una vein interpretada liga la vein a uno de 16 trampolines nativos (`__ofs_cb_0`..`__ofs_cb_15`, generados por el `llvmgen` dentro del `ofscc`); la biblioteca llama al trampolín, que reentra en el intérprete, incluso dentro de una llamada nativa hecha por el propio programa (`qsort` dentro de `qsort`, `fault_call` de otro callback). La misma vein reutiliza su slot. Hasta 6 parámetros enteros, punteros, `obsidian`, `bool` o `monolith` (por puntero) y retorno entero/puntero. Un callback con `crystal`/`f32` (parámetro o retorno) usa otra tabla, `__ofs_cbx_0`..`__ofs_cbx_15`, que recibe también los registros de punto flotante (hasta 6 enteros y 8 `crystal`/`f32`; ola 4). Más de 16 veins distintas o parámetros más allá de esos límites dan un error claro con código 1 (use `ofs run --native`); en Windows x64 (registros por posición) el callback con `crystal`/`f32` sigue con error claro. El mismo trampolín sirve para un valor de vein pasado en un parámetro `vein(...)` (sección 4), y la cristalización usa los dos para volver a llamar veins interpretadas. `f32` en el Rift (parámetro y retorno, como `sqrtf`/`powf`) funciona en los dos modos.
- `fracture` y `abyss` no cambian la ejecución en los dos modos (el nativo genera el mismo código dentro de ellos); el `typeck` los exige para las operaciones de memoria cruda (ver sección 12, "Reglas"). Un `bedrock` que asigna memoria es también una arena (sección 12); en el intérprete, el `ofs_alloc` escrito en el bloque viene de la arena del runtime y lo que puede salir de ella se decide en compilación, igual que en el nativo. Las celdas y regiones del `bedrock` (stdlib) usan la memoria cruda de arriba.
- Pruebas: `ofs/tests/regress/ffi_*.ofs`, `ptr_widths.ofs`, `tests/parity/cases/` (`ptr_*`, `libc_*`, `monolith_memcpy`, `qsort_fault_addr`, `fault_call_basic`, `bedrock_block`).


### Dirección de la interoperabilidad

`extern vein` es la superficie actual del Rift, más adecuada para símbolos de runtime y bibliotecas nativas del sistema. El roadmap amplía esto a: fronteras con objetos y bibliotecas nativas, puentes hacia otros ecosistemas, embedding de Python y escapes de ensamblador específicos del destino. Esos ítems son roadmap, no recursos implementados hoy.

### Patrón híbrido

Es válido y recomendable mezclar alto y bajo nivel en el mismo archivo:

- lógica de negocio en `vein` comunes;
- llamada a bibliotecas nativas mediante el Rift (`rift vein`);
- trabajo cercano a la máquina en `bedrock`;
- almacenamiento explícito con `bedrock.ofs`.

---

### Declaraciones en conflicto

Dos declaraciones del **mismo símbolo C** (el `bind`, o el nombre cuando no hay `bind`) con firmas distintas son un error de compilación: el resultado sería indefinido, porque la tabla de externs es global. La firma es el tipo de cada parámetro y el retorno (después de los nombres temáticos). Las declaraciones idénticas repetidas siguen permitidas. En una función tipo `printf` solo se compara la parte fija de la firma.

```
[ERRO DE EXTERN app.ofs:4]: 'labs' declarada de novo com outra assinatura: (i32) -> stone aqui, (stone) -> stone em app.ofs:3:17
```

Un `attach {xenolith:...}` cuenta como declaración: si el programa también declara `puts` a mano con otro tipo, el mensaje apunta a la línea del `attach`.

**Migración (igual a la de los punteros).** Hasta **2027-03-16** es solo un aviso (`[AVISO DE EXTERN]`), y el programa compila. Con `OFS_STRICT_FAULT=1` ya es un error.

## 12. Bloques de bajo nivel

### `fracture`

Capa de bajo nivel más tipada.

### `abyss`

Capa cruda y sin restricciones.

### `fractal`

Capa especial vinculada a intent/efectos.

### `bedrock`

Vocabulario de OFS para memoria, regiones, lanes, packets e intrinsics `fault_*`. Como bloque, libera las operaciones de bajo nivel (F4) y, cuando el propio bloque asigna memoria, es una **arena** (abajo).

Ejemplo:

```ofs
attach {bedrock}

core main() {
    fog region = bedrock_region_new(4);
    bedrock_region_write(region, 0, 10);
    bedrock_region_write(region, 1, 20);
    echo(bedrock_region_read(region, 1));
    bedrock_region_drop(region);
}
```

### Arena `bedrock { }` (A5.3)

Un bloque `bedrock { ... }` (también `tectonic bedrock { }` y `bedrock vein f() { }`, que vuelve todo el cuerpo un bloque) en el que **el propio código del bloque asigna memoria** es una arena: todo lo que asigna viene de una región que se libera de una vez a la salida del bloque, en **cualquier** salida (fin, `return`, `shatter`/`erode`, `?`), después de los `seal`/`anchor` del bloque. Sigue liberando las operaciones de bajo nivel de la F4. Un `bedrock` que no asigna nada es solo el bloque de bajo nivel (el mismo código de antes).

```ofs
core main() {
    fog total = 0;
    fog ultimo = "";
    fog i = 0;
    while (i < 100000) {
        bedrock {
            fog partes: Array<rune> = [];
            ofs_array_push(partes, "k" + ofs_stone_to_obsidian(i));
            fog buf: *ingot = ofs_alloc(1024);
            fracture { *buf = ofs_str_len(partes[0]); }
            fracture { total = total + *buf; }
            ultimo = partes[0];          // el texto sale copiado
        }                               // toda la arena se libera aquí
        i++;
    }
    echo(total);
    echo(ultimo);
}
```

- **Qué viene de la arena:** lo que el código escrito en el bloque asigna: concatenación y conversiones a texto, `[...]` y el crecimiento de un `Array` creado en el bloque, `forge m: Monolith`, `ofs_alloc`/`ofs_realloc` y los builtins de texto y de `Array` del runtime. `ofs_free` de un bloque de la arena no hace nada (sale con la región). La arena es **léxica**: una vein llamada desde dentro del bloque asigna en el heap normal (el compilador apaga la arena durante la llamada), y un `Array` de fuera que crece dentro del bloque sigue en el heap. Un `bedrock` dentro de otro abre su propia arena, que se cierra antes que la de fuera.
- **Escape (regla):** un valor que puede estar en la arena y va fuera de ella se trata así: **el texto `obsidian` se copia al heap** automáticamente (solo si está de verdad en una arena viva); **`Array`, `monolith`, puntero y geode** son `[ERRO DE ARENA archivo:línea:col]` en compilación. "Fuera" es: `return` desde dentro del bloque, asignación a una variable declarada fuera del bloque (local, parámetro o global), campo o elemento de un objeto de fuera, `push`/`set` en un `Array` de fuera, argumento de una vein que guarda el parámetro (análisis por vein, la misma idea de la A6), de un valor de vein o de una función desconocida, y el runtime que guarda el puntero (título de la ventana). Copiar un `monolith` solo con campos numéricos a una variable de fuera vale (es una copia por valor). Las funciones C (`extern`/`rift`) no guardan los argumentos (convención del C); si una los guarda, asigne fuera del bedrock. Dentro de `abyss { }` el error no se da: el programador asume el riesgo.

```
[ERRO DE ARENA app.ofs:5:17]: valor alocado na arena do bedrock e guardado fora dele (a arena e liberada na saida do bloco)
  dica: aloque fora do bedrock o que precisa sair dele (so texto obsidian e copiado para fora automaticamente), ou use abyss { } para assumir o risco
```

- **En los dos modos:** la regla se decide en compilación (`ofscc/sediment.ofs`, después del `typeck`), igual para el nativo, el intérprete, la cristalización y la Fault Refract. En el nativo, `ofs_arena_open()` en la entrada y `ofs_arena_close()` como anchor sintético; el runtime (`stdlib/runtime/reservoir.ofs`) saca los bloques de trozos de 64 KB que se duplican (en cero como el `calloc`) y guarda el mayor para la próxima arena. En el intérprete, el `ofs_alloc` escrito en el bloque viene de la misma arena del runtime y el texto copiado afuera pasa por la misma función (`ofs_arena_lift`).
- **Medida** (bucle de 200 mil vueltas con 16 textos en un `Array`, un `monolith` y 1 KB de `ofs_alloc` por vuelta, nativo `-O2`): con `bedrock` 1,9 MB y 0,38 s; el mismo bucle en un bloque común (con `ofs_free` del buffer) 258 MB y 0,37 s.

#### Aviso de fuga

Un `forge p = ofs_alloc(n)` (o `malloc`, `calloc`, `realloc`, `ofs_realloc`) fuera de una arena cuyo puntero nunca llega a un `seal`/`anchor`, `ofs_free`, llamada (dueño), `return`, asignación, campo, `Array` o geode genera un aviso (no error) en stderr, en los dos modos; un `ofs_alloc(n)` suelto, con el resultado descartado, también. `OFS_LEAK_WARN=0` lo silencia.

```
[AVISO DE VAZAMENTO app.ofs:3:24]: 'p' recebe ofs_alloc e nunca chega a um seal/ofs_free, return ou dono (o bloco vaza)
  dica: libere com seal { ofs_free(p) } logo depois, devolva ou guarde o ponteiro, ou aloque dentro de bedrock { } (a arena libera ao sair); OFS_LEAK_WARN=0 silencia
```

Pruebas: `ofs/tests/regress/bedrock_arena.ofs`, `arena_memory.ofs` (20 mil vueltas de 64 KB con `ulimit -v` de 256 MB en los dos modos), `arena_err_*.ofs`, `leak_warn.ofs`.

### Alias `tectonic`

El parser acepta alias textuales como:

- `tectonic fracture`
- `tectonic abyss`
- `tectonic fractal`
- `tectonic safe`
- `tectonic unsafe`
- `tectonic bedrock`

### Reglas de `fracture`, `bedrock`, `tectonic` y `abyss` (F4)

El `typeck` exige un bloque de bajo nivel para las operaciones que tocan memoria cruda. La regla es la misma en `ofs build` y en `ofs run` (viene del `typeck`):

| Operación | `fracture` / `bedrock` / `tectonic` | `abyss` |
|---|---|---|
| `*p` (leer) y `*p = v` (escribir) | libera | libera |
| `&x` | libera | libera |
| `as` con puntero (`n as *u8`, `p as stone`, `s as *u8`, `p as *T`) | libera | libera |
| `fault_step`, `fault_memcpy`, `fault_memset` | libera | libera |
| `fault_call`, `fault_addr` | — | libera |
| `as` entre valor de vein y dirección (`f as stone`, `n as vein(...)`) | — | libera |

- La aritmética de direcciones pasa por estas operaciones: `p + 1` con puntero ya es `[ERRO DE TIPO]`; use `fault_step(p, n)` o `((p as stone) + n) as *T`, ambos dentro del bloque.
- Siguen libres fuera de bloque: llamar `extern`/`rift vein` (incluso con punteros como argumento o retorno, p. ej. `forge buf = ofs_alloc(64)`), comparar un puntero con `null`, guardar y pasar punteros, los intrínsecos de bits (`fault_count`, `fault_cut`, `fault_weave`...) y todo lo de valores de vein tipados (usar el nombre de una vein como valor, guardarlo, pasarlo a C en un parámetro `vein(...)`, llamar `f(x)`).
- `tectonic X` vale como `X` (`tectonic abyss { }` = `abyss`); `tectonic { }` solo vale como `fracture`. Los bloques anidados se suman: dentro de `abyss`, todo está liberado.
- Se puede marcar la vein entera: `fracture vein leer(p: *u8) -> stone { return *p }`, `abyss vein llamar(f: stone) -> stone { return fault_call(f) }` (también en `namespace` e `impl`). El cuerpo vale como el bloque. El código que debe compilar con un `ofscc` anterior a esta regla (el propio compilador, por la semilla, y el stdlib) usa un bloque `fracture { }` dentro de la vein, que todo compilador entiende.
- En el árbol el bloque es un `NK_BLOCK` con el nombre en `val` (`"fracture"`, `"abyss"`...); el `llvmgen` y el intérprete lo ejecutan como un bloque común (mismo IR).

**Migración.** Hasta el **2027-01-09**, una operación fuera de bloque es solo un aviso, en stderr (en `ofs run` el stdout es del programa), y el programa compila igual:

```
[AVISO DE FALHA app.ofs:12:15]: acesso por ponteiro '*p' (leitura ou escrita) fora de bloco de baixo nivel (libera: fracture, bedrock ou abyss)
  dica: fracture { forge v = *p; *p = v + 1 }  ou marque a vein: 'fracture vein f(...)'
[AVISO DE FALHA] 1 operacao(oes) de baixo nivel fora de bloco: viram erro em 2027-01-09; OFS_STRICT_FAULT=1 ja trata como erro
```

Con `OFS_STRICT_FAULT=1` (el modo de las pruebas del repositorio) la misma línea pasa a `[ERRO DE FALHA archivo:línea:col]` y la compilación se detiene con código 1. A partir del 2027-01-09 el modo estricto será el predeterminado. El stdlib, el runtime, el compilador, las herramientas, los ejemplos y las pruebas ya compilan sin ningún aviso.

```ofs
core main() {
    fog x: ingot = 10;

    fracture {
        shard p: *ingot = &x;   // p apunta a x
        *p = 42;
    }

    echo(x);  // imprime 42
}
```

Pruebas: `ofs/tests/regress/fault_blocks.ofs`, `fault_err_*.ofs`, `fault_warn_default.ofs`.

### Intrínsecos `fault_*`

Los de bits valen en cualquier lugar; `fault_step`, `fault_memcpy` y `fault_memset` piden `fracture`/`bedrock`/`abyss`, y `fault_addr`/`fault_call` piden `abyss` (tabla de arriba):

- `fault_count(stone)` → conteo de bits 1 (popcount)
- `fault_fence()` → barrera de memoria
- `fault_prefetch(*stone)` → precarga de memoria para el destino del puntero
- `fault_trap()` → trampa (trap) de la máquina
- `fault_lead(stone)` → ceros a la izquierda
- `fault_trail(stone)` → ceros a la derecha
- `fault_swap(stone)` → intercambio de bytes
- `fault_spin_left(stone, stone)` / `fault_spin_right(stone, stone)` → rotación de bits
- `fault_step(*stone, stone)` → avance de puntero tipado, en elementos
- `fault_addr(vein)` → dirección de la `vein` como `stone` (ver sección 11)
- `fault_call(endereco, args...)` → llamada indirecta mediante la convención de llamada del sistema (ver sección 11)
- `fault_cut(value, shift, width)` → extrae un campo de bits
- `fault_patch(base, shift, width, insert)` → reemplaza un campo de bits
- `fault_weave(mask, left, right)` → mezcla bits de `left` y `right` según `mask`
- `fault_unreachable()` → marca el camino como inalcanzable (genera `llvm.trap` + `unreachable`)
- `fault_memcpy(dst, src, len)` → copia de memoria en bloque (`llvm.memcpy`); `dst` y `src` son punteros
- `fault_memset(dst, val, len)` → relleno de memoria con el byte `val` (`llvm.memset`); `dst` es puntero
- `fault_vload(p)` / `fault_vstore(p, v)` → `*p` y `*p = v` **volátiles** (`load volatile`/`store volatile`): el optimizador no fusiona ni elimina el acceso. Para registros de hardware (MMIO). Mismas reglas de bloque y de tipo que `*p`; en el intérprete, igual que `*p`

Semántica exacta (igual en el build nativo y en el intérprete `ofs run`):

- Todo en 64 bits, complemento a 2: `fault_count(-1)` = 64; `fault_lead(0)` = `fault_trail(0)` = 64; `fault_lead(-1)` = 0.
- `fault_spin_left`/`fault_spin_right`: rotación de 64 bits (`llvm.fshl`/`llvm.fshr`); la distancia se toma módulo 64 (`fault_spin_right(6, 65)` = 3).
- `fault_weave(mask, left, right)` = `(left & mask) | (right & ~mask)`: el bit viene de `left` donde `mask` tiene 1 y de `right` donde tiene 0.
- `fault_trap()` y `fault_unreachable()` terminan el proceso con SIGILL (el intérprete hace lo mismo con `raise(SIGILL)`).
- `fault_fence()`/`fault_prefetch()` no hacen nada en el intérprete.
- En el intérprete los punteros son direcciones reales: `fault_memcpy`/`fault_memset` copian/rellenan cualquier tamaño, y `fault_step`, `fault_addr` y `fault_call` funcionan como en nativo (ver "En el intérprete (`ofs run`): el Rift").
- Prueba: `ofs/tests/regress/fault_intrinsics.ofs`.

Estos intrínsecos cubren operaciones que el ensamblador ya tiene y le dan a OFS un vocabulario propio, orientado a la máquina.

### Atómicos (`fault_atomic_*`)

Dentro de `fracture` (o `abyss`), sobre un puntero a `stone` (64 bits), con orden `seq_cst`:

- `fault_atomic_load(p)`: lee el valor.
- `fault_atomic_store(p, v)`: escribe el valor.
- `fault_atomic_add(p, v)`: suma y devuelve el valor anterior.
- `fault_atomic_cas(p, esperado, nuevo)`: intercambia si el valor es `esperado`; devuelve `true` si lo intercambió.

En `ofs run` son lecturas y escrituras normales, porque el intérprete ejecuta un solo hilo.

### `quartz`: ensamblador en línea

`quartz` emite ensamblador directamente en el LLVM IR, con efecto secundario (`sideeffect`) por defecto. Solo se permite en `abyss { ... }` o `abyss vein`; `fracture` y `bedrock` solos no autorizan ensamblador. `asm` sigue siendo el comando CLI `ofs asm`, que genera un archivo `.s`.

```ofs
abyss vein somar(a: ingot, b: ingot) -> ingot {
    fog total: ingot = 0;
    quartz {
        "movq $1, $0"
        "addq $2, $0"
        in "r" a
        in "r" b
    } -> total "=&r"
    return total;
}

core main() {
    echo(somar(20, 22)); // 42 (x86-64)
}
```

- Sin salida: `quartz { "nop" }`. Con salida: `quartz { ... } -> variable "=r"`; declare antes la variable escalar. La restricción de salida es opcional (`=r` por defecto) y va en la misma línea que el destino. `+r` lee y escribe el destino; `=&r` marca una salida anticipada, que no puede compartir el registro de una entrada.
- Entradas: `in "r" expresion`, `in "{rdi}" expresion` o `in "m" variable` (memoria de una variable escalar). Una única salida escalar puede vincularse a un registro. `$0` es la salida, cuando existe; las entradas siguientes son `$1`, `$2`, etc. Sin salida, la primera entrada es `$0`.
- Clobbers: ponga `melt "rdx" "memory"` después de las instrucciones y entradas para declarar los registros y la memoria modificados. LLVM no descubre esos efectos por el texto; declare todos los efectos adicionales.
- El dialecto por defecto es AT&T; `quartz att { ... }` es explícito y `quartz intel { ... }` selecciona Intel. Un `$` literal se escribe `$$`: `"shlq $$32, %rdx"`.
- El texto es específico de la arquitectura. `OFSCC_TARGET` selecciona el destino, pero no traduce instrucciones x86-64 a AArch64/Android. Use ensamblador apropiado para el destino.
- En `ofs build`, LLVM compila el fragmento. En `ofs run`, la vein que contiene `quartz` se carga como código nativo en el mismo proceso; vea [Modelo de ejecución](COMPILED_LANGUAGE.md).

### Edición en vivo: `ofs refract` (Fault Refract)

`ofs refract app.ofs` ejecuta el programa interpretado y, mientras está abierto, cambia las veins que usted edita y guarda. La unidad de cambio es la **vein**:

- El cambio ocurre **entre llamadas**: la próxima llamada de la vein usa la versión nueva. Un **bucle** en ejecución en una vein editada (incluido el `while` del `main`) cambia en el próximo encabezado (**OSR**, ola 4): el bucle nuevo continúa con las variables locales como están, y el resto de la vein después de él también es el nuevo; una variable nueva antes del bucle recibe el valor inicial en el momento del cambio. Si una variable antes del bucle cambió de tipo (o el bucle está dentro de `cycle`/`match`/`bedrock`), el bucle termina en la versión antigua y la nueva vale en la próxima llamada. Fuera de un bucle, la llamada en ejecución termina en la versión antigua.
- El **estado** continúa: los globales existentes mantienen su valor (el inicializador no se ejecuta de nuevo), y los arrays y objetos vivos no cambian. Un global nuevo se crea con el valor inicial.
- Una vein **cristalizada** (nativa) o con `quartz` se recompila en un `.so` nuevo, junto con las veins nativas que la llaman; la versión nueva corre interpretada hasta que el `.so` esté listo (las que tienen `quartz`, que no corren interpretadas, se compilan antes del cambio).
- El programa nuevo completo se verifica antes (sintaxis y tipos): con un error, nada cambia.
- Una **firma compatible** cambia incluso con la vein en uso: parámetro nuevo al final con valor por defecto; retorno igual, que era `void`, entero estrecho donde era `stone`, `f32` donde era `crystal`.
- **Un `monolith` con instancias vivas migra**: un campo nuevo recibe el valor por defecto del tipo, un campo eliminado desaparece, el orden puede cambiar y un campo numérico puede cambiar de tipo (el valor se convierte). Las instancias se reescriben en el lugar.
- **Necesitan reinicio** (el cambio se rechaza y el programa sigue con la versión antigua): cambiar la firma de forma incompatible en una vein que una vein en ejecución todavía llama, o de una vein entregada a C como callback o usada como valor; eliminar una vein que algo en ejecución todavía llama; cambiar un campo de `monolith` vivo a un tipo que no convierte (p. ej. `stone` → `obsidian`) o hacer crecer el `monolith` más de 64 bytes; cambiar el tipo de un global; cambiar un `extern`; eliminar o reordenar variantes de `strata` (agregar al final sí se puede).

Ejemplo: `ofs/examples/refract_demo.ofs`. Comando, mensajes y variables: [TOOLS.md](TOOLS.md). Mecanismo: [COMPILER_ARCHITECTURE.md](COMPILER_ARCHITECTURE.md).

### Estrato y permisos por módulo (`stratum`, `claim`, `caprock`)

Seguridad gradual (Idea 4) y permisos por módulo (A5.4), en una sola regla. Cada archivo (el principal y cada `attach`) es un **módulo** y declara arriba, antes del código (comentarios, líneas en blanco y `attach` pueden ir antes o entre estas líneas), **cuánto** bajo nivel usa y **cuál**:

```ofs
// io_crudo.ofs
stratum fault          // opcional: fault es el predeterminado
claim rift, abyss      // lo que usa el módulo

extern vein getenv(name: rune) -> rune
```

| Estrato | Bajo nivel | Bloques | `claim` |
|---|---|---|---|
| `stratum crust` | ninguno: `*p`, `&x`, `as` con puntero, `fault_*` de memoria, `extern`/`rift vein`, `quartz` son `[ERRO DE ESTRATO]` | `fracture`/`tectonic`/`abyss` son error; `bedrock` vale solo como arena (no libera punteros) | ninguno (`claim` en un archivo `crust` es error) |
| `stratum fault` (predeterminado) | solo dentro del bloque que lo libera (regla de la F4, tabla de arriba) | como en la F4 | pide lo que usa |
| `stratum abyss` | en cualquier parte del archivo, sin bloque | opcionales | vale como `claim rift, abyss, quartz` |

| Permiso | Libera | Ejemplo |
|---|---|---|
| `claim rift` | declarar `extern vein` y `rift vein` (convención de llamada del sistema, `abi c`) | `extern vein fopen(...)` |
| `claim abyss` | bloque `abyss { }` y `abyss vein` | `abyss { forge r = fault_call(f) }` |
| `claim quartz` | `quartz { }` (que sigue exigiendo `abyss`, así que va junto con `claim abyss`) | `claim abyss, quartz` |
| `claim magma` | llamar a `magma.cast` (compilar y cargar código en ejecución; Idea 5). Sin él siempre es error | `claim magma` |

- `fracture`/`bedrock`/`tectonic` no piden claim: el estrato `fault` ya los acepta; el estrato `crust` los rechaza.
- `extern`/`rift vein` de un símbolo del runtime de OFS (nombre que empieza con `ofs_`, p. ej. `ofs_str_len`) no pide `claim rift`: es el propio lenguaje, no código C de afuera.
- **Quien adjunta ve lo que pide el módulo:** `ofs check` lista, por módulo, el estrato y los claims (`[usa sem claim: ...]` y `[claim sem uso: ...]` cuando no coinciden), y `ofs doc` muestra sellos `stratum`/`claim`/`caprock` en la página del módulo.
- **El principal restringe a los adjuntos** con `caprock` (solo en el programa principal; en un módulo es error): `caprock rift, abyss` deja que los adjuntos pidan como máximo eso; `caprock crust` no deja pedir nada. Un adjunto que pide, usa o es `stratum abyss` más allá del caprock es `[ERRO DE PERMISSAO principal:línea]` (siempre error: el caprock es opcional). El runtime (`stdlib/runtime/`) queda fuera del caprock; el propio principal también (sus claims valen para él).
- Relación con los bloques: el estrato dice **dónde** puede aparecer el bajo nivel (en ningún lugar / en bloques / en cualquier lugar), los bloques marcan **el tramo** y el claim dice **qué** poder usa el módulo y es lo que ve quien adjunta. `abyss` nombra el bloque, el permiso y el estrato más profundo: el bloque libera un tramo, `claim abyss` autoriza al módulo a tener ese bloque, `stratum abyss` hace del archivo entero un bloque.
- Forma de comentario: `//! claim rift` (y `//! stratum ...`) significa lo mismo. Es para código que también debe compilar con un `ofscc` anterior a la ola 5: el propio compilador (`ofs/ofscc/`), por la semilla `ofs/dist/ofscc`.
- El driver lee estas líneas como texto (como el `attach`) y no las pasa al lexer; una directiva después del código, una palabra desconocida (`claim lava`) o un `stratum` repetido son `[ERRO DE ESTRATO archivo:línea]`.

**Migración (igual que la F4).** Hasta el **2027-03-16**, el uso sin el claim es solo un aviso en stderr, un mensaje por módulo y permiso, y el programa compila igual:

```
[AVISO DE PERMISSAO app.ofs:3:17]: 'extern vein labs' sem 'claim rift' no topo do arquivo
  dica: acrescente a linha 'claim rift' no topo de app.ofs (quem anexa o modulo ve o que ele pede no ofs check)
[AVISO DE PERMISSAO] 1 uso(s) de baixo nivel sem 'claim' no topo do modulo: viram erro em 2027-03-16; OFS_STRICT_FAULT=1 ja trata como erro
```

Con `OFS_STRICT_FAULT=1` (la misma llave de la F4, modo de las pruebas del repositorio) pasa a `[ERRO DE PERMISSAO archivo:línea:col]`. Las violaciones de estrato (`crust`) y de `caprock` son siempre error, porque solo valen para quien las declara. El stdlib, el runtime, el compilador, las herramientas, los ejemplos y las pruebas del repositorio ya declaran lo que usan y pasan el modo estricto. Pruebas: `ofs/tests/regress/stratum_*.ofs`, `claim_*.ofs` y `stratum_mods/`.

### Compilar y cargar OFS en ejecución: `magma.cast` (Idea 5)

Un programa (en `ofs run` **y** en el binario de `ofs build`) compila un **mod** escrito en OFS mientras se ejecuta y llama a sus veins: plugins, scripts de juego, mods. El mod es un archivo OFS solo con veins (sin `core main`; el `attach` del stdlib vale). Módulo del stdlib: `attach {magma}`.

```ofs
attach {magma}
claim magma                       // cargar código en ejecución es un permiso

core main() {
    fog m = magma.cast("mods/forja.ofs");      // ruta, o el propio fuente (texto con \n)
    if (!magma.cooled(m)) {
        echo(magma.crack(m));                    // el mensaje del compilador; el programa sigue
        return;
    }
    fog forjar: vein(ingot) -> ingot = magma.vent(m, "forjar");
    echo(forjar(10));
    fog erro: vein(crystal) -> ingot = magma.vent(m, "forjar");
    if (erro == null) { echo(magma.crack(m)); }  // firma del mod distinta de la pedida
    magma.release(m);
}
```

- `magma.cast(fuente)` → handle `stone` (siempre ≥ 1). Un `fuente` con salto de línea es el propio código; si no, es la ruta del archivo. Los errores (sintaxis, tipo, permiso, carga) no tumban el programa: `magma.cooled(m)` es `false` y `magma.crack(m)` trae el mensaje del compilador.
- `magma.vent(m, "nombre")` → valor de vein **tipado** (F6): el tipo del lugar donde se guarda (`forge f: vein(T) -> R = ...`, `=`, argumento, `return`) es la firma pedida, comprobada en ejecución contra la declarada en el mod. Si no coincide o la vein no existe: `null` y el motivo en `magma.crack(m)`. Sin tipo de destino es `[ERRO DE TIPO]`.
- `magma.veins(m)` lista `nombre: firma`; `magma.release(m)` deja de entregar veins (el código **queda cargado**, misma cautela de la onda 4 de la Refract); `magma.caprock("crust")` es el techo de los próximos mods.
- **Globales:** el mod no ve los globales del programa ni al revés; la comunicación es por argumentos, retornos y valores de vein. El mismo fuente da el mismo `.so` y el mismo módulo; el mod editado es otro `.so` y la versión vieja sigue valiendo.
- **Seguridad:** `magma.cast` pide `claim magma` en el encabezado (siempre error, sin migración); en `stratum crust` es `[ERRO DE ESTRATO]`; `stratum abyss` vale como `claim magma`; un `caprock` sin `magma` impide anexar el módulo. El mod se compila en modo estricto y con el techo de `magma.caprock`.
La CLI usa una caché temporal por ejecución de `ofs run` y `ofs refract` salvo que defina `OFS_MAGMA_CACHE`. Las rutas persistentes indicadas abajo también se aplican a ejecutables iniciados fuera de la CLI.

- **Cómo funciona:** el `ofscc` compila el mod en un proceso aparte (`OFSCC_MODE=cast`: IR + manifiesto `@__magma_manifest`), clang genera el `.so` (`-shared -fPIC -O2 -Wl,-Bsymbolic`) en una caché por hash del IR (`OFS_MAGMA_CACHE` o `~/.cache/ofs/magma`) y se abre con `dlopen`. El mod usa el runtime del programa: `ofs run` ya está enlazado con `-rdynamic` y `ofs build` enlaza con `--export-dynamic` a quien usa `magma.cast`. Compilador: `OFS_MAGMA_OFSCC`, el propio `ofscc` en `ofs run`, o el instalado (como lo encuentra el wrapper); clang: `OFS_MAGMA_CC`. Linux y macOS.
- Ejemplo: `ofs/examples/magma_cast_demo.ofs`. Pruebas: `ofs/tests/regress/magma/` y `magma_err_*.ofs`.

---

## 13. Biblioteca estándar y paquetes

Módulos y paquetes relevantes que ya están presentes en el proyecto:

- `fs`
- `net`
- `http`
- `odl`
- `oes`
- `oll`
- `canvas`
- `core`
- `fmt`
- `io`
- `math`
- `string`
- `rift`
- `bedrock`
- `bedrock-packet`
- `memory-modes`
- `terminal-colors`
- `test-lib`
- `webserver`
- `window`

El módulo `fs` expone:

- `fs.exists(path: obsidian) -> bool`
- `fs.size(path: obsidian) -> stone`
- `fs.read(path: obsidian) -> obsidian`
- `fs.write(path: obsidian, content: obsidian) -> bool`
- `fs.append(path: obsidian, content: obsidian) -> bool`

El módulo `net` expone:

- `net.tcp_connect(host: obsidian, port: stone) -> stone`
- `net.tcp_send(fd: stone, data: obsidian) -> stone`
- `net.tcp_recv(fd: stone, max_len: stone) -> obsidian`
- `net.tcp_close(fd: stone) -> void`
- `net.tcp_listen(port: stone, backlog: stone) -> stone`
- `net.tcp_accept(server_fd: stone) -> stone`

El módulo `http` expone:

- `http.get(ip: obsidian, port: stone, host: obsidian, path: obsidian) -> HttpResponse`
- `http.parse_status_code(response_text: obsidian) -> stone`
- `http.extract_body(response_text: obsidian) -> obsidian`

El módulo `odl` expone constructores de HTML: cada función devuelve el fragmento como `obsidian`, y los fragmentos se anidan pasando uno como `children` del otro. El HTML es solo el artefacto generado; el fuente sigue en OFS.

- `odl.attr(name: obsidian, value: obsidian) -> obsidian`
- `odl.empty_attrs() -> obsidian`
- `odl.tag(name: obsidian, attrs: obsidian, children: obsidian) -> obsidian`
- `odl.void_tag(name: obsidian, attrs: obsidian) -> obsidian`
- `odl.text(value: obsidian) -> obsidian`
- `odl.document(lang: obsidian, title: obsidian, description: obsidian, head_extra: obsidian, body: obsidian) -> obsidian`
- `odl.css(href: obsidian) -> obsidian`
- `odl.icon(href: obsidian) -> obsidian`
- `odl.script(src: obsidian) -> obsidian`
- `odl.script_module(src: obsidian) -> obsidian`
- `odl.meta(name: obsidian, content: obsidian) -> obsidian`
- `odl.component(name: obsidian, class_name: obsidian, children: obsidian) -> obsidian`
- `odl.div(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.section(id: obsidian, class_name: obsidian, children: obsidian) -> obsidian`
- `odl.article(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.nav(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.header(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.main(id: obsidian, children: obsidian) -> obsidian`
- `odl.footer(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.a(class_name: obsidian, href: obsidian, children: obsidian) -> obsidian`
- `odl.img(src: obsidian, alt: obsidian) -> obsidian`
- `odl.p(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.h1(children: obsidian) -> obsidian`
- `odl.h2(children: obsidian) -> obsidian`
- `odl.h3(children: obsidian) -> obsidian`
- `odl.strong(children: obsidian) -> obsidian`
- `odl.span(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.ul(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.ol(class_name: obsidian, children: obsidian) -> obsidian`
- `odl.li(children: obsidian) -> obsidian`
- `odl.form(action: obsidian, method: obsidian, children: obsidian) -> obsidian`
- `odl.label(for_id: obsidian, children: obsidian) -> obsidian`
- `odl.input(input_type: obsidian, name: obsidian, value: obsidian) -> obsidian`
- `odl.button(button_type: obsidian, class_name: obsidian, children: obsidian) -> obsidian`
- `odl.code_block(children: obsidian) -> obsidian`
- `odl.table(head: obsidian, body: obsidian) -> obsidian`
- `odl.table_id(id: obsidian, head: obsidian, body: obsidian) -> obsidian`

El módulo `oes` expone constructores de CSS, en el mismo estilo: cada función devuelve el texto de la regla o declaración.

- `oes.prop(name: obsidian, value: obsidian) -> obsidian`
- `oes.rule(selector: obsidian, body: obsidian) -> obsidian`
- `oes.media(query: obsidian, body: obsidian) -> obsidian`
- `oes.supports(query: obsidian, body: obsidian) -> obsidian`
- `oes.layer(name: obsidian, body: obsidian) -> obsidian`
- `oes.font_face(body: obsidian) -> obsidian`
- `oes.keyframes(name: obsidian, frames: obsidian) -> obsidian`
- `oes.frame(step: obsidian, body: obsidian) -> obsidian`
- `oes.var(name: obsidian, value: obsidian) -> obsidian`
- `oes.use(name: obsidian) -> obsidian`
- `oes.transition(property: obsidian, duration: obsidian, easing: obsidian) -> obsidian`
- `oes.animation(name: obsidian, duration: obsidian, easing: obsidian) -> obsidian`

```ofs
attach {odl}
attach {oes}

fog corpo = odl.section("inicio", "hero", odl.h1("OFS") + odl.p("lead", "Uma linguagem só."));
fog estilo = oes.rule(".hero", oes.prop("padding", "2rem") + oes.prop("color", oes.use("texto")));
```

El módulo `oll` expone:

- `oll.parse(src: obsidian) -> stone`
- `oll.load(path: obsidian) -> stone`
- `oll.node_count() -> stone`
- `oll.get_node(id: stone) -> OllNode`
- `oll.set_node(id: stone, n: OllNode) -> void`
- `oll.find_by_name(name: obsidian) -> stone`
- `oll.compute_layout(root_id: stone) -> void`
- `oll.render(cv: Canvas) -> void`
- `oll.hit_test(x: stone, y: stone) -> stone`
- `oll.click(id: stone) -> obsidian`
- `oll.reset() -> void`

El módulo `canvas` expone:

- `canvas.create(w: stone, h: stone) -> Canvas`
- `canvas.destroy(cv: Canvas) -> void`
- `canvas.clear(cv: Canvas, color: stone) -> void`
- `canvas.set_pixel(cv: Canvas, x: stone, y: stone, color: stone) -> void`
- `canvas.get_pixel(cv: Canvas, x: stone, y: stone) -> stone`
- `canvas.fill_rect(cv: Canvas, x: stone, y: stone, w: stone, h: stone, color: stone) -> void`
- `canvas.draw_rect(cv: Canvas, x: stone, y: stone, w: stone, h: stone, color: stone) -> void`
- `canvas.draw_char(cv: Canvas, x: stone, y: stone, ch: stone, color: stone) -> void`
- `canvas.draw_text(cv: Canvas, x: stone, y: stone, text: obsidian, color: stone) -> void`
- `canvas.save_ppm(cv: Canvas, path: obsidian) -> bool`
- `canvas.present(cv: Canvas) -> void`

El módulo `window` expone:

- `window.create`
- `window.destroy`
- `window.present`
- `window.poll`
- `window.is_open`
- `window.width`
- `window.height`
- `window.set_title`
- `input.mouse_x`
- `input.mouse_y`
- `input.is_down`
- `input.key`

### Módulos de la biblioteca estándar

| Nombre | Descripción |
|---|---|
| `core` | Auxiliares de matemática, predicados, factorial, Fibonacci |
| `math` | Primos, utilidades de dígitos, inversión de números |
| `string` | Utilidades de cadenas: repeat, starts_with, is_empty |
| `io` | etch, etch_stone, etch_crystal, prompt, print_separator, print_header |
| `webserver` | Constructor de respuesta HTTP, tipos MIME, auxiliares de log |
| `bedrock` | Celdas, regiones y auxiliares de campos de bits en el heap |
| `bedrock-packet` | Auxiliares de layout de paquete sobre regiones `bedrock` |
| `rift` | Wrappers del Rift (auxiliares de biblioteca nativa) |
| `terminal-colors` | Salida de colores ANSI en la terminal |
| `memory-modes` | Documentación y auxiliares de los modos fracture/abyss/fractal |
| `test-lib` | Utilidades de pruebas unitarias |

### Funciones matemáticas (`stdlib/core.ofs`)

```ofs
vein abs(x: ingot) -> ingot
vein max(a: ingot, b: ingot) -> ingot
vein min(a: ingot, b: ingot) -> ingot
vein clamp(val: ingot, lo: ingot, hi: ingot) -> ingot
```

### Auxiliares de `bedrock.ofs`

- Celdas: `bedrock_cell_new`, `bedrock_cell_read`, `bedrock_cell_write`, `bedrock_cell_add`, `bedrock_cell_sub`, `bedrock_cell_drop`.
- Regiones: `bedrock_region_new`, `bedrock_region_read`, `bedrock_region_write`, `bedrock_region_add`, `bedrock_region_drop`, `bedrock_prefetch`.
- Vistas: `bedrock_view_at`, `bedrock_view_read`, `bedrock_view_write`.
- Campos y lanes: `bedrock_field_cut`, `bedrock_field_patch`, `bedrock_lane8_get/set`, `bedrock_lane16_le/be_get/set`, `bedrock_lane32_le/be_get/set`.
- Barrera: `bedrock_barrier`.

La finalidad de este módulo no es imitar APIs de otro lenguaje, sino hacer que la programación de bajo nivel crezca en el vocabulario propio de OFS. Los auxiliares de lanes dan una superficie con endianness para ventanas de bits orientadas a ABI, sin exigir desplazamientos manuales.

### Auxiliares de `rift.ofs` y `bedrock_packet.ofs`

- `rift.ofs`: `rift_text_size`, `rift_line`, `rift_banner`, `rift_report_line`. Permite consumir bibliotecas nativas del sistema mediante APIs en OFS.
- `bedrock_packet.ofs`: `bedrock_packet_store`, `bedrock_packet_header`, `bedrock_packet_payload`, `bedrock_packet_opcode`, `bedrock_packet_lane`, `bedrock_packet_opcode_be16`, `bedrock_packet_tail_le16`, `bedrock_packet_set_opcode`, `bedrock_packet_set_lane`. Vistas de encabezado y payload sobre regiones `bedrock`.

### Runtime nativo OFS (Stack Magma)

La implementación principal del runtime y de la biblioteca estándar está escrita en OFS (`stdlib/runtime/`), sin runtime en otro lenguaje:

| Subsistema | Módulo | Responsabilidad |
|---|---|---|
| **Magma** | `magma.ofs` | Bootstrap y orquestación de la ejecución del runtime nativo |
| **Reservoir** | `reservoir.ofs` | Asignación y gestión de memoria (`ofs_alloc`, `ofs_free`) |
| **Facet** | `facet.ofs` | Texto y conversión numérica (`ofs_str_*`, `ofs_*_to_*`) |
| **Matrix** | `matrix.ofs` | Colecciones dinámicas y vectores (`ofs_array_*`) |
| **Outlet** | `outlet.ofs` | Entrada y salida de la terminal (`echo_*`, colores ANSI, formato) |
| **Foundation** | `foundation.ofs` | Sistema operativo y entorno (`ofs_getenv`, `ofs_mod`, `ofs_exit`) |
| **Pulse** | `pulse.ofs` | Reloj monotónico de alta precisión y temporizadores (`now_ms`, `sleep_ms`) |
| **Frame** | `frame.ofs` | Gestión de ventanas y superficies nativas |
| **Impulse** | `impulse.ofs` | Eventos de entrada: ratón y teclado |
| **Prism** | `prism.ofs` | Rasterización 2D de píxeles, geometría y superficies |

Todas las primitivas de runtime son compiladas por `ofscc` directamente a LLVM IR nativo.

---

## 14. Comandos del compilador

### Compilador principal (`ofs`)

```bash
ofs run arquivo.ofs
ofs build arquivo.ofs -o app
ofs check arquivo.ofs
ofs clean
ofs tokens arquivo.ofs
ofs ast arquivo.ofs
ofs ir arquivo.ofs
ofs asm arquivo.ofs
```

### Compilador self-hosted (`ofscc`) en el estado actual

`ofscc` ya admite optimización y modos de inspección mediante un puente de variables de entorno:

Variables:

- `OFSCC_INPUT`
- `OFSCC_OUTPUT`
- `OFSCC_C_OUT`
- `OFSCC_OPT` (`-O0`, `-O2`, `-O3`)
- `OFSCC_MODE` (`check`, `tokens`, `ast`)

Ejemplo:

```bash
export OFSCC_INPUT=programa.ofs
export OFSCC_OUTPUT=programa
export OFSCC_OPT=-O3
./ofscc_v1
```

```bash
ofs arquivo.ofs
ofs run arquivo.ofs
ofs build arquivo.ofs -o app
ofs check arquivo.ofs
ofs tokens arquivo.ofs
ofs ast arquivo.ofs
ofs ir arquivo.ofs
ofs asm arquivo.ofs
ofs version
ofs update
```

Paquetes:

```bash
uncover fmt
infuse fmt
infuse {fmt:stable}
reinfuse fmt
```
