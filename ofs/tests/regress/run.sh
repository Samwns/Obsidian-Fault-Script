#!/usr/bin/env bash
# Regressoes do compilador/runtime (bugs: `core`/`anchor` como nome, `array_get
# as crystal`, `ofs_str_char_at` O(n), metodos de `impl`, `a[i] = v`, tipo do
# elemento de `Array<T>` em parametro/campo, curto-circuito de `&&`/`||`,
# memoria do interpretador por chamada/volta de laco, aliasing de strings com
# concatenacao no lugar, strbuf, crystal -> texto via snprintf,
# intrinsecos fault_*, propagacao `?`, codigo de saida de erro do interpretador,
# FFI do interpretador: extern/rift da libc com int/string/double/variadica,
# veins do runtime nativas, simbolo ausente com rc 1; F2: ponteiro de cada
# largura, `&x` passado ao C, monolith com layout C, callback qsort/bsearch e
# reentrancia; callback com crystal/f32 e f32 no Rift (onda 4,
# ffi_callback_crystal, igual nos dois modos); F3: identificador
# indefinido e `attach` inexistente sao erro de compilacao, `attach {x}` via
# OFS_LIB_PATH e ~/.ofs/libs, `seal` = `anchor`, monolith aninhado, `(cond) as
# stone`, indice fora do limite com mensagem e rc 1; tipos e conversoes no
# typeck: aritmetica mista inteiro/crystal, `a[i]` com o tipo do elemento,
# i64/i16, conversao em forge/argumento/return/compostos, `echo` de variante
# com o nome nos dois modos; combinacoes sem sentido sao [ERRO DE TIPO]; F4:
# operacoes de baixo nivel so dentro de fracture/bedrock/tectonic/abyss, com
# OFS_STRICT_FAULT=1 e [ERRO DE FALHA]; sem ela, [AVISO DE FALHA] no stderr);
# F6: tipos de funcao `vein(T) -> R` (vein como argumento, variavel, campo,
# Array, retorno, chamada indireta, qsort com comparador tipado, externs como
# valor) e os erros de aridade/argumento/retorno/`as` fora de abyss;
# A5.1: contratos (`mineral ... grain`, `bearing`, `settle`): validos nos dois
# modos, [ERRO DE CONTRATO] estatico, violacao em execucao (stderr + rc 1),
# OFS_CONTRACTS=0 (release) sem checagem e `ofs assay` (casos de borda);
# erro de sintaxe num `attach` com o arquivo e a linha dele; OFS_LIB_PATH com
# ';' no Windows; A5.3: arena do `bedrock { }` (valido nos dois modos, o que
# escapa e [ERRO DE ARENA], memoria limitada com 20 mil voltas) e aviso de
# vazamento (OFS_LEAK_WARN=0 silencia); geode (closures): captura por valor
# nos dois modos, erros de captura/laco/C e geode com captura no C em
# execucao (stderr + rc 1); A5.4 + Ideia 4: estrato e permissoes por modulo
# (`stratum crust|fault|abyss`, `claim rift|abyss|quartz`, `caprock` do
# principal): validos nos dois modos, [ERRO DE ESTRATO]/[ERRO DE PERMISSAO],
# [AVISO DE PERMISSAO] sem OFS_STRICT_FAULT e o resumo do `ofs check`;
# Ideia 5 (magma.cast): mod compilado e carregado em execucao nos dois modos
# (valores de vein tipados, cache, recarga do mod editado), erros do mod como
# valor (sintaxe, tipo, assinatura, core main, magma.caprock, release) e
# `claim magma`/`stratum crust`/`caprock` como erro de compilacao.
#   OFSCC_BIN=<ofscc>  (padrao: ofs/dist/ofscc)
#   OFS_TEST_OPT=0|1|2|3|s  -O do nativo e do runtime de teste (padrao 2, igual ao ofs build)
#   OFS_TEST_ALIGN=0..12  alinhamento das funcoes do programa, expoente de 2 (padrao 6, igual ao OFS_ALIGN)
# Cada .ofs com .expected roda no build nativo e no interpretador; o
# str_char_at_1mb usa o runtime compilado de stdlib/runtime/magma.ofs (como
# no Android) e tem limite de tempo.
set -uo pipefail
# limite de memoria: um bug no compilador nao pode derrubar a maquina (OOM)
ulimit -v 4194304
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
# F4: o repositorio compila no modo estrito (operacao de baixo nivel fora de
# bloco e erro); a secao 8 testa o aviso do modo padrao
export OFS_STRICT_FAULT=1
# `;` que falta: os testes nao podem alterar os proprios arquivos; a secao 3d
# testa a correcao numa copia
export OFS_SEMI="${OFS_SEMI:-off}"
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-regress-XXXXXX")"
trap 'rm -rf "$T"' EXIT
# F5: cache dos modulos nativos do quartz (execucao hibrida) so desta rodada
export OFS_QUARTZ_CACHE="$T/quartz"
# X1: cache dos cabecalhos (attach {xenolith:...}) tambem so desta rodada
export OFS_XENOLITH_CACHE="$T/xenolith"
# Nivel de otimizacao do IR e do runtime nos testes, igual ao `ofs build` (OFS_OPT,
# padrao 2). OFS_TEST_OPT=0 volta ao -O0. Com nivel > 0 e clang >= 15 o IR sai sem a
# barreira de laco (OFSCC_LAA_GUARD=0), como faz o launcher.
OPT_LVL="${OFS_TEST_OPT:-2}"
# clang 14 (ponteiros opacos experimentais): -O1/-O2 compilam errado (ver ofs_opt_level no
# launcher); sem OFS_TEST_OPT explicito o teste usa -O0, como o ofs build nesse clang
if [ -z "${OFS_TEST_OPT:-}" ] && clang --version 2>/dev/null | grep -Eq 'version 14\.|clang-1400\.'; then OPT_LVL=0; fi
case "$OPT_LVL" in 0|1|2|3|s) ;; *) echo "OFS_TEST_OPT deve ser 0, 1, 2, 3 ou s (padrao 2)" >&2; exit 2 ;; esac
# Alinhamento das funcoes do programa, igual ao OFS_ALIGN do ofs build (padrao 6; 0 = sem
# alinhamento). So nas ligacoes do IR do programa; o runtime (magma) segue como esta.
ALIGN_N="${OFS_TEST_ALIGN:-6}"
case "$ALIGN_N" in 0|[1-9]|1[0-2]) ;; *) echo "OFS_TEST_ALIGN deve ser 0 a 12 (padrao 6)" >&2; exit 2 ;; esac
if [ "$OPT_LVL" != 0 ]; then
  cmaj="$(clang --version 2>/dev/null | sed -n 's/.*version \([0-9][0-9]*\).*/\1/p' | head -1)"
  case "$cmaj" in ''|*[!0-9]*) ;; *) [ "$cmaj" -ge 15 ] && export OFSCC_LAA_GUARD="${OFSCC_LAA_GUARD:-0}" ;; esac
fi
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }

# log de build que falhou: as linhas-chave (erro, crash do clang/LLVM, passo
# que caiu) e o final, para o CI mostrar a causa e nao so "nao compila"
show_build_log() { # show_build_log <log>
  [ -s "$1" ] || { echo "  (log vazio: $1)"; return; }
  echo "  --- linhas-chave de $(basename "$1") ---"
  grep -E -i 'error|erro|LLVM ERROR|Stack dump|Running pass|Program arguments|PLEASE submit|Segmentation|signal|Assertion|^[0-9]+\.[[:space:]]' "$1" | head -40 | sed 's/^/  /'
  echo "  --- ultimas 40 linhas ---"
  tail -40 "$1" | sed 's/^/  /'
}

# runtime a partir do fonte (magma.ofs)
( cd "$ROOT/ofs/stdlib/runtime" && OFSCC_MODE=ir OFSCC_INPUT=magma.ofs OFSCC_C_OUT="$T/magma.ll" "$OFSCC" ) >"$T/magma.log" 2>&1 \
  && clang -Wno-override-module -O"$OPT_LVL" -c "$T/magma.ll" -o "$T/magma.o" 2>>"$T/magma.log" \
  || { show_build_log "$T/magma.log"; echo "FAIL: runtime magma.ofs nao compila"; exit 1; }

native() { # native <src> <bin>
  OFSCC_MODE=ir OFSCC_INPUT="$1" OFSCC_C_OUT="$T/p.ll" "$OFSCC" >"$T/build.log" 2>&1 || return 1
  clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -Wl,--allow-multiple-definition -no-pie -O"$OPT_LVL" "$T/p.ll" "$T/magma.o" -lm -lpthread -o "$2" 2>>"$T/build.log"
}

# 1. palavra reservada como nome (`core` em funcao, `anchor` em variavel):
#    erro de compilacao claro em vez de seguir em silencio
reserved() { # reserved <teste> <palavra>
  if OFSCC_MODE=check OFSCC_INPUT="$HERE/$1.ofs" "$OFSCC" >"$T/$1.log" 2>&1; then
    fail "$1: compilou (devia dar erro)"
  elif ! grep -q "$2. e palavra reservada" "$T/$1.log"; then
    fail "$1: erro sem a mensagem de palavra reservada"; tail -3 "$T/$1.log"
  else
    echo "ok: $1"
  fi
}
reserved core_reserved_name core
reserved anchor_reserved_name anchor
reserved seal_reserved_name seal
# sinonimos tematicos (fog/basalt/bast/grotto/inlay/quake) tambem sao reservados
reserved fog_reserved_name fog
reserved basalt_reserved_name basalt
reserved seismic_reserved_name seismic

