# Demonstração em sala (~12 min)

Antes: `cd load-tests/k8s` no notebook; um segundo terminal com ssh na VM; testar tudo em casa uma vez.

## 1. Ambiente (1 min, na VM)

```bash
kubectl get pods
kubectl get pods -n kube-system | grep -E "metrics|vpa"
kubectl top pods
```

## 2. HPA no cpu-bound (~7 min)

Terminal da VM: `watch -n 5 'kubectl get hpa,pods; kubectl top pods'`

Notebook:

```bash
TAG=demo ./run_experiment.sh cpu ../../k8s/hpa/cpu/hpa-cpu-bound-60.yaml 1:30,3:90,6:150,0.2:90
```

Mostrar: CPU passa de 60% do request, réplicas sobem (até 5), p95 volta a ~1 s, e no fim as réplicas descem.

## 3. Enquanto roda: resultados prontos

- `results/comparativo_cpu_p95.png`
- `results/cpu/baseline-v2/grafico.png` x `results/cpu/hpa-cpu-bound-60-v2/grafico.png`

## 4. VPA (~3 min, depois do passo 2)

Notebook (envia o manifesto atual; a cópia do repositório na VM pode estar desatualizada):

```bash
. ./vm.env
ssh -p $VM_PORT -i $VM_KEY ubuntu@$VM_HOST 'kubectl apply -f -' < ../../k8s/vpa/memory/vpa-memory-bound-memory-priority.yaml
```

VM:

```bash
kubectl get vpa -w                       # recomendação aparece em 1 a 2 min
kubectl describe vpa memory-bound-memory
kubectl get pods -w                      # o updater recria o pod
kubectl get pod -l app=memory-bound -o jsonpath='{.items[0].spec.containers[0].resources}'
```

Mostrar: o request muda e o limit fica igual (`RequestsOnly`).
Plano B, se o updater demorar: `results/mem/vpa-memory-bound-memory-priority-aprendizado-v2/learn_state.txt`.

## 5. Limpar

```bash
kubectl delete hpa,vpa --all && kubectl rollout restart deploy
```

## Perguntas prováveis

- **Por que o VPA não melhorou o cpu-bound?** Uma réplica só e limit de 1 CPU inalterado; falta capacidade, não reserva.
- **Por que latências de minutos?** A taxa de chegada é maior que a capacidade: é fila.
- **Por que o gerador roda na VM?** O caminho VM→notebook limitava o download a ~2 MB/s.
- **Por que 60% e não 80%?** A 80% o HPA escala tarde e a fila já se formou.
