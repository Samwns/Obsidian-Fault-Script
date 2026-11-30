#!/usr/bin/env bash
# ofs/tests/nolibc/run.sh: OFS sem libc (roadmap secao 6, --nolibc). Programas com .expected
# (hello, argv, alloc, arquivo) rodam ligados ao runtime sem libc: saida igual ao .expected e
# rc 0; a ligacao e estatica (`file`) e sem simbolo indefinido (`nm -u` vazio). Teste
# diferencial de float: %.15g e strtod em 1 milhao de valores + bordas, contra a glibc
# (fmt_gen.c, so ferramenta de teste). Threads (plume, L3), rede, tempo, processos e arquivos (L5) ligam sem libc; dlopen de bibliotecas ELF sem libc: ofs/tests/nolibc/dl/run.sh.
#   OFSCC_BIN=<ofscc>   (padrao: ofs/dist/ofscc)
#   OFS_RUNTIME_NOLIBC=<magma_nolibc.o>  (padrao: ofs/dist/magma_nolibc.o)
#   OFS_NOLIBC_N=<n>    valores do teste de float (padrao 1000000)
#   OFS_NOLIBC_ARCH=aarch64  roda o alvo aarch64 (cross a partir do x86-64, executa com qemu-aarch64-static)
#                       e usa magma_nolibc_aarch64.o; padrao: a arquitetura do host (x86-64).
set -uo pipefail
ulimit -v 4194304
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
export OFS_SEMI="${OFS_SEMI:-off}" NO_COLOR=1 OFS_PROGRESS=plain OFS_STRICT_FAULT=1
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" OFS_STDLIB="$ROOT/ofs/stdlib"
export OFS_QUARTZ_CACHE="${TMPDIR:-/tmp}/ofs-nolibc-quartz-$$" OFS_XENOLITH_CACHE="${TMPDIR:-/tmp}/ofs-nolibc-xen-$$"
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
export OFSCC
ARCH="${OFS_NOLIBC_ARCH:-$(uname -m)}"
RUNNER=""
case "$ARCH" in
  aarch64|arm64) export OFSCC_TARGET=aarch64-unknown-linux-gnu; RUNNER="qemu-aarch64-static"; RT_NAME=magma_nolibc_aarch64.o ;;
  *) RT_NAME=magma_nolibc.o ;;
esac
RT="${OFS_RUNTIME_NOLIBC:-$ROOT/ofs/dist/$RT_NAME}"
export OFS_RUNTIME_NOLIBC="$RT"
LAUNCH="$ROOT/src/packaging/linux/ofs"
N="${OFS_NOLIBC_N:-1000000}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-nolibc-XXXXXX")"
trap 'rm -rf "$T" "$OFS_QUARTZ_CACHE" "$OFS_XENOLITH_CACHE"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
ok() { echo "ok: $*"; }

if [ "$(uname -s)" != Linux ]; then echo "skip: ofs build --nolibc so esta ligado no Linux"; exit 0; fi
if [ -n "$RUNNER" ] && ! command -v "$RUNNER" >/dev/null 2>&1; then echo "skip: $RUNNER ausente (aarch64 nao roda aqui)"; exit 0; fi
if [ -z "$RUNNER" ] && [ "$(uname -m)" != x86_64 ]; then echo "skip: alvo $(uname -m) sem runtime nolibc (x86-64 ou OFS_NOLIBC_ARCH=aarch64)"; exit 0; fi
if [ ! -f "$RT" ]; then echo "FAIL: runtime sem libc ausente: $RT (rode a montagem do magma_nolibc)"; exit 1; fi

build_nl() { # build_nl <fonte.ofs> <bin>
  nice -n 10 bash "$LAUNCH" build --nolibc "$1" -o "$2" > "$2.blog" 2>&1
}

