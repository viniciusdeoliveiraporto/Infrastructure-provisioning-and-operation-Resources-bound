#!/bin/bash
# Matriz completa: por app = baseline + 2 HPA + 2 VPA (15 execucoes, ~12 min cada). Rode com o tunel ativo.
# Nao para na primeira falha: registra e segue. Progresso: results/progress.log (use ./status.sh).
# Uso: ./run_all.sh [cpu|io|mem ...]   (sem argumentos = as 3 apps)
cd "$(dirname "$0")"; K=../../k8s; mkdir -p results; PROG=results/progress.log
APPS=${*:-cpu io mem}
declare -A POLS=([cpu]="$K/hpa/cpu/*.yaml $K/vpa/cpu/*.yaml" [io]="$K/hpa/io/*.yaml $K/vpa/io/*.yaml" [mem]="$K/hpa/memory/*.yaml $K/vpa/memory/*.yaml")
RUNS=(); for a in $APPS; do RUNS+=("$a baseline"); for p in ${POLS[$a]}; do RUNS+=("$a $p"); done; done
N=${#RUNS[@]}; i=0; FAILS=(); T0=$(date +%s)
log(){ echo "$(date '+%F %T') [matriz] $*" | tee -a "$PROG"; }
log "INICIO: $N execucoes ($APPS). Acompanhe com ./status.sh ou: tail -f load-tests/k8s/$PROG"
for r in "${RUNS[@]}"; do
  i=$((i+1)); set -- $r; el=$(( $(date +%s) - T0 ))
  eta=$(( i > 1 ? el / (i-1) * (N-i+1) : N * 780 ))
  log "[$i/$N] $1 ${2##*/}  | decorrido $((el/60)) min | ETA restante ~$((eta/60)) min | falhas ate agora: ${#FAILS[@]}"
  ./tunnel.sh >/dev/null 2>&1 || log "AVISO: tunel nao pode ser refeito"
  if ! ./run_experiment.sh "$@" && { log "[$i/$N] falhou; repetindo 1x"; ./tunnel.sh >/dev/null 2>&1; ! ./run_experiment.sh "$@"; }; then FAILS+=("$1 ${2##*/}"); log "[$i/$N] FALHOU: $1 ${2##*/} (segue para a proxima)"; fi
done
log "gerando graficos e comparativo"
python3 compare.py > results/comparativo.txt 2>results/comparativo.err && log "ok: results/comparativo.md e comparativo_<app>_p95.png" || log "AVISO: compare.py falhou (ver results/comparativo.err)"
log "FIM em $(( ($(date +%s) - T0) / 60 )) min. OK=$((N - ${#FAILS[@]}))/$N. Falhas: ${FAILS[*]:-nenhuma}"
[ ${#FAILS[@]} -eq 0 ]
