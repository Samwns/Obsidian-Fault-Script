#!/usr/bin/env bash
# Windows sem C runtime (roadmap secao 6, L6 e L3 no Windows): `ofs build --target windows --nolibc`
# liga os programas com magma_windows_nocrt.o (so kernel32, ofs/stdlib/runtime/magma_windows_nocrt.ofs)
# e tls_win64.o, sem msvcrt nem ucrt. Para cada teste: o .exe nao importa msvcrt/ucrt (so
# KERNEL32.dll), roda no wine e a saida e igual ao .expected do teste Linux (ofs/tests/nolibc).
# Inclui threads (plume sobre CreateThread e SRWLOCK) e argv com UTF-8 e aspas.
# Depois (L6, itens 1 a 5): rede (Winsock: sockets, loopback, http, getaddrinfo), processos (CreateProcessW
# com pipes), arquivos e diretorios (*W), relogio local (GetTimeZoneInformation, TZ=America/New_York),
# random (bcrypt), dlopen/dlsym e system(), e o link sem mingw (OFS_WIN_LINKER=lld: lld-link + import libs).
# Sem wine ou sem x86_64-w64-mingw32-gcc: pula (sai com 0).
set -uo pipefail
cd "$(dirname "$0")"
ROOT="$(cd ../../.. && pwd)"
W_DIR="$ROOT/ofs/tests/windows_nocrt"
W="$ROOT/src/packaging/linux/ofs"
NL="$ROOT/ofs/tests/nolibc"
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain WINEDEBUG=-all
command -v wine >/dev/null 2>&1 || { echo "skip: wine nao encontrado"; exit 0; }
command -v x86_64-w64-mingw32-gcc >/dev/null 2>&1 || { echo "skip: mingw (x86_64-w64-mingw32-gcc) nao encontrado"; exit 0; }
command -v llvm-readobj >/dev/null 2>&1 || { echo "skip: llvm-readobj nao encontrado"; exit 0; }
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-wnocrt-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok: $1"; }
bad() { echo "FAIL: $1"; fail=1; }

# importacoes do .exe: nada de msvcrt/ucrt (o kernel32 e o unico DLL)
imports_ok() { # imports_ok <exe>
  local dlls
  dlls="$(llvm-readobj --coff-imports "$1" 2>/dev/null | sed -n 's/^ *Name: //p' | tr '[:upper:]' '[:lower:]' | sort -u | paste -sd' ' -)"
  case " $dlls " in *msvcrt*|*ucrt*|*vcruntime*) return 1 ;; esac
  printf '%s' "$dlls"
}

build() { # build <fonte.ofs> <saida.exe>
  (ulimit -v 4194304; nice -n 10 bash "$W" build "$1" --target windows --nolibc -o "$2" >"$2.log" 2>&1)
}

for t in hello argv alloc arquivo plume_nolibc; do
  src="$NL/$t.ofs"
  if ! build "$src" "$T/$t.exe"; then bad "$t: build --nolibc Windows"; tail -5 "$T/$t.exe.log"; continue; fi
  dlls="$(imports_ok "$T/$t.exe")" || { bad "$t: importa msvcrt/ucrt"; continue; }
  case "$t" in
    argv) args=(uno dos) ;;
    arquivo) args=(.) ;;
    *) args=() ;;
  esac
  (cd "$T" && timeout 60 wine "./$t.exe" "${args[@]}" > "$t.out" 2> "$t.err")
  rc=$?
  if [ "$rc" -ne 0 ]; then bad "$t (wine): rc=$rc"; continue; fi
  if [ "$(tr -d '\r' < "$T/$t.out")" = "$(cat "$NL/$t.expected")" ]; then
    ok "$t (wine, sem msvcrt; importa: $dlls)"
  else
    bad "$t (wine): saida difere do .expected"; diff <(tr -d '\r' < "$T/$t.out") "$NL/$t.expected" | head -6
  fi
done

# threads e alocacao inline (L3 no Windows): os mesmos programas de ofs/tests/regress que o windows_wine
# roda com msvcrt; aqui com --nolibc, sem msvcrt, e a saida igual ao .expected deles
REG="$ROOT/ofs/tests/regress"
for t in plume_basic plume_propaga plume_throw conduit_basic conduit_tematico clasp_counter opt_alloc_inline; do
  if ! build "$REG/$t.ofs" "$T/$t.exe"; then bad "$t: build --nolibc Windows"; tail -5 "$T/$t.exe.log"; continue; fi
  dlls="$(imports_ok "$T/$t.exe")" || { bad "$t: importa msvcrt/ucrt"; continue; }
  (cd "$T" && timeout 60 wine "./$t.exe" > "$t.out" 2> "$t.err")
  rc=$?
  if [ "$rc" -ne 0 ]; then bad "$t (wine): rc=$rc"; continue; fi
  if [ "$(tr -d '\r' < "$T/$t.out")" = "$(cat "$REG/$t.expected")" ]; then
    ok "$t (wine, threads sem msvcrt; importa: $dlls)"
  else
    bad "$t (wine): saida difere do .expected"; diff <(tr -d '\r' < "$T/$t.out") "$REG/$t.expected" | head -6
  fi
done

