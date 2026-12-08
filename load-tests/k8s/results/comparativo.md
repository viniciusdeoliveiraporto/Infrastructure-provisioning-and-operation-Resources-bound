
### cpu

| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) | 404 |
|---|---|---|---|---|---|---|---|---|---|---|
| baseline-sub-v3 | 0 (0.5) | 0.24 | 24972 | 54561 | 55064 | 17 | 1 | 201.0 | 38.0 | 0 |
| baseline-sub-v3 | 1 (1.5) | 0.04 |  |  |  | 225 | 1 | 201.0 | 39.0 | 0 |
| baseline-sub-v3 | 2 (3.0) | 0.0 |  |  |  | 451 | 1 | 201.0 | 39.0 | 0 |
| baseline-sub-v3 | 3 (0.2) | 0.0 |  |  |  | 47 | 1 | 201.0 | 40.0 | 0 |
| baseline-v2-r2 | 0 (1.0) | 1.0 | 276 | 328 | 376 | 0 | 1 | 284.0 | 37.0 | 0 |
| baseline-v2-r2 | 1 (3.0) | 3.0 | 270 | 330 | 357 | 0 | 1 | 841.0 | 37.0 | 0 |
| baseline-v2-r2 | 2 (6.0) | 1.86 | 161993 | 301462 | 312710 | 0 | 1 | 1000.0 | 40.0 | 0 |
| baseline-v2-r2 | 3 (0.2) | 1.99 | 208732 | 307717 | 316781 | 0 | 0 | 999.0 | 40.0 | 0 |
| baseline-v2 | 0 (1.0) | 1.0 | 280 | 335 | 369 | 0 | 1 | 286.0 | 37.0 | 0 |
| baseline-v2 | 1 (3.0) | 3.0 | 267 | 319 | 342 | 0 | 1 | 815.0 | 37.0 | 0 |
| baseline-v2 | 2 (6.0) | 1.72 | 176440 | 321212 | 334824 | 0 | 1 | 999.0 | 40.0 | 0 |
| baseline-v2 | 3 (0.2) | 1.92 | 235151 | 327319 | 342822 | 0 | 0 | 999.0 | 40.0 | 0 |
| baseline-v3 | 0 (1.0) | 1.0 | 294 | 348 | 388 | 0 | 1 | 298.0 | 37.0 | 0 |
| baseline-v3 | 1 (3.0) | 3.0 | 273 | 336 | 427 | 0 | 1 | 842.0 | 37.0 | 0 |
| baseline-v3 | 2 (6.0) | 1.94 | 104936 | 183704 | 204390 | 218 | 1 | 995.0 | 40.0 | 0 |
| baseline-v3 | 3 (0.2) | 1.77 | 67782 | 175530 | 176822 | 15 | 1 | 999.0 | 40.0 | 0 |
| hpa-cpu-bound-60-v3 | 0 (1.0) | 1.0 | 282 | 336 | 364 | 0 | 1 | 298.0 | 37.0 | 0 |
| hpa-cpu-bound-60-v3 | 1 (3.0) | 3.0 | 275 | 351 | 448 | 0 | 3 | 1439.0 | 111.0 | 0 |
| hpa-cpu-bound-60-v3 | 2 (6.0) | 5.99 | 424 | 2131 | 4089 | 0 | 4 | 2210.0 | 148.0 | 0 |
| hpa-cpu-bound-60-v3 | 3 (0.2) | 0.21 | 282 | 344 | 382 | 0 | 4 | 1795.0 | 148.0 | 0 |
| hpa-cpu-bound-80-v3 | 0 (1.0) | 1.0 | 278 | 335 | 346 | 0 | 1 | 296.0 | 37.0 | 0 |
| hpa-cpu-bound-80-v3 | 1 (3.0) | 3.0 | 273 | 335 | 756 | 0 | 2 | 1186.0 | 74.0 | 0 |
| hpa-cpu-bound-80-v3 | 2 (6.0) | 5.98 | 512 | 6665 | 10753 | 0 | 4 | 2102.0 | 149.0 | 0 |
| hpa-cpu-bound-80-v3 | 3 (0.2) | 0.22 | 297 | 358 | 367 | 0 | 4 | 1678.0 | 149.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 0 (1.0) | 1.0 | 282 | 354 | 374 | 0 | 1 | 298.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 1 (3.0) | 3.0 | 269 | 329 | 375 | 0 | 1 | 836.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 2 (6.0) | 1.88 | 159759 | 295526 | 309158 | 0 | 1 | 998.0 | 40.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-aprendizado-v2 | 3 (0.2) | 1.97 | 205594 | 304852 | 307237 | 0 | 0 | 998.0 | 40.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-sub-aprendizado-v3 | 0 (0.5) | 0.5 | 275 | 361 | 476 | 0 | 1 | 142.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-sub-aprendizado-v3 | 1 (1.5) | 1.5 | 280 | 339 | 373 | 0 | 1 | 441.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-sub-aprendizado-v3 | 2 (3.0) | 3.0 | 270 | 334 | 392 | 0 | 1 | 837.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-memory-balanced-sub-aprendizado-v3 | 3 (0.2) | 0.2 | 286 | 342 | 359 | 0 | 1 | 821.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 0 (1.0) | 1.0 | 275 | 334 | 361 | 0 | 1 | 288.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 1 (3.0) | 3.0 | 272 | 332 | 403 | 0 | 1 | 834.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 2 (6.0) | 1.85 | 164686 | 297544 | 311742 | 0 | 1 | 998.0 | 40.0 | 0 |
| vpa-cpu-bound-cpu-priority-aprendizado-v2 | 3 (0.2) | 1.97 | 205798 | 302733 | 316004 | 0 | 0 | 999.0 | 40.0 | 0 |
| vpa-cpu-bound-cpu-priority-sub-aprendizado-v3 | 0 (0.5) | 0.5 | 281 | 338 | 364 | 0 | 1 | 174.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-priority-sub-aprendizado-v3 | 1 (1.5) | 1.5 | 281 | 337 | 365 | 0 | 1 | 443.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-priority-sub-aprendizado-v3 | 2 (3.0) | 3.0 | 267 | 327 | 346 | 0 | 1 | 827.0 | 37.0 | 0 |
| vpa-cpu-bound-cpu-priority-sub-aprendizado-v3 | 3 (0.2) | 0.2 | 279 | 335 | 349 | 0 | 1 | 776.0 | 37.0 | 0 |

