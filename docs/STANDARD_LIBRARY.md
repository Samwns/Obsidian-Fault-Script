# Referência da Biblioteca Padrão do OFS

Os módulos da biblioteca padrão do OFS estão localizados no diretório `ofs/stdlib/`. Módulos instalados no sistema são importados pelo nome com a diretiva `attach`:

```ofs
attach {math}
attach {string}
attach {io}
```

Durante o desenvolvimento ou em projetos locais, um arquivo específico pode ser importado via caminho relativo ou absoluto utilizando o prefixo `F:`:

```ofs
attach {F:../modulos/meu_modulo.ofs}
```

---

## 1. Módulos Fundamentais

### `math.ofs`

Operações e funções matemáticas implementadas em OFS puro:

- `square(x)`: Retorna o quadrado do número (`x * x`).
- `cube(x)`: Retorna o cubo do número (`x * x * x`).
- `sum_range(inicio, fim)`: Calcula o somatório do intervalo inclusivo de inteiros.
- `is_prime(n)`: Testa primalidade através da verificação de divisores ímpares.
- `count_digits(n)`: Retorna a quantidade de dígitos do número inteiro.
- `sum_digits(n)`: Retorna a soma dos dígitos decimais do número.
- `reverse_number(n)`: Inverte a ordem dos dígitos decimais.
- `is_palindrome_number(n)`: Verifica se o número é idêntico ao seu reverso.

```ofs
attach {math}

core main() {
    echo(square(12));
    echo(is_prime(97));
}
```

### `string.ofs`

Rotinas auxiliares para manipulação de strings sobre as primitivas do runtime:

- `repeat_str(texto, vezes)`: Retorna a repetição da string pelo número de vezes indicado.
- `starts_with_char(texto, codigo_char)`: Verifica se o primeiro caractere da string corresponde ao código ASCII fornecido.
- `is_empty(texto)`: Retorna verdadeiro caso a string possua comprimento zero.

O runtime nativo disponibiliza adicionalmente as rotinas `ofs_str_len`, `ofs_str_char_at`, `ofs_str_substr`, `ofs_str_concat`, `ofs_str_eq`, `ofs_str_contains` e conversões numéricas.

### `strbuf.ofs`

Buffer de texto com capacidade que dobra quando enche (anexar é O(1) amortizado). Use quando o texto é montado em muitas etapas ou passa por várias funções:

- `strbuf.create(capacidade)`: cria um `StrBuf` vazio.
- `strbuf.append(b, texto)`, `strbuf.append_char(b, codigo_byte)`, `strbuf.append_int(b, n)`: anexam ao fim.
- `strbuf.to_obsidian(b)`: devolve uma **cópia** do conteúdo (a string não muda se o buffer continuar crescendo).
- `strbuf.length(b)`, `strbuf.clear(b)` (esvazia e mantém a capacidade), `strbuf.release(b)` (devolve a memória).

```ofs
attach {strbuf}

core main() {
    fog b: StrBuf = strbuf.create(64);
    strbuf.append(b, "total: ");
    strbuf.append_int(b, 42);
    echo(strbuf.to_obsidian(b));
    strbuf.release(b);
}
```

Funciona igual no `ofs build` e no `ofs run` (usa memória crua do runtime, que o interpretador alcança pelo Rift).

**Strings e memória.** Strings não têm GC nem contagem de referência: `t = s` faz as duas variáveis apontarem para o mesmo texto. O compilador nativo só reaproveita ou libera memória quando prova que ninguém mais vê o valor: `s = s + x` / `s += x` numa variável local que nunca é copiada para outro lugar crescem no lugar; as partes intermediárias de `a + b + c` e um `f(a + b)` cujo parâmetro não é guardado são liberados; arrays locais que não escapam são liberados no fim do escopo. Se a variável for copiada, guardada num campo/array ou passada para uma função que a guarda, tudo continua como antes (cópia nova a cada `+`).

### `io.ofs`

Entrada e saída no terminal:

- `etch(mensagem = "", padrao = "")`: Mostra a mensagem **na mesma linha** e lê uma linha (sem o `\r` do Windows). Linha vazia ou só com espaços devolve `padrao`; os espaços digitados são mantidos.
- `etch_stone(mensagem = "", erro = "Digite um numero inteiro.", tentativas = 5, padrao = 0)`: Lê um inteiro (`[+/-]digitos`, espaços nas pontas ignorados). Resposta inválida mostra `erro` e pergunta de novo; depois de `tentativas` inválidas (ou do fim da entrada) devolve `padrao`.
- `etch_crystal(mensagem = "", erro = "Digite um numero.", tentativas = 5, padrao = 0.0)`: Lê um decimal (aceita `1.75` e `1,75`), com as mesmas regras.
- `etch_split(mensagem = "")`: Lê uma linha e devolve os valores separados por espaço ou tab (`Array<obsidian>`; `"1 2  3"` dá três textos). Com a entrada acabada, devolve uma lista vazia.
- `etch_eof()`: `true` quando a última leitura chegou ao fim da entrada (Ctrl+D ou arquivo redirecionado). Com a entrada acabada, `etch_stone` e `etch_crystal` devolvem o padrão na hora, sem repetir a pergunta até as tentativas acabarem.
- Auxiliares: `etch_raw()`, `etch_trim(s)`, `etch_is_stone(s)`, `etch_is_crystal(s)`, `etch_to_crystal(s)`, `etch_is_space(c)`.
- `prompt(mensagem)`: Imprime a mensagem (com quebra de linha) e lê uma linha da entrada padrão (stdin). Mantido como era; para código novo, use `etch`.

```ofs
attach {io}

core main() {
    fog nome   = etch("Nome: ");
    fog cidade = etch("Cidade: ", "Cabedelo");
    fog idade  = etch_stone("Idade: ");
    fog altura = etch_crystal("Altura: ");
    echo(nome + " tem " + idade + " anos");
}
```
- `print_separator(caractere, tamanho)`: Imprime uma linha repetida com o caractere delimitador.
- `print_header(titulo)`: Imprime um cabeçalho formatado no terminal.

### `terminal_colors.ofs`

Declaração de constantes de controle ANSI e utilitários para formatação de texto colorido em emuladores de terminal compatíveis.

### `wasm.ofs`

Camada OFS para saída, relógio, aleatoriedade e encerramento em módulos WebAssembly:

- `wasm.write(texto)` e `wasm.println(texto)`: escrevem em stdout.
- `wasm.write_err(texto)` e `wasm.error(texto)`: escrevem em stderr.
- `wasm.now_ms()`: tempo em milissegundos desde o epoch Unix.
- `wasm.random()`: valor pseudoaleatório no intervalo `[0, 1)`.
- `wasm.exit(codigo)`: encerra a execução pelo host.

```ofs
claim rift
attach {wasm}

core main() {
    wasm.println("OFS dentro do WebAssembly");
    wasm.error("mensagem de diagnóstico");
}
```

O módulo é implementado em OFS e importa `env.js_write`, `env.js_write_err`,
`env.js_exit`, `env.agora` e `env.aleatorio`. O host precisa fornecer esses
imports. `wasm.ofs` define essa API de host; a geração e a linkedição do `.wasm`
continuam sendo responsabilidade do fluxo de compilação/host.

---

### `sort.ofs`

Ordenação estável e busca binária para `Array<stone>`, `Array<crystal>` e `Array<obsidian>`. Sem genéricos ainda: há um trio de funções por tipo, com o sufixo `stones`, `crystals` ou `obsidians`. Fica em `ofs/stdlib/sort.ofs`.

- **Ordenar:** `sort.stones(a)` (e `crystals`, `obsidians`) ordena no lugar, em ordem crescente, de forma estável e em O(n log n). `sort.stones_by(a, cmp)` usa um comparador próprio `cmp: vein(T, T) -> stone`, que devolve negativo, zero ou positivo (também `crystals_by` e `obsidians_by`).
- **Conferir:** `sort.is_sorted_stones(a)` (e `is_sorted_crystals`, `is_sorted_obsidians`) devolve `bool`.
- **Buscar:** `sort.search_stones(a, chave)` devolve o índice do primeiro elemento igual à chave, ou `-1`. `sort.lower_bound_stones(a, chave)` devolve o primeiro índice cujo elemento não é menor que a chave (de `0` a `len`), útil para inserir em ordem. As versões `_by` recebem o comparador como último argumento.
- **Comparadores padrão:** `sort.cmp_stone`, `sort.cmp_crystal` e `sort.cmp_obsidian`. `obsidian` compara por bytes (como `strcmp`).

Para ordenar `stone` por uma chave, use `stones_by` com um comparador que olha a chave. Um array vazio ou com um elemento é aceito.

```ofs
attach {sort}

vein por_len(a: rune, b: rune) -> ingot { return ofs_str_len(a) - ofs_str_len(b); }

core main() {
    fog v: Array<ingot> = [5, 3, 9, 1];
    sort.stones(v);  // [1, 3, 5, 9]
    echo(sort.search_stones(v, 5));  // 2
    echo(sort.search_stones(v, 4));  // -1
    echo(sort.lower_bound_stones(v, 4));  // 2
    fog nomes: Array<rune> = ["gnaisse", "mica", "xisto"];
    sort.obsidians_by(nomes, por_len);  // mica, xisto, gnaisse (empates mantêm a ordem)
}
```

O teste `ofs/tests/regress/sort_basic.ofs` cobre a API inteira, nos modos nativo e interpretado.

### `json.ofs`

Leitura e escrita de JSON em OFS puro. Um valor é um id (`stone`) num pool de nós (`-1` = ausente/inválido). Um nó pertence a um único pai; para reusar, use `json.clone`.

- `json.parse(texto) -> stone`: devolve a raiz ou `-1`; `json.last_error()` diz a mensagem e a posição (em bytes). Aceita BOM; rejeita lixo após o valor.
- `json.stringify(h)` (compacto) e `json.stringify_indent(h, "  ")` (uma linha por filho, estilo `JSON.stringify`).
- Construtores: `json.nul()`, `json.boolean(b)`, `json.int(n)`, `json.num(x)` (inteiro exato vira inteiro; o resto, `%.15g`; NaN/infinito viram `null`), `json.str(s)`, `json.arr()`, `json.obj()`.
- Leitura: `kind(h)` (constantes `json.K_NULL`, `K_FALSE`, `K_TRUE`, `K_INT`, `K_FLOAT`, `K_STR`, `K_ARR`, `K_OBJ`), `get(o, chave)`, `has(o, chave)`, `at(a, i)`, `len(h)`, `keys(o)`, `key(h)`, `first/next` (lista de filhos), `as_str`, `as_num` (crystal), `as_int`, `as_bool`, `is_obj/is_arr/is_str/is_num/is_bool/is_null`.
- Escrita: `put(o, chave, v)` (troca no lugar, mantém a posição), `push(a, v)`, `remove(o, chave)`, `clone(h)`.
- `json.reset()` esvazia o pool inteiro.

Notas: strings OFS não guardam NUL, então `\u0000` é descartado; surrogate isolado vira U+FFFD; escapes desconhecidos e controles crus na string são erro; números seguem a gramática JSON (um inteiro com até 18 dígitos vira inteiro, o resto fica como texto de ponto flutuante e sai igual ao original). Chaves duplicadas são mantidas (`get` devolve a primeira). `get`/`put` são lineares no número de filhos do objeto.

```ofs
attach {json}

core main() {
    fog v = json.parse("{\"a\": [1, 2.5, \"x\\u00e9\"]}");
    echo(json.stringify(v));
    echo(json.as_num(json.at(json.get(v, "a"), 1)));
    json.reset();
}
```

### `textmap.ofs`

Mapa e conjunto com chave de texto (FNV-1a, sondagem linear com túmulos, cresce ao passar de 3/4 de ocupação). Mapas vivem num pool global: `textmap.new()` devolve o id.

- `textmap.set(m, chave, v)` (inteiro), `set_str(m, chave, texto)`.
- `get(m, chave)` (`-1` se ausente), `get_or(m, chave, padrão)`, `get_str(m, chave)` (`""` se ausente), `has`, `remove`, `len`, `clear` (mantém a capacidade).
- `keys(m) -> Array<obsidian>`: chaves vivas na ordem da tabela (não é ordem de inserção).

