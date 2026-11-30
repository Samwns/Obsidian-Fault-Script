# OFS Performance Analysis

OFS performance work is split between compiler throughput and generated-program runtime.

The main hotspots currently identified are:

1. substring allocation while materializing tokens;
2. repeated string concatenation in import expansion and escaping;
3. linear lookup tables for symbols, fields, variables, and interned strings;
4. length calls repeated inside loops whose collections do not change.

The public `ofs_str_char_at` function still validates bounds. The lexer now
uses an internal known-length byte read only after checking `_pos` against
`_len`. In seven-process measurements on June 14, 2026, median IR generation
for the small workload moved from 8.11 ms to 7.54 ms. Compiling `ofscc.ofs`
moved from 4,610.40 ms to 3,694.08 ms. Bootstrap stages two and three emitted
identical IR.

The planned order is:

1. repair and expand lexer self-host tests;
2. add detailed lexer, parser, type-checker, and LLVM IR timing;
3. benchmark 10 KB, 100 KB, and 1 MB sources;
4. introduce token slices or a compilation arena;
5. add a native string builder (`strbuf` already exists in the stdlib);
6. measure indexed symbol tables;
7. evaluate LTO and LLVM flags.

## Link and runtime optimization

The distributed runtime is built with `-ffunction-sections` and
`-fdata-sections`. The launcher enables `--gc-sections` on ELF, `dead_strip`
on Mach-O, and `OPT:REF` on PE/COFF so unused runtime functions do not remain
in every application.

On the workload published on June 14, 2026, this reduced the OFS executable
from 28,224 to 16,056 bytes without changing its checksum. The launcher caches
CRT paths and native toolchain binaries (llc and ld) instead of slow filesystem probing on
every compilation. Median build time for the same workload moved from
320.81 ms to 208.78 ms on the recorded machine.

These are distribution-pipeline improvements. They do not change syntax,
type checking, or program semantics.

## Goal

The goal is to reduce concrete compile-time and run-time costs of the compiler and runtime without changing language semantics, compromising memory integrity, or introducing silent regressions. Total build time should stay competitive with equivalent native toolchains by removing redundant work, not by removing language features.

## Compilation Flow

```text
OFS source
  -> module resolution and expansion (attach)
  -> lexer
  -> parser
  -> type checker
  -> LLVM IR generation (llvmgen.ofs)
  -> static LLVM compiler (llc -filetype=obj)
  -> native link with the native runtime (ld / ld.lld)
  -> native executable (ELF / Mach-O / PE)
```

Each stage is measured in isolation: optimizing the generated binary does not necessarily reduce lexer time, and lexer improvements do not change the CPU use of the resulting program.

## Hotspots and Optimization Opportunities

### 1. Character reads in the lexer

`ofs_str_char_at` checks bounds against the string length. The lexer already tracks `_pos` against `_len`, so the `ofs_str_char_at_known` variant avoids a redundant `strlen` per character and keeps processing of large sources linear, O(N).

### 2. Substring allocation

The lexer slices text for identifiers, numbers and literals. The optimized strategy is:
- keep `(start, length)` tuples that point into the original file buffer during parsing;
- materialize heap strings only when a syntax node or the symbol table needs them to persist;
- use a per-compilation-unit arena allocator, released in one step at the end.

### 3. String concatenation

Sequential concatenation in loops copies prefixes repeatedly. In the LLVM generator, `cg_emit` writes straight to the output file and avoids temporary buffers.

### 4. Symbol tables and scope lookup

Linear symbol lists have good cache locality for small and medium programs. For large code bases, hash tables or scope-indexed structures reduce the lookup cost for variables and types.

## Measurement Methodology

1. A controlled set of lexical and syntactic tests with sources from 10 KB to 1 MB.
2. Per-phase timing: front end (lexer, parser, types), LLVM IR emission, native link.
3. Real system metrics via `wait4`: user CPU time, system time and peak resident memory (RSS).
4. Strict output checksum verification so no optimization changes semantics.

## Measured run-time benchmarks

Equivalent programs in OFS, Rust and Python (plus a local C reference) live in [`bench/`](../../bench/). Reproduce with `bash bench/run.sh` (it measures the repository compiler, `ofs/dist`, and writes [`bench/RESULTADOS.md`](../../bench/RESULTADOS.md)). Measured on 2026-11-17 on an AMD Ryzen 5 5600GT, OFS 1.0.169, median of 3 runs (interpreted: 1 run, 60 s limit), 2,048 MB memory limit per process, wall time in ms. The "crystallized" column is `ofs run` with automatic crystallization on (the default); "interpreted" is `ofs run` with `OFS_CRYSTALLIZE=0`:

| Benchmark | Native OFS | Interpreted OFS | Crystallized OFS | C -O2 | Rust | Python |
|---|---|---|---|---|---|---|
| empty (startup) | 4 | 43 | 43 | 2 | 2 | 13 |
| fib (n=35) | 43 | 6,435 | 79 | 23 | 24 | 897 |
| loop (10^8) | 404 | 18,295 | 318 | 273 | 273 | 11,664 |
| strings (1 MB) | 16 | 601 | 299 | 196 | 197 | 279 |
| sort (100k) | 16 | 989 | 123 | 7 | 8 | 172 |
| alloc (1 million) | 18 | 838 | 70 | 7 | 9 | 152 |

Peak memory (RSS, MB) and empty binary:

| Language | Empty binary (bytes) | empty | fib | loop | strings | sort | alloc |
|---|---|---|---|---|---|---|---|
| OFS | 37,656 | 5.0 | 5.4 | 5.3 | 5.6 | 6.4 | 4.9 |
| C | 12,568 | 2.0 | 1.9 | 1.9 | 3.4 | 2.3 | 2.0 |
| Rust | 10,440,304 | 2.1 | 2.0 | 2.0 | 4.1 | 2.8 | 1.9 |
| Python | n/a (interpreter) | 9.5 | 9.5 | 9.5 | 11.7 | 13.3 | 9.5 |

