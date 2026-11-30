# Análise de Desempenho do OFS

O trabalho de desempenho se divide entre a vazão do compilador e o tempo de execução do programa gerado. Os pontos mais quentes identificados são:

1. alocação de substrings ao materializar tokens;
2. concatenação repetida de strings na expansão de imports e no escape;
3. tabelas de busca lineares para símbolos, campos, variáveis e strings internadas;
4. chamadas de comprimento repetidas dentro de laços cujas coleções não mudam.

A função `ofs_str_char_at` ainda valida os limites. O lexer agora usa uma leitura interna de byte com comprimento conhecido, só depois de checar `_pos` contra `_len`. Em medições de sete processos feitas em 14/06/2026, a mediana da geração de IR para a carga pequena foi de 8,11 ms para 7,54 ms, e a compilação do `ofscc.ofs` foi de 4.610,40 ms para 3.694,08 ms. Os estágios dois e três do bootstrap emitiram IR idêntico.

## Objetivo

O objetivo da otimização é reduzir custos concretos de execução e compilação do compilador e do runtime sem alterar a semântica da linguagem, sem comprometer a integridade de memória e sem introduzir regressões silenciosas. O tempo total de build deve permanecer competitivo com toolchains nativas equivalentes por eliminação de trabalho redundante, e não por remoção de recursos da linguagem.

---

## Fluxo de Compilação

O pipeline de compilação é estruturado nas seguintes etapas:

```text
Código-fonte OFS
  -> Resolução e expansão de módulos (attach)
  -> Análise léxica (lexer)
  -> Análise sintática (parser)
  -> Verificação de tipos (type checker)
  -> Geração de código intermediário LLVM IR (llvmgen.ofs)
  -> Compilador estático LLVM (llc -filetype=obj)
  -> Linkagem nativa com runtime nativo (ld / ld.lld)
  -> Executável binário nativo (ELF / Mach-O / PE)
```

Cada etapa é mensurada de forma isolada: otimizações no binário final gerado não reduzem necessariamente o tempo do lexer, e melhorias no lexer não alteram o consumo de CPU do programa resultante.

---

## Pontos Críticos e Oportunidades de Otimização

### 1. Leitura de Caracteres no Lexer

A função `ofs_str_char_at` realiza validação de limites usando o comprimento da string. Para chamadas genéricas na biblioteca padrão, essa verificação garante segurança de acesso. No entanto, o lexer interno já mantém o controle estrito de `_pos` em relação a `_len`. O uso da variante `ofs_str_char_at_known` evita varreduras redundantes de comprimento (`strlen`) a cada caractere lido, mantendo a complexidade estritamente linear $O(N)$ no processamento de arquivos-fonte extensos.

### 2. Alocação de Substrings

Durante a tokenização, o lexer extrai fatias de texto para representar identificadores, números e literais. A estratégia otimizada consiste em:
- Armazenar tuplas de posição e comprimento `(início, tamanho)` apontando para o buffer original do arquivo durante a análise sintática.
- Materializar strings na memória heap apenas quando um nó da árvore sintática ou a tabela de símbolos exigir persistência explícita.
- Empregar alocadores baseados em arena por arquivo de compilação, permitindo liberação em lote ao término da unidade de tradução.

### 3. Concatenação de Cadeias de Caracteres

Operações sequenciais de concatenação em loops geram cópias repetidas de prefixos na heap. No gerador de código LLVM, a rotina `cg_emit` grava diretamente no arquivo de saída, contornando a criação intermediária de buffers temporários.

### 4. Tabelas de Símbolos e Consultas de Escopo

Para programas pequenos e médios, listas lineares de símbolos oferecem boa localidade de cache e simplicidade determinística. Para bases de código de grande porte, a utilização de tabelas hash ou estruturas indexadas por escopo reduz o custo assintótico de busca de variáveis e tipos.

---

## Metodologia de Medição

1. Conjunto controlado de testes sintáticos e léxicos com fontes variando entre 10 KB e 1 MB.
2. Isolamento de tempos por fase: frontend (lexer, parser, tipos), emissão de LLVM IR, e linkagem nativa.
3. Medição de métricas reais de sistema via chamadas `wait4`: tempo de usuário (CPU), tempo de sistema e pico de memória residente (RSS).
4. Verificação estrita de integridade via checksum da saída gerada para garantir que nenhuma otimização introduza alterações semânticas.

---

## Desempenho de programas gerados

Os trabalhos se dividem entre vazão do compilador e tempo de execução do programa gerado. Pontos já medidos em 14/06/2026 (mediana de sete processos): a geração de IR da carga pequena foi de 8,11 ms para 7,54 ms, e a compilação do `ofscc.ofs` de 4.610,40 ms para 3.694,08 ms; os estágios dois e três do bootstrap emitiram IR idêntico.

Ordem planejada:

1. reparar e ampliar os testes do lexer self-host;
2. incluir medição detalhada do lexer, do parser, da verificação de tipos e da IR;
3. medir fontes de 10 KB, 100 KB e 1 MB;
4. introduzir fatias de token ou uma arena de compilação;
5. criar um construtor de strings nativo (`strbuf` já existe no stdlib);
6. medir tabelas de símbolos indexadas;
7. avaliar LTO e as flags do LLVM.

### Link e runtime

O runtime distribuído é compilado com `-ffunction-sections` e `-fdata-sections`; o launcher usa `--gc-sections` (ELF), `dead_strip` (Mach-O) e `OPT:REF` (PE/COFF), assim funções de runtime não usadas não permanecem em cada aplicação. Na carga de 14/06/2026 isso reduziu o executável de 28.224 para 16.056 bytes sem mudar o checksum.

O launcher guarda em cache os caminhos do CRT e os binários `llc` e `ld`, em vez de sondar o sistema de arquivos a cada compilação; o build mediano do mesmo caso caiu de 320,81 ms para 208,78 ms na máquina medida. São melhorias do pipeline de distribuição: não mudam sintaxe, verificação de tipos nem a semântica dos programas.

## Benchmarks de execução (medidos)

Programas equivalentes em OFS, Rust e Python (e C, referência local) em [`bench/`](../bench/). Para reproduzir: `bash bench/run.sh` (mede o compilador do repositório, `ofs/dist`, e gera [`bench/RESULTADOS.md`](../bench/RESULTADOS.md)). Medido em 2026-11-17 em AMD Ryzen 5 5600GT, OFS 1.0.169, mediana de 3 execuções (interpretado: 1 execução, limite de 60 s), limite de 2.048 MB de memória por processo, tempo de parede em ms. A coluna "cristalizado" é o `ofs run` com a cristalização automática ligada (o padrão); "interpretado" é o `ofs run` com `OFS_CRYSTALLIZE=0`:

