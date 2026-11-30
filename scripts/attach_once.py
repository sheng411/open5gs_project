#!/usr/bin/env python3
# attach_once.py <階段> <輪次> <輸出.csv>　由 measure_cp.sh 呼叫（需 root，srsenb 要先連上 AMF）
# 啟動 srsue，計算「Attaching UE」到「PDU Session Establishment successful」的秒數，寫一行 階段,輪次,秒數 後結束 srsue。
import subprocess, sys, time, signal
label, run, out = sys.argv[1], sys.argv[2], sys.argv[3]
ue = subprocess.Popen(["srsue"], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
t0, result, deadline = None, None, time.time() + 60
for line in ue.stdout:
    now = time.time()
    if "Attaching UE" in line:
        t0 = now
    elif t0 and "PDU Session Establishment successful" in line:
        result = now - t0
        break
    if now > deadline:
        break
ue.send_signal(signal.SIGINT)
try:
    ue.wait(3)
except subprocess.TimeoutExpired:
    ue.kill(); ue.wait()
if result is None:
    print("fail"); sys.exit(1)
with open(out, "a") as f:
    f.write(f"{label},{run},{result:.3f}\n")
print(f"{result:.3f}")
