#!/bin/bash
# Painel de status (uma vez; use `watch -n 10 ./status.sh` para acompanhar). Mostra: tunel, execucoes feitas/falhas,
# ultimos eventos, ultima execucao em andamento e o estado atual do cluster.
cd "$(dirname "$0")"; R=results
[ -f "$(dirname "$0")/vm.env" ] && . "$(dirname "$0")/vm.env"
: "${VM_HOST:?copie vm.env.example para vm.env e preencha}" "${VM_KEY:?defina VM_KEY em vm.env}"
SSH="ssh -p ${VM_PORT:-22} -i $VM_KEY -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=6 ${VM_USER:-ubuntu}@$VM_HOST"
echo "== tunel ssh (portas 30001/30002/30003)"; for p in 30001 30002 30003; do printf "  %s: " $p; curl -s -m4 -o /dev/null -w "%{http_code}\n" localhost:$p/health; done
echo "== execucoes (results/<app>/<config>/status)"
for f in $R/*/*/status; do [ -e "$f" ] || continue; d=${f%/status}; case $d in */_*) continue;; esac; printf "  %-8s %-45s %s\n" "$(cat $f)" "${d#$R/}" "$([ -f $d/resumo.csv ] && echo 'resumo+grafico ok')"; done
echo "== ultimos eventos (results/progress.log)"; tail -n 12 $R/progress.log 2>/dev/null | cut -c1-200 | sed 's/^/  /'
cur=$(ls -td $R/*/*/ 2>/dev/null | grep -v "/_" | head -1)
[ -n "$cur" ] && { echo "== run.log da execucao mais recente: $cur"; tail -n 6 $cur/run.log | cut -c1-200 | sed 's/^/  /'; }
echo "== cluster agora"; $SSH 'kubectl get deploy --no-headers; kubectl get hpa,vpa --no-headers 2>/dev/null; kubectl top pods --no-headers 2>/dev/null' 2>&1 | sed 's/^/  /'
