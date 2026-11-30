#!/usr/bin/env bash
# Testes do backend Vulkan (fase G4 do plano GPU): ofs/stdlib/gpu_vulkan.ofs.
#
# vulkan_basico.ofs desenha as mesmas cenas do gpu_basico.ofs direto com o
# backend, headless, em tres dispositivos: o lavapipe (OFS_VK_DEVICE=llvmpipe,
# determinista), a GPU real (OFS_VK_DEVICE=RADV) e a escolha automatica. Em cada
# um, `ofs build` (nativo) e `ofs run` (interpretador) tem que dar a mesma saida,
# e ela tem que bater com vulkan_basico.expected (committed). As 15 primeiras
# linhas desse arquivo sao as de gpu_basico.gles.expected, com a linha do
# backend trocada (conferido aqui): a rasterizacao do Vulkan bate com a do GLES.
# As linhas depois delas cobrem o que o gpu_basico nao tem (shader com vertice
# vermelho, filtro linear, sprite_rect, texture_respec); esses valores foram
# conferidos contra o gpu_gles com o mesmo programa (identicos).
#
# vulkan_janela.ofs abre uma janela X11 e apresenta quadros pelo swapchain
# (roda so com DISPLAY). vulkan_reabre.ofs confere que uma abertura falha
# (DISPLAY inexistente) nao deixa estado para a seguinte. Por fim, o SPIR-V
# embutido (gpu_vulkan_spv.ofs) tem que bater com o regenerado a partir de
# ofs/stdlib/shaders (so quando o libshaderc existe).
#
#   bash ofs/tests/gpu/vulkan.sh
#
# Sem libvulkan, sem dispositivo ou sem DISPLAY, os testes saem com "skip" e
# codigo 0. Nao usa as camadas de validacao (o loader ignora camadas implicitas).
set -uo pipefail
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
OFS="$ROOT/src/packaging/linux/ofs"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_STRICT_FAULT=1
export OFS_SEMI="${OFS_SEMI:-off}"
export VK_LOADER_LAYERS_DISABLE='~implicit~'
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-vk-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fails=0
passes=0
skips=0

ok()   { passes=$((passes + 1)); echo "  ok   $1"; }
bad()  { fails=$((fails + 1));  echo "  FAIL $1"; }
skip() { skips=$((skips + 1));  echo "  skip $1"; }

# Normaliza a saida de referencia: a primeira linha (backend) vira backend=vulkan.
normaliza() { sed '1s/^backend=.*/backend=vulkan/' "$1"; }

# Confere que vulkan_basico.expected = gpu_basico.gles.expected nas 15 primeiras linhas
if [ "$(head -15 "$HERE/vulkan_basico.expected")" != "$(normaliza "$HERE/gpu_basico.gles.expected")" ]; then
    bad "vulkan_basico.expected nao bate com gpu_basico.gles.expected (15 primeiras linhas)"
fi

# $1 = rotulo, $2 = dispositivo (OFS_VK_DEVICE, vazio = automatico)
cenas() {
    local rot="$1" dev="$2" label="gpu_vulkan_basico[$1]"
    local envs=()
    if [ -n "$dev" ]; then envs=(OFS_VK_DEVICE="$dev"); fi
    env "${envs[@]}" timeout 300 bash "$OFS" run vulkan_basico.ofs \
        > "$T/run.$rot.out" 2> "$T/run.$rot.err"
    local rc=$?
    if grep -q '^SKIP' "$T/run.$rot.out"; then
        skip "$label: $(grep '^SKIP' "$T/run.$rot.out" | head -1)"; return 1
    fi
    if [ "$rc" -ne 0 ]; then bad "$label: ofs run rc=$rc ($(head -c 200 "$T/run.$rot.err"))"; return 0; fi
    timeout 300 bash "$OFS" build vulkan_basico.ofs -o "$T/basico.$rot" > "$T/build.$rot.log" 2>&1 \
        || { bad "$label: ofs build falhou"; return 0; }
    env "${envs[@]}" "$T/basico.$rot" > "$T/nat.$rot.out" 2> "$T/nat.$rot.err"
    local rc_nat=$?
    if [ "$rc_nat" -ne 0 ]; then bad "$label: binario nativo rc=$rc_nat"; return 0; fi
    if ! cmp -s "$T/run.$rot.out" "$T/nat.$rot.out"; then
        bad "$label: nativo e interpretador diferem"
        diff "$T/run.$rot.out" "$T/nat.$rot.out" | head -20
        return 0
    fi
    ok "$label: nativo == interpretador"
    if cmp -s "$HERE/vulkan_basico.expected" "$T/run.$rot.out"; then
        ok "$label: igual a vulkan_basico.expected"
    else
        bad "$label: difere de vulkan_basico.expected"
        diff "$HERE/vulkan_basico.expected" "$T/run.$rot.out" | head -20
    fi
    return 0
}

