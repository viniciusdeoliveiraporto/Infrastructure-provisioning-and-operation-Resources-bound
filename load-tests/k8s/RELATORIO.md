# Texto para o relatório (Atividade 5.2)

## Instalação e Configuração (complemento)

- **Metrics Server:** `--metric-resolution` reduzido de 60 s para 15 s, para o HPA reagir mais rápido.
- **VPA 1.8.1:** `vpa-updater` com `--min-replicas=1`. Sem isso, Deployments com 1 réplica não são recriados.

## Configuração das políticas

### 1. Provisionamento horizontal (HPA)

| Aplicação | Política | Métrica e alvo | O que muda dentro do par |
|---|---|---|---|
| cpu-bound | `cpu-bound-cpu-50` | CPU 50% | o alvo |
| cpu-bound | `cpu-bound-cpu-90` | CPU 90% | o alvo |
| io-bound | `io-bound-cpu-60` | CPU 60% | a métrica |
| io-bound | `io-bound-memory-70` | memória 70% | a métrica |
| memory-bound | `memory-bound-60` | memória 60% | o alvo |
| memory-bound | `memory-bound-80` | memória 80% | o alvo |

Todas: 1 a 4 réplicas (a 5ª não cabe na VM); subida sem janela de estabilização, o maior entre +100% e +2 pods a cada
30 s; descida com janela de 60 s, até 50% a cada 60 s.

### 2. Provisionamento vertical (VPA)

| Aplicação | Política | Recurso controlado | `minAllowed` | `maxAllowed` |
|---|---|---|---|---|
| cpu-bound | `cpu-bound-max-cpu-250m` | CPU | 100m | 250m |
| cpu-bound | `cpu-bound-max-cpu-1` | CPU | 100m | 1 |
| io-bound | `io-bound-max-cpu-200m` | CPU | 100m | 200m |
| io-bound | `io-bound-max-cpu-1` | CPU | 100m | 1 |
| memory-bound | `memory-bound-max-mem-160mi` | memória | 128 Mi | 160 Mi |
| memory-bound | `memory-bound-max-mem-1gi` | memória | 128 Mi | 1 Gi |

Todas: modo `Recreate` e `controlledValues: RequestsAndLimits` (o *limit* acompanha o *request*, na proporção inicial de
2 para 1). `maxAllowed` limita o *request*; o *limit* pode chegar ao dobro. Cada par muda só o teto.

## Testes de Carga e Análise de Resultados

### Metodologia

- Cluster Minikube (Kubernetes 1.37) em uma VM com 4 vCPU e 8 GB.
- Gerador de carga próprio (`loadgen.py`), rodando na própria VM, com taxa fixa de requisições por estágio e uma
  conexão TCP por requisição (para o Service distribuir entre as réplicas). cpu-bound: até 16 requisições simultâneas;
  io-bound e memory-bound: até 64.
- Requisição que esperou mais de 30 s na fila do gerador não é enviada e conta como erro. A latência inclui essa espera,
  e os percentis consideram só as respostas com sucesso. **Em sobrecarga, a latência fica limitada por essas regras:
  compare principalmente a vazão e os erros.**
- Três estágios: carga baixa (120 s), pico (360 s) e descida (180 s). O pico é relatado em duas janelas:
  **transição** (primeiros 120 s, enquanto o HPA cria pods) e **regime estável** (últimos 180 s). Os 60 s entre as duas
  não entram nas colunas "transição" e "estável"; as contagens de OOM são do pico inteiro.
- Métricas: latência (p50, p95, p99), vazão (respostas com sucesso por segundo), erros, respostas 404, CPU, memória,
  réplicas, *throttling* de CPU (% de períodos em que o container foi contido pelo *limit*) e reinícios por falta de
  memória (OOM). CPU e memória vêm do Metrics Server (`kubectl top`); réplicas e reinícios, da API do Kubernetes;
  *throttling*, do cgroup. CPU, memória e réplicas são médias da janela, somando os pods.
- Antes de cada execução: HPA/VPA removidos, 1 réplica, aplicação reiniciada. A sonda de prontidão foi relaxada, para o
  pod saturado não sair do Service.
- VPA: histórico apagado antes de cada execução, 10 min de aprendizado na taxa de pico, depois a medição.
- **Cada configuração foi executada uma vez.** Diferenças pequenas são tratadas como ruído.

