# Changelog

All notable changes to this project are recorded here.

> **Esquema de versão.** As versões oficiais são as tags `vMAJOR.MINOR.PATCH` do GitHub (`v1.0.0` ... `v1.0.191`, depois `v2.0.0`). A base vem do arquivo `VERSION` na raiz: se a última tag tem `MAJOR.MINOR` menor que o do arquivo, o workflow `release.yml` cria exatamente a tag do arquivo (`v2.0.0`); senão soma 1 no patch, como antes. É esse número que `ofs version` mostra num pacote instalado. O `OFS_VERSION="2.0.0"` do wrapper `src/packaging/linux/ofs` é só o valor de checkout local (o release troca `__OFS_VERSION__`). Os rótulos `1.1.0`, `1.1.1` e `1.2.0` mais abaixo são marcos históricos de abril de 2026 que **nunca foram tags**; as entradas foram mantidas por ordem de assunto, não de versão. A seção `[2.0.0]` cobre tudo o que veio depois da `v1.0.151`.

## [Unreleased]
- **PT** — OAL e janelas, limitações resolvidas: o editor quebra a linha por palavra; o menu ⋮ do Android mostra os separadores (`popup_sep`) e uma linha entre os menus; no macOS, `ofswin.scale()` lê o `backingScaleFactor` (Retina em resolução cheia, sem borrar) e `set_min_size` usa `setContentMinSize:`; no Windows o filtro do `desktop.pick_file` vira a lista de tipos do diálogo (`Código OFS | *.ofs *.oal` + "Todos os arquivos"). Conferido: separadores no celular, filtro no wine; o macOS só pelo CI (`INFO scale=` no teste de fumaça).
- **PT** — OAL: o aviso (`oal.toast`) usa o relógio real (no Android o aviso podia nascer vencido e não aparecer); os laços de desktop (X11/Wayland, Windows, macOS e o do bloco `desktop`) passam a chamar `oal.frame()` a cada volta, então o aviso some no PC e o toque longo conta o tempo. No Android, o ⋮ do `menubar` vai para o canto de baixo e abre como folha (no canto de cima cobria o cabeçalho). Conferido no moto g(8) power.
- **PT** — macOS: arquivo solto na janela vira `ofswin.EV_DROP` (subclasse `OFSDropView` da view de conteúdo, criada em tempo de execução, com `draggingEntered:` e `performDragOperation:`; se algum passo falhar, a janela segue sem drop). O teste de fumaça do Cocoa no CI avisa se a subclasse não entrar (`cocoa_macos.drop_ready()`).
- **PT** — OAL, editor e tabela: o editor ganha desfazer e refazer (Ctrl+Z, Ctrl+Y, Ctrl+Shift+Z; digitação ou apagamento seguido vira um passo) e fica rápido com texto grande (cache das linhas por versão do texto e tabela de larguras ASCII: 40 teclas num texto de 570 KB com quebra de linha em ~240 ms, antes passava de 2 min); a tabela desenha as linhas cortadas no topo e no fundo, recortadas ao corpo.
- **PT** — Diálogos e área de transferência do módulo `desktop`: `save_file(titulo, nome)` com nome sugerido (zenity `--filename`, kdialog, Windows); no Windows os diálogos e a área de transferência passam à API Unicode (`GetOpenFileNameW`/`GetSaveFileNameW`, `CF_UNICODETEXT`: caminhos e textos com acento), `pick_dir` passa a existir (`SHBrowseForFolderW`) e a estrutura `OPENFILENAMEW` foi corrigida (título, buffer e flags iam em posições erradas). Conferido no wine com os diálogos reais.
- **PT** — Correção: inteiro literal num parâmetro fixo de função C variádica (`open(caminho, 1)`) passa convertido para o tipo declarado (i32); antes ia como i64 e o clang recusava o IR.
- **PT** — OAL, modo desktop (etapas 4 e 5 da OAL AnyVisual): `key "Ctrl+S" -> acao` (atalhos, topo ou tela); `menubar`/`menu`/`item`/`separator` (barra de menus no desktop, botão ⋮ no Android); `table from fonte` + `col` (tabela com seleção por clique, Shift, Ctrl e setas, rolagem, só as linhas visíveis, duplo clique e `select=`); `editor value=expr -> acao(item)` (editor de várias linhas com cursor, seleção, área de transferência, `wrap` e `mono`); `on drop`, `oal.open_file`/`save_file`/`pick_folder`, `oal.key_event`, `oal.drop_file`; blocos `compact`/`medium`/`expanded` por largura. Sem as declarações, o desenho e o comportamento são os de antes (Moon com as 21 telas iguais).
- **PT** — Arrastar e soltar e área de transferência nas janelas (30/11): arquivo solto na janela vira `ofswin.EV_DROP` (caminho em `ev_text`, posição em `ev_x`/`ev_y`, um evento por arquivo) no X11 (protocolo XDND v5), no Wayland (`wl_data_device`) e no Windows (`WM_DROPFILES`). `ofswin.clipboard()` lê e `ofswin.set_clipboard(texto)` escreve a área de transferência pela própria janela (Wayland `wl_data_device`/`wl_data_source`, X11 `CLIPBOARD`/`UTF8_STRING`, Windows `CF_UNICODETEXT`, macOS `NSPasteboard`).
- **PT** — Janelas e OAL no desktop (30/11): `ofswin.dpi()` (X11 lê `Xft.dpi`, Windows `GetDpiForWindow`; Wayland e macOS 96, com a escala em `scale()`; `OFS_DPI` força) e `ofswin.set_min_size(w, h)` (X11 `XSetWMNormalHints`, Wayland `xdg_toplevel.set_min_size`/libdecor, Windows `WM_GETMINMAXINFO`; macOS ainda sem efeito). A OAL no PC desenha na densidade da tela (janela no tamanho físico certo, escala do Wayland no canvas e no mouse, reage se a escala mudar) e usa fonte melhor: Inter, Noto Sans, DejaVu e Droid no Linux; Segoe UI, Arial e Tahoma no Windows; Inter ou Arial no macOS (`OAL_FONT`/`OAL_FONT_BOLD` trocam). Com `OAL_FONT` na Droid Sans e `OFS_DPI=96`, o desenho é idêntico byte a byte ao de antes. O `min` do bloco `desktop` vira tamanho mínimo da janela.
- **PT** — OAL (etapa 3, decisões do coordenador): (1) em tela vinda da OLL, `-> f` sem função `f` na lógica do app não quebra o build: o oalc avisa `ação f não definida (tela vinda da OLL); o botão não faz nada` (build, run e ui). (2) A migração `.oll` -> `.oal` renomeia só em `build`/`run`, e só se nenhum `.ofs`/`.oal`/`.sh` da pasta ou da pasta pai citar o arquivo (os instaladores usam `oll.load`); senão converte em memória e avisa `app.oll é usado por X; não renomeado`; `ofs ui` nunca renomeia. (3) A janela de desktop (`oal_desk_run`) aplica DPI (`OFS_DPI` força), escala do Wayland (canvas e mouse), fonte (`OAL_FONT`/`OAL_FONT_BOLD`, depois a lista de cada sistema); `min` ainda não (falta `ofswin.set_min`).
- **PT** — OAL (etapa 3 da OAL AnyVisual): bloco `desktop` (tamanho, mínimo, `fixed`/`resizable`, `icon`), `theme` (temas da OLL), peças `column`/`stack`/`panel`/`badge` e atributos OLL em qualquer peça, desenhados pelo núcleo `oll.ofs`. `build`, `run` e `ofs ui` convertem um `.oll` para `.oal` (renomeado; com verificação de árvore, `OFS_MIGRAR=off` para só em memória).
- **PT** — OAL: motor de animação declarativo, válido em todos os sistemas (`transition` entre telas, `enter` em cascata, `transition`/`pressed scale`/`hover`/`ripple`/`shadow` nos estilos, `scroll inertia` com mola, `popup ... blur`); sem as declarações o desenho é o de sempre.
- **PT** — Windows (30/11): janela nativa Win32 (`win32win.ofs`; `attach {ofswin}` no alvo Windows pega `ofswin_windows.ofs`): canvas na janela, teclado com texto UTF-8, mouse, roda, redimensionar, cursor e fechar com confirmação; funciona com o C runtime e no `--nolibc` (só `KERNEL32`). Apps OAL abrem no Windows (`oal_windows.ofs`). Corrigido no launcher: `--target windows` com o C runtime gerava o IR sem o alvo Windows, e o `attach` pegava as variantes de Linux.
- **PT** — CI da 3.0 (30/11):
  - **Linux (clang 14):** o compilador gerado dava segfault no Ubuntu 22.04. O SimplifyCFG do LLVM 14 (ponteiros opacos) junta o `getelementptr i64` do caminho rápido de `a[i]` com o `getelementptr i8` do caminho lento e perde a escala de 8 (bug do LLVM, corrigido no 15). O caminho rápido agora sai em bytes quando há caminho lento ao lado; o binário do bench sai idêntico no clang 22. Conferido num contêiner Ubuntu 22.04 com clang 14: o compilador se recompila com IR idêntico e o job Linux do CI passa.
  - **macOS:** novo `ofs/dist/magma_macos.ll` (runtime do alvo Apple, sem a syscall direta em asm de x86-64 do Linux), usado pelos jobs de macOS; `src/packaging/macos/regen_magma_macos.sh` o regenera. Runners `macos-13`/`macos-14`, retirados pelo GitHub, trocados por `macos-15-intel`/`macos-latest`.
  - **clang 14:** os ponteiros opacos ainda eram experimentais e os passes de -O1/-O2 compilam errado (offset de struct `layout(packed)`, entre outros). Com clang 14 e sem `OFS_OPT` explícito, o `ofs build` (e os testes) usa -O0; do clang 15 em diante nada muda.
  - **Windows:** o runtime com o C runtime do sistema usa `plume_win32.ofs` (threads por `CreateThread`, `SRWLOCK` e `CONDITION_VARIABLE` do kernel32) em vez de pthread, que o MSVC não tem; o link não pede mais `pthread.lib`/`-lwinpthread`.

