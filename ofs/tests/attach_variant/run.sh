#!/usr/bin/env bash
# attach condicional pelo alvo (OFSCC_TARGET): `attach {x}` pega x_<plataforma>.ofs da stdlib
# quando existe, senao x.ofs. Ordem: windows/mingw/msvc -> _windows; android -> _android;
# apple/darwin/macos -> _macos e depois _darwin; none -> _none. Os modulos de teste
# devolvem um numero por variante (base 1, _windows 2, _android 3, _macos 4, _none 6, _darwin 5).
# Uso: OFSCC=<ofscc> bash ofs/tests/attach_variant/run.sh
export OFS_SEMI="${OFS_SEMI:-off}" NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
CCBIN="${OFSCC:-${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-attvar-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
mkdir -p "$T/std" "$T/so_darwin"
for v in "" _windows _android _macos _none; do
  printf 'vein valor() -> stone {\n    return %s;\n}\n' "$(case "$v" in "") echo 1;; _windows) echo 2;; _android) echo 3;; _macos) echo 4;; _none) echo 6;; esac)" > "$T/std/modx$v.ofs"
done
printf 'vein valor() -> stone {\n    return 1;\n}\n' > "$T/so_darwin/modx.ofs"
printf 'vein valor() -> stone {\n    return 5;\n}\n' > "$T/so_darwin/modx_darwin.ofs"
printf 'attach {modx}\ncore main() {\n    echo(valor());\n}\n' > "$T/prog.ofs"

# roda o programa com um alvo e confere a saida
roda() { # roda <nome> <OFSCC_TARGET ou -> <pasta da stdlib> <esperado>
  local nome="$1" alvo="$2" std="$3" esperado="$4" saida
  if [ "$alvo" = - ]; then saida="$(cd "$T" && env -u OFSCC_TARGET OFS_STDLIB_PATH="$std" OFSCC_MODE=run OFSCC_INPUT=prog.ofs "$CCBIN" 2>/dev/null)"
  else saida="$(cd "$T" && OFSCC_TARGET="$alvo" OFS_STDLIB_PATH="$std" OFSCC_MODE=run OFSCC_INPUT=prog.ofs "$CCBIN" 2>/dev/null)"; fi
  if [ "$saida" = "$esperado" ]; then echo "ok: $nome -> $esperado"; else fail "$nome: saiu '$saida', esperado '$esperado'"; fi
}
roda "host (sem alvo) pega o base" - "$T/std" 1
roda "windows pega _windows" x86_64-pc-windows-msvc "$T/std" 2
roda "android (triple com linux) pega _android" aarch64-unknown-linux-android26 "$T/std" 3
roda "android (so a palavra) pega _android" android "$T/std" 3
roda "apple/macos pega _macos" arm64-apple-macos "$T/std" 4
roda "darwin pega _macos antes de _darwin" x86_64-apple-darwin "$T/std" 4
roda "none (freestanding) pega _none" x86_64-unknown-none-elf "$T/std" 6
roda "darwin sem _macos pega _darwin" x86_64-apple-darwin "$T/so_darwin" 5
roda "linux x86_64 pega o base" x86_64-unknown-linux-gnu "$T/std" 1

