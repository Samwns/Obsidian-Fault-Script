# Referência OAL (v1)

OAL (**Obsidian AnyVisual Language**, `.oal`): uma linguagem visual para qualquer plataforma. Descreve a interface de um app OFS (telas, estilos, ações, animação e ciclo de vida) e roda no Android, no Linux, no macOS e no Windows com o mesmo arquivo; no Android, o bloco `app` também gera o manifesto. A lógica continua em `.ofs`. É irmã da ODL (documento → HTML) e da OES (estilo → CSS), e está absorvendo a OLL (UI de desktop) num motor só. Até a versão 3.0 o nome era "Obsidian Android Language"; a sigla e os arquivos não mudaram.

```
app.oal ──ofscc──► executável desktop (com o linker nativo)
app.oal ──oalc──► AndroidManifest.xml
                └► app_oal.ofs ──ofscc (aarch64)──► libapp.so ──► APK
```

- No desktop, `ofs check app.oal`, `ofs build app.oal` e `ofs run app.oal` usam o gerador OAL integrado ao `ofscc`. O código intermediário fica em memória.
- Para gerar arquivos intermediários, o manifesto Android ou a árvore de migração OLL, use `ofs/tools/oalc.ofs` (`OALC_INPUT`, `OALC_OUT_DIR`, `OALC_TARGET=android|desktop`).
- Runtime: `ofs/stdlib/oal_runtime.ofs` (núcleo neutro) + `oal_android.ofs` (backend). O usuário não importa a OAL: o arquivo gerado já liga o runtime e o `android.ofs`.
- Build: `ofs build --target android app.oal [-o app.apk] [--install] [--serial ID]` (ver [ANDROID.md](ANDROID.md)).

---

## Exemplo

```oal
// lógica em OFS: as duas formas abaixo têm o mesmo efeito
use "biblioteca.ofs"
// attach {F:biblioteca.ofs}

app "M.O.O.N" "com.fixedseat.moon"
  version "0.1.0"
  orientation any
  permission internet

style button.primario
  fill #8b6cff
  ink #101020
  curve 24
  pressed fill #5f45c8
  pressed ink #ffffff

screen biblioteca
  bar "M.O.O.N"
    button.icon "plugins" -> abrir_plugins
  title "Biblioteca"
  text biblioteca.resumo()
  button.primario "Importar jogo" icon=import -> importar
  list jogos from biblioteca.jogos
    item title=item.nome sub=item.motor -> abrir_jogo(item)
    empty "Nenhum jogo ainda."

screen plugins
  bar "Plugins"
    button.icon "back" -> @back
  list from biblioteca.plugins
    item title=item.nome sub=item.estado
    empty "Nenhum plugin registrado."

on back -> voltar
on pause -> quick_save
```

```ofs
// biblioteca.ofs
namespace biblioteca {
    vein jogos_count() -> ingot { return 0; }
    vein jogos_nome(i: ingot) -> rune { return ""; }
    vein jogos_motor(i: ingot) -> rune { return ""; }
    vein resumo() -> rune { return "0 jogos instalados"; }
}
vein abrir_plugins() -> dull { oal.go(1); }
vein voltar() -> dull { oal.back(); }
```

---

## Regras gerais

- Uma declaração por linha; a hierarquia é dada pela **indentação** (2 espaços ou tab).
- Comentários: `// ...` ou `# ...` em linha própria.
- Textos entre aspas `"..."` (com `\"`, `\n`). Fora de aspas, um valor é uma **expressão OFS** (`biblioteca.resumo()`).
- `chave=valor` sem espaços em volta do `=` (`title=item.nome`, `corner=bottom_left`).
- Palavras em português também valem: `tela`, `barra`, `botao`, `texto`, `titulo`, `lista`, `grade`, `cartao`, `linha`, `vazio`, `retrato`, `paisagem`, `estilo`, `usa`, `ao`.
- O compilador indica `arquivo.oal:N: erro de OAL: ...`. O utilitário independente usa `oalc: linha N: ...`.

## Topo do arquivo

| Declaração | Efeito |
|---|---|
| `use "arquivo.ofs"` | inclui a lógica (caminho relativo ao `.oal`) |
| `attach {F:arquivo.ofs}` | igual ao `use`, com a sintaxe do `attach` do OFS |
| `attach {modulo}` | forma curta do OFS: `modulo.ofs` ao lado do `.oal`, senão da stdlib (hífen vira `_`) |
| `app "Nome" "pacote"` + propriedades | gera o `AndroidManifest.xml` |
| `style alvo` + propriedades | estilo (ver abaixo) |
| `screen nome` + widgets | uma tela; a primeira é a inicial |
| `on evento -> ação` | ciclo de vida |

Em apps de desktop, `screen nome modal width=480 title="Título"` abre essa tela como uma janela modal centralizada sobre a tela anterior. `width` é em dp (480 por padrão); `title` aceita texto ou uma expressão OFS. O botão × e o atalho Esc/Back fecham pela pilha normal da OAL. No Android, a declaração é ignorada e a tela continua ocupando o app inteiro.

### `app`

| Propriedade | Exemplo | Manifesto |
|---|---|---|
| `version "a.b.c"` | `version "0.1.0"` | `versionName`; `versionCode = a*10000 + b*100 + c` |
| `code N` | `code 7` | `versionCode` explícito |
| `icon "arquivo.png"` | | `@mipmap/ic_launcher` (só PNG; a CLI copia para `res/mipmap/`) |
| `orientation any\|portrait\|landscape` | | `screenOrientation` (`sensorLandscape` para paisagem) |
| `permission a b ...` | `permission internet vibrate` | `android.permission.INTERNET`… (`storage` = leitura + escrita; nome com ponto passa como está) |
| `fullscreen` | | tema `NoTitleBar.Fullscreen` |
| `assets "pasta"` | `assets "../android/assets"` | a pasta vai para `assets/` do APK (ler com `android.asset_read`) |