| Benchmark | OFS nativo | OFS interpretado | OFS cristalizado | C -O2 | Rust | Python |
|---|---|---|---|---|---|---|
| empty (inicialização) | 4 | 43 | 43 | 2 | 2 | 13 |
| fib (n=35) | 43 | 6.435 | 79 | 23 | 24 | 897 |
| loop (10^8) | 404 | 18.295 | 318 | 273 | 273 | 11.664 |
| strings (1 MB) | 16 | 601 | 299 | 196 | 197 | 279 |
| sort (100 mil) | 16 | 989 | 123 | 7 | 8 | 172 |
| alloc (1 milhão) | 18 | 838 | 70 | 7 | 9 | 152 |

Memória máxima (RSS, MB) e binário vazio:

| Linguagem | Binário vazio (bytes) | vazio | fib | loop | strings | sort | alloc |
|---|---|---|---|---|---|---|---|
| OFS | 37.656 | 5,0 | 5,4 | 5,3 | 5,6 | 6,4 | 4,9 |
| C | 12.568 | 2,0 | 1,9 | 1,9 | 3,4 | 2,3 | 2,0 |
| Rust | 10.440.304 | 2,1 | 2,0 | 2,0 | 4,1 | 2,8 | 1,9 |
| Python | n/a (interpretador) | 9,5 | 9,5 | 9,5 | 11,7 | 13,3 | 9,5 |

Todas as saídas do modo interpretado conferem com as do nativo. A cristalização ajuda onde há veins quentes chamadas muitas vezes (`fib`: 6.435 para 79 ms; `sort`: 989 para 123 ms) e, com a OSR (troca de um laço já em execução por código nativo, ver [COMPILED_LANGUAGE.md](COMPILED_LANGUAGE.md)), também dentro de um único laço longo: `loop` 18.295 para 318 ms (mais rápido que o nativo AOT, 404 ms), `alloc` 838 para 70 ms, `strings` 601 para 299 ms.

Histórico: antes da otimização de memória "A6", `strings` gastava 223 ms e 520 MB, `alloc` 116 ms e 97 MB, `sort` 86 ms, e `ofs run` estourava o limite de 2.048 MB em tudo, exceto no programa vazio. Uma rodada ainda mais antiga mediu por engano um compilador instalado e velho, o que gerou um `strings` de 10.404 ms; isso não vale para o compilador do repositório.

Leitura honesta (máquina: AMD Ryzen 5 5600GT, Linux, OFS 1.0.169, medido em 17/11/2026):

- O OFS nativo **ainda perde para C e Rust em testes de cálculo e alocação**: cerca de 1,5x em `loop`, 1,8x em `fib`, 2,3x em `sort` e 2,4x em `alloc`.
- **`strings` é um caso especial e não uma comparação com um C otimizado.** A referência em C (`bench/c/strings.c`) faz `malloc` + `memcpy` a cada concatenação, copiando tudo (O(n²)), e era isso que o OFS fazia (223 ms, 520 MB). Agora o OFS cresce a string no lugar (`realloc`) quando o compilador prova, por análise de escape por função, que o valor antigo não é visto por mais ninguém; aliases como `t = s` continuam corretos. Por isso o OFS (16 ms, 5,6 MB) passa o C (200 ms, 3,4 MB) nesse teste, cerca de 12x. Um C com buffer que cresce faria o mesmo; o stdlib tem `strbuf` para quem quer esse controle explícito.
- `alloc` caiu de 116 ms / 97 MB para 17 ms / 4,9 MB (C: 7 ms): arrays locais são liberados no fim do escopo e a alocação é inline. `sort` caiu de 86 para 16 ms (C: 7 ms): `a[i]` e `a[i] = v` são inline no código gerado.
- Ganha de Python em `fib` (22x), `loop` (27x), `strings` (17x), `sort` (11x) e `alloc` (9x).
- Inicialização de 3 ms (Python: 13 ms) e binário vazio de 37.656 bytes (Rust: cerca de 10 MB). A memória base é maior que a de C: 5,0 MB contra 2,0 MB.
- O modo interpretado (`ofs run`) agora roda todos os benchmarks dentro do limite de memória (o vazamento de cerca de 3 KB por chamada foi corrigido; o interpretador foi reescrito com registradores e tabelas da AST). Continua bem mais lento que o nativo e, em geral, que Python: 7,2x mais lento em `fib`, 1,7x em `loop`, 2,2x em `strings`, 5,7x em `sort` e 5,3x em `alloc` (com a cristalização ligada, `fib` fica 12x mais rápido que o Python). Use `ofs run` para scripts e desenvolvimento; use `ofs build` para desempenho.
- Compilar o próprio compilador (self-host) caiu de 197 MB para 45 MB de RAM.
- O `ofs run` com cristalização e OSR (o padrão) chega à mesma ordem do nativo depois do aquecimento: `fib` 79 ms (nativo 43), `sort` 123 ms (16), `alloc` 70 ms (18), e o `loop` fica **mais rápido que o nativo AOT** (318 × 404 ms), porque o laço quente é recompilado em `-O2` com o estado real.

Para reproduzir: `bash bench/run.sh`. Os números completos ficam em [`bench/RESULTADOS.md`](../bench/RESULTADOS.md).

### Otimização do IR (seção 5 do roadmap): OFS × C

Medido em 29/11/2026 com `taskset -c 2`, mediana de 5 execuções, na mesma rodada, com `ofs build` do compilador da árvore de trabalho (`OFS_OPT=2`, runtime `magma` em `-O2`). C é `clang -O2`. A coluna "antes" é a linha de base da mesma rodada, com o compilador antes desta etapa.

| Teste | OFS antes (ms) | OFS agora (ms) | C -O2 (ms) | OFS / C |
|---|---|---|---|---|
| fib | 21,7 | 21,9 | 22,1 | 0,99 |
| loop | 272,0 | 272,2 | 272,3 | 1,00 |
| strings | 11,2 | 11,2 | 186,7 | 0,06 |
| sort | 10,4 | 9,0 | 7,1 | 1,27 |
| alloc | 11,2 | 8,1 | 7,4 | 1,09 |

Sequência medida (mesma máquina, mediana de 5; cada linha parte da anterior):

