#!/usr/bin/env python3
"""Resumo (resumo.csv) e grafico de uma execucao: plot.py results/<app>/<hpa|vpa>/<config> [...]
O estagio de pico sai em duas janelas: transicao (primeiros 120 s) e regime estavel (ultimos 180 s)."""
import csv, os, sys
from collections import defaultdict
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt

OK = ("200", "201", "204")
COLS = ["janela", "inicio_s", "fim_s", "ofertado_rps", "concluidas_rps", "erros", "n404", "p50_ms", "p95_ms", "p99_ms",
        "cpu_m", "mem_Mi", "replicas_media", "replicas_max", "throttled_pct", "restarts", "oom"]


def pct(v, q):
    v = sorted(v)
    return round(v[min(len(v) - 1, int(len(v) * q))]) if v else ""


def mean(v):
    return round(sum(v) / len(v), 1) if v else ""


def windows(stages):
    peak = max(range(len(stages)), key=lambda i: stages[i][0])
    lo = 0
    for i, (rps, secs) in enumerate(stages):
        hi = lo + secs
        if i == peak:
            yield "pico_transicao", lo, min(hi, lo + 120), rps
            yield "pico_estavel", max(lo, hi - 180), hi, rps
        else:
            yield f"estagio_{i + 1}", lo, hi, rps
        lo = hi


def throttled(cg, lo, hi):
    """% de periodos estrangulados: delta dos contadores de cada container dentro da janela."""
    first, last = {}, {}
    for t, pod, cid, per, thr, *_ in cg:
        if lo <= t < hi and per:
            first.setdefault((pod, cid), (int(per), int(thr)))
            last[pod, cid] = (int(per), int(thr))
    per = sum(last[k][0] - first[k][0] for k in last)
    return round(100 * sum(last[k][1] - first[k][1] for k in last) / per, 1) if per else ""


def restarts(rst, lo, hi):
    """(restarts, OOMKilled) ocorridos na janela; pods recriados pelo VPA/HPA nascem com contador 0."""
    if not rst:
        return "", ""
    start, prev, n, oom = rst[0][0], {}, 0, 0
    for t, pod, count, reason in rst:
        count = int(count)
        new = count - prev.get(pod, count if t == start else 0)
        prev[pod] = count
        if lo <= t < hi and new > 0:
            n += new
            oom += new if reason == "OOMKilled" else 0
    return n, oom


