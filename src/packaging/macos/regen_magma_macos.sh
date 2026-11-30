#!/usr/bin/env bash
# Regenera ofs/dist/magma_macos.ll (runtime do alvo Apple) com o ofscc do repositorio.
# O magma.ll do Linux traz a syscall direta em asm de x86-64 (xen_sys_direta_linux_x86_64),
# que nao monta no Mac; no alvo Apple o attach escolhe xen_sys_direta.ofs (stubs, via libc).
# O IR e o mesmo para arm64 e x86_64 (so muda a linha `target triple`; o CI compila com
# -Wno-override-module para o alvo da maquina). Uso: bash regen_magma_macos.sh [repo]
set -euo pipefail
ulimit -v 4000000 2>/dev/null || true
export OFS_SEMI=off
REPO="${1:-$(cd "$(dirname "$0")/../../.." && pwd)}"
OFSCC="$REPO/ofs/dist/ofscc"
[ -x "$OFSCC" ] || { echo "regen: $OFSCC nao existe" >&2; exit 1; }
export OFS_STDLIB_PATH="$REPO/ofs/stdlib" OFS_STDLIB="$REPO/ofs/stdlib"
WORK="$(mktemp -d)"; trap 'rm -rf "$WORK"' EXIT
( cd "$REPO/ofs/stdlib/runtime" && OFSCC_TARGET="${OFS_MAC_TRIPLE:-arm64-apple-darwin}" OFSCC_INPUT=magma.ofs OFSCC_MODE=ir \
    OFSCC_C_OUT="$WORK/magma_macos.ll" "$OFSCC" ) >"$WORK/ofscc.log" 2>&1 || { tail -30 "$WORK/ofscc.log" >&2; echo "regen: ofscc falhou" >&2; exit 1; }
if grep -q '{rax}\|{x8}' "$WORK/magma_macos.ll"; then echo "regen: asm de Linux no runtime do Mac" >&2; exit 1; fi
cp "$WORK/magma_macos.ll" "$REPO/ofs/dist/magma_macos.ll"
echo "ok: $REPO/ofs/dist/magma_macos.ll ($(wc -l < "$REPO/ofs/dist/magma_macos.ll") linhas)"
