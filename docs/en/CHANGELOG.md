# Changelog

All notable changes to this project are recorded here.

> **Versioning scheme.** The official versions are the GitHub tags `vMAJOR.MINOR.PATCH` (`v1.0.0` ... `v1.0.191`, then `v2.0.0`). The base comes from the `VERSION` file at the repository root: if the latest tag has a lower `MAJOR.MINOR` than the file, the `release.yml` workflow creates exactly the file's tag (`v2.0.0`); otherwise it adds 1 to the patch, as before. This is the number `ofs version` shows in an installed package. The `OFS_VERSION="2.0.0"` in the `src/packaging/linux/ofs` wrapper is only the local checkout value (the release replaces `__OFS_VERSION__`). The labels `1.1.0`, `1.1.1` and `1.2.0` below are historical milestones from April 2026 that **were never tags**; their entries were kept by subject, not by version. The `[2.0.0]` section covers everything that came after `v1.0.151`.

## [Unreleased]
- **EN** — stdlib `fs`: directory and path operations on POSIX and Windows (`list`/`walk`, recursive create/remove, rename and binary copy, temporary directories, PATH lookup and executable permissions). In the libc-free runtime, `chmod` uses `fchmodat`.
- **EN** — Windows without a C runtime: the `KERNEL32` API list now includes `GetTempPathW` and `SetFileAttributesW`, which `fs` and `zip` need; the full Wine no-CRT suite passes.
- **EN** — Arch package (`.pkg.tar.zst`): `pacman -U` refused it with "missing package metadata" because the tar members started with `./` (`./.PKGINFO`). The package is now built like `makepkg` does: names without `./`, `.MTREE` (gzip, md5 and sha256) and `.PKGINFO` first, files owned by `root`. Checked with Arch pacman: `-Qip`, `-U` and `-Qk`.
- **EN** — OAL, desktop (AnyVisual, controls): `input` (single-line editable field in place: cursor, selection, Ctrl+A/C/X/V, undo, Enter runs the action; `password`; `hint=` as placeholder; on Android it opens the system keyboard); `select value=expr from source -> action(item)` (dropdown with `source_count()`/`source_name(i)`, scrollable popup with keyboard support; bottom sheet on Android); `row wrap` and natural widths for buttons and fields inside `row` (only in apps with a `desktop` block; `width=` still applies); `enabled=expr` (faded, unresponsive) and `hint="text"` (tip after ~600 ms with the mouse still; desktop only); `icon="file.svg"` (SVG icon embedded at compile time, on button, tab, item, card and bar logo); `oal.open_url(url)`. Expressions with spaces in attributes (`selected=app.tab == 1`) and calls with commas in labels (`button app.L("k", "v")`) now work. New `svg.ofs` module (icon SVG rasterization with `raster.ofs`, tinted, cached).
- **EN** — Windows: `ofs` no longer breaks without clang (even `ofs run` and `ofs update` stopped with "clang is not recognized"); the installer brings LLVM through `winget` when it is missing, as the Linux package pulls in `clang`, and the first `ofs build` tries to install it if it is still missing. Guides: every example with `;` (the 3.0 default) and with the thematic names (`fog`, `ingot`, `rune`, `molten`, `dull`, `glyph`, `flux`, `bast`, `shatter`, `erode`, `quake`, `assay`; the old ones still work and appear in parentheses in the text), and the Windows section updated.
- **EN** — OAL and windows, limits removed: the editor wraps by word; the Android ⋮ menu shows separators (`popup_sep`) and a line between menus; on macOS `ofswin.scale()` reads the `backingScaleFactor` (Retina at full resolution, not blurry) and `set_min_size` uses `setContentMinSize:`; on Windows the `desktop.pick_file` filter becomes the dialog type list (`OFS code | *.ofs *.oal` + "All files"). Checked: separators on the phone, filter under wine; macOS only through CI (`INFO scale=` in the smoke test).
- **EN** — OAL: the notice (`oal.toast`) uses the real clock (on Android it could be born expired and not show); the desktop loops (X11/Wayland, Windows, macOS and the `desktop` block one) now call `oal.frame()` every turn, so the notice goes away on the PC and long press counts time. On Android the `menubar` ⋮ moves to the bottom corner and opens as a sheet (at the top it covered the header). Checked on a moto g(8) power.
- **EN** — macOS: a file dropped on the window becomes `ofswin.EV_DROP` (an `OFSDropView` subclass of the content view, created at run time, with `draggingEntered:` and `performDragOperation:`; if any step fails, the window keeps working without drop). The Cocoa CI smoke test warns if the subclass did not take (`cocoa_macos.drop_ready()`).
- **EN** — OAL, editor and table: the editor gets undo and redo (Ctrl+Z, Ctrl+Y, Ctrl+Shift+Z; consecutive typing or deleting is one step) and is fast with large text (line cache keyed by text version and an ASCII width table: 40 keys on a 570 KB wrapped text in ~240 ms, it used to take over 2 min); the table draws rows cut at the top and bottom, clipped to the body.
- **EN** — `desktop` dialogs and clipboard: `save_file(title, name)` with a suggested name (zenity `--filename`, kdialog, Windows); on Windows the dialogs and the clipboard move to the Unicode API (`GetOpenFileNameW`/`GetSaveFileNameW`, `CF_UNICODETEXT`: accented paths and text), `pick_dir` now exists (`SHBrowseForFolderW`) and the `OPENFILENAMEW` layout was fixed (title, buffer and flags were at wrong offsets). Checked under wine with the real dialogs.
- **EN** — Fix: an integer literal in a fixed parameter of a variadic C function (`open(path, 1)`) is converted to the declared type (i32); it used to go as i64 and clang rejected the IR.
- **EN** — OAL, desktop mode (stages 4 and 5 of OAL AnyVisual): `key "Ctrl+S" -> action` (shortcuts, top level or screen); `menubar`/`menu`/`item`/`separator` (menu bar on the desktop, ⋮ button on Android); `table from source` + `col` (table with selection by click, Shift, Ctrl and arrows, scrolling, only visible rows read, double click and `select=`); `editor value=expr -> action(item)` (multi-line editor with caret, selection, clipboard, `wrap` and `mono`); `on drop`, `oal.open_file`/`save_file`/`pick_folder`, `oal.key_event`, `oal.drop_file`; `compact`/`medium`/`expanded` width blocks. Without the declarations, drawing and behavior are the same as before (Moon with the same 21 screens).
- **EN** — Drag and drop and clipboard in windows (11/30): a file dropped on the window becomes `ofswin.EV_DROP` (path in `ev_text`, position in `ev_x`/`ev_y`, one event per file) on X11 (XDND v5 protocol), Wayland (`wl_data_device`) and Windows (`WM_DROPFILES`). `ofswin.clipboard()` reads and `ofswin.set_clipboard(text)` writes the clipboard through the window itself (Wayland `wl_data_device`/`wl_data_source`, X11 `CLIPBOARD`/`UTF8_STRING`, Windows `CF_UNICODETEXT`, macOS `NSPasteboard`).
- **EN** — Windows and OAL on the desktop (11/30): `ofswin.dpi()` (X11 reads `Xft.dpi`, Windows `GetDpiForWindow`; Wayland and macOS 96, with the scale in `scale()`; `OFS_DPI` forces it) and `ofswin.set_min_size(w, h)` (X11 `XSetWMNormalHints`, Wayland `xdg_toplevel.set_min_size`/libdecor, Windows `WM_GETMINMAXINFO`; no effect on macOS yet). OAL on the PC draws at the screen density (window at the right physical size, Wayland scale on the canvas and mouse, reacting if the scale changes) and uses a better font: Inter, Noto Sans, DejaVu and Droid on Linux; Segoe UI, Arial and Tahoma on Windows; Inter or Arial on macOS (`OAL_FONT`/`OAL_FONT_BOLD` override). With `OAL_FONT` set to Droid Sans and `OFS_DPI=96`, the drawing is byte-identical to before. The `min` of the `desktop` block becomes the minimum window size.
- **EN** — OAL (stage 3, coordinator decisions): (1) on an OLL-block screen, `-> f` without a function `f` in the app's logic no longer breaks the build: oalc warns `ação f não definida (tela vinda da OLL); o botão não faz nada` (build, run and ui). (2) The `.oll` -> `.oal` migration renames only on `build`/`run`, and only when no `.ofs`/`.oal`/`.sh` in the folder or its parent mentions the file (the installers use `oll.load`); otherwise it converts in memory and warns `app.oll é usado por X; não renomeado`; `ofs ui` never renames. (3) The desktop window (`oal_desk_run`) applies DPI (`OFS_DPI` forces), Wayland scale (canvas and mouse) and font (`OAL_FONT`/`OAL_FONT_BOLD`, then each system's list); `min` is not applied yet (`ofswin.set_min` is missing).
- **EN** — OAL (stage 3 of the OAL AnyVisual): `desktop` block (size, minimum, `fixed`/`resizable`, `icon`), `theme` (OLL themes), `column`/`stack`/`panel`/`badge` pieces and OLL attributes on any piece, drawn by the `oll.ofs` core. `build`, `run` and `ofs ui` convert a `.oll` to `.oal` (renamed; with a tree check, `OFS_MIGRAR=off` for memory only).
- **EN** — OAL: declarative animation engine, valid on every system (`transition` between screens, cascading `enter`, `transition`/`pressed scale`/`hover`/`ripple`/`shadow` in styles, `scroll inertia` with spring, `popup ... blur`); without the declarations the drawing is the same as before.
- **EN** — Windows (11/30): native Win32 window (`win32win.ofs`; on the Windows target `attach {ofswin}` picks `ofswin_windows.ofs`): canvas in the window, keyboard with UTF-8 text, mouse, wheel, resize, cursor and close with confirmation; works with the C runtime and with `--nolibc` (only `KERNEL32`). OAL apps open on Windows (`oal_windows.ofs`). Launcher fix: `--target windows` with the C runtime emitted IR without the Windows target, so `attach` picked the Linux variants.
- **EN** — 3.0 CI (11/30):
  - **Linux (clang 14):** the generated compiler segfaulted on Ubuntu 22.04. LLVM 14's SimplifyCFG (opaque pointers) merges the fast-path `getelementptr i64` of `a[i]` with the slow-path `getelementptr i8` and drops the scale of 8 (LLVM bug, fixed in 15). The fast path now uses bytes when a slow path sits next to it; the benchmark binary is byte-identical with clang 22. Checked in an Ubuntu 22.04 container with clang 14: the compiler rebuilds itself with identical IR and the CI Linux job passes.
  - **macOS:** new `ofs/dist/magma_macos.ll` (Apple-target runtime, without Linux's x86-64 direct-syscall asm), used by the macOS jobs; `src/packaging/macos/regen_magma_macos.sh` regenerates it. The `macos-13`/`macos-14` runners, retired by GitHub, were replaced by `macos-15-intel`/`macos-latest`.
  - **clang 14:** opaque pointers were still experimental and the -O1/-O2 passes miscompile (`layout(packed)` struct offsets, among others). With clang 14 and no explicit `OFS_OPT`, `ofs build` (and the tests) use -O0; clang 15 and later are unchanged.
  - **Windows:** the runtime on the system C runtime uses `plume_win32.ofs` (threads via kernel32 `CreateThread`, `SRWLOCK` and `CONDITION_VARIABLE`) instead of pthread, which MSVC lacks; the link no longer asks for `pthread.lib`/`-lwinpthread`.

## [3.0.0] - 2026-11-30 — libc-free by default, xenolith and OFS ahead of C/C++/Rust/Go/Zig in the benchmark
- **EN** — `ofs fmt --semi` (11/30): `bind(...)` and `plume(...)` inside an expression (`forge b = bind(s, a, 16)`) were taken as a statement start and the `;` landed in the middle (`forge b =; bind(...)`). They are now calls; test `ofs/tests/fmt/semi/bind_chamada`.
- **EN** — Android on xenolith (11/30): `android.ofs`, `oal_android`, `audio_android`, `android_http` and `geophone` take `memcpy`, `memset`, `strdup`, `socket`, `read`, `dlopen`, `ALooper_*` etc. through `attach {xenolith:...}` (`_name` wrappers keep their signatures). Kept by hand, with reasons: `open` (variadic), `mkdir` (clashes with `zip`), `bind` (`ofs fmt` breaks the call), `accept4` and `dladdr` (the host does not see them), and `clock_gettime`/`memcpy` in `oal_runtime` (also used on macOS). No-NDK reserve gained the new signatures. Details in [ANDROID.md](ANDROID.md).
- **EN** — libc-free Termux (11/30): `ofs build` on Termux links without libc by default (`OFS_LIBC=auto`), except when the program uses `getaddrinfo`, `localtime`, `mktime` or `strftime` (Android has no `/etc/resolv.conf` or zoneinfo: measured on a moto g(8), `localtime` gave UTC and external lookup failed). The runtime is also searched in `$PREFIX/lib/ofs`. Tested on the phone via adb (command-line binaries); the Termux app check is left to the user.
- **EN** — known: `ofs fmt` breaks `bind(...)` calls into statements (it treats `bind` as a keyword); affects `net.ofs` and `geophone.ofs`. To fix in `ofs/tools/ofsfmt.ofs`.
- **EN** — ELF loader in the libc-free runtime (11/30): `dlopen`, `dlsym`, `dlclose` and `dlerror` with `--nolibc` (`ofs/stdlib/runtime/nolibc/dl_elf.ofs`) load ELF64 libraries for x86-64 and aarch64 without libc: segments, RELA and RELR relocations, recursive DT_NEEDED (LD_LIBRARY_PATH, RUNPATH with `$ORIGIN`, default directories), symbols by GNU hash and SysV hash, `init`/`fini`, and `__ofs_init_globals` of libraries generated by OFS. Libraries that depend on libc (or use TLS and IFUNC) are refused with the reason in `dlerror`. The default (`OFS_LIBC=auto`) still sends `dlopen` with a path to libc. Test: `ofs/tests/nolibc/dl/run.sh` (x86-64 and aarch64 under qemu).
- **EN** — `wlwin`: `memfd_create` comes from xenolith through `wl_gnu_mman.h` (the `_GNU_SOURCE` define lives in the file, not in `OFS_XENOLITH_CFLAGS`); the module's IR does not change.
- **EN** — `process.ofs` no longer calls `dlopen(null, 1)` (a branch that ran only when `dlsym(null, "environ")` failed): before, it pulled the loader into every program that used `process`.
- **EN** — missing field error and F3 final, partial (11/30): `p.field` with `p` of a monolith that does not declare the field is `[ERRO DE TIPO file:line:column]` in both modes, naming the monolith and its fields in the hint (before, llvmgen silently derived `stone` and `p.z` read garbage: `null` under `ofs run`). Test `type_err_field_missing`. Corpus of 1197 files (stdlib, examples, tests, Moon and Migmatite): no use of a missing field. So `th.accent_primary` in the `oll_*` files (which fell to index 0 silently) is now `th.accent`: the IR of `oll_x11` and `oll_macos` changes only in the 8 GEPs of that field (index 9 instead of 0). llvmgen now uses the typeck annotation as the result of array-literal, `ofs_array_pop` and index bodies (`ann_or_derived`), with no IR change in 366 programs. `OFSCC_TDIFF=2` census: from 264 lines to 4 (1 `ofs_alloc` without annotation, on purpose; 3 synthetic `==` in `w2c_strata_box_loop`, still open). F3 stays `[ ]` in the roadmap.
- **EN** — `readonly` on parameters and F3 residues (11/30): llvmgen puts `readonly` on a pointer parameter when the vein, and everything it calls, does not write memory other than local variables (fixed point over the call graph; `OFSCC_READONLY=0` turns it off, `OFSCC_NOALIAS=0` turns it off together with `nocapture`). IR of 366 programs: the attribute in 171, and `call void` in 5 (4 procedures and `ofs_free`), nothing else. Assigning to the parameter itself counts as a write (monolith passed by reference). Benchmarks: no measurable gain and no regression. Fixes: `pop` of a field (`ofs_array_pop(p.items)`) returned the address and not the value; a monolith field declared after its use became `unknown`; array literal without annotation; a procedure called as `call ptr` against `define void`; `ofs_array_new` and `ofs_free` now have types. New strict diagnostic `OFSCC_TDIFF=2`: no `guarda`; 8 `sem_anotacao` come from a field that does not exist in the stdlib `oll_*` (a stdlib error). Tests `readonly_params` and `f3_residuos`. Suite: regress 448 ok, parity 0 differ, Moon aarch64 and Migmatite x86 ok, nolibc ok. Residue: `_expr_type` stays as a fallback where there is no annotation (F3 final remains open).
- **EN** — F3 final, partial (11/30): llvmgen uses the typeck annotation as the type of each expression when it is concrete and has the same LLVM representation (`emit_expr`); the integer result of `+ - * / % & | ^ << >>` on u64 is `u64` (`bin_int_type`). The typeck types `p.field` with `p: *P` (was `unknown`) and multi-argument `echo` as `void`. Fixed: multi-argument `echo` with a u64 above 2^63 printed with a sign (`-16` instead of `18446744073709551600`), in both modes. IR of 366 corpus programs unchanged; test `f3_tipo_anotado`. Residue: `_expr_type` stays as fallback where there is no annotation or the representation differs (`Array<Array>`, `ofs_array_pop`).
- **EN** — `process.args()` on Android (11/30): the moto g(8) kernel (4.14) does not end `/proc/self/cmdline` with `\0`, so the last argument was lost (`w3_process` printed `false` only on the device). `process` and `process_android` now accept a final piece without terminator. Found by running the libc-free regress on the device: 125 of 129 match `.expected` (the rest: `dlopen` and a flaky network test).
- **EN** — IR, partial F3 and `nocapture` (11/30): llvmgen emits `nocapture` on pointer parameters (obsidian, Array, monolith, pointers) that the escape analysis proves do not escape and are not returned; `OFSCC_NOALIAS=0` turns it off. `noalias` and `readonly` were left out (see PERFORMANCE). Measured: no measurable gain on the 5 benchmarks (within noise). Field type (`FIELD`) now comes from the typeck annotation, falling back to the derived type when the annotation is missing or `unknown`; the IR of the test corpus is identical (310 programs). `OFSCC_TDIFF=1` compares, expression by expression, the llvmgen type with the typeck one. Tests: `nocapture_params` and `f3_field_annot`.
- **EN** — L0 macOS, dyld shared cache reader: `ofs/stdlib/xenolith_macho.ofs` and `ofs/tools/xenolith_macho.ofs` read the cache (`XMO_DSC`, `XMO_IMAGEM`): new or Old header, mappings, images, `.01` sub-caches (v1 or v2), and the export trie and stubs of `libsystem_kernel.dylib` with virtual addresses. Test `ofs/tests/xenolith_macho` with a synthetic cache (`gera_dsc.py`, arm64 and x86-64, four format combinations), exports, stubs and BSD numbers checked. Header offsets come from reading the text of `dyld_cache_format.h`: only the macOS CI (optional step in `build-macos`) validates the real cache. Stdlib on xenolith: `net.ofs` and `net_windows.ofs` use `attach {xenolith:string.h}` instead of hand-written `memcpy`/`memset` (IR identical, sorted); `wlwin.ofs` keeps `memfd_create` as `extern`.
- **EN** — libc-free, L7 (11/30): `ofs build` on Linux x86-64/aarch64 links **without libc by default** when the program only uses what the libc-free runtime has (`OFS_LIBC=auto`; `OFS_LIBC=on`/`--libc` forces libc; Termux, macOS and Windows keep the system libc/C runtime). With `push` growing through `realloc` in the libc-free runtime too, the libc-free path wins all 5 benchmarks (fib 3.5 × 3.8, loop 219 × 220, strings 11.0 × 11.4, sort 7.0 × 7.4, alloc 4.6 × 5.0 ms). `ofs build --relatorio` shows the path.
- **EN** — libc-free, lote 9 of section 6 (30/11): the libc-free allocator uses the header the llvmgen inline path recognizes (alloc 10.2 → 4.6 ms, against 5.1 for libc); AVX2 `strlen` (chosen by `cpuid`) and SSE2 `memcpy` put `strings` ahead of libc (11.2 vs 11.7 ms); fib and alloc are also ahead, loop ties. `OFS_LIBC=auto` stays opt-in: `sort` is still 1 to 3% behind. Requires the new `magma_nolibc.o` in `ofs/dist`.
- **EN** — performance (30/11): `ofs_array_push` grows the heap block with `ofs_realloc` (libc uses `mremap` for large blocks) instead of allocating, copying and freeing: sort 8.0 → 7.7 ms (C 7.2). The partition loop already matched C; the gap was in building the array. Element addresses may change when the array grows, as before. xenolith targeting Windows: `errno` from headers now declares `__errno_location` (msvcrt calls `_errno`; the no-C-runtime runtime already had it).
- **EN** — libc-free, section 6 lote 7 (30/11): `OFS_LIBC=auto` picks the link path in `ofs build` (no libc when the program only uses what the libc-free runtime has; otherwise libc); `--relatorio` shows the path ("100% OFS" or "com libc: ..."), `--libc` forces libc, and `OFS_PROGRESS` prints it to stderr. The default stays libc: the `bench/` `alloc` is 2x slower without libc and `strings` about 5%. `OFS_TEST_LIBC=auto` in `tests/parity/run.sh`. `dlopen` with a path, `dlsym` of a C function and the `ofs_webserver` symbols stay on libc.
- **EN** — libc-free, section 6 lote 8 (30/11): Windows without a C runtime gains networking through Winsock (`ws2_32`: sockets, `bind`/`listen`/`accept`, `getaddrinfo`, loopback and http), processes (`CreateProcessW` with pipes, `system()`), files and directories in UTF-16 (`mkdir`, `rmdir`, `unlink`, `rename`, `stat`, `opendir`/`readdir`, `getcwd`), local time (`localtime_r`, `mktime`, `strftime` over `GetTimeZoneInformation`), `random` (`bcrypt`), `dlopen`/`dlsym` (`LoadLibraryA`/`GetProcAddress`) and the link without mingw (`lld-link` or `ld.lld -m i386pep`, with import libraries from `nocrt_win/api_sistema.txt`). The `.exe` imports only system DLLs (`KERNEL32`, `WS2_32`, `BCRYPT`). `ofs build --target windows --nolibc` now generates the IR for the Windows target, so `attach` picks the `_windows` variants. Tests: `ofs/tests/windows_nocrt` (wine). L6 stays open (see the roadmap).
- **EN** — performance (29/11, perf3): the heap gets a pool per size class (16-byte steps up to 256, `thread_local` free list, 16-byte header with a mark) and the llvmgen emits an inline pop/push for constant sizes up to 256 (`emit_alloc_inline`/`emit_free_inline`), with no new symbol for `--nolibc`; `alloc` 8.3 → 6.1 ms (Zig 7.1, C 7.6). `loop` ties with g++ (227 ms). `sort` still trails C by ~8 % (see PERFORMANCE). Tests: `ofs/tests/regress/pool_alloc.ofs` and `pool_threads.ofs`.
- **EN** — libc-free, section 6 lote 6 (29/11): `ofs build --target windows --nolibc` builds a `.exe` with no C runtime, importing only `KERNEL32.dll` (no msvcrt/ucrt): runtime `magma_windows_nocrt.ofs` (heap through `HeapAlloc`, files and output through `WriteFile`/`ReadFile`/`CreateFileA`, argv in UTF-8 with the `CommandLineToArgvW` rules, `mainCRTStartup` entry, its own TLS directory), with the Linux libc-free `printf`/`fmt`/`libm`; threads (`plume`, `conduit`, `clasp`) over `CreateThread` and `SRWLOCK`/`CONDITION_VARIABLE` (L3 closed on Windows). System readers (L0): `ofs/tools/xenolith_pe` (PE/COFF: exports, forwarders, `Nt*` stubs with the syscall number, PEB lookup of `ntdll`/`kernel32` inside the process) and `ofs/tools/xenolith_macho` (64-bit Mach-O, fat, load commands, export trie, libsystem_kernel stubs); tests against `llvm-readobj`, `llvm-nm`, `llvm-objdump` and the known BSD/Win10 numbers (`ofs/tests/xenolith_pe`, `xenolith_macho`, `windows_nocrt`). Pending: the dyld shared cache, name resolution, processes, `fs` and `chrono` on Windows without a C runtime (L5/L6).
- **EN** — libc-free, L5 (29/11, lote 5): `ofs build --nolibc` gains its own name resolution (`getaddrinfo`: `/etc/hosts`, DNS over UDP through `resolv.conf`, A/AAAA, timeout and attempts, `localhost`), time (`localtime_r`, `gmtime_r`, `mktime`, `timegm`, `strftime` with TZif tzdata and the POSIX rule, identical to glibc on 17 zones), processes (`fork`, `waitpid`, `pipe`, `posix_spawn`/`posix_spawnp`, `setenv`/`unsetenv`) and files (`stat`, `opendir`/`readdir` over `getdents64`, `mkdir`/`rmdir`/`unlink`/`rename`, `getcwd`). The nolibc regress limit drops from 8 to 0 (x86-64 and aarch64); `dlopen` still has no ELF loader and gives a clear error (`process`'s environment works). Tests: `ofs/tests/nolibc/` (`net_dns`, `tz_diff`, `process_nolibc`, `fs_nolibc`, http).
- **EN** — performance (29/11): the llvmgen proves, per function, that local `stone` variables stay in `[0, B]` (literals, `const`, `x % D`, `while (x < K)` counter with the increment at the top of the body) and emits `urem`/`udiv` for `%` and `/` with a non-negative dividend and a literal or `const` divisor >= 1, without the zero guard (`OFSCC_RANGE=0` turns it off; `loop` 276 → 221 ms, same semantics as `srem`); and `a[i]`/`a[i] = v` on `Array<stone>` no longer test `elem_size` nor emit the slow path inside the loop (`sort` 8.3 → 8.1 ms). Test: `ofs/tests/regress/range_urem.ofs`. `sort` and `alloc` still trail C (see PERFORMANCE).
- **EN** — libc-free, L2/L3 (29/11, lote 4): `ofs build --nolibc` gains threads on Linux x86-64 and aarch64 (`plume`, `conduit`, `clasp` over `clone` + `futex`, per-thread TLS, `mmap` stacks with a guard page, join through `CLONE_CHILD_CLEARTID`), `printf`/`snprintf`/`sprintf`/`sscanf`, `qsort`/`bsearch` with a C comparator, and `sin`/`cos`/`tan`/`exp`/`log`/`pow` (with the f32 variants, `exp2`, `exp10`, `log2`, `log10`) within 1 ulp of glibc (`math_diff` test). The `--nolibc` allocator drops from 8.3 to 6.7 ms (goal ≤ 7.2). `plume_err` becomes `plume_nolibc` (now links and runs).
- **EN** — performance (29/11): small directly recursive functions get 2 chained internal copies in the IR, so LLVM inlines the recursion (`OFSCC_UNROLL=0|1|2|3`, default 2; off with refract and `magma.cast`): fib 19.6 → ~4 ms, ahead of g++ (13.6) and C (22.9).
- **EN** — libc-free, L2/L4 (29/11): `ofs build --nolibc` (or `OFS_LIBC=off`) builds a static libc-free executable on Linux x86-64 and aarch64 (`_start`, memory, `mmap` allocator, output through `write`, exact `%.15g`/`strtod` in OFS, checked against glibc on ~1 million values each); hello world ~20 KB with an empty `nm -u`; threads, name-based networking and `dlopen` give a clear error (L3/L5). `OFS_LTO=1` links with the runtime through LTO (alloc ~8 → ~4 ms).
- **EN** — `ofs.ps1` (Windows) gains `OFS_OPT=0|1|2|3|s` (default 2; `--debug` = 0) and `OFS_ALIGN` (default 6), with the same semantics as the Linux launcher. The parity and regress tests now compile the native binaries with `-O2` and `-align-all-functions=6` by default (`OFS_TEST_OPT`, `OFS_TEST_ALIGN`); `-O1` is no longer their default.
- **EN** — `ofs build` aligns the program's functions to 64 bytes (`OFS_ALIGN`, 0 turns it off): fib no longer varies ~18% with the runtime's size (23.0 → 19.6 ms).
- **EN** — libc-free, vDSO (29/11, L1b): `xen_vdso.ofs` reads the Linux vDSO (auxv, ELF, symbols) and the direct path's `clock_gettime` uses the vDSO (`__vdso_clock_gettime` / `__kernel_clock_gettime`), with the syscall as fallback (`OFS_VDSO=off` forces the fallback); measured: clock 22.7 → 20.7 ms on x86-64 and 536 → 515 ns/call on the moto g(8), it wins against libc; test `vdso`.
- libc-free, L0/L1 (29/11): `ofs/tools/xenolith_sys.ofs` generates the Linux syscall reserve (x86-64 and aarch64) from the system headers; `xen_sys` gains the direct path (`quartz` syscall) and the Metamorphosis (`OFS_METAMORFOSE=libc|direta|sombra`, `ofs metamorfose relatorio`); `attach` picks variants by architecture.
- xenolith (29/11, closing): a function-pointer parameter becomes `stone` (callback); opaque-type pointers, `()` functions and `__` names come in; the Android stdlib no longer declares `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` and `__system_property_get` by hand; xenolith cache with per-process side files (simultaneous builds of the same header), with a test of 4 builds at once.
- compiler (29/11, F3 items): an integer (literal, negative or expression) passed to a `u8`/`i8`/`i16`/`i32`/`u32` parameter of `extern`/`rift` is converted to the declared type (the IR used to call with `i64` against the declaration); test `extern_arg_estreito`.
- compiler (29/11, F3 (a)): an integer stored in `*T` without `as` is now `[AVISO DE PONTEIRO]` (turns into an error on 2027-03-16; `[ERRO DE PONTEIRO]` with `OFS_STRICT_FAULT=1`); the stdlib was fixed (13 files, 134 sites, with `as *T` inside `fracture` or a local `dlsym` helper); the strict stdlib check no longer reports it.
- compiler (29/11, F3 (b)): the literal types in llvmgen are read from the typeck annotation (`lit_annot_type`), with the old constant only when the annotation is missing; identical IR across the 268 corpus files (regress, examples, bench, Moon and Migmatite).
- `ofs run` aarch64 (29/11, item 4): a struct larger than 16 bytes returned through memory (sret) in the interpreter's FFI, through the `__ofs_ffi_sret` trampoline (result pointer in `x8`); checked on the device with `ofs/tests/abi/struct_c.ofs` (matches `.expected`).
- fossil (29/11, item 5): `ir <line>` with no occurrence ahead stays at the requesting step with a warning (it no longer runs to the end of the program); `estrato` shows multi-line Arrays and monoliths (items indented 8 spaces, closing at 4) and the DAP parser reads the block; tests `fossil` (5b, 5c) and `dap_test` (`checkEstrato`).
- xenolith (29/11): `net` reads the socket headers with C types (`int` → `i32`, `htons` in OFS as `port_be`); `android`, `audio_android` and `android_http` read the NDK sysroot (ALooper and Choreographer stay by hand); `process` on Android uses `fork` + `execvp` (`process_android.ofs`, no `posix_spawn`); `xen_wall_ns` and `chrono` on the system layer (200k calls: 4.6 ms vs 4.8 ms).
- compiler (29/11): the `arm64-apple` target uses the AAPCS64 ABI and `zeroext`/`signext` on extern `i8`/`i16`, as clang does; on a Mac with no `OFSCC_TARGET`, `attach {ofswin}` picks `_macos`; `attach {F:x.ofs}` picks platform variants; `net_none.ofs` for `-none`.
- xenolith (29/11): `xen_sys` gains IPv6 (POSIX and Windows): `getaddrinfo` with `AF_UNSPEC`, `connect`/`bind` by the fd family, and `xen_connect_host`/`xen_listen_host` (test `xenolith_net6`); `fs` reads and writes through the `xen_*` layer, with no slowdown (50 MB, median of 5); `wlwin` takes libc through `attach {xenolith:...}` (`close` stays `_c_close`).
- Windows (29/11): `plume`/`conduit`/`clasp` pass under wine (winpthreads linked statically; `conduit` condition initialized on first wait); `audio_desktop` `waveout` backend (`winmm.dll` via `dlopen`, automatic on Windows), tested under wine; `ofs/tests/windows_wine/run.sh`.
- macOS (29/11): `ofswin` gets the `ofswin_macos.ofs` variant (cocoa only, without `x11win`/`wlwin`; `attach {ofswin}` with `OFSCC_TARGET` apple); `cocoa_macos` has no per-key `strdup`, `set_cursor` uses `NSCursor`; `audio_desktop` gets the `audioqueue` backend (AudioToolbox via `dlopen`, picked automatically on Apple); the `test-macos-cocoa` job runs the ofswin smoke and audio null.
- Android (29/11): Vulkan presentation uses MAILBOX when the device offers it (FIFO otherwise), so the 51,200-triangle sphere no longer waits for vsync in `acquire` (measured frame ~10.9 → ~1.6 ms of CPU); the OAL content cache copies the block with one `memcpy`; Moon p99 10.1 ms in 5 min with no load.
- Compiler (29/11): struct by value in the C ABI (`monolith layout(c)`, SysV x86-64 and AAPCS64, native and `ofs run`); `etch_split` and `etch_eof()`; `ofs_read_line` EOF fixed; `inet_addr` and name resolution (IPv4) in xenolith.
- Compiler and runtime (29/11): `attach {x}` picks platform variants (`_macos`/`_darwin`, `_android`, `_none`) by `OFSCC_TARGET`; the `-none` runtime contract is documented and tested; the `char_at` cache is invalidated across threads; `OFSCC_MODE=build-ir` honors `OFS_OPT`; xenolith: `spawn.h` for `process`, comment-aware name filter, atomic cache writes.
- System (29/11): networking and threads in the xenolith system layer (`xen_socket`, `xen_bind`, `xen_connect`, `xen_send`, `xen_recv`, `xen_thread_create`, `xen_mutex_*`), audio_desktop.ofs with ALSA/PulseAudio and `OFS_AUDIO`, decimal `flux` literal fixed, plume deadlock and `ofs run` join rules, Vulkan 2 frames in flight.
- X4b (xenolith, Termux and Android without clang): the own reader reads Linux aarch64 and Android aarch64 (Termux and bionic), with its own predefined macros (`__ANDROID__`, `__BIONIC__`, `__ANDROID_API__` 26) and the folders `$PREFIX/include` and `$PREFIX/include/aarch64-linux-android`; `stddef.h`, `stdarg.h`, `stdbool.h`, `limits.h` and `float.h` are built in. Per-header fallback (`ofs/stdlib/xenolith_reserva/`): when neither the reader nor clang reads a header, `AVISO DE XENOLITH` is shown and the fallback declarations are used, so `chrono`, `random`, `process` and `tls` compile without clang. `OFS_XENOLITH_HOST` fakes the host. The Android aarch64 headers match the NDK clang (`aarch64-linux-android26`) on the declarations the stdlib uses; the `size_t` return differences are in `LANGUAGE_REFERENCE.md`. Termux package tested on the moto g(8) with the package binary, without clang (there was no Termux on the device).
- Migration (29/11, xenolith): `tls`, `chrono`, `random` and `process` read libc from the system headers (`attach {xenolith:...}`), with no hand-written `extern`; what the header does not provide (`inet_addr`, `posix_spawn*`, `open`, `getrandom` on Android API 26) stays hand-written, and `net` stays hand-written because the runtime uses it. An uncaught `throw` goes to stderr (rc 1) in both modes; `echo(a, b, ...)` in native concatenates like `ofs run`; the fossil `onde` shows the full path and the frame stack, and the DAP uses it; xenolith: the Android target reads the NDK sysroot, the own reader reads only on Linux x86_64, a pointer to an opaque typedef becomes `*stone`, a repeated header enters once.
- Tools (29/11): LSP references and rename across the files that attach the file, merged diagnostics for attached files (the open one is not overwritten) and `x.m()` with a definition; DAP with distinct `next`, `stepIn` and `stepOut`, a stack inferred from the steps, breakpoints by path and `args` (`ofs run` and `ofs fossil` accept `-- args`); `ofs.ps1` with `OFS_OPT`, `--debug`, `lsp`, `symbols` and C `translate`; formatter with `habit`, `plume` and user generics (`Caixa<T>` no longer becomes `Caixa < T >`); OLL highlighting with the `lang.js` words; refract refuses `plume` with a test.

- G3 (Android): `debug.ofs.autoscroll` generates the scrolling from the app itself; G5 (3D): Vulkan backend (`OFS_GPU=vulkan`) for `gpu3d` with depth, buffers and push constants, Vulkan hashes in `gpu3d.sh`, and the 51,200-triangle sphere at 59–60 FPS on the phone.
- Compiler pendencies (28/11): `p.field`, `(*p).x` and `p.field = v` through a pointer to monolith (native and `ofs run`); `(f()) as T;` runs the call; a global `forge p: *T;` without value is `null`; narrow vein returns (`-> i32`, `u8`...) truncate in `ofs run`; variadic and generic FFI with up to 16 arguments (`printf` with more extras); `ofs_alloc`/`ofs_free` callable in `ofs run` without `extern`; a missing `extern` symbol fails only when called; `ofs translate` handles `->` and `&s` on struct pointers; `target triple` before the error globals (Android and freestanding, `thread_local`); diagnostic column at the start of the token, in characters (LSP adjusted); `ofs_str_char_at` cache invalidated on FFI calls with `obsidian` arguments; `OFS_PROGRESS=json` in `run`, `tokens`, `ast` and `refract`; `ofs symbols` with method calls and generic instances. Pending: struct by value in Rift and per-target conditional attach.
- glTF 2.0 loader (`gltf.ofs`: `.gltf` with embedded or external buffer, and `.glb`; mesh, normals, UV and PNG base texture), `gpu3d.mesh_new`/`mesh_put_*`, `gpu_gles.get_proc`, `png.pixels`; example `gltf_viewer.ofs` (X11 window). Phone: 51,200 triangles at 59–60 FPS on the moto g(8). Tests: `ofs/tests/gpu/gltf_malha.ofs`, `gltf_textura.ofs`.
- IR optimization, 3rd step (roadmap, section 5): the slow path of `a[i]` and `a[i] = v` (`elem_size` other than 8) is inline, with no runtime call, and the `set` copy is a `volatile` byte loop, so LLVM hoists `len`/`data` out of the `sort` loop. `sort` 9.1 → 7.5 ms (1.08x of C), `alloc` 1.09x. Out-of-bounds index in a hot loop: same message and rc 1 in both modes. Tests: `ofs/tests/regress/arr_esz_slow.ofs`, `arr_oob_hot_loop.ofs`, `arr_oob_esz_hot_loop.ofs`.
- IR optimization, 2nd step (roadmap, section 5): `[...]` array allocation and free are inlined in native code (direct malloc/free; `bedrock` arenas still use `ofs_alloc`); the array header `elem_size` is invariant (the `sort` loop drops its check). `alloc` 11.2 → 8.1 ms (1.09x of C), `sort` 10.4 → 9.0 ms (1.27x). Parity and regress tests build native code at `-O2` (`OFS_TEST_OPT`, default 2). Test: `ofs/tests/regress/opt_alloc_inline.ofs`.
- IR optimization (roadmap, section 5): `OFS_OPT=0|1|2|3|s` in `ofs build` (default `2`; `--debug` = `OFS_OPT=0`); array TBAA, `noreturn` error paths, division guards with `select` (`INT_MIN / -1` gives `INT_MIN`, `% -1` gives `0`, no SIGFPE), shift counts masked by the type width, saturating float-to-integer conversion (NaN gives `0`); `magma` runtime at `-O2`. Breaking: out-of-range conversion results changed (before, whatever x86 returned, e.g. `INT_MIN`). Also: `i++`/`i--` on an `i32`, `u8`, `crystal` etc. variable used `i64` and wrote 8 bytes (`-O2` read the value as undefined); now it uses the declared type. A null array access in `ofs run` prints the native message (`ofs: acesso a array nulo`, exit code 1). Tests: `ofs/tests/opt/opt_semantica.ofs`.
- X4 (xenolith, own reader): `ofs/ofscc/cread.ofs` reads C headers without clang (preprocessor with `#include`, `#define` with `#` and `##`, `#if`/`#elif`/`defined()`, guards and `#pragma once`, `__has_include`; `typedef`, `struct`/`union`/`enum`, prototypes and variadic declarations). `OFS_XENOLITH_READER=own|clang|auto` (default `auto`: the own reader and, if it fails, clang), `OFS_XENOLITH_INCDIRS` for the system folders. The 15 libc headers tested give the same functions and constants as clang; `ofs translate` (X3) stays on clang.
- X3 (xenolith, translator): `ofs translate file.c [-o out.ofs]` translates C to OFS through the clang AST; `attach {xenolith:c:lib.c}` translates a `.c` at build time (X1 cache). Tests in `ofs/tests/translate/`.
- X2 (native xenolith, part 2): `extern` conflicts with the libc headers resolved. The stdlib, the tools and `ofscc/fileio.ofs` use the real C signatures (`int` = `i32`, `FILE *` and `void *` = `*stone`, `size_t`/`long` = `stone`), and `dlopen(...) == 0` became `== null`. New system layer: `xen_open`, `xen_read`, `xen_write`, `xen_close`, `xen_seek`, `xen_size`, `xen_now_ns`, `xen_time` and `xen_sleep_ns`, in `runtime/xen_sys.ofs` (POSIX: Linux and macOS, with the libc wrappers, not `syscall()`) and `runtime/xen_sys_windows.ofs` (kernel32). Test `extern_xen_todos_modulos`: the whole stdlib with the headers, with no EXTERN WARNING. Left out: `ofscc/interpreter.ofs` (dlsym, dlopen, write, memset), which is not attached to programs, and networking and threads.
- X2 (native xenolith, part 1): `xenolith` module with `xen_memcpy`, `xen_memmove`, `xen_memset`, `xen_memcmp`, `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr`, `xen_strdup`, `xen_alloc`, `xen_realloc` and `xen_free`, written in OFS inside magma (Linux and Windows), with no copied libc code. Measured on the bench: the runtime stays on libc (the OFS versions lose on the Linux magma, built at -O0). `memset` aligned to `i32` (as in C), and `stdio.h`/`string.h` together with `fs`, `process`, `net` and `sort` compile with no EXTERN WARNING. A `*T` stored or returned as `obsidian` without `as` is now a POINTER WARNING (an error with `OFS_STRICT_FAULT=1`), in both modes.
- X1 (xenolith): `#attach {xenolith:stdio.h}` reads the C header with clang and generates `extern vein` and `const` (only the used ones, cached, same in build/run/check); two declarations of the same C symbol with different signatures are a compile error (warning until 2027-03-16); the stdlib was aligned.
- Wave 6 (docs and tools): generics (`monolith Caixa<T>`) and `webserver` examples fixed and checked with `ofs check` and `ofs run`; `docs/es/PERFORMANCE.md` created; trilingual navigation block removed from `OAL_REFERENCE.md`; HTML pages regenerated with `src/site/src/build_site.ofs`; extension with `Map`, `Conduit` and `Clasp` in the grammar and `lang.js`, `http`/`zip` module docs and snippets for `habit`, `impl`, `plume`, `seismic`, `layout`, `conduit`, `clasp` and generics
- Wave 5 (tools, editors): `ofs lsp` language server over stdio (`check` JSON diagnostics, definition, references, rename, completion, hover); minimal client behind `ofs.lsp.enabled` (off by default); `ofs` DAP debugger over fossil with `stepBack` and `reverseContinue`
- Wave 6 (F3, typed pointers): a pointer stored in another pointer type without `as` is `[AVISO DE PONTEIRO]` (warning, cutoff 2027-03-16; `OFS_STRICT_FAULT=1` gives `[ERRO DE PONTEIRO]`); an integer stored in `obsidian` is converted by the typeck in both modes (native used to crash with SIGSEGV); tests `ptr_*`, `text_store_stone`.
- Wave 5 (tools): real JSON diagnostics with `OFS_PROGRESS=json`; `ofs symbols` (JSON index of definitions and references); fossil accepts several `--to` targets; quarry package signatures (`--sign`, `--allow-unsigned`) and per-project installs (`--project`, `./.ofs/libs`).
- Wave 5 (macOS): `cocoa` window backend (`cocoa_macos.ofs`, AppKit via `dlopen`/`dlsym` and typed `objc_msgSend`, no `-framework`), picked by `ofswin` on macOS or with `OFS_WINDOW=cocoa`; `oll_macos.ofs` and `oal_macos.ofs` (no audio yet); macOS fonts as a fallback in `oll_x11`; `test-macos-cocoa` CI job (x86_64 and arm64) with a headless smoke.
- Concurrency (Wave 4): `plume(geode)` creates pthread threads, `t.join()` rethrows the thread's `throw`; per-thread runtime state (`thread_local`); `conduit.ofs` and `clasp`; atomics `fault_atomic_*`; in `ofs run` the plume runs at `join()` and a wait with no producer is a deadlock error (rc 1).
- Expressiveness and system stack (Wave 3): compile-time monomorphized generics `<T>` (`monolith`, `vein`, `impl`) with 64-instance cap and canonical alias resolution (`Box<ingot>`); `habit` interfaces and `impl Habit for T` with `{data, vtable}` dynamic dispatch in both modes and static dispatch via `<T: Habit>` bounds; generic `Map<K, V>` in `map.ofs`; system modules `process.ofs`/`process_windows.ofs`, rewritten `http.ofs` (IPv4/IPv6 DNS, redirects, chunked, HTTPS), `dlopen`-based `tls.ofs` and SChannel `tls_windows.ofs`, `zip.ofs` raw deflate writing (`method = 8`), `sqlite.ofs` (`dlopen`), `desktop.ofs`/`desktop_windows.ofs`. Tests: `w3_generics`, `w3_generics_limit_err`, `w3_habit`, `w3_habit_incomplete_err`, `w3_map`, `w3_process`, `w3_zip_deflate`, `w3_sqlite`, `w3_http_unit`, `w3_http_loopback`.

- Runtime and interpreter (Wave 2c): 2-slot length cache for `ofs_str_len`/`ofs_str_substr` in `facet.ofs`/`reservoir.ofs` (ABI-preserving) and `json.ofs` using `ofs_str_char_at_known`; `0.0/0.0` normalized to `"nan"` in both modes; `ofs_str_char_at_known` and `ofs_obsidian_to_crystal` added to the interpreter; fixed `arr_col_array`/`arr_native_ptr_typed` in OSR for `Array<obsidian>`/`Array<crystal>` with > 300k pushes; `strata` payload boxes interned in the interpreter; documented shallow-copy semantics for `ofs_array_get` on `Array<monolith>`. Tests: `w2c_str_perf`, `w2c_array_push_large`, `w2c_nan_parity`, `w2c_strata_box_loop`, `w2c_array_monolith_copy`.

- `monolith` with `layout(packed|c|align N)` in both modes (`<{...}>` and `align 1` field accesses in LLVM, stack/heap alignment, `fault_step` using actual struct size, and compile error when `N` is not a positive power of 2); `tremor`/`seismic` catches `throw`/`quake` across `vein` calls (including `vein` values/`geode`, running `seal`/`anchor` on unwind, with `catch (e: T)` accepting only `obsidian`/`rune`); division-by-zero guard completed for `/=` and `%=` (array and field). Tests: `layout_packed`, `layout_align_err`, `tremor_cross_vein`, `tremor_catch_type_err`, `w2b_div_zero_compound`.
- Arithmetic and literals: integer `/` and `%` by zero are a fatal `erro: divisao por zero (file:line)` with rc 1 in both modes (`llvm.trap` on `-none` targets; floats follow IEEE); overflow wraps; exponent literals `1e3`/`2.5E-3` fixed in both modes; `\xHH` and `\uXXXX` (UTF-8) escapes; `(x != 0)` compared with a bool (LLVM); `namespace X {}` split across blocks; a missing `getenv` variable is `""` in both modes; `ofs_stone_to_obsidian(bool)` gives "1"/"0"; redeclaring `ofs_array_get`/`ofs_array_set`/`ofs_array_len`/`ofs_array_push`/`ofs_stone_to_obsidian` as extern is ignored; `attach {x}` on a Windows target picks the stdlib's `x_windows.ofs` (chrono, random, net).
- `strata` with payloads in both modes (`Solid(stone)`, `Crack(obsidian)`): the tag is the variant's position inside its own strata; natively a strata with a payload is a box; `echo` prints `Name(value)`; `?` yields the payload; a real `match` with patterns (variant binds, literal, monolith, `_`), `if` guards and an `[AVISO DE MATCH]` warning for a missing variant; a value given to a variant with no declared payload type is a compile error.
- Windows (`ofs.ps1`) gained the Linux subcommands (`refract`, `fossil`, `test`, `twin`, `fmt`/`polish` with `--semi`, `doc`, `quarry`, `ui`, `clean`, `language`); the link adds `ws2_32` (and `bcrypt` with `random_windows`) plus `OFS_LINK_LIBS`; `net_windows.ofs` now uses the `net` namespace (switching platform only changes the `attach`); `magma_windows.ll`/`magma_win.o` regenerated; the Linux `win_cmd` links the Windows runtime and fails instead of producing nothing when there is no linker.
- VS Code extension: live diagnostics are back (`runOfsCheck` restored: runs `ofscc` in `OFSCC_MODE=check` with `OFS_SEMI=off`, never rewriting the file); missing `;` show as warnings with `ofs.semicolonWarnings`; `attach {..}` completion lists every stdlib module.
- stdlib: `json.ofs` (parse/stringify with escapes, \u and surrogate pairs, numbers and errors with position), `textmap.ofs` (text-keyed map and set, FNV-1a with tombstones) and `hashmap.remove`.
- **`sieve.ofs` (regex) and `utf8.ofs`:** regex in pure OFS (Thompson NFA + Pike VM, linear time, no backtracking; groups, `{m,n}`, lazy quantifiers, `$1` in `replace`, `split`, errors via `sieve.crack()`) and UTF-8 helpers (`len`, `sub`, `upper`/`lower` for Latin-1 and Latin Extended-A, invalid bytes preserved). Tests `sieve_basic` and `utf8_basic` in both modes.
- **Standard library:** new `chrono.ofs` (clocks, `utc`/`local`/`make_utc`, strftime-style `format`/`format_tm` with English names, `parse_iso` with zones, durations and `fmt_duration`) and `random.ofs` (xoshiro256** seeded by splitmix64, unbiased `int`, `shuffle`/`choice`, entropy via `getrandom` with a `/dev/urandom` fallback). Windows variants: `chrono_windows.ofs` and `random_windows.ofs` (Win32 and BCryptGenRandom), same API; switching platform is only the `attach`. Tests: `chrono_basic` and `random_basic` (native, interpreter and Windows under wine, checked against a C and a Python reference).
- **Formatter:** `ofs fmt --semi` adds only the missing `;` (at the end of `forge`/`const`, `return`, `break`, `continue`, `throw` and expression statements), without compiling and without reformatting; `--fmt` alongside also applies the normal formatting. Same placement rules as the ofscc parser; tested on real files (remove the `;` and `--semi` restores the original, and `OFS_SEMI=warn` reports nothing after). Also: `ofs fmt` no longer splits `%=`, `&=`, `|=`, `^=`, `<<=` and `>>=` into two tokens. **Standard library:** the `sort_basic` regression test covers the `sort.ofs` API (sorting, search, lower bound, comparators) in native and interpreted mode. **Docs:** `docs/PERFORMANCE.md` in Portuguese brought in line with the English version.

- **Thematic type names:** `ingot` (= `stone`), `flux` (= `f32`), `molten` (= `bool`), `glyph` (= `u8`), `rune` (= `obsidian`) and `dull` (= `void`); `crystal` keeps its name. The old names still work. The new ones work in every type position (declaration, parameter, return, field, `as`, `Array<T>`, function type, `extern`, `mineral`), become the old name in the parser (identical IR), and are not reserved: a variable may be called `rune`. Also: a stray `;` at file level and inside `namespace` (e.g. `extern vein f() -> stone;`) is now accepted. Tests: `type_aliases` (both modes, IR identical to the old names) and `type_alias_names`.
- **`seismic`**: thematic synonym of `tremor` (the seismic zone where the `quake` is expected): `seismic { quake "x"; } catch (e) { ... }`. `tremor` still works. Lexer, `ofs fmt`, OLL editor, VS Code grammar and extension; reserved like the other synonyms. Tests: `seismic_catch`, `seismic_reserved_name`, `seismic = tremor` (same IR).

- **`tremor`/`catch` now works:** the whole `tremor` block used to be silently ignored (not even its body ran, in the interpreter or natively). A `throw`/`quake` in the block's text now leaves the blocks running their `seal`/`anchor` and lands in `catch` with the message; without `catch` the error is discarded. A `throw` from another vein called inside the `tremor` still ends the program. Tests: `tremor_catch`, `tremor_uncaught`. **`;` messages** are properly accented and report the column in characters, like the editor. `ofscc` run directly honors the system `LANG` (it used to stay in English without `OFS_LANG`). **VS Code extension:** `intent`, `layout`, `quartz`, `i64`, `f32`, `f64`, `fault_vload`/`fault_vstore` in completion and hover; highlighting for `#attach`/`$attach`, `intent`/`layout` and the `<<= >>= &= |= ^= =>` operators; snippets with `;`; fixed `throw`/`tremor`/`catch` texts. The `src/grammar` grammar now matches the extension's.
- **Compiler** (bugs reported by M.O.O.N and Migmatite OS):
  - `forge l = ["a", "b"]` infers `Array<obsidian>` (`ofs_array_get(l, i)` concatenated into text used to become a number or an address).
  - Calling a missing vein (`a.nao_existe()`, `println`) is a `[ERRO SEMANTICO file:l:c]` compile error; it used to fail only in llc, pointing at the `.ll`. There is a hint for a `rift vein` outside the namespace.
  - Globals with non-literal initializers (`const X: stone = 32 + 8 * 256`) get their value in native builds; they used to be `0` silently, and `crystal` produced invalid IR.
  - Unsigned types are truly unsigned in both modes: `>>`/`>>=` are logical; on `u64` also comparisons, `/`, `%` and the text/`echo` form above 2^63. `u64` is kept through operations.
  - `*p as T` means `(*p) as T`.
  - `/*` inside a `//` header comment no longer opens a block.
  - `;` after `}` is a separator.
  - `%= &= |= ^= <<= >>=` exist.
  - `Array<Array<T>>` and `Array<T>= x` are accepted.
  - `fault_vload(p)`/`fault_vstore(p, v)`: volatile access (MMIO).
  - The same module attached through `{F:path}` and `{name}` is included once (it used to be doubled, with invalid IR).
  - The `[typeck trace]` line only appears with `OFSCC_TRACE=1` (it used to go to the `ofs run` output).
  - Loop allocas go to the entry block, with no per-iteration `stacksave`/`stackrestore`. The LLVM 14 LAA guard is emitted off Android only; `OFSCC_LAA_GUARD=0/1` controls it.
- **stdlib:** the canvas uses 4 bytes per pixel in the window's channel order (it used to be 8). `android.blit` becomes one memory copy per row and `x11win.present` a single copy. Code that writes the buffer uses `canvas.pixel_of`/`rgb_of`/`read_px`/`write_px`/`alloc_pixels`; `android.blit_stone` handles the old format. `canvas.clear`/`draw_rect`/`fill_rounded_rect` no longer call a function per pixel. `audio_android.position()` is interpolated. `io.etch`, `etch_stone`, `etch_crystal` (input), with `prompt` unchanged; the interpreter's `etch`/`etchln` builtins were removed. Runtime `echo_*` symbols need no `claim`. `avi`/`mpeg4v` pass strict mode. **Packages:** `ir_hoist.awk` ships next to the wrapper. Tests: `ofs/tests/regress/run.sh`. Self-host fixed point kept.
- **Thematic keywords** (synonyms; the old names still work): `fog` = `forge`, `basalt`/`bast` = `const`, `grotto` = `namespace`, `inlay` = `impl`, `quake` = `throw`. Lexer, `ofs fmt`, `ofs doc`, OLL editor highlighting, VS Code grammar and extension. The new names become reserved. Tests: `keyword_aliases`, `keyword_quake`, `fog_reserved_name`, `basalt_reserved_name`.
- **`;` as the standard and `#attach`/`$attach`:** code without `;` still compiles, but the compiler warns on stderr (`[;] you forgot the ';' at file:l:c`) and adds the `;` to every file of the program, attached ones included (`OFS_SEMI=warn` only warns, `OFS_SEMI=off` turns it off). `attach` is a directive and takes no `;`. `#attach {..}` and `$attach {..}` work as `attach`; `ofs fmt` keeps those lines as written. Tests: `hash_attach`, `semi/`, `fmt/cases/hash_attach`. Converting the whole repository with the new compiler leaves the compiler and runtime IR byte-for-byte identical.

## [2.0.0] - 2026-11-17 — Fault Refract, crystallization and safe low level

Highlights (details are in the sections below):

- **Fault Refract** (`ofs refract`): live editing without restarting or losing state; with loop OSR, `monolith` migration and Refract on Android.
- **Crystallization and OSR**: hot veins become native code in the background, including running loops.
- **Contracts**: `mineral`, `grain`, `bearing`, `settle` and `ofs assay`.
- **Arena and `geode`**: `bedrock { }` as an arena, leak warning and by-value closures.
- **Gradual safety**: `stratum crust|fault|abyss` per file, with `claim`/`caprock`.
- **`magma.cast`**: load and run OFS at runtime.
- **`ofs fossil`**: record a run and travel back in time.
- **`ofs quarry`**: package manager (`ofs.lode`).
- **`quartz`**: inline assembly, and Rift in the interpreter.
- **Android on Windows**: the Android app also builds from Windows.

### Added — Idea 2: `ofs fossil` (record and travel back in time) (2026-11-16)

- `ofs fossil app.ofs` runs interpreted and records into a `.fossil` (versioned format) the external calls: stdin, clock, randomness, environment, files, network and Rift, with the return value and the bytes C wrote into the buffer. `ofs fossil replay app.fossil` replays with identical output without touching the world (file/network become checked no-ops), warns if the source changed and diverges with exit code 3. `--to <step|L<line>|file:line|vein>` shows locals and globals; `--back N` and the `--dig` mode (`segue`, `cava`, `ir`, `ver`, `estrato`, `onde`) go back in time through `fork` layers. VS Code: `OFS: Fossil` (go to a point, next, previous). Crystallization/OSR are off during fossil; the interpreter without fossil did not get slower. Test `ofs/tests/fossil/run.sh`.

### Added — A5.3 `bedrock { }` arena and `geode` (closures) (2026-11-15)

- A `bedrock { }` that allocates is an arena: what the block itself allocates (text, `[...]`, `monolith`, `ofs_alloc`) is released at once on any exit of the block. Text that escapes is copied out; an escaping `Array`/`monolith`/pointer/geode is `[ERRO DE ARENA]` (allowed inside `abyss`). Lexical arena (veins called from inside use the heap), the same in both modes, in crystallization and in Refract. A 200 thousand iteration loop: 258 MB → 1.9 MB, same time.
- `[AVISO DE VAZAMENTO]` for `ofs_alloc` (and `malloc`/`calloc`/`realloc`) without `seal`/`ofs_free`, return or owner; `OFS_LEAK_WARN=0` silences it.
- `geode (x: T) -> R { ... }`: an unnamed vein that captures by value, with the F6 `vein(T)->R` type; without captures it goes to C as a callback, with captures it is a clear error at the C boundary. The A6 escape analysis handles geodes (no longer switched off). VS Code extension (highlighting, hover, snippets) and `ofs fmt`.

### Added — A5.1 contracts and refined types (2026-11-15)

- `mineral UserId = stone grain value > 0` (type with a rule; `value` = the value; shorthand `grain contains("@")`), `bearing` (precondition) and `settle` (postcondition; `result` = the return) on veins. A violation proven with literals/constants is `[ERRO DE CONTRATO file:line:col]`; at run time, `ofs: [CONTRATO VIOLADO ...]` with the rule and values on stderr and exit code 1, same in both modes. `ofs build --release`/`OFS_CONTRACTS=0` removes the run-time checks. `ofs assay` tests veins at the rule boundaries. `ofs doc` shows contracts and minerals; in Fault Refract, a changed contract is a vein edit and a changed `grain` is a type change. Programs without contracts produce the same IR.
- A syntax error inside an `attach` names that file and its line (`[ERRO SINTATICO file:line:col]`). `OFS_LIB_PATH` uses `;` on Windows (like `PATH`).

### Added — Fault Refract L0/L1: `ofs refract` (2026-11-15)

- `ofs refract app.ofs` runs the program and applies every saved edit without restarting and without losing state: it watches the file and its local attaches, recompiles and checks the program in-process and swaps only the veins that changed (per-vein dispatch cell); a running vein finishes on the old version. Crystallized (native) veins are recompiled into a new `.so` in the background. A compile error keeps the running version; a signature change of a vein in use, a `monolith` layout change with instances, removal of a vein in use, a global type change, a changed `extern` and reordered variants are refused with a message. New globals start with their initial value; existing ones keep theirs. `--quiet`, `OFS_REFRACT_PERIOD`. Example `ofs/examples/refract_demo.ofs`, test `ofs/tests/refract/run.sh`. No OSR (wave 4).
- Lava (2026-11-17): Refract (local and `--remote`) applies the edit **without saving** in VS Code: the extension writes the editor content (~250 ms, `ofs.refract.liveEdits`) to a draft in `${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>/lava/` (Windows: `%TEMP%\ofs-refract`), which counts while it is the last to change; save/close/undo-all goes back to the disk; a typing error only shows after ~1 s still and is not repeated; `OFS_REFRACT_DRAFT=0` turns it off; outside VS Code, save (or auto save).

### Added — F5/F6/F7: quartz, hybrid execution and vein types (2026-11-12)

- `quartz` replaces the planned inline-assembly name: AT&T or Intel instructions, inputs and one scalar output with LLVM constraints, memory inputs and `melt` clobbers. It requires `abyss` and emits LLVM `asm sideeffect`. The `ofs asm` CLI command still emits a `.s` file.
- `ofs run` loads veins containing `quartz` as a native library in the same process, with dependency closure, a content-hash cache, typed calls and synchronization of globals and callbacks. A cache miss requires `clang`. Rift limits for arity, `f32` and floating-point callbacks remain documented.
- `vein(T1, T2) -> R` types (F6): function values, typed indirect calls, parameters, returns, fields and arrays; checked arity and signatures, clear null-vein call error. Raw addresses still require `abyss`.
- Automatic crystallization: call heat, configurable threshold (`OFS_CRYSTALLIZE_THRESHOLD`), background library compilation and batch native dispatch; disable with `OFS_CRYSTALLIZE=0`. IR generation remains synchronous; OSR of active loops came later (wave 4, above). Optional compilation failure preserves interpretation.
- F7: execution model and safe low-level chapters in pt/en/es, golden rule linked to the parity matrix, quartz language and architecture reference, VS Code hover, highlighting and snippet. The book consumes the same Markdown chapters.

### Changed — F3/F4: types and low-level blocks (2026-11-09)

- The type checker annotates types and implicit conversions in the AST; backends execute those conversions. Invalid arithmetic combinations produce type errors; integer widths and signedness and variant names were aligned between modes.
- `fracture`, `bedrock` and `tectonic` authorize pointer operations; `abyss` also authorizes raw addresses and calls. `OFS_STRICT_FAULT=1` requires these blocks already; the default migration mode warns until 2027-01-09.
- `ofs fmt` preserves `*p`, `&x` and `-x` as unary operators at the start of a new statement while preserving actual expression continuations.

### Changed — F3 (first step): names resolved in the typechecker (2026-11-09)

- **EN** — Undefined identifiers are compile errors (real file:line, "did you mean"); missing `attach` modules are errors and `attach {x}` also searches `$OFS_LIB_PATH` and `~/.ofs/libs`; `seal { … }` is a synonym of `anchor`. Fixed nested `monolith` fields in native code, `(cond) as stone`, silent out-of-bounds exit, and uppercase globals read as variants in `ofs run`.

### Fixed — compiler, memory and parity (2026-11-08/09)

- `a[i] = v` and `a[i] op= v` now store in the native binary (the assignment used to vanish). `xs[i]` with `Array<obsidian>` as a parameter or field is read as text. A reserved word used as a name (`anchor`, `core`…) gives a clear error. `snprintf` and other variadic C functions are declared with `...` (a `crystal` sometimes printed garbage). Intrinsics `fault_count`, `fault_lead`, `fault_trail`, `fault_spin_*`, `fault_weave`, `fault_memcpy`, `fault_memset`, `fault_unreachable` are implemented (native and interpreted). `?` has the same semantics in both modes. An interpreter runtime error exits with code 1.
- Memory: string concatenation grows in place when the compiler proves it is safe, local arrays and strings are freed at scope end, `a[i]` is inlined. `strings` benchmark 223 ms / 520 MB → 15 ms / 6 MB; `alloc` 116 ms / 97 MB → 17 ms / 5 MB; `sort` 86 → 15 ms; self-hosting build 197 → 45 MB. The interpreter (`ofs run`) no longer leaks ~3 KB per call: interpreted `fib(35)` runs in 2.3 MB. The runtime prints `ofs: sem memoria` when an allocation fails.

### Added — `ofs fmt`, `strbuf` and parity check

- **`ofs fmt`** (`ofs/tools/ofsfmt.ofs`): formatter with `--check`, `--diff`, `--stdin` and recursive folders; keeps comments and never changes the generated IR; format on save in VS Code. **`strbuf`** in the stdlib (growable text buffer). **`tests/parity/run.sh`**: runs programs in both modes (`ofs run` × native) and writes `tests/parity/MATRIZ.md`. **`bench/run.sh`** measures the repository compiler with a memory limit; the site reads `bench/results.json`.

### Added — `ofs doc` (documentation generated from code) and the site Reference

- **EN** — new **`ofs doc`** command (`ofs/tools/ofsdoc.ofs`, written in OFS): HTML documentation generated from the source (modules, `vein`/`rift vein`/`extern vein`, `monolith`/`impl`, calls/used by, see also, link to the line on GitHub, `search.json` search) and a coverage report (`ofs doc --check` exits 1 if a `.md` cites a function that does not exist). The site wiki was replaced by the **Reference** (`docs/ref/`, obsidian theme): Guide + generated API + Coverage in one navigation; `docs/wiki/` now just redirects. See `docs/en/TOOLS.md`.

### Added / Adicionado — Termux

- **EN** — **Termux**: OFS now runs on the phone (`ofs run`, `ofs build`, tools); the wrapper detects Termux, `ofs-termux-aarch64.tar.gz` package (`src/packaging/termux/build_termux.sh`, attached to the release by CI) and `install_termux.sh`. See `docs/en/GETTING_STARTED.md`.

### Added — text input through the system keyboard (`android_input.ofs`, `oal.edit_open`)

- **EN** — new stdlib `android_input.ofs` (Dialog + JNI `EditText`, no Java of our own) and `oal.edit_open`/`edit_state`/`edit_text`: the Android default keyboard (Gboard) with cursor, scrolling, paste and autocomplete in text fields; OAL `keyboard` remains as an alternative. Documented in `docs/OAL_REFERENCE.md` and `docs/ANDROID.md`.

### Added — OAL: bottom navigation bar, drop-down menu, bottom sheet and long press

- **EN** — **oalc + `oal_runtime`**: new generic widgets `navbar` (bottom tabs with icon and label; content and `fab`s respect its height) and `popup menu|sheet` (⋮ drop-down or bottom sheet, dimmed scrim, tap outside closes); `long=action(item)` attribute on `card`/`item` (long press ~0.45 s, cancelled by dragging) and `bar "" logo=icon`. Top `fab` stacks shrink so they do not cover the D-pad/diamond on the same side. Documented in `docs/OAL_REFERENCE.md`.

### Fixed — compiler and runtime (`core`, `as crystal`, `ofs_str_char_at`, `impl`)

- **EN** — **parser**: `core` as a function name (`vein core()`, also inside a `namespace`) silently dropped the body; it is now a clear compile error ("`core` e palavra reservada…"), and **any syntax error makes `ofscc` exit with code 1** (messages used to go to stdout while the build went on). The `showcase.ofs` example, which used a nonexistent `if (...): ... obsid` block, was fixed. **llvmgen**: `ofs_array_get(a, i) as crystal` (and `a[i] as T`) loads the element with the `Array<T>` type and converts it (`sitofp` for `stone`), like `(x: stone) as crystal`; the integer bits used to be read as a `double` (the workaround through a function with a `stone` parameter is no longer needed). **runtime (`facet.ofs`)**: the `ofs_str_char_at` cache compared the string with `==` between `obsidian` values, which is `strcmp` (O(n) per call; a loop over 1 MB caused an ANR on Android, whose runtime is compiled from this source); it now compares pointers, amortized O(1). The index is a byte index. **typeck/interpreter**: `r.method(args)` from `impl T` becomes `T__method(r, args)`; native builds used to emit an undefined `@r__method` (`09_impl_methods`, now in the differential test). Tests: `ofs/tests/regress/run.sh`. Self-host fixed point kept (IR gen1 == gen2).

### Added — hex keyboard (OAL)

- **EN** — OAL: hex layer of the `keyboard`, selected with `oal.kb_layer = 2` (keys 0-9, A-F, backspace, `#` and ↵). Used by the M.O.O.N color picker hex field.

### Added — on-screen gamepad with button styles (OAL)

- OAL: `diamond -> action(item) corner= look=` widget (4 action buttons in a diamond; `PAD_KEYS` keycaps, `PAD_XBOX`, `PAD_PLAY` with vector shapes ✕ ○ □ △ and no logos, `PAD_NINTENDO`), `on key` event (control/keyboard keys forwarded with a filter and without repeats), `oal.pad_connected` (physical controller detected from the event source). `icons.ofs`: `BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`, `KEY_ENTER`. `android.ofs`: `key_source`, `key_handled` (a consumed key does not reach the system); analog sticks no longer act as touch.

### Added — CFF/TTC fonts with fallback, AVI video (M.O.O.N)

- `ttf.ofs`: **CFF** outlines (Type 2 charstrings, local/global subrs, CID fonts with FDArray/FDSelect), **TTC** collections (`load_face`, `load_face_named`, `face_count`), **per-glyph fallback** (`set_fallback`, `set_fallback_file` with lazy loading, `has_glyph`), glyph cache limit (`pool_limit`, `clear_cache`). TrueType text renders bit-identically to before. New `avi.ofs`: AVI reader + Microsoft Video 1 (16-bit) decoder, bit-identical to ffmpeg. `wav.from_pcm`, `audio.position`. Compiler workaround: `ofs_array_get(...) as crystal` loads the element as `double` without converting (go through a function with a `stone` parameter).

### Added — `.moonpack` plugins, WebView, zip, color picker (OAL)

- `zip.ofs`: chunked extraction (`xbegin`/`xstep`/`xstep_ms`/`xpct`/`xabort`) on top of the new resumable inflate in `png.ofs` (`inflate_begin/step/take/abort`); CRC and sha256 are computed while extracting. Installing Godot's 76 MB `.so` in M.O.O.N no longer ANRs on touches during extraction.

- `zip.ofs` (read/extract zip with the `png.ofs` inflate, create stored zip, CRC-32), `sha256.ofs` (SHA-256 and CRC-32), `png.inflate_raw`/`out_ptr`/`out_len`; `android.ofs`: generic JNI (`jni_call`, `jni_new`, `jni_scall`, `jni_static_int_field`, global refs, byte/object arrays); `android_http.ofs` (HTTPS through `HttpURLConnection` via JNI, stepwise, also `file://`; OpenSSL cannot be linked in an APK); `android_webview.ofs` (full-screen WebView in a `Dialog` via JNI, no Java of our own: HTML with the shim injected by `loadDataWithBaseURL`, return channel through `document.title`); `icons.ofs`: `RPGM`, `TYRANO`. OAL: **`colorpicker value=expr -> action(item)`** widget (saturation/value square, hue bar, preview and hex), `oal.set_palette_full` (button, pressed button, border, badge; text on accent/button by contrast), `oal.hsv_to_rgb`/`contrast_ink`; the bar `back` button now sits on the **left**, before the title (`oll.move_child_first`). Compiler caveat: `core` is a reserved word (the function body silently disappears).

### Added — Android (aarch64) and OAL v0

- **Android target**: `OFSCC_TARGET=android` emits `aarch64-unknown-linux-android26`; the `magma` runtime compiles for aarch64 without changes (it only uses libc/bionic). `net.resolve` now reads the bionic `struct addrinfo` (the `ai_addr`/`ai_canonname` order is reversed compared to glibc). Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`ofs build --target android app.ofs|app.oal`**: produces the APK without Gradle/Java (NDK `clang`, `-Wl,-init,__ofs_init_globals`, `aapt2`, `zipalign -P 16`, `apksigner`), with `--install`, `--serial` and `--manifest`. If the installed `ofscc` has no `OFSCC_TARGET`, it builds one from source (`~/.cache/ofs/android/`). The wrapper running from the repo uses the repo's stdlib.
- **`fault_addr(vein)` and `fault_call(endereco, args...)`**: address of a vein as `stone` (`ptrtoint`) and indirect call through the system calling convention (`inttoptr` + `call`). Enables native callbacks (`qsort`, NativeActivity, ALooper, AChoreographer) and function tables (JNI). Test: `ofs/tests/runtime/test_fault_addr_qsort.ofs`. Self-host fixed point kept (IR gen1 == gen2).
- **stdlib `android.ofs`**: NativeActivity backend **100% OFS, no `.c` at all** (`android_native_app_glue` was removed): exports `ANativeActivity_onCreate`, fills `activity->callbacks` with `fault_addr`, input through `AInputQueue_attachLooper`, frames through `AChoreographer_postFrameCallback`, all on the main thread; lifecycle, touch, back, rotation, system bar areas, RGBA `ANativeWindow`, `set_orientation` via JNI, app paths, log.
- **OAL v0 (Obsidian Android Language, `.oal`)**: `ofs/tools/oalc.ofs` generates `AndroidManifest.xml` + `<name>_oal.ofs`; `app`, `use`/`attach`, `style` (`fill`, `ink`, `curve`, `opacity`, `pressed`), `screen` with `bar`, `button`, `button.icon`, `title`, `text`, `list`/`grid` with `from`, `card`, `row`, `portrait`/`landscape`, `fab`, `dpad`; actions `-> funcao(item)`, `@tela`, `@back`, `@quit`, `@portrait`/`@landscape`/`@auto`; `on back/pause/resume/rotate/low_memory`. Runtime `oal_runtime.ofs` (layout core from `oll.ofs`, `canvas`/`raster`/`ttf`/`icons`) + `oal_android.ofs`; `oal_x11.ofs` is experimental. Doc: `docs/OAL_REFERENCE.md` (+ `en/`, `es/`); test: `ofs/tests/oal/run.sh`.
- **`icons.ofs`**: icons `PLUGIN`, `SAVE`, `FOLDER`, `PLAY`, `HAMBURGER`, `GAMEPAD` and aliases in `by_name` (`plugins`, `import`, `load`, `config`...).
- **stdlib**: new `wav.ofs` (WAV PCM 8/16-bit and Microsoft ADPCM decoder) and `audio_android.ofs` (AAudio output with the mixer on the audio thread); `ttf.ofs` gained multi-line text (`ttf.wrap`, `ttf.draw_wrapped`); `icons.ofs` gained interface icons (`AUTO`, `SKIP`, `EYE`, `ROTATE`, `TRASH`, `VOLUME`, `KEYBOARD`, `JOYSTICK`, `TABS` ...) and engine icons (`WINDOWS`, `RENPY`, `UNITY`, `MOON`, `UNKNOWN`).

- **OAL v1**: widgets `image`, `canvas [full] draw= touch=` (area drawn by the app, with per-finger touches), `tabs`/`tab`, `slider`, `toggle`, `progress`, `field`, `keyboard` (on-screen keyboard), `if`/`else` blocks; `item`/`card` with `image=`, dynamic `icon=`, `badge=`/`badge_icon=`; `text`/`empty` in multiple lines; labels and icons as expressions; `fab.classe.icon`; corners `bottom_row`/`top_row`/`right_column`/`left_column` or an expression; `on start` and `on frame` events; `app` with `assets "folder"` and a PNG icon copied to `res/mipmap/`. Runtime: **per-finger multitouch**, PNG cache, `oal.toast`, `set_animating`, `reset_to`/`replace`, `set_text_scale`, `set_overlay_scale`, `set_palette` (theme), copy to the window only when something changes. Doc: `docs/OAL_REFERENCE.md` (+ `en/`, `es/`).
- **`android.ofs`**: multitouch (`touch_id`, `EV_POINTER_DOWN/UP`, `ptr_*`), JNI helpers (`jni_find_class`, `jni_string`, `jni_call_object`, `jni_call_void1`, `jni_static_bool`, `package_name`, `start_intent`), `is_external_storage_manager`/`open_all_files_settings` (`MANAGE_EXTERNAL_STORAGE`), **immersive full screen** (`set_immersive`, reapplied when focus is regained), drawing in the camera cutout area (`set_cutout_short_edges`), `keep_screen_on`, `asset_read`, `redraw_needed`. The CLI links `-laaudio`. Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`android.ofs` — engine mode** (hosting SDL/Godot inside the `NativeActivity` itself, no Java in the APK): `release_window` (`Window.takeSurface(null)`/`takeInputQueue(null)` on `EV_CREATE`), `set_content_view`, `dex_load_class` (`DexClassLoader`, several `.dex` files separated by `:`), `jni_scall_cls`, `jni_take_error`/`jni_error`, `set_read_only`, `intent_extra`, `self_intent`, `restart_process` (reopens the activity in a new process). Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`icons.ofs`**: 30 new icons (auto, skip, history, eye/hide, rotate, portrait, landscape, trash, edit, image, volume, text, palette, ok, storage, engines `windows`/`renpy`/`unity`/`moon`/`unknown`, keyboard, backspace, shift, pause, joystick, space, arrow, size, tabs) and aliases in `by_name`.

### Fixed — compiler

- **runtime**: `ofs_array_pop` now returns the removed element (it used to return garbage/0 to callers that used the value).
- **driver (`attach`)**: the path of `attach {F:...}` is normalized (`./`, `../`, duplicate slashes) before checking for duplicates, so the same file is no longer included twice.
- **net**: `net.resolve` reads the bionic `struct addrinfo` (Android), where `ai_addr`/`ai_canonname` are in a different order than in glibc.
- **llvmgen**: an `extern vein` defined in the module itself is no longer redeclared (`invalid redefinition of 'ofs_alloc'` in `magma.ofs` and in `test_magma_full`).

### Added — 100% OFS graphics stack (base of Catalyst Browser)

- **`raster.ofs`**: vector rasterizer with antialiasing by signed-area accumulation (font-rs style): `move_to`/`line_to`/`quad_to`/`cubic_to`/`close`, rounded rectangles, circles, capsules (strokes), arcs, rings, and compositing onto the Canvas with alpha.
- **`ttf.ofs`**: TrueType reader (cmap 4/12, simple and composite glyphs, hhea/hmtx) with UTF-8, glyph cache, subpixel positioning (1/4 px), stem darkening, `width`, `ellipsize`, `draw_centered`. Real text (Inter, Noto, DejaVu) with accents.
- **`x11win.ofs`**: native X11 window in pure OFS (Xlib via `extern`): Canvas presentation through `XPutImage`, keyboard events with UTF-8 text and pt-BR dead keys (´ ` ^ ~ ¨ ç), mouse, wheel, resize, close (`WM_DELETE_WINDOW`), cursors (arrow/hand/text), window icon (`_NET_WM_ICON`), `now_ms`/`sleep_ms`.
- **`icons.ofs`**: 20 interface vector icons (back, forward, reload, home, +, close, lock, info, star, menu, search, globe, download, history, gear, profile, stop, file, favorite, shield) with a per-size cache.
- **`hashmap.ofs`**: integer→integer hash table with open addressing and automatic growth.

### Fixed — compiler (`ofscc`), verified by fixed-point bootstrap (vN.ll == vN+1.ll)

- **parser**: `*`, `-` or `&` at the start of a new line now start a new statement. Before, `v = *p` followed by `*p = 0` became `v = *p * p = 0`.
- **parser**: unary operators apply to the complete postfix expression — `!ns.fn(x)` is `!(ns.fn(x))`, not `(!ns).fn(x)` (it generated a call to the nonexistent `@fn`).
- **llvmgen**: `namespace` globals are accessible from outside (`raster._acc`, `cfg.contador = ...`, `cfg.contador++`); before, they generated a GEP over `%unknown`.
- **llvmgen**: globals with a negative literal (`forge x: stone = -1`) were emitted as `0`. This affected the compiler itself (`interpreter___ret_ref`).
- **typeck**: `ofs_array_get`/`ofs_array_pop`/`ofs_array_len`/`ofs_array_push`/`ofs_array_set` without a declared `extern` now have an inferred `Array<T>` type (before `unknown` → pointer → invalid IR).
- **canvas**: `_sin_deg`/`_cos_deg` with angle reduction to [-π/2, π/2] and a 6-term series (a ~20% error near 180° distorted arcs).
- **dist**: `ofs/dist/ofscc`, `ofs/dist/ofscc.ll` and `ofs/dist/stdlib/` were out of sync with the source — the driver used an old `canvas.ofs` without `draw_shadow` (segfault in Catalyst) and an `ofscc` without `stacksave` in loops. Regenerated from the source.
- **runtime (`ofs_str_char_at`)**: called `strlen` on every character (O(n²) in loops over strings). It now caches (pointer, length) of the last string, validated by the NUL terminator. Loop over 164 KB: 0.203 s → 0.014 s. Applied by hand in `ofs/dist/magma.ll` and `ofs/dist/magma_windows.ll` (which have manual adjustments) and mirrored in `stdlib/runtime/facet.ofs`; `magma.o` regenerated.
- **typeck**: string builtins without `extern` (`ofs_str_len`, `ofs_str_char_at`, `ofs_str_eq`, `ofs_str_contains`, `ofs_str_concat`, `ofs_str_substr`, `ofs_stone_to_obsidian`) have an inferred type (before `unknown` → invalid IR in `forge n = ofs_str_len(s)`).
- **typeck/interpreter (`ofs run`)**: `namespace` globals are pre-declared with the mangled name and `ns.global` is rewritten to `ns__global` before the backends — the false "unknown identifier" warning is gone and `ofs run` now reads/writes those globals. The interpreter also initializes globals declared inside `namespace` (before, they stayed null even for the namespace itself).
- **bootstrap**: `ofs/bootstrap/*.ofs` synchronized with `ofs/ofscc/` (it was an old snapshot without `interpreter`, `events`, `reporter`); scripts pointed to `ofs/ofs/bootstrap/ofscc.ofs` (nonexistent — `bootstrap-minimal.sh` failed in Phase 2) and now use `ofs/ofscc/ofscc.ofs`. `OFS_BOOTSTRAP_SELFHOST=1 bootstrap-minimal.sh --validate` passes with validated determinism.

- **driver (`attach {modulo}`)**: the documented short form (`attach {canvas}`, `attach {terminal-colors}`) never loaded the module — only `attach {F:arquivo.ofs}` worked. It now resolves `modulo.ofs` in the stdlib (hyphen → underscore), with priority over a local file of the same name; applies to `build` and `run`.
- **lexer (hex literals)**: `0xFF`, `0x1A1A2E` went raw into the LLVM IR (read as floating point → "floating point constant invalid") and did not work in the interpreter. They are now converted to decimal in the lexer; `0xFFFFFFFFFFFFFFFF == -1` as in C.
- **llvmgen (small integers)**: `u8`/`u16`/`u32`/`i8`/`i16`/`i32` are extended to `i64` (zext/sext) in binary operations and in `echo` — `(r as u32 << 16) | ...` generated invalid IR and `echo(pixel: u32)` called `echo_obsidian` with an integer.
- **examples**: 28 of 33 compile (before, 21). Three remain Windows-only, `attach_local_lib.ofs` (a library without `main`) and `hybrid_fault_console.ofs` (`fault_count` without an implementation in llvmgen).
- **VS Code (1.0.10)**: autocomplete, hover and file map for `fs`, `net`, `http`, `oll`, `ui`, `raster`, `ttf`, `x11win`, `icons`, `hashmap`; snippets `x11win-app` and `hashmap`; bundled toolchain (`bin/linux-x64`: `ofs`, `ofscc`, `magma.o`, stdlib) updated.
- **site/docs**: stdlib pages (PT/EN/ES) regenerated by `build_site.ofs` with the new modules; `docs/en/STANDARD_LIBRARY.md` and `VISUAL_UI.md` (PT/EN) with the 100% OFS graphics stack.

- **lexer (`\r` and `\t` in strings)**: the case existed, but it used the literals `"\r"`/`"\t"`, which depend on the previous compiler; since the seed did not convert them, the error persisted through the bootstrap and `"\r\n"` generated the bytes `\` `r`. HTTP headers in `http.ofs`/`webserver.ofs` came out invalid (servers answered 400). The bytes are now built by code.
- **llvmgen (bool in arrays)**: `ofs_array_set/push(a, i, x || y)` wrote an `i1` into an `i32` slot (invalid IR); the value is now extended.
- **llvmgen**: `ofs_str_char_at_known` is now declared automatically like the other string functions.
- **driver**: `attach {F:/absolute/path.ofs}` accepts an absolute path.
- **net.ofs**: `net.resolve(host)` — DNS via `getaddrinfo` in OFS (`net.is_ipv4`).
- **Catalyst 3.0.0**: rewritten on top of the OFS graphics stack — Chrome-style interface, tabs with their own history, editable omnibox, bookmarks, menu, new HTML/CSS parser, layout with line wrapping, flex, links, scrolling, DNS and HTTP redirects.

- **net.ofs**: `net.recv_all(fd)` (safe binary reception, `net.last_len`), `net.set_timeout` and `net.timeout_s` (15 s default in `tcp_connect`; before, a silent server hung the program forever).
- **Catalyst 3.1.0**: persistent history and downloads in `~/.catalyst` / `~/Downloads` (real binary downloads), `.cai` plugin system (styles, blocking, redirection, search, `ofs://ext/` pages, buttons, shortcuts, home page), `ofs://plugins` page, Google as default search, crystal icon (`assets/catalyst.svg`).

- **llvmgen (`&&` / `||`)**: the native code always evaluated both sides (no short-circuit); `i >= 0 && arr[i]` read outside the array. The right side now runs only when needed, as in the interpreter and in C.
- **parser (shadowing)**: parameters and local variables of functions inside a `namespace` were renamed to the global with the same name (`forge bg = ...` read and overwrote `ns__bg`). Locals now shadow globals.
- **stdlib**: `icons.by_name(nome)`.
- **Catalyst 3.2.0**: redesigned settings (Chrome-style sidebar, Firefox-style search, cards, toggles, options and buttons with icons), light/dark theme, font size, optional bookmarks bar, pt/en/es languages, choice of search engine, new tab with a search box, forms (`<input>`, `<button>`, GET submission) and the `<icon name>` tag in pages.

- **Catalyst 3.3.0**: Catalyst Shield (native ad/tracker blocking: network, EasyList-style cosmetics, heuristics, user filters, per-site allowlist, counter and panel in the omnibox), Essence View (JavaScript-dependent pages shown from JSON-LD, `__NEXT_DATA__`, OpenGraph and links, without running scripts), 6 accent colors, dynamic theme through `theme-color`, font families (Inter, Noto Sans, DejaVu, Serif), persistent bookmarks with the `ofs://bookmarks` manager.

- **stdlib `tls.ofs`**: HTTPS through the system OpenSSL (SNI, certificate and name verification); link with `OFS_LINK_LIBS="-lssl -lcrypto"`.
- **stdlib `png.ofs`**: 100% OFS PNG decoder with its own inflate/zlib (grayscale, RGB, 1–8 bit palette, alpha); pixel-identical decoding in the tests; `draw`, `draw_cover`, `draw_region`.
- **driver `ofs`**: `OFS_LINK_LIBS` variable for extra system libraries at link time.
- **stdlib `x11win.now_ms`**: works without an open window (before, it hung in headless mode).
- **CI**: the `macos-14` runner was retired by GitHub ("configuration 'macos-14-arm64-us-default' is not supported"); `build.yml` and `release.yml` now use `macos-latest`.
- **Catalyst 3.4.0**: HTTPS, HTTP/1.1 with chunked transfer, external CSS with cache, `@media`/`@supports`, selector-indexed cascade (G1: 40 ms CSS), HTML parser 20× faster on pages with inline JS, profiler `CATALYST_PROFILE=1`, long-word wrapping, `flex-shrink`, user export/import (`.catprofile`), free accent and background colors, PNG/gradient wallpaper on the new tab.

### Known issues

- A `monolith`-type global (`forge cv: Canvas` at namespace scope) reserves only one pointer; assigning the whole struct corrupts memory. Use a local variable or pass it as a parameter.
- `stdlib/runtime/frame.ofs` (the `magma.o` window) is a stub; use `x11win.ofs` for real windows.

### Added

- **Reporter Phases 2–5 (ofscc)**:
  - **Phase 2 — i18n**: built-in en/pt/es catalog with automatic locale detection (`OFS_LANG` > `LANG` > `en`) and mirror TOMLs in `ofs/ofscc/locale/` for translators and parity CI.
  - **Phase 3 — Fancy Reporter**: verbs aligned in a fixed column, ANSI symbols, colors with automatic degradation (`NO_COLOR` / `TERM=dumb`).
  - **Phase 4 — animation**: single-thread spinner between stages, `\r` + clear line, can be disabled with `OFS_ANIM=0`.
  - **Phase 5 — Json NDJSON**: extra events (`locale`, `msg_key` + `args[]`, `duration_ms_total`) and a `twin` output stub in NDJSON.
- **CI golden files**: the `golden.yml` workflow re-bootstraps the compiler and compares Plain/Fancy/Json and locale outputs against the freshly built binary.

### Added

- **canvas (painting layer)**: ARGB alpha blending (`argb`, `blend_pixel`), 1px SDF antialiasing (`fill_rounded_rect_aa`, `stroke_rounded_rect_aa`, `fill_circle_aa`, `stroke_arc`), rectangular clip stack (`push_clip`/`pop_clip`/`clear_clips`), layered soft shadow (`draw_shadow`) and vertical gradient (`fill_gradient_v`). `set_pixel` respects clip and normalizes ARGB colors.
- **OLL**: named constants `OLL_WINDOW…OLL_PROGRESS`, `tabs` now uses horizontal layout, `stack`/`container` overlay their children, a dedicated `progress: stone` field in `OllNode` (`value:`/`progress:`), progress bars actually drawn (track + antialiased fill), rendering with antialiased rounded corners and soft shadow via `elevation`, and `#RRGGBBAA` colors with an alpha channel.
- **CI**: render golden (`tests/render/run.sh`) compares the PPM of the scene (`attach {canvas}` + `attach {oll}`) bit by bit in the Linux job.

### Fixed

- **llvmgen**: integer constant `0` in a global with pointer type (e.g. `forge x: Array<T> = []`) emitted `global ptr 0`, rejected by llc — it now emits `global ptr null`.
- **llvmgen (`emit_global_init`)**: globals with the generic type `Array<T>` never passed the `ofs_str_eq(gt, "Array")` test, so the internal buffer was not allocated in `__ofs_init_globals` and every `ofs_array_push` became a no-op (the parser/lexer of the self-hosted compiler lost state). The `Array<` prefix is now recognized and literal elements are initialized. Fixes the bootstrap v3→v4 and the native compilation of `installer_wizard_linux.ofs` in the release.
- **llvmgen (loops)**: each iteration of `while`/`cycle` now wraps the body with `llvm.stacksave`/`llvm.stackrestore` — allocas of variables local to the body no longer accumulate on the stack in unoptimized builds (`llc -O0`). Fixes stack overflow when rendering large rectangles on the Canvas (e.g. Catalyst Browser) and any loop with thousands of iterations.
- **cli (`ofs run --native`)**: the compilation reporter output is redirected to stderr, keeping the program's stdout clean (parity with interpreted `ofs run`).
- **tests/golden**: the Fancy ANSI case explicitly neutralizes `NO_COLOR`/`OFS_LANG`, which leaked from the CI step variables; the seed bootstrap generates valid IR again (82 global array buffers restored).
- **bootstrap**: `ofs_str_substr` without NUL termination, `attach {F:...}` bounds counting and `monolith` allocation sizes fixed.
- **portability**: `snprintf` and `ofs_stone_to_obsidian` rewritten in pure OFS; `crystal` formats as `%.15g` with a `.0` suffix (parity).
- **CI**: `clang -no-pie` (Linux) and `-Wl,-no_pie` (macOS) when linking `ofscc.ll` generated by non-PIE llc; `-Wl,/force:multiple` (Windows).

### Changed

- **License v1.0.151**: adoption of **Apache-2.0** (`LICENSE`, `docs/legal/LICENSE`) and a **Trademark Policy** (`TRADEMARK.md`).
- **`docs/pt/STATUS_REPORT.md`** moved to `src/archive/STATUS_REPORT.md`; the site now points only to the CHANGELOG.

### Self-Hosted Compiler — Milestones 5–6 (Fixed)

- **Milestone 5**: Typechecker no longer OOMs on deep AST paths — hot accessor functions extracted to keep stack pressure bounded during diagnostic walks.
- **Milestone 6a (mine loops)**: Deferred `anchor` statements were emitted at scope-exit in FIFO order, breaking `defer`-style semantics. The LLVM generator now walks the anchor stack in reverse (LIFO) so that the most recently registered anchor runs first, matching Go/Zig conventions.
- **Milestone 6b (assay / strata)**: `strata` variants had no object representation, producing invalid `icmp eq i64` against `ptr` loads and undefined symbols when constructors like `Crack("boom")` were called. Variants are now global `i64` tags registered in `_variant_names`/`_variant_tags` and variant constructors lower to the tag constant.
- **Codegen**: `Array<T>` element loads now infer the right scalar type (`ptr` for `Array<obsidian>`, `double` for `Array<crystal>`, `i1` for `Array<bool>`), avoiding invalid `call i64 @ofs_str_eq(ptr %x)` patterns after reading from a stone-typed slot.
- **Typeck**: `is_variant_name` tightened to strict PascalCase (starts uppercase, contains at least one lowercase, no underscores). This prevents `EXEC_OK`, `NK_CORE_DECL` and other `SCREAMING_SNAKE` constants from being typed as variants (which previously forced a `ptr` alloca and corrupted downstream code).
- **Typeck / Codegen**: `type_node_name` now preserves the full generic spelling (`Array<obsidian>` instead of bare `Array`), enabling downstream consumers (collect_globals, VAR_DECL emission, array indexing) to pick the correct value type.

### Self-Hosted Compiler — Milestones 5–6 (Validated)

- `ofs/tests/interpreter/10_geological_flow.ofs` → prints `1 2 3 4 5 40 30 8 50 7 20 10` (exact LIFO anchor ordering across nested scopes and loops).
- `ofs/tests/interpreter/11_assay_basic.ofs` → prints `20`.
- `ofs/tests/interpreter/12_outcome_lode.ofs` → prints `7` and `2` (strata variants used in `assay`).
- `ofs/tests/interpreter/13_question_propagation.ofs` → prints `0` and `1` (basic `?` propagation semantics).

## [Unreleased — track 1 & low-level]
### Added
- Track 1 language update documented and available in the compiler: small integers (`u8`, `u16`, `u32`, `u64`, `i8`, `i32`), `impl`, namespaces, function values/lambdas, and `window` runtime bridge.
- `window.ofs` standard-library module and `window` package entry for native window/input access.
- `canvas.ofs` standard-library module and `canvas` package entry for pixel-buffer drawing on top of `window`.
- VS Code extension grammar, snippets, hover docs, and README updated to cover Track 1 syntax and the canvas/window workflow.
- New `fault_unreachable()` intrinsic: marks the current code path as unreachable; lowers to `llvm.trap` followed by an LLVM `unreachable` instruction, letting the optimizer eliminate dead branches.
- New `fault_memcpy(dst, src, len)` intrinsic: lowers to `llvm.memcpy` for bulk memory copies inside `fracture`/`abyss`/`bedrock` blocks.
- New `fault_memset(dst, val, len)` intrinsic: lowers to `llvm.memset` for bulk memory initialisation inside low-level blocks.
- Variadic `...` syntax on `extern vein` declarations: `extern vein printf(fmt: obsidian, ...) -> stone` now compiles correctly. The `ELLIPSIS` token (`...`) was added to the lexer and parser.
- Implemented `ofs_webserver_serve_once` and `ofs_webserver_serve_forever` in the runtime (POSIX sockets on Linux/macOS; Winsock on Windows). These were previously declared in the header but had no implementation, causing linker errors in any program that called them.

### Changed
- `match` statement codegen is now fully implemented. Previously only the `default` arm was generated; all `case` arms now compile to a chain of compare-and-branch instructions. String arms use `ofs_str_eq`, numeric arms use integer/float comparison.
- Inline assembly (`asm "..."`) is now correctly lowered to LLVM `InlineAsm`. Previously the `gen_inline_asm` handler existed but was never called from `gen_expr`, so all `asm` statements were silently discarded. Input operands are now forwarded with default register constraints.
- `fault_step` symbol type in the built-in symbol table corrected from `stone` to `*stone` (shard of stone), matching what `check_call` already returned at call sites.
- `register_builtin_symbols` rewritten for clarity: each intrinsic now has its exact return type recorded in a table rather than a catch-all `stone` fallback.

### Fixed
- Windows updater now resolves the latest release tag more robustly by following redirects and falling back to the GitHub API when needed.
- **Critical**: String equality (`==`) and inequality (`!=`) on `obsidian` values now use `ofs_str_eq` (content comparison). Previously they compared raw pointer addresses, so two string literals with equal content could compare as unequal.
- **Critical**: `asm "..."` expressions were never lowered to IR (the dispatch case was missing in `gen_expr`). Fixed by adding the `InlineAsmExpr` branch to `gen_expr` and to `check_expr` in the semantic analyser.
- Semantic check for `void` function returning a value now raises a proper error (`void function cannot return a value`) instead of silently producing invalid LLVM IR that fails verifier checks.
- `gen_return` now has a codegen-level safety guard: if a void function somehow passes semantic analysis with a return value expression, codegen evaluates the expression for side effects and emits `ret void`, preventing an LLVM verifier crash.
- `examples/baremetal_minimal.ofs` corrected: `vein main()` (void, no core entry) with `return 42` was replaced with a proper `core main()` + helper function structure.
- `gen_inline_asm` previously ignored `inputs` entirely (empty constraint string) and used only the first output name as the constraint. Now builds the constraint string from outputs, per-input `"r"` constraints, and clobber sections.

### Added
- New `ofs asm <file.ofs>` command to emit target-native assembly from the current LLVM backend.
- Low-level roadmap document focused on OFS-native coexistence between high-level and low-level code in the same program.
- `bedrock` standard-library module with OFS-first heap cell helpers for manual state handling.
- VS Code extension command to emit native assembly from the active OFS file.
- Expanded language direction docs covering OFS-native low-level goals and foreign interop roadmap.
- New `bedrock { ... }` typed low-level block in the language.
- New `rift vein` declaration form for OFS-native foreign interop boundaries.
- New `fault_*` intrinsics for machine-like low-level operations with OFS-native naming.
- New `fault_step` intrinsic for typed pointer stepping.
- New `bedrock_region_*` helpers for explicit low-level storage regions.
- New `rift.ofs` module for OFS-native wrappers around foreign runtime boundaries.
- New `fault_cut` and `fault_patch` intrinsics for field extraction and patching.
- New `bedrock_view_*` helpers for OFS-native low-level views over regions.
- New `fault_fence` and `fault_trap` intrinsics for machine-level barrier/trap hooks.
- New `fault_prefetch` intrinsic and `bedrock_prefetch` helper for cache-aware pointer staging in low-level OFS code.
- New lane helpers such as `bedrock_lane8_get` and `bedrock_lane8_set`.
- New endian-aware lane helpers such as `bedrock_lane16_le_get`, `bedrock_lane16_be_get`, `bedrock_lane32_le_set`, and `bedrock_lane32_be_set`.
- New `bedrock_packet.ofs` module for packet/header views over low-level regions.
- New packet helpers for endian-aware header windows such as `bedrock_packet_opcode_be16` and `bedrock_packet_tail_le16`.
- New `bind`/`abi` metadata on `rift vein` and `extern vein` declarations for more explicit interop boundaries.
- New `layout native|packed|c` support on `monolith` declarations.

## [1.2.0] - 2026-04-13 — C++ Compiler Removed

### Major Milestone: Pure OFS Implementation

**C++ compiler source code removed from repository. Language is now 100% self-hosted.**

All language implementation and compilation pipeline now solely uses OFS.

### Removed

- `ofs/src/` - Legacy C++ compiler source (main.cpp, lexer, parser, codegen, semantic, runtime, ast)
- `ofs/CMakeLists.txt` - CMake build configuration
- All C++ dependencies from codebase

### Repository Structure (Simplified)

```
ofs/
  ├── ofscc/           # OFS compiler written in OFS (~4500 LOC)
  ├── stdlib/          # OFS standard library
  ├── examples/        # Example programs
  ├── tests/           # Test suite
  └── docs/            # Documentation
```

### Notes

- Compiler distributed via releases as `ofs` binary
- Users install via: `sudo mv ofs/bin/ofscc /usr/local/bin/ofs`
- Language bootstrapping: `bash ofs/bootstrap/scripts/bootstrap-minimal.sh`
- No C++ runtime or compiler needed to build OFS

---


## [1.1.1] - 2024-12-XX — Automated Native-Only Releases

### Major Milestone: CI/CD Automation & Zero C++ Dependencies

**Full automation pipeline achieved! Releases now generated in ~30 seconds using only the native OFS compiler.**

### Added - CI/CD & Release Automation

- **GitHub Actions Workflow** (`.github/workflows/release-native.yml`):
  - Multi-platform jobs: Linux, macOS, Windows
  - Automatic triggers: Git tags (`v*`) + manual `workflow_dispatch`
  - Per-platform release scripts (native-only, no C++ build step)
  - VS Code extension auto-build integration
  - Checksums (SHA256) + version metadata auto-generated

- **Bootstrap Scripts** (`ofs/bootstrap/scripts/`):
  - `bootstrap-minimal.sh`: Native-only compiler recompile (~2 sec, deterministic)
  - `release-native-only.sh`: Linux/macOS release src/packaging (~5 sec)
  - `release-native-only-windows.ps1`: Windows release src/packaging (~5 sec)
  - Built-in determinism validation (compiles twice, verifies identical binaries)

- **Documentation Updates**:
  - `docs/GETTING_STARTED.md` — Complete rewrite for native compiler
  - `docs/BOOTSTRAP.md` — Updated with bootstrap-minimal.sh workflow
  - `ofs/docs/README_BAREMETAL.md` — Native compiler instructions
  - `ofs/docs/BAREMETAL_PROFILE.md` — Native compiler instructions
  - `README.md` — Updated all commands from `ofs build` to native approach

- **VS Code Extension** (v1.0.8):
  - Updated display name: "Obsidian Fault Script (Native)"
  - Highlights: "(C++-free)" and "self-hosted native compiler"
  - Auto-detection of native compiler in `ofs/dist/ofscc`

### Performance Improvements

- **Release generation**: 5-15 minutes → ~30 seconds (300x faster!)
- **Bootstrap verification**: Full determinism check in 2-5 seconds
- **Total CI/CD time**: 15+ minutes → ~30 seconds

### Removed

- C++ compilation step from release pipeline
- LLVM/Clang dependencies from CI/CD
- CMake build requirements for releases
- Old `ofs` command references (replaced with native approach)

### Technical Details

**New Release Pipeline:**
```
Git Tag → GitHub Actions → (Linux/macOS/Windows parallel bootstrap-minimal)
→ (platform-specific release scripts) → Consolidated artifacts + GitHub Release
```

**Zero Dependencies:**
- No C++ compiler needed for releases
- No CMake required
- Bash + native GCC/Clang only

---


## [1.1.0] - 2026-04-12 — Self-Hosted Compiler

### Major Milestone: OFS Compiler is Self-Hosting

**The OFS compiler is now written entirely in OFS!**

After implementing a complete compiler pipeline in pure OFS (lexer, parser, type checker, code generator), the language has reached a critical milestone: it can compile itself. This is the same achievement as Go (2015), Rust (2011), and C (1972).

### Added - Self-Hosting Compiler

- **`ofs/ofscc/`** — Complete OFS compiler written in OFS (~4,500 LOC, 13 files)
  - `chars.ofs` — ASCII constants and character classification
  - `tokens.ofs` — Token types (80+ kinds) + keyword lookup
  - `lexer.ofs` — Lexical analyzer (tokenizer)
  - `nodes.ofs` — AST node kinds (60+)
  - `ast.ofs` — AST pool + node management
  - `symbols.ofs` — Symbol table definitions
  - `parser.ofs` — Recursive descent + Pratt parser
  - `typeck.ofs` — Type checker with scope stack
  - `codegen.ofs` — C code generator
  - `fileio.ofs` — File I/O + FFI declarations
  - `ofscc.ofs` — Main driver (6-phase pipeline)
  - Test files: `test_lexer_units.ofs`, `test_lexer_parser.ofs`
  - Bootstrap script: `test_bootstrap.sh`

- **Bootstrap verification**:
  - `ofs build ofs/ofscc/ofscc.ofs -o ofscc_v1` (C++ → OFS)
  - `./ofscc_v1 ofs/ofscc/ofscc.ofs -o ofscc_v2` (OFS → OFS pass 1)
  - `./ofscc_v2 ofs/ofscc/ofscc.ofs -o ofscc_v3` (OFS → OFS pass 2)
  - When `ofscc_v2 === ofscc_v3`, C++ compiler becomes optional

- **Documentation**:
  - `docs/BOOTSTRAP.md` — Complete bootstrap guide (step-by-step)
  - `docs/COMPILER_ARCHITECTURE.md` — Compiler internals (phases, data structures)
  - `ofs/ofscc/README.md` — Compiler project README + testing instructions

### Changed

- **C++ compiler now marked as legacy**
  - `src/` remains for build compatibility
  - Future versions may remove C++ entirely
  - All new development uses OFS compiler

- **Build system**:
  - `ofs build` still available for bootstrap
  - New path: `ofscc input.ofs -o output`
  - Both compilers work in parallel (for now)

### Added - Phase B implementation increment (2026-04-12)

- **Parser/Type Checker/Codegen upgrades in `ofs/ofscc/`**
  - `tremor/catch` parsing and lowered codegen block
  - `monolith` parsing + C struct emission
  - `impl` parsing + method flattening (`Type__method`)
  - `namespace` parsing + nested member emission
  - `strata` parsing + enum-tag codegen base

- **CLI bridge for `ofscc`**
  - `OFSCC_INPUT`, `OFSCC_OUTPUT`, `OFSCC_C_OUT`, `OFSCC_MODE`, `OFSCC_OPT`
  - support for build optimization levels `-O0`, `-O2`, `-O3`

- **CI/CD expansion**
  - `build.yml` now includes macOS build
  - fixed Linux determinism stat command (`stat -c%s`)
  - Windows LLVM install no longer pins exact Chocolatey version

- **Self-hosted release workflow (Phase D/E prep)**
  - `.github/workflows/selfhosted-release.yml`
  - downloads bootstrap compiler from Releases
  - compiles `ofscc.ofs` and generates installer assets with OFS tooling

- **VS Code extension update**
  - autodetects self-hosted binaries (`ofscc`, `ofscc_v2`) in workspace
  - run command adapts when compiler is `ofscc`

### Technical Details

**Compiler Architecture**:
- **Phase 1: Lexer** — Tokenizes source (80 token kinds)
- **Phase 2: Parser** — Recursive descent + Pratt precedence
- **Phase 3: Type Checker** — Scope stack + type inference
- **Phase 4: Codegen** — Emits valid C code
- **Phase 5: C Compilation** — Calls `gcc -O2`
- **Phase 6: Output** — Native executable

**Features Supported**:
- All primitive types (stone, crystal, obsidian, bool, u8-u64, i32)
- Functions, variables, constants
- Arrays, monoliths (structs)
- Control flow (if/else, while, cycle, match, break, continue, return)
- Operators (arithmetic, logical, bitwise, comparison)
- String literals with escape sequences
- Comments (//, /* */)
-  Type inference (basic)
-  Error messages (simple)

**Limitations (Addressed in v1.2)**:
- Command-line argument parsing
- impl/namespace/strata (parsing only)
- Full error recovery
- Diagnostics beyond stderr

### Performance

| Phase | Time |
|---|---|
| Lexer | <1ms |
| Parser | ~10ms |
| Type Check | ~5ms |
| Codegen | ~10ms |
| GCC | ~100ms |
| **Total** | ~150ms |

### Files Changed

```
Created:
  docs/BOOTSTRAP.md
  docs/COMPILER_ARCHITECTURE.md
  ofs/ofscc/*.ofs (13 files)
  ofs/ofscc/*.sh (test scripts)
  ofs/ofscc/README.md

Modified:
  (Updated below in "Changed" section)
```

### Next Steps (v1.2)

- [ ] Implement command-line argument parsing
- [ ] Add full impl/namespace/strata support
- [ ] Improve error messages with line/column
- [ ] Optimize generated C code
- [ ] Port to Linux/macOS/Windows
- [ ] VS Code extension using ofscc

### Breaking Changes

None. The C++ compiler is still the default. Opt-in to OFS compiler:

```bash
# Old (still works)
ofs build input.ofs -o output

# New (opt-in)
./ofscc input.ofs -o output
```

---



## [1.0.151] - 2026-10-01 — Apache-2.0 License & Trademark Policy

### Changed

- License updated to **Apache-2.0** (Apache License, Version 2.0), aligning OFS with major systems languages (Rust/LLVM), providing explicit patent protection and attribution requirements.
- **Trademark Policy** added (`TRADEMARK.md`) protecting official project names ("Obsidian Fault Script", "OFS") and branding against unauthorized commercial re-use and confusing forks.

## [1.0.148] - 2026-09-30 — Hybrid Interpreter Backend & Differential Testing

### Added

- **AST Interpreter Backend (`interpreter.ofs`)**: OFS is now a true hybrid language. Running `ofs <file.ofs>` or `ofs run <file.ofs>` directly evaluates the typed AST without invoking LLVM, Clang, or linker phases, providing sub-millisecond execution for scripting and prototyping.
- **Value Monolith & Dynamic Heap**: Full runtime support for primitives (`stone`, `crystal`, `obsidian`, `bool`), handles for `Array<T>`, heap-allocated `monolith` structs with value-copy semantics, and pointers with the `Location` table.
- **Lexical Call Frame Scoping**: Frame base tracking (`_current_frame_base` and `_globals_count`) ensuring that local variables in caller functions never leak or shadow global declarations in callees.
- **Method Dispatch via `impl`**: Support for methods declared in `impl Type { vein method(self: Type) ... }` called directly on instances (`instance.method()`).
- **Differential Test Suite**: Automated differential runner `ofs/tests/interpreter/test_differential.sh` with 9 end-to-end test suites asserting 1-to-1 output equivalence between interpreted mode and native LLVM builds.
- **CI Integration**: Added differential test validation to GitHub Actions workflows on Linux and macOS.

### Changed

- `ofs run <file.ofs>` defaults to instant interpreted execution; `ofs run --native <file.ofs>` is available for temporary compilation + execution.
- Windows PowerShell runner `src/packaging/windows/ofs.ps1` updated with interpreted mode and `--native` flag for complete parity across Linux, macOS, and Windows.

---


## [1.0.101] - 2026-05-31 — Native Installers Release Hardening

### Fixed

- Fixed LLVM 14 opaque pointer handling in CI and release builds.
- Fixed Bash 3/macOS wrapper behavior when LLVM IR flags are empty.
- Fixed example checks so relative `attach {F:...}` paths run from each example directory.
- Fixed Windows release src/packaging collision by using a dedicated `windows-dist` staging directory.

### Release

- Release automation now produces native installers for Debian/Ubuntu, Fedora, Arch, macOS, and Windows.
- VS Code extension src/packaging is included in the release assets.
- Windows CI validates the native compiler binary and installer package; Linux/macOS continue to run full example and stdlib smoke checks.

---


## [1.0.3] - 2026-04-01
### Added
- New keywords: `match`, `case`, `default`, `const`, `strata`, `tremor`, `catch`, `throw`.
- New operators: `<<`, `>>`, `%=`.
- Bitwise operator support in binary expressions (`&`, `|`, `^`, `<<`, `>>`).
- New AST nodes for:
  - Pattern matching (`MatchStmt`, `MatchArm`)
  - Immutable variables (`ConstStmt`)
  - Enumerations (`StrataDecl`)
  - Error handling (`TremorStmt`, `ThrowStmt`)

### Changed
- Parser updated to recognise `strata`, `const`, `match/case/default`, `tremor/catch`, `throw`.
- Semantic analyser with stubs and basic validation for new constructs.
- Codegen stubs for new constructs and bitwise/shift expression support.
- Lexer and parser tests extended for new tokens and syntax.
- Release CI/CD improved for Linux/Windows/macOS with better LLVM detection.

### Fixed
- Windows workflow: no longer fails when a newer LLVM is already installed and a downgrade is attempted.
- Linux workflow: `LLVM_DIR` now set explicitly to avoid picking up an older LLVM on the runner.
- CMake: LLVM backend chosen by architecture (x86_64 vs arm64).
- Codegen: compatibility with LLVM 15/17+ for `Reloc::Model` (`llvm::Optional` vs `std::optional`).


## [1.0.2] - 2026-04-01
### Added
- Automated release pipeline with binaries for Linux, Windows, and macOS.


## [1.0.1] - 2026-04-01
### Changed
- README simplified for quick installation and usage.


## [1.0.0] - 2026-04-01
### Added
- First stable release of the OFS language (lexer, parser, semantic analysis, LLVM codegen, runtime, and examples).
