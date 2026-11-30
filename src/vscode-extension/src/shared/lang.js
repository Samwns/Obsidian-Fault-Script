// Listas de linguagem compartilhadas: extensao (src/extension.js) e servidor LSP (src/lsp/server.js).
// Dados puros, sem dependencia do VS Code.

const KEYWORDS = [
  'core', 'vein', 'forge', 'fog', 'const', 'basalt', 'bast', 'monolith', 'habit', 'impl', 'inlay', 'namespace', 'grotto', 'strata', 'extern', 'rift',
  'if', 'else', 'while', 'cycle', 'mine', 'match', 'assay', 'case', 'default',
  'return', 'break', 'shatter', 'continue', 'erode', 'throw', 'quake', 'tremor', 'seismic', 'catch', 'plume',
  'anchor', 'seal', 'fracture', 'abyss', 'bedrock', 'tectonic', 'quartz', 'attach',
  'intent', 'layout',
  'bind', 'abi', 'echo', 'in', 'shard',
  'u8', 'u16', 'u32', 'u64', 'i8', 'i16', 'i32', 'i64', 'f32', 'f64',
  'true', 'false', 'null', 'as'
];

const TYPES = ['stone', 'crystal', 'obsidian', 'bool', 'void', 'Array', 'Map', 'u8', 'u16', 'u32', 'u64', 'i8', 'i16', 'i32', 'i64', 'f32', 'f64',
  'ingot', 'flux', 'molten', 'glyph', 'rune', 'dull', 'Conduit', 'Clasp'];

const MODULES = [
  'core', 'math', 'string', 'io', 'oes', 'ofshtml', 'odl', 'webserver', 'webui', 'bedrock', 'bedrock-packet',
  'terminal-colors', 'memory-modes', 'rift', 'canvas', 'window', 'test-lib',
  'fs', 'net', 'net-windows', 'http', 'oll', 'oll-x11', 'ui', 'raster', 'ttf', 'x11win', 'icons', 'hashmap', 'strbuf',
  'android', 'android-http', 'android-input', 'android-webview', 'audio-android', 'audio-desktop', 'avi',
  'oal-android', 'oal-runtime', 'oal-x11', 'png', 'sha256', 'tls', 'tls-windows', 'wav', 'zip',
  'magma', 'mpeg4v', 'sort', 'vecmath', 'gpu', 'gpu_gles', 'gpu_vulkan', 'gpu3d', 'gpu3d_gles',
  'wlwin', 'ofswin', 'cocoa-macos', 'oll-macos', 'oal-macos', 'json', 'textmap', 'map', 'process', 'process-windows', 'sqlite', 'desktop', 'desktop-windows',
  'sieve', 'utf8', 'chrono', 'random', 'conduit', 'xenolith'
];

// Descricao curta (pt) dos modulos que aparecem no autocompletar de `attach {..}`.
const MODULE_DOCS = {
  'magma': 'carrega e roda mods OFS compilados com o programa em execucao',
  'mpeg4v': 'decodificador de video MPEG-4 Part 2 (Simple/Advanced Simple)',
  'sort': 'ordenacao estavel O(n log n) e busca binaria',
  'vecmath': 'vetores (v3/v4) e matrizes 4x4 em coluna-maior',
  'gpu': 'desenho acelerado por GPU com API neutra (gles ou vulkan)',
  'gpu_gles': 'backend OpenGL ES 3 + EGL do modulo gpu',
  'gpu_vulkan': 'backend Vulkan 1.0 do modulo gpu',
  'gpu3d': 'malhas, camera e luz 3D sobre o modulo gpu',
  'gpu3d_gles': 'backend 3D sobre OpenGL ES 3',
  'wlwin': 'janela nativa Wayland (xdg-shell, xkbcommon)',
  'ofswin': 'seletor de janela: X11, Wayland ou cocoa (macOS)',
  'cocoa-macos': 'janela nativa do macOS (AppKit por dlopen/dlsym, sem -framework)',
  'oll-macos': 'IDE OLL no macOS (usa oll_x11 com a janela cocoa)',
  'oal-macos': 'backend desktop da OAL no macOS (janela cocoa, fontes do macOS)',
  'json': 'leitura e escrita de JSON',
  'tls': 'conexoes TLS/HTTPS com OpenSSL via dlopen',
  'textmap': 'mapa de texto chave/valor',
  'map': 'mapa generico Map<K, V> tipado em compilacao',
  'process': 'subprocessos, pipes, argumentos e variaveis de ambiente (POSIX)',
  'process-windows': 'subprocessos, pipes e ambiente (Win32)',
  'tls-windows': 'conexoes TLS/HTTPS via Win32 SChannel (secur32)',
  'sqlite': 'banco SQLite 3 via libsqlite3.so.0',
  'desktop': 'area de transferencia, dialogos de arquivo, notificacoes e URLs (Linux)',
  'desktop-windows': 'area de transferencia, dialogos e shell (Win32)',
  'sieve': 'crivo de Eratostenes e primos',
  'xenolith': 'memoria, texto e alocador nativos em OFS (xen_memcpy, xen_strlen, xen_alloc...)',
  'utf8': 'codificacao e decodificacao UTF-8',
  'chrono': 'data e hora',
  'random': 'numeros pseudoaleatorios',
  'conduit': 'canal entre plumes (conduit.new<T>) e trava (clasp.new()), com plume, join, atomicos',
  'http': 'cliente HTTP/1.1 e HTTPS: request, fetch, DNS IPv4/IPv6, chunked e redirecionamentos',
  'zip': 'ler e criar .zip (deflate LZ77 com Huffman fixo), com extração em blocos'
};

const BUILTINS = [
  'echo', 'ofs_stone_to_obsidian', 'ofs_crystal_to_obsidian', 'ofs_read_line',
  'ofs_str_len', 'ofs_str_char_at', 'ofs_str_substr', 'ofs_str_eq', 'ofs_str_contains',
  'ofs_str_upper', 'ofs_str_lower', 'ofs_pow', 'ofs_sqrt'
];

const LOW_LEVEL_INTRINSICS = [
  'fault_count', 'fault_lead', 'fault_trail', 'fault_swap',
  'fault_spin_left', 'fault_spin_right', 'fault_step',
  'fault_cut', 'fault_patch', 'fault_weave',
  'fault_fence', 'fault_prefetch', 'fault_trap',
  'fault_unreachable', 'fault_memcpy', 'fault_memset', 'fault_vload', 'fault_vstore', 'fault_addr', 'fault_call',
  'fault_atomic_load', 'fault_atomic_store', 'fault_atomic_add', 'fault_atomic_cas'
];

