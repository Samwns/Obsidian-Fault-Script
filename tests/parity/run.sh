#!/usr/bin/env bash
# Paridade interpretador x nativo (fase F0 de plans/INTERPRETADOR_PARIDADE.md).
# Roda cada programa com `core main` nos dois modos e compara stdout, stderr
# normalizado, codigo de saida e arquivos gerados no cwd. Gera MATRIZ.md.
#   OFSCC_BIN=<ofscc>   (padrao: ofs/dist/ofscc)
#   MAGMA_O=<magma.o>   (padrao: ofs/dist/magma.o)
#   OFS_TEST_OPT=0|1|2|3|s  -O do nativo e do runtime de teste (padrao 2, igual ao ofs build)
#   OFS_TEST_ALIGN=0..12  alinhamento das funcoes do programa, expoente de 2 (padrao 6, igual ao OFS_ALIGN)
#   PARITY_FILTER=<regex> so roda caminhos que casem
#   PARITY_TIMEOUT=<s>  limite por execucao (padrao 20)
#   PARITY_STRICT=1     sai com 1 se algo nao for `igual`/`pulado` (padrao: informativo, sai 0)
# Memoria: ulimit -v 2 GB em todo ofscc/binario executado.
set -uo pipefail
# o ofscc coloca o `;` que falta direto nos arquivos; testes nunca alteram os fontes
export OFS_SEMI="${OFS_SEMI:-off}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
# OFS_TEST_LIBC=auto: o nativo sai pelo launcher (`ofs build`, escolha automatica sem libc) em
# vez do clang direto (padrao). OFS_BIN aponta o launcher (padrao: o do repositorio).
PARITY_LAUNCHER="${OFS_BIN:-$ROOT/src/packaging/linux/ofs}"
MAGMA="${MAGMA_O:-$ROOT/ofs/dist/magma.o}"
OFSCC_SRC="padrão"; [ -n "${OFSCC_BIN:-}" ] && OFSCC_SRC="OFSCC_BIN"
MAGMA_SRC="padrão"; [ -n "${MAGMA_O:-}" ] && MAGMA_SRC="MAGMA_O"
TMO="${PARITY_TIMEOUT:-20}"
# Erro esperado: estes programas devem FALHAR (rc != 0) nos dois modos.
# Criterio: estar nesta lista (caminho relativo a raiz do repo). Se so um modo
# falhar, e diferenca real (classe `difere`).
EXPECTED_ERR=(
  ofs/tests/opt/opt_div.ofs
  ofs/tests/opt/opt_nil.ofs
  ofs/tests/regress/extern_err_conflict.ofs
  ofs/tests/regress/xenolith_err_conflict.ofs
  ofs/tests/regress/quartz_err_abyss.ofs
  ofs/tests/regress/quartz_err_syntax.ofs
  ofs/tests/regress/quartz_err_operand.ofs
  ofs/tests/regress/quartz_err_dest.ofs
  ofs/tests/regress/quartz_err_const.ofs
  ofs/tests/regress/quartz_err_memory_out.ofs
  ofs/tests/regress/seal_return_inside.ofs
  ofs/tests/regress/undefined_ident.ofs
  ofs/tests/regress/attach_missing.ofs
  ofs/tests/regress/undefined_call.ofs
  ofs/tests/regress/tremor_uncaught.ofs
  ofs/tests/regress/throw_main_direct.ofs
  ofs/tests/regress/fog_reserved_name.ofs
  ofs/tests/regress/basalt_reserved_name.ofs
  ofs/tests/regress/seismic_reserved_name.ofs
  ofs/tests/regress/undefined_call_ns.ofs
  ofs/tests/regress/ffi_missing_symbol.ofs
  ofs/tests/regress/w2b_div_zero.ofs
  ofs/tests/regress/w2b_div_zero_compound.ofs
  ofs/tests/regress/layout_align_err.ofs
  ofs/tests/regress/tremor_catch_type_err.ofs
  ofs/tests/regress/w3_generics_limit_err.ofs
  ofs/tests/regress/w3_habit_incomplete_err.ofs
  ofs/tests/regress/array_oob.ofs
  ofs/tests/regress/core_reserved_name.ofs
  ofs/tests/regress/anchor_reserved_name.ofs
  ofs/tests/regress/seal_reserved_name.ofs
  ofs/tests/regress/type_err_ptr_arith.ofs
  ofs/tests/regress/type_err_bool_arith.ofs
  ofs/tests/regress/type_err_obsidian_mul.ofs
  ofs/tests/regress/type_err_crystal_mod.ofs
  ofs/tests/regress/fault_err_deref.ofs
  ofs/tests/regress/fault_err_call_fracture.ofs
  ofs/tests/regress/fault_err_cast.ofs
  ofs/tests/regress/vein_type_err_arity.ofs
  ofs/tests/regress/vein_type_err_arg.ofs
  ofs/tests/regress/vein_type_err_ret.ofs
  ofs/tests/regress/vein_type_err_cast.ofs
  ofs/tests/regress/vein_type_null_call.ofs  # chamada de vein null: rc 1 nos dois modos
  ofs/tests/regress/fault_warn_default.ofs  # so aviso sem OFS_STRICT_FAULT; aqui (estrito) e erro
  ofs/tests/regress/ptr_err_store.ofs  # F3: [ERRO DE PONTEIRO] estatico (atribuicao)
  ofs/tests/regress/ptr_err_arg.ofs  # F3: [ERRO DE PONTEIRO] estatico (argumento)
  ofs/tests/regress/ptr_err_ret.ofs  # F3: [ERRO DE PONTEIRO] estatico (retorno)
  ofs/tests/regress/ptr_err_text_ret.ofs  # X2: *T devolvido como obsidian (texto) sem as, erro estrito
  ofs/tests/regress/ptr_err_text_atrib.ofs  # X2: *T atribuido a obsidian sem as, erro estrito
  ofs/tests/regress/ptr_warn_default.ofs  # F3: so aviso sem OFS_STRICT_FAULT; aqui (estrito) e erro
  ofs/tests/regress/ptr_int_err_store.ofs  # F3: inteiro em *T sem as: erro no estrito
  ofs/tests/regress/ptr_int_err_arg.ofs  # F3: idem, como argumento
  ofs/tests/regress/ptr_int_warn_default.ofs  # F3: so aviso sem OFS_STRICT_FAULT; aqui (estrito) e erro
  ofs/tests/regress/contract_err_bearing.ofs  # A5.1: [ERRO DE CONTRATO] estatico
  ofs/tests/regress/contract_err_grain.ofs
  ofs/tests/regress/contract_err_result.ofs
  ofs/tests/regress/contract_fail_settle.ofs  # A5.1: contrato violado em execucao: rc 1 nos dois modos
  ofs/tests/regress/contract_fail_grain.ofs
  ofs/tests/regress/syntax_err_attach.ofs  # erro de sintaxe no modulo do attach
  ofs/tests/regress/arena_err_escape.ofs  # A5.3: [ERRO DE ARENA] (valor da arena escapa)
  ofs/tests/regress/arena_err_kept_param.ofs
  ofs/tests/regress/arena_err_return.ofs
  ofs/tests/regress/geode_err_capture_assign.ofs  # geode: [ERRO DE GEODE]
  ofs/tests/regress/geode_err_c_capture.ofs
  ofs/tests/regress/geode_err_break.ofs
  ofs/tests/regress/geode_c_runtime.ofs  # geode com captura no C em execucao: rc 1 nos dois modos
  ofs/tests/regress/stratum_err_crust.ofs  # A5.4 + Ideia 4: [ERRO DE ESTRATO]/[ERRO DE PERMISSAO]
  ofs/tests/regress/stratum_err_crust_block.ofs
  ofs/tests/regress/stratum_err_crust_claim.ofs
  ofs/tests/regress/claim_err_missing.ofs
  ofs/tests/regress/claim_err_caprock.ofs
  ofs/tests/regress/claim_err_late.ofs
  ofs/tests/regress/claim_err_unknown.ofs
  ofs/tests/regress/claim_warn_default.ofs  # so aviso sem OFS_STRICT_FAULT; aqui (estrito) e erro
  ofs/tests/regress/magma_err_claim.ofs  # Ideia 5: magma.cast sem 'claim magma', em 'stratum crust', magma.vent sem tipo
  ofs/tests/regress/magma_err_crust.ofs
  ofs/tests/regress/magma_err_vent_untyped.ofs
  ofs/tests/regress/magma_err_caprock.ofs
  ofs/tests/regress/plume_err_arg.ofs  # onda 4: [ERRO DE TIPO] de plume(valor) (erro de compilacao)
  ofs/tests/regress/plume_deadlock.ofs  # onda 4: recv sem produtor: deadlock, rc 1 nos dois modos
  ofs/tests/regress/plume_deadlock_join.ofs  # plume bloqueada + join do main: deadlock, rc 1 nos dois modos
  ofs/tests/symbols/indice_erro.ofs  # onda 5: erro de sintaxe de propósito (fixture do ofs symbols)
)
is_expected() { # is_expected <arquivo absoluto>
  local r="${1#$ROOT/}" e
  for e in "${EXPECTED_ERR[@]}"; do [ "$r" = "$e" ] && return 0; done
  return 1
}
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" OFS_STDLIB="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
# F4: modo estrito (baixo nivel fora de fracture/abyss = erro nos dois modos)
export OFS_STRICT_FAULT=1
# Nivel de otimizacao do IR e do runtime nos testes, igual ao `ofs build` (OFS_OPT,
# padrao 2). OFS_TEST_OPT=0 volta ao -O0. Com nivel > 0 e clang >= 15 o IR sai sem a
# barreira de laco (OFSCC_LAA_GUARD=0), como faz o launcher.
OPT_LVL="${OFS_TEST_OPT:-2}"
# clang 14 (ponteiros opacos experimentais) compila errado com -O1/-O2: -O0, como o ofs build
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
LLVM_FLAGS=()
clang --version 2>/dev/null | grep -Eq 'version 14\.|clang-1400\.' && LLVM_FLAGS=(-mllvm -opaque-pointers)
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-parity-XXXXXX")"
# X1: o cache dos cabecalhos (attach {xenolith:...}) fica nesta rodada, nao no do usuario
export OFS_XENOLITH_CACHE="$T/xenolith"
export OFS_MAGMA_CACHE="$T/magma"   # Ideia 5: .so dos mods so desta rodada
trap 'rm -rf "$T"' EXIT
# F5: cache dos modulos nativos do quartz so desta rodada
export OFS_QUARTZ_CACHE="$T/quartz"
RES="$T/results.tsv"; : >"$RES"

