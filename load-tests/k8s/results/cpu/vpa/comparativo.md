### results/cpu/vpa

| config | janela | inicio_s | fim_s | ofertado_rps | concluidas_rps | erros | n404 | p50_ms | p95_ms | p99_ms | cpu_m | mem_Mi | replicas_media | replicas_max | throttled_pct | restarts | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| baseline | estagio_1 | 0 | 120 | 0.3 | 0.3 | 0 | 0 | 2298 | 2636 | 2663 | 125.6 | 37.0 | 1.0 | 1 | 79.1 | 0 | 0 |
| baseline | pico_transicao | 120 | 240 | 2.5 | 0.3 | 230 | 0 | 70762 | 80861 | 87868 | 190.6 | 37.8 | 1.0 | 1 | 99.7 | 0 | 0 |
| baseline | pico_estavel | 300 | 480 | 2.5 | 0.36 | 385 | 0 | 75769 | 83568 | 87065 | 200.3 | 38.0 | 1.0 | 1 | 99.8 | 0 | 0 |
| baseline | estagio_3 | 480 | 660 | 0.2 | 0.36 | 8 | 0 | 25970 | 79865 | 83479 | 177.0 | 37.7 | 1.0 | 1 | 89.5 | 0 | 0 |
| vpa-cpu-bound-max-cpu-1 | estagio_1 | 0 | 120 | 0.3 | 0.3 | 0 | 0 | 284 | 352 | 375 | 79.4 | 37.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-cpu-bound-max-cpu-1 | pico_transicao | 120 | 240 | 2.5 | 2.44 | 0 | 0 | 278 | 334 | 362 | 588.4 | 37.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-cpu-bound-max-cpu-1 | pico_estavel | 300 | 480 | 2.5 | 2.5 | 0 | 0 | 276 | 335 | 354 | 689.3 | 37.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-cpu-bound-max-cpu-1 | estagio_3 | 480 | 660 | 0.2 | 0.25 | 0 | 0 | 278 | 326 | 372 | 182.0 | 37.0 | 1.0 | 1 | 0.0 | 0 | 0 |
| vpa-cpu-bound-max-cpu-250m | estagio_1 | 0 | 120 | 0.3 | 0.3 | 0 | 0 | 706 | 822 | 826 | 94.6 | 37.0 | 1.0 | 1 | 30.3 | 0 | 0 |
| vpa-cpu-bound-max-cpu-250m | pico_transicao | 120 | 240 | 2.5 | 0.93 | 133 | 0 | 43335 | 48541 | 49586 | 436.5 | 37.8 | 1.0 | 1 | 99.9 | 0 | 0 |
| vpa-cpu-bound-max-cpu-250m | pico_estavel | 300 | 480 | 2.5 | 1.07 | 262 | 0 | 44641 | 48026 | 48930 | 500.2 | 38.0 | 1.0 | 1 | 100.0 | 0 | 0 |
| vpa-cpu-bound-max-cpu-250m | estagio_3 | 480 | 660 | 0.2 | 0.47 | 5 | 0 | 735 | 45080 | 46824 | 262.8 | 37.4 | 1.0 | 1 | 52.0 | 0 | 0 |