# 1b. erros de compilacao (F3): mensagem clara e rc != 0, nos dois modos
#     (check e run), sem executar nada
compile_err() { # compile_err <teste> <padrao> [<padrao 2>]
  local m out rc ok=1
  for m in check run; do
    out="$(OFSCC_MODE=$m OFSCC_INPUT="$HERE/$1.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
    if [ "$rc" -eq 0 ] || [ "$rc" -eq 124 ]; then
      fail "$1 ($m): rc=$rc (devia dar erro)"; ok=0
    elif ! grep -q -- "$2" <<<"$out" || { [ -n "${3:-}" ] && ! grep -q -- "$3" <<<"$out"; } || grep -q "nao chega aqui" <<<"$out"; then
      fail "$1 ($m): mensagem inesperada"; echo "$out" | tail -4; ok=0
    fi
  done
  [ "$ok" -eq 1 ] && echo "ok: $1 (erro de compilacao)"
}
compile_err undefined_ident "identificador indefinido 'contadr'" "voce quis dizer 'contador'"
compile_err undefined_call "ERRO SEMANTICO .*undefined_call.ofs:5:22\]: funcao 'a.nao_existe' nao existe" "attach"
compile_err undefined_call_ns "ERRO SEMANTICO .*undefined_call_ns.ofs:5:51\]: funcao 'a._c_labs' nao existe" "'_c_labs' esta declarada fora do namespace"
compile_err seal_return_inside "E0042.*'return' is not allowed inside anchor/seal"
compile_err attach_missing "ERRO DE ATTACH .*attach_missing.ofs:2.*modulo 'modulo-que-nao-existe' nao encontrado" "procurado em"
# erros de tipo (F3): arquivo:linha:col e a dica
compile_err type_err_ptr_arith "ERRO DE TIPO .*type_err_ptr_arith.ofs:7:28\]: aritmetica de ponteiro com '+' (\*u8 e stone)" "fault_step(p, n)"
compile_err type_err_bool_arith "ERRO DE TIPO .*type_err_bool_arith.ofs:6:12\]: operacao '+' entre stone e bool nao existe" "as stone"
compile_err type_err_obsidian_mul "ERRO DE TIPO .*type_err_obsidian_mul.ofs:5:15\]: operacao '\*' entre obsidian e crystal nao existe" "concatenacao"
compile_err type_err_crystal_mod "ERRO DE TIPO .*type_err_crystal_mod.ofs:4:12\]: '%' so vale para inteiros (crystal e stone)"
# mensagem traduzida (OFS_LANG/LANG: pt, en, es): o padrao confere local, monolith, campo e a lista, nao o idioma
compile_err type_err_field_missing "ERRO DE TIPO .*type_err_field_missing.ofs:11:12\]: .*monolith 'Ponto' .*'z'" "'Ponto': x, y"
# F4: baixo nivel fora do bloco que o libera (modo estrito)
compile_err fault_err_deref "ERRO DE FALHA .*fault_err_deref.ofs:6:15\]: acesso por ponteiro '\*p'.*libera: fracture, bedrock ou abyss" "fracture vein"
compile_err fault_err_call_fracture "ERRO DE FALHA .*fault_err_call_fracture.ofs:8:19\]: 'fault_call'.*libera: so abyss" "abyss {"
compile_err fault_err_cast "ERRO DE FALHA .*fault_err_cast.ofs:6:19\]: 'as' com ponteiro (\*u8 as stone)"
# F3: ponteiro tipado guardado em outro tipo de ponteiro (modo estrito: erro)
compile_err ptr_err_store "ERRO DE PONTEIRO .*ptr_err_store.ofs:6:27\]: ponteiro \*u8 guardado como \*stone" "as \*stone"
compile_err ptr_err_arg "ERRO DE PONTEIRO .*ptr_err_arg.ofs:12:18\]: ponteiro \*u8 guardado como \*stone" "as \*stone"
compile_err ptr_err_ret "ERRO DE PONTEIRO .*ptr_err_ret.ofs:5:16\]: ponteiro \*u8 guardado como \*stone" "as \*stone"
# X2 (revisao do X1): *T guardado/devolvido como obsidian (texto) sem 'as' e erro estrito
compile_err ptr_err_text_ret "ERRO DE PONTEIRO .*ptr_err_text_ret.ofs:10:16\]: ponteiro \*stone usado como obsidian (texto) sem conversao" "as obsidian"
compile_err ptr_err_text_atrib "ERRO DE PONTEIRO .*ptr_err_text_atrib.ofs:8:29\]: ponteiro \*stone usado como obsidian (texto) sem conversao" "as obsidian"
# F3 (a): inteiro guardado em *T sem `as` (estrito: erro; atribuicao e argumento)
compile_err ptr_int_err_store "ERRO DE PONTEIRO .*ptr_int_err_store.ofs:5:24\]: inteiro stone guardado como \*u8" "as \*u8"
compile_err ptr_int_err_arg "ERRO DE PONTEIRO .*ptr_int_err_arg.ofs:8:18\]: inteiro stone guardado como \*u8" "as \*u8"
# F6: tipos de funcao `vein(...) -> R`: aridade, argumento e retorno
# conferidos em compilacao; vein <-> endereco cru so em abyss
compile_err vein_type_err_arity "ERRO DE TIPO .*vein_type_err_arity.ofs:6:10\]: chamada de 'f' com 2 argumento(s), mas o tipo vein(stone)->stone pede 1"
compile_err vein_type_err_arg "ERRO DE TIPO .*vein_type_err_arg.ofs:6:12\]: argumento 1 da chamada: obsidian onde o tipo da vein pede stone"
compile_err vein_type_err_ret "ERRO DE TIPO .*vein_type_err_ret.ofs:5:37\]: vein de assinatura vein(stone)->obsidian onde o tipo pede vein(stone)->stone" "retorno: obsidian onde o tipo pede stone"
compile_err vein_type_err_cast "ERRO DE FALHA .*vein_type_err_cast.ofs:6:19\]: 'as' com valor de vein (vein(stone)->stone as stone).*libera: so abyss"

# F5: assembly e erros sao decididos antes de executar nos dois modos.
compile_err quartz_err_abyss "ERRO DE FALHA" "quartz"
compile_err quartz_err_syntax "restricao entre aspas"
compile_err quartz_err_operand "ERRO DE QUARTZO" "operando"
compile_err quartz_err_dest "ERRO DE QUARTZO" "nao e uma variavel"
compile_err quartz_err_const "ERRO DE QUARTZO" "constante"
compile_err quartz_err_memory_out "ERRO DE QUARTZO" "memoria"

# A5.1: violacao de contrato provada em compilacao (literais/constantes)
compile_err contract_err_bearing "ERRO DE CONTRATO .*contract_err_bearing.ofs:7:10\]: a chamada de 'dividir' viola o bearing b != 0 (b = 0)" "regra em .*contract_err_bearing.ofs:2:"
compile_err contract_err_grain "ERRO DE CONTRATO .*contract_err_grain.ofs:5:22\]: o valor \"sem-arroba\" em 'e' nao cumpre a grain de 'Email': contains(\"@\")"
compile_err contract_err_result "ERRO DE CONTRATO .*contract_err_result.ofs:2:27\]: 'result' so vale no settle"

# A8 w2a: aviso de compilacao (nao erro): rc 0 no check e o texto na saida
compile_warn() { # compile_warn <teste> <padrao>
  local out rc
  out="$(OFSCC_MODE=check OFSCC_INPUT="$HERE/$1.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
  if [ "$rc" -ne 0 ]; then
    fail "$1: rc=$rc (devia so avisar)"; echo "$out" | tail -4
  elif ! grep -q -- "$2" <<<"$out"; then
    fail "$1: aviso ausente"; echo "$out" | tail -4
  else
    echo "ok: $1 (aviso de compilacao)"
  fi
}
compile_warn match_missing_warn "AVISO DE MATCH .*match_missing_warn.ofs:11:5\]: match sobre 'Estado' nao cobre a variante 'Quebrado'"
# erro de sintaxe dentro de um `attach`: arquivo e linha do modulo
compile_err syntax_err_attach "ERRO SINTATICO .*syntax_err_attach/quebrado.ofs:4:5\]: expected ')'"

# A5.3: valor da arena do bedrock que escapa (nao e texto)
compile_err arena_err_escape "ERRO DE ARENA .*arena_err_escape.ofs:6:16\]: .*alocado na arena do bedrock e guardado fora dele" "abyss"
compile_err arena_err_kept_param "ERRO DE ARENA .*arena_err_kept_param.ofs:17:17\]: .*passado a 'guardar', que guarda o parametro 1"
compile_err arena_err_return "ERRO DE ARENA .*arena_err_return.ofs:10:16\]: P alocado na arena do bedrock e devolvido (return)"
# geode: captura e copia; laco; C so recebe geode sem captura
compile_err geode_err_capture_assign "ERRO DE GEODE .*geode_err_capture_assign.ofs:5:9\]: 'n' foi capturada por valor pelo geode" "forge v = n"
compile_err geode_err_c_capture "ERRO DE GEODE .*geode_err_c_capture.ofs:7:20\]: geode que captura variaveis nao pode ir para o C ('qsort' e extern)"
compile_err geode_err_break "ERRO DE GEODE .*geode_err_break.ofs:6:13\]: 'shatter/break' fora de laco dentro do geode"
# A5.4 + Ideia 4: estrato do arquivo e permissoes (claim/caprock)
compile_err stratum_err_crust "ERRO DE ESTRATO .*stratum_err_crust.ofs:6:33\]: endereco '&x' num arquivo 'stratum crust'" "stratum fault"
compile_err stratum_err_crust_block "ERRO DE ESTRATO .*stratum_err_crust_block.ofs:6:14\]: bloco 'fracture' num arquivo 'stratum crust'"
compile_err stratum_err_crust_claim "ERRO DE ESTRATO .*stratum_err_crust_claim.ofs\]: 'claim rift' num arquivo 'stratum crust'"
compile_err claim_err_missing "ERRO DE PERMISSAO .*claim_err_missing.ofs:2:13\]: 'extern vein labs' sem 'claim rift' no topo do arquivo" "acrescente a linha 'claim rift'"
compile_err claim_err_caprock "ERRO DE PERMISSAO .*claim_err_caprock.ofs:2\]: o modulo .*stratum_mods/fonte.ofs pede 'rift', mas o caprock do programa principal libera so: nada"
compile_err claim_err_late "ERRO DE ESTRATO .*claim_err_late.ofs:5\]: 'claim' so vale no topo do arquivo"
compile_err claim_err_unknown "ERRO DE ESTRATO .*claim_err_unknown.ofs:2\]: 'lava' nao e permissao de 'claim'"
# Ideia 5: magma.cast pede 'claim magma' (sempre erro), nunca em crust, nem
# anexado alem do caprock; magma.vent precisa do tipo pedido
compile_err magma_err_claim "ERRO DE PERMISSAO .*magma_err_claim.ofs:5:25\]: 'magma.cast' (compilar e carregar codigo em execucao) sem 'claim magma'" "acrescente a linha 'claim magma'"
compile_err magma_err_crust "ERRO DE ESTRATO .*magma_err_crust.ofs:6:25\]: 'magma.cast' (compilar e carregar codigo em execucao) num arquivo 'stratum crust'"
compile_err magma_err_caprock "ERRO DE PERMISSAO .*magma_err_caprock.ofs:3\]: o modulo .*stdlib/magma.ofs pede 'magma', mas o caprock do programa principal libera so: rift, abyss"
compile_err magma_err_vent_untyped "ERRO DE TIPO .*magma_err_vent_untyped.ofs:7:11\]: magma.vent precisa do tipo de vein pedido ao mod" "forge f: vein(stone) -> stone = magma.vent"
# X1 (xenolith): duas declaracoes do mesmo simbolo C com assinaturas diferentes
# sao erro, com as duas posicoes (no attach do cabecalho, a do xenolith)
compile_err extern_err_conflict "ERRO DE EXTERN .*extern_err_conflict.ofs:4:13\]: 'labs' declarada de novo com outra assinatura: (i32) -> stone aqui, (stone) -> stone em .*extern_err_conflict.ofs:3:13"
compile_err xenolith_err_conflict "ERRO DE EXTERN .*xenolith_err_conflict.ofs:2\]: 'puts' declarada de novo com outra assinatura: (obsidian) -> i32 aqui, (obsidian) -> stone em .*xenolith_err_conflict.ofs:5:13"

