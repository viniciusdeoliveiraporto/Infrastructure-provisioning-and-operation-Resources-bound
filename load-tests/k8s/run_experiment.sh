#!/bin/bash
# Uso: ./run_experiment.sh <cpu|io|mem> <baseline|caminho/do/manifest.yaml> [stages]
# Roda do NOTEBOOK. O gerador de carga roda NA VM (LG_ON_VM=1, padrao): o caminho VM->notebook limita o download a ~2 MB/s e
# distorce o io. LG_ON_VM=0 volta ao gerador no notebook e exige o tunel ssh -L 30001/30002/30003 -> VM (ver ROTEIRO.md).
# Um mecanismo por vez: limpa HPA/VPA, reinicia a app, aplica a politica, mede, limpa.
# SUB=1 (so cpu): deployment comeca sub-provisionado (request 100m / limit 200m); usar com os VPAs de k8s/vpa/cpu/sub/.
# Logs: results/<app>/<config>/run.log (tudo), results/progress.log (1 linha por evento), <dir>/status (RUNNING|OK|FAIL).
set -Eeuo pipefail
APP=$1; POL=$2; STAGES=${3:-}
HERE=$(cd "$(dirname "$0")" && pwd)
[ -f "$HERE/vm.env" ] && . "$HERE/vm.env"
: "${VM_HOST:?copie vm.env.example para vm.env e preencha}" "${VM_KEY:?defina VM_KEY em vm.env}"
VM_PORT=${VM_PORT:-22}; VM_USER=${VM_USER:-ubuntu}
SSHO="-p $VM_PORT -i $VM_KEY -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=10"
SSH="ssh $SSHO $VM_USER@$VM_HOST"
declare -A DEP=([cpu]=cpu-bound [io]=io-bound [mem]=memory-bound)
declare -A PORT=([cpu]=30001 [io]=30002 [mem]=30003)
D=${DEP[$APP]}; NAME=$( [ "$POL" = baseline ] && echo baseline || basename "$POL" .yaml )
SUB=${SUB:-0}
if [ "$SUB" = 1 ]; then
  [ "$APP" = cpu ] || { echo "SUB=1 so vale para cpu"; exit 1; }
  [[ "$NAME" == *-sub ]] || NAME="$NAME-sub"   # nao sobrescreve os resultados normais
  # 2 rps ja satura 200m e termina com limit > 1 core; 3 rps acumularia fila alem do prazo do run_lg
  VPA_LEARN_STAGES=${VPA_LEARN_STAGES:-2:${VPA_LEARN_SECS:-600}}
  STAGES=${STAGES:-0.5:90,1.5:150,3:150,0.2:240}   # 200m sustenta ~0.7 rps; 1 core ~3.5 rps
fi
# saturado, o /health estoura 1 s e o unico pod sairia do Service; failureThreshold alto evita (3 = padrao do k8s)
probe(){ echo "kubectl patch deploy/$D -p '{\"spec\":{\"template\":{\"spec\":{\"containers\":[{\"name\":\"$D\",\"readinessProbe\":{\"failureThreshold\":$1}}]}}}}'"; }
[ "${VPA_LEARN:-0}" = 1 ] && [[ "$POL" == *vpa* ]] && NAME="$NAME-aprendizado"
NAME="$NAME${TAG:+-$TAG}"   # TAG=r2 (repeticao), TAG=pico, ...
OUT=$HERE/results/$APP/$NAME; mkdir -p "$OUT"; PROG=$HERE/results/progress.log
exec > >(tee -a "$OUT/run.log") 2>&1            # tudo que o script e os comandos imprimem vai para run.log
log(){ local m; m="$(date '+%F %T') [$APP/$NAME] $*"; echo "$m"; echo "$m" >> "$PROG"; }
COL=""; WCH=""; LG_VM=${LG_ON_VM:-1}
# Gerador de carga: na VM (nice, em background + polling, sobrevive a queda do ssh) ou no notebook. Uso: run_lg STAGES OUT.csv [args extras]
run_lg(){ local st=$1 out=$2 n=1 new tot; shift 2
  if [ "$LG_VM" != 1 ]; then python3 -u "$HERE/loadgen.py" --app $APP --port ${PORT[$APP]} --stages "$st" --out "$out" "$@"; return; fi
  tot=$(echo "$st" | tr ',' '\n' | awk -F: '{s+=$2} END{print s}')
  $SSH 'cat > /tmp/loadgen.py' < "$HERE/loadgen.py"
  $SSH "rm -f /tmp/lg.done /tmp/lg.csv; setsid nohup bash -c \"nice -n 10 python3 -u /tmp/loadgen.py --app $APP --port ${PORT[$APP]} --stages '$st' --out /tmp/lg.csv $*; touch /tmp/lg.done\" > /tmp/lg.log 2>&1 < /dev/null &"
  local dl=$((SECONDS + tot + 900))
  until $SSH 'test -f /tmp/lg.done' 2>/dev/null; do
    [ $SECONDS -gt $dl ] && { echo "ERRO: gerador de carga na VM nao terminou em $((tot+900))s"; return 1; }
    sleep 10; new=$($SSH "tail -n +$n /tmp/lg.log" 2>/dev/null) || true
    [ -n "$new" ] && { echo "$new"; n=$((n + $(echo "$new" | wc -l))); }
  done
  $SSH "tail -n +$n /tmp/lg.log" 2>/dev/null || true
  $SSH 'cat /tmp/lg.csv' > "$out"
}
cleanup(){ local rc=$?
  [ -n "$WCH" ] && kill $WCH 2>/dev/null; [ -n "$COL" ] && { pkill -P $COL 2>/dev/null; kill $COL 2>/dev/null; }
  # [c]ollect: o padrao nao casa com a propria linha de comando do shell remoto (antes o pkill matava o shell e o delete nunca rodava)
  $SSH 'pkill -f "[c]ollect.sh"; pkill -f "[l]oadgen.py"; kubectl delete hpa,vpa --all' >> "$OUT/cleanup.log" 2>&1 || log "AVISO: cleanup remoto falhou (ver cleanup.log); HPA/VPA podem ter sobrado"
  # volta ao manifest; o pod novo tambem descarta a fila que sobrou no antigo (derrubaria o /health do proximo teste)
  [ "$SUB" = 1 ] && { $SSH "kubectl apply -f ~/Infrastructure-provisioning-and-operation-Resources-bound/k8s/$D.yaml && $(probe 3) && kubectl rollout status deploy/$D --timeout=180s" >> "$OUT/cleanup.log" 2>&1 || log "AVISO: $D pode ter ficado sub-provisionado (ver cleanup.log)"; }
  if [ $rc -ne 0 ]; then echo FAIL > "$OUT/status"; log "FALHOU (exit $rc). Log completo: $OUT/run.log"; fi; }