All interpreted-mode outputs match the native ones. Crystallization helps where hot veins are called many times (`fib`: 6,435 to 79 ms; `sort`: 989 to 123 ms) and, with OSR (replacing a loop that is already running with native code, see [COMPILED_LANGUAGE.md](COMPILED_LANGUAGE.md)), also inside a single long loop: `loop` 18,295 to 318 ms (faster than native AOT, 404 ms), `alloc` 838 to 70 ms, `strings` 601 to 299 ms.

History: before the "A6" memory optimization, `strings` took 223 ms and 520 MB, `alloc` 116 ms and 97 MB, `sort` 86 ms, and `ofs run` hit the 2,048 MB limit on everything except the empty program. An even older run mistakenly measured an old installed compiler, which produced a 10,404 ms `strings` figure; it does not apply to the repository compiler.

Honest reading (machine: AMD Ryzen 5 5600GT, Linux, OFS 1.0.169, measured on 2026-11-17):

- Native OFS **still loses to C and Rust on compute and allocation tests**: about 1.5x in `loop`, 1.8x in `fib`, 2.3x in `sort` and 2.4x in `alloc`.
- **`strings` is a special case, not a comparison with an optimized C.** The C reference (`bench/c/strings.c`) does `malloc` + `memcpy` on every concatenation, copying everything (O(n^2)), and that is what OFS used to do (223 ms, 520 MB). Now OFS grows the string in place (`realloc`) when the compiler proves, by per-function escape analysis, that the old value is seen by nobody else; aliases such as `t = s` remain correct. That is why OFS (16 ms, 5.6 MB) beats C (200 ms, 3.4 MB) here, by about 12x. A C program with a growing buffer would do the same; the stdlib has `strbuf` for explicit control.
- `alloc` dropped from 116 ms / 97 MB to 17 ms / 4.9 MB (C: 7 ms): local arrays are freed at the end of their scope and allocation is inline. `sort` dropped from 86 to 16 ms (C: 7 ms): `a[i]` and `a[i] = v` are inlined in the generated code.
- It beats Python in `fib` (22x), `loop` (27x), `strings` (17x), `sort` (11x) and `alloc` (9x).
- Startup is 3 ms (Python: 13 ms) and the empty binary is 37,656 bytes (Rust: about 10 MB). Base memory is higher than C: 5.0 MB against 2.0 MB.
- Interpreted mode (`ofs run`) now runs every benchmark within the memory limit (the leak of about 3 KB per call was fixed; the interpreter was rewritten with registers and AST tables). It is still much slower than native and generally slower than Python: 7.2x slower in `fib`, 1.7x in `loop`, 2.2x in `strings`, 5.7x in `sort` and 5.3x in `alloc` (with crystallization on, `fib` is 12x faster than Python). Use `ofs run` for scripts and development; use `ofs build` for performance.
- Compiling the compiler itself (self-host) dropped from 197 MB to 45 MB of RAM.
- `ofs run` with crystallization and OSR (the default) reaches the same order as native after warm-up: `fib` 79 ms (native 43), `sort` 123 ms (16), `alloc` 70 ms (18), and `loop` is **faster than native AOT** (318 × 404 ms), because the hot loop is recompiled at `-O2` with the real state.

To reproduce: `bash bench/run.sh`. Full numbers are in [`bench/RESULTADOS.md`](../../bench/RESULTADOS.md).

### IR optimization (section 5 of the roadmap): OFS × C

Measured on 29/11/2026 with `taskset -c 2`, median of 5 runs, same round, with `ofs build` from the working-tree compiler (`OFS_OPT=2`, `magma` runtime at `-O2`). C is `clang -O2`. The "before" column is the baseline of the same round, before this step.

| Test | OFS before (ms) | OFS now (ms) | C -O2 (ms) | OFS / C |
|---|---|---|---|---|
| fib | 21.7 | 21.9 | 22.1 | 0.99 |
| loop | 272.0 | 272.2 | 272.3 | 1.00 |
| strings | 11.2 | 11.2 | 186.7 | 0.06 |
| sort | 10.4 | 9.0 | 7.1 | 1.27 |
| alloc | 11.2 | 8.1 | 7.4 | 1.09 |

Measured sequence (same machine, median of 5; each line builds on the previous one):

- `elem_size` invariant (`!invariant.load` on word 3 of the header, which only `ofs_array_new` writes): `sort` 10.4 → 9.1 ms;
- inline allocation of `[...]` with a direct `calloc`, skipping the `ofs_alloc` call (`bedrock` arenas still use `ofs_alloc`): `alloc` 11.2 → 10.4 ms;
- inline array free (direct `free` when the pointer is not the text cache and there is no arena): `alloc` 10.4 → 10.2 ms;
- `malloc` instead of `calloc`, writing only the header (elements past `len` are not read before being written; glibc `calloc` does not use `tcache`): `alloc` 10.2 → 7.7 ms;
- zeroing of the literal's data with a fixed-size `memset` (so `ofs_array_data` still reads zeros): 7.7 → 7.9 ms. Final run: 8.1 ms.

Rejected in this step: `malloc` + `memset` inside the runtime `ofs_alloc` (`alloc` 12.7 ms, worse than `calloc`); `xen_alloc`/`xen_free` in place of `malloc`/`free` (9.9 ms against 7.8 ms in the lab); loop unswitching with `-unswitch-threshold` (no gain on `sort`).