- invariante do `elem_size` (`!invariant.load` na palavra 3 do cabeçalho, que só `ofs_array_new` grava): `sort` 10,4 → 9,1 ms;
- alocação inline de `[...]` com `calloc` direto, sem a chamada a `ofs_alloc` (a arena do `bedrock` continua por `ofs_alloc`): `alloc` 11,2 → 10,4 ms;
- liberação inline de arrays (`free` direto quando o ponteiro não é o cache de texto e não há arena): `alloc` 10,4 → 10,2 ms;
- `malloc` em vez de `calloc`, gravando só o cabeçalho (os elementos além do `len` não são lidos antes de escritos; o `calloc` da glibc não usa o `tcache`): `alloc` 10,2 → 7,7 ms;
- zeragem dos dados do literal por `memset` de tamanho fixo (para `ofs_array_data` continuar lendo zeros): 7,7 → 7,9 ms. Rodada final: 8,1 ms.

Rejeitados nesta etapa: `malloc` + `memset` dentro de `ofs_alloc` no runtime (`alloc` 12,7 ms, pior que o `calloc`); `xen_alloc`/`xen_free` no lugar de `malloc`/`free` (9,9 ms contra 7,8 ms no laboratório); desdobramento de laço com `-unswitch-threshold` (sem ganho em `sort`).

Leitura: `fib`, `loop` e `strings` empatam ou passam o C. `alloc` ficou a 1,09x. `sort` ficou em 1,27x: a meta de 1,1x **não** foi atingida. O que restava era o LICM bloqueado pelas chamadas do caminho lento (`ofs_array_get`/`ofs_array_set`, que podem escrever memória), que recarregavam `len` e `data` a cada iteração. Desdobrar o laço (`-mllvm -unswitch-threshold`) não mudou nada. Isso foi resolvido na terceira etapa, abaixo.

- **Tempo de compilação** (`ofs build` de `ofs/examples/vitrine/vitrine.ofs`, mediana de 5): `OFS_OPT=0` (`--debug`) 126 ms antes e 129 ms agora; `OFS_OPT=2` (padrão) 154 ms antes e 154 ms agora. O IR do alocador inline cresce cerca de 3% (o Moon, por exemplo, de 240 mil para 248 mil linhas).
- **Cobertura do `-O2` nos testes:** `tests/parity/run.sh` e `ofs/tests/regress/run.sh` compilam o nativo com `OFS_TEST_OPT` (padrão `2`, igual ao `ofs build`; `OFS_TEST_OPT=0` volta ao `-O0`). Com clang 15 ou mais novo, o IR sai com `OFSCC_LAA_GUARD=0`, como no launcher. O runtime desses testes também sai em `-O2`. Com `-O2` a paridade ficou em 0 difere, 0 só nativo e 0 só interpretado, e a regress passa tanto em `-O2` quanto em `-O0`.
- **Flags:** `OFS_OPT=0|1|2|3|s` (padrão `2`); `ofs build --debug` é `OFS_OPT=0`. Detalhes em [TOOLS.md](TOOLS.md). `OFS_TEST_OPT` vale só para os scripts de teste.
- **O que o IR ganhou (acumulado):** TBAA nos acessos a array; caminhos de erro de array (`ofs_array_nil`, `ofs_array_oob`) marcados como `noreturn`; checagem de divisão com `select` e máscara de shift só quando a contagem não é constante; `elem_size` invariante; alocação e liberação inline de arrays nos alvos com libc (fora de `-none`); `OFSCC_LAA_GUARD=0` com `OFS_OPT>0` e clang 15 ou mais novo; ligação com `--as-needed`; runtime em `-O2`.
- **Ainda não feito:** PGO (anotado em [PENDENCIAS](../plans/pendente/PENDENCIAS_ATUALIZACAO_2026-11-28.md)). `noalias` nos parâmetros foi medido e não deu ganho; `readonly` foi aplicado depois (ver abaixo). LTO não foi adotado: o alocador inline deu o ganho sem ele.

#### Terceira etapa: laço do `sort` (medido em 29/11/2026)

Mesma máquina e método (`taskset -c 2`, mediana de 5, mesma rodada; `ofs build` com `OFS_OPT=2` e runtime `magma` em `-O2`; C é `clang -O2`). "Antes" é o compilador da etapa anterior:

| Teste | OFS antes (ms) | OFS agora (ms) | C -O2 (ms) | OFS / C |
|---|---|---|---|---|
| fib | 22,0 | 21,9 | 21,9 | 1,00 |
| loop | 272,5 | 272,0 | 272,3 | 1,00 |
| strings | 11,1 | 11,1 | 185,2 | 0,06 |
| sort | 9,1 | 7,5 | 7,0 | 1,08 |
| alloc | 7,9 | 7,9 | 7,2 | 1,09 |

Meta da seção 5 (até 1,1x do C) atingida em `sort` e `alloc`. Ganho de cada mudança:

- **Caminho lento sem chamada.** Para `a[i]` e `a[i] = v` com `elem_size` diferente de 8, o endereço é `data + i * elem_size` em linha, e a gravação do `set` é uma cópia de bytes em linha, em vez de `ofs_array_get`/`ofs_array_set`. As chamadas, que podem escrever memória, impediam o LICM de içar `len` e `data`. Medido: `sort` 9,25 → 8,73 ms. Nesse ponto o LLVM transformou a cópia em `memcpy`, que também bloqueia o LICM.
- **Bytes da cópia `volatile`.** Impede que o LLVM transforme o laço de bytes em `memcpy` (uma chamada sem TBAA dentro do laço bloqueia o LICM de novo). Medido em duas rodadas: `sort` 8,73 → 7,55 ms e 8,84-9,07 → 7,53-7,57 ms. É um caminho raro (`elem_size` diferente de 8), sem efeito observável.
- **`may_throw`:** já existia (ponto fixo por vein; nomes do runtime ficam de fora). Só gera checagem em programa com `throw` ou `plume`; os benchmarks não têm, e o IR deles não tem nenhum `__ofs_err_pending`. Ganho nos benchmarks: 0.
- **`fastcc` e `internal` nas veins:** testados à mão no IR de `fib` e `sort`: `fib` 21,7 → 21,7 ms e `sort` 7,7 → 7,6 ms (dentro do ruído). **Rejeitado**: muda a convenção de chamada de toda vein, com risco para `refract`, `quartz` e `magma.cast`, sem ganho que justifique.
- **`noalias`/`readonly` nos parâmetros: medido, sem ganho.** (Em 30/11 o `readonly` passou a ser emitido; ver a seção seguinte.) Micro-benchmark: uma `vein` que só lê um `Array<stone>` de 1 milhão de elementos, 200 vezes (`soma`). Com `noalias nocapture readonly` no cabeçalho do array, o assembly de `soma` sai **idêntico** ao sem os atributos (o laço lê os elementos pelo ponteiro de dados, e as variáveis locais já viram registradores; não há escrita na memória do array). Medianas de 5 execuções com `taskset -c 2`: 61 a 66 ms sem os atributos, 60 a 61 ms com eles, ou seja, ruído. Por isso o compilador não emitia `noalias` (o `readonly` veio depois): provar `noalias` exige análise de alias (um cabeçalho pode ser alcançado por outro nome, como um global), e o ganho medido é zero.