const STDLIB_COMPLETIONS = [
  'abs', 'max', 'min', 'clamp', 'is_even', 'is_odd', 'factorial', 'fibonacci',
  'square', 'cube', 'sum_range', 'is_prime',
  'repeat_str', 'starts_with_char', 'is_empty',
  'prompt', 'print_separator', 'print_header',
  'status_text', 'http_response', 'not_found_response', 'error_response',
  'serve_once', 'serve_forever', 'serve_html_once', 'serve_html_forever',
  'webui.page', 'webui.nav', 'webui.hero', 'webui.button', 'webui.panel',
  'webui.grid', 'webui.card', 'webui.stack', 'webui.serve',
  'echo_red', 'echo_green', 'echo_yellow', 'echo_blue', 'echo_purple', 'echo_cyan',
  'explain_memory_modes', 'memory_mode_mid_name',
  'rift_text_size', 'rift_line', 'rift_banner', 'rift_report_line',
  'bedrock_cell_new', 'bedrock_cell_read', 'bedrock_cell_write', 'bedrock_cell_add',
  'bedrock_cell_sub', 'bedrock_cell_drop', 'bedrock_region_new', 'bedrock_region_at',
  'bedrock_region_read', 'bedrock_region_write', 'bedrock_region_drop',
  'bedrock_prefetch', 'bedrock_field_cut', 'bedrock_field_patch',
  'bedrock_lane8_get', 'bedrock_lane8_set', 'bedrock_lane16_le_get', 'bedrock_lane16_be_get',
  'bedrock_packet_store', 'bedrock_packet_header', 'bedrock_packet_payload',
  'bedrock_packet_opcode', 'bedrock_packet_lane', 'bedrock_packet_opcode_be16',
  'canvas.create', 'canvas.destroy', 'canvas.clear', 'canvas.set_pixel',
  'canvas.get_pixel', 'canvas.fill_rect', 'canvas.present',
  'window.create', 'window.destroy', 'window.poll', 'window.is_open',
  'window.width', 'window.height', 'window.set_title',
  'input.mouse_x', 'input.mouse_y', 'input.is_down', 'input.key',
  'ofs_str_char_at_known',
  'raster.begin', 'raster.move_to', 'raster.line_to', 'raster.quad_to', 'raster.cubic_to',
  'raster.close', 'raster.fill', 'raster.fill_round_rect', 'raster.fill_circle',
  'raster.stroke_line', 'raster.stroke_round_rect', 'raster.add_round_rect', 'raster.add_circle',
  'raster.add_capsule', 'raster.add_arc_stroke',
  'ttf.load', 'ttf.draw', 'ttf.width', 'ttf.ascent', 'ttf.descent', 'ttf.line_height',
  'ttf.ellipsize', 'ttf.draw_centered', 'ttf.glyph_index',
  'x11win.open', 'x11win.close', 'x11win.is_open', 'x11win.present', 'x11win.poll',
  'x11win.width', 'x11win.height', 'x11win.set_title', 'x11win.set_cursor', 'x11win.set_icon',
  'x11win.now_ms', 'x11win.sleep_ms', 'x11win.mouse_x', 'x11win.mouse_y',
  'icons.draw', 'icons.draw_centered',
  'strbuf.create', 'strbuf.append', 'strbuf.append_char', 'strbuf.append_int',
  'strbuf.to_obsidian', 'strbuf.length', 'strbuf.clear', 'strbuf.release',
  'hashmap.new', 'hashmap.set', 'hashmap.get', 'hashmap.has', 'hashmap.count', 'hashmap.clear'
];

