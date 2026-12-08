# Roteiro — testes de HPA e VPA (Atividade 5.2)

Os scripts rodam do **notebook**; o cluster (minikube, 4 vCPU / 8 GB) fica em uma VM (acesso em `vm.env`, ver `vm.env.example`).
O gerador de carga roda **na VM** (`nice`, `LG_ON_VM=1`, padrão): medimos ~1,85 MB/s de download VM→notebook
via SSH (upload ~8,8 MB/s), o que travava o io-bound (GET de 128 KB) por culpa do link, não da app. O custo é o
gerador dividir os 4 vCPU com os pods; `LG_ON_VM=0` volta ao gerador no notebook (exige o túnel abaixo).
Cada execução grava `vm_contencao.txt` e `meta.txt` (steal, CPU e load da VM; horário): o projeto OpenStack está
com 111 de 112 cores alocados, então outros grupos podem disputar o host. `AVISO: steal > 5%` = repetir fora do pico.
Os VPAs usam `controlledValues: RequestsOnly` (não reduzem o limit junto); resultados anteriores a isso
(`vpa-*` sem esse campo) usavam limites proporcionais e não são comparáveis. O metrics-server está com
`--metric-resolution=15s` (era 60s).

## 1. Preparação (uma vez)

Instalação na VM (Metrics Server e VPA 1.8.1):

```bash
minikube addons enable metrics-server
git clone https://github.com/kubernetes/autoscaler.git && ./autoscaler/vertical-pod-autoscaler/hack/vpa-up.sh
# metrics-server a cada 15 s (o addon vem com 60 s)
kubectl -n kube-system get deploy metrics-server -o yaml | sed 's/--metric-resolution=60s/--metric-resolution=15s/' | kubectl apply -f -
```

```bash
# túnel: os NodePorts 30001/30002/30003 só respondem dentro da VM
. ./vm.env
ssh -fN -p $VM_PORT -i $VM_KEY -o IdentitiesOnly=yes \
  -o ServerAliveInterval=15 -o ServerAliveCountMax=4 -o ExitOnForwardFailure=yes \
  -L 30001:localhost:30001 -L 30002:localhost:30002 -L 30003:localhost:30003 $VM_USER@$VM_HOST
for p in 30001 30002 30003; do curl -s localhost:$p/health; echo; done   # os 3 devem responder
```

Na VM, o `vpa-updater` precisa de `--min-replicas=1`. Sem isso o VPA **nunca recria** pods de
Deployments com 1 réplica (padrão = 2), e a recomendação não é aplicada:

```bash
kubectl -n kube-system patch deploy vpa-updater --type=json \
  -p='[{"op":"add","path":"/spec/template/spec/containers/0/args","value":["--min-replicas=1"]}]'
```

Dependência local: `python3` com `matplotlib` (sem pandas).

## 2. Um experimento

```bash
cd load-tests/k8s
./run_experiment.sh <cpu|io|mem> baseline
./run_experiment.sh cpu ../../k8s/hpa/cpu/hpa-cpu-bound-60.yaml
./run_experiment.sh cpu ../../k8s/vpa/cpu/vpa-cpu-bound-cpu-priority.yaml
python3 plot.py results/cpu/hpa-cpu-bound-60          # gráfico + resumo.csv
```

O que o script faz: apaga HPA/VPA → volta todas as apps a 1 réplica e aos requests originais →
reinicia a app → aplica **uma** política → coleta o cluster a cada 5 s (`collect.sh`, na VM) →
gera carga em taxa fixa (`loadgen.py`) → apaga a política.
Saída em `results/<app>/<config>/`: `requests.csv`, `cluster.log`, `policy.yaml`, `grafico.png`, `resumo.csv`.

Carga por estágios (`rps:segundos`, padrão = baixa → média → alta → resfriamento):

| app | endpoint | estágios padrão | por quê |
|---|---|---|---|
| cpu | `GET /api/factor?number=999999999989` (~0,35 s de CPU) | `1:90,3:150,6:150,0.2:240` | 1 réplica sustenta ~3 rps |
| io | `POST /files` e `GET /files/{id}/content` (128 KB) | `10:90,40:150,80:150,1:240` (passar como 3º argumento; o padrão do script é `10:90,30:150,60:150,1:240`) | 1 réplica folgada até 40 rps |
| mem | `PUT /kv` (30%, 64 KB) e `GET /kv` | `20:90,50:150,90:150,5:240` | a memória cresce com os PUTs |

## 3. Matriz completa (≈ 3 h)

