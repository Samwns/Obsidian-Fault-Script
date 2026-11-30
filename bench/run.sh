#!/usr/bin/env bash
# Benchmarks reproduzíveis do OFS. Uso: bash bench/run.sh
# Variáveis: RUNS=5 (medianas), INTERP_RUNS=1, INTERP_TIMEOUT=120 (s),
#            NATIVE_TIMEOUT=300 (s), MEM_LIMIT_MB=2048 (ulimit -v de cada
#            processo medido; um programa que estoura sai como "memória"),
#            PIN_CPU=2 (núcleo do processo medido via taskset; vazio desliga),
#            COOL_MAX=85 (°C de Tctl; acima disso espera antes de medir; vazio desliga),
#            BG_NOTE="..." (nota de método gravada em RESULTADOS.md),
#            CSHARP=1 (inclui C# NativeAOT; veja a nota no código).
# Usa o compilador e o runtime do repositório (ofs/dist/ofscc, ofs/dist/magma.o,
# ofs/stdlib), não o OFS instalado no sistema. OFS_SEMI=off: o compilador não
# reescreve os fontes.
# Gera bench/RESULTADOS.md e bench/results.json (o site copia o JSON para
# docs/assets/benchmark.json; ver src/site/src/build_site.ofs).
set -u
cd "$(dirname "${BASH_SOURCE[0]}")"
B="$PWD"; ROOT="$(cd .. && pwd)"
RUNS="${RUNS:-5}"; INTERP_RUNS="${INTERP_RUNS:-1}"; INTERP_TIMEOUT="${INTERP_TIMEOUT:-120}"
NATIVE_TIMEOUT="${NATIVE_TIMEOUT:-300}"; MEM_LIMIT_MB="${MEM_LIMIT_MB:-2048}"
PIN_CPU="${PIN_CPU-2}"; COOL_MAX="${COOL_MAX-85}"; BG_NOTE="${BG_NOTE:-}"
export OFS_SEMI=off
export DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 GOTOOLCHAIN=local
OUT="$(mktemp -d)"; trap 'rm -rf "$OUT"' EXIT
# compilador, runtime, stdlib, wrapper e fontes copiados para um caminho sem espaços
mkdir -p $OUT/tool
cp "${OFSCC_BIN:-$ROOT/ofs/dist/ofscc}" "$OUT/tool/ofscc" && cp "${OFS_RUNTIME:-$ROOT/ofs/dist/magma.o}" "$OUT/tool/magma.o" && cp -r "$ROOT/ofs/stdlib" $OUT/tool/ \
  || { echo "ofs/dist/ofscc, ofs/dist/magma.o ou ofs/stdlib ausente"; exit 1; }
export OFSCC=$OUT/tool/ofscc OFS_RUNTIME=$OUT/tool/magma.o OFS_STDLIB_PATH=$OUT/tool/stdlib NO_COLOR=1 OFS_PROGRESS=plain
# o wrapper `ofs` limita memória/CPU por conta própria; alinha com os limites daqui
export OFSCC_MAX_MEM=$((MEM_LIMIT_MB * 1024 * 1024)) OFSCC_MAX_CPU_SECONDS=$((INTERP_TIMEOUT + 60))
printf '#!/usr/bin/env bash\nexec bash "%s" "$@"\n' "$ROOT/src/packaging/linux/ofs" > $OUT/ofsw; chmod +x $OUT/ofsw
OFS=$OUT/ofsw
mkdir -p $OUT/src; cp -r ofs python $OUT/src/
for d in c rust go cpp zig csharp; do [ -d $d ] && cp -r $d $OUT/src/; done
S=$OUT/src