### Cenários

Antes dos testes, medimos a capacidade de **uma** réplica, para garantir que o pico passasse dela:

| Aplicação | Recursos | Aguenta | Satura | Gargalo |
|---|---|---|---|---|
| cpu-bound | *limit* 1 CPU | 3 req/s | 3,5 req/s | CPU |
| cpu-bound | *limit* 200m | 0,3 req/s | 0,6 req/s | CPU |
| io-bound | *limit* 1 CPU | 120 req/s | 160 req/s | CPU (não disco) |
| io-bound | *limit* 300m | 20 req/s | 40 req/s | CPU |
| memory-bound | *limit* 256 Mi, 6000 chaves | 50 req/s | 100 req/s | memória (OOM) |

A calibração é uma estimativa com degraus curtos. Nos testes os valores variaram: em sobrecarga o cpu-bound concluiu
só ~2,3 req/s, e o baseline do io-bound ainda concluiu ~175 req/s (com fila de segundos).

| Cenário | Requisição | Recursos iniciais (*request* / *limit*) | Carga (req/s) |
|---|---|---|---|
| cpu-bound HPA | fatoração (~0,3 s de CPU) | CPU 500m / 1 | 1,5 → 5 → 0,5 |
| cpu-bound VPA | idem | CPU 100m / 200m | 0,3 → 2,5 → 0,2 |
| io-bound HPA | envio e leitura de arquivos de 128 KB | CPU 250m / 1 | 60 → 180 → 10 |
| io-bound VPA | idem | CPU 150m / 300m | 10 → 70 → 5 |
| memory-bound HPA e VPA | 30% escrita, 70% leitura; 4000 chaves de 64 KB | memória 128 / 256 Mi | 20 → 100 → 10 |

No VPA as aplicações começam **sub-provisionadas**, para haver o que corrigir. Cada cenário tem o seu próprio
*baseline* (sem autoscaler). O memory-bound usa o mesmo cenário e o mesmo *baseline* no HPA e no VPA.

### cpu-bound

**HPA, pico de 5 req/s**

| Configuração | Vazão (estável) | p95 transição | p95 estável | Erros (estável) | Réplicas | CPU | Memória | Throttling |
|---|---|---|---|---|---|---|---|---|
| Baseline | 2,26 | 38,4 s | 39,0 s | 495 | 1 | 984m | 38 Mi | 54% |
| HPA CPU 50% | 5,01 | 4,5 s | 916 ms | 0 | 4 | 1467m | 148 Mi | 1% |
| HPA CPU 90% | 4,99 | 21,0 s | 1,04 s | 0 | 4 | 1450m | 148 Mi | 1% |

- Uma réplica não passa de ~2,3 req/s neste teste; os dois HPA atenderam toda a carga, sem erros.
- **A diferença entre 50% e 90% está na transição.** O de 50% já tinha 2 réplicas na carga baixa e chegou a 4 cerca de
  45 s depois do início do pico; o de 90% levou cerca de 90 s. No regime estável os dois ficaram parecidos.

![Figura 1. cpu-bound, HPA: transição e regime estável do pico.](results/cpu/hpa/comparativo.png)

![Figura 2. cpu-bound, HPA 90% no tempo: a latência cai quando as 4 réplicas ficam prontas.](results/cpu/hpa/hpa-cpu-bound-cpu-90/grafico.png)

**VPA, pico de 2,5 req/s**

| Configuração | CPU *request* / *limit* | Vazão (estável) | p95 estável | Erros (estável) | CPU usada | Memória | Throttling |
|---|---|---|---|---|---|---|---|
| Baseline | 100m / 200m | 0,36 | 83,6 s | 385 | 200m | 38 Mi | 99,8% |
| VPA máx. 250m | 250m / 500m | 1,07 | 48,0 s | 262 | 500m | 38 Mi | 100% |
| VPA máx. 1 | 864m / 1728m | 2,50 | 335 ms | 0 | 689m | 37 Mi | 0% |

- Com teto de 250m o VPA parou no teto: melhorou, mas o pod continuou contido o tempo todo.
- Com teto de 1 CPU o VPA deu ao pod o que ele precisava, e o gargalo desapareceu.

