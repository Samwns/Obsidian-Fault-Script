#!/usr/bin/env bash
# ofs/tests/nolibc/dl/run.sh: carregador ELF do runtime sem libc (ofs/stdlib/runtime/nolibc/dl_elf.ofs).
# Monta bibliotecas de teste (C -nostdlib, uma com RELR, uma com hash SysV, uma gerada pelo OFS e
# uma que depende da libc, que TEM de ser recusada), liga dl_test.ofs com --nolibc e confere a saida
# com dl.expected. x86-64 nativo; OFS_NOLIBC_ARCH=aarch64 roda o alvo aarch64 com qemu-aarch64-static
# (e precisa do ld.lld). A libc de teste (libnormal) so existe no x86-64: no aarch64 sua linha esperada
# e trocada por uma marca.
#   OFSCC_BIN=<ofscc>   (padrao: ofs/dist/ofscc)
#   OFS_RUNTIME_NOLIBC=<magma_nolibc.o ou magma_nolibc_aarch64.o>  (padrao: ofs/dist/)
set -uo pipefail
ulimit -v 4194304
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../../.." && pwd)"
export OFS_SEMI="${OFS_SEMI:-off}" NO_COLOR=1 OFS_PROGRESS=plain OFS_STDLIB_PATH="$ROOT/ofs/stdlib" OFS_STDLIB="$ROOT/ofs/stdlib"
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
LAUNCH="$ROOT/src/packaging/linux/ofs"
export OFSCC
if [ "$(uname -s)" != Linux ]; then echo "skip: dl do runtime sem libc so vale no Linux"; exit 0; fi

ARCH="${OFS_NOLIBC_ARCH:-$(uname -m)}"
case "$ARCH" in
  aarch64|arm64)
    RUNNER=qemu-aarch64-static; RT_NAME=magma_nolibc_aarch64.o; CT=aarch64-linux-gnu
    command -v "$RUNNER" >/dev/null 2>&1 || { echo "skip: $RUNNER ausente"; exit 0; }
    CLANG_T=(--target=aarch64-linux-gnu)
    export OFSCC_TARGET=aarch64-unknown-linux-gnu
    NORMAL_ESPERADO="erro normal: (aarch64: a biblioteca libc de teste so existe no x86-64)"
    ;;
  *)
    [ "$ARCH" = x86_64 ] || { echo "skip: alvo $ARCH sem runtime sem libc (x86-64 ou OFS_NOLIBC_ARCH=aarch64)"; exit 0; }
    RUNNER=""; RT_NAME=magma_nolibc.o; CT=""; CLANG_T=()
    NORMAL_ESPERADO=""
    ;;
esac
# ld.lld: o RELR so sai com ele (e o aarch64 liga com ele)
LLD="${OFS_LLD:-}"
for c in "$LLD" "$(command -v ld.lld 2>/dev/null)" /usr/lib64/rocm/llvm/bin/ld.lld /usr/bin/ld.lld /usr/lib/llvm*/bin/ld.lld; do
  if [ -n "$c" ] && [ -x "$c" ]; then LLD="$c"; break; fi
done
if [ -z "$LLD" ] || [ ! -x "$LLD" ]; then echo "skip: dl precisa do ld.lld (RELR; defina OFS_LLD)"; exit 0; fi
if [ -n "$RUNNER" ]; then CLANG_T+=(-fuse-ld=lld "--ld-path=$LLD"); fi
RT="${OFS_RUNTIME_NOLIBC:-$ROOT/ofs/dist/$RT_NAME}"
export OFS_RUNTIME_NOLIBC="$RT"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-dl-XXXXXX")"
trap 'rm -rf "$T"' EXIT
L="$T/lib"; mkdir -p "$L/sysv"
CFLAGS=(-fPIC -shared -nostdlib -ffreestanding -fno-builtin -fno-stack-protector -O2)
cc_lib() { clang "${CLANG_T[@]}" "${CFLAGS[@]}" "$@"; }
fail=0
ok() { echo "ok: $*"; }
falha() { echo "FALHA: $*"; fail=$((fail + 1)); }