# Ferramentas. Go e Zig podem vir de ~/.local (instalação de usuário) se não estiverem no PATH.
GO_BIN="${GO_BIN:-$(command -v go 2>/dev/null || true)}"
[ -z "$GO_BIN" ] && [ -x "$HOME/.local/go/bin/go" ] && GO_BIN="$HOME/.local/go/bin/go"
ZIG_BIN="${ZIG_BIN:-$(command -v zig 2>/dev/null || true)}"
[ -z "$ZIG_BIN" ] && [ -x "$HOME/.local/zig/zig" ] && ZIG_BIN="$HOME/.local/zig/zig"
GXX="$(command -v g++ 2>/dev/null || true)"; CLANGXX="$(command -v clang++ 2>/dev/null || true)"
DOTNET="$(command -v dotnet 2>/dev/null || true)"
PYTHON="$(command -v python3 2>/dev/null || true)"
BENCHES="empty fib loop strings sort alloc"
AVAIL=""
add() { AVAIL="$AVAIL $1"; }
has() { [[ " $AVAIL " == *" $1 "* ]]; }
ofs_ok=1
if command -v clang >/dev/null && [ -d c ]; then add c; else echo "referência em C ausente (bench/c/): coluna C omitida"; fi
[ -n "$GXX" ] && [ -d cpp ] && add cpp
[ -n "$CLANGXX" ] && [ -d cpp ] && add cpp-clang
command -v rustc >/dev/null && [ -d rust ] && add rust
[ -n "$GO_BIN" ] && [ -d go ] && add go
[ -n "$ZIG_BIN" ] && [ -d zig ] && add zig
# C# NativeAOT só entra com CSHARP=1: o runtime aborta (rc=255) sob ulimit -v, mesmo de 16 GB,
# porque o GC reserva muito espaço de endereçamento virtual. Sem o limite, a convenção do script não vale.
[ "${CSHARP:-0}" = 1 ] && [ -n "$DOTNET" ] && [ -d csharp ] && add csharp
[ -n "$PYTHON" ] && add python
# uma só lista de colunas, na ordem do relatório
COLS="ofs ofs-interp ofs-crystal"
for l in c cpp cpp-clang rust go zig csharp python; do has $l && COLS="$COLS $l"; done
HAVE_TIME=0; [ -x /usr/bin/time ] && HAVE_TIME=1
PIN=""; [ -n "$PIN_CPU" ] && command -v taskset >/dev/null && PIN="taskset -c $PIN_CPU"

declare -A LABEL=(
  [ofs]="OFS nativo" [ofs-interp]="OFS interpretado" [ofs-crystal]="OFS cristalizado"
  [c]="C -O2 (clang)" [cpp]="C++ -O2 (g++)" [cpp-clang]="C++ -O2 (clang++)"
  [rust]="Rust -O" [go]="Go (padrão)" [zig]="Zig ReleaseFast" [csharp]="C# NativeAOT" [python]="Python 3"
)

# binário compilado de cada linguagem/benchmark (ofs-interp e ofs-crystal usam `ofs run`)
bin_of() {
  case $1 in
    csharp) echo "$OUT/csharp_$2/cs_$2";;
    python) echo "";;
    *) echo "$OUT/$1_$2";;
  esac
}
cmd_for() { # lang bench
  case $1 in
    python) echo "$PYTHON $S/python/$2.py";;
    ofs-interp) echo "env OFS_CRYSTALLIZE=0 $OFS run $S/ofs/$2.ofs";;
    ofs-crystal) echo "env OFS_CRYSTALLIZE=1 OFS_QUARTZ_CACHE=$OUT/quartz $OFS run $S/ofs/$2.ofs";;
    *) bin_of $1 $2;;
  esac
}

# Temperatura do processador (Tctl, °C) e espera térmica entre medidas.
temp_c() { command -v sensors >/dev/null 2>&1 && sensors 2>/dev/null | awk '/Tctl/{gsub(/[+°C]/,"",$2); printf "%d", $2; exit}'; }
WAITS=0
wait_cool() {
  [ -n "$COOL_MAX" ] || return 0
  local t; while :; do
    t=$(temp_c); [ -z "$t" ] && return 0
    [ "$t" -le "$COOL_MAX" ] && return 0
    echo "  (Tctl ${t} °C > ${COOL_MAX} °C: aguardando resfriar)" >&2
    WAITS=$((WAITS + 1)); sleep 10
  done
}
TEMP_START="$(temp_c)"

