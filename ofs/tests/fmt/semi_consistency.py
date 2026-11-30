#!/usr/bin/env python3
# Consistencia do `ofs fmt --semi` com arquivos reais (chamado por run.sh).
#   uso: semi_consistency.py <launcher ofs> <ofscc> <pasta de trabalho> <arquivo.ofs>...
# Para cada arquivo:
#   (a) tira os `;` de instrucao (fora de parenteses, strings e comentarios);
#   (b) `ofs fmt --semi` no resultado tem de restaurar o original, byte a byte;
#   (c) o numero de `;` postos e o que o compilador reporta (`faltam N` com
#       OFS_SEMI=warn, copia sem os attach: o compilador nao acha os modulos);
#   (d) OFS_SEMI=warn na saida do --semi nao reporta mais nenhum `;`.
# Saida: uma linha por teste ("ok: ..." / "FAIL: ..."); codigo de saida = numero de falhas.
import os, re, subprocess, sys

FMT, OFSCC, WORK = sys.argv[1], sys.argv[2], sys.argv[3]
FILES = sys.argv[4:]
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ENV = dict(os.environ, OFS_SEMI="off", NO_COLOR="1", OFS_PROGRESS="plain",
           OFS_STDLIB_PATH=os.path.join(REPO, "ofs", "stdlib"), OFS_STRICT_FAULT="1")
PROBE = os.path.join(WORK, "semi_probe")
os.makedirs(PROBE, exist_ok=True)


def strip_semis(src):
    out, i, n, depth = [], 0, len(src), 0
    while i < n:
        c = src[i]
        if c == '/' and i + 1 < n and src[i + 1] == '/':
            j = src.find('\n', i)
            j = n if j < 0 else j
            out.append(src[i:j]); i = j; continue
        if c == '/' and i + 1 < n and src[i + 1] == '*':
            j = src.find('*/', i + 2)
            j = n if j < 0 else j + 2
            out.append(src[i:j]); i = j; continue
        if c == '"':
            j = i + 1
            while j < n and src[j] != '"':
                j += 2 if src[j] == '\\' else 1
            j = min(n, j + 1)
            out.append(src[i:j]); i = j; continue
        if c in '([':
            depth += 1
        elif c in ')]':
            depth -= 1
        if c == ';' and depth <= 0:
            i += 1
            continue
        out.append(c)
        i += 1
    return ''.join(out)


def blank_attach(src):
    return '\n'.join('' if re.match(r'^\s*[#$]?attach\b', l) else l for l in src.split('\n'))


def fmt_semi(text):
    p = subprocess.run([FMT, "fmt", "--semi", "--stdin"], input=text, capture_output=True,
                       text=True, env=ENV, timeout=300)
    return p.stdout, p.returncode


def compiler_count(text):
    """(n, saida): n = `;` que faltam segundo o ofscc; None se o parse falhou."""
    path = os.path.join(PROBE, "probe.ofs")
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    env = dict(ENV, OFS_SEMI="warn", OFSCC_MODE="check", OFSCC_INPUT=path)
    p = subprocess.run([OFSCC], cwd=PROBE, env=env, capture_output=True, text=True, timeout=300)
    err = p.stdout + p.stderr
    if "[ERRO SINTATICO" in err:
        return None, err
    m = re.search(r"\[;\] (?:faltam |faltan )?(\d+) ", err)
    if m:
        return int(m.group(1)), err
    if "[;]" in err:
        return -1, err
    return 0, err


failed = 0
for rel in FILES:
    path = rel if os.path.isabs(rel) else os.path.join(REPO, rel)
    name = os.path.relpath(path, REPO)
    orig = open(path, encoding="utf-8").read()
    stripped = strip_semis(orig)
    out, rc = fmt_semi(stripped)
    if rc != 0:
        print(f"FAIL: {name}: ofs fmt --semi falhou (rc={rc})"); failed += 1; continue
    if out == orig:
        print(f"ok: {name} --semi restaura o original")
    else:
        print(f"FAIL: {name}: --semi nao restaura o original"); failed += 1
    added = out.count(";") - stripped.count(";")
    n_comp, err = compiler_count(blank_attach(stripped))
    if n_comp is None:
        print(f"FAIL: {name}: parse do arquivo sem `;` falhou no ofscc"); failed += 1
    elif n_comp == added:
        print(f"ok: {name} {added} `;` postos == faltam {n_comp} do compilador")
    else:
        print(f"FAIL: {name}: --semi pôs {added} `;`, o compilador reporta {n_comp}"); failed += 1
    left, _ = compiler_count(blank_attach(out))
    if left == 0:
        print(f"ok: {name} OFS_SEMI=warn nao acusa `;` depois do --semi")
    else:
        print(f"FAIL: {name}: OFS_SEMI=warn ainda acusa {left} `;`"); failed += 1

sys.exit(failed)