Reading: `fib`, `loop` and `strings` match or beat C. `alloc` is at 1.09x. `sort` is at 1.27x: the 1.1x target was **not** reached. What remained was LICM blocked by the slow-path calls (`ofs_array_get`/`ofs_array_set`, which may write memory), which reloaded `len` and `data` on every iteration. Loop unswitching with a higher threshold changed nothing. This was solved in the third step, below.

- **Compile time** (`ofs build` of `ofs/examples/vitrine/vitrine.ofs`, median of 5): `OFS_OPT=0` (`--debug`) 126 ms before and 129 ms now; `OFS_OPT=2` (default) 154 ms before and 154 ms now. The inline allocator grows the IR by about 3% (Moon goes from 240 thousand to 248 thousand lines).
- **`-O2` coverage in tests:** `tests/parity/run.sh` and `ofs/tests/regress/run.sh` compile the native binary with `OFS_TEST_OPT` (default `2`, same as `ofs build`; `OFS_TEST_OPT=0` restores `-O0`). With clang 15 or newer the IR is emitted with `OFSCC_LAA_GUARD=0`, as the launcher does. The test runtime is also built at `-O2`. At `-O2` parity is 0 differ, 0 native-only and 0 interpreter-only, and the regress passes at both `-O2` and `-O0`.
- **Flags:** `OFS_OPT=0|1|2|3|s` (default `2`); `ofs build --debug` is `OFS_OPT=0`. Details in [TOOLS.md](TOOLS.md). `OFS_TEST_OPT` applies only to the test scripts.
- **What the IR gained (cumulative):** array TBAA; array error paths (`ofs_array_nil`, `ofs_array_oob`) marked `noreturn`; division checks with `select` and shift masks only when the count is not constant; invariant `elem_size`; inline allocation and free of arrays on targets with libc (not `-none`); `OFSCC_LAA_GUARD=0` with `OFS_OPT>0` and clang 15 or newer; `--as-needed` linking; runtime at `-O2`.
- **Not done yet:** PGO (noted in [PENDENCIAS](../../plans/pendente/PENDENCIAS_ATUALIZACAO_2026-11-28.md)). `noalias` parameters were measured and gave no gain; `readonly` was applied later (see below). LTO was not adopted: the inline allocator gave the gain without it.

#### Third step: the `sort` loop (measured 2026-11-29)

Same machine and method (`taskset -c 2`, median of 5, same round; `ofs build` with `OFS_OPT=2` and the `magma` runtime at `-O2`; C is `clang -O2`). "Before" is the compiler of the previous step:

| Test | OFS before (ms) | OFS now (ms) | C -O2 (ms) | OFS / C |
|---|---|---|---|---|
| fib | 22.0 | 21.9 | 21.9 | 1.00 |
| loop | 272.5 | 272.0 | 272.3 | 1.00 |
| strings | 11.1 | 11.1 | 185.2 | 0.06 |
| sort | 9.1 | 7.5 | 7.0 | 1.08 |
| alloc | 7.9 | 7.9 | 7.2 | 1.09 |

The section 5 target (up to 1.1x of C) is reached in `sort` and `alloc`. Gain per change:

- **Slow path without a call.** For `a[i]` and `a[i] = v` with an `elem_size` other than 8, the address is `data + i * elem_size` inline, and the `set` store is an inline byte copy, instead of `ofs_array_get`/`ofs_array_set`. The calls, which may write memory, stopped LICM from hoisting `len` and `data`. Measured: `sort` 9.25 → 8.73 ms. At that point LLVM turned the byte copy into a `memcpy`, which also blocks LICM.
- **Volatile byte copy.** Stops LLVM from turning the byte loop into `memcpy` (a call with no TBAA inside the loop blocks LICM again). Measured in two rounds: `sort` 8.73 → 7.55 ms and 8.84-9.07 → 7.53-7.57 ms. It is a rare path (`elem_size` other than 8), with no observable effect.
- **`may_throw`:** already existed (per-vein fixpoint; runtime names excluded). It only adds checks in programs with `throw` or `plume`; the benchmarks have none, and their IR has no `__ofs_err_pending`. Gain on the benchmarks: 0.
- **`fastcc` and `internal` veins:** tried by hand on the IR of `fib` and `sort`: `fib` 21.7 → 21.7 ms and `sort` 7.7 → 7.6 ms (within noise). **Rejected**: it changes the calling convention of every vein, with risk for `refract`, `quartz` and `magma.cast`, for no gain that justifies it.
- **`noalias`/`readonly` on parameters: measured, no gain.** (On 11/30 `readonly` started being emitted; see the next section.) Micro-benchmark: a `vein` that only reads an `Array<stone>` of 1 million elements, 200 times (`soma`). With `noalias nocapture readonly` on the array header, the assembly of `soma` is **identical** to the one without the attributes (the loop reads the elements through the data pointer, the locals are already in registers, and the array memory is never written). Medians of 5 runs with `taskset -c 2`: 61 to 66 ms without the attributes, 60 to 61 ms with them, which is noise. So the compiler did not emit `noalias` (`readonly` came later): proving `noalias` needs alias analysis (a header can be reached through another name, such as a global), and the measured gain is zero.

Cost: the Moon IR (`app_oal.ofs`) went from 248k to 257k lines (+3.8%), from the inline slow path. `ofs build` of the vitrine: `OFS_OPT=0` 127 → 128 ms; `OFS_OPT=2` 156 → 154 ms. The Migmatite IR (`kernel/main.ofs`) is identical.

New tests (`ofs/tests/regress/`): `arr_esz_slow` (`elem_size` 1, in both modes and at `-O2`), `arr_oob_hot_loop` and `arr_oob_esz_hot_loop` (an index that goes out of bounds in the middle of a hot loop: message on stderr, rc 1, and only what came before the error on stdout, in both modes).

### X2 (native xenolith): what the runtime gained and what it did not: what the runtime gained and what it did not