# 1. programas com saida conhecida
for t in hello argv alloc arquivo plume_nolibc; do
  if ! build_nl "$HERE/$t.ofs" "$T/$t"; then fail "$t: nao compila sem libc"; tail -3 "$T/$t.blog"; continue; fi
  if [ "$t" = arquivo ]; then
    out="$(timeout 20 $RUNNER "$T/$t" "$T" 2>&1)"; rc=$?
  elif [ "$t" = argv ]; then
    out="$(timeout 10 $RUNNER "$T/$t" uno dos 2>&1)"; rc=$?
  else
    out="$(timeout 20 $RUNNER "$T/$t" 2>&1)"; rc=$?
  fi
  if [ "$rc" -ne 0 ]; then fail "$t: rc=$rc"; continue; fi
  if [ "$out" != "$(cat "$HERE/$t.expected")" ]; then fail "$t: saida"; diff <(echo "$out") "$HERE/$t.expected" | head -5; continue; fi
  ok "$t (sem libc, saida igual ao .expected)"
done

# 2. ligacao: estatica e sem simbolo indefinido (criterio do L7)
if [ -f "$T/hello" ]; then
  if file "$T/hello" | grep -q "statically linked"; then ok "hello: estatico (file)"; else fail "hello: nao estatico"; fi
  if [ -n "$RUNNER" ] && ! file "$T/hello" | grep -q "aarch64"; then fail "hello: nao e aarch64"; fi
  und="$(nm -u "$T/hello" 2>/dev/null | wc -l)"
  if [ "$und" -eq 0 ]; then ok "hello: nm -u vazio"; else fail "hello: nm -u tem $und simbolos"; nm -u "$T/hello" | head; fi
  echo "info: tamanho do hello sem libc: $(stat -c %s "$T/hello") bytes"
fi

# 3. float: %.15g e strtod contra a glibc (1 milhao + bordas)
if cc -O2 "$HERE/fmt_gen.c" -o "$T/fmt_gen" -lm 2>"$T/gen.err" && "$T/fmt_gen" "$N" 7 "$T" 2>/dev/null; then
  if build_nl "$HERE/fmt_g15_diff.ofs" "$T/g15" && build_nl "$HERE/fmt_strtod_diff.ofs" "$T/sd"; then
    timeout 900 $RUNNER "$T/g15" < "$T/g15_in.txt" > "$T/g15_out.txt" 2>&1
    if cmp -s "$T/g15_out.txt" "$T/g15_exp.txt"; then ok "float %.15g: $(wc -l < "$T/g15_out.txt") valores iguais a glibc"; else fail "float %.15g difere da glibc"; diff "$T/g15_out.txt" "$T/g15_exp.txt" | head -4; fi
    timeout 900 $RUNNER "$T/sd" < "$T/sd_in.txt" > "$T/sd_out.txt" 2>&1
    if cmp -s "$T/sd_out.txt" "$T/sd_exp.txt"; then ok "float strtod: $(wc -l < "$T/sd_out.txt") textos iguais a glibc (bits)"; else fail "strtod difere da glibc"; diff "$T/sd_out.txt" "$T/sd_exp.txt" | head -4; fi
  else fail "float: programa de teste nao compila sem libc"; fi
else
  fail "gerador de referencia (cc) indisponivel: $(head -2 "$T/gen.err" 2>/dev/null)"
fi

# 3b. matematica (exp, log, pow, sin, cos, tan) contra a glibc: ate 1 ulp em 220 mil entradas
if build_nl "$HERE/math_diff.ofs" "$T/mdiff" && cc -O1 -ffp-contract=off "$HERE/math_diff.c" -o "$T/mdiff_ref" -lm 2>"$T/mref.err"; then
  if timeout 300 $RUNNER "$T/mdiff" > "$T/mdiff_out.txt" 2>&1 && "$T/mdiff_ref" < "$T/mdiff_out.txt" > "$T/mdiff_rep.txt"; then
    ok "math vs glibc: $(tail -1 "$T/mdiff_rep.txt")"
  else fail "math: mais de 1 ulp da glibc"; cat "$T/mdiff_rep.txt" 2>/dev/null | head -14; fi
