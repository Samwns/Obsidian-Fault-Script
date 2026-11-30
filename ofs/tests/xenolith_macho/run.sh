#!/usr/bin/env bash
# Teste do leitor de Mach-O (ofs/stdlib/xenolith_macho.ofs, ferramenta ofs/tools/xenolith_macho.ofs,
# roadmap secao 6, L0 macOS). Sem macOS aqui: os objetos e dylibs vem do clang (--target
# arm64-apple-macos e x86_64-apple-macos) e do ld64.lld (o driver Mach-O do LLVM), e o lipo do LLVM
# monta os universais. O que confere, com oraculos independentes do leitor:
#   (1) exports: os enderecos e nomes iguais ao llvm-objdump --exports-trie (dylib) e ao llvm-nm (objeto);
#   (2) stubs: o numero de cada stub igual ao que o llvm-objdump le do disassembly (todos os simbolos);
#   (3) numeros BSD conhecidos (exit 1, read 3, write 4, open 5, close 6, getpid 20) em objeto, dylib
#       e nas duas fatias do universal (arm64 e x86-64), pelo proprio stub;
#   (4) entradas invalidas: PE do Windows e arquivo inexistente, com mensagem; fatia inexistente.
#   (5) dyld shared cache SINTETICO (gera_dsc.py): as dylibs acima empacotadas no layout de cache, com
#       cabecalho novo/antigo e sub-cache v1/v2, nas duas arquiteturas; a imagem libsystem_kernel fica
#       no sub-cache. Exports (+ base B) e stubs iguais aos dos objetos; numeros BSD conhecidos.
# O que so o CI do macOS valida: a libsystem_kernel.dylib real (dyld shared cache, arm64e). A layout
# do cache real vem de dyld_cache_format.h (leitura de texto, nao compilado): ver xenolith_macho.ofs.
# Uso: bash ofs/tests/xenolith_macho/run.sh
export OFS_SEMI=off NO_COLOR=1 OFS_PROGRESS=plain
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../../.." && pwd)"
W="$ROOT/src/packaging/linux/ofs"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-xmo-XXXXXX")"
trap 'rm -rf "$T"' EXIT
FAILED=0
fail() { echo "FAIL: $*"; FAILED=$((FAILED + 1)); }

LLD="$(command -v ld64.lld 2>/dev/null || true)"
[ -n "$LLD" ] || LLD=/usr/lib64/rocm/llvm/bin/ld64.lld
for c in clang llvm-objdump llvm-nm llvm-lipo python3; do
  command -v "$c" >/dev/null 2>&1 || { echo "skip: $c nao encontrado"; exit 0; }
done
[ -x "$LLD" ] || { echo "skip: ld64.lld nao encontrado (dylibs Mach-O)"; exit 0; }
clang --target=arm64-apple-macos -c "$HERE/stubs_arm64.s" -o "$T/k_arm64.o" 2>/dev/null || { echo "skip: clang sem o alvo arm64-apple-macos"; exit 0; }

# 0. compila a ferramenta (o mesmo caminho do usuario: ofs build)
if ! (ulimit -v 4194304; nice -n 10 bash "$W" build "$ROOT/ofs/tools/xenolith_macho.ofs" -o "$T/xmo" >"$T/build.log" 2>&1); then
  fail "build de ofs/tools/xenolith_macho.ofs"; tail -20 "$T/build.log"; exit 1
fi

# artefatos: objetos, dylibs e universais
clang --target=x86_64-apple-macos -c "$HERE/stubs_x86_64.s" -o "$T/k_x86_64.o"
"$LLD" -arch arm64 -dylib -platform_version macos 11.0 11.0 -o "$T/libk_arm64.dylib" "$T/k_arm64.o"
"$LLD" -arch x86_64 -dylib -platform_version macos 11.0 11.0 -o "$T/libk_x86_64.dylib" "$T/k_x86_64.o"
llvm-lipo -create "$T/k_arm64.o" "$T/k_x86_64.o" -output "$T/k_fat.o"
llvm-lipo -create "$T/libk_arm64.dylib" "$T/libk_x86_64.dylib" -output "$T/libk_fat.dylib"

