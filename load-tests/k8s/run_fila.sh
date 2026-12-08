#!/bin/bash
# Fila final: B1 refaz falha, B2 VPA com aprendizado, B3 repeticoes (TAG=r2), C picos (TAG=pico). ~6 h. Progresso: results/progress.log
cd "$(dirname "$0")"; K=../../k8s; PROG=results/progress.log
run(){ ./tunnel.sh >/dev/null 2>&1; ./run_experiment.sh "$@" || { echo "$(date '+%F %T') [fila] falhou, repetindo: $*" | tee -a $PROG; ./tunnel.sh >/dev/null 2>&1; ./run_experiment.sh "$@" || echo "$(date '+%F %T') [fila] FALHA FINAL: $*" | tee -a $PROG; }; }
echo "$(date '+%F %T') [fila] INICIO" | tee -a $PROG
run cpu $K/vpa/cpu/vpa-cpu-bound-cpu-priority.yaml                       # B1
for a in cpu io mem; do for p in $K/vpa/${a/mem/memory}/*.yaml; do VPA_LEARN=1 run $a $p; done; done   # B2
export TAG=r2                                                              # B3
run cpu baseline; run cpu $K/hpa/cpu/hpa-cpu-bound-60.yaml
run io baseline;  run io $K/hpa/io/hpa-io-bound-cpu-60.yaml
run mem baseline; run mem $K/hpa/memory/hpa-memory-bound-60.yaml
export TAG=pico                                                            # C
declare -A SP=([cpu]=1:60,6:240,0.2:120 [io]=10:60,60:240,1:120 [mem]=20:60,90:240,5:120)
declare -A H=([cpu]=hpa/cpu/hpa-cpu-bound-60 [io]=hpa/io/hpa-io-bound-cpu-60 [mem]=hpa/memory/hpa-memory-bound-60)
declare -A V=([cpu]=vpa/cpu/vpa-cpu-bound-cpu-priority [io]=vpa/io/vpa-io-bound-cpu-memory-balanced [mem]=vpa/memory/vpa-memory-bound-cpu-memory-balanced)
for a in cpu io mem; do run $a baseline ${SP[$a]}; run $a $K/${H[$a]}.yaml ${SP[$a]}; VPA_LEARN=1 run $a $K/${V[$a]}.yaml ${SP[$a]}; done
python3 compare.py > results/comparativo.txt 2>results/comparativo.err
echo "$(date '+%F %T') [fila] FIM" | tee -a $PROG
