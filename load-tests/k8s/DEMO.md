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

Mostrar: CPU passa de 60% do request, réplicas sobem (4 prontas; a 5ª pode ficar Pending por falta de CPU), p95 do pico fica em ~2 s, e no fim as réplicas
começam a descer.

## 3. Enquanto roda: resultados prontos

- `results/cpu/baseline-v3/grafico.png` x `results/cpu/hpa-cpu-bound-60-v3/grafico.png`
- `results/comparativo_cpu_p95.png` (só depois de rodar `python3 compare.py` de novo)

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

- **Por que o VPA não melhorou o cpu-bound?** Com `RequestsOnly` o limit fica em 1 CPU: falta capacidade, não reserva. No cenário sub-provisionado, em que o limit também sobe, o VPA resolveu.
- **Por que latências de minutos?** A taxa de chegada é maior que a capacidade: é fila.
- **Por que o gerador roda na VM?** O caminho VM→notebook limitava o download a ~2 MB/s.
- **Por que 60% e não 80%?** A política de 80% escala mais tarde e mais devagar (muda o alvo e o `behavior`): p95 de 6,7 s contra 2,1 s, uma execução cada.