# oraculos: (exports) enderecos e nomes; (stubs) numero lido do disassembly, por simbolo
cat > "$T/oraculo.py" <<'PY'
import re, subprocess, sys
arq, modo, arch = sys.argv[1], sys.argv[2], (sys.argv[3] if len(sys.argv) > 3 else "")
BASE_IMG = int(sys.argv[4]) if len(sys.argv) > 4 else 0
if modo == "exports":
    if arq.endswith(".dylib"):
        txt = subprocess.run(["llvm-objdump", "--macho", "--exports-trie", arq], capture_output=True, text=True).stdout
        out = []
        for m in re.finditer(r"^0x([0-9A-Fa-f]+)\s+(\S+)\s*$", txt, re.M):
            out.append((int(m.group(1), 16) + BASE_IMG, m.group(2)))
    else:
        txt = subprocess.run(["llvm-nm", "--defined-only", "--extern-only", arq], capture_output=True, text=True).stdout
        out = []
        for m in re.finditer(r"^([0-9a-fA-F]+) [TtSsDd] (\S+)$", txt, re.M):
            out.append((int(m.group(1), 16), m.group(2)))
    for addr, nome in sorted(out, key=lambda x: (x[0], x[1])):
        print("E %d %s" % (addr, nome))
else:
    # stubs: o que o disassembly mostra logo no inicio de cada simbolo exportado
    nomes = sorted(set(l.split()[-1] for l in subprocess.run(["llvm-nm", "--defined-only", "--extern-only", arq],
                   capture_output=True, text=True).stdout.splitlines() if l.strip()))
    dis = subprocess.run(["llvm-objdump", "--macho", "-d", "--no-show-raw-insn", arq],
                         capture_output=True, text=True).stdout.splitlines()
    res = {}
    cur = None
    primeiros = []
    for l in dis:
        m = re.match(r"^(\S+):$", l)
        if m:
            cur = m.group(1)
            primeiros = []
            continue
        m = re.match(r"^\s*[0-9a-fA-F]+:\s+(.*)$", l)
        if m and cur is not None and len(primeiros) < 2:
            primeiros.append(m.group(1).strip())
            if len(primeiros) == 2:
                a, b = primeiros
                n = -1
                mm = re.match(r"mov\s+x16, #(0x[0-9a-fA-F]+|\d+)$", a)
                if mm and b.startswith("svc") and "#0x80" in b:
                    n = int(mm.group(1), 0)
                mm = re.match(r"movl\s+\$(0x[0-9a-fA-F]+|\d+), %eax", a)
                if mm and b == "syscall":
                    v = int(mm.group(1), 0)
                    n = v - 0x2000000 if v >= 0x2000000 else -1
                res[cur] = n
    for nome in nomes:
        print("S %s %d" % (nome, res.get(nome, -1)))
PY
LC_ALL=C

conf_exports() { # conf_exports <arquivo> <rotulo>
  local rot="$2"
  python3 -I "$T/oraculo.py" "$1" exports | LC_ALL=C sort > "$T/ref_$rot.txt"
  XMO_ARQ="$1" XMO_MODO=exports "$T/xmo" 2>&1 | LC_ALL=C sort > "$T/got_$rot.txt"
  if [ -s "$T/ref_$rot.txt" ] && cmp -s "$T/ref_$rot.txt" "$T/got_$rot.txt"; then
    echo "ok: exports $rot ($(wc -l < "$T/got_$rot.txt") simbolos iguais ao llvm)"
  else
    fail "exports $rot"; diff "$T/ref_$rot.txt" "$T/got_$rot.txt" | head -6
  fi
}