# 2. saida esperada (nativo e interpretador)
# (vazio desde a F2: memoria crua funciona no `ofs run`)
# xenolith_thread: cria threads sobre veins (so nativo; o ofs run nao cria threads)
NATIVE_ONLY="xenolith_thread"
for exp in "$HERE"/*.expected; do
  name="$(basename "$exp" .expected)"; src="$HERE/$name.ofs"
  case "$name" in
    quartz_*aarch64*)
      if [ "$(uname -m)" != aarch64 ] && [ "$(uname -m)" != arm64 ]; then echo "skip: $name (requer AArch64)"; continue; fi;;
    quartz_*x86*)
      if [ "$(uname -m)" != x86_64 ]; then echo "skip: $name (requer x86-64)"; continue; fi;;
  esac
  case "$name" in
    quartz_*linux*)
      if [ "$(uname -s)" != Linux ]; then echo "skip: $name (requer Linux)"; continue; fi;;
    w3_http_loopback)
      continue;;
    xenolith_net6)
      grep -q '^00000000000000000000000000000001 ' /proc/net/if_inet6 2>/dev/null || { echo "skip: $name (sem ::1 nesta maquina)"; continue; };;
  esac
  native "$src" "$T/$name" || { show_build_log "$T/build.log"; fail "$name: nao compila"; continue; }
  out="$(timeout 10 "$T/$name" 2>&1)" || { fail "$name (nativo): rc=$? / tempo"; continue; }
  if [ "$name" = "w3_sqlite" ] && [[ "$out" == SKIP* ]]; then
    echo "skip: $name (libsqlite3 ausente)"
    continue
  fi
  [ "$out" = "$(cat "$exp")" ] || { fail "$name (nativo): saida"; diff <(echo "$out") "$exp" | head; continue; }
  echo "ok: $name (nativo)"
  # so nativo: casos listados em NATIVE_ONLY
  case " $NATIVE_ONLY " in *" $name "*) continue;; esac
  # xenolith_net6 no interpretador: o ofscc instalado precisa exportar xen_listen_host (magma novo)
  if [ "$name" = xenolith_net6 ] && ! nm -D "$OFSCC" 2>/dev/null | grep -q ' xen_listen_host$'; then echo "skip: $name (interp: precisa do magma novo, instalacao do coordenador)"; continue; fi
  out="$(OFSCC_MODE=run OFSCC_INPUT="$src" timeout 20 "$OFSCC" 2>/dev/null)" || { fail "$name (interp): rc=$?"; continue; }
  [ "$out" = "$(cat "$exp")" ] || { fail "$name (interp): saida"; diff <(echo "$out") "$exp" | head; continue; }
  echo "ok: $name (interp)"
done

# X2 parte 2: toda a stdlib que compila junto no Linux, mais os cabecalhos da
# libc que o xenolith le: so compila (check estrito, OFS_STRICT_FAULT=1 acima).
# Sem AVISO/ERRO DE EXTERN: uma assinatura diferente da do C seria erro. Nao
# roda: o `ofs run` resolve os simbolos de Android/X11 que os modulos declaram.
out="$(OFSCC_MODE=check OFSCC_INPUT="$HERE/extern_xen_todos_modulos.ofs" timeout 300 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && ! grep -q "EXTERN\|ERRO" <<<"$out"; then
  echo "ok: extern_xen_todos_modulos (check estrito, sem AVISO DE EXTERN)"
else
  fail "extern_xen_todos_modulos: rc=$rc"; echo "$out" | grep "EXTERN\|ERRO" | head -5
fi

# 3. memoria do interpretador: chamadas e lacos nao podem alocar por
#    execucao (antes ~3 KB por chamada; fib(22) + 300 mil voltas passava de
#    1 GB). Roda com `ulimit -v` de 64 MB.
out="$( ulimit -v 65536; OFSCC_MODE=run OFSCC_INPUT="$HERE/interp_memory.ofs" timeout 20 "$OFSCC" 2>&1 )" \
  && [ "$out" = "$(cat "$HERE/interp_memory.expected")" ] \
  && echo "ok: interp_memory (interp, ulimit -v 64 MB)" \
  || { fail "interp_memory (interp, ulimit -v 64 MB)"; echo "$out" | tail -3; }

# 3b. io.etch (entrada): texto, padrao, \r do Windows, inteiro invalido e
#     repetido, decimal com virgula e o padrao depois das tentativas; igual nos
#     dois modos (o builtin `etch` antigo do interpretador nao pode voltar a
#     esconder a vein da stdlib)
ETCH_IN='Samuel Guedes\r\n\r\nabc\n  -12 \n1,75\n'
ETCH_OUT="$(printf 'Nome: [Samuel Guedes]\nCidade: [Cabedelo]\nIdade: Digite um numero inteiro.\nIdade: -11\nAltura: 3.5\nFim: -1')"  # fim da entrada: cai no padrao sem tentar de novo
ETCH_SRC="$ROOT/ofs/tests/runtime/test_etch_input.ofs"
out="$(cd "$ROOT/ofs/tests/runtime" && printf "$ETCH_IN" | OFSCC_MODE=run OFSCC_INPUT="$ETCH_SRC" timeout 20 "$OFSCC" 2>&1)"
[ "$out" = "$ETCH_OUT" ] && echo "ok: io.etch (interp)" || { fail "io.etch (interp)"; echo "$out" | tail -4; }
if (cd "$ROOT/ofs/tests/runtime" && native "$ETCH_SRC" "$T/etch"); then
  out="$(printf "$ETCH_IN" | "$T/etch" 2>&1)"
  [ "$out" = "$ETCH_OUT" ] && echo "ok: io.etch (nativo)" || { fail "io.etch (nativo)"; echo "$out" | tail -4; }
else
  fail "io.etch: nao compila"; show_build_log "$T/build.log"
fi
out="$(cd "$ROOT/ofs/tests/runtime" && printf 'Ana\n' | OFSCC_MODE=run OFSCC_INPUT="$ROOT/ofs/tests/runtime/test_etch_crust.ofs" timeout 20 "$OFSCC" 2>&1)"
[ "$out" = "Nome: oi Ana" ] && echo "ok: io.etch em stratum crust" || { fail "io.etch em stratum crust"; echo "$out" | tail -4; }

# 3e. etch_split (varios valores numa linha) e fim da entrada (EOF): com a
#     entrada acabada o etch para na hora (tentativas enormes nao viram laco);
#     igual nos dois modos
SPLIT_SRC="$ROOT/ofs/tests/runtime/test_etch_split.ofs"
SPLIT_IN='  1 2\t\tcinco  \n'
SPLIT_OUT="$(printf 'Valores: 3\n[1]\n[2]\n[cinco]\nVazio: 0')"
out="$(cd "$ROOT/ofs/tests/runtime" && printf "$SPLIT_IN" | OFSCC_MODE=run OFSCC_INPUT="$SPLIT_SRC" timeout 20 "$OFSCC" 2>&1)"
[ "$out" = "$SPLIT_OUT" ] && echo "ok: etch_split (interp)" || { fail "etch_split (interp)"; echo "$out" | tail -4; }
if (cd "$ROOT/ofs/tests/runtime" && native "$SPLIT_SRC" "$T/split"); then
  out="$(printf "$SPLIT_IN" | "$T/split" 2>&1)"
  [ "$out" = "$SPLIT_OUT" ] && echo "ok: etch_split (nativo)" || { fail "etch_split (nativo)"; echo "$out" | tail -4; }
else
  fail "etch_split: nao compila"; show_build_log "$T/build.log"
fi
EOF_SRC="$ROOT/ofs/tests/runtime/test_etch_eof.ofs"
EOF_OUT="$(printf 'n: 7\nx: 2.5\nv: 0\nt: fim\ntrue')"
out="$(cd "$ROOT/ofs/tests/runtime" && timeout 20 env OFSCC_MODE=run OFSCC_INPUT="$EOF_SRC" "$OFSCC" </dev/null 2>&1)"
[ "$out" = "$EOF_OUT" ] && echo "ok: etch com EOF (interp)" || { fail "etch com EOF (interp)"; echo "$out" | tail -4; }
if (cd "$ROOT/ofs/tests/runtime" && native "$EOF_SRC" "$T/eofb"); then
  out="$(timeout 20 "$T/eofb" </dev/null 2>&1)"
  [ "$out" = "$EOF_OUT" ] && echo "ok: etch com EOF (nativo)" || { fail "etch com EOF (nativo)"; echo "$out" | tail -4; }
else
  fail "etch com EOF: nao compila"; show_build_log "$T/build.log"
fi

# 3c. `quake` (sinonimo de `throw`): mensagem e rc 1 nos dois modos
QK_SRC="$HERE/keyword_quake.ofs"
out="$(OFSCC_MODE=run OFSCC_INPUT="$QK_SRC" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -ne 1 ] || ! grep -q "quake: grande demais" <<<"$out" || grep -q "nao chega aqui" <<<"$out"; then
  fail "keyword_quake (interp): rc=$rc"; echo "$out" | tail -3
else
  echo "ok: keyword_quake (interp)"
fi
if native "$QK_SRC" "$T/quake"; then
  out="$("$T/quake" 2>&1)"; rc=$?
  if [ "$rc" -ne 1 ] || ! grep -q "quake: grande demais" <<<"$out" || grep -q "nao chega aqui" <<<"$out"; then
    fail "keyword_quake (nativo): rc=$rc"; echo "$out" | tail -3
  else
    echo "ok: keyword_quake (nativo)"
  fi
else
  fail "keyword_quake: nao compila"; show_build_log "$T/build.log"
fi

# 3d. `;` que faltou: o compilador avisa (stderr), coloca o `;` em todos os
#     arquivos do programa (inclusive anexados), nao mexe no `attach` e a
#     segunda compilacao nao acha mais nada; OFS_SEMI=warn so avisa
mkdir -p "$T/semi"
cp "$HERE/semi/semi_fix.ofs" "$HERE/semi/semi_lib.ofs" "$T/semi/"
out="$(cd "$T/semi" && OFS_SEMI=warn OFS_LANG=pt OFSCC_MODE=check OFSCC_INPUT=semi_fix.ofs "$OFSCC" 2>&1)"
if ! grep -q "você esqueceu o ';' em semi_fix.ofs:5:23" <<<"$out" || ! cmp -s "$T/semi/semi_fix.ofs" "$HERE/semi/semi_fix.ofs"; then
  fail "semi (warn): aviso ausente ou arquivo alterado"; echo "$out" | tail -3
else
  echo "ok: semi (OFS_SEMI=warn so avisa)"
fi
out="$(cd "$T/semi" && OFS_SEMI= OFS_LANG=pt OFSCC_MODE=check OFSCC_INPUT=semi_fix.ofs "$OFSCC" 2>&1)"
if ! grep -q "6 ';' adicionado(s) em 2 arquivo(s)" <<<"$out"; then
  fail "semi (fix): resumo"; echo "$out" | tail -3
elif ! cmp -s "$T/semi/semi_fix.ofs" "$HERE/semi/semi_fix.after" || ! cmp -s "$T/semi/semi_lib.ofs" "$HERE/semi/semi_lib.after"; then
  fail "semi (fix): arquivo corrigido diferente do esperado"; diff "$T/semi/semi_fix.ofs" "$HERE/semi/semi_fix.after" | head
else
  echo "ok: semi (corrige o principal e o anexado)"
fi
out="$(cd "$T/semi" && OFS_SEMI= OFSCC_MODE=run OFSCC_INPUT=semi_fix.ofs timeout 20 "$OFSCC" 2>&1)"
[ "$out" = "6" ] && echo "ok: semi (segunda vez sem aviso, mesma saida)" || { fail "semi (segunda vez)"; echo "$out" | tail -3; }

# 3e. `seismic` = `tremor`: mesmo IR
if ( cd "$HERE" && OFSCC_MODE=ir OFSCC_INPUT=seismic_tremor_a.ofs OFSCC_C_OUT="$T/st_a.ll" "$OFSCC" >/dev/null 2>&1 ) &&
   ( cd "$HERE" && OFSCC_MODE=ir OFSCC_INPUT=seismic_tremor_b.ofs OFSCC_C_OUT="$T/st_b.ll" "$OFSCC" >/dev/null 2>&1 ) &&
   cmp -s "$T/st_a.ll" "$T/st_b.ll"; then
  echo "ok: seismic = tremor (IR igual)"
else
  fail "seismic = tremor: IR diferente ou nao compila"
fi

# 3f. nomes tematicos dos tipos (ingot/flux/molten/glyph/rune/dull): o mesmo
#     programa escrito com os nomes antigos gera o mesmo IR
if ( cd "$HERE" && OFSCC_MODE=ir OFSCC_INPUT=type_aliases.ofs OFSCC_C_OUT="$T/ta_a.ll" "$OFSCC" >/dev/null 2>&1 ) &&
   ( cd "$HERE" && OFSCC_MODE=ir OFSCC_INPUT=type_aliases_old.ofs OFSCC_C_OUT="$T/ta_b.ll" "$OFSCC" >/dev/null 2>&1 ) &&
   cmp -s <(grep -v source_filename "$T/ta_a.ll") <(grep -v source_filename "$T/ta_b.ll"); then
  echo "ok: nomes tematicos de tipo = nomes antigos (IR igual)"
else
  fail "type_aliases: IR diferente dos nomes antigos ou nao compila"
fi

# 4. erro de runtime do interpretador (`Interpreter runtime error`) termina
#    com codigo != 0 (antes saia com 0 e seguia executando)
out="$(OFSCC_MODE=run OFSCC_INPUT="$HERE/interp_runtime_error.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] || [ "$rc" -eq 124 ]; then
  fail "interp_runtime_error (interp): rc=$rc (esperado != 0)"
elif ! grep -q "Interpreter runtime error" <<<"$out" || grep -q "nao chega aqui" <<<"$out"; then
  fail "interp_runtime_error (interp): saida inesperada"; echo "$out" | tail -3
else
  echo "ok: interp_runtime_error (interp, rc=$rc)"
fi

# 5. FFI do interpretador (F1): extern sem simbolo da o erro do linker
#    ("undefined reference") na chamada (item 7: antes de rodar, na carga), rc 1; e
#    o que a F2 ainda nao cobre (callback com crystal) e erro claro (rc 1).
ffi_err() { # ffi_err <teste> <padrao na saida>
  local out rc
  out="$(OFSCC_MODE=run OFSCC_INPUT="$HERE/$1.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
  if [ "$rc" -ne 1 ]; then
    fail "$1 (interp): rc=$rc (esperado 1)"; echo "$out" | tail -3
  elif ! grep -q "$2" <<<"$out" || grep -q "nao chega aqui" <<<"$out"; then
    fail "$1 (interp): saida inesperada"; echo "$out" | tail -3
  else
    echo "ok: $1 (interp, rc=1)"
  fi
}
ffi_err ffi_missing_symbol "undefined reference to .ofs_ffi_simbolo_que_nao_existe'"

# 6. `attach {x}` procura tambem em $OFS_LIB_PATH (pastas separadas por ':')
#    e em ~/.ofs/libs (onde src/packages/install_library.sh instala)
mkdir -p "$T/vazia" "$T/home/.ofs/libs"
cp "$HERE/attach_libdir/pedra_extra.ofs" "$T/home/.ofs/libs/"
for via in OFS_LIB_PATH home; do
  for m in run native; do
    if [ "$via" = OFS_LIB_PATH ]; then envs=(OFS_LIB_PATH="$T/vazia:$HERE/attach_libdir" HOME="$T/vazia")
    else envs=(HOME="$T/home"); fi
    if [ "$m" = run ]; then
      out="$(env -u OFS_LIB_PATH -u OFS_LIB_HOME "${envs[@]}" OFSCC_MODE=run OFSCC_INPUT="$HERE/attach_lib_path.ofs" timeout 20 "$OFSCC" 2>&1)"
    else
      out="$(env -u OFS_LIB_PATH -u OFS_LIB_HOME "${envs[@]}" OFSCC_MODE=ir OFSCC_INPUT="$HERE/attach_lib_path.ofs" OFSCC_C_OUT="$T/alp.ll" "$OFSCC" >"$T/alp.log" 2>&1 \
        && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/alp.ll" "$T/magma.o" -lm -o "$T/alp" 2>>"$T/alp.log" && timeout 10 "$T/alp" 2>&1)" || out="$(tail -3 "$T/alp.log")"
    fi
    [ "$out" = "42" ] && echo "ok: attach_lib_path ($via, $m)" || { fail "attach_lib_path ($via, $m)"; echo "$out" | tail -3; }
  done
done
# no Windows (OS=Windows_NT) o separador e ';' (':' quebra em C:\libs)
out="$(env -u OFS_LIB_PATH -u OFS_LIB_HOME OS=Windows_NT HOME="$T/vazia" OFS_LIB_PATH="$T/vazia;$HERE/attach_libdir" OFSCC_MODE=run OFSCC_INPUT="$HERE/attach_lib_path.ofs" timeout 20 "$OFSCC" 2>&1)"
[ "$out" = "42" ] && echo "ok: attach_lib_path (OFS_LIB_PATH com ';' no Windows)" || { fail "attach_lib_path (';' no Windows)"; echo "$out" | tail -3; }
out="$(env -u OFS_LIB_PATH -u OFS_LIB_HOME OS=Windows_NT HOME="$T/vazia" OFS_LIB_PATH="$T/vazia" OFSCC_MODE=check OFSCC_INPUT="$HERE/attach_lib_path.ofs" timeout 20 "$OFSCC" 2>&1)"
grep -q "separada por ';'" <<<"$out" && echo "ok: dica do attach com ';' no Windows" || { fail "dica do attach no Windows"; echo "$out" | tail -3; }

# 7. indice fora do limite: mensagem no stderr com indice e tamanho e rc 1,
#    nos dois modos (antes: nativo exit(1) mudo, interpretador null e seguia)
oob_check() { # oob_check <modo> <rc> <stdout> <stderr>
  if [ "$2" -ne 1 ]; then fail "array_oob ($1): rc=$2 (esperado 1)"
  elif ! grep -q "ofs: indice 7 fora do limite do array (tamanho 3)" "$4"; then fail "array_oob ($1): stderr sem a mensagem"; tail -3 "$4"
  elif grep -q "nao chega aqui" "$3" || [ "$(head -1 "$3")" != "2" ]; then fail "array_oob ($1): stdout inesperado"; head -3 "$3"
  else echo "ok: array_oob ($1, rc=1)"; fi
}
if native "$HERE/array_oob.ofs" "$T/array_oob"; then
  timeout 10 "$T/array_oob" >"$T/oob.out" 2>"$T/oob.err"; oob_check nativo $? "$T/oob.out" "$T/oob.err"
else fail "array_oob: nao compila"; show_build_log "$T/build.log"; fi
OFSCC_MODE=run OFSCC_INPUT="$HERE/array_oob.ofs" timeout 20 "$OFSCC" >"$T/oob.out" 2>"$T/oob.err"; oob_check interp $? "$T/oob.out" "$T/oob.err"

# 1c. indice fora do limite no meio de um laco quente (ofs/tests/regress,
#     otimizacao do sort): erro com a mensagem, rc 1 e so o que veio antes do
#     erro no stdout; o caminho rapido (elem_size 8) e o lento (elem_size 1)
oob_hot_check() { # oob_hot_check <nome> <modo> <rc> <stdout> <stderr> <msg>
  if [ "$3" -ne 1 ]; then fail "$1 ($2): rc=$3 (esperado 1)"
  elif ! grep -qF "$6" "$5"; then fail "$1 ($2): stderr sem a mensagem"; tail -3 "$5"
  elif grep -q "nao chega aqui" "$4" || [ "$(head -1 "$4")" != "antes" ]; then fail "$1 ($2): stdout inesperado"; head -3 "$4"
  else echo "ok: $1 ($2, rc=1)"; fi
}
for hl in "arr_oob_hot_loop|ofs: indice 1000 fora do limite do array (tamanho 1000)" "arr_oob_esz_hot_loop|ofs: indice 6 fora do limite do array (tamanho 6)"; do
  hn="${hl%%|*}"; hm="${hl#*|}"
  if native "$HERE/$hn.ofs" "$T/$hn"; then
    timeout 10 "$T/$hn" >"$T/$hn.out" 2>"$T/$hn.err"; oob_hot_check "$hn" nativo $? "$T/$hn.out" "$T/$hn.err" "$hm"
  else fail "$hn: nao compila"; show_build_log "$T/build.log"; fi
  OFSCC_MODE=run OFSCC_INPUT="$HERE/$hn.ofs" timeout 20 "$OFSCC" >"$T/$hn.out" 2>"$T/$hn.err"; oob_hot_check "$hn" interp $? "$T/$hn.out" "$T/$hn.err" "$hm"
done

# 8. F4 sem OFS_STRICT_FAULT: [AVISO DE FALHA] no stderr (com a data em que
#    vira erro), compila e roda nos dois modos com o stdout so do programa
for m in run native; do
  if [ "$m" = run ]; then
    out="$(env -u OFS_STRICT_FAULT OFSCC_MODE=run OFSCC_INPUT="$HERE/fault_warn_default.ofs" timeout 20 "$OFSCC" 2>"$T/fw.err")"; rc=$?
  else
    env -u OFS_STRICT_FAULT OFSCC_MODE=ir OFSCC_INPUT="$HERE/fault_warn_default.ofs" OFSCC_C_OUT="$T/fw.ll" "$OFSCC" >"$T/fw.err" 2>&1 \
      && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/fw.ll" "$T/magma.o" -lm -o "$T/fw" 2>>"$T/fw.log"; rc=$?
    [ "$rc" -eq 0 ] && { out="$(timeout 10 "$T/fw" 2>&1)"; rc=$?; }
  fi
  if [ "$rc" -ne 0 ] || [ "$out" != "4" ]; then fail "fault_warn_default ($m): rc=$rc saida=$out"
  elif ! grep -q "AVISO DE FALHA .*fault_warn_default.ofs:6:10\]: acesso por ponteiro" "$T/fw.err" || ! grep -q "viram erro em 2027-01-09" "$T/fw.err"; then
    fail "fault_warn_default ($m): sem o aviso"; tail -3 "$T/fw.err"
  else echo "ok: fault_warn_default ($m, aviso)"; fi
done

# 8b. F3 sem OFS_STRICT_FAULT: ponteiro tipado trocado sem `as` e so aviso
#     (com a data de virada), nos dois modos; o stdout e so o do programa
for m in run native; do
  if [ "$m" = run ]; then
    out="$(env -u OFS_STRICT_FAULT OFSCC_MODE=run OFSCC_INPUT="$HERE/ptr_warn_default.ofs" timeout 20 "$OFSCC" 2>"$T/pw.err")"; rc=$?
  else
    env -u OFS_STRICT_FAULT OFSCC_MODE=ir OFSCC_INPUT="$HERE/ptr_warn_default.ofs" OFSCC_C_OUT="$T/pw.ll" "$OFSCC" >"$T/pw.err" 2>&1 \
      && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/pw.ll" "$T/magma.o" -lm -o "$T/pw" 2>>"$T/pw.log"; rc=$?
    [ "$rc" -eq 0 ] && { out="$(timeout 10 "$T/pw" 2>&1)"; rc=$?; }
  fi
  if [ "$rc" -ne 0 ] || [ "$out" != "false" ]; then fail "ptr_warn_default ($m): rc=$rc saida=$out"
  elif ! grep -q "AVISO DE PONTEIRO .*ptr_warn_default.ofs:6:27\]: ponteiro \*u8 guardado como \*stone" "$T/pw.err" || ! grep -q "viram erro em 2027-03-16" "$T/pw.err"; then
    fail "ptr_warn_default ($m): sem o aviso"; tail -3 "$T/pw.err"
  else echo "ok: ptr_warn_default ($m, aviso)"; fi
done

# 8c. F3 (a) sem OFS_STRICT_FAULT: inteiro em *T sem `as` e so aviso (com a
#     data de virada), nos dois modos; o stdout e so o do programa
for m in run native; do
  if [ "$m" = run ]; then
    out="$(env -u OFS_STRICT_FAULT OFSCC_MODE=run OFSCC_INPUT="$HERE/ptr_int_warn_default.ofs" timeout 20 "$OFSCC" 2>"$T/piw.err")"; rc=$?
  else
    env -u OFS_STRICT_FAULT OFSCC_MODE=ir OFSCC_INPUT="$HERE/ptr_int_warn_default.ofs" OFSCC_C_OUT="$T/piw.ll" "$OFSCC" >"$T/piw.err" 2>&1 \
      && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/piw.ll" "$T/magma.o" -lm -o "$T/piw" 2>>"$T/piw.log"; rc=$?
    [ "$rc" -eq 0 ] && { out="$(timeout 10 "$T/piw" 2>&1)"; rc=$?; }
  fi
  if [ "$rc" -ne 0 ] || [ "$out" != "3" ]; then fail "ptr_int_warn_default ($m): rc=$rc saida=$out"
  elif ! grep -q "AVISO DE PONTEIRO .*ptr_int_warn_default.ofs:6:24\]: inteiro stone guardado como \*u8" "$T/piw.err" || ! grep -q "viram erro em 2027-03-16" "$T/piw.err"; then
    fail "ptr_int_warn_default ($m): sem o aviso"; tail -3 "$T/piw.err"
  else echo "ok: ptr_int_warn_default ($m, aviso)"; fi
done

# 9. F6: chamar um valor de vein null: mensagem no stderr e rc 1 nos dois
#    modos (o que veio antes no stdout fica)
vnull_check() { # vnull_check <modo> <rc> <stdout> <stderr>
  if [ "$2" -ne 1 ]; then fail "vein_type_null_call ($1): rc=$2 (esperado 1)"
  elif ! grep -q "ofs: chamada de vein nula" "$4"; then fail "vein_type_null_call ($1): stderr sem a mensagem"; tail -3 "$4"
  elif grep -q "nao chega aqui" "$3" || [ "$(head -1 "$3")" != "2" ]; then fail "vein_type_null_call ($1): stdout inesperado"; head -3 "$3"
  else echo "ok: vein_type_null_call ($1, rc=1)"; fi
}
if native "$HERE/vein_type_null_call.ofs" "$T/vnull"; then
  timeout 10 "$T/vnull" >"$T/vnull.out" 2>"$T/vnull.err"; vnull_check nativo $? "$T/vnull.out" "$T/vnull.err"
else fail "vein_type_null_call: nao compila"; show_build_log "$T/build.log"; fi
OFSCC_MODE=run OFSCC_INPUT="$HERE/vein_type_null_call.ofs" timeout 20 "$OFSCC" >"$T/vnull.out" 2>"$T/vnull.err"; vnull_check interp $? "$T/vnull.out" "$T/vnull.err"

# 9b. throw de outra vein que sobe ate o main sem tremor: encerra com rc 1
#     e a mensagem nos dois modos
# a mensagem vai para o STDERR (rc 1); o STDOUT fica so com o que o programa imprimiu
tu_check() { # tu_check <modo> <rc> <saida> <erro>
  if [ "$2" -ne 1 ]; then fail "tremor_uncaught ($1): rc=$2 (esperado 1)"
  elif [ "$(cat "$3")" != "antes" ] || grep -q "nao chega aqui" "$3"; then fail "tremor_uncaught ($1): stdout inesperado (esperado so 'antes')"; tail -3 "$3"
  elif ! grep -q "erro de fora" "$4" || grep -q "nao chega aqui" "$4"; then fail "tremor_uncaught ($1): stderr inesperado"; tail -3 "$4"
  else echo "ok: tremor_uncaught ($1, rc=1, mensagem no stderr)"; fi
}
if native "$HERE/tremor_uncaught.ofs" "$T/tu"; then
  timeout 10 "$T/tu" >"$T/tu.out" 2>"$T/tu.err"; tu_check nativo $? "$T/tu.out" "$T/tu.err"
else fail "tremor_uncaught: nao compila"; show_build_log "$T/build.log"; fi
OFSCC_MODE=run OFSCC_INPUT="$HERE/tremor_uncaught.ofs" timeout 20 "$OFSCC" >"$T/tu.out" 2>"$T/tu.err"; tu_check interp $? "$T/tu.out" "$T/tu.err"
# throw direto no main: stdout so com o echo anterior, stderr com a mensagem
td_check() { # td_check <modo> <rc> <saida> <erro>
  if [ "$2" -ne 1 ]; then fail "throw_main_direct ($1): rc=$2 (esperado 1)"
  elif [ "$(cat "$3")" != "antes" ]; then fail "throw_main_direct ($1): stdout inesperado"; tail -3 "$3"
  elif [ "$(cat "$4")" != "erro direto" ]; then fail "throw_main_direct ($1): stderr inesperado"; tail -3 "$4"
  else echo "ok: throw_main_direct ($1, rc=1, mensagem no stderr)"; fi
}
if native "$HERE/throw_main_direct.ofs" "$T/td"; then
  timeout 10 "$T/td" >"$T/td.out" 2>"$T/td.err"; td_check nativo $? "$T/td.out" "$T/td.err"
else fail "throw_main_direct: nao compila"; show_build_log "$T/build.log"; fi
OFSCC_MODE=run OFSCC_INPUT="$HERE/throw_main_direct.ofs" timeout 20 "$OFSCC" >"$T/td.out" 2>"$T/td.err"; td_check interp $? "$T/td.out" "$T/td.err"

# 10. F5: `ofs run` hibrido do quartz: a 1a execucao compila o modulo
#     nativo, a 2a usa o cache (mesmo hash); sem clang e sem cache, erro
#     claro com rc 1 antes de executar o programa (so x86-64)
if [ "$(uname -m)" = x86_64 ]; then
  qz="$HERE/quartz_main_x86.ofs"
  for want in compilado cache; do
    out="$(OFS_QUARTZ_CACHE="$T/quartz-novo" OFS_VERBOSE=1 OFSCC_MODE=run OFSCC_INPUT="$qz" timeout 60 "$OFSCC" 2>"$T/qz.err")"; rc=$?
    if [ "$rc" -ne 0 ] || [ "$out" != "$(cat "$HERE/quartz_main_x86.expected")" ]; then fail "quartz hibrido ($want): rc=$rc"; tail -3 "$T/qz.err"
    elif ! grep -q "quartz: .*($want)" "$T/qz.err"; then fail "quartz hibrido: esperava '($want)'"; tail -3 "$T/qz.err"
    else echo "ok: quartz hibrido ($want)"; fi
  done
  out="$(OFS_QUARTZ_CACHE="$T/quartz-sem-cc" OFS_QUARTZ_CC="$T/clang-inexistente" OFSCC_MODE=run OFSCC_INPUT="$qz" timeout 60 "$OFSCC" 2>"$T/qz.err")"; rc=$?
  if [ "$rc" -ne 1 ] || [ -n "$out" ]; then fail "quartz sem clang: rc=$rc saida=$out (esperado rc 1, sem saida)"
  elif ! grep -q "precisa do clang" "$T/qz.err" || ! grep -q "ofs build" "$T/qz.err"; then fail "quartz sem clang: mensagem"; tail -3 "$T/qz.err"
  else echo "ok: quartz sem clang (erro claro, rc=1)"; fi
else
  echo "skip: quartz hibrido (requer x86-64)"
fi

# 11. A5.1: contrato violado em execucao: "ofs: [CONTRATO VIOLADO arquivo:l:c]"
#     com a regra e os valores no stderr e rc 1, nos dois modos (o stdout de
#     antes fica); OFS_CONTRACTS=0 (`ofs build --release`) tira a checagem
ctr_check() { # ctr_check <teste> <modo> <rc> <stdout> <stderr> <padrao>
  if [ "$3" -ne 1 ]; then fail "$1 ($2): rc=$3 (esperado 1)"
  elif ! grep -q -- "$6" "$5"; then fail "$1 ($2): stderr sem a mensagem"; tail -3 "$5"
  elif grep -q "nao chega aqui" "$4" || [ "$(head -1 "$4")" != "4" ]; then fail "$1 ($2): stdout inesperado"; head -3 "$4"
  else echo "ok: $1 ($2, rc=1)"; fi
}
for ct in "contract_fail_settle|ofs: \[CONTRATO VIOLADO .*contract_fail_settle.ofs:2:58\]: settle de 'dividir' falhou: result \* b == a (result = 3, b = 2, a = 7)" \
          "contract_fail_grain|ofs: \[CONTRATO VIOLADO .*contract_fail_grain.ofs:4:14\]: grain de 'Pos' falhou no parametro 'p' de 'usar': value > 0 (value = -3)"; do
  cn="${ct%%|*}"; cp="${ct#*|}"
  if native "$HERE/$cn.ofs" "$T/$cn"; then
    timeout 10 "$T/$cn" >"$T/ct.out" 2>"$T/ct.err"; ctr_check "$cn" nativo $? "$T/ct.out" "$T/ct.err" "$cp"
  else fail "$cn: nao compila"; show_build_log "$T/build.log"; fi
  OFSCC_MODE=run OFSCC_INPUT="$HERE/$cn.ofs" timeout 20 "$OFSCC" >"$T/ct.out" 2>"$T/ct.err"; ctr_check "$cn" interp $? "$T/ct.out" "$T/ct.err" "$cp"
done
OFS_CONTRACTS=0 OFSCC_MODE=ir OFSCC_INPUT="$HERE/contract_fail_settle.ofs" OFSCC_C_OUT="$T/rel.ll" "$OFSCC" >"$T/rel.log" 2>&1 \
  && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/rel.ll" "$T/magma.o" -lm -o "$T/rel" 2>>"$T/rel.log" \
  && out="$(timeout 10 "$T/rel" 2>&1)" && [ "$out" = "$(printf '4\n3\nnao chega aqui')" ] \
  && ! grep -q "__ofs_contract_fail\|ofs_array_fail" "$T/rel.ll" \
  && echo "ok: contract release (OFS_CONTRACTS=0, sem checagem)" || { fail "contract release (OFS_CONTRACTS=0)"; tail -3 "$T/rel.log"; }

# 12. A5.1: `ofs assay` (OFSCC_MODE=assay): casos de borda das veins com
#     contrato; tudo certo = rc 0 e resumo; settle errado = mensagem e rc 1
out="$(OFSCC_MODE=assay OFSCC_INPUT="$HERE/contract_ok.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] || ! grep -q "assay: 16 caso(s) ok em 5 vein(s); 8 fora das regras de entrada" <<<"$out" \
   || ! grep -q -- "--   dividir(1, 0): fora do bearing b != 0" <<<"$out"; then
  fail "assay contract_ok: rc=$rc"; echo "$out" | tail -4
else echo "ok: assay contract_ok (rc=0)"; fi
OFSCC_MODE=assay OFSCC_INPUT="$HERE/contract_assay.ofs" timeout 20 "$OFSCC" >"$T/as.out" 2>"$T/as.err"; rc=$?
if [ "$rc" -ne 1 ] || ! grep -q "settle de 'metade' falhou: result \* 2 == n (result = 0, n = 1)" "$T/as.err" \
   || ! grep -q "ok   metade(0)" "$T/as.out" || grep -q "ok   metade(1)" "$T/as.out"; then
  fail "assay contract_assay: rc=$rc"; tail -3 "$T/as.err"; tail -3 "$T/as.out"
else echo "ok: assay contract_assay (achou o settle errado, rc=1)"; fi

# 13. A5.3: a arena do bedrock libera a cada volta: 20 mil voltas com 64 KB
#     de ofs_alloc (1,3 GB sem arena) com `ulimit -v` de 256 MB nos dois
#     modos; aviso de vazamento no stderr (e silencio com OFS_LEAK_WARN=0);
#     geode com captura que chega ao C em execucao: stderr + rc 1
if native "$HERE/arena_memory.ofs" "$T/arena_memory"; then
  out="$( ulimit -v 262144; timeout 20 "$T/arena_memory" 2>&1 )"
  [ "$out" = "$(cat "$HERE/arena_memory.expected")" ] && echo "ok: arena_memory (nativo, ulimit -v 256 MB)" || { fail "arena_memory (nativo, 256 MB)"; echo "$out" | tail -3; }
else fail "arena_memory: nao compila"; show_build_log "$T/build.log"; fi
out="$( ulimit -v 262144; OFSCC_MODE=run OFSCC_INPUT="$HERE/arena_memory.ofs" timeout 30 "$OFSCC" 2>&1 )"
[ "$out" = "$(cat "$HERE/arena_memory.expected")" ] && echo "ok: arena_memory (interp, ulimit -v 256 MB)" || { fail "arena_memory (interp, 256 MB)"; echo "$out" | tail -3; }
for m in check run; do
  OFSCC_MODE=$m OFSCC_INPUT="$HERE/leak_warn.ofs" timeout 20 "$OFSCC" >"$T/lw.out" 2>"$T/lw.err"; rc=$?
  n="$(grep -c "AVISO DE VAZAMENTO" "$T/lw.err")"
  if [ "$rc" -ne 0 ]; then fail "leak_warn ($m): rc=$rc (aviso nao e erro)"
  elif [ "$n" != "1" ] || ! grep -q "AVISO DE VAZAMENTO .*leak_warn.ofs:19:26\]: 'vaza' recebe ofs_alloc" "$T/lw.err" || ! grep -q "OFS_LEAK_WARN=0" "$T/lw.err"; then
    fail "leak_warn ($m): esperava 1 aviso (vaza)"; cat "$T/lw.err" | head -6
  elif [ "$m" = run ] && [ "$(cat "$T/lw.out")" != "$(printf '5\nfim')" ]; then fail "leak_warn (run): stdout"; cat "$T/lw.out"
  else echo "ok: leak_warn ($m, 1 aviso)"; fi
done
OFS_LEAK_WARN=0 OFSCC_MODE=check OFSCC_INPUT="$HERE/leak_warn.ofs" timeout 20 "$OFSCC" >/dev/null 2>"$T/lw.err"
grep -q "AVISO DE VAZAMENTO" "$T/lw.err" && fail "leak_warn: OFS_LEAK_WARN=0 nao silencia" || echo "ok: leak_warn (OFS_LEAK_WARN=0 silencia)"
gc_check() { # gc_check <modo> <rc> <stdout> <stderr>
  if [ "$2" -ne 1 ]; then fail "geode_c_runtime ($1): rc=$2 (esperado 1)"
  elif ! grep -q "ofs: geode com captura nao pode ir para o C" "$4"; then fail "geode_c_runtime ($1): stderr sem a mensagem"; tail -3 "$4"
  elif grep -q "nao chega aqui" "$3" || [ "$(head -1 "$3")" != "2" ]; then fail "geode_c_runtime ($1): stdout inesperado"; head -3 "$3"
  else echo "ok: geode_c_runtime ($1, rc=1)"; fi
}
if native "$HERE/geode_c_runtime.ofs" "$T/gcr"; then
  timeout 10 "$T/gcr" >"$T/gcr.out" 2>"$T/gcr.err"; gc_check nativo $? "$T/gcr.out" "$T/gcr.err"
else fail "geode_c_runtime: nao compila"; show_build_log "$T/build.log"; fi
OFSCC_MODE=run OFSCC_INPUT="$HERE/geode_c_runtime.ofs" timeout 20 "$OFSCC" >"$T/gcr.out" 2>"$T/gcr.err"; gc_check interp $? "$T/gcr.out" "$T/gcr.err"

# 14. A5.4: sem OFS_STRICT_FAULT, uso sem `claim` e [AVISO DE PERMISSAO] no
#     stderr (com a data em que vira erro) e o programa compila e roda nos
#     dois modos; o `ofs check` lista o estrato e o claim de cada modulo
for m in run native; do
  if [ "$m" = run ]; then
    out="$(env -u OFS_STRICT_FAULT OFSCC_MODE=run OFSCC_INPUT="$HERE/claim_warn_default.ofs" timeout 20 "$OFSCC" 2>"$T/cw.err")"; rc=$?
  else
    env -u OFS_STRICT_FAULT OFSCC_MODE=ir OFSCC_INPUT="$HERE/claim_warn_default.ofs" OFSCC_C_OUT="$T/cw.ll" "$OFSCC" >"$T/cw.err" 2>&1 \
      && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/cw.ll" "$T/magma.o" -lm -o "$T/cw" 2>>"$T/cw.log"; rc=$?
    [ "$rc" -eq 0 ] && { out="$(timeout 10 "$T/cw" 2>&1)"; rc=$?; }
  fi
  if [ "$rc" -ne 0 ] || [ "$out" != "8" ]; then fail "claim_warn_default ($m): rc=$rc saida=$out"
  elif ! grep -q "AVISO DE PERMISSAO .*claim_warn_default.ofs:3:13\]: 'extern vein labs' sem 'claim rift'" "$T/cw.err" || ! grep -q "viram erro em 2027-03-16" "$T/cw.err"; then
    fail "claim_warn_default ($m): sem o aviso"; tail -3 "$T/cw.err"
  else echo "ok: claim_warn_default ($m, aviso)"; fi
done
out="$(OFSCC_MODE=check OFSCC_INPUT="$HERE/stratum_claims.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -ne 0 ] || ! grep -q "stratum_claims.ofs (principal): stratum fault (padrao), claim abyss" <<<"$out" \
   || ! grep -q "stratum_mods/fonte.ofs: stratum fault, claim rift" <<<"$out" || ! grep -q "stratum_mods/puro.ofs: stratum crust, sem claim" <<<"$out" \
   || ! grep -q "caprock do principal: os anexados podem pedir rift, abyss" <<<"$out"; then
  fail "ofs check: resumo de estrato/claim (rc=$rc)"; echo "$out" | tail -6
else echo "ok: ofs check mostra estrato e claim de cada modulo"; fi

# 15. Ideia 5 (magma.cast): o mod (arquivo ou texto) e compilado pelo ofscc
#     testado (OFS_MAGMA_OFSCC no nativo; no `ofs run` o proprio processo),
#     vira .so no cache desta rodada e e chamado nos dois modos; o nativo e
#     ligado com -rdynamic (o `ofs build` faz isso quando o programa usa
#     magma.cast). A 1a carga compila, a 2a usa o cache; sem o runtime
#     exportado e sem clang, o erro volta como valor.
export OFS_MAGMA_CACHE="$T/magma"
for mt in cast_basic cast_errors cast_reload; do
  msrc="$HERE/magma/$mt.ofs"; mexp="$HERE/magma/$mt.expected"
  if OFSCC_MODE=ir OFSCC_INPUT="$msrc" OFSCC_C_OUT="$T/mg.ll" "$OFSCC" >"$T/build.log" 2>&1 \
     && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -rdynamic -no-pie -O"$OPT_LVL" "$T/mg.ll" "$T/magma.o" -lm -o "$T/mg_$mt" 2>>"$T/build.log"; then
    out="$(cd "$HERE/magma" && OFS_MAGMA_OFSCC="$OFSCC" timeout 120 "$T/mg_$mt" 2>&1)"; rc=$?
    if [ "$rc" -ne 0 ] || [ "$out" != "$(cat "$mexp")" ]; then fail "magma $mt (nativo): rc=$rc"; diff <(echo "$out") "$mexp" | head; else echo "ok: magma $mt (nativo)"; fi
  else fail "magma $mt: nao compila"; show_build_log "$T/build.log"; fi
  out="$(cd "$HERE/magma" && OFSCC_MODE=run OFSCC_INPUT="$msrc" timeout 120 "$OFSCC" 2>&1)"; rc=$?
  if [ "$rc" -ne 0 ] || [ "$out" != "$(cat "$mexp")" ]; then fail "magma $mt (interp): rc=$rc"; diff <(echo "$out") "$mexp" | head; else echo "ok: magma $mt (interp)"; fi
done
for want in compilado cache; do
  out="$(cd "$HERE/magma" && OFS_MAGMA_CACHE="$T/magma-novo" OFS_VERBOSE=1 OFSCC_MODE=run OFSCC_INPUT="$HERE/magma/cast_basic.ofs" timeout 120 "$OFSCC" 2>&1 >/dev/null)"
  grep -q "magma.cast: .*\.so ($want)" <<<"$out" && echo "ok: magma cache ($want)" || { fail "magma cache: esperava '($want)'"; echo "$out" | tail -3; }
done
if OFSCC_MODE=ir OFSCC_INPUT="$HERE/magma/cast_basic.ofs" OFSCC_C_OUT="$T/mg.ll" "$OFSCC" >"$T/build.log" 2>&1 \
   && clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N -no-pie -O"$OPT_LVL" "$T/mg.ll" "$T/magma.o" -lm -o "$T/mg_noexp" 2>>"$T/build.log"; then
  out="$(cd "$HERE/magma" && timeout 60 "$T/mg_noexp" 2>&1)"; rc=$?
  [ "$rc" -eq 0 ] && grep -q "nao exporta o runtime do OFS" <<<"$out" && echo "ok: magma sem runtime exportado (erro como valor)" || { fail "magma sem -rdynamic: rc=$rc"; echo "$out" | tail -3; }
else fail "magma sem -rdynamic: nao compila"; fi
out="$(cd "$HERE/magma" && OFS_MAGMA_CACHE="$T/magma-sem-cc" OFS_MAGMA_CC="$T/clang-inexistente" OFSCC_MODE=run OFSCC_INPUT="$HERE/magma/cast_basic.ofs" timeout 60 "$OFSCC" 2>&1)"; rc=$?
[ "$rc" -eq 0 ] && grep -q "clang-inexistente) nao foi encontrado" <<<"$out" && echo "ok: magma sem clang (erro como valor)" || { fail "magma sem clang: rc=$rc"; echo "$out" | tail -3; }
unset OFS_MAGMA_CACHE

# 16. W2b: divisao inteira por zero em execucao: mensagem com arquivo:linha e
#     rc 1 nos dois modos (OFS_LANG=pt); as duas primeiras linhas saem antes
div_check() { # div_check <modo> <rc> <stdout> <stderr>
  if [ "$2" -ne 1 ]; then fail "w2b_div_zero ($1): rc=$2 (esperado 1)"
  elif ! grep -q "erro: divisao por zero (.*w2b_div_zero.ofs:4)" "$4"; then fail "w2b_div_zero ($1): stderr sem a mensagem"; tail -3 "$4"
  elif grep -q "nao chega aqui" "$3" || [ "$(cat "$3")" != "$(printf '3\n2')" ]; then fail "w2b_div_zero ($1): stdout inesperado"; head -3 "$3"
  else echo "ok: w2b_div_zero ($1, rc=1)"; fi
}
if OFS_LANG=pt native "$HERE/w2b_div_zero.ofs" "$T/w2b_dz"; then
  OFS_LANG=pt timeout 10 "$T/w2b_dz" >"$T/dz.out" 2>"$T/dz.err"; div_check nativo $? "$T/dz.out" "$T/dz.err"
else fail "w2b_div_zero: nao compila"; show_build_log "$T/build.log"; fi
OFS_LANG=pt OFSCC_MODE=run OFSCC_INPUT="$HERE/w2b_div_zero.ofs" timeout 20 "$OFSCC" >"$T/dz.out" 2>"$T/dz.err"; div_check interp $? "$T/dz.out" "$T/dz.err"
# 16z. layout(align N): alinhamento invalido da erro de compilacao nos dois modos
compile_err layout_align_err "o alinhamento precisa ser potencia de 2 positiva"
# 16y. divisao composta (/=, %=) por zero em array/campo
div_comp_check() { # div_comp_check <modo> <rc> <stdout> <stderr>
  if [ "$2" -ne 1 ]; then fail "w2b_div_zero_compound ($1): rc=$2 (esperado 1)"
  elif ! grep -q "erro: divisao por zero (.*w2b_div_zero_compound.ofs:15)" "$4"; then fail "w2b_div_zero_compound ($1): stderr sem a mensagem"; tail -3 "$4"
  elif grep -q "nao chega aqui" "$3" || [ "$(cat "$3")" != "$(printf '5\n2')" ]; then fail "w2b_div_zero_compound ($1): stdout inesperado"; head -3 "$3"
  else echo "ok: w2b_div_zero_compound ($1, rc=1)"; fi
}
if OFS_LANG=pt native "$HERE/w2b_div_zero_compound.ofs" "$T/w2b_dzc"; then
  OFS_LANG=pt timeout 10 "$T/w2b_dzc" >"$T/dzc.out" 2>"$T/dzc.err"; div_comp_check nativo $? "$T/dzc.out" "$T/dzc.err"
else fail "w2b_div_zero_compound: nao compila"; show_build_log "$T/build.log"; fi
OFS_LANG=pt OFSCC_MODE=run OFSCC_INPUT="$HERE/w2b_div_zero_compound.ofs" timeout 20 "$OFSCC" >"$T/dzc.out" 2>"$T/dzc.err"; div_comp_check interp $? "$T/dzc.out" "$T/dzc.err"
# 16a. tremor: `catch (e: T)` so aceita obsidian (erro de compilacao nos dois modos)
compile_err tremor_catch_type_err "catch (e: stone) nao e aceito"
# 17. Onda 3: erros de compilacao de genericos (> 64 instancias) e habit incompleto
compile_err w3_generics_limit_err "ERRO DE GENERICO .*limite de 64 instancias atingido"
compile_err w3_habit_incomplete_err "ERRO DE HABIT .*nao implementa o metodo 'nome'"
# 16b. freestanding (`-none`, kernel Migmatite): llvm.trap no lugar da mensagem
if OFSCC_TARGET=x86_64-unknown-none-elf OFSCC_MODE=ir OFSCC_INPUT="$HERE/w2b_div_zero.ofs" OFSCC_C_OUT="$T/dz_none.ll" "$OFSCC" >/dev/null 2>&1 \
   && grep -q 'call void @llvm.trap()' "$T/dz_none.ll" && ! grep -q 'call void @ofs_div_zero' "$T/dz_none.ll"; then
  echo "ok: w2b_div_zero (freestanding: llvm.trap)"
else fail "w2b_div_zero (freestanding): IR sem llvm.trap ou com ofs_div_zero"; fi
# 16c. attach {x} no alvo Windows: x_windows.ofs da stdlib (Win32 no IR)
win_ir() { # win_ir <arquivo.ofs> <simbolo>...
  local f="$1"; shift
  OFSCC_TARGET=x86_64-w64-mingw32 OFSCC_MODE=ir OFSCC_INPUT="$f" OFSCC_C_OUT="$T/win.ll" "$OFSCC" >/dev/null 2>&1 || return 1
  local s; for s in "$@"; do grep -q "$s" "$T/win.ll" || return 1; done
}
if win_ir "$HERE/chrono_basic.ofs" GetSystemTimeAsFileTime && win_ir "$HERE/random_basic.ofs" BCryptGenRandom \
   && win_ir "$HERE/w2b_win_net.ofs" WSAStartup \
   && win_ir "$ROOT/ofs/stdlib/process_windows.ofs" CreateProcessW \
   && win_ir "$ROOT/ofs/stdlib/tls_windows.ofs" AcquireCredentialsHandleA \
   && win_ir "$ROOT/ofs/stdlib/desktop_windows.ofs" OpenClipboard; then
  echo "ok: attach Windows (chrono/random/net/process/tls/desktop -> *_windows.ofs)"
else fail "attach Windows: IR sem as chamadas Win32"; fi

# 18. Onda 3: HTTP loopback (redirect 302 + chunked + POST) em servidor local
if command -v python3 >/dev/null 2>&1; then
  rm -f "$T/http_port"
  python3 - <<'PY' "$T/http_port" &
import sys, http.server, socketserver

class H(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    def do_GET(self):
        if self.path == "/redir":
            self.send_response(302)
            self.send_header("Location", "/chunked")
            self.send_header("Content-Length", "0")
            self.send_header("Connection", "close")
            self.end_headers()
        elif self.path == "/chunked":
            c1 = b"ola-"
            c2 = b"http-ofs"
            body = f"{len(c1):x}\r\n".encode() + c1 + b"\r\n" + f"{len(c2):x}\r\n".encode() + c2 + b"\r\n0\r\n\r\n"
            self.send_response(200)
            self.send_header("Content-Type", "text/plain; charset=utf-8")
            self.send_header("Transfer-Encoding", "chunked")
            self.send_header("Connection", "close")
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_response(404)
            self.send_header("Content-Length", "0")
            self.end_headers()
    def do_POST(self):
        n = int(self.headers.get("Content-Length", "0"))
        data = self.rfile.read(n)
        resp = b"ECHO:" + data
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(resp)))
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(resp)
    def log_message(self, *args):
        pass

srv = socketserver.TCPServer(("127.0.0.1", 0), H)
with open(sys.argv[1], "w") as f:
    f.write(str(srv.server_address[1]))
srv.serve_forever()
PY
  HTTP_SRV_PID=$!
  for _ in $(seq 1 50); do [ -s "$T/http_port" ] && break; sleep 0.05; done
  if [ -s "$T/http_port" ]; then
    export OFS_TEST_PORT="$(cat "$T/http_port")"
    if native "$HERE/w3_http_loopback.ofs" "$T/w3_http_loopback"; then
      out="$(timeout 15 "$T/w3_http_loopback" 2>&1)"
      if [ "$out" = "$(cat "$HERE/w3_http_loopback.expected")" ]; then
        echo "ok: w3_http_loopback (nativo)"
      else
        fail "w3_http_loopback (nativo): saida"
      fi
    else
      show_build_log "$T/build.log"; fail "w3_http_loopback: nao compila"
    fi
    out="$(OFSCC_MODE=run OFSCC_INPUT="$HERE/w3_http_loopback.ofs" timeout 20 "$OFSCC" 2>/dev/null)"
    if [ "$out" = "$(cat "$HERE/w3_http_loopback.expected")" ]; then
      echo "ok: w3_http_loopback (interp)"
    else
      fail "w3_http_loopback (interp): saida"
    fi
    unset OFS_TEST_PORT
  else
    fail "w3_http_loopback: servidor local nao iniciou"
  fi
  kill "$HTTP_SRV_PID" 2>/dev/null || true
  wait "$HTTP_SRV_PID" 2>/dev/null || true
else
  echo "skip: w3_http_loopback (python3 ausente)"
fi

# 19. Onda 4: plume (threads), conduit/clasp e atomicos. Os casos de saida
#     normal estao em <nome>.expected (nativo e interpretador); aqui ficam o
#     erro de tipo de plume e o deadlock (rc 1, mesma mensagem nos dois modos)
compile_err plume_err_arg "ERRO DE TIPO .*plume_err_arg.ofs:3:15\]: plume espera um geode ou vein sem parametros e sem retorno"
DEADLOCK_MSG="erro: deadlock: conduit sem valor e sem plume viva que o envie"
if native "$HERE/plume_deadlock.ofs" "$T/pd"; then
  out="$(timeout 10 "$T/pd" 2>&1)"; rc=$?
  if [ "$rc" -ne 1 ] || ! grep -qF "$DEADLOCK_MSG" <<<"$out"; then fail "plume_deadlock (nativo): rc=$rc ou mensagem"; echo "$out" | tail -3
  else echo "ok: plume_deadlock (nativo, rc=1)"; fi
else fail "plume_deadlock: nao compila"; show_build_log "$T/build.log"; fi
out="$(OFSCC_MODE=run OFSCC_INPUT="$HERE/plume_deadlock.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -ne 1 ] || ! grep -qF "$DEADLOCK_MSG" <<<"$out"; then fail "plume_deadlock (interp): rc=$rc ou mensagem"; echo "$out" | tail -3
else echo "ok: plume_deadlock (interp, rc=1)"; fi
# plume viva bloqueada + main no join: todas as threads paradas (contagem de bloqueadas)
if native "$HERE/plume_deadlock_join.ofs" "$T/pdj"; then
  out="$(timeout 10 "$T/pdj" 2>&1)"; rc=$?
  if [ "$rc" -ne 1 ] || ! grep -qF "$DEADLOCK_MSG" <<<"$out"; then fail "plume_deadlock_join (nativo): rc=$rc ou mensagem"; echo "$out" | tail -3
  else echo "ok: plume_deadlock_join (nativo, rc=1)"; fi
else fail "plume_deadlock_join: nao compila"; show_build_log "$T/build.log"; fi
out="$(OFSCC_MODE=run OFSCC_INPUT="$HERE/plume_deadlock_join.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -ne 1 ] || ! grep -qF "$DEADLOCK_MSG" <<<"$out"; then fail "plume_deadlock_join (interp): rc=$rc ou mensagem"; echo "$out" | tail -3
else echo "ok: plume_deadlock_join (interp, rc=1)"; fi
# plume sem join: o ofs run roda a plume no fim do programa (so o interpretador)
out="$(OFSCC_MODE=run OFSCC_INPUT="$HERE/plume_sem_join.ofs" timeout 20 "$OFSCC" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'fim\nplume')" ]; then echo "ok: plume_sem_join (interp, roda no fim)"
else fail "plume_sem_join (interp): rc=$rc saida=$out"; fi

# X4: sem clang, o leitor proprio le os cabecalhos comuns (o nome do clang aponta
# para um binario inexistente); a saida tem de ser a mesma nos dois modos
NOCLANG_OUT="$(OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_READER=auto OFS_XENOLITH_CACHE="$T/xenolith_nc" OFSCC_MODE=run OFSCC_INPUT="$HERE/xenolith_noclang.ofs" timeout 60 "$OFSCC" 2>"$T/nc.err" </dev/null)"; nc_rc=$?
if [ "$nc_rc" -eq 0 ] && [ "$NOCLANG_OUT" = "$(cat "$HERE/xenolith_noclang.expected")" ]; then echo "ok: xenolith_noclang (interp, sem clang)"
else fail "xenolith_noclang (interp, sem clang): rc=$nc_rc"; tail -3 "$T/nc.err"; fi
if OFS_XENOLITH_CLANG=/nao/existe/clang OFS_XENOLITH_CACHE="$T/xenolith_nc2" OFSCC_MODE=ir OFSCC_INPUT="$HERE/xenolith_noclang.ofs" OFSCC_C_OUT="$T/nc.ll" "$OFSCC" >"$T/nc2.log" 2>&1 \
   && clang -Wno-override-module -O2 -Wl,--allow-multiple-definition -no-pie "$T/nc.ll" "$T/magma.o" -lm -o "$T/nc.bin" 2>>"$T/nc2.log" \
   && [ "$(timeout 10 "$T/nc.bin" 2>/dev/null)" = "$(cat "$HERE/xenolith_noclang.expected")" ]; then echo "ok: xenolith_noclang (nativo, sem clang)"
else fail "xenolith_noclang (nativo, sem clang)"; show_build_log "$T/nc2.log"; fi

# nocapture (IR): parametro ponteiro que nao escapa recebe o atributo (positiva:
# recursao e monolith lido por campo); o que e guardado ou devolvido nao recebe
# (negativa: a analise nao pode ser otimista demais); OFSCC_NOALIAS=0 tira tudo
NC_IR="$T/nocapture_ir.ll"
if OFSCC_MODE=ir OFSCC_INPUT="$HERE/nocapture_params.ofs" OFSCC_C_OUT="$NC_IR" "$OFSCC" >"$T/nc_ir.log" 2>&1 \
   && grep -q '^define i64 @soma(ptr nocapture readonly %a' "$NC_IR" && grep -q '^define void @zera(ptr nocapture %a' "$NC_IR" \
   && grep -q '^define ptr @nome_de(ptr nocapture readonly %c' "$NC_IR" && grep -q '^define i64 @dobra(ptr nocapture readonly %c' "$NC_IR" \
   && grep -q '^define void @guarda(ptr %a) {' "$NC_IR" && grep -q '^define ptr @primeiro(ptr readonly %a) {' "$NC_IR"; then
  echo "ok: nocapture_params (IR: nocapture so onde nao escapa)"
else fail "nocapture_params (IR de nocapture)"; show_build_log "$T/nc_ir.log"; fi
NC_OFF="$T/nocapture_off.ll"
if OFSCC_NOALIAS=0 OFSCC_MODE=ir OFSCC_INPUT="$HERE/nocapture_params.ofs" OFSCC_C_OUT="$NC_OFF" "$OFSCC" >"$T/nc_off.log" 2>&1 \
   && ! grep -q nocapture "$NC_OFF"; then echo "ok: nocapture (OFSCC_NOALIAS=0 tira todos)"
else fail "nocapture (OFSCC_NOALIAS=0 deveria tirar todos)"; fi

# readonly (IR): parametro ponteiro so recebe readonly quando a vein e o que ela
# chama nao escrevem memoria que nao e local (leitura, recursao pura, escrita so
# em local, campo lido recebem; escrita por indice/campo/push/global, chamada
# indireta, extern e chamada a vein que escreve nao). Resultado igual nos modos.
RO_IR="$T/readonly_ir.ll"
# ro_def NOME ARQ: a linha `define` da vein NOME (so os atributos dos parametros importam)
ro_def() { grep -E "^define [^@]+ @$1\(" "$2"; }
ro_has() { ro_def "$1" "$RO_IR" | grep -q readonly; }
if OFSCC_MODE=ir OFSCC_INPUT="$HERE/readonly_params.ofs" OFSCC_C_OUT="$RO_IR" "$OFSCC" >"$T/ro_ir.log" 2>&1 \
   && ro_has soma_fixa && ro_has so_local && ro_has ping && ro_has pong && ro_has le_campo \
   && ! ro_has escreve && ! ro_has chama_escreve && ! ro_has le_global && ! ro_has ida && ! ro_has volta \
   && ! ro_has chama_ptr && ! ro_has com_extern && ! ro_has empurra && ! ro_has zera_campo \
   && ! ro_has copia && ! ro_has anexa; then
  echo "ok: readonly_params (IR: readonly so onde a vein nao escreve)"
else fail "readonly_params (IR de readonly)"; show_build_log "$T/ro_ir.log"; fi
F3_IR="$T/f3_residuos.ll"
if OFSCC_MODE=ir OFSCC_INPUT="$HERE/f3_residuos.ofs" OFSCC_C_OUT="$F3_IR" "$OFSCC" >"$T/f3_ir.log" 2>&1 \
   && grep -q '^define void @registra(' "$F3_IR" && grep -q 'call void @registra(' "$F3_IR" && ! grep -q 'call ptr @registra(' "$F3_IR"; then
  echo "ok: f3_residuos (IR: procedimento chamado como void)"
else fail "f3_residuos (IR: chamada de procedimento deveria ser void)"; show_build_log "$T/f3_ir.log"; fi
RO_OFF="$T/readonly_off.ll"
if OFSCC_READONLY=0 OFSCC_MODE=ir OFSCC_INPUT="$HERE/readonly_params.ofs" OFSCC_C_OUT="$RO_OFF" "$OFSCC" >"$T/ro_off.log" 2>&1 \
   && ! grep -q readonly "$RO_OFF" && grep -q nocapture "$RO_OFF"; then echo "ok: readonly (OFSCC_READONLY=0 tira so readonly)"
else fail "readonly (OFSCC_READONLY=0 deveria tirar so readonly)"; fi
RO_NA="$T/readonly_noalias.ll"
if OFSCC_NOALIAS=0 OFSCC_MODE=ir OFSCC_INPUT="$HERE/readonly_params.ofs" OFSCC_C_OUT="$RO_NA" "$OFSCC" >"$T/ro_na.log" 2>&1 \
   && ! grep -q readonly "$RO_NA" && ! grep -q nocapture "$RO_NA"; then echo "ok: readonly (OFSCC_NOALIAS=0 tira tudo)"
else fail "readonly (OFSCC_NOALIAS=0 deveria tirar readonly tambem)"; fi
RO_RUN="$T/readonly_run"
if OFSCC_MODE=ir OFSCC_INPUT="$HERE/readonly_params.ofs" OFSCC_C_OUT="$T/readonly_run.ll" "$OFSCC" >"$T/ro_run.log" 2>&1 \
   && clang -Wno-override-module -O2 -Wl,--allow-multiple-definition -no-pie "$T/readonly_run.ll" "$T/magma.o" -lm -o "$RO_RUN" 2>>"$T/ro_run.log" \
   && [ "$(timeout 10 "$RO_RUN" 2>/dev/null)" = "$(cat "$HERE/readonly_params.expected")" ]; then echo "ok: readonly_params (nativo -O2 igual ao esperado)"
else fail "readonly_params (nativo -O2)"; show_build_log "$T/ro_run.log"; fi

[ "$FAILED" -eq 0 ] && echo "regress: tudo ok" || { echo "regress: $FAILED falha(s)"; exit 1; }
