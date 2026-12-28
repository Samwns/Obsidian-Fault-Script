# OFS tools

## Automatic cleanup

Each `ofs build`, `ofs run` (including `--native`) and `ofs refract` gets its own temporary directory. The CLI first removes marked directories left by terminated processes. On exit, including errors, it removes intermediate files and keeps the final build output. After a hard stop, the next invocation or `ofs clean` collects leftovers. Active jobs and project files are preserved. Set `OFS_QUARTZ_CACHE` or `OFS_MAGMA_CACHE` explicitly to share caches across runs.

## `ofs doc`: documentation generated from the code

`ofs doc` reads `.ofs` files and generates a static HTML reference (like `rustdoc` or `godoc`): one page per module, with function cards, search and a coverage report. The tool is written in OFS (`ofs/tools/ofsdoc.ofs`) and works on any OFS project.

```bash
ofs doc                          # the repo's ofs/stdlib, ofs/tools and ofs/ofscc -> docs_api/
ofs doc my_folder -o docs_api/   # any folder (recursive) or a single .ofs
ofs doc --check                  # check only: prints coverage, generates no HTML
```

Options: `-o <dir>` (output, default `docs_api`), `--check`, `--docs <dir>` (the project's `.md` files; default `docs/` if present), `--title <name>`, `--repo <GitHub URL>` (links "Source" to the line on GitHub), `--lang pt|en|es` (UI language; default `OFS_LANG`). To view it: `cd docs_api && python3 -m http.server 8765`.

On the site, `build_site.ofs` runs the same generator on every build and merges the API with the Guide into a single navigation in `docs/ref/` (Reference).

### What each module shows

- `namespace`, `monolith` (fields and types), `impl` (methods), `vein`, `rift vein` (badge **exported · abi c**), `extern vein` (badge **external: libc/NDK**), `core` and constants/globals.
- Full signature: parameters, types and return type. `monolith` names in types are links.
- **Calls** (known functions used in the body) and **Used by** (the inverse, across all analyzed code).
- **See also**: sections of the `.md` files in `docs/` that mention the function or module.
- **Source**: link to the line on GitHub.
- **Stratum and permissions** (A5.4 + Idea 4): `stratum ...`, `claim ...` and `caprock ...` badges at the top of the module page, read from the file header (also in the `//! claim` form); `stratum abyss` gets the "asks for everything" badge. In `--dump`, one `modulo|stratum ...|claim ...` line per module that declares something.
- Functions starting with `_` are internal: they sit in a collapsed section and do not count towards coverage.

### How to comment code

A declaration's comment is the contiguous `//` lines immediately above it (no blank line in between), or a `/** ... */` block. The first block of the file, separated by a blank line, describes the module.

```ofs
// hashmap: integer -> integer hash table (module comment).
//
//   forge m = hashmap.new(64)
//   hashmap.set(m, 42, 7)

namespace hashmap {
    // Creates a table with initial capacity `cap`.
    //
    // The first paragraph is the summary (shown in search and indexes).
    // Lines indented by 2+ spaces become a code block;
    // `name` becomes a link when it exists in the code.
    // @param cap initial capacity (a power of 2 is best)
    // @returns the table id
    // @example
    //   forge m = hashmap.new(64)
    vein new(cap: ingot) -> ingot {
        return _alloc(cap);
    }
}
```

| Tag | Effect |
|---|---|
| `@param name text` | description in the parameters table |
| `@returns text` | description of the return value |
| `@example` | the rest of the comment becomes a code block |
| `` `name` `` | link to the function, type or module, if it exists |
| `// ──── title ────` / `// ----` | decorative line, ignored |

Limitations: the `{` of `namespace`, `impl`, `monolith` and `vein` bodies must be on the same line as the declaration (the stdlib style).

### Coverage ("what is left to document")

The **Coverage** page (and the output of `ofs doc --check`) shows:

1. how many public functions (`vein`/`rift vein` without `_`) have a comment, per module and in total, with the percentage and the list of what is missing;
2. functions **cited in `docs/*.md` that do not exist in the code**: `module.function(` when `module` is a known module or namespace, and a name with `_` quoted in backticks with an opening parenthesis that exists nowhere. `fault_*` names, functions defined as examples in the `.md` files' own code blocks and example signatures (`` `f(x) -> T` ``) do not count.

`ofs doc --check` exits with code **1** if a cited function does not exist, for use in CI:

```bash
ofs doc --check || exit 1
```

### Test

`ofs/tests/ofsdoc/run.sh` compares the extractor with `ofs/tests/ofsdoc/expected.txt` (names, signatures, comments, calls/used by) and checks the exit code of `--check`.

## `ofs fmt`: formatter

`ofs fmt` formats `.ofs` code (a tool written in OFS, `ofs/tools/ofsfmt.ofs`).

```bash
ofs fmt file.ofs        # rewrite in place
ofs fmt src/            # folder, recursive (.ofs only); no target = current folder
ofs fmt --check [paths] # CI: lists what would change and exits with code 1
ofs fmt --diff [paths]  # show the diff, write nothing
ofs fmt --stdin         # read stdin, write stdout (editors)
ofs fmt --semi [targets]   # only add the missing `;` (no other reformatting)
ofs fmt --semi --fmt [targets] # missing `;` plus normal formatting
```

Rules: 4-space indent (continuation lines inside `(`/`[` or after an operator get +4), `{` on the same line, spaces around binary operators and after `,` and `:`, at most one blank line in a row, no trailing spaces, a single `\n` at end of file. The author's line breaks are kept, and comments, strings and `attach` lines are never changed.

Guarantees (tested in `ofs/tests/fmt/run.sh`): formatting twice gives the same file, and the `ofscc` IR of the original and the formatted file is identical (the program does not change). Pending: automatic wrapping above 100 columns and sorting of `attach`.

**`--semi`: the missing `;`.** Adds the `;` at the end of each statement the compiler requires (`forge`/`const`, `return`, `break`, `continue`, `throw` and expression statements), without compiling and without changing anything else: the text stays the same and only gains the `;`. It is meant for libraries that do not compile on their own (relative `attach`). The rules are the ofscc parser's: no `;` inside `cycle` headers, after a block's `}`, on `attach`/`extern`/`claim` lines or in `monolith`/`strata` fields; `-`, `*` and `&` at the start of a new line start another command. Inside `namespace`, the `forge` items of the body also get `;`. With `--check --semi` it lists the files still missing `;` and exits with code 1. `--fmt` added alongside also applies the normal formatting. Tested in `ofs/tests/fmt/run.sh`: with the `;` removed from real files, `--semi` restores the original, and the number of `;` added is the number the compiler reports with `OFS_SEMI=warn`.

In VS Code the extension registers `ofs fmt --stdin` as the formatter; to format on save: `"[ofs]": { "editor.formatOnSave": true }`.

## `ofs test`, `ofs twin`, `ofs polish`

```bash
ofs test [--run] [--twin] [folder]   # default: ./tests
ofs twin file.ofs
ofs polish [--check] [--diff] [targets]
```

- `ofs test`: finds `*.ofs` files with a `.expected` next to them, builds and runs each one (native; `--run` uses the interpreter; `--twin` also compares both modes) and diffs the output against `.expected`. Prints `ok`/`FAIL` per file and a summary; exits 1 if any fails. `.ofs` files without `.expected` are skipped.
- `ofs twin`: runs the program interpreted and native in temporary directories and compares stdout, exit code and normalized stderr. Prints `iguais` (same, exit 0) or the first difference (exit 1). `OFS_TEST_TIMEOUT` sets the per-run limit (default 30 s).
- `ofs polish`: alias of `ofs fmt`, same options.

## IR optimization: `OFS_OPT` and `ofs build --debug`

Calling `ofscc` directly (`OFSCC_MODE=build-ir`, without the launcher) follows the same `OFS_OPT`: `0` goes to `llc`; `1`, `2`, `3` and `s` go through `clang -O<n>` (or `opt` + `llc` without clang). Difference: the launcher sets `OFSCC_LAA_GUARD=0` by itself with clang 15 or newer; when calling the driver directly, set the variable yourself to get the same object.

```bash
ofs build app.ofs              # OFS_OPT=2 (default): optimize the IR and clang with -O2
OFS_OPT=s ofs build app.ofs    # optimize for size (-Os)
ofs build app.ofs --debug      # same as OFS_OPT=0: unoptimized IR, for debugging
```

- `OFS_OPT=0|1|2|3|s` picks the optimization level of the IR and of clang in `ofs build`. The default is `2`. `--debug` is the same as `OFS_OPT=0`. Any other value prints `ofs: OFS_OPT deve ser 0, 1, 2, 3 ou s` and exits with code 2.
- **Recommendation for kernels (measured on Migmatite, 29/11):** keep the LLVM guard on, that is, do not set `OFSCC_LAA_GUARD=0` for a kernel. With the default guard, `make verify` passed in 3 of 3 runs ("Ring 3 timer preemption" with 33 and 34 preemptions). With `OFSCC_LAA_GUARD=0`, the same test failed in 3 of 3 runs (`laps=6`, it requires 10; the loop barrier drops from 473 to 50 in the kernel IR). The program gives no wrong result; the timing test is what becomes sensitive.
- With optimization, the program links only the libraries it uses (`--as-needed`). With `OFS_OPT>0` and clang 15 or newer, the LLVM 14 guard is off (`OFSCC_LAA_GUARD=0`), unless you set `OFSCC_LAA_GUARD` yourself.
- `ofs build --target windows` makes an x86-64 `.exe` (mingw): winpthreads is linked statically (the `.exe` does not need `libwinpthread-1.dll`) and the runtime is `magma_win.o`. To test under wine: `ofs/tests/windows_wine/run.sh` (threads, inline allocation and audio). The `lld-link` route (without mingw) is not validated.
- `OFS_TEST_OPT=0|1|2|3|s` (only for `tests/parity/run.sh` and `ofs/tests/regress/run.sh`) picks the `-O` level of the native binaries and the test runtime. The default is `2`, the same as `ofs build`; `0` restores the old `-O0`.
- `OFS_TEST_ALIGN=0..12` (same tests) is the alignment of the program's functions, as an exponent of 2. The default is `6`, the same as `OFS_ALIGN` in `ofs build`; `0` turns it off. It applies only to the program's IR: the test runtime is unchanged.
- On Windows, `ofs.ps1` has the same `OFS_OPT` (default 2; `--debug` = 0) and the same `OFS_ALIGN` (default 6; `0` turns it off), with the same message and exit code 2 for an invalid value.
- The program's output is the same at every level (test: `ofs/tests/opt/run.sh`). Run time and binary size change. Use `--debug` to inspect the IR the compiler generates, without the optimizer's work.
- Run-time errors (division by zero, index out of bounds, null array) print the same message and exit with code 1 at both levels.

## `ofs assay` and `ofs build --release`: contracts

```bash
ofs assay file.ofs             # boundary cases for veins with contracts
ofs build --release app.ofs    # binary without run-time contract checks
```

- `ofs assay`: for each vein with `bearing`/`settle` (or a `mineral` parameter) and only integer parameters, calls the vein at the rule boundaries (the boundary value and ±1; a parameter with no bound uses -1, 0 and 1; up to 64 cases per vein), interpreted. Cases outside the `bearing`/`grain` are listed with `--` and do not run; the others print `ok` after `settle` checks the result. The first violation stops with `ofs: [CONTRATO VIOLADO ...]` on stderr and exit code 1. With no eligible vein it says so and exits 0. The program's `core main` does not run.
- Run-time contract checks: on for `ofs run` and default `ofs build`; `ofs build --release` (or `OFS_CONTRACTS=0` in any mode) removes them. The static check (`[ERRO DE CONTRATO]`) always applies. Rules in `docs/en/LANGUAGE_REFERENCE.md`, section 4.
- `ofs doc` shows contracts: a vein page gets a **Contracts** table (`bearing`/`settle`) and each `mineral` is listed among the types, with its base in the signature and its `grain` rules in the same table.

## `ofs check`: module stratum and permissions

After checking, `ofs check` lists every module that declares or uses low-level code (the main program and each `attach`), with its stratum and claims (rule in `docs/en/LANGUAGE_REFERENCE.md`, section 12, "Stratum and per-module permissions"):

```
Estrato e permissoes (stratum / claim) por modulo:
  app.ofs (principal): stratum fault (padrao), claim abyss
  stdlib/fs.ofs: stratum fault (padrao), claim rift
  plugins/raw.ofs: stratum fault (padrao), sem claim  [usa sem claim: rift]
  caprock do principal: os anexados podem pedir rift, abyss
```

`[usa sem claim: ...]` is what triggers `[AVISO DE PERMISSAO]` (an error with `OFS_STRICT_FAULT=1`); `[claim sem uso: ...]` is a claim the module does not use. It is not printed with `OFS_PROGRESS=json` (the extension's JSON does not change).

## `ofs refract`: live editing (Fault Refract)

`ofs refract` runs the program interpreted and applies every saved edit **without restarting and without losing state**: the edited vein replaces the old one on its next call, and globals, arrays and objects keep the values they already had.

```bash
ofs refract app.ofs            # run and watch app.ofs and its local attaches
ofs refract --quiet app.ofs    # no swap notices (errors and refusals are still shown)
ofs refract ofs/examples/refract_demo.ofs   # example: edit desenhar/atualizar and save
```

- **Watches** the main file and local `attach` files (the installed stdlib and the runtime are excluded). The check runs between vein calls, every `OFS_REFRACT_PERIOD` ms (default 200), and only recompiles after the content stays the same for one period (the editor may still be writing).
- **Unsaved edits (lava).** In VS Code the change applies **without saving**: with the extension (setting `ofs.refract.liveEdits`, on by default), ~250 ms after the last keystroke the editor content goes to a draft, the *lava*, at `${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>/lava/<absolute path of the file without the leading slash>` (on Windows, `%TEMP%\ofs-refract\lava\C\...`). For each watched file, Refract uses whichever changed last: the lava or the file on disk. Saving, closing the file or undoing everything deletes the lava and Refract goes back to the disk; a lava that already existed when Refract started only counts if it changes. Nothing to configure: Refract creates the folder (0700, owned by the user) and leaves `pulse/<pid>` while it runs, and the extension only writes the lava if there is a `pulse` of a live process (with no Refract running, nothing is written). `OFS_REFRACT_DRAFT=0` turns the lava off (in Refract; in the extension, `ofs.refract.liveEdits: false`). Outside VS Code you have to **save** (or turn on the editor's auto save: for Refract it is the same as saving).
- **Half-typed code.** With the source coming from the lava, the code goes through invalid states while you type: the running version keeps going and the error **only shows if the content stays still with the error for ~1 s**, once (the same error is not repeated; `erro de compilacao no rascunho do editor (acima); a versao em execucao continua`). When it compiles again, the swap is normal. The usual stability rule (recompile only after the content stays the same for a period) still applies.
- **Compile errors** (syntax, type, attach): the diagnostic goes to stderr and the running version keeps going. Fix it and save again.
- **Only what changed** is swapped: each vein is compared with the running version. New veins and new globals are added (a new global starts with its initial value; existing globals keep their value, even if the initializer changes in the text).
- **Native veins** (crystallized or using `quartz`) are recompiled into a new `.so` in the background, together with the native veins that call them; until the `.so` is ready, the new version runs interpreted. Veins with `quartz` are compiled before the swap (they cannot run interpreted).
- **A compatible signature is accepted** even while the vein is in use (wave 4): old parameters equal and first, a new trailing parameter **with a default value** (`vein versao(k: stone = 7)`), the same return, a return that used to be `void`, a narrow integer where it was `stone` or `f32` where it was `crystal`. Old calls get the default. Message: `a assinatura de 'versao' mudou de ()->stone para (stone)->stone: compativel (1 parametro novo com padrao: k)`.
- **A `monolith` with live instances migrates** (wave 4): a new field gets the type's default, a removed field disappears, the order may change and a numeric field may change type with its value converted (`stone`↔`crystal`↔narrow integers↔`bool`). Instances are rewritten in place (pointers to them stay valid): under Refract every instance is allocated with 64 spare bytes. Message: `monolith 'Ponto' migrado ao vivo (2 instancias); campo(s) novo(s) com o valor padrao: z; convertido(s): y stone->crystal`.
- **Refusals** (the program keeps the old version and the message says what needs a restart): an incompatible signature change of a vein still called by a running vein (or handed to C as a callback, or used as a value), a removed vein still called by a running vein, a live `monolith` field changed to a type that does not convert (e.g. `stone` → `obsidian`) or growing beyond the slack, a global that changed type, an `extern` with a new signature, `strata` variants removed or reordered.
- **Loops switch in the middle (OSR, wave 4).** A running loop in an edited vein (including the `while` in `main`, which never returns) moves to the new version at its next header, with the local variables as they are; the rest of the vein after the loop is new too. A new variable before the loop gets its initial value at switch time, a removed one disappears; if one changed type, or the loop is inside `cycle`/`match`/`bedrock`, the loop finishes on the old version (message `o laco de 'main' segue na versao antiga: ...`). A loop that went native through OSR comes back to the interpreter at its header when the file changes (the native loop asks every 65536 iterations) and later goes native again with the new version. Outside a loop, the running vein finishes on the old version and the new one applies on the next call.

stderr messages (short, prefixed with `ofs refract:`): `observando app.ofs; salve (ou so edite, no VS Code) para refratar`, `2 veins refratadas (desenhar, atualizar)`, `1 vein nova (pulsar)`, `1 global novo (bonus)`, `recristalizando em segundo plano: desenhar`, `desenhar: cristalizada(s) de novo (.so novo)`, `laco de 'main' continua na versao nova (OSR)`, `variavel(is) nova(s) antes do laco, com o valor inicial: extra`, `erro de compilacao (acima); a versao em execucao continua`, `troca recusada: ...`.

Variables: `OFS_REFRACT_PERIOD` (ms, 10 to 60000), `OFS_REFRACT_DRAFT=0` (ignore the lava), `OFS_REFRACT_QUIET=1` (same as `--quiet`), plus the crystallization ones (`OFS_CRYSTALLIZE`, `OFS_CRYSTALLIZE_THRESHOLD`, `OFS_OSR=0` to turn native OSR off, `OFS_QUARTZ_CACHE`, `OFS_VERBOSE=1`). Without the wrapper: `OFS_REFRACT=1 OFSCC_MODE=run OFSCC_INPUT=app.ofs ofscc`. Available on Linux and macOS (the native part needs an `ofscc` linked with `-rdynamic`); for the phone, see `ofs refract --remote` below.

Test: `ofs/tests/refract/run.sh` (interpreted swap, crystallized vein swap, compile error, refused signature, new vein and global, `--quiet` wrapper, contracts, geode; wave 4: OSR in the `main` loop, OSR of a native loop, `monolith` migration, accepted compatible signature; lava: a draft swaps the vein with the disk untouched, a draft with an error neither swaps nor speaks before ~1 s, deleting the draft goes back to the disk, `OFS_REFRACT_DRAFT=0`, and the PC side of `--remote` without a device).

### `ofs refract --remote`: on the phone (L3)

```bash
ofs refract --remote app.oal               # or an app.ofs with android_event
ofs refract --remote app.oal --serial <id>
ofs build --target android app.oal --refract --install   # just the debug APK
```

The app runs **natively on the device** and the PC sends only the edited veins: the `--refract` build adds one dispatch cell per vein and the `geophone` agent (abstract socket `ofs-refract.<package>`, reached through `adb forward`); on every save the PC diffs vein by vein against the manifest the app sent, applies the safety rules, compiles the patch with the NDK clang (`-shared -fPIC`, linked against the app's lib) and sends it; the app `dlopen`s it, swaps the cells between two main-thread events and replies. Same process, globals at the same address. Messages (prefix `refract:`): `conectado a <pacote> (pid N, geracao G, ...)`, `alteradas: painel.texto`, `novas: painel.rotulo`, `religadas (chamam uma vein sem celula): ...`, `geracao 2 aplicada no app em 3 ms: ...`, `recusada: a assinatura de 'painel.somar' mudou (()->void -> ()->stone): ...`, `o programa nao compila; o app segue como estava`, `o app recusou o remendo: dlopen: ...`. Details, rules, protocol and security (the agent only exists in `--refract` builds and only accepts the `adb` uid, root or the app itself) in [ANDROID.md](ANDROID.md#live-editing-on-the-device-fault-refract-l3). Device test: `ofs/tests/refract/android.sh` (skips without a device; same PID before and after, counter kept, new vein, refusal, compile error). The lava also applies here: the PC reads the editor draft of the watched files (the `.oal` and the local `.ofs` files) with the same rule and the same ~1 s silence for typing errors.

## `ofs fossil`: record a run and travel back in time

`ofs fossil` runs the program interpreted and records into a `.fossil` file everything that comes from outside and is not deterministic. `ofs fossil replay` runs it again handing back the recorded values instead of those calls, without touching the real world, and the output comes out identical. With `--to`, `--back` and `--dig` you can stop at any point of the run and go back in time.

```bash
ofs fossil app.ofs                       # run and record app.fossil (-o other.fossil)
ofs fossil replay app.fossil             # replay: same output, no stdin, clock, files...
ofs fossil replay app.fossil --to 120    # stop before step 120 and show locals and globals
ofs fossil replay app.fossil --to L42    # first time line 42 of the main file runs
ofs fossil replay app.fossil --to util.ofs:7   # a line of a local attach
ofs fossil replay app.fossil --to weigh  # entry into the vein weigh
ofs fossil replay app.fossil --to L42 --back 10   # 10 steps before that point
ofs fossil replay app.fossil --back 5    # 5 steps before the end
ofs fossil replay app.fossil --dig       # interactive mode (below)
ofs fossil replay app.fossil --to L42,pesar  # several targets: one replay per target, with a '== --to <target>' header
```

**What is recorded.** Every external call goes through the interpreter's Rift (`extern vein`, `rift vein` and the runtime's native veins such as `ofs_read_line`), and each symbol has a policy:

- **world** (recorded; not called on replay): input (`read`, `fgets`, `fread`, `getchar`, `ofs_read_line`, `recv`, `SSL_read`, `getrandom`), clock (`time`, `clock_gettime`, `gettimeofday`, `clock`, `localtime(_r)`, `pulse.now_ms`, `sleep`/`usleep`, which do not wait on replay), randomness (`rand`, `random`, `drand48`, `srand`, `arc4random`...), environment (`getenv`, `ofs_getenv`), process (`getpid`), files and network (`fopen`, `fclose`, `fseek`, `open`, `close`, `stat`, `socket`, `connect`, `accept`, `system`, `remove`...). It records the return value and **the bytes C wrote into the program's buffer** (`read` → `r` bytes, `fgets` → the text, `fread` → `r * size`, `clock_gettime` → 16 bytes...). On replay the bytes go into the current buffer (the address changes between runs; the argument is the same). Text returned by C (`getenv`, `ofs_read_line`) comes back as a copy; `FILE*`/`DIR*` come back as an opaque value that only serves the recorded calls.
- **output** (`write`, `fwrite`, `fputs`, `fputc`, `fprintf`, `fflush`, `printf`, `puts`, `putchar`, `send`, `SSL_write`): records the return value and a hash of the data. On replay, console output (fd 1/2, `stdout`/`stderr`) really runs; file or network output becomes a **checked no-op**: if the data changed, `ofs fossil: aviso: a saida de 'fputs' (evento 13) difere da gravada`.
- **everything else** (pure C functions, `strlen`, `snprintf`, `malloc`, `memcpy`, math): really runs in both modes. `OFS_FOSSIL_WORLD="my_fn:other"` treats your own functions as world (return value only).
- `echo` belongs to the interpreter and repeats by itself. Command-line arguments: the language does not read `argv` yet, so there is nothing to record.

**Crystallization and OSR are off** during `ofs fossil` and replay: native code does not go through the external-call hook nor count steps. Veins with `quartz` stay native (warning: external calls made inside them are not recorded).

**Format** (version 1, text with raw payloads prefixed by their size; see `ofs/ofscc/fossil.ofs`):

```
OFS-FOSSIL 1
S <source hash> <n>\n<program path>
E <symbol> <rk> <value> [<float bits> [<output hash>]]   one call
<n>\n<bytes>                     returned text (rk 1) or new block (rk 3)
M <arg> <n>\n<bytes>             memory C wrote into the argument
F <steps> <events> <exit code>   end
```

`rk`: 0 = raw value, 1 = text, 2 = the argument itself (`fgets` returns the buffer), 3 = new memory block (`localtime`). Trailing zeros of an `E` line are omitted. A program doing 200 thousand `rand()` calls records 3.9 MB.

**Changed program.** The header stores the hash of the content of the main file and the local `attach`es. If it changed: `ofs fossil: aviso: o programa mudou desde a gravacao (o hash do fonte difere); o replay pode divergir`. If the program makes a different external call than the recorded one, replay stops with exit code 3: `o replay divergiu no evento 1 (passo 2): a gravacao tem 'time', o programa chamou 'rand'`. At the end, the step count is checked against the recording. Without `OFSCC_INPUT`, replay uses the path in the header.

**Going back in time.** A *step* is one executed statement (in `main`, in called veins and in the global initializers), counted the same way while recording and replaying. `--to` stops **before** the step and shows where it is and the variables (vein locals and globals declared in the program's files; arrays and `monolith`s expanded):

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

Program output is hidden up to that point. To go back, replay keeps **layers**: every `--layer N` steps (default 2000) the whole process is duplicated with `fork` (copy-on-write: variables, interpreter heap, raw memory and C memory) and the copy sleeps. Going to an earlier step wakes the closest layer before it, which re-executes (silently) up to the step; the current timeline ends. There are at most 32 layers: beyond that, every other one is dropped and the interval doubles. The process the shell waits for becomes a supervisor that only receives the exit code (on Linux it is a "subreaper", so it notices if the run crashes: `ofs fossil: o replay caiu (sinal 9)`).

**Interactive mode** (`--dig`, or `-i`): starts at step 1 (or at `--to`) and reads commands from the terminal (the command words are Portuguese, themed like the rest of the language; the one-letter shortcuts are the usual debugger ones):

| command | shortcut | what |
|---|---|---|
| `segue [n]` | `n` | moves forward n steps showing the program output |
| `cava [n]` | `b` | goes back n steps in time ("dig") |
| `ir <target>` | `g` | goes to a step (earlier or later), `L<line>`, `file.ofs:<line>` or vein (line and vein search forward; with no occurrence ahead, it stays at the requesting step with the warning `o alvo nao aparece depois do passo N; ficou no passo N`) |
| `ver <name>` | `p` | prints a variable (local, then global) |
| `estrato` | `e` | locals and globals; Arrays and monoliths with items take several lines (items indented 8 spaces, closing at 4), which the DAP reads as one value |
| `onde` | `w` | step, full file path:line, vein, the line text and the stack (one `fossil: quadro N | file:line | vein name` line per frame, 0 = the top) |
| `sai` | `q` | quits |

At the end of the program the mode goes on (`fossil: fim do programa (passo 47, codigo 0)`) and `cava`/`ir <step>` still work; a runtime error also lands at the prompt.

**Cost** (Ryzen 5 5600GT, `bench/ofs/fib.ofs` interpreted, `fib(35)`, 74.6 million steps): plain 6.21 s (before this change: 6.42 s, so the interpreter without recording did not get slower); recording 6.40 s (+3%); replay 6.43 s. With many external calls the cost is per call: 200 thousand `rand()` take 0.05 s plain, 0.32 s recording (each event hits the disk right away, so a crashing program leaves the recording up to the crash) and 0.14 s with `OFS_FOSSIL_SYNC=0` (written at the end); replay takes 0.12 s.

Variables (without the wrapper): `OFS_FOSSIL=record|replay`, `OFS_FOSSIL_FILE=file.fossil`, `OFS_FOSSIL_TO`, `OFS_FOSSIL_BACK`, `OFS_FOSSIL_DIG=1`, `OFS_FOSSIL_LAYER`, `OFS_FOSSIL_SYNC=0`, `OFS_FOSSIL_WORLD`; e.g. `OFS_FOSSIL=record OFS_FOSSIL_FILE=app.fossil OFSCC_MODE=run OFSCC_INPUT=app.ofs ofscc`. Recording and replay work wherever `ofs run` works; going back in time (`--back`, `--dig`, `cava`) needs `fork` (Linux, Android/Termux, macOS; on Windows only forward `--to`).

**VS Code:** the commands `OFS: Fossil: Go to a Point of a Recording`, `Fossil: Next Step` and `Fossil: Previous Step` run `ofs fossil replay --to`, show the state in the "OFS Fossil" channel and highlight the step's line in the editor. The debugger (DAP) uses this recording: see "Debugger (DAP) over `fossil`" below.

Known limits: `scanf`/`fscanf` (outputs through variadic pointers) and functions that fill structures outside the table do not restore memory (use `read`/`fgets` + `sscanf`, which is pure); UI apps (X11/Android events) are not recorded; calls through a vein value coming from C (`call_native_sig`) really run.

Test: `ofs/tests/fossil/run.sh` (records a program with stdin, clock, randomness, environment, a file and a `rift vein` with `bind`; replays with all of it changed and checks identical output and the file not rewritten; `--to` by step, line, `file:line` and vein with the variable values; `--back` with layers every 7 and 2000 steps; `--dig` with `ir`/`ver`/`segue`/`cava`/`estrato`; changed program warns and diverges; no layer left behind; several targets (`--to a,b` and a repeated `--to`) through the wrapper, one replay per target, in order).

## JSON diagnostics and `ofs symbols` (for editors)

**JSON diagnostics.** With `OFS_PROGRESS=json`, every compile error and warning (syntax, types, `attach`, stratum, permission, contract, arena, geode...) is printed to stdout as **one JSON line**, as soon as it is found. Without `OFS_PROGRESS=json` the text is the same as always (the `regress` tests compare those messages). With `OFS_PROGRESS=json` the stages are also printed as JSON in `ofs run` (before the program's output, which does not change), `ofs tokens` and `ofs ast` (before the token list or the AST) and in `ofs refract`.

```json
{"kind":"diagnostic","level":"fault","category":"ERRO SINTATICO","file":"indice_erro.ofs","line":6,"col":19,"msg":"expected expression","hint":"confira delimitadores ({}, (), []), pontuacao ou palavras reservadas.","context":"  --> token encontrado: ';'"}
```

| Field | Meaning |
|---|---|
| `kind` | always `"diagnostic"` |
| `level` | `"fault"` (error), `"warn"` (warning) or `"note"` |
| `category` | the text label: `ERRO SINTATICO`, `ERRO SEMANTICO`, `ERRO DE TIPO`, `AVISO DE PERMISSAO`... |
| `file`, `line`, `col` | file, line and column (1-based; the column is the start of the token, in characters; `0` when there is none). `file` is `""` when there is no file |
| `msg` | the message |
| `hint` | the hint, if any (without the `dica:` prefix) |
| `context` | extra lines the text shows before the hint, if any (for example, the token found) |

Texts are really JSON-escaped: quotes, backslashes and control characters (`\n`, `\t`, `\u00XX`); UTF-8 accents pass through unchanged. Every line is valid JSON (`json.loads` line by line). Stage events (`stage_start`, `stage_end`, `finished`) are unchanged. Diagnostics are printed immediately, so a syntax error comes out before the final summary.

**Note on the column.** The column is the **start** of the token, counted in characters (not UTF-8 bytes), starting at 1. The automatic `;` still uses the token's end in bytes (the lexer's internal `ecol` field).

**`ofs symbols`: index of definitions and references.** `ofs symbols file.ofs` (or `OFSCC_MODE=symbols`) prints **one JSON document** with what the program defines and uses, including the attached modules. It is the base for an LSP server (go to definition, references, rename, completion and hover).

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

- `definitions`: `id` (`file:line:column:name`, the same for the same source), `name`, `kind` (`vein`, `core`, `forge`, `const`, `monolith`, `field`, `strata`, `variant`, `habit`, `method`, `namespace`, `extern`, `rift`, `attach`, `param`), `signature`, `container` (monolith, strata, namespace or impl), `file`, `line`, `col` (start of the name), `length`, `local` (`true` for parameters and locals, with lexical scope). Method calls (`r.area()`) come with the method's definition (`Rect__area`), and generic instances (`Caixa<stone>`) as `Caixa__stone`, with the name the compiler uses in the IR.
- `references`: `name`, `file`, `line`, `col` (start of the use), `length`, `role` (`read`, `write`, `call`, `field`, `type`) and `def` (the `id` of the definition, or `null` when it does not resolve, as with the built-in `echo`).
- `diagnostics`: the same objects as in the section above.
- Namespace members come without the prefix (`util.dobro` appears as `dobro`, with `container` `util`).

Limits: resolution is lexical and by name, with the type checker for methods and generics. What has no definition in the code (such as `echo`) gets `def: null`. With a syntax error, the index is printed with the diagnostic and with what the parser could read (in an error inside a vein, the rest of that vein may be missing). It exits with code 0: the error is in `diagnostics`. The fixture is `ofs/tests/symbols/indice.ofs`.

Test: `ofs/tests/symbols/run.sh` (valid JSON for every error file in `regress`; escaping of quotes, backslash, tab and UTF-8; definitions, signatures, scopes and references; file with a syntax error; the project's `./.ofs/libs`).

## `ofs lsp`: language server for editors

`ofs lsp` starts the OFS language server (LSP) over stdio: the editor speaks the protocol and the server analyzes the code with the compiler. It needs Node.js 18 or newer. The server is `src/vscode-extension/src/lsp/server.js`, with no dependencies.

```bash
ofs lsp        # reads and writes LSP on stdin/stdout (the editor starts it)
```

- **Diagnostics:** `ofs check` in JSON (syntax, semantics and types), also for unsaved text. The compiler column counts characters and points to the start of the token; the server converts it to UTF-16 indices and marks the whole token. Each open file shows its own analysis; an attached file that is not open shows what the files that attach it report (their union, without repeats).
- **Definition, references and rename:** `rename` refuses symbols with no definition in the code (such as `echo`), stdlib definitions and reserved words. References and rename cover the project: the workspace files that attach this file (`attach {F:...}`, direct or indirect, up to 4 levels) are read with their `symbols` (the editor's text, if open). Before editing, rename checks that the text at each position is the old name; if not, it refuses.
- **Completion:** visible definitions (locals above the cursor), fields after `x.`, keywords, types and, after `attach {`, the modules.
- **Hover:** the signature (from `ofs symbols`) and the doc: the `//` block right above the declaration, with `@param`, `@returns` and `@example` (see "How to comment code").

On each change (after a 350 ms pause) the server runs `check` and `symbols` on the source. Unsaved text goes to a temporary file `.<name>.lsp-<pid>-<n>.ofs` next to the original (so relative `attach` still resolves) and is deleted right after. One analysis at a time.

**Limits:** the attach scan knows only `attach {F:path}` (not `attach {module}`), up to 3000 files outside `stdlib`, `dist`, `bootstrap` and `node_modules`; renaming an instantiated generic is refused (the compiler gives no exact position in the source).

**In the extension:** the `ofs.lsp.enabled` option (default `false`). When on, the extension starts the server (a minimal client in `src/lsp/client.js`, without `vscode-languageclient`) and turns off the regex providers (`check` diagnostics, hover and completion); if the server stops, they come back. Changing the option asks you to reload the window.

## Debugger (DAP) over `fossil`

The debug adapter (`src/vscode-extension/src/dap/adapter.js`, plain Node) runs the program as an `ofs fossil` recording and walks it with `ofs fossil replay --dig`. That is why you can travel back in time.

In the extension, the `ofs` type (in `launch.json`, "OFS: Debug with time travel"). Settings: `program` (required), `cwd`, `stopOnEntry` (default `true`), `stdinFile` (the recording's standard input) and `ofsPath` (launcher; defaults to the package or repository one).

| Request | What it does |
|---|---|
| `launch` | records the run with `ofs fossil` in a temporary folder (with `args`, passed to the program as `ofs fossil file.ofs -- args`) and starts the replay |
| `setBreakpoints` | breakpoints per file and line; the file matches by full path when the fossil gives it, otherwise by base name (`ir file.ofs:line`) |
| `continue` | goes to the next breakpoint, or to the end (with no breakpoints it goes straight to the end) |
| `next` | step over: stops when the stack is no deeper than at the start (a whole call in one step) |
| `stepIn` | one step; enters the call if it starts in that step |
| `stepOut` | goes on until the stack is shallower than at the start (leaves the current vein) |
| `stepBack` | one step back (`cava 1`), with the stack of that step |
| `reverseContinue` | goes back to the previous breakpoint |
| `stackTrace` | the stack inferred from the steps: one frame per vein (top first), with the line of each call |
| `scopes`, `variables` | locals and globals of the top frame (`estrato`) |
| `threads` | one thread (`main`) |
| `disconnect` | ends the replay and deletes the recording |

**Limits:** one thread. The stack comes from the fossil's `onde`, frame by frame (file and line of each call), also in recursion. Only the top frame's variables appear. At the end of the program the stop says "fim do programa" and you can still go back. `continue` with breakpoints walks step by step (slow on long programs). Going back in time needs `fork` (Linux, Android/Termux, macOS), so on Windows `stepBack` does not work. Arguments: `args` go to the recording (`ofs fossil file.ofs -- args`; `ofs run file.ofs -- args` too). The program reads them with `process.args()`, whose first item is the executable. The DAP adapter infers the stack from the steps only when the fossil does not show the frames (an older version).

**Tests:** `bash ofs/tests/lsp/run.sh` (server, client with a simulated `vscode`, DAP adapter and `ofs lsp` through the launcher).

**Test in the real VS Code:** `npm run test:vscode`, inside `src/vscode-extension`. It starts VS Code (`code`, or whatever is in `OFS_VSCODE_BIN`) with `--extensionDevelopmentPath` and `--extensionTestsPath=test/vscode/index.js`, without downloading anything. The user profile, the extensions folder and the copy of the sample workspace (`test/vscode/workspace`) are temporary and are removed at the end; the copy's `ofs.path` points to `src/packaging/linux/ofs` and `ofs.lsp.enabled` is on. It covers diagnostics with line and column, definition (vein, method and symbol from an attached file), references, hover, completion, rename with a file that attaches the module, unsaved text, and the `ofs` debug session (breakpoints, a stack with recursion, steps, `stepBack`, `reverseContinue`, end of the program, `disconnect`). At the end it checks that no process of the run is left (LSP, adapter, fossil, ofscc). It needs a graphical session (`DISPLAY`). With `OFS_VSCODE_KEEP=1` the profile is kept for debugging.

## `ofs quarry`: packages

`ofs quarry` is the package manager (the quarry the libraries are extracted from). It is written in OFS (`ofs/tools/quarry.ofs` + `quarry_json.ofs`) and compiled and cached by the wrapper like `ofs fmt`/`ofs doc`.

```bash
ofs quarry add granito            # range ^<latest>; also granito@1.2.3, granito@^1.2, granito@beta (channel); --project: ./.ofs/libs of the project
ofs quarry remove granito         # drop it from the project and delete orphaned dependencies
ofs quarry list                   # what is installed, with versions
ofs quarry search text            # search names, descriptions and tags in the registry
ofs quarry update [granito]       # raise versions within the ofs.claim ranges
ofs quarry install                # reproduce the project: install what ofs.lode says, verifying sha256
ofs quarry publish [--out dist] [--origin <url>] [--deposit registry.json] [--sign <key>]
```

### Community catalog OFS Libs

Use the signed community catalog directly from Quarry:

```bash
ofs quarry add regex
ofs quarry search regex --registry ofs-libs
ofs quarry add regex --registry ofs-libs --project
ofs quarry update --registry ofs-libs --project
ofs quarry install --project
```

`OFS_QUARRY_REGISTRY=ofs-libs` selects the catalog for the current session. Quarry verifies the signed registry and package releases with the OFS Libs public key, checks each package SHA-256, and records release URLs in `ofs.lode` for reproducible installs. OpenSSH (`ssh-keygen`) is required for signature verification.

**Where it installs:** `$OFS_LIB_HOME`, or `~/.ofs/libs`, which `attach` already searches. Each package goes to `~/.ofs/libs/<package>/` (the `.tar.gz` contents plus `.assay`, with the verified version and hash) and gets a one-line "vein" `~/.ofs/libs/<module>.ofs` (`attach {F:<package>/<main>}`), so `attach {granito}` finds it with no configuration, in both `ofs build` and `ofs run` (hyphens become underscores: `terminal-colors` → `attach {terminal_colors}`). Installation is per user, with `--project` it goes to `./.ofs/libs` of the current folder (the project), and `attach` searches there **before** the global library: it walks up the parent folders of the file that does the `attach` and takes the first `.ofs/libs/<module>.ofs`. Without `--project` the install is per user; projects with different versions of the same package use `--project` or switch with `ofs quarry install`. If the stdlib has a module with the same name (`core`, `fmt`, `io`...), it wins the search; `quarry` warns and suggests `attach {F:<package>/<main>}`.

**Where it downloads from:** the registry in `OFS_QUARRY_REGISTRY` (or `--registry`): an `http(s)://` URL, `file://` or a path (a `.json` file or a folder with `registry.json`). Default: the OFS Libs community catalog at `https://adamgabriel1.github.io/ofs-libs/registry.json`. Use `--registry ofs-core` for the previous OFS registry. Each version points to a GitHub release `quarry-<package>-<version>` (published by the `publish-libraries.yml` workflow, with no npm and no `NPM_TOKEN`); if that fails, `quarry` tries `<registry folder>/dist/<file>`. With a local registry the file next to it comes first, so no network is needed. Downloads use the system `curl`: the stdlib `tls.ofs` does not follow redirects (GitHub releases redirect) and needs `-lssl`. Extraction uses `tar`. The sha256 is computed in OFS (`sha256.ofs`).

### Signatures and per-project installs

Packages can be signed with `ssh-keygen -Y sign` (namespace `ofs-quarry`):

- `ofs quarry publish --sign <private-key>` (or `OFS_QUARRY_SIGN_KEY`) writes `dist/<name>-<version>.tar.gz.sig` next to the package. Publish the `.sig` together with the `.tar.gz`: on install it is fetched from `<package URL>.sig`.
- `add`, `install` and `update` check the signature with `ssh-keygen -Y verify` against the **allowed_signers** file (`--allowed-signers <file>`, or `OFS_QUARRY_ALLOWED_SIGNERS`, or `~/.config/ofs/allowed_signers`; OpenSSH format: `principal key-type key`).
- A package **without** `.sig` is refused. The `--allow-unsigned` option (or `OFS_QUARRY_ALLOW_UNSIGNED=1`) accepts it with a warning. A signature from a key that is not in allowed_signers, or that does not match the package (including a `.sig` of another version), is an error, and nothing is installed.
- A package downloaded again loses its cached `.sig`: the signature is fetched again.

### Manifest `ofs.claim` and lock `ofs.lode`

The manifest is a key = value file (ODL describes HTML documents, so it does not fit this job). Comments start with `#`:

```ini
name = my-app
version = 0.1.0
description = Example
main = libs/my_app.ofs           # for publish; default libs/<name>.ofs
# optional for publish: author, license, tags = a, b, channel = beta, include = libs, assets

[deps]
granito = ^1.2      # >=1.2.0 <2.0.0  (^0.3 = >=0.3.0 <0.4.0)
basalto = ~1.0.3    # >=1.0.3 <1.1.0
xisto = 1.x         # any 1.*.*
ardosia = 2.0.1     # exact (also >=1.0 <2.0, *)
```

`ofs.lode` is generated, with one section per package (direct and transitive): exact `version`, `sha256` of the `.tar.gz`, the `url` it came from, `main` and `deps`. When the lock covers the manifest, `install` uses only the lock (no registry needed) and **refuses** a package whose sha256 does not match. It also refuses when the registry has a different hash than the lock for the locked version. Registry versions without `sha256` cannot be installed.

**Dependencies between packages:** a package published with `[deps]` in its `ofs.claim` carries those ranges into its registry entry. For each package, resolution picks the highest version that satisfies every requested range (the locked one, if it still fits) and then follows that version's dependencies. If no version satisfies every range, that is a conflict: nothing is written, and the message lists who asked for what (`conflito: nenhuma versao de basalto satisfaz ^1.0 (pedido por granito@1.0.0); ^2.0 (pedido por xisto@1.0.0)`).

**Publishing:** run `ofs quarry publish` in the package folder. It builds a reproducible `dist/<name>-<version>.tar.gz` (sorted by name, with zeroed dates and owners and `gzip -n`, so the same source gives the same sha256). The archive holds `include` (default: the folder of `main`), the manifest, `README.md` and `LICENSE`. The command prints the registry entry with its hash and uploads nothing. `--origin` sets the URL (`{name}`, `{version}`, `{file}` are replaced; without it the URL is the file name, relative to the registry). `--deposit registry.json` writes the entry into the registry. `src/packages/build_packages.sh` does this for the 19 libraries in `src/packages/src/`, which still use the old `ofspkg.json` (also accepted).

Test: `ofs/tests/quarry/run.sh` (temporary local registry, temporary `HOME`/`OFS_LIB_HOME`; temporary `ssh-keygen` keys for the signature; `--project` and the project's `attach`). Pending: uploading the release from `publish`.

## `ofs metamorfose`: the report of the `xen_sys` direct path (L1)

`xen_sys` runs each function through libc or the direct syscall, according to `OFS_METAMORFOSE` (`libc`, `direta` or `sombra`; see the system-without-libc section of `LANGUAGE_REFERENCE`). With `OFS_METAMORFOSE_RELATORIO=file`, the program records what happened; `ofs metamorfose relatorio` summarizes it:

```
OFS_METAMORFOSE=sombra OFS_METAMORFOSE_RELATORIO=rel.txt ./program
ofs metamorfose relatorio -o rel.txt   # or: OFS_METAMORFOSE_RELATORIO=rel.txt ofs metamorfose relatorio
```

`OFS_VDSO=off` turns off the vDSO for the direct path's clock: the clock goes to the syscall (the fallback), with the same output.

`OFS_ALIGN=n` (default 6) aligns the program's functions to 2^n bytes in `ofs build` (6 = 64 bytes); `OFS_ALIGN=0` turns it off. The Windows `ofs.ps1` works the same way. Without it, hot functions can vary up to ~18% in time as the runtime's size shifts the code.

### Without libc: `ofs build --nolibc`

The `fs.ofs` module also creates, lists, copies and removes directories and checks executable permissions without libc; `fs.set_executable()` uses `chmod` through `fchmodat` in the Linux runtime.

`ofs build --nolibc file.ofs` (or `OFS_LIBC=off`) produces, on Linux x86-64 and aarch64, a static executable **with no libc**: its own `_start`, memory routines, an `mmap` allocator, output through `write` and number↔text conversion written in OFS (runtime `magma_nolibc.o` / `magma_nolibc_aarch64.o`). Hello world is ~20 KB with an empty `nm -u`. For aarch64 from an x86-64 host: `OFSCC_TARGET=aarch64-unknown-linux-gnu` (links with `ld.lld`; `OFS_LLD` picks another). `OFS_RUNTIME_NOLIBC` points to another runtime.

Already available without libc on Linux x86-64 and aarch64 (section 6, lote 4): threads (`plume`, `conduit`, `clasp` over `clone` + `futex`, per-thread TLS, `mmap` stacks with a guard page); `printf`, `snprintf`, `sprintf` and `sscanf` (`%d %i %u %x %X %o %c %s %p %f %e %g %%`, with width, precision, `*` and the `hh h l ll z j t L` modifiers); `qsort` and `bsearch` (C comparator); `sin`, `cos`, `tan`, `exp`, `log`, `pow`, the `f32` variants, and `exp2`, `exp10`, `log2`, `log10`, `sincos`, `fmax`, `fmin`, `fabs` (within 1 ulp of glibc, checked on 550 thousand inputs: `ofs/tests/nolibc/math_diff.ofs`). Lote 5 (L5), also without libc on Linux x86-64 and aarch64: name resolution (`getaddrinfo` and `freeaddrinfo` of its own: `/etc/hosts`, then DNS over UDP through the servers and options of `/etc/resolv.conf`, A and AAAA, `timeout` and `attempts`, IPv4/IPv6 literals and `localhost`; the sockets go through direct syscalls); time zones (`localtime_r`, `gmtime_r`, `mktime`, `timegm`, `strftime` reading the system tzdata: TZif v1 to v3 and the POSIX rule of the footer; output identical to glibc on 17 zones × 3016 instants); processes (`fork`, `waitpid`, `pipe`, `dup2`, `posix_spawn` and `posix_spawnp`, `setenv`/`unsetenv`); files (`stat`, `access`, `rename`, `opendir`/`readdir`/`closedir` over `getdents64`, `unlink`, `rmdir`, `getcwd`); `random` (`getrandom`). `dlopen` has no ELF loader: `dlsym(NULL, "environ")` works (`process` uses it), and loading any other library prints a clear error. Known gaps: `mktime` in local-time gaps and in repeated hours without `tm_isdst` was not compared with glibc; no search-domain expansion (`search`), no `getnameinfo`, and no `%E`/`%O` modifiers in `strftime`. The Windows C-runtime-free path: see the next section.

### Choosing the link path (L7): `OFS_LIBC` and `--relatorio`

On Linux (x86-64 and aarch64) `ofs build` picks the path itself (`OFS_LIBC=auto`, the default since 11/30): it links **without libc** when the program only uses what the libc-free runtime has (every undefined symbol is in `magma_nolibc`) and uses no user libraries (`OFS_LINK_LIBS`), no `magma.cast`, and no `dlopen` of a library path (`dlopen(NULL)` and `dlsym(NULL, "environ")`, used by `process`, stay libc-free); otherwise it links with libc. `OFS_LIBC=on` (or `--libc`) forces libc; `OFS_LTO=1` uses the libc link; `--nolibc` (or `OFS_LIBC=off`) forces no libc and fails with a clear error if it cannot. `ofs build --relatorio file.ofs` prints `Independencia: 100% OFS (sem libc)` or `Independencia: com libc: usa <libraries and symbols>` (the report keeps the Portuguese word); with `OFS_PROGRESS` the path goes to stderr. The `magma_nolibc.o` used must be this version's (the new allocator uses the header the llvmgen inline path recognizes). The libc-free path wins or ties on all 5 benchmarks (see [PERFORMANCE.md](PERFORMANCE.md)). On Termux (Android, aarch64) the `auto` path also links without libc, but only when the program uses no name resolution (`getaddrinfo`, `gethostbyname`...) and no timezone calls (`localtime`, `mktime`, `strftime`, `tzset`...): Android has no `/etc/resolv.conf` and no `/etc/localtime`/zoneinfo, so the libc-free version would give UTC silently and fail external lookups (measured on a moto g(8)); those programs stay on bionic's libc. The `--target android` target (NativeActivity APK) is unchanged. On macOS and Windows the default keeps the system libc/C runtime. With `--nolibc` (or `OFS_LIBC=off`), `dlopen`/`dlsym`/`dlclose`/`dlerror` load ELF libraries through the runtime's own loader (`dl_elf.ofs`) when they do not depend on libc; those that depend on libc (`libc.so`, `libm.so`, `libsqlite3.so` and similar), TLS or IFUNC are refused with the reason in `dlerror`. With the default (`auto`), `dlopen` of a library given by path still goes to libc.

### Windows without a C runtime: `ofs build --target windows --nolibc`

With `--nolibc` (or `OFS_LIBC=off`) and a Windows x86-64 target, the `.exe` links with `magma_windows_nocrt.o` (source: `ofs/stdlib/runtime/magma_windows_nocrt.ofs`) and `tls_win64.o` (the TLS directory the loader needs without a CRT), with entry point `mainCRTStartup` and no msvcrt or ucrt. The program imports only system DLLs: `KERNEL32.dll`, `WS2_32.dll` (networking) and `BCRYPT.dll` (entropy); `llvm-readobj --coff-imports` checks it. What may be imported is listed in `nocrt_win/api_sistema.txt`; any other libc symbol stops the link with an error. Memory goes through `HeapAlloc`; output and files through `WriteFile`/`ReadFile`; paths in UTF-16 (`CreateDirectoryW`, `DeleteFileW`, `MoveFileExW`, `FindFirstFileW`, `GetFileAttributesExW`...) with the Linux x86-64 `stat` and `dirent` layouts; arguments through `GetCommandLineW` with the `CommandLineToArgvW` rules; threads through `CreateThread`, with mutexes on `SRWLOCK`; networking through Winsock (`socket`, `connect`, `bind`, `listen`, `accept`, `getaddrinfo`, `WSAStartup`); processes through `CreateProcessW` with pipes; local time through `GetTimeZoneInformation` with the year's daylight rules (`localtime_r`, `mktime`, `strftime`), using only the zone configured in Windows (no tzdata history); `random` through `BCryptGenRandom`; `dlopen`/`dlsym` through `LoadLibraryA`/`GetProcAddress`; `system()` through `CreateProcessW` with `cmd /d /s /c`. Without mingw, the link uses `lld-link` (or `ld.lld -m i386pep`) with import libraries generated by `llvm-dlltool` from `api_sistema.txt`; `OFS_WIN_LINKER=lld` or `ld.lld` forces that path. Limits: `dlerror` gives no reason; `getaddrinfo` is the system one (no `OFS_HOSTS`/`OFS_RESOLV_CONF`). `OFS_RUNTIME_WIN_NOCRT` points to a ready runtime; without it, the runtime is compiled once into `~/.cache/ofs`. Tests: `ofs/tests/windows_nocrt/run.sh` (wine; argv checked against the system `CommandLineToArgvW`, networking, processes, files, time, random, dlopen and the lld link).

### System readers (L0): `xenolith_pe` and `xenolith_macho`

`ofs/tools/xenolith_pe.ofs` (`XPE_ARQ`, `XPE_MODO=exports` or `stubs`) reads an x86-64 PE/COFF (DLL or EXE): exports by name, ordinal and forwarder, and the syscall number of each `Nt*`/`Zw*` stub (`4C 8B D1 B8 <N>` ... `0F 05`; without that shape, `-1`, never a guess). Inside a Windows process, `ofs/stdlib/xenolith_pe_win.ofs` finds `ntdll` and `kernel32` through the PEB (`gs:[0x60]`, the loaded module list) and resolves `GetProcAddress`, `LoadLibraryA` and forwarders, without an import table; test `ofs/tests/xenolith_pe` (on wine). `ofs/tools/xenolith_macho.ofs` (`XMO_ARQ`, `XMO_ARCH=arm64|x86_64`, `XMO_MODO=exports|stubs`) reads 64-bit Mach-O, including universal (fat) files: load commands, `LC_SYMTAB`, the export trie (`LC_DYLD_EXPORTS_TRIE` or `LC_DYLD_INFO`), and the libsystem_kernel stubs (`mov x16, #N; svc #0x80` on arm64; `mov eax, 0x2000000+N; syscall` on x86-64). The dyld shared cache is read too (`XMO_DSC=<main file>`, with `XMO_IMAGEM`, default `libsystem_kernel.dylib`): header (new or Old image table), mappings, `.01` sub-caches (v1 or v2 format), and the export trie and stubs of the image, with virtual addresses converted through each file's mappings. The test (`ofs/tests/xenolith_macho`) builds a synthetic cache with `gera_dsc.py` from dylibs made by clang and `ld64.lld` (arm64 and x86-64, four format combinations) and checks exports, stubs and the BSD numbers. The header offsets come from reading the text of `dyld_cache_format.h` (not from a compiler): the real Apple cache is validated only by the macOS CI (optional step `Leitor do dyld shared cache` in the `build-macos` job), and without macOS here it is not tested. Numbers are checked against `llvm-readobj`/`llvm-nm`/`llvm-objdump` and against the BSD table (exit 1, read 3, write 4, open 5, close 6, getpid 20).

`OFS_LTO=1` links the program with the runtime through LTO (the `magma.ll` next to `magma.o`): the alloc benchmark drops from ~8 to ~4 ms, but `ofs build` gets ~3x slower. Off by default; not used with `--debug` or `magma.cast`.

Each function shows its mode (`direta` or `sombra`), how many shadow comparisons matched and how many diverged. The last line says how many functions used the direct path and how many passed the shadow check with no divergence.

## C headers (`attach {xenolith:...}`)

The compiler reads the header with the own reader (or with clang) the first time and keeps the result in a cache. After that the build does not read the header again while the header, the target, the flags and the reader stay the same (see the xenolith section of the language reference).

| Variable | Effect |
|---|---|
| `OFS_XENOLITH_READER` | `auto` (default): the own reader and, if it fails, clang (the notice appears with `OFS_VERBOSE=1`); `own`: only the own reader, no clang; `clang`: only clang |
| `OFS_XENOLITH_INCDIRS` | system folders for the own reader, separated by `:` (replaces the defaults). The defaults are the clang headers folder (or gcc's, without clang), `/usr/local/include`, `/usr/include/x86_64-linux-gnu` (if it exists; on Linux aarch64, `/usr/include/aarch64-linux-gnu`) and `/usr/include`. On Android with `$PREFIX` (Termux): `$PREFIX/lib/clang/*/include`, `$PREFIX/include/aarch64-linux-android` and `$PREFIX/include` |
| `OFS_XENOLITH_HOST` | fakes the own reader's host (tests and cross runs): `linux-x86_64`, `linux-aarch64` or `android-aarch64`. Without it, the host comes from `uname` (with `/system/build.prop`, Termux's `$PREFIX` or `uname -o` = Android meaning Android) |
| `OFS_XENOLITH_CLANG` | path of the clang used by the clang reader (default: `clang` from PATH) |
| `OFS_XENOLITH_NDK` | NDK of the android target (default: `OFS_XENOLITH_NDK`, `ANDROID_NDK_HOME`, `ANDROID_NDK`, or the newest NDK under `ANDROID_SDK`/`ANDROID_HOME`/`ANDROID_SDK_ROOT`/`~/Android/Sdk`). With `OFSCC_TARGET=android` the header comes from its sysroot; without an NDK, `attach {xenolith:...}` stops with an error |
| `OFS_XENOLITH_CFLAGS` | extra clang flags (`-I`, `-D`, `--sysroot=...`), used only by the clang reader; for example for cross targets |
| `OFS_XENOLITH_CACHE` | cache folder (default: `$XDG_CACHE_HOME/ofs/xenolith` or `~/.cache/ofs/xenolith`) |
| `OFS_VERBOSE=1` | shows how many declarations of each header were used and how many were skipped |

Deleting the cache folder forces every header to be read again. Without clang installed, the own reader covers the common headers; the error asks for clang only when the own reader fails too (`OFS_XENOLITH_READER=clang`, or `OFS_XENOLITH_CLANG` to point to another clang). With the fallback in `ofs/stdlib/xenolith_reserva/` (see `LANGUAGE_REFERENCE.md`), the stdlib compiles even with no header at all.

## `ofs translate`: C to OFS (X3)

`ofs translate file.c [-o out.ofs]` reads the C through the clang AST (`-Xclang -ast-dump=json`) and writes readable OFS: names are kept, the header says which `.c` it came from, every instruction ends with `;`, and the output is formatted (`ofs fmt`). Without `-o`, the output goes to the screen. The same translator serves `attach {xenolith:c:lib.c}` (with the X1 cache).

**Translated:** functions (parameters, return, locals); integers, `float`, `double`, `char`, `_Bool`; pointers and pointer arithmetic (the function becomes `fracture vein`); fixed-size local arrays (`calloc` memory, freed when the block ends); `struct` (`monolith layout(c)`, copied by value); `enum` and numeric `#define` (`const`); `if`/`else`, `while`, `do`-`while`, `for` (a `continue` repeats the step), `break`, `continue`, `return`; simple `switch` (an if chain; a final `break` in each group is dropped); operators, including compound ones, `++`/`--` and `?:` (becomes a temporary set before the statement); calls to functions of the same file and to libc (the `#include`s of the `.c` become `attach {xenolith:...}`); string literals and casts. `main` becomes `core main()`, and `return n` becomes `exit(n)`.

**Not translated:** what does not fit becomes `// xenolith: nao traduzido: <reason> (file.c:line)` and a warning on stderr. The rest carries on, and functions that call an untranslated one are left out too (with the reason). Examples: `goto`/labels, `union`, user-defined variadic functions, bitfields, VLAs, arrays with more than one dimension, pointers to `struct` (`->`, `&s`), function pointers, `static` locals, `switch` with fallthrough or a `break` in the middle of a `case`, `struct`s with an array field, global arrays.

**Reading limits:** the reading is done by clang (X4 replaces it with an own reader). Headers included with `#include "x.h"` become `attach` only if they declare functions that the `.c` does not define. For `ofs run`, a `printf` call with more than 4 extra arguments hits the variadic FFI limit of the interpreter.

Usage: `ofs translate lib.c -o lib.ofs`, then `ofs build lib.ofs`. Or, without a file: `attach {xenolith:c:lib.c}` in the program. Tests: `ofs/tests/translate/run.sh` (each `.c` runs as C, `ofs build` and `ofs run`, with the same output).
