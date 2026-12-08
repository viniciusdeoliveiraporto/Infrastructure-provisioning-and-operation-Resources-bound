
### cpu

| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) |
|---|---|---|---|---|---|---|---|---|---|
| baseline-v2-r2 | 0 (1.0) | 1.0 | 276 | 328 | 376 | 0 | 1 | 284.0 | 37.0 |
| baseline-v2-r2 | 1 (3.0) | 3.01 | 270 | 330 | 357 | 0 | 1 | 841.0 | 37.0 |
| baseline-v2-r2 | 2 (6.0) | 6.0 | 161993 | 301462 | 312710 | 0 | 1 | 1000.0 | 40.0 |
| baseline-v2-r2 | 3 (0.2) | 0.2 | 208732 | 307717 | 316781 | 0 | 0 | 999.0 | 40.0 |
| baseline-v2 | 0 (1.0) | 1.0 | 280 | 335 | 369 | 0 | 1 | 286.0 | 37.0 |
| baseline-v2 | 1 (3.0) | 3.01 | 267 | 319 | 342 | 0 | 1 | 815.0 | 37.0 |
| baseline-v2 | 2 (6.0) | 6.0 | 176440 | 321212 | 334824 | 0 | 1 | 999.0 | 40.0 |
| baseline-v2 | 3 (0.2) | 0.2 | 235151 | 327319 | 342822 | 0 | 0 | 999.0 | 40.0 |
| hpa-cpu-bound-60-v2-r2 | 0 (1.0) | 1.0 | 278 | 327 | 375 | 0 | 1 | 295.0 | 37.0 |
| hpa-cpu-bound-60-v2-r2 | 1 (3.0) | 3.01 | 274 | 329 | 369 | 0 | 4 | 1067.0 | 148.0 |
| hpa-cpu-bound-60-v2-r2 | 2 (6.0) | 6.0 | 328 | 1033 | 1781 | 0 | 5 | 1960.0 | 185.0 |
| hpa-cpu-bound-60-v2-r2 | 3 (0.2) | 0.2 | 303 | 354 | 377 | 0 | 5 | 1657.0 | 185.0 |
| hpa-cpu-bound-60-v2 | 0 (1.0) | 1.0 | 272 | 324 | 364 | 0 | 1 | 276.0 | 37.0 |
| hpa-cpu-bound-60-v2 | 1 (3.0) | 3.01 | 269 | 317 | 351 | 0 | 3 | 1228.0 | 111.0 |
| hpa-cpu-bound-60-v2 | 2 (6.0) | 6.0 | 327 | 1097 | 1870 | 0 | 5 | 1926.0 | 185.0 |
| hpa-cpu-bound-60-v2 | 3 (0.2) | 0.2 | 279 | 326 | 444 | 0 | 5 | 1704.0 | 185.0 |
| hpa-cpu-bound-80-v2 | 0 (1.0) | 1.0 | 276 | 325 | 352 | 0 | 1 | 292.0 | 37.0 |
| hpa-cpu-bound-80-v2 | 1 (3.0) | 3.01 | 270 | 327 | 348 | 0 | 2 | 1050.0 | 74.0 |
| hpa-cpu-bound-80-v2 | 2 (6.0) | 6.0 | 18957 | 31962 | 34285 | 0 | 3 | 2053.0 | 115.0 |
| hpa-cpu-bound-80-v2 | 3 (0.2) | 0.2 | 299 | 17839 | 28638 | 0 | 4 | 1873.0 | 150.0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 0 (1.0) | 1.0 | 282 | 354 | 374 | 0 | 1 | 298.0 | 37.0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 1 (3.0) | 3.01 | 269 | 329 | 375 | 0 | 1 | 836.0 | 37.0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 2 (6.0) | 6.0 | 159759 | 295526 | 309158 | 0 | 1 | 998.0 | 40.0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 3 (0.2) | 0.2 | 205594 | 304852 | 307237 | 0 | 0 | 998.0 | 40.0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 0 (1.0) | 1.0 | 275 | 334 | 361 | 0 | 1 | 288.0 | 37.0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 1 (3.0) | 3.01 | 272 | 332 | 403 | 0 | 1 | 834.0 | 37.0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 2 (6.0) | 6.0 | 164686 | 297544 | 311742 | 0 | 1 | 998.0 | 40.0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 3 (0.2) | 0.2 | 205798 | 302733 | 316004 | 0 | 0 | 999.0 | 40.0 |

