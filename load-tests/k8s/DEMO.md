# Demonstração em sala (~15 min)

Antes: `cd load-tests/k8s` no notebook; um segundo terminal com ssh na VM; testar tudo em casa uma vez.

## 1. Ambiente (1 min, na VM)

```bash
kubectl get pods
kubectl get pods -n kube-system | grep -E "metrics|vpa"
kubectl top pods
```

## 2. HPA no cpu-bound (~5 min)

VM: `watch -n 5 'kubectl get hpa,pods; kubectl top pods'`

Notebook: `./run_experiment.sh cpu-demo hpa-cpu-bound-cpu-50`

Mostrar: CPU passa de 50% do request, as réplicas sobem até 4, a latência cai e no fim elas descem.

## 3. Enquanto roda: resultados prontos

`results/<app>/<hpa|vpa>/comparativo.png`, e o `grafico.png` de cada configuração.

## 4. VPA no io-bound (~8 min, depois do passo 2)

VM: `watch -n 5 'kubectl get vpa,pods; kubectl describe vpa | grep -A12 Recommendation'`

Notebook: `./run_experiment.sh smoke vpa-io-bound-max-cpu-1`

Mostrar: a recomendação aparece, o updater recria o pod com mais CPU e o p95 cai de segundos para milissegundos.
Se faltar tempo: `results/io/vpa/vpa-io-bound-max-cpu-1/learn_state.txt` e `results/io/vpa/comparativo.png`.

## Perguntas prováveis

- **Como sabem que a aplicação estava saturada?** Calibração com 1 réplica, e no baseline há throttling de CPU ou OOM medidos no cgroup.
- **Os p95 incluem a troca de pods?** O pico é separado em transição (primeiros 120 s) e regime estável (últimos 180 s).
- **Por que o HPA de memória não escalou o io-bound?** A memória ficou em ~70 Mi, abaixo de 70% do request; o gargalo é CPU.
- **Por que o HPA piorou o memory-bound?** Cada réplica tem seus próprios dados: a leitura cai em um pod que não tem a chave (404).
- **Por que o VPA com teto baixo não resolveu?** O teto fica abaixo do que a carga precisa.