conf_stubs() { # conf_stubs <arquivo lido pelo leitor> <rotulo> [arquitetura da fatia]
  local rot="$2" arch="${3:-}" ref="$1"
  # o oraculo le uma fatia fina (o llvm-nm e o llvm-objdump veem todas as fatias de um universal)
  if [ -n "$arch" ]; then ref="$T/thin_$rot.bin"; llvm-lipo -thin "$arch" "$1" -output "$ref"; fi
  python3 -I "$T/oraculo.py" "$ref" stubs | LC_ALL=C sort > "$T/sref_$rot.txt"
  XMO_ARCH="$arch" XMO_ARQ="$1" XMO_MODO=stubs "$T/xmo" 2>&1 | LC_ALL=C sort > "$T/sgot_$rot.txt"
  if [ -s "$T/sref_$rot.txt" ] && cmp -s "$T/sref_$rot.txt" "$T/sgot_$rot.txt"; then
    echo "ok: stubs $rot ($(wc -l < "$T/sgot_$rot.txt") simbolos iguais ao disassembly)"
  else
    fail "stubs $rot"; diff "$T/sref_$rot.txt" "$T/sgot_$rot.txt" | head -6
  fi
}

conf_exports "$T/k_arm64.o" obj_arm64
conf_exports "$T/k_x86_64.o" obj_x86_64
conf_exports "$T/libk_arm64.dylib" dylib_arm64
conf_exports "$T/libk_x86_64.dylib" dylib_x86_64
conf_stubs "$T/k_arm64.o" obj_arm64
conf_stubs "$T/k_x86_64.o" obj_x86_64
conf_stubs "$T/libk_arm64.dylib" dylib_arm64
conf_stubs "$T/libk_x86_64.dylib" dylib_x86_64
conf_stubs "$T/k_fat.o" fat_arm64 arm64
conf_stubs "$T/k_fat.o" fat_x86_64 x86_64
conf_stubs "$T/libk_fat.dylib" fatdy_arm64 arm64
conf_stubs "$T/libk_fat.dylib" fatdy_x86_64 x86_64

# (3) numeros BSD conhecidos, pelo proprio stub, em cada artefato
known="$(printf 'S _close 6\nS _exit 1\nS _getpid 20\nS _open 5\nS _read 3\nS _write 4\n' | LC_ALL=C sort)"
for rot in obj_arm64 obj_x86_64 dylib_arm64 dylib_x86_64 fat_arm64 fat_x86_64 fatdy_arm64 fatdy_x86_64; do
  if [ "$(LC_ALL=C sort "$T/sgot_$rot.txt")" = "$known" ]; then echo "ok: $rot: exit 1, read 3, write 4, open 5, close 6, getpid 20"
  else fail "$rot: numeros conhecidos"; fi
done

# (4) entradas invalidas
XMO_ARQ="$HERE/run.sh" "$T/xmo" > "$T/inv1.txt" 2>&1
if grep -q "nao e Mach-O" "$T/inv1.txt"; then echo "ok: arquivo que nao e Mach-O recusado"; else fail "arquivo nao Mach-O: $(head -1 "$T/inv1.txt")"; fi
XMO_ARQ="$T/nao_existe" "$T/xmo" > "$T/inv2.txt" 2>&1
if grep -q "nao consegui abrir" "$T/inv2.txt"; then echo "ok: arquivo inexistente recusado"; else fail "arquivo inexistente"; fi
XMO_ARCH=ppc XMO_ARQ="$T/k_fat.o" "$T/xmo" > "$T/inv3.txt" 2>&1
if grep -q "nao e Mach-O" "$T/inv3.txt"; then echo "ok: fatia inexistente (ppc) recusada"; else fail "fatia inexistente: $(head -1 "$T/inv3.txt")"; fi

