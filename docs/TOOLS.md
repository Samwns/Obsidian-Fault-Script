# Ferramentas do OFS

## Limpeza automática

Cada execução de `ofs build`, `ofs run` (inclusive `--native`) e `ofs refract` usa uma pasta temporária própria. Antes de começar, a CLI remove pastas marcadas de processos encerrados. Ao sair, inclusive por erro, descarta os intermediários e preserva o resultado final do build. Depois de uma interrupção abrupta, a próxima execução ou `ofs clean` recolhe as sobras. Pastas de processos ativos e arquivos do projeto são preservados. Para compartilhar caches entre execuções, defina `OFS_QUARTZ_CACHE` ou `OFS_MAGMA_CACHE` explicitamente.

## `ofs doc`: documentação gerada do código

`ofs doc` lê arquivos `.ofs` e gera uma referência HTML estática (como `rustdoc` ou `godoc`): uma página por módulo, com cartões de função, busca e um relatório de cobertura. A ferramenta é escrita em OFS (`ofs/tools/ofsdoc.ofs`) e funciona em qualquer projeto OFS.

```bash
ofs doc                          # ofs/stdlib, ofs/tools e ofs/ofscc do repositório -> docs_api/
ofs doc minha_pasta -o docs_api/ # qualquer pasta (recursivo) ou um único .ofs
ofs doc --check                  # só verifica: imprime a cobertura, não gera HTML
```

Opções: `-o <pasta>` (saída, padrão `docs_api`), `--check`, `--docs <pasta>` (os `.md` do projeto; padrão `docs/` se existir), `--title <nome>`, `--repo <url do GitHub>` (liga "Fonte" à linha no GitHub), `--lang pt|en|es` (idioma da interface; padrão `OFS_LANG`). Para ver o resultado: `cd docs_api && python3 -m http.server 8765`.

No site, o `build_site.ofs` roda o mesmo gerador a cada build e junta a API ao Guia numa só navegação em `docs/ref/` (Referência).

### O que aparece em cada módulo

- `namespace`, `monolith` (campos e tipos), `impl` (métodos), `vein`, `rift vein` (selo **exportada · abi c**), `extern vein` (selo **externa: libc/NDK**), `core` e constantes/globais.
- Assinatura completa: parâmetros, tipos e retorno. Nomes de `monolith` nos tipos viram links.
- **Chama** (funções conhecidas usadas no corpo) e **Usado por** (o inverso, em todo o código analisado).
- **Veja também**: seções dos `.md` de `docs/` que citam a função ou o módulo.
- **Fonte**: link para a linha no GitHub.
- **Estrato e permissões** (A5.4 + Ideia 4): selos `stratum ...`, `claim ...` e `caprock ...` no topo da página do módulo, lidos do cabeçalho do arquivo (também na forma `//! claim`); `stratum abyss` ganha o selo "pede tudo". No `--dump`, uma linha `modulo|stratum ...|claim ...` por módulo que declara algo.
- Funções que começam com `_` são internas: ficam numa seção recolhida e não entram na cobertura.

### Como comentar o código

O comentário de uma declaração são as linhas `//` contíguas imediatamente acima dela (sem linha em branco no meio), ou um bloco `/** ... */`. O primeiro bloco do arquivo, separado por uma linha em branco, descreve o módulo.

```ofs
// hashmap: tabela hash inteiro -> inteiro (comentário do módulo).
//
//   forge m = hashmap.new(64)
//   hashmap.set(m, 42, 7)

namespace hashmap {
    // Cria uma tabela com capacidade inicial `cap`.
    //
    // O primeiro parágrafo é o resumo (aparece na busca e nos índices).
    // Linhas indentadas com 2+ espaços viram bloco de código;
    // `nome` vira link quando existe no código.
    // @param cap capacidade inicial (potência de 2 é melhor)
    // @returns o identificador da tabela
    // @example
    //   forge m = hashmap.new(64)
    vein new(cap: ingot) -> ingot {
        return _alloc(cap);
    }
}
```

| Marca | Efeito |
|---|---|
| `@param nome texto` | descrição na tabela de parâmetros |
| `@returns texto` | descrição do retorno |
| `@example` | o resto do comentário vira um bloco de código |
| `` `nome` `` | link para a função, tipo ou módulo, se existir |
| `// ──── título ────` / `// ----` | linha decorativa, ignorada |

Limitações: as chaves `{` de `namespace`, `impl`, `monolith` e do corpo de `vein` devem estar na mesma linha da declaração (estilo do stdlib).

### Cobertura ("o que falta documentar")

A página **Cobertura** (e a saída de `ofs doc --check`) mostra:

1. quantas funções públicas (`vein`/`rift vein` sem `_`) têm comentário, por módulo e no total, com o percentual e a lista do que falta;
2. as funções **citadas em `docs/*.md` que não existem no código**: `modulo.funcao(` quando `modulo` é um módulo ou namespace conhecido, e um nome com `_` citado entre crases com parêntese de abertura que não existe em lugar nenhum. Nomes `fault_*`, funções definidas como exemplo em blocos de código dos próprios `.md` e assinaturas de exemplo (`` `f(x) -> T` ``) não contam.

`ofs doc --check` sai com código **1** se houver função citada inexistente, para usar no CI:

```bash
ofs doc --check || exit 1
```

### Teste

`ofs/tests/ofsdoc/run.sh` compara o extrator com `ofs/tests/ofsdoc/expected.txt` (nomes, assinaturas, comentários, chama/usado por) e confere o código de saída do `--check`.

## `ofs fmt`: formatador

`ofs fmt` formata código `.ofs` (ferramenta escrita em OFS, `ofs/tools/ofsfmt.ofs`).

```bash
ofs fmt arquivo.ofs     # reescreve no lugar
ofs fmt src/            # pasta, recursivo (só .ofs); sem alvo = pasta atual
ofs fmt --check [alvos] # CI: lista o que mudaria e sai com código 1
ofs fmt --diff [alvos]  # mostra o diff, não escreve
ofs fmt --stdin         # lê da entrada padrão, escreve na saída (editores)
ofs fmt --semi [alvos]   # põe só o `;` que falta (sem reformatar)
ofs fmt --semi --fmt [alvos] # `;` que falta e formatação normal juntos
```

Regras: recuo de 4 espaços (linhas de continuação dentro de `(`/`[` ou após operador ganham +4), `{` na mesma linha, espaço em volta de operadores binários e depois de `,` e `:`, no máximo uma linha em branco seguida, sem espaço no fim da linha, um `\n` no fim do arquivo. As quebras de linha do autor são mantidas, e comentários, strings e linhas `attach` nunca são alteradas.

Garantias (testadas em `ofs/tests/fmt/run.sh`): formatar duas vezes dá o mesmo arquivo, e o IR do `ofscc` do original e do formatado é idêntico (o programa não muda). Pendente: quebra automática de linhas acima de 100 colunas e ordenação dos `attach`.

**`--semi`: o `;` que falta.** Põe o `;` no fim de cada instrução que o compilador exige (`forge`/`const`, `return`, `break`, `continue`, `throw` e expressão), sem compilar e sem mexer em mais nada: o texto fica igual, só ganha os `;`. Serve para bibliotecas que não compilam sozinhas (`attach` relativo). As regras são as do parser do ofscc: não entram cabeçalhos de `cycle`, o `}` de um bloco, linhas `attach`/`extern`/`claim` nem campos de `monolith`/`strata`; `-`, `*` e `&` no começo de uma linha nova começam outro comando. Dentro de `namespace`, os `forge` do corpo também levam `;`. Com `--check --semi`, lista os arquivos que ainda faltam `;` e sai com código 1. O `--fmt` junto aplica também a formatação normal. Testado em `ofs/tests/fmt/run.sh`: tirados os `;`, `--semi` restaura o original em arquivos reais, e o número de `;` postos é o que o compilador reporta com `OFS_SEMI=warn`.

No VS Code, a extensão registra o `ofs fmt --stdin` como formatador; para formatar ao salvar: `"[ofs]": { "editor.formatOnSave": true }`.

## `ofs test`, `ofs twin`, `ofs polish`

```bash
ofs test [--run] [--twin] [pasta]   # padrão: ./tests
ofs twin arquivo.ofs
ofs polish [--check] [--diff] [alvos]
```

- `ofs test`: acha os `*.ofs` que têm um `.expected` ao lado, compila e roda cada um (nativo; `--run` usa o interpretado; `--twin` também compara os dois modos) e compara a saída com o `.expected`. Imprime `ok`/`FAIL` por arquivo e um resumo; sai com 1 se algum falhar. `.ofs` sem `.expected` são ignorados.
- `ofs twin`: roda o programa interpretado e nativo em diretórios temporários e compara stdout, código de saída e stderr normalizado. Imprime `iguais` (código 0) ou a primeira diferença (código 1). Variável `OFS_TEST_TIMEOUT` (padrão 30 s por execução).
- `ofs polish`: sinônimo de `ofs fmt`, com as mesmas opções.