trap 'log "ERRO na linha $LINENO: $BASH_COMMAND"' ERR
trap cleanup EXIT
trap 'log "interrompido pelo usuario"; exit 130' INT TERM
echo RUNNING > "$OUT/status"

# stages padrao (rps:segundos): baixa, media, alta, cooldown
if [ -z "$STAGES" ]; then case $APP in
  cpu) STAGES=1:90,3:150,6:150,0.2:240;;
  io)  STAGES=10:90,30:150,60:150,1:240;;
  mem) STAGES=20:90,50:150,90:150,5:240;; esac; fi
TOTAL=$(echo "$STAGES" | tr ',' '\n' | awk -F: '{s+=$2} END{print s}')

log "INICIO stages=$STAGES (carga ~${TOTAL}s, + ~3 min de preparo/drenagem)"
log "[1/6] verificando tunel ssh e acesso a VM"
if [ "$LG_VM" = 1 ]; then $SSH "curl -sf -m5 localhost:${PORT[$APP]}/health" >/dev/null || { log "ERRO: $D nao responde na VM"; exit 1; }
else "$HERE/tunnel.sh" >/dev/null 2>&1; curl -sf -m5 http://localhost:${PORT[$APP]}/health >/dev/null || { log "ERRO: tunel ssh fora do ar (ver ROTEIRO.md secao 1)"; exit 1; }; fi
$SSH 'kubectl get nodes --no-headers' >/dev/null || { log "ERRO: sem acesso ao cluster via ssh"; exit 1; }

log "[2/6] reset: apaga HPA/VPA, 1 replica em todas as apps, reinicia $D"
$SSH "kubectl delete hpa,vpa --all >/dev/null 2>&1 || true; kubectl scale deploy --all --replicas=1 >/dev/null; cd ~/Infrastructure-provisioning-and-operation-Resources-bound/k8s && kubectl apply -f $D.yaml >/dev/null && kubectl rollout restart deploy/$D >/dev/null && kubectl rollout status deploy/$D --timeout=120s"
[ "$APP" = io ] && $SSH "kubectl exec deploy/$D -- sh -c 'rm -f /data/io-bound/storage/*'" && log "      arquivos do PVC removidos"
if [ "$SUB" = 1 ]; then
  log "      SUB=1: request cpu=100m, limit cpu=200m"
  $SSH "kubectl set resources deploy/$D --requests=cpu=100m --limits=cpu=200m && $(probe 1000) && kubectl rollout status deploy/$D --timeout=180s"
fi

