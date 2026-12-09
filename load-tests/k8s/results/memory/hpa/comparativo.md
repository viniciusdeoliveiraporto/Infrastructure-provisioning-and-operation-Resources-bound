### results/memory/hpa

| config | janela | inicio_s | fim_s | ofertado_rps | concluidas_rps | erros | n404 | p50_ms | p95_ms | p99_ms | cpu_m | mem_Mi | replicas_media | replicas_max | throttled_pct | restarts | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | estagio_1 | 0 | 120 | 20 | 20.0 | 0 | 0 | 4 | 6 | 8 | 34.4 | 26.7 | 1.0 | 1 | 0.0 | 0 | 0 |
| baseline | pico_transicao | 120 | 240 | 100 | 94.34 | 233 | 441 | 3 | 5 | 7 | 154.1 | 149.7 | 1.0 | 1 | 0.0 | 1 | 1 |
| baseline | pico_estavel | 300 | 480 | 100 | 66.37 | 196 | 5857 | 3 | 6 | 7739 | 160.4 | 144.0 | 1.0 | 1 | 0.0 | 1 | 1 |
| baseline | estagio_3 | 480 | 660 | 10 | 8.22 | 0 | 327 | 4 | 6 | 8 | 36.9 | 236.2 | 1.0 | 1 | 0.0 | 0 | 0 |
| hpa-memory-bound-60 | estagio_1 | 0 | 120 | 20 | 20.0 | 0 | 0 | 4 | 6 | 7 | 34.8 | 25.9 | 1.0 | 1 | 0.0 | 0 | 0 |
| hpa-memory-bound-60 | pico_transicao | 120 | 240 | 100 | 78.88 | 0 | 2528 | 3 | 5 | 6 | 142.7 | 150.3 | 2.0 | 4 | 0.0 | 0 | 0 |
| hpa-memory-bound-60 | pico_estavel | 300 | 480 | 100 | 61.0 | 40 | 6980 | 3 | 5 | 7 | 166.0 | 500.2 | 4.0 | 4 | 0.0 | 1 | 1 |
| hpa-memory-bound-60 | estagio_3 | 480 | 660 | 10 | 6.08 | 0 | 714 | 4 | 5 | 6 | 45.3 | 532.8 | 4.0 | 4 | 0.0 | 0 | 0 |
| hpa-memory-bound-80 | estagio_1 | 0 | 120 | 20 | 20.0 | 0 | 0 | 4 | 6 | 7 | 36.8 | 26.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| hpa-memory-bound-80 | pico_transicao | 120 | 240 | 100 | 85.92 | 0 | 1683 | 3 | 5 | 7 | 153.6 | 168.5 | 1.6 | 3 | 0.0 | 0 | 0 |
| hpa-memory-bound-80 | pico_estavel | 300 | 480 | 100 | 54.12 | 0 | 8259 | 3 | 5 | 7 | 160.6 | 317.8 | 3.7 | 4 | 0.0 | 0 | 0 |
| hpa-memory-bound-80 | estagio_3 | 480 | 660 | 10 | 5.83 | 0 | 759 | 4 | 6 | 8 | 44.5 | 526.0 | 4.0 | 4 | 0.0 | 0 | 0 |
