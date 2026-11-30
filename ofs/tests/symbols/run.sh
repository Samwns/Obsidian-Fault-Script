#!/usr/bin/env bash
# Testes da Onda 5: diagnosticos em JSON (OFS_PROGRESS=json), indice de
# simbolos (OFSCC_MODE=symbols, `ofs symbols`) e ./.ofs/libs do projeto no attach.
#   OFSCC_BIN=<ofscc>  (padrao: ofs/dist/ofscc; use o compilador novo)
set -uo pipefail
export OFS_SEMI="${OFS_SEMI:-off}"   # `;` que falta: os testes nao alteram os proprios arquivos
ulimit -v 4000000 2>/dev/null || true
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
CC="${OFSCC_BIN:-${OFSCC:-$ROOT/ofs/dist/ofscc}}"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" OFS_STDLIB="$ROOT/ofs/stdlib" NO_COLOR=1
FAILED=0; PASSED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }
ok() { echo "ok: $*"; PASSED=$((PASSED + 1)); }
[ -x "$CC" ] || { echo "symbols: ofscc nao encontrado em $CC" >&2; exit 2; }

T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-symbols-XXXXXX")"; trap 'rm -rf "$T"' EXIT

# ── 1. JSON: cada linha de stdout e JSON valido, e os diagnosticos tem os campos
json_check() { # json_check <arquivo-de-saida>: 0 se todas as linhas sao JSON
  python3 -I - "$1" <<'PY'
import json, sys
bad = 0
for raw in open(sys.argv[1], encoding="utf-8"):
    line = raw.rstrip("\n")
    if not line:
        continue
    try:
        o = json.loads(line)
    except Exception:
        bad += 1
        print("linha nao-JSON:", line[:120])
        continue
    if o.get("kind") == "diagnostic":
        for k in ("level", "category", "file", "line", "col", "msg"):
            if k not in o:
                bad += 1
                print("diagnostico sem", k, ":", line[:120])
sys.exit(1 if bad else 0)
PY
}

