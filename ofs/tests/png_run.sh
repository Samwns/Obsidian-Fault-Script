#!/usr/bin/env bash
# PNG de 1x1: confira o limite de saída e filtros com chunks e CRCs válidos.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
export OFS_SEMI=off OFS_STDLIB_PATH="$root/ofs/stdlib"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
python3 - <<'PY'
from pathlib import Path
from struct import pack
import zlib

def chunk(tag, data):
    return pack(">I", len(data)) + tag + data + pack(">I", zlib.crc32(tag + data))

header = chunk(b'IHDR', pack(">IIBBBBB", 1, 1, 8, 6, 0, 0, 0))
row = bytes([0, 10, 20, 30, 255])
for name, data in [('valid', row), ('short', row[:-1]), ('extra', row + bytes(4096)),
                   ('filter', bytes([5]) + row[1:])]:
    Path(name + '.png').write_bytes(b'\x89PNG\r\n\x1a\n' + header +
                                   chunk(b'IDAT', zlib.compress(data)) + chunk(b'IEND', b''))
PY
cat > check.ofs <<'OFS'
attach {png}
core main() {
    if (png.load("short.png") >= 0) { echo("FAIL short"); }
    if (png.load("extra.png") >= 0) { echo("FAIL extra"); }
    if (png.load("filter.png") >= 0) { echo("FAIL filter"); }
    if (png.load("valid.png") < 0) { echo("FAIL valid"); }
    echo("done");
}
OFS
"${OFS_LAUNCHER:-$root/ofs/dist/ofs}" build check.ofs -o "$tmp/check"
./check | tee result
grep -qx done result
! grep -q FAIL result || exit 1