## [3.0.0] - 2026-11-30 — sem libc por padrão, xenolith e OFS à frente de C/C++/Rust/Go/Zig no bench
- **PT** — `ofs fmt --semi` (30/11): `bind(...)` e `plume(...)` dentro de uma expressão (`forge b = bind(s, a, 16)`) eram tratados como início de sentença e o `;` saía no meio (`forge b =; bind(...)`). Agora são chamadas; teste `ofs/tests/fmt/semi/bind_chamada`.
- **PT** — Android no xenolith (30/11): `android.ofs`, `oal_android`, `audio_android`, `android_http` e `geophone` pegam `memcpy`, `memset`, `strdup`, `socket`, `read`, `dlopen`, `ALooper_*` etc. por `attach {xenolith:...}` (wrappers `_nome` com a mesma assinatura). Ficaram à mão, com motivo: `open` (variádica), `mkdir` (conflito com o `zip`), `bind` (o `ofs fmt` quebra a chamada), `accept4` e `dladdr` (o host não os vê), e `clock_gettime`/`memcpy` do `oal_runtime` (usado no macOS). Reserva sem NDK com as assinaturas novas. Detalhes em [ANDROID.md](ANDROID.md).
- **PT** — Termux sem libc (30/11): `ofs build` no Termux liga sem libc por padrão (`OFS_LIBC=auto`), exceto quando o programa usa `getaddrinfo`, `localtime`, `mktime` ou `strftime` (no Android não há `/etc/resolv.conf` nem zoneinfo: medido no moto g(8), `localtime` deu UTC e a resolução externa falhou). O runtime também é procurado em `$PREFIX/lib/ofs`. Testado no aparelho por adb (binários de linha de comando); o app Termux fica para o usuário conferir.
- **PT** — conhecido: `ofs fmt` quebra a chamada `bind(...)` em comando (trata `bind` como palavra-chave); afeta `net.ofs` e `geophone.ofs`. A corrigir em `ofs/tools/ofsfmt.ofs`.
- **PT** — carregador ELF no runtime sem libc (30/11): `dlopen`, `dlsym`, `dlclose` e `dlerror` com `--nolibc` (`ofs/stdlib/runtime/nolibc/dl_elf.ofs`) carregam bibliotecas ELF64 de x86-64 e aarch64 sem a libc: segmentos, relocações RELA e RELR, DT_NEEDED recursivo (LD_LIBRARY_PATH, RUNPATH com `$ORIGIN` e pastas padrão), símbolos por GNU hash e SysV hash, `init`/`fini`, e `__ofs_init_globals` das bibliotecas geradas pelo OFS. Bibliotecas que dependem da libc (ou com TLS e IFUNC) são recusadas com o motivo em `dlerror`. O padrão (`OFS_LIBC=auto`) continua mandando `dlopen` com caminho para a libc. Teste: `ofs/tests/nolibc/dl/run.sh` (x86-64 e aarch64 com qemu).
- **PT** — `wlwin`: `memfd_create` vem do xenolith pelo `wl_gnu_mman.h` (o `_GNU_SOURCE` fica no arquivo, sem `OFS_XENOLITH_CFLAGS`); o IR do módulo não muda.
- **PT** — `process.ofs` não chama mais `dlopen(null, 1)` (ramo que só rodava se `dlsym(null, "environ")` falhasse): antes ele puxava o carregador no link de todo programa com `process`.
- **PT** — erro de campo inexistente e F3 final, parcial (30/11): `p.campo` com `p` de um monolith que não declara o campo é `[ERRO DE TIPO arquivo:linha:coluna]` nos dois modos, com o nome do monolith e os campos dele na dica (antes o llvmgen derivava `stone` em silêncio e `p.z` lia lixo: `null` em `ofs run`). Teste `type_err_field_missing`. Corpus de 1197 arquivos (stdlib, exemplos, testes, Moon e Migmatite): nenhum uso de campo inexistente. Por isso o `th.accent_primary` das `oll_*` (que caía no índice 0 sem aviso) passou a ser `th.accent`: o IR de `oll_x11` e `oll_macos` muda só nas 8 GEP desse campo (índice 9 em vez de 0). O llvmgen põe a anotação do typeck como resultado dos corpos de array literal, `ofs_array_pop` e índice (`ann_or_derived`), sem mudar IR de 366 programas. Censo `OFSCC_TDIFF=2`: de 264 linhas para 4 (1 `ofs_alloc` sem anotação, de propósito; 3 `==` sintéticos de `w2c_strata_box_loop`, ainda abertos). F3 segue `[ ]` no roadmap.
- **PT** — `readonly` nos parâmetros e F3 nos resíduos (30/11): o llvmgen põe `readonly` no parâmetro ponteiro quando a vein, e tudo que ela chama, não escreve memória que não seja variável local (ponto fixo sobre o grafo de chamadas; `OFSCC_READONLY=0` desliga, `OFSCC_NOALIAS=0` desliga com o `nocapture`). IR de 366 programas: o atributo em 171, e `call void` em 5 (4 procedimentos e o `ofs_free`), nada mais. Atribuir ao próprio parâmetro conta como escrita (monolith por referência). Bench sem ganho mensurável e sem piora. Correções: `pop` de campo (`ofs_array_pop(p.itens)`) devolvia o endereço e não o valor; campo de monolith declarado depois do uso virava `unknown`; literal de array sem anotação; procedimento chamado como `call ptr` contra `define void`; `ofs_array_new` e `ofs_free` com tipo. Diagnóstico novo `OFSCC_TDIFF=2` (estrito): sem `guarda`; 8 `sem_anotacao` são de um campo que não existe em `oll_*` da stdlib (erro da stdlib). Testes `readonly_params` e `f3_residuos`. Suíte: regress 448 ok, paridade 0 difere, Moon aarch64 e Migmatite x86 ok, nolibc ok. Resíduo: `_expr_type` continua como fallback onde não há anotação (F3 final segue aberto).
- **PT** — F3 final, parcial (30/11): o llvmgen usa a anotação do typeck como tipo de cada expressão quando ela é concreta e tem a mesma representação LLVM (`emit_expr`); o resultado inteiro de `+ - * / % & | ^ << >>` em u64 é `u64` (`bin_int_type`). O typeck tipa `p.campo` com `p: *P` (antes `unknown`) e `echo` com vários argumentos como `void`. Corrigido: `echo` com vários argumentos e u64 acima de 2^63 saía com sinal (`-16` em vez de `18446744073709551600`), nos dois modos. IR de 366 programas do corpus igual ao anterior; teste `f3_tipo_anotado`. Resíduos: `_expr_type` continua como fallback onde não há anotação ou a representação difere (`Array<Array>`, `ofs_array_pop`).
- **PT** — `process.args()` no Android (30/11): o kernel do moto g(8) (4.14) não termina o `/proc/self/cmdline` em `\0`, e o último argumento se perdia (`w3_process` dava `false` só no aparelho). `process` e `process_android` agora aceitam o pedaço final sem terminador. Achado rodando o regress sem libc no aparelho: 125 de 129 iguais ao `.expected` (os outros: `dlopen` e um teste de rede intermitente).
- **PT** — IR, F3 parcial e `nocapture` (30/11): o llvmgen põe `nocapture` nos parâmetros ponteiro (obsidian, Array, monolith, ponteiros) que a análise de escape prova que não escapam nem são devolvidos; `OFSCC_NOALIAS=0` desliga. `noalias` e `readonly` ficaram de fora (ver PERFORMANCE). Medido: sem ganho mensurável nos 5 benchmarks (dentro do ruído). Tipo de campo (`FIELD`) passa a vir da anotação do typeck, com fallback para o derivado quando a anotação falta ou é `unknown`; o IR do corpus de testes ficou idêntico (310 programas). `OFSCC_TDIFF=1` compara, expressão a expressão, o tipo do llvmgen com o do typeck. Testes: `nocapture_params` e `f3_field_annot`.
- **PT** — L0 macOS, leitor do dyld shared cache: `ofs/stdlib/xenolith_macho.ofs` e `ofs/tools/xenolith_macho.ofs` leem a cache (`XMO_DSC`, `XMO_IMAGEM`): cabeçalho novo ou Old, mappings, imagens, sub-caches `.01` (v1 ou v2), e o export trie e os stubs de `libsystem_kernel.dylib` com endereços virtuais. Teste `ofs/tests/xenolith_macho` com cache sintética (`gera_dsc.py`, arm64 e x86-64, quatro combinações de formato), exports, stubs e números BSD conferidos. Offsets do cabeçalho vindos da leitura do texto de `dyld_cache_format.h`: só o CI do macOS (passo opcional no `build-macos`) valida a cache real. Stdlib no xenolith: `net.ofs` e `net_windows.ofs` usam `attach {xenolith:string.h}` no lugar de `memcpy`/`memset` à mão (IR idêntico, ordenado); `wlwin.ofs` mantém `memfd_create` como `extern`.
- **PT** — sem libc, L7 (30/11): `ofs build` no Linux x86-64/aarch64 liga **sem libc por padrão** quando o programa só usa o que o runtime sem libc tem (`OFS_LIBC=auto`; `OFS_LIBC=on`/`--libc` força a libc; Termux, macOS e Windows seguem com a libc/C runtime). Com o `push` por `realloc` também no runtime sem libc, a via sem libc ganha nos 5 do bench (fib 3,5 × 3,8, loop 219 × 220, strings 11,0 × 11,4, sort 7,0 × 7,4, alloc 4,6 × 5,0 ms). `ofs build --relatorio` mostra a via.
- **EN** — libc-free, L7 (11/30): `ofs build` on Linux x86-64/aarch64 links **without libc by default** when the program only uses what the libc-free runtime has (`OFS_LIBC=auto`; `OFS_LIBC=on`/`--libc` forces libc; Termux, macOS and Windows keep the system libc/C runtime). With `push` growing through `realloc` in the libc-free runtime too, the libc-free path wins all 5 benchmarks (fib 3.5 × 3.8, loop 219 × 220, strings 11.0 × 11.4, sort 7.0 × 7.4, alloc 4.6 × 5.0 ms). `ofs build --relatorio` shows the path.
- **ES** — sin libc, L7 (30/11): `ofs build` en Linux x86-64/aarch64 enlaza **sin libc por defecto** cuando el programa solo usa lo que tiene el runtime sin libc (`OFS_LIBC=auto`; `OFS_LIBC=on`/`--libc` fuerza la libc; Termux, macOS y Windows siguen con la libc/C runtime). Con el `push` por `realloc` también en el runtime sin libc, la vía sin libc gana en las 5 del bench (fib 3,5 × 3,8, loop 219 × 220, strings 11,0 × 11,4, sort 7,0 × 7,4, alloc 4,6 × 5,0 ms). `ofs build --relatorio` muestra la vía.
- **PT** — sem libc, lote 9 da seção 6 (30/11): o alocador sem libc usa o cabeçalho que o caminho inline do llvmgen reconhece (alloc 10,2 → 4,6 ms, contra 5,1 da libc); `strlen` com AVX2 (escolhido por `cpuid`) e `memcpy` com SSE2 deixam `strings` à frente da libc (11,2 contra 11,7 ms); fib e alloc também ficam à frente, loop empata. `OFS_LIBC=auto` continua opt-in: `sort` ainda fica 1 a 3% atrás. Exige o `magma_nolibc.o` novo em `ofs/dist`.
- **PT** — desempenho (30/11): `ofs_array_push` cresce o bloco do heap por `ofs_realloc` (a libc usa `mremap` nos blocos grandes) em vez de alocar, copiar e liberar: sort 8,0 → 7,7 ms (C 7,2). O laço de partição já igualava o C; a diferença estava na construção do array. O endereço dos elementos pode mudar quando o array cresce, como antes. xenolith com alvo Windows: o `errno` dos cabeçalhos passa a declarar `__errno_location` (msvcrt chama `_errno`; o runtime sem C runtime já tinha a função).
- **EN** — performance (30/11): `ofs_array_push` grows the heap block with `ofs_realloc` (libc uses `mremap` for large blocks) instead of allocating, copying and freeing: sort 8.0 → 7.7 ms (C 7.2). The partition loop already matched C; the gap was in building the array. Element addresses may change when the array grows, as before. xenolith targeting Windows: `errno` from headers now declares `__errno_location` (msvcrt calls `_errno`; the no-C-runtime runtime already had it).
- **ES** — rendimiento (30/11): `ofs_array_push` hace crecer el bloque del heap con `ofs_realloc` (la libc usa `mremap` en los bloques grandes) en vez de asignar, copiar y liberar: sort 8,0 → 7,7 ms (C 7,2). El bucle de partición ya igualaba a C; la diferencia estaba en construir el array. La dirección de los elementos puede cambiar cuando el array crece, como antes. xenolith con destino Windows: el `errno` de las cabeceras ahora declara `__errno_location` (msvcrt llama a `_errno`; el runtime sin C runtime ya lo tenía).
- **PT** — sem libc, lote 7 da seção 6 (30/11): `OFS_LIBC=auto` escolhe a via no `ofs build` (sem libc quando o programa só usa o que o runtime sem libc tem; senão, libc); `--relatorio` mostra a via ("100% OFS" ou "com libc: ..."), `--libc` força libc e `OFS_PROGRESS` a mostra em stderr. O padrão continua com libc: o `alloc` do `bench/` fica 2× mais lento sem libc e `strings` ~5%. `OFS_TEST_LIBC=auto` no `tests/parity/run.sh`. Continuam na libc: `dlopen` com caminho, `dlsym` de função C e os símbolos do `ofs_webserver`.
- **PT** — sem libc, lote 8 da seção 6 (30/11): o Windows sem C runtime ganha rede pelo Winsock (`ws2_32`: sockets, `bind`/`listen`/`accept`, `getaddrinfo`, loopback e http), processos (`CreateProcessW` com pipes, `system()`), arquivos e diretórios em UTF-16 (`mkdir`, `rmdir`, `unlink`, `rename`, `stat`, `opendir`/`readdir`, `getcwd`), relógio local (`localtime_r`, `mktime`, `strftime` sobre `GetTimeZoneInformation`), `random` (`bcrypt`), `dlopen`/`dlsym` (`LoadLibraryA`/`GetProcAddress`) e o link sem mingw (`lld-link` ou `ld.lld -m i386pep`, com import libs de `nocrt_win/api_sistema.txt`). O `.exe` importa só DLLs do sistema (`KERNEL32`, `WS2_32`, `BCRYPT`). `ofs build --target windows --nolibc` passa a gerar o IR com o alvo Windows, então o `attach` pega as variantes `_windows`. Testes: `ofs/tests/windows_nocrt` (wine). L6 segue aberto (ver roadmap).
- **PT** — desempenho (29/11, perf3): o heap ganha um pool por classe (16 em 16 bytes até 256, lista livre `thread_local`, cabeçalho de 16 bytes com marca) e o llvmgen emite pop/push inline para tamanho constante ≤ 256 (`emit_alloc_inline`/`emit_free_inline`), sem símbolo novo para o `--nolibc`; `alloc` 8,3 → 6,1 ms (Zig 7,1, C 7,6). `loop` empata com o g++ (227 ms). `sort` segue ~8 % atrás do C (ver PERFORMANCE). Testes: `ofs/tests/regress/pool_alloc.ofs` e `pool_threads.ofs`.
- **PT** — sem libc, lote 6 da seção 6 (29/11): `ofs build --target windows --nolibc` gera `.exe` sem C runtime, só com `KERNEL32.dll` (sem msvcrt/ucrt): runtime `magma_windows_nocrt.ofs` (heap pelo `HeapAlloc`, arquivos e saída pelo `WriteFile`/`ReadFile`/`CreateFileA`, argv em UTF-8 pelas regras do `CommandLineToArgvW`, entrada `mainCRTStartup`, diretório TLS próprio), com `printf`/`fmt`/`libm` do Linux sem libc; threads (`plume`, `conduit`, `clasp`) sobre `CreateThread` e `SRWLOCK`/`CONDITION_VARIABLE` (L3 fechado no Windows). Leitores do sistema (L0): `ofs/tools/xenolith_pe` (PE/COFF: exports, forwarders, stubs `Nt*` com o número da syscall, PEB para achar `ntdll`/`kernel32` dentro do processo) e `ofs/tools/xenolith_macho` (Mach-O 64, fat, load commands, export trie, stubs da libsystem_kernel); testes contra `llvm-readobj`, `llvm-nm`, `llvm-objdump` e os números BSD/Win10 conhecidos (`ofs/tests/xenolith_pe`, `xenolith_macho`, `windows_nocrt`). Pendente: dyld shared cache, rede, processos, `fs` e `chrono` no Windows sem C runtime (L5/L6).
- **PT** — sem libc, L5 (29/11, lote 5): `ofs build --nolibc` ganha rede por nome própria (`getaddrinfo`: `/etc/hosts`, DNS por UDP com `resolv.conf`, A/AAAA, timeout e tentativas, `localhost`), tempo (`localtime_r`, `gmtime_r`, `mktime`, `timegm`, `strftime` com tzdata TZif e regra POSIX, igual à glibc em 17 fusos), processos (`fork`, `waitpid`, `pipe`, `posix_spawn`/`posix_spawnp`, `setenv`/`unsetenv`) e arquivos (`stat`, `opendir`/`readdir` por `getdents64`, `mkdir`/`rmdir`/`unlink`/`rename`, `getcwd`). O limite do regress nolibc cai de 8 para 0 (x86-64 e aarch64); `dlopen` segue sem carregador ELF, com erro claro (o ambiente de `process` funciona). Testes: `ofs/tests/nolibc/` (`net_dns`, `tz_diff`, `process_nolibc`, `fs_nolibc`, http).
- **PT** — desempenho (29/11): o llvmgen prova, por função, que variáveis locais `stone` ficam em `[0, B]` (literais, `const`, `x % D`, contador `while (x < K)` com incremento no topo) e emite `urem`/`udiv` no `%` e no `/` com dividendo não negativo e divisor literal ou `const` ≥ 1, sem a guarda de zero (`OFSCC_RANGE=0` desliga; `loop` 276 → 221 ms, mesma semântica do `srem`); e `a[i]`/`a[i] = v` em `Array<stone>` deixam de testar `elem_size` e de gerar o caminho lento no laço (`sort` 8,3 → 8,1 ms). Teste: `ofs/tests/regress/range_urem.ofs`. `sort` e `alloc` ainda ficam atrás do C (ver PERFORMANCE).
- **EN** — performance (29/11): the llvmgen proves, per function, that local `stone` variables stay in `[0, B]` (literals, `const`, `x % D`, `while (x < K)` counter with the increment at the top of the body) and emits `urem`/`udiv` for `%` and `/` with a non-negative dividend and a literal or `const` divisor >= 1, without the zero guard (`OFSCC_RANGE=0` turns it off; `loop` 276 → 221 ms, same semantics as `srem`); and `a[i]`/`a[i] = v` on `Array<stone>` no longer test `elem_size` nor emit the slow path inside the loop (`sort` 8.3 → 8.1 ms). Test: `ofs/tests/regress/range_urem.ofs`. `sort` and `alloc` still trail C (see PERFORMANCE).
- **ES** — rendimiento (29/11): el llvmgen prueba, por función, que las variables locales `stone` quedan en `[0, B]` (literales, `const`, `x % D`, contador `while (x < K)` con el incremento al inicio del cuerpo) y emite `urem`/`udiv` para `%` y `/` con dividendo no negativo y divisor literal o `const` ≥ 1, sin la guarda de cero (`OFSCC_RANGE=0` lo desactiva; `loop` 276 → 221 ms, misma semántica que `srem`); y `a[i]`/`a[i] = v` en `Array<stone>` dejan de probar `elem_size` y de generar el camino lento dentro del bucle (`sort` 8,3 → 8,1 ms). Prueba: `ofs/tests/regress/range_urem.ofs`. `sort` y `alloc` siguen por detrás de C (ver PERFORMANCE).
- **PT** — sem libc, L2/L3 (29/11, lote 4): `ofs build --nolibc` ganha threads no Linux x86-64 e aarch64 (`plume`, `conduit`, `clasp` sobre `clone` + `futex`, TLS por thread, pilha por `mmap` com guarda, join por `CLONE_CHILD_CLEARTID`), `printf`/`snprintf`/`sprintf`/`sscanf`, `qsort`/`bsearch` com comparador C, e `sin`/`cos`/`tan`/`exp`/`log`/`pow` (com as variantes f32, `exp2`, `exp10`, `log2`, `log10`) até 1 ulp da glibc (teste `math_diff`). O alocador do `--nolibc` cai de 8,3 para 6,7 ms (meta ≤ 7,2). `plume_err` vira `plume_nolibc` (agora liga e roda).
- **PT** — desempenho (29/11): funções pequenas com recursão direta ganham 2 cópias internas encadeadas no IR, e o LLVM inlina a recursão (`OFSCC_UNROLL=0|1|2|3`, padrão 2; desligado com refract e `magma.cast`): fib 19,6 → ~4 ms, à frente do g++ (13,6) e do C (22,9).
- **EN** — performance (29/11): small directly recursive functions get 2 chained internal copies in the IR, so LLVM inlines the recursion (`OFSCC_UNROLL=0|1|2|3`, default 2; off with refract and `magma.cast`): fib 19.6 → ~4 ms, ahead of g++ (13.6) and C (22.9).
- **ES** — rendimiento (29/11): las funciones pequeñas con recursión directa reciben 2 copias internas encadenadas en el IR y el LLVM inlina la recursión (`OFSCC_UNROLL=0|1|2|3`, por defecto 2; apagado con refract y `magma.cast`): fib 19,6 → ~4 ms, por delante de g++ (13,6) y C (22,9).
- **PT** — sem libc, L2/L4 (29/11): `ofs build --nolibc` (ou `OFS_LIBC=off`) gera executável estático sem libc no Linux x86-64 e aarch64 (`_start`, memória, alocador por `mmap`, saída por `write`, `%.15g`/`strtod` exatos em OFS, conferidos contra a glibc em ~1 milhão de valores cada); hello world ~20 KB com `nm -u` vazio; threads, rede por nome e `dlopen` dão erro claro (L3/L5). `OFS_LTO=1` liga com o runtime por LTO (alloc ~8 → ~4 ms).
- **EN** — libc-free, L2/L4 (29/11): `ofs build --nolibc` (or `OFS_LIBC=off`) builds a static libc-free executable on Linux x86-64 and aarch64 (`_start`, memory, `mmap` allocator, output through `write`, exact `%.15g`/`strtod` in OFS, checked against glibc on ~1 million values each); hello world ~20 KB with an empty `nm -u`; threads, name-based networking and `dlopen` give a clear error (L3/L5). `OFS_LTO=1` links with the runtime through LTO (alloc ~8 → ~4 ms).
- **ES** — sin libc, L2/L4 (29/11): `ofs build --nolibc` (o `OFS_LIBC=off`) genera un ejecutable estático sin libc en Linux x86-64 y aarch64 (`_start`, memoria, asignador por `mmap`, salida por `write`, `%.15g`/`strtod` exactos en OFS, comparados con glibc en ~1 millón de valores cada uno); hola mundo ~20 KB con `nm -u` vacío; hilos, red por nombre y `dlopen` dan un error claro (L3/L5). `OFS_LTO=1` enlaza con el runtime por LTO (alloc ~8 → ~4 ms).
- **PT** — `ofs.ps1` (Windows) ganha `OFS_OPT=0|1|2|3|s` (padrão 2; `--debug` = 0) e `OFS_ALIGN` (padrão 6), com a mesma semântica do launcher Linux. Os testes de paridade e regress compilam o nativo com `-O2` e `-align-all-functions=6` por padrão (`OFS_TEST_OPT`, `OFS_TEST_ALIGN`); o `-O1` deixa de ser o padrão deles.
- **PT** — `ofs build` alinha as funções do programa em 64 bytes (`OFS_ALIGN`, 0 desliga): o fib deixa de variar ~18% com o tamanho do runtime (23,0 → 19,6 ms).
- **PT** — sem libc, vDSO (29/11, L1b): `xen_vdso.ofs` lê o vDSO do Linux (auxv, ELF, símbolos) e o `clock_gettime` da via direta usa o vDSO (`__vdso_clock_gettime` / `__kernel_clock_gettime`), com a syscall como reserva (`OFS_VDSO=off` força a reserva); medição: relógio 22,7 → 20,7 ms no x86-64 e 536 → 515 ns/chamada no moto g(8), ganha da libc; teste `vdso`.
- **PT** — sem libc, L0/L1 (29/11): `ofs/tools/xenolith_sys.ofs` gera a reserva de syscalls do Linux (`ofs/stdlib/xenolith_reserva/sys_linux_*.ofs`, x86-64 e aarch64) pelos cabeçalhos do sistema; `xen_sys` ganha a via direta (syscall pelo `quartz`, `xen_sys_direta_*`) e a Metamorfose (`OFS_METAMORFOSE=libc|direta|sombra`, relatório com `ofs metamorfose relatorio`); o `attach` escolhe a variante por arquitetura (`_linux_x86_64`, `_aarch64`...); medição: `getpid` e a leitura empatam, o relógio fica na libc.
- **EN** — libc-free, L0/L1 (29/11): `ofs/tools/xenolith_sys.ofs` generates the Linux syscall reserve (`ofs/stdlib/xenolith_reserva/sys_linux_*.ofs`, x86-64 and aarch64) from the system headers; `xen_sys` gains the direct path (syscall through `quartz`, `xen_sys_direta_*`) and the Metamorphosis (`OFS_METAMORFOSE=libc|direta|sombra`, report with `ofs metamorfose relatorio`); `attach` picks the variant by architecture (`_linux_x86_64`, `_aarch64`...); measured: `getpid` and reading tie, the clock stays on libc.
- **ES** — sin libc, L0/L1 (29/11): `ofs/tools/xenolith_sys.ofs` genera la reserva de syscalls de Linux (`ofs/stdlib/xenolith_reserva/sys_linux_*.ofs`, x86-64 y aarch64) desde las cabeceras del sistema; `xen_sys` gana la vía directa (syscall por `quartz`, `xen_sys_direta_*`) y la Metamorfosis (`OFS_METAMORFOSE=libc|direta|sombra`, informe con `ofs metamorfose relatorio`); `attach` elige la variante por arquitectura (`_linux_x86_64`, `_aarch64`...); medido: `getpid` y la lectura empatan, el reloj se queda en la libc.
- **PT** — xenolith (29/11, fechamento): ponteiro para função como parâmetro vira `stone` (callback), ponteiro para tipo opaco e funções com `()` e nomes com `__` entram; `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` e `__system_property_get` saem da mão na stdlib Android; cache do xenolith com arquivos auxiliares por processo (builds simultâneos com o mesmo cabeçalho) e teste de 4 builds ao mesmo tempo.
- **EN** — xenolith (29/11, closing): a function-pointer parameter becomes `stone` (callback); opaque-type pointers, `()` functions and `__` names come in; `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` and `__system_property_get` leave the hand-written Android stdlib; xenolith cache with per-process side files (simultaneous builds of the same header) and a test of 4 builds at once.
- **ES** — xenolith (29/11, cierre): un parámetro de puntero a función pasa a `stone` (callback); los punteros a tipo opaco, las funciones con `()` y los nombres con `__` entran; `ALooper_*`, `AChoreographer_*`, `AInputQueue_attachLooper`, `AConfiguration_*`, `AAudioStreamBuilder_setDataCallback`, `__android_log_write` y `__system_property_get` salen de la stdlib Android escrita a mano; caché del xenolith con archivos auxiliares por proceso (builds simultáneos con la misma cabecera) y prueba de 4 builds a la vez.
- **PT** — compilador (29/11, F3 pendências): inteiro (literal, negativo ou expressão) passado a parâmetro `u8`/`i8`/`i16`/`i32`/`u32` de `extern`/`rift` sai coagido ao tipo declarado (antes o IR chamava com `i64` contra a declaração); teste `extern_arg_estreito`.
- **EN** — compiler (29/11, F3 items): an integer (literal, negative or expression) passed to a `u8`/`i8`/`i16`/`i32`/`u32` parameter of `extern`/`rift` is converted to the declared type (the IR used to call with `i64` against the declaration); test `extern_arg_estreito`.
- **ES** — compilador (29/11, pendientes F3): un entero (literal, negativo o expresión) pasado a un parámetro `u8`/`i8`/`i16`/`i32`/`u32` de `extern`/`rift` se convierte al tipo declarado (antes el IR llamaba con `i64` frente a la declaración); prueba `extern_arg_estreito`.
- **PT** — compilador (29/11, F3 (a)): inteiro guardado em `*T` sem `as` vira `[AVISO DE PONTEIRO]` (data de virada 2027-03-16; `[ERRO DE PONTEIRO]` com `OFS_STRICT_FAULT=1`); a stdlib foi corrigida (13 arquivos, 134 sítios, com `as *T` dentro de `fracture` ou um helper local de `dlsym`); a checagem estrita da stdlib não tem mais esse erro.
- **EN** — compiler (29/11, F3 (a)): an integer stored in `*T` without `as` is now `[AVISO DE PONTEIRO]` (turns into an error on 2027-03-16; `[ERRO DE PONTEIRO]` with `OFS_STRICT_FAULT=1`); the stdlib was fixed (13 files, 134 sites, with `as *T` inside `fracture` or a local `dlsym` helper); the strict stdlib check no longer reports it.
- **ES** — compilador (29/11, F3 (a)): un entero guardado en `*T` sin `as` pasa a `[AVISO DE PONTEIRO]` (se vuelve error el 2027-03-16; `[ERRO DE PONTEIRO]` con `OFS_STRICT_FAULT=1`); la stdlib se corrigió (13 archivos, 134 puntos, con `as *T` dentro de `fracture` o un helper local de `dlsym`); la comprobación estricta de la stdlib ya no lo reporta.
- **PT** — compilador (29/11, F3 (b)): o tipo dos literais no llvmgen é lido da anotação do typeck (`lit_annot_type`), com o valor antigo só se a anotação faltar; IR idêntico nos 268 arquivos do corpus (regress, exemplos, bench, Moon e Migmatite).
- **EN** — compiler (29/11, F3 (b)): the literal types in llvmgen are read from the typeck annotation (`lit_annot_type`), with the old constant only when the annotation is missing; identical IR across the 268 corpus files (regress, examples, bench, Moon and Migmatite).
- **ES** — compilador (29/11, F3 (b)): los tipos de los literales en llvmgen se leen de la anotación del verificador de tipos (`lit_annot_type`), con la constante antigua solo si falta la anotación; IR idéntico en los 268 archivos del corpus (regress, ejemplos, bench, Moon y Migmatite).
- **PT** — `ofs run` aarch64 (29/11, item 4): struct maior que 16 bytes devolvido pela memória (sret) no FFI do interpretador, pelo trampolim `__ofs_ffi_sret` (ponteiro do resultado em `x8`); conferido no aparelho com `ofs/tests/abi/struct_c.ofs` (igual ao `.expected`).
- **EN** — `ofs run` aarch64 (29/11, item 4): a struct larger than 16 bytes returned through memory (sret) in the interpreter's FFI, through the `__ofs_ffi_sret` trampoline (result pointer in `x8`); checked on the device with `ofs/tests/abi/struct_c.ofs` (matches `.expected`).
- **ES** — `ofs run` aarch64 (29/11, item 4): struct mayor que 16 bytes devuelto por memoria (sret) en el FFI del intérprete, por el trampolín `__ofs_ffi_sret` (puntero del resultado en `x8`); comprobado en el dispositivo con `ofs/tests/abi/struct_c.ofs` (igual a `.expected`).
- **PT** — fossil (29/11, item 5): `ir <linha>` sem ocorrência à frente fica no passo do pedido com aviso (não vai ao fim do programa); `estrato` mostra Array e monolith de várias linhas (itens com 8 espaços, fechamento com 4) e o parser do DAP lê o bloco; testes `fossil` (5b, 5c) e `dap_test` (`checkEstrato`).
- **EN** — fossil (29/11, item 5): `ir <line>` with no occurrence ahead stays at the requesting step with a warning (it no longer runs to the end of the program); `estrato` shows multi-line Arrays and monoliths (items indented 8 spaces, closing at 4) and the DAP parser reads the block; tests `fossil` (5b, 5c) and `dap_test` (`checkEstrato`).
- **ES** — fossil (29/11, item 5): `ir <línea>` sin ocurrencia por delante queda en el paso de la petición con aviso (ya no llega al final del programa); `estrato` muestra Array y monolith de varias líneas (elementos con 8 espacios, cierre con 4) y el parser del DAP lee el bloque; pruebas `fossil` (5b, 5c) y `dap_test` (`checkEstrato`).
- **PT** — xenolith (29/11): `net` lê `sys/socket.h`, `netinet/in.h`, `arpa/inet.h` e `netdb.h` pelos tipos do C (`int` → `i32`), com `htons` em OFS (`port_be`) e o `xen_sys` alinhado às mesmas assinaturas; `android`, `audio_android` e `android_http` leem o NDK pelo sysroot do alvo `android` (os `_nome` mantêm a assinatura; ALooper e Choreographer ficam à mão); `process` no Android sem `posix_spawn` (`process_android.ofs`, `fork` + `execvp`, testado no moto g8); `xen_wall_ns` (relógio de parede por `CLOCK_REALTIME`/FILETIME) e `chrono` sobre a camada (200 mil chamadas: 4,6 ms contra 4,8 ms).
- **EN** — xenolith (29/11): `net` reads `sys/socket.h`, `netinet/in.h`, `arpa/inet.h` and `netdb.h` with C types (`int` → `i32`), with `htons` in OFS (`port_be`) and `xen_sys` aligned to the same signatures; `android`, `audio_android` and `android_http` read the NDK through the `android` target sysroot (the `_name` wrappers keep their signature; ALooper and Choreographer stay by hand); `process` on Android without `posix_spawn` (`process_android.ofs`, `fork` + `execvp`, tested on the moto g8); `xen_wall_ns` (wall clock via `CLOCK_REALTIME`/FILETIME) and `chrono` on the layer (200k calls: 4.6 ms against 4.8 ms).
- **ES** — xenolith (29/11): `net` lee `sys/socket.h`, `netinet/in.h`, `arpa/inet.h` y `netdb.h` con los tipos de C (`int` → `i32`), con `htons` en OFS (`port_be`) y `xen_sys` alineado a las mismas firmas; `android`, `audio_android` y `android_http` leen el NDK por el sysroot del destino `android` (los `_nombre` mantienen la firma; ALooper y Choreographer quedan a mano); `process` en Android sin `posix_spawn` (`process_android.ofs`, `fork` + `execvp`, probado en el moto g8); `xen_wall_ns` (reloj de pared por `CLOCK_REALTIME`/FILETIME) y `chrono` sobre la capa (200 mil llamadas: 4,6 ms frente a 4,8 ms).
- **PT** — compilador (29/11): alvo `arm64-apple` usa a ABI AAPCS64 e `zeroext`/`signext` em `i8`/`i16` de extern, como o clang (conferido pelo IR, `ofs/tests/abi/apple_arm.sh`); sem `OFSCC_TARGET` num Mac, `attach {ofswin}` pega `_macos` (`OFS_HOST_OS`); `attach {F:x.ofs}` pega `x_<plataforma>.ofs` sem apontar para si mesmo; `net_none.ofs` (sem rede) no runtime `-none`.
- **EN** — compiler (29/11): the `arm64-apple` target uses the AAPCS64 ABI and `zeroext`/`signext` on extern `i8`/`i16`, as clang does (checked by IR, `ofs/tests/abi/apple_arm.sh`); with no `OFSCC_TARGET` on a Mac, `attach {ofswin}` picks `_macos` (`OFS_HOST_OS`); `attach {F:x.ofs}` picks `x_<platform>.ofs` without pointing at itself; `net_none.ofs` (no network) for the `-none` runtime.
- **ES** — compilador (29/11): el destino `arm64-apple` usa la ABI AAPCS64 y `zeroext`/`signext` en `i8`/`i16` de extern, como clang (comprobado por IR, `ofs/tests/abi/apple_arm.sh`); sin `OFSCC_TARGET` en un Mac, `attach {ofswin}` toma `_macos` (`OFS_HOST_OS`); `attach {F:x.ofs}` toma `x_<plataforma>.ofs` sin apuntar a sí mismo; `net_none.ofs` (sin red) para el runtime `-none`.
- **PT** — xenolith (29/11): `xen_sys` ganha IPv6 (POSIX e Windows): `getaddrinfo` com `AF_UNSPEC`, `connect`/`bind` pela família do fd, e `xen_connect_host`/`xen_listen_host` (teste `xenolith_net6`); `fs` lê e grava pela camada `xen_*`, sem piorar (50 MB, mediana de 5); `wlwin` pega a libc por `attach {xenolith:...}` (`close` segue como `_c_close`).
- **EN** — xenolith (29/11): `xen_sys` gains IPv6 (POSIX and Windows): `getaddrinfo` with `AF_UNSPEC`, `connect`/`bind` by the fd family, and `xen_connect_host`/`xen_listen_host` (test `xenolith_net6`); `fs` reads and writes through the `xen_*` layer, with no slowdown (50 MB, median of 5); `wlwin` takes libc through `attach {xenolith:...}` (`close` stays `_c_close`).
- **ES** — xenolith (29/11): `xen_sys` gana IPv6 (POSIX y Windows): `getaddrinfo` con `AF_UNSPEC`, `connect`/`bind` por la familia del fd, y `xen_connect_host`/`xen_listen_host` (prueba `xenolith_net6`); `fs` lee y escribe por la capa `xen_*`, sin empeorar (50 MB, mediana de 5); `wlwin` toma la libc por `attach {xenolith:...}` (`close` sigue como `_c_close`).
- **PT** — Windows (29/11): `plume`/`conduit`/`clasp` passam no wine (winpthreads estático no link mingw, sem `libwinpthread-1.dll`; condição de `conduit` inicializada na primeira espera, porque a zerada dava EINVAL e a espera nunca dormia); `audio_desktop` ganha o backend `waveout` (`winmm.dll` por `dlopen`, automático no Windows) testado no wine; `ofs/tests/windows_wine/run.sh` roda threads, alocação inline e áudio no wine.
- **EN** — Windows (29/11): `plume`/`conduit`/`clasp` pass under wine (winpthreads linked statically in the mingw link, no `libwinpthread-1.dll` needed; the `conduit` condition is initialized on the first wait, since a zeroed one returned EINVAL and the wait never slept); `audio_desktop` gets the `waveout` backend (`winmm.dll` via `dlopen`, automatic on Windows) tested under wine; `ofs/tests/windows_wine/run.sh` runs threads, inline allocation and audio under wine.
- **ES** — Windows (29/11): `plume`/`conduit`/`clasp` pasan en wine (winpthreads enlazado estáticamente en el link mingw, sin `libwinpthread-1.dll`; la condición de `conduit` se inicializa en la primera espera, porque la puesta a cero devolvía EINVAL y la espera nunca dormía); `audio_desktop` gana el backend `waveout` (`winmm.dll` por `dlopen`, automático en Windows) probado en wine; `ofs/tests/windows_wine/run.sh` ejecuta hilos, asignación en línea y audio en wine.
- **PT** — macOS (29/11): `ofswin` ganha a variante `ofswin_macos.ofs` (só cocoa, sem `x11win`/`wlwin`; `attach {ofswin}` com `OFSCC_TARGET` apple); `cocoa_macos` sem `strdup` por tecla, `set_cursor` com `NSCursor` e y do mouse medido na view; `audio_desktop` ganha o backend `audioqueue` (AudioToolbox por `dlopen`, escolhido sozinho no Apple); o job `test-macos-cocoa` roda o smoke do ofswin e o audio null.
- **EN** — macOS (29/11): `ofswin` gets the `ofswin_macos.ofs` variant (cocoa only, without `x11win`/`wlwin`; `attach {ofswin}` with `OFSCC_TARGET` apple); `cocoa_macos` has no per-key `strdup`, `set_cursor` uses `NSCursor` and the mouse y is measured from the view; `audio_desktop` gets the `audioqueue` backend (AudioToolbox via `dlopen`, picked automatically on Apple); the `test-macos-cocoa` job runs the ofswin smoke and audio null.
- **ES** — macOS (29/11): `ofswin` gana la variante `ofswin_macos.ofs` (solo cocoa, sin `x11win`/`wlwin`; `attach {ofswin}` con `OFSCC_TARGET` apple); `cocoa_macos` sin `strdup` por tecla, `set_cursor` con `NSCursor` y la y del ratón medida en la vista; `audio_desktop` gana el backend `audioqueue` (AudioToolbox por `dlopen`, elegido solo en Apple); el job `test-macos-cocoa` ejecuta el smoke de ofswin y el audio null.
- **PT** — Android (29/11): a apresentação do Vulkan usa MAILBOX quando o aparelho oferece (senão FIFO), e a esfera de 51 200 triângulos deixa de esperar o vsync no `acquire` (quadro medido de ~10,9 para ~1,6 ms de CPU); o cache de conteúdo da OAL copia o bloco com um só `memcpy`; Moon com p99 de 10,1 ms em 5 min sem carga.
- **EN** — Android (29/11): Vulkan presentation uses MAILBOX when the device offers it (FIFO otherwise), so the 51,200-triangle sphere no longer waits for vsync in `acquire` (measured frame ~10.9 → ~1.6 ms of CPU); the OAL content cache copies the block with one `memcpy`; Moon p99 10.1 ms in 5 min with no load.
- **ES** — Android (29/11): la presentación de Vulkan usa MAILBOX cuando el dispositivo lo ofrece (si no, FIFO), y la esfera de 51 200 triángulos deja de esperar el vsync en `acquire` (cuadro medido de ~10,9 a ~1,6 ms de CPU); el caché de contenido de la OAL copia el bloque con un solo `memcpy`; Moon con p99 de 10,1 ms en 5 min sin carga.
- **PT** — Compilador (29/11): struct por valor na ABI C (`monolith layout(c)` em `extern`/`rift`), SysV x86-64 e AAPCS64 no nativo (IR conferido com o clang e executado no qemu) e no `ofs run`; `[ERRO DE ABI]` no Windows; `etch_split` e `etch_eof()`, e o EOF de `ofs_read_line` (antes lia 4095 bytes de lixo no fim da entrada); `inet_addr` no xenolith (`in_addr_t`) e nomes pelo `getaddrinfo` no `xen_sys` (só IPv4); testes `ofs/tests/abi` e `xenolith_inet`.
- **EN** — Compiler (29/11): struct by value in the C ABI (`monolith layout(c)` in `extern`/`rift`), SysV x86-64 and AAPCS64 natively (IR checked against clang and run under qemu) and in `ofs run`; `[ERRO DE ABI]` on Windows; `etch_split` and `etch_eof()`, and the `ofs_read_line` EOF (it used to read 4095 junk bytes at end of input); `inet_addr` in xenolith (`in_addr_t`) and name resolution via `getaddrinfo` in `xen_sys` (IPv4 only); tests `ofs/tests/abi` and `xenolith_inet`.
- **ES** — Compilador (29/11): struct por valor en la ABI de C (`monolith layout(c)` en `extern`/`rift`), SysV x86-64 y AAPCS64 en nativo (IR comparado con clang y ejecutado en qemu) y en `ofs run`; `[ERRO DE ABI]` en Windows; `etch_split` y `etch_eof()`, y el EOF de `ofs_read_line` (antes leía 4095 bytes basura al final de la entrada); `inet_addr` en xenolith (`in_addr_t`) y resolución de nombres con `getaddrinfo` en `xen_sys` (solo IPv4); pruebas `ofs/tests/abi` y `xenolith_inet`.
- **PT** — Compilador e runtime (29/11): `attach {x}` escolhe `x_macos`/`x_darwin`, `x_android` e `x_none` pelo `OFSCC_TARGET` (além de `x_windows`); contrato da runtime no `-none` documentado e testado (`ofs/tests/none_contract`); cache do `char_at` invalidado entre threads (contador atômico); `OFSCC_MODE=build-ir` respeita `OFS_OPT`; xenolith: `posix_spawn*` pelo `spawn.h` (`process.ofs` sem declaração à mão), filtro de nomes ignora comentários e strings, escrita atômica do cache e chave `v6`.
- **EN** — Compiler and runtime (29/11): `attach {x}` picks `x_macos`/`x_darwin`, `x_android` and `x_none` by `OFSCC_TARGET` (besides `x_windows`); the `-none` runtime contract is documented and tested (`ofs/tests/none_contract`); the `char_at` cache is invalidated across threads (atomic counter); `OFSCC_MODE=build-ir` honors `OFS_OPT`; xenolith: `posix_spawn*` from `spawn.h` (`process.ofs` no longer hand-declares them), name filter ignores comments and strings, atomic cache writes and key `v6`.
- **ES** — Compilador y runtime (29/11): `attach {x}` elige `x_macos`/`x_darwin`, `x_android` y `x_none` según `OFSCC_TARGET` (además de `x_windows`); el contrato de la runtime en `-none` está documentado y probado (`ofs/tests/none_contract`); el caché de `char_at` se invalida entre hilos (contador atómico); `OFSCC_MODE=build-ir` respeta `OFS_OPT`; xenolith: `posix_spawn*` por `spawn.h` (`process.ofs` sin declaración a mano), el filtro de nombres ignora comentarios y cadenas, escritura atómica del caché y clave `v6`.
- **PT** — Sistema (29/11): rede e threads na camada de sistema do xenolith (`xen_socket`, `xen_bind`, `xen_connect`, `xen_send`, `xen_recv`, `xen_thread_create`, `xen_mutex_*`, nos dois sistemas, testado no wine); áudio de desktop por ALSA e PulseAudio (`audio_desktop.ofs`, `OFS_AUDIO=pulse|alsa|wav|null`); `flux` com literal decimal corrigido; deadlock de plumes vivas e `plume` sem `join()` no `ofs run`; Vulkan com 2 quadros em voo; LTO e PGO medidos e não adotados.
- **EN** — System (29/11): networking and threads in the xenolith system layer (`xen_socket`, `xen_bind`, `xen_connect`, `xen_send`, `xen_recv`, `xen_thread_create`, `xen_mutex_*`, on both systems, tested under wine); desktop audio via ALSA and PulseAudio (`audio_desktop.ofs`, `OFS_AUDIO=pulse|alsa|wav|null`); decimal `flux` literal fixed; deadlock with live plumes and `plume` without `join()` in `ofs run`; Vulkan with 2 frames in flight; LTO and PGO measured and not adopted.
- **ES** — Sistema (29/11): red e hilos en la capa de sistema de xenolith (`xen_socket`, `xen_bind`, `xen_connect`, `xen_send`, `xen_recv`, `xen_thread_create`, `xen_mutex_*`, en los dos sistemas, probado con wine); sonido de escritorio por ALSA y PulseAudio (`audio_desktop.ofs`, `OFS_AUDIO=pulse|alsa|wav|null`); literal `flux` decimal corregido; deadlock de plumes vivas y `plume` sin `join()` en `ofs run`; Vulkan con 2 cuadros en vuelo; LTO y PGO medidos y no adoptados.
- **PT** — X4b (xenolith, Termux e Android sem clang): o leitor próprio lê o Linux aarch64 e o Android aarch64 (Termux e bionic), com predefinidos próprios (`__ANDROID__`, `__BIONIC__`, `__ANDROID_API__` 26) e as pastas `$PREFIX/include` e `$PREFIX/include/aarch64-linux-android`; `stddef.h`, `stdarg.h`, `stdbool.h`, `limits.h` e `float.h` são embutidos. Reserva por cabeçalho (`ofs/stdlib/xenolith_reserva/`): se nem o leitor nem o clang leem um cabeçalho, sai `AVISO DE XENOLITH` e a declaração da reserva entra, então `chrono`, `random`, `process` e `tls` compilam sem clang. `OFS_XENOLITH_HOST` finge o host. Os cabeçalhos do Android aarch64 batem com o clang do NDK (`aarch64-linux-android26`) nas declarações que a stdlib usa; as diferenças de `size_t` de retorno estão em `LANGUAGE_REFERENCE.md`. Pacote Termux testado no moto g(8) pelo binário do pacote, sem clang (não houve Termux no aparelho).
- **PT** — Migração (29/11, xenolith): `tls`, `chrono`, `random` e `process` leem libc pelos cabeçalhos do sistema (`attach {xenolith:...}`), sem `extern` à mão; o que não sai do cabeçalho (`inet_addr`, `posix_spawn*`, `open`, `getrandom` no Android API 26) continua à mão, e `net` fica à mão porque o runtime o usa. `throw` não capturado vai para o stderr (rc 1) nos dois modos; `echo(a, b, ...)` no nativo concatena como o `ofs run` (antes imprimia só o primeiro argumento) e `echo` de `flux` deixou de falhar no nativo; `onde` do fossil mostra o caminho completo e a pilha de quadros, e o DAP usa essa pilha; xenolith: alvo Android lê o sysroot do NDK (`OFS_XENOLITH_NDK`), o leitor próprio só lê no Linux x86_64, ponteiro para typedef opaco vira `*stone`, cabeçalho repetido entra uma vez só.
- **EN** — Migration (29/11, xenolith): `tls`, `chrono`, `random` and `process` read libc from the system headers (`attach {xenolith:...}`), with no hand-written `extern`; what the header does not provide (`inet_addr`, `posix_spawn*`, `open`, `getrandom` on Android API 26) stays hand-written, and `net` stays hand-written because the runtime uses it. An uncaught `throw` goes to stderr (rc 1) in both modes; `echo(a, b, ...)` in native concatenates like `ofs run` (it printed only the first argument) and `echo` of `flux` no longer fails in native; the fossil `onde` shows the full path and the frame stack, and the DAP uses that stack; xenolith: the Android target reads the NDK sysroot (`OFS_XENOLITH_NDK`), the own reader reads only on Linux x86_64, a pointer to an opaque typedef becomes `*stone`, a repeated header enters once.
- **ES** — Migración (29/11, xenolith): `tls`, `chrono`, `random` y `process` leen libc por los cabeceras del sistema (`attach {xenolith:...}`), sin `extern` a mano; lo que el cabecero no da (`inet_addr`, `posix_spawn*`, `open`, `getrandom` en Android API 26) sigue a mano. El `throw` no capturado va a stderr (rc 1) en los dos modos; `echo(a, b, ...)` en nativo concatena como `ofs run` (antes imprimía solo el primer argumento) y el `echo` de `flux` dejó de fallar en nativo; el `onde` del fossil muestra la ruta completa y la pila de marcos, y el DAP usa esa pila; xenolith: el destino Android lee el sysroot del NDK (`OFS_XENOLITH_NDK`), el lector propio solo lee en Linux x86_64, un puntero a typedef opaco pasa a `*stone`, un cabecero repetido entra una sola vez.
- **PT** — Ferramentas (29/11): LSP com referências e renomear pelos arquivos que anexam o arquivo, diagnósticos de anexados mesclados (o aberto não é sobrescrito) e `x.m()` com definição; DAP com `next`, `stepIn` e `stepOut` distintos, pilha inferida pelos passos, breakpoint por caminho e `args` (`ofs run` e `ofs fossil` aceitam `-- args`); `ofs.ps1` com `OFS_OPT`, `--debug`, `lsp`, `symbols` e `translate` de C; formatador com `habit`, `plume` e genéricos de usuário (`Caixa<T>` não vira `Caixa < T >`); destaque OLL com as palavras do `lang.js`; refract recusa `plume` com teste.
- **EN** — Tools (29/11): LSP references and rename across the files that attach the file, merged diagnostics for attached files (the open one is not overwritten) and `x.m()` with a definition; DAP with distinct `next`, `stepIn` and `stepOut`, a stack inferred from the steps, breakpoints by path and `args` (`ofs run` and `ofs fossil` accept `-- args`); `ofs.ps1` with `OFS_OPT`, `--debug`, `lsp`, `symbols` and C `translate`; formatter with `habit`, `plume` and user generics (`Caixa<T>` no longer becomes `Caixa < T >`); OLL highlighting with the `lang.js` words; refract refuses `plume` with a test.
- **ES** — Herramientas (29/11): LSP con referencias y renombrar por los archivos que anexan el archivo, diagnósticos de anexados combinados (el abierto no se sobrescribe) y `x.m()` con definición; DAP con `next`, `stepIn` y `stepOut` distintos, pila inferida de los pasos, breakpoint por ruta y `args` (`ofs run` y `ofs fossil` aceptan `-- args`); `ofs.ps1` con `OFS_OPT`, `--debug`, `lsp`, `symbols` y `translate` de C; formateador con `habit`, `plume` y genéricos de usuario (`Caixa<T>` ya no sale como `Caixa < T >`); resaltado OLL con las palabras de `lang.js`; refract rechaza `plume` con prueba.

