#!/usr/bin/env bash
# Teste do leitor de PE/COFF (ofs/stdlib/xenolith_pe.ofs, ferramenta ofs/tools/xenolith_pe.ofs,
# roadmap secao 6, L0 Windows). Confere o leitor OFS contra dois oraculos independentes do
# proprio leitor, nas DLLs do wine (PE reais, x86-64):
#   (1) exports: todas as funcoes (ordinal, nome, RVA, forwarder) iguais ao llvm-readobj;
#   (2) stubs Nt*/Zw*: o numero de cada stub `4C 8B D1 B8 <N>` igual ao que o llvm-objdump
#       le na funcao (todos os nomes, nao amostra);
#   (3) numeros conhecidos da tabela do Windows 10 (2004 em diante): NtClose 15, NtReadFile 6,
#       NtWriteFile 8, NtCreateFile 85, NtAllocateVirtualMemory 24 (0x0F, 0x06, 0x08, 0x55, 0x18);
#   (4) entrada invalida: arquivo que nao e PE, e arquivo inexistente, com mensagem (sem lixo).
# Requer llvm-readobj, llvm-objdump e python3. Sem o wine as DLLs do wine nao existem: o
# teste usa as que houver (ou pula) e nao depende do wine rodar.
# Uso: bash ofs/tests/xenolith_pe/run.sh   (ofs/dist/ofscc e o launcher da arvore)
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
W="$ROOT/src/packaging/linux/ofs"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-xpe-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }

for c in llvm-readobj llvm-objdump python3; do
  command -v "$c" >/dev/null 2>&1 || { echo "skip: $c nao encontrado"; exit 0; }
done

# 0. compila a ferramenta (o mesmo caminho do usuario: ofs build)
if ! (ulimit -v 4194304; nice -n 10 bash "$W" build "$ROOT/ofs/tools/xenolith_pe.ofs" -o "$T/xpe" >"$T/build.log" 2>&1); then
  fail "build de ofs/tools/xenolith_pe.ofs"; tail -20 "$T/build.log"; exit 1
fi

# DLLs do wine (PE reais): a do usuario e a do launcher (/opt/wine-staging), se existirem
DLLS=()
for d in "$HOME/.wine/drive_c/windows/system32" /opt/wine-staging/lib64/wine/x86_64-windows; do
  for n in ntdll kernel32 kernelbase; do
    [ -f "$d/$n.dll" ] && DLLS+=("$d/$n.dll")
  done
done
if [ "${#DLLS[@]}" -eq 0 ]; then echo "skip: nenhuma DLL do wine (ntdll.dll) encontrada"; exit 0; fi

# o oraculo de exports e de stubs: python3 -I (sem modulos da pasta de trabalho)
cat > "$T/oraculo.py" <<'PY'
import re, subprocess, sys
dll, modo = sys.argv[1], sys.argv[2]
if modo == "exports":
    txt = subprocess.run(["llvm-readobj", "--coff-exports", dll], capture_output=True, text=True).stdout
    blocos = re.findall(r"Export \{(.*?)\n\}", txt, re.S)
    out = []
    for b in blocos:
        ordem = re.search(r"Ordinal: (\d+)", b).group(1)
        nome = re.search(r"\n  Name: (\S+)", b)
        rva = re.search(r"\n  RVA: (0x[0-9A-Fa-f]+)", b)
        fwd = re.search(r"\n  ForwardedTo: (\S+)", b)
        if rva is None and fwd is None:
            continue  # sem endereco: a ferramenta tambem nao lista
        if fwd is not None:
            out.append((int(ordem), nome.group(1) if nome else "-", "-", fwd.group(1)))
        else:
            out.append((int(ordem), nome.group(1) if nome else "-", str(int(rva.group(1), 16)), "-"))
    for ordem, nome, rva, fwd in sorted(out):
        print("E %d %s %s %s" % (ordem, rva, nome, fwd))
else:
    nomes = [l.split()[1] for l in subprocess.run(["llvm-readobj", "--coff-exports", dll],
             capture_output=True, text=True).stdout.splitlines() if re.match(r"  Name: (Nt|Zw)", l)]
    if not nomes:
        sys.exit(0)  # sem Nt*/Zw* (kernel32, kernelbase): nada a comparar
    dis = subprocess.run(["llvm-objdump", "-d", "--no-show-raw-insn",
                          "--disassemble-symbols=" + ",".join(nomes), dll],
                         capture_output=True, text=True).stdout.splitlines()
    res = {n: -1 for n in nomes}  # todo nome listado tem resposta; sem rotulo = -1
    pend = []
    # cada bloco: rotulos (um ou mais) e depois as instrucoes; as duas primeiras dizem o numero
    for i, l in enumerate(dis):
        m = re.match(r"^[0-9a-fA-F]+ <(.+)>:$", l)
        if m:
            if re.match(r"^(Nt|Zw)[A-Za-z0-9_]*$", m.group(1)):
                pend.append(m.group(1))
            continue
        if pend and re.match(r"^\s*[0-9a-fA-F]+:\s", l):
            ops = [re.sub(r"^\s*[0-9a-fA-F]+:\s+", "", x).split("#")[0].strip() for x in dis[i:i + 2]]
            n = -1
            if len(ops) == 2 and ops[0] == "movq\t%rcx, %r10" and re.match(r"movl\t\$0x[0-9a-f]+, %eax$", ops[1]):
                n = int(ops[1].split("$")[1].split(",")[0], 16)
            for p in pend:
                res[p] = n
            pend = []
    for nome in sorted(res):
        print("S %s %d" % (nome, res[nome]))