## Otimização do IR: `OFS_OPT` e `ofs build --debug`

`ofs asm arquivo.ofs` gera o assembly nativo do alvo e grava `arquivo.s`.
`--target <triple>` seleciona o alvo do LLVM, por exemplo
`ofs asm --target wasm32-unknown-unknown exemplo.ofs`. Isso gera assembly
WebAssembly em `.s`; a ligação ainda é necessária para obter um módulo `.wasm`.

O `ofscc` chamado direto (`OFSCC_MODE=build-ir`, sem o launcher) segue o mesmo `OFS_OPT`: `0` vai ao `llc`; `1`, `2`, `3` e `s` passam pelo `clang -O<n>` (ou `opt` + `llc`, sem clang). Diferença: o launcher põe `OFSCC_LAA_GUARD=0` sozinho com clang 15 ou mais novo; chamando o driver direto, defina a variável à mão para obter o mesmo objeto.

```bash
ofs build app.ofs              # OFS_OPT=2 (padrão): otimiza o IR e o clang com -O2
OFS_OPT=s ofs build app.ofs    # otimiza para tamanho (-Os)
ofs build app.ofs --debug      # igual a OFS_OPT=0: o IR sai sem otimização, para depurar
```

- `OFS_OPT=0|1|2|3|s` escolhe o nível de otimização do IR e do clang no `ofs build`. O padrão é `2`. `--debug` é o mesmo que `OFS_OPT=0`. Outro valor dá `ofs: OFS_OPT deve ser 0, 1, 2, 3 ou s` e código de saída 2.
- **Recomendação para kernel (medida no Migmatite, 29/11):** mantenha a guarda do LLVM ligada, ou seja, não defina `OFSCC_LAA_GUARD=0` no kernel. Com a guarda padrão, o `make verify` passou nas 3 rodadas (teste "Ring 3 timer preemption" com 33 e 34 preempções). Com `OFSCC_LAA_GUARD=0`, o mesmo teste falhou nas 3 rodadas (`laps=6`, exige 10; a barreira de laço cai de 473 para 50 no IR do kernel). O programa não dá resultado errado; o teste de tempo é que fica sensível.
- Com otimização, o programa só é ligado às bibliotecas que usa (`--as-needed`). Com `OFS_OPT>0` e clang 15 ou mais novo, a guarda do LLVM 14 fica desligada (`OFSCC_LAA_GUARD=0`), salvo se você definir `OFSCC_LAA_GUARD` por conta própria.
- `ofs build --target windows` gera um `.exe` x86-64 (mingw): o winpthreads entra estático (o `.exe` não precisa de `libwinpthread-1.dll`) e o runtime é o `magma_win.o`. Para testar no wine: `ofs/tests/windows_wine/run.sh` (threads, alocação inline e áudio). A rota `lld-link` (sem mingw) não está validada.
- `OFS_TEST_OPT=0|1|2|3|s` (só para os testes `tests/parity/run.sh` e `ofs/tests/regress/run.sh`) escolhe o `-O` com que o nativo e o runtime de teste são compilados. O padrão é `2`, igual ao `ofs build`; `0` volta ao `-O0` antigo.
- `OFS_TEST_ALIGN=0..12` (mesmos testes) é o alinhamento das funções do programa, em expoente de 2. O padrão é `6`, igual ao `OFS_ALIGN` do `ofs build`; `0` desliga. Só vale para o IR do programa: o runtime de teste não muda.
- No Windows, o `ofs.ps1` tem o mesmo `OFS_OPT` (padrão 2; `--debug` = 0) e o mesmo `OFS_ALIGN` (padrão 6; `0` desliga), com a mesma mensagem e código de saída 2 para valor inválido.
- A saída do programa é a mesma em todos os níveis (teste: `ofs/tests/opt/run.sh`). Muda o tempo de execução e o tamanho do binário. Use `--debug` para conferir o IR que o compilador gera, sem o trabalho do otimizador.
- Os erros de execução (divisão por zero, índice fora do limite, array nulo) saem com a mesma mensagem e código 1 nos dois níveis.

## `ofs assay` e `ofs build --release`: contratos

```bash
ofs assay arquivo.ofs          # casos de borda das veins com contrato
ofs build --release app.ofs    # binário sem as checagens de contrato em execução
```

- `ofs assay`: para cada vein com `bearing`/`settle` (ou parâmetro `mineral`) e só parâmetros inteiros, chama a vein nos limites das regras (o valor da fronteira e ±1; parâmetro sem limite usa -1, 0 e 1; até 64 casos por vein), interpretado. Casos fora do `bearing`/`grain` são listados com `--` e não rodam; os outros mostram `ok` depois que o `settle` confere o resultado. A primeira violação para com `ofs: [CONTRATO VIOLADO ...]` no stderr e código 1. Sem nenhuma vein elegível, diz isso e sai com 0. O `core main` do programa não roda.
- Checagens de execução de contrato: ligadas no `ofs run` e no `ofs build` padrão; `ofs build --release` (ou `OFS_CONTRACTS=0` em qualquer modo) tira. A checagem estática (`[ERRO DE CONTRATO]`) vale sempre. Regras em `docs/LANGUAGE_REFERENCE.md`, seção 4.
- `ofs doc` mostra os contratos: a página da vein ganha a tabela **Contratos** (`bearing`/`settle`) e cada `mineral` aparece entre os tipos, com a base na assinatura e as `grain` na mesma tabela.

## `ofs check`: estrato e permissões dos módulos

Depois de checar, o `ofs check` lista cada módulo que declara ou usa baixo nível (o principal e os `attach`), com o estrato e os claims (regra em `docs/LANGUAGE_REFERENCE.md`, seção 12, "Estrato e permissões por módulo"):

```
Estrato e permissoes (stratum / claim) por modulo:
  app.ofs (principal): stratum fault (padrao), claim abyss
  stdlib/fs.ofs: stratum fault (padrao), claim rift
  plugins/cru.ofs: stratum fault (padrao), sem claim  [usa sem claim: rift]
  caprock do principal: os anexados podem pedir rift, abyss
```

`[usa sem claim: ...]` é o que dá `[AVISO DE PERMISSAO]` (erro com `OFS_STRICT_FAULT=1`); `[claim sem uso: ...]` é claim que o módulo não usa. Não aparece com `OFS_PROGRESS=json` (o JSON da extensão não muda).

## `ofs refract`: edição ao vivo (Fault Refract)

`ofs refract` roda o programa interpretado e aplica cada edição salva **sem reiniciar e sem perder o estado**: a vein editada entra no lugar da antiga na próxima chamada, e globais, arrays e objetos continuam com os valores que já tinham.

```bash
ofs refract app.ofs            # roda e observa app.ofs e os attach locais
ofs refract --quiet app.ofs    # sem os avisos de troca (erros e recusas continuam)
ofs refract ofs/examples/refract_demo.ofs   # exemplo: edite desenhar/atualizar e salve
```

