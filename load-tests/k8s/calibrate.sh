#!/bin/bash
# Calibracao de capacidade de UMA replica (sem HPA/VPA): degraus de taxa fixa + metricas do cgroup v2 do container.
# Uso (do notebook): ./calibrate.sh <cpu|io|mem> [taxas_rps, ex.: 1,2,3,4,5]
# Variaveis opcionais:
#   LIM_CPU LIM_MEM REQ_CPU REQ_MEM  sobrescrevem os recursos (o manifest e restaurado no fim)
#   IO_KB MEM_KB MEM_KEYS PUT_PCT NUMBER WORKERS  parametros do loadgen.py
#   STEP=90 WARMUP=30 (s)   TAG=nome da pasta de saida
# Saida: results/_calib/<app>/<TAG>/ (calib.csv, tabela.txt, dados brutos por degrau).
# A parte --vm roda NA VM em background: sobrevive a queda do ssh e restaura o manifest sozinha.
set -euo pipefail
declare -A DEP=([cpu]=cpu-bound [io]=io-bound [mem]=memory-bound)
declare -A PORT=([cpu]=30001 [io]=30002 [mem]=30003)
W=/tmp/cal

if [ "${1:-}" = --vm ]; then
  . $W/env; D=${DEP[$APP]}; OUT=$W/out
  MANIFEST=$HOME/Infrastructure-provisioning-and-operation-Resources-bound/k8s/$D.yaml
  echo $$ > $W/pid
  say(){ echo "$(date +%T) $*"; }
  pod(){ kubectl get pods -l app=$D --field-selector=status.phase=Running --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}'; }
  status(){ kubectl get pod "$(pod)" -o jsonpath="{.status.containerStatuses[0].$1}" 2>/dev/null || true; }
  probe(){ kubectl patch deploy/$D -p "{\"spec\":{\"template\":{\"spec\":{\"containers\":[{\"name\":\"$D\",\"readinessProbe\":{\"failureThreshold\":$1}}]}}}}" >/dev/null; }
  rmfiles(){ [ $APP != io ] || kubectl exec "$(pod)" -- sh -c 'rm -f /data/io-bound/storage/*'; }
  # lido no no do minikube (a imagem do mem e FROM scratch, e o exec gastaria CPU do proprio pod)
  snap(){ local cid; cid=$(status containerID); cid=${cid##*/}
    { echo "cid $cid"; echo "vm $(head -n1 /proc/stat)"
      [ -z "$cid" ] || minikube ssh -- "d=\$(find /sys/fs/cgroup -type d -name '*$cid*' | head -n1); [ -n \"\$d\" ] || exit 0; cd \$d; echo ts \$(date +%s.%N); for f in cpu.max cpu.stat memory.max memory.current memory.peak memory.events memory.stat cpu.pressure memory.pressure io.pressure io.stat; do [ -r \$f ] && sed \"s/^/\$f /\" \$f; done" </dev/null | tr -d '\r'
    } > "$1" || say "AVISO: falha ao ler o cgroup ($1)"; }
  restore(){ trap '' INT TERM
    say "restaurando o manifest de $D"
    rmfiles || true
    { kubectl apply -f "$MANIFEST" && probe 3 && kubectl rollout restart deploy/$D && kubectl rollout status deploy/$D --timeout=180s; } || say "AVISO: restauracao falhou; confira: kubectl get deploy $D -o yaml"
    touch $W/done; }
  trap restore EXIT; trap 'exit 130' INT TERM

  say "reset: sem HPA/VPA, 1 replica, $D pelo manifest"
  kubectl delete hpa,vpa --all >/dev/null 2>&1 || true
  kubectl scale deploy --all --replicas=1 >/dev/null
  kubectl apply -f "$MANIFEST" >/dev/null
  probe 1000   # saturado, o /health estoura o prazo e o unico pod sairia do Service
  lim=""; req=""
  [ -n "$LIM_CPU" ] && lim="cpu=$LIM_CPU"; [ -n "$LIM_MEM" ] && lim="$lim${lim:+,}memory=$LIM_MEM"
  [ -n "$REQ_CPU" ] && req="cpu=$REQ_CPU"; [ -n "$REQ_MEM" ] && req="$req${req:+,}memory=$REQ_MEM"
  [ -z "$lim$req" ] || kubectl set resources deploy/$D ${lim:+--limits=$lim} ${req:+--requests=$req}
  kubectl rollout restart deploy/$D >/dev/null; kubectl rollout status deploy/$D --timeout=180s
  rmfiles

  EXTRA=""
  [ $APP = cpu ] && EXTRA="--number $NUMBER"
  [ $APP = io ] && EXTRA="--size-kb $IO_KB"
  [ $APP = mem ] && EXTRA="--size-kb $MEM_KB --keys $MEM_KEYS --put-pct $PUT_PCT"
  i=0
  for r in ${RATES//,/ }; do
    i=$((i+1)); P=$OUT/step_$i
    kubectl wait --for=condition=Ready "pod/$(pod)" --timeout=180s >/dev/null || say "AVISO: pod nao esta Ready"
    if [ $APP = io ]; then   # ~metade das requisicoes grava um arquivo; nao encher o disco do no
      free=$(kubectl exec "$(pod)" -- df -Pk /data/io-bound/storage | awk 'END{print $4}')
      awk -v r=$r -v s=$STEP -v k=$IO_KB -v f=$free 'BEGIN{exit !(r*s*k*0.5 < f*0.5)}' || { say "ERRO: degrau $r rps x $IO_KB KB usaria mais de metade do disco livre (${free} KB)"; exit 1; }
    fi
    say "degrau $i: $r rps por ${STEP}s (aquecimento ${WARMUP}s)"
    r0=$(status restartCount)
    nice -n 10 python3 -u $W/loadgen.py --app $APP --port ${PORT[$APP]} --stages "$r:$STEP" --workers $WORKERS --out $P.csv $EXTRA > $P.log 2>&1 &
    LG=$!
    sleep $WARMUP; snap $P.before
    sleep $((STEP - WARMUP)); snap $P.after
    wait $LG || { say "ERRO: loadgen falhou"; tail -n 5 $P.log; exit 1; }
    r1=$(status restartCount); reason=""
    [ "${r1:-0}" = "${r0:-0}" ] || reason=$(status lastState.terminated.reason)
    printf 'rps %s\nstep %s\nwarmup %s\nrestarts %s\nreason %s\n' $r $STEP $WARMUP $(( ${r1:-0} - ${r0:-0} )) "$reason" > $P.meta
    say "  $(tail -n1 $P.log) restarts=$(( ${r1:-0} - ${r0:-0} )) $reason"
    rmfiles || say "AVISO: nao consegui apagar os arquivos"
  done
  say "degraus concluidos"; touch $OUT/ok
  exit 0
fi

APP=${1:?uso: $0 <cpu|io|mem> [taxas]}
case $APP in
  cpu) RATES=${2:-1,2,3,4,5};;
  io)  RATES=${2:-20,40,80,120,160};;
  mem) RATES=${2:-50,100,200,300,400};;
  *) echo "app invalida: $APP"; exit 1;;