`textset` (mesmo arquivo): `textset.new()`, `add`, `has`, `remove`, `len`, `clear`, `items` (Array de chaves).

```ofs
attach {textmap}

core main() {
    fog m = textmap.new();
    textmap.set(m, "ana", 31);
    textmap.set_str(m, "cidade", "Recife");
    echo(textmap.get(m, "ana"));
    echo(textmap.get_or(m, "bia", -1));
    echo(textmap.get_str(m, "cidade"));
    textmap.remove(m, "ana");
}
```

### `map.ofs`

Mapa genérico `Map<K, V>` sobre `textmap` e `hashmap`, tipado em tempo de compilação:

- `map.new<K, V>() -> Map<K, V>`
- Métodos: `set(k, v)`, `get(k, fallback)`, `get_or(k, fallback)`, `has(k)`, `remove(k)`, `len()`, `clear()`, `keys() -> Array<K>`, `values() -> Array<V>`.

### `conduit.ofs` (canais entre plumes) e `clasp` (trava)

```
attach {conduit}
forge c = conduit.new<stone>(8)           // Conduit<T>, capacidade fixa
forge t = plume(geode () -> void { c.send(10); c.close() })
forge v = c.recv()                         // 10
t.join()
forge m = clasp.new()                      // Clasp
m.lock()
m.unlock()
```

- `conduit.new<T>(cap) -> Conduit<T>` (capacidade mínima 1). É uma fila circular:
  - `send(v)` espera se a fila estiver cheia;
  - `recv()` espera se estiver vazia e não fechada; fechada e vazia, dá `throw`;
  - `try_recv(out: Array<T>) -> bool` não espera: se houver valor, empilha em `out` e devolve `true`;
  - `close()` fecha o canal; `len()` devolve a quantidade de valores.
- `clasp.new() -> Clasp`: `lock()` e `unlock()`. A trava não é reentrante.
- A espera e a trava usam as primitivas `fault_plume_*` do runtime. No nativo são `pthread_mutex`/`pthread_cond`: um deadlock com plumes vivas e bloqueadas trava o processo; o erro de deadlock só aparece quando não há plume viva. No `ofs run`, veja `plume`.
- `Conduit<T>` e `Clasp` seguem o padrão de `Map<K, V>` e `map.new`.

### `sieve.ofs`

Expressões regulares em OFS puro. O padrão vira um NFA de Thompson e a busca roda numa VM Pike: tempo linear no texto, sem retrocesso (`(a*)*b` contra 30 `a` é instantâneo). Casamento *leftmost-first*, como em Perl/Python. Os casamentos andam por caracteres UTF-8: `.`, classes e literais acentuados casam um caractere inteiro.

- `sieve.compile(padrao)`: devolve um handle (stone) reutilizável, ou `-1` se o padrão tiver erro. O texto do erro sai em `sieve.crack()` (vazio após compilação bem-sucedida).
- `sieve.test(re, s)`: há casamento em `s`?
- `sieve.find(re, s)` / `sieve.find_from(re, s, pos)`: início (byte) do primeiro casamento, ou `-1`. Guardam o último casamento no handle.
- `sieve.match_end(re)`: fim (byte, exclusivo) do último casamento, ou `-1`.
- `sieve.group(re, n)`: texto do grupo `n` do último casamento (`0` = casamento inteiro); grupo sem captura ou inexistente dá `""`.
- `sieve.find_all(re, s)`: `Array<obsidian>` com todos os casamentos (inclui vazios, como `findall` do Python).
- `sieve.replace(re, s, rep)`: troca todos os casamentos; `$0`..`$9` são grupos e `$$` vira `$`.
- `sieve.split(re, s)`: `Array<obsidian>` com as partes entre os casamentos; casamento vazio não divide.

Sintaxe: literais; `.` (qualquer caractere, menos quebra de linha); classes `[a-z]`, `[^...]`, `[]x]`; escapes `\d \w \s \D \W \S`, `\n \t \r \f \v` e `\` + pontuação literal; quantificadores `* + ? {m} {m,} {m,n}`, com `?` depois para a versão preguiçosa (`*?`, `{m,n}?`); âncoras `^` e `$` (início e fim do texto, sem multilinha); alternativa `|`; grupos `( )` capturadores e `(?: )` não capturadores. `\w` é ASCII mais as letras de Latin-1 e Latin Extended-A. Sem backreference, `\b` ou lookaround: pedir um desses dá erro de compilação. Limites: `{m,n}` até 1000 e 200000 instruções por padrão.

Handles ficam num registro global do módulo: compilar o mesmo padrão em laço acumula handles (compile uma vez e reuse).

```ofs
attach {sieve}

core main() {
    fog re = sieve.compile("(\\d+)-(\\d+)");
    if (sieve.test(re, "tel 12-34")) {
        echo(sieve.group(re, 2));                       // 34
    }
    echo(sieve.replace(sieve.compile("(\\w+)@(\\w+)"), "joao@casa", "$2:$1"));  // casa:joao
    fog partes = sieve.split(sieve.compile(",\\s*"), "a, b,c");  // [a, b, c]
}
```

Funciona igual no `ofs build` e no `ofs run` (teste `sieve_basic`).

### `regex.ofs`

Fachada de nomes curtos sobre `sieve`, para projetos que preferem o nome convencional `regex`. Mantém o mesmo motor, sintaxe, semântica UTF-8, limites e registro global de handles documentados acima. `attach {sieve}` continua disponível para acessar diretamente a API completa.

- `regex.compile(padrao)`, `regex.crack()`: compilação e mensagem do último erro.
- `regex.test(re, texto)`: testa se há ocorrência.
- `regex.find(re, texto)` / `regex.find_from(re, texto, inicio)`: posição inicial em bytes ou `-1`.
- `regex.match_end(re)` / `regex.group(re, n)`: fim exclusivo e grupo do último casamento.
- `regex.find_all(re, texto)`, `regex.replace(re, texto, substituto)`, `regex.split(re, texto)`: operações em lote.

```ofs
attach {regex}

core main() {
    fog re = regex.compile("(\\d+)-(\\d+)");
    if (regex.test(re, "tel 12-34")) {
        echo(regex.group(re, 2));  // 34
    }
}
```

### `utf8.ofs`

Caracteres UTF-8 sobre strings de bytes. Um byte que não começa sequência válida (solto, truncado, overlong, surrogate, acima de U+10FFFF) conta como um caractere próprio com o valor do byte, então nenhuma função falha com entrada inválida.

- `utf8.len(s)`: número de caracteres.
- `utf8.next(s, i)`: índice (byte) do próximo caractere; fora do texto devolve `i`.
- `utf8.cp_at(s, i)`: code point do caractere em `i` (`-1` fora do texto).
- `utf8.encode(cp)`: texto UTF-8 do code point (fora de 0..U+10FFFF ou surrogate vira U+FFFD).
- `utf8.valid(s)`: o texto é UTF-8 válido?
- `utf8.chars(s)`: `Array<obsidian>`, um caractere por posição.
- `utf8.sub(s, inicio, quantidade)`: recorte por caracteres.
- `utf8.upper(s)` / `utf8.lower(s)`: cobrem ASCII, Latin-1 Supplement (ç→Ç, ã→Ã, é→É, ñ→Ñ, ÿ→Ÿ) e Latin Extended-A (ő→Ő, ł→Ł). Os demais caracteres (ß, µ, ı, İ, ŉ, ſ...) ficam iguais.

```ofs
attach {utf8}

core main() {
    echo(utf8.len("João ação"));        // 9
    echo(utf8.sub("João", 1, 2));       // oã
    echo(utf8.upper("ação"));           // AÇÃO
    echo(utf8.valid("ok"));             // true
}
```

Funciona igual no `ofs build` e no `ofs run` (teste `utf8_basic`).

### `chrono.ofs`

Tempo, datas e durações. A API é a mesma no Linux, Android e macOS (`chrono.ofs`) e no Windows (`chrono_windows.ofs`): o `attach {chrono}` escolhe `chrono_windows.ofs` sozinho num alvo Windows, então o código não muda, o namespace `chrono` é o mesmo.

- **Relógios:** `now_ms()` (milissegundos desde 1970-01-01 UTC), `unix()` (segundos), `mono_ns()` e `mono_ms()` (monotônicos: nunca voltam; use só para diferenças), `sleep_ms(ms)`.
- **Datas:** `utc(t)` e `local(t)` devolvem um `DateTime` com os campos `year`, `month` (1-12), `day`, `hour`, `min`, `sec`, `wday` (0 = domingo), `yday` (1 a 366) e `offset` (segundos a leste do UTC; 0 em `utc`). `make_utc(y, mo, d, h, mi, s)` é a inversa; dia, hora, minuto e segundo que passam do limite se normalizam sozinhos.
- **Texto:** `format(t, fmt)` formata `t` em UTC e `format_tm(dt, fmt)` formata um `DateTime` (por exemplo `local(t)`). Especificadores: `%Y %y %m %d %e %H %I %M %S %p %j %a %A %b %B %w %z %F %T %%`, com nomes em inglês. Especificador desconhecido sai como está. OFS não tem sobrecarga de função, por isso são dois nomes.
- **Parse:** `parse_iso(s)` devolve segundos e `parse_iso_ms(s)` milissegundos, para `YYYY-MM-DD` ou `YYYY-MM-DDTHH:MM:SS[.fff][Z|+HH:MM|-HH:MM]` (aceita `T`, `t` ou espaço). Sem fuso, vale UTC. Texto inválido ou data que não existe (30/02, mês 13, hora 24, segundo 60) devolve `chrono.BAD_TIME`.
- **Durações** (sempre em milissegundos): `ms(n)`, `sec(n)`, `min(n)`, `hours(n)`, `days(n)` e `fmt_duration(ms)`, que devolve `1h 02m 03s`, `2m 03s`, `3s` ou `250ms` (negativo ganha `-` na frente).

`utc`, `make_utc`, `format`, `parse_iso` e as durações dão o mesmo resultado em qualquer máquina, no `ofs run` e no `ofs build`. `local`, `now_ms`, `unix` e os relógios monotônicos dependem da máquina e do fuso. No Windows, `local()` aplica a regra de horário de verão atual a qualquer `t`.

```ofs
attach {chrono}

core main() {
    echo(chrono.format(951782400, "%Y-%m-%d %H:%M:%S %a"));   // 2000-02-29 00:00:00 Tue
    echo(chrono.parse_iso("2024-03-01T12:00:00-03:00"));      // 1709305200
    echo(chrono.fmt_duration(chrono.hours(1) + chrono.sec(2)));  // 1h 00m 02s
    fog t0 = chrono.mono_ns();
    chrono.sleep_ms(20);
    echo((chrono.mono_ns() - t0) >= 20000000);                // true
}
```

### `random.ofs`

Números pseudoaleatorios com xoshiro256** (semente expandida por splitmix64) e entropia do sistema. Com `random.seed(n)` a sequência é fixa e igual no `ofs build` e no `ofs run`. Sem `seed`, a semente vem do relógio e do pid. No Windows, `attach {random}` usa `random_windows.ofs` (`BCryptGenRandom`) sozinho.

- **Gerador:** `seed(n)`, `next_u64()` (u64), `int(lo, hi)` (stone em `[lo, hi]`, sem viés: rejeita a faixa que sobra do módulo), `float()` (crystal em `[0, 1)`, com 53 bits), `chance(p)` (bool), `shuffle(arr)` (embaralha um `Array<stone>` no lugar, Fisher-Yates) e `choice(arr)` (um elemento; `0` se o array estiver vazio).
- **Entropia do sistema** (não reproduzível): `secure_u64()` (u64), `secure_bytes(n)` (obsidian com `2n` dígitos hexadecimais minúsculos; `obsidian` é texto terminado em NUL e não guarda o byte 0) e `secure_fill(p, n)` (preenche `n` bytes crus a partir de `p` e devolve `bool`). Usa `getrandom(2)` e cai para `/dev/urandom`. Se o sistema não der entropia, o programa para com código 1.

Linux e Android usam `random.ofs`. Windows usa `random_windows.ofs`, com a mesma API: a entropia vem de `BCryptGenRandom` e a semente de `GetSystemTimeAsFileTime` mais o id do processo. A sequência do gerador é a mesma nas duas versões.

```ofs
attach {random}