- **Observa** o arquivo principal e os `attach` locais (a stdlib instalada e o runtime ficam de fora). A verificação acontece entre chamadas de vein, a cada `OFS_REFRACT_PERIOD` ms (padrão 200), e só recompila depois que o conteúdo fica igual por um período (o editor pode estar no meio da gravação).
- **Edições sem salvar (lava).** No VS Code, a mudança vale **sem salvar**: com a extensão (configuração `ofs.refract.liveEdits`, ligada por padrão), ~250 ms depois da última tecla o conteúdo do editor vai para um rascunho, a *lava*, em `${XDG_RUNTIME_DIR:-/tmp}/ofs-refract-<uid>/lava/<caminho absoluto do arquivo sem a primeira barra>` (no Windows, `%TEMP%\ofs-refract\lava\C\...`). Para cada arquivo observado, a Refract usa quem mudou por último: a lava ou o arquivo do disco. Salvar, fechar o arquivo ou desfazer tudo apaga a lava e a Refract volta ao disco; uma lava que já existia quando a Refract começou só vale se mudar. Não há o que configurar: a Refract cria a pasta (0700, do próprio usuário) e deixa `pulse/<pid>` enquanto roda, e a extensão só grava a lava se houver um `pulse` de processo vivo (sem Refract rodando, nada é gravado). `OFS_REFRACT_DRAFT=0` desliga a lava (na Refract; na extensão, `ofs.refract.liveEdits: false`). Fora do VS Code, é preciso **salvar** (ou ligar o salvamento automático do editor: para a Refract é igual a salvar).
- **Digitação incompleta.** Com a fonte vindo da lava, o código passa por estados inválidos enquanto você digita: a versão em execução continua e o erro **só aparece se o conteúdo ficar parado com erro por ~1 s**, uma vez (o mesmo erro não se repete; `erro de compilacao no rascunho do editor (acima); a versao em execucao continua`). Quando volta a compilar, a troca é normal. A estabilidade de sempre (só recompila com o conteúdo igual por um período) continua valendo.
- **Erro de compilação** (sintaxe, tipo, attach): o diagnóstico vai para o stderr e a versão em execução continua. Corrija e salve de novo.
- **Só o que mudou** é trocado: cada vein é comparada com a versão em execução. Veins novas e globais novos entram (um global novo começa com o valor inicial; os que já existiam mantêm o valor, mesmo que o inicializador mude no texto).
- **Veins nativas** (cristalizadas ou com `quartz`) são recompiladas num `.so` novo em segundo plano, junto com as veins nativas que as chamam; até o `.so` ficar pronto, a versão nova roda interpretada. Veins com `quartz` são compiladas antes da troca (não rodam interpretadas).
- **Assinatura compatível é aceita** mesmo com a vein em uso (onda 4): parâmetros antigos iguais e no começo, parâmetro novo no fim **com valor padrão** (`vein versao(k: stone = 7)`), retorno igual, antes `void`, inteiro estreito onde era `stone` ou `f32` onde era `crystal`. As chamadas antigas recebem o padrão. Mensagem: `a assinatura de 'versao' mudou de ()->stone para (stone)->stone: compativel (1 parametro novo com padrao: k)`.
- **`monolith` com instâncias vivas migra** (onda 4): campo novo ganha o valor padrão do tipo, campo removido some, a ordem pode mudar e campo numérico muda de tipo convertendo o valor (`stone`↔`crystal`↔inteiros estreitos↔`bool`). As instâncias são reescritas no lugar (os ponteiros para elas continuam valendo): na Refract cada instância nasce com 64 bytes de folga. Mensagem: `monolith 'Ponto' migrado ao vivo (2 instancias); campo(s) novo(s) com o valor padrao: z; convertido(s): y stone->crystal`.
- **Recusas** (o programa segue com a versão antiga e a mensagem diz o que precisa de reinício): assinatura incompatível de uma vein que uma vein em execução ainda chama (ou que foi entregue ao C como callback, ou usada como valor), vein removida que alguém em execução ainda chama, campo de `monolith` vivo que muda para um tipo que não converte (ex.: `stone` → `obsidian`) ou que cresce além da folga, global que mudou de tipo, `extern` com assinatura nova, variantes de `strata` removidas ou reordenadas.
- **Laços trocam no meio (OSR, onda 4).** Um laço em execução numa vein editada (inclusive o `while` do `main`, que nunca retorna) passa para a versão nova no próximo cabeçalho, com as variáveis locais como estão; o resto da vein depois do laço também é o novo. Variável nova antes do laço ganha o valor inicial na hora da troca, variável removida some; se uma mudou de tipo, ou o laço está dentro de `cycle`/`match`/`bedrock`, o laço termina na versão antiga (mensagem `o laco de 'main' segue na versao antiga: ...`). Um laço que virou nativo pela OSR volta ao interpretador pelo cabeçalho quando o arquivo muda (o laço nativo pergunta a cada 65536 voltas) e depois vira nativo de novo, já com a versão nova. Fora de laço, a vein em execução termina na versão antiga e a nova vale na próxima chamada.

Mensagens no stderr (curtas, com prefixo `ofs refract:`): `observando app.ofs; salve (ou so edite, no VS Code) para refratar`, `2 veins refratadas (desenhar, atualizar)`, `1 vein nova (pulsar)`, `1 global novo (bonus)`, `recristalizando em segundo plano: desenhar`, `desenhar: cristalizada(s) de novo (.so novo)`, `laco de 'main' continua na versao nova (OSR)`, `variavel(is) nova(s) antes do laco, com o valor inicial: extra`, `erro de compilacao (acima); a versao em execucao continua`, `troca recusada: ...`.

Variáveis: `OFS_REFRACT_PERIOD` (ms, 10 a 60000), `OFS_REFRACT_DRAFT=0` (ignora a lava), `OFS_REFRACT_QUIET=1` (o mesmo que `--quiet`), e as da cristalização (`OFS_CRYSTALLIZE`, `OFS_CRYSTALLIZE_THRESHOLD`, `OFS_OSR=0` para desligar a OSR nativa, `OFS_QUARTZ_CACHE`, `OFS_VERBOSE=1`). Sem o wrapper: `OFS_REFRACT=1 OFSCC_MODE=run OFSCC_INPUT=app.ofs ofscc`. Disponível no Linux e no macOS (precisa do `ofscc` ligado com `-rdynamic` para a parte nativa).

Teste: `ofs/tests/refract/run.sh` (troca interpretada, troca de vein cristalizada, erro de compilação, assinatura recusada, vein e global novos, wrapper `--quiet`, contratos, geode; onda 4: OSR no laço do `main`, OSR de laço nativo, migração de `monolith`, assinatura compatível aceita; lava: rascunho troca a vein com o disco intacto, rascunho com erro não troca nem fala antes de ~1 s, apagar o rascunho volta ao disco, `OFS_REFRACT_DRAFT=0`, e a parte do PC do `--remote` sem aparelho).

### `ofs refract --remote`: no celular (L3)

```bash
ofs refract --remote app.oal               # ou app.ofs com android_event
ofs refract --remote app.oal --serial <id>
ofs build --target android app.oal --refract --install   # só o APK de depuração
```

