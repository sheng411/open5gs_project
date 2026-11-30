#!/usr/bin/env python3
# pfcp_rtt.py　用法：python3 pfcp_rtt.py data/P2/pfcp_P2.csv
# 只配對「SMF 送出 Request、UPF 回 Response」的交易（以 type + 序號配對），算出每種交易的往返時間
import sys, csv, statistics
RSP2REQ = {2: 1, 6: 5, 51: 50, 53: 52, 55: 54, 57: 56}   # Response type → Request type
NAMES = {1: "Heartbeat", 5: "Association", 50: "Establishment", 52: "Modification", 54: "Deletion", 56: "Report"}
SMF, UPF = "192.168.56.10", "192.168.56.20"
def pct(v, q): return v[min(len(v) - 1, max(0, round(q * (len(v) - 1))))]
pend, rtt = {}, {}
for row in csv.reader(open(sys.argv[1])):
    if len(row) < 4 or not row[1]:
        continue
    ts, t, seq, src = float(row[0]), int(row[1].split(",")[0]), row[2], row[3]
    if t in RSP2REQ.values() and src == SMF:
        pend[(t, seq)] = ts
    elif t in RSP2REQ and src == UPF and (RSP2REQ[t], seq) in pend:
        rtt.setdefault(RSP2REQ[t], []).append((ts - pend.pop((RSP2REQ[t], seq))) * 1000)
for req, v in sorted(rtt.items()):
    v.sort()
    print(f"type {req:>2} {NAMES.get(req, ''):<13} n={len(v):3d}  mean={statistics.mean(v):.3f} ms  "
          f"p50={pct(v, .5):.3f}  p95={pct(v, .95):.3f}")
