#!/usr/bin/env python3
# obs_pfcp.py　在 VM-OBS（Kali）上執行，送一個 PFCP Heartbeat Request 到 UPF，檢查白名單與 IPsec 是否擋得住。
# Heartbeat 是無害的保活訊息，不會改動任何 session。
#   sudo python3 obs_pfcp.py                       # 用 OBS 自己的 IP（192.168.56.30）送，等 UPF 回應
#   sudo python3 obs_pfcp.py --spoof 192.168.56.10 # 偽造成 SMF 的 IP 送（收不到回應，要在 VM-UP 上看結果）
import argparse, struct, time, random
from scapy.all import IP, UDP, Raw, sr1, send, conf

ap = argparse.ArgumentParser()
ap.add_argument("--dst", default="192.168.56.20", help="UPF 位址")
ap.add_argument("--spoof", help="偽造的來源 IP（例如 SMF 的 192.168.56.10）")
ap.add_argument("--count", type=int, default=1)
a = ap.parse_args()
conf.verb = 0

def heartbeat(seq):
    ie = struct.pack("!HHI", 96, 4, int(time.time()) + 2208988800)   # Recovery Time Stamp（NTP 秒）
    body = seq.to_bytes(3, "big") + b"\x00" + ie
    return struct.pack("!BBH", 0x20, 1, len(body)) + body          # 版本 1、type 1 = Heartbeat Request

for i in range(a.count):
    seq = random.randint(1, 0xFFFFFF)
    pkt = IP(dst=a.dst) / UDP(sport=8805, dport=8805) / Raw(heartbeat(seq))
    if a.spoof:
        pkt[IP].src = a.spoof
        send(pkt)
        print(f"[{i+1}] 已用偽造來源 {a.spoof} 送出 Heartbeat Request（seq={seq}）→ 到 VM-UP 看有沒有回應")
    else:
        rsp = sr1(pkt, timeout=2)
        if rsp is not None and rsp.haslayer(UDP) and bytes(rsp[UDP].payload)[1:2] == b"\x02":
            print(f"[{i+1}] UPF 回了 Heartbeat Response → 8805 對這台主機是開放的（P0 預期如此）")
        else:
            print(f"[{i+1}] 2 秒內沒有回應 → 封包被擋或被 UPF 丟棄")
