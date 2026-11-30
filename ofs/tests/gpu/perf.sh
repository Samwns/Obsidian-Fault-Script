#!/usr/bin/env bash
# Mede o x11win.present com MIT-SHM (OFS_X11_SHM=1) e com XPutImage
# (OFS_X11_SHM=0) e confere que o checksum do canvas e igual nos dois.
# Sem DISPLAY pula (exit 0). Precisa do ofs (src/packaging/linux/ofs) e do X.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"

if [ -z "${DISPLAY:-}" ]; then
    echo "perf.sh: sem DISPLAY; pulando o teste de desempenho do x11win"
    exit 0
fi

export OFS_SEMI=off
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib"
export NO_COLOR=1
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-perf-XXXXXX")"
trap 'rm -rf "$T"' EXIT
BIN="$T/perf_canvas"

if ! bash "$ROOT/src/packaging/linux/ofs" build "$HERE/perf_canvas.ofs" -o "$BIN" >"$T/build.log" 2>&1; then
    cat "$T/build.log"
    echo "perf.sh: falha ao compilar perf_canvas.ofs"
    exit 1
fi

# roda com OFS_X11_SHM=$1 e devolve a linha PERF
run_case() {
    local out
    out="$(OFS_X11_SHM="$1" timeout 300 "$BIN" 2>&1)" || true
    grep '^PERF shm=' <<<"$out" || { echo "$out" >&2; echo "perf.sh: sem linha PERF (OFS_X11_SHM=$1)" >&2; exit 1; }
}

field() { sed -n "s/.*\b$2=\([^ ]*\).*/\1/p" <<<"$1"; }

LINE_OFF="$(run_case 0)"
LINE_ON="$(run_case 1)"

SHM_OFF="$(field "$LINE_OFF" shm)"
SHM_ON="$(field "$LINE_ON" shm)"
if [ "$SHM_OFF" != 0 ]; then
    echo "perf.sh: OFS_X11_SHM=0 ainda usou MIT-SHM: $LINE_OFF"; exit 1
fi
if [ "$SHM_ON" != 1 ]; then
    echo "perf.sh: AVISO: MIT-SHM nao ativou neste display (extensao ausente ou DISPLAY remoto)"
fi

CS_OFF="$(field "$LINE_OFF" checksum)"
CS_ON="$(field "$LINE_ON" checksum)"

echo "XPutImage (OFS_X11_SHM=0): fps=$(field "$LINE_OFF" fps) avg_ms=$(field "$LINE_OFF" avg_ms)"
echo "MIT-SHM   (OFS_X11_SHM=1): fps=$(field "$LINE_ON" fps) avg_ms=$(field "$LINE_ON" avg_ms) shm=$SHM_ON"

if [ "$CS_OFF" != "$CS_ON" ]; then
    echo "perf.sh: FALHA: checksum do canvas diferente ($CS_OFF x $CS_ON)"
    exit 1
fi
echo "perf.sh: OK checksum igual nos dois caminhos ($CS_ON)"
