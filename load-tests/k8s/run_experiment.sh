#!/bin/bash
# Uso: ./run_experiment.sh <grupo> <config>     ex.: ./run_experiment.sh cpu-hpa hpa-cpu-bound-cpu-50
# Grupos, cargas e recursos iniciais: experiments.conf. Roda do NOTEBOOK; o gerador de carga roda NA VM.
# Saida: results/<app>/<hpa|vpa>/<config>/ (run.log, status, resumo.csv, grafico.png, ...)
set -Eeuo pipefail
HERE=$(cd "$(dirname "$0")" && pwd); . "$HERE/experiments.conf"
G=${1:?uso: $0 <grupo> <config>}; CFG=${2:?uso: $0 <grupo> <config>}
group "$G"
case " $CONFIGS " in *" $CFG "*) ;; *) echo "config invalida para $G: $CFG (use: $CONFIGS)"; exit 1;; esac
POL=""; [ "$CFG" = baseline ] || POL=$HERE/../../k8s/$MECH/$APP/$CFG.yaml
[ -z "$POL" ] || [ -f "$POL" ] || { echo "manifest nao encontrado: $POL"; exit 1; }
[ -f "$HERE/vm.env" ] && . "$HERE/vm.env"
: "${VM_HOST:?copie vm.env.example para vm.env e preencha}" "${VM_KEY:?defina VM_KEY em vm.env}"
SSH="ssh -p ${VM_PORT:-22} -i $VM_KEY -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=10 -o ServerAliveInterval=10 -o ServerAliveCountMax=3 ${VM_USER:-ubuntu}@$VM_HOST"
D=$APP-bound; LGAPP=${APP/memory/mem}
declare -A PORT=([cpu]=30001 [io]=30002 [memory]=30003); PORT=${PORT[$APP]}
MANIFEST="~/Infrastructure-provisioning-and-operation-Resources-bound/k8s/$D.yaml"

# o reset apagaria HPA/VPA e reiniciaria pods no meio de outro teste
$SSH '! pgrep -f "[l]oadgen.py|[c]al/calibrate.sh" >/dev/null' || { echo "ERRO: VM inacessivel ou ja ha um teste rodando nela"; exit 1; }

REL=$APP/$MECH/$CFG; OUT=$HERE/$ROOT/$REL
# nunca sobrescreve: a execucao anterior vai para results/_old/
[ ! -e "$OUT" ] || { mkdir -p "$HERE/results/_old/$APP/$MECH"; mv "$OUT" "$HERE/results/_old/$REL-$(date +%Y%m%d-%H%M%S)"; }
mkdir -p "$OUT"
exec > >(tee -i -a "$OUT/run.log") 2>&1
log(){ echo "$(date '+%T') [$REL] $*"; }

# failureThreshold alto: saturado, o /health estoura o prazo e o unico pod sairia do Service (3 = padrao do k8s)
probe(){ echo "kubectl patch deploy/$D -p '{\"spec\":{\"template\":{\"spec\":{\"containers\":[{\"name\":\"$D\",\"readinessProbe\":{\"failureThreshold\":$1}}]}}}}' >/dev/null"; }
rollout(){ $SSH "kubectl rollout restart deploy/$D >/dev/null && kubectl rollout status deploy/$D --timeout=180s"; }
rmfiles(){ [ $APP != io ] || $SSH "kubectl exec deploy/$D -- find /data/io-bound/storage -type f -delete"; }
# espera sobrar 1 pod e ele responder 3x seguidas (logo apos um restart o NodePort ainda falha)
wait_app(){ local ok=0 dl=$((SECONDS + 240))
  while [ $ok -lt 3 ]; do
    if $SSH "[ \$(kubectl get pods -l app=$D --no-headers | wc -l) = 1 ] && curl -sf -m5 localhost:$PORT/health >/dev/null" 2>/dev/null; then ok=$((ok+1)); else ok=0; fi
    [ $SECONDS -lt $dl ] || { log "ERRO: $D nao responde"; return 1; }
    sleep 3
  done; }
COL=""
start_col(){ # $1 = arquivo; reconecta se o ssh cair
  ( while true; do $SSH "bash /tmp/collect.sh 5 $D $KEEP" >> "$1" 2>> "$OUT/collect.err" || true; echo "$(date +%T) coleta caiu, reconectando" >> "$OUT/collect.err"; sleep 2; done ) &
  COL=$!; }
stop_col(){ [ -z "$COL" ] || { pkill -P $COL 2>/dev/null || true; kill $COL 2>/dev/null || true; wait $COL 2>/dev/null || true; COL=""; }
  $SSH 'pkill -f "[c]ollect.sh"' >/dev/null 2>&1 || true; }
