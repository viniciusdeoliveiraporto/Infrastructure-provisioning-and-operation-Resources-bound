# Texto para o relatório (Atividade 5.2)

## Complemento da seção "Instalação e Configuração"

- **Metrics Server:** `--metric-resolution` reduzido de 60s para 15s, para o HPA reagir mais rápido.
- **VPA 1.8.1:** `vpa-updater` com `--min-replicas=1`. Sem isso, Deployments com 1 réplica não são recriados.
- **VPA, `controlledValues`:** as políticas principais usam `RequestsOnly` (só o *request* muda, o *limit* fica igual).
  No cenário sub-provisionado do cpu-bound usamos `RequestsAndLimits` (o *limit* acompanha o *request*).

## Testes de Carga e Análise de Resultados

### Metodologia

- Cluster Minikube (Kubernetes 1.37) em uma VM `general.large` (4 vCPU, 8 GB).
- Gerador de carga próprio (`loadgen.py`), com taxa fixa de requisições por estágio, rodando na própria VM com
  prioridade reduzida (`nice`). Até 64 requisições simultâneas e *timeout* de 60 s.
- A latência é contada a partir do instante em que a requisição deveria sair, então inclui a espera em fila. Os
  percentis consideram só as requisições bem-sucedidas.
- Um mecanismo por vez. Entre execuções: HPA/VPA removidos, 1 réplica, aplicação reiniciada.
- Métricas: latência (p50, p95, p99), vazão (respostas com sucesso concluídas por segundo), erros, respostas 404,
  CPU, memória e réplicas. O cluster foi amostrado a cada ~6 s.
- VPA: antes de medir, carga com a política ativa (aprendizado, 5 min); depois a aplicação é reiniciada já com a
  recomendação.
- Os percentis cobrem o estágio inteiro, **incluindo o tempo em que os pods estavam sendo criados**. Em sobrecarga, a
  latência é quase toda espera em fila no gerador e cresce com a duração do estágio; compare principalmente a vazão.
- **Cada configuração nova foi executada uma vez.** Diferenças pequenas são tratadas como ruído.

Há duas rodadas, que **não são comparadas entre si**:

- **Rodada nova** (uma conexão TCP por requisição): HPA, seus baselines e o cenário VPA sub-provisionado.
- **Rodada anterior** (conexões persistentes): VPA com `RequestsOnly` e seus baselines. Há uma só réplica nesses
  testes, então o balanceamento entre pods não os afeta.

### Cenários

| Aplicação | Requisição | Estágios (req/s : segundos) |
|---|---|---|
| cpu-bound | fatoração (~0,3 s de CPU) | 1:90, 3:150, 6:150, 0,2:240 |
| cpu-bound sub-provisionado | idem, começando com *request* 100m e *limit* 200m | 0,5:90, 1,5:150, 3:150, 0,2:240 |
| io-bound | envio e leitura de arquivos de 128 KB (50/50) | 10:90, 40:150, 80:150, 1:240 |
| memory-bound | 30% escrita de 64 KB, 70% leitura | 20:90, 50:150, 90:150, 5:240 |

Recursos iniciais (*request* / *limit*): cpu-bound 500m e 128 Mi / 1 CPU e 256 Mi; io-bound 250m e 128 Mi / 1 CPU e
512 Mi; memory-bound 250m e 256 Mi / 1 CPU e 1 Gi.

| Política HPA (1 a 5 réplicas) | Métrica e alvo | Subida | Descida |
|---|---|---|---|
| cpu-bound 60% | CPU 60% | rápida: o maior entre 100% e 2 pods a cada 30 s | janela de 60 s, 50% a cada 60 s |
| cpu-bound 80% | CPU 80% | lenta: o menor entre 1 pod e 25% a cada 60 s | janela de 300 s, devagar |
| io-bound CPU | CPU 60% | rápida | janela de 60 s |
| io-bound memória | memória 70% | rápida | janela de 60 s |
| memory-bound 60% | memória 60% | rápida | janela de 60 s |
| memory-bound 80% | memória 80% | lenta | janela de 300 s |

Nos pares 60%/80% (cpu-bound e memory-bound) mudam **o alvo e a velocidade de escala**. Os testes não separam o efeito
de cada um.

| Política VPA (modo `Recreate`) | CPU mín. a máx. | Memória mín. a máx. |
|---|---|---|
| cpu-bound CPU priority | 250m a 2 | 64 a 256 Mi |
| cpu-bound balanced | 100m a 1 | 64 a 256 Mi |
| io-bound balanced | 100m a 1 | 64 a 512 Mi |
| io-bound memory priority | 100m a 500m | 128 Mi a 1 Gi |
| memory-bound balanced | 100m a 1 | 128 Mi a 1 Gi |
| memory-bound memory priority | 100m a 500m | 256 Mi a 2 Gi |