O app roda **nativo no aparelho** e o PC envia só as veins editadas: o build `--refract` põe uma célula de despacho por vein e o agente `geophone` (socket abstrato `ofs-refract.<pacote>`, alcançado por `adb forward`); a cada gravação o PC compara vein a vein com o manifesto que o app mandou, aplica as regras de segurança, compila o remendo com o clang do NDK (`-shared -fPIC`, ligado contra a lib do app) e envia; o app faz `dlopen`, troca as células entre dois eventos da thread principal e responde. Mesmo processo, globais com o mesmo endereço. Mensagens (prefixo `refract:`): `conectado a <pacote> (pid N, geracao G, ...)`, `alteradas: painel.texto`, `novas: painel.rotulo`, `religadas (chamam uma vein sem celula): ...`, `geracao 2 aplicada no app em 3 ms: ...`, `recusada: a assinatura de 'painel.somar' mudou (()->void -> ()->stone): ...`, `o programa nao compila; o app segue como estava`, `o app recusou o remendo: dlopen: ...`. Detalhes, regras, protocolo e segurança (o agente só existe no build `--refract` e só aceita o uid do `adb`, root ou o próprio app) em [ANDROID.md](ANDROID.md#edição-ao-vivo-no-aparelho-fault-refract-l3). Teste no aparelho: `ofs/tests/refract/android.sh` (pula sem aparelho; mesmo PID antes e depois, contagem preservada, vein nova, recusa, erro de compilação). A lava também vale aqui: o PC lê o rascunho do editor dos arquivos observados (o `.oal` e os `.ofs` locais) com a mesma regra e o mesmo silêncio de ~1 s para erro de digitação.

## `ofs fossil`: gravar uma execução e voltar no tempo

`ofs fossil` roda o programa interpretado e grava num arquivo `.fossil` tudo o que vem de fora e não é determinístico. `ofs fossil replay` roda de novo devolvendo os valores gravados no lugar dessas chamadas, sem tocar o mundo real, e a saída sai idêntica. Com `--to`, `--back` e `--dig` dá para parar em qualquer ponto da execução e voltar no tempo.

```bash
ofs fossil app.ofs                       # roda e grava app.fossil (-o outro.fossil)
ofs fossil replay app.fossil             # reproduz: mesma saida, sem ler entrada, relogio, arquivos...
ofs fossil replay app.fossil --to 120    # para antes do passo 120 e mostra locais e globais
ofs fossil replay app.fossil --to L42    # primeira vez que a linha 42 do principal executa
ofs fossil replay app.fossil --to util.ofs:7   # linha de um attach local
ofs fossil replay app.fossil --to pesar  # entrada na vein pesar
ofs fossil replay app.fossil --to L42 --back 10   # 10 passos antes desse ponto
ofs fossil replay app.fossil --back 5    # 5 passos antes do fim
ofs fossil replay app.fossil --dig       # modo interativo (abaixo)
ofs fossil replay app.fossil --to L42,pesar  # vários alvos: um replay por alvo, com cabeçalho '== --to <alvo>'
```

**O que é gravado.** Toda chamada externa passa pelo Rift do interpretador (`extern vein`, `rift vein` e as veins nativas do runtime, como `ofs_read_line`), e cada símbolo tem uma política:

- **mundo** (gravado; no replay não é chamado): entrada (`read`, `fgets`, `fread`, `getchar`, `ofs_read_line`, `recv`, `SSL_read`, `getrandom`), relógio (`time`, `clock_gettime`, `gettimeofday`, `clock`, `localtime(_r)`, `pulse.now_ms`, `sleep`/`usleep`, que no replay não espera), aleatório (`rand`, `random`, `drand48`, `srand`, `arc4random`...), ambiente (`getenv`, `ofs_getenv`), processo (`getpid`), arquivos e rede (`fopen`, `fclose`, `fseek`, `open`, `close`, `stat`, `socket`, `connect`, `accept`, `system`, `remove`...). Grava o retorno e **os bytes que o C escreveu no buffer do programa** (`read` → `r` bytes, `fgets` → o texto, `fread` → `r * tamanho`, `clock_gettime` → 16 bytes...). No replay os bytes vão para o buffer atual (o endereço muda de uma execução para outra; o argumento é o mesmo). Texto devolvido pelo C (`getenv`, `ofs_read_line`) volta como cópia; `FILE*`/`DIR*` voltam como valor opaco que só serve às chamadas gravadas.
- **saída** (`write`, `fwrite`, `fputs`, `fputc`, `fprintf`, `fflush`, `printf`, `puts`, `putchar`, `send`, `SSL_write`): grava o retorno e um hash dos dados. No replay, a saída para o console (fd 1/2, `stdout`/`stderr`) roda de verdade; para arquivo ou rede vira **no-op conferido**: se os dados mudaram, `ofs fossil: aviso: a saida de 'fputs' (evento 13) difere da gravada`.
- **resto** (funções puras do C, `strlen`, `snprintf`, `malloc`, `memcpy`, matemática): roda de verdade nos dois modos. `OFS_FOSSIL_WORLD="minha_fn:outra"` trata funções suas como mundo (só o retorno).
- `echo` é do interpretador e se repete sozinho. Argumentos de linha de comando: a linguagem ainda não lê `argv`, então não há o que gravar.

**Cristalização e OSR ficam desligadas** durante `ofs fossil` e o replay: o código nativo não passa pelo gancho das chamadas externas nem conta passos. Veins com `quartz` continuam nativas (aviso: as chamadas externas de dentro delas não são gravadas).

**Formato** (versão 1, texto com cargas brutas prefixadas pelo tamanho; ver `ofs/ofscc/fossil.ofs`):

```
OFS-FOSSIL 1
S <hash do fonte> <n>\n<caminho do programa>
E <simbolo> <rk> <valor> [<bits float> [<hash da saida>]]   uma chamada
<n>\n<bytes>                     texto devolvido (rk 1) ou bloco novo (rk 3)
M <arg> <n>\n<bytes>             memoria escrita pelo C no argumento
F <passos> <eventos> <codigo>    fim
```

`rk`: 0 = valor bruto, 1 = texto, 2 = o próprio argumento (o `fgets` devolve o buffer), 3 = bloco de memória novo (`localtime`). Zeros do fim da linha `E` são omitidos. Um programa de 200 mil `rand()` grava 3,9 MB.

**Programa alterado.** O cabeçalho guarda o hash do conteúdo do principal e dos `attach` locais. Se mudou: `ofs fossil: aviso: o programa mudou desde a gravacao (o hash do fonte difere); o replay pode divergir`. Se o programa fizer outra chamada externa que a gravada, o replay para com código 3: `o replay divergiu no evento 1 (passo 2): a gravacao tem 'time', o programa chamou 'rand'`. No fim, o número de passos é conferido com o gravado. Sem `OFSCC_INPUT`, o replay usa o caminho do cabeçalho.

**Voltar no tempo.** Um *passo* é um statement executado (os do `main`, das veins chamadas e da inicialização dos globais), contado igual na gravação e no replay. `--to` para **antes** do passo e mostra onde está e as variáveis (locais da vein e globais declarados nos arquivos do programa; arrays e `monolith` por dentro):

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

A saída do programa não aparece até o ponto. Para voltar, o replay guarda **camadas**: a cada `--layer N` passos (padrão 2000) o processo inteiro é duplicado com `fork` (cópia sob demanda: variáveis, heap do interpretador, memória crua e a do C) e a cópia dorme. Ir a um passo anterior acorda a camada mais próxima antes dele, que reexecuta (sem saída) até o passo; a linha do tempo atual termina. São no máximo 32 camadas: passando disso, fica uma sim, outra não, e o intervalo dobra. O processo que o shell espera vira um supervisor que só recebe o código de saída (no Linux é "subreaper", então percebe se a execução cair: `ofs fossil: o replay caiu (sinal 9)`).

**Modo interativo** (`--dig`, ou `-i`): começa no passo 1 (ou no `--to`) e lê comandos do terminal:

| comando | atalho | o quê |
|---|---|---|
| `segue [n]` | `n` | avança n passos mostrando a saída do programa |
| `cava [n]` | `b` | volta n passos no tempo |
| `ir <alvo>` | `g` | vai a um passo (antes ou depois), `L<linha>`, `arquivo.ofs:<linha>` ou vein (linha e vein procuram para a frente; sem ocorrência à frente, fica no passo do pedido com aviso `o alvo nao aparece depois do passo N; ficou no passo N`) |
| `ver <nome>` | `p` | mostra uma variável (local e depois global) |
| `estrato` | `e` | locais e globais; Array e monolith com itens saem em várias linhas (itens com 8 espaços, fechamento com 4), que o DAP lê como um valor só |
| `onde` | `w` | passo, caminho completo do arquivo:linha, vein, o texto da linha e a pilha (uma linha `fossil: quadro N | arquivo:linha | vein nome` por quadro, 0 = o topo) |
| `sai` | `q` | encerra |

No fim do programa o modo continua (`fossil: fim do programa (passo 47, codigo 0)`) e `cava`/`ir <passo>` ainda funcionam; um erro de execução também cai no prompt.

**Custo** (Ryzen 5 5600GT, `bench/ofs/fib.ofs` interpretado, `fib(35)`, 74,6 milhões de passos): puro 6,21 s (antes desta mudança: 6,42 s, ou seja, o interpretador sem gravação não ficou mais lento); gravando 6,40 s (+3%); replay 6,43 s. Com muitas chamadas externas o custo é por chamada: 200 mil `rand()` levam 0,05 s puro, 0,32 s gravando (cada evento vai para o disco na hora, para um programa que cai deixar a gravação até a queda) e 0,14 s com `OFS_FOSSIL_SYNC=0` (grava no fim); o replay leva 0,12 s.

Variáveis (sem o wrapper): `OFS_FOSSIL=record|replay`, `OFS_FOSSIL_FILE=arq.fossil`, `OFS_FOSSIL_TO`, `OFS_FOSSIL_BACK`, `OFS_FOSSIL_DIG=1`, `OFS_FOSSIL_LAYER`, `OFS_FOSSIL_SYNC=0`, `OFS_FOSSIL_WORLD`; ex.: `OFS_FOSSIL=record OFS_FOSSIL_FILE=app.fossil OFSCC_MODE=run OFSCC_INPUT=app.ofs ofscc`. Gravar e reproduzir funcionam onde o `ofs run` funciona; voltar no tempo (`--back`, `--dig`, `cava`) precisa de `fork` (Linux, Android/Termux, macOS; no Windows só `--to` para a frente).

**VS Code:** comandos `OFS: Fossil: Go to a Point of a Recording`, `Fossil: Next Step` e `Fossil: Previous Step` rodam `ofs fossil replay --to`, mostram o estado no canal "OFS Fossil" e marcam a linha do passo no editor. O depurador (DAP) usa esta gravação: ver "Depurador (DAP) sobre o `fossil`" adiante.

Limites conhecidos: `scanf`/`fscanf` (saídas por ponteiros variádicos) e funções que preenchem estruturas fora da tabela não restauram a memória (use `read`/`fgets` + `sscanf`, que é puro); apps de UI (eventos X11/Android) não são gravados; chamadas por valor de vein vindo do C (`call_native_sig`) rodam de verdade.

Teste: `ofs/tests/fossil/run.sh` (grava um programa com entrada padrão, relógio, aleatório, ambiente, arquivo e `rift vein` com `bind`; reproduz com tudo trocado e confere a saída idêntica e o arquivo não reescrito; `--to` por passo, linha, `arquivo:linha` e vein com o valor das variáveis; `--back` com camadas de 7 e 2000 passos; `--dig` com `ir`/`ver`/`segue`/`cava`/`estrato`; programa alterado avisa e diverge; nenhuma camada sobra; vários alvos (`--to a,b` e `--to` repetido) pelo wrapper, um replay por alvo, na ordem).

## Diagnósticos em JSON e `ofs symbols` (para editores)

**Diagnósticos em JSON.** Com `OFS_PROGRESS=json`, cada erro e aviso de compilação (sintaxe, tipos, `attach`, estrato, permissão, contrato, arena, geode...) sai como **uma linha JSON** na saída padrão, assim que é achado. Sem `OFS_PROGRESS=json`, o texto é o de sempre (os testes de `regress` comparam essas mensagens). Com `OFS_PROGRESS=json` os estágios também saem em JSON em `ofs run` (antes da saída do programa, que não muda), `ofs tokens` e `ofs ast` (antes da lista de tokens ou da AST) e no `ofs refract`.

```json
{"kind":"diagnostic","level":"fault","category":"ERRO SINTATICO","file":"indice_erro.ofs","line":6,"col":19,"msg":"expected expression","hint":"confira delimitadores ({}, (), []), pontuacao ou palavras reservadas.","context":"  --> token encontrado: ';'"}
```

| Campo | Significado |
|---|---|
| `kind` | sempre `"diagnostic"` |
| `level` | `"fault"` (erro), `"warn"` (aviso) ou `"note"` |
| `category` | o rótulo do texto: `ERRO SINTATICO`, `ERRO SEMANTICO`, `ERRO DE TIPO`, `AVISO DE PERMISSAO`... |
| `file`, `line`, `col` | arquivo, linha e coluna (1-based; a coluna é o início do token, em caracteres; `0` quando não há). `file` é `""` quando não há arquivo |
| `msg` | a mensagem |
| `hint` | a dica, se houver (sem o prefixo `dica:`) |
| `context` | linhas extras que o texto mostra antes da dica, se houver (ex.: o token encontrado) |

Os textos saem com escape JSON de verdade: aspas, barra e controles (`\n`, `\t`, `\u00XX`); acentos (UTF-8) passam como estão. Cada linha é JSON válido (`json.loads` linha a linha). Os eventos de estágio (`stage_start`, `stage_end`, `finished`) continuam como antes. Os diagnósticos saem na hora, então um erro de sintaxe sai antes do resumo final.

**Nota sobre a coluna.** A coluna é a do **início** do token, contada em caracteres (não em bytes UTF-8), a partir de 1. O `;` automático continua usando o fim do token em bytes (campo interno `ecol` do lexer).

**`ofs symbols`: índice de definições e referências.** `ofs symbols arquivo.ofs` (ou `OFSCC_MODE=symbols`) imprime **um documento JSON** com o que o programa define e usa, inclusive os módulos anexados. É a base de um servidor LSP (definição, referências, renomear, completar e informação ao passar o mouse).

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

- `definitions`: `id` (`arquivo:linha:coluna:nome`, o mesmo para o mesmo fonte), `name`, `kind` (`vein`, `core`, `forge`, `const`, `monolith`, `field`, `strata`, `variant`, `habit`, `method`, `namespace`, `extern`, `rift`, `attach`, `param`), `signature`, `container` (monolith, strata, namespace ou impl), `file`, `line`, `col` (início do nome), `length`, `local` (`true` para parâmetros e locais, com escopo léxico). Chamadas de método (`r.area()`) saem com a definição do método (`Rect__area`), e instâncias de genérico (`Caixa<stone>`) como `Caixa__stone`, com o nome que o compilador usa no IR.
- `references`: `name`, `file`, `line`, `col` (início do uso), `length`, `role` (`read`, `write`, `call`, `field`, `type`) e `def` (o `id` da definição, ou `null` quando não resolve, como as funções embutidas do `echo`).
- `diagnostics`: os mesmos objetos da seção anterior.
- Membros de namespace saem sem o prefixo (`util.dobro` aparece como `dobro`, com `container` `util`).

Limites: a resolução é por escopo léxico e pelo nome, com o typeck para métodos e genéricos. O que não tem definição no código (como `echo`) sai com `def: null`. Com erro de sintaxe, o índice sai com o diagnóstico e com o que o parser conseguiu ler (num erro dentro de uma vein, o resto dela pode faltar). Sai com código 0: o erro vem em `diagnostics`. A fixture é `ofs/tests/symbols/indice.ofs`.

Teste: `ofs/tests/symbols/run.sh` (JSON válido em todo arquivo de erro do `regress`; escape de aspas, barra, tab e UTF-8; definições, assinaturas, escopos e referências; arquivo com erro de sintaxe; `./.ofs/libs` do projeto).

## `ofs lsp`: servidor de linguagem para editores

`ofs lsp` sobe o servidor de linguagem (LSP) do OFS por stdio: o editor fala o protocolo e o servidor analisa o código com o compilador. Precisa de Node.js 18 ou mais novo. O servidor é `src/vscode-extension/src/lsp/server.js`, sem dependências.

```bash
ofs lsp        # le e escreve o LSP em stdin/stdout (quem inicia e o editor)
```

- **Diagnósticos:** `ofs check` em JSON (sintaxe, semântica e tipo), também para o texto não salvo. A coluna do compilador é em caracteres e aponta para o início do token; o servidor converte para índices UTF-16 e marca o token inteiro. Cada arquivo aberto mostra a própria análise; um arquivo anexado que não está aberto mostra o que os arquivos que o anexam reportam (união, sem repetir).
- **Definição, referências e renomear:** `renomear` recusa símbolos sem definição no código (como `echo`), definições da stdlib e palavras reservadas. Referências e renomear cobrem o projeto: os arquivos do workspace que anexam o arquivo (`attach {F:...}`, direto ou indireto, até 4 níveis) entram com o `symbols` deles (o texto do editor, se estiver aberto). Antes de editar, o renomear confere que o texto de cada posição é o nome antigo; se não for, recusa.
- **Completar:** definições visíveis (locais acima do cursor), campos depois de `x.`, palavras-chave, tipos e, depois de `attach {`, os módulos.
- **Hover:** a assinatura (de `ofs symbols`) e a doc: o bloco `//` logo acima da declaração, com `@param`, `@returns` e `@example` (ver "Como comentar o código").

A cada mudança (com 350 ms de pausa) o servidor roda `check` e `symbols` no fonte. O texto não salvo vai para um arquivo temporário `.<nome>.lsp-<pid>-<n>.ofs` ao lado do original (para os `attach` relativos resolverem) e é apagado logo depois. Uma análise de cada vez.

**Limites:** a varredura de anexos conhece só `attach {F:caminho}` (não `attach {módulo}`), até 3000 arquivos fora de `stdlib`, `dist`, `bootstrap` e `node_modules`; renomear um genérico instanciado é recusado (o compilador não dá a posição exata no fonte).

**Na extensão:** a opção `ofs.lsp.enabled` (padrão `false`). Ligada, a extensão sobe o servidor (cliente mínimo em `src/lsp/client.js`, sem `vscode-languageclient`) e desliga os providers por regex (diagnóstico por `check`, hover e completar); se o servidor cai, eles voltam. Mudar a opção pede para recarregar a janela.

## Depurador (DAP) sobre o `fossil`

O adaptador de depuração (`src/vscode-extension/src/dap/adapter.js`, Node puro) roda o programa como gravação do `ofs fossil` e anda por ela com `ofs fossil replay --dig`. Por isso dá para voltar no tempo.

Na extensão, o tipo `ofs` (no `launch.json`, "OFS: Depurar com voltar no tempo"). Configuração: `program` (obrigatório), `cwd`, `stopOnEntry` (padrão `true`), `stdinFile` (entrada padrão da gravação) e `ofsPath` (launcher; padrão o do pacote ou do repositório).

| Pedido | O que faz |
|---|---|
| `launch` | grava a execução com `ofs fossil` numa pasta temporária (com `args`, que vão ao programa como `ofs fossil arq.ofs -- args`) e sobe o replay |
| `setBreakpoints` | breakpoints por arquivo e linha; o arquivo casa pelo caminho completo quando o fossil der, senão pelo nome-base (`ir arquivo.ofs:linha`) |
| `continue` | anda até o próximo breakpoint, ou até o fim (sem breakpoints vai direto ao fim) |
| `next` | passo por cima: para quando a pilha não fica mais funda que no início (uma chamada inteira num passo) |
| `stepIn` | um passo; entra na chamada se ela começa nesse passo |
| `stepOut` | anda até a pilha ficar menos funda que no início (sai da vein atual) |
| `stepBack` | um passo para trás (`cava 1`), com a pilha daquele passo |
| `reverseContinue` | volta ao breakpoint anterior |
| `stackTrace` | a pilha inferida pelos passos: um quadro por vein (o topo primeiro), com a linha de cada chamada |
| `scopes`, `variables` | locais e globais do quadro do topo (`estrato`) |
| `threads` | uma thread (`main`) |
| `disconnect` | encerra o replay e apaga a gravação |

**Limites:** uma thread. A pilha vem do `onde` do fossil, quadro a quadro (arquivo e linha de cada chamada), também numa recursão. Só as variáveis do quadro do topo aparecem. No fim do programa a parada diz "fim do programa" e ainda dá para voltar. `continue` com breakpoints anda passo a passo (lento em programas longos). Voltar no tempo precisa de `fork` (Linux, Android/Termux, macOS), então no Windows o `stepBack` não funciona. Argumentos: `args` vai à gravação (`ofs fossil arq.ofs -- args`; `ofs run arq.ofs -- args` também). O programa lê com `process.args()`, cujo primeiro item é o executável. O adaptador DAP só infere a pilha pelos passos quando o fossil não mostra os quadros (versão antiga).

**Testes:** `bash ofs/tests/lsp/run.sh` (servidor, cliente com `vscode` simulado, adaptador DAP e `ofs lsp` pelo launcher).

**Teste no VS Code de verdade:** `npm run test:vscode`, dentro de `src/vscode-extension`. Sobe o VS Code (`code`, ou o que estiver em `OFS_VSCODE_BIN`) com `--extensionDevelopmentPath` e `--extensionTestsPath=test/vscode/index.js`, sem baixar nada. Perfil de usuário, pasta de extensões e a cópia do workspace de exemplo (`test/vscode/workspace`) são temporários e somem no fim; o `ofs.path` da cópia aponta para `src/packaging/linux/ofs` e `ofs.lsp.enabled` fica ligado. Cobre diagnóstico com linha e coluna, definição (vein, método e símbolo de arquivo anexado), referências, hover, completar, renomear com arquivo que anexa, texto não salvo, e a sessão de depuração `ofs` (breakpoints, pilha com recursão, passos, `stepBack`, `reverseContinue`, fim do programa, `disconnect`). No fim confere que não sobrou processo da rodada (LSP, adaptador, fossil, ofscc). Precisa de sessão gráfica (`DISPLAY`). Com `OFS_VSCODE_KEEP=1` o perfil fica para depurar.

## `ofs quarry`: pacotes

`ofs quarry` é o gerenciador de pacotes (a pedreira de onde se extraem as bibliotecas). Ferramenta escrita em OFS (`ofs/tools/quarry.ofs` + `quarry_json.ofs`), compilada e guardada em cache pelo wrapper como `ofs fmt`/`ofs doc`.

```bash
ofs quarry add granito            # faixa ^<última>; também granito@1.2.3, granito@^1.2, granito@beta (canal); --project: ./.ofs/libs do projeto
ofs quarry remove granito         # tira do projeto e apaga as dependências que ficaram órfãs
ofs quarry list                   # o que está instalado, com versão
ofs quarry search texto           # procura em nome, descrição e tags do registro
ofs quarry update [granito]       # sobe versões dentro das faixas do ofs.claim
ofs quarry install                # reproduz o projeto: instala o que ofs.lode diz, conferindo o sha256
ofs quarry publish [--out dist] [--origin <url>] [--deposit registry.json] [--sign <chave>]
```

O [catálogo comunitário OFS Libs](https://adamgabriel1.github.io/ofs-libs/catalogo/) pode ser usado diretamente:

```bash
ofs quarry add regex
ofs quarry search regex --registry ofs-libs
ofs quarry add regex --registry ofs-libs --project
ofs quarry update --registry ofs-libs --project
ofs quarry install --project
```

`OFS_QUARRY_REGISTRY=ofs-libs` seleciona esse catálogo na sessão. O Quarry verifica o registro e os pacotes com a chave pública do OFS Libs e confere o SHA-256 dos arquivos. O `ofs.lode` registra as URLs das releases para a instalação posterior.


**Onde instala:** em `$OFS_LIB_HOME`, ou `~/.ofs/libs` — pasta onde o `attach` já procura. Cada pacote fica em `~/.ofs/libs/<pacote>/` (conteúdo do `.tar.gz` + `.assay`, com a versão e o hash conferidos) e ganha um "veio" `~/.ofs/libs/<modulo>.ofs` de uma linha (`attach {F:<pacote>/<main>}`). Assim, `attach {granito}` acha o pacote sem configuração, em `ofs build` e em `ofs run` (hífen vira sublinhado: `terminal-colors` → `attach {terminal_colors}`). Com `--project`, a instalação vai para `./.ofs/libs` da pasta atual (o projeto), e o `attach` procura lá **antes** da biblioteca global: ele sobe pelas pastas-pai do arquivo que faz o `attach` e acha o primeiro `.ofs/libs/<modulo>.ofs`. Sem `--project`, a instalação é por usuário; dois projetos com versões diferentes do mesmo pacote usam `--project` ou alternam com `ofs quarry install`. Se o stdlib tiver um módulo com o mesmo nome (`core`, `fmt`, `io`...), ele vem primeiro na busca; o `quarry` avisa e sugere `attach {F:<pacote>/<main>}`.

**De onde baixa:** do registro `OFS_QUARRY_REGISTRY` (ou `--registry`): URL `http(s)://`, `file://` ou caminho (arquivo `.json` ou pasta com `registry.json`). Padrão: catálogo comunitário OFS Libs em `https://adamgabriel1.github.io/ofs-libs/registry.json`. Use `--registry ofs-core` para o registro anterior da OFS. Cada versão aponta para uma release do GitHub `quarry-<pacote>-<versão>` (publicada pelo workflow `publish-libraries.yml`, sem npm nem `NPM_TOKEN`); se ela falhar, o `quarry` tenta `<pasta do registro>/dist/<arquivo>`. Com registro local, o arquivo ao lado dele vem primeiro (sem rede). O download usa `curl` do sistema: o `tls.ofs` do stdlib não segue redirecionamentos (as releases do GitHub redirecionam) e exige linkar `-lssl`; extrair usa `tar`. O sha256 é calculado em OFS (`sha256.ofs`).

### Assinatura e instalação por projeto

Pacotes podem ser assinados com `ssh-keygen -Y sign` (namespace `ofs-quarry`):

- `ofs quarry publish --sign <chave-privada>` (ou `OFS_QUARRY_SIGN_KEY`) gera `dist/<nome>-<versão>.tar.gz.sig` ao lado do pacote. Publique o `.sig` junto com o `.tar.gz`: na instalação ele é buscado em `<url do pacote>.sig`.
- `add`, `install` e `update` conferem a assinatura com `ssh-keygen -Y verify` contra o **allowed_signers** (`--allowed-signers <arquivo>`, ou `OFS_QUARRY_ALLOWED_SIGNERS`, ou `~/.config/ofs/allowed_signers`; formato do OpenSSH: `principal tipo-da-chave chave`).
- Pacote **sem** `.sig` é recusado. A opção `--allow-unsigned` (ou `OFS_QUARRY_ALLOW_UNSIGNED=1`) aceita com aviso. Assinatura de chave fora do allowed_signers, ou que não confere com o pacote (inclusive `.sig` de outra versão), é erro, e nada é instalado.
- Um pacote baixado de novo perde o `.sig` do cache: a assinatura é buscada outra vez.

### Manifesto `ofs.claim` e lock `ofs.lode`

O manifesto é um arquivo chave = valor (o ODL descreve documentos HTML, não serve para isto). Comentários com `#`:

```ini
name = meu-app
version = 0.1.0
description = Exemplo
main = libs/meu_app.ofs          # para publish; padrão libs/<nome>.ofs
# opcionais para publish: author, license, tags = a, b, channel = beta, include = libs, assets

[deps]
granito = ^1.2      # >=1.2.0 <2.0.0  (^0.3 = >=0.3.0 <0.4.0)
basalto = ~1.0.3    # >=1.0.3 <1.1.0
xisto = 1.x         # qualquer 1.*.*
ardosia = 2.0.1     # exata (também >=1.0 <2.0, *)
```

`ofs.lode` é gerado: uma seção por pacote (diretos e transitivos) com `version` exata, `sha256` do `.tar.gz`, `url` de onde veio, `main` e `deps`. `install` usa só o lock quando ele cobre o manifesto (não precisa do registro) e **recusa** o pacote se o sha256 não bater; o mesmo vale se o registro trouxer, para a versão travada, um hash diferente do lock. Versão do registro sem `sha256` não é instalável.

**Dependências entre pacotes:** um pacote publicado com `[deps]` no seu `ofs.claim` leva essas faixas para a entrada do registro. A resolução escolhe, para cada pacote, a maior versão que satisfaz todas as faixas pedidas (a do lock, se ainda servir) e segue as dependências dela. Se nenhuma versão satisfaz todas, é conflito: nada é gravado e a mensagem lista quem pediu o quê (`conflito: nenhuma versao de basalto satisfaz ^1.0 (pedido por granito@1.0.0); ^2.0 (pedido por xisto@1.0.0)`).

**Publicar:** `ofs quarry publish` (na pasta do pacote) gera `dist/<nome>-<versão>.tar.gz` reprodutível (ordem por nome, datas e donos zerados, `gzip -n`: o mesmo fonte dá o mesmo sha256) com `include` (padrão: a pasta do `main`), o manifesto, `README.md` e `LICENSE`, e imprime a entrada de registro com o hash. Não envia nada. `--origin` define a URL (`{name}`, `{version}`, `{file}` são trocados; sem ela a URL é o nome do arquivo, relativo ao registro) e `--deposit registry.json` grava a entrada no registro. `src/packages/build_packages.sh` faz isso para as 19 bibliotecas de `src/packages/src/` (que ainda usam o `ofspkg.json` antigo, também aceito).

Teste: `ofs/tests/quarry/run.sh` (registro local temporário; `HOME`/`OFS_LIB_HOME` temporários; chaves `ssh-keygen` temporárias para a assinatura; `--project` e o `attach` do projeto). Pendente: o envio da release a partir do `publish`.

## `ofs metamorfose`: o relatório da via direta do `xen_sys` (L1)

O `xen_sys` roda cada função pela libc ou pela syscall direta, conforme `OFS_METAMORFOSE` (`libc`, `direta` ou `sombra`; ver `LANGUAGE_REFERENCE`, seção do sistema sem libc). Com `OFS_METAMORFOSE_RELATORIO=arquivo`, o programa grava o que aconteceu; `ofs metamorfose relatorio` resume:

```
OFS_METAMORFOSE=sombra OFS_METAMORFOSE_RELATORIO=rel.txt ./programa
ofs metamorfose relatorio -o rel.txt   # ou: OFS_METAMORFOSE_RELATORIO=rel.txt ofs metamorfose relatorio
```

`OFS_VDSO=off` desliga o vDSO do relógio na via direta: o relógio vai para a syscall (a reserva), com a mesma saída.

`OFS_ALIGN=n` (padrão 6) alinha as funções do programa em 2^n bytes no `ofs build` (6 = 64 bytes); `OFS_ALIGN=0` desliga. O `ofs.ps1` do Windows faz o mesmo. Sem o alinhamento, o tempo de funções quentes varia até ~18% conforme o tamanho do runtime desloca o código.

### Sem libc: `ofs build --nolibc`

O módulo `fs.ofs` também permite criar, listar, copiar e remover pastas e conferir permissões de execução sem libc; `fs.set_executable()` usa `chmod` via `fchmodat` no runtime Linux.

`ofs build --nolibc arq.ofs` (ou `OFS_LIBC=off`) gera, no Linux x86-64 e aarch64, um executável estático **sem libc**: `_start` próprio, memória, alocador sobre `mmap`, saída por `write` e conversão número↔texto escritos em OFS (runtime `magma_nolibc.o` / `magma_nolibc_aarch64.o`). O hello world fica com ~20 KB e `nm -u` vazio. Para aarch64 a partir de um x86-64: `OFSCC_TARGET=aarch64-unknown-linux-gnu` (liga com `ld.lld`; `OFS_LLD` escolhe outro). `OFS_RUNTIME_NOLIBC` aponta para outro runtime.

Já disponível sem libc no Linux x86-64 e aarch64 (lote 4 da seção 6): threads (`plume`, `conduit`, `clasp` sobre `clone` + `futex`, TLS por thread, pilha por `mmap` com página de guarda); `printf`, `snprintf`, `sprintf` e `sscanf` (`%d %i %u %x %X %o %c %s %p %f %e %g %%`, com largura, precisão, `*` e modificadores `hh h l ll z j t L`); `qsort` e `bsearch` (comparador C); `sin`, `cos`, `tan`, `exp`, `log`, `pow`, as variantes `f32`, e `exp2`, `exp10`, `log2`, `log10`, `sincos`, `fmax`, `fmin`, `fabs` (até 1 ulp da glibc, testado em 550 mil entradas: `ofs/tests/nolibc/math_diff.ofs`). Lote 5 (L5), também sem libc no Linux x86-64 e aarch64: rede por nome (`getaddrinfo` e `freeaddrinfo` próprios: `/etc/hosts`, depois DNS por UDP com os servidores e opções de `/etc/resolv.conf`, A e AAAA, `timeout` e `attempts`, literais IPv4/IPv6 e `localhost`; sockets pela syscall direta); tempo (`localtime_r`, `gmtime_r`, `mktime`, `timegm`, `strftime` lendo o tzdata do sistema: TZif v1 a v3 e a regra POSIX do rodapé; saída igual à glibc em 17 fusos × 3016 instantes); processos (`fork`, `waitpid`, `pipe`, `dup2`, `posix_spawn` e `posix_spawnp`, `setenv`/`unsetenv`); arquivos (`stat`, `access`, `rename`, `opendir`/`readdir`/`closedir` por `getdents64`, `unlink`, `rmdir`, `getcwd`); `random` (`getrandom`). `dlopen` não tem carregador ELF: `dlsym(NULL, "environ")` funciona (o `process` usa), e carregar outra biblioteca dá erro claro. Diferenças conhecidas: `mktime` em horário inexistente (lacuna) e em hora repetida sem `tm_isdst` não foi comparado com a glibc; sem expansão por sufixo de busca (`search`), sem `getnameinfo` e sem os modificadores `%E`/`%O` do `strftime`. Windows sem C runtime: ver a seção seguinte.

### Escolha da via (L7): `OFS_LIBC` e `--relatorio`

No Linux (x86-64 e aarch64) o `ofs build` escolhe a via sozinho (`OFS_LIBC=auto`, o padrão desde 30/11): liga **sem libc** quando o programa só usa o que o runtime sem libc tem (todos os símbolos indefinidos estão em `magma_nolibc`) e não usa bibliotecas do usuário (`OFS_LINK_LIBS`), `magma.cast` nem `dlopen` com caminho de biblioteca do sistema (`dlopen(NULL)` e `dlsym(NULL, "environ")`, usados pelo `process`, ficam sem libc); caso contrário segue com libc. `OFS_LIBC=on` (ou `--libc`) força libc; `OFS_LTO=1` usa o link com libc; `--nolibc` (ou `OFS_LIBC=off`) força sem libc e dá erro claro se não der. `ofs build --relatorio arq.ofs` mostra `Independencia: 100% OFS (sem libc)` ou `Independencia: com libc: usa <bibliotecas e símbolos>`; com `OFS_PROGRESS` a via sai em stderr. O `magma_nolibc.o` usado tem de ser o desta versão (o alocador novo usa o cabeçalho que o caminho inline do llvmgen reconhece). A via sem libc ganha ou empata nos 5 testes do bench (ver [PERFORMANCE.md](PERFORMANCE.md)). No Termux (Android, aarch64) o `auto` também liga sem libc, mas só quando o programa não usa resolução por nome (`getaddrinfo`, `gethostbyname`...) nem fuso (`localtime`, `mktime`, `strftime`, `tzset`...): no Android não há `/etc/resolv.conf` nem `/etc/localtime`/zoneinfo, e a versão sem libc daria UTC em silêncio e falharia na resolução externa (medido no moto g(8)); esses programas seguem com a libc do bionic. O alvo `--target android` (APK NativeActivity) não muda. No macOS e no Windows o padrão continua com a libc/C runtime do sistema. Com `--nolibc` (ou `OFS_LIBC=off`), `dlopen`/`dlsym`/`dlclose`/`dlerror` carregam bibliotecas ELF pelo carregador próprio do runtime (`dl_elf.ofs`), as que não dependem da libc; as que dependem da libc (`libc.so`, `libm.so`, `libsqlite3.so` e similares), TLS ou IFUNC são recusadas com o motivo em `dlerror`. Com o padrão (`auto`), `dlopen` de biblioteca com caminho continua indo para a libc.

### Windows sem C runtime: `ofs build --target windows --nolibc`

Com `--nolibc` (ou `OFS_LIBC=off`) e alvo Windows x86-64, o `.exe` liga com `magma_windows_nocrt.o` (fonte: `ofs/stdlib/runtime/magma_windows_nocrt.ofs`) e `tls_win64.o` (o diretorio TLS que o loader exige sem CRT), com entrada `mainCRTStartup` e sem msvcrt nem ucrt. O programa importa so DLLs do sistema: `KERNEL32.dll`, `WS2_32.dll` (rede) e `BCRYPT.dll` (entropia); `llvm-readobj --coff-imports` confere. O que pode ser importado esta em `nocrt_win/api_sistema.txt`; qualquer outro simbolo da libc para o link com erro. Memoria pelo `HeapAlloc`; saida e arquivos pelo `WriteFile`/`ReadFile`; caminhos em UTF-16 (`CreateDirectoryW`, `DeleteFileW`, `MoveFileExW`, `FindFirstFileW`, `GetFileAttributesExW`...) com os layouts de `stat` e `dirent` do Linux x86-64; argumentos pelo `GetCommandLineW` com as regras do `CommandLineToArgvW`; threads pelo `CreateThread`, com mutex em `SRWLOCK`; rede pelo Winsock (`socket`, `connect`, `bind`, `listen`, `accept`, `getaddrinfo`, `WSAStartup`); processos pelo `CreateProcessW` com pipes; relogio local pelo `GetTimeZoneInformation` com as regras de verao do ano (`localtime_r`, `mktime`, `strftime`), so com o fuso configurado no Windows (sem o historico do tzdata); `random` pelo `BCryptGenRandom`; `dlopen`/`dlsym` pelo `LoadLibraryA`/`GetProcAddress`; `system()` pelo `CreateProcessW` com `cmd /d /s /c`. Sem mingw, o link usa `lld-link` (ou `ld.lld -m i386pep`) com import libs geradas por `llvm-dlltool` a partir de `api_sistema.txt`; `OFS_WIN_LINKER=lld` ou `ld.lld` forca esse caminho. Limites: `dlerror` nao traz o motivo; `getaddrinfo` e o do sistema (sem `OFS_HOSTS`/`OFS_RESOLV_CONF`). `OFS_RUNTIME_WIN_NOCRT` aponta o runtime pronto; sem ele, o runtime e compilado uma vez em `~/.cache/ofs`. Testes: `ofs/tests/windows_nocrt/run.sh` (wine; argv conferido contra o `CommandLineToArgvW` do sistema, rede, processos, arquivos, tempo, random, dlopen e o link lld).

### Leitores do sistema (L0): `xenolith_pe` e `xenolith_macho`

`ofs/tools/xenolith_pe.ofs` (`XPE_ARQ`, `XPE_MODO=exports` ou `stubs`) lê um PE/COFF x86-64 (DLL ou EXE): exports por nome, ordinal e forwarder, e o número da syscall de cada stub `Nt*`/`Zw*` (`4C 8B D1 B8 <N>` ... `0F 05`; sem o formato, `-1`, nunca um chute). Dentro de um processo Windows, `ofs/stdlib/xenolith_pe_win.ofs` acha `ntdll` e `kernel32` pelo PEB (`gs:[0x60]`, lista de módulos carregados) e resolve `GetProcAddress`, `LoadLibraryA` e forwarders, sem import table; teste `ofs/tests/xenolith_pe` (no wine). `ofs/tools/xenolith_macho.ofs` (`XMO_ARQ`, `XMO_ARCH=arm64|x86_64`, `XMO_MODO=exports|stubs`) lê Mach-O 64 bits, inclusive o universal (fat): load commands, `LC_SYMTAB`, o export trie (`LC_DYLD_EXPORTS_TRIE` ou `LC_DYLD_INFO`) e os stubs da libsystem_kernel (`mov x16, #N; svc #0x80` no arm64; `mov eax, 0x2000000+N; syscall` no x86-64). O dyld shared cache (`XMO_DSC=<arquivo principal>`, com `XMO_IMAGEM`, padrão `libsystem_kernel.dylib`) também é lido: cabeçalho (tabela de imagens nova ou Old), mappings, sub-caches `.01` (formato v1 ou v2) e o export trie e os stubs da imagem, com os endereços virtuais convertidos pelos mappings de cada arquivo. O teste (`ofs/tests/xenolith_macho`) monta uma cache sintética com `gera_dsc.py` a partir de dylibs do clang e do `ld64.lld` (arm64 e x86-64, quatro combinações de formato) e confere exports, stubs e os números BSD. Os offsets do cabeçalho vieram da leitura do texto de `dyld_cache_format.h` (não de um compilador): a cache real da Apple só é validada pelo CI do macOS (passo opcional `Leitor do dyld shared cache` no job `build-macos`), e sem macOS aqui ela não é testada. Os números são conferidos contra `llvm-readobj`/`llvm-nm`/`llvm-objdump` e contra a tabela BSD (exit 1, read 3, write 4, open 5, close 6, getpid 20).

`OFS_LTO=1` liga o programa com o runtime por LTO (o `magma.ll` ao lado do `magma.o`): o alloc do bench cai de ~8 para ~4 ms, mas o `ofs build` fica ~3x mais lento. Desligado por padrão; não vale com `--debug` nem com `magma.cast`.

Cada função mostra o modo (`direta` ou `sombra`), quantas comparações da sombra bateram e quantas divergiram. A linha final diz quantas funções usaram a via direta e quantas passaram na sombra sem divergência.

## Cabeçalhos C (`attach {xenolith:...}`)

O compilador lê o cabeçalho com o leitor próprio (ou com o clang) na primeira vez e guarda o resultado num cache. Depois disso, o build não lê o cabeçalho de novo enquanto ele, o alvo, as flags e o leitor não mudarem (ver a seção de xenolith na referência de linguagem).

| Variável | Efeito |
|---|---|
| `OFS_XENOLITH_READER` | `auto` (padrão): o leitor próprio e, se ele falhar, o clang (o aviso aparece com `OFS_VERBOSE=1`); `own`: só o leitor próprio, sem clang; `clang`: só o clang |
| `OFS_XENOLITH_INCDIRS` | pastas de sistema do leitor próprio, separadas por `:` (substitui as padrões). As padrões são a pasta de cabeçalhos do clang (ou a do gcc, sem clang), `/usr/local/include`, `/usr/include/x86_64-linux-gnu` (se existir; no Linux aarch64, `/usr/include/aarch64-linux-gnu`) e `/usr/include`. No Android com `$PREFIX` (Termux): `$PREFIX/lib/clang/*/include`, `$PREFIX/include/aarch64-linux-android` e `$PREFIX/include` |
| `OFS_XENOLITH_HOST` | finge o host do leitor próprio (testes e cruzamento): `linux-x86_64`, `linux-aarch64` ou `android-aarch64`. Sem ela, o host vem do `uname` (com `/system/build.prop`, o `$PREFIX` do Termux ou `uname -o` = Android indicando Android) |
| `OFS_XENOLITH_CLANG` | caminho do clang usado pelo leitor clang (padrão: `clang` do PATH) |
| `OFS_XENOLITH_NDK` | NDK do alvo android (padrão: `OFS_XENOLITH_NDK`, `ANDROID_NDK_HOME`, `ANDROID_NDK`, ou o NDK mais novo de `ANDROID_SDK`/`ANDROID_HOME`/`ANDROID_SDK_ROOT`/`~/Android/Sdk`). Com `OFSCC_TARGET=android` o cabeçalho sai do sysroot dele; sem NDK, o `attach {xenolith:...}` para com erro |
| `OFS_XENOLITH_CFLAGS` | flags extras para o clang (`-I`, `-D`, `--sysroot=...`), usadas só pelo leitor clang; por exemplo para alvos cruzados |
| `OFS_XENOLITH_CACHE` | pasta do cache (padrão: `$XDG_CACHE_HOME/ofs/xenolith` ou `~/.cache/ofs/xenolith`) |
| `OFS_VERBOSE=1` | mostra quantas declarações de cada cabeçalho entraram e quantas foram puladas |

Apagar a pasta do cache força a releitura de tudo. Sem clang instalado, o leitor próprio cobre os cabeçalhos comuns; o erro só pede o clang quando o leitor próprio também falha (`OFS_XENOLITH_READER=clang`, ou `OFS_XENOLITH_CLANG` para apontar outro clang). Com a reserva de `ofs/stdlib/xenolith_reserva/` (ver `LANGUAGE_REFERENCE.md`), a stdlib compila mesmo sem nenhum cabeçalho.

## `ofs translate`: C para OFS (X3)

`ofs translate arquivo.c [-o saida.ofs]` lê o C pelo AST do clang (`-Xclang -ast-dump=json`) e gera OFS legível: os nomes são preservados, o cabeçalho diz de qual `.c` veio, todas as instruções levam `;` e o resultado sai formatado (`ofs fmt`). Sem `-o`, a saída vai para a tela. O mesmo tradutor serve ao `attach {xenolith:c:lib.c}` (com o cache do X1).

**Traduzido:** funções (parâmetros, retorno, variáveis locais); inteiros, `float`, `double`, `char`, `_Bool`; ponteiros e aritmética de ponteiro (a função vira `fracture vein`); arrays locais de tamanho fixo (memória de `calloc`, liberada ao sair do bloco); `struct` (`monolith layout(c)`, copiada por valor); `enum` e `#define` numéricos (`const`); `if`/`else`, `while`, `do`-`while`, `for` (com `continue` que repete o passo), `break`, `continue`, `return`; `switch` simples (if encadeado; `break` final do grupo); operadores, inclusive compostos, `++`/`--` e `?:` (vira temporário antes da instrução); chamadas a funções do próprio arquivo e à libc (os `#include` do `.c` viram `attach {xenolith:...}`); strings literais e casts. `main` vira `core main()`, e `return n` vira `exit(n)`.

**Não traduzido:** o que não cabe vira `// xenolith: nao traduzido: <motivo> (arquivo.c:linha)` e um aviso no stderr. O resto continua, e as funções que chamam uma função não traduzida também saem (com o motivo). Exemplos: `goto`/rótulos, `union`, funções variádicas definidas pelo usuário, bitfields, VLA, arrays de mais de uma dimensão, ponteiro para `struct` (`->`, `&s`), ponteiro para função, variáveis `static` locais, `switch` com fallthrough ou `break` no meio de um `case`, `struct` com campo de array, globais de array.

**Limites da leitura:** a leitura é pelo clang (X4 troca isso por um leitor próprio). Cabeçalhos com `#include "x.h"` só viram `attach` se declaram funções que o `.c` não define. Para o `ofs run`, uma chamada `printf` com mais de 4 argumentos extras cai no limite da FFI variádica do interpretador.

Uso: `ofs translate lib.c -o lib.ofs`, depois `ofs build lib.ofs`. Ou, sem gerar arquivo: `attach {xenolith:c:lib.c}` no programa. Testes: `ofs/tests/translate/run.sh` (cada `.c` roda como C, `ofs build` e `ofs run`, com a mesma saída).