![Figura 3. cpu-bound, VPA: só o teto de 1 CPU resolve o gargalo.](results/cpu/vpa/comparativo.png)

### io-bound

**HPA, pico de 180 req/s**

| Configuração | Vazão (estável) | p95 transição | p95 estável | Erros (estável) | Réplicas | CPU | Memória | Throttling |
|---|---|---|---|---|---|---|---|---|
| Baseline | 175,6 | 4,3 s | 9,0 s | 0 | 1 | 967m | 70 Mi | 74% |
| HPA CPU 60% | 180,0 | 144 ms | 131 ms | 0 | 4 | 1184m | 196 Mi | 0% |
| HPA memória 70% | 173,3 | 3,0 s | 12,3 s | 0 | 1 | 953m | 70 Mi | 59% |

- O gargalo desta aplicação é **CPU**, apesar de ser de E/S. A vazão quase acompanha a carga, mas a fila cresce e o p95
  chega a segundos.
- O HPA por CPU já tinha 4 réplicas **antes** do pico (a carga de 60 req/s bastou), por isso quase não há transição.
- **O HPA por memória nunca escalou:** a memória ficou em ~70 Mi, abaixo de 70% do *request* de 128 Mi. Escalar pela
  métrica errada equivale a não ter HPA. A diferença entre ele e o baseline é variação entre execuções.

![Figura 4. io-bound, HPA: por CPU escala, por memória não.](results/io/hpa/comparativo.png)

**VPA, pico de 70 req/s**

| Configuração | CPU *request* / *limit* | Vazão (estável) | p95 estável | Erros (estável) | CPU usada | Memória | Throttling |
|---|---|---|---|---|---|---|---|
| Baseline | 150m / 300m | 36,3 | 32,2 s | 6060 | 299m | 59 Mi | 93% |
| VPA máx. 200m | 200m / 400m | 49,8 | 31,6 s | 3751 | 396m | 61 Mi | 98% |
| VPA máx. 1 | 813m / 1626m | 70,0 | 20 ms | 0 | 519m | 57 Mi | 0% |

Mesmo padrão do cpu-bound: o teto baixo alivia, o teto suficiente resolve.

![Figura 5. io-bound, VPA.](results/io/vpa/comparativo.png)

### memory-bound

**HPA, pico de 100 req/s**

| Configuração | Vazão (transição / estável) | 404 (transição / estável) | Erros (transição / estável) | OOM no pico | Réplicas (estável) | CPU (estável) | Memória (estável) | p95 estável |
|---|---|---|---|---|---|---|---|---|
| Baseline | 94,3 / 66,4 | 441 / 5857 | 233 / 196 | 2 | 1 | 160m | 144 Mi | 6 ms |
| HPA memória 60% | 78,9 / 61,0 | 2528 / 6980 | 0 / 40 | 1 | 4 | 166m | 500 Mi | 5 ms |
| HPA memória 80% | 85,9 / 54,1 | 1683 / 8259 | 0 / 0 | 1 | 3,7 | 161m | 318 Mi | 5 ms |

- Cada réplica guarda os **seus próprios** dados. Uma leitura que cai em um pod que não recebeu a escrita responde 404.
- O HPA reduziu os erros de conexão e os OOM (de 2 para 1; o de 80% ainda teve 48 erros entre as duas janelas), mas
  **aumentou os 404**: a vazão com sucesso ficou abaixo da do
  baseline nas duas janelas.
- p95 de 5 a 6 ms em todos: o problema aqui não é latência, é perda de dados.
- A diferença entre 60% e 80% não permite escolher um: o de 60% escalou antes e teve mais 404 na transição; no regime
  estável a ordem se inverteu. Os dois tiveram um OOM. Uma execução cada.

![Figura 6. memory-bound, HPA.](results/memory/hpa/comparativo.png)

**VPA, pico de 100 req/s**

| Configuração | Memória *request* / *limit* | Vazão (transição / estável) | 404 (estável) | Erros (estável) | OOM no pico | CPU (estável) | Memória usada (estável) | p95 estável |
|---|---|---|---|---|---|---|---|---|
| Baseline | 128 / 256 Mi | 94,3 / 66,4 | 5857 | 196 | 2 | 160m | 144 Mi | 6 ms |
| VPA máx. 160Mi | 160 / 320 Mi | 100,0 / 67,7 | 5608 | 203 | 2 | 163m | 163 Mi | 6 ms |
| VPA máx. 1Gi | ~454 / 909 Mi | 100,0 / 100,0 | 0 | 0 | 0 | 175m | 396 Mi | 5 ms |