# gerador na VM, em background + polling (sobrevive a queda do ssh). Uso: run_lg STAGES prefixo
run_lg(){ local st=$1 out=$2 n=1 new tot
  tot=$(echo "$st" | tr ',' '\n' | awk -F: '{s+=$2} END{print int(s)}')
  $SSH "rm -f /tmp/lg.done /tmp/lg.csv /tmp/lg.csv.t0; setsid nohup bash -c \"nice -n 10 python3 -u /tmp/loadgen.py --app $LGAPP --port $PORT --stages '$st' --out /tmp/lg.csv $LG; touch /tmp/lg.done\" > /tmp/lg.log 2>&1 < /dev/null &"
  local dl=$((SECONDS + tot + 600))
  until $SSH 'test -f /tmp/lg.done' 2>/dev/null; do
    [ $SECONDS -le $dl ] || { echo "ERRO: gerador de carga nao terminou"; return 1; }
    sleep 10; new=$($SSH "tail -n +$n /tmp/lg.log" 2>/dev/null) || true
    [ -z "$new" ] || { echo "$new"; n=$((n + $(echo "$new" | wc -l))); }
  done
  $SSH 'cat /tmp/lg.csv' > "${out}requests.csv"
  $SSH 'cat /tmp/lg.csv.t0' > "${out}t0.txt"
}
cleanup(){ local rc=$?
  trap '' INT TERM
  stop_col
  { $SSH 'pkill -f "[l]oadgen.py"; kubectl delete hpa,vpa --all'
    rmfiles
    $SSH "kubectl apply -f $MANIFEST && $(probe 3) && kubectl scale deploy/$D --replicas=1" && rollout && wait_app
  } >> "$OUT/cleanup.log" 2>&1 || log "AVISO: restauracao falhou (ver cleanup.log); confira HPA/VPA e o deploy $D"
  [ $rc = 0 ] || { echo FAIL > "$OUT/status"; log "FALHOU (exit $rc)"; }; }
trap 'log "ERRO na linha $LINENO: $BASH_COMMAND"' ERR
trap cleanup EXIT
trap 'exit 130' INT TERM
echo RUNNING > "$OUT/status"
echo "$STAGES" > "$OUT/stages.txt"
printf 'grupo=%s config=%s req=%s lim=%s aprendizado=%s keep=%s loadgen="%s"\n' $G $CFG "${REQ:--}" "${LIM:--}" "${LEARN:--}" $KEEP "$LG" > "$OUT/meta.txt"
$SSH 'cat > /tmp/loadgen.py' < "$HERE/loadgen.py"
$SSH 'cat > /tmp/collect.sh' < "$HERE/collect.sh"

log "reset: sem HPA/VPA, 1 replica, $D pelo manifest, probe relaxada${REQ:+, inicio $REQ / limit $LIM}"
$SSH "kubectl delete hpa,vpa --all >/dev/null 2>&1 || true; kubectl scale deploy --all --replicas=1 >/dev/null && kubectl apply -f $MANIFEST >/dev/null && $(probe 1000)"
[ -z "$REQ" ] || $SSH "kubectl set resources deploy/$D --requests=$REQ --limits=$LIM"
rollout; wait_app; rmfiles

if [ -n "$POL" ]; then
  if [ $MECH = vpa ]; then
    log "zerando o historico do VPA (checkpoints + recommender)"
    $SSH "kubectl delete verticalpodautoscalercheckpoints --all && kubectl -n kube-system rollout restart deploy/vpa-recommender && kubectl -n kube-system rollout status deploy/vpa-recommender --timeout=120s"
  fi
  $SSH 'cat > /tmp/policy.yaml' < "$POL"; $SSH 'kubectl apply -f /tmp/policy.yaml'; cp "$POL" "$OUT/policy.yaml"
  if [ $MECH = vpa ]; then
    log "aprendizado do VPA: $LEARN (nao entra nos resultados)"
    start_col "$OUT/learn_cluster.log"
    run_lg "$LEARN" "$OUT/learn_"
    stop_col
    $SSH 'kubectl describe vpa; kubectl get pods -o wide' > "$OUT/learn_state.txt" 2>&1 || true
    REC=$($SSH "kubectl get vpa -o jsonpath='{.items[0].status.recommendation.containerRecommendations[0].target}'" || true)
    [ -n "$REC" ] || { log "ERRO: o VPA nao gerou recomendacao"; exit 1; }
    log "recomendacao: $REC; reiniciando $D"
    rollout; wait_app; rmfiles
  fi
fi
log "recursos do pod: $($SSH "kubectl get pods -l app=$D -o jsonpath='{.items[0].spec.containers[0].resources}'")"

log "carga $STAGES"
start_col "$OUT/cluster.log"
sleep 10
run_lg "$STAGES" "$OUT/"
stop_col

$SSH "kubectl get hpa,vpa; kubectl describe hpa; kubectl describe vpa; kubectl get events --sort-by=.lastTimestamp | tail -n 60; kubectl get pods -o wide" > "$OUT/final_state.txt" 2>&1 || true
{ echo "fim=$(date '+%F %T %Z')"
  awk -F'|' '$2=="node"{n++; if($3+0>m)m=$3+0; c+=$4; if($5+0>l)l=$5+0} END{if(n) printf "steal_max=%d%% cpu_media=%.0f%% load1_max=%s\n", m, c/n, l}' "$OUT/cluster.log"
} >> "$OUT/meta.txt"
grep -q '|cg|' "$OUT/cluster.log" || log "AVISO: sem dados de cgroup no cluster.log (throttling ficara vazio)"
grep -q '|top|' "$OUT/cluster.log" || log "AVISO: sem CPU/memoria no cluster.log (metrics-server?)"
python3 "$HERE/plot.py" "$OUT"
echo OK > "$OUT/status"; log "FIM OK -> $OUT"