core main() {
    random.seed(42);
    echo(random.int(1, 6));                  // dado com semente fixa
    fog baralho: Array<ingot> = [1, 2, 3, 4, 5];
    random.shuffle(baralho);
    echo(random.chance(0.25));
    echo(ofs_str_len(random.secure_bytes(16)));   // 32
}
```

## 2. Módulos da Stack Web

### `odl.ofs`

API programática em OFS para construção e geração de árvores de documentos ODL/HTML:

- **Nível estrutural**: `document`, `meta`, `css`, `icon`, `script`, `script_module`.
- **Contêineres semânticos**: `div`, `section`, `article`, `nav`, `header`, `main`, `footer`.
- **Tipografia e conteúdo**: `a`, `img`, `p`, `h1`, `h2`, `h3`, `strong`, `span`.
- **Formulários e listas**: `ul`, `ol`, `li`, `form`, `label`, `input`, `button`.
- **Tabelas e blocos de código**: `table`, `table_id`, `code_block`.
- **Primitivas de baixo nível**: `tag`, `void_tag`, `attr`, `text`.

### `oes.ofs`

API programática para criação de folhas de estilo e regras OES/CSS:

- `prop(nome, valor)`: Emissão de propriedades individuais de estilo.
- `rule(seletor, corpo)`: Declaração de blocos seletores com propriedades.
- `media(consulta, corpo)` / `supports(consulta, corpo)` / `layer(nome, corpo)`: Agrupamentos condicionais e camadas.
- `keyframes(nome, frames)` / `frame(etapa, corpo)`: Definição de linhas do tempo de animação.
- `var(nome, valor)` / `use(nome)`: Declaração e uso de tokens visuais.
- `transition(...)` / `animation(...)`: Auxiliares de movimento.

### `webserver.ofs`

Servidor HTTP de alto desempenho e utilitários de protocolo:

- Constantes de métodos HTTP (`GET`, `POST`, `PUT`, `DELETE`).
- Definições de códigos de status HTTP (200, 201, 400, 404, 500) e textos de status (`status_text`).
- Detecção e mapeamento de tipos MIME (`get_mime_type`) para HTML, CSS, JS, JSON, texto, ODL e OES.
- Construção de respostas HTTP (`http_response`) com cabeçalhos apropriados.
- Emissão de fragmentos JSON estruturados (`json_string`, `json_number`).
- Registro estruturado de requisições (`log_request`).
- Laços de execução: `serve_once`, `serve_forever`, `serve_html_once`, `serve_html_forever`.

### `webui.ofs`

Biblioteca de componentes para interfaces web construída sobre ODL e OES:

- Temas padrão: `theme_dark()`, `theme_light()`.
- Componentes de layout: `page`, `nav`, `hero`, `panel`, `grid`, `card`, `stack`.
- Controles: `button`.
- Servidor rápido: `serve`.

---

## 3. Módulos Gráficos Nativos

### `canvas.ofs`

API para renderização gráfica 2D direta em buffer de pixels raster:

- Criação e liberação de superfícies raster (`canvas.create`, `canvas.destroy`).
- Limpeza de superfície (`canvas.clear`).
- Desenho de primitivas: pixels (`set_pixel`), retângulos sólidos e vazados, linhas e texto bitmap.
- Exportação de imagens para formato PPM binário sem dependências externas.
- **Formato do buffer** (`cv.buffer`): 1 pixel = `u32` (4 bytes) já na ordem da janela, com alfa `0xFF`. A ordem padrão (X11) é `0xFFRRGGBB`; com `canvas.set_rgba_order(true)` (o `oal_android` liga) é `0xFFBBGGRR`, a do `RGBA_8888` do Android. As funções recebem e devolvem cores `0xRRGGBB`. Quem escreve direto no buffer usa `canvas.pixel_of(rgb)`/`rgb_of(px)` e `canvas.read_px`/`write_px`/`px_ptr`, e `canvas.alloc_pixels(w, h)` para criar um. Antes eram 8 bytes (um `stone`) por pixel.

### `gpu.ofs`

Desenho acelerado por GPU com uma API só (fase G1 do plano GPU; ver `plans/pendente/atualizaçoes/README-pendencias-gpu.md`). Dois backends com o mesmo nome:

- `gles`: OpenGL ES 3 + EGL, em `ofs/stdlib/gpu_gles.ofs`. As bibliotecas (`libEGL.so.1`, `libGLESv2.so.2`; no Android `libEGL.so`/`libGLESv3.so`, e `libX11.so.6` para a janela) são abertas com `dlopen` na primeira chamada. Não há dependência de link: sem a biblioteca, nada quebra.
- `cpu`: o `canvas` (desenho por CPU), usado quando a GPU não abre.

```ofs
attach {gpu}

core main() {
fog g = gpu.open("Jogo", 800, 600);     // janela (X11 com DISPLAY); sem tela: headless
fog tex = gpu.texture_png(g, "heroi.png"); // PNG (png.ofs) -> textura
while (gpu.frame_begin(g)) {              // false quando a janela fecha
    gpu.clear(g, 0x202030);
    gpu.triangle(g, 10.0, 10.0, 200.0, 10.0, 10.0, 200.0, 0xFF0000);
    gpu.sprite(g, tex, 100.0, 100.0, 1.0, 0.0);   // x, y, escala, graus (gira no centro)
    gpu.frame_end(g);                     // lote enviado, troca de buffer (vsync)
}
fog st = gpu.stats(g);                  // st.frames, st.avg_us, st.p99_us, st.max_us, st.draws
gpu.close(g);
}
```

**Escolha do backend.** Variável `OFS_GPU`:

| Valor | Efeito |
|---|---|
| (vazio) | tenta GLES; se EGL/GLES não abrir, usa `cpu` |
| `gles` | exige GLES: sem ele, `gpu.ok(g)` é falso e `gpu.crack()` diz o motivo |
| `cpu` | força o `canvas` |

`OFS_GPU_HUD=1` escreve no stderr, a cada segundo, os quadros, a média, o máximo (em µs) e as chamadas de desenho.

**API**

- Abertura: `gpu.open(titulo, w, h)` (janela se houver `DISPLAY`, senão headless), `gpu.open_headless(w, h)` (sem tela: EGL surfaceless + FBO, para testes), `gpu.open_native(disp, win, w, h)` (janela nativa existente: é o ponto de ligação da fase G3 no Android, ver abaixo).
- Estado: `gpu.ok(g)`, `gpu.backend(g)` (`"gles"`, `"cpu"` ou `"nenhum"`), `gpu.is_window(g)`, `gpu.width(g)`, `gpu.height(g)`, `gpu.crack()`, `gpu.exige_gles()`.
- Quadro: `gpu.frame_begin(g) -> bool`, `gpu.frame_end(g)`, `gpu.clear(g, rgb)`.
- Shader próprio: `gpu.shader(g, vs, fs) -> stone` (0 = erro, ver `gpu.crack()`), `gpu.use_shader(g, sh)` (0 volta ao padrão). Contrato do vértice (GLSL ES 3.00, `#version 300 es`): `layout(location = 0) in vec2 a_pos` (NDC), `location = 1 in vec2 a_uv`, `location = 2 in vec4 a_col`; o fragmento usa `uniform sampler2D u_tex`. No `cpu` devolve 0.
- Desenho: `gpu.triangle(g, x0, y0, x1, y1, x2, y2, rgb)` e `gpu.sprite(g, tex, x, y, escala, graus)`. Coordenadas em pixels, origem no canto superior esquerdo, valores `crystal` (`10.0`). Sprites e triângulos acumulam vértices e cada textura gera **uma** chamada de desenho (flush na troca de textura, no `clear` e no `frame_end`).
- Texturas: `gpu.texture_rgba(g, w, h, px)` (pixels `0xAARRGGBB`, `u32`, linha 0 no topo), `gpu.texture_png(g, caminho)` (0 = erro), `gpu.canvas_texture(g, cv, tex)` (tex = 0 cria; tex > 0 atualiza com `glTexSubImage2D`, no mesmo tamanho).
- Leitura: `gpu.read_pixels(g) -> Canvas` (linha 0 no topo; no `cpu` devolve o próprio canvas do quadro).
- Estatísticas: `gpu.stats(g) -> GpuStats` com `frames`, `avg_us`, `p99_us`, `max_us`, `draws` (chamadas de desenho do último quadro). O tempo é medido entre `frame_begin` e `frame_end`.
- Fechamento: `gpu.close(g)`.
- Superfície Android (G3, só `gles`): `gpu.surface_attach(g, anw, w, h) -> bool` cria a superfície EGL sobre o `ANativeWindow` e a torna atual com o contexto existente; `gpu.surface_drop(g)` solta a superfície (mantém contexto e texturas); `gpu.surface_ok(g) -> bool` diz se a superfície está presa e o último swap deu certo.
- Desenho de tela cheia: `gpu.sprite_rect(g, tex, x, y, w, h)` estica a textura inteira no retângulo (largura e altura independentes); `gpu.texture_filter(g, tex, linear)` escolhe o filtro de ampliação (`true` = linear, `false` = nearest).
- `gpu.canvas_texture` com tamanho diferente refaz a mesma textura (`glTexImage2D` no mesmo nome), sem criar outra.

**Limites desta fase.** Um contexto GLES por processo. Wayland fica para a fase G2 (hoje, a janela X11 roda por XWayland, se houver). No Android a superfície EGL sobre o `ANativeWindow` é a fase G3. O backend `cpu` não rotaciona com a mesma precisão (amostragem por vizinho mais próximo) e `draws` vale 0 nele.

**Android (G3).** `gpu_gles.open_native(0, anw, w, h)` cria o display padrão (`eglGetDisplay(EGL_DEFAULT_DISPLAY)`), a configuração GLES 3 e a superfície com `eglCreateWindowSurface(dpy, cfg, anw, 0)`, e depois `gpu.open_native` (com `disp = 0`) devolve o handle. O que falta na G3: obter o `ANativeWindow*` do `android.ofs` e chamar `gpu.open_native` no `onWindowCreated`, e refazer a superfície no `onPause`/`onResume` (o contexto e as texturas são perdidos quando a superfície some; recarregar as texturas).

**Testes.** `bash ofs/tests/gpu/run.sh`: roda `gpu_basico.ofs` (triângulo, lote de 200 sprites com uma chamada de desenho, PNG, textura de canvas, leitura de pixels) nos dois backends, no build nativo e no `ofs run`, e compara com `gpu_basico.<backend>.expected`. Sem EGL/GLES, o teste GLES sai com `skip` e código 0. Os exemplos `ofs/examples/gpu/triangulo.ofs` e `sprites.ofs` abrem janela se houver `DISPLAY` e, sem tela, rodam headless e imprimem o resultado.

#### Vulkan (`gpu_vulkan.ofs`, fase G4)

Backend Vulkan 1.0 com a mesma superfície de `gpu_gles` (mesmos nomes e assinaturas), em `ofs/stdlib/gpu_vulkan.ofs`. `libvulkan.so.1` (Android: `libvulkan.so`) é aberta com `dlopen`, e as funções vêm por `vkGetInstanceProcAddr` / `vkGetDeviceProcAddr`. Sem a biblioteca, `open_*` devolve falso e `gpu_vulkan.crack()` diz o motivo. O módulo `gpu` ainda não despacha para ele (ver o plano GPU).

```ofs
attach {gpu_vulkan}

core main() {
    if (!gpu_vulkan.open_headless(128, 96)) { echo(gpu_vulkan.crack()); return; }
    gpu_vulkan.begin();
    gpu_vulkan.clear(0x202030);
    gpu_vulkan.triangle(4.0, 4.0, 60.0, 4.0, 4.0, 50.0, 0xFF0000);
    gpu_vulkan.end();                     // devolve as chamadas de desenho do quadro
    gpu_vulkan.close();
}
```

