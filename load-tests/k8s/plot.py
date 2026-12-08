#!/usr/bin/env python3
"""Gera graficos e resumo de uma execucao: plot.py results/<app>/<config> [...]"""
import csv, sys, os
from collections import defaultdict
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

def rnd(v): return round(v) if v == v else ""  # NaN (estagio sem nenhuma resposta ok) vira vazio

def pct(l, p): l = sorted(l); return l[min(len(l) - 1, int(len(l) * p))] if l else float("nan")

def cpu_m(x): return float(x[:-1]) if x.endswith("m") else float(x) * 1000
def mem_mi(x): return float(x[:-2]) if x.endswith("Mi") else float(x[:-2]) * 1024 if x.endswith("Gi") else float(x) / 2**20

def load(d):
    req = list(csv.DictReader(open(f"{d}/requests.csv")))
    stages = [(float(x.split(":")[0]), float(x.split(":")[1])) for x in open(f"{d}/stages.txt").read().strip().split(",")]
    cl = defaultdict(list)
    for line in open(f"{d}/cluster.log"):
        p = line.strip().split("|")
        if len(p) >= 4: cl[p[1]].append([int(p[0])] + p[2:])
    return req, stages, cl

def run(d):
    req, stages, cl = load(d)
    bounds = [0]; [bounds.append(bounds[-1] + s) for _, s in stages]
    # tempo zero = primeira requisicao; coletor comecou ~10s antes
    tcl0 = min(r[0] for rs in cl.values() for r in rs) + 10
    sm = {}
    for i, (rps, secs) in enumerate(stages):
        rows = [x for x in req if int(x["stage"]) == i]
        lat = [float(x["latency_ms"]) for x in rows if x["status"] in ("200", "201", "204")]
        err = sum(1 for x in rows if x["status"] not in ("200", "201", "204", "404"))
        # vazao = respostas ok CONCLUIDAS dentro da janela do estagio, nao as enviadas nele
        done = sum(1 for x in req if x["status"] in ("200", "201", "204") and bounds[i] <= float(x["t"]) + float(x["latency_ms"]) / 1000 < bounds[i + 1])
        sm[i] = dict(rps_alvo=rps, dur=secs, reqs=len(rows), rps_real=round(done / secs, 2), p50=rnd(pct(lat, .5)), p95=rnd(pct(lat, .95)), p99=rnd(pct(lat, .99)), erros=err)
    # series do cluster (somando pods do deployment alvo)
    dep = {"cpu": "cpu-bound", "io": "io-bound", "mem": "memory-bound"}[d.rstrip("/").split("/")[-2]]
    rep, des, cpu, mem, rcpu = [], [], defaultdict(float), defaultdict(float), []
    for t, n, spec, ready, rc, rm in [r[:6] for r in cl["deploy"] if r[1] == dep]:
        rep.append((t - tcl0, int(ready or 0))); des.append((t - tcl0, int(spec or 0)))
        rcpu.append((t - tcl0, rc))
    for t, pod, c, m in [r[:4] for r in cl["top"] if r[1].startswith(dep)]:
        cpu[t - tcl0] += float(c); mem[t - tcl0] += float(m)
    rq_c, rq_m = defaultdict(float), defaultdict(float)
    for t, pod, c, m, ph in [r[:5] for r in cl["pod"] if r[1].startswith(dep) and len(r) >= 5 and r[2]]:
        if ph == "Running": rq_c[t - tcl0] += cpu_m(c); rq_m[t - tcl0] += mem_mi(m)
    fig, ax = plt.subplots(4, 1, figsize=(10, 11), sharex=True)
    ax[0].step(*zip(*des), where="post", color="C0", lw=2.5, label="desejadas (spec)"); ax[0].step(*zip(*rep), where="post", color="C9", ls="--", label="prontas"); ax[0].set_ylabel("réplicas"); ax[0].legend(loc="upper left", fontsize=8)
    ax[1].plot(*zip(*sorted(cpu.items())), color="C1"); ax[1].set_ylabel("CPU total (m)")
    if rq_c: ax[1].step(*zip(*sorted(rq_c.items())), where="post", color="C1", ls="--", label="request somado dos pods"); ax[1].legend(loc="upper left", fontsize=8)
    ax[2].plot(*zip(*sorted(mem.items())), color="C2"); ax[2].set_ylabel("Memória total (Mi)")
    if rq_m: ax[2].step(*zip(*sorted(rq_m.items())), where="post", color="C2", ls="--", label="request somado dos pods"); ax[2].legend(loc="upper left", fontsize=8)
    # latencia p95 por janela de 10 s
    w = defaultdict(list)
    for x in req:
        if x["status"] in ("200", "201", "204"): w[int(float(x["t"]) // 10) * 10].append(float(x["latency_ms"]))
    ts = sorted(w); ax[3].plot(ts, [pct(w[t], .95) for t in ts], color="C3"); ax[3].set_ylabel("latência p95 (ms)"); ax[3].set_yscale("log"); ax[3].set_xlabel("tempo (s)")
    for a in ax:
        for b in bounds[1:-1]: a.axvline(b, color="gray", ls=":", lw=1)
    ax[0].set_title(os.path.relpath(d).replace("results/", "") + "  (linhas = mudança de nível de carga: " + " → ".join(f"{r:g} rps" for r, _ in stages) + ")", fontsize=9)
    fig.tight_layout(); fig.savefig(f"{d}/grafico.png", dpi=110); plt.close(fig)
    with open(f"{d}/resumo.csv", "w", newline="") as f:
        wr = csv.writer(f); wr.writerow(["estagio"] + list(sm[0].keys()) + ["replicas_max", "cpu_max_m", "mem_max_Mi", "n404"])
        for i, s in sm.items():
            lo, hi = bounds[i], bounds[i + 1]
            wr.writerow([i] + list(s.values()) + [max([r for t, r in rep if lo <= t < hi] or [0]), max([v for t, v in cpu.items() if lo <= t < hi] or [0]), max([v for t, v in mem.items() if lo <= t < hi] or [0]), sum(1 for x in req if int(x["stage"]) == i and x["status"] == "404")])
    print(open(f"{d}/resumo.csv").read())

for d in sys.argv[1:]: run(d.rstrip("/"))