# Pré-compilação. Falha de compilação vira "falha" na medida (binário ausente).
for b in $BENCHES; do
  ( ulimit -v $((MEM_LIMIT_MB * 1024)); $OFS build $S/ofs/$b.ofs -o $OUT/ofs_$b ) >/dev/null 2>&1 || echo "falha ao compilar ofs/$b"
  has c && { clang -O2 -o $OUT/c_$b $S/c/$b.c || exit 1; }
  has cpp && { g++ -O2 -o $OUT/cpp_$b $S/cpp/$b.cpp || echo "falha ao compilar cpp/$b"; }
  has cpp-clang && { clang++ -O2 -o $OUT/cpp-clang_$b $S/cpp/$b.cpp || echo "falha ao compilar cpp/$b (clang++)"; }
  has rust && rustc -O -o $OUT/rust_$b $S/rust/$b.rs 2>/dev/null
  has go && { (cd $S/go && $GO_BIN build -o $OUT/go_$b $b.go) || echo "falha ao compilar go/$b"; }
  has zig && { (cd $S/zig && $ZIG_BIN build-exe -OReleaseFast -lc $b.zig -femit-bin=$OUT/zig_$b >/dev/null 2>&1) || echo "falha ao compilar zig/$b"; }
  has csharp && { (cd $S/csharp/$b && $DOTNET publish -nologo -c Release -r linux-x64 -o $OUT/csharp_$b >/dev/null 2>&1) || echo "falha ao compilar csharp/$b"; }
done

# OFS interpretado: OFS_CRYSTALLIZE=0 (sem promoção para nativo).
# OFS cristalizado: OFS_CRYSTALLIZE=1 com cache temporário deste run; o aquecimento
# (warm) popula o cache antes da medição, que então pega o cache quente.
mkdir -p $OUT/quartz
# Mensagens de falta de memória: runtime OFS ("ofs: sem memoria"), Python
# (MemoryError), Rust ("memory allocation of N bytes failed"), libc/C++ (bad_alloc),
# Go ("fatal error: runtime: out of memory"), Zig/C# (mensagens de alocação).
OOM_RE='sem memoria|out of memory|MemoryError|memory allocation of|cannot allocate memory|bad_alloc|OutOfMemory|Failed to create GC|failed to allocate'
# measure lang bench runs timeout -> "STATUS VALOR"
#   STATUS: ok | differs (VALOR = mediana em ms) | timeout | memory | failure (VALOR = rc)
# A saída da última execução é comparada com bench/expected/<bench>.txt.
measure() {
  local cmd; cmd=$(cmd_for $1 $2); local ts=() i s e rc
  for ((i=0;i<$3;i++)); do
    s=$(date +%s%N)
    ( ulimit -v $((MEM_LIMIT_MB * 1024)); exec timeout $4 $PIN $cmd ) >$OUT/o.txt 2>$OUT/e.txt
    rc=$?; e=$(date +%s%N)
    if [ $rc != 0 ]; then
      if [ $rc = 124 ]; then echo "timeout 0"
      elif grep -qiE "$OOM_RE" $OUT/e.txt || [ $rc = 137 ]; then echo "memory 0"
      else echo "failure $rc"; fi
      return
    fi
    ts+=($(( (e-s)/1000000 )))
  done
  local med; med=$(printf '%s\n' "${ts[@]}" | sort -n | awk '{a[NR]=$1} END{print a[int((NR+1)/2)]}')
  if cmp -s $OUT/o.txt "$B/expected/$2.txt"; then echo "ok $med"; else echo "differs $med"; fi
}
rss() { # lang bench -> MB (ou vazio)
  [ $HAVE_TIME = 1 ] || return
  local cmd; cmd=$(cmd_for $1 $2); [ -n "$cmd" ] || return
  ( ulimit -v $((MEM_LIMIT_MB * 1024)); /usr/bin/time -v timeout $NATIVE_TIMEOUT $cmd 2>&1 >/dev/null ) | awk '/Maximum resident/{printf "%.1f", $6/1024}'
}
jstr() { # string JSON
  local s; s=$(printf '%s' "$1" | tr -d '\000-\037'); s=${s//\\/\\\\}; s=${s//\"/\\\"}; printf '"%s"' "$s"
}
jnum() { [ -n "$1" ] && printf '%s' "$1" || printf 'null'; }
label() { # status valor -> texto da tabela
  case $1 in
    ok) echo "$2";; differs) echo "$2 (saída difere)";;
    timeout) echo "timeout (>${3}s)";; memory) echo "memória (>${MEM_LIMIT_MB} MB)";;
    *) echo "falha (rc=$2)";;
  esac
}