[ -x "$OFSCC" ] || { echo "parity: ofscc nao encontrado em $OFSCC" >&2; exit 2; }
[ -f "$MAGMA" ] || { echo "parity: magma.o nao encontrado em $MAGMA" >&2; exit 2; }
# Ideia 5 (magma.cast): o binario nativo compila o mod com o mesmo ofscc
export OFS_MAGMA_OFSCC="$OFSCC"

# programas: tudo com `core main` em ofs/tests, ofs/examples, testes do stdlib e casos novos
mapfile -t PROGS < <(
  { find "$ROOT/ofs/tests" "$ROOT/ofs/examples" "$HERE/cases" -name '*.ofs'
    find "$ROOT/ofs/stdlib" -name 'test*.ofs'; } 2>/dev/null | sort |
  while read -r f; do grep -qE '(^|[^A-Za-z_])core[[:space:]]+main' "$f" && echo "$f"; done
)
[ -n "${PARITY_FILTER:-}" ] && mapfile -t PROGS < <(printf '%s\n' "${PROGS[@]}" | grep -E "$PARITY_FILTER")

norm() { # remove cores, caminhos temporarios, linhas de progresso e avisos de compilacao (A5.3: vazamento) do compilador
  sed -E 's/\x1b\[[0-9;]*[A-Za-z]//g' | sed -E "s#$T/[^ :\"']*#<TMP>#g; s#/tmp/[^ :\"']*#<TMP>#g; s#$ROOT/##g" |
  grep -vE '^[[:space:]]*(Parsing|Checking|Forging|Linking|Running|Interpreting)[[:space:]].*(ok|ms)|^\[AVISO DE VAZAMENTO |OFS_LEAK_WARN=0 silencia$' || true
}
limited() { # limited <timeout> cmd... : 2 GB de memoria virtual
  ( ulimit -v 2000000; ulimit -c 0; exec timeout "$@" )
}
snap() { # lista arquivos do cwd com hash (ordenada)
  ( cd "$1" && find . -type f ! -name '.stdin' | sort | while read -r f; do printf '%s %s\n' "$f" "$(sha256sum "$f" | cut -c1-16)"; done )
}
skip_reason() { # skip_reason <arquivo>
  local f="$1" b; b="$(basename "$f")"
  case "$f" in */ofs/tests/abi/*) echo "precisa da lib C do teste (ofs/tests/abi/run.sh)"; return;; esac
  case "$f" in */ofs/tests/fmt/cases/*) echo "caso do ofs fmt (entrada do formatador, nao programa)"; return;; esac
  case "$b" in quartz_*aarch64*) [ "$(uname -m)" = aarch64 ] || [ "$(uname -m)" = arm64 ] || { echo "quartz requer AArch64"; return; };; esac
  case "$b" in quartz_*x86*) [ "$(uname -m)" = x86_64 ] || { echo "quartz requer x86-64"; return; };; esac
  case "$b" in quartz_*linux*) [ "$(uname -s)" = Linux ] || { echo "quartz requer Linux"; return; };; esac
  grep -qE 'attach[[:space:]]*\{(F:[^}]*/)?(window|webui|webserver|ui|canvas|oll|http|net|wlwin|ofswin|x11win)(\.ofs)?\}|attach[[:space:]]*\{window|webserver_|webui|ofs_window|win_create' "$f" && { echo "UI/janela/rede"; return; }
  case "$b" in *window*|*webserver*|*webui*|*canvas*|*oll_*|*ui_*) echo "UI/janela/rede"; return;; esac
  grep -qE 'ofs_read_line|ofs_input|stdin|read_line|tcp_|socket|listen\(' "$f" && { echo "stdin/rede"; return; }
  case "$b" in *_input*|*outlet*) echo "stdin/rede"; return;; esac
  # erro de execucao so do interpretador (`&x` de Array; o nativo suporta):
  # o rc dos dois modos difere por projeto (testado em ofs/tests/regress/run.sh)
  case "$f" in */ofs/tests/regress/interp_runtime_error.ofs) echo "erro so do interpretador (regress/run.sh)"; return;; esac
  # aviso de compilacao (A8 w2a): sai no build nativo e no `run` do interpretador,
  # entao o stderr de execucao difere por construcao; o aviso e testado em regress/run.sh (compile_warn)
  case "$f" in */ofs/tests/regress/match_missing_warn.ofs) echo "so aviso de compilacao: testado em regress/run.sh (compile_warn)"; return;; esac
  # plume sem join: so o interpretador a roda (no fim do programa); o nativo pode sair antes da thread
  case "$f" in */ofs/tests/regress/plume_sem_join.ofs) echo "plume sem join: so o ofs run roda (regress/run.sh)"; return;; esac
  # threads sobre veins: so nativo (o ofs run nao cria threads sobre veins interpretadas)
  case "$f" in */ofs/tests/regress/xenolith_thread.ofs) echo "threads sobre veins: so nativo (regress/run.sh NATIVE_ONLY)"; return;; esac
  case "$f" in */ofs/tests/ofsdoc/sample.ofs) echo "precisa de arquivos fornecidos pelo teste do ofsdoc (ofs/tests/ofsdoc/run.sh)"; return;; esac
  case "$f" in */ofs/examples/gpu/cena.ofs) echo "mede tempo de quadro (saida muda a cada execucao)"; return;; esac
  # leem arquivos relativos a pasta do teste (mods/, gltf/): rodam no cwd certo em
  # ofs/tests/regress/run.sh (magma) e ofs/tests/gpu/gpu3d.sh (gltf); aqui o cwd e temporario
  case "$f" in */ofs/tests/xenolith_pe/peb_win.ofs) echo "so Windows (PEB): roda no wine em ofs/tests/xenolith_pe/run.sh"; return;; esac
  # Testes do alvo Windows sem C runtime: no Linux, comandos como cmd.exe/findstr
  # produzem uma saida diferente do .expected. A cobertura real roda no Wine.
  case "$f" in */ofs/tests/windows_nocrt/*) echo "so Windows sem C runtime: roda em ofs/tests/windows_nocrt/run.sh"; return;; esac
  case "$f" in */ofs/tests/regress/magma/*|*/ofs/tests/gpu/gltf_malha.ofs) echo "le arquivos da pasta do teste (coberto por regress/run.sh e gpu/gpu3d.sh)"; return;; esac
  return 1
}
tags() { # tags de recurso (separadas por virgula) por regex no fonte
  local f="$1" t="base"
  grep -qE 'obsidian|ofs_str_|ofs_obsidian' "$f" && t+=",strings"
  grep -qE 'Array<|ofs_array|\[[0-9]+(,| *\])|(cycle|mine)[[:space:]]*\(' "$f" && t+=",arrays"
  grep -qE '^[[:space:]]*(monolith|impl)[[:space:]]' "$f" && t+=",monolith"
  grep -qE '^[[:space:]]*namespace[[:space:]]' "$f" && t+=",namespaces"
  grep -qE '^[[:space:]]*strata[[:space:]]|assay[[:space:]]*\(' "$f" && t+=",strata"
  grep -qE '\)\?|[a-z_]\?$|outcome|Solid\(|Crack\(' "$f" && t+=",outcome"
  grep -qE '(extern|rift)[[:space:]]+vein' "$f" && t+=",extern"
  grep -qE '\*(stone|u8|crystal|obsidian|i[0-9]+|u[0-9]+)|fault_step|&[a-z_]+[ ;)]' "$f" && grep -qE 'fracture|abyss|bedrock' "$f" && t+=",ponteiros"
  grep -qE 'fault_addr|fault_call' "$f" && t+=",fault_addr"
  grep -qE 'fracture|abyss|bedrock|tectonic' "$f" && t+=",baixo_nivel"
  grep -qE "(^|[^A-Za-z_])quartz[[:space:]]" "$f" && t+=",quartz"
  echo "$t"
}