- Com 256 Mi ou 320 Mi o container estoura o *limit* e é morto (OOM). Ao voltar, está vazio: daí os 404.
- O teto de 160 Mi só adiou o primeiro OOM em ~40 s e teve os mesmos 2 do baseline. O teto de 1 Gi eliminou o
  problema.

![Figura 7. memory-bound, VPA.](results/memory/vpa/comparativo.png)

![Figura 8. memory-bound sem autoscaler: reinícios por falta de memória (OOM).](results/memory/vpa/baseline/grafico.png)

### Quanto custa aplicar o VPA

No modo `Recreate` o VPA derruba o único pod para aplicar a recomendação. Contagem durante os 10 min de aprendizado
(as falhas incluem a saturação do pod ainda sub-provisionado, não só a troca; no teto de 160Mi houve ainda 3 reinícios
por OOM, responsáveis por boa parte dos 404):

| Política | Requisições | Erros | 404 | Pods removidos pelo VPA |
|---|---|---|---|---|
| cpu máx. 250m | 1500 | 1012 | 0 | 2 |
| cpu máx. 1 | 1500 | 912 | 0 | 2 |
| io máx. 200m | 42000 | 14620 | 0 | 1 |
| io máx. 1 | 42000 | 11218 | 0 | 1 |
| memory máx. 160Mi | 60001 | 521 | 15328 | 1 |
| memory máx. 1Gi | 60001 | 243 | 10852 | 2 |

### Comparação HPA x VPA

| | HPA | VPA |
|---|---|---|
| Como aumenta a capacidade | mais pods | pod maior |
| Reação ao pico | 45 a 90 s para chegar a 4 réplicas no cpu-bound | recomendação aprendida antes; trocar o pod interrompe o serviço com 1 réplica |
| cpu-bound e io-bound | resolveu o gargalo (com a métrica certa) | resolveu o gargalo (com teto suficiente) |
| memory-bound | trocou reinícios por 404 | resolveu (teto de 1 Gi) |
| Limite | réplicas que cabem no nó; exige aplicação sem estado local | tamanho máximo de um pod |

As cargas de HPA e VPA são diferentes no cpu-bound e no io-bound, então **os números de um não se comparam direto com os
do outro** nessas duas aplicações. No memory-bound o cenário é o mesmo.

### Conclusões

1. Autoscaling só ajuda quando age sobre o recurso que está saturado: o HPA por memória no io-bound não fez nada.
2. No cpu-bound, o alvo menor escalou mais cedo e reduziu a latência da transição, ao custo de manter mais réplicas em
   carga baixa.
3. No VPA, o `maxAllowed` é decisivo: um teto abaixo da necessidade mantém o gargalo.
4. Aplicação com estado em memória não deve ser escalada horizontalmente sem compartilhar o estado.
5. Com uma réplica, o VPA em modo `Recreate` interrompe o serviço ao aplicar a recomendação.

| Aplicação | Recomendação |
|---|---|
| cpu-bound | HPA por CPU com alvo baixo (50%) |
| io-bound | HPA por CPU (60%) |
| memory-bound | VPA com teto folgado (ou ajuste manual); sem HPA enquanto os dados forem locais |

Não testamos HPA e VPA ao mesmo tempo.

### Limitações

- Uma execução por configuração.
- Gerador de carga e aplicações dividem as 4 vCPUs da VM (*load* chegou a 8). O CPU *steal* ficou entre 0 e 1%.
- No io-bound a leitura varre o diretório de arquivos; limitamos o volume aos 2000 mais novos.
- A calibração do memory-bound usou 6000 chaves; os testes, 4000.
- Pico de 6 min e aprendizado de 10 min são curtos para o VPA, que normalmente usa dias de histórico.

### Anexo: todos os níveis de carga

Latência em ms. Na descida, a vazão pode passar da ofertada (a fila do pico ainda está sendo atendida), e o HPA reduz
as réplicas.

**cpu-bound, HPA**