- Abertura: `open_headless(w, h)` (offscreen), `open_window(titulo, w, h)` (X11 com swapchain FIFO), `open_native(disp, win, w, h)` (X11, janela já existente), `open_wayland(disp, surf, w, h)` e `open_android(anw, w, h)` (só compilam; não testados).
- Quadro e desenho: `begin() -> bool` (falso = janela fechada), `clear(rgb)`, `triangle(...)`, `sprite(tex, x, y, escala, graus)`, `end() -> stone` (chamadas de desenho), `draws()`, `read_rgba(buf)` (RGBA, linha 0 embaixo, como o GL).
- Texturas: `texture_pixels(w, h, px)`, `texture_canvas(w, h, px, rgba_order)`, `texture_update(tex, px)`, `tex_width(tex)`, `tex_height(tex)`.
- Programas: `shader(vs, fs) -> stone` (0 = erro), `use_shader(p)` (0 = padrão).
- Estado: `ok()`, `width()`, `height()`, `is_window()`, `device_name()`, `crack()`, `close()`.
- Extras (mesmos nomes de `gpu_gles`): `sprite_rect(tex, x, y, w, h)`, `texture_filter(tex, linear)`, `texture_respec(tex, w, h, px, rgba_order)` (mesmo handle, outro tamanho), `has_surface()`, `swap_ok()`, `surface_attach(anw, w, h)` (só com `open_android` e o mesmo tamanho do contexto; senão devolve `false` e `crack()` diz o motivo) e `surface_drop()` (solta o swapchain e a superfície; dispositivo e texturas ficam).

**Escolha da GPU.** `OFS_VK_DEVICE=<trecho do nome>` (ex.: `llvmpipe` para o lavapipe, em CI; `RADV` para a AMD). Sem a variável: discreta > integrada > virtual > CPU.

**Shaders.** O padrão vem de SPIR-V embutido em `ofs/stdlib/gpu_vulkan_spv.ofs`, gerado por `ofs/tools/spirvc.ofs` a partir de `ofs/stdlib/shaders/sprite.vert` e `sprite.frag` (compilados com `libshaderc_shared.so.1`). Para regenerar:

```sh
OFS_SEMI=off OFS_STDLIB_PATH=$PWD/ofs/stdlib bash src/packaging/linux/ofs run ofs/tools/spirvc.ofs
```

`shader(vs, fs)` aceita o mesmo GLSL ES 3.00 do GLES, mas o compila em tempo de execução com `libshaderc`; sem ela devolve 0 e `crack()`. No Android, use só o padrão.

**Testes.** `bash ofs/tests/gpu/vulkan.sh`: `vulkan_basico.ofs` refaz as cenas do `gpu_basico` no lavapipe e na GPU real (nativo e `ofs run` iguais; a única linha que muda é `backend=`), `vulkan_janela.ofs` apresenta quadros numa janela X11 (precisa de `DISPLAY`) e confere se o SPIR-V embutido está em dia. Sem Vulkan ou dispositivo, os testes saem com `skip`.

**Desempenho** (5000 sprites por quadro, 200 quadros, build nativo, RADV): Vulkan ~580 µs por quadro; GLES no mesmo EGL headless ~650 µs.

**Limites.** Um contexto por processo. O swapchain não é recriado (redimensionar a janela não é tratado). `read_rgba` é lento (laço por byte em OFS). Um lote acima de 65536 vértices é enviado no meio do quadro, sem custo para o programa. Wayland e Android não foram testados em hardware.

### `vecmath.ofs`

Vetores e matrizes 3D (fase G5). Vetor = `Array<crystal>` de 3 ou 4 valores; matriz = `Array<crystal>` de 16 valores em **coluna-maior** (como o OpenGL: elemento (linha `r`, coluna `c`) em `m[c * 4 + r]`). Tudo em `crystal` (f64); o `gpu3d` converte para f32 no envio à GPU.

- Vetores: `v3(x, y, z)`, `v4(x, y, z, w)`, `v3_add`, `v3_sub`, `v3_scale`, `v3_dot`, `v3_cross`, `v3_len`, `v3_norm` (zero continua zero).
- Matrizes: `mat4_identity()`, `mat4_mul(a, b)` (a * b: aplica `b` antes de `a`), `mat4_translate(x, y, z)`, `mat4_scale(x, y, z)`, `mat4_rotate(eixo_x, eixo_y, eixo_z, radianos)` (rotação em torno do eixo, normalizado), `mat4_perspective(fovy, aspecto, perto, longe)` (clip do OpenGL, z em -1..1), `mat4_ortho(esq, dir, baixo, cima, perto, longe)`, `mat4_look_at(olho, alvo, cima)`, `mat4_transpose(m)`, `mat4_inverse(m)` (Gauss-Jordan; singular devolve a identidade), `mat4_det(m)`, `mat4_normal(m)` (inversa-transposta, para normais), `mat4_mul_v4(m, v)`, `mat4_point(m, x, y, z)` (ponto dividido por w).
- Constante: `vecmath.PI`.

```
attach {vecmath}
forge m = vecmath.mat4_mul(vecmath.mat4_perspective(0.9, 1.33, 0.1, 100.0),
                           vecmath.mat4_translate(0.0, 0.0, -5.0));
```

Não altera `math.ofs`. Usa `sin`, `cos`, `tan`, `sqrt` e `fabs` da libm.

### `gpu3d.ofs`

3D sobre o módulo `gpu` (fase G5): malhas, câmera, luz, texturas e desenho com profundidade. Backends: **GLES 3** (`gpu3d_gles.ofs`, padrão quando o EGL abre) e **Vulkan** (`gpu3d_vulkan.ofs`, com `OFS_GPU=vulkan`). Com `OFS_GPU=cpu` ou sem nenhum dos dois, `gpu3d.begin` devolve `false` e `gpu3d.crack()` explica. O Vulkan usa passagem de profundidade D32 sobre o mesmo offscreen do 2D, buffers de vértice e índice do host, pipeline com teste de profundidade, 128 bytes de constantes de empurrão (matriz, normal, cor e luz) e a textura base pelo conjunto de descritores; a matriz do GL é corrigida (y para baixo, profundidade 0..1) antes do envio. Os dois backends dão a mesma imagem, com diferença de arredondamento de 1 unidade em alguns pixels.

- **Malhas** (ids inteiros; `-1` em erro): `mesh_cube()` (24 vértices, 12 triângulos), `mesh_plane(n)` (plano em XY de -1 a 1, `n x n` quadrados), `mesh_sphere(pilhas, fatias)` (raio 1), `mesh_vertices(id)`, `mesh_triangles(id)`, `mesh_hash(id)`.
- **Arquivo `.o3d`** (little-endian): `mesh_save(id, caminho)` e `mesh_load(caminho)`. Cabeçalho `O3D1`, `u32` nv, `u32` ni, depois nv × (posição, normal, uv em f32) e ni × `u32`.
- **Câmera e luz**: `camera(g, ex, ey, ez, tx, ty, tz, fovy, perto, longe)` (proporção pelo tamanho do quadro), `set_camera(view, proj)` (matrizes prontas), `light(dx, dy, dz, ambiente, difusa)` (direção *para* a luz; Lambert + ambiente).
- **Texturas** (ids; `0` = branca): `texture_rgba(g, w, h, bytes)` (R,G,B,A por pixel, linha 0 no topo; `0` em erro), `texture_checker(g, w, h, cor1, cor2, quadro)`. Amostragem por vizinho mais próximo.
- **Quadro**: dentro de `gpu.frame_begin` / `gpu.frame_end`:

```
gpu3d.begin(g);                       // antes: gpu.frame_begin(g)
gpu3d.clear(g, 0x202030);             // cor e profundidade
gpu3d.camera(g, 0.0, 1.6, 4.0, 0.0, 0.0, 0.0, 0.9, 0.1, 100.0);
gpu3d.draw_mesh(g, cubo, modelo, tex);            // tom branco
gpu3d.draw_mesh_rgb(g, esfera, modelo, 0, 0xFF0000);  // tom vermelho
gpu3d.end(g);                         // depois: gpu.frame_end(g)
```

`gpu3d.end` blita o 3D para o alvo do quadro (o FBO do headless ou a janela). Por isso `gpu.read_pixels` devolve a imagem 3D, e o 2D (`gpu.triangle`, `gpu.sprite`) pode ser desenhado depois de `gpu3d.end` no mesmo quadro.

Malhas montadas na mão: `gpu3d.mesh_new(nv, ni)` devolve um id com `nv` vértices e `ni` índices; `gpu3d.mesh_put_vertex(id, i, px, py, pz, nx, ny, nz, u, v)` e `gpu3d.mesh_put_index(id, i, v)` preenchem a malha (índices fora do intervalo são ignorados). É assim que o `gltf.ofs` monta as malhas.

**Limites desta fase:** sem liberar memória de malha ou textura, sem múltiplas câmeras por quadro. Sem glTF completo: ver `gltf.ofs`. A janela X11 com 3D roda: o exemplo `ofs/examples/gpu/gltf_viewer.ofs` abre a janela e gira o modelo (600 quadros). Ver `ofs/tests/gpu/gpu3d.sh` e os exemplos `ofs/examples/gpu/cubo.ofs`, `cena.ofs` e `gltf_viewer.ofs`.

### `gltf.ofs`

Carrega malhas e a textura base de glTF 2.0 (`.gltf` e `.glb`) para o `gpu3d` (fase G5). Usa `json.ofs`, `png.ofs` e `gpu3d`.

```ofs
attach {gpu}
attach {gpu3d}
attach {gltf}
fog g = gpu.open("modelo", 640, 480);
fog malha = gltf.mesh("modelo.glb");       // id do gpu3d, ou -1
fog tex = gltf.texture(g, "modelo.glb");   // id do gpu3d; 0 = sem textura base
if (malha < 0) { echo(gltf.last_error()); }
```

- `gltf.mesh(caminho)`: reúne todas as primitivas de triângulos das malhas do arquivo numa malha só. Lê `POSITION` (VEC3 float), `NORMAL` (VEC3 float; ausente = `(0,0,1)`), `TEXCOORD_0` (VEC2 float; ausente = `(0,0)`) e os índices `u8`, `u16` ou `u32`.
- `gltf.texture(g, caminho)`: a textura base (`baseColorTexture`) da primeira primitiva, em PNG (arquivo externo, `data:` ou `bufferView` do `.glb`). Devolve o id do `gpu3d`, ou 0 se o modelo não tem textura base (o desenho usa branco).
- Buffers: embutidos em base64 (`data:`), externos (caminho relativo à pasta do `.gltf`) ou o chunk BIN do `.glb`.
- `gltf.last_error()`: o motivo da última falha (arquivo ausente, JSON inválido, recurso não suportado).

**Limites:** sem animação, skins, morph targets nem sparse accessors; as transformações de nó são ignoradas (a malha sai nas coordenadas do arquivo); só textura base PNG; URI com `%XX` não é decodificada (use caminho sem espaço codificado). O exemplo é `ofs/examples/gpu/gltf_viewer.ofs`. Testes: `ofs/tests/gpu/gltf_malha.ofs` (sem GPU; o `.gltf` embutido, o externo e o `.glb` dão a mesma malha) e `ofs/tests/gpu/gltf_textura.ofs` (EGL headless, com checksum).

### `window.ofs`

Gerenciamento de janelas nativas do sistema operacional:

- Criação e destruição de janelas (`window.create`, `window.destroy`).
- Tratamento do loop de eventos e mensagens (`window.poll`).
- Integração nativa com X11 no Linux e Win32 no Windows.

### `ui.ofs`

Controles de interface de usuário em modo imediato:

- Estruturas de caixas delimitadoras (`UiRect`).
- Estilização temânica (`UiStyle`, `ui.dark()`, `ui.light()`).
- Controles básicos: botões, rótulos e medição tipográfica.

---

### `raster.ofs`
Rasterizador vetorial com antialiasing (acumulação de área assinalada). Caminhos (`move_to`, `line_to`, `quad_to`, `cubic_to`, `close`), formas (`add_round_rect`, `add_circle`, `add_capsule`, `add_arc_stroke`) e atalhos (`fill_round_rect`, `fill_circle`, `stroke_line`, `stroke_round_rect`). Compõe no Canvas respeitando alfa e clip.