- **PT** — G3 (Android): `debug.ofs.autoscroll` (1 ou 2) gera a rolagem pelo próprio app, sem `input swipe`, e a medição em 5 min separa o driver de toque do app (toque até o quadro p50 de 30 ms para 12–17 ms; zero quadros acima de 33 ms no autoscroll). G5 (3D): backend Vulkan (`OFS_GPU=vulkan`) com profundidade, buffers e push constants; `gpu3d.sh` com hashes Vulkan, `gpu.open_native` na janela Android pelo Vulkan e a esfera de 51 200 triângulos a 59–60 FPS no moto g(8).
- **EN** — G3 (Android): `debug.ofs.autoscroll` (1 or 2) generates the scrolling from the app itself, without `input swipe`, and the 5-minute measurement separates the touch driver from the app (touch-to-frame p50 from 30 ms to 12–17 ms; zero frames above 33 ms with autoscroll). G5 (3D): Vulkan backend (`OFS_GPU=vulkan`) with depth, buffers and push constants; `gpu3d.sh` with Vulkan hashes, `gpu.open_native` on an Android window through Vulkan, and the 51,200-triangle sphere at 59–60 FPS on the moto g(8).
- **ES** — G3 (Android): `debug.ofs.autoscroll` (1 o 2) genera el desplazamiento desde la propia app, sin `input swipe`, y la medición de 5 min separa el controlador de toque de la app (toque hasta el cuadro p50 de 30 ms a 12–17 ms; cero cuadros por encima de 33 ms con autoscroll). G5 (3D): backend Vulkan (`OFS_GPU=vulkan`) con profundidad, buffers y constantes de empuje; `gpu3d.sh` con hashes Vulkan, `gpu.open_native` en la ventana Android por Vulkan y la esfera de 51 200 triángulos a 59–60 FPS en el moto g(8).
- **PT** — Pendências do compilador (28/11): `p.campo`, `(*p).x` e `p.campo = v` com ponteiro para monolith (nativo e `ofs run`); `(f()) as T;` executa a chamada; `forge p: *T;` global sem valor vira `null`; `return` de vein estreita (`-> i32`, `u8`...) trunca no `ofs run`; FFI variádica e genérica com até 16 argumentos (`printf` com mais extras); `ofs_alloc`/`ofs_free` chamáveis no `ofs run` sem `extern`; `extern` sem símbolo só erra quando é chamado; `ofs translate` com `->` e `&s` em ponteiro para struct; `target triple` antes das globais de erro (Android e freestanding, `thread_local`); coluna dos diagnósticos no início do token, em caracteres (LSP ajustado); cache de `ofs_str_char_at` invalidado nas chamadas FFI com `obsidian`; `OFS_PROGRESS=json` em `run`, `tokens`, `ast` e `refract`; `ofs symbols` com chamadas de método e instâncias de genérico. Pendentes: struct por valor no Rift e anexo condicional por alvo.
- **EN** — Compiler pendencies (28/11): `p.field`, `(*p).x` and `p.field = v` through a pointer to monolith (native and `ofs run`); `(f()) as T;` runs the call; a global `forge p: *T;` without value is `null`; narrow vein returns (`-> i32`, `u8`...) truncate in `ofs run`; variadic and generic FFI with up to 16 arguments (`printf` with more extras); `ofs_alloc`/`ofs_free` callable in `ofs run` without `extern`; a missing `extern` symbol fails only when called; `ofs translate` handles `->` and `&s` on struct pointers; `target triple` before the error globals (Android and freestanding, `thread_local`); diagnostic column at the start of the token, in characters (LSP adjusted); `ofs_str_char_at` cache invalidated on FFI calls with `obsidian` arguments; `OFS_PROGRESS=json` in `run`, `tokens`, `ast` and `refract`; `ofs symbols` with method calls and generic instances. Pending: struct by value in Rift and per-target conditional attach.
- **ES** — Pendientes del compilador (28/11): `p.campo`, `(*p).x` y `p.campo = v` con puntero a monolith (nativo y `ofs run`); `(f()) as T;` ejecuta la llamada; un `forge p: *T;` global sin valor es `null`; los retornos de vein estrechos (`-> i32`, `u8`...) truncan en `ofs run`; FFI variádica y genérica con hasta 16 argumentos (`printf` con más extras); `ofs_alloc`/`ofs_free` llamables en `ofs run` sin `extern`; un `extern` sin símbolo solo falla cuando se llama; `ofs translate` con `->` y `&s` en punteros a struct; `target triple` antes de las globales de error (Android y freestanding, `thread_local`); la columna de los diagnósticos al inicio del token, en caracteres (LSP ajustado); caché de `ofs_str_char_at` invalidada en las llamadas FFI con `obsidian`; `OFS_PROGRESS=json` en `run`, `tokens`, `ast` y `refract`; `ofs symbols` con llamadas de método e instancias de genérico. Pendientes: struct por valor en Rift y anexo condicional por objetivo.
- **PT** — G5 (3D): carregador glTF 2.0 (`gltf.ofs`: `.gltf` com buffer embutido ou externo e `.glb`; malha, normais, UV e textura base PNG), `gpu3d.mesh_new`/`mesh_put_*`, `gpu_gles.get_proc` e `png.pixels`; exemplo `gltf_viewer.ofs`, que abre na janela X11. No moto g(8), a cena de 51 200 triângulos roda a 59–60 FPS (média de 10,8 ms por quadro). Testes: `ofs/tests/gpu/gltf_malha.ofs`, `gltf_textura.ofs`.
- **EN** — G5 (3D): glTF 2.0 loader (`gltf.ofs`: `.gltf` with embedded or external buffer, and `.glb`; mesh, normals, UV and PNG base texture), `gpu3d.mesh_new`/`mesh_put_*`, `gpu_gles.get_proc` and `png.pixels`; example `gltf_viewer.ofs`, which opens in the X11 window. On the moto g(8), the 51,200-triangle scene runs at 59–60 FPS (10.8 ms average per frame). Tests: `ofs/tests/gpu/gltf_malha.ofs`, `gltf_textura.ofs`.
- **ES** — G5 (3D): cargador glTF 2.0 (`gltf.ofs`: `.gltf` con buffer incrustado o externo, y `.glb`; malla, normales, UV y textura base PNG), `gpu3d.mesh_new`/`mesh_put_*`, `gpu_gles.get_proc` y `png.pixels`; ejemplo `gltf_viewer.ofs`, que abre en la ventana X11. En el moto g(8), la escena de 51 200 triángulos corre a 59–60 FPS (10,8 ms de media por cuadro). Pruebas: `ofs/tests/gpu/gltf_malha.ofs`, `gltf_textura.ofs`.
- **PT** — Otimização do IR, 3ª etapa (roadmap, seção 5): o caminho lento de `a[i]` e `a[i] = v` (`elem_size` diferente de 8) sai em linha, sem chamada ao runtime, e a cópia do `set` é um laço de bytes `volatile`; assim o LLVM tira `len`/`data` do laço do `sort`. `sort` 9,1 → 7,5 ms (1,08x do C); `alloc` 1,09x. Índice fora do limite no meio de um laço quente segue com a mesma mensagem e rc 1 nos dois modos. Testes: `ofs/tests/regress/arr_esz_slow.ofs`, `arr_oob_hot_loop.ofs`, `arr_oob_esz_hot_loop.ofs`.
- **EN** — IR optimization, 3rd step (roadmap, section 5): the slow path of `a[i]` and `a[i] = v` (`elem_size` other than 8) is inline, with no runtime call, and the `set` copy is a `volatile` byte loop; so LLVM hoists `len`/`data` out of the `sort` loop. `sort` 9.1 → 7.5 ms (1.08x of C); `alloc` 1.09x. An index out of bounds in the middle of a hot loop keeps the same message and rc 1 in both modes. Tests: `ofs/tests/regress/arr_esz_slow.ofs`, `arr_oob_hot_loop.ofs`, `arr_oob_esz_hot_loop.ofs`.
- **ES** — Optimización del IR, 3.ª etapa (roadmap, sección 5): la ruta lenta de `a[i]` y `a[i] = v` (`elem_size` distinto de 8) sale en línea, sin llamada al runtime, y la copia del `set` es un bucle de bytes `volatile`; así LLVM saca `len`/`data` del bucle de `sort`. `sort` 9,1 → 7,5 ms (1,08x de C); `alloc` 1,09x. Un índice fuera del límite en medio de un bucle caliente mantiene el mismo mensaje y rc 1 en ambos modos. Pruebas: `ofs/tests/regress/arr_esz_slow.ofs`, `arr_oob_hot_loop.ofs`, `arr_oob_esz_hot_loop.ofs`.
- **PT** — Otimização do IR, 2ª etapa (roadmap, seção 5): alocação e liberação de arrays `[...]` saem inline no nativo (malloc/free direto; a arena do `bedrock` continua por `ofs_alloc`), `elem_size` do cabeçalho de array é invariante (o laço de `sort` perde a checagem). `alloc` 11,2 → 8,1 ms (1,09x do C), `sort` 10,4 → 9,0 ms (1,27x). Testes de paridade e regress passam a compilar o nativo com `-O2` (`OFS_TEST_OPT`, padrão 2). Teste: `ofs/tests/regress/opt_alloc_inline.ofs`.
- **EN** — IR optimization, 2nd step (roadmap, section 5): `[...]` array allocation and free are inlined in native code (direct malloc/free; `bedrock` arenas still go through `ofs_alloc`), and the array header `elem_size` is invariant (the `sort` loop drops its check). `alloc` 11.2 → 8.1 ms (1.09x of C), `sort` 10.4 → 9.0 ms (1.27x). The parity and regress tests now build native code with `-O2` (`OFS_TEST_OPT`, default 2). Test: `ofs/tests/regress/opt_alloc_inline.ofs`.
- **ES** — Optimización del IR, 2.ª etapa (roadmap, sección 5): la asignación y liberación de arrays `[...]` salen en línea en el nativo (malloc/free directos; las arenas de `bedrock` siguen por `ofs_alloc`), y `elem_size` cabecera de array es invariante (el bucle de `sort` pierde la comprobación). `alloc` 11,2 → 8,1 ms (1,09x de C), `sort` 10,4 → 9,0 ms (1,27x). Las pruebas de paridad y regress pasan a compilar el nativo con `-O2` (`OFS_TEST_OPT`, por defecto 2). Prueba: `ofs/tests/regress/opt_alloc_inline.ofs`.
- **PT** — Otimização do IR (roadmap, seção 5): `OFS_OPT=0|1|2|3|s` no `ofs build` (padrão `2`; `--debug` = `OFS_OPT=0`). O IR ganha TBAA nos arrays, caminhos de erro `noreturn`, guardas de divisão com `select` (`INT_MIN / -1` dá `INT_MIN` e `% -1` dá `0`, sem SIGFPE), contagem de shift mascarada pela largura (`1 << 64` vale `1`) e conversão de ponto flutuante para inteiro saturante (NaN vira `0`). O runtime `magma` sai em `-O2`. A mesma semântica vale em `ofs run` e `ofs build`. Quebra: o valor de conversão fora da faixa mudou (antes era o do x86, como `INT_MIN`). Também: `i++`/`i--` em variável `i32`, `u8`, `crystal` etc. usava `i64` e gravava 8 bytes (o `-O2` lia o valor como indefinido); agora usa o tipo declarado. Acesso a array nulo no `ofs run` sai com a mesma mensagem do nativo (`ofs: acesso a array nulo`, código 1). Testes: `ofs/tests/opt/opt_semantica.ofs`.
- **EN** — IR optimization (roadmap, section 5): `OFS_OPT=0|1|2|3|s` in `ofs build` (default `2`; `--debug` = `OFS_OPT=0`). The IR gains array TBAA, `noreturn` error paths, division guards with `select` (`INT_MIN / -1` gives `INT_MIN` and `% -1` gives `0`, no SIGFPE), shift counts masked by the type width (`1 << 64` is `1`), and saturating float-to-integer conversion (NaN becomes `0`). The `magma` runtime is built at `-O2`. The same semantics hold in `ofs run` and `ofs build`. Breaking: out-of-range conversion results changed (before, they were whatever x86 returned, such as `INT_MIN`). Tests: `ofs/tests/opt/opt_semantica.ofs`.
- **ES** — Optimización del IR (roadmap, sección 5): `OFS_OPT=0|1|2|3|s` en `ofs build` (por defecto `2`; `--debug` = `OFS_OPT=0`). El IR gana TBAA en los arrays, rutas de error `noreturn`, guardas de división con `select` (`INT_MIN / -1` da `INT_MIN` y `% -1` da `0`, sin SIGFPE), contador de desplazamiento enmascarado por el ancho del tipo (`1 << 64` vale `1`) y conversión de punto flotante a entero saturante (NaN pasa a `0`). El runtime `magma` sale en `-O2`. La misma semántica vale en `ofs run` y `ofs build`. Ruptura: cambió el valor de conversión fuera de rango (antes era el de x86, como `INT_MIN`). Pruebas: `ofs/tests/opt/opt_semantica.ofs`.
- **PT** — X4 (xenolith, leitor próprio): `ofs/ofscc/cread.ofs` lê os cabeçalhos C sem clang (pré-processador com `#include`, `#define` com `#` e `##`, `#if`/`#elif`/`defined()`, guardas e `#pragma once`, `__has_include`; declarações de `typedef`, `struct`/`union`/`enum`, protótipos e variádicas). `OFS_XENOLITH_READER=own|clang|auto` (padrão `auto`: o leitor próprio e, se ele falhar, o clang), `OFS_XENOLITH_INCDIRS` com as pastas de sistema. Os 15 cabeçalhos da libc testados dão as mesmas funções e constantes do clang; `ofs translate` (X3) continua no clang.
- **EN** — X4 (xenolith, own reader): `ofs/ofscc/cread.ofs` reads C headers without clang (preprocessor with `#include`, `#define` with `#` and `##`, `#if`/`#elif`/`defined()`, guards and `#pragma once`, `__has_include`; `typedef`, `struct`/`union`/`enum`, prototypes and variadic declarations). `OFS_XENOLITH_READER=own|clang|auto` (default `auto`: the own reader and, if it fails, clang), `OFS_XENOLITH_INCDIRS` for the system folders. The 15 libc headers tested give the same functions and constants as clang; `ofs translate` (X3) stays on clang.
- **ES** — X4 (xenolith, lector propio): `ofs/ofscc/cread.ofs` lee las cabeceras de C sin clang (preprocesador con `#include`, `#define` con `#` y `##`, `#if`/`#elif`/`defined()`, guardas y `#pragma once`, `__has_include`; `typedef`, `struct`/`union`/`enum`, prototipos y variádicas). `OFS_XENOLITH_READER=own|clang|auto` (por defecto `auto`: el lector propio y, si falla, clang), `OFS_XENOLITH_INCDIRS` con las carpetas de sistema. Las 15 cabeceras de la libc probadas dan las mismas funciones y constantes que clang; `ofs translate` (X3) sigue con clang.
- **PT** — X3 (xenolith, tradutor): `ofs translate arquivo.c [-o saida.ofs]` traduz C para OFS pelo AST do clang (funções, structs, ponteiros, laços, `switch`, libc por `attach {xenolith:...}`); `attach {xenolith:c:lib.c}` traduz o `.c` na hora, com o cache do X1. O que não cabe vira comentário e aviso; função não traduzida em uso dá `ERRO DE XENOLITH`. Testes em `ofs/tests/translate/`.
- **EN** — X3 (xenolith, translator): `ofs translate file.c [-o out.ofs]` translates C to OFS through the clang AST (functions, structs, pointers, loops, `switch`, libc through `attach {xenolith:...}`); `attach {xenolith:c:lib.c}` translates the `.c` at build time, with the X1 cache. What does not fit becomes a comment and a warning; an untranslated function in use gives `ERRO DE XENOLITH`. Tests in `ofs/tests/translate/`.
- **ES** — X3 (xenolith, traductor): `ofs translate archivo.c [-o salida.ofs]` traduce C a OFS mediante el AST de clang (funciones, structs, punteros, bucles, `switch`, libc mediante `attach {xenolith:...}`); `attach {xenolith:c:lib.c}` traduce el `.c` al compilar, con la caché de X1. Lo que no cabe se vuelve comentario y aviso; una función no traducida en uso da `ERRO DE XENOLITH`. Pruebas en `ofs/tests/translate/`.
- **PT** — X2 (xenolith, parte 2): conflitos de `extern` com os cabeçalhos da libc resolvidos. A stdlib, as ferramentas e `ofscc/fileio.ofs` usam a assinatura do C real (`int` = `i32`, `FILE *` e `void *` = `*stone`, `size_t`/`long` = `stone`), e `dlopen(...) == 0` virou `== null`. Nova camada de sistema: `xen_open`, `xen_read`, `xen_write`, `xen_close`, `xen_seek`, `xen_size`, `xen_now_ns`, `xen_time` e `xen_sleep_ns`, em `runtime/xen_sys.ofs` (POSIX: Linux e macOS, com os wrappers da libc, não a `syscall()`) e `runtime/xen_sys_windows.ofs` (kernel32). Teste `extern_xen_todos_modulos`: toda a stdlib junto com os cabeçalhos, sem AVISO DE EXTERN. Ficaram de fora `ofscc/interpreter.ofs` (dlsym, dlopen, write, memset), que não é anexado a programas, e rede e threads.
- **PT** — X2 (xenolith nativo, parte 1): módulo `xenolith` com `xen_memcpy`, `xen_memmove`, `xen_memset`, `xen_memcmp`, `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr`, `xen_strdup`, `xen_alloc`, `xen_realloc` e `xen_free`, escritos em OFS dentro do magma (Linux e Windows), sem código copiado de libc. Medido no bench: o runtime segue na libc (as versões em OFS perdem no magma de Linux, montado em -O0). `memset` alinhado a `i32` (como no C) e `stdio.h`/`string.h` junto de `fs`, `process`, `net` e `sort` compilam sem AVISO DE EXTERN. `*T` guardado ou devolvido como `obsidian` sem `as` agora é AVISO DE PONTEIRO (erro com `OFS_STRICT_FAULT=1`), nos dois modos.
- **EN** — X2 (xenolith, part 2): `extern` conflicts with the libc headers resolved. The stdlib, the tools and `ofscc/fileio.ofs` use the real C signatures (`int` = `i32`, `FILE *` and `void *` = `*stone`, `size_t`/`long` = `stone`), and `dlopen(...) == 0` became `== null`. New system layer: `xen_open`, `xen_read`, `xen_write`, `xen_close`, `xen_seek`, `xen_size`, `xen_now_ns`, `xen_time` and `xen_sleep_ns`, in `runtime/xen_sys.ofs` (POSIX: Linux and macOS, with the libc wrappers, not `syscall()`) and `runtime/xen_sys_windows.ofs` (kernel32). Test `extern_xen_todos_modulos`: the whole stdlib with the headers, with no EXTERN WARNING. Left out: `ofscc/interpreter.ofs` (dlsym, dlopen, write, memset), which is not attached to programs, and networking and threads.
- **EN** — X2 (native xenolith, part 1): `xenolith` module with `xen_memcpy`, `xen_memmove`, `xen_memset`, `xen_memcmp`, `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr`, `xen_strdup`, `xen_alloc`, `xen_realloc` and `xen_free`, written in OFS inside magma (Linux and Windows), with no copied libc code. Measured on the bench: the runtime stays on libc (the OFS versions lose on the Linux magma, built at -O0). `memset` aligned to `i32` (as in C), and `stdio.h`/`string.h` together with `fs`, `process`, `net` and `sort` compile with no EXTERN WARNING. A `*T` stored or returned as `obsidian` without `as` is now a POINTER WARNING (an error with `OFS_STRICT_FAULT=1`), in both modes.
- **ES** — X2 (xenolith nativo, parte 1): módulo `xenolith` con `xen_memcpy`, `xen_memmove`, `xen_memset`, `xen_memcmp`, `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr`, `xen_strdup`, `xen_alloc`, `xen_realloc` y `xen_free`, escritos en OFS dentro de magma (Linux y Windows), sin código copiado de libc. Medido en el bench: el runtime sigue en libc (las versiones en OFS pierden en el magma de Linux, montado con -O0). `memset` alineado a `i32` (como en C), y `stdio.h`/`string.h` junto con `fs`, `process`, `net` y `sort` compilan sin AVISO DE EXTERN. Un `*T` guardado o devuelto como `obsidian` sin `as` pasa a ser AVISO DE PUNTERO (error con `OFS_STRICT_FAULT=1`), en los dos modos.
- **PT** — X1 (xenolith): `#attach {xenolith:stdio.h}` (e `{xenolith:./minha.h}`) lê o cabeçalho C pelo clang (`-ast-dump=json` e `-dM -E`) e gera `extern vein` e `const` sem nenhum `extern` escrito à mão, só com as declarações usadas; cache em `~/.cache/ofs/xenolith` (`OFS_XENOLITH_CLANG`, `OFS_XENOLITH_CFLAGS`, `OFS_XENOLITH_CACHE`); igual em `build`, `run` e `check`. Duas declarações do mesmo símbolo C com assinaturas diferentes viram erro de compilação (aviso até 2027-03-16, como os ponteiros), e a stdlib foi alinhada para não conflitar (`fs`, `process`, `pulse`, `x11win`, `geophone`, `oll_x11`, `wlwin`).
- **EN** — X1 (xenolith): `#attach {xenolith:stdio.h}` (and `{xenolith:./mine.h}`) reads the C header with clang (`-ast-dump=json` and `-dM -E`) and generates `extern vein` and `const` with no hand-written `extern`, only for the declarations the program uses; cache in `~/.cache/ofs/xenolith` (`OFS_XENOLITH_CLANG`, `OFS_XENOLITH_CFLAGS`, `OFS_XENOLITH_CACHE`); the same in `build`, `run` and `check`. Two declarations of the same C symbol with different signatures are now a compile error (a warning until 2027-03-16, like pointers), and the stdlib was aligned so it does not conflict.
- **ES** — X1 (xenolith): `#attach {xenolith:stdio.h}` (y `{xenolith:./mi.h}`) lee la cabecera de C con clang (`-ast-dump=json` y `-dM -E`) y genera `extern vein` y `const` sin ningún `extern` escrito a mano, solo con las declaraciones que usa el programa; caché en `~/.cache/ofs/xenolith` (`OFS_XENOLITH_CLANG`, `OFS_XENOLITH_CFLAGS`, `OFS_XENOLITH_CACHE`); igual en `build`, `run` y `check`. Dos declaraciones del mismo símbolo C con firmas distintas ahora son un error de compilación (aviso hasta 2027-03-16, como los punteros), y la stdlib se alineó para no entrar en conflicto.
- **PT** — Onda 6 (docs e ferramentas): exemplos de genéricos (`monolith Caixa<T>`) e de `webserver` corrigidos e conferidos com `ofs check` e `ofs run`; `docs/es/PERFORMANCE.md` criado; bloco trilíngue da navegação removido de `OAL_REFERENCE.md`; `ofs/ofscc` sem mudança; páginas HTML regeneradas pelo `src/site/src/build_site.ofs`; extensão com `Map`, `Conduit` e `Clasp` na gramática e em `lang.js` (hover, tipos), módulos `http` e `zip` na documentação do autocompletar, e snippets de `habit`, `impl`, `plume`, `seismic`, `layout`, `conduit`, `clasp` e genéricos
- **EN** — Wave 6 (docs and tools): generics (`monolith Caixa<T>`) and `webserver` examples fixed and checked with `ofs check` and `ofs run`; `docs/es/PERFORMANCE.md` created; trilingual navigation block removed from `OAL_REFERENCE.md`; HTML pages regenerated with `src/site/src/build_site.ofs`; extension with `Map`, `Conduit` and `Clasp` in the grammar and in `lang.js` (hover, types), `http` and `zip` module docs, and snippets for `habit`, `impl`, `plume`, `seismic`, `layout`, `conduit`, `clasp` and generics
- **ES** — Onda 6 (docs y herramientas): ejemplos de genéricos (`monolith Caja<T>`) y de `webserver` corregidos y verificados con `ofs check` y `ofs run`; `docs/es/PERFORMANCE.md` creado; bloque trilingüe de navegación eliminado de `OAL_REFERENCE.md`; páginas HTML regeneradas con `src/site/src/build_site.ofs`; extensión con `Map`, `Conduit` y `Clasp` en la gramática y en `lang.js` (hover, tipos), documentación de los módulos `http` y `zip` en el autocompletado, y snippets de `habit`, `impl`, `plume`, `seismic`, `layout`, `conduit`, `clasp` y genéricos
- **PT** — Onda 5 (ferramentas, editores): `ofs lsp` (servidor de linguagem por stdio, sem dependências: diagnósticos pelo `check` em JSON, definição, referências, renomear, completar e hover); cliente mínimo na extensão com `ofs.lsp.enabled` (padrão desligado); depurador DAP `ofs` sobre o fossil (paradas, passos, `stepBack` e `reverseContinue`, variáveis); testes em `ofs/tests/lsp/run.sh`
- **EN** — Wave 5 (tools, editors): `ofs lsp` (language server over stdio, no dependencies: `check` JSON diagnostics, definition, references, rename, completion and hover); minimal client in the extension behind `ofs.lsp.enabled` (off by default); `ofs` DAP debugger over fossil (breakpoints, steps, `stepBack` and `reverseContinue`, variables); tests in `ofs/tests/lsp/run.sh`
- **ES** — Onda 5 (herramientas, editores): `ofs lsp` (servidor de lenguaje por stdio, sin dependencias: diagnósticos con `check` en JSON, definición, referencias, renombrar, completar y hover); cliente mínimo en la extensión tras `ofs.lsp.enabled` (desactivado por defecto); depurador DAP `ofs` sobre el fossil (paradas, pasos, `stepBack` y `reverseContinue`, variables); pruebas en `ofs/tests/lsp/run.sh`
- **PT** — Onda 6 (F3, ponteiros tipados): ponteiro guardado em outro tipo de ponteiro sem `as` (`*u8` em `*stone`, em declaração, atribuição, argumento ou `return`) vira `[AVISO DE PONTEIRO]` no stderr, com a data de virada 2027-03-16; `OFS_STRICT_FAULT=1` já dá `[ERRO DE PONTEIRO]`. O `as` explícito segue permitido. Inteiro guardado em `obsidian` (`forge s: obsidian = 5`, argumento) é convertido pelo typeck nos dois modos (o nativo passava o inteiro como ponteiro e caía com SIGSEGV). `*Array<T>` mantém o tipo inteiro no texto do tipo (`*Array<stone>`). Exemplo `vitrine`: `ofs_alloc` declarado como `*stone`, igual ao stdlib. Testes: `ptr_*`, `text_store_stone`.
- **EN** — Wave 6 (F3, typed pointers): a pointer stored in another pointer type without `as` (`*u8` into `*stone`, in a declaration, assignment, argument or `return`) becomes `[AVISO DE PONTEIRO]` on stderr, with the 2027-03-16 cutoff; `OFS_STRICT_FAULT=1` already gives `[ERRO DE PONTEIRO]`. Explicit `as` is still allowed. An integer stored in `obsidian` (`forge s: obsidian = 5`, argument) is converted by the typeck in both modes (native used to pass the integer as a pointer and crash with SIGSEGV). `*Array<T>` keeps the full type text (`*Array<stone>`). Tests: `ptr_*`, `text_store_stone`.
- **ES** — Onda 6 (F3, punteros tipados): un puntero guardado en otro tipo de puntero sin `as` (`*u8` en `*stone`, en declaración, asignación, argumento o `return`) pasa a `[AVISO DE PONTEIRO]` en stderr, con fecha de cambio 2027-03-16; `OFS_STRICT_FAULT=1` ya da `[ERRO DE PONTEIRO]`. El `as` explícito sigue permitido. Un entero guardado en `obsidian` (`forge s: obsidian = 5`, argumento) lo convierte el typeck en ambos modos (el nativo pasaba el entero como puntero y caía con SIGSEGV). `*Array<T>` conserva el texto completo del tipo (`*Array<stone>`). Pruebas: `ptr_*`, `text_store_stone`.
- **PT** — Onda 5 (ferramentas): diagnósticos em JSON de verdade com `OFS_PROGRESS=json` (uma linha por erro e aviso, com arquivo, linha, coluna, categoria, dica e contexto; escape JSON correto); `ofs symbols` (índice JSON de definições e referências, base do LSP); fossil aceita vários alvos de `--to` (`a,b` ou repetido); quarry assina pacotes (`--sign`, `ssh-keygen -Y`, `allowed_signers`, `--allow-unsigned`) e instala por projeto (`--project`, em `./.ofs/libs`, que o `attach` procura antes do global). Testes: `ofs/tests/symbols/`, `ofs/tests/quarry/` e `ofs/tests/fossil/`.
- **EN** — Wave 5 (tools): real JSON diagnostics with `OFS_PROGRESS=json` (one line per error and warning, with file, line, column, category, hint and context; correct JSON escaping); `ofs symbols` (JSON index of definitions and references, the base for the LSP); fossil accepts several `--to` targets (`a,b` or repeated); quarry signs packages (`--sign`, `ssh-keygen -Y`, `allowed_signers`, `--allow-unsigned`) and installs per project (`--project`, in `./.ofs/libs`, which `attach` searches before the global one). Tests: `ofs/tests/symbols/`, `ofs/tests/quarry/` and `ofs/tests/fossil/`.
- **ES** — Onda 5 (herramientas): diagnósticos en JSON de verdad con `OFS_PROGRESS=json` (una línea por error y aviso, con archivo, línea, columna, categoría, sugerencia y contexto; escape JSON correcto); `ofs symbols` (índice JSON de definiciones y referencias, base del LSP); fossil acepta varios alvos de `--to` (`a,b` o repetido); quarry firma paquetes (`--sign`, `ssh-keygen -Y`, `allowed_signers`, `--allow-unsigned`) e instala por proyecto (`--project`, en `./.ofs/libs`, que `attach` busca antes que la global). Pruebas: `ofs/tests/symbols/`, `ofs/tests/quarry/` y `ofs/tests/fossil/`.
- **PT** — Onda 5 (macOS): backend de janela `cocoa` (`cocoa_macos.ofs`, AppKit por `dlopen`/`dlsym` e `objc_msgSend` tipado, sem `-framework`), escolhido pelo `ofswin` no macOS ou com `OFS_WINDOW=cocoa`; `oll_macos.ofs` e `oal_macos.ofs` (áudio ainda não); fontes do macOS como fallback no `oll_x11`; job `test-macos-cocoa` no CI (x86_64 e arm64) com smoke headless.
- **PT** — Concorrência (Onda 4): `plume(geode)` cria threads pthread, e `t.join()` relança o `throw` da thread; estado do runtime por thread (`thread_local`: arena, cache de `char_at`, erro pendente, janela); `conduit.ofs` (`Conduit<T>`: `send`/`recv`/`try_recv`/`close`/`len`) e `clasp` (trava); atômicos `fault_atomic_load/store/add/cas`; no `ofs run` a plume roda no `join()` e a espera sem produtor vira erro de deadlock (rc 1). Testes: `plume_basic`, `plume_throw`, `conduit_basic`, `conduit_tematico`, `clasp_counter`, `atomic_basic`, `plume_deadlock`.
- **EN** — Concurrency (Wave 4): `plume(geode)` creates pthread threads, and `t.join()` rethrows the thread's `throw`; per-thread runtime state (`thread_local`: arena, `char_at` cache, pending error, window); `conduit.ofs` (`Conduit<T>`: `send`/`recv`/`try_recv`/`close`/`len`) and `clasp` (lock); atomics `fault_atomic_load/store/add/cas`; in `ofs run` the plume runs at `join()` and a wait with no producer is a deadlock error (rc 1).
- **ES** — Concurrencia (Onda 4): `plume(geode)` crea hilos pthread, y `t.join()` relanza el `throw` del hilo; estado del runtime por hilo (`thread_local`: arena, caché de `char_at`, error pendiente, ventana); `conduit.ofs` (`Conduit<T>`: `send`/`recv`/`try_recv`/`close`/`len`) y `clasp` (traba); atómicos `fault_atomic_load/store/add/cas`; en `ofs run` la plume corre en `join()` y una espera sin productor es un error de deadlock (rc 1).
- **PT** — Expressividade e sistema (Onda 3): genéricos `<T>` (`monolith`, `vein`, `impl`) monomorfizados no compilador com limite de 64 instâncias e aliases canônicos (`Caixa<ingot>`); interfaces `habit` e `impl Habit for T` com despacho dinâmico (`{dados, vtable}`) em ambos os modos e estático com restrições `<T: Habit>`; `Map<K, V>` em `map.ofs`; módulos de sistema `process.ofs`/`process_windows.ofs`, `http.ofs` reescrito (DNS v4/v6, redirects, chunked, HTTPS), `tls.ofs` via `dlopen` e `tls_windows.ofs` via SChannel, `zip.ofs` com escrita deflate (`method = 8`), `sqlite.ofs` (`dlopen`), `desktop.ofs`/`desktop_windows.ofs`. Testes: `w3_generics`, `w3_generics_limit_err`, `w3_habit`, `w3_habit_incomplete_err`, `w3_map`, `w3_process`, `w3_zip_deflate`, `w3_sqlite`, `w3_http_unit`, `w3_http_loopback`.
- **EN** — Expressiveness and system stack (Wave 3): compile-time monomorphized generics `<T>` (`monolith`, `vein`, `impl`) with 64-instance cap and canonical alias resolution (`Box<ingot>`); `habit` interfaces and `impl Habit for T` with `{data, vtable}` dynamic dispatch in both modes and static dispatch via `<T: Habit>` bounds; generic `Map<K, V>` in `map.ofs`; system modules `process.ofs`/`process_windows.ofs`, rewritten `http.ofs` (IPv4/IPv6 DNS, redirects, chunked, HTTPS), `dlopen`-based `tls.ofs` and SChannel `tls_windows.ofs`, `zip.ofs` raw deflate writing (`method = 8`), `sqlite.ofs` (`dlopen`), `desktop.ofs`/`desktop_windows.ofs`. Tests: `w3_generics`, `w3_generics_limit_err`, `w3_habit`, `w3_habit_incomplete_err`, `w3_map`, `w3_process`, `w3_zip_deflate`, `w3_sqlite`, `w3_http_unit`, `w3_http_loopback`.
- **ES** — Expresividad y sistema (Onda 3): genéricos `<T>` (`monolith`, `vein`, `impl`) monomorfizados en compilación con límite de 64 instancias y alias canónicos (`Caja<ingot>`); interfaces `habit` e `impl Habit for T` con despacho dinámico (`{datos, vtable}`) en ambos modos y estático con restricciones `<T: Habit>`; `Map<K, V>` en `map.ofs`; módulos de sistema `process.ofs`/`process_windows.ofs`, `http.ofs` reescrito (DNS v4/v6, redirecciones, chunked, HTTPS), `tls.ofs` por `dlopen` y `tls_windows.ofs` por SChannel, `zip.ofs` con escritura deflate (`method = 8`), `sqlite.ofs` (`dlopen`), `desktop.ofs`/`desktop_windows.ofs`. Pruebas: `w3_generics`, `w3_generics_limit_err`, `w3_habit`, `w3_habit_incomplete_err`, `w3_map`, `w3_process`, `w3_zip_deflate`, `w3_sqlite`, `w3_http_unit`, `w3_http_loopback`.

