# Obsidian Fault Script — Language Reference

Practical reference for the language currently supported by the OFS compiler.

---

## Table of Contents

1. Program structure
2. Types
3. Variables and constants
4. Functions and intents
5. `monolith`, `impl` and layouts
6. `namespace`
7. Arrays and collections
8. Control flow
9. Operators and casts
10. `attach`
11. `extern vein` and `rift vein`
12. Low-level blocks
13. Standard library and packages
14. Compiler commands

---

## 1. Program structure

Every executable program needs a `core main()`:

```ofs
core main() {
    echo("inicio");
}
```

`core` is a reserved word: it only marks the entry point. Using it as a name (`vein core()`, `core(1)`, also inside a `namespace`) is a **compile error** ("`core` e palavra reservada…"); rename the function (e.g. `core_fn`). Any syntax error stops compilation with exit code 1.

A `.ofs` file can contain:

- `attach { ... }`
- `extern vein` and `rift vein`
- `vein` and `core`
- `monolith`
- `impl`
- `namespace`
- `strata`
- global `forge`

---

### Comments

```ofs
// Single-line comment

/* Multi-line
   comment */

fog x = 42;  // end-of-line comment
```

### Statement termination

Statements end with a **line break** or a **semicolon**. Line breaks inside `()`, `[]` and `{}` are ignored (implicit continuation).

```ofs
fog x = 10; fog y = 20;

fog resultado = soma(
    10,
    20
);
```

A stray `;` (for example right after `}`) is an empty separator, so several statements can follow a block on the same line:

```ofs
while (q < n) { o = f(o); if (o > 0) { o = o + 4; }; q++; }
```

**`;` is the standard.** The compiler still accepts a statement without `;`, but it warns and adds the `;` to the file, in every file of the program, attached ones included. Statements that take `;`: `forge`/`fog`/`const`/`basalt`/`bast`, expression statements (call, assignment, `x++`), `return`, `break`/`shatter`, `continue`/`erode` and `throw`/`quake`. Blocks (`vein`, `if`, `while`, `monolith`...) and directives (`attach`, `claim`, `stratum`) don't.

```text
[;] you forgot the ';' at app.ofs:12:31 (added)
[;] 3 ';' added in 1 file(s). To only warn: OFS_SEMI=warn
```

The warning goes to stderr, so it doesn't mix with the program's output. A file that can't be written (for example the system-installed stdlib) only gets the warning. `OFS_SEMI=warn` only warns and changes nothing; `OFS_SEMI=off` turns even the warning off.

### Reserved words

| Word | Token | Purpose |
|---|---|---|
| `core` | `KW_CORE` | Entry point function |
| `vein` | `KW_VEIN` | Function definition |
| `forge` / `fog` | `KW_FORGE` | Variable declaration (`fog` is the short form) |
| `monolith` | `KW_MONOLITH` | Struct definition |
| `fracture` | `KW_FRACTURE` | Safe pointer block |
| `abyss` | `KW_ABYSS` | Unsafe memory block |
| `cycle` | `KW_CYCLE` | Loop |
| `if` | `KW_IF` | Conditional |
| `else` | `KW_ELSE` | Else branch |
| `return` | `KW_RETURN` | Return from function |
| `echo` | `KW_ECHO` | Print (built-in) |
| `in` | `KW_IN` | Range-based cycle |
| `shard` | `KW_SHARD` | Pointer type |
| `true` | `KW_TRUE` | Boolean true |
| `false` | `KW_FALSE` | Boolean false |
| `null` | `KW_NULL` | Null value |
| `break` | `KW_BREAK` | Exit loop |
| `continue` | `KW_CONTINUE` | Skip iteration |
| `stone` | `KW_STONE` | Integer type (i64) |
| `crystal` | `KW_CRYSTAL` | Float type (f64) |
| `obsidian` | `KW_OBSIDIAN` | String type (i8*) |
| `bool` | `KW_BOOL` | Boolean type (i1) |
| `void` | `KW_VOID` | Void type |
| `attach` / `#attach` / `$attach` | `KW_IMPORT` | Attach module |
| `while` | `KW_WHILE` | Condition-only loop |
| `extern` | `KW_EXTERN` | Native Rift function (system library) |
| `rift` | `KW_RIFT` | Native function declaration via the Rift |
| `as` | `KW_AS` | Type cast |
| `match` | `KW_MATCH` | Pattern matching |
| `case` | `KW_CASE` | Match arm |
| `default` | `KW_DEFAULT` | Match fallback arm |
| `basalt` / `bast` / `const` | `KW_CONST` | Constant (`basalt`: lava that hardened; `bast` is the short form; `const` still works) |
| `strata` | `KW_STRATA` | Enum declaration |
| `tremor` / `seismic` | `KW_TREMOR` | Error handling block (`seismic`: the seismic zone where the `quake` is expected) |
| `catch` | `KW_CATCH` | Error handler |
| `throw` / `quake` | `KW_THROW` | Raise error value (`quake`: the earthquake that `tremor` catches) |
| `tectonic` | `KW_TECTONIC` | Mode directive prefix |
| `bedrock` | `KW_BEDROCK` | Typed low-level block; an arena when it allocates (section 12) |
| `anchor` / `seal` | `TOK_ANCHOR` | Action that runs when leaving the scope (both names are the same token) |
| `quartz` | `TOK_QUARTZ` | Inline assembly, requires `abyss` |
| `namespace` / `grotto` | `TOK_NAMESPACE` | Groups veins and globals (`ns.name`); `grotto` is the cave where veins are kept |
| `impl` / `inlay` | `TOK_IMPL` | Methods of a `monolith` (`inlay`: inlays the methods) |
| `assay` | `TOK_MATCH` | Synonym of `match` |
| `intent` | `TOK_INTENT` | Intent declaration (section 4) |
| `layout` | `TOK_LAYOUT` | Explicit `monolith` layout |
| `shatter` | `TOK_SHATTER` | Synonym of `break` |
| `erode` | `TOK_ERODE` | Synonym of `continue` |
| `mine` | `TOK_MINE` | `mine (item in iterable)` loop |

None of them can be used as a vein, variable or parameter name: the parser answers `` `seal` e palavra reservada e nao pode ser usada como nome ``. The thematic synonyms (`fog`, `basalt`, `bast`, `grotto`, `inlay`, `quake`, `seismic`) are reserved too. The ones most often hit by accident are `seal` (e.g. `aead.seal`), `mine` (`forge mine: bool`), `layout`, `intent` and `default`.

Contextual words (not reserved; valid names elsewhere): `mineral`, `grain`, `bearing`, `settle`, `value` and `result` (contracts, section 4) and `geode` (capturing function, section 4: only when `geode (...)` is followed by `->` or `{`).

---

## 2. Types

### Primitive types

| Type | Also valid | Use | General representation |
|---|---|---|---|
| `stone` | `ingot` | main integer | 64 bits |
| `crystal` | — | floating point | 64 bits |
| `f32` | `flux` | short floating point | 32 bits |
| `obsidian` | `rune` | string | pointer |
| `bool` | `molten` | boolean | logical |
| `u8` | `glyph` | character (byte) | 8 bits |
| `void` | `dull` | no return value | function return |

**Thematic type names.** The names in the "also valid" column are the same type, and both can be used in the same file:

- `ingot` is the ingot, the whole bar that comes out of the forge (`fog`);
- `flux` is the flux that "flows", the value with a decimal point;
- `molten` is molten or solid, true or false;
- `glyph` is the letter carved in stone;
- `rune` is the rune, the inscription made of `glyph`;
- `dull` is dull, without shine: nothing.

`crystal` keeps its name. The new names work in every type position: declaration, parameter, return, `monolith` field, `as`, `Array<rune>`, function type (`vein(ingot) -> dull`), `extern`/`rift vein` and `mineral`. Since they only apply in type position, **they are not reserved words**: a variable or vein may be called `rune` or `glyph`. Error messages show the old name (`stone`, `obsidian`).

```ofs
fog life: ingot = 100;
fog scale: flux = 0.5 as flux;
fog height: crystal = 1.75;
fog alive: molten = true;
fog letter: glyph = 65 as glyph;
fog name: rune = "Samuel";
vein clear() -> dull { }
```

### Small integer types

| Type | Sign | Size |
|---|---|---|
| `u8` | unsigned | 8 bits |
| `u16` | unsigned | 16 bits |
| `u32` | unsigned | 32 bits |
| `u64` | unsigned | 64 bits |
| `i8` | signed | 8 bits |
| `i32` | signed | 32 bits |
| `i16` | signed | 16 bits |
| `i64` | signed | 64 bits |

Example:

```ofs
fog r: glyph = 255;
fog g: glyph = 128;
fog pixel: u32 = (r as u32 << 16) | (g as u32 << 8);
```

The `uN` types are truly **unsigned**, in the interpreter and in native builds:

- `>>` and `>>=` are logical shifts (zeros come in from the left); on `stone`/`iN` they stay arithmetic (`-16 >> 2` is `-4`).
- On `u64`, comparisons (`<`, `<=`, `>`, `>=`), `/`, `%`, `/=` and `%=` are unsigned, and so is the text form (`echo` with one or several arguments, `"" + x`): `0xFFFFFFFFFFFFFFFF as u64` shows as `18446744073709551615`.
- `u8`/`u16`/`u32` are zero-extended to 64 bits in arithmetic; `u64` stays `u64` through `+ - * / %` and the bit operators, so `(a ^ b) >> k` remains logical.

### Composite types

| Type | Example |
|---|---|
| `Array<T>` | `Array<stone>` |
| function type | `vein(stone) -> stone` |
| `monolith` | `monolith Player { ... }` |

Nested generic types may close with an adjacent `>>`, and `=` may follow the `>` directly: `forge m: Array<Array<stone>>= []`.

### Inference

```ofs
fog n = 42;
fog nome = "Ana";
fog ativo = true;
fog nums = [1, 2, 3];
```

A list literal whose elements all have the same basic type (`stone`, `obsidian`, `crystal` or `bool`) becomes `Array<T>`: `nums` above is `Array<stone>`, and `ofs_array_get(names, i)` from `forge names = ["a", "b"]` is `obsidian`. An empty or mixed list needs a declared type (`forge l: Array<crystal> = [1, 2.5]`).

### Implicit conversions and operations (single rule)

The type checker (`typeck`) computes the final type of every expression and writes the implicit conversions into the program tree itself. Native code (`ofs build`) and the interpreter (`ofs run`) only execute those conversions, so the same program gives the same result in both modes.

**Type of each expression**

| Expression | Type |
|---|---|
| `a[i]` with `a: Array<T>` | `T` (no declared `T`: `stone`) |
| `p.field` | the field's declared type |
| `f(...)`, `x.method(...)` | the `vein`'s declared return type |
| `ofs_array_get(a, i)` / `ofs_array_pop(a)` | the element of `Array<T>` |
| `cycle (x in a)` with scalar `a: Array<T>` | `x: T` |
| `a op b` integer with integer | `stone` |
| name of a `vein`/`extern` used as a value (`forge f = dobro`) | `vein(T1, T2) -> R`, its signature (section 4) |
| `f(...)` with `f: vein(...) -> R` | `R` |

**Implicit conversions (accepted)**

| Where | From → to | How |
|---|---|---|
| mixed arithmetic and comparison | integer → `crystal` | `c + 1` means `c + 1.0`; `2 * c` is `crystal` |
| integer arithmetic | `u8`…`i64` → `stone` | computed in 64 bits (`iN` sign-extends, `uN` zero-extends), result is `stone` |
| `forge x: T = v`, `x = v`, argument, `return`, `Array<T>` element | integer → `crystal` | `forge c: crystal = 1` is `1.0` |
| same | `crystal` → integer | truncates toward zero, like `as` |
| same | `bool` → integer | `true` → 1, `false` → 0 |
| same | integer → integer of another width | truncates or extends on store (`forge u: u8 = 300` is 44) |
| comparison with a number | `bool`/variant → `stone` | `ok == 1`; `Blue == 2` compares the tag |
| `stone == null` | `null` → 0 | address held in a `stone` |
| `"text" + v` | `stone`, `crystal`, `bool`, variant → `obsidian` | `"c=" + 1.5` gives `c=1.5`; `"ok=" + true` gives `ok=true`; a variant gives its name |
| `x op= v` | same as `x = x op v` | `c += 1` with `c: crystal` adds `1.0` |
| same | integer → `obsidian` | `forge s: obsidian = 5` stores `"5"`; passing `7` to an `obsidian` parameter receives `"7"` |

**Meaningless combinations: compile error**

Reported as `[ERRO DE TIPO arquivo:linha:column]` with a hint, in both modes, before anything runs:

| Example | Why |
|---|---|
| `p + 1`, `p * 2` with `p: *u8` | pointer arithmetic: use `fault_step(p, n)` or `(p as stone) + n` |
| `s + b` with `b: bool` | `bool` is not a number: `(b as stone)` |
| `r.z` with `r: Rect` and `Rect` has no `z` | a field the monolith does not declare: the hint lists its fields |
| `name * c`, `name - 1` with `name: obsidian` | `obsidian` only accepts `+` (concatenation) |
| `c % 2` with `c: crystal` | `%` is integer-only |
| `c & 1`, `b \| b` | bits only exist on integers (for `bool` use `&&`/`\|\|`) |
| `"a" < "b"`, `p < q` (pointers) | `<`, `<=`, `>`, `>=` are for numbers only |
| `s == 0` with `s: obsidian` | comparison between different types: convert with `as` |
| `-text`, `~c` | sign only on numbers, `~` only on integers |
| `s += 0.5` with `s: stone` | write `s = (s + 0.5) as stone` |
| `forge f: vein(stone) -> stone = nome` with `nome(x: stone) -> obsidian` | the signature must match (parameters and return) |
| `f(1, 2)` or `f("dez")` with `f: vein(stone) -> stone` | arity and argument types are checked on a vein value call |
| `f + 1`, `f < g` with `f: vein(...)` | a vein value only allows `==`/`!=` (same signature or `null`) and the call |

**Warnings (the program still builds)**

`[AVISO DE TIPO]` shows up when a value is stored into a type with no defined conversion, e.g. `forge x: stone = "abc"` or `forge c: crystal = true`. There native code reinterprets the bits (or the address) and the interpreter keeps the value as is. It stays a warning because low-level code sometimes wants exactly that reinterpretation: use `as T` to make the intent explicit.

When `typeck` does not know the type of one side (a call without a known signature, for instance), it neither converts nor reports an error.

**Variants in `echo`**: `echo(v)` of a variant (a `strata` type or a literal like `Green`) prints the **name** in both modes (`Green`). With a payload it prints `Name(value)` (`Pronto(7)`). The numeric tag is `v as stone`.