### `ttf.ofs`
Fontes TrueType em OFS puro: `ttf.load(caminho)`, `ttf.draw(cv, fonte, tamanho, x, linha_base, texto, cor)`, `ttf.width`, `ttf.ascent`/`descent`/`line_height`, `ttf.ellipsize`, `ttf.draw_centered`. UTF-8, glifos compostos (acentos), cache e posicionamento subpixel. Texto em várias linhas: `ttf.wrap(fonte, tamanho, texto, largura_max)` quebra por palavras e devolve `Array<obsidian>` (respeita `\n`); `ttf.draw_wrapped(cv, fonte, tamanho, x, y, largura_max, altura_linha, texto, cor, max_chars)` desenha o texto quebrado a partir do topo `y` e devolve o número de linhas (`max_chars < 0` desenha tudo; útil para efeito de máquina de escrever). Outlines **CFF** (OpenType/PostScript, Type 2 charstrings com subrs locais/globais e fontes CID com FDArray/FDSelect, hints ignorados) além de `glyf`. **Coleções TTC**: `ttf.load_face(caminho, i)`, `ttf.load_face_named(caminho, "CJK JP")` (procura no nome da face), `ttf.face_count`. **Fallback por glifo**: `ttf.set_fallback(fonte)` ou `ttf.set_fallback_file(caminho, nome_da_face)` (carrega só quando faltar o primeiro glifo); `draw`/`width`/`wrap`/`ellipsize` usam o fallback quando a fonte não tem o caractere; `ttf.has_glyph(fonte, cp)`. O cache de glifos rasterizados recomeça ao passar de `ttf.pool_limit` pixels (`ttf.clear_cache()`). Ex.: Roboto + `/system/fonts/NotoSansCJK-Regular.ttc` no Android para japonês e setas.

### `x11win.ofs`
Janela X11 nativa: `open`, `present(canvas)`, `poll()` → `EV_KEY`/`EV_MOUSE_DOWN`/`EV_MOUSE_UP`/`EV_MOUSE_MOVE`/`EV_WHEEL`/`EV_RESIZE`/`EV_CLOSE`, campos `ev_x`, `ev_y`, `ev_button`, `ev_key` (keysym), `ev_text` (UTF-8, com teclas mortas pt-BR), `ev_mods`; `set_cursor`, `set_icon`, `set_title`, `now_ms`, `sleep_ms`.

Para o programa escolher X11 ou Wayland sozinho, use `ofswin.ofs` (seção própria, abaixo do `wlwin.ofs`).

**MIT-SHM:** `present` manda o quadro por memória compartilhada com o servidor X (`XShmPutImage`), sem copiar os pixels pelo socket. A extensão é aberta com `dlopen("libXext")`. Se ela não existir, se o `DISPLAY` for remoto (que não seja `:N` nem `unix:`) ou se o X recusar o `XShmAttach`, o `present` cai sozinho para o `XPutImage`. `OFS_X11_SHM=0` força o `XPutImage` (para depurar ou comparar). `x11win.shm_active()` diz qual caminho está em uso. A imagem compartilhada é recriada quando o canvas muda de tamanho e liberada em `close()`. Medição: `ofs/tests/gpu/perf.sh`.

### `wlwin.ofs`
Janela Wayland nativa, com a mesma interface pública do `x11win`: `open(titulo, w, h)`, `present(canvas)`, `poll()` → `EV_*`, campos `ev_x`, `ev_y`, `ev_button`, `ev_key`, `ev_text`, `ev_mods`, `width()`, `height()`, `set_title`, `set_cursor`, `set_icon`, `now_ms`, `sleep_ms`, `is_open`, `mouse_x`, `mouse_y`, `close`. Bibliotecas carregadas com `dlopen` (nada é ligado no binário): `libwayland-client.so.0` (obrigatória), `libxkbcommon.so.0` (teclado), `libwayland-egl.so.1` (EGL) e `libwayland-cursor.so.0`. O xdg-shell vem de `ofs/stdlib/wl_xdg_shell.ofs`, gerado por `ofs/tools/wlscan.ofs` a partir do XML do protocolo (as tabelas `wl_interface`/`wl_message` são montadas em memória na primeira abertura).

- **Apresentação:** buffers `wl_shm` (memfd + mmap) com dois slots. `present` não espera o compositor: se os dois slots estão com o compositor, o quadro é descartado (`skipped()` conta). `presented()` e `frames_done()` dão os contadores (callbacks de quadro).
- **Escala (HiDPI):** `width()`/`height()` e as coordenadas do mouse são lógicas. `scale()` vem do `wl_output`. Para sair nítido, crie o canvas com `width()*scale()` por `height()*scale()`: nesse caso `present` aplica `set_buffer_scale`.
- **Decoração:** pede a decoração do servidor (`xdg-decoration`, usada pelo KDE e pelo wlroots); `server_decorations()` diz se o servidor aceitou. Sem `xdg-decoration` (GNOME), usa **libdecor** (`libdecor-0.so.0`, carregada com `dlopen`) quando ela existe: o libdecor cria o papel xdg e desenha a barra. Sem libdecor, a janela fica sem barra. `decor()` diz o caminho em uso: `"server"`, `"libdecor"` ou `"none"`. Para forçar: `OFS_WL_DECOR=libdecor` usa o libdecor e `OFS_WL_DECOR=xdg` usa o caminho xdg.
- **Teclado:** o keymap vem do compositor (xkbcommon); teclas mortas e texto seguem a mesma regra do `x11win`. Sem repetição no servidor no Wayland: a repetição é feita pelo cliente com `repeat_info`.
- **libc:** `dlfcn`, `stdlib`, `time`, `unistd` e `sys/mman` entram por `attach {xenolith:...}`; `close` vai como `_c_close` (o nome `close` colide com `wlwin.close()`), e `memfd_create` vem pelo `wl_gnu_mman.h` (um cabeçalho de apoio em `ofs/stdlib/` que define `_GNU_SOURCE`, sem variável de ambiente). Os `wl_*` continuam por `dlsym`.
- **net** (Linux/macOS): `memcpy` e `memset` entram por `attach {xenolith:string.h}` (antes eram `extern`); `net_windows` faz o mesmo no alvo Windows. `memfd_create` em `wlwin` vem pelo `wl_gnu_mman.h` (define `_GNU_SOURCE` no arquivo).
- **GPU (EGL):** `wlwin.wl_display_ptr()` devolve o `wl_display*` e `wlwin.egl_window(w, h)` cria o `wl_egl_window` sobre a superfície (0 se `libwayland-egl` faltar). Usado pelo backend de GPU quando ele existir.
- **Cursor:** `set_cursor(forma)` troca o cursor visível com `libwayland-cursor`: carrega o tema (`XCURSOR_THEME`, ou o padrão do sistema) no tamanho `XCURSOR_SIZE` (padrão 24) e envia `wl_pointer.set_cursor` com o serial do último `enter`. As formas são as do `x11win`: `CURSOR_ARROW` (`left_ptr`), `CURSOR_HAND` (`hand2`, ou `pointer`) e `CURSOR_TEXT` (`xterm`, ou `text`). Com o ponteiro fora da janela, a forma fica guardada e vale no próximo `enter`.
- **Roda e foco:** cada passo discreto da roda (`axis_discrete`) vira um `EV_WHEEL`; o touchpad, que não manda passos, acumula o `axis` e sai um `EV_WHEEL` a cada 10 unidades. Os botões são os do X11 (vertical 1 para baixo, horizontal 2 para a direita). Cada `configure` do compositor (ao mapear, redimensionar ou ativar a janela) gera `EV_EXPOSE`, como o `Expose` do X11, para quem desenha por evento receber o primeiro quadro.
- **Limitações:** `set_icon` não tem efeito (no Wayland o ícone vem do arquivo `.desktop`). Sem `xdg-decoration` e sem libdecor, a janela não tem barra de título. A barra do libdecor depende do plugin instalado (`libdecor-gtk` ou `libdecor-cairo`).

### `ofswin.ofs`
Seletor de janela com a mesma interface do `x11win` e do `wlwin`, para o programa não precisar saber qual servidor gráfico está rodando. Escolha do backend:

1. `OFS_WINDOW=x11`, `OFS_WINDOW=wayland` ou `OFS_WINDOW=cocoa` força a escolha;
2. senão, macOS (o AppKit está instalado): cocoa (`cocoa_macos.ofs`), antes do `DISPLAY`, porque o XQuartz pode definir `DISPLAY` no Mac;
3. senão, `WAYLAND_DISPLAY` definido: Wayland;
4. senão, `DISPLAY` definido: X11.

Se o Wayland falhar sem escolha forçada e `DISPLAY` existir, tenta o X11. `ofswin.backend()` devolve `"x11"`, `"wayland"`, `"cocoa"` ou `"none"`. Funções: `open`, `close`, `is_open`, `width`, `height`, `scale` (1 no X11; no macOS o `backingScaleFactor`, 2 na tela Retina), `dpi` (pontos por polegada: 96 = escala 1; X11 lê `Xft.dpi`, Windows `GetDpiForWindow`; `OFS_DPI` força), `set_min_size` (tamanho mínimo da janela; pontos no macOS), `clipboard` (texto da área de transferência, pela própria janela: Wayland `wl_data_device`, X11 seleção `CLIPBOARD`, Windows `CF_UNICODETEXT`, macOS `NSPasteboard`), `set_clipboard` (põe texto; no X11 e no Wayland a janela vira dona e entrega o texto pelo `poll()`, então o laço de eventos precisa continuar rodando), `mouse_x`, `mouse_y`, `set_title`, `set_cursor`, `set_icon`, `exe_dir` (pasta do executável: `/proc/self/exe` no Linux, `GetModuleFileNameW` no Windows, `_NSGetExecutablePath` no macOS; "" se não der), `shm_active`, `present`, `poll`, `now_ms`, `sleep_ms`. Os campos `ofswin.ev_*` são copiados a cada `poll()`: leia-os de `ofswin`, não de `x11win`/`wlwin`. Arquivo arrastado para a janela vira `EV_DROP` (10): o caminho em `ev_text` (UTF-8) e a posição em `ev_x`/`ev_y`, um evento por arquivo (X11 pelo protocolo XDND, Wayland pelo `wl_data_device`, Windows pelo `WM_DROPFILES`, macOS por uma subclasse da view com `performDragOperation:`).

**Quem usa:** `oal_x11.ofs` (janela de celular da OAL) abre pelo `ofswin`, em Wayland ou X11 conforme a escolha acima. `oll_x11.ofs` (editor/IDE de desktop, também o visor de `.oll` do `ofs run`) desenha com `canvas`, `raster` e `ttf` e apresenta pelo `ofswin`: Wayland nativo ou X11, conforme a escolha acima. Fontes: Inter e DejaVu pelos caminhos do sistema (Droid como último recurso); `OFS_OLL_FONT`, `OFS_OLL_FONT_BOLD` e `OFS_OLL_FONT_MONO` trocam por um `.ttf`. `OFS_OLL_BACKEND=xlib` volta ao caminho antigo (Xlib/Xft; precisa de `DISPLAY`, ou XWayland). `OFS_OLL_SHOT=<arquivo.ppm>` salva um quadro e sai (só no canvas). Limites: o `oll_path` do `run_window` ainda não é lido (todo `.oll` abre o mesmo IDE); a roda do mouse é ignorada no canvas (no X11 antigo ela também disparava um clique); o build ainda liga `libX11`. Testes: `bash ofs/tests/oll/run.sh`. `ofswin.decor()` devolve `"wm"` no X11 (o gerenciador de janelas desenha a barra).

```
ofswin.open("Meu App", 1280, 800)
while (ofswin.is_open()) {
    forge ev = ofswin.poll()
    while (ev != 0) { ... ev = ofswin.poll() }
    ofswin.present(cv)
    ofswin.sleep_ms(8)
}
```

**Atenção:** o `ofswin` liga o `x11win`, então o build precisa de `libX11` (o `ofs build` liga `-lX11` quando o pacote de desenvolvimento existe). Num sistema só com Wayland e sem `libX11` de desenvolvimento, o link falha mesmo rodando no Wayland. Carregar o X11 também por `dlopen` fica para depois, pois exige mudar o `x11win.ofs`.