Custo: o IR do Moon (`app_oal.ofs`) passou de 248 mil para 257 mil linhas (+3,8%), pelo caminho lento em linha. `ofs build` do vitrine: `OFS_OPT=0` 127 → 128 ms; `OFS_OPT=2` 156 → 154 ms. O IR do Migmatite (`kernel/main.ofs`) ficou idêntico.

Testes novos (`ofs/tests/regress/`): `arr_esz_slow` (`elem_size` 1, nos dois modos e com `-O2`), `arr_oob_hot_loop` e `arr_oob_esz_hot_loop` (índice que sai do limite no meio de um laço quente: mensagem no stderr, rc 1 e só o que veio antes do erro no stdout, nos dois modos).

### X2 (xenolith nativo): o que o runtime ganhou e o que não ganhou

Medido em 28/11/2026, na mesma máquina, com `taskset -c 2`, mediana de 5 execuções, `ofs build` do compilador da árvore de trabalho (naquela data o runtime `magma` de Linux ainda estava em `-O0`; desde a seção 5 ele sai em `-O2`). `bench/RESULTADOS.md` não foi alterado.

| Teste | OFS nativo antes | OFS nativo depois | C -O2 |
|---|---|---|---|
| fib | 42 | 40 | 22 |
| loop | 407 | 403 | 276 |
| sort | 16 | 15 | 7 |
| alloc | 16 | 16 | 7 |
| strings | 18 | 19 | 191 |

Nenhuma função do runtime foi trocada: as versões em OFS do módulo `xenolith` foram medidas e perderam, então o runtime segue na libc. Os experimentos (todos com a mesma saída do programa):

| Experimento | Resultado |
|---|---|
| `ofs_alloc`/`ofs_free`/`ofs_realloc` no alocador próprio (`xen_alloc`) | alloc de 16 para 34 ms |
| só `ofs_free`/`ofs_realloc` passando por `xen_free`/`xen_realloc` (com `ofs_alloc` na libc) | alloc de 16 para 21 ms |
| magma em `-O2` (só diagnóstico): `calloc`/`free` contra `xen_alloc` | alloc de 14 contra 16 ms |
| `ofs_str_len` por `xen_strlen` e cópia do concat por `xen_memcpy` | strings de 18 para 106 ms |

Leitura: com o runtime de Linux em `-O0`, cada passo do código escrito em OFS vira várias cargas e gravações na pilha, e por isso as rotinas próprias ficam de 2 a 6 vezes mais lentas que a libc, que tem `memcpy` e `strlen` vetorizados e caches por thread no `malloc`. A distância para o C em `fib`, `loop`, `sort` e `alloc` está no código gerado (IR mais limpo, `fastcc`, `-O2` com o magma, itens da seção 5 do roadmap), não no runtime. `strings` já supera o C porque o OFS faz o crescimento no lugar (veja acima).

## Via direta do `xen_sys` (L1): syscall contra libc

Medição do L1 no Linux x86-64 (`taskset -c 2`, mediana de 5 execuções). A meta da seção 6 é a via OFS empatar ou ganhar.

| Função | libc | direta (syscall) | Resultado |
|---|---|---|---|
| `getpid`, 1 milhão de chamadas | 262,5 ms (262 ns/chamada) | 257,2 ms (257 ns/chamada) | empata (−2 %) |
| leitura de 50 MB em blocos de 64 KB | 4,64 ms | 4,34 ms | empata (arquivo no cache de páginas) |
| `clock_gettime` (`xen_now_ns`), 1 milhão | 24,9 ms (25 ns/chamada, vDSO) | 336,3 ms (336 ns/chamada) | perde (cerca de 13 vezes) |

O relógio continua na libc: a syscall sem o vDSO perde para a função da libc, que lê a hora na página compartilhada do kernel. A Metamorfose só troca uma função quando a direta empata ou ganha, então o relógio não é trocado. Para trocar sem perder, usa-se o vDSO (seção seguinte).

## Via do vDSO (L1b): relógio sem libc

O `clock_gettime` da via direta lê o vDSO do Linux: o endereço vem do `AT_SYSINFO_EHDR` do auxv (lido de `/proc/self/auxv`), o ELF da imagem é lido em OFS pelo `xen_vdso.ofs` (program headers, `DT_HASH`/`DT_GNU_HASH`, `DT_SYMTAB`, `DT_STRTAB`, `DT_VERSYM`) e a função é chamada por ponteiro (`fault_call`). O símbolo é `__vdso_clock_gettime` no x86-64 e `__kernel_clock_gettime` no aarch64 (e no Android). Sem vDSO, a syscall entra no lugar. Medição (mediana de 5, 1 milhão de chamadas de `_sd_clock_ns`, em ns por chamada):

| Máquina | libc | direta (vDSO) | Resultado |
|---|---|---|---|
| Linux x86-64 (`taskset -c 2`) | 22,7 ms (23 ns/chamada) | 20,7 ms (21 ns/chamada) | ganha (−9 %) |
| Android aarch64, moto g(8) (sem `taskset`, indicativo) | 535,9 ms (536 ns/chamada) | 515,4 ms (515 ns/chamada) | ganha (−4 %) |
| direta sem vDSO (syscall, medida do L1) | 24,9 ms | 336 ms | perde (cerca de 13 vezes) |

A reserva funciona: com `OFS_VDSO=off` o relógio volta para a syscall e a saída é a mesma. A sombra compara o vDSO com a libc (32 comparações, nenhuma divergência, no x86-64, no qemu aarch64 e no moto g(8)). Teste: `ofs/tests/vdso`. O `_sd_clock_ns` é o mesmo nas duas medições (aloca 16 bytes e libera a cada chamada), então a diferença é só a via do relógio.

## Recursão desenrolada (29/11)

Funções pequenas (até 200 linhas de IR) com recursão direta saem com 2 cópias internas em cadeia (`nome.ur1`, `nome.ur2`); o LLVM não inlina recursão, mas inlina a cadeia. fib: 19,6 → ~4 ms (g++ 13,6, C 22,9 na mesma sessão). `OFSCC_UNROLL=0` desliga; 3 cópias ficou pior; com teto de 1000 linhas o sort piorou (8,4 → 9,0 ms). Sem ganho medido: `internal`/`dso_local`/`nounwind`/`memory(none)` no fib. Falta para a meta: loop (o `%` com sinal custa ~50 ms contra o g++; `urem` empata), sort (push e partição) e alloc (LTO opcional dá ~4 ms).

