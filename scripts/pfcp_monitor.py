#!/usr/bin/env python3
# pfcp_monitor.py　PFCP 監控（第三層防護），在 VM-UP 上執行
#   sudo python3 pfcp_monitor.py ens37          即時監看 N4-net 網卡（P0、P1）
#   sudo python3 pfcp_monitor.py nflog:6        IPsec（P2、P3）之後改用 nflog，先載入 configs/vm-up/mon.nft
#   python3 pfcp_monitor.py p0_killpdu.pcap 0   離線重播 pcap；第二個參數是刪除告警門檻（預設 3）
# 做三件事：每 10 秒輸出各訊息類型的數量；來源不是 SMF/UPF 時告警；10 秒內 Session Deletion 超過門檻時告警。
import subprocess, sys, time, collections, os

SRC = sys.argv[1] if len(sys.argv) > 1 else "ens37"
DEL_LIMIT = int(sys.argv[2]) if len(sys.argv) > 2 else 3
ALLOWED = {"192.168.56.10", "192.168.56.20"}       # SMF、UPF
NAMES = {1: "HB-Req", 2: "HB-Rsp", 5: "Assoc-Req", 6: "Assoc-Rsp",
         50: "Est-Req", 51: "Est-Rsp", 52: "Mod-Req", 53: "Mod-Rsp",
         54: "Del-Req", 55: "Del-Rsp", 56: "Rpt-Req", 57: "Rpt-Rsp"}
WINDOW = 10

if os.path.isfile(SRC):
    cap = ["-r", SRC]                                  # 離線：讀 pcap
elif SRC.startswith("nflog"):
    cap = ["-i", SRC]                                  # nflog 不支援 -f
else:
    cap = ["-i", SRC, "-f", "udp port 8805"]
cmd = ["tshark", "-l", "-n"] + cap + ["-Y", "pfcp",
       "-T", "fields", "-E", "separator=/t", "-e", "frame.time_epoch",
       "-e", "ip.src", "-e", "pfcp.msg_type", "-e", "pfcp.seid"]
proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
print(f"[INFO] 監看 {SRC}，刪除告警門檻：{WINDOW} 秒內超過 {DEL_LIMIT} 次", flush=True)

def hms(ts): return time.strftime("%X", time.localtime(ts))
def stat(ts, counts):
    print(f"[STAT] {hms(ts)} " + ("  ".join(f"{k}={v}" for k, v in sorted(counts.items())) or "（沒有 PFCP）"), flush=True)

counts, deletions, last, cur = collections.Counter(), collections.deque(), None, None
for line in proc.stdout:
    ts, src, mtype, seid = (line.rstrip("\n").split("\t") + ["", "", "", ""])[:4]
    if not mtype:
        continue
    ts, mtype = float(ts), int(mtype.split(",")[0])    # 同欄多值時 tshark 以逗號串接
    last = last or ts
    cur = ts
    name = NAMES.get(mtype, f"type{mtype}")
    counts[name] += 1
    if src not in ALLOWED:
        print(f"[ALERT] {hms(ts)} 未授權來源 {src} 送出 {name}", flush=True)
    if mtype == 54:
        print(f"[INFO]  {hms(ts)} Session Deletion 來自 {src}（SEID {seid or '?'}）", flush=True)
        deletions.append(ts)
        while deletions and ts - deletions[0] > WINDOW:
            deletions.popleft()
        if len(deletions) > DEL_LIMIT:
            print(f"[ALERT] {hms(ts)} {WINDOW} 秒內 {len(deletions)} 次 Session Deletion", flush=True)
    if ts - last >= 10:
        stat(ts, counts); counts.clear(); last = ts
if counts:
    stat(cur or time.time(), counts)
