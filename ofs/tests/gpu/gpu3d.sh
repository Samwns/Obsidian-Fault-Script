#!/usr/bin/env bash
# Testes do 3D (fase G5 do plano GPU): ofs/stdlib/vecmath.ofs, gpu3d.ofs e o
# backend gles3d (gpu3d_gles.ofs), mais os exemplos cubo e cena.
#
#   bash ofs/tests/gpu/gpu3d.sh
#
# - gpu3d_vecmath: matrizes e vetores (sem GPU), comparado com gpu3d_vecmath.expected.
# - gpu3d_malha: geradores, .o3d (salvar/carregar) e hash (sem GPU).
# - gpu3d_cubo: cubo texturizado em angulos fixos, checksum da imagem headless
#   (gpu3d_cubo.gles.expected) e 2D por cima do 3D.
# - gpu3d_profundidade: quadro perto e longe nas duas ordens (teste de profundidade).
# - gltf_malha: glTF (.gltf embutido, .gltf externo e .glb) dao a mesma malha (sem GPU).
# - gltf_textura: textura base do glTF e quadro texturizado, com checksum (gles).
# - exemplos cubo, cena e gltf_viewer rodam headless.
# Cada programa roda no `ofs run` e no `ofs build` (nativo); as duas saidas tem
# que ser iguais. Sem EGL/GLES os testes com GPU saem com "skip" e codigo 0.
# OFS_GPU=cpu nao tem 3D: o cubo imprime SKIP. Nao cobre a janela (precisa de tela).
set -uo pipefail
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
OFS="$ROOT/src/packaging/linux/ofs"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_STRICT_FAULT=1
export OFS_SEMI="${OFS_SEMI:-off}"
# Vulkan: o loader nao carrega camadas implicitas (ex.: lsfg-vk escreve no stdout)
export VK_LOADER_LAYERS_DISABLE='~implicit~'
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-gpu3d-XXXXXX")"
trap 'rm -rf "$T"' EXIT
# os programas gravam arquivos no diretorio atual: roda tudo dentro de $T
cd "$T"
fails=0
passes=0
skips=0

ok()   { passes=$((passes + 1)); echo "  ok   $1"; }
bad()  { fails=$((fails + 1));  echo "  FAIL $1"; }
skip() { skips=$((skips + 1));  echo "  skip $1"; }

# $1 = nome (sem .ofs), $2 = .expected ou "" , $3 = "gl" (pula sem EGL) ou "" , $4 = trecho obrigatorio na saida ou ""
run_test() {
    local nome="$1" exp="$2" modo="$3" needle="$4"
    local src="$HERE/$nome.ofs"
    local envs=(OFS_GPU=gles)
    if [ "$modo" = "vk" ]; then envs=(OFS_GPU=vulkan OFS_VK_DEVICE=llvmpipe); fi
    [ "$modo" = "gl" ] || [ "$modo" = "vk" ] || envs=()
    env -u DISPLAY -u WAYLAND_DISPLAY "${envs[@]}" timeout 300 bash "$OFS" run "$src" \
        > "$T/$nome.run" 2> "$T/$nome.err"
    local rc=$?
    if [ "$rc" -ne 0 ]; then bad "$nome: ofs run rc=$rc ($(head -c 300 "$T/$nome.err"))"; return; fi
    if grep -q '^SKIP' "$T/$nome.run"; then skip "$nome: $(grep '^SKIP' "$T/$nome.run")"; return; fi
    if ! env -u DISPLAY -u WAYLAND_DISPLAY timeout 300 bash "$OFS" build "$src" -o "$T/$nome.bin" > "$T/$nome.build" 2>&1; then
        bad "$nome: ofs build falhou (ver $T/$nome.build)"; return
    fi
    env -u DISPLAY -u WAYLAND_DISPLAY "${envs[@]}" timeout 300 "$T/$nome.bin" > "$T/$nome.nat" 2>&1
    rc=$?
    if [ "$rc" -ne 0 ]; then bad "$nome: binario nativo rc=$rc"; return; fi
    if ! cmp -s "$T/$nome.run" "$T/$nome.nat"; then
        bad "$nome: nativo e interpretador diferem"
        diff "$T/$nome.run" "$T/$nome.nat" | head -10
        return
    fi
    ok "$nome: nativo == interpretador"
    if [ -n "$exp" ]; then
        if cmp -s "$exp" "$T/$nome.run"; then ok "$nome: igual a $(basename "$exp")"
        else bad "$nome: difere de $(basename "$exp")"; diff "$exp" "$T/$nome.run" | head -10; fi
    fi
    if [ -n "$needle" ]; then
        if grep -q "$needle" "$T/$nome.run"; then ok "$nome: contem '$needle'"
        else bad "$nome: nao contem '$needle'"; fi
    fi
}

echo "== 3D: vecmath e malhas (sem GPU)"
run_test gpu3d_vecmath "$HERE/gpu3d_vecmath.expected" "" ""
run_test gpu3d_malha "$HERE/gpu3d_malha.expected" "" "lido_hash_igual=1"
# glTF (fase G5): os fixtures vao para o diretorio temporario (o .gltf usa ../sprite.png)
cp -r "$HERE/gltf" "$T/" && cp "$HERE/sprite.png" "$T/"
run_test gltf_malha "$HERE/gltf_malha.expected" "" ""