log "[3/6] aplicando politica: ${POL##*/}"
if [ "$SUB" = 1 ] && [[ "$POL" == *vpa* ]]; then
  # o recommender guarda o historico mesmo apos apagar o VPA; sem zerar, amostras antigas seguram a recomendacao
  $SSH "kubectl delete verticalpodautoscalercheckpoints --all && kubectl -n kube-system rollout restart deploy/vpa-recommender && kubectl -n kube-system rollout status deploy/vpa-recommender --timeout=120s"
fi
if [ "$POL" != baseline ]; then
  scp -q -P $VM_PORT -i $VM_KEY -o IdentitiesOnly=yes "$POL" $VM_USER@$VM_HOST:/tmp/policy.yaml
  $SSH "kubectl apply -f /tmp/policy.yaml"; cp "$POL" "$OUT/policy.yaml"
  case "$POL" in *vpa*) log "      VPA: aguardando ${VPA_WARMUP:-0}s de aprendizado"; sleep ${VPA_WARMUP:-0};; esac
else log "      baseline: sem autoscaler"; fi

if [ "${VPA_LEARN:-0}" = 1 ] && [[ "$POL" == *vpa* ]]; then
  # Aprendizado: carga media COM a politica ativa, sem medir. O recommender acumula historico; ao fim
  # registramos a recomendacao, reiniciamos a app (estado limpo, ja com os recursos recomendados) e so entao medimos.
  declare -A LRPS=([cpu]=3 [io]=30 [mem]=50)
  LST=${VPA_LEARN_STAGES:-${LRPS[$APP]}:${VPA_LEARN_SECS:-300}}
  LEXTRA=""; [ "$APP" = mem ] && LEXTRA="--size-kb ${MEM_KB:-64} --keys ${MEM_KEYS:-2800}"; [ "$APP" = io ] && LEXTRA="--size-kb ${IO_KB:-128}"
  log "[3b] APRENDIZADO do VPA: carga $LST (nao entra nos resultados; saidas em learn_*)"
  scp -q -P $VM_PORT -i $VM_KEY -o IdentitiesOnly=yes "$HERE/collect.sh" $VM_USER@$VM_HOST:/tmp/collect.sh
  $SSH 'bash /tmp/collect.sh 5' > "$OUT/learn_cluster.log" 2>/dev/null &
  LCOL=$!
  run_lg "$LST" "$OUT/learn_requests.csv" $LEXTRA 2>&1 | sed "s/^/      [aprend] /"
  kill $LCOL 2>/dev/null || true; $SSH 'pkill -f "[c]ollect.sh"' >/dev/null 2>&1 || true
  $SSH 'kubectl describe vpa; kubectl get pods -o wide' > "$OUT/learn_state.txt" 2>&1 || true
  REC=$($SSH "kubectl get vpa -o jsonpath='{.items[0].status.recommendation.containerRecommendations[0].target}'" 2>/dev/null || true)
  log "      recomendacao do VPA apos o aprendizado: ${REC:-nenhuma}"
  log "      reiniciando $D para aplicar a recomendacao e zerar o estado"
  $SSH "kubectl rollout restart deploy/$D >/dev/null && kubectl rollout status deploy/$D --timeout=180s"
  [ "$APP" = io ] && $SSH "kubectl exec deploy/$D -- sh -c 'rm -f /data/io-bound/storage/*'" || true
  log "      requests do pod novo: $($SSH "kubectl get pods -l app=$D -o jsonpath='{range .items[*]}{.spec.containers[0].resources.requests}{\"\\n\"}{end}'" 2>/dev/null | tr '\n' ' ')"
fi

log "[4/6] iniciando coleta do cluster (cluster.log, a cada 5 s)"
scp -q -P $VM_PORT -i $VM_KEY -o IdentitiesOnly=yes "$HERE/collect.sh" $VM_USER@$VM_HOST:/tmp/collect.sh
# reconecta se o ssh da coleta cair no meio (ja perdeu o cluster.log de um teste inteiro apos ~2 min)
( while true; do $SSH -o ServerAliveInterval=10 -o ServerAliveCountMax=3 'bash /tmp/collect.sh 5' >> "$OUT/cluster.log" 2>> "$OUT/collect.err"; echo "$(date +%T) coleta caiu, reconectando" >> "$OUT/collect.err"; sleep 2; done ) &
COL=$!
( while sleep 30; do   # painel ao vivo: ultima amostra do cluster
    T=$(tail -n 8 "$OUT/cluster.log" | tail -n1 | cut -d'|' -f1); L=$(grep "^$T|" "$OUT/cluster.log" || true)
    echo "$(date '+%T') [cluster] $(echo "$L" | awk -F'|' -v d=$D '
      $2=="deploy"&&$3==d{r=$4" spec/"($5==""?0:$5)" prontas; req "$6"/"$7}
      $2=="hpa"{h=" | hpa "$3" atual/desejado="$4"/"$5}
      $2=="vpa"{v=" | vpa alvo "$4"/"$5}
      $2=="top"&&index($3,d)==1{c+=$4;m+=$5;n++}
      END{printf "replicas %s | pods %d cpu=%dm mem=%dMi%s%s", r, n, c, m, h, v}')" | tee -a "$PROG"
  done ) &