Measured on 2026-11-28, on the same machine, with `taskset -c 2`, median of 5 runs, `ofs build` from the working tree compiler (on that date the Linux `magma` runtime was still at `-O0`; since section 5 it is built at `-O2`). `bench/RESULTADOS.md` was not changed.

| Test | OFS native before | OFS native after | C -O2 |
|---|---|---|---|
| fib | 42 | 40 | 22 |
| loop | 407 | 403 | 276 |
| sort | 16 | 15 | 7 |
| alloc | 16 | 16 | 7 |
| strings | 18 | 19 | 191 |

No runtime function was swapped: the OFS versions of the `xenolith` module were measured and lost, so the runtime stays on libc. The experiments (all with the same program output):

| Experiment | Result |
|---|---|
| `ofs_alloc`/`ofs_free`/`ofs_realloc` on the own allocator (`xen_alloc`) | alloc from 16 to 34 ms |
| only `ofs_free`/`ofs_realloc` going through `xen_free`/`xen_realloc` (with `ofs_alloc` on libc) | alloc from 16 to 21 ms |
| magma at `-O2` (diagnostic only): `calloc`/`free` against `xen_alloc` | alloc 14 against 16 ms |
| `ofs_str_len` through `xen_strlen` and the concat copy through `xen_memcpy` | strings from 18 to 106 ms |

Reading: with the Linux runtime at `-O0`, each step of the OFS code becomes several loads and stores on the stack, so the hand-written routines run 2 to 6 times slower than libc, which has vectorized `memcpy` and `strlen` and per-thread caches in `malloc`. The gap to C in `fib`, `loop`, `sort` and `alloc` lies in the generated code (cleaner IR, `fastcc`, `-O2` with the magma, items of section 5 of the roadmap), not in the runtime. `strings` already beats C because OFS grows the string in place (see above).

## Direct path of `xen_sys` (L1): syscall against libc

L1 measurement on Linux x86-64 (`taskset -c 2`, median of 5 runs). The section 6 goal is for the OFS path to tie or win.

| Function | libc | direct (syscall) | Result |
|---|---|---|---|
| `getpid`, 1 million calls | 262.5 ms (262 ns/call) | 257.2 ms (257 ns/call) | ties (−2 %) |
| reading 50 MB in 64 KB blocks | 4.64 ms | 4.34 ms | ties (file in the page cache) |
| `clock_gettime` (`xen_now_ns`), 1 million | 24.9 ms (25 ns/call, vDSO) | 336.3 ms (336 ns/call) | loses (about 13 times) |

The clock stays on libc: the syscall without the vDSO loses to libc's function, which reads the time from the kernel's shared page. The Metamorphosis only swaps a function when the direct path ties or wins, so the clock is not swapped. To swap it without loss, the vDSO is used (next section).

## vDSO path (L1b): clock without libc

The direct path's `clock_gettime` reads the Linux vDSO: the address comes from `AT_SYSINFO_EHDR` in the auxv (read from `/proc/self/auxv`), the image's ELF is read in OFS by `xen_vdso.ofs` (program headers, `DT_HASH`/`DT_GNU_HASH`, `DT_SYMTAB`, `DT_STRTAB`, `DT_VERSYM`), and the function is called through a pointer (`fault_call`). The symbol is `__vdso_clock_gettime` on x86-64 and `__kernel_clock_gettime` on aarch64 (and Android). Without a vDSO, the syscall takes its place. Measurement (median of 5, 1 million `_sd_clock_ns` calls, ns per call):

| Machine | libc | direct (vDSO) | Result |
|---|---|---|---|
| Linux x86-64 (`taskset -c 2`) | 22.7 ms (23 ns/call) | 20.7 ms (21 ns/call) | wins (−9 %) |
| Android aarch64, moto g(8) (no `taskset`, indicative) | 535.9 ms (536 ns/call) | 515.4 ms (515 ns/call) | wins (−4 %) |
| direct without vDSO (syscall, measured in L1) | 24.9 ms | 336 ms | loses (about 13 times) |

The fallback works: with `OFS_VDSO=off` the clock goes back to the syscall and the output is the same. The shadow mode compares the vDSO with libc (32 comparisons, no divergence, on x86-64, on qemu aarch64 and on the moto g(8)). Test: `ofs/tests/vdso`. `_sd_clock_ns` is the same in both measurements (it allocates 16 bytes and frees them on each call), so the difference is only the clock path.

## Unrolled recursion (29/11)

Small functions (up to 200 IR lines) with direct recursion get 2 chained internal copies (`name.ur1`, `name.ur2`); LLVM does not inline recursion, but it inlines the chain. fib: 19.6 → ~4 ms (g++ 13.6, C 22.9 in the same session). `OFSCC_UNROLL=0` turns it off; 3 copies was worse; with a 1000-line cap sort got slower (8.4 → 9.0 ms). No measured gain: `internal`/`dso_local`/`nounwind`/`memory(none)` on fib. Still missing for the goal: loop (signed `%` costs ~50 ms against g++; `urem` ties), sort (push and partition) and alloc (optional LTO gives ~4 ms).

## Non-negative range and `Array<stone>` access (29/11)

Same session, `taskset -c 2`, median of 5 (ms). "Before" is the compiler without these two changes (`rb_base`); "now" is the repository compiler with them. Every language is built with `-O2`, as in `bench/run.sh`:

| Test | OFS before | OFS now | C -O2 | g++ -O2 | clang++ -O2 | Rust | Zig | Go |
|---|---|---|---|---|---|---|---|---|
| fib | 4.18 | 4.12 | 23.06 | 13.89 | 23.84 | 22.91 | 19.50 | 38.79 |
| loop | 275.79 | 220.90 | 275.21 | 221.83 | 275.85 | 275.01 | 268.66 | 265.73 |
| strings | 12.34 | 12.29 | 192.37 | 191.22 | 190.49 | 188.33 | 188.91 | 30.37 |
| sort | 8.33 | 8.11 | 7.63 | 7.97 | 8.11 | 7.71 | 7.79 | 8.76 |
| alloc | 8.53 | 8.60 | 7.91 | 8.59 | 8.64 | 9.22 | 7.52 | 15.34 |

- **Non-negative range (`loop`).** Signed `%` (`srem`) cost about 50 ms more than `urem` in `s = (s + i*i) % 1000000007`. The llvmgen now proves, per function, an invariant in `[0, B]` for local `stone` variables: every write (and the initializer) falls in `[0, B]`, with `+`, `*`, `%` and `/` counted without overflow (cap 2^62). The bound sources are: literals, `const` with a literal, `x % D` (B = D-1), and the counter `while (x < K)` (or `cycle (...; x < K; x++)`) whose only increment sits at the top of the body (B = K). With a dividend provably >= 0 and a literal (or `const`) divisor >= 1, `%` and `/` become `urem` and `udiv`, without the zero guard and without the -1 case. A variable divisor keeps the old path. Any computation that may overflow is unknown and the `%` stays `srem`. Functions with `match`, `lambda` or `quartz` are left out; `refract` and `magma.cast` disable the analysis, and `OFSCC_RANGE=0` disables it in any case. Semantics do not change: overflow wraps, `INT_MIN / -1` and `% -1` are the same, and division by zero still errors. Test: `ofs/tests/regress/range_urem.ofs` (counter starting negative, decrement, overflowing product, accumulator with a negative value, counter changed in the body, shadowed name, parameter, `%=`, `cycle`), compared with the interpreter.
- **`Array<stone>` access without the `elem_size` branch (`sort`).** An `Array<stone>` always has `elem_size` 8: only `ofs_array_new(cap, 8)` creates these arrays in generated code, and `matrix.create` returns a raw pointer, not an `Array`. With the exact static type `Array<stone>`, the llvmgen no longer tests `elem_size` nor emits the slow path (a byte loop) in `a[i]` and `a[i] = v`. With the slow path inside the loop, LLVM did not hoist `len` and `data` out of it. The slow paths remaining in `sort` dropped from 48 to 3. Measured interleaved (9 runs): 8.47 → 7.82 ms, and C in the same interval was 7.33 ms.
- **Not reached yet:** `sort` (8.11 against 7.63 for C) and `alloc` (8.60 against 7.52 for Zig). In `sort`, what remains is the bounds check of `a[i]` and the header reload in the partition loop. An experiment that removed the `elem_size` check from `push` gained nothing, and removing the error calls (`ofs_array_oob`, `ofs_array_nil`) from the loop also gained nothing (within noise). In `alloc`, the free path does three TLS tests (text cache, arena), and the 64-byte `malloc` of the header is a bit above C's 16-byte one. `OFS_LTO=1` is still faster in `alloc` (~4 ms), but it is optional.
- **Compile time:** not measured again in this step; the analysis is linear per function over the AST.

## Heap pool and inline allocation (perf3)

Same session, `taskset -c 2`, median of 5 (ms). "Before" is the compiler and runtime without this step; "now" is the repository. Every language is built with `-O2`, as in `bench/run.sh`:

| Teste | OFS antes | OFS agora | C -O2 | g++ -O2 | Rust | Zig | Go |
|---|---|---|---|---|---|---|---|
| fib | 4,13 | 3,83 | 23,11 | 13,28 | 23,23 | 19,64 | 39,69 |
| loop | 230,48 | 227,35 | 284,34 | 227,36 | 282,30 | 276,23 | 276,60 |
| strings | 11,87 | 11,55 | 190,20 | 192,22 | 190,22 | 190,29 | 28,68 |
| sort | 7,84 | 7,75 | 7,16 | 7,78 | 7,64 | 7,35 | 8,48 |
| alloc | 8,31 | 6,09 | 7,63 | 8,48 | 9,28 | 7,05 | 15,31 |

With this, `alloc` becomes the fastest of the group (6.09 against 7.05 for Zig) and `loop` ties with g++ (227 ms). `sort` still trails: 7.75 against 7.16 for C, about 8 %, in this session and in earlier measurements (between 6 and 8 %).

- **Cause of `alloc`.** Each `forge a: Array<stone> = []` in the loop did an inline `malloc` and a direct libc `free` (or a `calloc` in `ofs_array_new`). A `malloc`/`free` pair of 64 bytes costs ~5.5 ns in glibc; a free list per size class costs ~1.4 ns on the same test.
- **Heap pool (`reservoir.ofs`).** Every block outside an arena has a 16-byte header right before the pointer: the size class (1 to 16, in 16-byte steps up to 256; 0 for a large block) and a mark. Small blocks go back to a per-class free list that is `thread_local` (the same idea as `xen_alloc`, without contention between threads). The list is capped at 4096 blocks per thread; above that the block goes back to libc. Each block is its own `malloc`, so `free(ptr - 16)` is always valid. Handed-out blocks are zeroed, as the `calloc` they replace. A pointer without the mark (made by libc) still goes to `free`/`realloc` as before.
- **Inline path.** When the size is constant and at most 256 bytes, the llvmgen emits the list pop/push in the generated code itself (`emit_alloc_inline`, `emit_free_inline`). Each module has its own internal list (`__ofs_plm_heads`), so the generated code needs no new runtime symbol: `--nolibc` still links with `magma_nolibc.o` unchanged. The inline path only applies without a `bedrock` arena, without threads (`__ofs_gen_cell` null) and outside the text cache; any other case calls `ofs_alloc`/`ofs_free`. The `-none` targets (no libc) are unchanged.
- **Bootstrap.** Code generated by the old compiler calls `free` directly on pool blocks, which libc does not accept. The transition build links stage 1 with the dist runtime and generates the new runtime with stage 1; the later stages use that runtime. The fixpoint (s2 = s3 and magma) still holds.
- **`sort`.** What remains in the partition loop are the bounds checks of `a[i]` and `a[s]` and the header reload, which LLVM already hoists out of the loop. Measured with the IR of `bench/ofs/sort.ofs` as built and with those checks removed (measurement only): ~1.5 %, within noise. There is no range proof for the `while (i < hi)` in this test, because `hi` is not the array's `len`; a proof would need loop versioning, and the measured gain does not justify it. The alias barrier (`OFSCC_LAA_GUARD`) is already off with clang >= 15 through the launcher. No change to `sort` was kept.
- **Tests.** `ofs/tests/regress/pool_alloc.ofs` (sizes at the class edges, a reused block that must come back zeroed, growth from 4 to 4096 elements across 256 bytes, aliasing, strings born and dying in the loop, an array of strings) and `ofs/tests/regress/pool_threads.ofs` (four plumes churning arrays and strings; the sum does not depend on scheduling). Both are compared with the interpreter.