As políticas VPA diferem apenas nesses limites.

Nas tabelas abaixo, CPU e memória são o máximo no estágio de pico, somando as réplicas; "Réplicas" é o máximo de réplicas prontas no estágio (no io-bound por memória e no memory-bound 60%, a 3ª só ficou pronta nos últimos segundos do pico).

### cpu-bound

**HPA, estágio de 6 req/s (rodada nova)**

| Configuração | Vazão | p50 | p95 | p99 | Erros | Réplicas | CPU | Memória |
|---|---|---|---|---|---|---|---|---|
| Baseline | 1,94 | 105 s | 184 s | 204 s | 218 de 900 | 1 | 995m | 40 Mi |
| HPA CPU 60% | 5,99 | 424 ms | 2,1 s | 4,1 s | 0 | 4 | 2210m | 148 Mi |
| HPA CPU 80% | 5,98 | 512 ms | 6,7 s | 10,8 s | 0 | 4 | 2102m | 149 Mi |

- Até 3 req/s uma réplica basta (p95 de ~340 ms no baseline). A 6 req/s o baseline forma fila, e a latência passa a
  medir o tempo de espera. O pod único também falhou várias vezes no teste de prontidão (*readiness*).
- Os dois HPA acompanharam a carga sem erros. O de 60% teve p95 menor: chegou a 3 réplicas ainda no estágio de
  3 req/s, enquanto o de 80% tinha 2 e só chegou a 4 no meio do pico.
- O HPA 60% pediu uma 5ª réplica, que ficou *Pending* por falta de CPU no nó.

**VPA sub-provisionado, estágio de 3 req/s (rodada nova)**

| Configuração | Vazão | p50 | p95 | p99 | Erros | Réplicas | CPU | Memória |
|---|---|---|---|---|---|---|---|---|
| Baseline sub | 0 | sem sucesso | sem sucesso | sem sucesso | 451 de 451 | 1 | 201m | 39 Mi |
| VPA CPU priority sub | 3,00 | 267 ms | 327 ms | 346 ms | 0 | 1 | 827m | 37 Mi |
| VPA balanced sub | 3,00 | 270 ms | 334 ms | 392 ms | 0 | 1 | 837m | 37 Mi |

- Com *limit* de 200m o baseline entrou em colapso: já a 0,5 req/s teve p95 de 55 s e 17 erros em 45, e no teste
  inteiro só 28 de 768 requisições tiveram sucesso.
- Os dois VPA levaram o pod para *request* 671m e *limit* 1342m, e todos os estágios ficaram sem erros, com p95 de
  ~330 a 360 ms. **Aqui o VPA resolveu o problema**, porque pôde aumentar o *limit*. Não houve diferença entre as duas
  políticas.
- Neste cenário o aprendizado foi de 10 min a 2 req/s, com o histórico do VPA apagado antes. O teste de prontidão foi
  relaxado para o pod saturado não sair do Service.
- A carga máxima foi 3 req/s, então esses números não se comparam aos do HPA a 6 req/s.

**VPA só *requests*, estágio de 6 req/s (rodada anterior)**

| Configuração | Vazão | p50 | p95 | Erros | CPU | Memória |
|---|---|---|---|---|---|---|
| Baseline (2 execuções) | 1,72 / 1,86 | 176 / 162 s | 321 / 301 s | 0 | 1000m | 40 Mi |
| VPA CPU priority | 1,85 | 165 s | 298 s | 0 | 998m | 40 Mi |
| VPA balanced | 1,88 | 160 s | 296 s | 0 | 998m | 40 Mi |

Sem ganho: continua uma réplica com *limit* de 1 CPU. As diferenças são ruído.

### io-bound

**HPA, estágio de 80 req/s (rodada nova)**

| Configuração | Vazão | p50 | p95 | p99 | Erros | Réplicas | CPU | Memória |
|---|---|---|---|---|---|---|---|---|
| Baseline | 79,88 | 25 ms | 437 ms | 758 ms | 0 | 1 | 862m | 180 Mi |
| HPA CPU 60% | 80,01 | 16 ms | 52 ms | 274 ms | 0 | 5 | 1105m | 274 Mi |
| HPA memória 70% | 79,96 | 16 ms | 96 ms | 342 ms | 0 | 3 | 1271m | 242 Mi |

- Até 40 req/s todas ficaram com p95 entre 12 e 21 ms: uma réplica basta.
- A 80 req/s os dois HPA tiveram p95 bem menor que o baseline. É um indício de ganho, com uma execução cada. A
  diferença entre os dois HPA (52 e 96 ms) é pequena demais para escolher um.