```bash
./run_all.sh [cpu|io|mem]   # por app: baseline + 2 HPA + 2 VPA; no fim: plot.py + compare.py
```
Gera `results/comparativo.md` (tabela) e `results/comparativo_<app>_p95.png`.
Para ganhar tempo, rode uma app por vez (`./run_experiment.sh` em loop) e repita as que falharem.

### Variante justa do VPA (com aprendizado)

O VPA aplicado "a frio" tem poucos minutos de histórico. Para uma comparação justa com o HPA há a variante com
aprendizado:

```bash
./run_vpa_learn.sh [cpu|io|mem]                       # as 6 políticas, ~18 min cada
VPA_LEARN=1 ./run_experiment.sh cpu ../../k8s/vpa/cpu/vpa-cpu-bound-cpu-priority.yaml   # uma só
VPA_LEARN_SECS=600 VPA_LEARN=1 ./run_experiment.sh ...   # aprendizado mais longo (padrão 300 s)
```
Fluxo: aplica o VPA → **carga média por 300 s com a política ativa** (cpu 3 rps, io 30, mem 50; `VPA_LEARN_STAGES`
sobrescreve; não entra nos resultados) → registra a recomendação (`learn_state.txt`, `progress.log`) → reinicia a app
já com os recursos recomendados e estado limpo → mede com os **mesmos estágios** das demais. Resultados em
`results/<app>/<política>-aprendizado/`, ao lado das execuções "a frio", para comparar as duas.

## 3b. Acompanhar o progresso (logs, erros, status)

| Onde | O que mostra |
|---|---|
| `tail -f results/progress.log` | Uma linha por evento de **todas** as execuções: fases `[1/6]..[6/6]`, painel do cluster a cada 30 s (réplicas, HPA atual/desejado, alvo do VPA, CPU/mem), resumo por estágio, `AVISO`/`ERRO`/`FALHOU`. Na matriz: `[n/15]`, tempo decorrido e ETA. |
| `./status.sh` (ou `watch -n 10 ./status.sh`) | Painel único: túnel, status de cada execução (`OK`/`FAIL`/`RUNNING`), últimos eventos, final do `run.log` atual e estado do cluster (deploys, HPA/VPA, `top`). |
| `results/<app>/<config>/run.log` | Tudo que aquela execução imprimiu, inclusive a saída do `kubectl` e o progresso do gerador de carga a cada 10 s (enviadas, concluídas, em voo, erros, p95 dos últimos 10 s). |
| `results/<app>/<config>/status` | `RUNNING`, `OK` ou `FAIL`. |
| `.../cluster.log`, `collect.err` | Amostras brutas do cluster a cada 5 s e erros do coletor. |
| `.../resumo.csv`, `grafico.png`, `final_state.txt` | Resultado por estágio, gráfico e estado dos pods ao fim. |

Erros tratados: túnel fora do ar e VM inacessível (abortam no início, com mensagem), falha em qualquer passo
(`ERRO na linha N: <comando>` + `FALHOU (exit X)`), Ctrl+C (`interrompido pelo usuario`). Em qualquer saída o script
apaga HPA/VPA e para o coletor. Avisos automáticos: poucas amostras de métricas, `collect.sh` com stderr,
e **mais de 50% das requisições com erro** (execução provavelmente inválida). A matriz (`run_all.sh`) segue
para a próxima execução após uma falha e lista as falhas no final; rode só uma app com `./run_all.sh cpu`.

## 4. Prints para o Docs (por ordem de importância)

Abra um segundo terminal na VM durante a demonstração/execução e tire print de:

1. **Pré-condições** (1 print só): `kubectl get nodes`, `kubectl top pods`, `kubectl get pods -n kube-system | grep -E "metrics|vpa"`.
2. **HPA em ação** (um por app): `kubectl get hpa -w` no meio do estágio alto — mostra `TARGETS`, `REPLICAS` subindo.
3. **VPA em ação**: `kubectl describe vpa <nome>` (seção *Recommendation*: Lower/Target/Upper) e `kubectl get pods -w` no instante em que o pod é recriado.
   Depois `kubectl get pod <novo> -o jsonpath='{.spec.containers[0].resources}'` mostrando os requests novos.
4. **Gráfico de cada execução** (`grafico.png`): réplicas / CPU / memória / p95 ao longo do tempo. Use ao menos o de cada app × (1 HPA e 1 VPA).
5. **Comparativos** (`comparativo_<app>_p95.png`) e a tabela de `comparativo.md`.
6. **Os YAML aplicados** (print ou trecho) — já estão descritos na seção 2 do Docs.

## 5. Resultados e análise

Ver `RELATORIO.md`; roteiro da apresentação em `DEMO.md`.
