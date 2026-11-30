#!/bin/bash
# VM-UP 的量測：sudo bash scripts/measure_up.sh <P0|P1|P2|P3>
# 啟動 iperf3 伺服器（綁在 ogstun 10.45.0.1），在 VM-CP 跑上行、下行的同時，每秒記錄整機 CPU 與 UPF 程序的 CPU。
set -e
P=$1
[[ "$P" =~ ^P[0-3]$ ]] || { echo "用法：sudo bash $0 <P0|P1|P2|P3>"; exit 1; }
[ "$(id -u)" = 0 ] || { echo "請用 sudo 執行"; exit 1; }
REPO=$(cd "$(dirname "$0")/.." && pwd); OUT=$REPO/data/$P; mkdir -p "$OUT"
PID=$(pgrep -o open5gs-upfd) || { echo "open5gs-upfd 沒在跑"; exit 1; }
for d in ul dl; do
  python3 "$REPO/scripts/cpu_sample.py" "$OUT/cpu_${d}_$P.csv" "$PID" & SP=$!
  echo "iperf3 伺服器已就緒（$( [ $d = ul ] && echo 等上行 || echo 等下行 )）"
  iperf3 -s -B 10.45.0.1 -1 -J > "$OUT/iperf_srv_${d}_$P.json"
  kill $SP; wait $SP 2>/dev/null || true
done
chown -R "${SUDO_USER:-user}": "$OUT"
echo "== [$P] VM-UP 這邊完成，結果在 data/$P/（cpu_*.csv、iperf_srv_*.json）"