- O HPA por CPU escalou antes (já a 40 req/s); o por memória só no pico.
- A vazão é igual nos três: uma réplica ainda atende 80 req/s.

**VPA só *requests*, estágio de 80 req/s (rodada anterior)**

| Configuração | Vazão | p50 | p95 | p99 | Erros | CPU | Memória |
|---|---|---|---|---|---|---|---|
| Baseline (2 execuções) | 79,97 / 79,92 | 19 / 15 ms | 698 / 290 ms | 1117 / 618 ms | 0 | 852 / 830m | 193 / 180 Mi |
| VPA balanced | 79,95 | 20 ms | 552 ms | 829 ms | 0 | 813m | 181 Mi |
| VPA memory priority | 79,43 | 18 ms | 324 ms | 678 ms | 0 | 829m | 181 Mi |

Sem mudança de desempenho: os dois VPA caem dentro da variação do próprio baseline (290 a 698 ms).

### memory-bound

**HPA, estágio de 90 req/s (rodada nova)**

| Configuração | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU | Memória |
|---|---|---|---|---|---|---|---|---|---|
| Baseline | 89,98 | 3 ms | 5 ms | 7 ms | 0 | 0 | 1 | 177m | 297 Mi |
| HPA memória 60% | 69,19 | 3 ms | 5 ms | 7 ms | 0 | 3120 de 13501 | 3 | 166m | 354 Mi |
| HPA memória 80% | 76,77 | 3 ms | 5 ms | 7 ms | 0 | 1985 de 13501 | 2 | 199m | 342 Mi |

- **O HPA piorou esta aplicação.** Cada réplica guarda seus próprios dados em memória: uma leitura que cai em um pod
  que não recebeu a escrita responde 404. Para o cliente, é perda de dados.
- No teste inteiro, 21% das leituras falharam com 404 no alvo de 60% e 13% no de 80%. A queda de vazão corresponde a
  esses 404.
- Não houve ganho de latência. A aplicação **não saturou**: com uma réplica usou menos de 20% do *limit* de CPU e
  cerca de 300 Mi de 1 Gi.

**VPA só *requests*, estágio de 90 req/s (rodada anterior)**

| Configuração | Vazão | p50 | p95 | Erros | 404 | CPU | Memória |
|---|---|---|---|---|---|---|---|
| Baseline (2 execuções) | 89,98 / 89,97 | 2 ms | 4 / 3 ms | 0 | 0 | 128 / 123m | 292 / 278 Mi |
| VPA balanced | 89,98 | 2 ms | 4 ms | 0 | 0 | 124m | 282 Mi |
| VPA memory priority | 89,97 | 2 ms | 4 ms | 0 | 0 | 127m | 293 Mi |

Mesmo desempenho. O efeito do VPA foi só na reserva de recursos.

### O que o VPA recomendou e quanto custou aplicar

| Política | CPU (*request*) | Memória (*request*) | Falhas no aprendizado |
|---|---|---|---|
| cpu CPU priority | 500m → 250m (é o `minAllowed`) | 128 → 250 Mi | 122 de 901 |
| cpu balanced | 500m → 203m | 128 → 250 Mi | 14 de 901 |
| cpu CPU priority sub | 100m → 671m (*limit* 1342m) | 128 → 250 Mi | 400 de 1200 |
| cpu balanced sub | 100m → 671m (*limit* 1342m) | 128 → 250 Mi | 451 de 1200 |
| io balanced | 250m → 100m (é o `minAllowed`) | 128 → 250 Mi | 69 de 9001 |
| io memory priority | 250m → 100m (é o `minAllowed`) | 128 → 250 Mi | 49 de 9001 |
| memory balanced | 250m → 100m (é o `minAllowed`) | 256 → ~363 Mi | 60 de 15001, mais 1845 respostas 404 |
| memory priority | 250m → 100m (é o `minAllowed`) | 256 → ~363 Mi | 71 de 15001, mais 2120 respostas 404 |

Nos testes com `RequestsOnly` o histórico do VPA (*checkpoints*) **não foi apagado** entre execuções. As recomendações
misturam o aprendizado de 5 min com amostras de testes anteriores (no io-bound e no memory-bound o valor final já
aparecia segundos após criar o VPA). Só no cenário sub-provisionado o histórico foi zerado.

- **Várias recomendações são apenas pisos.** Os 100m e 250m marcados são o mínimo da própria política (sem ele, o VPA
  indicaria 25m a 35m). Os 250 Mi são o piso padrão do VPA, bem acima dos ~40 Mi usados pelo cpu-bound.