### io

| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) |
|---|---|---|---|---|---|---|---|---|---|
| baseline-alta-r2 | 0 (10.0) | 10.01 | 10 | 14 | 16 | 0 | 1 | 74.0 | 39.0 |
| baseline-alta-r2 | 1 (40.0) | 40.0 | 10 | 18 | 36 | 0 | 1 | 403.0 | 57.0 |
| baseline-alta-r2 | 2 (80.0) | 80.0 | 15 | 290 | 618 | 0 | 1 | 830.0 | 180.0 |
| baseline-alta-r2 | 3 (1.0) | 1.0 | 29 | 47 | 109 | 0 | 1 | 850.0 | 191.0 |
| baseline-alta | 0 (10.0) | 10.01 | 10 | 14 | 19 | 0 | 1 | 69.0 | 39.0 |
| baseline-alta | 1 (40.0) | 40.0 | 8 | 16 | 94 | 0 | 1 | 385.0 | 59.0 |
| baseline-alta | 2 (80.0) | 80.0 | 19 | 698 | 1117 | 0 | 1 | 852.0 | 193.0 |
| baseline-alta | 3 (1.0) | 1.0 | 22 | 46 | 111 | 0 | 1 | 891.0 | 203.0 |
| hpa-io-bound-cpu-60-alta-r2 | 0 (10.0) | 10.01 | 11 | 15 | 18 | 0 | 1 | 104.0 | 38.0 |
| hpa-io-bound-cpu-60-alta-r2 | 1 (40.0) | 40.0 | 10 | 18 | 35 | 0 | 3 | 451.0 | 128.0 |
| hpa-io-bound-cpu-60-alta-r2 | 2 (80.0) | 80.0 | 18 | 379 | 833 | 0 | 5 | 829.0 | 313.0 |
| hpa-io-bound-cpu-60-alta-r2 | 3 (1.0) | 1.0 | 13 | 47 | 101 | 0 | 5 | 865.0 | 330.0 |
| hpa-io-bound-cpu-60-alta | 0 (10.0) | 10.01 | 10 | 13 | 19 | 0 | 1 | 174.0 | 39.0 |
| hpa-io-bound-cpu-60-alta | 1 (40.0) | 40.0 | 8 | 17 | 139 | 0 | 2 | 371.0 | 95.0 |
| hpa-io-bound-cpu-60-alta | 2 (80.0) | 80.0 | 17 | 386 | 757 | 0 | 5 | 899.0 | 322.0 |
| hpa-io-bound-cpu-60-alta | 3 (1.0) | 1.0 | 34 | 56 | 249 | 0 | 5 | 862.0 | 333.0 |
| hpa-io-bound-memory-70-alta | 0 (10.0) | 10.01 | 9 | 13 | 17 | 0 | 1 | 155.0 | 38.0 |
| hpa-io-bound-memory-70-alta | 1 (40.0) | 40.0 | 9 | 17 | 28 | 0 | 1 | 375.0 | 57.0 |
| hpa-io-bound-memory-70-alta | 2 (80.0) | 80.0 | 19 | 764 | 2115 | 0 | 3 | 932.0 | 262.0 |
| hpa-io-bound-memory-70-alta | 3 (1.0) | 1.0 | 22 | 40 | 74 | 0 | 3 | 912.0 | 277.0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 0 (10.0) | 10.01 | 10 | 15 | 22 | 0 | 1 | 71.0 | 38.0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 1 (40.0) | 40.0 | 9 | 17 | 31 | 0 | 1 | 405.0 | 57.0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 2 (80.0) | 80.0 | 20 | 552 | 829 | 0 | 1 | 813.0 | 181.0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 3 (1.0) | 1.0 | 15 | 45 | 288 | 0 | 1 | 914.0 | 191.0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 0 (10.0) | 10.01 | 10 | 14 | 17 | 0 | 1 | 74.0 | 38.0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 1 (40.0) | 40.0 | 9 | 17 | 31 | 0 | 1 | 378.0 | 56.0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 2 (80.0) | 80.0 | 18 | 324 | 678 | 0 | 1 | 829.0 | 181.0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 3 (1.0) | 1.0 | 28 | 44 | 157 | 0 | 1 | 829.0 | 189.0 |