### io

| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) | 404 |
|---|---|---|---|---|---|---|---|---|---|---|
| baseline-alta-r2 | 0 (10.0) | 10.0 | 10 | 14 | 16 | 0 | 1 | 74.0 | 39.0 | 0 |
| baseline-alta-r2 | 1 (40.0) | 39.97 | 10 | 18 | 36 | 0 | 1 | 403.0 | 57.0 | 0 |
| baseline-alta-r2 | 2 (80.0) | 79.92 | 15 | 290 | 618 | 0 | 1 | 830.0 | 180.0 | 0 |
| baseline-alta-r2 | 3 (1.0) | 1.07 | 29 | 47 | 109 | 0 | 1 | 850.0 | 191.0 | 0 |
| baseline-alta | 0 (10.0) | 10.0 | 10 | 14 | 19 | 0 | 1 | 69.0 | 39.0 | 0 |
| baseline-alta | 1 (40.0) | 39.97 | 8 | 16 | 94 | 0 | 1 | 385.0 | 59.0 | 0 |
| baseline-alta | 2 (80.0) | 79.97 | 19 | 698 | 1117 | 0 | 1 | 852.0 | 193.0 | 0 |
| baseline-alta | 3 (1.0) | 1.04 | 22 | 46 | 111 | 0 | 1 | 891.0 | 203.0 | 0 |
| baseline-v3 | 0 (10.0) | 10.0 | 9 | 12 | 16 | 0 | 1 | 132.0 | 37.0 | 0 |
| baseline-v3 | 1 (40.0) | 39.97 | 10 | 18 | 43 | 0 | 1 | 370.0 | 54.0 | 0 |
| baseline-v3 | 2 (80.0) | 79.88 | 25 | 437 | 758 | 0 | 1 | 862.0 | 180.0 | 0 |
| baseline-v3 | 3 (1.0) | 1.1 | 11 | 45 | 105 | 0 | 1 | 884.0 | 196.0 | 0 |
| hpa-io-bound-cpu-60-v3 | 0 (10.0) | 10.0 | 9 | 13 | 25 | 0 | 1 | 125.0 | 38.0 | 0 |
| hpa-io-bound-cpu-60-v3 | 1 (40.0) | 39.93 | 10 | 19 | 46 | 0 | 3 | 557.0 | 130.0 | 0 |
| hpa-io-bound-cpu-60-v3 | 2 (80.0) | 80.01 | 16 | 52 | 274 | 0 | 5 | 1105.0 | 274.0 | 0 |
| hpa-io-bound-cpu-60-v3 | 3 (1.0) | 1.04 | 11 | 40 | 45 | 0 | 5 | 1105.0 | 285.0 | 0 |
| hpa-io-bound-memory-70-v3 | 0 (10.0) | 10.0 | 9 | 13 | 17 | 0 | 1 | 146.0 | 38.0 | 0 |
| hpa-io-bound-memory-70-v3 | 1 (40.0) | 39.97 | 10 | 21 | 201 | 0 | 1 | 399.0 | 59.0 | 0 |
| hpa-io-bound-memory-70-v3 | 2 (80.0) | 79.96 | 16 | 96 | 342 | 0 | 3 | 1271.0 | 242.0 | 0 |
| hpa-io-bound-memory-70-v3 | 3 (1.0) | 1.05 | 20 | 42 | 258 | 0 | 3 | 1271.0 | 251.0 | 0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 0 (10.0) | 10.0 | 10 | 15 | 22 | 0 | 1 | 71.0 | 38.0 | 0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 1 (40.0) | 39.97 | 9 | 17 | 31 | 0 | 1 | 405.0 | 57.0 | 0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 2 (80.0) | 79.95 | 20 | 552 | 829 | 0 | 1 | 813.0 | 181.0 | 0 |
| vpa-io-bound-cpu-memory-balanced-aprendizado-alta | 3 (1.0) | 1.05 | 15 | 45 | 288 | 0 | 1 | 914.0 | 191.0 | 0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 0 (10.0) | 10.0 | 10 | 14 | 17 | 0 | 1 | 74.0 | 38.0 | 0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 1 (40.0) | 39.97 | 9 | 17 | 31 | 0 | 1 | 378.0 | 56.0 | 0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 2 (80.0) | 79.43 | 18 | 324 | 678 | 0 | 1 | 829.0 | 181.0 | 0 |
| vpa-io-bound-memory-priority-aprendizado-alta | 3 (1.0) | 1.38 | 28 | 44 | 157 | 0 | 1 | 829.0 | 189.0 | 0 |