case_libpath() { # case_libpath <arquivo>: OFS_LIB_PATH que o caso precisa (vazio = nenhum)
  case "$1" in */ofs/tests/regress/attach_lib_path.ofs) echo "$ROOT/ofs/tests/regress/attach_libdir";; esac
}
run_one() { # run_one <arquivo>  -> linha em $RES
  local f="$1" rel="${1#$ROOT/}" d tag nrc=- irc=- cls first="" reason
  d="$T/w"; rm -rf "$d"; mkdir -p "$d/n" "$d/i" "$d/b"; tag="$(tags "$f")"
  local libp; libp="$(case_libpath "$f")"
  if reason="$(skip_reason "$f")"; then
    local chk="check-falha"
    ( OFSCC_MODE=check OFSCC_INPUT="$f" limited "$TMO" "$OFSCC" ) >/dev/null 2>&1 && chk="check-ok"
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$rel" "pulado" "$reason ($chk)" "-" "-" "$tag" >>"$RES"; return
  fi
  # --- nativo
  local nbuild=1 nrun=1 nout="" nerr=""
  if ( cd "$d/b" && { [ -z "$libp" ] || export OFS_LIB_PATH="$libp"; } && OFSCC_MODE=ir OFSCC_INPUT="$f" OFSCC_C_OUT="$d/b/p.ll" limited "$TMO" "$OFSCC" ) >"$d/b/log" 2>&1 \
     && [ -s "$d/b/p.ll" ] \
     && { RDYN=(); grep -q '@magma__cast(' "$d/b/p.ll" && RDYN=(-rdynamic); true; } \
     && { if [ "${OFS_TEST_LIBC:-}" = auto ]; then
            # L7: o nativo sai pela escolha automatica do `ofs build` (sem libc quando der)
            ( [ -z "$libp" ] || export OFS_LIB_PATH="$libp"; OFSCC="$OFSCC" OFS_RUNTIME="$MAGMA" TMPDIR="$d/b" limited "$TMO" "$PARITY_LAUNCHER" build "$f" -o "$d/b/p" ) >>"$d/b/log" 2>&1
          else
            clang -Wno-override-module -mllvm -align-all-functions=$ALIGN_N "${LLVM_FLAGS[@]}" "${RDYN[@]}" -Wl,--allow-multiple-definition -no-pie -O"$OPT_LVL" "$d/b/p.ll" "$MAGMA" -lm -o "$d/b/p" >>"$d/b/log" 2>&1
          fi; }; then
    nbuild=0
    ( cd "$d/n" && limited "$TMO" "$d/b/p" </dev/null >"$d/n.out" 2>"$d/n.err" ); nrc=$?
    [ "$nrc" -eq 124 ] && nrun=2 || nrun=0
  fi
  # --- interpretado
  local irun=1
  ( cd "$d/i" && { [ -z "$libp" ] || export OFS_LIB_PATH="$libp"; } && OFSCC_MODE=run OFSCC_INPUT="$f" limited "$TMO" "$OFSCC" </dev/null >"$d/i.out" 2>"$d/i.err" ); irc=$?
  if [ "$irc" -eq 124 ]; then irun=2
  elif grep -qE 'Interpreter runtime error|\[ERRO |error:|erro:|undefined function' "$d/i.err" "$d/i.out"; then irun=1
  else irun=0; fi
  [ -f "$d/n.out" ] || { : >"$d/n.out"; : >"$d/n.err"; }
  if is_expected "$f"; then
    local nf=0 inf=0 ndesc
    { [ "$nbuild" -ne 0 ] || [ "$nrc" != 0 ]; } && nf=1
    [ "$irc" != 0 ] && inf=1
    ndesc="rc=$nrc"; [ "$nbuild" -ne 0 ] && ndesc="não compila"
    if [ "$nf$inf" = 11 ]; then cls="erro esperado"; first="falha nos dois modos (nativo: $ndesc, interp: rc=$irc)"
    else cls="difere"; first="erro esperado: só um modo falha (nativo: $ndesc, interp: rc=$irc)"; fi
  elif [ "$nrun" -eq 2 ] && [ "$irun" -eq 2 ]; then cls="pulado"; first="tempo (> ${TMO}s nos dois)"
  elif [ "$nbuild" -ne 0 ] && [ "$irun" -ne 0 ]; then cls="nenhum compila"; first="$(grep -iE 'error|erro' "$d/b/log" | head -1 | norm | cut -c1-110)"
  elif [ "$nbuild" -eq 0 ] && [ "$nrun" -eq 0 ] && [ "$irun" -ne 0 ]; then cls="só nativo"
    first="$(grep -hE 'Interpreter runtime error|\[ERRO |error:|erro:|undefined function' "$d/i.err" "$d/i.out" | head -1 | norm | cut -c1-110)"
  elif [ "$nbuild" -ne 0 ] && [ "$irun" -eq 0 ]; then cls="só interpretado"; first="$(grep -iE 'error|erro' "$d/b/log" | head -1 | norm | cut -c1-110)"
  else
    norm <"$d/n.out" >"$d/n.o"; norm <"$d/i.out" >"$d/i.o"; norm <"$d/n.err" >"$d/n.e"; norm <"$d/i.err" >"$d/i.e"
    snap "$d/n" >"$d/n.f"; snap "$d/i" >"$d/i.f"
    if [ "$nrc" -ne "$irc" ]; then cls="difere"; first="exit code: nativo=$nrc interp=$irc"
    elif ! cmp -s "$d/n.o" "$d/i.o"; then cls="difere"
      first="stdout: $(diff "$d/n.o" "$d/i.o" | grep -m1 '^[<>]' | cut -c1-100)"
    elif ! cmp -s "$d/n.e" "$d/i.e"; then cls="difere"
      first="stderr: $(diff "$d/n.e" "$d/i.e" | grep -m1 '^[<>]' | cut -c1-100)"
    elif ! cmp -s "$d/n.f" "$d/i.f"; then cls="difere"
      first="arquivos: $(diff "$d/n.f" "$d/i.f" | grep -m1 '^[<>]' | cut -c1-100)"
    else cls="igual"; fi
  fi
  first="${first//$'\t'/ }"; first="${first//|/\\|}"
  printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$rel" "$cls" "$first" "$nrc" "$irc" "$tag" >>"$RES"
  # nativo/interp "passa" para a tabela por recurso
  printf '%s\t%s\t%s\n' "$rel" "$nbuild$nrun" "$irun" >>"$T/pass.tsv"
  # casos com .expected: a saida nativa tem de bater com o esperado
  local exp="${f%.ofs}.expected"
  if [ -f "$exp" ] && [ "$nrun" -eq 0 ] && ! cmp -s <(norm <"$d/n.out") "$exp"; then
    echo "AVISO: $rel: saida nativa difere do .expected" >&2
  fi
}

