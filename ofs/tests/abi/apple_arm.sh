#!/usr/bin/env bash
# Alvo arm64 da Apple (item 1 e 2 da rodada do compilador, so IR, sem Mac aqui):
#  - struct por valor (monolith layout(c)) igual ao do aarch64-Linux (so muda o triplo);
#  - zeroext/signext em i8/i16 de extern no arm64-apple, como o clang (nao no Linux);
#  - variante de plataforma pelo host (OFS_HOST_OS=Darwin) quando OFSCC_TARGET esta vazio;
#  - attach {F:x.ofs} pega x_<plataforma>.ofs ao lado (e nao aponta para si mesmo).
# Uso: OFSCC_BIN=<ofscc novo> bash ofs/tests/abi/apple_arm.sh
set -uo pipefail
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib"
CC="${OFSCC_BIN:?defina OFSCC_BIN com o ofscc novo}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-apple-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fail=0
ok() { echo "ok: $1"; }
bad() { echo "FALHOU: $1"; fail=1; }
ir() { # ir <alvo> <fonte> <saida> [host]
  local tgt="$1" src="$2" out="$3" host="${4:-}"
  if [ -n "$tgt" ]; then OFSCC_TARGET="$tgt" OFSCC_MODE=ir OFSCC_INPUT="$src" OFSCC_C_OUT="$out" "$CC" > "$out.log" 2>&1
  else env -u OFSCC_TARGET OFS_HOST_OS="$host" OFSCC_MODE=ir OFSCC_INPUT="$src" OFSCC_C_OUT="$out" "$CC" > "$out.log" 2>&1; fi
}
# 1a. struct por valor: mesmo IR do aarch64-Linux, so o triplo muda
ir arm64-apple-macosx11.0.0 "$HERE/struct_c.ofs" "$T/st_apple.ll" && ir aarch64-unknown-linux-gnu "$HERE/struct_c.ofs" "$T/st_linux.ll" \
  && diff <(grep -v '^target triple' "$T/st_apple.ll") <(grep -v '^target triple' "$T/st_linux.ll") > /dev/null \
  && ok "struct por valor: arm64-apple igual ao aarch64-linux (exceto o triplo)" || bad "struct por valor no arm64-apple"
# 1b. zeroext/signext so no Apple, nas declaracoes e nas chamadas
ir arm64-apple-macosx11.0.0 "$HERE/apple_arm_small.ofs" "$T/sm_apple.ll" && ir aarch64-unknown-linux-gnu "$HERE/apple_arm_small.ofs" "$T/sm_linux.ll"
grep -q '^declare zeroext i8 @su(i8 zeroext, i16 signext)' "$T/sm_apple.ll" && grep -q '^declare signext i16 @sv(i8 signext, i16 zeroext, float)' "$T/sm_apple.ll" \
  && grep -q 'call i8 @su(i8 zeroext ' "$T/sm_apple.ll" && grep -q 'call i16 @sv(i8 signext ' "$T/sm_apple.ll" \
  && ok "zeroext/signext no arm64-apple (declaracao e chamada), igual ao clang" || bad "zeroext/signext no arm64-apple"
grep -q 'zeroext\|signext' "$T/sm_linux.ll" && bad "aarch64-linux nao deve ter zeroext/signext" || ok "aarch64-linux sem zeroext/signext"
# 1c. referencia do clang para as mesmas assinaturas
printf 'unsigned char su(unsigned char a, short b);\nshort sv(signed char a, unsigned short b, float c);\nvoid use(void) { su(1, 2); sv(3, 4, 5.0f); }\n' > "$T/ref.c"
clang --target=arm64-apple-macosx11.0.0 -ffreestanding -O0 -S -emit-llvm "$T/ref.c" -o "$T/ref.ll" 2>/dev/null
grep -q 'declare zeroext i8 @su(i8 noundef zeroext, i16 noundef signext)' "$T/ref.ll" && ok "clang (arm64-apple) usa as mesmas extensoes" || bad "referencia do clang diferente"
# 2. host: OFS_HOST_OS=Darwin pega ofswin_macos.ofs; Linux pega o base
printf 'attach {ofswin}\n\ncore main() {\n    echo("x");\n}\n' > "$T/win_host.ofs"
ir "" "$T/win_host.ofs" "$T/h_darwin.ll" Darwin; ir "" "$T/win_host.ofs" "$T/h_linux.ll" Linux
grep -q 'define void @ofswin___put' "$T/h_darwin.ll" && ! grep -q 'define void @ofswin___put' "$T/h_linux.ll" \
  && ok "attach {ofswin} com host Darwin pega ofswin_macos.ofs; Linux pega o base" || bad "variante por host"
# 3a. attach {F:x.ofs} pega x_<plataforma>.ofs; o proprio arquivo nao conta como variante
mkdir -p "$T/fx" && printf 'vein marca() -> obsidian {\n    return "base";\n}\n' > "$T/fx/mod.ofs"
printf 'vein marca() -> obsidian {\n    return "none";\n}\n' > "$T/fx/mod_none.ofs"
printf 'vein marca() -> obsidian {\n    return "macos";\n}\n' > "$T/fx/mod_macos.ofs"
printf 'attach {F:mod.ofs}\n\ncore main() {\n    echo(marca());\n}\n' > "$T/fx/main.ofs"
ir x86_64-unknown-none-elf "$T/fx/main.ofs" "$T/fx_none.ll"; ir "" "$T/fx/main.ofs" "$T/fx_linux.ll"
grep -q 'c"none\\00"' "$T/fx_none.ll" && ok "attach {F:} no alvo -none pega mod_none.ofs" || bad "attach {F:} no -none"
grep -q 'c"base\\00"' "$T/fx_linux.ll" && ok "attach {F:} sem alvo pega o base" || bad "attach {F:} sem alvo"
# o caso perigoso: mod_none.ofs anexa F:mod.ofs; a variante de mod.ofs seria o proprio
# mod_none.ofs, que nao pode entrar no proprio anexo (fica o mod.ofs base)
mkdir -p "$T/fx2" && printf 'vein marca() -> obsidian {\n    return "base2";\n}\n' > "$T/fx2/mod.ofs"
printf 'attach {F:mod.ofs}\n\nvein outra() -> obsidian {\n    return "outra";\n}\n' > "$T/fx2/mod_none.ofs"
printf 'attach {F:mod_none.ofs}\n\ncore main() {\n    echo(marca(), outra());\n}\n' > "$T/fx2/main.ofs"
ir x86_64-unknown-none-elf "$T/fx2/main.ofs" "$T/fx2_none.ll"
grep -q 'c"base2\\00"' "$T/fx2_none.ll" && ok "F: sem auto-anexacao (mod_none.ofs anexa mod.ofs, nao a si mesmo)" || bad "F: auto-anexacao"
echo "apple_arm: $([ $fail = 0 ] && echo tudo ok || echo COM FALHAS)"
exit $fail