esac
STEP=${STEP:-90}; WARMUP=${WARMUP:-30}
[ "$WARMUP" -lt "$STEP" ] || { echo "WARMUP precisa ser menor que STEP"; exit 1; }
LIM_CPU=${LIM_CPU:-}; LIM_MEM=${LIM_MEM:-}
REQ_CPU=${REQ_CPU:-$LIM_CPU}; REQ_MEM=${REQ_MEM:-$LIM_MEM}   # request acima do limit e rejeitado pelo k8s
IO_KB=${IO_KB:-128}; MEM_KB=${MEM_KB:-64}; MEM_KEYS=${MEM_KEYS:-2800}; PUT_PCT=${PUT_PCT:-30}
NUMBER=${NUMBER:-999999999989}; WORKERS=${WORKERS:-64}

HERE=$(cd "$(dirname "$0")" && pwd)
[ -f "$HERE/vm.env" ] && . "$HERE/vm.env"
: "${VM_HOST:?copie vm.env.example para vm.env e preencha}" "${VM_KEY:?defina VM_KEY em vm.env}"
SSH="ssh -p ${VM_PORT:-22} -i $VM_KEY -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=10 ${VM_USER:-ubuntu}@$VM_HOST"
OUT=$HERE/results/_calib/$APP/${TAG:-$(date +%Y%m%d-%H%M%S)}
[ ! -e "$OUT" ] || { echo "ja existe: $OUT (use outro TAG)"; exit 1; }

# o reset apagaria HPA/VPA e reiniciaria pods no meio de outro teste
$SSH '! pgrep -f "[l]oadgen.py|[c]al/calibrate.sh" >/dev/null' || { echo "ERRO: VM inacessivel ou ja ha um teste rodando nela"; exit 1; }
$SSH "rm -rf $W; mkdir -p $W/out"
$SSH "cat > $W/loadgen.py" < "$HERE/loadgen.py"
$SSH "cat > $W/calibrate.sh" < "$HERE/calibrate.sh"
for v in APP RATES STEP WARMUP LIM_CPU LIM_MEM REQ_CPU REQ_MEM IO_KB MEM_KB MEM_KEYS PUT_PCT NUMBER WORKERS; do
  printf '%s=%q\n' $v "${!v}"
done | $SSH "cat > $W/env"
mkdir -p "$OUT"; $SSH "cat $W/env" > "$OUT/params.txt"

stop(){ echo "interrompido: parando na VM e restaurando o manifest"; $SSH "kill -TERM -- -\$(cat $W/pid); until test -f $W/done; do sleep 5; done; tail -n 4 $W/log" || echo "AVISO: confira na VM $W/log"; exit 130; }
trap stop INT TERM
$SSH "setsid nohup bash $W/calibrate.sh --vm > $W/log 2>&1 < /dev/null &"
n=1; dl=$((SECONDS + $(echo $RATES | tr ',' '\n' | wc -l) * (STEP + 240) + 600))
until $SSH "test -f $W/done" 2>/dev/null; do
  [ $SECONDS -lt $dl ] || { echo "ERRO: prazo estourado"; stop; }
  sleep 10
  new=$($SSH "tail -n +$n $W/log" 2>/dev/null) || true
  [ -z "$new" ] || { echo "$new"; n=$((n + $(echo "$new" | wc -l))); }
done
$SSH "tail -n +$n $W/log" || true
$SSH "cat $W/log" > "$OUT/run.log"
$SSH "tar -C $W/out -cf - ." | tar -xf - -C "$OUT"
python3 "$HERE/calibrate_summary.py" "$OUT" | tee "$OUT/tabela.txt"
[ -f "$OUT/ok" ] || { echo "AVISO: calibracao INCOMPLETA (ver $OUT/run.log)"; exit 1; }
echo "-> $OUT"
