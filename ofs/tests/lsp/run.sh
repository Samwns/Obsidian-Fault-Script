#!/usr/bin/env bash
# Testes da Onda 5 (ferramentas): servidor LSP (`ofs lsp`), cliente da extensao e
# depurador (DAP sobre o fossil). Sem VS Code e sem rede: sobe os processos de verdade.
#   bash ofs/tests/lsp/run.sh
set -uo pipefail
export OFS_SEMI=off
ulimit -v 4000000 2>/dev/null || true
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
LAUNCHER="$ROOT/src/packaging/linux/ofs"
FAILED=0

command -v node >/dev/null 2>&1 || { echo "lsp: node nao encontrado (o servidor e o depurador rodam em Node.js)" >&2; exit 2; }
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-lsp-run-XXXXXX")"
trap 'rm -rf "$T"' EXIT

echo "== servidor LSP e cliente da extensao"
node "$ROOT/src/vscode-extension/test/lsp_test.js" || FAILED=$((FAILED + 1))

echo "== depurador (DAP) sobre o fossil"
node "$ROOT/src/vscode-extension/test/dap_test.js" || FAILED=$((FAILED + 1))

echo "== ofs lsp pelo launcher (initialize, shutdown, exit)"
node -e "
const { frame } = require('$ROOT/src/vscode-extension/src/shared/jsonrpc.js');
process.stdout.write(Buffer.concat([
  frame({ jsonrpc: '2.0', id: 1, method: 'initialize', params: { capabilities: {} } }),
  frame({ jsonrpc: '2.0', id: 2, method: 'shutdown' }),
  frame({ jsonrpc: '2.0', method: 'exit' })
]));" > "$T/in.bin"
nice -n 10 bash "$LAUNCHER" lsp < "$T/in.bin" > "$T/out.txt" 2> "$T/err.txt"
rc=$?
if [ "$rc" -eq 0 ] && grep -q '"serverInfo"' "$T/out.txt" && grep -q '"id":2' "$T/out.txt"; then
  echo "ok: ofs lsp responde initialize e shutdown e sai com 0"
else
  echo "FAIL: ofs lsp (codigo $rc)"; cat "$T/err.txt"; FAILED=$((FAILED + 1))
fi

if [ "$FAILED" -eq 0 ]; then
  echo "lsp: tudo ok"
else
  echo "lsp: $FAILED falha(s)"
  exit 1
fi
