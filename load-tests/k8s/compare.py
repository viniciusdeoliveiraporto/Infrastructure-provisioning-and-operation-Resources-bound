#!/usr/bin/env python3
"""Junta results/<app>/<config>/resumo.csv em results/comparativo.md e um grafico de p95 por app."""
import csv, glob, os
from collections import defaultdict
import matplotlib; matplotlib.use("Agg"); import matplotlib.pyplot as plt
rows = defaultdict(dict)
for f in sorted(glob.glob("results/*/*/resumo.csv")):
    app, cfg = f.split("/")[1:3]
    if app.startswith("_"): continue
    rows[app][cfg] = list(csv.DictReader(open(f)))
md = []
for app, cfgs in rows.items():
    md += [f"\n### {app}\n", "| configuração | estágio (rps) | vazão real | p50 ms | p95 ms | p99 ms | erros | réplicas máx | CPU máx (m) | mem máx (Mi) | 404 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
    for cfg, rs in cfgs.items():
        for r in rs: md.append(f"| {cfg} | {r['estagio']} ({r['rps_alvo']}) | {r['rps_real']} | {r['p50']} | {r['p95']} | {r['p99']} | {r['erros']} | {r['replicas_max']} | {r['cpu_max_m']} | {r['mem_max_Mi']} | {r['n404']} |")
for app, cfgs in sorted((a + sufixo, {c: r for c, r in v.items() if c.endswith("-v3") and ("-sub" in c) == bool(sufixo)}) for a, v in rows.items() for sufixo in ("", "-sub")):
    if not cfgs: continue
    # graficos: so a rodada nova (-v3); sem barra = nenhuma requisicao com sucesso
    fig, ax = plt.subplots(figsize=(9, 4)); n = len(cfgs); ns = len(next(iter(cfgs.values())))
    for i, (cfg, rs) in enumerate(cfgs.items()):
        ax.bar([j + i * 0.8 / n for j in range(len(rs))], [float(r["p95"] or 0) for r in rs], 0.8 / n, label=cfg)
    ax.set_xticks([j + 0.4 for j in range(ns)]); ax.set_xticklabels([f"estágio {j}" for j in range(ns)]); ax.set_yscale("log"); ax.set_ylabel("latência p95 (ms)"); ax.set_title(f"{app}: p95 por configuração"); ax.legend(fontsize=7)
    fig.tight_layout(); fig.savefig(f"results/comparativo_{app}_p95.png", dpi=110); plt.close(fig)
open("results/comparativo.md", "w").write("\n".join(md) + "\n"); print("\n".join(md))
