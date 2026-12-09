### results/io/vpa

| config | janela | inicio_s | fim_s | ofertado_rps | concluidas_rps | erros | n404 | p50_ms | p95_ms | p99_ms | cpu_m | mem_Mi | replicas_media | replicas_max | throttled_pct | restarts | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | estagio_1 | 0 | 120 | 10 | 10.0 | 0 | 0 | 8 | 13 | 25 | 58.6 | 36.9 | 1.0 | 1 | 2.2 | 0 | 0 |
| baseline | pico_transicao | 120 | 240 | 70 | 40.19 | 2415 | 0 | 27531 | 31982 | 32179 | 260.5 | 52.3 | 1.0 | 1 | 97.9 | 0 | 0 |
| baseline | pico_estavel | 300 | 480 | 70 | 36.25 | 6060 | 0 | 31711 | 32150 | 32306 | 299.3 | 59.4 | 1.0 | 1 | 93.2 | 0 | 0 |
| baseline | estagio_3 | 480 | 660 | 5 | 11.44 | 2 | 0 | 14 | 24994 | 31174 | 136.8 | 60.8 | 1.0 | 1 | 20.3 | 0 | 0 |
| vpa-io-bound-max-cpu-1 | estagio_1 | 0 | 120 | 10 | 10.0 | 0 | 0 | 9 | 12 | 18 | 64.6 | 37.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-io-bound-max-cpu-1 | pico_transicao | 120 | 240 | 70 | 69.93 | 0 | 0 | 9 | 19 | 216 | 411.9 | 47.4 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-io-bound-max-cpu-1 | pico_estavel | 300 | 480 | 70 | 70.0 | 0 | 0 | 9 | 20 | 174 | 518.7 | 57.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-io-bound-max-cpu-1 | estagio_3 | 480 | 660 | 5 | 5.05 | 0 | 0 | 10 | 17 | 22 | 119.4 | 58.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-io-bound-max-cpu-200m | estagio_1 | 0 | 120 | 10 | 10.0 | 0 | 0 | 9 | 12 | 55 | 64.9 | 37.6 | 1.0 | 1 | 2.7 | 0 | 0 |
| vpa-io-bound-max-cpu-200m | pico_transicao | 120 | 240 | 70 | 54.56 | 233 | 0 | 13896 | 31159 | 31374 | 357.9 | 54.3 | 1.0 | 1 | 97.4 | 0 | 0 |
| vpa-io-bound-max-cpu-200m | pico_estavel | 300 | 480 | 70 | 49.76 | 3751 | 0 | 31264 | 31602 | 31738 | 396.1 | 60.5 | 1.0 | 1 | 98.1 | 0 | 0 |
| vpa-io-bound-max-cpu-200m | estagio_3 | 480 | 660 | 5 | 13.58 | 3 | 0 | 12 | 23976 | 30479 | 166.4 | 61.8 | 1.0 | 1 | 19.4 | 0 | 0 |