**macOS:** no build para macOS o link não exige `libX11`: o `ofs build` passa `-Wl,-undefined,dynamic_lookup` (só no Darwin), porque os símbolos de X11 e Wayland que o `ofswin` liga ficam sem uso. A janela cocoa não usa `-framework`: o AppKit e o objc entram por `dlopen`/`dlsym` (ver `cocoa_macos.ofs`). **Variante macOS:** com `OFSCC_TARGET` apple, darwin ou macos, `attach {ofswin}` (nome curto) escolhe `ofswin_macos.ofs`: a mesma API, só com o cocoa, sem `x11win` nem `wlwin` (então não pede cabeçalhos de X11 no build). `attach {F:ofswin.ofs}` sempre pega o arquivo base. Sem `OFSCC_TARGET`, vale o arquivo base. `oal_x11`, `oll_x11` e `oal_macos` usam `attach {ofswin}`.

#### No Windows: `win32win.ofs` e `ofswin_windows.ofs`

No alvo Windows (`ofs build --target windows`), `attach {ofswin}` pega a variante `ofswin_windows.ofs`, com o backend Win32 (`win32win.ofs`): a mesma API, sem X11, Wayland nem cocoa. `ofswin.backend()` devolve `"win32"`. user32, gdi32 e kernel32 entram por `LoadLibraryA`/`GetProcAddress` (nada novo no link; funciona com o C runtime do sistema e no `--nolibc`, que importa só `KERNEL32`). O `present` copia o `Canvas` (`0xFFRRGGBB` = o DIB de 32 bits do Windows) e desenha com `SetDIBitsToDevice`; o mesmo quadro redesenha a janela quando ela é coberta. Teclas no padrão X11 (`ev_key` = keysym, letras em minúsculo) e texto em UTF-8 (`ev_text`, com acentos, AltGr, teclas mortas e pares substitutos); mouse com botões 1/2/3, roda em `EV_WHEEL` e `EV_LEAVE`. Fechar pelo X vira `EV_CLOSE` e a janela só fecha com `close()` (dá para perguntar "salvar?"). O processo é DPI-aware (`scale()` = 1: um pixel do canvas = um pixel da tela). Limites: `set_icon` não faz nada; arrastar a borda mostra o último quadro até soltar.

Os apps OAL também abrem no Windows: `ofs build --target windows app.oal` usa `oal_windows.ofs` (pela variante `oal_x11_windows.ofs` do código gerado), com a fonte Segoe UI (Arial ou Tahoma como reserva; `OAL_FONT` e `OAL_FONT_BOLD` trocam).


### `cocoa_macos.ofs`
Janela nativa do macOS (AppKit), com a mesma interface do `x11win` e do `wlwin`. O `ofswin` a usa no backend `cocoa`. Não precisa de `-framework`: AppKit, libobjc e CoreGraphics são abertos com `dlopen`, e as mensagens Objective-C saem por `dlsym` e chamadas `objc_msgSend` tipadas (structs como `NSRect` não passam por valor: a janela é criada por `NSInvocation` e o tamanho sai de `NSValue`; a ABI de struct por valor do Rift vale só para `extern`/`rift` declarados pelo nome, não para a chamada pelo endereço de `dlsym`). Funções: `open`, `close`, `is_open`, `width`, `height`, `mouse_x`, `mouse_y`, `set_title`, `set_cursor`, `set_icon`, `present`, `poll`, `now_ms`, `sleep_ms` e `selftest()` (confere as chamadas tipadas, sem abrir janela). `present` copia o `Canvas` (0xFFRRGGBB) para o `CALayer` da janela como `CGImage`. Eventos: teclado (teclas do macOS viram keysym do X11 em `ev_key`; `ev_text` traz o texto, sem malloc por tecla, e Ctrl ou Cmd não geram texto), mouse (y medido do topo da área de conteúdo, porque o AppKit mede do canto inferior), roda, fechar e redimensionar. `set_cursor` troca o `NSCursor` (seta, mão ou I-beam). Retina: `scale()` devolve o `backingScaleFactor` (2), o programa desenha o canvas em `width()*scale()` × `height()*scale()` e a camada encaixa nos pontos (`contentsScale`); `set_min_size` usa `setContentMinSize:`. Limites: `set_icon` não faz nada e a barra de título é a do macOS (`decor()` = `"wm"`). Não há Mac nesta máquina de desenvolvimento: a validação é o job `test-macos-cocoa` do CI (`.github/workflows/release.yml`).

### `oll_macos.ofs`
Entrada do IDE OLL no macOS: `oll_macos.run_window(oll_path)` chama `oll_x11.run_window`, que desenha com `canvas` e apresenta pelo `ofswin` (no macOS, pelo backend cocoa). As fontes são as do Linux quando existem; sem elas, `oll_x11` usa as fontes do sistema do macOS (Arial e Courier New em `/System/Library/Fonts/Supplemental/`).

### `oal_macos.ofs`
Backend desktop da OAL no macOS: a mesma janela de celular do `oal_x11.ofs`, com as fontes do macOS e a janela cocoa (`OFS_WINDOW=cocoa` força). Sem áudio: o oal desktop ainda não tem saída de som em nenhuma plataforma de desktop.

### `icons.ofs`
Ícones vetoriais 24×24: `icons.draw(cv, icons.BACK, x, y, tamanho, cor)` e `icons.draw_centered`. Constantes `BACK`, `FORWARD`, `RELOAD`, `HOME`, `PLUS`, `CLOSE`, `LOCK`, `INFO`, `STAR`, `MENU`, `SEARCH`, `GLOBE`, `DOWNLOAD`, `HISTORY`, `SETTINGS`, `PROFILE`, `STOP`, `FILE`, `BOOKMARK`, `SHIELD`, `PLUGIN`, `SAVE`, `FOLDER`, `PLAY`, `HAMBURGER`, `GAMEPAD`; `icons.by_name("plugins")` aceita nomes e apelidos (`import`, `load`, `config`...). Ícones de interface adicionados para o OAL e o Moon: `AUTO`, `SKIP`, `BACKLOG`, `EYE`, `EYE_OFF`, `ROTATE`, `PORTRAIT`, `LANDSCAPE`, `TRASH`, `EDIT`, `IMAGE`, `VOLUME`, `TEXT`, `PALETTE`, `CHECK`, `STORAGE`, `KEYBOARD`, `BACKSPACE`, `SHIFT`, `PAUSE`, `JOYSTICK`, `SPACE`, `CHEVRON`, `RESIZE`, `TABS`. Ícones de **motor/engine** de jogo: `WINDOWS` (janela de programa de PC), `RENPY` (balão de fala: visual novel), `UNITY` (cubo isométrico: motor 3D), `MOON`, `UNKNOWN`. `icons.by_name` aceita também nomes em português (`lixeira`, `retrato`, `paisagem`, `teclado`, `joystick`...).

### `svg.ofs`
Lê SVG de ícone e o rasteriza com o `raster.ofs`, tingido na cor pedida (como o `icons.ofs`), com cache por (ícone, tamanho). `svg.load(texto) -> ic` lê um SVG (devolve `-1` se não for SVG); `svg.draw(cv, ic, x, y, tamanho, cor)` e `svg.draw_centered(cv, ic, bx, by, bw, bh, tamanho, cor)` desenham; `svg.alpha(ic, tamanho, dst)` grava a cobertura em `tamanho*tamanho`; `svg.count()` diz quantos ícones foram lidos. Suporta `path` (`M L H V C S Q T A Z`, absolutos e relativos, com comando implícito), `rect` (com `rx`), `circle`, `ellipse`, `line`, `polyline`, `polygon`, `g`, `transform` (`translate`, `scale`, `matrix`, `rotate`), `style="fill:…;stroke:…"`, `none` e herança de `svg` e `g`. Cores são ignoradas (vale a cor pedida); `opacity`, `fill-opacity` e `stroke-opacity` valem. Gradientes, máscaras, texto e imagens são ignorados, junto com `defs`, `metadata` e os blocos do Inkscape. O `oal_runtime.ofs` usa o `svg.ofs` para `icon="arquivo.svg"` (ver [OAL_REFERENCE.md](OAL_REFERENCE.md)).

### `android.ofs`
Backend Android em OFS puro (NativeActivity, aarch64, API 26+): exporta `ANativeActivity_onCreate`, liga os callbacks com `fault_addr`, entrada por `AInputQueue_attachLooper`, frames por `AChoreographer`. O programa define `android_event(ev)`. Funções: `lock`/`unlock_post`/`fill_rect`/`blit` (ANativeWindow RGBA), `request_frame`, `finish`, `set_orientation` (JNI), `internal_data_path`, `external_data_path`, `log`/`log_tag`. Ver [ANDROID.md](ANDROID.md).

### `oal_runtime.ofs`, `oal_android.ofs`, `oal_x11.ofs`, `oal_macos.ofs`
Runtime da OAL: widgets de toque (barra, botão, ícone, lista, grade, cartão, `fab`, D-pad), estilos com estado pressionado e opacidade, rolagem, navegação, retrato/paisagem, desenhados em `canvas`/`raster`/`ttf`/`icons` sobre o núcleo de layout do `oll.ofs`. `oal_android.ofs` é o backend Android; `oal_x11.ofs` (janela de celular no desktop) é experimental; abre pelo `ofswin` (Wayland ou X11; `OFS_WINDOW` força a escolha). Ver [OAL_REFERENCE.md](OAL_REFERENCE.md).

### `wav.ofs`
Decodificador WAV (RIFF) em OFS puro, sem dependência de plataforma: `wav.load(caminho)` (`-1` se falhar), `wav.decode(ptr, tamanho)`, `wav.pcm(s)` (ponteiro para amostras i16 intercaladas), `wav.frames`, `wav.channels`, `wav.rate`, `wav.free`. Suporta PCM 8/16 bits e Microsoft ADPCM. `wav.from_pcm(ptr, quadros, canais, hz)` registra um PCM i16 já na memória.

### `audio_android.ofs`
Saída de som com AAudio (Android 8+): `audio.open()` (44,1 kHz, estéreo, i16), `audio.play(canal, som, loop)`, `stop`, `stop_all`, `set_volume(canal, 0-100)`, `set_master`, `playing`, `pause`/`resume`/`close` e `audio.pump()` uma vez por quadro. O mixer roda na thread de áudio e só usa memória crua; a CLI linka `-laaudio` com `ofs build --target android`. Ver [ANDROID.md](ANDROID.md). `audio.position(canal)`: quadros já tocados do som do canal (relógio para sincronizar vídeo).

### `avi.ofs`
Leitor AVI (RIFF/OpenDML) e decodificador **Microsoft Video 1** (CRAM/MSVC, 16 bits) em OFS puro: `avi.open(caminho)`, `codec` (FourCC), `supported`, `width`/`height`/`frames`/`us_per_frame`, `avi.decode(v, quadro, dst)` (0xRRGGBB por pixel; sequencial, quadros delta), `audio_format`/`audio_channels`/`audio_rate`/`audio_bits`, `read_audio` (PCM de todos os blocos `##wb`) + `audio_bytes`, `close`. Cada quadro é lido do disco na hora. Saída igual bit a bit à do ffmpeg. Outros codecs (Xvid/MPEG-4, Indeo) não são decodificados.

### `hashmap.ofs` e `map.ofs`
Tabela hash inteiro→inteiro: `hashmap.new(cap)`, `set`, `get(m, chave, padrao)`, `has`, `count`, `clear`, `remove(m, chave)`. Não use `_empty()` nem `_tomb()` como chave.

Para uso tipado com genéricos, `map.ofs` expõe `Map<K, V>` e `map.new<K, V>()` sobre `textmap`/`hashmap`: `set`, `get(k, padrao)`, `get_or`, `has`, `remove`, `len`, `clear`, `keys`, `values`.

### `tls.ofs` e `tls_windows.ofs`
Conexões TLS/HTTPS sem exigir `-lssl` no link: `tls.ofs` carrega OpenSSL em execução via `dlopen`/`dlsym`, e `tls_windows.ofs` usa SChannel nativo do Windows (`secur32.dll`). API: `tls.connect(fd, host)` (SNI + verificação de certificado), `tls.send`, `tls.recv_all` (`tls.last_len`), `tls.close`, `tls.last_error`.