## Sort: growing the array with realloc (30/11)

The OFS partition loop is almost identical to C's in assembly (data and length in registers; without the bounds check: 7.50 × 7.47 ms; `OFS_ALIGN` 0/4/6 makes no difference). The gap was in the `push` of 100 thousand elements (OFS 2.85 × C 2.27 ms): growing by allocate + copy + free costs ~0.5 ms; with `realloc`, ~0.15. `ofs_array_push` now uses `ofs_realloc` on the heap block: sort 8.0 → 7.7 ms (C 7.2 in the same session).

## Without libc (L2/L4): `ofs build --nolibc`

Median of 5, `taskset -c 2`, same session (ms):

| Test | default (libc) | `--nolibc` |
|---|---|---|
| empty | 2.32 | 2.08 |
| fib | 19.80 | 19.40 |
| loop | 279.85 | 280.35 |
| strings | 12.34 | 13.16 |
| sort | 8.43 | 8.41 |
| alloc | 8.73 | 8.28 |

Lote 4 (29/11), median of 5, `taskset -c 2`, same session (ms, mean of two rounds):

| Test | default (libc) | `--nolibc` |
|---|---|---|
| empty | 2.3 | 2.0 |
| fib | 3.95 | 3.75 |
| loop | 272.9 | 272.4 |
| strings | 11.9 | 12.1 |
| sort | 8.1 | 7.9 |
| alloc | 8.4 | 6.7 |

