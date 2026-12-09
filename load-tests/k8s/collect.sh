#!/bin/bash
# Roda NA VM. Amostra o cluster e imprime linhas ts|tipo|...   Uso: collect.sh <intervalo_s> <deploy> <keep>
# node: steal%|cpu_usada%|load1   top: pod|cpu_m|mem_Mi   deploy: nome|replicas|prontas|req_cpu|req_mem
# pod: nome|req_cpu|req_mem|fase   hpa: nome|atual|desejado   vpa: nome|cpu_target|mem_target
# rst: pod|restarts|motivo_do_ultimo   cg: pod|container|nr_periods|nr_throttled|oom_kill|mem_bytes   files: total
I=${1:-5}; D=$2; KEEP=${3:-0}; CG=${CGROOT:-/sys/fs/cgroup}
# io: laco proprio de limpeza a cada 5 s (a amostragem abaixo demora mais que isso); todas as replicas dividem o volume
# shortcut: via exec no pod, gasta um pouco da CPU dele (igual em todas as execucoes de io)
[ "$KEEP" -gt 0 ] && while kill -0 $$ 2>/dev/null; do
  timeout 20 kubectl exec deploy/$D -- sh -c "cd /data/io-bound/storage && ls -t | tail -n +$((KEEP+1)) | xargs -r rm -f; ls | wc -l" 2>/dev/null | sed "s/^/$(date +%s)|files|/"
  sleep 5
done &
while true; do
  T=$(date +%s)
  vmstat 1 2 | awk -v t=$T -v l="$(cut -d' ' -f1 /proc/loadavg)" 'NR==2{for(i=1;i<=NF;i++)if($i=="st")c=i} NR==4{print t"|node|"$c"|"100-$(c-2)"|"l}'
  kubectl top pods --no-headers 2>/dev/null | awk -v t=$T '{gsub("m","",$2);gsub("Mi","",$3);print t"|top|"$1"|"$2"|"$3}'
  kubectl get deploy -o jsonpath='{range .items[*]}{.metadata.name}|{.spec.replicas}|{.status.readyReplicas}|{.spec.template.spec.containers[0].resources.requests.cpu}|{.spec.template.spec.containers[0].resources.requests.memory}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|deploy|/"
  kubectl get pods -o jsonpath='{range .items[*]}{.metadata.name}|{.spec.containers[0].resources.requests.cpu}|{.spec.containers[0].resources.requests.memory}|{.status.phase}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|pod|/"
  kubectl get hpa -o jsonpath='{range .items[*]}{.metadata.name}|{.status.currentReplicas}|{.status.desiredReplicas}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|hpa|/"
  kubectl get vpa -o jsonpath='{range .items[*]}{.metadata.name}|{.status.recommendation.containerRecommendations[0].target.cpu}|{.status.recommendation.containerRecommendations[0].target.memory}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|vpa|/"
  P=$(kubectl get pods -l app=$D -o jsonpath='{range .items[*]}{.metadata.name}|{.status.containerStatuses[0].restartCount}|{.status.containerStatuses[0].containerID}|{.status.containerStatuses[0].lastState.terminated.reason}{"\n"}{end}' 2>/dev/null)
  echo "$P" | awk -F'|' -v t=$T '$2!=""{print t"|rst|"$1"|"$2"|"$4}'
  # cgroup v2 lido no no do minikube, como em calibrate.sh (a imagem do mem e FROM scratch)
  ids=$(echo "$P" | awk -F'|' '{sub(".*/","",$3); if($3!="")printf "%s:%s ", $1, $3}')
  [ -z "$ids" ] || minikube ssh -- "for x in $ids; do c=\${x#*:}; d=\$(find $CG -type d -name \"*\$c*\" | head -n1); [ -n \"\$d\" ] || continue; echo \"cg|\${x%:*}|\$c|\$(awk '/^nr_periods/{p=\$2} /^nr_throttled/{t=\$2} END{print p\"|\"t}' \$d/cpu.stat)|\$(awk '\$1==\"oom_kill\"{print \$2}' \$d/memory.events)|\$(cat \$d/memory.current)\"; done" </dev/null 2>/dev/null | tr -d '\r' | sed "s/^/$T|/"
  sleep $I
done
