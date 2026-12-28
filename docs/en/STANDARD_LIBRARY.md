# OFS Standard Library Reference

The OFS standard library modules reside in `ofs/stdlib/`. Installed system modules are imported by name using the `attach` directive:

```ofs
attach {math}
attach {string}
attach {io}
```

During local development, specific files can be imported by relative or absolute file paths using the `F:` prefix:

```ofs
attach {F:../modules/my_module.ofs}
```

---

## 1. Core Modules

### `math.ofs`

Mathematical functions implemented purely in OFS:

- `square(x)`: Computes the square of a number (`x * x`).
- `cube(x)`: Computes the cube of a number (`x * x * x`).
- `sum_range(start, end)`: Calculates the inclusive range sum.
- `is_prime(n)`: Performs prime verification via odd divisor testing.
- `count_digits(n)`: Counts decimal digits in an integer.
- `sum_digits(n)`: Sums decimal digits.
- `reverse_number(n)`: Reverses decimal digits.
- `is_palindrome_number(n)`: Checks whether a number is numerically palindromic.

```ofs
attach {math}

core main() {
    echo(square(12));
    echo(is_prime(97));
}
```

### `string.ofs`

Text manipulation routines built atop runtime primitives:

- `repeat_str(text, count)`: Repeats a string by the specified count.
- `starts_with_char(text, char_code)`: Checks if the first byte matches the given ASCII code.
- `is_empty(text)`: Returns true if the string length is zero.

The native runtime additionally supplies `ofs_str_len`, `ofs_str_char_at`, `ofs_str_substr`, `ofs_str_concat`, `ofs_str_eq`, `ofs_str_contains`, and numeric formatting conversions.

### `strbuf.ofs`

Text buffer whose capacity doubles when full (amortized O(1) append). Use it when text is built in many steps or passes through several functions:

- `strbuf.create(capacity)`: creates an empty `StrBuf`.
- `strbuf.append(b, text)`, `strbuf.append_char(b, byte_code)`, `strbuf.append_int(b, n)`: append to the end.
- `strbuf.to_obsidian(b)`: returns a **copy** of the contents (the string does not change if the buffer keeps growing).
- `strbuf.length(b)`, `strbuf.clear(b)` (empties it, keeps the capacity), `strbuf.release(b)` (frees the memory).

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

It works the same in `ofs build` and `ofs run` (it uses raw runtime memory, which the interpreter reaches through the Rift).

**Strings and memory.** Strings have no GC or reference counting: `t = s` makes both variables point to the same text. The native compiler only reuses or frees memory when it proves nobody else sees the value: `s = s + x` / `s += x` on a local variable that is never copied elsewhere grow in place; the intermediate parts of `a + b + c` and an `f(a + b)` whose parameter is not stored are freed; local arrays that do not escape are freed at the end of their scope. If the variable is copied, stored in a field/array or passed to a function that keeps it, everything works as before (a new copy on every `+`).

### `io.ofs`

Terminal and console input/output:

- `etch(message = "", fallback = "")`: Shows the message **on the same line** and reads a line (without the Windows `\r`). An empty or blank line returns `fallback`; typed spaces are kept.
- `etch_stone(message = "", error = "Digite um numero inteiro.", attempts = 5, fallback = 0)`: Reads an integer (`[+/-]digits`, surrounding spaces ignored). An invalid answer prints `error` and asks again; after `attempts` invalid answers (or end of input) it returns `fallback`.
- `etch_crystal(message = "", error = "Digite um numero.", attempts = 5, fallback = 0.0)`: Reads a decimal (accepts `1.75` and `1,75`), same rules.
- `etch_split(message = "")`: Reads one line and returns the values separated by spaces or tabs (`Array<obsidian>`; `"1 2  3"` gives three texts). With the input ended, returns an empty list.
- `etch_eof()`: `true` when the last read reached the end of the input (Ctrl+D or a redirected file). With the input ended, `etch_stone` and `etch_crystal` return the fallback at once, without asking again until the attempts run out.
- Helpers: `etch_raw()`, `etch_trim(s)`, `etch_is_stone(s)`, `etch_is_crystal(s)`, `etch_to_crystal(s)`, `etch_is_space(c)`.
- `prompt(message)`: Prints the message (with a newline) and reads a line from standard input. Kept as it was; for new code, use `etch`.

```ofs
attach {io}

core main() {
    fog name   = etch("Name: ");
    fog city   = etch("City: ", "Cabedelo");
    fog age    = etch_stone("Age: ");
    fog height = etch_crystal("Height: ");
    echo(name + " is " + age + " years old");
}
```
- `print_separator(character, count)`: Emits a repeating delimiter line.
- `print_header(title)`: Formats and outputs a console section banner.

### `terminal_colors.ofs`

ANSI escape code constants and helpers for styled terminal output on compatible emulators.

### `wasm.ofs`

OFS layer for output, clock, randomness, and process exit in WebAssembly modules:

- `wasm.write(text)` and `wasm.println(text)`: write to stdout.
- `wasm.write_err(text)` and `wasm.error(text)`: write to stderr.
- `wasm.now_ms()`: milliseconds since the Unix epoch.
- `wasm.random()`: pseudorandom value in `[0, 1)`.
- `wasm.exit(code)`: exits through the host.

```ofs
claim rift
attach {wasm}

core main() {
    wasm.println("OFS inside WebAssembly");
    wasm.error("diagnostic message");
}
```

The module is implemented in OFS and imports `env.js_write`, `env.js_write_err`,
`env.js_exit`, `env.agora`, and `env.aleatorio`. The host must provide these
imports. `wasm.ofs` defines the host API; producing and linking a `.wasm` remains
the responsibility of the compiler and host workflow.

---

### `sort.ofs`

Stable sort and binary search for `Array<stone>`, `Array<crystal>` and `Array<obsidian>`. There are no generics yet: one trio of functions per type, with the suffix `stones`, `crystals` or `obsidians`. The module is `ofs/stdlib/sort.ofs`.

- **Sorting:** `sort.stones(a)` (and `crystals`, `obsidians`) sorts in place, ascending, stable, in O(n log n). `sort.stones_by(a, cmp)` takes your own comparator `cmp: vein(T, T) -> stone`, returning negative, zero or positive (also `crystals_by` and `obsidians_by`).
- **Checking:** `sort.is_sorted_stones(a)` (and `is_sorted_crystals`, `is_sorted_obsidians`) returns `bool`.
- **Searching:** `sort.search_stones(a, key)` returns the index of the first element equal to the key, or `-1`. `sort.lower_bound_stones(a, key)` returns the first index whose element is not less than the key (from `0` to `len`), useful for inserting in order. The `_by` versions take the comparator as the last argument.
- **Default comparators:** `sort.cmp_stone`, `sort.cmp_crystal` and `sort.cmp_obsidian`. `obsidian` compares by bytes (like `strcmp`).

To sort `stone` values by a key, use `stones_by` with a comparator that looks at the key. An empty array or one with a single element is accepted.

```ofs
attach {sort}

vein por_len(a: rune, b: rune) -> ingot { return ofs_str_len(a) - ofs_str_len(b); }

core main() {
    fog v: Array<ingot> = [5, 3, 9, 1];
    sort.stones(v);  // [1, 3, 5, 9]
    echo(sort.search_stones(v, 5));  // 2
    echo(sort.search_stones(v, 4));  // -1
    echo(sort.lower_bound_stones(v, 4));  // 2
    fog nomes: Array<rune> = ["gnaisse", "mica", "xisto"];
    sort.obsidians_by(nomes, por_len);  // mica, xisto, gnaisse (ties keep their order)
}
```

The test `ofs/tests/regress/sort_basic.ofs` covers the whole API, in native and interpreted mode.

### `json.ofs`

JSON reader and writer in pure OFS. A value is an id (`stone`) into a node pool (`-1` = missing/invalid). A node belongs to a single parent; use `json.clone` to reuse one.

- `json.parse(text) -> stone`: returns the root or `-1`; `json.last_error()` gives the message and the byte position. Accepts a BOM; rejects trailing garbage.
- `json.stringify(h)` (compact) and `json.stringify_indent(h, "  ")` (one line per child, like `JSON.stringify`).
- Constructors: `json.nul()`, `json.boolean(b)`, `json.int(n)`, `json.num(x)` (exact integers stay integers; others use `%.15g`; NaN/infinity become `null`), `json.str(s)`, `json.arr()`, `json.obj()`.
- Reading: `kind(h)` (constants `json.K_NULL`, `K_FALSE`, `K_TRUE`, `K_INT`, `K_FLOAT`, `K_STR`, `K_ARR`, `K_OBJ`), `get(o, key)`, `has(o, key)`, `at(a, i)`, `len(h)`, `keys(o)`, `key(h)`, `first/next` (child list), `as_str`, `as_num` (crystal), `as_int`, `as_bool`, `is_obj/is_arr/is_str/is_num/is_bool/is_null`.
- Writing: `put(o, key, v)` (replaces in place, keeps position), `push(a, v)`, `remove(o, key)`, `clone(h)`.
- `json.reset()` empties the whole pool.

Notes: OFS strings cannot hold NUL, so `\u0000` is dropped; a lone surrogate becomes U+FFFD; unknown escapes and raw control characters inside strings are errors; numbers follow the JSON grammar (integers up to 18 digits become integers, longer ones are kept as float text and printed as they were written). Duplicate keys are kept (`get` returns the first). `get`/`put` are linear in the number of children of the object.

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

Text-keyed map and set (FNV-1a, linear probing with tombstones, grows past 3/4 load). Maps live in a global pool: `textmap.new()` returns the id.

- `textmap.set(m, key, v)` (integer), `set_str(m, key, text)`.
- `get(m, key)` (`-1` if missing), `get_or(m, key, default)`, `get_str(m, key)` (`""` if missing), `has`, `remove`, `len`, `clear` (keeps capacity).
- `keys(m) -> Array<obsidian>`: live keys in table order (not insertion order).

`textset` (same file): `textset.new()`, `add`, `has`, `remove`, `len`, `clear`, `items` (array of keys).