WCH=$!
sleep 10

log "[5/6] gerando carga (progresso a cada 10 s abaixo)"
EXTRA=""; [ "$APP" = mem ] && EXTRA="--size-kb ${MEM_KB:-64} --keys ${MEM_KEYS:-2800}"
[ "$APP" = io ] && EXTRA="--size-kb ${IO_KB:-128}"
echo "$STAGES" > "$OUT/stages.txt"
run_lg "$STAGES" "$OUT/requests.csv" $EXTRA 2>&1 | tee -a "$PROG.loadgen" | sed "s/^/      /"
kill $WCH 2>/dev/null || true; pkill -P $COL 2>/dev/null || true; kill $COL 2>/dev/null || true; WCH=""; COL=""

# evidencias em texto (politica ainda ativa): servem de print para o relatorio
EV="$OUT/evidencias"; mkdir -p "$EV"
$SSH "kubectl get hpa -o wide; kubectl describe hpa" > "$EV/hpa.txt" 2>&1 || true
$SSH "kubectl describe vpa; kubectl get vpa -o yaml" > "$EV/vpa.txt" 2>&1 || true
$SSH "kubectl get events --sort-by=.lastTimestamp | tail -n 60" > "$EV/events.txt" 2>&1 || true
$SSH "kubectl get pods -l app=$D -o custom-columns=POD:.metadata.name,CPU_REQ:.spec.containers[0].resources.requests.cpu,MEM_REQ:.spec.containers[0].resources.requests.memory,CPU_LIM:.spec.containers[0].resources.limits.cpu,MEM_LIM:.spec.containers[0].resources.limits.memory,START:.status.startTime" > "$EV/pods_recursos.txt" 2>&1 || true
$SSH "kubectl logs deploy/$D --tail=40" > "$EV/app_logs.txt" 2>&1 || true

log "[6/6] pos-processamento: estado final, graficos e resumo"
$SSH 'pkill -f "[c]ollect.sh"; kubectl get pods -o wide; kubectl get hpa,vpa 2>&1' > "$OUT/final_state.txt" 2>&1 || true
[ -s "$OUT/collect.err" ] && log "AVISO: collect.sh escreveu em stderr: $(head -c 200 "$OUT/collect.err")"
# contencao da VM (outros grupos dividem o host fisico) + quando rodou
awk -F'|' 'BEGIN{m=0;l=0} $2=="node"{n++; if($3+0>m)m=$3+0; c+=$4; if($5+0>l)l=$5+0} END{if(n) printf "steal_max=%s%% cpu_media=%.0f%% load1_max=%s amostras=%d", m, c/n, l, n}' "$OUT/cluster.log" > "$OUT/vm_contencao.txt" || true
{ echo "fim_local=$(date '+%F %T %Z') gerador=$([ "$LG_VM" = 1 ] && echo vm || echo notebook)"; echo "vm: $($SSH 'uptime' 2>/dev/null)"; cat "$OUT/vm_contencao.txt"; echo; } > "$OUT/meta.txt"
log "VM durante o teste: $(cat "$OUT/vm_contencao.txt")"
awk -F'|' '$2=="node" && $3>5{f=1} END{exit !f}' "$OUT/cluster.log" && log "AVISO: steal > 5% - host fisico disputado; repita fora do horario de pico"
NS=$(grep -c "|top|" "$OUT/cluster.log" || true); [ "$NS" -lt 5 ] && log "AVISO: so $NS amostras de CPU/mem no cluster.log (metrics-server?)"
if python3 "$HERE/plot.py" "$OUT" > "$OUT/resumo.txt" 2> "$OUT/plot.err"; then
  log "resumo por estagio (estagio,rps_alvo,dur,reqs,rps_real,p50,p95,p99,erros,replicas_max,cpu_max_m,mem_max_Mi):"
  tail -n +2 "$OUT/resumo.csv" | sed "s/^/      /" | tee -a "$PROG"
  ERRS=$(tail -n +2 "$OUT/resumo.csv" | awk -F, '{e+=$9; r+=$4} END{printf "%d %d", e, r}'); set -- $ERRS
  [ "$2" -gt 0 ] && [ $(( $1 * 2 )) -gt "$2" ] && log "AVISO: mais de 50% das requisicoes falharam ($1/$2) - execucao provavelmente invalida"
else log "AVISO: plot.py falhou: $(tail -n 2 "$OUT/plot.err")"; fi
echo OK > "$OUT/status"; log "FIM OK -> $OUT (grafico.png, resumo.csv, requests.csv, cluster.log, run.log)"