| Configuração | Carga | Ofertada | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU (m) | Mem (Mi) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | baixa | 1,5 | 1,5 | 286 | 343 | 373 | 0 | 0 | 1,0 | 355,9 | 37,0 |
| baseline | transição | 5 | 2,2 | 35672 | 38392 | 39192 | 253 | 0 | 1,0 | 934,2 | 37,9 |
| baseline | estável | 5 | 2,26 | 36947 | 38957 | 39823 | 495 | 0 | 1,0 | 984,2 | 38,0 |
| baseline | descida | 0,5 | 0,95 | 296 | 26531 | 36614 | 1 | 0 | 1,0 | 421,9 | 37,3 |
| hpa-cpu-bound-cpu-50 | baixa | 1,5 | 1,5 | 277 | 333 | 355 | 0 | 0 | 1,6 | 389,0 | 55,5 |
| hpa-cpu-bound-cpu-50 | transição | 5 | 4,97 | 404 | 4482 | 5632 | 0 | 0 | 3,4 | 1433,8 | 120,4 |
| hpa-cpu-bound-cpu-50 | estável | 5 | 5,01 | 318 | 916 | 1304 | 0 | 0 | 4,0 | 1467,2 | 148,0 |
| hpa-cpu-bound-cpu-50 | descida | 0,5 | 0,51 | 274 | 338 | 349 | 0 | 0 | 2,5 | 310,9 | 91,0 |
| hpa-cpu-bound-cpu-90 | baixa | 1,5 | 1,5 | 282 | 335 | 375 | 0 | 0 | 1,0 | 322,6 | 37,0 |
| hpa-cpu-bound-cpu-90 | transição | 5 | 4,97 | 14185 | 21045 | 23074 | 0 | 0 | 2,4 | 1414,8 | 77,2 |
| hpa-cpu-bound-cpu-90 | estável | 5 | 4,99 | 322 | 1038 | 1436 | 0 | 0 | 4,0 | 1450,4 | 148,0 |
| hpa-cpu-bound-cpu-90 | descida | 0,5 | 0,51 | 275 | 330 | 456 | 0 | 0 | 2,5 | 297,8 | 94,0 |

**cpu-bound, VPA**

| Configuração | Carga | Ofertada | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU (m) | Mem (Mi) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | baixa | 0,3 | 0,3 | 2298 | 2636 | 2663 | 0 | 0 | 1,0 | 125,6 | 37,0 |
| baseline | transição | 2,5 | 0,3 | 70762 | 80861 | 87868 | 230 | 0 | 1,0 | 190,6 | 37,8 |
| baseline | estável | 2,5 | 0,36 | 75769 | 83568 | 87065 | 385 | 0 | 1,0 | 200,3 | 38,0 |
| baseline | descida | 0,2 | 0,36 | 25970 | 79865 | 83479 | 8 | 0 | 1,0 | 177,0 | 37,7 |
| vpa-cpu-bound-max-cpu-1 | baixa | 0,3 | 0,3 | 284 | 352 | 375 | 0 | 0 | 1,0 | 79,4 | 37,0 |
| vpa-cpu-bound-max-cpu-1 | transição | 2,5 | 2,44 | 278 | 334 | 362 | 0 | 0 | 1,0 | 588,4 | 37,0 |
| vpa-cpu-bound-max-cpu-1 | estável | 2,5 | 2,5 | 276 | 335 | 354 | 0 | 0 | 1,0 | 689,3 | 37,0 |
| vpa-cpu-bound-max-cpu-1 | descida | 0,2 | 0,25 | 278 | 326 | 372 | 0 | 0 | 1,0 | 182,0 | 37,0 |
| vpa-cpu-bound-max-cpu-250m | baixa | 0,3 | 0,3 | 706 | 822 | 826 | 0 | 0 | 1,0 | 94,6 | 37,0 |
| vpa-cpu-bound-max-cpu-250m | transição | 2,5 | 0,93 | 43335 | 48541 | 49586 | 133 | 0 | 1,0 | 436,5 | 37,8 |
| vpa-cpu-bound-max-cpu-250m | estável | 2,5 | 1,07 | 44641 | 48026 | 48930 | 262 | 0 | 1,0 | 500,2 | 38,0 |
| vpa-cpu-bound-max-cpu-250m | descida | 0,2 | 0,47 | 735 | 45080 | 46824 | 5 | 0 | 1,0 | 262,8 | 37,4 |