Hello world: 87,232 bytes (default, dynamic) × 20,048 bytes (`--nolibc`, static, `--gc-sections`). The alloc goal (≤ 7.2 ms) was met back then (measured before perf3's inline path; today the no-libc `alloc` is 10.2 ms against 4.9 for libc, see the next section): the `--nolibc` runtime keeps per-class free lists on the single-thread path (no extra calls), `memcpy` copies 1 to 32 bytes with overlapping moves, and `free` is inlined into `ofs_free`. It is ~1.5% behind on `strings` (12.1 × 11.9). With `OFS_LTO=1` (program + runtime in one module) alloc drops from ~8 to ~4 ms.

## Choosing the libc-free path (L7): `OFS_LIBC=auto` (opt-in)

Median of 5 runs (ms, `taskset -c 2`), output checked against `bench/expected`; each column is an `ofs build`: `OFS_LIBC=auto` (no libc) and the default path, with libc:

| Test | `OFS_LIBC=auto` (no libc) | default (libc) |
|---|---|---|
| fib | 3,32 | 3,72 |
| loop | 223,7 | 225,5 |
| strings | 11,2 | 11,7 |
| sort | 7,79 | 7,58 |
| alloc | 4,61 | 5,07 |

With 41 interleaved runs and quartiles: loop ties (−0.2%); fib, strings and alloc are ahead (fib −11%, alloc −8%, strings −3%). **sort stays 1 to 3% behind** (+1.0% by quartiles; +2.8% in the median-of-5 table above; +1 to +1.5% in earlier rounds), which is not a tie; so the default stays libc and `OFS_LIBC=auto` is opt-in. The `alloc` cause was the header: the llvmgen inline path only recognizes the libc pool header (class at −16, mark `5712344846200426316` at −8), and the libc-free runtime wrote `[capacity, mark]`. It now uses the same format (large blocks stay `[size, NL_BIG]`). In `strings` the cost was the `strlen` in `ofs_str_concat`, which scans the whole string on every concatenation: the libc-free `strlen` gained an AVX2 path (32-byte-aligned blocks, 128 per step, aligned to 128 before the loop), chosen once at startup by `cpuid`/`xgetbv`, with SSE2 as fallback. `memcpy` between 33 bytes and 4 MiB went from `rep movsb` to an SSE2 loop of 64 bytes per step (faster on this CPU). `calloc` of reused large blocks zeroes only the requested bytes.

**11/30, default:** with `push` growing through `realloc` in the libc-free runtime too (`nolibc/matrix.ofs`), the libc-free path now wins all 5 (3 rounds, median of 5; last round):

| Test | libc-free (default) | `OFS_LIBC=on` |
|---|---|---|
| fib | 3.49 | 3.76 |
| loop | 218.8 | 219.8 |
| strings | 10.99 | 11.43 |
| sort | 6.99 | 7.35 |
| alloc | 4.56 | 4.98 |

So `OFS_LIBC=auto` became the default on Linux x86-64/aarch64 (outside Termux).

## Consistency between `ofs run` and `ofs build`

The interpreter and the LLVM generator share the lexer, parser and type checker, and `ofs run` accepts `extern`/`rift vein` (through the Rift) and real pointers. The rule is the same in both modes: an output difference is a bug or a documented limitation. Check with `ofs twin` and `bash tests/parity/run.sh` (see the [parity matrix](COMPILED_LANGUAGE.md)); when in doubt, `ofs build` is the reference.

## IR: `nocapture` on parameters and partial F3 (11/30)

- **`nocapture`.** llvmgen marks `nocapture` on every pointer parameter (`obsidian`, `Array`, monolith and `*T`) that the escape analysis proves does not escape: not stored, not returned, not passed to an unknown call. For functions of the same module the proof uses an optimistic fixed point (starts with "no parameter escapes", removes facts until stable; if it does not converge in 64 passes it falls back to the pessimistic analysis). So recursion that only passes the pointer along (`soma`, `zera`, the `quick` of `sort`) is also proven. The masks that decide stack allocation do not change. Turn off with `OFSCC_NOALIAS=0`.
- **`noalias` was not applied.** In OFS, `f(a, a)` with two `Array` arguments is valid and there is no alias analysis to prove otherwise; `noalias` there would be a miscompilation.
- **`readonly` was applied on 11/30** (with a write-effect analysis; see the next section).
- **`nounwind` was not applied.** OFS emits no `invoke`, `landingpad` or `personality`, and `tremor`/`catch` is a jump, not an unwind. LLVM 22 already infers `nounwind` where it is provable (5 occurrences in the `-O2` output of the benchmarks); adding it to every `define` would change nothing measured.
- **Why `nocapture` and not `captures(none)`.** clang 22 accepts both and turns `nocapture` into `captures(none)` when it reads the IR (`llvm-as | llvm-dis`). `nocapture` is also the form that older LLVM (and the NDK) read.
- **Measurement** (`bench/ofs`, `bench_ofs.sh`, median of 5 runs per round, wall-clock µs with `taskset`, two interleaved rounds, `OFS_LIBC=on`, ms):

| bench | base (round 1 / 2) | nocapture (round 1 / 2) |
|---|---|---|
| fib | 4.18 / 4.59 | 4.42 / 4.45 |
| loop | 224.9 / 227.5 | 228.0 / 222.0 |
| sort | 8.42 / 8.31 | 8.74 / 8.15 |
| alloc | 7.72 / 5.89 | 6.11 / 5.41 |
| strings | 15.05 / 12.70 | 12.79 / 12.02 |

  No measurable gain, and no slowdown beyond the noise (the variation between rounds is up to 3 ms in `loop` and `strings`). The IR confirms the attribute reaches `sort` (`quick`); fib and loop have no pointer parameter, so they could not change. Kept because it does not make anything slower and as a base for later analysis; it is not a measured performance improvement.
- **Tests.** `ofs/tests/regress/nocapture_params.ofs`: parameters that do not escape (reading, index writes, recursion, a monolith read by field) mixed with ones that do (stored in a global `Array`, returned). `regress/run.sh` checks the IR: attribute where it does not escape (`soma`, `zera`, `nome_de`, `dobra`), absent where it does (`guarda`, `primeiro`), and none with `OFSCC_NOALIAS=0`.

### Partial F3: llvmgen reads the typeck type

The typeck annotates almost every expression with `node_set_type`. llvmgen already read that annotation for literals, identifiers (`IDENT`) and element access (`INDEX`). This step also makes field access (`FIELD`) use the annotation, falling back to the derived type when the annotation is missing or `unknown` (helper `ann_type_or`). `bool1` (the i1 of comparisons) stays an llvmgen type.

- **Verification.** IR of every program in `ofs/tests/regress`, `ofs/tests/*`, `ofs/examples` and `bench/ofs` that produces IR in `ir` mode (312 of 600 entries; the rest are `check` or `run` only): identical to the previous compiler, with the `nocapture` attribute stripped to isolate the F3 change.
- **Diagnostic.** `OFSCC_TDIFF=1` compares, in every `emit_expr`, the derived type with the annotation and prints `TDIFF`.
- **What the census shows.** `ofscc.ofs` (the compiler itself): 10,535 mismatches, almost all `BIN_OP` and `UNARY_OP` with `bool1` against `bool` (the i1 representation, not another type). Across the whole corpus (35,859 lines) the real mismatches are few: `BIN_OP` with `u64` against `stone` (135), `CALL` with `void` against `unknown` (133, the annotation does not know the type), `BIN_OP` with `Item` (6), `CALL` with `*stone` against `ptr` (8), and a few `BIN_OP`/`FIELD` with `unknown`.
- **What remains.** `CALL` (a table of return types keyed by builtin name, over dozens of branches), `BIN_OP` (switching to the annotation would change the IR of `u64` operations, unsigned division and comparison, so it needs its own step with the IR compared), `coerce_for_store`, and about 200 uses of `_expr_type`. `UNARY_OP` was evaluated and not changed: the census shows it diverging only in `bool1`/`bool`, which the helper already preserves, so the switch would change nothing.

## IR: `readonly` on parameters and F3 residues (11/30)

- **`readonly`.** llvmgen marks `readonly` on a pointer parameter when the `vein`, and everything it calls, does not write memory other than local variables (`wr_compute`). It is a monotone fixed point over the call graph: it starts with "no vein writes" and marks as writer any vein with a direct write or that calls a writer, until stable. These count as writes: `=`, `op=`, `++`/`--` whose target is not a local variable (index, field, `*p`, global); `ofs_array_push`/`set`/`pop`; indirect calls (a vein held in a variable); calls to externs and to builtins outside the pure list; asm (`quartz`) and lambdas. Allocation (`ofs_alloc`, `ofs_array_new`, variants, monoliths) and the pure builtins (`echo`, `ofs_str_*`, `ofs_array_len`/`get`, `strlen`...) do not count.
- **Why it is sound.** A parameter is `readonly` only if no path of the call writes its memory, including through a global or another name. Assigning to the parameter itself (`p = q`) also counts, because a monolith passed by reference is written in the caller's object (no local copy; `copia` in the test). A vein that writes a global does not get `readonly` even without touching the parameter, because the global may be the same object (`readonly_params` covers it with `le_global`). Indirect calls, externs and mutual recursion are conservative.
- **Turning it off.** `OFSCC_READONLY=0` removes only `readonly`; `OFSCC_NOALIAS=0` removes `readonly` and `nocapture` together.
- **Verification.** IR of 366 corpus programs: 171 gain the attribute. Against the installed compiler, nothing else changes except 5 programs with `call void` (4 procedure calls and `ofs_free`; F3 item below). `regress/run.sh` checks positives and negatives (`readonly_params`) and both switches. The parameter form with both attributes: `ptr nocapture readonly %a`.
- **Measurement** (`bench/ofs`, `bench_ofs.sh`, median of 5 runs per round, `taskset -c 2`, two interleaved rounds, ms; base = `ofs/dist` before this step, both with the libc-free runtime):

| bench | base (round 1 / 2) | readonly (round 1 / 2) |
|---|---|---|
| empty | 2.00 / 1.93 | 2.16 / 2.06 |
| fib | 3.70 / 3.87 | 3.82 / 3.85 |
| loop | 220.18 / 219.71 | 221.81 / 219.96 |
| sort | 7.87 / 7.69 | 7.65 / 7.47 |
| alloc | 6.08 / 5.27 | 4.94 / 4.91 |
| strings | 11.42 / 11.06 | 11.53 / 11.17 |

  No measurable gain. The six benchmark binaries are identical (same md5) in the base and with `readonly`: the attribute changes no measured program, so the spread between rounds is only environment noise (up to 2 ms in `empty` and `alloc`). It is not a measured improvement, and the measurement shows no regression. `-O2` already handled the internal functions, and the benchmarks that use pointers the most (`sort`, `alloc`) write into the arrays, so they do not change. Kept because it is the correct effect and does not regress; it is not a measured improvement.
- **Not done.** `noalias` (still out: `f(a, a)` shows there is no proof without alias analysis). `writeonly` (would need a read analysis, no gain expected).

### F3: typeck annotation on the residues

- **Array literal `T`.** The `NK_ARRAY_LIT` node now has a type (`Array<T>`, or `Array` when the elements are not the same basic type). There was no representation divergence: the annotation was missing.
- **`ofs_array_pop`.** The runtime returns the address of the element. The value type comes from the receiver's `Array<T>`, whatever the expression; without it, `*stone`. **Bug fixed:** `pop` of a field (`forge top = ofs_array_pop(p.items)`) returned the address and printed `1041429440`; it now prints the value.
- **Monolith fields in the program pre-pass.** Fields are registered before any body is checked. Before, a `vein` checked before its `monolith` (another file of the `attach`) saw `p.field` as `unknown`; in Migmatite this left 159 assignments `unknown`.
- **Procedure** (`vein` without `->`) has type `void`: the call is emitted as `call void`. It used to be `call ptr` against `define void`, ill-typed IR that clang accepted.
- **Builtins.** `ofs_array_new` has type `Array` and `ofs_free` has type `void`. `ofs_alloc` stays `unknown` on purpose: it is a generic pointer, like `void*` in C.
- **Strict diagnostic `OFSCC_TDIFF=2`.** Prints only `sem_anotacao` (typeck without a concrete type), `guarda` (annotation rejected by the representation guard) and `diff` (different type with the same representation). Final census over the corpus (490 entries): `guarda` 0; `sem_anotacao` 9, of which 8 are `th.accent_primary` in `oll_x11.ofs` and `oll_macos.ofs` (a field that does not exist in any stdlib monolith; a stdlib error) and 1 is `ofs_alloc`. Migmatite: 0. The remaining `diff` entries have the same representation (`ptr`/`*stone`, `stone`/`u64`, `stone`/`Item`) and the IR does not change.
- **Residue.** `_expr_type` is still computed in every llvmgen branch (223 uses) and `coerce_for_store` exists. The derived type only decides where there is no annotation, but F3 final only closes when that reading leaves the code. `bool1` (the i1 of comparisons) is the documented exception: it is llvmgen's representation, not a typeck type.
- **IR.** Against the installed compiler (366 programs): `readonly` in 171 programs and, besides that, `call void` in 5 (4 procedures and `ofs_free`); no other difference.
- **Tests.** `readonly_params` (native, interpreter and IR), `f3_residuos` (nested Array, pop of a field, monolith used before its declaration, allocators, procedure).

## ELF loader in the libc-free runtime (dlopen with `--nolibc`)

The libc-free runtime's `dlopen` is its own ELF loader (`ofs/stdlib/runtime/nolibc/dl_elf.ofs`). It enters the link only of programs that use `dlopen` (`--gc-sections` drops the rest), so hello does not change: **28,584 bytes**, with and without the loader. A program with `process` went from 47,344 to 47,384 bytes (40 bytes more, from the `dlsym` hook). Bench (`bench/ofs`, median of 5, `taskset -c 2`), `--nolibc` with the installed dist (before) and with the new runtime (after):

| Test | before (ms) | after (ms) |
|---|---|---|
| empty | 2.05 | 2.17 |
| fib | 4.02 | 3.96 |
| loop | 224.62 | 224.73 |
| strings | 11.68 | 11.44 |
| sort | 8.96 | 7.86 |
| alloc | 6.10 | 5.54 |

One run, within noise: no measured regression. The functional test is `ofs/tests/nolibc/dl/run.sh` (x86-64 and aarch64 under qemu).