# argv com UTF-8, aspas e barras: o mesmo teste do programa contra o CommandLineToArgvW do sistema
# (argv_ref.c, compilado so para o teste, com shell32). Mesma linha de comando para os dois.
cat > "$T/argv_all.ofs" <<'EOF'
extern vein ofs_nolibc_argc() -> stone
extern vein ofs_nolibc_argv(i: stone) -> obsidian

core main() {
    forge n = ofs_nolibc_argc();
    echo(n - 1);
    forge i = 1;
    while (i < n) {
        echo(ofs_nolibc_argv(i));
        i++;
    }
}
EOF
if build "$T/argv_all.ofs" "$T/argv_all.exe" && x86_64-w64-mingw32-gcc -O2 -o "$T/argv_ref.exe" "$PWD/argv_ref.c" -lshell32 >"$T/ref.log" 2>&1; then
  args=("ação" "dois espaços" 'a "b" c\"d' 'x\\' '"' '' 'p\"q' 'tab	x' 'fim\')
  (cd "$T" && timeout 60 wine ./argv_all.exe "${args[@]}" 2>/dev/null | tr -d '\r' > argv_ours.out)
  (cd "$T" && timeout 60 wine ./argv_ref.exe "${args[@]}" 2>/dev/null | tr -d '\r' > argv_ref.out)
  if [ -s "$T/argv_ref.out" ] && cmp -s "$T/argv_ours.out" "$T/argv_ref.out"; then
    ok "argv UTF-8, aspas e barras = CommandLineToArgvW do sistema ($(head -1 "$T/argv_ref.out") argumentos)"
  else
    bad "argv difere do CommandLineToArgvW"; diff "$T/argv_ref.out" "$T/argv_ours.out" | head -10
  fi
else
  bad "argv: build do programa ou do oraculo (argv_ref.c)"; tail -3 "$T/argv_all.exe.log" 2>/dev/null
fi


# wrun <nome> <fonte.ofs> <expected|-> [args]: build --nolibc Windows, sem msvcrt/ucrt, roda no wine
# (cwd = $T) e compara a saida com o .expected (\r tirado). Com expected "-" so roda e mostra a saida.
wrun() {
  local nome="$1" src="$2" exp="$3" dlls rc; shift 3
  if ! build "$src" "$T/$nome.exe"; then bad "$nome: build --nolibc Windows"; tail -5 "$T/$nome.exe.log"; return; fi
  dlls="$(imports_ok "$T/$nome.exe")" || { bad "$nome: importa msvcrt/ucrt"; return; }
  (cd "$T" && timeout 60 wine "./$nome.exe" "$@" > "$T/$nome.out" 2> "$T/$nome.err"); rc=$?
  if [ "$exp" = "-" ]; then ok "$nome (wine, rc=$rc, importa: $dlls)"; return; fi
  if [ "$rc" -ne 0 ]; then bad "$nome (wine): rc=$rc"; return; fi
  if [ "$(tr -d '\r' < "$T/$nome.out")" = "$(cat "$exp")" ]; then
    ok "$nome (wine, sem msvcrt; importa: $dlls)"
  else
    bad "$nome (wine): saida difere do .expected"; diff <(tr -d '\r' < "$T/$nome.out") "$exp" | head -6
  fi
}

# L6 itens 1 a 4 (kernel32, ws2_32, bcrypt): rede, processos, arquivos, tempo, random, bibliotecas
RG="$ROOT/ofs/tests/regress"
wrun xenolith_net "$RG/xenolith_net.ofs" "$RG/xenolith_net.expected"
wrun xenolith_net6 "$RG/xenolith_net6.ofs" "$RG/xenolith_net6.expected"
if command -v python3 >/dev/null 2>&1; then
  HP=$((40000 + $$ % 20000)); python3 -I "$NL/http_srv.py" "$HP" & HPID=$!
  sleep 0.5
  OFS_TEST_PORT="$HP" wrun w3_http_loopback "$RG/w3_http_loopback.ofs" "$RG/w3_http_loopback.expected"
  kill "$HPID" 2>/dev/null; wait "$HPID" 2>/dev/null
else
  echo "info: http (Winsock) pulado: sem python3"
fi
wrun proc_win "$W_DIR/proc_win.ofs" "$W_DIR/proc_win.expected"
wrun fs_nolibc "$NL/fs_nolibc.ofs" "$NL/fs_nolibc.expected" .
wrun chrono_basic "$RG/chrono_basic.ofs" "$RG/chrono_basic.expected"
TZ=America/New_York wrun tempo_win "$W_DIR/tempo_win.ofs" "$W_DIR/tempo_win.expected"
wrun random_basic "$RG/random_basic.ofs" "$RG/random_basic.expected"
wrun w3_zip_deflate "$RG/w3_zip_deflate.ofs" "$RG/w3_zip_deflate.expected"
wrun dlib_win "$W_DIR/dlib_win.ofs" "$W_DIR/dlib_win.expected"
# link sem mingw (L6, item 5): lld-link com as import libs de nocrt_win/api_sistema.txt
OFS_WIN_LINKER=lld wrun hello_lld "$NL/hello.ofs" "$NL/hello.expected"
OFS_WIN_LINKER=lld wrun proc_win_lld "$W_DIR/proc_win.ofs" "$W_DIR/proc_win.expected"

[ "$fail" -eq 0 ] && echo "windows_nocrt: tudo ok" || { echo "windows_nocrt: falhas"; exit 1; }
