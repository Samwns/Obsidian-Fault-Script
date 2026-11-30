#!/usr/bin/env bash
# Testes do audio_desktop (saida de som do desktop): mistura deterministica,
# checksum do PCM e backend wav (arquivo) comparados com um calculo em Python.
# Sem placa de som: OFS_AUDIO=null e OFS_AUDIO=wav. O som de verdade (pulse/alsa)
# nao roda aqui: e um teste manual (ver docs).
#   OFSCC_BIN=<ofscc> (padrao: ofs/dist/ofscc)
set -uo pipefail
ulimit -v 4194304
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain OFS_SEMI=off
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
W="$ROOT/src/packaging/linux/ofs"
RUNTIME="${OFS_RUNTIME:-$ROOT/ofs/dist/magma.o}"
export OFSCC OFS_RUNTIME="$RUNTIME"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-audio-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok: $1"; }
bad() { echo "FAIL: $1"; fail=1; }

# valores esperados: o mesmo calculo da mistura (sem ganho extra: volume 50 x master 100)
EXP="$(python3 - <<'PY'
def tdiv(a, b):
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q
N = 2000
pcm = []
for i in range(N):
    t = i % 100
    v = (t - 50) * 160
    pcm.append((v, -v))
g = 50 * 100
chk = 0
total = 30 * 735
for i in range(total):
    l = r = 0
    if i < N:
        sl, sr = pcm[i]
        l = tdiv(sl * g, 10000)
        r = tdiv(sr * g, 10000)
    l = max(-32768, min(32767, l))
    r = max(-32768, min(32767, r))
    chk = (chk * 31 + (l & 65535) * 3 + (r & 65535)) % 4294967296
print("backend null")
print("quadros", total)
print("posicao", N)
print("tocando false")
print("checksum", chk)
PY
)"
if ! command -v python3 >/dev/null; then echo "skip: python3 ausente"; exit 0; fi

"$W" build "$HERE/audio_mix.ofs" -o "$T/mix" >"$T/build.log" 2>&1 || { tail -5 "$T/build.log"; bad "audio_mix nao compila"; exit 1; }
out="$(OFS_AUDIO=null timeout 20 "$T/mix" 2>&1)"; rc=$?
exp_null="$(printf '%s\n' "$EXP" | sed 's/^backend null$/backend null/')"
if [ "$rc" -eq 0 ] && [ "$out" = "$exp_null" ]; then ok "audio_mix (nativo, OFS_AUDIO=null)"; else bad "audio_mix nativo rc=$rc"; diff <(echo "$out") <(echo "$exp_null") | head; fi
out="$(OFS_AUDIO=null OFSCC_MODE=run OFSCC_INPUT="$HERE/audio_mix.ofs" OFSCC="$OFSCC" OFS_RUNTIME="$RUNTIME" timeout 60 "$W" run "$HERE/audio_mix.ofs" 2>&1)"; rc=$?
if [ "$rc" -eq 0 ] && [ "$out" = "$exp_null" ]; then ok "audio_mix (interp, OFS_AUDIO=null)"; else bad "audio_mix interp rc=$rc"; diff <(echo "$out") <(echo "$exp_null") | head; fi

# backend wav: o arquivo tem cabecalho RIFF correto e o PCM igual ao calculado
OFS_AUDIO=wav OFS_AUDIO_FILE="$T/saida.wav" timeout 20 "$T/mix" >"$T/wav.out" 2>&1
python3 - "$T/saida.wav" <<'PY' && ok "audio_mix (wav: cabecalho e PCM conferem)" || bad "audio_mix (wav): arquivo errado"
import struct, sys
data = open(sys.argv[1], "rb").read()
N = 2000
pcm = bytearray()
def tdiv(a, b):
    q = abs(a) // abs(b)
    return q if (a >= 0) == (b > 0) else -q
g = 5000
for i in range(30 * 735):
    l = r = 0
    if i < N:
        t = i % 100
        v = (t - 50) * 160
        l = tdiv(v * g, 10000)
        r = tdiv(-v * g, 10000)
    pcm += struct.pack("<hh", max(-32768, min(32767, l)), max(-32768, min(32767, r)))
assert data[0:4] == b"RIFF" and data[8:12] == b"WAVE" and data[12:16] == b"fmt " and data[36:40] == b"data"
assert struct.unpack("<I", data[4:8])[0] == 36 + len(pcm), "riff"
assert struct.unpack("<HHIIHH", data[20:36]) == (1, 2, 44100, 176400, 4, 16), "fmt"
assert struct.unpack("<I", data[40:44])[0] == len(pcm), "data"
assert data[44:] == bytes(pcm), "pcm"
PY

if [ "$fail" -eq 0 ]; then echo "audio: tudo ok"; else echo "audio: falhou"; fi
exit $fail