---

### Typed pointers (F3)

Each pointer has the type of what it points to: `*u8`, `*stone`, `*Monolith`, `*Array<stone>`. Two different pointer types do not mix without `as`:

```
fracture {
    forge n: stone = 16
    forge a: *u8 = n as *u8
    forge b: *stone = a            // [AVISO DE PONTEIRO]: ponteiro *u8 guardado como *stone
    forge c: *stone = a as *stone  // fine: explicit conversion
}
```

| Case | Result |
|---|---|
| same type, or `null` | no warning |
| `*u8` stored as `*stone` (declaration, `=`, argument, `return`, `push`, `Array` element, `op=`) | `[AVISO DE PONTEIRO file:line:column]`; the program builds and runs the same way |
| the same, with `OFS_STRICT_FAULT=1` | `[ERRO DE PONTEIRO file:line:column]`; compilation stops with exit code 1 |
| integer (`stone`, `i32`...) stored as `*T` without `as` (declaration, `=`, argument, `return`) | `[AVISO DE PONTEIRO file:line:column]` with `inteiro stone guardado como *u8 (sem conversão)`; with `OFS_STRICT_FAULT=1`, `[ERRO DE PONTEIRO ...]`. To use the number as an address, `(n as *T)` inside `fracture` |
| explicit `as` (`a as *stone`) | allowed; outside a block it still needs `fracture`/`bedrock`/`abyss` (section 12) |
| `*T` (any typed pointer) stored, assigned or returned as `obsidian` (text), without `as` | `[AVISO DE PONTEIRO file:line:column]` with `ponteiro *stone usado como obsidian (texto) sem conversão`; with `OFS_STRICT_FAULT=1`, `[ERRO DE PONTEIRO ...]`. The same in `ofs run` and `ofs build`, because the check is done by the type checker. To treat the address as real text, use `as obsidian` inside `fracture` |
| integer stored as a pointer | outside this rule: use `as` (section 12) |

- The rule applies inside and outside `fracture`, `bedrock` and `abyss`: the block allows the `as`, not the implicit mixing of types.
- When the `typeck` does not know the type of one side (a call without a known signature), it does not check.
- Two `extern` declarations of the same C symbol with different types (pointers included) are a compile error: see "Conflicting declarations" in section 11.

**Migration (same as F4).** Until **2027-03-16** it is only a warning on stderr, and the program builds the same way. From that date on, strict mode becomes the default. `OFS_STRICT_FAULT=1` (the mode used by the repository tests) already turns it into an error. The stdlib, the runtime, the compiler, the tools and the examples have no pointer warnings. Tests: `ofs/tests/regress/ptr_*.ofs`.

### Arithmetic: division by zero, overflow and literals