## Faixa não negativa e acesso a `Array<stone>` (29/11)

Mesma sessão, `taskset -c 2`, mediana de 5 (ms). "Antes" é o compilador sem estas duas mudanças (`rb_base`); "agora" é o compilador do repositório com elas. Cada linguagem é compilada com `-O2` como em `bench/run.sh`:

| Teste | OFS antes | OFS agora | C -O2 | g++ -O2 | clang++ -O2 | Rust | Zig | Go |
|---|---|---|---|---|---|---|---|---|
| fib | 4,18 | 4,12 | 23,06 | 13,89 | 23,84 | 22,91 | 19,50 | 38,79 |
| loop | 275,79 | 220,90 | 275,21 | 221,83 | 275,85 | 275,01 | 268,66 | 265,73 |
| strings | 12,34 | 12,29 | 192,37 | 191,22 | 190,49 | 188,33 | 188,91 | 30,37 |
| sort | 8,33 | 8,11 | 7,63 | 7,97 | 8,11 | 7,71 | 7,79 | 8,76 |
| alloc | 8,53 | 8,60 | 7,91 | 8,59 | 8,64 | 9,22 | 7,52 | 15,34 |

- **Faixa não negativa (`loop`).** O `%` com sinal (`srem`) custava ~50 ms a mais que o `urem` no laço `s = (s + i*i) % 1000000007`. Agora o llvmgen prova, por função, um invariante em `[0, B]` para variáveis locais `stone`: toda escrita (e a inicialização) cai em `[0, B]`, com `+`, `*`, `%` e `/` contabilizados sem estouro (teto 2^62). As fontes de limite são: literais, `const` com literal, `x % D` (B = D-1) e o contador `while (x < K)` (ou `cycle (...; x < K; x++)`) cujo único incremento está no topo do corpo (B = K). Com dividendo provadamente ≥ 0 e divisor literal (ou `const`) ≥ 1, `%` e `/` viram `urem` e `udiv`, sem a guarda de zero e sem o caso -1. Um divisor variável continua com o caminho antigo. Qualquer conta que pode estourar fica desconhecida e o `%` continua `srem`. Funções com `match`, `lambda` ou `quartz` ficam de fora; `refract` e `magma.cast` desligam a análise, e `OFSCC_RANGE=0` a desliga em qualquer caso. A semântica não muda: estouro dá a volta, `INT_MIN / -1` e `% -1` seguem iguais, e a divisão por zero continua com o erro. Teste: `ofs/tests/regress/range_urem.ofs` (contador que começa negativo, decremento, produto que estoura, acumulador com valor negativo, contador alterado no corpo, nome sombreado, parâmetro, `%=`, `cycle`), comparado com o interpretador.
- **Acesso a `Array<stone>` sem desvio de `elem_size` (`sort`).** Um `Array<stone>` sempre tem `elem_size` 8: só `ofs_array_new(cap, 8)` cria esses arrays no código gerado, e `matrix.create` devolve ponteiro cru, não `Array`. O llvmgen, com o tipo estático exato `Array<stone>`, deixa de testar `elem_size` e de gerar o caminho lento (laço de bytes) em `a[i]` e `a[i] = v`. Com o caminho lento dentro do laço, o LLVM não tirava `len` e `data` do laço. Os caminhos lentos restantes do `sort` caíram de 48 para 3. Medido intercalado (9 execuções): 8,47 → 7,82 ms, e o C no mesmo intervalo ficou em 7,33 ms.
- **Ainda não atingido:** `sort` (8,11 contra 7,63 do C) e `alloc` (8,60 contra 7,52 do Zig). No `sort`, o que sobra são as checagens de limite do `a[i]` e a recarga do cabeçalho no laço da partição. Um experimento que tirou a checagem de `elem_size` do `push` não ganhou nada, e tirar as chamadas de erro (`ofs_array_oob`, `ofs_array_nil`) do laço também não (dentro do ruído). No `alloc`, o caminho de liberação faz três testes de TLS (cache de texto, arena), e o `malloc` de 64 bytes do cabeçalho fica um pouco acima do de 16 bytes do C. O `OFS_LTO=1` continua mais rápido no `alloc` (~4 ms), mas é opcional.
- **Tempo de compilação:** não medido de novo nesta etapa; a análise é linear por função sobre a AST.

## Pool do heap e alocação inline (perf3)

Mesma sessão, `taskset -c 2`, mediana de 5 (ms). "Antes" é o compilador e o runtime sem esta etapa; "agora" é o do repositório. Cada linguagem é compilada com `-O2`, como em `bench/run.sh`:

| Teste | OFS antes | OFS agora | C -O2 | g++ -O2 | Rust | Zig | Go |
|---|---|---|---|---|---|---|---|
| fib | 4,13 | 3,83 | 23,11 | 13,28 | 23,23 | 19,64 | 39,69 |
| loop | 230,48 | 227,35 | 284,34 | 227,36 | 282,30 | 276,23 | 276,60 |
| strings | 11,87 | 11,55 | 190,20 | 192,22 | 190,22 | 190,29 | 28,68 |
| sort | 7,84 | 7,75 | 7,16 | 7,78 | 7,64 | 7,35 | 8,48 |
| alloc | 8,31 | 6,09 | 7,63 | 8,48 | 9,28 | 7,05 | 15,31 |

Com isso, `alloc` passa a ser o mais rápido do grupo (6,09 contra 7,05 do Zig) e `loop` empata com o g++ (227 ms). `sort` continua atrás: 7,75 contra 7,16 do C, cerca de 8 %, nesta sessão e nas medições anteriores (entre 6 e 8 %).