DATE=$(date -u +%Y-%m-%d); NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
CPU=$(lscpu | awk -F: '/Model name/{gsub(/^ +/,"",$2);print $2; exit}'); THREADS=$(nproc); OSV=$(uname -sr); ARCH=$(uname -m)
MEMTOT=$(awk '/MemTotal/{printf "%.1f", $2/1048576}' /proc/meminfo 2>/dev/null)
V_OFS=$($OFS version 2>&1 | grep -aoE 'v?[0-9]+\.[0-9]+\.[0-9]+' | head -1)
V_CLANG=$(clang --version | head -1)
V_GXX=""; [ -n "$GXX" ] && V_GXX=$($GXX --version | head -1)
V_CLANGXX=""; [ -n "$CLANGXX" ] && V_CLANGXX=$($CLANGXX --version | head -1)
V_RUST=""; command -v rustc >/dev/null && V_RUST=$(rustc --version)
V_GO=""; [ -n "$GO_BIN" ] && V_GO=$($GO_BIN version)
V_ZIG=""; [ -n "$ZIG_BIN" ] && V_ZIG="zig $($ZIG_BIN version)"
V_DOTNET=""; [ -n "$DOTNET" ] && V_DOTNET="dotnet $($DOTNET --version) (NativeAOT)"
V_PY=""; [ -n "$PYTHON" ] && V_PY=$($PYTHON --version 2>&1)
jver() { [ -n "$1" ] && jstr "$1" || printf 'null'; }

R="$B/RESULTADOS.md"; J="$B/results.json"; RT="$OUT/RESULTADOS.md"; JT="$OUT/results.json"
{
echo "# Resultados dos benchmarks"; echo
echo "- Data: $DATE"
echo "- CPU: $CPU ($THREADS threads)"
echo "- SO: $OSV"
echo "- OFS: $V_OFS (ofs/dist/ofscc + ofs/dist/magma.o do repositório)"
echo "- clang: $V_CLANG"
[ -n "$V_GXX" ] && echo "- g++: $V_GXX"
[ -n "$V_CLANGXX" ] && echo "- clang++: $V_CLANGXX"
[ -n "$V_RUST" ] && echo "- rustc: $V_RUST"
[ -n "$V_GO" ] && echo "- go: $V_GO"
[ -n "$V_ZIG" ] && echo "- zig: $V_ZIG"
[ -n "$V_DOTNET" ] && echo "- dotnet: $V_DOTNET"
[ -n "$V_PY" ] && echo "- python: $V_PY"
echo "- Flags: C \`clang -O2\`; C++ \`g++ -O2\` e \`clang++ -O2\`; Rust \`rustc -O\`; Go \`go build\` (padrão); Zig \`build-exe -OReleaseFast -lc\`; C# \`dotnet publish -c Release -r linux-x64\` (PublishAot=true, NativeAOT); OFS \`ofs build\` com o compilador do repositório."
echo "- Método: mediana de $RUNS execuções do tempo de parede (ms); OFS interpretado: $INTERP_RUNS execução(ões), limite de ${INTERP_TIMEOUT}s; nativos: limite de ${NATIVE_TIMEOUT}s; limite de ${MEM_LIMIT_MB} MB de memória (ulimit -v) por processo."
echo "- Processo medido fixado no núcleo ${PIN_CPU:-(sem fixação)} (taskset), com a máquina ociosa de resto; espera térmica acima de ${COOL_MAX:-(desligada)} °C de Tctl."
echo "- Temperatura (Tctl): início ${TEMP_START:-n/d} °C; __TEMP_NOTE__."
[ -n "$BG_NOTE" ] && echo "- Nota de método: $BG_NOTE"
echo "- Reproduzir: \`bash bench/run.sh\`"
echo
echo "## Tempo de parede (ms, menor é melhor)"; echo
printf '| Benchmark |'; for l in $COLS; do printf ' %s |' "${LABEL[$l]}"; done; echo
printf '|---|'; for l in $COLS; do printf -- '---|'; done; echo
} > "$RT"

