#!/usr/bin/env bash
# Testes do alvo Windows rodados no wine (x86-64, mingw): threads (plume, conduit,
# clasp), alocacao inline e audio_desktop (backend waveout, pelo winmm.dll).
# Compila cada programa com --target windows, roda com wine e compara a saida com
# o .expected (fim de linha CRLF do console do Windows e normalizado). O audio
# compara o checksum do PCM com o do backend null no Linux.
# Sem wine ou sem x86_64-w64-mingw32-gcc: pula (sai com 0).
#   OFS_RUNTIME_WIN=<magma_win.o>  runtime Windows (padrao: o do launcher)
set -uo pipefail
cd "$(dirname "$0")"
ROOT="$(cd ../../.. && pwd)"
W="$ROOT/src/packaging/linux/ofs"
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=d"
command -v wine >/dev/null 2>&1 || { echo "skip: wine nao encontrado"; exit 0; }
command -v x86_64-w64-mingw32-gcc >/dev/null 2>&1 || { echo "skip: mingw (x86_64-w64-mingw32-gcc) nao encontrado"; exit 0; }
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-wine-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok: $1"; }
bad() { echo "FAIL: $1"; fail=1; }

for t in plume_basic conduit_basic conduit_tematico clasp_counter opt_alloc_inline plume_propaga plume_throw; do
  src="$ROOT/ofs/tests/regress/$t.ofs"
  if ! (ulimit -v 4194304; nice -n 10 bash "$W" build "$src" --target windows -o "$T/$t.exe" >"$T/$t.build" 2>&1); then
    bad "$t: build Windows"; continue
  fi
  (cd "$T" && timeout 60 wine "./$t.exe" > "$t.out" 2> "$t.err")
  if [ "$(tr -d '\r' < "$T/$t.out")" = "$(cat "$ROOT/ofs/tests/regress/$t.expected")" ]; then
    ok "$t (wine)"
  else
    bad "$t (wine): saida difere do .expected"
  fi
done

# audio: o backend waveout (winmm) e o wav devem dar o mesmo PCM que o null do Linux
src="$ROOT/ofs/tests/audio/audio_mix.ofs"
(ulimit -v 4194304; nice -n 10 bash "$W" build "$src" -o "$T/mix_lin" >/dev/null 2>&1) || bad "audio: build Linux"
(ulimit -v 4194304; nice -n 10 bash "$W" build "$src" --target windows -o "$T/mix.exe" >/dev/null 2>&1) || bad "audio: build Windows"
ref="$(OFS_AUDIO=null "$T/mix_lin" 2>/dev/null | sed -n 's/^checksum //p')"
for be in wav waveout; do
  got="$(cd "$T" && OFS_AUDIO=$be OFS_AUDIO_FILE="$T/mix_$be.wav" timeout 60 wine ./mix.exe 2>/dev/null | tr -d '\r' | sed -n 's/^checksum //p')"
  if [ -n "$ref" ] && [ "$got" = "$ref" ]; then ok "audio $be (wine): checksum $got"; else bad "audio $be (wine): checksum '$got' != null '$ref'"; fi
done

[ "$fail" -eq 0 ] && echo "windows_wine: tudo ok" || { echo "windows_wine: falhas"; exit 1; }
