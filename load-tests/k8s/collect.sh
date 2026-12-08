#!/bin/bash
# Roda NA VM. Amostra o cluster a cada $1 s (padrao 5) e imprime linhas ts|tipo|...
# node: steal%|cpu_usada%|load1 (contencao da VM)   pod: nome|req_cpu|req_mem|fase   top: pod|cpu_m|mem_Mi   deploy: nome|replicas|prontas|req_cpu|req_mem   hpa: nome|atual|desejado   vpa: nome|cpu_target|mem_target
I=${1:-5}
while true; do
  T=$(date +%s)
  vmstat 1 2 | awk -v t=$T -v l="$(cut -d' ' -f1 /proc/loadavg)" 'NR==2{for(i=1;i<=NF;i++)if($i=="st")c=i} NR==4{print t"|node|"$c"|"100-$(c-2)"|"l}'
  kubectl top pods --no-headers 2>/dev/null | awk -v t=$T '{gsub("m","",$2);gsub("Mi","",$3);print t"|top|"$1"|"$2"|"$3}'
  kubectl get deploy -o jsonpath='{range .items[*]}{.metadata.name}|{.spec.replicas}|{.status.readyReplicas}|{.spec.template.spec.containers[0].resources.requests.cpu}|{.spec.template.spec.containers[0].resources.requests.memory}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|deploy|/"
  kubectl get pods -o jsonpath='{range .items[*]}{.metadata.name}|{.spec.containers[0].resources.requests.cpu}|{.spec.containers[0].resources.requests.memory}|{.status.phase}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|pod|/"
  kubectl get hpa -o jsonpath='{range .items[*]}{.metadata.name}|{.status.currentReplicas}|{.status.desiredReplicas}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|hpa|/"
  kubectl get vpa -o jsonpath='{range .items[*]}{.metadata.name}|{.status.recommendation.containerRecommendations[0].target.cpu}|{.status.recommendation.containerRecommendations[0].target.memory}{"\n"}{end}' 2>/dev/null | sed "s/^/$T|vpa|/"
  sleep $I
done
