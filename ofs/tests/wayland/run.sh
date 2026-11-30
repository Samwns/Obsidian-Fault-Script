#!/usr/bin/env bash
# Teste do backend Wayland (wlwin.ofs e ofswin.ofs).
# Sem WAYLAND_DISPLAY: pula (exit 0). Com ele: abre uma janela pequena por
# ~60 quadros, nos dois modos (nativo e `ofs run`), sem DISPLAY no ambiente,
# e confere que a saida e igual e que nenhum cliente X foi criado.
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../../.." && pwd)"
ofs="$root/src/packaging/linux/ofs"

if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    echo "wayland: WAYLAND_DISPLAY nao definido, pulando"
    exit 0
fi

export OFS_SEMI=off
export OFS_STDLIB_PATH="$root/ofs/stdlib"
work="$(mktemp -d "${TMPDIR:-/tmp}/ofs-wayland.XXXXXX")"
trap 'rm -rf "$work"' EXIT
fail=0

run_mode() {   # $1 = programa-fonte, $2 = nome, $3 = modo (native|run)
    local src="$1" name="$2" mode="$3" out="$work/$2.$3.out"
    if [ "$mode" = native ]; then
        if ! timeout 300 bash "$ofs" build "$src" -o "$work/$name.bin" >"$work/$name.build.log" 2>&1; then
            echo "FALHA build $name:"; tail -20 "$work/$name.build.log"; fail=1; return 1
        fi
        env -u DISPLAY timeout 120 "$work/$name.bin" >"$out" 2>&1
    else
        env -u DISPLAY timeout 120 bash "$ofs" run "$src" >"$out" 2>&1
    fi
    local rc=$?
    if [ $rc -ne 0 ]; then echo "FALHA $name ($mode): codigo $rc"; cat "$out"; fail=1; return 1; fi
    return 0
}

# 1) wlwin direto: contadores e soma de verificacao do canvas
run_mode "$here/wl_test.ofs" wl_test native && run_mode "$here/wl_test.ofs" wl_test run
if [ -f "$work/wl_test.native.out" ] && [ -f "$work/wl_test.run.out" ]; then
    if ! diff -u "$work/wl_test.native.out" "$work/wl_test.run.out"; then
        echo "FALHA: saida nativa e ofs run diferem"; fail=1
    fi
    grep -q '^result=ok$' "$work/wl_test.native.out" || { echo "FALHA: result != ok"; fail=1; }
    cat "$work/wl_test.native.out"
fi

# 2) ofswin escolhe o Wayland sem OFS_WINDOW
run_mode "$here/ofswin_test.ofs" ofswin_test native && run_mode "$here/ofswin_test.ofs" ofswin_test run
if [ -f "$work/ofswin_test.native.out" ] && [ -f "$work/ofswin_test.run.out" ]; then
    diff -u "$work/ofswin_test.native.out" "$work/ofswin_test.run.out" || { echo "FALHA: ofswin nativo e ofs run diferem"; fail=1; }
    grep -q '^backend=wayland$' "$work/ofswin_test.native.out" || { echo "FALHA: ofswin nao escolheu wayland"; fail=1; }
    cat "$work/ofswin_test.native.out"
fi

# 3) entrada simulada, cursor (tema real), reabertura (girar) e decoracao padrao
run_mode "$here/wl_input_test.ofs" wl_input_test native && run_mode "$here/wl_input_test.ofs" wl_input_test run
if [ -f "$work/wl_input_test.native.out" ] && [ -f "$work/wl_input_test.run.out" ]; then
    diff -u "$work/wl_input_test.native.out" "$work/wl_input_test.run.out" || { echo "FALHA: input nativo e ofs run diferem"; fail=1; }
    grep -q '^result=ok$' "$work/wl_input_test.native.out" || { echo "FALHA: input result != ok"; fail=1; }
    cat "$work/wl_input_test.native.out"
fi

# 4) decoracao forcada pelo libdecor (OFS_WL_DECOR=libdecor): o frame sobe, a janela
#    confirma o configure (decor=libdecor) e o `ofs run` sai igual ao nativo (so stdout:
#    o stderr do GTK tem PID e nome do binario). Nao prova a barra desenhada: ver docs.
if ! ldconfig -p 2>/dev/null | grep -q 'libdecor-0\.so\.0'; then
    echo "libdecor: libdecor-0.so.0 nao instalado, teste de decoracao pulado"
else
    export OFS_WL_DECOR=libdecor
    run_mode "$here/wl_input_test.ofs" wl_input_libdecor native
    env -u DISPLAY timeout 120 "$work/wl_input_libdecor.bin" > "$work/ld.native.stdout" 2>/dev/null
    env -u DISPLAY timeout 120 bash "$ofs" run "$here/wl_input_test.ofs" > "$work/ld.run.stdout" 2>/dev/null
    unset OFS_WL_DECOR
    diff -u "$work/ld.native.stdout" "$work/ld.run.stdout" || { echo "FALHA: libdecor nativo e ofs run diferem"; fail=1; }
    grep -q '^decor=libdecor$' "$work/ld.native.stdout" || { echo "FALHA: libdecor nao assumiu a decoracao"; fail=1; }
    grep -q '^result=ok$' "$work/ld.native.stdout" || { echo "FALHA: libdecor result != ok"; fail=1; }
    echo "libdecor (forcado): nativo e ofs run iguais (stdout), decor=libdecor"
fi

# 5) nenhum cliente X: os testes rodam sem DISPLAY (o X11 nao teria onde conectar).
#    xlsclients, se instalado, so e conferido manualmente (ver docs/STANDARD_LIBRARY.md).
if command -v xlsclients >/dev/null 2>&1; then
    echo "xlsclients instalado: confira com ele que a sessao nao ganhou clientes X deste teste"
else
    echo "xlsclients nao instalado: sem DISPLAY no teste, o X11 nao e usado"
fi

if [ $fail -eq 0 ]; then echo "wayland: OK"; else echo "wayland: FALHOU"; fi
exit $fail