- **Causa do `alloc`.** Cada `forge a: Array<stone> = []` do laço fazia um `malloc` inline e um `free` direto na libc (ou um `calloc` em `ofs_array_new`). O par `malloc`/`free` de 64 bytes custa ~5,5 ns na glibc; uma lista livre por classe custa ~1,4 ns no mesmo teste.
- **Pool do heap (`reservoir.ofs`).** Todo bloco fora de arena tem um cabeçalho de 16 bytes antes do ponteiro: a classe (1 a 16, de 16 em 16 bytes até 256; 0 para bloco grande) e uma marca. Blocos pequenos voltam para uma lista livre por classe, `thread_local` (a mesma ideia do `xen_alloc`, sem contenção entre threads). A lista tem teto de 4096 blocos por thread; acima dele o bloco volta para a libc. Cada bloco é um `malloc` próprio, então `free(ptr - 16)` é sempre válido. Blocos entregues são zerados, como o `calloc` que substituem. Ponteiro sem a marca (criado pela libc) segue para `free`/`realloc` como antes.
- **Caminho inline.** Quando o tamanho é constante e até 256 bytes, o llvmgen emite no próprio código gerado o pop/push da lista (`emit_alloc_inline`, `emit_free_inline`). O módulo tem a sua lista interna (`__ofs_plm_heads`), então o código gerado não depende de símbolo novo do runtime: o `--nolibc` continua ligando com o `magma_nolibc.o` sem mudança. O caminho inline só age sem arena de `bedrock`, sem threads (`__ofs_gen_cell` nulo) e fora do cache de texto; qualquer outro caso chama `ofs_alloc`/`ofs_free`. Os alvos `-none` (sem libc) não mudam.
- **Bootstrap.** O código gerado pelo compilador antigo chama `free` direto em blocos do pool, o que a libc não aceita. O `fullbuild` de transição liga o estágio 1 ao runtime do dist e gera o runtime novo com o estágio 1; os estágios seguintes usam esse runtime. O fixpoint (s2 = s3 e magma) continua exato.
- **`sort`.** O que sobra no laço da partição são as checagens de limite de `a[i]` e `a[s]` e a recarga do cabeçalho, que o LLVM já tira do laço. Medido com o IR de `bench/ofs/sort.ofs` ligado normalmente e sem essas checagens (só para medir): ~1,5 %, dentro do ruído. Não há prova de faixa para o `while (i < hi)` desse teste, porque `hi` não é o `len` do array; uma análise que provasse o limite para ele exigiria versionar o laço, e o ganho medido não justifica. A barreira de alias (`OFSCC_LAA_GUARD`) já sai com clang ≥ 15 pelo launcher. Nenhuma mudança no `sort` foi mantida.
- **Testes.** `ofs/tests/regress/pool_alloc.ofs` (tamanhos nas bordas das classes, bloco reusado que sai zerado, crescimento de 4 a 4096 elementos cruzando 256 bytes, alias, textos que nascem e morrem, array de textos) e `ofs/tests/regress/pool_threads.ofs` (quatro plumes com churn de arrays e strings; a soma não depende do escalonamento). Ambos comparados com o interpretador.

## Sort: crescimento do array por realloc (30/11)

O laço de partição do OFS sai quase igual ao do C em assembly (dados e tamanho em registradores; sem a checagem de limite: 7,50 × 7,47 ms; `OFS_ALIGN` 0/4/6 sem efeito). A diferença estava no `push` de 100 mil elementos (OFS 2,85 × C 2,27 ms): crescer por alocar + copiar + liberar custa ~0,5 ms; por `realloc`, ~0,15. Agora o `ofs_array_push` usa `ofs_realloc` no bloco do heap: sort 8,0 → 7,7 ms (C 7,2 na mesma sessão).

## Sem libc (L2/L4): `ofs build --nolibc`

Mediana de 5, `taskset -c 2`, mesma sessão (ms):

| Teste | padrão (libc) | `--nolibc` |
|---|---|---|
| empty | 2,32 | 2,08 |
| fib | 19,80 | 19,40 |
| loop | 279,85 | 280,35 |
| strings | 12,34 | 13,16 |
| sort | 8,43 | 8,41 |
| alloc | 8,73 | 8,28 |

Lote 4 (29/11), mediana de 5, `taskset -c 2`, mesma sessão (ms, média de duas rodadas):

| Teste | padrão (libc) | `--nolibc` |
|---|---|---|
| empty | 2,3 | 2,0 |
| fib | 3,95 | 3,75 |
| loop | 272,9 | 272,4 |
| strings | 11,9 | 12,1 |
| sort | 8,1 | 7,9 |
| alloc | 8,4 | 6,7 |

Hello world: 87.232 bytes (padrão, dinâmico) × 20.048 bytes (`--nolibc`, estático, `--gc-sections`). A meta do alloc (≤ 7,2 ms) foi atingida na época (medição antes do caminho inline do perf3; hoje o `alloc` sem libc é 10,2 ms contra 4,9 da libc, ver a seção seguinte): o `--nolibc` tem listas livres por classe no caminho sem threads (sem chamadas extras), `memcpy` com cópias de 1 a 32 bytes e o `free` embutido no `ofs_free`. Ficou ~1,5% atrás em `strings` (12,1 × 11,9). Com `OFS_LTO=1` (programa + runtime num módulo) o alloc cai de ~8 para ~4 ms.

## Escolha da via sem libc (L7): `OFS_LIBC=auto` (opt-in)

Mediana de 5 execuções (ms, `taskset -c 2`), saída conferida com `bench/expected`; cada coluna é um `ofs build`: `OFS_LIBC=auto` (sem libc) e a via padrão, com libc:

| Teste | `OFS_LIBC=auto` (sem libc) | padrão (libc) |
|---|---|---|
| fib | 3,32 | 3,72 |
| loop | 223,7 | 225,5 |
| strings | 11,2 | 11,7 |
| sort | 7,79 | 7,58 |
| alloc | 4,61 | 5,07 |

Com 41 execuções intercaladas e quartis: loop empata (−0,2%); fib, strings e alloc ficam à frente (fib −11%, alloc −8%, strings −3%). **sort continua 1 a 3% atrás** (+1,0% por quartis; +2,8% na mediana de 5 da tabela; antes da última rodada, +1 a +1,5%), o que não cabe no empate; por isso o padrão continua com libc e `OFS_LIBC=auto` é opt-in. A causa do `alloc` era o cabeçalho: o caminho inline do llvmgen só reconhece o cabeçalho do pool da libc (classe em −16, marca `5712344846200426316` em −8), e o runtime sem libc punha `[capacidade, marca]`. Agora usa o mesmo formato (os blocos grandes continuam `[tamanho, NL_BIG]`). Em `strings` o custo estava no `strlen` de `ofs_str_concat`, que varre a string inteira a cada concatenação: o `strlen` sem libc ganhou um caminho AVX2 (blocos alinhados de 32 bytes, 128 por passo, com o alinhamento de 128 antes do laço), escolhido uma vez na entrada por `cpuid`/`xgetbv`, e SSE2 como reserva. O `memcpy` entre 33 bytes e 4 MiB passou de `rep movsb` para um laço SSE2 de 64 bytes por passo (esta CPU copia mais rápido assim). `calloc` de blocos grandes reaproveitados zera só os bytes pedidos.

**30/11, padrão:** com o `push` crescendo por `realloc` também no runtime sem libc (`nolibc/matrix.ofs`), a via sem libc passou a ganhar nos 5 (3 rodadas, mediana de 5; última rodada):

| Teste | sem libc (padrão) | `OFS_LIBC=on` |
|---|---|---|
| fib | 3,49 | 3,76 |
| loop | 218,8 | 219,8 |
| strings | 10,99 | 11,43 |
| sort | 6,99 | 7,35 |
| alloc | 4,56 | 4,98 |

