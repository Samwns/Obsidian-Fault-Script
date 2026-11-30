#!/usr/bin/env bash
# Item 7 das pendencias: `extern` sem simbolo no processo so erra quando e
# chamado. Um simbolo ausente num ramo que nunca roda nao derruba o `ofs run`
# (antes saia rc 1 na carga, o caso do X11 no macOS). Chamado: a mesma
# mensagem de antes, rc 1. No nativo, um ramo com condicao constante falsa e
# eliminado pelo clang (o simbolo nao entra no link); com condicao em tempo de
# execucao o `ld` ainda falha, como antes.
#   OFSCC_BIN=<ofscc>  OFS_BIN=<launcher>  (padroes: ofs/dist/ofscc, src/packaging/linux/ofs)
set -uo pipefail
R="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
export OFS_SEMI=off NO_COLOR=1 OFS_STDLIB_PATH="$R/ofs/stdlib"
OFSCC="${OFSCC_BIN:-$R/ofs/dist/ofscc}"
W="${OFS_BIN:-$R/src/packaging/linux/ofs}"
export OFSCC
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-lazy-extern-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
cat > "$T/nunca.ofs" <<'OFS'
claim rift
rift vein c_nao_existe(x: stone) -> stone bind "simbolo_que_nao_existe_xyz" abi c
extern vein outro_nao_existe(x: stone) -> stone
core main() {
    echo("antes");
    if (1 == 2) {
        echo(c_nao_existe(1));
        echo(outro_nao_existe(2));
    }
    echo("depois");
}
OFS
cat > "$T/chamado.ofs" <<'OFS'
claim rift
rift vein c_nao_existe(x: stone) -> stone bind "simbolo_que_nao_existe_xyz" abi c
core main() {
    echo("antes");
    echo(c_nao_existe(1));
    echo("depois");
}
OFS
out="$(timeout 60 "$W" run "$T/nunca.ofs" 2>"$T/nunca.err")"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$(printf 'antes\ndepois')" ]; then echo "ok: extern ausente nao chamado (ofs run)"; else echo "FAIL: extern nao chamado: rc=$rc"; cat "$T/nunca.err"; FAILED=$((FAILED + 1)); fi
out="$(timeout 60 "$W" run "$T/chamado.ofs" 2>"$T/chamado.err")"; rc=$?
if [ "$rc" -eq 1 ] && [ "$out" = "antes" ] && grep -q "undefined reference to \`simbolo_que_nao_existe_xyz'" "$T/chamado.err"; then echo "ok: extern ausente chamado (ofs run, rc 1)"; else echo "FAIL: extern chamado: rc=$rc"; cat "$T/chamado.err"; FAILED=$((FAILED + 1)); fi
if timeout 120 "$W" build "$T/nunca.ofs" -o "$T/nunca.nat" >/dev/null 2>&1 && [ "$("$T/nunca.nat")" = "$(printf 'antes\ndepois')" ]; then echo "ok: build nativo (ramo constante eliminado)"; else echo "FAIL: build nativo do caso constante"; FAILED=$((FAILED + 1)); fi
if [ "$FAILED" -eq 0 ]; then echo "lazy_extern: tudo ok"; else echo "lazy_extern: $FAILED falha(s)"; exit 1; fi
