#!/usr/bin/env bash
# Testes do alvo Windows rodados no wine (x86-64, mingw): janela Win32, threads (plume, conduit,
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
# wineserver persistente durante o teste: subir o wine a cada programa custa caro e, com a maquina
# carregada, estourava o timeout das janelas (falha intermitente so sob carga)
command -v wineserver >/dev/null 2>&1 && wineserver -p 120 >/dev/null 2>&1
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

# janela Win32 (ofswin -> win32win): pixels do canvas na janela e eventos de mensagens sinteticas
src="$ROOT/ofs/tests/windows_wine/janela_win32.ofs"
if [ ! -f "$src" ]; then
  echo "skip: janela_win32 (teste local, fora do git)"
elif (ulimit -v 4194304; nice -n 10 bash "$W" build "$src" --target windows -o "$T/janela.exe" >"$T/janela.build" 2>&1); then
  (cd "$T" && timeout 60 wine ./janela.exe > janela.out 2> janela.err)
  if [ "$(tr -d '\r' < "$T/janela.out")" = "$(cat "$ROOT/ofs/tests/windows_wine/janela_win32.expected")" ]; then
    ok "janela_win32 (wine)"
  else
    bad "janela_win32 (wine): saida difere"; diff <(tr -d '\r' < "$T/janela.out") "$ROOT/ofs/tests/windows_wine/janela_win32.expected" | head -6
  fi
else
  bad "janela_win32: build Windows"; tail -3 "$T/janela.build"
fi

# app OAL no Windows (oal_x11_windows -> oal_windows -> win32win): abre, desenha e salva um quadro
oaldir="$T/oal"; mkdir -p "$oaldir"; cp "$ROOT/ofs/tests/oal/use_form.oal" "$ROOT/ofs/tests/oal/logica.ofs" "$oaldir/"
if (cd "$oaldir" && ulimit -v 4194304; nice -n 10 bash "$W" build --target windows use_form.oal -o app.exe >build.log 2>&1); then
  shot_win="$(winepath -w "$oaldir/shot.ppm" 2>/dev/null | tail -1)"   # a ultima linha: camadas de video podem escrever avisos antes
  got="$(cd "$oaldir" && OAL_SHOT="$shot_win" timeout 60 wine ./app.exe 2>/dev/null | tr -d '\r' | grep -c 'backend=win32')"
  # 412x868 RGB: cabecalho P6 + 412*868*3 bytes
  sz="$(stat -c %s "$oaldir/shot.ppm" 2>/dev/null || echo 0)"
  if [ "$got" = 1 ] && [ "$sz" -gt 1072000 ]; then ok "app OAL no Windows (wine): janela win32 e quadro de $sz bytes"; else bad "app OAL no Windows (wine): backend=$got quadro=$sz"; fi
else
  bad "app OAL: build Windows"; tail -3 "$oaldir/build.log"
fi

# app OAL com bloco desktop no Windows (oal_desk_run -> ofswin -> win32win): janela no tamanho
# certo (DPI 96 forcado), backend win32 e quadro de 300x200
deskdir="$T/oal_desk"; mkdir -p "$deskdir"
printf 'desktop "Janela"\n  size 300 200\nscreen principal\n  column bg=#181825\n    text "Oi" fg=#cdd6f4\n' > "$deskdir/app.oal"
if (cd "$deskdir" && ulimit -v 4194304; nice -n 10 bash "$W" build --target windows app.oal -o app.exe >build.log 2>&1); then
  shot_win="$(winepath -w "$deskdir/shot.ppm" 2>/dev/null | tail -1)"
  got="$(cd "$deskdir" && OFS_DPI=96 OAL_SHOT="$shot_win" timeout 60 wine ./app.exe 2>/dev/null | tr -d '\r' | grep -c 'backend=win32')"
  dims="$(sed -n 2p "$deskdir/shot.ppm" 2>/dev/null)"
  if [ "$got" = 1 ] && [ "$dims" = "300 200" ]; then ok "app OAL com desktop no Windows (wine): backend win32, janela 300x200"; else bad "app OAL com desktop no Windows (wine): backend=$got quadro='$dims'"; fi
else
  bad "app OAL com desktop: build Windows"; tail -3 "$deskdir/build.log"
fi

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
