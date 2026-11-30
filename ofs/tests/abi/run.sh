#!/usr/bin/env bash
# Struct por valor na ABI C (monolith layout(c) em extern/rift): nativo (O0 e O2)
# e interpretador (ofs run) contra o mesmo programa em C; aarch64 (NDK + qemu-user)
# quando o NDK e o qemu existem. Uso: bash ofs/tests/abi/run.sh
set -uo pipefail
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib"
CC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
RT="${OFS_RUNTIME:-$(dirname "$CC")/magma.o}"
W="$ROOT/src/packaging/linux/ofs"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-abi-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok: $1"; }
bad() { echo "FALHOU: $1"; fail=1; }
clang -O0 -shared -fPIC "$HERE/struct_c_lib.c" -o "$T/libstructc.so" || { echo "FALHOU: lib C"; exit 1; }
clang -O0 "$HERE/struct_c_drv.c" "$T/libstructc.so" -Wl,-rpath,"$T" -o "$T/drv" || { echo "FALHOU: driver C"; exit 1; }
"$T/drv" | sed -E 's/\.0( |$)/\1/g; s/\.0$//' > "$T/c.txt"
sed -E 's/\.0( |$)/\1/g; s/\.0$//' "$HERE/struct_c.expected" > "$T/exp.txt"
cmp -s "$T/c.txt" "$T/exp.txt" && ok "referencia em C" || bad "referencia em C difere do .expected"
# interpretador
(ulimit -v 4194304; OFSCC_MODE=run OFSCC_INPUT="$HERE/struct_c.ofs" OFS_FFI_LIBS="$T/libstructc.so" timeout 60 "$CC") > "$T/run.out" 2> "$T/run.err"
cmp -s "$T/run.out" "$HERE/struct_c.expected" && ok "ofs run" || { bad "ofs run"; head -5 "$T/run.err"; }
# nativo, O0 e O2 (IR do compilador, clang com o runtime do repositorio)
for O in 0 2; do
  (ulimit -v 4194304; OFSCC_MODE=ir OFSCC_INPUT="$HERE/struct_c.ofs" OFSCC_C_OUT="$T/n$O.ll" "$CC" > "$T/n$O.log" 2>&1)
  if clang -Wno-override-module -O$O -Wl,--allow-multiple-definition -no-pie "$T/n$O.ll" "$RT" "$T/libstructc.so" -lm -Wl,-rpath,"$T" -o "$T/nat$O" 2>"$T/link$O.log" && "$T/nat$O" > "$T/nat$O.out"; then
    cmp -s "$T/nat$O.out" "$HERE/struct_c.expected" && ok "nativo O$O" || bad "nativo O$O"
  else
    bad "nativo O$O (build ou link)"; head -3 "$T/link$O.log"
  fi
done
# aarch64: IR com o alvo android, binario estatico (NDK) rodado no qemu-user
NDKCL="${ANDROID_NDK_CLANG:-$HOME/Arquivos/sdk_android/ndk/29.0.14206865/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android26-clang}"
if [ -x "$NDKCL" ] && command -v qemu-aarch64-static >/dev/null 2>&1 && [ -n "$RT" ]; then
  OFSCC_TARGET=android OFSCC_MODE=ir OFSCC_INPUT="$HERE/struct_c.ofs" OFSCC_C_OUT="$T/arm.ll" "$CC" > "$T/arm.log" 2>&1
  if "$NDKCL" -Wno-override-module -O0 -c "$T/arm.ll" -o "$T/arm.o" 2>/dev/null &&
     "$NDKCL" -O0 -c "$HERE/struct_c_lib.c" -o "$T/libc_arm.o" 2>/dev/null; then
    # runtime do android gerado pelo mesmo compilador (ou OFS_RUNTIME_ANDROID)
    RTARM="${OFS_RUNTIME_ANDROID:-}"
    if [ -z "$RTARM" ] && (cd "$ROOT/ofs/stdlib/runtime" && OFSCC_TARGET=android OFSCC_MODE=ir OFSCC_INPUT=magma.ofs OFSCC_C_OUT="$T/magma_arm.ll" "$CC" > "$T/magma_arm.log" 2>&1) &&
       "$NDKCL" -Wno-override-module -O2 -c "$T/magma_arm.ll" -o "$T/magma_arm.o" 2>/dev/null; then
      RTARM="$T/magma_arm.o"
    fi
    # o qemu-user reserva muito espaco de endereco: sem limite -v aqui
    if [ -n "$RTARM" ] && [ -f "$RTARM" ] && "$NDKCL" -static -o "$T/armbin" "$T/arm.o" "$RTARM" "$T/libc_arm.o" -lm 2>/dev/null; then
      ( ulimit -c 0; cd "$T" && qemu-aarch64-static "$T/armbin" > "$T/arm.out" 2>/dev/null ); qrc=$?
      if [ $qrc -eq 0 ]; then
        cmp -s "$T/arm.out" "$HERE/struct_c.expected" && ok "aarch64 (qemu)" || bad "aarch64 (qemu)"
      elif [ $qrc -gt 128 ] && [ "$(ulimit -v)" != unlimited ]; then
        # o qemu-user reserva mais espaco de endereco do que o `ulimit -v` deixa
        echo "pulado: aarch64 (qemu morto pelo ulimit -v $(ulimit -v); rode sem limite)"
      else
        bad "aarch64 (execucao no qemu, rc=$qrc)"
      fi
    else
      bad "aarch64 (link)"
    fi
  else
    bad "aarch64 (IR ou objeto)"
  fi
else
  echo "pulado: aarch64 (sem NDK ou qemu-aarch64-static)"
fi
# Windows: struct por valor na ABI da Microsoft ainda nao existe: erro claro
OFSCC_TARGET=x86_64-pc-windows-msvc OFSCC_MODE=ir OFSCC_INPUT="$HERE/struct_c.ofs" OFSCC_C_OUT="$T/win.ll" "$CC" > "$T/win.log" 2>&1
grep -q "ERRO DE ABI" "$T/win.log" && ok "windows: erro claro" || bad "windows: sem [ERRO DE ABI]"
[ $fail -eq 0 ] && echo "abi: tudo ok" || { echo "abi: falhas"; exit 1; }