def run(d):
    d = os.path.abspath(d)
    req = [(float(r["t"]), float(r["latency_ms"]), r["status"]) for r in csv.DictReader(open(f"{d}/requests.csv"))]
    stages = [tuple(map(float, x.split(":"))) for x in open(f"{d}/stages.txt").read().strip().split(",")]
    log = [p for p in (line.rstrip("\n").split("|") for line in open(f"{d}/cluster.log")) if len(p) >= 3 and p[0].isdigit()]
    # execucoes antigas nao tem t0.txt: o coletor comecava ~10 s antes da carga
    t0 = float(open(f"{d}/t0.txt").read()) if os.path.exists(f"{d}/t0.txt") else min(int(p[0]) for p in log) + 10
    cl = defaultdict(list)
    for p in log:
        cl[p[1]].append([int(p[0]) - t0] + p[2:])
    app = next(a for a in ("cpu", "io", "memory") if f"/{a}/" in d) + "-bound"
    ready, spec = {}, {}
    for t, name, s, r, *_ in cl["deploy"]:
        if name == app:
            spec[t], ready[t] = int(s or 0), int(r or 0)
    cpu, mem = defaultdict(float), defaultdict(float)
    for t, pod, c, m in cl["top"]:
        if pod.startswith(app):
            cpu[t] += float(c); mem[t] += float(m)

    inside = lambda series, lo, hi: [v for t, v in series.items() if lo <= t < hi]
    rows = []
    for name, lo, hi, rps in windows(stages):
        sent = [r for r in req if lo <= r[0] < hi]
        lat = [ms for _, ms, st in sent if st in OK]
        n, oom = restarts(cl["rst"], lo, hi)
        rows.append(dict(zip(COLS, [
            name, int(lo), int(hi), f"{rps:g}",
            round(sum(1 for t, ms, st in req if st in OK and lo <= t + ms / 1000 < hi) / (hi - lo), 2),
            sum(1 for r in sent if r[2] not in OK + ("404",)), sum(1 for r in sent if r[2] == "404"),
            pct(lat, .5), pct(lat, .95), pct(lat, .99), mean(inside(cpu, lo, hi)), mean(inside(mem, lo, hi)),
            mean(inside(ready, lo, hi)), max(inside(ready, lo, hi), default=""), throttled(cl["cg"], lo, hi), n, oom])))
    with open(f"{d}/resumo.csv", "w", newline="") as f:
        w = csv.DictWriter(f, COLS); w.writeheader(); w.writerows(rows)
    print(open(f"{d}/resumo.csv").read())

    fig, ax = plt.subplots(5, 1, figsize=(10, 13), sharex=True)
    line = lambda a, s, **kw: s and a.plot(*zip(*sorted(s.items())), **kw)
    line(ax[0], spec, drawstyle="steps-post", lw=2.5, label="desejadas")
    line(ax[0], ready, drawstyle="steps-post", ls="--", label="prontas")
    ax[0].set_ylabel("réplicas"); ax[0].legend(fontsize=8)
    line(ax[1], cpu, color="C1"); ax[1].set_ylabel("CPU total (m)")
    line(ax[2], mem, color="C2"); ax[2].set_ylabel("memória total (Mi)")
    times = sorted({r[0] for r in cl["cg"]})
    thr = {b: v for a, b in zip(times, times[1:]) if (v := throttled(cl["cg"], a, b + .1)) != ""}
    line(ax[3], thr, color="C4"); ax[3].set_ylabel("throttling (% períodos)")
    win = defaultdict(list)
    for t, ms, st in req:
        if st in OK:
            win[int(t // 10) * 10].append(ms)
    line(ax[4], {t: pct(v, .95) for t, v in win.items()}, color="C3")
    ax[4].set_ylabel("latência p95 (ms)"); ax[4].set_yscale("log"); ax[4].set_xlabel("tempo (s)")
    seen = {}
    for t, pod, count, reason in cl["rst"]:
        if int(count) > seen.get(pod, int(count) if t == cl["rst"][0][0] else 0):
            ax[2].axvline(t, color="red", lw=1)
            ax[2].annotate(reason or "restart", (t, 0), color="red", fontsize=7, rotation=90)
        seen[pod] = int(count)
    for a in ax:
        edge = 0
        for _, secs in stages[:-1]:
            edge += secs; a.axvline(edge, color="gray", ls=":", lw=1)
    ax[0].set_title(d.split("results/")[-1] + "  (carga: " + " → ".join(f"{r:g} rps" for r, _ in stages) + ")", fontsize=9)
    fig.tight_layout(); fig.savefig(f"{d}/grafico.png", dpi=110); plt.close(fig)


def selftest():
    assert [w[:3] for w in windows([(1, 120), (5, 360), (1, 180)])] == [
        ("estagio_1", 0, 120), ("pico_transicao", 120, 240), ("pico_estavel", 300, 480), ("estagio_3", 480, 660)]
    cg = [[0, "p", "a", "100", "0"], [10, "p", "a", "200", "50"], [20, "p", "b", "10", "0"], [30, "p", "b", "110", "100"]]
    assert throttled(cg, 0, 40) == 75.0
    rst = [[0, "p", "0", ""], [10, "p", "2", "OOMKilled"], [20, "q", "1", "Error"]]
    assert restarts(rst, 0, 15) == (2, 2) and restarts(rst, 15, 30) == (1, 0) and restarts([], 0, 1) == ("", "")
    print("selftest OK")


if __name__ == "__main__":
    selftest() if sys.argv[1:] == ["--selftest"] else [run(d) for d in sys.argv[1:]]