# ---- arquitetura (x86_64/aarch64): ordem <plataforma>_<arq>, <plataforma>, _<arq>, base
# pasta propria: o teste de cima nao muda. Cada modulo devolve o proprio numero.
A="$T/arq"; mkdir -p "$A"
printf 'vein valor() -> stone {\n    return 1;\n}\n' > "$A/moda.ofs"
printf 'vein valor() -> stone {\n    return 7;\n}\n' > "$A/moda_linux_x86_64.ofs"
printf 'vein valor() -> stone {\n    return 8;\n}\n' > "$A/moda_linux.ofs"
printf 'vein valor() -> stone {\n    return 9;\n}\n' > "$A/moda_x86_64.ofs"
printf 'vein valor() -> stone {\n    return 1;\n}\n' > "$A/modb.ofs"
printf 'vein valor() -> stone {\n    return 10;\n}\n' > "$A/modb_aarch64.ofs"
printf 'vein valor() -> stone {\n    return 1;\n}\n' > "$A/modc.ofs"
printf 'vein valor() -> stone {\n    return 11;\n}\n' > "$A/modc_linux_aarch64.ofs"
printf 'vein valor() -> stone {\n    return 12;\n}\n' > "$A/modc_aarch64.ofs"
printf 'vein valor() -> stone {\n    return 1;\n}\n' > "$A/modd.ofs"
printf 'vein valor() -> stone {\n    return 13;\n}\n' > "$A/modd_linux.ofs"
printf 'vein valor() -> stone {\n    return 14;\n}\n' > "$A/modd_linux_x86_64.ofs"
printf 'vein valor() -> stone {\n    return 15;\n}\n' > "$A/mode_x86_64.ofs"
printf 'vein valor() -> stone {\n    return 16;\n}\n' > "$A/modw_x86_64.ofs"
printf 'vein valor() -> stone {\n    return 1;\n}\n' > "$A/modw.ofs"
# roda2 <nome> <esperado> <modulo> [VAR=valor ...]: programa attach {<modulo>} com o ambiente dado
roda2() {
  local nome="$1" esperado="$2" modulo="$3"; shift 3
  printf 'attach {%s}\ncore main() {\n    echo(valor());\n}\n' "$modulo" > "$A/prog_$modulo.ofs"
  local saida; saida="$(cd "$A" && env -u OFSCC_TARGET -u OFS_HOST_ARCH -u OFS_HOST_OS -u PROCESSOR_ARCHITECTURE "$@" OFS_STDLIB_PATH="$A" OFSCC_MODE=run OFSCC_INPUT="prog_$modulo.ofs" "$CCBIN" 2>/dev/null)"
  if [ "$saida" = "$esperado" ]; then echo "ok: $nome -> $esperado"; else fail "$nome: saiu '$saida', esperado '$esperado'"; fi
}
roda2 "linux x86_64 pega _linux_x86_64" 7 moda OFSCC_TARGET=x86_64-unknown-linux-gnu
roda2 "linux aarch64 (sem arquivo do aarch64 de linux) pega _aarch64" 10 modb OFSCC_TARGET=aarch64-unknown-linux-gnu
roda2 "linux aarch64 pega _linux_aarch64 antes de _aarch64" 11 modc OFSCC_TARGET=aarch64-unknown-linux-gnu
roda2 "linux sem arquitetura pega _linux" 13 modd OFSCC_TARGET=linux
roda2 "linux_x86_64 vence _linux" 14 modd OFSCC_TARGET=x86_64-unknown-linux-gnu
roda2 "android aarch64 pega _linux_aarch64 (Android e kernel Linux)" 11 modc OFSCC_TARGET=aarch64-unknown-linux-android26
roda2 "android sem arquitetura pega _linux_aarch64" 11 modc OFSCC_TARGET=android
roda2 "host Linux x86_64 (OFS_HOST_ARCH) pega _linux_x86_64" 7 moda OFS_HOST_OS=Linux OFS_HOST_ARCH=x86_64
roda2 "host Linux arm64 (uname) pega _linux_aarch64" 11 modc OFS_HOST_OS=Linux OFS_HOST_ARCH=arm64
roda2 "windows x86_64 nao pega _linux_x86_64, pega _x86_64" 9 moda OFSCC_TARGET=x86_64-pc-windows-msvc
roda2 "windows x86_64 pega _x86_64 (sem _windows)" 15 mode OFSCC_TARGET=x86_64-pc-windows-msvc
roda2 "host Windows (PROCESSOR_ARCHITECTURE) pega _x86_64" 16 modw OS=Windows_NT PROCESSOR_ARCHITECTURE=AMD64
roda2 "none x86_64 nao pega _linux_x86_64" 15 mode OFSCC_TARGET=x86_64-unknown-none-elf
roda2 "freebsd sem arquivo de plataforma pega o base" 1 modb OFSCC_TARGET=x86_64-unknown-freebsd

if [ "$FAILED" -eq 0 ]; then echo "attach_variant: tudo ok"; else echo "attach_variant: $FAILED falha(s)"; exit 1; fi
