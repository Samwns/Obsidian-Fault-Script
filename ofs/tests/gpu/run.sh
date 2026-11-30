#!/usr/bin/env bash
# Testes da GPU (fase G1 do plano GPU): ofs/stdlib/gpu.ofs com o backend GLES
# (EGL sem tela: surfaceless + FBO) e com o fallback cpu (OFS_GPU=cpu).
#
# Para cada backend, gpu_basico.ofs roda no build nativo (`ofs build`) e no
# interpretador (`ofs run`). As duas saidas tem que ser iguais entre si e iguais
# ao gpu_basico.<backend>.expected. O modo automatico (sem OFS_GPU) tem que dar
# o mesmo resultado do GLES quando ele existe. Os exemplos de ofs/examples/gpu
# tambem compilam e rodam sem tela.
#
#   bash ofs/tests/gpu/run.sh
#
# Sem EGL/GLES (CI sem GPU) os testes GLES saem com "skip" e codigo 0; o teste
# do cpu sempre roda. Nao cobre a janela X11 (precisa de tela).
set -uo pipefail
cd "$(dirname "$0")"
HERE="$(pwd)"
ROOT="$(cd ../../.. && pwd)"
OFS="$ROOT/src/packaging/linux/ofs"
export OFS_STDLIB_PATH="$ROOT/ofs/stdlib" NO_COLOR=1 OFS_PROGRESS=plain
export OFS_STRICT_FAULT=1
export OFS_SEMI="${OFS_SEMI:-off}"
T="$(mktemp -d "${TMPDIR:-/tmp}/ofs-gpu-XXXXXX")"
trap 'rm -rf "$T"' EXIT
fails=0
passes=0
skips=0

ok()   { passes=$((passes + 1)); echo "  ok   $1"; }
bad()  { fails=$((fails + 1));  echo "  FAIL $1"; }
skip() { skips=$((skips + 1));  echo "  skip $1"; }

# $1 = backend (gles|cpu|auto), $2 = arquivo .expected (ou vazio: so compara nativo x interpretador)
check_backend() {
    local be="$1" exp="$2" label
    label="gpu_basico[$be]"
    local envs=(-u OFS_GPU)
    if [ "$be" != "auto" ]; then envs=(OFS_GPU="$be"); fi
    env "${envs[@]}" timeout 300 bash "$OFS" run gpu_basico.ofs \
        > "$T/run.$be.out" 2> "$T/run.$be.err"
    local rc_run=$?
    if [ "$rc_run" -ne 0 ]; then bad "$label: ofs run rc=$rc_run ($(head -c 200 "$T/run.$be.err"))"; return; fi
    if grep -q '^SKIP' "$T/run.$be.out"; then skip "$label: $(grep '^SKIP' "$T/run.$be.out")"; return; fi
    timeout 300 bash "$OFS" build gpu_basico.ofs -o "$T/basico.$be" > "$T/build.$be.log" 2>&1 \
        || { bad "$label: ofs build falhou"; return; }
    env "${envs[@]}" "$T/basico.$be" > "$T/nat.$be.out" 2> "$T/nat.$be.err"
    local rc_nat=$?
    if [ "$rc_nat" -ne 0 ]; then bad "$label: binario nativo rc=$rc_nat"; return; fi
    if ! cmp -s "$T/run.$be.out" "$T/nat.$be.out"; then
        bad "$label: nativo e interpretador diferem"
        diff "$T/run.$be.out" "$T/nat.$be.out" | head -20
        return
    fi
    ok "$label: nativo == interpretador"
    if [ -n "$exp" ]; then
        if cmp -s "$exp" "$T/nat.$be.out"; then
            ok "$label: igual a $(basename "$exp")"
        else
            bad "$label: difere de $(basename "$exp")"
            diff "$exp" "$T/nat.$be.out" | head -20
        fi
    fi
}

echo "== gpu: backend GLES (EGL sem tela) e cpu"
# O GLES e o padrao quando existe; se o EGL nao abrir, o programa sai com SKIP.
gles_ok=1
env OFS_GPU=gles timeout 300 bash "$OFS" run gpu_basico.ofs > "$T/probe.out" 2>/dev/null
if grep -q '^SKIP' "$T/probe.out" || ! grep -q '^backend=gles' "$T/probe.out"; then
    gles_ok=0
fi

if [ "$gles_ok" -eq 1 ]; then
    check_backend gles "$HERE/gpu_basico.gles.expected"
    check_backend auto "$HERE/gpu_basico.gles.expected"
else
    skip "gpu_basico[gles]: EGL/GLES indisponivel (sem tela ou sem driver)"
fi
check_backend cpu "$HERE/gpu_basico.cpu.expected"

# OFS_GPU=vulkan no ambiente: o mesmo teste pelo backend Vulkan (o esperado e o do GLES
# com a linha do backend trocada; ver vulkan.sh para os dispositivos)
if [ "${OFS_GPU:-}" = "vulkan" ]; then
    sed '1s/^backend=.*/backend=vulkan/' "$HERE/gpu_basico.gles.expected" > "$T/gpu_basico.vulkan.expected"
    check_backend vulkan "$T/gpu_basico.vulkan.expected"
fi

echo "== exemplos (sem tela: DISPLAY removido, rodam headless)"
for ex in triangulo sprites; do
    prog="$ROOT/ofs/examples/gpu/$ex.ofs"
    if env -u DISPLAY timeout 300 bash "$OFS" build "$prog" -o "$T/ex_$ex" > "$T/ex_$ex.build" 2>&1 \
        && env -u DISPLAY OFS_GPU="$(if [ "${OFS_GPU:-}" = "vulkan" ]; then echo vulkan; elif [ "$gles_ok" -eq 1 ]; then echo gles; else echo cpu; fi)" timeout 300 "$T/ex_$ex" > "$T/ex_$ex.out" 2>&1; then
        if grep -q '^backend=' "$T/ex_$ex.out"; then ok "exemplo $ex"; else bad "exemplo $ex: sem backend na saida"; fi
    else
        bad "exemplo $ex: falhou (ver $T/ex_$ex.out)"
    fi
done

echo "gpu: $passes ok, $fails falha(s), $skips skip(s)"
[ "$fails" -eq 0 ]
