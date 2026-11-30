#!/usr/bin/env bash
# Contrato da runtime no alvo -none (docs/LANGUAGE_REFERENCE.md, secao "Contrato da runtime no alvo -none").
# O objeto freestanding de contrato_none.ofs (array, string, alocacao e throw sem captura) tem que
# pedir exatamente os simbolos listados entre os marcadores da doc (pt, en e es). Se o compilador
# passar a pedir um simbolo a mais (ou deixar de pedir um), o teste falha e a doc precisa ser atualizada.
# Uso: OFSCC=<ofscc> bash ofs/tests/none_contract/run.sh
export OFS_SEMI="${OFS_SEMI:-off}" NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
CCBIN="${OFSCC:-${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}}"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" OFS_STDLIB="$ROOT/ofs/stdlib"
TRIPLE=x86_64-unknown-none-elf
if ! command -v clang >/dev/null 2>&1; then echo "none_contract: clang ausente, pulado"; exit 0; fi
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-none-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
lista_doc() { sed -n '/<!-- contrato-none:inicio -->/,/<!-- contrato-none:fim -->/p' "$1" | sed -n 's/^- `\([A-Za-z_0-9]*\)`.*/\1/p' | sort; }

# 1) a lista de cada doc
lista_doc "$ROOT/docs/LANGUAGE_REFERENCE.md" > "$T/doc_pt.txt"
[ -s "$T/doc_pt.txt" ] || fail "docs/LANGUAGE_REFERENCE.md sem o bloco contrato-none"
for lang in en es; do
  lista_doc "$ROOT/docs/$lang/LANGUAGE_REFERENCE.md" > "$T/doc_$lang.txt"
  if cmp -s "$T/doc_pt.txt" "$T/doc_$lang.txt"; then echo "ok: lista de contrato igual em pt e $lang"
  else fail "lista de contrato em $lang difere do pt"; diff "$T/doc_pt.txt" "$T/doc_$lang.txt" | head; fi
done

# 2) o que o compilador pede de fato no alvo -none
cd "$HERE"
OFSCC_TARGET=$TRIPLE OFSCC_MODE=ir OFSCC_INPUT=contrato_none.ofs OFSCC_C_OUT="$T/c.ll" "$CCBIN" >"$T/ir.log" 2>&1 || { fail "ofscc (ir) falhou"; tail -5 "$T/ir.log"; }
if clang --target=$TRIPLE -ffreestanding -Wno-override-module -O2 -c "$T/c.ll" -o "$T/c.o" 2>"$T/clang.log"; then
  nm -u "$T/c.o" | awk '{print $2}' | sort -u > "$T/nm.txt"
  if cmp -s "$T/doc_pt.txt" "$T/nm.txt"; then echo "ok: nm -u do alvo -none = lista da doc ($(wc -l < "$T/nm.txt") simbolos)"
  else fail "contrato -none mudou: a doc (pt) e o nm -u diferem"; diff "$T/doc_pt.txt" "$T/nm.txt"; fi
else
  fail "clang nao compilou o IR freestanding"; head -5 "$T/clang.log"
fi

if [ "$FAILED" -eq 0 ]; then echo "none_contract: tudo ok"; else echo "none_contract: $FAILED falha(s)"; exit 1; fi