**io-bound, HPA**

| Configuração | Carga | Ofertada | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU (m) | Mem (Mi) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | baixa | 60 | 59,99 | 9 | 16 | 67 | 0 | 0 | 1,0 | 357,0 | 44,7 |
| baseline | transição | 180 | 173,68 | 3514 | 4274 | 4428 | 0 | 0 | 1,0 | 847,5 | 59,7 |
| baseline | estável | 180 | 175,55 | 5820 | 9033 | 9308 | 0 | 0 | 1,0 | 966,6 | 69,7 |
| baseline | descida | 10 | 19,33 | 13 | 2280 | 8351 | 0 | 0 | 1,0 | 220,5 | 70,0 |
| hpa-io-bound-cpu-60 | baixa | 60 | 59,99 | 9 | 20 | 337 | 0 | 0 | 2,6 | 435,1 | 101,9 |
| hpa-io-bound-cpu-60 | transição | 180 | 179,91 | 12 | 144 | 482 | 0 | 0 | 4,0 | 1029,7 | 181,7 |
| hpa-io-bound-cpu-60 | estável | 180 | 179,99 | 13 | 131 | 449 | 0 | 0 | 4,0 | 1184,0 | 195,9 |
| hpa-io-bound-cpu-60 | descida | 10 | 10,03 | 12 | 20 | 42 | 5 | 0 | 2,7 | 247,7 | 141,8 |
| hpa-io-bound-memory-70 | baixa | 60 | 59,99 | 9 | 18 | 119 | 0 | 0 | 1,0 | 383,9 | 46,5 |
| hpa-io-bound-memory-70 | transição | 180 | 175,62 | 1198 | 3011 | 3099 | 0 | 0 | 1,0 | 888,4 | 60,9 |
| hpa-io-bound-memory-70 | estável | 180 | 173,26 | 9143 | 12267 | 12415 | 0 | 0 | 1,0 | 952,5 | 69,8 |
| hpa-io-bound-memory-70 | descida | 10 | 22,13 | 12 | 4121 | 10875 | 0 | 0 | 1,0 | 249,3 | 71,1 |

**io-bound, VPA**

| Configuração | Carga | Ofertada | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU (m) | Mem (Mi) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | baixa | 10 | 10,0 | 8 | 13 | 25 | 0 | 0 | 1,0 | 58,6 | 36,9 |
| baseline | transição | 70 | 40,19 | 27531 | 31982 | 32179 | 2415 | 0 | 1,0 | 260,5 | 52,3 |
| baseline | estável | 70 | 36,25 | 31711 | 32150 | 32306 | 6060 | 0 | 1,0 | 299,3 | 59,4 |
| baseline | descida | 5 | 11,44 | 14 | 24994 | 31174 | 2 | 0 | 1,0 | 136,8 | 60,8 |
| vpa-io-bound-max-cpu-1 | baixa | 10 | 10,0 | 9 | 12 | 18 | 0 | 0 | 1,0 | 64,6 | 37,0 |
| vpa-io-bound-max-cpu-1 | transição | 70 | 69,93 | 9 | 19 | 216 | 0 | 0 | 1,0 | 411,9 | 47,4 |
| vpa-io-bound-max-cpu-1 | estável | 70 | 70,0 | 9 | 20 | 174 | 0 | 0 | 1,0 | 518,7 | 57,0 |
| vpa-io-bound-max-cpu-1 | descida | 5 | 5,05 | 10 | 17 | 22 | 0 | 0 | 1,0 | 119,4 | 58,0 |
| vpa-io-bound-max-cpu-200m | baixa | 10 | 10,0 | 9 | 12 | 55 | 0 | 0 | 1,0 | 64,9 | 37,6 |
| vpa-io-bound-max-cpu-200m | transição | 70 | 54,56 | 13896 | 31159 | 31374 | 233 | 0 | 1,0 | 357,9 | 54,3 |
| vpa-io-bound-max-cpu-200m | estável | 70 | 49,76 | 31264 | 31602 | 31738 | 3751 | 0 | 1,0 | 396,1 | 60,5 |
| vpa-io-bound-max-cpu-200m | descida | 5 | 13,58 | 12 | 23976 | 30479 | 3 | 0 | 1,0 | 166,4 | 61,8 |

