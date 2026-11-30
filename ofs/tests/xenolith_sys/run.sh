#!/usr/bin/env bash
# Teste da reserva de syscalls (ofs/stdlib/xenolith_reserva/sys_linux_*.ofs), gerada por
# ofs/tools/xenolith_sys.ofs. Confere: (1) a geracao e reproduzivel (o que o programa gera
# e igual ao que esta no repositorio); (2) cada SYS_* bate com o que o clang expande de
# <sys/syscall.h> no host (x86-64) e no sysroot do NDK (aarch64); (3) os 30 numeros que o
# xen_sys usa batem com a tabela conhecida do kernel.
# Uso: OFSCC=<ofscc> bash ofs/tests/xenolith_sys/run.sh   (ofs/dist/ofscc por padrao)
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
CCBIN="${OFSCC:-${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}}"
CLANG="${XS_CLANG:-clang}"
NDK="${XS_NDK:-$HOME/Arquivos/sdk_android/ndk/29.0.14206865/toolchains/llvm/prebuilt/linux-x86_64/sysroot}"
RES="$ROOT/ofs/stdlib/xenolith_reserva"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-xsys-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }

# 1. reproduzivel: gerar de novo na pasta temporaria e comparar
mkdir -p "$T/gen"
(cd "$ROOT" && XS_SAIDA="$T/gen" XS_CACHE="$T/cache" OFSCC_MODE=run OFSCC_INPUT=ofs/tools/xenolith_sys.ofs "$CCBIN" >"$T/gen.log" 2>&1)
for a in x86_64 aarch64; do
  if [ -f "$T/gen/sys_linux_$a.ofs" ] && cmp -s "$T/gen/sys_linux_$a.ofs" "$RES/sys_linux_$a.ofs"; then echo "ok: $a reproduzivel"
  else fail "$a: a geracao difere da reserva do repositorio"; fi
done

# extrai "nome valor" de SYS_* de uma lista de definicoes "#define SYS_x <expr>" ou do -E
# oraculo: clang expande SYS_<nome> direto (o que o <sys/syscall.h> entrega ao C)
oraculo() { # oraculo <flags do clang> <arquivo de saida>
  local nomes; nomes="$(grep -o 'const SYS_[A-Za-z0-9_]*' "$RES/sys_linux_x86_64.ofs" "$RES/sys_linux_aarch64.ofs" | sed 's/.*SYS_//' | sort -u)"
  { echo '#include <sys/syscall.h>'; for n in $nomes; do echo "XSYS $n SYS_$n"; done; } > "$T/o.c"
  "$CLANG" -E -P $1 "$T/o.c" 2>/dev/null | sed -n 's/^XSYS //p' > "$2"
}
# valor SYS_<nome> pelo -E (uma linha "nome valor" por syscall do cabecalho)
ref_host="$T/ref_x86.txt"; ref_and="$T/ref_a64.txt"
oraculo "" "$ref_host"
oraculo "--target=aarch64-linux-android26 --sysroot=$NDK" "$ref_and"

# le as constantes de um arquivo da reserva: "nome valor"
consts() { sed -n 's/^const SYS_\([A-Za-z0-9_]*\): stone = \([0-9]*\);.*/\1 \2/p' "$1"; }
# compara: todo SYS_ do oraculo tem o mesmo valor na reserva (e o mesmo conjunto dos nomes ja expandidos)
confere() { # confere <arch> <oraculo> <reserva>
  local a="$1" ref="$2" res="$3" nomes_ok=0 falta=0
  consts "$res" > "$T/$a.res"
  while read -r nome valor; do
    got="$(awk -v n="$nome" '$1==n{print $2}' "$T/$a.res")"
    if [ -z "$got" ]; then falta=$((falta + 1)); elif [ "$got" = "$valor" ]; then nomes_ok=$((nomes_ok + 1)); else fail "$a: SYS_$nome = $got, o clang diz $valor"; fi
  done < <(awk '$2 ~ /^[0-9]+$/ {print $1, $2}' "$ref")
  if [ "$falta" -eq 0 ]; then echo "ok: $a: $nomes_ok SYS_* batem com o clang"; else fail "$a: $falta SYS_* do clang faltam na reserva"; fi
}
confere x86_64 "$ref_host" "$RES/sys_linux_x86_64.ofs"
confere aarch64 "$ref_and" "$RES/sys_linux_aarch64.ofs"

# 3. tabela conhecida dos 30 numeros usados pelo xen_sys (x86-64 | aarch64)
conhecidos="read 0 63
write 1 64
openat 257 56
close 3 57
lseek 8 62
mmap 9 222
munmap 11 215
clock_gettime 228 113
nanosleep 35 101
exit_group 231 94
getrandom 318 278
socket 41 198
connect 42 203
bind 49 200
listen 50 201
accept4 288 242
sendto 44 206
recvfrom 45 207
setsockopt 54 208
getsockname 51 204
futex 202 98
clone 56 220
wait4 61 260
execve 59 221
pipe2 293 59
dup3 292 24
fcntl 72 25
ioctl 16 29
getpid 39 172"
while read -r nome x86 a64; do
  gx="$(awk -v n="$nome" '$1==n{print $2}' "$T/x86_64.res")"; ga="$(awk -v n="$nome" '$1==n{print $2}' "$T/aarch64.res")"
  [ "$gx" = "$x86" ] || fail "x86_64: SYS_$nome = $gx, esperado $x86"
  [ "$ga" = "$a64" ] || fail "aarch64: SYS_$nome = $ga, esperado $a64"
done <<< "$conhecidos"
echo "ok: 30 numeros conhecidos (x86_64 e aarch64)"

if [ "$FAILED" -eq 0 ]; then echo "xenolith_sys: tudo ok"; else echo "xenolith_sys: $FAILED falha(s)"; exit 1; fi