cc_lib -o "$L/libbase.so" "$HERE/libbase.c" || { falha "build libbase"; exit 1; }
# RELR: o linker escreve DT_RELR (relr.c tem relocacoes RELATIVE suficientes para empacotar)
clang -fuse-ld=lld "--ld-path=$LLD" "${CFLAGS[@]}" "${CLANG_T[@]}" -Wl,-z,pack-relative-relocs -o "$L/libbase_relr.so" "$HERE/libbase.c" "$HERE/relr.c" 2>"$T/relr.log" || { tail -3 "$T/relr.log"; falha "build libbase_relr"; }
readelf -d "$L/libbase_relr.so" | grep -q '(RELR)' || falha "libbase_relr sem DT_RELR (o linker nao gerou RELR)"
cc_lib -Wl,--hash-style=sysv -o "$L/sysv/libbase.so" "$HERE/libbase.c" || falha "build sysv"
cc_lib -Wl,-rpath,'$ORIGIN' -L"$L" -o "$L/libuser.so" "$HERE/libuser.c" -lbase || falha "build libuser"
cc_lib -o "$L/libtls.so" "$HERE/libtls.c" || falha "build libtls"
if [ -z "$RUNNER" ]; then
  clang -O2 -fPIC -shared -o "$L/libnormal.so" "$HERE/libnormal.c" || falha "build libnormal"
fi
# biblioteca gerada pelo OFS: IR e .so sem libc
mkdir -p "$T/oflib"
OFSCC_MODE=ir OFSCC_INPUT="$HERE/oflib.ofs" OFSCC_C_OUT="$T/oflib/oflib.ll" "$OFSCC" >"$T/oflib/ir.log" 2>&1 || { tail -5 "$T/oflib/ir.log"; falha "IR da oflib"; }
clang "${CLANG_T[@]}" -O2 -fPIC -shared -nostdlib -ffreestanding -fno-builtin -fno-stack-protector -Wno-override-module \
  -o "$L/liboflib.so" "$T/oflib/oflib.ll" 2>"$T/oflib/cc.log" || { tail -5 "$T/oflib/cc.log"; falha "link da oflib"; }

OUT_BIN="$T/dl_test"
nice -n 10 bash "$LAUNCH" build --nolibc "$HERE/dl_test.ofs" -o "$OUT_BIN" >"$T/build.log" 2>&1 || { tail -15 "$T/build.log"; echo "FALHA: build --nolibc do dl_test"; exit 1; }
grep -q "sem libc" "$T/build.log" || falha "build do dl_test nao saiu sem libc"
OFS_DL_TEST_LIBDIR="$L" timeout 60 $RUNNER "$OUT_BIN" > "$T/out.txt" 2>&1
rc=$?
[ "$rc" -eq 0 ] || falha "rc=$rc do dl_test"
sed -e "s#$L#LIB#g" "$T/out.txt" > "$T/out.norm"
if [ "${OFS_DL_ATUALIZA:-0}" = 1 ] && [ -z "$RUNNER" ]; then
  cp "$T/out.norm" "$HERE/dl.expected"; echo "dl.expected atualizado (confira a saida antes de commitar)"; exit 0
fi
if [ -n "$NORMAL_ESPERADO" ]; then
  sed -e "s#^erro normal: .*#$NORMAL_ESPERADO#" "$HERE/dl.expected" > "$T/exp"
  sed -i -e "s#^erro normal: .*#$NORMAL_ESPERADO#" "$T/out.norm"
else
  cp "$HERE/dl.expected" "$T/exp"
fi
if diff -u "$T/exp" "$T/out.norm" > "$T/diff.txt"; then ok "dl_test ($ARCH): saida igual a dl.expected"; else cat "$T/diff.txt"; falha "dl_test ($ARCH) difere"; fi

if [ "$fail" -eq 0 ]; then echo "dl: OK ($ARCH)"; else echo "dl: $fail falha(s) ($ARCH)"; fi
exit "$fail"
