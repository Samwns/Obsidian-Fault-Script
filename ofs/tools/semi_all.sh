#!/usr/bin/env bash
# Coloca o `;` que falta em todo o codigo OFS do repositorio, uma vez so.
# Usa o proprio compilador (`ofscc`, modo check): ele avisa e grava o `;` em
# cada arquivo e nos anexados. Os testes ficam de fora (alguns precisam do
# codigo sem `;`, e as suites rodam com OFS_SEMI=off).
#   OFSCC_BIN=<ofscc>  (padrao: ofs/dist/ofscc)
#   bash ofs/tools/semi_all.sh            corrige
#   OFS_SEMI=warn bash ofs/tools/semi_all.sh   so lista
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OFSCC="${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}"
export OFS_STDLIB_PATH="${OFS_STDLIB_PATH:-$ROOT/ofs/stdlib}" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_SEMI="${OFS_SEMI:-}"
n=0; falhou=0
while IFS= read -r f; do
  d="$(dirname "$f")"; b="$(basename "$f")"
  if ! ( cd "$d" && OFSCC_MODE=check OFSCC_INPUT="$b" timeout 60 "$OFSCC" </dev/null >/dev/null 2>"/tmp/ofs-semi-$$.log" ); then
    # arquivo que nao compila sozinho (biblioteca com attach relativo, erro de
    # proposito): o `;` dele entra quando o programa que o anexa compilar
    falhou=$((falhou + 1))
  fi
  grep -h "^\[;\] .*arquivo(s)\|^\[;\] .*file(s)\|^\[;\] .*archivo(s)" "/tmp/ofs-semi-$$.log" 2>/dev/null | sed "s|^|$f: |"
  n=$((n + 1))
done < <(find "$ROOT/ofs" "$ROOT/src" -name '*.ofs' -not -path '*/tests/*' -not -path '*/archive/*' \
         -not -path '*/vscode-extension/bin/*' -not -path '*/bootstrap/*' | sort)
rm -f "/tmp/ofs-semi-$$.log"
echo "semi_all: $n arquivo(s) vistos; $falhou nao compilam sozinhos (so entram pelo programa que os anexa)"
