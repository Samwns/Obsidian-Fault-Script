# OFS — otimizacao do IR gerado pelo ofscc antes do clang -O2.
#
#   awk -f ir_hoist.awk app.ll > app.opt.ll
#
# O ofscc emite o `alloca` de cada `forge` no ponto da declaracao. Dentro de um
# loop isso vira alocacao dinamica de pilha, e o gerador cerca cada volta com
# llvm.stacksave/stackrestore para a pilha nao crescer. O mem2reg do LLVM so
# promove para registrador os alloca do bloco de entrada: as variaveis de
# dentro dos loops ficavam na memoria, e cada volta pagava save/restore.
#
# Esta passada, funcao por funcao:
#   - move todo `%x = alloca T, align N` (tamanho fixo) para o inicio do bloco
#     de entrada. O valor inicial continua sendo gravado no ponto original
#     (o `store` nao muda), entao cada volta ainda reinicia a variavel;
#   - remove os llvm.stacksave/stackrestore dos loops (%loop_stk*), que sem
#     alloca no corpo nao tem mais o que liberar;
#   - com OFS_IR_KEEP_LAA_GUARD vazio, remove a barreira `asm sideeffect ""`
#     que o gerador poe em cada corpo de loop para contornar um crash do
#     LLVM 14 (LoopAccessAnalysis com opaque pointers). O clang do NDK e
#     bem mais novo; em hosts com LLVM 14 defina OFS_IR_KEEP_LAA_GUARD=1.
# Alloca de tamanho variavel (`alloca T, i64 %n`) fica onde esta, e entao os
# save/restore da funcao sao mantidos.

function flush_fn(   i, ins, dyn) {
    dyn = 0
    for (i = 1; i <= n; i++) {
        if (buf[i] ~ /^  %[^ ]+ = alloca / && buf[i] !~ /^  %[^ ]+ = alloca [^,]+, align [0-9]+$/) { dyn = 1 }
    }
    # ponto de insercao: depois do rotulo inicial (ou da linha do define)
    ins = 1
    if (n >= 2 && buf[2] ~ /^[A-Za-z0-9_.$-]+:/) { ins = 2 }
    for (i = 1; i <= n; i++) {
        if (i > ins && buf[i] ~ /^  %[^ ]+ = alloca [^,]+, align [0-9]+$/) { continue }
        if (!dyn && buf[i] ~ /^  %loop_stk[0-9]+ = call ptr @llvm\.stacksave\(\)$/) { continue }
        if (!dyn && buf[i] ~ /^  call void @llvm\.stackrestore\(ptr %loop_stk[0-9]+\)$/) { continue }
        if (!keep_guard && buf[i] == "  call void asm sideeffect \"\", \"\"() inaccessiblememonly nounwind") { continue }
        print buf[i]
        if (i == ins) {
            for (j = ins + 1; j <= n; j++) {
                if (buf[j] ~ /^  %[^ ]+ = alloca [^,]+, align [0-9]+$/) { print buf[j] }
            }
        }
    }
    n = 0
}

BEGIN { infn = 0; n = 0; keep_guard = (ENVIRON["OFS_IR_KEEP_LAA_GUARD"] != "") }

{
    if (!infn) {
        if ($0 ~ /^define .*\{$/) { infn = 1; n = 0; buf[++n] = $0; next }
        print
        next
    }
    buf[++n] = $0
    if ($0 == "}") { flush_fn(); infn = 0 }
}

END { if (infn) { for (i = 1; i <= n; i++) print buf[i] } }
