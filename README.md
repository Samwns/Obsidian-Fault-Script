<div align="center">
  <img src="docs/ofs-256.png" width="112" height="112" alt="Obsidian Fault Script icon">

  # Obsidian Fault Script

  **One language for systems, UI, web and Android. Change it while it runs.**

  [English](README.md) · [Português](README.pt-BR.md) · [Español](README.es.md)

  [![Build](https://github.com/Samwns/Obsidian-Fault-Script/actions/workflows/build.yml/badge.svg)](https://github.com/Samwns/Obsidian-Fault-Script/actions/workflows/build.yml)
  [![Pages](https://github.com/Samwns/Obsidian-Fault-Script/actions/workflows/pages.yml/badge.svg)](https://samwns.github.io/Obsidian-Fault-Script/docs/)
  [![Release](https://img.shields.io/github/v/release/Samwns/Obsidian-Fault-Script?display_name=tag&sort=semver&filter=v*)](https://github.com/Samwns/Obsidian-Fault-Script/releases/latest)
  [![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
  [![LLVM](https://img.shields.io/badge/backend-LLVM-7c5cff)](docs/COMPILER_ARCHITECTURE.md)
  [![Support on Ko-fi](https://img.shields.io/badge/Ko--fi-Support-FF5E5B?logo=kofi&logoColor=white)](https://ko-fi.com/samwns)

  [**Official Site**](https://samwns.github.io/Obsidian-Fault-Script/docs/)
  · [**Documentation**](https://samwns.github.io/Obsidian-Fault-Script/docs/ref/index.html)
  · [**Downloads**](https://github.com/Samwns/Obsidian-Fault-Script/releases/latest)
  · [**Benchmark**](https://samwns.github.io/Obsidian-Fault-Script/docs/benchmark.html)
  · [**Trademark Policy**](TRADEMARK.md)
  · [**Sponsor / Apoiar**](https://ko-fi.com/samwns)
</div>

<br>

## OFS 3.0: no libc, and ahead of C, C++, Rust, Go and Zig

On Linux, `ofs build` now links **without libc by default**: the program talks straight to the kernel (syscalls through `quartz`, the clock through the vDSO), with OFS's own allocator, `printf`, math library, threads (`clone` + `futex`), DNS and time zones. An empty program is a **~20 KB static binary** with no undefined symbols. Programs that need a system library (`dlopen` of a C library, Wayland, `magma.cast`) switch to libc on their own; `ofs build --relatorio` tells you which path was taken.

Benchmark, same machine (ms, lower is better), against the fastest of C, C++, Rust, Go and Zig in each test:

| test | OFS 3.0 | fastest other |
|---|---|---|
| fib | 3.5 | 13 (g++) |
| loop | 219 | 221 (g++) |
| strings | 11.0 | 28 (Go) |
| sort | 7.0 | 7.2 (C) |
| alloc | 4.6 | 7.1 (Zig) |

[Details and method](docs/en/PERFORMANCE.md)

### Highlights of 3.0

- **No libc by default** on Linux x86-64 and aarch64 (`OFS_LIBC=auto`; also in Termux), with an ELF loader of its own for `dlopen` of libraries that do not depend on libc.
- **Windows without a C runtime** (`--target windows --nolibc`): only `KERNEL32`, `WS2_32` and `BCRYPT`.
- **xenolith**, the bridge to the system: `attach {xenolith:header.h}` reads C headers directly; readers for Linux syscall tables, PE (Windows) and Mach-O / dyld shared cache (macOS).
- **Faster code:** recursion unrolling, range analysis, a pooled heap with an inline path, `nocapture`/`readonly` on parameters.
- **Stricter types:** the backend uses the type checker's annotations everywhere; accessing a field that does not exist is a type error.
- **GPU** (OpenGL ES and Vulkan, 3D, glTF), **Wayland**, smooth **Android**, threads (`plume`, `conduit`, `clasp`), generics, `habit`, `match`, LSP and debugger.

## OFS 2.0: edit native code while it runs

<p align="center">
  <img src="docs/screenshots/refract.gif" width="900" alt="ofs refract: the code is edited and saved on the left; the program on the right keeps running, the counter never restarts">
</p>

*`ofs refract` in a real recording: three saves, three live swaps, and the `passo` counter keeps counting. No restart, no lost state.*

Most native languages make you choose between low-level control and a fast, friendly workflow. OFS gives you both in one program.

### What makes OFS different

- **One language, every surface.** Systems code, UI, web and Android with the same syntax. No heavy runtime: an empty program is a ~20 KB static binary, without libc ([numbers](docs/en/PERFORMANCE.md)).
- **High and low level in the same program.** Take systems-level control where you need it; safety grows in layers with `stratum`/`claim` per file and explicit `fracture`/`abyss` blocks.
- **Interpreted and compiled, same semantics.** That is why the code can change while the program runs (**Fault Refract**, also on a phone), why `ofs run` crystallizes hot code by itself (the `loop` benchmark runs within about 16% of C -O2; [see the benchmark](bench/RESULTADOS.md)), and why you can record a run and travel back in time (`ofs fossil`).
- **Self-hosted.** The compiler is written in OFS itself.
- **One tool.** Build, run, test, format, document and manage packages with `ofs`. No external build tools.

### Highlights of 2.0

- **Live editing** with `ofs refract`: save a file and the changed veins swap in, state preserved. [Guide](docs/en/GETTING_STARTED.md)
- **Crystallization and OSR:** hot veins and running loops become native code in the background. [Performance](docs/en/PERFORMANCE.md)
- **Contracts:** `mineral`, `grain`, `bearing`, `settle` and `ofs assay` catch bad values early. [Reference](docs/en/LANGUAGE_REFERENCE.md)
- **Arena and `geode`:** `bedrock { }` frees what it allocates in one go; closures by value.
- **Gradual safety:** `stratum crust|fault|abyss` per file.
- **`magma.cast`:** load and run OFS at runtime. **`ofs fossil`:** record and travel back in time. **`ofs quarry`:** packages.
- **`quartz`** inline assembly, Rift in the interpreter, and **Android apps built from Windows**.

Full list in the [changelog](docs/en/CHANGELOG.md).

### Get started

```sh
# install from the latest release: https://github.com/Samwns/Obsidian-Fault-Script/releases/latest
ofs run app.ofs        # run it (hot code crystallizes to native on its own)
ofs refract app.ofs    # run it and apply every save live, without restarting
ofs build app.ofs -o app   # compile a native binary
```

<br>

<div align="center">
  <a href="https://ko-fi.com/samwns" target="_blank" rel="noopener noreferrer">
    <img src="https://storage.ko-fi.com/cdn/kofi3.png?v=3" height="36" alt="Apoie no Ko-fi / Support on Ko-fi" />
  </a>
</div>