# (5) dyld shared cache sintetico: as mesmas dylibs (libk = alvo; fa/fb = imagens de preenchimento)
for arch in arm64 x86_64; do
  if [ "$arch" = arm64 ]; then ALVO_T=arm64-apple-macos; LLDARCH=arm64; else ALVO_T=x86_64-apple-macos; LLDARCH=x86_64; fi
  for k in fa fb; do
    sed "s/_\(exit\|read\|write\|open\|close\|getpid\)/_${k}\1/g" "$HERE/stubs_$arch.s" > "$T/${k}_$arch.s" 2>/dev/null || true
  done
  if [ "$arch" = arm64 ]; then SRC_ALVO="$T/k_arm64.o"; else SRC_ALVO="$T/k_x86_64.o"; fi
  for k in fa fb; do
    clang --target=$ALVO_T -c "$T/${k}_$arch.s" -o "$T/${k}_$arch.o"
    "$LLD" -arch $LLDARCH -dylib -platform_version macos 11.0 11.0 -o "$T/${k}_$arch.dylib" "$T/${k}_$arch.o"
  done
  ALVO_D="$T/libk_$arch.dylib"
  for combo in "novo v2" "antigo v1" "novo v1" "antigo v2"; do
    set -- $combo; FMT=$1; SUBV=$2; TAG="${arch}_${FMT}_${SUBV}"
    CACHE="$T/dsc_$TAG"
    B="$(python3 -I "$HERE/gera_dsc.py" "$CACHE" "$arch" "$FMT" "$SUBV" "$T/fa_$arch.dylib" "$ALVO_D" "$T/fb_$arch.dylib")"
    python3 -I "$T/oraculo.py" "$ALVO_D" exports "" "$B" | LC_ALL=C sort > "$T/dref_$TAG.txt"
    XMO_DSC="$CACHE" XMO_IMAGEM=libsystem_kernel.dylib XMO_MODO=exports "$T/xmo" 2>&1 | LC_ALL=C sort > "$T/dgot_$TAG.txt"
    if [ -s "$T/dref_$TAG.txt" ] && cmp -s "$T/dref_$TAG.txt" "$T/dgot_$TAG.txt"; then
      echo "ok: dsc exports $TAG ($(wc -l < "$T/dgot_$TAG.txt") simbolos, base $B)"
    else
      fail "dsc exports $TAG"; diff "$T/dref_$TAG.txt" "$T/dgot_$TAG.txt" | head -6
    fi
    python3 -I "$T/oraculo.py" "$ALVO_D" stubs | LC_ALL=C sort > "$T/dsref_$TAG.txt"
    XMO_DSC="$CACHE" XMO_IMAGEM=libsystem_kernel.dylib XMO_MODO=stubs "$T/xmo" 2>&1 | LC_ALL=C sort > "$T/dsgot_$TAG.txt"
    if [ -s "$T/dsref_$TAG.txt" ] && cmp -s "$T/dsref_$TAG.txt" "$T/dsgot_$TAG.txt"; then
      echo "ok: dsc stubs $TAG ($(wc -l < "$T/dsgot_$TAG.txt") simbolos iguais ao disassembly)"
    else
      fail "dsc stubs $TAG"; diff "$T/dsref_$TAG.txt" "$T/dsgot_$TAG.txt" | head -6
    fi
    if [ "$(LC_ALL=C sort "$T/dsgot_$TAG.txt")" = "$known" ]; then echo "ok: dsc $TAG: exit 1, read 3, write 4, open 5, close 6, getpid 20"
    else fail "dsc $TAG: numeros conhecidos"; fi
  done
done
# (6) entradas invalidas no modo cache
XMO_DSC="$T/k_x86_64.o" "$T/xmo" > "$T/inv4.txt" 2>&1
if grep -q "nao e um dyld shared cache" "$T/inv4.txt"; then echo "ok: arquivo que nao e cache recusado"; else fail "nao cache: $(head -1 "$T/inv4.txt")"; fi
XMO_DSC="$T/dsc_arm64_novo_v2" XMO_IMAGEM=nao_existe.dylib "$T/xmo" > "$T/inv5.txt" 2>&1
if grep -q "nao esta na cache" "$T/inv5.txt"; then echo "ok: imagem inexistente recusada"; else fail "imagem inexistente: $(head -1 "$T/inv5.txt")"; fi

[ "$FAILED" -eq 0 ] && echo "xenolith_macho: tudo ok" || { echo "xenolith_macho: $FAILED falha(s)"; exit 1; }