- **Outras não convergiram:** no cpu-bound o limite superior da recomendação continuava muito acima do alvo (764m contra 203m; no sub-provisionado, o limite superior batia no `maxAllowed`, 2 e 1 CPU, contra um alvo de 671m). Com pouco histórico, ou com histórico herdado de outros testes, a recomendação não é confiável.
- **Modo `Recreate` derruba o único pod** para aplicar a recomendação. Durante o aprendizado isso gerou requisições
  com falha; no cpu-bound, parte delas vem também da própria saturação. No memory-bound, o pod novo começa vazio, e as
  leituras de chaves antigas passaram a responder 404.

### Comparação HPA x VPA e conclusões

- **HPA** aumenta a capacidade com mais réplicas. Foi decisivo no cpu-bound e mostrou indício de ganho no io-bound.
- **HPA exige aplicação sem estado local** (ou estado compartilhado). No memory-bound ele causou 404 sem melhorar nada.
- **VPA** ajusta o tamanho do pod. Com `RequestsOnly` ele só muda a reserva e não resolve saturação. Podendo aumentar
  o *limit*, recuperou o cpu-bound sub-provisionado.
- **VPA tem custo:** recria o pod e, com uma réplica, há falhas durante a troca.
- No cpu-bound, a política de 60% com escala rápida teve p95 menor no pico (2,1 s contra 6,7 s, uma execução cada). A
  diferença se concentra no início do pico, enquanto o de 80% ainda escalava; depois os dois ficaram próximos.
- Não é recomendado usar HPA e VPA sobre o mesmo recurso, pois um interfere no outro (não testado aqui).

| Aplicação | Recomendação |
|---|---|
| cpu-bound | HPA por CPU a 60% com escala rápida. Antes de ativá-lo, o VPA pode dimensionar *requests* e *limits* (não manter os dois ativos sobre CPU) |
| io-bound | 1 réplica basta até 40 req/s; perto de 80 req/s, considerar HPA (CPU ou memória; os testes não permitem escolher) |
| memory-bound | sem HPA; VPA ou ajuste manual dos *requests*, sabendo que recriar o pod apaga os dados |

### Limitações

- Uma execução por configuração (os baselines da rodada anterior têm duas).
- Uma primeira rodada de HPA foi descartada: as conexões persistentes do gerador prendiam o tráfego em um só pod.
- Gerador de carga e aplicações dividem as 4 vCPUs da VM (*load* chegou a 7). O CPU *steal* medido ficou entre 0 e 1%.
- A leitura no io-bound procura o arquivo varrendo o diretório (`glob` em `apps/io-bound/app/file_service.py`), então
  fica mais lenta à medida que os arquivos se acumulam. A latência mistura esse efeito com o da carga.
- O memory-bound não saturou com a carga usada.
- Nos testes com `RequestsOnly`, o histórico do VPA não foi apagado entre execuções.
- Estágios curtos (150 s) deixam pouco tempo para o HPA reagir e para o VPA aprender.

### Gráficos para inserir

Cada `grafico.png` mostra réplicas, CPU, memória e p95 ao longo do tempo. Caminhos relativos a `load-tests/k8s/`.

- cpu-bound HPA: `results/cpu/baseline-v3/grafico.png`, `results/cpu/hpa-cpu-bound-60-v3/grafico.png`,
  `results/cpu/hpa-cpu-bound-80-v3/grafico.png`
- cpu-bound VPA: `results/cpu/baseline-sub-v3/grafico.png`,
  `results/cpu/vpa-cpu-bound-cpu-priority-sub-aprendizado-v3/grafico.png`,
  `results/cpu/vpa-cpu-bound-cpu-memory-balanced-sub-aprendizado-v3/grafico.png`
- io-bound: `results/io/baseline-v3/grafico.png`, `results/io/hpa-io-bound-cpu-60-v3/grafico.png`,
  `results/io/hpa-io-bound-memory-70-v3/grafico.png`,
  `results/io/vpa-io-bound-memory-priority-aprendizado-alta/grafico.png`
- memory-bound: `results/mem/baseline-v3/grafico.png`, `results/mem/hpa-memory-bound-60-v3/grafico.png`,
  `results/mem/hpa-memory-bound-80-v3/grafico.png`,
  `results/mem/vpa-memory-bound-memory-priority-aprendizado-v2/grafico.png`
- Comparativos de p95 (rodada nova): `results/comparativo_cpu_p95.png`, `results/comparativo_cpu-sub_p95.png`,
  `results/comparativo_io_p95.png`, `results/comparativo_mem_p95.png`. Estágios numerados a partir de 0 (o pico é o 2).
  Barra ausente significa que nenhuma requisição teve sucesso.
