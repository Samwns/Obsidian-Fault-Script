#!/usr/bin/env bash
# Testes do renderizador OLL sem janela (fase G2c do plano GPU/Wayland):
# oll_offscreen.ofs monta barra de menu, barra de atividades, pagina de boas-vindas
# e barra de status num canvas 412x868 (canvas/raster/ttf de oll_x11.ofs) e imprime a
# soma de verificacao dos pixels. Roda no build nativo (`ofs build`) e no
# interpretador (`ofs run`); as duas linhas tem que ser iguais ao oll_offscreen.expected.
# O expected depende das fontes do sistema (Inter/DejaVu, ver load_fonts em oll_x11.ofs).
#
#   bash ofs/tests/oll/run.sh
set -uo pipefail
cd "$(dirname "$0")"
ROOT="$(cd ../../.. && pwd)"
OFS="$ROOT/src/packaging/linux/ofs"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_STRICT_FAULT=1 OFS_SEMI="${OFS_SEMI:-off}"
unset OFS_OLL_BACKEND OFS_OLL_SHOT
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-oll-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fails=0

if bash "$OFS" build ellipsize.ofs -o "$T/ellipsize" >"$T/font.log" 2>&1 &&
   [ "$("$T/ellipsize")" = $'[]\nação\ná…' ]; then
    echo "  ok   ellipsize [nativo]"
else
    tail -5 "$T/font.log"
    echo "  FAIL ellipsize"
    fails=$((fails + 1))
fi

exp="$(cat oll_offscreen.expected)"

if ! timeout 300 bash "$OFS" build oll_offscreen.ofs -o "$T/oll_offscreen" > "$T/build.log" 2>&1; then
    echo "  FAIL oll_offscreen: ofs build falhou"; sed 's/\x1b\[[0-9;]*m//g' "$T/build.log" | tail -5; exit 1
fi
nat="$("$T/oll_offscreen" 2>"$T/nat.err" | grep '^oll_offscreen checksum=')"
int="$(timeout 300 bash "$OFS" run oll_offscreen.ofs 2>"$T/int.err" | sed 's/\x1b\[[0-9;]*m//g' | grep '^oll_offscreen checksum=')"

for pair in "nativo:$nat" "interp:$int"; do
    label="${pair%%:*}"; got="${pair#*:}"
    if [ "$got" = "$exp" ]; then
        echo "  ok   oll_offscreen [$label]"
    else
        echo "  FAIL oll_offscreen [$label]: esperado '$exp', veio '$got'"; fails=$((fails + 1))
    fi
done

[ "$fails" -eq 0 ] && echo "oll: todos os testes passaram" || { echo "oll: $fails falha(s)"; exit 1; }
