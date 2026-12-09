#!/usr/bin/env python3
"""Resume uma calibracao (calibrate.sh): calib.csv + tabela com veredito. So stdlib.
Uso: calibrate_summary.py <dir>   |   calibrate_summary.py --selftest

Veredito de cada degrau (janela apos o aquecimento):
  SATURADO se: restart/OOM, ou concluido < 95% do ofertado, ou erros > 1%,
               ou (p95 > 2x o do 1o degrau e algum sinal de gargalo no pod).
Sinais de gargalo: CPU = periodos estrangulados >= 25% ou cpu.pressure >= 20%;
                   MEM = OOM ou memory.pressure >= 10%;  IO = io.pressure >= 20%.
SATURADO sem sinal no pod aponta para fora dele (gerador, no, app serializada)."""
import csv, glob, os, sys, tempfile

OK = ("200", "201", "204", "404")   # mesmo criterio do loadgen.py


def snapshot(path):
    s = {"io": [0, 0]}
    if not os.path.exists(path):
        return s
    for line in open(path):
        p = line.split()
        if len(p) < 2:
            continue
        if p[0] in ("cid", "ts"):
            s[p[0]] = p[1]
        elif p[0] == "vm":
            s["vm"] = [int(x) for x in p[2:10]]   # user..steal
        elif p[0] == "io.stat":
            kv = dict(x.split("=") for x in p[2:] if "=" in x)
            s["io"][0] += int(kv.get("rbytes", 0)); s["io"][1] += int(kv.get("wbytes", 0))
        elif p[0].endswith(".pressure"):
            if p[1] == "some":
                s[p[0]] = int(p[-1].split("=")[1])
        elif p[0] == "cpu.max":
            s["cpu.max"] = None if p[1] == "max" else int(p[1]) / int(p[2])
        elif len(p) == 3:
            s[p[0] + ":" + p[1]] = int(p[2])
        elif p[1] != "max":
            s[p[0]] = int(p[1])
    return s


def pct(values, q):
    v = sorted(values)
    return v[min(len(v) - 1, int(len(v) * q))] if v else None


def step(prefix):
    meta = dict((l.split(None, 1) + [""])[:2] for l in open(prefix + ".meta"))
    rps, dur, warm = (float(meta[k]) for k in ("rps", "step", "warmup"))
    reqs = [(float(r["t"]), float(r["latency_ms"]), r["status"]) for r in csv.DictReader(open(prefix + ".csv"))]
    win = [r for r in reqs if r[0] >= warm]
    done = sum(1 for t, ms, st in reqs if st in OK and warm <= t + ms / 1000 < dur)
    bad = [st for _, _, st in win if st not in OK]
    lost = max(0, round(rps * (dur - warm)) - len(win) - 1)   # agendadas que nunca terminaram
    codes = {c: bad.count(c) for c in set(bad)}
    lat = [ms for _, ms, st in win if st in OK]
    row = {"offered_rps": rps, "completed_rps": round(done / (dur - warm), 2),
           "p50_ms": pct(lat, .5), "p95_ms": pct(lat, .95), "p99_ms": pct(lat, .99),
           "errors": len(bad) + lost, "error_pct": round(100 * (len(bad) + lost) / max(1, len(win) + lost), 2),
           "error_codes": " ".join(f"{c}:{n}" for c, n in sorted(codes.items())) + (f" perdidas:{lost}" if lost else ""),
           "restarts": int(meta["restarts"]), "reason": meta["reason"].strip()}

    a, b = snapshot(prefix + ".before"), snapshot(prefix + ".after")
    if "vm" in a and "vm" in b:
        d = [y - x for x, y in zip(a["vm"], b["vm"])]
        tot = sum(d) or 1
        row["node_cpu_pct"] = round(100 * (tot - d[3] - d[4]) / tot, 1)
        row["node_steal_pct"] = round(100 * d[7] / tot, 1)
    mb = lambda k: round(b[k] / 2**20, 1) if k in b else None
    row.update(mem_mb=mb("memory.current"), mem_anon_mb=mb("memory.stat:anon"), mem_peak_mb=mb("memory.peak"),
               mem_lim_mb=mb("memory.max"), cpu_lim_cores=b.get("cpu.max"))
    # container reiniciado no meio da janela = cgroup novo, deltas nao fazem sentido
    if "ts" in a and "ts" in b and a.get("cid") == b.get("cid"):
        secs = float(b["ts"]) - float(a["ts"])
        d = lambda k: b[k] - a[k] if k in a and k in b else None
        per = lambda k, scale: None if d(k) is None else round(d(k) * scale / secs, 2)
        periods = d("cpu.stat:nr_periods")
        row.update(cpu_cores=per("cpu.stat:usage_usec", 1e-6),
                   throttled_pct=round(100 * d("cpu.stat:nr_throttled") / periods, 1) if periods else 0.0,
                   cpu_psi=per("cpu.pressure", 1e-4), mem_psi=per("memory.pressure", 1e-4), io_psi=per("io.pressure", 1e-4),
                   io_read_mbs=round((b["io"][0] - a["io"][0]) / 2**20 / secs, 2),
                   io_write_mbs=round((b["io"][1] - a["io"][1]) / 2**20 / secs, 2),
                   mem_events_max=d("memory.events:max"), oom_kills=d("memory.events:oom_kill"))
    return row