O nome da `.so` (`android.app.lib_name`) é o último segmento do pacote. A activity sempre declara `configChanges` de orientação/tamanho: girar **não** recria o app, só gera `on rotate`.

## Widgets (`screen`)

| Widget | Forma | Gera |
|---|---|---|
| `bar "Título"` | filhos: `button` | barra fixa no topo |
| `title "texto"` | | título |
| `text "texto"` / `text expr()` | | texto secundário |
| `button "rótulo" -> ação` | `icon=nome`, `.classe` | botão |
| `button.icon "nome" -> ação` | | botão só com ícone |
| `card "título" "sub" -> ação` | `title=`, `sub=` | cartão |
| `list [id] [from fonte]` | filhos: `item`, `empty` | lista |
| `grid [id] [from fonte] [columns=2] [landscape=4] [height=dp]` | filhos: `card`, `empty` | grade com colunas por orientação e altura opcional do card |
| `row [wrap]` | filhos | widgets lado a lado; `wrap` quebra a linha quando não cabem |
| `portrait` / `landscape` | filhos | só aparecem naquela orientação |
| `fab "rótulo" -> ação` / `fab.icon "nome" -> ação` | `corner=` | botão flutuante (camada por cima, não rola) |
| `dpad -> ação(item)` | `corner=` | D-pad virtual (camada flutuante) |
| `diamond -> ação(item)` | `corner=`, `look=` | 4 botões de ação em losango (camada flutuante); `item` = botão tocado (`oal.SLOT_TOP/RIGHT/BOTTOM/LEFT`); `look` = `oal.PAD_KEYS` (teclas), `PAD_XBOX` (A B X Y), `PAD_PLAY` (✕ ○ □ △ em vetor, sem logotipos), `PAD_NINTENDO` (A B X Y espelhado) |
| `image expr` | `height=` (dp; 0 = proporcional) | imagem PNG (caminho) ajustada à largura |
| `canvas [full] draw=f touch=g` | `height=` | área desenhada pelo app (ver abaixo) |
| `tabs` | filhos: `tab "rótulo" icon= selected=expr -> ação` | abas / segmentos lado a lado |
| `slider "rótulo" value=expr min= max= -> ação(item)` | `icon=` | controle deslizante; `item` = novo valor |
| `colorpicker value=expr -> ação(item)` | | seletor de cor (toque): quadrado saturação/valor, barra de matiz, prévia e hex; `value`/`item` = `0xRRGGBB`; a ação roda enquanto arrasta |
| `toggle "rótulo" value=expr -> ação(item)` | `icon=` | interruptor; `item` = 1 (ligar) ou 0 |
| `progress "rótulo" value=expr` | | barra de progresso 0–100 |
| `field "dica" value=expr -> ação` | `icon=` | campo de texto (toque chama a ação) |
| `keyboard -> ação(item)` | | teclado na tela; `item` = código Unicode, 8 = apagar, 10 = confirmar. Camada hex (`oal.kb_layer = 2`): teclas 0-9, A-F, apagar, `#` (abc) e ↵. |
| `input value=expr -> ação(item)` | `hint=`, `width=`, `password`, `enabled=` | campo de **uma linha** editável no lugar (desktop): cursor, seleção, Ctrl+A/C/X/V, Home/End, Ctrl+Z e Ctrl+Y; Enter aciona a ação com o texto em `item`. No Android abre o teclado do sistema. Ver [Campo, lista suspensa e larguras](#campo-de-uma-linha-lista-suspensa-e-larguras). |
| `select value=expr from fonte -> ação(item)` | `hint=`, `enabled=` | lista suspensa com as opções de `fonte_count()`/`fonte_nome(i)` (como `table`); `value` é o índice atual e `item` o índice escolhido. |

**Entrada de texto do sistema (`oal.edit_open`).** `oal.edit_open(título, texto, multilinha) -> bool` abre um Dialog Android com um `EditText` nativo (stdlib `android_input.ofs`, só JNI): teclado padrão do aparelho (Gboard), cursor, rolagem do texto, colar e autocompletar. Botões OK/Cancelar (`oal.edit_ok_label`/`edit_cancel_label`). O resultado chega no `on frame`: `oal.edit_state` 2 = confirmado, 3 = cancelado, com `oal.edit_text`; chame `oal.edit_done()` ao tratar. Devolve `false` fora do Android: use `keyboard`, que continua disponível como alternativa (ex.: gamepad).

**Seletor de cor (`colorpicker`).** Widget reutilizável de toque: arraste no quadrado (saturação × valor) e na barra de matiz; a prévia e o código `#RRGGBB` aparecem embaixo. `value=` é a cor atual (`0xRRGGBB`, inteiro) e `-> ação(item)` recebe a nova cor a cada movimento. O hex digitado fica por conta do app (um `field` + `keyboard` que chamam a mesma ação). Altura fixa (~280 dp). Tema: `oal.set_palette_full(fundo, barra, superfície, superfície_realçada, texto, secundário, destaque, botão, botão_pressionado, borda, selo)`; o texto sobre destaque/botão é escolhido por contraste (`oal.contrast_ink`). O botão da barra com ícone `back` é posicionado no **lado esquerdo**, antes do título.
| `if expr` / `else` | filhos | blocos condicionais (expressão OFS) |

`corner`: `bottom_right` (padrão do `fab`), `bottom_left` (padrão do `dpad`), `top_right`, `top_left`, `bottom_row` (fileira centrada embaixo), `top_row`, `right_column`, `left_column` (colunas centradas) ou uma **expressão OFS** (`corner=app.lado_dpad()`). Os cantos de baixo ficam acima da `bottom_row`.

Rótulos, títulos, textos de `empty` e nomes de ícone podem ser expressões: `button tr("jogar") icon=play`, `fab.icon player.icone_auto()`, `bar app.nome()`. Classe e ícone juntos: `fab.ctrl.icon "save"`.

`text` quebra em várias linhas na largura da tela (respeita `\n`); o aviso `empty` também.

### Navegação: barra inferior, menu suspenso, bottom sheet e segurar

| Widget / atributo | Efeito |
| --- | --- |
| `navbar` com filhos `tab "rótulo" icon=nome selected=expr -> ação` | barra de navegação inferior fixa (ícone + rótulo; a aba `selected` fica destacada na cor de destaque do tema). O conteúdo rola acima dela e os `fab` sobem junto. |
| `popup menu -> fechar` / `popup sheet title=expr -> fechar`, filhos `item title=... icon=... [show=cond] -> ação` | `menu`: menu suspenso sob a barra, à direita (⋮); `sheet`: bottom sheet com título. Cobre a tela com fundo escuro; tocar fora chama a ação de fechar. Mostre-o com `if app.menu_aberto()`. Classe: `item.perigo`. |
| `card ... long=ação(item)` / `item ... long=ação(item)` | segurar (~0,45 s) o card/item chama a ação (o toque normal continua em `-> ação`). Mover o dedo cancela. |
| `bar "" logo=nome` | ícone (de `icons.ofs`) no lugar do texto do título da barra. |

Runtime: `oal.nav_begin/nav_tab/nav_end`, `oal.popup_begin(sheet, titulo, fechar)/popup_item/popup_end`, `oal.use_long(ação)`, `oal.bar_logo(nome)`. A pilha de telas e o botão voltar são do app (`on back`); `oal.reset_to(tela)` troca de aba limpando a pilha. Pilhas de `fab` no topo (`top_left`/`top_right`) encolhem para não cobrir o D-pad/losango do mesmo lado.

### Listas e grades com dados (`from`)

Para `from fonte`, o nome da fonte vira o prefixo das funções em `dados`. Este exemplo fornece dois nomes e um campo de cor para `ink=item.campo`.

```ofs
namespace dados {
    vein fonte_count() -> stone { return 2; }
    vein fonte_nome(i: stone) -> obsidian {
        if (i == 0) { return "Mar"; }
        return "Areia";
    }
    vein fonte_campo(i: stone) -> stone {
        if (i == 0) { return 0x1678A6; }
        return 0xD6A55A;
    }
}
```

`list jogos from biblioteca.jogos` chama funções do usuário pelo nome:

- `biblioteca.jogos_count() -> stone`;
- para cada atributo `x=item.campo` do modelo, `biblioteca.jogos_campo(i) -> obsidian`;
- sem modelo, `biblioteca.jogos_item(i)`.

O modelo é o filho `item` (lista) ou `card` (grade). `empty "texto"` aparece quando a contagem é 0. Na ação, `item` é o índice (`-> abrir(item)`). Sem `from`, os filhos são itens fixos: `item "título" "sub" -> ação`.

Atributos extras de `item`/`card` (literal ou `item.campo`):

| Atributo | Efeito |
|---|---|
| `image=item.capa` | capa do card (PNG, cortada para preencher) ou miniatura à esquerda do item |
| `icon=item.icone` | ícone (nome do `icons.ofs`); no card sem imagem vira a "capa" |
| `size=dp` | tamanho do título do card em dp |
| `badge=item.motor` / `badge_icon=item.icone` | selo (ícone + texto curto) no canto do card ou à direita do item |

As imagens ficam num cache (até 40, reduzidas a 480 px); `oal.image_forget(caminho)` esquece uma imagem regravada.

Depois de mudar os dados, chame `oal.refresh()` para reconstruir a tela.

### Ícones

`button.icon "nome"`, `fab.icon "nome"` e `icon=nome` usam os ícones vetoriais do stdlib `icons.ofs`: `back`, `forward`, `reload`, `home`, `plus`, `close`, `lock`, `info`, `star`, `menu` (três pontos), `hamburger`, `search`, `globe`, `download`/`import`, `history`, `settings`/`config`, `profile`, `stop`, `file`, `bookmark`, `shield`, `plugin`/`plugins`, `save`, `folder`/`load`, `play`, `gamepad`.

### Ícones SVG e atributos novos

Ver [Campo de uma linha, lista suspensa e larguras](#campo-de-uma-linha-lista-suspensa-e-larguras): `icon="arquivo.svg"`, `enabled=`, `hint=`.

## Ações (`->`)

| Ação | Efeito |
|---|---|
| `funcao` | chama `funcao()` do `.ofs` |
| `funcao(args)` / `ns.funcao(item)` | chama com argumentos (`item` = índice do item) |
| `@tela` | abre a tela (empilha) |
| `@back` | volta uma tela; na primeira, fecha o app |
| `@quit` | fecha o app |
| `@portrait` / `@landscape` / `@auto` | força a orientação em tempo de execução |

## Ciclo de vida (`on`)

`on start|back|pause|resume|rotate|low_memory|frame|key -> ação`. `key` (tecla/botão): o runtime só repassa teclas de controle (D-pad, A/B/X/Y, START/SELECT, Enter, Espaço, Esc, M, H); o app lê `oal.key_code` (códigos Android) e as repetições de tecla segurada são filtradas. O sistema trata as demais (volume etc.). Teclas de **controle físico** (fonte gamepad) ou o analógico marcam `oal.pad_connected = true` (zerado ao retomar o app), para esconder o gamepad virtual. `start` roda uma vez, depois dos estilos. `frame` roda a cada quadro enquanto `oal.set_animating(true)` (trabalho em pedaços sem travar a tela, animações, relógio do player). Sem `on back`, o voltar desempilha a tela ou fecha o app. Com `on back`, o app decide (chame `oal.back()` ou `oal.quit()`).

## Estilos (`style`)

```oal
style button.primario      // classe: usada como button.primario / fab.primario / dpad.primario
  fill #8b6cff             // fundo
  ink #101020              // texto e ícone
  curve 24                 // raio em dp
  opacity 60               // 0-100
  pressed fill #5f45c8     // estado pressionado
  pressed ink #ffffff
```

Alvos sem classe mudam o padrão do tipo: `style button`, `style card`, `style list`, `style bar` (cor da barra), `style screen` (`fill` = fundo do app, `ink` = texto). `style nome` sem tipo cria a classe `nome`. Cores: `#rgb`, `#rrggbb` ou decimal.

## API do runtime (para o `.ofs`)

| Chamada | Efeito |
|---|---|
| `oal.refresh()` / `oal.redraw()` | reconstrói / redesenha |
| `oal.go(n)`, `oal.back()`, `oal.quit()` | navegação (índice da tela na ordem do arquivo) |
| `oal.set_orientation(oal.ORIENT_PORTRAIT\|ORIENT_LANDSCAPE\|ORIENT_AUTO)` | força a orientação (JNI `setRequestedOrientation`) |
| `oal.pad_label(estilo, slot)`, `oal.pad_shape(estilo, slot)` | texto (A/B/Enter…) ou ícone (`icons.BTN_CROSS/CIRCLE/SQUARE/TRIANGLE`) de cada botão do `diamond` |
| `oal.set_overlay_opacity(0..100)` | opacidade da camada flutuante (`fab`, `dpad`) |
| `oal.dpad_dir`, `oal.dpad_x`, `oal.dpad_y` | direção (`DIR_NONE/UP/RIGHT/DOWN/LEFT`) e vetor (-100..100) do D-pad |
| `oal.width`, `oal.height`, `oal.is_portrait()`, `oal.dp(v)` | tamanho em px e conversão dp → px |
| `oal.log(texto)` | logcat (tag `oal`) |
| `oal.open_url(url)` | abre o endereço no navegador (desktop ou Intent VIEW no Android); `false` se não conseguir |
| `oal.toast(texto)` | mensagem curta por cima de tudo (some sozinha) |
| `oal.set_animating(bool)`, `oal.now_ms` | quadros contínuos (`on frame`) e relógio em ms |
| `oal.reset_to(n)`, `oal.replace(n)`, `oal.stack_depth()` | navegação sem empilhar / esvaziando a pilha |
| `oal.set_text_scale(%)`, `oal.set_overlay_scale(%)` | tamanho do texto; tamanho de `fab`/`dpad` |
| `oal.set_palette(bg, barra, superfície, superfície_alta, texto, apagado, destaque, texto_destaque)` | tema inteiro em tempo de execução |
| `oal.image_get(caminho)`, `oal.image_forget(caminho)` | cache de PNG decodificado |
| `oal.cv()`, `oal.font()`, `oal.font_bold()`, `oal._fs(dp)` | para desenhar dentro de um `canvas` |
| `oal.kb_shift`, `oal.kb_layer` | estado do teclado na tela |

### `canvas`

```oal
screen player
  canvas full draw=player.paint touch=player.touch
  fab.icon "menu" corner=bottom_row -> abrir_menu
```

O `.ofs` define `paint(x, y, w, h)` (desenha em `oal.cv()` na área dada) e `touch(kind, dedo, x, y)` (`kind` 0 desce, 1 move, 2 sobe; coordenadas relativas ao canvas). `full` ocupa toda a área abaixo da barra (não rola; `fab`/`dpad` ficam por cima). Chame `oal.redraw()` quando o desenho mudar. O oalc gera `oal_app_paint`/`oal_app_touch`.

O D-pad chama a ação a cada mudança de direção, com `item` = direção, e com `DIR_NONE` ao soltar.

## Multitoque

Cada dedo é seguido separado (`android.touch_id`): dá para segurar o D-pad e tocar num `fab` ao mesmo tempo. Só o primeiro dedo rola o conteúdo. Botões disparam ao soltar; slider e D-pad acompanham o arrasto; o `canvas` recebe todos os dedos.

## Desenho

Tudo é desenhado em software num buffer RGBA (`canvas` + `raster` + `ttf` + `icons`) e copiado para o `ANativeWindow`. A fonte é a Roboto do sistema. O layout usa o núcleo neutro do OLL (`oll.new_node`/`add_child`/`layout_node`); as medidas são em dp (densidade lida do `AConfiguration`). A área das barras do sistema (`onContentRectChanged`) é respeitada em retrato e paisagem. O conteúdo rola com arrasto.

## A interface dentro do programa (`attach {F:app.oal}`)

A OAL faz parte da linguagem: um programa OFS anexa a interface como anexa qualquer arquivo, e o `ofscc` compila o `.oal` junto (o mesmo compilador da CLI `oalc`, dentro do processo).

```ofs
// main.ofs
attach {F:app.oal}
```

`ofs run main.ofs` compila e abre a janela (o interpretador não abre janelas, então o `run` de um programa com interface é nativo, como o de um `.oal`); `ofs build main.ofs -o app` gera o executável, também com `--target windows`. O `main`:

| Programa | O que acontece |
|---|---|
| sem `core main` | o `ofscc` cria um `main` que só abre a janela |
| com `core main()` | o `main` roda e, no fim, a janela abre se ele não abriu |
| com `core main() -> stone` | idem; um código diferente de 0 sai sem abrir a janela |

No código, `oal.abrir()` abre a janela na hora (uma vez só: a segunda chamada não faz nada) e `oal.aberta()` diz se ela já abriu. Um programa tem uma interface `.oal` só; anexar o mesmo `.oal` de novo é ignorado, e um segundo `.oal` é erro. Os erros do `.oal` saem como `app.oal:12: erro de OAL: ...`. As formas antigas continuam valendo: `ofs run app.oal`, `ofs build app.oal` e a CLI `oalc`. O alvo Android segue pelo `.oal` (`ofs build --target android app.oal`).

## Desktop

`ofs run app.oal` abre o app numa janela do tamanho de um celular (`oal_x11.ofs`): no Wayland se `WAYLAND_DISPLAY` existir, senão no X11 (`OFS_WINDOW=wayland` ou `x11` força a escolha). Sem bloco `desktop`, a janela tem o tamanho de um celular; com o bloco `desktop` (seção abaixo), o app é de desktop de verdade (Linux X11/Wayland, Windows Win32, macOS). O mesmo vale para um programa com `attach {F:app.oal}` (seção acima).

## Animação

Motor declarativo, válido em todos os sistemas: o desenho é do `oal_runtime` (canvas), e os backends só apresentam. Sem nenhuma destas declarações o resultado é o de sempre. A demonstração é `ofs/examples/oal/animacao.oal` (com `animacao.ofs`).

| Declaração | Onde | Efeito |
|---|---|---|
| `transition slide\|fade\|zoom 250ms [ease=x]` | topo (padrão do app) ou `screen` (só aquela tela) | troca de tela (`@tela`, `go`, `reset_to`); a tela que entra define a transição; `back` faz o movimento inverso. Tela antiga e nova são compostas num quadro fora da tela. |
| `enter slide_up\|fade\|scale 300ms ease=out stagger=40ms` | `screen` | cada item de primeiro nível (widget da tela, card da grade, item da lista) entra com atraso crescente de `stagger` |
| `transition 180ms ease=spring` | `style` | cor de fundo e de texto, e escala por estado, interpolam em vez de trocar de repente |
| `pressed scale 96` | `style` | escala enquanto aperta |
| `hover scale 103` / `hover glow #cor` / `hover fill #cor` | `style` | com o mouse sobre o widget (`glow` é um halo; `fill` troca a cor de fundo). Só tem efeito com mouse: o backend desktop envia o movimento; no celular não há hover. |
| `ripple` | `style` | onda que cresce a partir do ponto tocado (450 ms) |
| `shadow 8` | `style` | sombra suave sob o widget (em dp) |
| `scroll inertia` | topo ou `screen` | a rolagem continua depois de soltar o dedo e desacelera; passando do limite, volta com mola. Sem a declaração a rolagem é a de sempre. |
| `popup sheet ... blur` / `popup menu ... blur` | `popup` | desfoca o fundo atrás do popup (desfoque aproximado e barato, em 1/4 da resolução) |

Curvas: `ease=linear|in|out|in_out|spring|bounce` (padrão `out`). `spring` passa do destino e assenta; `bounce` quica no fim.

```oal
transition fade 240ms ease=out
scroll inertia

screen vitrine
  transition slide 280ms ease=out
  enter slide_up 300ms ease=out stagger=40ms
  grid itens from dados.itens columns=2 landscape=3 height=110
    card title=item.nome sub=item.sub -> demo.abrir(item)

style card
  transition 180ms ease=spring
  hover scale 103
  hover glow #8b6cff
  pressed scale 96
  shadow 8
  ripple
```

Runtime (para o `.ofs`, além de `oal.go`/`back`/`reset_to`): `oal.app_transition(tipo, ms, curva)`, `oal.screen_transition(tela, tipo, ms, curva)`, `oal.screen_enter(tela, tipo, ms, curva, stagger)`, `oal.style_fx(estilo, aperto, hover_escala, hover_brilho, hover_fundo, ms, curva, onda, sombra)`, `oal.scroll_inertia(on)`, `oal.screen_inertia(tela, on)`, `oal.popup_blur(on)`. Escalas em %, tempos em ms, cores `0xRRGGBB`; `-1` = não definido.

Relógio: o motor usa o relógio do sistema. `oal.anim_clock(ms)` fixa o instante (`-1` volta ao real); com ele, o mesmo quadro sai sempre igual (útil para testes e para gravar vídeo quadro a quadro).

O motor pede quadros só enquanto há animação em curso; depois o app volta a ficar parado (economia de bateria).

## Desktop, tema e peças OLL (AnyVisual)

A OAL absorve a OLL (etapa 3 de [plans/pendente/OAL_ANYVISUAL.md](../plans/pendente/OAL_ANYVISUAL.md)). Declarações novas:

| Declaração | Efeito |
|---|---|
| `desktop "Título"` + `size W H`, `min W H`, `fixed` ou `resizable`, `icon "arquivo.png"` | janela de desktop; no Android o bloco é ignorado |
| `theme NOME` | tema da OLL: `dark_modern`, `gtk`, `windows`, `neon` (vale para o bloco OLL) |
| `window "Título"` | dialeto OLL: `desktop` + a tela `principal` com o conteúdo |

Peças do bloco OLL: `column`, `stack`, `panel`, `badge "x"`, além de `row`, `text` (rótulo), `title` (cabeçalho), `button`, `field`, `tabs`/`tab` e `progress`.

Atributos (em qualquer peça do bloco): `width`, `height`, `padding`, `margin`, `gap`, `bg`/`fill`, `fg`/`ink`, `border`, `border_color`, `radius`/`curve`, `elevation`, `hover_bg`, `hover_fg`, `hover_border`, `variant`, `icon`, `id`, `bind`, `center`, `state`, `value` (progresso) e `selected` (aba). Cores `#rrggbb`; medidas em pixels (no desktop 1 dp = 1 px).

```oal
desktop "Exemplo"
  size 600 400
  fixed
theme gtk
screen principal title="Exemplo"
  column padding=20 gap=12 bg=#181825
    text "Olá" fg=#cdd6f4
    row gap=8
      button "Salvar" width=120 -> salvar
      field "nome" value=username -> mudar
    progress "Carga" value=40
```

- Uma tela com peça nova, atributo acima ou num `desktop` vira um **bloco OLL**: a tela inteira é um layout do núcleo `oll.ofs` (o mesmo desenho do `ofs ui`). Telas sem essas declarações não mudam.
- Dentro do bloco valem só as peças OLL; `bar`, `list`, `grid`, `card`, `fab`, `dpad` e as outras da OAL de celular ainda não entram nele.
- `on_click` dispara ao soltar o toque; `field` dispara `-> ação` ao toque.
- A janela de desktop (`oal_desk_run`) abre no tamanho físico certo: aplica o DPI (96 = 100%; `OFS_DPI` força o valor) e a escala do Wayland (canvas e mouse), e reage se a escala mudar com a janela aberta.
- Fonte: `OAL_FONT` e `OAL_FONT_BOLD` (se o arquivo existir); senão, no Linux, Inter, Noto Sans, DejaVu e Droid; no Windows, Segoe UI, Arial e Tahoma (no wine, a Tahoma do wine); no macOS, Inter e Arial.
- `min` vira o tamanho mínimo da janela e `icon` vira o ícone da janela (ver [Janela sem borda, fontes do app e console](#janela-sem-borda-fontes-do-app-e-console)). O runtime recebe o título e o tamanho em `oal.desk_title`, `oal.desk_w`, `oal.desk_h`, `oal.desk_minw`, `oal.desk_minh` e `oal.desk_resizable` (dp; 0 = não definido).

**Migração de `.oll`.** `ofs build` e `ofs run` recebem um `.oll` e o convertem com o `oll2oal`. Se a árvore do `.oal` gerado for igual à do `.oll` (despejo `OLL2OAL_DUMP` contra `OALC_TREE`), o arquivo é reescrito em OAL e **renomeado** para `app.oal` (não sobra `.oll` ao lado) e sai `app.oll convertido para app.oal (OLL -> OAL AnyVisual)`. Se não for igual, o `.oll` fica como está e a conversão é compilada em memória, com aviso. `OFS_MIGRAR=off` converte só em memória. Se `app.oal` já existe e pedem `app.oll`, o `app.oal` é usado.

- O rename só acontece quando nenhum `.ofs`, `.oal` ou `.sh` da pasta do `.oll` ou da pasta pai cita o nome do arquivo (ex.: os instaladores carregam o `.oll` com `oll.load`). Se alguém cita, o `.oll` fica, a conversão é feita em memória e sai `app.oll é usado por X; não renomeado`.
- `ofs ui` nunca renomeia: converte só em memória.

- As ações da OLL (`on_click: f`, `on_change: f`) viram `-> f`. Se `f` não existe na lógica do app (`vein f(` ou `vein ns.f(` num arquivo de `use`, de `attach {F:...}` ou de `attach {modulo}` ao lado do `.oal`), o build não quebra: o oalc avisa `ação f não definida (tela vinda da OLL); o botão não faz nada` e o botão não faz nada. Vale para `build`, `run` e `ui`.
- `ofs ui app.oal -o saida.ppm` renderiza o app de desktop pela OAL (precisa de janela, X11 ou Wayland). `ofs ui` de `.oll` continua no motor da OLL até a migração acontecer.

## Modo desktop: teclas, menus, tabela, editor e layout

Declarações novas. No desktop valem como descrito; no Android, a barra de menus vira o botão ⋮ no canto de baixo, que abre o mesmo menu como folha, e os atalhos valem como teclas de hardware.

| Declaração | Onde | Efeito |
|---|---|---|
| `key "Ctrl+S" -> acao` | topo ou `screen` | atalho. Modificadores `Ctrl`, `Shift`, `Alt`, `Super`; teclas: letra, dígito, `F1`–`F12`, `Enter`, `Esc`, `Tab`, setas, `Home`, `End`, `PageUp`, `PageDown`, `Delete`, `BackSpace`, `Space` |
| `menubar` / `menu "Título"` / `item "Rótulo" key="Ctrl+O" -> acao` / `separator` | `screen` | barra de menus no topo. Mouse: clique abre; F10 abre o primeiro menu; Alt+letra abre o menu cujo título começa com a letra; setas, Enter e Esc no teclado |
| `table from fonte` + `col "Título" field=item.campo width=200` | `screen` | tabela com cabeçalho fixo. Seleção por clique, Shift+clique (intervalo), Ctrl+clique (alterna), setas, PageUp/PageDown, Home/End, Ctrl+A e Ctrl+C (copia as linhas com Tab). Rolagem; só as linhas visíveis são lidas. Atributos: `height=` (dp, padrão 240), `width=` (dp; a última coluna estica), `-> acao(item)` (duplo clique ou Enter), `select=acao(item)` (muda a seleção) |
| `editor value=expr -> acao(item)` | `screen` | editor de várias linhas, desenhado pelo motor: cursor, seleção com mouse e Shift+setas, Ctrl+A/C/X/V, Ctrl+Z (desfaz; digitação seguida vira um passo) e Ctrl+Y ou Ctrl+Shift+Z (refaz), Home/End, PageUp/PageDown, rolagem. Atributos: `height=` (dp, padrão 200), `width=`, `wrap` (quebra de linha), `mono` (fonte monoespaçada). Na ação, `item` vira o texto novo (`oal.edit_value`). O `value=` só é reaplicado quando muda: o que se digita não se perde ao reconstruir a tela |
| `on drop -> acao(item)` | topo | arquivo solto na janela; `item` é o caminho (`oal.drop_path`) |
| `compact` / `medium` / `expanded` | `screen` | blocos por largura: menos de 600 dp, de 600 a 1024 dp e mais de 1024 dp. Reavaliados a cada redimensionamento da janela |

Telas com estas peças usam o caminho nativo da OAL mesmo com o bloco `desktop` (o bloco OLL não tem tabela nem editor).

```oal
desktop "TBX Translator"
  size 1100 700

key "Ctrl+Q" -> @quit
on drop -> tbx.soltar(item)

screen principal
  menubar
    menu "Arquivo"
      item "Abrir..." key="Ctrl+O" -> tbx.abrir
      separator
      item "Salvar" key="Ctrl+S" -> tbx.salvar
  expanded
    row
      table from tbx.linhas width=640 height=520 select=tbx.selecionar(item) -> tbx.abrir_linha(item)
        col "Original" field=item.original width=260
        col "Tradução" field=item.traducao width=260
      editor value=tbx.traducao_atual() height=520 wrap -> tbx.alterar(item)
  compact
    table from tbx.linhas height=240 -> tbx.abrir_linha(item)
      col "Original" field=item.original
```

Funções do runtime (para o `.ofs` e para o backend):

| Chamada | Efeito |
|---|---|
| `oal.key_event(keysym, mods, texto) -> bool` | o laço do desktop chama a cada tecla; devolve `true` se alguém usou a tecla. Esc e BackSpace não usados voltam à tela anterior |
| `oal.set_mods(mods)` | modificadores do mouse (Shift e Ctrl para a seleção da tabela) |
| `oal.drop_file(caminho) -> bool` | arquivo solto na janela; chama o `on drop` |
| `oal.open_file(titulo, filtro)`, `oal.save_file(titulo, nome)`, `oal.pick_folder(titulo)` | diálogos do sistema (módulo `desktop`); devolvem o caminho, ou `""` se cancelado. No Android devolvem `""` |
| `oal.clipboard_get()`, `oal.clipboard_set(texto)` | área de transferência |
| `oal.width_class()` | 0 compact, 1 medium, 2 expanded |
| `oal.set_font_mono(caminho)` | fonte da opção `mono` (padrão: `OAL_FONT_MONO` ou DejaVu Sans Mono) |
| `oal.clip_sim_on`, `oal.clip_sim` | área de transferência simulada (para testes) |

Modificadores: Shift 1, Ctrl 4, Alt 8, Super 64. Demonstração: `ofs/examples/oal/tbx_demo.oal`.

O editor quebra a linha por palavra (palavra maior que a linha é quebrada por caractere); no Android o menu ⋮ mostra os separadores e uma linha entre um menu e outro.

## Campo de uma linha, lista suspensa e larguras

Estes widgets valem no desktop. No Android, o campo abre o teclado do sistema e a lista abre como folha de baixo.

### `input` (campo de uma linha)

```oal
input value=tbx.termo() hint="Digite o termo" -> tbx.buscar(item)
input value=cofre.senha() hint="Senha" password -> cofre.gravar(item)
```

- Edição no lugar: clique põe o cursor; arrastar ou Shift+setas selecionam; Ctrl+A seleciona tudo; Ctrl+C, Ctrl+X e Ctrl+V usam a área de transferência (colar tira as quebras de linha); Home e End; Ctrl+Z desfaz e Ctrl+Y (ou Ctrl+Shift+Z) refaz.
- A ação **não** roda a cada tecla: roda com **Enter**, e `item` vira o texto (`oal.edit_value`). Um `value=` que muda de fora atualiza o campo sem perder o que foi digitado.
- `hint=` é o texto de fundo enquanto o campo está vazio.
- `password` mostra bolinhas e não copia nem recorta.
- Android: tocar abre o teclado do sistema (`oal.edit_open`); a ação roda com o texto quando o diálogo é confirmado.

### `select` (lista suspensa)

```oal
select value=cfg.motor from cfg.motores -> cfg.trocar_motor(item)
```

- As opções vêm de `cfg.motores_count()` e `cfg.motores_nome(i)`, como em `table`.
- `value=` é o índice atual; `item` é o índice escolhido.
- Desktop: a caixa abre um popup logo abaixo (acima, se não couber), com rolagem. Setas movem o destaque; PageUp, PageDown, Home e End também. Uma letra pula para o próximo item que começa com ela. Enter escolhe; Esc, ou um clique fora, fecha sem escolher.
- Android: abre como folha de baixo.

### Larguras em `row` e `wrap`

Dentro de `row`, botões e campos têm a largura do conteúdo e não esticam. `width=N` (dp) continua valendo. `row wrap` (ou `row quebra`) passa a linha de widgets que não cabe para a linha de baixo. Fora de `row`, nada muda.

A largura natural vale para apps com bloco `desktop`. Em apps de celular, a `row` continua dividindo a largura igualmente, para não mudar o que já existe.

### Atributos comuns

| Atributo | Onde | Efeito |
|---|---|---|
| `enabled=expr` | `button`, `field`, `input`, `select`, `toggle`, `item` | verdadeiro: habilitado; falso: esmaecido e sem reação |
| `hint="texto"` | `button`, `toggle`, `select`; `input` (placeholder) | desktop: caixinha com o texto depois de ~600 ms com o mouse parado sobre o widget; mexer o mouse a esconde |
| `icon="arquivo.svg"` | `button`, `tab`, `item`, `card`, `bar logo=` e onde já vale `icon=` | ícone SVG (caminho relativo ao `.oal` ou absoluto) |

### Ícones SVG

Um SVG simples de ícone (desenho monocromático com `path`, `rect`, `circle`, `ellipse`, `line`, `polyline`, `polygon`, `g`, `transform` e `viewBox`, com `fill`, `stroke`, `stroke-width` e opacidade) é lido na compilação e embutido no app. Assim funciona no desktop e no Android, sem caminho em tempo de execução. Como os ícones de `icons.ofs`, o desenho sai na cor do tema: o SVG define só a forma e a opacidade. Não há gradientes, máscaras, recortes, texto nem imagens dentro do SVG, e as pontas e as junções dos traços são sempre arredondadas.

### Abrir links

`oal.open_url(url) -> bool` abre o endereço no navegador: no desktop, pelo `desktop.open_url`; no Android, por um Intent VIEW. Devolve `false` se não conseguir.

### Janela sem borda, fontes do app e console

- `desktop` aceita `font "arq.ttf"`, `font_bold "arq.ttf"` e `font_mono "arq.ttf"` (caminho relativo ao `.oal`, à pasta atual ou à pasta do executável). Sem `font_bold`, o negrito usa a mesma fonte de `font`. `OAL_FONT`, `OAL_FONT_BOLD` e `OAL_FONT_MONO` continuam valendo por cima.
- `table from fonte console [size=N] [ink=item.campo]`: tabela sem cabeçalho nem linhas, em fonte mono (`size` em dp, padrão 12). A cor de cada linha vem de `fonte_campo(i)` (`0xRRGGBB`); sem `ink`, é a cor do texto do tema. A rolagem acompanha o fim enquanto o usuário estiver no fim. Só a primeira `col` é usada.
- `row gap=N` aceita número negativo: os filhos se sobrepõem (abas com `border 1` e `gap=-1` dividem a mesma linha de borda).
- `row` dentro de `row` tem a largura do conteúdo (antes ganhava parte do espaço que sobra, como um `spacer`).
- `screen nome modal height=N`: altura máxima do conteúdo da modal, em dp; o que passar disso rola.
- `oal.window_transparent(true)` deixa transparente o fundo fora dos widgets (cantos arredondados e `shadow` da moldura). Vale onde a janela mostra alfa (hoje no Wayland). No X11, no Windows e no macOS, e com a janela maximizada, a moldura da janela (o `frame` com `shadow` direto na tela) fica reta: sem a margem da tela, cantos, borda nem sombra.
- `shadow N` num `frame` desenha uma sombra difusa (desfoque de N dp, deslocada 4 dp para baixo).
- `OAL_PERF=1` registra no terminal os quadros que levam mais de 8 ms.
- `desktop` + `icon "arq.png"`: ícone da janela (barra de tarefas, Alt+Tab), reduzido para 128×128. Vale no X11 (`_NET_WM_ICON`), no Wayland (protocolo `xdg-toplevel-icon-v1`: KWin 6.1+, wlroots) e no Windows. Só PNG. Em `ofs`: `ofswin.set_icon(oal.icon_canvas(caminho, 128))`.
- App empacotado: o ícone e as fontes do bloco `desktop` também são procurados ao lado do executável, com os `../` e `./` do começo tirados (`icon "../assets/x.png"` acha `<pasta do exe>/assets/x.png`). Assim o app instalado (`/opt/app`, AppImage, pasta do Windows) acha os arquivos de qualquer pasta atual, sem script de lançamento. A ordem é: caminho absoluto da compilação, relativo à pasta atual, ao lado do executável.
- `desktop` + `app_id "com.exemplo.app"`: app_id da janela no Wayland (padrão `ofs`). O compositor acha o arquivo `.desktop` com esse nome e agrupa a janela com ele na barra de tarefas. Em `ofs`: `ofswin.set_app_id(id)` antes de `ofswin.open`.
- `frame.x scroll`: área com rolagem própria (como o `ScrollArea` do egui). O frame estica até o fim da área visível e o conteúdo que passar disso rola dentro dele: roda do mouse, arrasto e uma barra fina na borda direita. Para os frames de fora ele conta só 40 dp, então uma lista longa não faz a tela inteira rolar.
- `editor.classe`: o editor aceita estilo (`fill`, `border`, `curve`, `ink`, `size`, `pad`); com foco, a borda vira a cor de destaque.
- `editor` dentro de `each`: um editor por linha, cada um com o próprio texto, cursor e rolagem. A ação recebe o texto novo em `item` e a linha em `oal.edit_row` (ex.: `-> dados.alterar(oal.edit_row, item)`). A roda sobre um editor sem nada para rolar rola o frame `scroll` de fora.
- `oal.focus_next_editor()`: o próximo `editor` montado ganha o foco, com o cursor no fim.
- `progress bar [permil=expr | value=expr] [text=expr]`: barra de progresso animada (24 dp). `permil` vai de 0 a 1000 (`value`, de 0 a 100). O preenchimento pulsa na cor de destaque; com 0 a barra inteira pulsa devagar (esperando). O `text` (ex.: `"12.3%"`) fica na ponta do preenchimento, em branco, ou fora dele quando o preenchimento ainda é estreito.

## Limites

- Texto: campo de texto do sistema via `oal.edit_open` (`keyboard` + `field` como alternativa); sem fontes CJK (a Roboto do sistema não tem japonês).
- Gestos: só toque, arrastar (rolagem) e segurar (`long=`); sem `swipe`/`pinch`. Sem `intent` e `storage` declarativos (use `android.start_intent` e caminhos do `android.ofs`).
- Camadas: conteúdo (rola), barra, flutuante e `canvas full`; um `canvas full` por tela.
- Render em software: telas com muitas imagens grandes ficam mais lentas na primeira vez (decodificação PNG em OFS).

## Telas de exemplo

Abra os exemplos em um ambiente gráfico, a partir da raiz do repositório. Cada arquivo `.oal` descreve a tela e carrega a lógica do arquivo `.ofs` ao lado com `use`.

### Vitrine com animações

A tela `vitrine` usa `grid ... from dados.itens` para montar os cards e `enter` para animar a entrada. Abra o menu no topo para navegar à tela `lista` e clique em **Opções** para abrir o painel inferior.

[animacao.oal](https://github.com/Samwns/Obsidian-Fault-Script/blob/main/ofs/examples/oal/animacao.oal) · [animacao.ofs](https://github.com/Samwns/Obsidian-Fault-Script/blob/main/ofs/examples/oal/animacao.ofs)

```sh
ofs run ofs/examples/oal/animacao.oal
```

![Vitrine após a animação de entrada, com uma grade de jogos em duas colunas](assets/oal/animacao.png)

### Editor de traduções para desktop

Selecione uma linha na `table` para carregar a tradução no `editor`. Redimensione a janela para alternar entre `compact`, `medium` e `expanded`. Na captura, o layout expandido exibe a tabela ao lado do editor.

[tbx_demo.oal](https://github.com/Samwns/Obsidian-Fault-Script/blob/main/ofs/examples/oal/tbx_demo.oal) · [tbx_demo.ofs](https://github.com/Samwns/Obsidian-Fault-Script/blob/main/ofs/examples/oal/tbx_demo.ofs)

```sh
ofs run ofs/examples/oal/tbx_demo.oal
```

![TBX Translator com menu, tabela de traduções à esquerda e editor à direita](assets/oal/tbx-translator.png)

Para salvar uma prévia do editor em PPM, use `ofs ui ofs/examples/oal/tbx_demo.oal -o tbx.ppm`.

### Teste mínimo com `main.ofs`

No exemplo `inicio`, o programa carrega `app.oal` com `attach {F:app.oal}` e chama `oal.abrir()` dentro de `core main()`. Clique em **Confirmar** para trocar de tela e em **Sair** para fechar a janela.

```sh
ofs run ofs/examples/oal/inicio/main.ofs
```