- **PT** — Runtime e interpretador (Onda 2c): cache de 2 slots para `ofs_str_len`/`ofs_str_substr` em `facet.ofs`/`reservoir.ofs` (sem mudar a ABI) e `json.ofs` usando `ofs_str_char_at_known`; `0.0/0.0` normalizado para `"nan"` nos dois modos; `ofs_str_char_at_known` e `ofs_obsidian_to_crystal` disponíveis também no interpretador; corrigido `arr_col_array`/`arr_native_ptr_typed` na OSR para `Array<obsidian>`/`Array<crystal>` com > 300 mil `push`; boxes de `strata` com payload internadas no interpretador; documentada cópia rasa em `ofs_array_get` de `Array<monolith>`. Testes: `w2c_str_perf`, `w2c_array_push_large`, `w2c_nan_parity`, `w2c_strata_box_loop`, `w2c_array_monolith_copy`.
- **EN** — Runtime and interpreter (Wave 2c): 2-slot length cache for `ofs_str_len`/`ofs_str_substr` in `facet.ofs`/`reservoir.ofs` (ABI-preserving) and `json.ofs` using `ofs_str_char_at_known`; `0.0/0.0` normalized to `"nan"` in both modes; `ofs_str_char_at_known` and `ofs_obsidian_to_crystal` added to the interpreter; fixed `arr_col_array`/`arr_native_ptr_typed` in OSR for `Array<obsidian>`/`Array<crystal>` with > 300k pushes; `strata` payload boxes interned in the interpreter; documented shallow-copy semantics for `ofs_array_get` on `Array<monolith>`. Tests: `w2c_str_perf`, `w2c_array_push_large`, `w2c_nan_parity`, `w2c_strata_box_loop`, `w2c_array_monolith_copy`.
- **ES** — Runtime e intérprete (Onda 2c): caché de 2 ranuras para `ofs_str_len`/`ofs_str_substr` en `facet.ofs`/`reservoir.ofs` (sin cambiar la ABI) y `json.ofs` usando `ofs_str_char_at_known`; `0.0/0.0` normalizado a `"nan"` en ambos modos; `ofs_str_char_at_known` y `ofs_obsidian_to_crystal` añadidos al intérprete; corregido `arr_col_array`/`arr_native_ptr_typed` en OSR para `Array<obsidian>`/`Array<crystal>` con > 300 mil `push`; cajas de `strata` con payload internadas en el intérprete; documentada la copia superficial de `ofs_array_get` en `Array<monolith>`. Pruebas: `w2c_str_perf`, `w2c_array_push_large`, `w2c_nan_parity`, `w2c_strata_box_loop`, `w2c_array_monolith_copy`.