### `http.ofs`
Cliente HTTP/1.1 e HTTPS (`attach {net}`, `attach {tls}`): `http.request(method, url, headers, body)` e `http.fetch(url)` devolvem `HttpResponse` (`status`, `headers`, `content_type`, `body`, `body_ptr`, `body_len`, `error`), com suporte a DNS IPv4/IPv6, redirecionamentos (`resolve_redirect`, 301/302/303/307/308), `Transfer-Encoding: chunked` (`decode_chunked`, `decode_chunked_buf`) e `header_get`. Também expõe `parse_url` e `response`/`parse_status_code`/`extract_body`. Em `net.ofs`/`net_windows.ofs`, `tcp_connect_host` resolve DNS IPv4/IPv6 e `tcp_send_bytes` envia buffers binários.

### `websocket.ofs`

Cliente WebSocket nativo para Linux, com uma conexão por processo. Compile com `--libc` e disponibilize OpenSSL no sistema. `websocket.connect(url)` aceita `ws://` e `wss://`. Use `send_text(texto)` ou `send_binary(ptr, tamanho)` e termine com `close()`.

`websocket.receive(ms)` espera pelo início do próximo quadro. Devolve 1 para texto, 2 para binário, 0 para espera ou controle e -1 para desconexão. Leia `websocket.data` e `websocket.size` antes de receber novamente. Para binários, use o tamanho em bytes, pois pode haver zeros. O cliente recompõe fragmentos até 8 MiB, responde a ping e expõe `close_code` e `error`. A leitura de um quadro iniciado pode ultrapassar o tempo de espera inicial.

### `discord.ofs`

Cliente do Gateway v10 em JSON para um bot. Usa a conexão de `websocket` e o pool global de `json`. Compile o [exemplo de eventos](../ofs/examples/discord_events.ofs) com `ofs/dist/ofs build ofs/examples/discord_events.ofs --libc -o /tmp/discord-events` na raiz do repositório. Execute com `DISCORD_TOKEN` definido no ambiente.

- `discord.connect(token, intents)` inicia a autenticação. Aguarde o evento `READY` para confirmar. Para entradas de membros, use `discord.GUILDS | discord.GUILD_MEMBERS` e habilite Server Members Intent no portal do Discord.
- Chame `discord.next_event(1000)` continuamente para atender os heartbeats. Um retorno positivo ou zero identifica o objeto JSON de dados e `discord.event` contém o tipo. Consuma o objeto antes da próxima chamada, que pode limpar o pool. Deixe tarefas demoradas fora desse laço.
- O retorno -2 indica espera ou controle. Para -1, consulte `discord.error` e `discord.fatal`. Se a falha for transitória, aguarde e use `discord.reconnect()` para retomar a sessão. `discord.close()` encerra a conexão e descarta a sessão.
- `discord.send_message(canal, texto)` desativa menções. `discord.webhook(id, segredo, payload_json)` e `discord.webhook_png(id, segredo, payload_json, ptr, tamanho)` recebem JSON já serializado. Use `attachment://welcome.png` para o anexo e defina `allowed_mentions` no payload. As funções devolvem o status HTTP, 0 em falha de transporte ou -1 para argumentos inválidos. Trate limites de envio no aplicativo.

### Android e vídeo

`android_input.ofs` abre o teclado do sistema com `ainput.open(titulo, texto, multiline)`. Chame `ainput.poll()` a cada quadro. O resultado é 0 enquanto aberto, 1 ao confirmar e 2 ao cancelar. O compilador inclui `geophone.ofs` automaticamente em `ofs build --target android --refract` para edição ao vivo.

`mpeg4v.ofs` decodifica MPEG-4 Part 2. Verifique o cabeçalho com `mpeg4v.probe`, envie cada bloco AVI a `mpeg4v.decode_chunk`, retire os quadros disponíveis com `mpeg4v.take` e converta com `mpeg4v.to_rgb`.

Módulos internos de portabilidade — `net_none.ofs`, `fs_abi_macos.ofs`, `fs_abi_macos_x86_64.ofs`, `fs_sys_windows.ofs`, `xenolith_macho.ofs`, `xenolith_pe.ofs`, `xenolith_pe_win.ofs`.

### `png.ofs`
Decodificador PNG em OFS puro (inflate/zlib próprio): `png.load(caminho)`, `png.width`, `png.height`, `png.draw(cv, img, x, y, w, h)`, `png.draw_cover`, `png.draw_region`. Pixels em `0xAARRGGBB`.

### `zip.ofs`
Ler e criar `.zip` em OFS puro (inflate do `png.ofs` e deflate LZ77 + Huffman fixo `method = 8`): `zip.open(caminho)`, `count`, `name(i)`, `size(i)`, `comp_size(i)`, `method(i)`, `is_dir(i)`, `find(nome)`, `read(i)` (`zip.data_ptr`/`data_len`, `free_data`), `read_text(nome)`, `extract(i, destino)`, `extract_all(pasta)` (recusa `..` e caminhos absolutos; confere CRC), `close`; escrita: `set_compress(on)` (comprimido por padrão), `create`, `add_file`, `add_text`, `add_bytes`, `finish`. Sem zip64/criptografia. `png.inflate_raw` expõe o inflate cru.
**Extração em blocos** (não trava a interface): `zip.xbegin(i, destino, hash)` abre a entrada; chame `zip.xstep(bytes)` ou `zip.xstep_ms(ms)` (um por quadro) até devolver `1` (gravado, CRC conferido, `zip.x_sha` com o sha256 se `hash`) ou `-1` (`zip.last_error`; o arquivo parcial é apagado); `zip.xpct()` dá 0..100 e `zip.xabort()` cancela. O inflate retoma de onde parou (`png.inflate_begin/inflate_step/inflate_take/inflate_abort`) e tem estado próprio, então `png.load` pode rodar entre os passos.

### `sha256.ofs`
`sha256.file(caminho)` e `sha256.bytes(ptr, n)` (64 hex minúsculos; blocos de 64 KB), `sha256.crc32_update(crc, ptr, n)`.

### `android_http.ofs`, `android_webview.ofs`
HTTP/HTTPS por `HttpURLConnection` via JNI e WebView em tela cheia num `Dialog`, sem Java nosso. Ver [ANDROID.md](ANDROID.md). `icons.ofs` ganhou `RPGM` e `TYRANO`; `oal_runtime.ofs` ganhou `colorpicker`, `set_palette_full`, `hsv_to_rgb`.

## 4. Módulos de Baixo Nível e Sistema

### `xenolith.ofs` (memória, texto e alocador nativos, X2)

Funções de memória, texto e alocação escritas em OFS, dentro do runtime `magma` (`ofs/stdlib/runtime/xen_mem.ofs`, `xen_str.ofs` e `xen_alloc.ofs`), sem copiar código da glibc, da musl ou de outra libc. `attach {xenolith}` só declara as assinaturas:

- Memória: `xen_memcpy` (sem sobreposição), `xen_memmove` (aceita sobreposição), `xen_memset` (o `c` é um byte) e `xen_memcmp` (bytes sem sinal: 200 é maior que 100).
- Texto (terminado em 0): `xen_strlen`, `xen_strcmp`, `xen_strncmp`, `xen_strchr` (devolve `null` se não achar) e `xen_strdup`.
- Alocador: `xen_alloc` (sempre zerado), `xen_realloc` e `xen_free`. Um bloco de `xen_alloc` só se libera com `xen_free` (ou `xen_realloc`). `xen_free` e `xen_realloc` também aceitam blocos da libc, e `xen_strdup` devolve um bloco da libc, que pode ser liberado com `ofs_free`.

```
attach {xenolith}

core main() {
    forge p: *stone = xen_alloc(64)
    echo(xen_memcmp(p, p, 64))
    xen_free(p)
}
```

As funções nativas não entraram no caminho quente do runtime: `ofs_alloc`, `ofs_str_len` e `ofs_str_concat` continuam na libc. Nos builds de Linux e Windows o runtime é montado em `-O0`, e as versões em OFS ficaram mais lentas (veja [PERFORMANCE](PERFORMANCE.md)).

**Camada de sistema (X2, parte 2).** Arquivos e tempo, em `ofs/stdlib/runtime/xen_sys.ofs` (POSIX: Linux e macOS) e `xen_sys_windows.ofs` (API Win32, kernel32). O `magma` carrega a versão da plataforma; a interface é a mesma:

- `xen_open(path, mode)`: `mode` 0 lê, 1 cria ou trunca. Devolve o descritor, ou `-1`.
- `xen_read(fd, buf, n)` e `xen_write(fd, buf, n)`: bytes lidos ou escritos, ou `-1`.
- `xen_seek(fd, off, whence)`: `whence` 0 é o início, 1 a posição atual e 2 o fim; devolve a nova posição.
- `xen_close(fd)`, e `xen_size(path)` (tamanho do arquivo, ou `-1` se não abre).
- `xen_now_ns()`: relógio monotônico em nanossegundos (só as diferenças valem); `xen_time()`: segundos desde 1970; `xen_sleep_ns(ns)`.

No Linux e no macOS a camada chama os wrappers POSIX com nome próprio (`read`, `open`, `lseek`, `clock_gettime`...), e não a `syscall()` da libc, que é variádica. Uma syscall direta por `quartz` foi testada no x86-64 e funciona, mas não entrou: o `attach` não escolhe o arquivo por arquitetura, e um `quartz` x86 não compila no aarch64 (Android e Termux). No macOS, `clock_gettime` tenta o relógio 1 (Linux) e, se falhar, o 6 (macOS). `fs`, `chrono` e `pulse` ainda não usam a camada: a troca só entra se não piorar o desempenho.

**Android e Termux (30/11).** No Termux o `ofs build` também liga sem libc (`OFS_LIBC=auto`), exceto quando o programa usa resolução por nome ou fuso (`getaddrinfo`, `localtime`, `mktime`, `strftime`...): o Android não tem `/etc/resolv.conf` nem zoneinfo, e esses casos seguem com a libc do bionic. Os módulos Android leem os cabeçalhos do NDK pelo `xenolith`; o que ficou à mão, e por quê, está em [ANDROID.md](ANDROID.md).

**Rede e threads (X2, parte 3).** Em `xen_sys.ofs` (POSIX) e `xen_sys_windows.ofs` (Winsock e Win32), com a mesma interface:

- `xen_socket(domínio, tipo, proto)`, `xen_reuse(fd)` (SO_REUSEADDR), `xen_bind(fd, host, porta)`, `xen_listen(fd, fila)`, `xen_accept(fd)`, `xen_connect(fd, host, porta)`, `xen_send(fd, buf, n)` e `xen_recv(fd, buf, n)`. `xen_close(fd)` fecha socket e arquivo. IPv4 e IPv6: `host` é `"a.b.c.d"`, `"::1"` ou `"localhost"`; em `xen_connect` e `xen_bind` a família é a do próprio `fd`. Erro é `-1`.
- `xen_connect_host(host, porta)` e `xen_listen_host(host, porta, fila)` criam o socket e tentam os endereços do `getaddrinfo` na ordem (IPv6 e IPv4); devolvem o descritor, ou `-1`.
- `xen_thread_create(fault_addr(vein), arg)` roda uma vein `vein(stone) -> stone` numa thread e devolve o identificador; `xen_thread_join(h)` espera e libera. Só no nativo: o `ofs run` não cria threads sobre veins interpretadas.
- `xen_mutex_new()`, `xen_mutex_lock(m)`, `xen_mutex_unlock(m)` e `xen_mutex_free(m)`.

Limites: o `sockaddr_in`/`sockaddr_in6` do macOS (com `sin_len`) e o `SO_REUSEADDR` dele não foram validados, porque não há Mac aqui; `xen_send` pode disparar SIGPIPE em conexão fechada. Testado: `ofs/tests/regress/xenolith_net` e `xenolith_net6` (IPv6 em `::1` e `localhost`) nos dois modos no Linux, `xenolith_thread` no nativo; no Windows, `xenolith_net6` compilado e ligado com mingw, sem rodar no wine (o `ulimit -v` impede o wine de subir).

### `audio_desktop.ofs` (saída de som no desktop)