**memory-bound, HPA**

| Configuração | Carga | Ofertada | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU (m) | Mem (Mi) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | baixa | 20 | 20,0 | 4 | 6 | 8 | 0 | 0 | 1,0 | 34,4 | 26,7 |
| baseline | transição | 100 | 94,34 | 3 | 5 | 7 | 233 | 441 | 1,0 | 154,1 | 149,7 |
| baseline | estável | 100 | 66,37 | 3 | 6 | 7739 | 196 | 5857 | 1,0 | 160,4 | 144,0 |
| baseline | descida | 10 | 8,22 | 4 | 6 | 8 | 0 | 327 | 1,0 | 36,9 | 236,2 |
| hpa-memory-bound-60 | baixa | 20 | 20,0 | 4 | 6 | 7 | 0 | 0 | 1,0 | 34,8 | 25,9 |
| hpa-memory-bound-60 | transição | 100 | 78,88 | 3 | 5 | 6 | 0 | 2528 | 2,0 | 142,7 | 150,3 |
| hpa-memory-bound-60 | estável | 100 | 61,0 | 3 | 5 | 7 | 40 | 6980 | 4,0 | 166,0 | 500,2 |
| hpa-memory-bound-60 | descida | 10 | 6,08 | 4 | 5 | 6 | 0 | 714 | 4,0 | 45,3 | 532,8 |
| hpa-memory-bound-80 | baixa | 20 | 20,0 | 4 | 6 | 7 | 0 | 0 | 1,0 | 36,8 | 26,0 |
| hpa-memory-bound-80 | transição | 100 | 85,92 | 3 | 5 | 7 | 0 | 1683 | 1,6 | 153,6 | 168,5 |
| hpa-memory-bound-80 | estável | 100 | 54,12 | 3 | 5 | 7 | 0 | 8259 | 3,7 | 160,6 | 317,8 |
| hpa-memory-bound-80 | descida | 10 | 5,83 | 4 | 6 | 8 | 0 | 759 | 4,0 | 44,5 | 526,0 |

**memory-bound, VPA**

| Configuração | Carga | Ofertada | Vazão | p50 | p95 | p99 | Erros | 404 | Réplicas | CPU (m) | Mem (Mi) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | baixa | 20 | 20,0 | 4 | 6 | 8 | 0 | 0 | 1,0 | 34,4 | 26,7 |
| baseline | transição | 100 | 94,34 | 3 | 5 | 7 | 233 | 441 | 1,0 | 154,1 | 149,7 |
| baseline | estável | 100 | 66,37 | 3 | 6 | 7739 | 196 | 5857 | 1,0 | 160,4 | 144,0 |
| baseline | descida | 10 | 8,22 | 4 | 6 | 8 | 0 | 327 | 1,0 | 36,9 | 236,2 |
| vpa-memory-bound-max-mem-160mi | baixa | 20 | 20,0 | 4 | 6 | 8 | 0 | 0 | 1,0 | 39,4 | 23,8 |
| vpa-memory-bound-max-mem-160mi | transição | 100 | 99,95 | 3 | 5 | 7 | 0 | 0 | 1,0 | 162,7 | 151,6 |
| vpa-memory-bound-max-mem-160mi | estável | 100 | 67,72 | 3 | 6 | 7638 | 203 | 5608 | 0,9 | 162,6 | 162,7 |
| vpa-memory-bound-max-mem-160mi | descida | 10 | 5,66 | 4 | 6 | 8 | 0 | 789 | 1,0 | 37,3 | 106,2 |
| vpa-memory-bound-max-mem-1gi | baixa | 20 | 20,0 | 4 | 6 | 7 | 0 | 0 | 1,0 | 39,5 | 27,4 |
| vpa-memory-bound-max-mem-1gi | transição | 100 | 99,96 | 3 | 5 | 6 | 0 | 0 | 1,0 | 157,4 | 149,7 |
| vpa-memory-bound-max-mem-1gi | estável | 100 | 100,0 | 3 | 5 | 6 | 0 | 0 | 1,0 | 175,1 | 396,0 |
| vpa-memory-bound-max-mem-1gi | descida | 10 | 10,04 | 4 | 5 | 7 | 0 | 0 | 1,0 | 51,5 | 451,0 |