- **PT** — `monolith` com `layout(packed|c|align N)` nos dois modos (`<{...}>` e acessos `align 1` no LLVM, alinhamento em pilha/heap, `fault_step` com tamanho real e erro claro se `N` não for potência de 2 positiva); `tremor`/`seismic` captura `throw`/`quake` vindo de outra `vein` (inclusive por valor de `vein`/`geode`, rodando `seal`/`anchor` no desenrolamento, com `catch (e: T)` aceitando só `obsidian`/`rune`); guarda de divisão por zero completada em `/=` e `%=` (array e campo). Testes: `layout_packed`, `layout_align_err`, `tremor_cross_vein`, `tremor_catch_type_err`, `w2b_div_zero_compound`.
- **EN** — `monolith` with `layout(packed|c|align N)` in both modes (`<{...}>` and `align 1` field accesses in LLVM, stack/heap alignment, `fault_step` using actual struct size, and compile error when `N` is not a positive power of 2); `tremor`/`seismic` catches `throw`/`quake` across `vein` calls (including `vein` values/`geode`, running `seal`/`anchor` on unwind, with `catch (e: T)` accepting only `obsidian`/`rune`); division-by-zero guard completed for `/=` and `%=` (array and field). Tests: `layout_packed`, `layout_align_err`, `tremor_cross_vein`, `tremor_catch_type_err`, `w2b_div_zero_compound`.
- **ES** — `monolith` con `layout(packed|c|align N)` en ambos modos (`<{...}>` y accesos `align 1` en LLVM, alineación en pila/heap, `fault_step` con tamaño real y error claro si `N` no es potencia de 2 positiva); `tremor`/`seismic` captura `throw`/`quake` entre llamadas de `vein` (incluso por valor de `vein`/`geode`, ejecutando `seal`/`anchor` al desenrollar, con `catch (e: T)` aceptando solo `obsidian`/`rune`); guarda de división por cero completada en `/=` y `%=` (array y campo). Pruebas: `layout_packed`, `layout_align_err`, `tremor_cross_vein`, `tremor_catch_type_err`, `w2b_div_zero_compound`.
- **PT** — Aritmética e literais: `/` e `%` por zero (inteiro) são erro fatal `erro: divisao por zero (arquivo:linha)` com rc 1 nos dois modos (`llvm.trap` em alvo `-none`; floats seguem IEEE); estouro dá a volta; literais `1e3`/`2.5E-3` corrigidos nos dois modos; escapes `\xHH` e `\uXXXX` (UTF-8); `(x != 0)` em comparação com bool (LLVM); `namespace X {}` partido em blocos; `getenv` ausente vale `""` nos dois modos; `ofs_stone_to_obsidian(bool)` = "1"/"0"; redeclarar `ofs_array_get`/`ofs_array_set`/`ofs_array_len`/`ofs_array_push`/`ofs_stone_to_obsidian` como extern é ignorado; `attach {x}` num alvo Windows pega `x_windows.ofs` da stdlib (chrono, random, net).
- **EN** — Arithmetic and literals: integer `/` and `%` by zero are a fatal `erro: divisao por zero (file:line)` with rc 1 in both modes (`llvm.trap` on `-none` targets; floats follow IEEE); overflow wraps; exponent literals `1e3`/`2.5E-3` fixed in both modes; `\xHH` and `\uXXXX` (UTF-8) escapes; `(x != 0)` compared with a bool (LLVM); `namespace X {}` split across blocks; a missing `getenv` variable is `""` in both modes; `ofs_stone_to_obsidian(bool)` gives "1"/"0"; redeclaring `ofs_array_get`/`ofs_array_set`/`ofs_array_len`/`ofs_array_push`/`ofs_stone_to_obsidian` as extern is ignored; `attach {x}` on a Windows target picks the stdlib's `x_windows.ofs` (chrono, random, net).
- **ES** — Aritmética y literales: la división y el resto enteros por cero son un error fatal `erro: divisao por zero (archivo:linea)` con rc 1 en los dos modos (`llvm.trap` en destinos `-none`; los floats siguen IEEE); el desbordamiento da la vuelta; los literales con exponente `1e3`/`2.5E-3` se corrigieron en los dos modos; escapes `\xHH` y `\uXXXX` (UTF-8); `(x != 0)` comparado con bool (LLVM); `namespace X {}` partido en bloques; `getenv` de variable ausente vale `""` en los dos modos; `ofs_stone_to_obsidian(bool)` da "1"/"0"; redeclarar `ofs_array_get`/`ofs_array_set`/`ofs_array_len`/`ofs_array_push`/`ofs_stone_to_obsidian` como extern se ignora; `attach {x}` en un destino Windows toma el `x_windows.ofs` de la stdlib (chrono, random, net).
- **PT** — `strata` com payload nos dois modos (`Solid(stone)`, `Crack(obsidian)`): a etiqueta é a posição da variante na própria strata; no nativo a strata com payload é uma caixa; `echo` mostra `Nome(valor)`; `?` devolve o payload; `match` de verdade com padrões (variante com binds, literal, monolith, `_`), guardas `if` e aviso `[AVISO DE MATCH]` quando falta variante; valor dado a variante sem payload declarado é erro de compilação.
- **EN** — `strata` with payloads in both modes (`Solid(stone)`, `Crack(obsidian)`): the tag is the variant's position inside its own strata; natively a strata with a payload is a box; `echo` prints `Name(value)`; `?` yields the payload; a real `match` with patterns (variant binds, literal, monolith, `_`), `if` guards and an `[AVISO DE MATCH]` warning for a missing variant; giving a value to a variant with no declared payload type is a compile error.
- **ES** — `strata` con payload en los dos modos (`Solid(stone)`, `Crack(obsidian)`): la etiqueta es la posición de la variante dentro de su propia strata; en nativo la strata con payload es una caja; `echo` imprime `Nombre(valor)`; `?` devuelve el payload; `match` real con patrones (variante con binds, literal, monolith, `_`), guardas `if` y la advertencia `[AVISO DE MATCH]` cuando falta una variante; dar un valor a una variante sin tipo de payload declarado es un error de compilación.
- **PT** — Windows (`ofs.ps1`) ganhou os subcomandos do Linux (`refract`, `fossil`, `test`, `twin`, `fmt`/`polish` com `--semi`, `doc`, `quarry`, `ui`, `clean`, `language`); o link liga com `ws2_32` (e `bcrypt` com `random_windows`) e com `OFS_LINK_LIBS`; `net_windows.ofs` usa o namespace `net` (troca só o `attach`); `magma_windows.ll`/`magma_win.o` regenerados; o `win_cmd` do Linux liga o runtime Windows e falha em vez de gerar nada sem linker.
- **EN** — Windows (`ofs.ps1`) gained the Linux subcommands (`refract`, `fossil`, `test`, `twin`, `fmt`/`polish` with `--semi`, `doc`, `quarry`, `ui`, `clean`, `language`); the link adds `ws2_32` (and `bcrypt` with `random_windows`) plus `OFS_LINK_LIBS`; `net_windows.ofs` uses the `net` namespace (switching platform only changes the `attach`); `magma_windows.ll`/`magma_win.o` regenerated; the Linux `win_cmd` links the Windows runtime and fails instead of producing nothing when there is no linker.
- **ES** — Windows (`ofs.ps1`) recibió los subcomandos de Linux (`refract`, `fossil`, `test`, `twin`, `fmt`/`polish` con `--semi`, `doc`, `quarry`, `ui`, `clean`, `language`); el enlace añade `ws2_32` (y `bcrypt` con `random_windows`) más `OFS_LINK_LIBS`; `net_windows.ofs` usa el namespace `net` (cambiar de plataforma solo cambia el `attach`); `magma_windows.ll`/`magma_win.o` regenerados; el `win_cmd` de Linux enlaza el runtime de Windows y falla en vez de no generar nada cuando no hay linker.
- **PT** — extensão VS Code: diagnósticos ao vivo voltaram (`runOfsCheck` restaurado: roda `ofscc` em `OFSCC_MODE=check` com `OFS_SEMI=off`, nunca reescreve o arquivo); `[;]` aparecem como aviso com `ofs.semicolonWarnings`; autocompletar de `attach {..}` com todos os módulos da stdlib.
- **EN** — VS Code extension: live diagnostics are back (`runOfsCheck` restored: runs `ofscc` in `OFSCC_MODE=check` with `OFS_SEMI=off`, never rewriting the file); missing `;` show as warnings with `ofs.semicolonWarnings`; `attach {..}` completion lists every stdlib module.
- **ES** — extensión de VS Code: los diagnósticos en vivo volvieron (se restauró `runOfsCheck`: ejecuta `ofscc` en `OFSCC_MODE=check` con `OFS_SEMI=off`, sin reescribir el archivo); los `;` faltantes aparecen como advertencias con `ofs.semicolonWarnings`; el autocompletado de `attach {..}` lista todos los módulos de la stdlib.
- **PT** — stdlib: `json.ofs` (parse/stringify com escapes, \u e pares substitutos, números e erros com posição), `textmap.ofs` (mapa e conjunto com chave de texto, FNV-1a com túmulos) e `hashmap.remove`.
- **EN** — stdlib: `json.ofs` (parse/stringify with escapes, \u and surrogate pairs, numbers and errors with position), `textmap.ofs` (text-keyed map and set, FNV-1a with tombstones) and `hashmap.remove`.
- **ES** — stdlib: `json.ofs` (parse/stringify con escapes, \u y pares sustitutos, números y errores con posición), `textmap.ofs` (mapa y conjunto con clave de texto, FNV-1a con lápidas) y `hashmap.remove`.
- **PT** — **`sieve.ofs` (regex) e `utf8.ofs`:** regex em OFS puro (NFA de Thompson + VM Pike, tempo linear, sem retrocesso; grupos, `{m,n}`, preguiçosos, `$1` no `replace`, `split`, erros com `sieve.crack()`) e helpers UTF-8 (`len`, `sub`, `upper`/`lower` de Latin-1 e Latin Extended-A, bytes inválidos preservados). Testes `sieve_basic` e `utf8_basic` nos dois modos.
- **EN** — **`sieve.ofs` (regex) and `utf8.ofs`:** regex in pure OFS (Thompson NFA + Pike VM, linear time, no backtracking; groups, `{m,n}`, lazy quantifiers, `$1` in `replace`, `split`, errors via `sieve.crack()`) and UTF-8 helpers (`len`, `sub`, `upper`/`lower` for Latin-1 and Latin Extended-A, invalid bytes preserved). Tests `sieve_basic` and `utf8_basic` in both modes.
- **ES** — **`sieve.ofs` (regex) y `utf8.ofs`:** regex en OFS puro (NFA de Thompson + VM Pike, tiempo lineal, sin retroceso; grupos, `{m,n}`, perezosos, `$1` en `replace`, `split`, errores con `sieve.crack()`) y utilidades UTF-8 (`len`, `sub`, `upper`/`lower` de Latin-1 y Latin Extended-A, bytes inválidos preservados). Pruebas `sieve_basic` y `utf8_basic` en ambos modos.
- **PT** — **Biblioteca padrão:** novos `chrono.ofs` (relógios, `utc`/`local`/`make_utc`, `format`/`format_tm` no estilo strftime em inglês, `parse_iso` com fuso, durações e `fmt_duration`) e `random.ofs` (xoshiro256** com semente splitmix64, `int` sem viés, `shuffle`/`choice`, entropia por `getrandom` com fallback em `/dev/urandom`). Versões do Windows: `chrono_windows.ofs` e `random_windows.ofs` (Win32 e BCryptGenRandom), com a mesma API; a troca de plataforma é só o `attach`. Testes: `chrono_basic` e `random_basic` (nativo, interpretador e Windows sob wine, com a referência em C e Python).
- **EN** — **Standard library:** new `chrono.ofs` (clocks, `utc`/`local`/`make_utc`, strftime-style `format`/`format_tm` with English names, `parse_iso` with zones, durations and `fmt_duration`) and `random.ofs` (xoshiro256** seeded by splitmix64, unbiased `int`, `shuffle`/`choice`, entropy via `getrandom` with a `/dev/urandom` fallback). Windows variants: `chrono_windows.ofs` and `random_windows.ofs` (Win32 and BCryptGenRandom), same API; switching platform is only the `attach`. Tests: `chrono_basic` and `random_basic` (native, interpreter and Windows under wine, checked against a C and a Python reference).
- **ES** — **Biblioteca estándar:** nuevos `chrono.ofs` (relojes, `utc`/`local`/`make_utc`, `format`/`format_tm` al estilo strftime con nombres en inglés, `parse_iso` con zona horaria, duraciones y `fmt_duration`) y `random.ofs` (xoshiro256** con semilla splitmix64, `int` sin sesgo, `shuffle`/`choice`, entropía por `getrandom` con respaldo en `/dev/urandom`). Versiones de Windows: `chrono_windows.ofs` y `random_windows.ofs` (Win32 y BCryptGenRandom), con la misma API; cambiar de plataforma es solo el `attach`. Pruebas: `chrono_basic` y `random_basic` (nativo, intérprete y Windows bajo wine, contra una referencia en C y Python).
- **PT** — **Formatador:** `ofs fmt --semi` põe só o `;` que falta (no fim de `forge`/`const`, `return`, `break`, `continue`, `throw` e expressões), sem compilar e sem reformatar; `--fmt` junto aplica também a formatação normal. Mesmas regras de posicionamento do parser do ofscc; testado com arquivos reais (tirar os `;` e `--semi` restaura o original, e `OFS_SEMI=warn` não acusa nada depois). Também: `ofs fmt` deixou de separar `%=`, `&=`, `|=`, `^=`, `<<=` e `>>=` em dois tokens. **Biblioteca padrão:** teste de regressão `sort_basic` cobre a API de `sort.ofs` (ordenação, busca, limite inferior, comparadores) nos modos nativo e interpretado. **Documentação:** `docs/PERFORMANCE.md` em português alinhado à versão em inglês.
- **EN** — **Formatter:** `ofs fmt --semi` adds only the missing `;` (at the end of `forge`/`const`, `return`, `break`, `continue`, `throw` and expression statements), without compiling and without reformatting; `--fmt` alongside also applies the normal formatting. Same placement rules as the ofscc parser; tested on real files (remove the `;` and `--semi` restores the original, and `OFS_SEMI=warn` reports nothing after). Also: `ofs fmt` no longer splits `%=`, `&=`, `|=`, `^=`, `<<=` and `>>=` into two tokens. **Standard library:** the `sort_basic` regression test covers the `sort.ofs` API (sorting, search, lower bound, comparators) in native and interpreted mode. **Docs:** `docs/PERFORMANCE.md` in Portuguese brought in line with the English version.
- **ES** — **Formateador:** `ofs fmt --semi` añade solo el `;` que falta (al final de `forge`/`const`, `return`, `break`, `continue`, `throw` y expresiones), sin compilar y sin reformatear; `--fmt` junto aplica también el formateo normal. Mismas reglas de colocación que el parser de ofscc; probado con archivos reales (quitar los `;` y `--semi` restaura el original, y `OFS_SEMI=warn` no acusa nada después). Además: `ofs fmt` dejó de separar `%=`, `&=`, `|=`, `^=`, `<<=` y `>>=` en dos tokens. **Biblioteca estándar:** la prueba de regresión `sort_basic` cubre la API de `sort.ofs` (ordenación, búsqueda, límite inferior, comparadores) en modo nativo e interpretado. **Documentación:** `docs/PERFORMANCE.md` en portugués alineado con la versión en inglés.

