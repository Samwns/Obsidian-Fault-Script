# Resultados dos benchmarks

- Data: 2026-11-28
- CPU: AMD Ryzen 5 5600GT with Radeon Graphics (12 threads)
- SO: Linux 7.3.4-202.nobara.fc44.x86_64
- OFS: 2.0.0 (ofs/dist/ofscc + ofs/dist/magma.o do repositório)
- clang: clang version 22.1.8 (Fedora 22.1.8-4.fc44)
- g++: g++ (GCC) 16.2.1 20261029 (Red Hat 16.2.1-3)
- clang++: clang version 22.1.8 (Fedora 22.1.8-4.fc44)
- rustc: rustc 1.99.1 (58cf8f9c3 2026-10-13) (Fedora 1.99.1-2.fc44)
- go: go version go1.27.4 linux/amd64
- zig: zig 0.17.1
- dotnet: dotnet 8.0.132 (NativeAOT)
- python: Python 3.14.10
- Flags: C `clang -O2`; C++ `g++ -O2` e `clang++ -O2`; Rust `rustc -O`; Go `go build` (padrão); Zig `build-exe -OReleaseFast -lc`; C# `dotnet publish -c Release -r linux-x64` (PublishAot=true, NativeAOT); OFS `ofs build` com o compilador do repositório.
- Método: mediana de 3 execuções do tempo de parede (ms); OFS interpretado: 1 execução(ões), limite de 30s; nativos: limite de 300s; limite de 2048 MB de memória (ulimit -v) por processo.
- Processo medido fixado no núcleo 2 (taskset), com a máquina ociosa de resto; espera térmica acima de 85 °C de Tctl.
- Temperatura (Tctl): início 65 °C; esperas térmicas nesta rodada: 3; fim: 91 °C.
- Reproduzir: `bash bench/run.sh`

## Tempo de parede (ms, menor é melhor)

| Benchmark | OFS nativo | OFS interpretado | OFS cristalizado | C -O2 (clang) | C++ -O2 (g++) | C++ -O2 (clang++) | Rust -O | Go (padrão) | Zig ReleaseFast | Python 3 |
|---|---|---|---|---|---|---|---|---|---|---|
| empty | 4 | 43 | 44 | 2 | 3 | 3 | 2 | 3 | 2 | 13 |
| fib | 42 | 5387 | 78 | 23 | 13 | 23 | 23 | 38 | 19 | 890 |
| loop | 406 | 21317 | 319 | 274 | 221 | 274 | 273 | 264 | 267 | 11390 |
| strings | 8 | 557 | 309 | 197 | 189 | 196 | 193 | 30 | 190 | 277 |
| sort | 16 | 997 | 125 | 8 | 9 | 9 | 8 | 9 | 8 | 175 |
| alloc | 16 | 749 | 73 | 8 | 9 | 9 | 9 | 14 | 8 | 149 |

## Tamanho do binário (bytes, programa vazio) e memória máxima (MB)

| Linguagem | Binário vazio | RSS empty | RSS fib | RSS loop | RSS strings | RSS sort | RSS alloc |
|---|---|---|---|---|---|---|---|
| C -O2 (clang) | 12608 | 2.1 | 2.0 | 1.9 | 3.6 | 2.4 | 2.1 |
| C++ -O2 (g++) | 12568 | 3.9 | 4.0 | 3.9 | 5.8 | 4.7 | 3.9 |
| C++ -O2 (clang++) | 12608 | 3.9 | 4.0 | 3.8 | 5.7 | 4.8 | 4.0 |
| Rust -O | 10440296 | 2.2 | 2.1 | 2.0 | 4.1 | 2.8 | 2.1 |
| Go (padrão) | 2346321 | 5.5 | 3.4 | 5.4 | 12.8 | 6.2 | 10.0 |
| Zig ReleaseFast | 134376 | 2.0 | 2.0 | 2.0 | 3.7 | 2.5 | 2.0 |
| Python 3 | n/a (interpretador) | 9.4 | 9.2 | 9.3 | 11.5 | 13.5 | 9.6 |

A linha `empty` da tabela de tempo é o tempo de inicialização (programa que só imprime `ok`).
"memória" = o processo estourou o limite de 2048 MB; "timeout" = passou do limite de tempo; "falha" = saiu com erro sem ser por memória.