A mesma API do `audio_android.ofs`, no namespace `audio`: `open`, `play`, `stop`, `stop_all`, `set_volume`, `set_master`, `playing`, `position`, `pump`, `pause`, `resume` e `close`. Extras: `backend()` (nome do backend), `frames_mixed()` e `checksum()` (soma das amostras mixadas, para testes).

O backend vem de `OFS_AUDIO`: `audioqueue` (macOS: AudioToolbox por `dlopen`, AudioQueue com 3 buffers de 1/60 s), `waveout` (Windows: `winmm.dll` por `dlopen`, `waveOutOpen` com um anel de 8 cabeçalhos `WAVEHDR`), `pulse` (libpulse-simple por `dlopen`), `alsa` (libasound por `dlopen`), `wav` (grava em `OFS_AUDIO_FILE`, padrão `ofs_audio.wav`) ou `null`. Sem a variável, a ordem é audioqueue (só no Apple), waveout (só onde existe `winmm.dll`, ou seja, Windows), pulse, alsa e null. Cada `pump()` mistura 1/60 s de som. Com pulse, alsa e waveout a escrita bloqueia e dá o ritmo (o waveout espera o cabeçalho voltar); com wav e null não há relógio, e a saída é igual a cada execução. No macOS a escrita espera um buffer livre da fila, então também marca o ritmo. WASAPI ainda não tem backend, e o `oal` de X11 e macOS não chama o `pump()` sozinho: o app chama.

### `bedrock.ofs`

Primitivas de gerenciamento explícito de memória:

- Alocação e desalocação manual de blocos de memória e células (`bedrock_cell_new`, `bedrock_cell_drop`).
- Operações de leitura e escrita direta em endereços de memória.
- Criação e reciclagem de regiões e arenas de alocação.

### `bedrock_packet.ofs`

Estruturas utilitárias para montagem e parsing de pacotes de dados binários em protocolos de rede.

### `rift.ofs`

Camada do Rift: declaração e chamada de funções nativas de bibliotecas do sistema, pela convenção de chamada do sistema (conhecida tecnicamente como ABI C; não envolve código C).

### `magma.ofs` (Ideia 5: `magma.cast`)
Compilar e carregar um mod OFS com o programa rodando (no `ofs run` e no nativo): `magma.cast(fonte_ou_caminho)` → handle; `magma.cooled(m)`, `magma.crack(m)` (erro do compilador como valor), `magma.vent(m, "nome")` com o tipo de destino (`forge f: vein(stone) -> stone = magma.vent(m, "f")`; assinatura conferida, `null` se não bate), `magma.veins(m)`, `magma.release(m)` (o código fica carregado), `magma.caprock(teto)` (teto dos próximos mods). Quem chama `magma.cast` declara `claim magma`. Precisa do `ofscc` e do clang na máquina; cache dos `.so` por hash do IR em `~/.cache/ofs/magma`. Ver [LANGUAGE_REFERENCE.md](LANGUAGE_REFERENCE.md) (seção 12, `magma.cast`) e `ofs/examples/magma_cast_demo.ofs`.

### `memory_modes.ofs`

Declaração de interfaces experimentais para controle de padrões de acesso a buffers e alocações de sistema.

### `fs.ofs` e `fs_sys*.ofs`

Arquivos e pastas: `fs.exists`, `size`, `read`, `write`, `append`; `is_dir`, `is_file`, `join`, `list` (nomes ordenados) e `walk` (arquivos com caminho completo, recursivo e sem seguir links de pasta); `mkdir`, `mkdir_all`, `remove`, `remove_all`, `rename`, `copy` (binária) e `copy_all`; `cwd`, `is_abs`, `temp_dir(prefix)`, `executable`, `set_executable` e `which`. `attach {fs}` inclui a camada de sistema: POSIX em Linux/Android/macOS, kernel32 e caminhos UTF-16 no Windows. `fs_abi*.ofs` seleciona os offsets do `dirent` por plataforma. No Linux sem libc, `set_executable` usa `chmod` via `fchmodat`.

### `process.ofs` e `process_windows.ofs`

Subprocessos, argumentos e variáveis de ambiente (POSIX `posix_spawnp`/pipes no Linux e `CreateProcessW` no Windows): `process.spawn(cmd, argv)`, `process.spawn_in(cmd, argv, cwd)`, `write`, `close_in`, `read_out`, `read_err`, `read_out_nb`, `read_err_nb`, `poll` (`-2` enquanto executa), `kill`, `pid`, `pid_alive`, `uid`, `wait`, `run(cmd, argv, stdin_data = "") -> ProcResult`, `process.args()`; `env.get`, `env.set`, `env.unset`. No Windows o filho é criado com `CREATE_NO_WINDOW`: programa de console não abre janela (a saída vem pelos pipes), também quando o app é GUI.

No Android (`OFSCC_TARGET=android`) o `attach {process}` pega `process_android.ofs`: a mesma API, mas o `spawn` usa `fork` + `execvp` com um pipe de erro, porque `posix_spawn` só existe a partir da API 28. Um comando que não existe devolve `exit_code` -1, como no Linux.

### `sqlite.ofs`

Binding SQLite 3 via `dlopen`/`dlsym` (`libsqlite3.so.0`): `sqlite.available()`, `open`, `close`, `exec`, `prepare`, `bind_int`, `bind_double`, `bind_text`, `bind_null`, `step` (`sqlite.ROW` / `sqlite.DONE`), `reset`, `finalize`, `col_count`, `col_name`, `col_type`, `col_int`, `col_double`, `col_text`, `last_insert_rowid`, `changes`, `errmsg`.

### `desktop.ofs` e `desktop_windows.ofs`

Integração leve de área de trabalho: área de transferência (`clipboard_set`, `clipboard_get`), seletores de arquivo/pasta (`pick_file`, `pick_dir`, `save_file(titulo, nome)`, com o nome sugerido), notificações (`notify`) e abertura de URL (`open_url`) — Wayland/X11/zenity/kdialog/notify-send/xdg-open no Linux e API Win32 (`user32`/`comdlg32`/`shell32`) no Windows.

### `tablet.ofs` e `tablet_windows.ofs`

Suporte nativo multiplataforma a mesas digitalizadoras (GAOMON, Wacom, Huion, XP-Pen, Veikk, Parblo, Ugee e canetas HID/Windows Ink genéricas): Linux `evdev` (somente leitura, sem capturar o ponteiro) + Wayland `zwp_tablet_v2` (`ofswin.tablet_*`) e Windows Ink `WM_POINTER` / `GetPointerPenInfo` (`tablet_windows.ofs`, selecionado automaticamente em `--target windows`), com hot-plug automático:

- Ciclo de vida: `tablet.open()`, `tablet.poll()`, `tablet.close()`, `tablet.sync_window(in_prox, pressure_1000, tilt_x, tilt_y)`.
- Estado e hardware: `tablet.connected()`, `tablet.name()`, `tablet.detail()`, `tablet.max_pressure()`, `tablet.pad_buttons()`, `tablet.has_tilt()`.
- Caneta ao vivo: `tablet.in_proximity()`, `tablet.tip_down()`, `tablet.is_eraser()`, `tablet.pressure()` (`0..1000`), `tablet.pressure_raw()`, `tablet.set_curve(CURVE_BALANCED | CURVE_SOFT | CURVE_FIRM)`, `tablet.shape_pressure(raw, max_p, curve)`, `tablet.tilt_x()`, `tablet.tilt_y()`, `tablet.abs_x()`, `tablet.abs_y()`.
- Botões e fila de ações: `tablet.next_action()` (`ACT_CONNECTED`, `ACT_DISCONNECTED`, `ACT_ERASER_HOLD_ON`, `ACT_ERASER_HOLD_OFF`, `ACT_ERASER_TAP`, `ACT_ERASER_TOGGLE`, `ACT_UNDO`, `ACT_REDO`, `ACT_TOGGLE_CODE`, `ACT_RUN`, `ACT_NEXT_COLOR`, `ACT_TOGGLE_KBD`, `ACT_DICTIONARY`, `ACT_RADIUS_UP`, `ACT_RADIUS_DOWN`, `ACT_PAD_BTN`) e `tablet.last_pad_btn()`.

### `fuzzy.ofs`

Busca aproximada, ranking estilo VS Code, índice de projeto, busca textual multifile e extrator de esboço de símbolos:

- `fuzzy.score(query, target)`: pontuação de subsequência case-insensitive (`-1` quando não casa).
- `fuzzy.rank(query, items, limit)`: devolve os índices dos melhores resultados ordenados por relevância.
- `fuzzy.walk_files(root, max_files)`: percorre o projeto recursivamente ignorando `.git`, `node_modules`, `__pycache__`, `dist`, `target` e `build`.
- `fuzzy.grep(root, needle, max_hits)`: busca case-insensitive em arquivos de texto, retornando linhas `"relpath\tlinha\tcol\ttrecho"`.
- `fuzzy.outline(body, ext)`: extrai definições (`vein`, `core`, `monolith`, `namespace`, `habit`, `impl`, `screen`, `def`, `class`, `function`, `fn`, `struct`, `func` e títulos Markdown `#`) como `"tipo\tnome\tlinha\toffset"`.
- `fuzzy.tab_field(row, col_idx)`: extrai a coluna `col_idx` de uma linha separada por TAB.

### `obsidian_fx.ofs`

Efeitos visuais vetoriais de obsidiana para `Canvas` e apps `OAL`:

- `obsidian_fx.draw_progress(cv, x, y, w, h, pct, now_ms, scale, tile, mint)`: barra arredondada determinada (`0..100`) ou indeterminada (`pct < 0`).
- `obsidian_fx.draw_stone_drag(cv, x, y, w, h, pct_mil, now_ms, scale, editor_bg, tile, border, mint)`: animação de pedra obsidiana facetada arrastando e rasgando uma fenda luminosa com lascas e faíscas.
- `obsidian_fx.draw_rock_split(cv, cx, cy, prog_mil, now_ms, scale, min_x, max_x, editor_bg, tile, border, mint)`: placas de rocha obsidiana partindo para os lados ao redor de um emblema central.

### `pty.ofs` e `pty_windows.ofs`

Pseudo-terminal nativo + emulador VT100/ANSI 100% em OFS (`/dev/ptmx` no Linux; shell interativo em pipes não-bloqueantes no Windows):

- `pty.open(folder, cols, rows)`, `pty.resize(cols, rows)`, `pty.write(data)`, `pty.poll() -> bool`, `pty.alive() -> bool`, `pty.close()`.
- `pty.screen()`: grade de texto com cursor `▏` pronto para desenho.
- `pty.colors()`: grade paralela de cores ANSI (`' '` padrão ou `'A'..'P'` para 16 cores).
- `pty.cwd()`: diretório atual do shell (`/proc/<pid>/cwd` no Linux).

### `ink_rec.ofs`

Reconhecedor nativo 100% em OFS para os 148 glifos da escrita OFS e escrita à mão latina (classificador em 2 estágios com grade 24×24 fine/broad + HOG 4×4 + tolerância afim a rotações/deslocamentos e cobertura bidirecional):

- `ink_rec.init(tokens, paths)` e `ink_rec.init_hand(font_id)`: pré-computa os bancos de templates via `svg.ofs` / `ttf.ofs`.
- `ink_rec.recognize_glyph(strokes) -> Array<stone>`: top 3 glifos candidatos (com detecção de `^` para maiúsculas).
- `ink_rec.read_symbols(strokes)`: preenche `ink_rec.out_lines` e `ink_rec.out_captions`.
- `ink_rec.sheet_edit(pitch, first_off, hits, ink_data, slice)`: edição local direta sobre a pauta (`out_ok`, `out_begin`, `out_stop`, `out_repl`, `out_lines`).
- `ink_rec.read_hand(strokes, auto_fix, font_id)`: leitura de escrita à mão latina em múltiplas linhas (`out_lines`, `out_uncertain`).

---

## 5. Módulos de Apoio e Compatibilidade

### `test_lib.ofs`

Módulo auxiliar para validação de testes unitários e exemplos da linguagem.

### `ofshtml.ofs`

Módulo legado mantido para compatibilidade reversa com códigos que utilizavam geradores HTML anteriores ao ODL. Projetos novos devem utilizar `odl.ofs`.