def verdict(row, base_p95):
    g = lambda k: row.get(k) or 0
    signals = [name for name, hit in (
        ("CPU", g("throttled_pct") >= 25 or g("cpu_psi") >= 20),
        ("MEM", g("oom_kills") > 0 or row["reason"] == "OOMKilled" or g("mem_psi") >= 10),
        ("IO", g("io_psi") >= 20)) if hit]
    slow = row["p95_ms"] is not None and base_p95 is not None and row["p95_ms"] > 2 * base_p95
    sat = (row["restarts"] > 0 or g("oom_kills") > 0 or row["completed_rps"] < 0.95 * row["offered_rps"]
           or row["error_pct"] > 1 or (slow and bool(signals)))
    where = "+".join(signals) or ("fora do pod?" if sat else "-")
    if g("node_cpu_pct") >= 90:
        where += " (NO CHEIO)"
    return "SATURADO" if sat else "ok", where


def summarize(d):
    metas = sorted(glob.glob(os.path.join(d, "step_*.meta")), key=lambda p: int(p.rsplit("_", 1)[1][:-5]))
    if not metas:
        sys.exit(f"nenhum degrau completo em {d}")
    rows = [step(m[:-5]) for m in metas]
    for r in rows:
        r["verdict"], r["bottleneck"] = verdict(r, rows[0]["p95_ms"])
    cols = ["offered_rps", "completed_rps", "p50_ms", "p95_ms", "p99_ms", "errors", "error_pct", "error_codes", "cpu_cores",
            "cpu_lim_cores", "throttled_pct", "mem_mb", "mem_anon_mb", "mem_peak_mb", "mem_lim_mb", "cpu_psi",
            "mem_psi", "io_psi", "io_read_mbs", "io_write_mbs", "mem_events_max", "oom_kills", "restarts", "reason",
            "node_cpu_pct", "node_steal_pct", "verdict", "bottleneck"]
    with open(os.path.join(d, "calib.csv"), "w", newline="") as f:
        w = csv.DictWriter(f, cols); w.writeheader(); w.writerows(rows)
    show = [("ofert", "offered_rps"), ("concl", "completed_rps"), ("p95ms", "p95_ms"), ("erros", "errors"),
            ("cpu", "cpu_cores"), ("thr%", "throttled_pct"), ("memMi", "mem_mb"), ("anonMi", "mem_anon_mb"),
            ("psiCPU", "cpu_psi"), ("psiMEM", "mem_psi"), ("psiIO", "io_psi"), ("rdMB/s", "io_read_mbs"),
            ("wrMB/s", "io_write_mbs"), ("rst", "restarts"), ("no%", "node_cpu_pct"), ("veredito", "verdict"),
            ("gargalo", "bottleneck")]
    table = [[h for h, _ in show]] + [["-" if r.get(k) is None else str(r[k]) for _, k in show] for r in rows]
    width = [max(len(line[i]) for line in table) for i in range(len(show))]
    for line in table:
        print("  ".join(c.rjust(n) for c, n in zip(line, width)))
    print(f"limites efetivos: cpu={rows[-1].get('cpu_lim_cores')} cores, mem={rows[-1].get('mem_lim_mb')} Mi")
    first = next((i for i, r in enumerate(rows) if r["verdict"] == "SATURADO"), None)
    if first is None:
        print(f"capacidade: >= {rows[-1]['offered_rps']:g} rps (nao saturou; aumente as taxas ou reduza os limites)")
    elif first == 0:
        print(f"capacidade: < {rows[0]['offered_rps']:g} rps (saturou ja no 1o degrau; reduza as taxas)")
    else:
        print(f"capacidade: ~{rows[first - 1]['offered_rps']:g} rps (satura em {rows[first]['offered_rps']:g} rps, "
              f"gargalo: {rows[first]['bottleneck']})")
    return rows


