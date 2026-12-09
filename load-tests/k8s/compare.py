#!/usr/bin/env python3
"""Compara as configuracoes de cada grupo: compare.py [results/<app>/<hpa|vpa> ...] (sem argumentos = todos).
Grava comparativo.md e comparativo.png na pasta do grupo."""
import csv, glob, os, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

if not sys.argv[1:]:
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
PANELS = [("p95_ms", "latência p95 (ms)"), ("concluidas_rps", "concluídas/s"), ("erros", "erros"),
          ("cpu_m", "CPU (m)"), ("mem_Mi", "memória (Mi)"), ("replicas_media", "réplicas prontas")]
for group in sys.argv[1:] or sorted(glob.glob("results/[!_]*/*")):
    runs = {os.path.basename(os.path.dirname(f)): list(csv.DictReader(open(f)))
            for f in sorted(glob.glob(f"{group}/*/resumo.csv"))}   # "baseline" vem antes de hpa-/vpa-
    if not runs:
        continue
    cols = list(next(iter(runs.values()))[0])
    md = [f"### {group}", "", "| config | " + " | ".join(cols) + " |", "|---" * (len(cols) + 1) + "|"]
    md += [f"| {c} | " + " | ".join(r[k] for k in cols) + " |" for c, rows in runs.items() for r in rows]
    open(f"{group}/comparativo.md", "w").write("\n".join(md) + "\n")
    fig, ax = plt.subplots(2, 3, figsize=(13, 7))
    for a, (key, title) in zip(ax.flat, PANELS):
        for i, (cfg, rows) in enumerate(runs.items()):
            by = {r["janela"]: r for r in rows}
            a.bar([j + i * 0.8 / len(runs) for j in range(2)],
                  [float(by[w][key] or 0) for w in ("pico_transicao", "pico_estavel")], 0.8 / len(runs), label=cfg)
        a.set_xticks([0.3, 1.3], ["transição", "estável"]); a.set_title(title, fontsize=10)
        if key == "p95_ms":
            a.set_yscale("log")
    fig.suptitle(f"{group}: estágio de pico")
    fig.legend(*ax.flat[0].get_legend_handles_labels(), loc="lower center", ncol=len(runs), fontsize=8)
    fig.tight_layout(rect=(0, 0.05, 1, 1)); fig.savefig(f"{group}/comparativo.png", dpi=110); plt.close(fig)
    print("\n".join(md))
