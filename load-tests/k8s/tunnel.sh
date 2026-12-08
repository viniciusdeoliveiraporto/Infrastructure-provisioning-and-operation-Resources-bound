#!/bin/bash
# Garante o tunel ssh (30001-30003 -> VM); recria se algum NodePort nao responde. Uso: ./tunnel.sh
[ -f "$(dirname "$0")/vm.env" ] && . "$(dirname "$0")/vm.env"
: "${VM_HOST:?copie vm.env.example para vm.env e preencha}" "${VM_KEY:?defina VM_KEY em vm.env}"
K=$VM_KEY
ok(){ for p in 30001 30002 30003; do curl -sf -m4 localhost:$p/health >/dev/null || return 1; done; }
ok && exit 0
pkill -f "ssh -fN.*30001:localhost:30001" 2>/dev/null; sleep 1
ssh -fN -p ${VM_PORT:-22} -i "$K" -o IdentitiesOnly=yes -o ServerAliveInterval=15 -o ServerAliveCountMax=4 -o ExitOnForwardFailure=yes \
  -L 30001:localhost:30001 -L 30002:localhost:30002 -L 30003:localhost:30003 ${VM_USER:-ubuntu}@$VM_HOST
sleep 2; ok