Por isso `OFS_LIBC=auto` virou o padrão no Linux x86-64/aarch64 (fora do Termux).

## Consistência entre `ofs run` e `ofs build`

O interpretador e o gerador LLVM compartilham lexer, parser e verificador de tipos, e o `ofs run` aceita `extern`/`rift vein` (pelo Rift) e ponteiros reais. A regra é a mesma nos dois modos: uma diferença de saída é um bug ou uma limitação documentada. Confira com `ofs twin` e com `bash tests/parity/run.sh` (veja a [matriz de paridade](COMPILED_LANGUAGE.md)); em caso de dúvida, `ofs build` é a referência.

## IR: `nocapture` nos parâmetros e F3 parcial (30/11)

- **`nocapture`.** O llvmgen marca `nocapture` em todo parâmetro ponteiro (`obsidian`, `Array`, monolith e `*T`) que a análise de escape prova não escapar: não é guardado, não é devolvido e não vai para chamada desconhecida. Para funções do próprio módulo a prova usa um ponto fixo otimista (começa com "nenhum parâmetro escapa", retira fatos até estabilizar; se não convergir em 64 passadas, cai na análise pessimista). Assim a recursão que só repassa o ponteiro (`soma`, `zera`, o `quick` do `sort`) também é provada. As máscaras que decidem a alocação na pilha não mudam. Desligar: `OFSCC_NOALIAS=0`.
- **`noalias` não foi aplicado.** Em OFS, `f(a, a)` com dois `Array` é válido e não há análise de alias que prove o contrário; `noalias` ali seria miscompilação.
- **`readonly` foi aplicado em 30/11** (com análise de efeitos de escrita; ver a seção seguinte).
- **`nounwind` não foi aplicado.** O OFS não gera `invoke`, `landingpad` nem `personality`, e `tremor`/`catch` é um salto, não um desenrolamento. O LLVM 22 já infere `nounwind` onde é provável (5 ocorrências no `-O2` dos benchmarks); acrescentar a todos os `define` não mudaria nada medido.
- **Por que `nocapture` e não `captures(none)`.** O clang 22 aceita os dois e converte `nocapture` em `captures(none)` ao ler o IR (`llvm-as | llvm-dis`). `nocapture` é a forma que LLVM mais antigos (e o NDK) também leem.
- **Medição** (`bench/ofs`, `bench_ofs.sh`, mediana de 5 execuções por rodada, µs de parede com `taskset`, duas rodadas intercaladas, `OFS_LIBC=on`, ms):

| bench | base (rodada 1 / 2) | nocapture (rodada 1 / 2) |
|---|---|---|
| fib | 4,18 / 4,59 | 4,42 / 4,45 |
| loop | 224,9 / 227,5 | 228,0 / 222,0 |
| sort | 8,42 / 8,31 | 8,74 / 8,15 |
| alloc | 7,72 / 5,89 | 6,11 / 5,41 |
| strings | 15,05 / 12,70 | 12,79 / 12,02 |

  Nenhum ganho mensurável, e nenhuma piora acima do ruído (a variação entre rodadas é de até 3 ms em `loop` e `strings`). O IR confirma que o atributo entra no `sort` (`quick`); fib e loop não têm ponteiro, então não podiam mudar. Mantido porque não piora e é base para análises futuras; não é uma melhoria de desempenho medida.
- **Testes.** `ofs/tests/regress/nocapture_params.ofs`: parâmetros que não escapam (leitura, escrita por índice, recursão, monolith lido por campo) misturados com os que escapam (guardado num `Array` global, devolvido). `regress/run.sh` checa o IR: atributo onde não escapa (`soma`, `zera`, `nome_de`, `dobra`), ausente onde escapa (`guarda`, `primeiro`), e nenhum com `OFSCC_NOALIAS=0`.

### F3 parcial: o llvmgen lê o tipo do typeck

O typeck anota quase toda expressão com `node_set_type`. O llvmgen já lia essa anotação em literais, identificadores (`IDENT`) e acesso a elemento (`INDEX`). Esta etapa faz também o acesso a campo (`FIELD`) usar a anotação, com respaldo no tipo derivado quando a anotação falta ou é `unknown` (helper `ann_type_or`). `bool1` (i1 de comparação) continua sendo tipo do llvmgen.

- **Verificação.** IR de todos os programas de `ofs/tests/regress`, `ofs/tests/*`, `ofs/examples` e `bench/ofs` que geram IR no modo `ir` (312 de 600 entradas; as demais são de `check` ou de `run`): idêntico ao compilador anterior, com o atributo `nocapture` retirado para isolar a mudança de F3.
- **Diagnóstico.** `OFSCC_TDIFF=1` compara, em cada `emit_expr`, o tipo derivado com o da anotação e imprime `TDIFF`.
- **O que o censo mostra.** `ofscc.ofs` (o próprio compilador): 10.535 divergências, quase todas `BIN_OP` e `UNARY_OP` com `bool1` contra `bool` (representação do i1, não outro tipo). No corpus inteiro (35.859 linhas) as divergências reais são poucas: `BIN_OP` com `u64` contra `stone` (135), `CALL` com `void` contra `unknown` (133, a anotação não conhece o tipo), `BIN_OP` com `Item` (6), `CALL` com `*stone` contra `ptr` (8), e algumas `BIN_OP`/`FIELD` com `unknown`.
- **O que falta.** `CALL` (tabela de tipos de retorno por nome de builtin, em dezenas de ramos), `BIN_OP` (trocar pela anotação mudaria o IR de operações `u64`, divisão e comparação sem sinal, então precisa de passo próprio com o IR comparado), `coerce_for_store` e cerca de 200 usos de `_expr_type`. `UNARY_OP` foi avaliado e não entrou: o censo só o mostra divergindo em `bool1`/`bool`, que o helper já preserva, então a troca não mudaria nada.

## IR: `readonly` nos parâmetros e F3 nos resíduos (30/11)

