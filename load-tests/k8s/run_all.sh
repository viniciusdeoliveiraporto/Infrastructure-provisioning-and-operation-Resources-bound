#!/bin/bash
# Uso: ./run_all.sh [grupo ...]   (sem argumentos = todos, na ordem do DESENHO.md). Segue apos falha.
# Imprime uma linha por execucao; o detalhe fica no run.log de cada uma.
cd "$(dirname "$0")"; . ./experiments.conf
trap 'echo interrompido; exit 130' INT TERM
fail=0
for g in ${*:-$ALL}; do
  group "$g" || exit 1
  for c in $CONFIGS; do
    out=$ROOT/$APP/$MECH/$c; t=$SECONDS
    echo "$(date +%T) $g $c ... (acompanhe: tail -f $out/run.log)"
    if msg=$(./run_experiment.sh "$g" "$c" 2>&1); then
      st=OK; info=$(awk -F, '$1=="pico_estavel"{print "pico estavel: concluidas="$5"/s erros="$6" p95="$9"ms"}' "$out/resumo.csv")
    else st=FAIL; fail=$((fail+1)); info=$(echo "$msg" | grep -m1 -E 'ERRO|invalid' || echo "$msg" | tail -n1); fi
    echo "$(date +%T) $g $c $st $(( (SECONDS-t)/60 ))min $info"
  done
  group "$g"; python3 compare.py "$ROOT/$APP/$MECH" >/dev/null || echo "AVISO: compare.py falhou em $ROOT/$APP/$MECH"
done
echo "falhas: $fail"; [ $fail = 0 ]