n_err=0
for f in "$ROOT"/ofs/tests/regress/*err*.ofs; do
  b="$(basename "$f")"; d="$(dirname "$f")"
  out="$T/json_$b.out"
  (cd "$d" && OFS_PROGRESS=json OFSCC_MODE=check OFSCC_INPUT="$b" timeout 60 "$CC" </dev/null >"$out" 2>/dev/null)
  n_err=$((n_err + 1))
  json_check "$out" >"$out.check" 2>&1 || { cat "$out.check" | head -3; fail "JSON invalido em $b"; }
done
[ "$FAILED" -eq 0 ] && ok "JSON: $n_err arquivos com erro, todas as linhas validas e com os campos"

# escape: aspas, barra, tab e UTF-8 no texto do token
cat > "$T/esc.ofs" <<'OFS'
vein f("a\"b\\c\td é") -> void { }
core main() { echo(1) }
OFS
(cd "$T" && OFS_PROGRESS=json OFSCC_MODE=check OFSCC_INPUT=esc.ofs timeout 60 "$CC" </dev/null >"$T/esc.out" 2>/dev/null)
if json_check "$T/esc.out" >/dev/null 2>&1 && python3 -I - "$T/esc.out" <<'PY'
import json, sys
diags = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8") if '"diagnostic"' in l]
assert diags, "sem diagnostico"
d = diags[0]
want = "  --> token encontrado: 'a\"b\\c\td é'"
assert d["context"] == want, (d["context"], want)
assert d["category"] == "ERRO SINTATICO", d["category"]
PY
then ok "JSON: escape de aspas, barra, tab e UTF-8 no contexto do token"
else fail "JSON: escape (ver $T/esc.out)"; fi

# ── 2. Indice de simbolos (fixture valida)
sym() { (cd "$HERE" && OFSCC_MODE=symbols OFSCC_INPUT="$1" timeout 60 "$CC" </dev/null 2>/dev/null); }
sym indice.ofs > "$T/indice.json"; rc1=$?
sym indice_erro.ofs > "$T/erro.json"; rc2=$?
[ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ] && ok "symbols: sai com codigo 0 (valido e com erro de sintaxe)" || fail "symbols: codigo de saida $rc1/$rc2"
if python3 -I - "$T/indice.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert d["kind"] == "symbols" and d["version"] == 1
defs = {x["name"]: x for x in d["definitions"] if not x["local"]}
for nome, kind in [("limite", "forge"), ("Ponto", "monolith"), ("x", "field"), ("Cor", "strata"),
                   ("Vermelho", "variant"), ("soma", "vein"), ("util", "namespace"), ("dobro", "vein"), ("main", "core")]:
    assert nome in defs and defs[nome]["kind"] == kind, (nome, kind)
assert defs["soma"]["signature"] == "(a: stone, b: stone) -> stone", defs["soma"]["signature"]
assert defs["soma"]["line"] == 16 and defs["soma"]["col"] == 6, (defs["soma"]["line"], defs["soma"]["col"])
assert defs["dobro"]["container"] == "util"
refs = d["references"]
def ref(nome, linha, col):
    for r in refs:
        if r["name"] == nome and r["line"] == linha and r["col"] == col:
            return r
    raise AssertionError(("sem referencia", nome, linha, col))
assert ref("total", 18, 5)["role"] == "write"
assert ref("total", 18, 5)["def"] == ref("total", 19, 12)["def"] is not None
assert ref("limite", 18, 21)["def"] == defs["limite"]["id"]
assert ref("soma", 29, 15)["def"] == defs["soma"]["id"]
assert ref("dobro", 29, 30)["def"] == defs["dobro"]["id"]
assert ref("x", 28, 7)["role"] == "field" and ref("x", 28, 7)["def"] is not None
assert ref("echo", 31, 5)["def"] is None
ids = [x["id"] for x in d["definitions"]]
assert len(ids) == len(set(ids)), "ids repetidos"
PY
then ok "symbols: definicoes, assinaturas, escopos e referencias (inclusive namespace e campo)"
else fail "symbols: asserts da fixture"; fi

if python3 -I - "$T/erro.json" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
assert len(d["diagnostics"]) >= 1 and d["diagnostics"][0]["category"] == "ERRO SINTATICO"
assert any(x["name"] == "limite" for x in d["definitions"])
PY
then ok "symbols: arquivo com erro de sintaxe sai com o diagnostico e as definicoes que deu para ler"
else fail "symbols: arquivo com erro"; fi

# ── 3. ./.ofs/libs do projeto: antes da biblioteca global
P="$T/projeto"; mkdir -p "$P/src/.ofs/libs" "$P/.ofs/libs"
cat > "$P/.ofs/libs/modproj.ofs" <<'OFS'
vein de_projeto() -> stone { return 7 }
OFS
cat > "$P/src/app.ofs" <<'OFS'
attach {modproj}
core main() { echo(de_projeto()) }
OFS
(cd "$P/src" && OFS_PROGRESS=plain OFSCC_MODE=check OFSCC_INPUT=app.ofs timeout 60 "$CC" </dev/null >"$T/proj.out" 2>&1) && ok "attach: ./.ofs/libs do projeto (ancestral do arquivo) e achado" || { cat "$T/proj.out" | head -5; fail "attach: modulo do projeto nao achado"; }
cat > "$P/src/app2.ofs" <<'OFS'
attach {modulo_so_no_global}
core main() { echo(1) }
OFS
mkdir -p "$T/global/.ofs/libs" "$T/home/.ofs/libs"
(cd "$P/src" && OFS_LIB_HOME="$T/home/.ofs/libs" OFS_PROGRESS=plain OFSCC_MODE=check OFSCC_INPUT=app2.ofs timeout 60 "$CC" </dev/null >"$T/proj2.out" 2>&1)
grep -q "modulo_so_no_global" "$T/proj2.out" && grep -q "\.ofs/libs/modulo_so_no_global" "$T/proj2.out" && ok "attach: 'procurado em' lista os caminhos ./.ofs/libs" || { cat "$T/proj2.out" | head -8; fail "attach: lista de caminhos"; }

# ── 4. item 13: metodo com def e instancias de genericos no indice
OFS_PROGRESS=plain OFSCC_MODE=symbols OFSCC_INPUT="$HERE/metodo_generico.ofs" timeout 60 "$CC" </dev/null >"$T/mg.json" 2>&1
if python3 -I - "$T/mg.json" <<'PY'
import json, sys
d = json.loads(open(sys.argv[1], encoding="utf-8").read())
defs = {x["name"] for x in d["definitions"]}
assert "Caixa__stone" in defs and "maior__stone" in defs, defs
area = [r for r in d["references"] if r["name"] == "area"]
assert area and area[0]["def"] and area[0]["def"].endswith(":Rect__area"), area
assert area[0]["role"] == "call" and area[0]["col"] == 12, area
assert all(r["def"] is not None for r in d["references"] if r["name"] in ("Caixa__stone", "maior__stone")), d["references"]
PY
then ok "symbols: metodo r.area() com def e genericos (Caixa<stone>, maior<stone>) no indice"
else fail "symbols: metodo/genericos no indice"; fi

echo "symbols: ok=$PASSED falhas=$FAILED"
[ "$FAILED" -eq 0 ]