- **PT** — **Nomes temáticos dos tipos:** `ingot` (= `stone`), `flux` (= `f32`), `molten` (= `bool`), `glyph` (= `u8`), `rune` (= `obsidian`) e `dull` (= `void`); o `crystal` mantém o nome. Os nomes antigos continuam valendo. Os novos valem em toda posição de tipo (declaração, parâmetro, retorno, campo, `as`, `Array<T>`, tipo de função, `extern`, `mineral`), viram o nome antigo já no parser (o IR é idêntico) e não são reservados: uma variável pode se chamar `rune`. Também: `;` solto no nível do arquivo e dentro de `namespace` (ex.: `extern vein f() -> stone;`) passa a ser aceito. Testes: `type_aliases` (nos dois modos e IR igual ao dos nomes antigos) e `type_alias_names`.
- **EN** — **Thematic type names:** `ingot` (= `stone`), `flux` (= `f32`), `molten` (= `bool`), `glyph` (= `u8`), `rune` (= `obsidian`) and `dull` (= `void`); `crystal` keeps its name. The old names still work. The new ones work in every type position (declaration, parameter, return, field, `as`, `Array<T>`, function type, `extern`, `mineral`), become the old name in the parser (identical IR), and are not reserved: a variable may be called `rune`. Also: a stray `;` at file level and inside `namespace` (e.g. `extern vein f() -> stone;`) is now accepted. Tests: `type_aliases` (both modes, IR identical to the old names) and `type_alias_names`.
- **ES** — **Nombres temáticos de los tipos:** `ingot` (= `stone`), `flux` (= `f32`), `molten` (= `bool`), `glyph` (= `u8`), `rune` (= `obsidian`) y `dull` (= `void`); `crystal` conserva su nombre. Los nombres antiguos siguen valiendo. Los nuevos valen en toda posición de tipo (declaración, parámetro, retorno, campo, `as`, `Array<T>`, tipo de función, `extern`, `mineral`), se convierten al nombre antiguo en el parser (IR idéntico) y no son reservados: una variable puede llamarse `rune`. Además: se acepta un `;` suelto a nivel de archivo y dentro de `namespace` (p. ej. `extern vein f() -> stone;`). Pruebas: `type_aliases` (en los dos modos, IR igual al de los nombres antiguos) y `type_alias_names`.

- **PT** — **`seismic`**: sinônimo temático de `tremor` (a zona sísmica onde se espera o `quake`): `seismic { quake "x"; } catch (e) { ... }`. `tremor` continua valendo. Lexer, `ofs fmt`, editor OLL, gramática e extensão do VS Code; reservado como os outros sinônimos. Testes: `seismic_catch`, `seismic_reserved_name`, `seismic = tremor` (IR igual).
- **EN** — **`seismic`**: thematic synonym of `tremor` (the seismic zone where the `quake` is expected): `seismic { quake "x"; } catch (e) { ... }`. `tremor` still works. Lexer, `ofs fmt`, OLL editor, VS Code grammar and extension; reserved like the other synonyms. Tests: `seismic_catch`, `seismic_reserved_name`, `seismic = tremor` (same IR).
- **ES** — **`seismic`**: sinónimo temático de `tremor` (la zona sísmica donde se espera el `quake`): `seismic { quake "x"; } catch (e) { ... }`. `tremor` sigue valiendo. Lexer, `ofs fmt`, editor OLL, gramática y extensión de VS Code; reservado como los otros sinónimos. Pruebas: `seismic_catch`, `seismic_reserved_name`, `seismic = tremor` (mismo IR).
- **PT** — **`tremor`/`catch` funcionando:** antes o bloco `tremor` inteiro era ignorado em silêncio (nem o corpo rodava, no interpretador e no nativo). Agora um `throw`/`quake` no texto do bloco sai dos blocos rodando os `seal`/`anchor` e cai no `catch` com a mensagem; sem `catch`, o erro é descartado. Um `throw` de outra vein chamada dentro do `tremor` continua encerrando o programa. Testes: `tremor_catch`, `tremor_uncaught`. **Mensagens do `;`** acentuadas e com a coluna em caracteres, como no editor. O `ofscc` chamado direto respeita o `LANG` do sistema (antes ficava em inglês sem `OFS_LANG`). **Extensão do VS Code:** `intent`, `layout`, `quartz`, `i64`, `f32`, `f64`, `fault_vload`/`fault_vstore` no completar e no hover; destaque de `#attach`/`$attach`, `intent`/`layout` e dos operadores `<<= >>= &= |= ^= =>`; snippets com `;`; textos de `throw`/`tremor`/`catch` corrigidos. A gramática de `src/grammar` ficou igual à da extensão.
- **EN** — **`tremor`/`catch` now works:** the whole `tremor` block used to be silently ignored (not even its body ran, in the interpreter or natively). A `throw`/`quake` in the block's text now leaves the blocks running their `seal`/`anchor` and lands in `catch` with the message; without `catch` the error is discarded. A `throw` from another vein called inside the `tremor` still ends the program. Tests: `tremor_catch`, `tremor_uncaught`. **`;` messages** are properly accented and report the column in characters, like the editor. `ofscc` run directly honors the system `LANG` (it used to stay in English without `OFS_LANG`). **VS Code extension:** `intent`, `layout`, `quartz`, `i64`, `f32`, `f64`, `fault_vload`/`fault_vstore` in completion and hover; highlighting for `#attach`/`$attach`, `intent`/`layout` and the `<<= >>= &= |= ^= =>` operators; snippets with `;`; fixed `throw`/`tremor`/`catch` texts. The `src/grammar` grammar now matches the extension's.
- **ES** — **`tremor`/`catch` funcionando:** antes el bloque `tremor` entero se ignoraba en silencio (ni su cuerpo se ejecutaba, en el intérprete ni en nativo). Ahora un `throw`/`quake` en el texto del bloque sale de los bloques ejecutando sus `seal`/`anchor` y cae en el `catch` con el mensaje; sin `catch`, el error se descarta. Un `throw` de otra vein llamada dentro del `tremor` sigue terminando el programa. Pruebas: `tremor_catch`, `tremor_uncaught`. **Mensajes del `;`** con acentos y la columna en caracteres, como en el editor. `ofscc` llamado directo respeta el `LANG` del sistema (antes quedaba en inglés sin `OFS_LANG`). **Extensión de VS Code:** `intent`, `layout`, `quartz`, `i64`, `f32`, `f64`, `fault_vload`/`fault_vstore` en el autocompletado y el hover; resaltado de `#attach`/`$attach`, `intent`/`layout` y de los operadores `<<= >>= &= |= ^= =>`; snippets con `;`; textos de `throw`/`tremor`/`catch` corregidos. La gramática de `src/grammar` quedó igual a la de la extensión.

- **PT** — **Compilador** (bugs levantados pelo M.O.O.N e pelo Migmatite OS):
  - `forge l = ["a", "b"]` infere `Array<obsidian>` (antes `ofs_array_get(l, i)` concatenado em texto virava número ou endereço).
  - Chamada a vein inexistente (`a.nao_existe()`, `println`) é `[ERRO SEMANTICO arq:l:c]`. Antes só o llc acusava, apontando o `.ll`. Há uma dica para `rift vein` fora do namespace.
  - Global com inicializador não literal (`const X: stone = 32 + 8 * 256`) recebe o valor no nativo. Antes era `0` sem aviso, e `crystal` gerava IR inválido.
  - Tipos sem sinal de verdade nos dois modos: `>>`/`>>=` lógicos; em `u64` também comparação, `/`, `%` e o texto/`echo` acima de 2^63. O `u64` segue pelas operações.
  - `*p as T` é `(*p) as T`.
  - `/*` dentro de `//` no cabeçalho não abre bloco.
  - `;` depois de `}` é separador.
  - `%= &= |= ^= <<= >>=` existem.
  - `Array<Array<T>>` e `Array<T>= x` são aceitos.
  - `fault_vload(p)`/`fault_vstore(p, v)`: acesso volátil (MMIO).
  - O mesmo módulo anexado por `{F:caminho}` e por `{nome}` entra uma vez só (antes, monolith dobrado e IR inválido).
  - O traço `[typeck trace]` só sai com `OFSCC_TRACE=1` (antes ia para a saída do `ofs run`).
  - O IR sai com os `alloca` no bloco de entrada e sem `stacksave`/`stackrestore` por volta de loop. A barreira de LAA (LLVM 14) só aparece fora do Android; `OFSCC_LAA_GUARD=0/1` controla.
- **PT** — **stdlib:** canvas com 4 bytes por pixel na ordem da janela (antes 8). O `android.blit` vira cópia de memória por linha e o `x11win.present` uma cópia só. Quem escreve no buffer usa `canvas.pixel_of`/`rgb_of`/`read_px`/`write_px`/`alloc_pixels`; `android.blit_stone` atende o formato antigo. `canvas.clear`/`draw_rect`/`fill_rounded_rect` sem chamada por pixel. `audio_android.position()` interpolada. `io.etch`, `etch_stone`, `etch_crystal` (entrada de dados), com `prompt` igual a antes; os builtins `etch`/`etchln` do interpretador saíram. Os símbolos `echo_*` do runtime não pedem `claim`. `avi`/`mpeg4v` válidos no modo estrito. **Pacotes:** o `ir_hoist.awk` vai junto do wrapper. Testes: `ofs/tests/regress/run.sh`. Ponto fixo do self-host mantido.
- **PT** — **Palavras-chave temáticas** (sinônimos; os nomes antigos continuam valendo): `fog` = `forge`, `basalt`/`bast` = `const`, `grotto` = `namespace`, `inlay` = `impl`, `quake` = `throw`. Lexer, `ofs fmt`, `ofs doc`, destaque do editor OLL, gramática e extensão do VS Code. Os novos nomes passam a ser reservados. Testes: `keyword_aliases`, `keyword_quake`, `fog_reserved_name`, `basalt_reserved_name`.
- **PT** — **`;` como padrão e `#attach`/`$attach`:** sem `;` continua compilando, mas o compilador avisa no stderr (`[;] você esqueceu o ';' em arq:l:c`) e coloca o `;` em todos os arquivos do programa, inclusive os anexados (`OFS_SEMI=warn` só avisa, `OFS_SEMI=off` desliga). O `attach` é diretiva e não leva `;`. `#attach {..}` e `$attach {..}` valem como `attach`; o `ofs fmt` mantém essas linhas como estão. Testes: `hash_attach`, `semi/`, `fmt/cases/hash_attach`. Convertido o repositório inteiro com o compilador novo: o IR do compilador e do runtime fica idêntico byte a byte.
- **EN** — **Compiler** (bugs reported by M.O.O.N and Migmatite OS):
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
- **EN** — **stdlib:** the canvas uses 4 bytes per pixel in the window's channel order (it used to be 8). `android.blit` becomes one memory copy per row and `x11win.present` a single copy. Code that writes the buffer uses `canvas.pixel_of`/`rgb_of`/`read_px`/`write_px`/`alloc_pixels`; `android.blit_stone` handles the old format. `canvas.clear`/`draw_rect`/`fill_rounded_rect` no longer call a function per pixel. `audio_android.position()` is interpolated. `io.etch`, `etch_stone`, `etch_crystal` (input), with `prompt` unchanged; the interpreter's `etch`/`etchln` builtins were removed. Runtime `echo_*` symbols need no `claim`. `avi`/`mpeg4v` pass strict mode. **Packages:** `ir_hoist.awk` ships next to the wrapper. Tests: `ofs/tests/regress/run.sh`. Self-host fixed point kept.
- **EN** — **Thematic keywords** (synonyms; the old names still work): `fog` = `forge`, `basalt`/`bast` = `const`, `grotto` = `namespace`, `inlay` = `impl`, `quake` = `throw`. Lexer, `ofs fmt`, `ofs doc`, OLL editor highlighting, VS Code grammar and extension. The new names become reserved. Tests: `keyword_aliases`, `keyword_quake`, `fog_reserved_name`, `basalt_reserved_name`.
- **EN** — **`;` as the standard and `#attach`/`$attach`:** code without `;` still compiles, but the compiler warns on stderr (`[;] you forgot the ';' at file:l:c`) and adds the `;` to every file of the program, attached ones included (`OFS_SEMI=warn` only warns, `OFS_SEMI=off` turns it off). `attach` is a directive and takes no `;`. `#attach {..}` and `$attach {..}` work as `attach`; `ofs fmt` keeps those lines as written. Tests: `hash_attach`, `semi/`, `fmt/cases/hash_attach`. Converting the whole repository with the new compiler leaves the compiler and runtime IR byte-for-byte identical.
- **ES** — **Compilador** (bugs reportados por M.O.O.N y Migmatite OS):
  - `forge l = ["a", "b"]` infiere `Array<obsidian>` (antes `ofs_array_get(l, i)` concatenado en texto se volvía un número o una dirección).
  - Llamar a una vein inexistente (`a.nao_existe()`, `println`) es un error de compilación `[ERRO SEMANTICO arch:l:c]`; antes solo fallaba en llc, señalando el `.ll`. Hay una pista para un `rift vein` fuera del namespace.
  - Los globales con inicializador no literal (`const X: stone = 32 + 8 * 256`) reciben su valor en nativo; antes quedaban en `0` sin aviso, y `crystal` generaba IR inválido.
  - Los tipos sin signo son realmente sin signo en los dos modos: `>>`/`>>=` lógicos; en `u64` también comparaciones, `/`, `%` y el texto/`echo` por encima de 2^63. `u64` se mantiene en las operaciones.
  - `*p as T` es `(*p) as T`.
  - `/*` dentro de `//` en la cabecera ya no abre un bloque.
  - `;` después de `}` es un separador.
  - Existen `%= &= |= ^= <<= >>=`.
  - Se aceptan `Array<Array<T>>` y `Array<T>= x`.
  - `fault_vload(p)`/`fault_vstore(p, v)`: acceso volátil (MMIO).
  - El mismo módulo adjuntado por `{F:ruta}` y por `{nombre}` entra una sola vez (antes se duplicaba, con IR inválido).
  - La línea `[typeck trace]` solo sale con `OFSCC_TRACE=1` (antes iba a la salida de `ofs run`).
  - Los `alloca` de los bucles van al bloque de entrada, sin `stacksave`/`stackrestore` por vuelta. La barrera de LAA (LLVM 14) solo se emite fuera de Android; `OFSCC_LAA_GUARD=0/1` la controla.
- **ES** — **stdlib:** el canvas usa 4 bytes por píxel en el orden de canales de la ventana (antes 8). `android.blit` pasa a ser una copia de memoria por línea y `x11win.present` una sola copia. Quien escribe en el buffer usa `canvas.pixel_of`/`rgb_of`/`read_px`/`write_px`/`alloc_pixels`; `android.blit_stone` atiende el formato antiguo. `canvas.clear`/`draw_rect`/`fill_rounded_rect` ya no llaman a una función por píxel. `audio_android.position()` interpolada. `io.etch`, `etch_stone`, `etch_crystal` (entrada de datos), con `prompt` igual que antes; se quitaron los builtins `etch`/`etchln` del intérprete. Los símbolos `echo_*` del runtime no piden `claim`. `avi`/`mpeg4v` válidos en modo estricto. **Paquetes:** `ir_hoist.awk` va junto al wrapper. Pruebas: `ofs/tests/regress/run.sh`. Punto fijo del self-host mantenido.
- **ES** — **Palabras clave temáticas** (sinónimos; los nombres antiguos siguen valiendo): `fog` = `forge`, `basalt`/`bast` = `const`, `grotto` = `namespace`, `inlay` = `impl`, `quake` = `throw`. Lexer, `ofs fmt`, `ofs doc`, resaltado del editor OLL, gramática y extensión de VS Code. Los nombres nuevos pasan a ser reservados. Pruebas: `keyword_aliases`, `keyword_quake`, `fog_reserved_name`, `basalt_reserved_name`.
- **ES** — **`;` como estándar y `#attach`/`$attach`:** sin `;` sigue compilando, pero el compilador avisa en stderr (`[;] olvidaste el ';' en arch:l:c`) y agrega el `;` en todos los archivos del programa, incluidos los anexados (`OFS_SEMI=warn` solo avisa, `OFS_SEMI=off` lo apaga). `attach` es directiva y no lleva `;`. `#attach {..}` y `$attach {..}` valen como `attach`; `ofs fmt` deja esas líneas como están. Pruebas: `hash_attach`, `semi/`, `fmt/cases/hash_attach`. Al convertir todo el repositorio con el compilador nuevo, el IR del compilador y del runtime queda idéntico byte a byte.

## [2.0.0] - 2026-11-17 — Fault Refract, cristalização e baixo nível seguro

Resumo dos destaques (o detalhe está nas seções abaixo):

- **Fault Refract** (`ofs refract`): edição ao vivo, sem reiniciar e sem perder o estado; com OSR de laços, migração de `monolith` e Refract no Android.
- **Cristalização e OSR**: veins quentes viram código nativo em segundo plano, inclusive laços ativos.
- **Contratos**: `mineral`, `grain`, `bearing`, `settle` e `ofs assay`.
- **Arena e `geode`**: `bedrock { }` como arena, aviso de vazamento e closures por valor.
- **Segurança gradual**: `stratum crust|fault|abyss` por arquivo, com `claim`/`caprock`.
- **`magma.cast`**: carregar e rodar OFS em execução.
- **`ofs fossil`**: gravar uma execução e voltar no tempo.
- **`ofs quarry`**: gerenciador de pacotes (`ofs.lode`).
- **`quartz`**: assembly inline, e Rift no interpretador.
- **Android no Windows**: o app Android compila também a partir do Windows.

### Adicionado — Ideia 2: `ofs fossil` (gravar e voltar no tempo) (2026-11-16)

- `ofs fossil app.ofs` roda interpretado e grava num `.fossil` (formato versionado) as chamadas externas: entrada padrão, relógio, aleatório, ambiente, arquivos, rede e Rift, com o retorno e os bytes que o C escreveu no buffer. `ofs fossil replay app.fossil` reproduz com saída idêntica sem tocar o mundo (arquivo/rede viram no-op conferido), avisa se o fonte mudou e diverge com código 3. `--to <passo|L<linha>|arquivo:linha|vein>` mostra locais e globais; `--back N` e o modo `--dig` (`segue`, `cava`, `ir`, `ver`, `estrato`, `onde`) voltam no tempo por camadas de `fork`. VS Code: `OFS: Fossil` (ir a um ponto, próximo, anterior). Cristalização/OSR desligadas durante o fossil; o interpretador sem fossil não ficou mais lento. Teste `ofs/tests/fossil/run.sh`.

### Adicionado — A5.3 arena `bedrock { }` e `geode` (closures) (2026-11-15)

- `bedrock { }` que aloca é uma arena: o que o próprio bloco aloca (texto, `[...]`, `monolith`, `ofs_alloc`) sai de uma vez em qualquer saída do bloco. Texto que escapa é copiado para fora; `Array`/`monolith`/ponteiro/geode que escapa é `[ERRO DE ARENA]` (dentro de `abyss` vale). Arena léxica (veins chamadas de dentro usam o heap), igual nos dois modos, na cristalização e na Refract. Laço de 200 mil voltas: 258 MB → 1,9 MB, mesmo tempo.
- `[AVISO DE VAZAMENTO]` para `ofs_alloc` (e `malloc`/`calloc`/`realloc`) sem `seal`/`ofs_free`, return ou dono; `OFS_LEAK_WARN=0` silencia.
- `geode (x: T) -> R { ... }`: vein sem nome que captura por valor, com o tipo `vein(T)->R` da F6; sem captura vai ao C como callback, com captura é erro claro no C. A análise de escape da A6 trata geodes (não se desliga mais). Extensão VS Code (realce, tooltip, snippets) e `ofs fmt`.

### Adicionado — A5.1 contratos e tipos com regra (2026-11-15)

- `mineral UserId = stone grain value > 0` (tipo com regra; `value` = o valor; forma curta `grain contains("@")`), `bearing` (pré-condição) e `settle` (pós-condição; `result` = o retorno) nas veins. Violação comprovada com literais/constantes é `[ERRO DE CONTRATO arquivo:linha:col]`; em execução, `ofs: [CONTRATO VIOLADO ...]` com a regra e os valores no stderr e código 1, igual nos dois modos. `ofs build --release`/`OFS_CONTRACTS=0` tira as checagens de execução. `ofs assay` testa as veins nos limites das regras. `ofs doc` mostra contratos e minerais; na Fault Refract, contrato alterado é edição da vein e `grain` alterada é mudança de tipo. Programas sem contrato geram o mesmo IR.
- Erro de sintaxe dentro de um `attach` diz o arquivo e a linha dele (`[ERRO SINTATICO arquivo:linha:col]`). `OFS_LIB_PATH` usa `;` no Windows (como o `PATH`).

### Adicionado — Fault Refract L0/L1: `ofs refract` (2026-11-15)

- `ofs refract app.ofs` roda o programa e aplica cada edição salva sem reiniciar e sem perder o estado: observa o arquivo e os attach locais, recompila e checa o programa no próprio processo e troca só as veins que mudaram (célula de despacho por vein); a vein em execução termina na versão antiga. Veins cristalizadas (nativas) são recompiladas num `.so` novo em segundo plano. Erro de compilação mantém a versão em execução; mudança de assinatura de vein em uso, layout de `monolith` com instâncias, remoção de vein em uso, tipo de global, `extern` alterada e variantes reordenadas são recusadas com mensagem. Globais novos começam com o valor inicial; os existentes mantêm o valor. `--quiet`, `OFS_REFRACT_PERIOD`. Exemplo `ofs/examples/refract_demo.ofs`, teste `ofs/tests/refract/run.sh`. Sem OSR (onda 4).
- Lava (2026-11-17): a Refract (local e `--remote`) aplica a edição **sem salvar** no VS Code: a extensão grava o conteúdo do editor (~250 ms, `ofs.refract.liveEdits`) num rascunho em `${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>/lava/` (Windows: `%TEMP%\ofs-refract`), que vale enquanto for o último a mudar; salvar/fechar/desfazer tudo volta ao disco; erro de digitação só aparece parado por ~1 s e sem repetir; `OFS_REFRACT_DRAFT=0` desliga; fora do VS Code, salvar (ou autosave).

### Adicionado — F5/F6/F7: quartz, execução híbrida e tipos de vein (2026-11-12)

- `quartz` substitui o nome planejado de assembly inline: instruções AT&T ou Intel, entradas e saída escalar com restrições LLVM, memória de entrada e clobbers `melt`. Exige `abyss`; gera LLVM `asm sideeffect`. O comando CLI `ofs asm` permanece disponível para emitir um arquivo `.s`.
- `ofs run` carrega veins que contêm `quartz` como biblioteca nativa no mesmo processo, com fechamento de dependências, cache por hash, chamadas tipadas e sincronização de globais e callbacks. `clang` é necessário quando o módulo ainda não está no cache. Os limites de aridade, `f32` e callbacks de ponto flutuante do Rift continuam documentados.
- Tipos `vein(T1, T2) -> R` (F6): valores de função, chamadas indiretas tipadas, parâmetros, retornos, campos e arrays; aridade e assinatura verificadas, mensagem clara ao chamar vein nula. Endereços crus continuam exigindo `abyss`.
- Cristalização automática: calor por chamadas, limiar configurável (`OFS_CRYSTALLIZE_THRESHOLD`), biblioteca compilada em segundo plano e despacho nativo em lote; `OFS_CRYSTALLIZE=0` desativa. A geração de IR ainda é síncrona; a OSR de laços ativos veio depois, na onda 4 (acima). Falha da compilação opcional mantém a interpretação.
- F7: modelo de execução e baixo nível seguro em pt/en/es, regra de ouro ligada à matriz de paridade, referência e arquitetura do `quartz`, tooltip, realce e snippet no VS Code. O livro usa os mesmos capítulos Markdown.