const HOVER_DOCS = {
  core: {
    description: 'Ponto de entrada do programa.',
    context: 'Todo programa executável tem um `core main()`; a execução começa nele.',
    example: 'core main() {\n    echo("hello")\n}'
  },
  vein: {
    description: 'Declara uma função.',
    context: 'Parâmetros levam tipo (`nome: tipo`) e o retorno vem após `->`. Também aparece em `extern vein` e `rift vein`, sem corpo.',
    example: 'vein add(a: stone, b: stone) -> stone {\n    return a + b\n}'
  },
  forge: {
    description: 'Declara uma variável (tipada ou com tipo inferido).',
    context: 'Use para variáveis locais ou globais mutáveis.',
    example: 'forge x: stone = 10\nforge y = 20'
  },
  const: {
    description: 'Declara uma variável imutável.',
    context: 'Use para valores que não devem mudar durante a execução.',
    example: 'const max: stone = 100'
  },
  monolith: {
    description: 'Declara uma estrutura (tipo composto) com campos nomeados.',
    context: 'Os métodos entram em um bloco `impl`. Campos são acessados com `.`.',
    example: 'monolith Rect {\n    w: stone\n    h: stone\n}\n\ncore main() {\n    forge r: Rect\n    r.w = 3\n    echo(r.w)\n}'
  },
  strata: {
    description: 'Declara uma enumeração de variantes.',
    context: 'Use junto com `?` para propagar falhas: as variantes `Crack` e `Barren` contam como falha.',
    example: 'strata Status { Idle, Running, Failed }'
  },
  impl: {
    description: 'Declara os métodos de um monolith ou de um habit.',
    context: 'O primeiro parâmetro `self` dá acesso aos campos; para interfaces, use `impl Habit for Tipo`.',
    example: 'monolith Rect {\n    w: stone\n    h: stone\n}\n\nimpl Rect {\n    vein area(self: Rect) -> stone {\n        return self.w * self.h\n    }\n}\n\ncore main() {\n    forge r: Rect\n    r.w = 3\n    r.h = 4\n    echo(r.area())\n}'
  },
  habit: {
    description: 'Declara uma interface de métodos implementável via `impl Habit for Tipo`.',
    context: 'Suporta despacho dinâmico (`{dados, vtable}` em variáveis/arrays `Habit`) e estático em genéricos `<T: Habit>`.',
    example: 'habit Forma {\n    vein area(self) -> stone;\n}\n\nimpl Forma for Rect {\n    vein area(self) -> stone { return self.w * self.h }\n}'
  },
  namespace: {
    description: 'Agrupa símbolos em um escopo nomeado.',
    context: 'Use para organizar APIs e evitar colisão de nomes; acesse com `nome.simbolo`.',
    example: 'namespace mathx {\n    vein square(x: stone) -> stone {\n        return x * x\n    }\n}\n\ncore main() {\n    echo(mathx.square(5))\n}'
  },
  if: {
    description: 'Execução condicional.',
    context: 'A condição vai entre parênteses; `else if` encadeia ramos.',
    example: 'if (x > 0) {\n    echo("positivo")\n} else if (x == 0) {\n    echo("zero")\n} else {\n    echo("negativo")\n}'
  },
  else: {
    description: 'Ramo alternativo de um `if`.',
    context: 'Pode ser seguido de outro `if` (`else if`) ou de um bloco.',
    example: 'if (x > 0) {\n    echo("sim")\n} else {\n    echo("nao")\n}'
  },
  cycle: {
    description: 'Laço: forma de 3 partes ou por coleção (`item in lista`).',
    context: '`mine` é o sinônimo temático de `cycle`. Use `shatter`/`break` para sair e `erode`/`continue` para pular a iteração.',
    example: 'forge nums: Array<stone> = [1, 2, 3]\ncycle (n in nums) {\n    echo(n)\n}\ncycle (forge i = 0; i < 3; i++) {\n    echo(i)\n}'
  },
  mine: {
    description: 'Laço por coleção: `mine (item in lista)` (nome temático de `cycle`).',
    context: 'Só aceita a forma `item in iteravel`; para o laço de 3 partes use `cycle`.',
    example: 'forge nums: Array<stone> = [1, 2, 3]\nmine (n in nums) {\n    echo(n)\n}'
  },
  while: {
    description: 'Laço controlado por condição.',
    context: 'Use quando o número de repetições depende de estado dinâmico.',
    example: 'forge x = 3\nwhile (x > 0) {\n    x -= 1\n}'
  },
  break: {
    description: 'Sai do laço atual (`cycle`, `mine` ou `while`).',
    context: '`shatter` é o sinônimo temático.',
    example: 'cycle (forge i = 0; i < 10; i++) {\n    if (i == 3) { break }\n    echo(i)\n}'
  },
  shatter: {
    description: 'Sai do laço atual; sinônimo de `break`.',
    context: 'Roda os blocos `seal`/`anchor` pendentes antes de sair.',
    example: 'cycle (forge i = 0; i < 10; i++) {\n    if (i == 3) { shatter }\n    echo(i)\n}'
  },
  continue: {
    description: 'Pula para a próxima iteração do laço.',
    context: '`erode` é o sinônimo temático.',
    example: 'cycle (forge i = 0; i < 5; i++) {\n    if (i == 2) { continue }\n    echo(i)\n}'
  },
  erode: {
    description: 'Pula para a próxima iteração do laço; sinônimo de `continue`.',
    context: 'Roda os blocos `seal`/`anchor` pendentes do corpo antes de continuar.',
    example: 'cycle (forge i = 0; i < 5; i++) {\n    if (i == 2) { erode }\n    echo(i)\n}'
  },
  return: {
    description: 'Encerra a função, opcionalmente devolvendo um valor.',
    context: 'Os blocos `seal`/`anchor` pendentes rodam antes de sair.',
    example: 'vein double(n: stone) -> stone {\n    return n * 2\n}'
  },
  match: {
    description: 'Casamento de padrão: compara o valor com cada caso usando `==`.',
    context: 'Cada braço é `valor => { ... }`; `_` é o caso padrão. `assay` é o sinônimo temático.',
    example: 'forge code = 200\nmatch (code) {\n    200 => { echo("ok") }\n    404 => { echo("nao encontrado") }\n    _ => { echo("outro") }\n}'
  },
  assay: {
    description: 'Casamento de padrão; sinônimo de `match`.',
    context: 'Mesma sintaxe: braços `valor => { ... }` e `_` como caso padrão.',
    example: 'forge code = 404\nassay (code) {\n    200 => { echo("ok") }\n    _ => { echo("outro") }\n}'
  },
  tremor: {
    description: 'Bloco de tratamento de erro, usado com `catch`.',
    context: 'Um `throw`/`quake` no texto do bloco (inclusive em laços e blocos aninhados) chega ao `catch (e)` com a mensagem em `e` (`obsidian`). Sem `catch`, o erro é descartado. Um erro de outra vein chamada dentro do bloco não é capturado: encerra o programa.',
    example: 'tremor {\n    throw "boom"\n} catch (e: obsidian) {\n    echo(e)\n}'
  },
  seismic: {
    description: 'Bloco de tratamento de erro (sinônimo temático de `tremor`), usado com `catch`.',
    context: 'A zona sísmica: o `quake`/`throw` no texto do bloco cai no `catch (e: obsidian)`. `tremor` continua valendo.',
    example: 'seismic {\n    quake "falhou";\n} catch (e: obsidian) {\n    echo(e);\n}'
  },
  catch: {
    description: 'Tratador de um bloco `tremor`.',
    context: 'Recebe a mensagem do `throw` numa variável `obsidian` (o tipo anotado é opcional). Só roda se houve `throw` no bloco.',
    example: 'tremor {\n    throw "falhou"\n} catch (e: obsidian) {\n    echo(e)\n}'
  },
  throw: {
    description: 'Lança um erro com uma mensagem.',
    context: 'Dentro de um `tremor` da mesma vein, sai dos blocos (rodando os `seal`/`anchor` deles) e cai no `catch`. Fora de `tremor`, ou vindo de outra vein chamada dentro dele, mostra a mensagem e encerra com código 1. Não é permitido dentro de `seal`/`anchor` (E0042).',
    example: 'throw "valor invalido"'
  },
  anchor: {
    description: 'Registra uma ação que roda quando o escopo atual termina (defer).',
    context: 'Roda em qualquer saída (fim do bloco, `return`, `break`/`continue`, `?`), em ordem inversa de registro. `return`, `break`, `continue` e `throw` dentro dele dão erro E0042. `seal` é o mesmo recurso.',
    example: 'vein run() -> stone {\n    anchor { echo("fim") }\n    echo("trabalhando")\n    return 0\n}'
  },
  seal: {
    description: 'Sinônimo de `anchor`: sela o recurso ao sair do escopo (defer).',
    context: 'Aceita um bloco ou um comando só. Várias ações rodam em ordem inversa. `return`/`break`/`continue`/`throw` dentro dele dão erro E0042.',
    example: 'vein run() -> stone {\n    seal { echo("fechado") }\n    echo("usando o recurso")\n    return 0\n}'
  },
  fog: {
    description: 'Abreviação de `forge`: declara uma variável.',
    context: 'Funciona igual ao `forge`; os dois podem ser usados no mesmo arquivo.',
    example: 'fog nome: obsidian = ""'
  },
  basalt: {
    description: 'Declara uma constante (sinônimo temático de `const`).',
    context: 'Lava que endureceu: o valor não muda depois de criado. `bast` é a forma curta; `const` continua valendo.',
    example: 'basalt max: stone = 100'
  },
  bast: {
    description: 'Forma curta de `basalt` (constante).',
    context: 'Igual a `basalt` e a `const`.',
    example: 'bast PI = 3.14'
  },
  grotto: {
    description: 'Sinônimo temático de `namespace`: agrupa funções.',
    context: 'A gruta onde se guardam as veias. O acesso continua com ponto: `nome.funcao()`.',
    example: 'grotto mathx {\n    vein square(x: stone) -> stone { return x * x }\n}'
  },
  inlay: {
    description: 'Sinônimo temático de `impl`: incrusta métodos num `monolith`.',
    context: 'Funciona igual ao `impl`.',
    example: 'inlay Ponto {\n    vein soma(self: Ponto) -> stone { return self.x + self.y }\n}'
  },
  quake: {
    description: 'Sinônimo temático de `throw`: lança um erro.',
    context: 'O terremoto que o `tremor` captura no `catch` (no texto da mesma vein). Mesmas regras do `throw` (não vale dentro de `seal`/`anchor`, E0042).',
    example: 'tremor {\n    quake "falhou"\n} catch (e: obsidian) {\n    echo(e)\n}'
  },
  attach: {
    description: 'Anexa um módulo OFS (stdlib, pacote instalado ou arquivo).',
    context: '`attach {nome}` procura na stdlib e em `OFS_LIB_PATH`; `attach {F:caminho.ofs}` anexa um arquivo.',
    example: 'attach {strbuf}\n// ou um arquivo específico:\n// attach {F:helpers.ofs}'
  },
  xenolith: {
    description: 'Consome um cabeçalho C (`attach {xenolith:stdio.h}`): o clang lê o .h e o compilador gera `extern vein` e `const`, sem `extern` escrito à mão.',
    context: 'Só entram as declarações que o programa usa. Cache em `~/.cache/ofs/xenolith` (`OFS_XENOLITH_CACHE`); `OFS_XENOLITH_CLANG` escolhe o clang; `{xenolith:./minha.h}` é relativo ao arquivo. `{xenolith:c:lib.c}` traduz um arquivo C para OFS na hora da compilação (mesmo cache); `ofs translate arq.c` gera o `.ofs` para revisar.',
    example: '#attach {xenolith:stdio.h}\n#attach {xenolith:string.h}\n\ncore main() {\n    puts("ola")\n    echo(strlen("abc"))\n}\n\n// ou um .c inteiro, traduzido na hora:\n// attach {xenolith:c:lib.c}'
  },
  extern: {
    description: 'Declara, sem corpo, um símbolo nativo externo (libc, libm, X11, JNI do Android).',
    context: 'É uma fronteira de chamada: o símbolo é resolvido no link e chamado pela convenção de chamada do sistema (ABI C). Não existe corpo OFS para ele. `rift vein` é a forma temática e aceita `bind` e `abi`.',
    example: 'extern vein puts(s: obsidian) -> stone\n\ncore main() {\n    puts("ola")\n}'
  },
  rift: {
    description: 'Declara, sem corpo, um símbolo nativo externo (fronteira de chamada), como `extern`.',
    context: 'Aceita `bind "simbolo"` para ligar outro nome ao símbolo nativo e `abi c` para indicar a convenção de chamada do sistema. Use para libc, libm, X11 e JNI.',
    example: 'rift vein text_size(s: obsidian) -> stone bind "strlen" abi c\n\ncore main() {\n    echo(text_size("fault"))\n}'
  },
  abi: {
    description: 'Metadado de `rift vein`/`extern vein`: convenção de chamada do símbolo nativo.',
    context: 'Aparece depois do tipo de retorno (e de `bind`, se houver). `c` indica a convenção de chamada do sistema (ABI C).',
    example: 'rift vein text_size(s: obsidian) -> stone bind "strlen" abi c'
  },
  bind: {
    description: 'Metadado de `rift vein`/`extern vein`: nome do símbolo nativo.',
    context: 'Liga um nome OFS a um símbolo nativo com outro nome.',
    example: 'rift vein text_size(s: obsidian) -> stone bind "strlen" abi c'
  },
  as: {
    description: 'Conversão explícita de tipo.',
    context: 'Entre inteiros (trunca/estende), `stone`↔`crystal`, ponteiros e `stone`.',
    example: 'forge x = 7\nforge y: crystal = x as crystal'
  },
  in: {
    description: 'Separa o item da coleção em `cycle`/`mine`.',
    context: 'Use em `cycle (item in lista)`.',
    example: 'forge nums: Array<stone> = [1, 2]\ncycle (n in nums) {\n    echo(n)\n}'
  },
  echo: {
    description: 'Imprime um valor seguido de quebra de linha.',
    context: 'Aceita `stone`, `crystal`, `obsidian` e `bool`.',
    example: 'echo("Hello, World!")\necho(42)\necho(3.14)'
  },
  shard: {
    description: 'Declara uma variável ponteiro tipada.',
    context: 'Ponteiros só existem dentro de `fracture`, `bedrock` ou `abyss`.',
    example: 'forge x = 1\nfracture {\n    shard p: *stone = &x\n    *p = *p + 1\n}\necho(x)'
  },
  fracture: {
    description: 'Bloco para código de baixo nível com ponteiros (`&x`, `*p`, `shard`).',
    context: 'Hoje é um bloco comum que marca a região de baixo nível; os intrínsecos `fault_*` e ponteiros só valem dentro de `fracture`, `bedrock` ou `abyss`.',
    example: 'forge x = 1\nfracture {\n    shard p: *stone = &x\n    *p = 42\n}\necho(x)'
  },
  abyss: {
    description: 'Bloco de baixo nível sem rede de proteção (ponteiros e `fault_*`).',
    context: 'Libera tudo de baixo nível (inclusive `fault_call`, `fault_addr`, `quartz`); dentro de um `bedrock`, o que escapa da arena deixa de ser erro (risco do programador). Prefira `fracture` ou `bedrock` quando possível.',
    example: 'forge x = 1\nabyss {\n    shard p: *stone = &x\n    *p = 7\n}'
  },
  bedrock: {
    description: 'Bloco de baixo nível tipado (ponteiros e intrínsecos `fault_*`) e, quando aloca, arena (A5.3).',
    context: 'O que o próprio bloco aloca (texto, `[...]`, `monolith`, `ofs_alloc`) sai de uma vez na saída do bloco, em qualquer saída. Texto que sai do bloco é copiado; `Array`/`monolith`/ponteiro que escapa é `[ERRO DE ARENA]` (dentro de `abyss` vale). Veins chamadas de dentro alocam no heap normal. Também é o nome da biblioteca `attach {bedrock}` (células e regiões).',
    example: 'while (i < n) {\n    bedrock {\n        forge s = "k" + ofs_stone_to_obsidian(i)\n        forge buf: *stone = ofs_alloc(1024)\n        ultimo = s   // texto sai copiado\n    }               // a arena sai aqui\n    i++\n}'
  },
  geode: {
    description: 'Vein sem nome que captura por valor as variáveis de fora (closure): `geode (x: T) -> R { ... }`.',
    context: 'O valor tem o tipo `vein(T) -> R`: guarda, passa, devolve e chama como qualquer valor de vein. A captura é copiada quando o geode nasce (texto e números; `Array`/`monolith` são o mesmo objeto, como argumento). Atribuir a uma captura dentro do geode é `[ERRO DE GEODE]`. Sem captura vai para o C como callback; com captura não.',
    example: 'vein somador(base: stone) -> vein(stone) -> stone {\n    return geode (x: stone) -> stone { return x + base }\n}\n\ncore main() {\n    forge s7 = somador(7)\n    echo(s7(1))   // 8\n}'
  },
  tectonic: {
    description: 'Prefixo opcional de um bloco de baixo nível: `tectonic fracture|abyss|bedrock { ... }`.',
    context: 'O compilador aceita as três formas como blocos equivalentes.',
    example: 'tectonic bedrock {\n    fault_fence()\n}'
  },
  layout: {
    description: 'Palavra reservada; o suporte a `monolith ... layout` ainda não existe.',
    context: 'Todo `monolith` usa o layout nativo. Evite usar `layout` como nome.',
    example: 'monolith Header {\n    tag: stone\n    flags: stone\n}'
  },
  intent: {
    description: 'Palavra reservada; a anotação `intent` ainda não é aceita pelo parser.',
    context: 'Evite usar `intent` como nome.',
    example: 'vein square(x: stone) -> stone {\n    return x * x\n}'
  },
  strbuf: {
    description: 'Biblioteca de buffer de texto que cresce (`attach {strbuf}`).',
    context: 'Anexar é O(1) amortizado. API: `create`, `append`, `append_char`, `append_int`, `to_obsidian` (cópia), `length`, `clear`, `release`.',
    example: 'attach {strbuf}\n\ncore main() {\n    forge b: StrBuf = strbuf.create(64)\n    strbuf.append(b, "total: ")\n    strbuf.append_int(b, 42)\n    echo(strbuf.to_obsidian(b))\n    strbuf.release(b)\n}'
  },
  fault_count: {
    description: 'Intrínseco: contagem de bits 1 (popcount), em 64 bits.',
    context: 'Dentro de `bedrock`, `fracture` ou `abyss`. `fault_count(-1)` vale 64.',
    example: 'bedrock {\n    echo(fault_count(0xF0F0))\n}'
  },
  fault_lead: {
    description: 'Intrínseco: conta zeros à esquerda (64 bits).',
    context: 'Dentro de `bedrock`, `fracture` ou `abyss`. `fault_lead(0)` vale 64.',
    example: 'bedrock {\n    echo(fault_lead(1))\n}'
  },
  fault_trail: {
    description: 'Intrínseco: conta zeros à direita (64 bits).',
    context: 'Dentro de `bedrock`, `fracture` ou `abyss`. `fault_trail(0)` vale 64.',
    example: 'bedrock {\n    echo(fault_trail(8))\n}'
  },
  fault_spin_left: {
    description: 'Intrínseco: rotação de bits para a esquerda (64 bits).',
    context: 'A distância é tomada módulo 64.',
    example: 'bedrock {\n    echo(fault_spin_left(1, 3))\n}'
  },
  fault_spin_right: {
    description: 'Intrínseco: rotação de bits para a direita (64 bits).',
    context: 'A distância é tomada módulo 64.',
    example: 'bedrock {\n    echo(fault_spin_right(8, 3))\n}'
  },
  fault_weave: {
    description: 'Intrínseco: mistura bits de dois valores conforme uma máscara.',
    context: '`fault_weave(mask, left, right)` = `(left & mask) | (right & ~mask)`.',
    example: 'bedrock {\n    echo(fault_weave(0xFF00, 0xAAAA, 0x5555))\n}'
  },
  fault_swap: {
    description: 'Intrínseco: inverte a ordem dos bytes (byte swap, 64 bits).',
    context: 'Dentro de `bedrock`, `fracture` ou `abyss`.',
    example: 'bedrock {\n    echo(fault_swap(0x0102))\n}'
  },
  fault_cut: {
    description: 'Intrínseco: extrai um campo de bits.',
    context: '`fault_cut(valor, deslocamento, largura)`. Útil em cabeçalhos e layouts compactados.',
    example: 'bedrock {\n    forge opcode: stone = fault_cut(0xAB00, 8, 8)\n    echo(opcode)\n}'
  },
  fault_patch: {
    description: 'Intrínseco: substitui um campo de bits.',
    context: '`fault_patch(base, deslocamento, largura, novo)` devolve a base com o campo trocado.',
    example: 'bedrock {\n    forge patched: stone = fault_patch(0, 8, 8, 0x2A)\n    echo(patched)\n}'
  },
  plume: {
    description: 'Cria uma thread (pthread) que roda o geode sem parâmetros e sem retorno. Devolve o handle; `t.join()` espera a thread e relança o `throw` dela. No `ofs run`, a plume roda inteira no `join()`.',
    context: 'Use com `conduit` e `clasp` para trocar dados e proteger estado compartilhado. A captura é por valor.',
    example: 'forge t = plume(geode () -> void {\n    echo("filho")\n})\nt.join()'
  },
  fault_atomic_load: {
    description: 'Intrínseco: lê 64 bits de forma atômica (`load atomic`, seq_cst).',
    context: 'Mesmas regras de `fracture` do `*p`. No interpretador, uma leitura comum.',
    example: 'fracture {\n    forge c: *stone = ofs_alloc(8)\n    echo(fault_atomic_load(c))\n}'
  },
  fault_atomic_store: {
    description: 'Intrínseco: grava 64 bits de forma atômica (`store atomic`, seq_cst).',
    context: 'Mesmas regras de `fracture` do `*p`.',
    example: 'fracture {\n    fault_atomic_store(c, 5)\n}'
  },
  fault_atomic_add: {
    description: 'Intrínseco: soma atômica (`atomicrmw add`); devolve o valor anterior.',
    context: 'Mesmas regras de `fracture` do `*p`.',
    example: 'fracture {\n    echo(fault_atomic_add(c, 3))\n}'
  },
  fault_atomic_cas: {
    description: 'Intrínseco: troca atômica por comparação (`cmpxchg`); devolve `true` se trocou.',
    context: 'Mesmas regras de `fracture` do `*p`.',
    example: 'fracture {\n    echo(fault_atomic_cas(c, 8, 10))\n}'
  },
  fault_memcpy: {
    description: 'Intrínseco: copia `len` bytes de `src` para `dst` (`llvm.memcpy`).',
    context: '`dst` e `src` são ponteiros.',
    example: 'forge a = 5\nforge b = 0\nbedrock {\n    shard pa: *stone = &a\n    shard pb: *stone = &b\n    fault_memcpy(pb, pa, 8)\n}\necho(b)'
  },
  fault_vload: {
    description: 'Intrínseco: lê `*p` de forma **volátil** (`load volatile`). O otimizador não funde nem elimina a leitura.',
    context: 'Para registradores de hardware (MMIO). Mesmas regras de bloco e de tipo do `*p` (`fracture`/`bedrock`/`abyss`); no interpretador, igual a `*p`.',
    example: 'fracture {\n    forge reg: *u32 = 0xFEE00030 as *u32\n    forge versao = fault_vload(reg)\n}'
  },
  fault_vstore: {
    description: 'Intrínseco: grava `*p = v` de forma **volátil** (`store volatile`). O otimizador não funde nem elimina a escrita.',
    context: 'Para registradores de hardware (MMIO). Mesmas regras de bloco e de tipo do `*p = v`; no interpretador, igual a `*p = v`.',
    example: 'fracture {\n    forge reg: *u32 = 0xFEE000B0 as *u32\n    fault_vstore(reg, 0 as u32)\n}'
  },
  fault_memset: {
    description: 'Intrínseco: preenche `len` bytes de `dst` com o byte `val` (`llvm.memset`).',
    context: '`dst` é um ponteiro.',
    example: 'forge a = 5\nbedrock {\n    shard pa: *stone = &a\n    fault_memset(pa, 0, 8)\n}\necho(a)'
  },
  fault_unreachable: {
    description: 'Intrínseco: marca o caminho como inalcançável.',
    context: 'Gera `trap` + `unreachable`; se executado, encerra o processo com SIGILL.',
    example: 'bedrock {\n    if (1 > 2) { fault_unreachable() }\n}'
  },
  fault_trap: {
    description: 'Intrínseco: encerra o processo com uma trap de máquina (SIGILL).',
    context: 'Use para abortar em estado impossível.',
    example: 'bedrock {\n    if (1 > 2) { fault_trap() }\n}'
  },
  fault_fence: {
    description: 'Intrínseco: barreira de memória.',
    context: 'No interpretador (`ofs run`) não faz nada.',
    example: 'bedrock {\n    fault_fence()\n}'
  },
  fault_prefetch: {
    description: 'Intrínseco: dica de pré-busca (prefetch) do alvo de um ponteiro.',
    context: 'No interpretador (`ofs run`) não faz nada.',
    example: 'forge x = 1\nbedrock {\n    shard p: *stone = &x\n    fault_prefetch(p)\n}'
  },
  fault_addr: {
    description: 'Intrínseco: endereço de uma `vein` como `stone`.',
    context: 'Aceita veins do módulo e `extern`/`rift vein`. Só dentro de uma vein. Combine com `fault_call` ou passe a símbolos nativos que esperam callbacks.',
    example: 'vein inc(n: stone) -> stone {\n    return n + 1\n}\n\ncore main() {\n    bedrock {\n        forge f: stone = fault_addr(inc)\n        echo(fault_call(f, 41))\n    }\n}'
  },
  fault_call: {
    description: 'Intrínseco: chamada indireta por endereço (`fault_call(endereco, args...)`).',
    context: 'Segue a convenção de chamada do sistema (ABI C): argumentos inteiros, ponteiros e `obsidian`; o retorno é lido como `stone`.',
    example: 'vein inc(n: stone) -> stone {\n    return n + 1\n}\n\ncore main() {\n    bedrock {\n        echo(fault_call(fault_addr(inc), 41))\n    }\n}'
  },
  fault_step: {
    description: 'Intrínseco: avança um ponteiro tipado por N elementos.',
    context: 'Soma `N * tamanho do tipo apontado`, como aritmética de ponteiros.',
    example: 'forge x = 1\nbedrock {\n    shard p: *stone = &x\n    shard q: *stone = fault_step(p, 0)\n    echo(*q)\n}'
  },
  mineral: {
    description: 'Tipo com regra (A5.1): `mineral Nome = Base grain regra`.',
    context: 'É compatível com o tipo base: base → mineral confere a `grain` (forge, atribuição, parâmetro, retorno); mineral → base é livre. Literal que viola a regra é `[ERRO DE CONTRATO]` na compilação.',
    example: 'mineral UserId = stone grain value > 0\nmineral Email = obsidian grain contains("@")'
  },
  grain: {
    description: 'Regra de um `mineral`; `value` é o valor conferido.',
    context: 'Várias `grain` podem ser somadas. Forma curta: uma chamada sem `value` recebe `value` como 1º argumento (`contains("@")` = `ofs_str_contains(value, "@")`).',
    example: 'mineral Nota = stone grain value >= 0 grain value <= 10'
  },
  bearing: {
    description: 'Pré-condição da vein (quem chama garante), conferida na entrada.',
    context: 'Violação: `ofs: [CONTRATO VIOLADO arquivo:l:c]` no stderr e código 1 (`ofs run` e `ofs build`); `ofs build --release` (OFS_CONTRACTS=0) tira a checagem. Com argumentos literais a violação é erro de compilação. `ofs assay` testa os limites.',
    example: 'vein dividir(a: stone, b: stone) -> stone\n    bearing b != 0\n{\n    return a / b\n}'
  },
  settle: {
    description: 'Pós-condição da vein, conferida em cada `return`; `result` é o valor devolvido.',
    context: 'Os parâmetros valem como na entrada. Mesma regra de execução do `bearing` (stderr + código 1; `--release` desliga).',
    example: 'vein metade(n: stone) -> stone\n    bearing n >= 0\n    settle result * 2 <= n\n{\n    return n / 2\n}'
  },
  result: {
    description: 'No `settle`: o valor que a vein devolve.',
    context: 'Só vale no `settle` (no `bearing` é `[ERRO DE CONTRATO]`); fora dos contratos é um nome comum.',
    example: 'vein dobro(x: stone) -> stone settle result == x * 2 {\n    return x + x\n}'
  },
  stratum: {
    description: 'Estrato do arquivo (Ideia 4, segurança gradual): `stratum crust`, `stratum fault` (padrão) ou `stratum abyss`, no topo do arquivo.',
    context: '`crust` = nenhum baixo nível (nem bloco `fracture`/`abyss`, nem `extern`, ponteiro ou `quartz`; `bedrock` vale só como arena): `[ERRO DE ESTRATO]`. `fault` = regra da F4 (baixo nível só em bloco) + `claim`. `abyss` = baixo nível em qualquer lugar e vale como `claim` de tudo. O `ofs check` e o `ofs doc` mostram o estrato de cada módulo.',
    example: 'stratum crust\n\nvein media(xs: Array<stone>) -> stone {\n    ...\n}'
  },
  claim: {
    description: 'Permissões que o módulo pede (A5.4), no topo do arquivo: `claim rift` (extern/rift vein), `claim abyss` (bloco abyss), `claim quartz` (assembly), `claim magma` (`magma.cast`: compilar e carregar código em execução).',
    context: 'Uso sem claim: `[AVISO DE PERMISSAO]` até 2027-03-16, depois erro; `OFS_STRICT_FAULT=1` já é `[ERRO DE PERMISSAO]`. `extern` de símbolo do runtime (`ofs_*`) não pede claim. Quem anexa o módulo vê o claim no `ofs check` e no `ofs doc`. Forma de comentário `//! claim rift` para código que compila com uma semente anterior.',
    example: 'claim rift, abyss\n\nextern vein getenv(name: obsidian) -> obsidian'
  },
  magma: {
    description: '`magma.cast` (Ideia 5, `attach {magma}`): compila e carrega um mod OFS com o programa rodando, no `ofs run` e no nativo. `magma.cast(fonte_ou_caminho)` → handle; `magma.cooled(m)`/`magma.crack(m)` (erro do compilador como valor); `magma.vent(m, "nome")` com o tipo de destino → valor de vein (assinatura conferida, `null` se não bate); `magma.veins`, `magma.release`, `magma.caprock`.',
    context: 'Quem chama `magma.cast` declara `claim magma` (sempre erro sem ele; `stratum crust` nunca). O mod é compilado pelo `ofscc` num processo à parte e vira `.so` com o clang (cache por hash do IR em `~/.cache/ofs/magma`); usa o runtime do programa (o `ofs build` liga com `--export-dynamic`). O mod não vê os globais do programa: conversa por argumentos, retornos e valores de vein.',
    example: 'attach {magma}\nclaim magma\n\ncore main() {\n    forge m = magma.cast("mods/forja.ofs")\n    if (!magma.cooled(m)) { echo(magma.crack(m)) }\n    forge forjar: vein(stone) -> stone = magma.vent(m, "forjar")\n    if (forjar != null) { echo(forjar(10)) }\n}'
  },
  caprock: {
    description: 'Teto das permissões dos módulos anexados (A5.4), só no programa principal: `caprock rift, abyss` ou `caprock crust` (nada).',
    context: 'Um módulo anexado que pede (ou usa, ou é `stratum abyss`) algo fora do caprock é `[ERRO DE PERMISSAO]`. O runtime (`stdlib/runtime`) fica fora da regra.',
    example: 'caprock rift\nattach {io}\nattach {F:plugin.ofs}'
  },
  value: {
    description: 'Na `grain` de um `mineral`: o valor conferido.',
    context: 'Fora da `grain` é um nome comum.',
    example: 'mineral Porta = stone grain value > 0 && value < 65536'
  },
  quartz: {
    description: 'Assembly inline com efeito colateral; exige `abyss`.',
    context: 'AT&T por padrão; entradas `in "r" valor`, saída `-> destino "=r"` e clobbers `melt "memory"`. `ofs run` carrega a vein como código nativo.',
    example: 'abyss {\n    quartz { "nop" }\n}'
  },
  stone: {
    description: 'Inteiro com sinal de 64 bits (o `int` do OFS).',
    context: 'Também vale com o nome temático `ingot` (o lingote que sai da forja).',
    example: 'fog vida: stone = 100;'
  },
  ingot: {
    description: 'Nome temático de `stone`: inteiro com sinal de 64 bits.',
    context: 'O lingote, a barra inteira que sai da forja (`fog`). É o mesmo tipo de `stone`; os dois nomes valem.',
    example: 'fog vida: ingot = 100;'
  },
  crystal: {
    description: 'Ponto flutuante de 64 bits (o `double` do OFS).',
    context: 'O valor lapidado e preciso. Não tem nome alternativo.',
    example: 'fog altura: crystal = 1.75;'
  },
  flux: {
    description: 'Nome temático de `f32`: ponto flutuante de 32 bits.',
    context: 'O fundente da forja, o valor que "escorre" com vírgula. Usado em FFI e em buffers; nas contas vira `crystal`.',
    example: 'fog escala: flux = 0.5 as flux;'
  },
  obsidian: {
    description: 'Texto (string UTF-8).',
    context: 'Também vale com o nome temático `rune` (a inscrição feita de `glyph`).',
    example: 'fog nome: obsidian = "Samuel";'
  },
  rune: {
    description: 'Nome temático de `obsidian`: texto (string UTF-8).',
    context: 'A runa, a inscrição feita de `glyph`. É o mesmo tipo de `obsidian`. Não é palavra reservada: uma variável pode se chamar `rune`.',
    example: 'fog nome: rune = "Samuel";'
  },
  bool: {
    description: 'Verdadeiro ou falso.',
    context: 'Também vale com o nome temático `molten` (fundido ou sólido).',
    example: 'fog vivo: bool = true;'
  },
  molten: {
    description: 'Nome temático de `bool`: verdadeiro ou falso.',
    context: 'Fundido ou sólido. É o mesmo tipo de `bool`.',
    example: 'fog vivo: molten = true;'
  },
  void: {
    description: 'Ausência de valor (retorno de uma vein que não devolve nada).',
    context: 'Também vale com o nome temático `dull` (o fosco, sem brilho: nada).',
    example: 'vein limpar() -> void { }'
  },
  dull: {
    description: 'Nome temático de `void`: ausência de valor.',
    context: 'O fosco, sem brilho: nada. É o mesmo tipo de `void`.',
    example: 'vein limpar() -> dull { }'
  },
  glyph: {
    description: 'Nome temático de `u8`: um byte sem sinal, a letra (char).',
    context: 'A letra gravada na pedra. É o mesmo tipo de `u8`. Não é palavra reservada.',
    example: 'fog letra: glyph = 65 as glyph;'
  },
  u8: {
    description: 'Inteiro sem sinal de 8 bits.',
    context: 'Use para canais de cor, bytes e buffers compactos. Também vale com o nome temático `glyph`.',
    example: 'forge r: u8 = 255'
  },
  u16: {
    description: 'Inteiro sem sinal de 16 bits.',
    context: 'Use para campos compactos maiores que um byte.',
    example: 'forge size: u16 = 1024'
  },
  u32: {
    description: 'Inteiro sem sinal de 32 bits.',
    context: 'Use para pixels RGBA e mascaras.',
    example: 'forge pixel: u32 = 0xFF0000'
  },
  u64: {
    description: 'Inteiro sem sinal de 64 bits.',
    context: 'Sem sinal de verdade, no nativo e no interpretador: `>>` é lógico, e comparação, `/`, `%` e o texto (`echo`) tratam o valor como sem sinal (`0xFFFFFFFFFFFFFFFF as u64` aparece como 18446744073709551615).',
    example: 'forge x: u64 = 0x8000000000000000 as u64\necho(x >> 60)  // 8'
  },
  i8: {
    description: 'Inteiro com sinal de 8 bits.',
    context: 'Use para dados pequenos com sinal.',
    example: 'forge delta: i8 = -1'
  },
  i64: {
    description: 'Inteiro com sinal de 64 bits (mesmo tamanho do `stone`).',
    context: 'Útil em FFI e estruturas com layout de C.',
    example: 'forge t: i64 = 0 - 1'
  },
  f32: {
    description: 'Ponto flutuante de 32 bits.',
    context: 'Usado em FFI (`float` do C) e em buffers; nas contas é convertido para `crystal`. Também vale com o nome temático `flux`.',
    example: 'forge f: f32 = 1.5 as f32'
  },
  f64: {
    description: 'Ponto flutuante de 64 bits (o mesmo que `crystal`).',
    context: 'Nome alternativo usado em FFI.',
    example: 'forge d: f64 = 2.5'
  },
  i32: {
    description: 'Inteiro com sinal de 32 bits.',
    context: 'Use para inteiros compactos com sinal.',
    example: 'forge acc: i32 = -42'
  },
  run: {
    description: 'Comando CLI para compilar e executar imediatamente.',
    context: 'Melhor para ciclo rapido de desenvolvimento e testes locais.',
    example: 'ofs run main.ofs'
  },
  build: {
    description: 'Comando CLI para gerar executavel nativo.',
    context: 'Use para distribuicao, release e execucao sem compilador no alvo.',
    example: 'ofs build main.ofs -o app'
  },
  check: {
    description: 'Comando CLI para validar tipos/semantica sem gerar binario.',
    context: 'Use em validacao rapida, CI e antes de executar build/run.',
    example: 'ofs check main.ofs'
  },
  tokens: {
    description: 'Comando CLI de debug lexico (stream de tokens).',
    context: 'Use quando precisar diagnosticar tokenizacao e lexer.',
    example: 'ofs tokens main.ofs'
  },
  ast: {
    description: 'Comando CLI de debug sintatico (arvore AST).',
    context: 'Use para investigar parsing e estrutura do codigo.',
    example: 'ofs ast main.ofs'
  },
  ir: {
    description: 'Comando CLI para emitir LLVM IR.',
    context: 'Use para debug de codegen e analise de otimizacao.',
    example: 'ofs ir main.ofs'
  },
  rift_text_size: {
    description: 'Wrapper de stdlib para tamanho de texto via rift.',
    context: 'Use `attach {rift}` para consumir fronteiras externas com API OFS.',
    example: 'attach {rift}\n\ncore main() {\n    echo(rift_text_size("fault"))\n}'
  },
  window: {
    description: 'Modulo nativo de janela e input da OFS.',
    context: 'Use `attach {window}` para criar janela, ler input e apresentar um buffer.',
    example: 'attach {window}\nwindow.create("demo", 640, 480)'
  },
  raster: {
    description: 'Rasterizador vetorial com antialiasing (100% OFS).',
    context: 'Use `attach {raster}` para caminhos, retangulos arredondados, circulos e tracos suaves sobre um Canvas.',
    example: 'attach {canvas}\nattach {raster}\n\ncore main() {\n    forge cv = canvas.create(160, 60)\n    raster.fill_round_rect(cv, 10.0, 10.0, 120.0, 40.0, 12.0, 3355494)\n}'
  },
  ttf: {
    description: 'Fontes TrueType com UTF-8, acentos e cache de glifos (100% OFS).',
    context: 'Use `attach {ttf}` para desenhar texto real (Inter, Noto, DejaVu) em um Canvas.',
    example: 'attach {canvas}\nattach {ttf}\n\ncore main() {\n    forge cv = canvas.create(320, 48)\n    forge f = ttf.load("/usr/share/fonts/rsms-inter-fonts/Inter-Regular.ttf")\n    ttf.draw(cv, f, 14, 10, 30, "Ola, acao!", 15132390)\n}'
  },
  x11win: {
    description: 'Janela X11 nativa com teclado (UTF-8, teclas mortas), mouse, roda e resize.',
    context: 'Use `attach {x11win}` para abrir uma janela real e apresentar um Canvas.',
    example: 'attach {canvas}\nattach {x11win}\n\ncore main() {\n    forge cv = canvas.create(800, 600)\n    x11win.open("App", 800, 600)\n    while (x11win.is_open()) {\n        forge ev = x11win.poll()\n        x11win.present(cv)\n        x11win.sleep_ms(16)\n    }\n}'
  },
  icons: {
    description: 'Icones vetoriais de interface (grade 24x24).',
    context: 'Use `attach {icons}` com constantes como icons.BACK, icons.RELOAD, icons.HOME.',
    example: 'attach {canvas}\nattach {icons}\n\ncore main() {\n    forge cv = canvas.create(24, 24)\n    icons.draw(cv, icons.RELOAD, 2, 2, 20, 13421772)\n}'
  },
  hashmap: {
    description: 'Tabela hash inteiro -> inteiro com crescimento automatico.',
    context: 'Use `attach {hashmap}` para caches e indices rapidos.',
    example: 'attach {hashmap}\n\ncore main() {\n    forge m = hashmap.new(64)\n    hashmap.set(m, 42, 7)\n    echo(hashmap.get(m, 42, -1))\n}'
  },
  canvas: {
    description: 'Modulo nativo/instavel de canvas da OFS.',
    context: 'Use `attach {canvas}` para trabalhar com buffer de pixels junto com `window`.',
    example: 'attach {canvas}\nforge cv = canvas.create(64, 48)\ncanvas.set_pixel(cv, 1, 1, 0xFF0000)'
  },
  bedrock_region_new: {
    description: 'Cria uma regiao low-level de stones zerada.',
    context: 'Use para buffers/tabelas de tamanho fixo geridos em OFS low-level.',
    example: 'attach {bedrock}\n\ncore main() {\n    forge region = bedrock_region_new(4)\n    bedrock_region_write(region, 0, 10)\n    echo(bedrock_region_read(region, 0))\n    bedrock_region_drop(region)\n}'
  },
  bedrock_prefetch: {
    description: 'Helper OFS para solicitar prefetch de uma regiao bedrock.',
    context: 'Use antes de ler slots quentes em regioes low-level sem expor chamadas de intrinsic em toda a base.',
    example: 'attach {bedrock}\n\ncore main() {\n    forge region = bedrock_region_new(4)\n    bedrock_prefetch(region, 0)\n    bedrock_region_drop(region)\n}'
  },
  bedrock_view_read: {
    description: 'Le um valor a partir de uma view bedrock sobre uma regiao.',
    context: 'Use para janelas/slices de tabelas low-level sem sair da API OFS.',
    example: 'attach {bedrock}\n\ncore main() {\n    forge region = bedrock_region_new(4)\n    bedrock_region_write(region, 1, 42)\n    echo(bedrock_view_read(region, 1, 0))\n    bedrock_region_drop(region)\n}'
  },
  bedrock_lane8_get: {
    description: 'Helper OFS para extrair um lane de 8 bits.',
    context: 'Use em headers e layouts compactados sem escrever shifts diretamente.',
    example: 'attach {bedrock}\n\ncore main() {\n    forge header: stone = 0x2A01\n    echo(bedrock_lane8_get(header, 0))\n}'
  },
  bedrock_lane16_le_get: {
    description: 'Helper OFS para extrair uma janela little-endian de 16 bits.',
    context: 'Use em tipos ABI-facing e headers quando o layout local segue ordem little-endian.',
    example: 'attach {bedrock}\n\ncore main() {\n    forge header: stone = 0x2A01\n    echo(bedrock_lane16_le_get(header, 0))\n}'
  },
  bedrock_lane16_be_get: {
    description: 'Helper OFS para extrair uma janela big-endian de 16 bits.',
    context: 'Use em headers de rede e protocolos sem espalhar byte swap manual pelo codigo.',
    example: 'attach {bedrock}\n\ncore main() {\n    forge header: stone = 0x2A01\n    echo(bedrock_lane16_be_get(header, 0))\n}'
  },
  bedrock_packet_opcode_be16: {
    description: 'Helper de pacote para ler a janela big-endian de 16 bits do cabecalho.',
    context: 'Use quando um header OFS precisa expor um campo protocolar em ordem de rede.',
    example: 'attach {bedrock-packet}\n\ncore main() {\n    forge header: stone = 0x0102030405060708\n    echo(bedrock_packet_opcode_be16(header))\n}'
  },
  version: {
    description: 'Comando CLI para exibir versao do compilador.',
    context: 'Use para diagnostico de ambiente e compatibilidade.',
    example: 'ofs version'
  },
  update: {
    description: 'Comando CLI de autoatualizacao via GitHub Releases.',
    context: 'Use para atualizar o compilador para a release mais recente.',
    example: 'ofs update'
  },
  help: {
    description: 'Comando CLI de ajuda com lista e contexto dos comandos.',
    context: 'Use para consultar sintaxe e fluxo recomendado de uso.',
    example: 'ofs help'
  },
  i16: {
    description: 'Inteiro com sinal de 16 bits.',
    context: 'Use para dados compactos com sinal.',
    example: 'forge delta: i16 = -300'
  },
  Map: {
    description: 'Mapa genérico Map<K, V>, monomorfizado em compilação (sobre textmap/hashmap).',
    context: 'Use para associar chaves a valores com tipos conhecidos; a API é map.new<K, V>() com set, get, get_or, has, remove, len, clear, keys e values.',
    example: 'attach {map}\nforge m = map.new<obsidian, stone>();\nm.set("a", 1);'
  },
  Conduit: {
    description: 'Canal tipado Conduit<T> entre plumes (fila circular com trava e condição).',
    context: 'Use para mandar valores entre threads: send, recv, try_recv, close e len. Crie com conduit.new<T>(cap).',
    example: 'attach {conduit}\nforge c = conduit.new<stone>(4);\nc.send(10);'
  },
  Clasp: {
    description: 'Trava (mutex) para proteger dados compartilhados entre plumes.',
    context: 'Use com clasp.new(), lock() e unlock() em torno do acesso compartilhado.',
    example: 'attach {conduit}\nforge t = clasp.new();\nt.lock();\nt.unlock();'
  }
};

module.exports = {
  KEYWORDS,
  TYPES,
  MODULES,
  MODULE_DOCS,
  BUILTINS,
  LOW_LEVEL_INTRINSICS,
  STDLIB_COMPLETIONS,
  HOVER_DOCS
};