else fail "math: programa de teste nao compila sem libc: $(head -2 "$T/mref.err" 2>/dev/null)"; fi

# 4. processos (L5): posix_spawnp, fork, pipe, waitpid e ambiente (setenv/unsetenv) pela syscall
if build_nl "$HERE/process_nolibc.ofs" "$T/process_nolibc"; then
  out="$(timeout 20 $RUNNER "$T/process_nolibc" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$(cat "$HERE/process_nolibc.expected")" ]; then ok "process (sem libc): spawn, pipe, waitpid, codigo de saida e env iguais ao esperado"
  else fail "process: saida difere (rc=$rc)"; diff <(echo "$out") "$HERE/process_nolibc.expected" | head -5; fi
else fail "process: nao compila sem libc"; tail -3 "$T/process_nolibc.blog"; fi

# 4b. arquivos e diretorios (L5): mkdir, stat, access, rename, opendir/readdir, unlink, rmdir, getcwd
if build_nl "$HERE/fs_nolibc.ofs" "$T/fs_nolibc"; then
  FSD="$T/fsdir"; mkdir -p "$FSD"
  out="$(timeout 20 $RUNNER "$T/fs_nolibc" "$FSD" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$(cat "$HERE/fs_nolibc.expected")" ]; then ok "fs (sem libc): mkdir, stat, access, rename, readdir, unlink, rmdir iguais ao esperado"
  else fail "fs: saida difere (rc=$rc)"; diff <(echo "$out") "$HERE/fs_nolibc.expected" | head -5; fi
else fail "fs: nao compila sem libc"; tail -3 "$T/fs_nolibc.blog"; fi

# 5. getaddrinfo (L5): /etc/hosts, DNS por UDP contra um servidor falso em 127.0.0.1 (dns_fake.c,
# so teste), literais, localhost e familia; sem /etc/hosts (localhost cai no 127.0.0.1 e ::1)
if cc -O1 "$HERE/dns_fake.c" -o "$T/dns_fake" 2>"$T/dns.err" && build_nl "$HERE/net_dns.ofs" "$T/net_dns"; then
  DNS_PORT=$((20000 + $$ % 20000))
  "$T/dns_fake" "$DNS_PORT" & DNS_PID=$!
  sleep 0.3
  printf '127.0.0.1 localhost\n::1 localhost ip6-localhost\n10.0.0.5 maquina.teste maquina # comentario\n' > "$T/hosts"
  printf 'nameserver 127.0.0.1\noptions timeout:1 attempts:2\n' > "$T/resolv.conf"
  : > "$T/hosts_vazio"
  out="$(OFS_HOSTS="$T/hosts" OFS_RESOLV_CONF="$T/resolv.conf" OFS_DNS_PORT="$DNS_PORT" timeout 60 $RUNNER "$T/net_dns" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$(cat "$HERE/net_dns.expected")" ]; then ok "getaddrinfo: hosts, DNS A/AAAA, NXDOMAIN, timeout e literais iguais ao esperado"
  else fail "getaddrinfo: saida difere"; diff <(echo "$out") "$HERE/net_dns.expected" | head -6; fi
  out="$(OFS_HOSTS="$T/hosts_vazio" OFS_RESOLV_CONF="$T/resolv.conf" OFS_DNS_PORT="$DNS_PORT" timeout 60 $RUNNER "$T/net_dns" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$(cat "$HERE/net_dns_sem_hosts.expected")" ]; then ok "getaddrinfo sem /etc/hosts: localhost por fallback, nomes so pelo DNS"
  else fail "getaddrinfo sem hosts: saida difere"; diff <(echo "$out") "$HERE/net_dns_sem_hosts.expected" | head -6; fi
  kill "$DNS_PID" 2>/dev/null; wait "$DNS_PID" 2>/dev/null