### Alterado — F3/F4: tipos e baixo nível (2026-11-09)

- O typeck anota tipos e conversões implícitas na AST; os backends executam essas conversões. Combinações aritméticas sem sentido dão erro de tipo; larguras e sinal de inteiros e nomes de variantes foram alinhados nos dois modos.
- `fracture`, `bedrock` e `tectonic` autorizam operações de ponteiro; `abyss` também autoriza endereços e chamadas cruas. `OFS_STRICT_FAULT=1` já exige o bloco; o modo padrão de migração avisa até 2027-01-09.
- `ofs fmt` preserva `*p`, `&x` e `-x` como unários no início de uma nova instrução, mantendo continuações reais de expressão.

### Changed / Alterado — F3 (primeiro passo): nomes resolvidos no typeck (2026-11-09)

- **PT** — **Identificador indefinido é erro de compilação** (antes aviso, e o nome chegava ao `llc` como `%nome`), com `arquivo:linha:coluna` reais (mapa de linhas do fonte expandido) e "você quis dizer X?". Globais de topo usados antes da linha que os declara, variantes de `strata` fora do PascalCase (`RED`) e `monolith` como tipo de campo deixaram de dar aviso. **`attach` de módulo inexistente é erro** com a lista dos caminhos tentados; `attach {x}` procura também em `$OFS_LIB_PATH` (separado por `:`) e em `$OFS_LIB_HOME`/`~/.ofs/libs`. **`seal { … }`** é sinônimo de `anchor`. `[AVISO DE TIPO]` continua aviso e não aparece mais em cascata com `unknown`.
- **PT** — Corrigido: `monolith` aninhado num campo de outro `monolith` no nativo (o campo de 8 bytes era usado como se a struct inteira estivesse ali; agora guarda o ponteiro do sub-objeto, como o interpretador). `(cond) as stone` gerava IR inválido (`zext i32` de um `i1`). Índice fora do limite: mensagem no stderr com índice e tamanho e código 1 nos dois modos (antes o nativo saía mudo e o `ofs run` devolvia `null`). No `ofs run`, um global com inicial maiúscula (`forge LIMITE = 5`) valia a variante `LIMITE` em vez de 5.
- **EN** — Undefined identifiers are compile errors (real file:line, "did you mean"); missing `attach` modules are errors and `attach {x}` also searches `$OFS_LIB_PATH` and `~/.ofs/libs`; `seal { … }` is a synonym of `anchor`. Fixed nested `monolith` fields in native code, `(cond) as stone`, silent out-of-bounds exit, and uppercase globals read as variants in `ofs run`.
- **ES** — Identificador indefinido es error de compilación (archivo:línea reales, "¿quiso decir?"); `attach` de módulo inexistente es error y `attach {x}` también busca en `$OFS_LIB_PATH` y `~/.ofs/libs`; `seal { … }` es sinónimo de `anchor`. Corregidos: `monolith` anidado en nativo, `(cond) as stone`, salida muda fuera del límite y globales en mayúscula leídos como variantes en `ofs run`.

### Fixed / Corrigido — compilador, memória e paridade (2026-11-08/09)

- **PT** — `a[i] = v` e `a[i] op= v` agora gravam no binário nativo (antes a atribuição sumia). `xs[i]` com `Array<obsidian>` em parâmetro ou campo é lido como texto. Palavra reservada usada como nome (`anchor`, `core`…) dá erro claro. `snprintf` e outras funções C variádicas são declaradas com `...` (um `crystal` às vezes saía como lixo). Intrínsecos `fault_count`, `fault_lead`, `fault_trail`, `fault_spin_*`, `fault_weave`, `fault_memcpy`, `fault_memset`, `fault_unreachable` implementados (nativo e interpretado). `?` com a mesma semântica nos dois modos. Erro de runtime do interpretador sai com código 1.
- **PT** — Memória: concatenação de strings cresce no lugar quando o compilador prova que é seguro, arrays e strings locais são liberados no fim do escopo, `a[i]` inline. Benchmark `strings` 223 ms / 520 MB → 15 ms / 6 MB; `alloc` 116 ms / 97 MB → 17 ms / 5 MB; `sort` 86 → 15 ms; compilar o próprio compilador 197 → 45 MB. O interpretador (`ofs run`) deixou de vazar ~3 KB por chamada: `fib(35)` interpretado roda com 2,3 MB. O runtime imprime `ofs: sem memoria` quando a alocação falha.

### Added / Adicionado — `ofs fmt`, `strbuf` e régua de paridade

- **PT** — **`ofs fmt`** (`ofs/tools/ofsfmt.ofs`): formatador com `--check`, `--diff`, `--stdin` e pasta recursiva; preserva comentários e não muda o IR gerado; formatar ao salvar no VS Code. **`strbuf`** no stdlib (buffer de texto que cresce). **`tests/parity/run.sh`**: roda os programas nos dois modos (`ofs run` × nativo) e gera `tests/parity/MATRIZ.md`. **`bench/run.sh`** mede o compilador do repositório com limite de memória; o site lê `bench/results.json`.

### Added / Adicionado — `ofs doc` (documentação gerada do código) e Referência do site

- **PT** — novo comando **`ofs doc`** (`ofs/tools/ofsdoc.ofs`, em OFS): documentação HTML gerada do código-fonte (módulos, `vein`/`rift vein`/`extern vein`, `monolith`/`impl`, chama/usado por, veja também, link para a linha no GitHub, busca `search.json`) e relatório de cobertura (`ofs doc --check` sai com 1 se um `.md` citar função inexistente). A wiki do site foi substituída pela **Referência** (`docs/ref/`, tema obsidiana): Guia + API gerada + Cobertura numa navegação só; `docs/wiki/` só redireciona. Ver `docs/TOOLS.md`.

### Added / Adicionado — Termux

- **PT** — **Termux**: o OFS agora roda no celular (`ofs run`, `ofs build`, ferramentas); wrapper detecta o Termux, pacote `ofs-termux-aarch64.tar.gz` (`src/packaging/termux/build_termux.sh`, anexado à release pelo CI) e `install_termux.sh`. Ver `docs/GETTING_STARTED.md`.

### Added / Adicionado — Entrada de texto pelo teclado do sistema (`android_input.ofs`, `oal.edit_open`)

- **PT** — novo stdlib `android_input.ofs` (Dialog + `EditText` por JNI, sem Java próprio) e `oal.edit_open`/`edit_state`/`edit_text`: teclado padrão do Android (Gboard) com cursor, rolagem, colar e autocompletar nos campos de texto; o `keyboard` da OAL continua como alternativa. Documentado em `docs/OAL_REFERENCE.md` e `docs/ANDROID.md`.
- **EN** — new stdlib `android_input.ofs` (Dialog + JNI `EditText`, no Java of our own) and `oal.edit_open`/`edit_state`/`edit_text`: the Android default keyboard (Gboard) with cursor, scrolling, paste and autocomplete in text fields; OAL `keyboard` remains as an alternative. Documented in `docs/OAL_REFERENCE.md` and `docs/ANDROID.md`.
- **ES** — nuevo stdlib `android_input.ofs` (Dialog + `EditText` por JNI, sin Java propio) y `oal.edit_open`/`edit_state`/`edit_text`: teclado predeterminado de Android (Gboard) con cursor, desplazamiento, pegar y autocompletar en los campos de texto; el `keyboard` de OAL sigue como alternativa. Documentado en `docs/OAL_REFERENCE.md` y `docs/ANDROID.md`.

### Added / Adicionado — OAL: barra de navegação inferior, menu suspenso, bottom sheet e segurar (long press)

- **PT** — **oalc + `oal_runtime`**: novos widgets genéricos `navbar` (abas embaixo com ícone e rótulo; o conteúdo e os `fab` respeitam a altura da barra) e `popup menu|sheet` (menu suspenso ⋮ ou bottom sheet, com fundo escurecido e tocar fora fecha); atributo `long=ação(item)` em `card`/`item` (segurar ~0,45 s, cancelado ao arrastar) e `bar "" logo=ícone`. As pilhas de `fab` no topo encolhem para não cobrir o D-pad/losango do mesmo lado. Documentado em `docs/OAL_REFERENCE.md`.
- **EN** — **oalc + `oal_runtime`**: new generic widgets `navbar` (bottom tabs with icon and label; content and `fab`s respect its height) and `popup menu|sheet` (⋮ drop-down or bottom sheet, dimmed scrim, tap outside closes); `long=action(item)` attribute on `card`/`item` (long press ~0.45 s, cancelled by dragging) and `bar "" logo=icon`. Top `fab` stacks shrink so they do not cover the D-pad/diamond on the same side. Documented in `docs/OAL_REFERENCE.md`.
- **ES** — **oalc + `oal_runtime`**: nuevos widgets genéricos `navbar` (pestañas abajo con icono y etiqueta; el contenido y los `fab` respetan su altura) y `popup menu|sheet` (menú desplegable ⋮ o bottom sheet, fondo oscurecido, tocar fuera cierra); atributo `long=acción(item)` en `card`/`item` (pulsación larga ~0,45 s, se cancela al arrastrar) y `bar "" logo=icono`. Las pilas de `fab` superiores se encogen para no tapar el D-pad/rombo del mismo lado. Documentado en `docs/OAL_REFERENCE.md`.

### Fixed / Corrigido — compilador e runtime (`core`, `as crystal`, `ofs_str_char_at`, `impl`)

- **PT** — **parser**: `core` como nome de função (`vein core()`, também dentro de `namespace`) descartava o corpo em silêncio; agora é erro de compilação claro ("`core` e palavra reservada…"), e **qualquer erro sintático encerra o `ofscc` com código 1** (antes as mensagens saíam no stdout e o build seguia). O exemplo `showcase.ofs`, que usava um bloco `if (...): ... obsid` inexistente, foi corrigido. **llvmgen**: `ofs_array_get(a, i) as crystal` (e `a[i] as T`) lê o elemento no tipo de `Array<T>` e converte (`sitofp` para `stone`), como `(x: stone) as crystal`; antes os bits do inteiro eram lidos como `double` (o contorno via função com parâmetro `stone` não é mais necessário). **runtime (`facet.ofs`)**: o cache do `ofs_str_char_at` comparava a string com `==` entre `obsidian`, que vira `strcmp` (O(n) por chamada; laço sobre 1 MB = ANR no Android, cujo runtime é compilado deste fonte); agora compara ponteiros, O(1) amortizado. O índice é de byte. **typeck/interpretador**: `r.metodo(args)` de `impl T` vira `T__metodo(r, args)`; antes o build nativo gerava `@r__metodo` indefinido (`09_impl_methods`, agora no teste diferencial). Testes: `ofs/tests/regress/run.sh`. Ponto fixo do self-host mantido (IR gen1 == gen2).
- **EN** — **parser**: `core` as a function name (`vein core()`, also inside a `namespace`) silently dropped the body; it is now a clear compile error ("`core` e palavra reservada…"), and **any syntax error makes `ofscc` exit with code 1** (messages used to go to stdout while the build went on). The `showcase.ofs` example, which used a nonexistent `if (...): ... obsid` block, was fixed. **llvmgen**: `ofs_array_get(a, i) as crystal` (and `a[i] as T`) loads the element with the `Array<T>` type and converts it (`sitofp` for `stone`), like `(x: stone) as crystal`; the integer bits used to be read as a `double` (the workaround through a function with a `stone` parameter is no longer needed). **runtime (`facet.ofs`)**: the `ofs_str_char_at` cache compared the string with `==` between `obsidian` values, which is `strcmp` (O(n) per call; a loop over 1 MB caused an ANR on Android, whose runtime is compiled from this source); it now compares pointers, amortized O(1). The index is a byte index. **typeck/interpreter**: `r.method(args)` from `impl T` becomes `T__method(r, args)`; native builds used to emit an undefined `@r__method` (`09_impl_methods`, now in the differential test). Tests: `ofs/tests/regress/run.sh`. Self-host fixed point kept (IR gen1 == gen2).
- **ES** — **parser**: `core` como nombre de función (`vein core()`, también dentro de un `namespace`) descartaba el cuerpo en silencio; ahora es un error de compilación claro ("`core` e palavra reservada…"), y **cualquier error sintáctico termina `ofscc` con código 1** (antes los mensajes salían por stdout y el build seguía). Se corrigió el ejemplo `showcase.ofs`, que usaba un bloque `if (...): ... obsid` inexistente. **llvmgen**: `ofs_array_get(a, i) as crystal` (y `a[i] as T`) lee el elemento con el tipo de `Array<T>` y lo convierte (`sitofp` para `stone`), como `(x: stone) as crystal`; antes los bits del entero se leían como `double` (ya no hace falta pasar por una función con parámetro `stone`). **runtime (`facet.ofs`)**: la caché de `ofs_str_char_at` comparaba la cadena con `==` entre `obsidian`, que es `strcmp` (O(n) por llamada; un bucle sobre 1 MB causaba ANR en Android, cuyo runtime se compila desde este fuente); ahora compara punteros, O(1) amortizado. El índice es de byte. **typeck/intérprete**: `r.metodo(args)` de `impl T` pasa a `T__metodo(r, args)`; el build nativo generaba `@r__metodo` indefinido (`09_impl_methods`, ahora en la prueba diferencial). Pruebas: `ofs/tests/regress/run.sh`. Punto fijo del self-host mantenido (IR gen1 == gen2).

### Added — teclado hex (OAL)

- **PT** — OAL: camada de teclado hex do `keyboard`, com `oal.kb_layer = 2` (teclas 0-9, A-F, apagar, `#` e ↵). Usada no hex do seletor de cor do M.O.O.N.
- **EN** — OAL: hex layer of the `keyboard`, selected with `oal.kb_layer = 2` (keys 0-9, A-F, backspace, `#` and ↵). Used by the M.O.O.N color picker hex field.
- **ES** — OAL: capa hex del `keyboard`, con `oal.kb_layer = 2` (teclas 0-9, A-F, borrar, `#` y ↵). Usada en el campo hex del selector de color de M.O.O.N.

### Added — gamepad na tela com estilos de botões (OAL)

- **PT** — OAL: widget `diamond -> ação(item) corner= look=` (4 botões de ação em losango; estilos `PAD_KEYS` teclas, `PAD_XBOX`, `PAD_PLAY` com formas vetoriais ✕ ○ □ △ sem logotipos, `PAD_NINTENDO`), evento `on key` (teclas de controle/teclado repassadas com filtro e sem repetição), `oal.pad_connected` (controle físico detectado pela fonte do evento). `icons.ofs`: `BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`, `KEY_ENTER`. `android.ofs`: `key_source`, `key_handled` (a tecla consumida não vai ao sistema) e analógico não vira toque.
- **EN** — OAL: `diamond -> action(item) corner= look=` widget (4 face buttons in a diamond; `PAD_KEYS` keycaps, `PAD_XBOX`, `PAD_PLAY` vector cross/circle/square/triangle with no logos, `PAD_NINTENDO`), `on key` event (filtered, repeat-free controller/keyboard keys), `oal.pad_connected` (physical gamepad detected from the event source). `icons.ofs`: `BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`, `KEY_ENTER`. `android.ofs`: `key_source`, `key_handled` (a consumed key does not reach the system); analog sticks no longer act as touch.

### Added — fontes CFF/TTC com fallback, vídeo AVI (M.O.O.N)

- **PT** — `ttf.ofs`: outlines **CFF** (Type 2 charstrings, subrs locais/globais, fontes CID com FDArray/FDSelect), coleções **TTC** (`load_face`, `load_face_named`, `face_count`), **fallback por glifo** (`set_fallback`, `set_fallback_file` com carga preguiçosa, `has_glyph`), limite do cache de glifos (`pool_limit`, `clear_cache`). Texto TrueType sai igual bit a bit ao de antes. Novo `avi.ofs`: leitor AVI + decodificador Microsoft Video 1 (16 bits), igual bit a bit ao ffmpeg. `wav.from_pcm`, `audio.position`. Contorno do compilador: `ofs_array_get(...) as crystal` lê o elemento como `double` sem converter (passe por uma função com parâmetro `stone`).
- **EN** — `ttf.ofs`: **CFF** outlines (Type 2 charstrings, local/global subrs, CID fonts with FDArray/FDSelect), **TTC** collections (`load_face`, `load_face_named`, `face_count`), **per-glyph fallback** (`set_fallback`, lazily loaded `set_fallback_file`, `has_glyph`), glyph cache limit (`pool_limit`, `clear_cache`). TrueType text renders bit-identically to before. New `avi.ofs`: AVI reader + Microsoft Video 1 (16-bit) decoder, bit-identical to ffmpeg. `wav.from_pcm`, `audio.position`. Compiler workaround: `ofs_array_get(...) as crystal` loads the element as `double` without converting (go through a function with a `stone` parameter).

### Added — plugins `.moonpack`, WebView, zip, seletor de cor (OAL)

- **PT** — `zip.ofs`: extração em blocos (`xbegin`/`xstep`/`xstep_ms`/`xpct`/`xabort`) sobre o novo inflate retomável do `png.ofs` (`inflate_begin/step/take/abort`); CRC e sha256 calculados enquanto extrai. Instalar o `.so` de 76 MB do Godot no M.O.O.N deixou de gerar ANR com toques durante a extração.
- **EN** — `zip.ofs`: chunked extraction (`xbegin`/`xstep`/`xstep_ms`/`xpct`/`xabort`) on top of the new resumable inflate in `png.ofs` (`inflate_begin/step/take/abort`); CRC and sha256 are computed while extracting. Installing Godot's 76 MB `.so` in M.O.O.N no longer ANRs on touches during extraction.


- **PT** — `zip.ofs` (ler/extrair zip com o inflate do `png.ofs`, criar zip sem compressão, `crc32`), `sha256.ofs` (SHA-256 e CRC-32), `png.inflate_raw`/`out_ptr`/`out_len`; `android.ofs`: JNI genérico (`jni_call`, `jni_new`, `jni_scall`, `jni_static_int_field`, referências globais, arrays de bytes/objetos); `android_http.ofs` (HTTPS por `HttpURLConnection` via JNI, em passos, também `file://`; o OpenSSL não é ligável num APK); `android_webview.ofs` (WebView em tela cheia num `Dialog`, via JNI, sem Java próprio: HTML com shim injetado por `loadDataWithBaseURL`, canal de volta pelo `document.title`); `icons.ofs`: `RPGM`, `TYRANO`. OAL: widget **`colorpicker value=expr -> ação(item)`** (quadrado saturação/valor, barra de matiz, prévia e hex), `oal.set_palette_full` (botão, botão pressionado, borda, selo; texto sobre destaque/botão por contraste), `oal.hsv_to_rgb`/`contrast_ink`; o botão `back` da barra agora fica no **lado esquerdo**, antes do título (`oll.move_child_first`). Cuidado do compilador: `core` é palavra reservada (o corpo da função some em silêncio).
- **EN** — `zip.ofs` (read/extract zip with the `png.ofs` inflate, create stored zip, CRC-32), `sha256.ofs` (SHA-256 and CRC-32), `png.inflate_raw`/`out_ptr`/`out_len`; `android.ofs`: generic JNI (`jni_call`, `jni_new`, `jni_scall`, `jni_static_int_field`, global refs, byte/object arrays); `android_http.ofs` (HTTPS through `HttpURLConnection` via JNI, stepwise, also `file://`; OpenSSL cannot be linked in an APK); `android_webview.ofs` (full-screen WebView in a `Dialog` via JNI, no Java of our own: HTML with the shim injected by `loadDataWithBaseURL`, return channel through `document.title`); `icons.ofs`: `RPGM`, `TYRANO`. OAL: **`colorpicker value=expr -> action(item)`** widget (saturation/value square, hue bar, preview and hex), `oal.set_palette_full` (button, pressed button, border, badge; text on accent/button by contrast), `oal.hsv_to_rgb`/`contrast_ink`; the bar `back` button now sits on the **left**, before the title (`oll.move_child_first`). Compiler caveat: `core` is a reserved word (the function body silently disappears).
- **ES** — `zip.ofs` (leer/extraer zip con el inflate de `png.ofs`, crear zip sin compresión, CRC-32), `sha256.ofs` (SHA-256 y CRC-32), `png.inflate_raw`/`out_ptr`/`out_len`; `android.ofs`: JNI genérico (`jni_call`, `jni_new`, `jni_scall`, `jni_static_int_field`, referencias globales, arrays de bytes/objetos); `android_http.ofs` (HTTPS con `HttpURLConnection` por JNI, por pasos, también `file://`; OpenSSL no se puede enlazar en un APK); `android_webview.ofs` (WebView a pantalla completa en un `Dialog` por JNI, sin Java propio: HTML con el shim inyectado por `loadDataWithBaseURL`, canal de vuelta por `document.title`); `icons.ofs`: `RPGM`, `TYRANO`. OAL: widget **`colorpicker value=expr -> acción(item)`** (cuadrado saturación/valor, barra de matiz, vista previa y hex), `oal.set_palette_full` (botón, botón pulsado, borde, sello; texto sobre acento/botón por contraste), `oal.hsv_to_rgb`/`contrast_ink`; el botón `back` de la barra ahora va a la **izquierda**, antes del título (`oll.move_child_first`). Aviso del compilador: `core` es palabra reservada (el cuerpo de la función desaparece en silencio).

### Added — Android (aarch64) e OAL v0

