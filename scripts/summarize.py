#!/usr/bin/env python3
# summarize.py　把 data/P0～P3 整理成結果表：python3 scripts/summarize.py（輸出 data/results.md 與 data/results.csv）
# 每個 data/Px/ 需要：pfcp_Px.csv、attach_Px.csv、iperf_ul/dl_Px.json（VM-CP），cpu_ul/dl_Px.csv、iperf_srv_ul/dl_Px.json（VM-UP）
import csv, json, os, statistics, sys
BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data")
RSP2REQ = {2: 1, 6: 5, 51: 50, 53: 52, 55: 54}
SMF, UPF = "192.168.56.10", "192.168.56.20"

def pct(v, q): v = sorted(v); return v[min(len(v) - 1, max(0, round(q * (len(v) - 1))))]
def pfcp(path):
    pend, rtt = {}, {}
    for row in csv.reader(open(path)):
        if len(row) < 4 or not row[1]: continue
        ts, t, seq, src = float(row[0]), int(row[1].split(",")[0]), row[2], row[3]
        if t in RSP2REQ.values() and src == SMF: pend[(t, seq)] = ts
        elif t in RSP2REQ and src == UPF and (RSP2REQ[t], seq) in pend:
            rtt.setdefault(RSP2REQ[t], []).append((ts - pend.pop((RSP2REQ[t], seq))) * 1000)
    return rtt
def cpu(csvp, srvp):
    j = json.load(open(srvp)); t0 = j["start"]["timestamp"]["timesecs"]; dur = j["start"]["test_start"]["duration"]
    rows = [r for r in csv.DictReader(open(csvp)) if t0 + 1 <= float(r["epoch"]) <= t0 + dur]
    return (statistics.mean(float(r["soft"]) for r in rows), statistics.mean(float(r["upf"]) for r in rows)) if rows else (None, None)

res = {}
for p in ("P0", "P1", "P2", "P3"):
    d = os.path.join(BASE, p); r = {}
    f = os.path.join(d, f"pfcp_{p}.csv")
    if os.path.exists(f):
        rtt = pfcp(f)
        for t, k in ((50, "est"), (52, "mod"), (54, "del"), (1, "hb")):
            if rtt.get(t): r[k] = (pct(rtt[t], .5), pct(rtt[t], .95), len(rtt[t]))
    f = os.path.join(d, f"attach_{p}.csv")
    if os.path.exists(f):
        v = [float(x[2]) for x in csv.reader(open(f)) if len(x) >= 3]
        if v: r["attach"] = (statistics.median(v), len(v))
    for dd in ("ul", "dl"):
        f = os.path.join(d, f"iperf_{dd}_{p}.json")
        if os.path.exists(f): r[dd] = json.load(open(f))["end"]["sum_received"]["bits_per_second"] / 1e6
        c, s = os.path.join(d, f"cpu_{dd}_{p}.csv"), os.path.join(d, f"iperf_srv_{dd}_{p}.json")
        if os.path.exists(c) and os.path.exists(s): r["cpu_" + dd] = cpu(c, s)
    res[p] = r

def fmt(p, k):
    v = res[p].get(k)
    if v is None: return "—"
    if k in ("est", "mod", "del", "hb"): return f"{v[0]:.2f} / {v[1]:.2f}（n={v[2]}）"
    if k == "attach": return f"{v[0]:.2f}（n={v[1]}）"
    if k in ("ul", "dl"): return f"{v:.2f}"
    return "—" if v[0] is None else f"{v[0]:.2f} / {v[1]:.1f}"
ROWS = [("est", "Session Establishment 50→51 p50 / p95（ms）"), ("mod", "Session Modification 52→53 p50 / p95（ms）"),
        ("del", "Session Deletion 54→55 p50 / p95（ms）"), ("hb", "Heartbeat 1→2 p50 / p95（ms）"),
        ("attach", "PDU session 建立時間中位數（s）"), ("ul", "上行吞吐量（Mbps）"), ("dl", "下行吞吐量（Mbps）"),
        ("cpu_ul", "上行時 VM-UP %soft / UPF CPU%"), ("cpu_dl", "下行時 VM-UP %soft / UPF CPU%")]
md = ["| 指標 | P0 | P1 | P2 | P3 |", "|---|---|---|---|---|"]
md += [f"| {name} | " + " | ".join(fmt(p, k) for p in res) + " |" for k, name in ROWS]
open(os.path.join(BASE, "results.md"), "w", encoding="utf-8").write("\n".join(md) + "\n")
with open(os.path.join(BASE, "results.csv"), "w", newline="", encoding="utf-8") as fp:
    w = csv.writer(fp); w.writerow(["metric"] + list(res))
    for k, name in ROWS: w.writerow([name] + [fmt(p, k) for p in res])
print("\n".join(md)); print(f"\n已寫入 {os.path.normpath(BASE)}/results.md、results.csv")
