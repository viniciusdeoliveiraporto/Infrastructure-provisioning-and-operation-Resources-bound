#!/bin/bash
# Variante justa do VPA: carga media com a politica ativa (aprendizado, nao medido) -> reinicia a app com a
# recomendacao -> mede com os mesmos estagios dos demais. 6 politicas, ~18 min cada com VPA_LEARN_SECS=300.
# Uso: ./run_vpa_learn.sh [cpu|io|mem ...]   Resultados em results/<app>/<politica>-aprendizado/
cd "$(dirname "$0")"; K=../../k8s; mkdir -p results; PROG=results/progress.log
APPS=${*:-cpu io mem}; declare -A DIR=([cpu]=cpu [io]=io [mem]=memory); FAILS=()
for a in $APPS; do for p in $K/vpa/${DIR[$a]}/*.yaml; do
  echo "$(date '+%F %T') [matriz-vpa] $a ${p##*/} (com aprendizado)" | tee -a "$PROG"
  VPA_LEARN=1 ./run_experiment.sh $a "$p" || FAILS+=("$a ${p##*/}")
done; done
python3 compare.py > results/comparativo.txt 2>results/comparativo.err
echo "$(date '+%F %T') [matriz-vpa] FIM. Falhas: ${FAILS[*]:-nenhuma}" | tee -a "$PROG"
