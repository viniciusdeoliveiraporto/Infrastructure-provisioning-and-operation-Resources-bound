# Texto para o relatório (Atividade 5.2)

## Complemento da seção "Instalação e Configuração"

- **Metrics Server:** `--metric-resolution` reduzido de 60s para 15s, para o HPA reagir mais rápido.
- **VPA 1.8.1:** `vpa-updater` com `--min-replicas=1`. Sem isso, Deployments com 1 réplica nunca são recriados.
- **VPA, `controlledValues: RequestsOnly`:** o VPA altera apenas os *requests*. No padrão ele reduz o *limit* na mesma
  proporção; em testes preliminares isso causou throttling, erros e pods sem ficar prontos.

## Testes de Carga e Análise de Resultados

### Metodologia

- Cluster Minikube (Kubernetes 1.37) em uma VM `general.large` (4 vCPU, 8 GB).
- Gerador de carga próprio (`loadgen.py`), com taxa fixa de requisições por estágio. Ele roda **na própria VM**, com
  prioridade reduzida (`nice`): o caminho VM→notebook limitava o download a cerca de 2 MB/s e distorcia as medições.
- Um mecanismo por vez. Entre execuções: HPA/VPA removidos, 1 réplica, aplicação reiniciada.
- Métricas coletadas a cada 5 s: latência (p50, p95, p99), vazão, erros, CPU, memória, réplicas e CPU *steal* da VM.
- VPA: antes de medir, 5 minutos de carga média com a política ativa (aprendizado); depois a aplicação é reiniciada
  já com os *requests* recomendados.

### Cenários

| Aplicação | Requisição | Estágios (req/s : segundos) |
|---|---|---|
| cpu-bound | fatoração (~0,3 s de CPU) | 1:90, 3:150, 6:150, 0,2:240 |
| io-bound | envio e leitura de arquivos de 128 KB (50/50) | 10:90, 40:150, 80:150, 1:240 |
| memory-bound | 30% escrita de 64 KB, 70% leitura | 20:90, 50:150, 90:150, 5:240 |

Em cada aplicação: baseline (sem autoscaling), 2 políticas HPA e 2 políticas VPA.

CPU e memória nas tabelas são o máximo no estágio, somando todas as réplicas. A vazão atendeu à taxa pedida e não houve
erros em nenhuma das execuções abaixo.

### cpu-bound (estágio de 6 req/s)

| Configuração | p50 | p95 | Réplicas | CPU máx. | Memória máx. |
|---|---|---|---|---|---|
| Baseline (2 execuções) | 176 / 162 s | 321 / 301 s | 1 | 1000m | 40 Mi |
| HPA CPU 60% (2 execuções) | 327 / 328 ms | 1,10 / 1,03 s | 5 | 1960m | 185 Mi |
| HPA CPU 80% | 19 s | 32 s | 3 (4 no resfriamento) | 2053m | 115 Mi |
| VPA CPU priority | 165 s | 298 s | 1 | 998m | 40 Mi |
| VPA balanced | 160 s | 296 s | 1 | 998m | 40 Mi |

Uma réplica atende cerca de 3 req/s (p95 de ~320 ms). A 6 req/s a fila cresce continuamente, e por isso as latências de
minutos medem o tamanho da fila, não o tempo de processamento.

- **HPA 60%** foi a melhor política: escalou cedo (3 a 4 réplicas já a 3 req/s) e manteve o p95 em cerca de 1 s.
- **HPA 80%** escalou tarde e acumulou fila, que ainda pesava no resfriamento (p95 de 18 s).
- **VPA** não ajudou: há uma só réplica e o *limit* continua em 1 CPU. O efeito foi reduzir o *request* de CPU de 500m
  para 203m (balanced) e 250m (priority) e subir o de memória de 128 Mi para 250 Mi.

### io-bound (estágio de 80 req/s)

| Configuração | p50 | p95 | Réplicas | CPU máx. | Memória máx. |
|---|---|---|---|---|---|
| Baseline (2 execuções) | 19 / 15 ms | 698 / 290 ms | 1 | 852m | 193 Mi |
| HPA CPU 60% (2 execuções) | 17 / 18 ms | 386 / 379 ms | 5 | 899m | 322 Mi |
| HPA memória 70% | 19 ms | 764 ms (p99 de 2,1 s) | 3 | 932m | 262 Mi |
| VPA balanced | 20 ms | 552 ms | 1 | 813m | 181 Mi |
| VPA memory priority | 18 ms | 324 ms | 1 | 829m | 181 Mi |

