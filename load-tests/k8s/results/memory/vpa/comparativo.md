### results/memory/vpa

| config | janela | inicio_s | fim_s | ofertado_rps | concluidas_rps | erros | n404 | p50_ms | p95_ms | p99_ms | cpu_m | mem_Mi | replicas_media | replicas_max | throttled_pct | restarts | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | estagio_1 | 0 | 120 | 20 | 20.0 | 0 | 0 | 4 | 6 | 8 | 34.4 | 26.7 | 1.0 | 1 | 0.0 | 0 | 0 |
| baseline | pico_transicao | 120 | 240 | 100 | 94.34 | 233 | 441 | 3 | 5 | 7 | 154.1 | 149.7 | 1.0 | 1 | 0.0 | 1 | 1 |
| baseline | pico_estavel | 300 | 480 | 100 | 66.37 | 196 | 5857 | 3 | 6 | 7739 | 160.4 | 144.0 | 1.0 | 1 | 0.0 | 1 | 1 |
| baseline | estagio_3 | 480 | 660 | 10 | 8.22 | 0 | 327 | 4 | 6 | 8 | 36.9 | 236.2 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-160mi | estagio_1 | 0 | 120 | 20 | 20.0 | 0 | 0 | 4 | 6 | 8 | 39.4 | 23.8 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-160mi | pico_transicao | 120 | 240 | 100 | 99.95 | 0 | 0 | 3 | 5 | 7 | 162.7 | 151.6 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-160mi | pico_estavel | 300 | 480 | 100 | 67.72 | 203 | 5608 | 3 | 6 | 7638 | 162.6 | 162.7 | 0.9 | 1 | 0.0 | 1 | 1 |
| vpa-memory-bound-max-mem-160mi | estagio_3 | 480 | 660 | 10 | 5.66 | 0 | 789 | 4 | 6 | 8 | 37.3 | 106.2 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-1gi | estagio_1 | 0 | 120 | 20 | 20.0 | 0 | 0 | 4 | 6 | 7 | 39.5 | 27.4 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-1gi | pico_transicao | 120 | 240 | 100 | 99.96 | 0 | 0 | 3 | 5 | 6 | 157.4 | 149.7 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-1gi | pico_estavel | 300 | 480 | 100 | 100.0 | 0 | 0 | 3 | 5 | 6 | 175.1 | 396.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-memory-bound-max-mem-1gi | estagio_3 | 480 | 660 | 10 | 10.04 | 0 | 0 | 4 | 5 | 7 | 51.5 | 451.0 | 1.0 | 1 | 0.0 | 0 | 0 |