LANG_LABELS='{'; f=1
for l in $COLS; do [ $f = 1 ] || LANG_LABELS="$LANG_LABELS, "; f=0; LANG_LABELS="$LANG_LABELS\"$l\": $(jstr "${LABEL[$l]}")"; done
LANG_LABELS="$LANG_LABELS}"
VERS="\"ofs\": $(jver "$V_OFS"), \"clang\": $(jver "$V_CLANG"), \"gxx\": $(jver "$V_GXX"), \"clangxx\": $(jver "$V_CLANGXX"), \"rustc\": $(jver "$V_RUST"), \"go\": $(jver "$V_GO"), \"zig\": $(jver "$V_ZIG"), \"dotnet\": $(jver "$V_DOTNET"), \"python\": $(jver "$V_PY")"
{
echo '{'
echo '  "schema": 3,'
echo "  \"date\": $(jstr "$DATE"),"
echo "  \"generated_at_utc\": $(jstr "$NOW"),"
echo "  \"machine\": {\"cpu\": $(jstr "$CPU"), \"threads\": $THREADS, \"os\": $(jstr "$OSV"), \"arch\": $(jstr "$ARCH"), \"memory_gb\": $(jnum "$MEMTOT"), \"pinned_cpu\": $(jnum "$PIN_CPU")},"
echo "  \"versions\": {$VERS},"
echo "  \"method\": {\"metric\": \"mediana do tempo de parede\", \"unit\": \"ms\", \"runs\": $RUNS, \"interp_runs\": $INTERP_RUNS, \"interp_timeout_s\": $INTERP_TIMEOUT, \"native_timeout_s\": $NATIVE_TIMEOUT, \"mem_limit_mb\": $MEM_LIMIT_MB, \"c_flags\": \"clang -O2\", \"cpp_flags\": \"g++ -O2 / clang++ -O2\", \"rust_flags\": \"rustc -O\", \"zig_flags\": \"zig build-exe -OReleaseFast\", \"csharp_flags\": \"dotnet publish -c Release -r linux-x64 (NativeAOT)\", \"cool_max_c\": $(jnum "$COOL_MAX"), \"reproduce\": \"bash bench/run.sh\"},"
printf '  "benchmarks": ['; f=1; for b in $BENCHES; do [ $f = 1 ] || printf ', '; f=0; printf '"%s"' $b; done; echo '],'
printf '  "languages": ['; f=1; for l in $COLS; do [ $f = 1 ] || printf ', '; f=0; printf '"%s"' $l; done; echo '],'
echo "  \"language_labels\": $LANG_LABELS,"
echo '  "results": {'
} > "$JT"