def selftest():
    with tempfile.TemporaryDirectory() as d:
        for i, (rps, served, ms, thr) in enumerate([(2, 2, 400, 0), (6, 3, 9000, 80)], 1):
            p = os.path.join(d, f"step_{i}")
            open(p + ".meta", "w").write(f"rps {rps}\nstep 90\nwarmup 30\nrestarts 0\nreason \n")
            with open(p + ".csv", "w") as f:
                f.write("t,stage,latency_ms,status\n")
                for n in range(rps * 90):
                    t = n / rps   # acima da capacidade, a fila atrasa as conclusoes
                    lat = max(ms / 1000, n / served - t) * 1000
                    f.write(f"{t},0,{lat},200\n")
            for name, k in (("before", 0), ("after", 1)):
                open(f"{p}.{name}", "w").write(
                    f"cid abc\nvm cpu {100*k} 0 0 {100*k} 0 0 0 0 0 0\nts {100 + 60*k}.0\ncpu.max 100000 100000\n"
                    f"cpu.stat usage_usec {30_000_000*k}\ncpu.stat nr_periods {600*k}\ncpu.stat nr_throttled {6*thr*k}\n"
                    f"memory.max max\nmemory.current 104857600\nmemory.events oom_kill 0\n"
                    f"cpu.pressure some avg10=0.00 avg60=0.00 avg300=0.00 total={6_000_000*k}\n"
                    f"cpu.pressure full avg10=0.00 avg60=0.00 avg300=0.00 total=999999999\n"
                    f"io.stat 8:0 rbytes={62914560*k} wbytes=0 rios=1\n")
        a, b = summarize(d)
        assert a["verdict"] == "ok" and a["completed_rps"] == 2 and a["errors"] == 0, a
        assert b["verdict"] == "SATURADO" and b["bottleneck"] == "CPU" and b["completed_rps"] == 3, b
        assert (b["cpu_cores"], b["throttled_pct"], b["cpu_psi"], b["io_read_mbs"], b["node_cpu_pct"], b["mem_mb"]) \
            == (0.5, 80.0, 10.0, 1.0, 50.0, 100.0), b
        # restart no meio da janela: sem deltas, mas saturado
        open(os.path.join(d, "step_2.after"), "w").write("cid outro\n")
        open(os.path.join(d, "step_2.meta"), "w").write("rps 6\nstep 90\nwarmup 30\nrestarts 1\nreason OOMKilled\n")
        c = summarize(d)[1]
        assert c["verdict"] == "SATURADO" and c["bottleneck"] == "MEM" and "cpu_cores" not in c, c
    print("selftest OK")


if __name__ == "__main__":
    selftest() if sys.argv[1] == "--selftest" else summarize(sys.argv[1])