- **`readonly`.** O llvmgen marca `readonly` no parâmetro ponteiro quando a vein, e tudo que ela chama, não escreve memória que não seja variável local (`wr_compute`). É um ponto fixo monótono sobre o grafo de chamadas: começa com "nenhuma vein escreve" e marca como escritora a que tem escrita direta ou chama uma escritora, até estabilizar. Contam como escrita: `=`, `op=`, `++`/`--` com alvo que não seja variável local (índice, campo, `*p`, global); `ofs_array_push`/`set`/`pop`; chamada indireta (vein guardada em variável); chamada a extern ou a builtin fora da lista pura; asm (`quartz`) e lambda. Alocação (`ofs_alloc`, `ofs_array_new`, variante, monolith) e os builtins puros (`echo`, `ofs_str_*`, `ofs_array_len`/`get`, `strlen`...) não contam.
- **Por que é seguro.** Um parâmetro só é `readonly` se nenhum caminho da chamada escreve na memória dele, inclusive por global ou por outro nome. Atribuir ao próprio parâmetro (`p = q`) também conta, porque um monolith passado por referência é escrito no objeto do chamador (sem cópia local; `copia` no teste). Uma vein que grava num global não ganha `readonly` mesmo sem tocar no parâmetro, porque o global pode ser o mesmo objeto (`readonly_params` cobre isso com `le_global`). Chamadas indiretas, externs e recursão mútua são conservadoras.
- **Desligar.** `OFSCC_READONLY=0` tira só o `readonly`; `OFSCC_NOALIAS=0` tira o `readonly` e o `nocapture` juntos.
- **Verificação.** IR de 366 programas do corpus: 171 ganham o atributo. Contra o compilador instalado, nada mais muda além de 5 programas com `call void` (4 chamadas de procedimento e o `ofs_free`; item F3 abaixo). `regress/run.sh` checa positivos e negativos (`readonly_params`) e os dois desligamentos. Forma do parâmetro com os dois atributos: `ptr nocapture readonly %a`.
- **Medição** (`bench/ofs`, `bench_ofs.sh`, mediana de 5 execuções por rodada, `taskset -c 2`, duas rodadas intercaladas, ms; base = `ofs/dist` antes deste passo, os dois com o runtime sem libc):

| bench | base (rodada 1 / 2) | readonly (rodada 1 / 2) |
|---|---|---|
| empty | 2,00 / 1,93 | 2,16 / 2,06 |
| fib | 3,70 / 3,87 | 3,82 / 3,85 |
| loop | 220,18 / 219,71 | 221,81 / 219,96 |
| sort | 7,87 / 7,69 | 7,65 / 7,47 |
| alloc | 6,08 / 5,27 | 4,94 / 4,91 |
| strings | 11,42 / 11,06 | 11,53 / 11,17 |

  Nenhum ganho mensurável. Os seis binários dos benchmarks são idênticos (mesmo md5) entre a base e o `readonly`: o atributo não muda nenhum programa medido, então a variação entre as rodadas é só ruído do ambiente (ela chega a 2 ms em `empty` e `alloc`). Não é melhoria medida, e a medição confirma que não há piora. O `-O2` já tratava as funções internas, e os benchmarks que mais usam ponteiro (`sort`, `alloc`) escrevem nos arrays, então não mudam. Mantido porque é o efeito correto e não piora; não é uma melhoria medida.
- **Não feito.** `noalias` (continua fora: `f(a, a)` mostra que não há prova sem análise de alias). `writeonly` (exigiria análise de leitura, sem ganho previsto).

### F3: anotação do typeck nos resíduos

- **`Array<T>` literal.** O nó `NK_ARRAY_LIT` passa a ter tipo (`Array<T>`, ou `Array` se os elementos não são básicos iguais). Não havia divergência de representação: faltava a anotação.
- **`ofs_array_pop`.** O runtime devolve o endereço do elemento. O tipo do valor vem do `Array<T>` do receptor, seja qual for a expressão; sem ele, `*stone`. **Bug corrigido:** `pop` de campo (`forge topo = ofs_array_pop(p.itens)`) devolvia o endereço e imprimia `1041429440`; agora imprime o valor.
- **Campos de monolith no pré-passo.** Os campos entram no registro antes de qualquer corpo ser checado. Antes, um `vein` checado antes do `monolith` (outro arquivo do `attach`) via `p.campo` como `unknown`; no Migmatite isso deixava 159 atribuições `unknown`.
- **Procedimento** (`vein` sem `->`) tem tipo `void`: a chamada sai como `call void`. Antes saía `call ptr` contra `define void`, IR mal tipado que o clang aceitava.
- **Builtins.** `ofs_array_new` tem tipo `Array` e `ofs_free` tem tipo `void`. `ofs_alloc` continua `unknown` de propósito: é ponteiro genérico, como `void*` em C.
- **Diagnóstico estrito `OFSCC_TDIFF=2`.** Imprime só `sem_anotacao` (typeck sem tipo concreto), `guarda` (anotação rejeitada pela guarda de representação) e `diff` (tipo diferente de mesma representação). Censo final no corpus (490 entradas): `guarda` 0; `sem_anotacao` 9, sendo 8 de `th.accent_primary` em `oll_x11.ofs` e `oll_macos.ofs` (campo que não existe em nenhum monolith da stdlib; erro da stdlib) e 1 de `ofs_alloc`. Migmatite: 0. Os `diff` restantes são de mesma representação (`ptr`/`*stone`, `stone`/`u64`, `stone`/`Item`) e o IR não muda.
- **Resíduo.** `_expr_type` continua calculado em cada ramo do llvmgen (223 usos) e `coerce_for_store` existe. O derivado só decide onde não há anotação, mas o item F3 final só fecha quando essa leitura sair do código. `bool1` (i1 de comparação) é a exceção documentada: é representação do llvmgen, não tipo do typeck.
- **IR.** Frente ao compilador instalado (366 programas): `readonly` em 171 programas e, além disso, `call void` em 5 (4 procedimentos e o `ofs_free`); nenhuma outra diferença. Testes: `readonly_params` (nativo, intérprete e IR), `f3_residuos` (Array aninhado, pop de campo, monolith usado antes da declaração, alocadores, procedimento).

## Carregador ELF no runtime sem libc (dlopen com `--nolibc`)

O `dlopen` do runtime sem libc é um carregador ELF próprio (`ofs/stdlib/runtime/nolibc/dl_elf.ofs`). Ele só entra no link dos programas que usam `dlopen` (o `--gc-sections` tira o resto), então o hello não muda: **28.584 bytes**, com e sem o carregador. Um programa com `process` foi de 47.344 para 47.384 bytes (40 bytes a mais, do hook de `dlsym`). Bench (`bench/ofs`, mediana de 5, `taskset -c 2`), `--nolibc` com a dist instalada (antes) e com o runtime novo (depois):

| Teste | antes (ms) | depois (ms) |
|---|---|---|
| empty | 2,05 | 2,17 |
| fib | 4,02 | 3,96 |
| loop | 224,62 | 224,73 |
| strings | 11,68 | 11,44 |
| sort | 8,96 | 7,86 |
| alloc | 6,10 | 5,54 |

Variação de uma rodada, dentro do ruído: nenhuma piora medida. O teste de funcionalidade é `ofs/tests/nolibc/dl/run.sh` (x86-64 e aarch64 com qemu).