first=1
for b in $BENCHES; do
  row="| $b |"; jr=""
  for l in $COLS; do
    if [ $l = ofs-interp ]; then wait_cool; set -- $(measure $l $b $INTERP_RUNS $INTERP_TIMEOUT); to=$INTERP_TIMEOUT
    elif [ $l = ofs-crystal ]; then
      wait_cool
      ( ulimit -v $((MEM_LIMIT_MB * 1024)); exec timeout $INTERP_TIMEOUT $PIN $(cmd_for $l $b) ) >/dev/null 2>&1  # aquecimento: popula o cache
      set -- $(measure $l $b $RUNS $INTERP_TIMEOUT); to=$INTERP_TIMEOUT
    else wait_cool; set -- $(measure $l $b $RUNS $NATIVE_TIMEOUT); to=$NATIVE_TIMEOUT; fi
    st=$1; val=$2; txt=$(label $st $val $to)
    row="$row $txt |"
    case $st in
      ok|differs) j="{\"status\": \"$st\", \"ms\": $val, \"text\": $(jstr "$txt")}";;
      failure) j="{\"status\": \"failure\", \"ms\": null, \"rc\": $val, \"text\": $(jstr "$txt")}";;
      *) j="{\"status\": \"$st\", \"ms\": null, \"text\": $(jstr "$txt")}";;
    esac
    jr="$jr      \"$l\": $j,"$'\n'
  done
  echo "$row" >> "$RT"
  [ $first = 1 ] || echo "," >> "$JT"; first=0
  printf '    "%s": {\n%s    }' $b "${jr%,$'\n'}"$'\n' >> "$JT"
done
echo "" >> "$JT"; echo "  }," >> "$JT"

RSS_LANGS=""; for l in ofs c cpp cpp-clang rust go zig csharp python; do has $l && RSS_LANGS="$RSS_LANGS $l"; done
{
echo; echo "## Tamanho do binário (bytes, programa vazio) e memória máxima (MB)"; echo
printf '| Linguagem | Binário vazio |'; for b in $BENCHES; do printf ' RSS %s |' $b; done; echo
printf '|---|---|'; for b in $BENCHES; do printf -- '---|'; done; echo
} >> "$RT"
JRSS=""; JSZ=""
for l in $RSS_LANGS; do
  if [ $l = python ]; then sz="n/a (interpretador)"; jsz=null
  else sz=$(stat -c %s "$(bin_of $l empty)" 2>/dev/null); jsz=$(jnum "$sz"); [ -n "$sz" ] || sz="n/d"; fi
  row="| ${LABEL[$l]} | $sz |"; jl=""
  for b in $BENCHES; do
    m=$(rss $l $b); row="$row ${m:-n/d} |"; jl="$jl\"$b\": $(jnum "$m"), "
  done
  echo "$row" >> "$RT"
  JRSS="$JRSS    \"$l\": {${jl%, }},"$'\n'; JSZ="$JSZ\"$l\": $jsz, "
done
{
echo "  \"rss_mb\": {"; printf '%s' "${JRSS%,$'\n'}"; echo; echo "  },"
echo "  \"binary_size_bytes\": {${JSZ%, }}"
echo "}"
} >> "$JT"
TEMP_END="$(temp_c)"
{
echo
echo "A linha \`empty\` da tabela de tempo é o tempo de inicialização (programa que só imprime \`ok\`)."
echo "\"memória\" = o processo estourou o limite de ${MEM_LIMIT_MB} MB; \"timeout\" = passou do limite de tempo; \"falha\" = saiu com erro sem ser por memória."
} >> "$RT"
sed -i "s|__TEMP_NOTE__|esperas térmicas nesta rodada: $WAITS; fim: ${TEMP_END:-n/d} °C|" "$RT"
cp "$RT" "$R"; cp "$JT" "$J"
[ -n "$PYTHON" ] && { $PYTHON -m json.tool "$J" >/dev/null || echo "AVISO: bench/results.json inválido"; }
cat "$R"