### mem

| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) |
|---|---|---|---|---|---|---|---|---|---|
| baseline-v2-r2 | 0 (20.0) | 20.01 | 3 | 4 | 6 | 0 | 1 | 34.0 | 37.0 |
| baseline-v2-r2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 75.0 | 159.0 |
| baseline-v2-r2 | 2 (90.0) | 90.01 | 2 | 3 | 5 | 0 | 1 | 123.0 | 278.0 |
| baseline-v2-r2 | 3 (5.0) | 5.0 | 2 | 4 | 5 | 0 | 1 | 125.0 | 300.0 |
| baseline-v2 | 0 (20.0) | 20.01 | 3 | 4 | 6 | 0 | 1 | 32.0 | 42.0 |
| baseline-v2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 72.0 | 156.0 |
| baseline-v2 | 2 (90.0) | 90.01 | 2 | 4 | 5 | 0 | 1 | 128.0 | 292.0 |
| baseline-v2 | 3 (5.0) | 5.0 | 2 | 4 | 5 | 0 | 1 | 117.0 | 312.0 |
| hpa-memory-bound-60-v2-r2 | 0 (20.0) | 20.01 | 3 | 4 | 6 | 0 | 1 | 32.0 | 39.0 |
| hpa-memory-bound-60-v2-r2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 71.0 | 147.0 |
| hpa-memory-bound-60-v2-r2 | 2 (90.0) | 90.01 | 2 | 4 | 5 | 0 | 2 | 132.0 | 300.0 |
| hpa-memory-bound-60-v2-r2 | 3 (5.0) | 5.0 | 3 | 4 | 5 | 0 | 2 | 121.0 | 320.0 |
| hpa-memory-bound-60-v2 | 0 (20.0) | 20.01 | 2 | 4 | 5 | 0 | 1 | 29.0 | 35.0 |
| hpa-memory-bound-60-v2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 70.0 | 156.0 |
| hpa-memory-bound-60-v2 | 2 (90.0) | 90.01 | 2 | 3 | 5 | 0 | 2 | 115.0 | 288.0 |
| hpa-memory-bound-60-v2 | 3 (5.0) | 5.0 | 2 | 4 | 4 | 0 | 2 | 125.0 | 307.0 |
| hpa-memory-bound-80-v2 | 0 (20.0) | 20.01 | 2 | 4 | 5 | 0 | 1 | 31.0 | 38.0 |
| hpa-memory-bound-80-v2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 74.0 | 165.0 |
| hpa-memory-bound-80-v2 | 2 (90.0) | 90.01 | 2 | 4 | 177 | 0 | 2 | 137.0 | 292.0 |
| hpa-memory-bound-80-v2 | 3 (5.0) | 5.0 | 3 | 4 | 5 | 0 | 2 | 122.0 | 312.0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 0 (20.0) | 20.01 | 3 | 4 | 6 | 0 | 1 | 34.0 | 37.0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 69.0 | 164.0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 2 (90.0) | 90.01 | 2 | 4 | 5 | 0 | 1 | 124.0 | 282.0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 3 (5.0) | 5.0 | 3 | 4 | 6 | 0 | 1 | 129.0 | 305.0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 0 (20.0) | 20.01 | 3 | 4 | 6 | 0 | 1 | 33.0 | 40.0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 1 (50.0) | 50.01 | 2 | 4 | 5 | 0 | 1 | 73.0 | 152.0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 2 (90.0) | 90.01 | 2 | 4 | 5 | 0 | 1 | 127.0 | 293.0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 3 (5.0) | 5.0 | 3 | 5 | 7 | 0 | 1 | 115.0 | 310.0 |
