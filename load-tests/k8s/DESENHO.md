# Desenho dos experimentos

## Capacidade medida de 1 réplica (`calibrate.sh`)

| App | Recursos | Aguenta | Satura | Gargalo |
|---|---|---|---|---|
| cpu-bound | limit 1 CPU | 3 req/s | 3,5 req/s | CPU (94% dos períodos com throttling) |
| cpu-bound | limit 200m | 0,3 req/s | 0,6 req/s | CPU |
| io-bound | limit 1 CPU | 120 req/s | 160 req/s | CPU (não disco) |
| io-bound | limit 300m | 20 req/s | 40 req/s | CPU |
| memory-bound | limit 256Mi, 6000 chaves de 64 KB | 50 req/s | 100 req/s | memória (OOMKilled) |
| memory-bound | limit 200m CPU | 100 req/s | 200 req/s | CPU |

## Regras

- Cada par de políticas muda **uma** coisa.
- Estágios: baixa 120 s, pico 360 s, descida 180 s. Relatar separado a **transição** (primeiros 120 s do pico) e o
  **regime estável** (últimos 180 s do pico).
- No máximo 4 réplicas (a 5ª não cabe na VM).
- VPA: histórico (checkpoints) apagado antes de **toda** execução; aprendizado de 10 min com a carga de pico.
- VPA começa sub-provisionado, com `RequestsAndLimits` (o limit acompanha o request) e baseline próprio.

## Execuções

| Grupo | Início (request / limit) | Estágios req/s | Configurações | A diferença entre elas |
|---|---|---|---|---|
| cpu HPA | manifest (500m / 1) | 1,5 → 5 → 0,5 | baseline, CPU 50%, CPU 90% | só o alvo (mesmo `behavior`) |
| cpu VPA | 100m / 200m | 0,3 → 2,5 → 0,2 | baseline, maxAllowed cpu 250m, maxAllowed cpu 1 | só o teto |
| memory VPA | 128Mi / 256Mi, 6000 chaves | 20 → 100 → 10 | baseline, maxAllowed mem 160Mi, maxAllowed mem 1Gi | só o teto |
| io HPA | manifest (250m / 1) | 60 → 180 → 10 | baseline, CPU 60%, memória 70% | a métrica |
| io VPA | cpu 150m / 300m | 10 → 60 → 5 | baseline, maxAllowed cpu 200m, maxAllowed cpu 1 | só o teto |
| memory HPA | 128Mi / 256Mi, 4000 chaves | 20 → 100 → 10 | baseline (o do memory VPA), memória 60%, memória 80% | só o alvo |

io-bound: o número de arquivos precisa ficar limitado (a leitura varre o diretório inteiro), senão não há regime estável.

Ordem de execução: cpu HPA, cpu VPA, memory VPA, io HPA, io VPA, memory HPA.

## Ajustes após a revisão crítica (valem sobre o texto acima)

1. io: manter só os 2000 arquivos mais novos (limpeza a cada 5 s); GETs escolhem entre os 500 ids mais recentes.
2. Gerador: requisição que esperou mais de 30 s na fila não é enviada e conta como erro.
3. cpu (HPA e VPA, inclusive aprendizado): 16 workers. io: 64.
4. VPA controla um só recurso (`cpu` em cpu e io, `memory` em memory), `RequestsAndLimits`, mesmo `minAllowed` no par
   (cpu 100m, memória 128Mi).
5. memory VPA: 4000 chaves (não 6000). Baseline e teto 160Mi devem entrar em OOM: comparar reinícios, 404 e erros.
6. io VPA: estágios 10 → 70 → 5.
7. Sonda de prontidão relaxada em todas as execuções; checkpoints do VPA apagados antes de toda execução VPA;
   aprendizado de 600 s na taxa de pico.
