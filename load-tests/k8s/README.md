# Testes de HPA e VPA (Atividade 5.2)

Desenho (capacidades medidas, grupos, cargas): `DESENHO.md`. Configuração executável de cada grupo: `experiments.conf`.
Políticas: `../../k8s/hpa/<cpu|io|memory>/` e `../../k8s/vpa/<cpu|io|memory>/`.

Os scripts rodam do **notebook**; o cluster (minikube, 4 vCPU / 8 GB) e o gerador de carga ficam numa VM
(acesso em `vm.env`, fora do git; ver `vm.env.example`). Dependência local: `python3` com `matplotlib`.
O repositório precisa estar clonado em `~/` na VM (os scripts usam os manifests das apps de lá).

## Preparação (uma vez, na VM)

```bash
minikube addons enable metrics-server
git clone https://github.com/kubernetes/autoscaler.git && ./autoscaler/vertical-pod-autoscaler/hack/vpa-up.sh
# metrics-server a cada 15 s (o addon vem com 60 s)
kubectl -n kube-system get deploy metrics-server -o yaml | sed 's/--metric-resolution=60s/--metric-resolution=15s/' | kubectl apply -f -
# sem isto o VPA nunca recria pods de Deployments com 1 replica (padrao = 2)
kubectl -n kube-system patch deploy vpa-updater --type=json \
  -p='[{"op":"add","path":"/spec/template/spec/containers/0/args","value":["--min-replicas=1"]}]'
```

## Calibrar (capacidade de 1 réplica)

```bash
./calibrate.sh cpu 2,3,3.5,4                       # -> results/_calib/cpu/<data>/tabela.txt
LIM_CPU=300m TAG=cpu300 ./calibrate.sh io 20,40,60  # opções no cabeçalho do script
```

## Executar

```bash
./run_all.sh smoke                      # teste curto (~12 min) -> results/_smoke/
./run_all.sh cpu-hpa                    # um grupo
./run_all.sh                            # todos: cpu-hpa cpu-vpa memory-vpa io-hpa io-vpa
./run_experiment.sh cpu-hpa baseline    # uma configuração
```

Cada execução: apaga HPA/VPA, 1 réplica, recursos iniciais do grupo, readiness probe relaxada, espera a app
responder; se for VPA, apaga o histórico, reinicia o recommender e faz o aprendizado; mede; restaura o manifest.
Uma execução repetida move a anterior para `results/_old/`.

## Resultados

`results/<app>/<hpa|vpa>/<config>/`: `resumo.csv`, `grafico.png`, `requests.csv`, `cluster.log`, `run.log`, `status`.
Na pasta do grupo: `comparativo.md` e `comparativo.png`.

```bash
python3 plot.py results/cpu/hpa/baseline   # refaz resumo.csv + grafico.png
python3 compare.py                         # refaz os comparativos de todos os grupos
```

Em `resumo.csv` o pico aparece como `pico_transicao` (primeiros 120 s) e `pico_estavel` (últimos 180 s).
`erros` inclui as requisições que o gerador não enviou por terem esperado mais de 30 s na própria fila (status 0); latências são só das bem-sucedidas.
`n404`: no io, arquivo já removido pela limpeza (mantém os 2000 mais novos); no memory, chave perdida em restart.

`memory-hpa` usa o mesmo cenário do `memory-vpa`: o `baseline` em `results/memory/hpa/` é uma cópia do de `memory-vpa`.
Rode-o à parte (`./run_all.sh memory-hpa`). Texto do relatório: `RELATORIO.md`; demonstração: `DEMO.md`.