- Até 40 req/s todas as configurações ficaram com p95 entre 16 e 18 ms: uma réplica basta.
- A 80 req/s o baseline variou de 290 a 698 ms entre duas execuções. O HPA CPU ficou em ~380 ms nas duas, mas a
  diferença está dentro da variação do baseline, então **não se pode afirmar ganho de latência**.
- O HPA por memória só escalou no estágio de 80 req/s (até 3 réplicas) e teve p95 de 764 ms, sem melhora. Memória não é
  um bom sinal de carga para esta aplicação.
- As duas políticas VPA reduziram o *request* de CPU de 250m para 100m e subiram o de memória para 250 Mi, sem mudança
  clara de desempenho (324 e 552 ms, dentro da variação do baseline).

### memory-bound (estágio de 90 req/s)

| Configuração | p50 | p95 | Réplicas | CPU máx. | Memória máx. |
|---|---|---|---|---|---|
| Baseline (2 execuções) | 2 ms | 3 a 4 ms | 1 | 128m | 292 Mi |
| HPA memória 60% (2 execuções) | 2 ms | 3 a 4 ms | 2 | 132m | 300 Mi |
| HPA memória 80% | 2 ms | 4 ms (p99 de 177 ms) | 2 | 137m | 292 Mi |
| VPA balanced | 2 ms | 4 ms | 1 | 124m | 282 Mi |
| VPA memory priority | 2 ms | 4 ms | 1 | 127m | 293 Mi |

- A aplicação não saturou: usou ~13% do *limit* de CPU e ~300 Mi de 1 Gi.
- O HPA criou uma segunda réplica por causa da memória acumulada, sem ganho de latência.
- O VPA reduziu o *request* de CPU de 250m para 100m e subiu o de memória de 256 Mi para ~363 Mi, valor mais próximo
  do consumo observado.

### Comparação HPA x VPA e conclusões

- **HPA** muda a capacidade (mais réplicas). Só trouxe ganho claro quando o recurso monitorado era o gargalo: CPU no
  cpu-bound.
- **O alvo importa:** no cpu-bound, passar de 60% para 80% levou o p95 de ~1 s para 32 s.
- **Memória como métrica de HPA** gera réplicas que não melhoram a latência nesta carga.
- **VPA** ajusta a reserva de recursos (*rightsizing*), não a capacidade de uma réplica com o *limit* inalterado.
  É útil para reservar menos CPU em aplicações ociosas, mas não resolve saturação.
- HPA e VPA são complementares; usar os dois sobre o mesmo recurso causa conflito.

| Aplicação | Recomendação |
|---|---|
| cpu-bound | HPA por CPU com alvo de 60% |
| io-bound | 1 réplica basta até 40 req/s; HPA por CPU se a carga ficar perto de 80 req/s, com ganho ainda não comprovado |
| memory-bound | sem HPA nesta carga; VPA para ajustar os *requests* |

### Limitações

- Gerador de carga e aplicações dividem as 4 vCPUs da VM (*load* chegou a 7 em uma execução).
- Nuvem compartilhada (111 de 112 vCPUs do projeto alocadas); o *steal* medido ficou entre 0 e 1%.
- Poucas repetições: baseline e um HPA por aplicação rodaram duas vezes; as demais políticas, uma.
- Estágios curtos (150 s) penalizam o HPA, que leva tempo para criar réplicas.
- A carga não foi suficiente para saturar o memory-bound.

### Gráficos para inserir

- `results/comparativo_cpu_p95.png`, `comparativo_io_p95.png`, `comparativo_mem_p95.png`
- `results/cpu/baseline-v2/grafico.png` e `results/cpu/hpa-cpu-bound-60-v2/grafico.png` (antes e depois)
- `results/cpu/vpa-cpu-bound-cpu-priority-aprendizado-v2/grafico.png`
- `results/io/hpa-io-bound-cpu-60-alta/grafico.png`
- `results/mem/hpa-memory-bound-60-v2/grafico.png`