echo "== 3D: backend gles (EGL sem tela)"
# probe: o 3D precisa do GLES; sem ele os programas saem com SKIP
gles_ok=1
env -u DISPLAY -u WAYLAND_DISPLAY OFS_GPU=gles timeout 300 bash "$OFS" run "$HERE/gpu3d_profundidade.ofs" > "$T/probe.out" 2>/dev/null
if grep -q '^SKIP' "$T/probe.out"; then gles_ok=0; fi
if [ "$gles_ok" -eq 1 ]; then
    run_test gpu3d_cubo "$HERE/gpu3d_cubo.gles.expected" gl ""
    run_test gpu3d_profundidade "$HERE/gpu3d_profundidade.gles.expected" gl ""
    run_test gltf_textura "$HERE/gltf_textura.gles.expected" gl ""
else
    skip "gpu3d_cubo e gpu3d_profundidade: EGL/GLES indisponivel (sem tela ou sem driver)"
fi
# o mesmo 3D pelo backend Vulkan (lavapipe, determinista): hash proprio
echo "== 3D: backend vulkan (OFS_GPU=vulkan, lavapipe)"
vk_ok=1
env -u DISPLAY -u WAYLAND_DISPLAY OFS_GPU=vulkan OFS_VK_DEVICE=llvmpipe timeout 300 bash "$OFS" run "$HERE/gpu3d_profundidade.ofs" > "$T/probe_vk.out" 2>/dev/null
if grep -q '^SKIP' "$T/probe_vk.out"; then vk_ok=0; fi
if [ "$vk_ok" -eq 1 ]; then
    run_test gpu3d_cubo "$HERE/gpu3d_cubo.vulkan.expected" vk ""
    run_test gpu3d_profundidade "$HERE/gpu3d_profundidade.vulkan.expected" vk ""
    run_test gltf_textura "$HERE/gltf_textura.vulkan.expected" vk ""
else
    skip "gpu3d_cubo, gpu3d_profundidade e gltf_textura (vulkan): sem dispositivo Vulkan"
fi
# sem backend gles o cubo tem que sair com SKIP (e 0), nunca travar
env -u DISPLAY -u WAYLAND_DISPLAY OFS_GPU=cpu timeout 300 bash "$OFS" run "$HERE/gpu3d_cubo.ofs" > "$T/cpu.out" 2>/dev/null
rc=$?
if [ "$rc" -eq 0 ] && grep -q '^SKIP' "$T/cpu.out"; then ok "gpu3d_cubo com OFS_GPU=cpu: SKIP, rc 0"
else bad "gpu3d_cubo com OFS_GPU=cpu: rc=$rc (esperado SKIP e 0)"; fi

echo "== exemplos 3D (headless)"
if [ "$gles_ok" -eq 1 ]; then
    cp -r "$ROOT/ofs/examples/gpu/modelos" "$T/"
    for ex in cubo cena gltf_viewer; do
        prog="$ROOT/ofs/examples/gpu/$ex.ofs"
        if env -u DISPLAY -u WAYLAND_DISPLAY OFS_GPU=gles timeout 300 bash "$OFS" build "$prog" -o "$T/ex_$ex" > "$T/ex_$ex.build" 2>&1 \
            && env -u DISPLAY -u WAYLAND_DISPLAY OFS_GPU=gles timeout 600 "$T/ex_$ex" > "$T/ex_$ex.out" 2>&1; then
            if grep -q '^backend=gles' "$T/ex_$ex.out"; then ok "exemplo $ex"; else bad "exemplo $ex: sem backend na saida"; fi
        else
            bad "exemplo $ex: falhou (ver $T/ex_$ex.out)"
        fi
    done
    if grep -q '^checksum=' "$T/ex_cubo.out"; then ok "exemplo cubo: checksum impresso"; else bad "exemplo cubo: sem checksum"; fi
    if grep -q '^checksum=' "$T/ex_gltf_viewer.out"; then ok "exemplo gltf_viewer: checksum impresso"; else bad "exemplo gltf_viewer: sem checksum"; fi
    if grep -q '^triangulos=51200' "$T/ex_cena.out"; then ok "exemplo cena: 51200 triangulos"; else bad "exemplo cena: contagem de triangulos"; fi
    grep '^quadro' "$T/ex_cena.out" | sed 's/^/        /'
else
    skip "exemplos cubo e cena: EGL/GLES indisponivel"
fi

echo "== exemplos 3D (headless, backend vulkan)"
if [ "$vk_ok" -eq 1 ]; then
    for ex in cubo cena gltf_viewer; do
        prog="$ROOT/ofs/examples/gpu/$ex.ofs"
        if [ -x "$T/ex_$ex" ] && env -u DISPLAY -u WAYLAND_DISPLAY OFS_GPU=vulkan OFS_VK_DEVICE=llvmpipe timeout 600 "$T/ex_$ex" > "$T/exv_$ex.out" 2>&1; then
            if grep -q '^backend=vulkan' "$T/exv_$ex.out"; then ok "exemplo $ex (vulkan)"; else bad "exemplo $ex (vulkan): sem backend na saida"; fi
        else
            bad "exemplo $ex (vulkan): falhou (ver $T/exv_$ex.out)"
        fi
    done
    if grep -q '^triangulos=51200' "$T/exv_cena.out" 2>/dev/null; then ok "exemplo cena (vulkan): 51200 triangulos"; else bad "exemplo cena (vulkan): contagem de triangulos"; fi
else
    skip "exemplos (vulkan): sem dispositivo Vulkan"
fi

echo "gpu3d: $passes ok, $fails falha(s), $skips skip(s)"
[ "$fails" -eq 0 ]