- **Alvo Android**: `OFSCC_TARGET=android` emite `aarch64-unknown-linux-android26`; o runtime `magma` compila para aarch64 sem mudanças (só usa a libc/bionic). `net.resolve` agora lê `struct addrinfo` do bionic (ordem `ai_addr`/`ai_canonname` invertida em relação à glibc). Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`ofs build --target android app.ofs|app.oal`**: gera o APK sem Gradle/Java (`clang` do NDK, `-Wl,-init,__ofs_init_globals`, `aapt2`, `zipalign -P 16`, `apksigner`), com `--install`, `--serial` e `--manifest`. Se o `ofscc` instalado não tiver `OFSCC_TARGET`, compila um do fonte (`~/.cache/ofs/android/`). O wrapper rodando do repo usa a stdlib do repo.
- **`fault_addr(vein)` e `fault_call(endereco, args...)`**: endereço de uma vein como `stone` (`ptrtoint`) e chamada indireta pela convenção de chamada do sistema (`inttoptr` + `call`). Permite callbacks nativos (`qsort`, NativeActivity, ALooper, AChoreographer) e tabelas de funções (JNI). Teste: `ofs/tests/runtime/test_fault_addr_qsort.ofs`. Ponto fixo do self-host mantido (IR gen1 == gen2).
- **stdlib `android.ofs`**: backend NativeActivity **100% OFS, sem nenhum `.c`** (o `android_native_app_glue` saiu): exporta `ANativeActivity_onCreate`, preenche `activity->callbacks` com `fault_addr`, entrada por `AInputQueue_attachLooper`, frames por `AChoreographer_postFrameCallback`, tudo na thread principal; ciclo de vida, toque, voltar, rotação, áreas das barras do sistema, `ANativeWindow` RGBA, `set_orientation` via JNI, caminhos do app, log.
- **OAL v0 (Obsidian Android Language, `.oal`)**: `ofs/tools/oalc.ofs` gera `AndroidManifest.xml` + `<nome>_oal.ofs`; `app`, `use`/`attach`, `style` (`fill`, `ink`, `curve`, `opacity`, `pressed`), `screen` com `bar`, `button`, `button.icon`, `title`, `text`, `list`/`grid` com `from`, `card`, `row`, `portrait`/`landscape`, `fab`, `dpad`; ações `-> funcao(item)`, `@tela`, `@back`, `@quit`, `@portrait`/`@landscape`/`@auto`; `on back/pause/resume/rotate/low_memory`. Runtime `oal_runtime.ofs` (núcleo de layout do `oll.ofs`, `canvas`/`raster`/`ttf`/`icons`) + `oal_android.ofs`; `oal_x11.ofs` é experimental. Doc: `docs/OAL_REFERENCE.md` (+ `en/`, `es/`); teste: `ofs/tests/oal/run.sh`.
- **`icons.ofs`**: ícones `PLUGIN`, `SAVE`, `FOLDER`, `PLAY`, `HAMBURGER`, `GAMEPAD` e apelidos em `by_name` (`plugins`, `import`, `load`, `config`...).
- **stdlib**: novos `wav.ofs` (decodificador WAV PCM 8/16 bits e Microsoft ADPCM) e `audio_android.ofs` (saída AAudio com mixer na thread de áudio); `ttf.ofs` ganhou texto em várias linhas (`ttf.wrap`, `ttf.draw_wrapped`); `icons.ofs` ganhou ícones de interface (`AUTO`, `SKIP`, `EYE`, `ROTATE`, `TRASH`, `VOLUME`, `KEYBOARD`, `JOYSTICK`, `TABS` ...) e de motor (`WINDOWS`, `RENPY`, `UNITY`, `MOON`, `UNKNOWN`).

- **OAL v1**: widgets `image`, `canvas [full] draw= touch=` (área desenhada pelo app, com toques por dedo), `tabs`/`tab`, `slider`, `toggle`, `progress`, `field`, `keyboard` (teclado na tela), blocos `if`/`else`; `item`/`card` com `image=`, `icon=` dinâmico, `badge=`/`badge_icon=`; `text`/`empty` em várias linhas; rótulos e ícones como expressões; `fab.classe.icon`; cantos `bottom_row`/`top_row`/`right_column`/`left_column` ou expressão; eventos `on start` e `on frame`; `app` com `assets "pasta"` e ícone PNG copiado para `res/mipmap/`. Runtime: **multitoque por dedo**, cache de PNG, `oal.toast`, `set_animating`, `reset_to`/`replace`, `set_text_scale`, `set_overlay_scale`, `set_palette` (tema), cópia para a janela só quando algo muda. Doc: `docs/OAL_REFERENCE.md` (+ `en/`, `es/`).
- **`android.ofs`**: multitoque (`touch_id`, `EV_POINTER_DOWN/UP`, `ptr_*`), ajudantes JNI (`jni_find_class`, `jni_string`, `jni_call_object`, `jni_call_void1`, `jni_static_bool`, `package_name`, `start_intent`), `is_external_storage_manager`/`open_all_files_settings` (`MANAGE_EXTERNAL_STORAGE`), **tela cheia imersiva** (`set_immersive`, reaplicada ao recuperar o foco), desenho na área do recorte da câmera (`set_cutout_short_edges`), `keep_screen_on`, `asset_read`, `redraw_needed`. A CLI linka `-laaudio`. Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`android.ofs` — modo motor** (hospedar SDL/Godot na própria `NativeActivity`, sem Java no APK): `release_window` (`Window.takeSurface(null)`/`takeInputQueue(null)` em `EV_CREATE`), `set_content_view`, `dex_load_class` (`DexClassLoader`, vários `.dex` com `:`), `jni_scall_cls`, `jni_take_error`/`jni_error`, `set_read_only`, `intent_extra`, `self_intent`, `restart_process` (reabre a activity num processo novo). Doc: `docs/ANDROID.md` (+ `en/`, `es/`).
- **`icons.ofs`**: 30 ícones novos (auto, pular, histórico, olho/esconder, girar, retrato, paisagem, lixeira, editar, imagem, volume, texto, paleta, ok, armazenamento, motores `windows`/`renpy`/`unity`/`moon`/`unknown`, teclado, apagar, shift, pausa, joystick, espaço, seta, tamanho, abas) e apelidos em `by_name`.

### Fixed — compilador

- **runtime**: `ofs_array_pop` agora devolve o elemento removido (antes devolvia lixo/0 para quem usava o valor).
- **driver (`attach`)**: o caminho de `attach {F:...}` é normalizado (`./`, `../`, barras duplicadas) antes de checar duplicidade, então o mesmo arquivo não é incluído duas vezes.
- **net**: `net.resolve` lê `struct addrinfo` do bionic (Android), onde `ai_addr`/`ai_canonname` estão em ordem diferente da glibc.
- **llvmgen**: um `extern vein` definido no próprio módulo não é mais redeclarado (`invalid redefinition of 'ofs_alloc'` no `magma.ofs` e no `test_magma_full`).

### Added — stack gráfica 100% OFS (base do Catalyst Browser)

- **`raster.ofs`**: rasterizador vetorial com antialiasing por acumulação de área (estilo font-rs): `move_to`/`line_to`/`quad_to`/`cubic_to`/`close`, retângulos arredondados, círculos, cápsulas (traços), arcos, anéis, e composição no Canvas com alfa.
- **`ttf.ofs`**: leitor TrueType (cmap 4/12, glifos simples e compostos, hhea/hmtx) com UTF-8, cache de glifos, posicionamento subpixel (1/4 px), escurecimento de hastes, `width`, `ellipsize`, `draw_centered`. Texto real (Inter, Noto, DejaVu) com acentos.
- **`x11win.ofs`**: janela X11 nativa em OFS puro (Xlib via `extern`): apresentação do Canvas por `XPutImage`, eventos de teclado com texto UTF-8 e teclas mortas pt-BR (´ ` ^ ~ ¨ ç), mouse, roda, resize, fechar (`WM_DELETE_WINDOW`), cursores (seta/mão/texto), ícone da janela (`_NET_WM_ICON`), `now_ms`/`sleep_ms`.
- **`icons.ofs`**: 20 ícones vetoriais de interface (voltar, avançar, recarregar, casa, +, fechar, cadeado, info, estrela, menu, busca, globo, download, histórico, engrenagem, perfil, parar, arquivo, favorito, escudo) com cache por tamanho.
- **`hashmap.ofs`**: tabela hash inteiro→inteiro com endereçamento aberto e crescimento automático.

### Fixed — compilador (`ofscc`), verificado por bootstrap com ponto fixo (vN.ll == vN+1.ll)

- **parser**: `*`, `-` ou `&` no início de uma nova linha agora iniciam um novo comando. Antes, `v = *p` seguido de `*p = 0` virava `v = *p * p = 0`.
- **parser**: operadores unários aplicam-se à expressão pós-fixa completa — `!ns.fn(x)` é `!(ns.fn(x))`, não `(!ns).fn(x)` (gerava chamada para `@fn` inexistente).
- **llvmgen**: globais de `namespace` acessíveis de fora (`raster._acc`, `cfg.contador = ...`, `cfg.contador++`); antes geravam GEP sobre `%unknown`.
- **llvmgen**: globais com literal negativo (`forge x: stone = -1`) eram emitidos como `0`. Afetava o próprio compilador (`interpreter___ret_ref`).
- **typeck**: `ofs_array_get`/`ofs_array_pop`/`ofs_array_len`/`ofs_array_push`/`ofs_array_set` sem `extern` declarado agora têm tipo inferido de `Array<T>` (antes `unknown` → ponteiro → IR inválido).
- **canvas**: `_sin_deg`/`_cos_deg` com redução de ângulo a [-π/2, π/2] e série de 6 termos (erro de ~20% perto de 180° deformava arcos).
- **dist**: `ofs/dist/ofscc`, `ofs/dist/ofscc.ll` e `ofs/dist/stdlib/` estavam dessincronizados do fonte — o driver usava um `canvas.ofs` antigo sem `draw_shadow` (segfault no Catalyst) e um `ofscc` sem `stacksave` nos loops. Regenerados a partir do fonte.
- **runtime (`ofs_str_char_at`)**: chamava `strlen` a cada caractere (O(n²) em laços sobre strings). Agora guarda em cache (ponteiro, comprimento) da última string, validado pelo terminador NUL. Laço sobre 164 KB: 0,203 s → 0,014 s. Aplicado à mão em `ofs/dist/magma.ll` e `ofs/dist/magma_windows.ll` (que têm ajustes manuais) e espelhado em `stdlib/runtime/facet.ofs`; `magma.o` regenerado.
- **typeck**: builtins de string sem `extern` (`ofs_str_len`, `ofs_str_char_at`, `ofs_str_eq`, `ofs_str_contains`, `ofs_str_concat`, `ofs_str_substr`, `ofs_stone_to_obsidian`) têm tipo inferido (antes `unknown` → IR inválido em `forge n = ofs_str_len(s)`).
- **typeck/interpreter (`ofs run`)**: globais de `namespace` são pré-declarados com o nome mangled e `ns.global` é reescrito para `ns__global` antes dos backends — some o falso aviso "identificador desconhecido" e `ofs run` passa a ler/escrever esses globais. O interpretador também passa a inicializar globais declarados dentro de `namespace` (antes ficavam nulos até para o próprio namespace).
- **bootstrap**: `ofs/bootstrap/*.ofs` sincronizado com `ofs/ofscc/` (era um retrato antigo sem `interpreter`, `events`, `reporter`); scripts apontavam para `ofs/ofs/bootstrap/ofscc.ofs` (inexistente — `bootstrap-minimal.sh` falhava na Fase 2) e agora usam `ofs/ofscc/ofscc.ofs`. `OFS_BOOTSTRAP_SELFHOST=1 bootstrap-minimal.sh --validate` passa com determinismo validado.

- **driver (`attach {modulo}`)**: a forma curta documentada (`attach {canvas}`, `attach {terminal-colors}`) nunca carregava o módulo — só `attach {F:arquivo.ofs}` funcionava. Agora resolve `modulo.ofs` na stdlib (hífen → underscore), com prioridade sobre arquivo local homônimo; vale para `build` e `run`.
- **lexer (literais hex)**: `0xFF`, `0x1A1A2E` iam crus para o LLVM IR (lidos como ponto flutuante → "floating point constant invalid") e não funcionavam no interpretador. Agora viram decimal no lexer; `0xFFFFFFFFFFFFFFFF == -1` como em C.
- **llvmgen (inteiros pequenos)**: `u8`/`u16`/`u32`/`i8`/`i16`/`i32` são estendidos para `i64` (zext/sext) em operações binárias e no `echo` — `(r as u32 << 16) | ...` gerava IR inválido e `echo(pixel: u32)` chamava `echo_obsidian` com inteiro.
- **examples**: 28 de 33 compilam (antes 21). Restam 3 exclusivos de Windows, `attach_local_lib.ofs` (biblioteca sem `main`) e `hybrid_fault_console.ofs` (`fault_count` sem implementação no llvmgen).
- **VS Code (1.0.10)**: autocompletar, hover e mapa de arquivos com `fs`, `net`, `http`, `oll`, `ui`, `raster`, `ttf`, `x11win`, `icons`, `hashmap`; snippets `x11win-app` e `hashmap`; toolchain empacotado (`bin/linux-x64`: `ofs`, `ofscc`, `magma.o`, stdlib) atualizado.
- **site/docs**: páginas de stdlib (PT/EN/ES) regeneradas pelo `build_site.ofs` com os novos módulos; `docs/en/STANDARD_LIBRARY.md` e `VISUAL_UI.md` (PT/EN) com a stack gráfica 100% OFS.

- **lexer (`\r` e `\t` em strings)**: o caso existia, mas usava os literais `"\r"`/`"\t"`, que dependem do compilador anterior; como a semente não os convertia, o erro se perpetuava no bootstrap e `"\r\n"` gerava os bytes `\` `r`. Cabeçalhos HTTP de `http.ofs`/`webserver.ofs` saíam inválidos (servidores respondiam 400). Agora os bytes são construídos por código.
- **llvmgen (bool em arrays)**: `ofs_array_set/push(a, i, x || y)` gravava um `i1` num slot `i32` (IR inválido); o valor agora é estendido.
- **llvmgen**: `ofs_str_char_at_known` passa a ser declarada automaticamente como as demais funções de string.
- **driver**: `attach {F:/caminho/absoluto.ofs}` aceita caminho absoluto.
- **net.ofs**: `net.resolve(host)` — DNS via `getaddrinfo` em OFS (`net.is_ipv4`).
- **Catalyst 3.0.0**: reescrito sobre a stack gráfica OFS — interface estilo Chrome, abas com histórico próprio, omnibox editável, favoritos, menu, parser HTML/CSS novo, layout com quebra de linha, flex, links, rolagem, DNS e redirecionamentos HTTP.

- **net.ofs**: `net.recv_all(fd)` (recepção binária segura, `net.last_len`), `net.set_timeout` e `net.timeout_s` (15 s padrão em `tcp_connect`; antes um servidor mudo travava o programa para sempre).
- **Catalyst 3.1.0**: histórico e downloads persistentes em `~/.catalyst` / `~/Downloads` (downloads binários reais), sistema de plugins `.cai` (estilos, bloqueio, redirecionamento, busca, páginas `ofs://ext/`, botões, atalhos, página inicial), página `ofs://plugins`, Google como busca padrão, ícone de cristal (`assets/catalyst.svg`).

- **llvmgen (`&&` / `||`)**: o código nativo avaliava sempre os dois lados (sem curto-circuito); `i >= 0 && arr[i]` lia fora do array. Agora o lado direito só roda quando necessário, como no interpretador e em C.
- **parser (sombreamento)**: parâmetros e variáveis locais de funções num `namespace` eram renomeados para o global homônimo (`forge bg = ...` lia e sobrescrevia `ns__bg`). Agora locais sombreiam globais.
- **stdlib**: `icons.by_name(nome)`.
- **Catalyst 3.2.0**: configurações redesenhadas (barra lateral estilo Chrome, busca estilo Firefox, cartões, interruptores, opções e botões com ícones), tema claro/escuro, tamanho de fonte, barra de favoritos opcional, idiomas pt/en/es, escolha do mecanismo de busca, nova aba com caixa de pesquisa, formulários (`<input>`, `<button>`, envio GET) e a tag `<icon name>` nas páginas.

- **Catalyst 3.3.0**: Catalyst Shield (bloqueio nativo de anúncios/rastreadores: rede, cosmético estilo EasyList, heurística, filtros do usuário, liberação por site, contador e painel na omnibox), Visão Essência (páginas dependentes de JavaScript exibidas a partir de JSON-LD, `__NEXT_DATA__`, OpenGraph e links, sem executar scripts), 6 cores de destaque, tema dinâmico por `theme-color`, famílias de fonte (Inter, Noto Sans, DejaVu, Serif), favoritos persistentes com gerenciador `ofs://bookmarks`.

- **stdlib `tls.ofs`**: HTTPS via OpenSSL do sistema (SNI, verificação de certificado e de nome); linkar com `OFS_LINK_LIBS="-lssl -lcrypto"`.
- **stdlib `png.ofs`**: decodificador PNG 100% OFS com inflate/zlib próprio (cinza, RGB, paleta 1–8 bits, alfa); decodificação idêntica pixel a pixel nos testes; `draw`, `draw_cover`, `draw_region`.
- **driver `ofs`**: variável `OFS_LINK_LIBS` para bibliotecas extras do sistema no link.
- **stdlib `x11win.now_ms`**: funciona sem janela aberta (antes travava no modo headless).
- **CI**: runner `macos-14` foi aposentado pelo GitHub ("configuration 'macos-14-arm64-us-default' is not supported"); `build.yml` e `release.yml` passam a usar `macos-latest`.
- **Catalyst 3.4.0**: HTTPS, HTTP/1.1 com chunked, CSS externo com cache, `@media`/`@supports`, cascata indexada por seletor (G1: CSS de 40 ms), parser HTML 20× mais rápido em páginas com JS inline, perfilador `CATALYST_PROFILE=1`, quebra de palavras longas, `flex-shrink`, usuários com exportar/importar (`.catprofile`), cores livres de destaque e fundo, papel de parede PNG/gradiente na nova aba.

### Known issues

- Global de tipo `monolith` (`forge cv: Canvas` em escopo de namespace) reserva só um ponteiro; atribuir a struct inteira corrompe memória. Use variável local ou passe por parâmetro.
- `stdlib/runtime/frame.ofs` (janela do `magma.o`) é um stub; use `x11win.ofs` para janelas reais.

### Added

- **Reporter Fases 2–5 (ofscc)**:
  - **Fase 2 — i18n**: catálogo embutido en/pt/es com detecção automática de locale (`OFS_LANG` > `LANG` > `en`) e TOMLs espelho em `ofs/ofscc/locale/` para tradutores e CI de paridade.
  - **Fase 3 — Reporter Fancy**: verbos alinhados em coluna fixa, símbolos ANSI, cores com degradação automática (`NO_COLOR` / `TERM=dumb`).
  - **Fase 4 — animação**: spinner single-thread entre estágios, `\r` + clear line, desligável via `OFS_ANIM=0`.
  - **Fase 5 — Json NDJSON**: eventos extras (`locale`, `msg_key` + `args[]`, `duration_ms_total`) e stub de saída `twin` em NDJSON.
- **CI golden files**: workflow `golden.yml` re-bootstrapa o compilador e compara saídas Plain/Fancy/Json e de locale contra binário recém-gerado.

### Added

- **canvas (camada de pintura)**: mistura alfa ARGB (`argb`, `blend_pixel`), antialiasing por SDF de 1px (`fill_rounded_rect_aa`, `stroke_rounded_rect_aa`, `fill_circle_aa`, `stroke_arc`), pilha de clip retangular (`push_clip`/`pop_clip`/`clear_clips`), sombra suave em camadas (`draw_shadow`) e gradiente vertical (`fill_gradient_v`). `set_pixel` respeita clip e normaliza cores ARGB.
- **OLL**: constantes nomeadas `OLL_WINDOW…OLL_PROGRESS`, `tabs` agora usa layout horizontal, `stack`/`container` sobrepõem os filhos, campo `progress: stone` próprio no `OllNode` (`value:`/`progress:`), barras de progresso desenhadas de fato (trilha + preenchimento AA), render com bordas arredondadas antialiased e sombra suave por `elevation`, e cores `#RRGGBBAA` com canal alfa.
- **CI**: golden de render (`tests/render/run.sh`) compara o PPM da cena (`attach {canvas}` + `attach {oll}`) bit a bit no job Linux.

### Fixed

- **llvmgen**: constante inteira `0` em global com tipo ponteiro (ex.: `forge x: Array<T> = []`) emitia `global ptr 0`, rejeitado pelo llc — agora emite `global ptr null`.
- **llvmgen (`emit_global_init`)**: globais com tipo genérico `Array<T>` nunca passavam no teste `ofs_str_eq(gt, "Array")`, então o buffer interno não era alocado no `__ofs_init_globals` e todo `ofs_array_push` virava no-op (parser/lexer do compilador auto-hospedado perdiam estado). Agora o prefixo `Array<` é reconhecido e os elementos literais são inicializados. Corrige o bootstrap v3→v4 e a compilação nativa de `installer_wizard_linux.ofs` no release.
- **llvmgen (loops)**: cada iteração de `while`/`cycle` agora envolve o corpo com `llvm.stacksave`/`llvm.stackrestore` — allocas de variáveis locais ao corpo não acumulam pilha em builds não-otimizados (`llc -O0`). Corrige stack-overflow renderizando retângulos grandes no Canvas (ex.: Catalyst Browser) e em qualquer loop com milhares de iterações.
- **cli (`ofs run --native`)**: saída do reporter de compilação redirecionada para stderr, deixando o stdout do programa limpo (paridade com `ofs run` interpretado).
- **tests/golden**: caso Fancy ANSI neutraliza explicitamente `NO_COLOR`/`OFS_LANG`, que vazavam das variáveis do step de CI; o bootstrap do seed volta a gerar IR válido (82 buffers de arrays globais restaurados).
- **bootstrap**: `ofs_str_substr` sem terminação NUL, contagem de limites de `attach {F:...}` e tamanhos de allocação de `monolith` corrigidos.
- **portabilidade**: `snprintf` e `ofs_stone_to_obsidian` reescritos em OFS puro; `crystal` formata como `%.15g` com sufixo `.0` (paridade).
- **CI**: `clang -no-pie` (Linux) e `-Wl,-no_pie` (macOS) ao linkar `ofscc.ll` gerado por llc non-PIE; `-Wl,/force:multiple` (Windows).

### Changed

- **Licença v1.0.151**: adoção de **Apache-2.0** (`LICENSE`, `docs/legal/LICENSE`) e **Política de Marca** (`TRADEMARK.md`).
- **`docs/pt/STATUS_REPORT.md`** movido para `src/archive/STATUS_REPORT.md`; site passa a apontar apenas para o CHANGELOG.

### Self-Hosted Compiler — Marcos 5–6 (Fixed)

- **Marco 5**: Typechecker no longer OOMs on deep AST paths — hot accessor functions extracted to keep stack pressure bounded during diagnostic walks.
- **Marco 6a (mine loops)**: Deferred `anchor` statements were emitted at scope-exit in FIFO order, breaking `defer`-style semantics. The LLVM generator now walks the anchor stack in reverse (LIFO) so that the most recently registered anchor runs first, matching Go/Zig conventions.
- **Marco 6b (assay / strata)**: `strata` variants had no object representation, producing invalid `icmp eq i64` against `ptr` loads and undefined symbols when constructors like `Crack("boom")` were called. Variants are now global `i64` tags registered in `_variant_names`/`_variant_tags` and variant constructors lower to the tag constant.
- **Codegen**: `Array<T>` element loads now infer the right scalar type (`ptr` for `Array<obsidian>`, `double` for `Array<crystal>`, `i1` for `Array<bool>`), avoiding invalid `call i64 @ofs_str_eq(ptr %x)` patterns after reading from a stone-typed slot.
- **Typeck**: `is_variant_name` tightened to strict PascalCase (starts uppercase, contains at least one lowercase, no underscores). This prevents `EXEC_OK`, `NK_CORE_DECL` and other `SCREAMING_SNAKE` constants from being typed as variants (which previously forced a `ptr` alloca and corrupted downstream code).
- **Typeck / Codegen**: `type_node_name` now preserves the full generic spelling (`Array<obsidian>` instead of bare `Array`), enabling downstream consumers (collect_globals, VAR_DECL emission, array indexing) to pick the correct value type.

### Self-Hosted Compiler — Marcos 5–6 (Validated)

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