```ofs
attach {textmap}

core main() {
    fog m = textmap.new();
    textmap.set(m, "ana", 31);
    textmap.set_str(m, "city", "Recife");
    echo(textmap.get(m, "ana"));
    echo(textmap.get_or(m, "bia", -1));
    echo(textmap.get_str(m, "city"));
    textmap.remove(m, "ana");
}
```

### `map.ofs`

Generic `Map<K, V>` collection backed by `textmap` and `hashmap`, typed at compile time:

- `map.new<K, V>() -> Map<K, V>`
- Methods: `set(k, v)`, `get(k, fallback)`, `get_or(k, fallback)`, `has(k)`, `remove(k)`, `len()`, `clear()`, `keys() -> Array<K>`, `values() -> Array<V>`.

### `conduit.ofs` (channels between plumes) and `clasp` (lock)

```
attach {conduit}
forge c = conduit.new<stone>(8)           // Conduit<T>, fixed capacity
forge t = plume(geode () -> void { c.send(10); c.close() })
forge v = c.recv()                         // 10
t.join()
forge m = clasp.new()                      // Clasp
m.lock()
m.unlock()
```

- `conduit.new<T>(cap) -> Conduit<T>` (minimum capacity 1). It is a circular queue:
  - `send(v)` waits if the queue is full;
  - `recv()` waits if it is empty and not closed; closed and empty, it `throw`s;
  - `try_recv(out: Array<T>) -> bool` does not wait: if there is a value, it pushes it into `out` and returns `true`;
  - `close()` closes the channel; `len()` returns the number of values.
- `clasp.new() -> Clasp`: `lock()` and `unlock()`. The lock is not reentrant.
- Waiting and locking use the runtime primitives `fault_plume_*`. On native they are `pthread_mutex`/`pthread_cond`: a deadlock with live but blocked plumes hangs the process; the deadlock error only appears when no plume is alive. In `ofs run`, see `plume`.
- `Conduit<T>` and `Clasp` follow the pattern of `Map<K, V>` and `map.new`.

### `sieve.ofs`

Regular expressions in pure OFS. The pattern becomes a Thompson NFA and the search runs on a Pike VM: linear time in the text, no backtracking (`(a*)*b` against 30 `a` is instant). Leftmost-first matching, as in Perl/Python. Matching walks UTF-8 characters: `.`, classes and accented literals match a whole character.