: >"$T/pass.tsv"
n=0; total=${#PROGS[@]}
for f in "${PROGS[@]}"; do
  n=$((n+1)); printf '[%d/%d] %s\n' "$n" "$total" "${f#$ROOT/}" >&2
  run_one "$f"
done

# ---------- MATRIZ.md
OUTMD="${PARITY_OUT:-$HERE/MATRIZ.md}"
{
  echo "# Matriz de paridade: interpretador x nativo"
  echo
  echo "Gerado por \`tests/parity/run.sh\` (fase F0 de \`plans/INTERPRETADOR_PARIDADE.md\`). Não edite à mão."
  echo
  echo "- Compilador: \`${OFSCC#$ROOT/}\` (origem: $OFSCC_SRC, sha256 $(sha256sum "$OFSCC" | cut -c1-12)) (\`OFSCC_MODE=ir\` + \`clang\` + \`${MAGMA#$ROOT/}\` (origem: $MAGMA_SRC, sha256 $(sha256sum "$MAGMA" | cut -c1-12)) x \`OFSCC_MODE=run\`), \`OFS_STDLIB_PATH=ofs/stdlib\`, \`NO_COLOR=1\`."
  echo "- Limites: \`ulimit -v\` 2 GB e \`timeout ${TMO}s\` por execução; cada modo roda num diretório limpo."
  echo "- Compara stdout, stderr normalizado, exit code e arquivos gerados no cwd."
  echo "- \`erro esperado\`: programas listados em \`EXPECTED_ERR\` (\`run.sh\`) devem falhar (rc ≠ 0) nos dois modos; fora do recurso x modo. Se só um modo falhar, é \`difere\`."
  echo
  echo "## Resumo"
  echo
  echo "| Classe | Programas |"; echo "|---|---|"
  for c in "igual" "erro esperado" "difere" "só nativo" "só interpretado" "nenhum compila" "pulado"; do
    echo "| $c | $(awk -F'\t' -v c="$c" '$2==c' "$RES" | wc -l) |"
  done
  echo "| **Total** | $(wc -l <"$RES") |"
  echo
  echo "## Recurso x modo"
  echo
  echo "\"Passa\": nativo = compila, liga e termina sem estourar o tempo; interpretado = roda sem erro do interpretador (\`Interpreter runtime error\`, \`undefined function\`, erro de sintaxe). \"Igual\" = saída, exit code e arquivos idênticos nos dois modos. Um programa conta em todos os recursos que usa (heurística por regex no fonte); \`pulado\` não conta."
  echo
  echo "| Recurso | Programas | Nativo passa | Interpretado passa | Igual |"; echo "|---|---|---|---|---|"
  for pair in "base:aritmética e controle" "strings:strings" "arrays:arrays" "monolith:monolith/impl" "namespaces:namespaces" "strata:strata/match" "outcome:\`?\`/outcome" "extern:\`extern\` libc / \`rift vein\`" "ponteiros:ponteiros \`*T\` / \`*p = v\`" "fault_addr:\`fault_addr\`/\`fault_call\`" "baixo_nivel:\`fracture\`/\`abyss\`/\`bedrock\`" "quartz:\`quartz\` (assembly inline, híbrido no run)"; do
    k="${pair%%:*}"; lbl="${pair#*:}"
    awk -F'\t' -v k="$k" 'BEGIN{FS="\t"} NR==FNR{ if($2!="pulado" && $2!="erro esperado" && ("," $6 ",") ~ ("," k ",")) {tot[$1]=1; if($2=="igual") ig[$1]=1}; next}
      { if(($1 in tot)) { if($2=="00") np++; if($3=="0") ip++ } }
      END{ n=0; for(x in tot) n++; g=0; for(x in ig) g++; printf "| %s | %d | %d/%d | %d/%d | %d/%d |\n", "'"$lbl"'", n, np, n, ip, n, g, n }' "$RES" "$T/pass.tsv"
  done
  echo
  echo "## Por programa"
  echo
  echo "| Programa | Classe | Nativo (rc) | Interp. (rc) | Primeira diferença / motivo |"; echo "|---|---|---|---|---|"
  sort -t$'\t' -k1,1 "$RES" | awk -F'\t' '{printf "| `%s` | %s | %s | %s | %s |\n", $1, $2, $4, $5, ($3==""?"":$3)}'
} >"$OUTMD"
echo "parity: MATRIZ gerada em ${OUTMD#$ROOT/}" >&2
awk -F'\t' '{c[$2]++} END{for(k in c) printf "  %s: %d\n", k, c[k]}' "$RES" | sort >&2
if [ "${PARITY_STRICT:-0}" = 1 ]; then
  awk -F'\t' '$2!="igual" && $2!="pulado" && $2!="erro esperado"{bad=1} END{exit bad}' "$RES" || exit 1
fi
exit 0