echo "== gpu_vulkan: cenas do gpu_basico (headless)"
cenas llvmpipe llvmpipe || true
cenas radv RADV || true
cenas auto "" || true

echo "== gpu_vulkan: janela X11 (swapchain), nativo e ofs run"
if [ -z "${DISPLAY:-}" ]; then
    skip "vulkan_janela: sem DISPLAY"
else
    timeout 300 bash "$OFS" run vulkan_janela.ofs > "$T/janela.out" 2> "$T/janela.err"
    if grep -q '^SKIP' "$T/janela.out"; then
        skip "vulkan_janela: $(grep '^SKIP' "$T/janela.out" | head -1)"
    elif [ "$(grep -c '^quadros=30$' "$T/janela.out")" -eq 1 ]; then
        ok "vulkan_janela: 30 quadros apresentados (ofs run)"
        timeout 300 bash "$OFS" build vulkan_janela.ofs -o "$T/janela_bin" > "$T/janela.build" 2>&1 \
            && timeout 60 "$T/janela_bin" > "$T/janela_nat.out" 2> "$T/janela_nat.err"
        if [ $? -eq 0 ] && [ "$(grep -c '^quadros=30$' "$T/janela_nat.out")" -eq 1 ]; then
            ok "vulkan_janela: 30 quadros apresentados (nativo)"
        else
            bad "vulkan_janela: nativo falhou ($(head -c 200 "$T/janela_nat.err"))"
        fi
    else
        bad "vulkan_janela: saida inesperada ($(head -c 200 "$T/janela.err"))"
    fi
fi

echo "== gpu_vulkan: falha de abertura nao deixa estado (DISPLAY inexistente)"
DISPLAY=:99 timeout 300 bash "$OFS" run vulkan_reabre.ofs > "$T/reabre.out" 2> "$T/reabre.err"
if grep -q '^SKIP' "$T/reabre.out"; then
    skip "vulkan_reabre: $(grep '^SKIP' "$T/reabre.out" | head -1)"
elif [ "$(cat "$T/reabre.out" | grep -v '^$' | tr '\n' ' ')" = "janela_falhou=1 reabriu=1 reabriu2=1 " ]; then
    ok "vulkan_reabre: ofs run"
else
    bad "vulkan_reabre: ofs run ($(head -c 200 "$T/reabre.err"))"
fi

echo "== gpu_vulkan: SPIR-V embutido em dia com ofs/stdlib/shaders"
SPIRVC_DIR="$ROOT/ofs/stdlib/shaders" SPIRVC_OUT="$T/spv.ofs" timeout 300 bash "$OFS" run "$ROOT/ofs/tools/spirvc.ofs" > "$T/spirvc.out" 2>&1
if grep -q 'libshaderc nao abriu' "$T/spirvc.out"; then
    skip "spv: libshaderc_shared.so.1 ausente (sem regenerar)"
elif [ -s "$T/spv.ofs" ] && cmp -s "$T/spv.ofs" "$ROOT/ofs/stdlib/gpu_vulkan_spv.ofs"; then
    ok "gpu_vulkan_spv.ofs == regenerado (spirvc)"
else
    bad "gpu_vulkan_spv.ofs desatualizado: rode ofs/tools/spirvc.ofs (ver o cabecalho)"
fi

echo "vulkan: $passes ok, $fails falha(s), $skips skip(s)"
[ "$fails" -eq 0 ]
