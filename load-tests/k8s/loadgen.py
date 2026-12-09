#!/usr/bin/env python3
"""Gerador de carga em taxa fixa (open-loop) para as 3 apps. So stdlib.
Uso: loadgen.py --app cpu|io|mem --port 30001 --stages 1:60,2:60,4:60 --out reqs.csv
stages = rps:segundos. A latencia e medida a partir do instante agendado (sem coordinated omission)."""
import argparse, csv, http.client, os, queue, random, threading, time, uuid

p = argparse.ArgumentParser()
p.add_argument("--app", required=True, choices=["cpu", "io", "mem"])
p.add_argument("--host", default="localhost")
p.add_argument("--port", type=int, required=True)
p.add_argument("--stages", required=True)
p.add_argument("--out", required=True)
p.add_argument("--workers", type=int, default=64)
p.add_argument("--number", default="999999999989")   # cpu: ~0.35s de CPU por req
p.add_argument("--size-kb", type=int, default=1024)  # io: tamanho do arquivo / mem: valor do PUT
p.add_argument("--keys", type=int, default=2800)     # mem: espaco de chaves
p.add_argument("--put-pct", type=int, default=30)    # mem: % de escritas
p.add_argument("--recent", type=int, default=0)      # io: GET so nos N ids mais novos (0 = todos); o runner apaga os antigos
p.add_argument("--max-wait", type=float, default=0)  # nao envia (status 0) o que atrasou mais que N s na fila do cliente (0 = nunca)
a = p.parse_args()
stages = [(float(r), float(s)) for r, s in (x.split(":") for x in a.stages.split(","))]
payload = os.urandom(a.size_kb * 1024)
ids, ids_lock = [], threading.Lock()   # io: arquivos ja enviados
rows, rows_lock = [], threading.Lock()
q = queue.Queue(); errs = set()
t0 = time.time()

def one(conn):
    if a.app == "cpu":
        conn.request("GET", f"/api/factor?number={a.number}&iterations=1")
    elif a.app == "mem":
        with ids_lock: k = random.choice(ids) if ids and random.randrange(100) >= a.put_pct else None
        if k is None:   # escrita (ou store ainda vazio); GETs so leem chaves ja gravadas
            k = f"key-{random.randrange(a.keys):06d}"
            conn.request("PUT", f"/kv/{k}", body=payload)
        else:
            conn.request("GET", f"/kv/{k}")
    else:
        with ids_lock:
            fid = random.choice(ids) if ids and random.random() < 0.5 else None
        if fid:
            conn.request("GET", f"/files/{fid}/content")
        else:
            b = uuid.uuid4().hex
            body = (f"--{b}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"f.bin\"\r\n"
                    f"Content-Type: application/octet-stream\r\n\r\n").encode() + payload + f"\r\n--{b}--\r\n".encode()
            conn.request("POST", "/files", body=body, headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    r = conn.getresponse(); data = r.read()
    if a.app == "mem" and r.status == 204:
        with ids_lock: ids.append(k)
    if a.app == "io" and r.status == 201:
        import json
        with ids_lock:
            ids.append(json.loads(data)["file"]["id"])
            if a.recent: del ids[:-a.recent]
    return r.status

def worker():
    while True:
        sched, stage = q.get()
        if sched is None: return
        # conexao TCP nova por requisicao: o kube-proxy so balanceia conexoes, keep-alive prendia a carga em um pod
        conn = http.client.HTTPConnection(a.host, a.port, timeout=60)
        # sem isso a fila do cliente vaza o pico para a descida e a execucao leva muito mais que os estagios
        try: st = 0 if a.max_wait and time.time() - sched > a.max_wait else one(conn)
        except Exception as e: errs.add(repr(e)[:80]); st = 0
        finally: conn.close()
        with rows_lock: rows.append((round(sched - t0, 3), stage, round((time.time() - sched) * 1000, 1), st))

sent = [0]; stage_now = [0]; stop = threading.Event()
def reporter():  # progresso a cada 10 s: o que foi enviado/concluido, erros e latencia recente
    last = 0
    while not stop.wait(10):
        with rows_lock: new = rows[last:]; last = len(rows)
        lat = sorted(r[2] for r in new if r[3] in (200, 201, 204, 404)); bad = sum(1 for r in new if r[3] not in (200, 201, 204, 404))
        i = stage_now[0]; rps, secs = stages[i]
        print(f"[+{time.time()-t0:5.0f}s] estagio {i+1}/{len(stages)} alvo={rps:g}rps | enviadas={sent[0]} concluidas={last} em_voo={sent[0]-last} | ult10s: ok={len(lat)} erros={bad} p95={lat[int(len(lat)*.95)] if lat else 0:.0f}ms", flush=True)
threading.Thread(target=reporter, daemon=True).start()
ws = [threading.Thread(target=worker, daemon=True) for _ in range(a.workers)]
[w.start() for w in ws]
nxt = time.time()
open(a.out + ".t0", "w").write(f"{nxt}\n")   # alinha as requisicoes com o cluster.log (mesmo relogio, na VM)
for i, (rps, secs) in enumerate(stages):
    stage_now[0] = i; print(f"[+{time.time()-t0:5.0f}s] >>> inicia estagio {i+1}/{len(stages)}: {rps:g} rps por {secs:g}s", flush=True)
    end = nxt + secs
    while nxt < end:
        d = nxt - time.time()
        if d > 0: time.sleep(d)
        q.put((nxt, i)); sent[0] += 1; nxt += 1.0 / rps
print(f"[+{time.time()-t0:5.0f}s] geracao encerrada; aguardando {sent[0]-len(rows)} requisicoes em voo (ate 130s)", flush=True)
for _ in ws: q.put((None, None))
fim = time.time() + 130   # prazo unico, nao 90 s por worker
for w in ws: w.join(timeout=max(0, fim - time.time()))
with open(a.out, "w", newline="") as f:
    w = csv.writer(f); w.writerow(["t", "stage", "latency_ms", "status"]); w.writerows(sorted(rows))
stop.set(); print(*errs, sep="\n"); print(f"{len(rows)} reqs, erros={sum(1 for r in rows if r[3] not in (200,201,204,404))}")