- **Integer division by zero** (`/`, `%`, `/=` and `%=`) is a fatal runtime error: `erro: divisao por zero (file.ofs:line)` on stderr (`error: division by zero` with `OFS_LANG=en`, the default) and exit code 1, the same in `ofs run` and `ofs build`. The message follows `OFS_LANG` (`pt`, `es` or `en`; default `en`). A constant non-zero divisor is not checked (no cost in loops).
- On **freestanding** targets (`*-none-*`, such as the Migmatite kernel) the check becomes `llvm.trap`, with no message.
- **Integer overflow wraps** (two's complement, 64 bits): `9223372036854775807 + 1` is `-9223372036854775808`. There is no overflow error.
- **Shifts** (`<<`, `>>`, `<<=`, `>>=`): the count is masked by the width of the left operand's type (`& 63` for `stone` and `u64`, `& 31` for `i32` and `u32`, `& 15` for `i16` and `u16`, `& 7` for `i8` and `u8`). So `1 << 64` is `1` and `1 << 65` is `2`, with no error. The same in `ofs run`, `ofs build` and `ofs build --debug`.
- **INT_MIN divided by -1**: `/`, `%`, `/=` and `%=` give `INT_MIN` and `0`, with no error and no floating-point trap. `(-9223372036854775807 - 1) / -1` is `-9223372036854775808`, and the remainder is `0`. Division by zero is still an error.
- **Float to integer** (`as stone`, `as i32`, `as u8`...) **saturates**: `NaN` becomes `0`; a value above the maximum becomes the maximum; below the minimum, the minimum (for an unsigned type, a negative value becomes `0`). The fraction is dropped (toward zero). Before, an out-of-range value gave whatever x86 returned (for example `INT_MIN`).
- **Floating point** (`crystal`) follows IEEE 754: `1.0 / 0.0` is `inf`, and `0.0 / 0.0` prints `"nan"` (with no negative sign), the same in both modes.
- **Exponent literals** work in both modes: `1e3`, `1.0e3`, `2.5E-3`, `1e20`.
- **Text escapes**: `\n`, `\t`, `\r`, `\"`, `\\`, `\0`, `\xHH` (one byte) and `\uXXXX` (Unicode codepoint encoded as UTF-8, `\u00e9` = `é`). `\x00` and `\u0000` are compile errors, because `obsidian` text ends in NUL.

---

## 3. Variables and constants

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

A global's initializer (`const` or `forge`, inside or outside a `namespace`) may be an expression; it is evaluated when the program starts, before `core main`:

```ofs
namespace ipc {
    bast BOX_BYTES: ingot = 32 + 8 * 256;    // 2080
}
fog NAME: rune = "o" + "fs";
```

### Common assignments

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

## 4. Functions and intents

### Regular functions

```ofs
vein soma(a: ingot, b: ingot) -> ingot {
    return a + b;
}
```

**Default parameter values:** `vein escala(x: stone, k: stone = 2) -> stone`. The default is a literal (number, text, `bool`, `null` or `-number`) and parameters with defaults come last (`[ERRO SEMANTICO]` otherwise). A call that omits the last arguments gets the default (`escala(5)` = `escala(5, 2)`), the same natively and interpreted; it also works for `impl` methods. A function type `vein(...)` does not keep defaults: a call through a vein value passes every argument. Under Fault Refract, adding a parameter with a default to a vein in use is an accepted swap (old calls get the default).

### Program entry

```ofs
core main() {
    echo("ok");
}
```


`echo(a, b, ...)` with several arguments prints all of them in sequence, with no separator, and ends with a line break. Each argument comes out as it would in an `echo` of its own (`null` shows as `null`, `bool` as `true`/`false`), and all of them are evaluated before any text is printed. The same in both modes (`ofs build` and `ofs run`).

### Intent

```ofs
vein square(x: ingot) -> ingot intent pure {
    return x * x;
}
```

Accepted intents:

- `pure`
- `impure`
- `fractal`

### Function composition

Functions can call other functions and support direct recursion:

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

### Function types and vein values

A declared `vein` is also a **value**: its name (without calling it) has the function type `vein(T1, T2) -> R`, written with the same word that declares functions. Without `-> R` the return is `void`. The type works for variables, parameters, returns, `monolith` fields and `Array<...>`, and it needs no low-level block: it is safe and typed.

```ofs
monolith Operacao {
    nome: rune
    calc: vein(ingot, ingot) -> ingot
}

vein dobro(x: ingot) -> ingot { return x * 2; }
vein triplo(x: ingot) -> ingot { return x * 3; }
vein soma(a: ingot, b: ingot) -> ingot { return a + b; }

// vein as argument and as return
vein aplicar(f: vein(ingot) -> ingot, x: ingot) -> ingot { return f(x); }
vein escolher(grande: molten) -> vein(ingot) -> ingot {
    if (grande) { return triplo; }
    return dobro;
}

core main() {
    fog f: vein(ingot) -> ingot = dobro;   // or: forge f = dobro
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

- **Value:** the name of a module `vein`, of `ns.vein`, of a method (`Rect__area`) or of an `extern`/`rift vein` (with `bind`, the native symbol) is a value of its signature's type. A variadic `extern` (`printf`) cannot become a value (clear error).
- **Call:** `f(x)` with `f` a variable, parameter, global, field (`s.cb(x)`), element (`a[i](x)`) or result (`escolher(true)(10)`) is a typed indirect call. `typeck` checks the arity and the arguments with the conversions of section 2 (`f(5)` with a `crystal` parameter means `f(5.0)`); an argument with no defined conversion (`obsidian` where the type asks for `stone`) is an `[ERRO DE TIPO]`, not a warning. The result has type `R`.
- **Exact signature:** storing a vein in a place of function type (`forge`, `=`, argument, `return`, field, `push`) requires the same signature, parameter by parameter and in the return; the error says what differs (`retorno: obsidian onde o tipo pede stone`). `null` fits any function type and is the initial value of a variable or field without an initializer.
- **Equality:** `==` and `!=` between values of the same signature or with `null`. Two values of the same vein are equal in both modes.
- **`echo` and text:** `echo(f)` and `"x" + f` give the vein's name (`dobro`; `ns.f` for `ns__f`), `null` if null and `<vein>` for an address that came from C and has no name in the program. Same in both modes.
- **Calling `null`:** runtime error `ofs: chamada de vein nula (o valor de vein e null)` on stderr and exit code 1, in both modes.
- **Native:** the value is the function pointer (`ptr @dobro`) and the call is `call R (T1, T2) %f(...)` with the exact LLVM signature of the type, `crystal` included.
- **Interpreter (`ofs run`):** the value of an interpreted vein is the vein itself (direct call, no trip through C). When the value goes to C (argument of an `extern`/`rift vein`) it becomes the callback trampoline of section 11; when it comes from C (an `extern` return, a callback parameter, raw memory) the type's signature picks the Rift trampoline. A trampoline that comes back from C is recognized as its original vein.
- **Raw address:** `f as stone`, `f as *u8`, `address as vein(...)` and `fault_addr(f)` convert between a vein value and an address; only inside `abyss` (section 12). `fault_call(f, args...)` with `f` of function type checks the signature and means `f(args...)`.
- In the tree the type is an `NK_TYPE_FN` whose `val` is the canonical text without spaces (`vein(stone,crystal)->stone`), the same `type_str` as every expression of that type; the indirect call is an `NK_CALL` `__vein_call` with the vein in `c0`.
- Tests: `ofs/tests/regress/vein_type_*.ofs`.

### `geode`: a vein that captures (closure)

`geode (parameters) -> R { body }` is an **expression**: an unnamed vein that reads variables from the enclosing scope. Its value has the function type `vein(T...) -> R` above and is used like any vein value: store it in a variable, field or `Array`, pass it, return it and call it. Without `-> R` the return is `void`. The name comes from the geode, the hollow stone that keeps what it captured.

```ofs
vein somador(base: ingot) -> vein(ingot) -> ingot {
    return geode (x: ingot) -> ingot { return x + base; };
}

core main() {
    fog k = 10;
    fog mais_k = geode (x: ingot) -> ingot { return x + k; };
    k = 100;
    echo(mais_k(5));            // 15: k was copied when the geode was born
    fog s7 = somador(7);
    echo(s7(1));                // 8
    echo(mais_k);               // <geode>
}
```

- **Capture by value.** Every local variable (or parameter) from outside that the body reads becomes a capture, copied when the geode is created; changing the variable later does not change the geode. Globals are not captured (the geode reads the current global, like a vein). A geode inside a geode captures transitively.
- **What the copy means:** the same as passing the variable as a vein argument. Numbers, `bool` and `strata` tags are copied; `obsidian` is an immutable value (the copy is the text); `Array` and `monolith` are the same object (the geode sees later `push`es and field changes, and what it changes in elements/fields is visible outside). For an independent `monolith`, copy it first (`forge c: P = m`) and capture `c`.
- **Assigning to a capture** inside the geode (`n = n + 1`, `n++`, `&n`) is `[ERRO DE GEODE]`: the capture is a copy and the assignment would not change the outer variable. Use a local (`forge v = n`) or return the value. `shatter`/`erode` in the body outside a loop of the geode itself is also an error (the body is another vein).
- **Equality and text:** each creation of a capturing geode is a distinct value (`==` is `true` only with itself); a geode without captures is always the same value. `echo(g)` and `"x" + g` give `<geode>` in both modes.
- **Rift (C):** a geode **without captures** is an ordinary vein and goes to C as a callback (`qsort(v, n, 8, geode (a: *stone, b: *stone) -> i32 { ... })`). A **capturing** geode cannot go to C (C only calls a function address): passing a capturing geode literal to an `extern` is `[ERRO DE GEODE]` at compile time; if it reaches C through a variable, or becomes an address (`as stone`, `fault_addr`), the program stops with `ofs: geode com captura nao pode ir para o C (Rift) nem virar endereco; ...` on stderr and exit code 1, in both modes.
- **How it works:** the `typeck` finds the captures and lifts the body into a vein `__geode_<vein>_<k>(captures..., parameters...)` at the end of the program. Natively, without captures the value is `ptr @__geode_...`; with captures it is a heap environment `[adapter, mark, capture 0, ...]` (8 bytes each) and the value is that address with bit 0 set; an indirect call tests the bit (only in modules that have a capturing geode, so other programs' IR is unchanged) and calls `adapter(environment, args)`. In the interpreter the value is the body vein plus an environment (an interpreted array with the captures). The environment lives until the program ends.
- **Crystallization and Fault Refract:** in a program with geodes, a vein that handles vein values (or calls one that does) stays interpreted; a geode body is an ordinary vein and can crystallize. In `ofs refract`, editing a geode body (same captures and parameters) swaps live, including geodes already created; if the captures change, geodes already created keep the old body and new ones use the new body.
- Tests: `ofs/tests/regress/geode_*.ofs`, the `geode` case in `ofs/tests/refract/run.sh`.


### `plume`: threads (Wave 4)

`plume(geode () -> void { ... })` creates a thread and returns a handle of type `plume`. `t.join()` waits for the thread; if it threw an error (`throw`), the error comes back at the `join` and a `tremor` around it catches it.

```
forge r: Array<stone> = [0, 0]
forge t0 = plume(geode () -> void { ofs_array_set(r, 0, 1) })
forge t1 = plume(geode () -> void { ofs_array_set(r, 1, 2) })
t0.join()
t1.join()
```

- The geode takes no parameters and returns no value. Capture is by value, as with any geode. To share state, use an `Array`, a `Map`, or the `conduit`/`clasp` types of the standard library.
- **Native:** each `plume` is a pthread. Runtime state is per thread (`thread_local`): the `bedrock` arena, the `char_at` cache, the pending error, and window state (`frame`/`impulse`). So a plume starts with zeroed window state and does not see the main thread's. The `char_at` cache is per thread, but each `free` (and each realloc or arena close) in one thread invalidates the other threads' caches: an atomic counter is checked on each cache hit, and it only exists after the first thread is created, so a program without threads pays nothing.
- **`ofs run` (interpreter):** the plume goes into a queue and runs entirely at `join()`. A `conduit` receive on an empty queue, or a busy `clasp` lock, runs the pending plumes first. If nothing changes, the program stops with `erro: deadlock: ...` and exit code 1; the same message in both modes.
- **Limit of `ofs run`:** because the plume runs without interleaving with the thread that called it, a plume that fills a full `conduit` while `main` waits cannot finish. The interpreter reports a deadlock in that case. Use enough capacity.
- **Deadlock with live plumes:** native counts the blocked threads (`main` and the plumes waiting on a `conduit` or in `join()`). If all of them are blocked, the program stops with `erro: deadlock: ...` and exit code 1, as in `ofs run`.
- **Plume without `join()`:** in `ofs run` it runs at the end of the program, after `main`. On native the process may end before the thread, so always `join()`.
- Under `ofs refract`, `plume` gives a clear error: Fault Refract does not run threads yet.
- Freestanding target (`*-none-*`, kernel): no TLS and no `plume`.
- Windows: pthread comes from winpthreads (mingw), linked statically (the `.exe` does not need `libwinpthread-1.dll`). Validation runs under wine (`ofs/tests/windows_wine/run.sh`) and in CI.

### Runtime contract on the `-none` target

On a `*-none-*` target (kernel, no libc or OS), the program does not link on its own: the kernel must provide the symbols below. The list is what the compiler leaves undefined in a program that uses arrays (literal, read, write and `push`), strings (concatenation, equality and length), allocation and an uncaught `throw`. It is the same with the installed `ofscc` and with the new one, and `ofs/tests/none_contract/run.sh` checks it against the `nm -u` of a synthetic program: if the contract grows without this section being updated, the test fails.

What the kernel has to implement:

<!-- contrato-none:inicio -->
- `echo_err`: writes a string to file descriptor 2 (used by an uncaught `throw`).
- `exit`: ends the process with the given code (an uncaught `throw` exits with 1).
- `ofs_alloc`: allocates `n` zeroed bytes (strings and arrays). Inside `bedrock`, it comes from the arena.
- `ofs_array_nil`: access to a null array. Does not return.
- `ofs_array_oob`: index out of bounds (index and length). Does not return.
- `ofs_array_push`: appends an element to the array, growing the block when needed.
- `ofs_free`: frees a block from `ofs_alloc`.
  Memory from `ofs_alloc` has a 16-byte header before the pointer (heap pool): free it only with `ofs_free`/`ofs_realloc`, never with C `free`/`realloc`. To hand memory to a C library that will `free` it, allocate with its `malloc`/`calloc` (through `extern`).
- `ofs_str_concat`: concatenates two strings and returns a new one.
- `ofs_str_eq`: compares two strings (1 if equal, 0 otherwise).
- `ofs_str_len`: length of a string in bytes.
- `ofs_str_release`: frees a string only when the compiler has proved it is exclusive (`own` != 0).
<!-- contrato-none:fim -->

The test covers only that synthetic program. Other constructs may pull in more symbols (for example `echo`, division by zero or functions from `ofs/stdlib`): before using one of them on a `-none` target, run `nm -u` on the object and add the symbol to this list.

### Contracts and refined types (`mineral`, `grain`, `bearing`, `settle`)

A **`mineral`** is a type with a rule: a base type plus one or more **`grain`** clauses (inside the rule, `value` is the value being checked). A vein can have **`bearing`** (precondition: the caller guarantees it) and **`settle`** (postcondition: holds for the return; `result` is the returned value), as many as needed, between the signature and the body.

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

- **Compatibility:** a mineral is its base type for the type checker, llvmgen and the interpreter. Base → mineral checks the rule (`forge x: UserId = e`, `x = e`, `x += e`, `x++`, a `monolith` field of mineral type `obj.f = e`, an argument for a mineral parameter, `return` from a `-> UserId` vein); mineral → base is free. `Array<UserId>`, `*UserId`, `as UserId` and `vein(UserId)->T` behave as the base, unchecked.
- **Mineral of a mineral:** `mineral Small = UserId grain value < 100` adds the rules (the base ones first).
- **`grain` shorthand:** a call with no `value` among its arguments gets `value` as the 1st argument; `contains`/`len` with no vein of that name are the text ones: `contains("@")` = `ofs_str_contains(value, "@")`, `len() >= 2` = `ofs_str_len(value) >= 2`.
- **`result`** is only valid in `settle` (in `bearing` it is an error). In `settle`, parameters have their entry values even if the body changes them. In a vein without a return value, `settle` is checked at each `return` and when falling off the end.
- **`mineral`, `grain`, `bearing`, `settle`, `value` and `result` are contextual words**, not reserved: they still work as names elsewhere.

**When the rule is checked**

| Situation | Check |
|---|---|
| Violation proven at compile time: literal, `const` or arithmetic on them (`forge e: Email = "x"`, `dividir(1, 0)`, `return -1` in `-> UserId`, a `settle` that only depends on `result`) | `[ERRO DE CONTRATO arquivo:linha:col]` with the rule and the values, in both modes; also in release |
| At run time (`ofs run` and default `ofs build`) | `ofs: [CONTRATO VIOLADO arquivo:linha:col]: bearing de 'dividir' falhou: b != 0 (b = 0)` on stderr and **exit code 1**; same text in both modes |
| Release: `ofs build --release` or `OFS_CONTRACTS=0` | no run-time check (the static one stays); the IR has no checks |

A value proven correct at compile time gets no run-time check. A contract failure is not a `throw`: `tremor`/`catch` does not catch it. Leaving through `?` (propagation) does not check `settle`.

**Boundary cases: `ofs assay file.ofs`.** For each vein with a contract and only integer parameters (`stone`, `iN`, `uN` or a mineral with an integer base), it generates cases at the rule boundaries: each comparison of a parameter with a constant (`b != 0`, `n <= 10`, grain `value > 0`) yields the boundary value and ±1; a parameter with no bound uses -1, 0 and 1 (up to 64 cases per vein). Cases outside the `bearing`/`grain` are only listed (`--`); the others are called (`ok`) and `settle` checks the result. The first violation stops with the contract message and exit code 1. A rule that depends on anything other than constants and parameters leaves the vein out (`pulada`). `impl` veins, non-integer parameters and loop ranges are future work.

```
$ ofs assay metade.ofs
assay metade(n: stone)
  --   metade(-1): fora do bearing n >= 0
  ok   metade(0)
ofs: [CONTRATO VIOLADO metade.ofs:3:5]: settle de 'metade' falhou: result * 2 == n (result = 0, n = 1)
```

**Fault Refract:** changing a `bearing`/`settle` is an edit of the vein (it is swapped live); changing the `grain` of a mineral used in a signature is a type change (the swap is refused while the vein is in use).

Tests: `ofs/tests/regress/contract_*.ofs`. Pending: mineral checks in `Array<Mineral>`, in `as` and in globals with a non-literal value; loop ranges in the static check; `ofs assay` with non-integer parameters and without stopping at the first violation.

---

## 5. `monolith`, `impl` and layouts

### Structure

```ofs
monolith Rect {
    w: ingot
    h: ingot
}
```

A field can be another `monolith`. The field holds a **reference** to the sub-object (8 bytes in the system layout); `forge c: Corpo` already creates the zeroed sub-object, so `c.pos.x = 1` works directly. `c.pos = v` makes the field point to `v`; `forge w: Vec3 = c.pos` copies. Same in native code and in `ofs run` (test: `ofs/tests/regress/monolith_nested.ofs`).

A field the monolith does not declare (`r.z` with `r: Rect`, which only has `w` and `h`) is `[ERRO DE TIPO arquivo:linha:column]` in both modes, naming the monolith and listing its fields in the hint (test: `ofs/tests/regress/type_err_field_missing.ofs`).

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

### Passing to a `vein`

A `monolith` passed as an argument goes **by reference**: the `vein` gets the caller's own object, so `p.x = 5` inside it changes the caller's object. Assigning the whole parameter (`p = q`) also writes into the caller's object. To work on a copy, create a new `monolith` and copy the fields. Same in native and in `ofs run` (test: `ofs/tests/regress/readonly_params.ofs`).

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

### Methods with `impl`

```ofs
impl Rect {
    vein area(self: Rect) -> ingot {
        return self.w * self.h;
    }
}
```

Usage:

```ofs
fog r: Rect;
r.w = 10;
r.h = 5;
echo(r.area());
```

### Explicit layout

A `monolith` can declare its memory layout in parentheses right after the type name:

```ofs
monolith Packet layout(packed) {
    kind: glyph
    value: ingot
}

monolith Header layout(c) {
    tag: glyph
    size: ingot
}

monolith Page layout(align 64) {
    head: glyph
}
```

Supported layouts in both modes (`ofs run` and `ofs build`):

- `layout(c)`: natural C alignment (default; each field aligned to its own size up to 8 bytes).
- `layout(packed)`: no padding between fields (`<{...}>` in LLVM IR; size = sum of field sizes). Offsets, raw pointer reads, `fault_step` and FFI all follow the packed layout.
- **aarch64 in `ofs run`:** a struct larger than 16 bytes returned through memory (sret) goes through the `__ofs_ffi_sret` trampoline, with the result pointer in `x8`, as in native code. Checked on the device (aarch64, Android) with `ofs/tests/abi/struct_c.ofs`: the output matches `.expected`. qemu does not help here: the static binary has no `dlsym` for the runtime itself.
- **Struct by value in the C ABI:** a `monolith layout(c)` can be passed and returned by value to an `extern`/`rift vein` (with `abi c`), in `ofs run` and in the native build. The classification is clang's: x86-64 SysV classifies each eightbyte (INTEGER or SSE) and uses up to 16 bytes in registers (when the integer registers run out, the whole struct goes on the stack); larger than 16 bytes goes through memory (`byval`, and `sret` for the return). AAPCS64 (Linux and Android): HFA of 1 to 4 `crystal` or `flux` members in `v0`..`v3`, up to 16 bytes in `x0`..`x7`, the rest by pointer. **Not supported:** Windows (`[ERRO DE ABI]`, Microsoft's ABI is different), a `monolith` with a field that is another `monolith`, and structs in C callbacks. Test: `ofs/tests/abi`. On Apple arm64 (`arm64-apple-macosx`) uses the same AAPCS64 plan (as clang does), and `i8`/`i16` arguments and returns of `extern`/`rift` get `zeroext`/`signext`, as clang does on that target (not on Linux). Checked only by IR (`ofs/tests/abi/apple_arm.sh`): there is no Mac here.
- `layout(align N)`: `N` must be a positive power of 2; raises instance alignment (stack and heap) and rounds the struct size up to a multiple of `N` (followed by `fault_step` and FFI). An invalid alignment is a compile error.

Tests: `ofs/tests/regress/layout_packed.ofs`, `ofs/tests/regress/layout_align_err.ofs`.

### Generics (`<T>`)

`monolith`, `vein`, and `impl` accept type parameters (`<T>`, `<K, V>`), monomorphized at compile time (`Name__Type` mangling, capped at 64 instances per generic declaration with a clear compile error if exceeded):

```ofs
monolith Box<T> { val: T }
impl Box<T> {
    vein get(self) -> T { return self.val; }
}
vein id<T>(x: T) -> T { return x; }

core main() {
    forge b: Box<stone>;
    b.val = 7;
    forge n = id<ingot>(b.get());
    echo(n);
}
```

Thematic aliases (`ingot`, `rune`, `molten`, etc.) resolve to their canonical type before monomorphization (`Box<ingot>` is identical to `Box<stone>`). Bounds `<T: Habit>` verify at compile time that `T` implements `Habit`. The stdlib provides `Map<K, V>` in `map.ofs`.

### `habit` interfaces (static and dynamic dispatch)

`habit` defines a method interface that structs or primitives implement via `impl Habit for Target`:

```ofs
habit Shape {
    vein area(self) -> ingot;
    vein name(self) -> rune;
}

impl Shape for Rect {
    vein area(self) -> ingot { return self.w * self.h; }
    vein name(self) -> rune { return "rect"; }
}
```

A variable, field, or element of type `Shape` boxes values as a `{data, vtable}` reference, supporting heterogeneous collections (`Array<Shape>`) and virtual dispatch identically in native builds and the interpreter; incomplete implementations are compile errors. Bounded generics (`vein f<T: Shape>(x: T)`) use static monomorphized dispatch.

Tests: `ofs/tests/regress/w3_generics.ofs`, `ofs/tests/regress/w3_habit.ofs`, `ofs/tests/regress/w3_map.ofs`.

---

## 6. `namespace`

Use namespace to group functions and avoid name collisions.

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

## 7. Arrays and collections

```ofs
fog nums = [1, 2, 3];
echo(nums[0]);
```

Example passing a function:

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

Indexing is **zero-based** and has **bounds checking** at run time:

```ofs
fog nums = [10, 20, 30, 40, 50];
fog primeiro = nums[0];   // 10
nums[2] = 99;               // changes an element
```

Out of bounds (`nums[7]`, `ofs_array_get`/`ofs_array_set`), the program stops with exit code 1 and a message on stderr, the same in both modes:

```
ofs: indice 7 fora do limite do array (tamanho 5)
```

The check applies in `ofs run`, in the default `ofs build` and in `ofs build --release`: the inline fast path of arrays (A6) already compares the index with the size before the direct access and falls into the runtime when out of bounds. Measured cost (A5.4, `bench/`): no noticeable difference in the 6 benchmark programs (sort 14 × 13 ms); in a loop that only reads and writes `a[k]` (100 million accesses) 137 × 126 ms (~9%). That is why release keeps the check (the release IR does not change).

**`monolith` elements in `Array<T>`:** `forge x: T = a[i]` or `ofs_array_get(a, i)` returns a **shallow copy** of the `monolith` (just like `forge y: T = x`): scalar fields are copied and reference fields (`Array`, nested `monolith`) stay shared. To write scalar field edits back to the array, use `a[i] = x` or `ofs_array_set(a, i, x)` (test: `ofs/tests/regress/w2c_array_monolith_copy.ofs`).

---

## 8. Control flow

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

C-like form:

```ofs
cycle (fog i = 0; i < 10; i++) {
    echo(i);
}
```

Iterative form:

```ofs
cycle (n in nums) {
    echo(n);
}
```

### Multi-branch selection

Multi-branch selection is done with chains of `if / else if`:

```ofs
if (code == 200) {
    echo("ok");
} else if (code == 404) {
    echo("nao encontrado");
} else {
    echo("erro");
}
```

Or with `match` (synonym: `assay`). The value is compared with each arm in order; the first one that matches runs, and `_` is the default case:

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

Arm patterns:

- **literal** (`stone`, `obsidian`, `bool`): compared with `==`;
- **variant** of a `strata`: `Name` (no payload) or `Name(v)`, which binds `v` to the arm's payload;
- **monolith**: `Ponto { x: 0, y }` tests the fields given a literal and binds the variable `y` to the field `y`;
- **`_`**: any value.

An arm can have a **guard** (`if`): `Solid(v) if v > 3 => ...`. The guard sees the arm's `v`; if it fails, `match` moves on to the next arm.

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

The discriminant is evaluated once. A `break`/`continue` inside an arm applies to the enclosing loop. `match` is a statement (it produces no value). If a `match` over a `strata` does not cover every variant and has no `_`, the compiler gives a **warning** (`[AVISO DE MATCH ...]` on stderr), not an error.

### Error handling and interruption (`throw`)

The `throw` statement ends execution with exit code 1. When no `tremor` catches it, the message goes to the **standard error** (stderr), not to standard output, in both modes (`ofs build` and `ofs run`). What the program printed before stays on standard output:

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

### Catching errors with `tremor` / `catch`

`seismic` is the same block as `tremor` (the seismic zone where the `quake` is expected); both names work:

```ofs
core main() {
    seismic {
        quake "falhou";
    } catch (e: rune) {
        echo(e);
    }
}
```

Inside a `tremor`, `throw` (or `quake`) does not end the program: it leaves the blocks it is in, running their `seal`/`anchor`, and lands in `catch` with the message in the variable (always `obsidian`; the annotated type is optional):

```ofs
vein divide(a: ingot, b: ingot) -> ingot {
    fog r = 0;
    tremor {
        if (b == 0) { quake "division by zero"; }
        r = a / b;
    } catch (e: rune) {
        echo("error: " + e);
        r = -1;
    }
    return r;
}
```

- `catch` only runs if there was a `throw`. Without `catch`, the error is discarded and the program continues after the `tremor`.
- `return`, `break` and `continue` pass through `tremor` normally.
- A `throw`/`quake` raised in another `vein` called inside `tremor` (including via a `vein` value or `geode`) **unwinds** up to the nearest `tremor`/`seismic` on the call stack, running each `vein`'s `seal`/`anchor` along the way. If it reaches `core main` with no enclosing `tremor`, it prints the message and exits with code 1 in both modes (`ofs run` and `ofs build`).
- `catch (e: T)` only accepts `obsidian` (or its alias `rune`); any other type is a compile error.
- Tests: `ofs/tests/regress/tremor_catch.ofs`, `tremor_cross_vein.ofs`, `tremor_uncaught.ofs`, `tremor_catch_type_err.ofs`.

### `strata` (variant enumerations)

```ofs
strata Status { Idle, Running, Failed(ingot) }
```

Each variant has a **tag**: its position inside its own `strata` (`Idle` = 0, `Running` = 1, `Failed` = 2; `v as stone` gives the tag). Variant names are unique in the program. A variant can carry **one** value (payload), declared in the type: `Failed(stone)`, `Texto(obsidian)`, `Peso(crystal)` or `Ativo(bool)`. For now the payload types are `stone`, `crystal`, `bool` and `obsidian`. Giving a value to a variant with no declared type is a compile error: with `strata X { Solid }`, `Solid(7)` does not compile; declare `Solid(stone)`.

- `Failed(7)` checks the value's type. `Failed` with no value, on a variant with a payload, is an error.
- `echo(v)` prints `Idle` (no payload) or `Failed(7)` (with payload), the same in both modes; concatenation uses the same text.
- `==` compares the variant and, if there is a payload, the value (`obsidian` by content).
- A value of the strata, with or without a payload, can go to a variable, parameter, return value, `Array<Status>` and a `monolith` field without losing the payload.

> **Note (native)**: a `strata` with no payload variant at all is still an integer (the tag). A `strata` with a payload is a **box**: the value is the address of 16 bytes holding the tag and the payload. In `extern`/`rift`, such a strata is passed to C as that address (`i64`), not as a tag. Strata without payload are unchanged.

### `?` propagation

`expr?` unwraps a result variant:

- A success variant with a payload: `Solid(v)?` evaluates to `v`. For `f()?`, the `strata` that `f` returns decides: all success variants must have the same payload type, otherwise it is a compile error (use `match`).
- A success variant without a payload: `expr?` evaluates to the variant itself.
- `Crack(e)?` and `Barren?` leave the current `vein` immediately (pending `anchor`s run), propagating the failure. Failure variants are the ones named `Crack` and `Barren`; any other counts as success.

The propagated value is the same in both modes:

- If the declared return type is the `strata` type itself (`-> Outcome`), the whole variant, with its payload, is returned: `echo` shows `Crack(boom)`.
- With any other return type, the **tag** of the failure variant comes back (its position in its `strata`: with `strata Outcome { Solid(stone), Crack(obsidian) }`, `Crack` = 1), converted to the return type: `echo` prints `1` for `-> stone`; with `obsidian`, the tag's text; with `crystal`, the number; in `core main` it becomes the exit code.

```ofs
strata Outcome { Solid(ingot), Crack(rune) }

vein ok() -> ingot {
    fog v = Solid(7)?;      // 7
    return v;
}

vein bad() -> ingot {
    fog v = Crack("boom")?; // returns 1 right here
    return v;
}

core main() {
    echo(ok());   // 7
    echo(bad());  // 1
}
```

Tests: `ofs/tests/regress/question_propagation.ofs`, `question_payload.ofs`, `strata_payload.ofs`, `strata_echo.ofs`, `match_patterns.ofs`, `match_guard.ofs`.

### `break` and `continue`

```ofs
cycle (fog i = 0; i < 100; i++) {
    if (i == 50) {
        shatter;       // leaves the loop
    }
    if (i % 2 == 0) {
        erode;    // skips even numbers
    }
    echo(i);
}
```

`break` and `continue` work in `cycle` and in `while`. `while` is syntactic sugar for a `cycle` with only a condition.

### `seal` and `anchor` (run on scope exit)

`seal { … }` and `anchor { … }` are **the same thing** (the same token): they register an action that runs when the current scope ends, on any exit (end of block, `return`, `break`/`shatter`, `continue`/`erode`, `?` propagation). Several actions run in reverse order (the last one registered runs first). `seal` is the thematic name ("seals the resource on exit"); `anchor` remains valid. They accept a block or a single command.

```ofs
vein copiar(origem: rune) -> ingot {
    fog f = fopen(origem, "r");
    seal { fclose(f); }          // runs on any return below
    anchor echo("fim de copiar"); // same as seal; runs before fclose (LIFO)
    if (f == null) { return 1; }
    // ...
    return 0;
}
```

- The action is evaluated **on exit**, with the values of that moment.
- `return`, `break`, `continue` and `throw` **inside** `seal`/`anchor` are forbidden (error `E0042`).
- Works the same in native code and in `ofs run`. Test: `ofs/tests/regress/seal_defer.ofs`.

---

## 9. Operators and casts

### Main operators

- arithmetic: `+`, `-`, `*`, `/`, `%`
- comparison: `==`, `!=`, `<`, `<=`, `>`, `>=`
- logical: `&&`, `||`, `!`
- bitwise: `&`, `|`, `^`, `<<`, `>>`
- compound assignment: `+=`, `-=`, `*=`, `/=`, `%=`, `&=`, `|=`, `^=`, `<<=`, `>>=`

### Cast with `as`

```ofs
fog r: glyph = 255;
fog x: u32 = r as u32;
fog y: ingot = x as ingot;
fog z: glyph = y as glyph;
```

It also works for conversions between integer and float:

```ofs
fog c: crystal = 10.5;
fog n: glyph = c as glyph;
```

### Operator precedence (lowest to highest)

| Level | Operators | Associativity |
|---|---|---|
| 1 | `\|\|` | Left |
| 2 | `&&` | Left |
| 3 | `==` `!=` | Left |
| 4 | `<` `<=` `>` `>=` | Left |
| 5 | `\|` | Left |
| 6 | `^` | Left |
| 7 | `&` | Left |
| 8 | `<<` `>>` | Left |
| 9 | `+` `-` | Left |
| 10 | `*` `/` `%` | Left |
| 11 | Unary: `-` `!` `&` `*` `++` `--` `~` | Right |

`as` is postfix and binds tighter than binary operators (`a + b as T` is `a + (b as T)`). With unary `*` and `&` the cast stays outside, as in C/Rust: `*p as T` is `(*p) as T` and `&x as T` is `(&x) as T`. With `-`, `!` and `~` the cast applies to the operand (`-x as crystal` is `-(x as crystal)`). Use parentheses for the other meaning: `*(p as *u8)`.

### Allowed casts

| From | To | Result |
|---|---|---|
| `stone` | `crystal` | Integer to float |
| `crystal` | `stone` | Float to integer (truncates) |
| `bool` | `stone` | `true` → 1, `false` → 0 |
| `stone` | `bool` | 0 → `false`, non-zero → `true` |
| `bool` | `crystal` | `true` → 1.0, `false` → 0.0 |
| `crystal` | `bool` | 0.0 → `false`, non-zero → `true` |

String (`obsidian`) conversions require runtime functions (`ofs_stone_to_obsidian` etc.).

---

## 10. `attach`

`attach` is a directive: it sits at the start of the line and **takes no `;`** (a trailing `;` is accepted and ignored). The short forms **`#attach`** and **`$attach`** mean the same as `attach`, and the three can be mixed:

```ofs
#attach {io}
$attach {F:util.ofs}
attach {core}
```

### Standard library or installed package

```ofs
attach {core}
attach {window}
attach {terminal-colors}
```

### Local file

```ofs
attach {F:modulos/minha_lib.ofs}
```

On Windows an absolute path also works:

```ofs
attach {F:G:\projeto\minha_lib.ofs}
```

`attach` embeds the OFS code of the other file into the build process. It does not load a native DLL.

### Where `attach` looks

The first option that exists wins:

| Form | Search order |
|---|---|
| `attach {module}` | 1. `$OFS_STDLIB_PATH/module.ofs` · 2. the folder of the file that does the `attach` · 3. each folder of `$OFS_LIB_PATH` (separated by `:`; on Windows by `;`, like `PATH`, because `:` appears in the drive letter `C:\libs`) · 4. `$OFS_LIB_HOME`, or `~/.ofs/libs` (where `src/packages/install_library.sh` installs) |
| `attach {F:path}` | 1. absolute path, or relative to the file's folder · 2. `$OFS_STDLIB_PATH/path` · 3. and 4. as above |

In `attach {module}`, a hyphen becomes an underscore (`terminal-colors` → `terminal_colors.ofs`). A module that does not exist in any of these places is a **compile error**, with the list of paths tried:

**Windows:** on a Windows target (`OFSCC_TARGET` containing `windows`, `mingw` or `msvc`), `attach {module}` (and `#attach`/`$attach`) uses the stdlib's `module_windows.ofs` when it exists, otherwise `module.ofs`. `chrono`, `random` and `net` pick their Win32 version automatically; `attach {F:...}` is not affected.

**Platform variants:** `attach {module}` (and `#attach`/`$attach`) picks the file by `OFSCC_TARGET`, in this order: `windows`, `mingw` or `msvc` -> `module_windows.ofs`; `android` (before the `linux` of the triple) -> `module_android.ofs`; `apple`, `darwin` or `macos` -> `module_macos.ofs`, then `module_darwin.ofs`; `none` (freestanding, such as `x86_64-unknown-none-elf`) -> `module_none.ofs`. Without a variant, `module.ofs` is used; without `OFSCC_TARGET`, the base file is used. The search is in the stdlib (`OFS_STDLIB_PATH`). Without `OFSCC_TARGET`, the host decides: on a Mac (`OFS_HOST_OS=Darwin`, which the launcher sets with `uname -s`; without it, the existence of `/System/Library/CoreServices/SystemVersion.plist`) `_macos` and then `_darwin` are used; on Linux nothing changes. `attach {F:file.ofs}` also picks the variant next to the file (`file_none.ofs` on the `-none` target), and never points at the file itself. That is why the runtime, which attaches `F:../net.ofs`, picks `net_none.ofs` on `-none` (no network there: connections return an error).

**Architecture variants (L1):** besides the platform, the file can carry the architecture in its name: `module_x86_64.ofs`, `module_aarch64.ofs`, and the combinations `module_linux_x86_64.ofs` or `module_android_aarch64.ofs`. The choice order, from the first that exists to the last, is: (1) `<platform>_<arch>`; (2) `<platform>`; (3) `_<arch>`; (4) the base file. The architecture comes from `OFSCC_TARGET` (`x86_64`, `amd64` and `x86-64` become `x86_64`; `aarch64` and `arm64` become `aarch64`; `android` with no other name is `aarch64`) or, with an empty target, from the host (`OFS_HOST_ARCH`, which the launcher sets with `uname -m`; on Windows, `PROCESSOR_ARCHITECTURE`). The platform `linux` covers Linux and Android (which is the Linux kernel): `android` tries `_android_<arch>`, `_android`, then `_linux_<arch>` and `_linux`. So a `_linux_x86_64` file is never picked on Windows or `-none`, and `_x86_64` applies only when no platform file exists. With an empty target on Linux, `_linux` and `_linux_<arch>` now apply (before, only the base file); on Windows there is no platform suffix, as before.

```
[ERRO DE ATTACH app.ofs:2]: modulo 'graficos' nao encontrado
  procurado em (nesta ordem):
    /usr/lib/ofs/stdlib/graficos.ofs
    ./graficos.ofs
    /home/voce/.ofs/libs/graficos.ofs
```

(Before, `attach {x}` of a missing module was silently ignored.)

A syntax error inside an attached file reports that file and its own line: `[ERRO SINTATICO lib/util.ofs:4:11]: expected ')'` (before, only `4:11` was shown, the line of the already expanded source).

### System without libc: syscall reserve, direct path and Metamorphosis (L0 and L1)

`xen_sys` is the only part of the runtime that talks to the system. It has two paths for the same functions: **libc** (the usual one, with the POSIX wrappers) and **direct** (the kernel syscall through `quartz`, no libc), only on Linux (x86-64 and aarch64).

- **Syscall reserve (L0).** The numbers come from the system headers, not from a hand-written table. `ofs/tools/xenolith_sys.ofs` runs `clang -dM -E` over `<sys/syscall.h>` (the host for x86-64; the NDK sysroot for aarch64) and writes `ofs/stdlib/xenolith_reserva/sys_linux_<arch>.ofs`, with one `const SYS_<name>: stone = <number>;` per syscall. The generation is reproducible (`ofs/tests/xenolith_sys/run.sh` generates again and compares, and checks the numbers against clang and against the 30 that `xen_sys` uses). Without headers, the reserve in the repository stays as it is. The tool is an OFS program (`OFSCC_MODE=run OFSCC_INPUT=ofs/tools/xenolith_sys.ofs`), not a compiler mode: the `OFSCC_MODE` dispatcher is large, and this avoids touching the bootstrap.
- **Direct path (L1).** `xen_sys_direta_linux_<arch>.ofs` has `_sd_sc6`, the syscall with up to 6 arguments: on x86-64, `syscall` with the number in `rax`, the arguments in `rdi`, `rsi`, `rdx`, `r10`, `r8`, `r9`, and `rcx`/`r11` clobbered; on aarch64, `svc #0` with the number in `x8` and the arguments in `x0`..`x5`. On top of it, `xen_sys_direta_wrap.ofs` has one function per syscall (`read`, `write`, `openat`, `close`, `lseek`, `mmap`, `munmap`, `clock_gettime`, `nanosleep`, `exit_group`, `getrandom`, `socket`, `connect`, `bind`, `listen`, `accept4`, `sendto`, `recvfrom`, `setsockopt`, `getsockname`, `futex`, `wait4`, `execve`, `pipe2`, `dup3`, `fcntl`, `ioctl`, `getpid`). `clone` has only the number (`SYS_clone`); creating threads is L3. Outside Linux, `xen_sys_direta.ofs` has the same functions as stubs that return `-38` (ENOSYS), and `xen_sys` stays on libc. A syscall error is `-errno`; the public `xen_*` functions turn it into `-1`, as before.
- **Metamorphosis.** `OFS_METAMORFOSE` chooses the path, read **once** per process: `libc` (default), `direta` (the syscall in every function that has a direct path) or `sombra` (shadow). In shadow mode, both paths run on the first `OFS_METAMORFOSE_N` calls (default 16) of each function **with no side effect** (the clock; the file position, only on a query with offset 0 and `SEEK_CUR`). The results are compared (clock: difference under 1 s; position: equal), and shadow returns the libc result. Nothing goes to standard output: the events go to the file in `OFS_METAMORFOSE_RELATORIO`, one line per event (`uso <function> <mode>` on first use, `sombra <function> ok` or `sombra <function> difere ...`). `ofs metamorfose relatorio [-o file]` summarizes the file: the functions that used the direct path, the shadow comparisons and the divergences. Shadow mode never runs `write`, `read`, `open`, `close`, `socket` or `exit_group`, because repeating those calls changes something. For the direct path's clock, the Linux vDSO comes before the syscall (`OFS_VDSO=off` turns it off; see PERFORMANCE, vDSO).
- **What still uses libc:** `connect`, `bind` and the address lookups (`getaddrinfo`, the libc DNS until L5), threads (pthread, until L3) and `time`. The L1 goal is therefore still incomplete, and the report says so.

Measurement (L1, Linux x86-64, median of 5 runs with `taskset -c 2`, 1 million calls or 50 MB in 64 KB blocks, file in the page cache): `getpid` 257 ns direct against 262 ns libc (ties); reading 50 MB 4.34 ms against 4.64 ms (ties); `clock_gettime` 336 ns direct against 25 ns libc (libc uses the vDSO, the syscall does not). The section 6 goal ("tie or win") holds for `getpid` and reading, and not for the clock: so the clock stays on libc. The full table is in `docs/PERFORMANCE.md`.

### C header: `attach {xenolith:...}` (X1)

OFS consumes the C header directly, with no hand-written `extern`:

```ofs
#attach {xenolith:stdio.h}
#attach {xenolith:string.h}
#attach {xenolith:math.h}
#attach {xenolith:./mine.h}     // relative to the folder of the file that does the attach

core main() {
    puts("hi");
    echo(strlen("abc"));
    echo(sqrt(16.0));
    echo(EOF);
}
```

The compiler reads the header with its **own reader** (`ofs/ofscc/cread.ofs`, written in OFS, no clang needed) and, when it cannot read something, with **clang** (`-Xclang -ast-dump=json` for functions and enums; `-dM -E` for the `#define`s). The choice is `OFS_XENOLITH_READER` (`auto`, the default; `own`; `clang`; see `TOOLS.md`). They become `extern vein` (with the C calling convention) and `const`. Only declarations whose name appears in the program are emitted, so the IR does not get unused declarations. The result is cached (see `TOOLS.md`). It works the same in `ofs build`, `ofs run` and `ofs check`.

An `attach {xenolith:...}` counts as `claim rift` (it is C code), so the same permission rules as `extern` apply.

#### Own reader (X4)

- **Preprocessor:** `#include <...>` and `"..."`, with `#include_next`, `#pragma once` and include guards; object-like and function-like `#define` and `#undef` (with `#` and `##`); `#if`, `#ifdef`, `#ifndef`, `#elif`, `#else` and `#endif` with `defined()` and integer expressions with C precedence; `__has_include`, `__has_include_next`, `__has_attribute` and `__has_builtin`.
- **Declarations:** `typedef`, `struct`/`union`/`enum` (nested and anonymous), prototypes (variadic included) and `extern` variables (which produce nothing). `__attribute__`, `__asm__`, `__extension__`, `restrict`, `__inline` and `_Noreturn` are ignored. Function pointers stay outside the mapping, as with clang.
- **Predefined macros and hosts:** the own reader reads three hosts, each with the macros of its target (from clang 22, with their ABI values): Linux x86_64 (LP64), Linux aarch64 (AAPCS64, unsigned `char`) and Android aarch64 (Termux and others, bionic: `__ANDROID__`, `__BIONIC__` and `__ANDROID_API__` 26). Android is detected by `/system/build.prop`, by Termux's `$PREFIX`, or by `uname -o` = Android. Windows, macOS and the `none` target are not read by the own reader: in `auto` they go to clang; in `own` they are an error. Linux aarch64 follows the Android path (its own predefined macros and `/usr/include/aarch64-linux-gnu`), but its headers were not checked: this machine has no glibc aarch64 sysroot.
- **Paths:** they start with `./`, `../` or `/`, or exist next to the file that does the attach. Any other name with a `/` (`sys/stat.h`) is a system header.

Checked: for 15 libc headers (`stdio`, `stdlib`, `string`, `unistd`, `dlfcn`, `time`, `fcntl`, `errno`, `ctype`, `stdint`, `signal`, `sys/stat`, `sys/socket`, `pthread`, `math`) the own reader gives the same set of functions and constants as clang. The only difference is the order of the `#define` constants, which clang does not publish in definition order.

Checked on Android aarch64 (`OFS_XENOLITH_HOST=android-aarch64`, folders of the NDK sysroot, target `aarch64-linux-android26`): `stdio.h`, `unistd.h`, `sys/wait.h`, `fcntl.h`, `errno.h`, `sys/socket.h` and `dlfcn.h` give the same cache as the NDK clang. In `string.h`, `stdlib.h`, `time.h` and `pthread.h` the only difference is the `size_t` return (see Limits). Every declaration the stdlib uses matches.

Limits: floating-point expressions in `#if` are not evaluated (in `auto` they fall back to clang); `__VA_OPT__` is not supported (it is read as a plain identifier). Libc functions that clang knows as builtins (for example `strlen`) come out with the builtin's type when the header redeclares them with another type; the own reader uses the written type, so to get the same IR declare them with the builtin's type (`size_t`). The cache checks the date and size of the requested header, as the clang cache does: after changing a header included by another one, delete the cache folder.

On Android (bionic) clang prints the `size_t` return as `unsigned long` in `strlen`, `fread`, `strcspn`, `strlcat` and others, and as `size_t` in `strftime`, `strnlen`, `mbstowcs`, `wcstombs`, `malloc_usable_size` and `strxfrm_l`. The own reader gives u64 to every `size_t` return on Android, so those last ones come out different (none is used by the stdlib). On glibc the `__size_t` return follows clang (stone).

#### Header fallback (X4)

When neither the own reader nor clang can read a system header, the file that does the `attach` may have a **fallback**: `xenolith_reserva/<header>.ofs` in that file's folder, with `/` replaced by `_` (`sys/wait.h` becomes `sys_wait.h.ofs`). With the fallback, the reader's error becomes the notice `AVISO DE XENOLITH` (on stderr) and the fallback's declarations take its place. Without a fallback, the `attach` still stops with `ERRO DE XENOLITH`, as before. The fallback has the cache's format (`extern vein` and `const`) and only needs the names the module uses; the filter by use also applies to it. The stdlib has fallbacks for `time.h`, `unistd.h`, `sys/wait.h`, `stdio.h`, `stdlib.h`, `string.h` and `dlfcn.h` in `ofs/stdlib/xenolith_reserva/`, generated from the NDK clang and checked against the own reader. To test the failure: `OFS_XENOLITH_READER=clang OFS_XENOLITH_CLANG=/nao/existe/clang` (see `ofs/tests/xenolith/run.sh`, sections 13 and 14).

#### Android, host and the stdlib (X2 and migration)

- **Android:** with `OFSCC_TARGET=android` the header comes from the **NDK sysroot** (never from the host headers). The NDK is found by `OFS_XENOLITH_NDK`, `ANDROID_NDK_HOME`, `ANDROID_NDK`, or the newest NDK under `ANDROID_SDK`/`ANDROID_HOME`/`ANDROID_SDK_ROOT`/`~/Android/Sdk`, and the clang is the NDK's own (unless `OFS_XENOLITH_CLANG`). Without an NDK, the `attach` stops with `ERRO DE XENOLITH`. Each target has its own cache key.
- **Own reader:** it reads the Linux x86_64, Linux aarch64 and Android aarch64 headers (see Predefined macros). On another host (macOS, Windows) clang reads the headers of that host.
- **Opaque types and repeats:** a pointer to a type with a name the mapper does not know (like `FILE *` without the desugared form) becomes `*stone`. A function-pointer parameter (a callback, like `ALooper_callbackFunc`) becomes `stone` (the address, passed with `fault_addr`); a function-pointer return is skipped. A function declared with `()` and no prototype takes zero parameters, as in clang. The same header requested by more than one `attach` of the program enters once, and constants that two headers bring (like `SOCK_STREAM`, from `sys/socket.h` and `netdb.h`) also enter once.
- **Stdlib:** `tls` (`dlfcn.h`, `string.h`), `chrono` (`time.h`, `unistd.h`; the wall clock comes from `xen_wall_ns`, in the `xen_sys` layer), `random` (`unistd.h`, `time.h`), `process` (`unistd.h`, `sys/wait.h`, `stdio.h`, `stdlib.h`, `string.h`, `dlfcn.h`, `spawn.h`; on Android the `process_android.ofs` variant uses `fork` + `execvp` with `fcntl.h`, because `posix_spawn` only exists in bionic from API 28), `net` (`sys/socket.h`, `netinet/in.h`, `arpa/inet.h`, `netdb.h`, `unistd.h`, with C `int` → `i32`; `htons` stays in OFS as `port_be`, because it is inline in bionic) and the Android modules `android` (`android/native_activity.h`, `android/input.h`, `android/native_window.h`, `android/asset_manager.h`, `android/looper.h`, `android/choreographer.h`, `android/log.h`), `oal_android` (`android/configuration.h`, `sys/system_properties.h`), `audio_android` (`aaudio/AAudio.h`, `time.h`) and `android_http` (`stdio.h`), using the NDK sysroot when `OFSCC_TARGET=android`. No longer kept by hand (the callback and `__` names are read now): `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` and `__system_property_get`; the `_name` wrappers in the stdlib only forward to them. `posix_spawn*` and `posix_spawn_file_actions_*` come from `spawn.h`. `inet_addr` is read by xenolith (`i32` return, masked at use). Outside xenolith: shared modules without a `_windows` variant (fs, json, sort, zip, png, wav, avi, gpu, sqlite...), because Windows builds them today and the host has no Windows headers; X11, Wayland, EGL/GLES/Vulkan (via `dlopen`), Win32 and AppKit; and the `-none` runtime, which uses `net_none.ofs` (no headers). With the reserve (above), `chrono`, `random`, `process`, `tls`, `net` and the Android modules also compile when no header can be read.

### Whole C module: `attach {xenolith:c:...}` (X3)

`attach {xenolith:c:lib.c}` translates the C file at compile time, with the same cache as X1 (the key includes the content and date of the `.c` and the translator version). The functions of the `.c` become OFS functions and are called like the others. The `main` of the `.c` does not come in. The path is relative to the folder of the file that does the attach.

```ofs
attach {xenolith:c:lib.c}

core main() {
    echo(fat(5));
}
```

If the program uses a function the translator did not cover, the build stops with `ERRO DE XENOLITH` and the reason. The other functions stay available. Subset and limits: `ofs translate` in `docs/en/TOOLS.md`.

**Type mapping** (C → OFS):

| C | OFS |
|---|---|
| `int`, `unsigned` | `i32`, `u32` (a negative return stays negative) |
| `long`, `long long`, `size_t`, `ssize_t`, `ptrdiff_t`, `time_t`, `off_t`, `int64_t` | `stone` (`unsigned long` → `u64`) |
| `short`, `unsigned short`, `signed char`, `unsigned char` | `i16`, `u16`, `i8`, `u8` |
| `_Bool` | `u8` (C only sets the `al` byte; `bool` becomes `u8`) |
| `float`, `double` | `flux` (f32), `crystal` (f64) |
| `char *`, `const char *` | `obsidian` |
| `void *` | `*stone` |
| function pointer (parameter) | `stone` (the address; pass it with `fault_addr`) |
| `FILE *`, pointer to `struct`/`union` | `*stone` (opaque, like the stdlib handles) |
| any other `T *` | `*T` (for example `int *` → `*i32`) |
| `uint8_t`…`uint64_t`, `int8_t`…`int32_t` | `u8`…`u64`, `i8`…`i32` |
| `enum` (type) | `i32` |
| enumerators and numeric `#define`s (integers and reals, with `( )`, `-`, hexadecimal, `<<` and names of other macros) | `const NAME: stone` or `const NAME: crystal` |

On Windows (LLP64) `long` and `unsigned long` are `i32` and `u32`.

**Not mapped** (skipped; `OFS_VERBOSE=1` shows the count): function pointers in the **return**, `struct`/`union` passed by value, `va_list`, `long double`, plain `char` as a value, `static` or `inline` functions, `__builtin...` and `__ofs...` names, and names that are language keywords (a `__` name that is a declared function, like `__errno_location`, is included). **Variadic** functions are emitted only when they are in the compiler's table (`printf`, `sprintf`, `snprintf`, `sscanf` and a few others), with the fixed arity from the table; `printf("%d", n)` works.

Not covered yet: `struct` by value (a `monolith` with `layout(c)` in a later phase), and cross targets that need a sysroot other than Android (pass the flags with `OFS_XENOLITH_CFLAGS`; Android uses the NDK sysroot by itself).

### Undefined names

Using a name that was not declared (variable, global, constant) is a **compile error**, in both modes, with the real file and line and a suggestion when there is a similar name:

```
[ERRO SEMANTICO calc.ofs:5:12]: identificador indefinido 'contadr'
  voce quis dizer 'contador'?
```

Top-level globals can be used in a `vein` before the line that declares them. A module checked on its own (`ofs check module.ofs`) does not see the names of whoever attaches it: check the main file. Incompatible types in an operation (`[AVISO DE TIPO]`) are still only a warning.

Calling a vein that does not exist is also a compile error (it used to pass and only `llc`/`clang` complained, pointing at the temporary `.ll`):

```
[ERRO SEMANTICO app.ofs:5:23]: funcao 'a.nao_existe' nao existe
```

If the vein exists outside the namespace used (for example a `rift vein`, which lives at file level), the message says so: `'_c_labs' esta declarada fora do namespace: chame '_c_labs(...)' sem o prefixo`.

---

## 11. `extern vein` and `rift vein`

The **Rift** is the boundary through which OFS reaches the native system libraries (libc, libm, X11, Android JNI, kernel32). `extern vein` and `rift vein` declare a function that lives in a native library. There is no C code in OFS. (The system calling convention is technically known as the C ABI; it involves no C code.)

### `extern vein`

```ofs
extern vein puts(s: rune) -> ingot
```

### `rift vein`

```ofs
rift vein ofs_window_create(title: rune, w: ingot, h: ingot) -> dull abi c
```

### Link metadata

```ofs
rift vein text_size(s: rune) -> ingot bind "strlen" abi c
```

### Function address and indirect call (`fault_addr`, `fault_call`)

**Names the LLVM knows (`memcmp`, `memcpy`, `strlen`...).** A user `vein` with one of these names may become a library call or inline code, even with `-fno-builtin` (LLVM recognizes the name). So for `memcmp` only the **sign** of the result is guaranteed, as in C: the magnitude may differ between the native build and `ofs run` (`ofs twin`). Example: with `a = 0x80` and `b = 0x01` and constant size `1`, native gives `127` and the interpreter gives `1`; both are positive.

The typed way to pass a vein to C is the function type (section 4): declare the `rift vein` parameter with the signature and pass the vein's name, without `abyss`:

```ofs
rift vein c_qsort(base: *ingot, n: ingot, size: ingot, cmp: vein(*ingot, *ingot) -> ingot) -> dull bind "qsort" abi c

core main() {
    fog v: Array<ingot> = [42, 7, 19];
    c_qsort(ofs_array_data(v), ofs_array_len(v), 8, crescente);   // crescente: below
}
```

The raw case still exists: get the address of a `vein` as a `stone` and call an address using the system calling convention. This is useful for native function tables (JNI) and for older code whose parameter is declared as `stone` (`ANativeActivity`, `ALooper`, `AChoreographer`).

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
    // ...fills 8 values...
    abyss {
        c_qsort(buf, 8, 8, fault_addr(crescente));
        fog r = fault_call(fault_addr(crescente), buf, fault_step(buf, 1));
    }
}
```

- `fault_addr(nome)` → `stone`: address of the vein. Accepts a module `vein`, `ns.vein`, and `extern`/`rift vein` (with `bind`, it returns the native symbol). In IR: `ptrtoint ptr @simbolo to i64`. `fault_addr(f)` with `f` a vein value means `f as stone`. Anything else is a semantic error.
- `fault_call(endereco, args...)` → `stone`: indirect call using the system calling convention (`inttoptr` + `call i64`). Integer, pointer and `obsidian` arguments; the return value is read as `i64` (`void` functions return garbage, ignore it). No `float`/`double`. When the first argument has a function type (`fault_call(f, a, b)` with `f: vein(...)`), the signature is checked (arity and arguments, as in `f(a, b)`) and the call is the typed one, returning `R`.
- The vein used as a callback must have parameters compatible with the system calling convention: `stone` for integers (32-bit integers arrive with undefined upper bits; mask them with `& 4294967295`) and `*stone` for pointers.
- In the interpreter (`ofs run`), `fault_addr` of an `extern`/`rift vein` returns the native address and `fault_addr` of an interpreted vein returns a native trampoline that re-enters the interpreter (the `qsort` above works the same). See "In the interpreter (`ofs run`): the Rift".
- Test: `ofs/tests/runtime/test_fault_addr_qsort.ofs`.


Important fields:

- `bind "..."` sets the actual native symbol
- `abi c` selects the system calling convention
- `...` is accepted in a native variadic function

### In the interpreter (`ofs run`): the Rift

`ofs run` calls the same native system library functions the native build would link, with no C code and no libffi:

- **Resolved at load time.** Every `extern vein`/`rift vein` called by the program (or passed to `fault_addr`) becomes an address via `dlsym(RTLD_DEFAULT, "symbol")`, using `bind` when present. The interpreter first opens `libm` (the build links `-lm`) and the libraries in `OFS_FFI_LIBS` (`libfoo.so:/path/libbar.so`); if a symbol is missing it also tries `libX11`/`libXft` (`ofs build` links both when present). A missing symbol is an error only when the call is reached: the linker's `undefined reference to 'x'`, with exit code 1 (a branch that never runs does not stop the program). Runtime `ofs_*` symbols (such as `ofs_alloc` and `ofs_free`) can be called without an `extern`, through the binary's own `dlsym`.
- **OFS runtime.** `ofscc` is linked with `-rdynamic`, so `ofs_alloc`, `ofs_echo_color` etc. are found too. Veins defined in `stdlib/runtime/*.ofs` (pulled in with `attach`) run the native version linked into `ofscc`, like the builtins, when the signature fits the Rift; `OFS_RUN_RUNTIME=interp` turns this off.
- **Narrow extern parameter.** An integer passed to a `u8`, `i8`, `i16`, `i32` or `u32` parameter of `extern`/`rift` is converted to the declared type (truncation or extension), literals and expressions included (`su(200, -3)` with `i16`). Before, the call went out as `i64` against the declaration.
- **Conversion.** `stone`, `bool`, integers (`i8`..`u64`, narrowed to width and sign), pointers and `obsidian` (the value's own `char*`) go as `i64`; `crystal` goes in an FP register. The return follows the declared type: `char*` becomes `obsidian` without a copy (as in native code, where `obsidian` is the pointer; `NULL` becomes `null`), `*T` becomes the address (it can go back to the native function, be compared with `null`, converted with `as` and dereferenced), `monolith` the block and `Array` the `ofs_array` itself.
- **Trampolines.** The call goes through `__ofs_ffi_dispatch`, generated by `llvmgen` inside `ofscc`: one case with the exact LLVM type per signature class (up to 4 arguments with any `stone`/`crystal` mix and an integer or `crystal` return; up to 12 integer-only; variadics with 1 to 3 fixed and up to 4 extra). Beyond that, the generic path `__ofs_ffi_generic` accepts up to 16 arguments of any class: 6 integers in registers, 8 `crystal` in floating-point registers and the rest on the stack, in order; so `printf` with more extras fits.
- **Variadics** (`printf`, `snprintf`, `open`...): the ones `llvmgen` knows by name; extras use the declared type (or the value's type), with the right convention (`%al` on x86-64).
- `fault_addr(extern)` returns the native address and `fault_call(address, ...)` calls it with arguments in the value's type (as in native code). `fault_step` adds to a native pointer.
- **Raw memory (F2).** The interpreter runs natively, so a pointer is a real address. `*p` and `*p = v` read and write with the width of the pointee type (`u8`/`i8`/`u16`/`i16`/`u32`/`i32`/`u64`/`i64`/`stone`/`f32`/`f64`/`crystal`/`bool` (4 bytes)/`obsidian`/`*T`), using the `typeck` static type (the same one `llvmgen` uses); narrow integers are sign-extended (`iN`) or zero-extended (`uN`), as in native code. A null `p` faults like native code (address 0). `fault_memcpy`/`fault_memset` use real `memcpy`/`memset` of any size; `fault_step(p, i)` adds `i * sizeof(*p)` with the static type of `p`.
- **`as`** follows the `llvmgen` rule: same LLVM type only retags; `ptrtoint`/`inttoptr` (including `obsidian`, which is the `char*` itself); `fptosi`; `sitofp` from `iN`/`stone` and `uitofp` from `uN` (`(255 as u8) as crystal` is 255.0); `fpext`/`fptrunc` (`f32` rounds); `trunc` if the source is wider, otherwise `sext` from `iN` and `zext` from `uN`/`bool` (`(0 - 1) as i8 as stone` is -1). `forge x: u8 = 300` and `x = v` into a `u8`/`i32`/`f32` truncate like the native `store`.
- **`&x`.** The address of an interpreter variable is real: on the first `&x` the variable moves into an 8-byte raw-memory slot (the native function can read and write it: `sscanf(s, "%d", &n)`, `strtol(s, &end, 10)`, `modf(x, &whole)`), freed when the variable goes out of scope, like the native `alloca`. `&x` of a `monolith` is the block itself. Only variables have an address (native code has no `&s.field`/`&a[i]` either: use `(&s) as stone + offset`); `&x` of an `Array` variable is a clear error.
- **`monolith` with system layout.** Instances live in raw memory with the `llvmgen.struct_layout` layout (the same as native code: fields in order, each aligned to its own size, up to 8; `bool` takes 4 bytes; `Array` and nested `monolith` take 8). `s` or `&s` passed to a native function (`memcpy`, `qsort` of structs...) sees the same bytes as the native build. As in native code, a `monolith` passed to a vein is by reference and `forge y: T = x`/`y = x` copy. An `Array` field holds the interpreter's array (the native function should not read it).
- **`Array` and strings.** An `Array` passed to a native function is the native `ofs_array` itself (`[data, len, cap, elem_size]` header + data) of the interpreter's value column; the native function writes elements in place and the length is synchronized on return. Elements of a single type (integers/pointers, `crystal`, `bool`, `obsidian` or `monolith`); mixed types are a clear error. An `Array` returned by a native function uses the same block, without copying. `obsidian` already is the `char*`. Use `ofs_array_data(a)` to pass only the data (e.g. `qsort`).
- **Native → OFS callbacks.** `fault_addr(vein)` of an interpreted vein binds the vein to one of 16 native trampolines (`__ofs_cb_0`..`__ofs_cb_15`, generated by `llvmgen` inside `ofscc`); the library calls the trampoline, which re-enters the interpreter, including inside a native call made by the program itself (`qsort` inside `qsort`, `fault_call` of another callback). The same vein reuses its slot. Up to 6 parameters that are integers, pointers, `obsidian`, `bool` or `monolith` (by pointer), with an integer/pointer return. A callback with `crystal`/`f32` (parameter or return) uses another table, `__ofs_cbx_0`..`__ofs_cbx_15`, which also receives the floating-point registers (up to 6 integers and 8 `crystal`/`f32`; wave 4). More than 16 different veins or parameters beyond those limits give a clear error with exit code 1 (use `ofs run --native`); on Windows x64 (positional registers) a `crystal`/`f32` callback keeps the clear error. The same trampoline serves a vein value passed in a `vein(...)` parameter (section 4), and crystallization uses both to call interpreted veins back. `f32` in the Rift (parameter and return, like `sqrtf`/`powf`) works in both modes.
- `fracture` and `abyss` do not change execution in either mode (native code is the same inside them); the `typeck` requires them for raw-memory operations (see section 12, "Rules"). A `bedrock` that allocates is also an arena (section 12); in the interpreter, the `ofs_alloc` written in the block comes from the runtime arena and what may leave it is decided at compile time, as in native code. The `bedrock` cells and regions (stdlib) use the raw memory above.
- Tests: `ofs/tests/regress/ffi_*.ofs`, `ptr_widths.ofs`, `tests/parity/cases/` (`ptr_*`, `libc_*`, `monolith_memcpy`, `qsort_fault_addr`, `fault_call_basic`, `bedrock_block`).


### Direction of interoperability

`extern vein` is the current surface of the Rift, best suited to runtime symbols and native system libraries. The roadmap widens this to: boundaries with native objects and libraries, bridges to other ecosystems, Python embedding and target-specific assembly escapes. These items are roadmap, not features implemented today.

### Hybrid pattern

Mixing high and low level in the same file is valid and recommended:

- business logic in ordinary `vein`s;
- calls to native libraries through the Rift (`rift vein`);
- machine-close work in `bedrock`;
- explicit storage with `bedrock.ofs`.

---

### Conflicting declarations

Two declarations of the **same C symbol** (the `bind`, or the name when there is no `bind`) with different signatures are a compile error: the result would be undefined, because the extern table is global. The signature is the type of each parameter and the return type (after the thematic names). Identical repeated declarations are still allowed. For a `printf`-like function only the fixed part of the signature is compared.

```
[ERRO DE EXTERN app.ofs:4]: 'labs' declarada de novo com outra assinatura: (i32) -> stone aqui, (stone) -> stone em app.ofs:3:17
```

An `attach {xenolith:...}` counts as a declaration: if the program also declares `puts` by hand with another type, the message points to the `attach` line.

**Migration (same as pointers).** Until **2027-03-16** it is only a warning (`[AVISO DE EXTERN]`), and the program compiles. With `OFS_STRICT_FAULT=1` it is already an error.

## 12. Low-level blocks

### `fracture`

Typed low-level layer.

### `abyss`

Raw and unrestricted layer.

### `fractal`

Special layer tied to intent/effects.

### `bedrock`

OFS vocabulary for memory, regions, lanes, packets and `fault_*` intrinsics. As a block it unlocks the low-level operations (F4) and, when the block itself allocates, it is an **arena** (below).

Example:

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

### `bedrock { }` arena (A5.3)

A `bedrock { ... }` block (also `tectonic bedrock { }` and `bedrock vein f() { }`, which makes the whole body a block) in which **the block's own code allocates** is an arena: everything it allocates comes from a region that is released at once when the block exits, on **any** exit (end, `return`, `shatter`/`erode`, `?`), after the block's `seal`/`anchor`s. It still unlocks the F4 low-level operations. A `bedrock` that allocates nothing is just the low-level block (same code as before).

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
            ultimo = partes[0];          // text leaves as a copy
        }                               // the whole arena is released here
        i++;
    }
    echo(total);
    echo(ultimo);
}
```

- **What comes from the arena:** what the code written in the block allocates: concatenation and conversions to text, `[...]` and the growth of an `Array` created in the block, `forge m: Monolith`, `ofs_alloc`/`ofs_realloc` and the runtime's text and `Array` builtins. `ofs_free` of an arena block does nothing (it leaves with the region). The arena is **lexical**: a vein called from inside the block allocates on the normal heap (the compiler turns the arena off during the call), and an outer `Array` that grows inside the block stays on the heap. A `bedrock` inside another opens its own arena, which closes before the outer one.
- **Escape (rule):** a value that may live in the arena and goes outside it is handled like this: **`obsidian` text is copied to the heap** automatically (only if it really is in a live arena); **`Array`, `monolith`, pointer and geode** are `[ERRO DE ARENA arquivo:linha:col]` at compile time. "Outside" means: `return` from inside the block, assignment to a variable declared outside the block (local, parameter or global), a field or element of an outer object, `push`/`set` into an outer `Array`, an argument of a vein that keeps the parameter (per-vein analysis, the same idea as A6), of a vein value or of an unknown function, and runtime functions that keep the pointer (the window title). Copying a `monolith` with only numeric fields into an outer variable is allowed (it is a copy by value). C functions (`extern`/`rift`) do not keep their arguments (C convention); if one does, allocate outside the bedrock. Inside `abyss { }` the error is not raised: the programmer takes the risk.

```
[ERRO DE ARENA app.ofs:5:17]: valor alocado na arena do bedrock e guardado fora dele (a arena e liberada na saida do bloco)
  dica: aloque fora do bedrock o que precisa sair dele (so texto obsidian e copiado para fora automaticamente), ou use abyss { } para assumir o risco
```

- **In both modes:** the rule is decided at compile time (`ofscc/sediment.ofs`, after the `typeck`), the same for native code, the interpreter, crystallization and Fault Refract. Natively, `ofs_arena_open()` on entry and `ofs_arena_close()` as a synthetic anchor; the runtime (`stdlib/runtime/reservoir.ofs`) carves blocks out of 64 KB chunks that double (zeroed like `calloc`) and keeps the largest one for the next arena. In the interpreter, the `ofs_alloc` written in the block comes from the same runtime arena and text copied out goes through the same function (`ofs_arena_lift`).
- **Measured** (200 thousand iterations with 16 strings in an `Array`, a `monolith` and 1 KB of `ofs_alloc` per iteration, native `-O2`): with `bedrock` 1.9 MB and 0.38 s; the same loop in a plain block (with `ofs_free` of the buffer) 258 MB and 0.37 s.

#### Leak warning

A `forge p = ofs_alloc(n)` (or `malloc`, `calloc`, `realloc`, `ofs_realloc`) outside an arena whose pointer never reaches a `seal`/`anchor`, `ofs_free`, a call (owner), `return`, assignment, field, `Array` or geode produces a warning (not an error) on stderr, in both modes; a bare `ofs_alloc(n)` whose result is discarded too. `OFS_LEAK_WARN=0` silences it.

```
[AVISO DE VAZAMENTO app.ofs:3:24]: 'p' recebe ofs_alloc e nunca chega a um seal/ofs_free, return ou dono (o bloco vaza)
  dica: libere com seal { ofs_free(p) } logo depois, devolva ou guarde o ponteiro, ou aloque dentro de bedrock { } (a arena libera ao sair); OFS_LEAK_WARN=0 silencia
```

Tests: `ofs/tests/regress/bedrock_arena.ofs`, `arena_memory.ofs` (20 thousand iterations of 64 KB with `ulimit -v` of 256 MB in both modes), `arena_err_*.ofs`, `leak_warn.ofs`.

### `tectonic` alias

The parser accepts textual aliases such as:

- `tectonic fracture`
- `tectonic abyss`
- `tectonic fractal`
- `tectonic safe`
- `tectonic unsafe`
- `tectonic bedrock`

### Rules for `fracture`, `bedrock`, `tectonic` and `abyss` (F4)

The `typeck` requires a low-level block for operations that touch raw memory. The rule is the same in `ofs build` and `ofs run` (it comes from the `typeck`):

| Operation | `fracture` / `bedrock` / `tectonic` | `abyss` |
|---|---|---|
| `*p` (read) and `*p = v` (write) | allows | allows |
| `&x` | allows | allows |
| `as` with a pointer (`n as *u8`, `p as stone`, `s as *u8`, `p as *T`) | allows | allows |
| `fault_step`, `fault_memcpy`, `fault_memset` | allows | allows |
| `fault_call`, `fault_addr` | — | allows |
| `as` between a vein value and an address (`f as stone`, `n as vein(...)`) | — | allows |

- Address arithmetic goes through these operations: `p + 1` on a pointer is already a `[ERRO DE TIPO]`; use `fault_step(p, n)` or `((p as stone) + n) as *T`, both inside the block.
- Still free outside a block: calling `extern`/`rift vein` (even with pointer arguments or results, e.g. `forge buf = ofs_alloc(64)`), comparing a pointer with `null`, storing and passing pointers along, the bit intrinsics (`fault_count`, `fault_cut`, `fault_weave`...) and everything about typed vein values (using a vein's name as a value, storing it, passing it to C in a `vein(...)` parameter, calling `f(x)`).
- `tectonic X` counts as `X` (`tectonic abyss { }` = `abyss`); a bare `tectonic { }` counts as `fracture`. Nested blocks add up: inside `abyss`, everything is allowed.
- A whole vein can be marked: `fracture vein read(p: *u8) -> stone { return *p }`, `abyss vein call(f: stone) -> stone { return fault_call(f) }` (also inside `namespace` and `impl`). The body counts as the block. Code that must build with an `ofscc` older than this rule (the compiler itself, because of the seed, and the stdlib) uses a `fracture { }` block inside the vein, which every compiler understands.
- In the tree the block is an `NK_BLOCK` with the name in `val` (`"fracture"`, `"abyss"`...); `llvmgen` and the interpreter run it as a plain block (same IR).

**Migration.** Until **2027-01-09**, an operation outside a block is only a warning, on stderr (in `ofs run` stdout belongs to the program), and the program builds the same:

```
[AVISO DE FALHA app.ofs:12:15]: acesso por ponteiro '*p' (leitura ou escrita) fora de bloco de baixo nivel (libera: fracture, bedrock ou abyss)
  dica: fracture { forge v = *p; *p = v + 1 }  ou marque a vein: 'fracture vein f(...)'
[AVISO DE FALHA] 1 operacao(oes) de baixo nivel fora de bloco: viram erro em 2027-01-09; OFS_STRICT_FAULT=1 ja trata como erro
```

With `OFS_STRICT_FAULT=1` (the mode of the repository tests) the same line becomes `[ERRO DE FALHA arquivo:linha:col]` and the build stops with exit code 1. From 2027-01-09 on, strict mode becomes the default. The stdlib, runtime, compiler, tools, examples and tests already build without any warning.

```ofs
core main() {
    fog x: ingot = 10;

    fracture {
        shard p: *ingot = &x;   // p points to x
        *p = 42;
    }

    echo(x);  // prints 42
}
```

Tests: `ofs/tests/regress/fault_blocks.ofs`, `fault_err_*.ofs`, `fault_warn_default.ofs`.

### `fault_*` intrinsics

The bit ones work anywhere; `fault_step`, `fault_memcpy` and `fault_memset` require `fracture`/`bedrock`/`abyss`, and `fault_addr`/`fault_call` require `abyss` (table above):

- `fault_count(stone)` → count of 1 bits (popcount)
- `fault_fence()` → memory barrier
- `fault_prefetch(*stone)` → memory prefetch for the pointer's target
- `fault_trap()` → machine trap
- `fault_lead(stone)` → leading zeros
- `fault_trail(stone)` → trailing zeros
- `fault_swap(stone)` → byte swap
- `fault_spin_left(stone, stone)` / `fault_spin_right(stone, stone)` → bit rotation
- `fault_step(*stone, stone)` → typed pointer advance, in elements
- `fault_addr(vein)` → address of the `vein` as a `stone` (see section 11)
- `fault_call(endereco, args...)` → indirect call using the system calling convention (see section 11)
- `fault_cut(value, shift, width)` → extracts a bit field
- `fault_patch(base, shift, width, insert)` → replaces a bit field
- `fault_weave(mask, left, right)` → mixes the bits of `left` and `right` according to `mask`
- `fault_unreachable()` → marks the path as unreachable (generates `llvm.trap` + `unreachable`)
- `fault_memcpy(dst, src, len)` → block memory copy (`llvm.memcpy`); `dst` and `src` are pointers
- `fault_memset(dst, val, len)` → fills memory with the byte `val` (`llvm.memset`); `dst` is a pointer
- `fault_vload(p)` / `fault_vstore(p, v)` → **volatile** `*p` and `*p = v` (`load volatile`/`store volatile`): the optimizer neither merges nor removes the access. For hardware registers (MMIO). Same block and type rules as `*p`; in the interpreter, same as `*p`

Exact semantics (the same in the native build and in the `ofs run` interpreter):

- Everything is 64-bit, two's complement: `fault_count(-1)` = 64; `fault_lead(0)` = `fault_trail(0)` = 64; `fault_lead(-1)` = 0.
- `fault_spin_left`/`fault_spin_right`: 64-bit rotation (`llvm.fshl`/`llvm.fshr`); the distance is taken modulo 64 (`fault_spin_right(6, 65)` = 3).
- `fault_weave(mask, left, right)` = `(left & mask) | (right & ~mask)`: the bit comes from `left` where `mask` has 1 and from `right` where it has 0.
- `fault_trap()` and `fault_unreachable()` end the process with SIGILL (the interpreter does the same with `raise(SIGILL)`).
- `fault_fence()`/`fault_prefetch()` do nothing in the interpreter.
- In the interpreter pointers are real addresses: `fault_memcpy`/`fault_memset` copy/fill any size, and `fault_step`, `fault_addr` and `fault_call` work as in native code (see "In the interpreter (`ofs run`): the Rift").
- Test: `ofs/tests/regress/fault_intrinsics.ofs`.

These intrinsics cover operations that assembly already has and give OFS its own machine-oriented vocabulary.

### Atomics (`fault_atomic_*`)

Inside `fracture` (or `abyss`), on a pointer to `stone` (64 bits), with `seq_cst` ordering:

- `fault_atomic_load(p)`: reads the value.
- `fault_atomic_store(p, v)`: writes the value.
- `fault_atomic_add(p, v)`: adds and returns the previous value.
- `fault_atomic_cas(p, expected, new)`: swaps if the value equals `expected`; returns `true` if it swapped.

In `ofs run` these are plain reads and writes, because the interpreter runs one thread.

### `quartz`: inline assembly

`quartz` emits assembly directly into the LLVM IR, with a side effect (`sideeffect`) by default. It is only allowed in `abyss { ... }` or `abyss vein`; `fracture` and `bedrock` alone do not authorize assembly. `asm` remains the CLI command `ofs asm`, which generates a `.s` file.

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

- No output: `quartz { "nop" }`. With output: `quartz { ... } -> variable "=r"`; declare the scalar variable beforehand. The output constraint is optional (`=r` by default) and goes on the same line as the destination. `+r` reads and writes the destination; `=&r` marks an early-clobber output, which cannot share a register with an input.
- Inputs: `in "r" expression`, `in "{rdi}" expression` or `in "m" variable` (memory of a scalar variable). A single scalar output can be bound to a register. `$0` is the output, when there is one; the following inputs are `$1`, `$2`, etc. With no output, the first input is `$0`.
- Clobbers: put `melt "rdx" "memory"` after the instructions and inputs to declare altered registers and memory. LLVM does not discover these effects from the text; declare every additional effect.
- The default dialect is AT&T; `quartz att { ... }` is explicit and `quartz intel { ... }` selects Intel. A literal `$` is written `$$`: `"shlq $$32, %rdx"`.
- The text is architecture-specific. `OFSCC_TARGET` selects the target but does not translate x86-64 instructions to AArch64/Android. Use assembly appropriate to the target.
- In `ofs build`, LLVM compiles the snippet. In `ofs run`, the vein that contains `quartz` is loaded as native code in the same process; see [Execution model](COMPILED_LANGUAGE.md).

### Live editing: `ofs refract` (Fault Refract)

`ofs refract app.ofs` runs the program interpreted and, while it is open, swaps the veins you edit and save. The unit of swapping is the **vein**:

- The swap happens **between calls**: the next call of the vein uses the new version. A **loop** running in an edited vein (including the `while` of `main`) swaps at the next header (**OSR**, wave 4): the new loop continues with the local variables as they are, and the rest of the vein after it is also the new one; a new variable before the loop gets its initial value at swap time. If a variable before the loop changed type (or the loop is inside `cycle`/`match`/`bedrock`), the loop ends on the old version and the new one applies on the next call. Outside a loop, the running call ends on the old version.
- **State** carries on: existing globals keep their value (the initializer does not run again), and live arrays and objects do not change. A new global is created with its initial value.
- A **crystallized** (native) vein or one with `quartz` is recompiled into a new `.so`, together with the native veins that call it; the new version runs interpreted until the `.so` is ready (those with `quartz`, which cannot run interpreted, are compiled before the swap).
- The whole new program is checked first (syntax and types): with an error, nothing changes.
- A **compatible signature** swaps even with the vein in use: a new parameter at the end with a default value; the same return, which was `void`, a narrow integer where it was `stone`, `f32` where it was `crystal`.
- **A `monolith` with live instances migrates**: a new field gets the type's default value, a removed field disappears, the order may change and a numeric field may change type (the value is converted). Instances are rewritten in place.
- **Need a restart** (the swap is refused and the program continues with the old version): changing the signature incompatibly in a vein that a running vein still calls, or of a vein handed to C as a callback or used as a value; removing a vein that something running still calls; changing a live `monolith` field to a type that does not convert (e.g. `stone` → `obsidian`) or growing the `monolith` by more than 64 bytes; changing the type of a global; changing an `extern`; removing or reordering `strata` variants (adding at the end is allowed).

Example: `ofs/examples/refract_demo.ofs`. Command, messages and variables: [TOOLS.md](TOOLS.md). Mechanism: [COMPILER_ARCHITECTURE.md](COMPILER_ARCHITECTURE.md).

### Stratum and per-module permissions (`stratum`, `claim`, `caprock`)

Gradual safety (Idea 4) and per-module permissions (A5.4), as a single rule. Each file (the main one and every `attach`) is a **module** and declares at the top, before the code (comments, blank lines and `attach` may come before or between these lines), **how much** low-level code it uses and **which kind**:

```ofs
// raw_io.ofs
stratum fault          // optional: fault is the default
claim rift, abyss      // what the module uses

extern vein getenv(name: rune) -> rune
```

| Stratum | Low level | Blocks | `claim` |
|---|---|---|---|
| `stratum crust` | none: `*p`, `&x`, pointer `as`, memory `fault_*`, `extern`/`rift vein`, `quartz` are `[ERRO DE ESTRATO]` | `fracture`/`tectonic`/`abyss` are errors; `bedrock` only works as an arena (it does not unlock pointers) | none (`claim` in a `crust` file is an error) |
| `stratum fault` (default) | only inside the block that unlocks it (F4 rule, table above) | as in F4 | asks for what it uses |
| `stratum abyss` | anywhere in the file, no block needed | optional | counts as `claim rift, abyss, quartz` |

| Permission | Unlocks | Example |
|---|---|---|
| `claim rift` | declaring `extern vein` and `rift vein` (system calling convention, `abi c`) | `extern vein fopen(...)` |
| `claim abyss` | `abyss { }` blocks and `abyss vein` | `abyss { forge r = fault_call(f) }` |
| `claim quartz` | `quartz { }` (which still requires `abyss`, so `claim abyss` comes along) | `claim abyss, quartz` |
| `claim magma` | calling `magma.cast` (compile and load code at runtime; Idea 5). Missing it is always an error | `claim magma` |

- `fracture`/`bedrock`/`tectonic` need no claim: the `fault` stratum already accepts them; the `crust` stratum rejects them.
- `extern`/`rift vein` of an OFS runtime symbol (name starting with `ofs_`, e.g. `ofs_str_len`) needs no `claim rift`: it is the language itself, not foreign C code.
- **Whoever attaches a module sees what it asks for:** `ofs check` lists each module's stratum and claims (`[usa sem claim: ...]` and `[claim sem uso: ...]` when they do not match), and `ofs doc` shows `stratum`/`claim`/`caprock` badges on the module page.
- **The main program restricts attached modules** with `caprock` (main program only; in a module it is an error): `caprock rift, abyss` lets attached modules ask for at most that; `caprock crust` lets them ask for nothing. An attached module that asks for, uses, or is `stratum abyss` beyond the caprock is `[ERRO DE PERMISSAO main:line]` (always an error: caprock is opt-in). The runtime (`stdlib/runtime/`) is outside the caprock; so is the main program itself (its claims apply to itself).
- Relation with blocks: the stratum says **where** low-level code may appear (nowhere / in blocks / anywhere), blocks mark **the span**, and the claim says **which** power the module uses and is what attachers see. `abyss` names the block, the permission and the deepest stratum: the block unlocks a span, `claim abyss` allows the module to contain such a block, `stratum abyss` makes the whole file one block.
- Comment form: `//! claim rift` (and `//! stratum ...`) means the same. It is for code that must also build with an `ofscc` older than wave 5: the compiler itself (`ofs/ofscc/`), because of the `ofs/dist/ofscc` seed.
- The driver reads these lines as text (like `attach`) and does not pass them to the lexer; a directive after code, an unknown word (`claim lava`) or a repeated `stratum` is `[ERRO DE ESTRATO file:line]`.

**Migration (same as F4).** Until **2027-03-16**, use without the claim is only a warning on stderr, one message per module and permission, and the program builds the same:

```
[AVISO DE PERMISSAO app.ofs:3:17]: 'extern vein labs' sem 'claim rift' no topo do arquivo
  dica: acrescente a linha 'claim rift' no topo de app.ofs (quem anexa o modulo ve o que ele pede no ofs check)
[AVISO DE PERMISSAO] 1 uso(s) de baixo nivel sem 'claim' no topo do modulo: viram erro em 2027-03-16; OFS_STRICT_FAULT=1 ja trata como erro
```

With `OFS_STRICT_FAULT=1` (the same switch as F4, the repository test mode) it becomes `[ERRO DE PERMISSAO arquivo:linha:col]`. Stratum (`crust`) and `caprock` violations are always errors, because they only apply to whoever declares them. The repository's stdlib, runtime, compiler, tools, examples and tests already declare what they use and pass strict mode. Tests: `ofs/tests/regress/stratum_*.ofs`, `claim_*.ofs` and `stratum_mods/`.

### Compiling and loading OFS at runtime: `magma.cast` (Idea 5)

A program (under `ofs run` **and** as an `ofs build` binary) compiles a **mod** written in OFS while it runs and calls its veins: plugins, game scripts, mods. A mod is an OFS file with veins only (no `core main`; stdlib `attach` works). Stdlib module: `attach {magma}`.

```ofs
attach {magma}
claim magma                       // loading code at runtime is a permission

core main() {
    fog m = magma.cast("mods/forja.ofs");      // a path, or the source itself (text with \n)
    if (!magma.cooled(m)) {
        echo(magma.crack(m));                    // the compiler message; the program keeps going
        return;
    }
    fog forjar: vein(ingot) -> ingot = magma.vent(m, "forjar");
    echo(forjar(10));
    fog erro: vein(crystal) -> ingot = magma.vent(m, "forjar");
    if (erro == null) { echo(magma.crack(m)); }  // the mod's signature differs from the requested one
    magma.release(m);
}
```

- `magma.cast(source)` → a `stone` handle (always ≥ 1). A `source` with a line break is the code itself; otherwise it is a file path. Syntax, type, permission or load errors never take the program down: `magma.cooled(m)` is `false` and `magma.crack(m)` holds the compiler message (text sources show up as `<fonte>`).
- `magma.vent(m, "name")` → a **typed** vein value (F6). The type is the one of the place that stores the value (`forge f: vein(T) -> R = ...`, `=`, argument, `return`): the compiler passes it as the requested signature, and at runtime it is checked against the one declared in the mod (the `.so` manifest). Mismatch or missing vein: the value is `null` and `magma.crack(m)` says what differs. With no destination type (`forge f = magma.vent(...)`) it is a `[ERRO DE TIPO]`. Namespace veins use the program name (`"lava.grau"`).
- `magma.veins(m)` lists `name: signature`; `magma.release(m)` stops the mod from handing out veins (the code **stays loaded**: vein values, strings and addresses already handed out may be stored, the same caution as Refract wave 4); `magma.caprock("crust")` is the ceiling for the next mods (`"rift"`, `"rift, abyss"`…; `""` removes it).
- **Globals:** the mod does not see the program's globals and vice versa; they talk through arguments, return values and vein values (a mod may receive a program vein as a callback). The mod's globals are its own and start at load time. The same source (same generated code) gives the same `.so` and the **same module** (shared state); an edited mod is another `.so`, and the old version stays valid for whoever kept its veins.
- **Boundary:** signature types are the F6 ones (scalars, `obsidian`, `Array<T>`, vein values, `monolith` by name: both sides must declare it the same way). Rift limits under `ofs run`: up to 16 arguments in total (integers, `crystal`, `obsidian`); beyond that, a clear error.
- **Security:** calling `magma.cast` requires `claim magma` at the top of the file; it is **always an error** (`[ERRO DE PERMISSAO]`, no migration). In a `stratum crust` file it is `[ERRO DE ESTRATO]`; `stratum abyss` counts as `claim magma`. The `magma` module declares `claim rift, abyss, magma`, so a `caprock` without `magma` forbids attaching it. The mod is compiled in strict mode (`OFS_STRICT_FAULT=1`) with the `magma.caprock` ceiling applied to all of it (including the mod file and its `attach`es).
The CLI uses a temporary cache for each `ofs run` and `ofs refract` unless you set `OFS_MAGMA_CACHE`. Persistent cache paths below also apply to executables launched outside the CLI.

- **How it works:** the mod is compiled by `ofscc` in a separate process (`OFSCC_MODE=cast`: the `ir` output plus the `@__magma_manifest`), turned into a `.so` by clang (`-shared -fPIC -O2 -Wl,-Bsymbolic`) in a **cache keyed by the hash** of the generated IR (expanded source with its `attach`es, clang and system; `OFS_MAGMA_CACHE`, `$XDG_CACHE_HOME/ofs/magma` or `~/.cache/ofs/magma`) and opened with `dlopen` (`RTLD_LOCAL`); the mod's globals are initialized once (`__ofs_init_globals`). The mod uses the program's runtime (same heap, stdout and strings): under `ofs run` the `ofscc` is already linked with `-rdynamic`; `ofs build` links programs that use `magma.cast` with `--export-dynamic` (linking by hand: `-rdynamic`; without it, `magma.crack` says how).
- **Compiler and clang:** `OFS_MAGMA_OFSCC`; under `ofs run`, the running `ofscc` itself; otherwise `$OFSCC`, the `ofscc` next to the `ofs` on `PATH`, `~/.local/lib/ofs/ofscc`, `ofscc` on `PATH`, `/usr/local/bin`, `/usr/lib/ofs`. The mod's stdlib: `OFS_STDLIB_PATH` or the folder next to `ofscc`. clang: `OFS_MAGMA_CC` (or `OFS_QUARTZ_CC`), else `clang`. If one is missing, the error comes back in `magma.crack`. `OFS_VERBOSE=1` shows the `.so` and whether it came from the cache. Linux and macOS (on Windows, `magma.crack` says it does not exist yet).
- Example: `ofs/examples/magma_cast_demo.ofs` (mod in `ofs/examples/magma_mods/forja.ofs`). Tests: `ofs/tests/regress/magma/` and `magma_err_*.ofs`.

---

## 13. Standard library and packages

Relevant modules and packages already present in the project:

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

The `fs` module exposes:

- `fs.exists(path: obsidian) -> bool`
- `fs.size(path: obsidian) -> stone`
- `fs.read(path: obsidian) -> obsidian`
- `fs.write(path: obsidian, content: obsidian) -> bool`
- `fs.append(path: obsidian, content: obsidian) -> bool`

The `net` module exposes:

- `net.tcp_connect(host: obsidian, port: stone) -> stone`
- `net.tcp_send(fd: stone, data: obsidian) -> stone`
- `net.tcp_recv(fd: stone, max_len: stone) -> obsidian`
- `net.tcp_close(fd: stone) -> void`
- `net.tcp_listen(port: stone, backlog: stone) -> stone`
- `net.tcp_accept(server_fd: stone) -> stone`

The `http` module exposes:

- `http.get(ip: obsidian, port: stone, host: obsidian, path: obsidian) -> HttpResponse`
- `http.parse_status_code(response_text: obsidian) -> stone`
- `http.extract_body(response_text: obsidian) -> obsidian`

The `odl` module exposes HTML builders: each function returns the fragment as `obsidian`, and fragments nest by passing one as another's `children`. HTML is only the generated artifact; the source stays in OFS.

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

The `oes` module exposes CSS builders in the same style: each function returns the text of the rule or declaration.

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

The `oll` module exposes:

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

The `canvas` module exposes:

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

The `window` module exposes:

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

### Standard library modules

| Name | Description |
|---|---|
| `core` | Math helpers, predicates, factorial, Fibonacci |
| `math` | Primes, digit utilities, number reversal |
| `string` | String utilities: repeat, starts_with, is_empty |
| `io` | etch, etch_stone, etch_crystal, prompt, print_separator, print_header |
| `webserver` | HTTP response builder, MIME types, log helpers |
| `bedrock` | Cells, regions and bit-field helpers on the heap |
| `bedrock-packet` | Packet layout helpers over `bedrock` regions |
| `rift` | Rift wrappers (native library helpers) |
| `terminal-colors` | ANSI color output in the terminal |
| `memory-modes` | Documentation and helpers for the fracture/abyss/fractal modes |
| `test-lib` | Unit test utilities |

### Math functions (`stdlib/core.ofs`)

```ofs
vein abs(x: ingot) -> ingot
vein max(a: ingot, b: ingot) -> ingot
vein min(a: ingot, b: ingot) -> ingot
vein clamp(val: ingot, lo: ingot, hi: ingot) -> ingot
```

### `bedrock.ofs` helpers

- Cells: `bedrock_cell_new`, `bedrock_cell_read`, `bedrock_cell_write`, `bedrock_cell_add`, `bedrock_cell_sub`, `bedrock_cell_drop`.
- Regions: `bedrock_region_new`, `bedrock_region_read`, `bedrock_region_write`, `bedrock_region_add`, `bedrock_region_drop`, `bedrock_prefetch`.
- Views: `bedrock_view_at`, `bedrock_view_read`, `bedrock_view_write`.
- Fields and lanes: `bedrock_field_cut`, `bedrock_field_patch`, `bedrock_lane8_get/set`, `bedrock_lane16_le/be_get/set`, `bedrock_lane32_le/be_get/set`.
- Barrier: `bedrock_barrier`.

The purpose of this module is not to imitate another language's APIs, but to make low-level programming grow in OFS's own vocabulary. The lane helpers give an endianness-aware surface for ABI-oriented bit windows, without requiring manual shifts.

### `rift.ofs` and `bedrock_packet.ofs` helpers

- `rift.ofs`: `rift_text_size`, `rift_line`, `rift_banner`, `rift_report_line`. Lets you consume native system libraries through OFS APIs.
- `bedrock_packet.ofs`: `bedrock_packet_store`, `bedrock_packet_header`, `bedrock_packet_payload`, `bedrock_packet_opcode`, `bedrock_packet_lane`, `bedrock_packet_opcode_be16`, `bedrock_packet_tail_le16`, `bedrock_packet_set_opcode`, `bedrock_packet_set_lane`. Header and payload views over `bedrock` regions.

### OFS native runtime (Stack Magma)

The main implementation of the runtime and the standard library is written in OFS (`stdlib/runtime/`), with no runtime in another language:

| Subsystem | Module | Responsibility |
|---|---|---|
| **Magma** | `magma.ofs` | Bootstrap and orchestration of native runtime execution |
| **Reservoir** | `reservoir.ofs` | Memory allocation and management (`ofs_alloc`, `ofs_free`) |
| **Facet** | `facet.ofs` | Text and numeric conversion (`ofs_str_*`, `ofs_*_to_*`) |
| **Matrix** | `matrix.ofs` | Dynamic collections and vectors (`ofs_array_*`) |
| **Outlet** | `outlet.ofs` | Terminal input and output (`echo_*`, ANSI colors, formatting) |
| **Foundation** | `foundation.ofs` | Operating system and environment (`ofs_getenv`, `ofs_mod`, `ofs_exit`) |
| **Pulse** | `pulse.ofs` | High-precision monotonic clock and timers (`now_ms`, `sleep_ms`) |
| **Frame** | `frame.ofs` | Native window and surface management |
| **Impulse** | `impulse.ofs` | Input events: mouse and keyboard |
| **Prism** | `prism.ofs` | 2D pixel rasterization, geometry and surfaces |

All runtime primitives are compiled by `ofscc` directly to native LLVM IR.

---

## 14. Compiler commands

### Main compiler (`ofs`)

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

### Self-hosted compiler (`ofscc`) in its current state

`ofscc` already supports optimization and inspection modes through an environment bridge:

Variables:

- `OFSCC_INPUT`
- `OFSCC_OUTPUT`
- `OFSCC_C_OUT`
- `OFSCC_OPT` (`-O0`, `-O2`, `-O3`)
- `OFSCC_MODE` (`check`, `tokens`, `ast`)

Example:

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

Packages:

```bash
uncover fmt
infuse fmt
infuse {fmt:stable}
reinfuse fmt
```