else fail "getaddrinfo: programa de teste nao compila sem libc"; fi

# 6. tempo (L5): localtime_r, gmtime_r, mktime, timegm e strftime contra a glibc (tz_ref.c), com
# TZif (v2/v3 com regra do rodape), regras POSIX no TZ e /etc/localtime (TZ sem valor)
if cc -O1 "$HERE/tz_ref.c" -o "$T/tz_ref" 2>"$T/tzref.err" && build_nl "$HERE/tz_diff.ofs" "$T/tz_diff"; then
  "$T/tz_ref" gen "${OFS_TZ_N:-3000}" 7 > "$T/tz_in.txt"
  tz_ok=0; tz_bad=0
  for z in UTC America/New_York Europe/London Australia/Sydney Asia/Kolkata Pacific/Chatham America/Sao_Paulo Africa/Casablanca Europe/Berlin America/Argentina/Buenos_Aires ":America/Los_Angeles" "EST5EDT,M3.2.0,M11.1.0" "<+03>-3" "XYZ-1:30:15" "ABC5DEF4,J60,J300/2:30" "" "-unset-"; do
    if [ "$z" = "-unset-" ]; then
      env -u TZ "$T/tz_ref" < "$T/tz_in.txt" > "$T/tz_r.txt" 2>&1
      env -u TZ $RUNNER "$T/tz_diff" < "$T/tz_in.txt" > "$T/tz_o.txt" 2>&1
      zn="(TZ sem valor)"
    else
      TZ="$z" "$T/tz_ref" < "$T/tz_in.txt" > "$T/tz_r.txt" 2>&1
      TZ="$z" $RUNNER "$T/tz_diff" < "$T/tz_in.txt" > "$T/tz_o.txt" 2>&1
      zn="$z"
    fi
    if cmp -s "$T/tz_o.txt" "$T/tz_r.txt" && [ -s "$T/tz_r.txt" ]; then tz_ok=$((tz_ok+1))
    else tz_bad=$((tz_bad+1)); fail "tempo TZ=$zn difere da glibc"; diff "$T/tz_o.txt" "$T/tz_r.txt" | head -4; fi
  done
  if [ "$tz_bad" -eq 0 ]; then ok "tempo: $tz_ok fusos x $(wc -l < "$T/tz_in.txt") instantes iguais a glibc (localtime_r, gmtime_r, mktime, timegm, strftime)"; fi
else fail "tempo: programa de teste nao compila sem libc: $(head -2 "$T/tzref.err" 2>/dev/null)"; fi

# 5b. http (L5) sem libc: http.request contra um servidor de loopback (http_srv.py, so teste):
# redirecionamento, GET, POST com corpo. Pulado sem python3.
if command -v python3 >/dev/null 2>&1 && build_nl "$ROOT/ofs/tests/regress/w3_http_loopback.ofs" "$T/w3_http"; then
  HTTP_PORT=$((40000 + $$ % 20000))
  python3 -I "$HERE/http_srv.py" "$HTTP_PORT" & HTTP_PID=$!
  sleep 0.5
  out="$(OFS_TEST_PORT="$HTTP_PORT" timeout 30 $RUNNER "$T/w3_http" 2>&1)"; rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$(cat "$ROOT/ofs/tests/regress/w3_http_loopback.expected")" ]; then ok "http (sem libc): redirecionamento, GET e POST iguais ao esperado"
  else fail "http: saida difere (rc=$rc)"; diff <(echo "$out") "$ROOT/ofs/tests/regress/w3_http_loopback.expected" | head -5; fi
  kill "$HTTP_PID" 2>/dev/null; wait "$HTTP_PID" 2>/dev/null
else echo "info: http sem libc pulado (python3 ausente ou programa nao compila)"; fi

if [ "$FAILED" -eq 0 ]; then echo "nolibc: todos ok"; else echo "nolibc: $FAILED falha(s)"; fi
exit "$FAILED"