PY

for dll in "${DLLS[@]}"; do
  nome="$(basename "$dll")"; dir="$(basename "$(dirname "$dll")")"
  # (1) exports
  python3 -I "$T/oraculo.py" "$dll" exports > "$T/$dir-$nome.ref" 2>"$T/err.txt"
  XPE_ARQ="$dll" XPE_MODO=exports "$T/xpe" > "$T/$dir-$nome.got" 2>&1
  nref=$(wc -l < "$T/$dir-$nome.ref"); ngot=$(wc -l < "$T/$dir-$nome.got")
  if [ "$nref" -gt 0 ] && cmp -s "$T/$dir-$nome.ref" "$T/$dir-$nome.got"; then
    echo "ok: exports $dir/$nome ($ngot funcoes iguais ao llvm-readobj)"
  else
    fail "exports $dir/$nome: $ngot lidas x $nref do llvm-readobj"
    diff "$T/$dir-$nome.ref" "$T/$dir-$nome.got" | head -10
  fi
  # (2) stubs Nt*/Zw* (todos)
  LC_ALL=C python3 -I "$T/oraculo.py" "$dll" stubs > "$T/$dir-$nome.sref" 2>"$T/err2.txt"
  XPE_ARQ="$dll" XPE_MODO=stubs "$T/xpe" 2>&1 | LC_ALL=C sort > "$T/$dir-$nome.sgot"
  nref=$(wc -l < "$T/$dir-$nome.sref"); ngot=$(wc -l < "$T/$dir-$nome.sgot")
  if cmp -s "$T/$dir-$nome.sref" "$T/$dir-$nome.sgot"; then
    com=$(grep -cv " -1$" "$T/$dir-$nome.sgot")
    echo "ok: stubs $dir/$nome ($ngot nomes; $com com numero, iguais ao llvm-objdump)"
  else
    fail "stubs $dir/$nome: $ngot lidos x $nref do llvm-objdump"
    diff "$T/$dir-$nome.sref" "$T/$dir-$nome.sgot" | head -10
  fi
done

# (3) numeros conhecidos do Windows 10 (ntdll do usuario ou o do launcher: o primeiro da lista)
ref="${DLLS[0]}"
XPE_ARQ="$ref" XPE_MODO=stubs "$T/xpe" 2>&1 | LC_ALL=C sort > "$T/known.txt"
for par in NtClose:15 NtReadFile:6 NtWriteFile:8 NtCreateFile:85 NtAllocateVirtualMemory:24; do
  nome="${par%%:*}"; esp="${par##*:}"
  got="$(awk -v n="$nome" '$2==n{print $3}' "$T/known.txt" | head -1)"
  if [ "$got" = "$esp" ]; then echo "ok: $nome = $got (0x$(printf %x "$esp"))"; else fail "$nome = '$got', esperado $esp"; fi
done

# (4) entradas invalidas: sem lixo, mensagem clara
XPE_ARQ="$HERE/run.sh" "$T/xpe" > "$T/inv1.txt" 2>&1
if grep -q "nao e PE32+ valido" "$T/inv1.txt"; then echo "ok: arquivo que nao e PE recusado"; else fail "arquivo nao PE: $(head -1 "$T/inv1.txt")"; fi
XPE_ARQ="$T/nao_existe.dll" "$T/xpe" > "$T/inv2.txt" 2>&1
if grep -q "nao consegui abrir" "$T/inv2.txt"; then echo "ok: arquivo inexistente recusado"; else fail "arquivo inexistente: $(head -1 "$T/inv2.txt")"; fi

# (5) resolver pelo PEB dentro do processo: o .exe roda no wine (sem wine ou sem mingw: pula)
if command -v wine >/dev/null 2>&1 && command -v x86_64-w64-mingw32-gcc >/dev/null 2>&1; then
  if (ulimit -v 4194304; nice -n 10 bash "$W" build "$HERE/peb_win.ofs" --target windows -o "$T/peb_win.exe" >"$T/peb_build.log" 2>&1); then
    (cd "$T" && WINEDEBUG=-all timeout 120 wine ./peb_win.exe 2>/dev/null | tr -d '\r' > "$T/peb_win.out")
    if cmp -s "$T/peb_win.out" "$HERE/peb_win.expected"; then
      echo "ok: resolver pelo PEB no wine ($(wc -l < "$T/peb_win.out") linhas iguais ao .expected)"
    else
      fail "resolver pelo PEB no wine: saida difere"; diff "$HERE/peb_win.expected" "$T/peb_win.out" | head -10
    fi
  else
    fail "build de peb_win.ofs --target windows"; tail -5 "$T/peb_build.log"
  fi
else
  echo "skip: wine ou mingw ausente (resolver pelo PEB)"
fi

[ "$FAILED" -eq 0 ] && echo "xenolith_pe: tudo ok" || { echo "xenolith_pe: $FAILED falha(s)"; exit 1; }