### mem

| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) | 404 |
|---|---|---|---|---|---|---|---|---|---|---|
| baseline-v2-r2 | 0 (20.0) | 20.0 | 3 | 4 | 6 | 0 | 1 | 34.0 | 37.0 | 0 |
| baseline-v2-r2 | 1 (50.0) | 49.99 | 2 | 4 | 5 | 0 | 1 | 75.0 | 159.0 | 0 |
| baseline-v2-r2 | 2 (90.0) | 89.97 | 2 | 3 | 5 | 0 | 1 | 123.0 | 278.0 | 0 |
| baseline-v2-r2 | 3 (5.0) | 5.04 | 2 | 4 | 5 | 0 | 1 | 125.0 | 300.0 | 0 |
| baseline-v2 | 0 (20.0) | 20.0 | 3 | 4 | 6 | 0 | 1 | 32.0 | 42.0 | 0 |
| baseline-v2 | 1 (50.0) | 49.99 | 2 | 4 | 5 | 0 | 1 | 72.0 | 156.0 | 0 |
| baseline-v2 | 2 (90.0) | 89.98 | 2 | 4 | 5 | 0 | 1 | 128.0 | 292.0 | 0 |
| baseline-v2 | 3 (5.0) | 5.03 | 2 | 4 | 5 | 0 | 1 | 117.0 | 312.0 | 0 |
| baseline-v3 | 0 (20.0) | 20.0 | 4 | 6 | 8 | 0 | 1 | 45.0 | 35.0 | 0 |
| baseline-v3 | 1 (50.0) | 49.99 | 4 | 6 | 7 | 0 | 1 | 104.0 | 162.0 | 0 |
| baseline-v3 | 2 (90.0) | 89.98 | 3 | 5 | 7 | 0 | 1 | 177.0 | 297.0 | 0 |
| baseline-v3 | 3 (5.0) | 5.03 | 4 | 5 | 8 | 0 | 1 | 157.0 | 310.0 | 0 |
| hpa-memory-bound-60-v3 | 0 (20.0) | 20.0 | 4 | 6 | 8 | 0 | 1 | 46.0 | 37.0 | 0 |
| hpa-memory-bound-60-v3 | 1 (50.0) | 49.99 | 4 | 6 | 7 | 0 | 1 | 102.0 | 158.0 | 0 |
| hpa-memory-bound-60-v3 | 2 (90.0) | 69.19 | 3 | 5 | 7 | 0 | 3 | 166.0 | 354.0 | 3120 |
| hpa-memory-bound-60-v3 | 3 (5.0) | 3.38 | 4 | 6 | 7 | 0 | 3 | 151.0 | 425.0 | 396 |
| hpa-memory-bound-80-v3 | 0 (20.0) | 20.0 | 4 | 6 | 8 | 0 | 1 | 48.0 | 35.0 | 0 |
| hpa-memory-bound-80-v3 | 1 (50.0) | 49.99 | 4 | 6 | 8 | 0 | 1 | 105.0 | 168.0 | 0 |
| hpa-memory-bound-80-v3 | 2 (90.0) | 76.77 | 3 | 5 | 7 | 0 | 2 | 199.0 | 342.0 | 1985 |
| hpa-memory-bound-80-v3 | 3 (5.0) | 4.0 | 4 | 5 | 7 | 0 | 2 | 157.0 | 377.0 | 245 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 0 (20.0) | 20.0 | 3 | 4 | 6 | 0 | 1 | 34.0 | 37.0 | 0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 1 (50.0) | 49.99 | 2 | 4 | 5 | 0 | 1 | 69.0 | 164.0 | 0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 2 (90.0) | 89.98 | 2 | 4 | 5 | 0 | 1 | 124.0 | 282.0 | 0 |
| vpa-memory-bound-cpu-memory-balanced-aprendizado-v2 | 3 (5.0) | 5.03 | 3 | 4 | 6 | 0 | 1 | 129.0 | 305.0 | 0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 0 (20.0) | 20.0 | 3 | 4 | 6 | 0 | 1 | 33.0 | 40.0 | 0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 1 (50.0) | 49.99 | 2 | 4 | 5 | 0 | 1 | 73.0 | 152.0 | 0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 2 (90.0) | 89.97 | 2 | 4 | 5 | 0 | 1 | 127.0 | 293.0 | 0 |
| vpa-memory-bound-memory-priority-aprendizado-v2 | 3 (5.0) | 5.04 | 3 | 5 | 7 | 0 | 1 | 115.0 | 310.0 | 0 |