- `sieve.compile(pattern)`: returns a reusable handle (stone), or `-1` if the pattern has an error. The error text is in `sieve.crack()` (empty after a successful compile).
- `sieve.test(re, s)`: is there a match in `s`?
- `sieve.find(re, s)` / `sieve.find_from(re, s, pos)`: start (byte) of the first match, or `-1`. They keep the last match in the handle.
- `sieve.match_end(re)`: end (byte, exclusive) of the last match, or `-1`.
- `sieve.group(re, n)`: text of group `n` of the last match (`0` = whole match); a group that did not participate or does not exist gives `""`.
- `sieve.find_all(re, s)`: `Array<obsidian>` with all matches (includes empty ones, like Python's `findall`).
- `sieve.replace(re, s, rep)`: replaces all matches; `$0`..`$9` are groups and `$$` becomes `$`.
- `sieve.split(re, s)`: `Array<obsidian>` with the pieces between matches; an empty match does not split.

Syntax: literals; `.` (any character except newline); classes `[a-z]`, `[^...]`, `[]x]`; escapes `\d \w \s \D \W \S`, `\n \t \r \f \v` and `\` + punctuation as a literal; quantifiers `* + ? {m} {m,} {m,n}`, with a following `?` for the lazy form (`*?`, `{m,n}?`); anchors `^` and `$` (start and end of text, no multiline); alternation `|`; capturing groups `( )` and non-capturing `(?: )`. `\w` is ASCII plus Latin-1 and Latin Extended-A letters. No backreferences, `\b` or lookaround: using them is a compile error. Limits: `{m,n}` up to 1000 and 200000 instructions per pattern.

Handles live in a module-global registry: compiling the same pattern in a loop accumulates handles (compile once and reuse).

```ofs
attach {sieve}

core main() {
    fog re = sieve.compile("(\\d+)-(\\d+)");
    if (sieve.test(re, "tel 12-34")) {
        echo(sieve.group(re, 2));                       // 34
    }
    echo(sieve.replace(sieve.compile("(\\w+)@(\\w+)"), "joao@casa", "$2:$1"));  // casa:joao
    fog parts = sieve.split(sieve.compile(",\\s*"), "a, b,c");  // [a, b, c]
}
```

Works the same in `ofs build` and `ofs run` (test `sieve_basic`).

### `regex.ofs`

A short-name facade over `sieve` for projects that prefer the conventional `regex` name. It uses the same engine, syntax, UTF-8 behavior, limits, and global handle registry documented above. Use `attach {sieve}` to access the full API directly.

- `regex.compile(pattern)`, `regex.crack()`: compile and read the latest error message.
- `regex.test(re, text)`: test whether a match exists.
- `regex.find(re, text)` / `regex.find_from(re, text, start)`: start byte offset or `-1`.
- `regex.match_end(re)` / `regex.group(re, n)`: exclusive end and group from the last match.
- `regex.find_all(re, text)`, `regex.replace(re, text, replacement)`, `regex.split(re, text)`: bulk operations.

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

UTF-8 characters over byte strings. A byte that does not start a valid sequence (stray, truncated, overlong, surrogate, above U+10FFFF) counts as its own character with the byte's value, so no function fails on invalid input.

- `utf8.len(s)`: number of characters.
- `utf8.next(s, i)`: byte index of the next character; outside the text it returns `i`.
- `utf8.cp_at(s, i)`: code point of the character at `i` (`-1` outside the text).
- `utf8.encode(cp)`: UTF-8 text of the code point (outside 0..U+10FFFF or a surrogate becomes U+FFFD).
- `utf8.valid(s)`: is the text valid UTF-8?
- `utf8.chars(s)`: `Array<obsidian>`, one character per position.
- `utf8.sub(s, start, count)`: slice by characters.
- `utf8.upper(s)` / `utf8.lower(s)`: cover ASCII, Latin-1 Supplement (ç→Ç, ã→Ã, é→É, ñ→Ñ, ÿ→Ÿ) and Latin Extended-A (ő→Ő, ł→Ł). Other characters (ß, µ, ı, İ, ŉ, ſ...) stay unchanged.

```ofs
attach {utf8}

core main() {
    echo(utf8.len("João ação"));        // 9
    echo(utf8.sub("João", 1, 2));       // oã
    echo(utf8.upper("ação"));           // AÇÃO
    echo(utf8.valid("ok"));             // true
}
```

Works the same in `ofs build` and `ofs run` (test `utf8_basic`).

### `chrono.ofs`

Time, dates and durations. The API is the same on Linux, Android and macOS (`chrono.ofs`) and on Windows (`chrono_windows.ofs`): `attach {chrono}` picks `chrono_windows.ofs` by itself on a Windows target, so the code does not change; the `chrono` namespace is the same.

- **Clocks:** `now_ms()` (milliseconds since 1970-01-01 UTC), `unix()` (seconds), `mono_ns()` and `mono_ms()` (monotonic: never go back; use only for differences), `sleep_ms(ms)`.
- **Dates:** `utc(t)` and `local(t)` return a `DateTime` with the fields `year`, `month` (1-12), `day`, `hour`, `min`, `sec`, `wday` (0 = Sunday), `yday` (1 to 366) and `offset` (seconds east of UTC; 0 in `utc`). `make_utc(y, mo, d, h, mi, s)` is the inverse; day, hour, minute and second values past their limit normalize on their own.
- **Text:** `format(t, fmt)` formats `t` in UTC and `format_tm(dt, fmt)` formats a `DateTime` (for example `local(t)`). Specifiers: `%Y %y %m %d %e %H %I %M %S %p %j %a %A %b %B %w %z %F %T %%`, with English names. An unknown specifier is output as is. OFS has no function overloading, hence the two names.
- **Parse:** `parse_iso(s)` returns seconds and `parse_iso_ms(s)` milliseconds, for `YYYY-MM-DD` or `YYYY-MM-DDTHH:MM:SS[.fff][Z|+HH:MM|-HH:MM]` (accepts `T`, `t` or a space). Without a zone, UTC is assumed. Malformed text or a date that does not exist (Feb 30, month 13, hour 24, second 60) returns `chrono.BAD_TIME`.
- **Durations** (always in milliseconds): `ms(n)`, `sec(n)`, `min(n)`, `hours(n)`, `days(n)` and `fmt_duration(ms)`, which returns `1h 02m 03s`, `2m 03s`, `3s` or `250ms` (a negative value gets a `-` in front).

`utc`, `make_utc`, `format`, `parse_iso` and the durations give the same result on every machine, under `ofs run` and `ofs build`. `local`, `now_ms`, `unix` and the monotonic clocks depend on the machine and its time zone. On Windows, `local()` applies the current daylight-saving rule to any `t`.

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

Pseudorandom numbers with xoshiro256** (state expanded from the seed by splitmix64) and system entropy. With `random.seed(n)` the sequence is fixed and identical under `ofs build` and `ofs run`. Without `seed`, the seed comes from the clock and the pid. On Windows, `attach {random}` picks `random_windows.ofs` (`BCryptGenRandom`) by itself.

- **Generator:** `seed(n)`, `next_u64()` (u64), `int(lo, hi)` (stone in `[lo, hi]`, unbiased: rejects the range left over by the modulus), `float()` (crystal in `[0, 1)`, 53 bits), `chance(p)` (bool), `shuffle(arr)` (shuffles an `Array<stone>` in place, Fisher-Yates) and `choice(arr)` (one element; `0` if the array is empty).
- **System entropy** (not reproducible): `secure_u64()` (u64), `secure_bytes(n)` (obsidian with `2n` lowercase hex digits; `obsidian` is NUL-terminated text and cannot hold the byte 0) and `secure_fill(p, n)` (fills `n` raw bytes starting at `p`, returns `bool`). Uses `getrandom(2)` and falls back to `/dev/urandom`. If the system gives no entropy, the program exits with code 1.

Linux and Android use `random.ofs`. Windows uses `random_windows.ofs`, with the same API: entropy comes from `BCryptGenRandom` and the seed from `GetSystemTimeAsFileTime` plus the process id. The generator sequence is the same in both.

```ofs
attach {random}

core main() {
    random.seed(42);
    echo(random.int(1, 6));                  // fixed-seed die
    fog deck: Array<ingot> = [1, 2, 3, 4, 5];
    random.shuffle(deck);
    echo(random.chance(0.25));
    echo(ofs_str_len(random.secure_bytes(16)));   // 32
}
```

## 2. Web Stack Modules

### `odl.ofs`

Programmatic API for constructing ODL / HTML semantic document trees:

- **Structural elements**: `document`, `meta`, `css`, `icon`, `script`, `script_module`.
- **Semantic containers**: `div`, `section`, `article`, `nav`, `header`, `main`, `footer`.
- **Typography and text**: `a`, `img`, `p`, `h1`, `h2`, `h3`, `strong`, `span`.
- **Forms and lists**: `ul`, `ol`, `li`, `form`, `label`, `input`, `button`.
- **Tables and code**: `table`, `table_id`, `code_block`.
- **Low-level nodes**: `tag`, `void_tag`, `attr`, `text`.

### `oes.ofs`

Programmatic API for generating OES / CSS styling rules:

- `prop(name, value)`: Emits individual style properties.
- `rule(selector, body)`: Declares selector rule blocks.
- `media(query, body)` / `supports(query, body)` / `layer(name, body)`: Responsive groupings and cascade layers.
- `keyframes(name, frames)` / `frame(step, body)`: Keyframe animation sequences.
- `var(name, value)` / `use(name)`: Token declarations and references.
- `transition(...)` / `animation(...)`: Motion primitives.

### `webserver.ofs`

Native HTTP server and protocol helpers:

- HTTP method constants (`GET`, `POST`, `PUT`, `DELETE`).
- HTTP status codes (200, 201, 400, 404, 500) and descriptions (`status_text`).
- MIME type resolution (`get_mime_type`) for HTML, CSS, JS, JSON, text, ODL, and OES.
- HTTP response encapsulation (`http_response`) with headers.
- Structured JSON fragment emission (`json_string`, `json_number`).
- Request logging utilities (`log_request`).
- Execution loops: `serve_once`, `serve_forever`, `serve_html_once`, `serve_html_forever`.

### `webui.ofs`

Reusable UI component library built on ODL and OES:

- Themes: `theme_dark()`, `theme_light()`.
- Layout components: `page`, `nav`, `hero`, `panel`, `grid`, `card`, `stack`.
- Controls: `button`.
- Server launcher: `serve`.

---

## 3. Native Visual Modules

### `canvas.ofs`

Low-level 2D raster pixel buffer rendering:

- Surface allocation and deallocation (`canvas.create`, `canvas.destroy`).
- Surface clearing (`canvas.clear`).
- Drawing primitives: individual pixels (`set_pixel`), rectangles, lines, and bitmap font text.
- Image export to binary PPM without third-party libraries.
- **Buffer format** (`cv.buffer`): 1 pixel = `u32` (4 bytes), already in the window's channel order with alpha `0xFF`. The default order (X11) is `0xFFRRGGBB`; with `canvas.set_rgba_order(true)` (enabled by `oal_android`) it is `0xFFBBGGRR`, Android's `RGBA_8888`. Functions take and return `0xRRGGBB` colors. Code that writes the buffer directly uses `canvas.pixel_of(rgb)`/`rgb_of(px)`, `canvas.read_px`/`write_px`/`px_ptr`, and `canvas.alloc_pixels(w, h)`. It used to be 8 bytes (one `stone`) per pixel.

### `gpu.ofs`

GPU-accelerated drawing behind one API (phase G1 of the GPU plan; see `plans/pendente/atualizaçoes/README-pendencias-gpu.md`). Two backends share the same names:

- `gles`: OpenGL ES 3 + EGL, in `ofs/stdlib/gpu_gles.ofs`. The libraries (`libEGL.so.1`, `libGLESv2.so.2`; on Android `libEGL.so`/`libGLESv3.so`, and `libX11.so.6` for the window) are opened with `dlopen` on the first call. There is no link dependency: without the library, nothing breaks.
- `cpu`: the `canvas` (CPU drawing), used when the GPU does not open.

```ofs
attach {gpu}

core main() {
fog g = gpu.open("Game", 800, 600);     // window (X11 with DISPLAY); no screen: headless
fog tex = gpu.texture_png(g, "hero.png"); // PNG (png.ofs) -> texture
while (gpu.frame_begin(g)) {              // false when the window closes
    gpu.clear(g, 0x202030);
    gpu.triangle(g, 10.0, 10.0, 200.0, 10.0, 10.0, 200.0, 0xFF0000);
    gpu.sprite(g, tex, 100.0, 100.0, 1.0, 0.0);   // x, y, scale, degrees (rotates around the center)
    gpu.frame_end(g);                     // batch sent, buffer swap (vsync)
}
fog st = gpu.stats(g);                  // st.frames, st.avg_us, st.p99_us, st.max_us, st.draws
gpu.close(g);
}
```

**Backend choice.** Environment variable `OFS_GPU`:

| Value | Effect |
|---|---|
| (empty) | tries GLES; if EGL/GLES does not open, uses `cpu` |
| `gles` | requires GLES: without it, `gpu.ok(g)` is false and `gpu.crack()` gives the reason |
| `cpu` | forces the `canvas` |

`OFS_GPU_HUD=1` writes to stderr, once per second, the frame count, average and maximum time (µs), and draw calls.

**API**

- Opening: `gpu.open(title, w, h)` (window if `DISPLAY` is set, otherwise headless), `gpu.open_headless(w, h)` (no screen: EGL surfaceless + FBO, for tests), `gpu.open_native(disp, win, w, h)` (an existing native window: the hook point for phase G3 on Android, see below).
- State: `gpu.ok(g)`, `gpu.backend(g)` (`"gles"`, `"cpu"` or `"nenhum"`), `gpu.is_window(g)`, `gpu.width(g)`, `gpu.height(g)`, `gpu.crack()`, `gpu.exige_gles()`.
- Frame: `gpu.frame_begin(g) -> bool`, `gpu.frame_end(g)`, `gpu.clear(g, rgb)`.
- Custom shader: `gpu.shader(g, vs, fs) -> stone` (0 = error, see `gpu.crack()`), `gpu.use_shader(g, sh)` (0 goes back to the default). Vertex contract (GLSL ES 3.00, `#version 300 es`): `layout(location = 0) in vec2 a_pos` (NDC), `location = 1 in vec2 a_uv`, `location = 2 in vec4 a_col`; the fragment uses `uniform sampler2D u_tex`. On `cpu` it returns 0.
- Drawing: `gpu.triangle(g, x0, y0, x1, y1, x2, y2, rgb)` and `gpu.sprite(g, tex, x, y, scale, degrees)`. Coordinates are in pixels, origin at the top-left, `crystal` values (`10.0`). Sprites and triangles accumulate vertices and each texture produces **one** draw call (flush on texture change, on `clear` and on `frame_end`).
- Textures: `gpu.texture_rgba(g, w, h, px)` (`0xAARRGGBB` pixels, `u32`, row 0 at the top), `gpu.texture_png(g, path)` (0 = error), `gpu.canvas_texture(g, cv, tex)` (tex = 0 creates; tex > 0 updates with `glTexSubImage2D`, same size).
- Read-back: `gpu.read_pixels(g) -> Canvas` (row 0 at the top; on `cpu` it returns the frame's own canvas).
- Statistics: `gpu.stats(g) -> GpuStats` with `frames`, `avg_us`, `p99_us`, `max_us`, `draws` (draw calls of the last frame). Time is measured between `frame_begin` and `frame_end`.
- Closing: `gpu.close(g)`.
- Android surface (G3, `gles` only): `gpu.surface_attach(g, anw, w, h) -> bool` creates the EGL surface on the `ANativeWindow` and makes it current with the existing context; `gpu.surface_drop(g)` releases the surface (keeps the context and textures); `gpu.surface_ok(g) -> bool` says whether the surface is attached and the last swap succeeded.
- Full-window drawing: `gpu.sprite_rect(g, tex, x, y, w, h)` stretches the whole texture into the rectangle (width and height independent); `gpu.texture_filter(g, tex, linear)` selects the magnification filter (`true` = linear, `false` = nearest).
- `gpu.canvas_texture` with a different size re-specifies the same texture (`glTexImage2D` on the same name), without creating another one.

**Limits of this phase.** One GLES context per process. Wayland is phase G2 (for now the X11 window runs through XWayland, if present). On Android the EGL surface over the `ANativeWindow` is phase G3. The `cpu` backend does not rotate as precisely (nearest-neighbour sampling) and reports `draws` = 0.

**Android (G3).** `gpu_gles.open_native(0, anw, w, h)` opens the default display (`eglGetDisplay(EGL_DEFAULT_DISPLAY)`), the GLES 3 config and the surface with `eglCreateWindowSurface(dpy, cfg, anw, 0)`, and `gpu.open_native` (with `disp = 0`) returns the handle. What G3 still has to do: obtain the `ANativeWindow*` from `android.ofs` and call `gpu.open_native` in `onWindowCreated`, and recreate the surface on `onPause`/`onResume` (the context and textures are lost when the surface goes away; reload the textures).

**Tests.** `bash ofs/tests/gpu/run.sh` runs `gpu_basico.ofs` (triangle, a 200-sprite batch in one draw call, PNG, canvas texture, pixel read-back) on both backends, as a native build and under `ofs run`, and compares with `gpu_basico.<backend>.expected`. Without EGL/GLES the GLES test prints `skip` and exits 0. The examples `ofs/examples/gpu/triangulo.ofs` and `sprites.ofs` open a window if `DISPLAY` is set; without a screen they run headless and print the result.

#### Vulkan (`gpu_vulkan.ofs`, phase G4)

A Vulkan 1.0 backend with the same surface as `gpu_gles` (same names and signatures), in `ofs/stdlib/gpu_vulkan.ofs`. `libvulkan.so.1` (Android: `libvulkan.so`) is opened with `dlopen`, and the functions come from `vkGetInstanceProcAddr` / `vkGetDeviceProcAddr`. Without the library, `open_*` returns false and `gpu_vulkan.crack()` says why. The `gpu` module does not dispatch to it yet (see the GPU plan).

```ofs
attach {gpu_vulkan}

core main() {
    if (!gpu_vulkan.open_headless(128, 96)) { echo(gpu_vulkan.crack()); return; }
    gpu_vulkan.begin();
    gpu_vulkan.clear(0x202030);
    gpu_vulkan.triangle(4.0, 4.0, 60.0, 4.0, 4.0, 50.0, 0xFF0000);
    gpu_vulkan.end();                     // returns the frame's draw calls
    gpu_vulkan.close();
}
```

- Opening: `open_headless(w, h)` (offscreen), `open_window(title, w, h)` (X11 with a FIFO swapchain), `open_native(disp, win, w, h)` (X11, existing window), `open_wayland(disp, surf, w, h)` and `open_android(anw, w, h)` (they compile; not tested).
- Frame and drawing: `begin() -> bool` (false = window closed), `clear(rgb)`, `triangle(...)`, `sprite(tex, x, y, scale, degrees)`, `end() -> stone` (draw calls), `draws()`, `read_rgba(buf)` (RGBA, row 0 at the bottom, as GL).
- Textures: `texture_pixels(w, h, px)`, `texture_canvas(w, h, px, rgba_order)`, `texture_update(tex, px)`, `tex_width(tex)`, `tex_height(tex)`.
- Programs: `shader(vs, fs) -> stone` (0 = error), `use_shader(p)` (0 = default).
- State: `ok()`, `width()`, `height()`, `is_window()`, `device_name()`, `crack()`, `close()`.
- Extras (same names as `gpu_gles`): `sprite_rect(tex, x, y, w, h)`, `texture_filter(tex, linear)`, `texture_respec(tex, w, h, px, rgba_order)` (same handle, new size), `has_surface()`, `swap_ok()`, `surface_attach(anw, w, h)` (only with `open_android` and the context's size; otherwise returns `false` and `crack()` says why) and `surface_drop()` (releases the swapchain and surface; the device and textures stay).

**Choosing the GPU.** `OFS_VK_DEVICE=<part of the name>` (for example `llvmpipe` for lavapipe in CI, `RADV` for AMD). Without the variable: discrete > integrated > virtual > CPU.

**Shaders.** The default program uses SPIR-V embedded in `ofs/stdlib/gpu_vulkan_spv.ofs`, generated by `ofs/tools/spirvc.ofs` from `ofs/stdlib/shaders/sprite.vert` and `sprite.frag` (compiled with `libshaderc_shared.so.1`). To regenerate:

```sh
OFS_SEMI=off OFS_STDLIB_PATH=$PWD/ofs/stdlib bash src/packaging/linux/ofs run ofs/tools/spirvc.ofs
```

`shader(vs, fs)` accepts the same GLSL ES 3.00 as GLES, but compiles it at run time with `libshaderc`; without it, it returns 0 and sets `crack()`. On Android, use only the default program.

**Tests.** `bash ofs/tests/gpu/vulkan.sh`: `vulkan_basico.ofs` replays the `gpu_basico` scenes on lavapipe and on the real GPU (native and `ofs run` match; the only line that changes is `backend=`), `vulkan_janela.ofs` presents frames in an X11 window (needs `DISPLAY`), and the script checks that the embedded SPIR-V is up to date. Without Vulkan or a device, the tests print `skip`.

**Performance** (5000 sprites per frame, 200 frames, native build, RADV): Vulkan ~580 µs per frame; GLES through the same headless EGL ~650 µs.

**Limits.** One context per process. The swapchain is not recreated (window resizing is not handled). `read_rgba` is slow (a per-byte loop in OFS). A batch above 65536 vertices is submitted mid-frame, with no cost to the program. Wayland and Android have not been tested on hardware.

### `vecmath.ofs`

3D vectors and matrices (phase G5). A vector is an `Array<crystal>` of 3 or 4 values; a matrix is an `Array<crystal>` of 16 values in **column-major** order (as in OpenGL: element (row `r`, column `c`) is at `m[c * 4 + r]`). Everything is `crystal` (f64); `gpu3d` converts to f32 when uploading to the GPU.

- Vectors: `v3(x, y, z)`, `v4(x, y, z, w)`, `v3_add`, `v3_sub`, `v3_scale`, `v3_dot`, `v3_cross`, `v3_len`, `v3_norm` (zero stays zero).
- Matrices: `mat4_identity()`, `mat4_mul(a, b)` (a * b: applies `b` before `a`), `mat4_translate(x, y, z)`, `mat4_scale(x, y, z)`, `mat4_rotate(axis_x, axis_y, axis_z, radians)` (rotation around the axis, normalized), `mat4_perspective(fovy, aspect, near, far)` (OpenGL clip, z in -1..1), `mat4_ortho(left, right, bottom, top, near, far)`, `mat4_look_at(eye, target, up)`, `mat4_transpose(m)`, `mat4_inverse(m)` (Gauss-Jordan; a singular matrix returns the identity), `mat4_det(m)`, `mat4_normal(m)` (inverse transpose, for normals), `mat4_mul_v4(m, v)`, `mat4_point(m, x, y, z)` (point divided by w).
- Constant: `vecmath.PI`.

```
attach {vecmath}
forge m = vecmath.mat4_mul(vecmath.mat4_perspective(0.9, 1.33, 0.1, 100.0),
                           vecmath.mat4_translate(0.0, 0.0, -5.0));
```

Does not change `math.ofs`. Uses `sin`, `cos`, `tan`, `sqrt` and `fabs` from libm.

### `gpu3d.ofs`

3D on top of the `gpu` module (phase G5): meshes, camera, light, textures and depth-tested drawing. Backends: **GLES 3** (`gpu3d_gles.ofs`, the default when EGL opens) and **Vulkan** (`gpu3d_vulkan.ofs`, with `OFS_GPU=vulkan`). With `OFS_GPU=cpu` or with neither, `gpu3d.begin` returns `false` and `gpu3d.crack()` explains why. Vulkan uses a D32 depth pass on the same offscreen as 2D, host-visible vertex and index buffers, a pipeline with depth test, 128 bytes of push constants (matrix, normal, colour and light) and the base texture through a descriptor set; the GL matrix is corrected (y down, depth 0..1) before upload. Both backends give the same image, with 1-unit rounding differences on a few pixels.

- **Meshes** (integer ids; `-1` on error): `mesh_cube()` (24 vertices, 12 triangles), `mesh_plane(n)` (plane in XY from -1 to 1, `n x n` quads), `mesh_sphere(stacks, slices)` (radius 1), `mesh_vertices(id)`, `mesh_triangles(id)`, `mesh_hash(id)`.
- **`.o3d` file** (little-endian): `mesh_save(id, path)` and `mesh_load(path)`. Header `O3D1`, `u32` nv, `u32` ni, then nv × (position, normal, uv as f32) and ni × `u32`.
- **Camera and light**: `camera(g, ex, ey, ez, tx, ty, tz, fovy, near, far)` (aspect from the frame size), `set_camera(view, proj)` (ready matrices), `light(dx, dy, dz, ambient, diffuse)` (direction *towards* the light; Lambert + ambient).
- **Textures** (ids; `0` = white): `texture_rgba(g, w, h, bytes)` (R,G,B,A per pixel, row 0 at the top; `0` on error), `texture_checker(g, w, h, color1, color2, cell)`. Nearest-neighbour sampling.
- **Frame**: inside `gpu.frame_begin` / `gpu.frame_end`:

```
gpu3d.begin(g);                       // after gpu.frame_begin(g)
gpu3d.clear(g, 0x202030);             // colour and depth
gpu3d.camera(g, 0.0, 1.6, 4.0, 0.0, 0.0, 0.0, 0.9, 0.1, 100.0);
gpu3d.draw_mesh(g, cube, model, tex);            // white tint
gpu3d.draw_mesh_rgb(g, sphere, model, 0, 0xFF0000);  // red tint
gpu3d.end(g);                         // before gpu.frame_end(g)
```

`gpu3d.end` blits the 3D image into the frame target (the headless FBO or the window). That is why `gpu.read_pixels` returns the 3D image, and 2D drawing (`gpu.triangle`, `gpu.sprite`) can come after `gpu3d.end` in the same frame.

Hand-built meshes: `gpu3d.mesh_new(nv, ni)` returns an id with `nv` vertices and `ni` indices; `gpu3d.mesh_put_vertex(id, i, px, py, pz, nx, ny, nz, u, v)` and `gpu3d.mesh_put_index(id, i, v)` fill it (out-of-range indices are ignored). This is how `gltf.ofs` builds its meshes.

**Limits of this phase:** no freeing of mesh or texture memory, no multiple cameras per frame. glTF is partial: see `gltf.ofs`. The X11 window with 3D works: the example `ofs/examples/gpu/gltf_viewer.ofs` opens a window and spins the model (600 frames). See `ofs/tests/gpu/gpu3d.sh` and the examples `ofs/examples/gpu/cubo.ofs`, `cena.ofs` and `gltf_viewer.ofs`.

### `gltf.ofs`

Loads meshes and the base texture of glTF 2.0 (`.gltf` and `.glb`) for `gpu3d` (phase G5). Uses `json.ofs`, `png.ofs` and `gpu3d`.

```ofs
attach {gpu}
attach {gpu3d}
attach {gltf}
fog g = gpu.open("model", 640, 480);
fog mesh = gltf.mesh("model.glb");         // gpu3d id, or -1
fog tex = gltf.texture(g, "model.glb");    // gpu3d id; 0 = no base texture
if (mesh < 0) { echo(gltf.last_error()); }
```

- `gltf.mesh(path)`: joins all triangle primitives of the file's meshes into one mesh. Reads `POSITION` (VEC3 float), `NORMAL` (VEC3 float; missing = `(0,0,1)`), `TEXCOORD_0` (VEC2 float; missing = `(0,0)`) and `u8`, `u16` or `u32` indices.
- `gltf.texture(g, path)`: the base texture (`baseColorTexture`) of the first primitive, as PNG (external file, `data:` or a `.glb` `bufferView`). Returns the `gpu3d` id, or 0 if the model has no base texture (drawing uses white).
- Buffers: embedded as base64 (`data:`), external (path relative to the `.gltf` folder), or the `.glb` BIN chunk.
- `gltf.last_error()`: the reason for the last failure (missing file, invalid JSON, unsupported feature).

**Limits:** no animation, skins, morph targets or sparse accessors; node transforms are ignored (the mesh comes out in the file's coordinates); only PNG base textures; `%XX` URIs are not decoded. The example is `ofs/examples/gpu/gltf_viewer.ofs`. Tests: `ofs/tests/gpu/gltf_malha.ofs` (no GPU; the embedded `.gltf`, the external one and the `.glb` give the same mesh) and `ofs/tests/gpu/gltf_textura.ofs` (headless EGL, with checksum).

### `window.ofs`

Native desktop window lifecycle and event loops:

- Window creation and teardown (`window.create`, `window.destroy`).
- Event polling (`window.poll`).
- Native platform drivers for X11 on Linux and Win32 on Windows.

### `ui.ofs`

Immediate-mode graphical user interface controls:

- Bounding box primitives (`UiRect`).
- Theme styling (`UiStyle`, `ui.dark()`, `ui.light()`).
- Basic widgets: buttons, labels, and text dimension measurement.

---

### `raster.ofs`
Antialiased vector rasterizer (signed-area accumulation). Paths (`move_to`, `line_to`, `quad_to`, `cubic_to`, `close`), shapes (`add_round_rect`, `add_circle`, `add_capsule`, `add_arc_stroke`) and one-call helpers (`fill_round_rect`, `fill_circle`, `stroke_line`, `stroke_round_rect`). Composites onto a Canvas honoring alpha and clipping.

### `ttf.ofs`
Pure-OFS TrueType fonts: `ttf.load(path)`, `ttf.draw(cv, font, size, x, baseline, text, color)`, `ttf.width`, `ttf.ascent`/`descent`/`line_height`, `ttf.ellipsize`, `ttf.draw_centered`. UTF-8, composite glyphs (accents), glyph cache and subpixel positioning. Multi-line text: `ttf.wrap(font, size, text, max_width)` word-wraps and returns an `Array<obsidian>` (honours `\n`); `ttf.draw_wrapped(cv, font, size, x, y, max_width, line_height, text, color, max_chars)` draws the wrapped text from top `y` and returns the line count (`max_chars < 0` draws everything; useful for a typewriter effect). **CFF** outlines (OpenType/PostScript, Type 2 charstrings with local/global subrs and CID fonts with FDArray/FDSelect, hints ignored) besides `glyf`. **TTC collections**: `ttf.load_face(path, i)`, `ttf.load_face_named(path, "CJK JP")` (matches the face name), `ttf.face_count`. **Per-glyph fallback**: `ttf.set_fallback(font)` or `ttf.set_fallback_file(path, face_name)` (loaded only when the first glyph is missing); `draw`/`width`/`wrap`/`ellipsize` use the fallback when the font lacks the character; `ttf.has_glyph(font, cp)`. The rasterized glyph cache restarts past `ttf.pool_limit` pixels (`ttf.clear_cache()`). E.g. Roboto + `/system/fonts/NotoSansCJK-Regular.ttc` on Android for Japanese and arrows.

### `x11win.ofs`
Native X11 window: `open`, `present(canvas)`, `poll()` → `EV_KEY`/`EV_MOUSE_DOWN`/`EV_MOUSE_UP`/`EV_MOUSE_MOVE`/`EV_WHEEL`/`EV_RESIZE`/`EV_CLOSE`, fields `ev_x`, `ev_y`, `ev_button`, `ev_key` (keysym), `ev_text` (UTF-8, with dead keys), `ev_mods`; `set_cursor`, `set_icon`, `set_title`, `now_ms`, `sleep_ms`.

To let the program pick X11 or Wayland on its own, use `ofswin.ofs` (its own section, after `wlwin.ofs`).

**MIT-SHM:** `present` sends the frame through shared memory with the X server (`XShmPutImage`), without copying the pixels over the socket. The extension is opened with `dlopen("libXext")`. If it is missing, if `DISPLAY` is remote (anything other than `:N` or `unix:`), or if the X server refuses `XShmAttach`, `present` falls back to `XPutImage` on its own. `OFS_X11_SHM=0` forces `XPutImage` (useful for debugging or comparing). `x11win.shm_active()` tells which path is in use. The shared image is recreated when the canvas changes size and freed in `close()`. Measurement: `ofs/tests/gpu/perf.sh`.

### `wlwin.ofs`
Native Wayland window with the same public interface as `x11win`: `open(title, w, h)`, `present(canvas)`, `poll()` → `EV_*`, fields `ev_x`, `ev_y`, `ev_button`, `ev_key`, `ev_text`, `ev_mods`, `width()`, `height()`, `set_title`, `set_cursor`, `set_icon`, `now_ms`, `sleep_ms`, `is_open`, `mouse_x`, `mouse_y`, `close`. Libraries are loaded with `dlopen` (nothing is linked into the binary): `libwayland-client.so.0` (required), `libxkbcommon.so.0` (keyboard), `libwayland-egl.so.1` (EGL) and `libwayland-cursor.so.0`. The xdg-shell tables come from `ofs/stdlib/wl_xdg_shell.ofs`, generated by `ofs/tools/wlscan.ofs` from the protocol XML (the `wl_interface`/`wl_message` tables are built in memory on the first open).

- **Presentation:** `wl_shm` buffers (memfd + mmap) with two slots. `present` does not wait for the compositor: if both slots are held by the compositor, the frame is dropped (`skipped()` counts it). `presented()` and `frames_done()` give the counters (frame callbacks).
- **Scale (HiDPI):** `width()`/`height()` and mouse coordinates are logical. `scale()` comes from `wl_output`. For a sharp result, create the canvas at `width()*scale()` by `height()*scale()`: then `present` sets `set_buffer_scale`.
- **Decorations:** asks for server-side decorations (`xdg-decoration`, used by KDE and wlroots); `server_decorations()` says whether the server accepted. Without `xdg-decoration` (GNOME), it uses **libdecor** (`libdecor-0.so.0`, loaded with `dlopen`) when available: libdecor creates the xdg role and draws the title bar. Without libdecor, the window has no title bar. `decor()` says which path is in use: `"server"`, `"libdecor"` or `"none"`. To force one: `OFS_WL_DECOR=libdecor` uses libdecor, `OFS_WL_DECOR=xdg` uses the xdg path.
- **Keyboard:** the keymap comes from the compositor (xkbcommon); dead keys and text follow the same rules as `x11win`. Wayland has no server-side key repeat: the client repeats using `repeat_info`.
- **libc:** `dlfcn`, `stdlib`, `time`, `unistd` and `sys/mman` come in through `attach {xenolith:...}`; `close` is used as `_c_close` (the name `close` clashes with `wlwin.close()`), and `memfd_create` comes through `wl_gnu_mman.h` (a support header in `ofs/stdlib/` that defines `_GNU_SOURCE`, with no environment variable). The `wl_*` functions still go through `dlsym`.
- **net** (Linux/macOS): `memcpy` and `memset` come in through `attach {xenolith:string.h}` (they were `extern`); `net_windows` does the same on the Windows target. `memfd_create` in `wlwin` comes through `wl_gnu_mman.h` (it defines `_GNU_SOURCE` in the file).
- **GPU (EGL):** `wlwin.wl_display_ptr()` returns the `wl_display*`, and `wlwin.egl_window(w, h)` creates a `wl_egl_window` on the surface (0 if `libwayland-egl` is missing). Intended for the GPU backend.
- **Cursor:** `set_cursor(kind)` changes the visible cursor with `libwayland-cursor`: it loads the theme (`XCURSOR_THEME`, or the system default) at size `XCURSOR_SIZE` (default 24) and sends `wl_pointer.set_cursor` with the serial of the last `enter`. Shapes match `x11win`: `CURSOR_ARROW` (`left_ptr`), `CURSOR_HAND` (`hand2`, or `pointer`), `CURSOR_TEXT` (`xterm`, or `text`). While the pointer is outside the window, the shape is kept and applied on the next `enter`.
- **Wheel and focus:** each discrete wheel step (`axis_discrete`) becomes one `EV_WHEEL`; a touchpad, which sends no steps, accumulates the `axis` value and emits one `EV_WHEEL` every 10 units. Buttons are the X11 codes (vertical 1 down, horizontal 2 right). Every `configure` from the compositor (on map, resize or activation) emits `EV_EXPOSE`, like X11's `Expose`, so event-driven drawing gets the first frame.
- **Limitations:** `set_icon` has no effect (on Wayland the icon comes from the `.desktop` file). Without `xdg-decoration` and without libdecor, the window has no title bar. The libdecor bar depends on the installed plugin (`libdecor-gtk` or `libdecor-cairo`).

### `ofswin.ofs`
Window selector with the same interface as `x11win` and `wlwin`, so a program does not need to know which display server is running. Backend choice:

1. `OFS_WINDOW=x11`, `OFS_WINDOW=wayland` or `OFS_WINDOW=cocoa` forces the choice;
2. otherwise, macOS (AppKit installed): cocoa (`cocoa_macos.ofs`), checked before `DISPLAY`, because XQuartz may set `DISPLAY` on a Mac;
3. otherwise, `WAYLAND_DISPLAY` set: Wayland;
4. otherwise, `DISPLAY` set: X11.

If Wayland fails without a forced choice and `DISPLAY` is set, it falls back to X11. `ofswin.backend()` returns `"x11"`, `"wayland"`, `"cocoa"` or `"none"`. Functions: `open`, `close`, `is_open`, `width`, `height`, `scale` (1 on X11; on macOS the `backingScaleFactor`, 2 on a Retina screen), `dpi` (dots per inch: 96 = scale 1; X11 reads `Xft.dpi`, Windows `GetDpiForWindow`; `OFS_DPI` forces it), `set_min_size` (minimum window size; points on macOS), `clipboard` (clipboard text, read through the window itself: Wayland `wl_data_device`, X11 `CLIPBOARD` selection, Windows `CF_UNICODETEXT`, macOS `NSPasteboard`), `set_clipboard` (sets the text; on X11 and Wayland the window becomes the owner and hands the text over inside `poll()`, so keep the event loop running), `mouse_x`, `mouse_y`, `set_title`, `set_cursor`, `set_icon`, `exe_dir` (the executable's directory: `/proc/self/exe` on Linux, `GetModuleFileNameW` on Windows, `_NSGetExecutablePath` on macOS; "" on failure), `shm_active`, `present`, `poll`, `now_ms`, `sleep_ms`. The `ofswin.ev_*` fields are copied on every `poll()`: read them from `ofswin`, not from `x11win`/`wlwin`. A file dragged onto the window becomes `EV_DROP` (10): the path in `ev_text` (UTF-8) and the position in `ev_x`/`ev_y`, one event per file (X11 through the XDND protocol, Wayland through `wl_data_device`, Windows through `WM_DROPFILES`, macOS through a view subclass with `performDragOperation:`).

**Who uses it:** `oal_x11.ofs` (the OAL phone-sized window) opens through `ofswin`, on Wayland or X11 per the choice above. `oll_x11.ofs` (desktop editor/IDE, and also the `.oll` viewer of `ofs run`) draws with `canvas`, `raster` and `ttf` and presents through `ofswin`: native Wayland or X11, per the choice above. Fonts: Inter and DejaVu from the system paths (Droid as a last resort); `OFS_OLL_FONT`, `OFS_OLL_FONT_BOLD` and `OFS_OLL_FONT_MONO` replace them with a `.ttf`. `OFS_OLL_BACKEND=xlib` returns to the old path (Xlib/Xft; needs `DISPLAY`, or XWayland). `OFS_OLL_SHOT=<file.ppm>` saves one frame and exits (canvas only). Limits: the `oll_path` argument of `run_window` is still not read (every `.oll` opens the same IDE); the mouse wheel is ignored on canvas (on the old X11 path it also acted as a click); the build still links `libX11`. Tests: `bash ofs/tests/oll/run.sh`. `ofswin.decor()` returns `"wm"` on X11 (the window manager draws the title bar).

```
ofswin.open("My App", 1280, 800)
while (ofswin.is_open()) {
    forge ev = ofswin.poll()
    while (ev != 0) { ... ev = ofswin.poll() }
    ofswin.present(cv)
    ofswin.sleep_ms(8)
}
```

**Note:** `ofswin` links `x11win`, so the build needs `libX11` (`ofs build` adds `-lX11` when the development package exists). On a Wayland-only system without the X11 development files, linking fails even when running under Wayland. Loading X11 through `dlopen` as well is left for later, since it requires changing `x11win.ofs`.

**macOS:** on macOS the build does not need `libX11`: `ofs build` passes `-Wl,-undefined,dynamic_lookup` (Darwin only), because the X11 and Wayland symbols that `ofswin` links are never called there. The cocoa window does not use `-framework`: AppKit and objc are loaded with `dlopen`/`dlsym` (see `cocoa_macos.ofs`). **macOS variant:** with `OFSCC_TARGET` apple, darwin or macos, `attach {ofswin}` (short name) picks `ofswin_macos.ofs`: the same API, cocoa only, without `x11win` or `wlwin` (so the build asks for no X11 headers). `attach {F:ofswin.ofs}` always takes the base file. Without `OFSCC_TARGET`, the base file is used. `oal_x11`, `oll_x11` and `oal_macos` use `attach {ofswin}`.

#### On Windows: `win32win.ofs` and `ofswin_windows.ofs`

On the Windows target (`ofs build --target windows`), `attach {ofswin}` picks the `ofswin_windows.ofs` variant, backed by Win32 (`win32win.ofs`): the same API, without X11, Wayland or cocoa. `ofswin.backend()` returns `"win32"`. user32, gdi32 and kernel32 come in through `LoadLibraryA`/`GetProcAddress` (nothing new to link; works with the system C runtime and with `--nolibc`, which imports only `KERNEL32`). `present` copies the `Canvas` (`0xFFRRGGBB` is the Windows 32-bit DIB) and draws it with `SetDIBitsToDevice`; the same frame repaints the window when it is uncovered. Keys follow X11 (`ev_key` is a keysym, letters in lower case) and text is UTF-8 (`ev_text`, with accents, AltGr, dead keys and surrogate pairs); mouse buttons 1/2/3, wheel in `EV_WHEEL`, and `EV_LEAVE`. Closing with the X becomes `EV_CLOSE` and the window only closes on `close()` (so the app can ask "save?"). The process is DPI-aware (`scale()` = 1: one canvas pixel per screen pixel). Limits: `set_icon` does nothing; dragging the border shows the last frame until released.

OAL apps also open on Windows: `ofs build --target windows app.oal` uses `oal_windows.ofs` (through the `oal_x11_windows.ofs` variant of the generated code), with the Segoe UI font (Arial or Tahoma as fallback; `OAL_FONT` and `OAL_FONT_BOLD` override).


### `cocoa_macos.ofs`
Native macOS window (AppKit) with the same interface as `x11win` and `wlwin`. `ofswin` uses it for the `cocoa` backend. It needs no `-framework`: AppKit, libobjc and CoreGraphics are opened with `dlopen`, and Objective-C messages go through `dlsym` and typed `objc_msgSend` calls (structs such as `NSRect` are never passed by value: the window is created with `NSInvocation` and the size comes from `NSValue`; the Rift struct-by-value ABI only covers `extern`/`rift` declared by name, not a call through a `dlsym` address). Functions: `open`, `close`, `is_open`, `width`, `height`, `mouse_x`, `mouse_y`, `set_title`, `set_cursor`, `set_icon`, `present`, `poll`, `now_ms`, `sleep_ms` and `selftest()` (checks the typed calls, without opening a window). `present` copies the `Canvas` (0xFFRRGGBB) into the window's `CALayer` as a `CGImage`. Events: keyboard (macOS keys become X11 keysyms in `ev_key`; `ev_text` carries the typed text, without a malloc per key, and Ctrl or Cmd produce no text), mouse (y measured from the top of the content area, because AppKit measures from the bottom), wheel, close and resize. `set_cursor` switches the `NSCursor` (arrow, hand or I-beam). Retina: `scale()` returns the `backingScaleFactor` (2), the program draws the canvas at `width()*scale()` × `height()*scale()` and the layer fits it to points (`contentsScale`); `set_min_size` uses `setContentMinSize:`. Limits: `set_icon` does nothing, and the title bar is macOS's (`decor()` is `"wm"`). There is no Mac on the development machine: validation is the `test-macos-cocoa` CI job (`.github/workflows/release.yml`).

### `oll_macos.ofs`
Entry point of the OLL IDE on macOS: `oll_macos.run_window(oll_path)` calls `oll_x11.run_window`, which draws with `canvas` and presents through `ofswin` (on macOS, through the cocoa backend). Fonts come from the Linux paths when they exist; otherwise `oll_x11` falls back to the macOS system fonts (Arial and Courier New in `/System/Library/Fonts/Supplemental/`).

### `oal_macos.ofs`
macOS desktop backend for the OAL: the same phone-sized window as `oal_x11.ofs`, with macOS fonts and the cocoa window (`OFS_WINDOW=cocoa` forces it). No audio: the desktop oal has no sound output on any desktop platform yet.

### `icons.ofs`
24×24 vector icons: `icons.draw(cv, icons.BACK, x, y, size, color)` and `icons.draw_centered`. Constants `BACK`, `FORWARD`, `RELOAD`, `HOME`, `PLUS`, `CLOSE`, `LOCK`, `INFO`, `STAR`, `MENU`, `SEARCH`, `GLOBE`, `DOWNLOAD`, `HISTORY`, `SETTINGS`, `PROFILE`, `STOP`, `FILE`, `BOOKMARK`, `SHIELD`, `PLUGIN`, `SAVE`, `FOLDER`, `PLAY`, `HAMBURGER`, `GAMEPAD`; `icons.by_name("plugins")` accepts names and aliases (`import`, `load`, `config`...). UI icons added for OAL and Moon: `AUTO`, `SKIP`, `BACKLOG`, `EYE`, `EYE_OFF`, `ROTATE`, `PORTRAIT`, `LANDSCAPE`, `TRASH`, `EDIT`, `IMAGE`, `VOLUME`, `TEXT`, `PALETTE`, `CHECK`, `STORAGE`, `KEYBOARD`, `BACKSPACE`, `SHIFT`, `PAUSE`, `JOYSTICK`, `SPACE`, `CHEVRON`, `RESIZE`, `TABS`. Game **engine** icons: `WINDOWS` (PC program window), `RENPY` (speech bubble: visual novel), `UNITY` (isometric cube: 3D engine), `MOON`, `UNKNOWN`. `icons.by_name` also accepts Portuguese names (`lixeira`, `retrato`, `paisagem`, `teclado`, `joystick`...).

### `svg.ofs`
Reads a simple icon SVG and rasterizes it with `raster.ofs`, tinted in the requested colour (like `icons.ofs`), cached per (icon, size). `svg.load(text) -> ic` reads an SVG (returns `-1` if it is not one); `svg.draw(cv, ic, x, y, size, colour)` and `svg.draw_centered(cv, ic, bx, by, bw, bh, size, colour)` draw it; `svg.alpha(ic, size, dst)` writes the coverage into `size*size`; `svg.count()` tells how many icons were read. Supports `path` (`M L H V C S Q T A Z`, absolute and relative, with implicit commands), `rect` (with `rx`), `circle`, `ellipse`, `line`, `polyline`, `polygon`, `g`, `transform` (`translate`, `scale`, `matrix`, `rotate`), `style="fill:…;stroke:…"`, `none`, and inheritance from `svg` and `g`. Colours are ignored (the requested colour applies); `opacity`, `fill-opacity` and `stroke-opacity` apply. Gradients, masks, text and images are ignored, as are `defs`, `metadata` and Inkscape blocks. `oal_runtime.ofs` uses `svg.ofs` for `icon="file.svg"` (see [OAL_REFERENCE.md](OAL_REFERENCE.md)).

### `android.ofs`
Pure-OFS Android backend (NativeActivity, aarch64, API 26+): exports `ANativeActivity_onCreate`, wires callbacks with `fault_addr`, input via `AInputQueue_attachLooper`, frames via `AChoreographer`. The program defines `android_event(ev)`. Functions: `lock`/`unlock_post`/`fill_rect`/`blit`, `request_frame`, `finish`, `set_orientation` (JNI), `internal_data_path`, `external_data_path`, `log`/`log_tag`. See [ANDROID.md](ANDROID.md).

### `oal_runtime.ofs`, `oal_android.ofs`, `oal_x11.ofs`, `oal_macos.ofs`
OAL runtime: touch widgets (bar, button, icon, list, grid, card, `fab`, D-pad), styles with pressed state and opacity, scrolling, navigation, portrait/landscape, drawn with `canvas`/`raster`/`ttf`/`icons` on top of the neutral `oll.ofs` layout core. `oal_android.ofs` is the Android backend; `oal_x11.ofs` (phone-sized desktop window) is experimental; it opens through `ofswin` (Wayland or X11; `OFS_WINDOW` forces the choice). See [OAL_REFERENCE.md](OAL_REFERENCE.md).

### `wav.ofs`
Pure-OFS WAV (RIFF) decoder with no platform dependency: `wav.load(path)` (`-1` on failure), `wav.decode(ptr, len)`, `wav.pcm(s)` (pointer to interleaved i16 samples), `wav.frames`, `wav.channels`, `wav.rate`, `wav.free`. Supports 8/16-bit PCM and Microsoft ADPCM. `wav.from_pcm(ptr, frames, channels, hz)` registers i16 PCM already in memory.

### `audio_android.ofs`
AAudio sound output (Android 8+): `audio.open()` (44.1 kHz, stereo, i16), `audio.play(channel, sound, loop)`, `stop`, `stop_all`, `set_volume(channel, 0-100)`, `set_master`, `playing`, `pause`/`resume`/`close`, and `audio.pump()` once per frame. The mixer runs on the audio thread and only touches raw memory; `ofs build --target android` links `-laaudio`. See [ANDROID.md](ANDROID.md). `audio.position(channel)`: frames already played of the channel's sound (clock for video sync).

### `avi.ofs`
AVI reader (RIFF/OpenDML) and **Microsoft Video 1** decoder (CRAM/MSVC, 16-bit) in pure OFS: `avi.open(path)`, `codec` (FourCC), `supported`, `width`/`height`/`frames`/`us_per_frame`, `avi.decode(v, frame, dst)` (0xRRGGBB per pixel; sequential, delta frames), `audio_format`/`audio_channels`/`audio_rate`/`audio_bits`, `read_audio` (PCM of all `##wb` chunks) + `audio_bytes`, `close`. Each frame is read from disk on demand. Output is bit-identical to ffmpeg. Other codecs (Xvid/MPEG-4, Indeo) are not decoded.

### `hashmap.ofs` and `map.ofs`
Integer-to-integer hash table: `hashmap.new(cap)`, `set`, `get(m, key, fallback)`, `has`, `count`, `clear`, `remove(m, key)`. Do not use `_empty()` or `_tomb()` as keys.

For typed generic maps, `map.ofs` provides `Map<K, V>` and `map.new<K, V>()` over `textmap`/`hashmap`: `set`, `get(k, fallback)`, `get_or`, `has`, `remove`, `len`, `clear`, `keys`, `values`.

### `tls.ofs` and `tls_windows.ofs`
TLS/HTTPS connections without requiring `-lssl` at link time: `tls.ofs` loads OpenSSL at runtime via `dlopen`/`dlsym`, and `tls_windows.ofs` uses Windows SChannel (`secur32.dll`). API: `tls.connect(fd, host)` (SNI + certificate verification), `tls.send`, `tls.recv_all` (`tls.last_len`), `tls.close`, `tls.last_error`.

### `http.ofs`
HTTP/1.1 and HTTPS client (`attach {net}`, `attach {tls}`): `http.request(method, url, headers, body)` and `http.fetch(url)` return `HttpResponse` (`status`, `headers`, `content_type`, `body`, `body_ptr`, `body_len`, `error`), supporting IPv4/IPv6 DNS, redirects (`resolve_redirect`, 301/302/303/307/308), `Transfer-Encoding: chunked` (`decode_chunked`, `decode_chunked_buf`), and `header_get`. Also exposes `parse_url`, `response`, `parse_status_code`, `extract_body`. In `net.ofs`/`net_windows.ofs`, `tcp_connect_host` resolves IPv4/IPv6 DNS and `tcp_send_bytes` sends binary buffers.

### Android and video

`android_input.ofs` opens the system keyboard with `ainput.open(title, text, multiline)`. Call `ainput.poll()` every frame. It returns 0 while open, 1 on confirmation and 2 on cancellation. The compiler adds `geophone.ofs` automatically for live editing with `ofs build --target android --refract`.

`mpeg4v.ofs` decodes MPEG-4 Part 2. Check the header with `mpeg4v.probe`, feed AVI chunks to `mpeg4v.decode_chunk`, retrieve available frames with `mpeg4v.take` and convert with `mpeg4v.to_rgb`.

Internal portability modules — `net_none.ofs`, `fs_abi_macos.ofs`, `fs_abi_macos_x86_64.ofs`, `fs_sys_windows.ofs`, `xenolith_macho.ofs`, `xenolith_pe.ofs`, `xenolith_pe_win.ofs`.

### `websocket.ofs` / `discord.ofs`

On Linux, compile the [Gateway example](../../ofs/examples/discord_events.ofs) with `--libc` and install OpenSSL. Set `DISCORD_TOKEN` in the environment and enable Server Members Intent for join events. Wait for READY after `discord.connect`. Poll `discord.next_event(1000)` regularly for heartbeats. Consume each JSON handle (≥ 0) before polling again. A result of -2 means wait, -1 means check `discord.fatal` before retrying with `discord.reconnect`. For `discord.webhook_png`, pass serialized JSON with explicit `allowed_mentions` and use `attachment://welcome.png`.

The Gateway uses the process’s single WebSocket connection. When using WebSocket directly, `websocket.receive(ms)` returns 1 for text, 2 for binary, 0 for control or timeout and -1 on disconnect. Read `websocket.data` and `websocket.size` before receiving again.

### `png.ofs`
Pure-OFS PNG decoder (own inflate/zlib): `png.load(path)`, `png.width`, `png.height`, `png.draw(cv, img, x, y, w, h)`, `png.draw_cover`, `png.draw_region`. Pixels as `0xAARRGGBB`.

### `zip.ofs`
Read and create `.zip` in pure OFS (inflate from `png.ofs` and LZ77 + fixed-Huffman raw deflate `method = 8`): `zip.open(path)`, `count`, `name(i)`, `size(i)`, `comp_size(i)`, `method(i)`, `is_dir(i)`, `find(name)`, `read(i)` (`zip.data_ptr`/`data_len`, `free_data`), `read_text(name)`, `extract(i, dest)`, `extract_all(dir)` (refuses `..` and absolute paths; checks CRC), `close`; writing: `set_compress(on)` (compressed by default), `create`, `add_file`, `add_text`, `add_bytes`, `finish`. No zip64/encryption. `png.inflate_raw` exposes raw deflate.
**Chunked extraction** (keeps the UI responsive): `zip.xbegin(i, dest, hash)` opens the entry; call `zip.xstep(bytes)` or `zip.xstep_ms(ms)` once per frame until it returns `1` (written, CRC checked, `zip.x_sha` holds the sha256 if `hash`) or `-1` (`zip.last_error`; the partial file is removed); `zip.xpct()` gives 0..100 and `zip.xabort()` cancels. Inflate resumes where it stopped (`png.inflate_begin/inflate_step/inflate_take/inflate_abort`) with its own state, so `png.load` may run between steps.

### `sha256.ofs`
`sha256.file(path)` and `sha256.bytes(ptr, n)` (64 lowercase hex; 64 KB blocks), `sha256.crc32_update(crc, ptr, n)`.

### `android_http.ofs`, `android_webview.ofs`
HTTP/HTTPS through `HttpURLConnection` via JNI and a full-screen WebView in a `Dialog`, no Java of our own. See [ANDROID.md](ANDROID.md). `icons.ofs` gained `RPGM` and `TYRANO`; `oal_runtime.ofs` gained `colorpicker`, `set_palette_full`, `hsv_to_rgb`.

## 4. Systems and Low-Level Modules

### `xenolith.ofs` (native memory, text and allocator, X2)

Memory, text and allocation functions written in OFS, inside the `magma` runtime (`ofs/stdlib/runtime/xen_mem.ofs`, `xen_str.ofs` and `xen_alloc.ofs`), with no code copied from glibc, musl or any other libc. `attach {xenolith}` only declares the signatures:

- Memory: `xen_memcpy` (no overlap), `xen_memmove` (overlap allowed), `xen_memset` (`c` is one byte) and `xen_memcmp` (unsigned bytes: 200 is greater than 100).
- Text (0-terminated): `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr` (returns `null` when not found) and `xen_strdup`.
- Allocator: `xen_alloc` (always zeroed), `xen_realloc` and `xen_free`. A block from `xen_alloc` must be released with `xen_free` (or `xen_realloc`). `xen_free` and `xen_realloc` also accept libc blocks, and `xen_strdup` returns a libc block, which can be released with `ofs_free`.

```
attach {xenolith}

core main() {
    forge p: *stone = xen_alloc(64)
    echo(xen_memcmp(p, p, 64))
    xen_free(p)
}
```

The native functions are not on the runtime's hot path: `ofs_alloc`, `ofs_str_len` and `ofs_str_concat` still use libc. In the Linux and Windows builds the runtime is compiled at `-O0` (Android uses `-O2`), and the OFS versions were slower in that build (see [PERFORMANCE](PERFORMANCE.md)).

**System layer (X2, part 2).** Files and time, in `ofs/stdlib/runtime/xen_sys.ofs` (POSIX: Linux and macOS) and `xen_sys_windows.ofs` (Win32 API, kernel32). The `magma` runtime loads the file for the platform; the interface is the same:

- `xen_open(path, mode)`: `mode` 0 reads, 1 creates or truncates. Returns the descriptor, or `-1`.
- `xen_read(fd, buf, n)` and `xen_write(fd, buf, n)`: bytes read or written, or `-1`.
- `xen_seek(fd, off, whence)`: `whence` 0 is the start, 1 the current position and 2 the end; returns the new position.
- `xen_close(fd)`, and `xen_size(path)` (file size, or `-1` if it cannot be opened).
- `xen_now_ns()`: monotonic clock in nanoseconds (only differences matter); `xen_time()`: seconds since 1970; `xen_sleep_ns(ns)`.

On Linux and macOS the layer calls the named POSIX wrappers (`read`, `open`, `lseek`, `clock_gettime`...), not the libc `syscall()`, which is variadic. A direct syscall through `quartz` was tested on x86-64 and works, but it was not adopted: `attach` does not pick a file per architecture, and an x86 `quartz` does not build on aarch64 (Android and Termux). On macOS, `clock_gettime` tries clock 1 (Linux) and, if that fails, clock 6 (macOS). `fs`, `chrono` and `pulse` do not use the layer yet: the switch only happens if it does not hurt performance.

**Android and Termux (11/30).** On Termux `ofs build` also links without libc (`OFS_LIBC=auto`), except when the program uses name resolution or timezone calls (`getaddrinfo`, `localtime`, `mktime`, `strftime`...): Android has no `/etc/resolv.conf` or zoneinfo, and those cases stay with bionic's libc. The Android modules read the NDK headers through `xenolith`; what stayed by hand, and why, is in [ANDROID.md](ANDROID.md).

**Networking and threads (X2, part 3).** In `xen_sys.ofs` (POSIX) and `xen_sys_windows.ofs` (Winsock and Win32), with the same interface:

- `xen_socket(domain, type, proto)`, `xen_reuse(fd)` (SO_REUSEADDR), `xen_bind(fd, host, port)`, `xen_listen(fd, backlog)`, `xen_accept(fd)`, `xen_connect(fd, host, port)`, `xen_send(fd, buf, n)` and `xen_recv(fd, buf, n)`. `xen_close(fd)` closes sockets and files. IPv4 and IPv6: `host` is `"a.b.c.d"`, `"::1"` or `"localhost"`; in `xen_connect` and `xen_bind` the family is the one of the `fd` itself. Errors are `-1`.
- `xen_connect_host(host, port)` and `xen_listen_host(host, port, backlog)` create the socket and try the `getaddrinfo` addresses in order (IPv6 and IPv4); they return the descriptor, or `-1`.
- `xen_thread_create(fault_addr(vein), arg)` runs a vein `vein(stone) -> stone` in a thread and returns its handle; `xen_thread_join(h)` waits and frees it. Native only: `ofs run` does not create threads over interpreted veins.
- `xen_mutex_new()`, `xen_mutex_lock(m)`, `xen_mutex_unlock(m)` and `xen_mutex_free(m)`.

Limits: the macOS `sockaddr_in`/`sockaddr_in6` (with `sin_len`) and its `SO_REUSEADDR` were not validated, since there is no Mac here; `xen_send` can raise SIGPIPE on a closed connection. Tested: `ofs/tests/regress/xenolith_net` and `xenolith_net6` (IPv6 on `::1` and `localhost`) in both modes on Linux, `xenolith_thread` native; on Windows, `xenolith_net6` was compiled and linked with mingw, but not run under wine (the `ulimit -v` stops wine from starting).

### `audio_desktop.ofs` (desktop sound output)

The same API as `audio_android.ofs`, in the `audio` namespace: `open`, `play`, `stop`, `stop_all`, `set_volume`, `set_master`, `playing`, `position`, `pump`, `pause`, `resume` and `close`. Extras: `backend()` (backend name), `frames_mixed()` and `checksum()` (sum of the mixed samples, for tests).

The backend comes from `OFS_AUDIO`: `audioqueue` (macOS: AudioToolbox via `dlopen`, an AudioQueue with 3 buffers of 1/60 s), `waveout` (Windows: `winmm.dll` via `dlopen`, `waveOutOpen` with a ring of 8 `WAVEHDR` buffers), `pulse` (libpulse-simple via `dlopen`), `alsa` (libasound via `dlopen`), `wav` (writes to `OFS_AUDIO_FILE`, default `ofs_audio.wav`) or `null`. Without the variable the order is audioqueue (Apple only), waveout (only where `winmm.dll` exists, that is Windows), pulse, alsa, null. Each `pump()` mixes 1/60 s of sound. With pulse, alsa and waveout the write blocks and sets the pace (waveout waits for the header to come back); with wav and null there is no clock, and the output is the same on every run. On macOS the write waits for a free queue buffer, so it also sets the pace. WASAPI has no backend yet, and the X11 and macOS `oal` does not call `pump()` by itself: the app does.

### `bedrock.ofs`

Explicit memory management:

- Manual cell and buffer allocation (`bedrock_cell_new`, `bedrock_cell_drop`).
- Direct pointer dereferencing and arithmetic.
- Memory arenas and scoped regions.

### `bedrock_packet.ofs`

Binary buffer encoding and decoding for low-level network protocols.

### `rift.ofs`

Rift layer: declaring and calling native functions from system libraries through the system calling convention (known technically as the C ABI; it involves no C code).

### `magma.ofs` (Idea 5: `magma.cast`)
Compile and load an OFS mod while the program runs (under `ofs run` and natively): `magma.cast(source_or_path)` → handle; `magma.cooled(m)`, `magma.crack(m)` (the compiler error as a value), `magma.vent(m, "name")` with the destination type (`forge f: vein(stone) -> stone = magma.vent(m, "f")`; signature checked, `null` on mismatch), `magma.veins(m)`, `magma.release(m)` (the code stays loaded), `magma.caprock(ceiling)` (ceiling for the next mods). Callers of `magma.cast` declare `claim magma`. Needs `ofscc` and clang on the machine; `.so` cache keyed by the IR hash in `~/.cache/ofs/magma`. See [LANGUAGE_REFERENCE.md](LANGUAGE_REFERENCE.md) (section 12, `magma.cast`) and `ofs/examples/magma_cast_demo.ofs`.

### `memory_modes.ofs`

Experimental interfaces for explicit memory tracking and access boundary validation.

### `fs.ofs` and `fs_sys*.ofs`

File and directory operations: `fs.exists`, `size`, `read`, `write`, `append`; `is_dir`, `is_file`, `join`, `list` (sorted names) and `walk` (recursive full file paths, without following directory links); `mkdir`, `mkdir_all`, `remove`, `remove_all`, `rename`, `copy` (binary) and `copy_all`; `cwd`, `is_abs`, `temp_dir(prefix)`, `executable`, `set_executable` and `which`. `attach {fs}` includes the system layer: POSIX on Linux/Android/macOS, kernel32 and UTF-16 paths on Windows. `fs_abi*.ofs` selects the platform-specific `dirent` offsets. On Linux without libc, `set_executable` uses `chmod` through `fchmodat`.

### `process.ofs` and `process_windows.ofs`

Subprocesses, CLI arguments and environment variables (POSIX `posix_spawnp`/pipes on Linux and `CreateProcessW` on Windows): `process.spawn(cmd, argv)`, `write`, `close_in`, `read_out`, `read_err`, `wait`, `run(cmd, argv, stdin_data = "") -> ProcResult`, `process.args()`; `env.get`, `env.set`, `env.unset`. On Windows the child is created with `CREATE_NO_WINDOW`: a console program opens no window (its output comes through the pipes), also when the app is a GUI app.

On Android (`OFSCC_TARGET=android`) `attach {process}` picks `process_android.ofs`: the same API, but `spawn` uses `fork` + `execvp` with an error pipe, because `posix_spawn` only exists from API 28. A command that does not exist returns `exit_code` -1, as on Linux.

### `sqlite.ofs`

SQLite 3 binding via `dlopen`/`dlsym` (`libsqlite3.so.0`): `sqlite.available()`, `open`, `close`, `exec`, `prepare`, `bind_int`, `bind_double`, `bind_text`, `bind_null`, `step` (`sqlite.ROW` / `sqlite.DONE`), `reset`, `finalize`, `col_count`, `col_name`, `col_type`, `col_int`, `col_double`, `col_text`, `last_insert_rowid`, `changes`, `errmsg`.

### `desktop.ofs` and `desktop_windows.ofs`

Desktop utilities: clipboard (`clipboard_set`, `clipboard_get`), file/folder dialogs (`pick_file`, `pick_dir`, `save_file(title, name)`, with a suggested name), desktop notifications (`notify`) and URL opener (`open_url`) — Wayland/X11/zenity/kdialog/notify-send/xdg-open on Linux and Win32 APIs (`user32`/`comdlg32`/`shell32`) on Windows.

---

## 5. Support and Compatibility Modules

### `test_lib.ofs`

Testing harness used for language verification and regression testing.

### `ofshtml.ofs`

Legacy HTML helpers maintained for backward compatibility. New web projects should use `odl.ofs`.
