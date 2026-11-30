#!/bin/bash
# VM-CP 的量測：sudo bash scripts/measure_cp.sh <P0|P1|P2|P3> [連線輪數，預設 20] [iperf 秒數，預設 30]
# 第 1 段：PFCP 往返延遲 + PDU session 建立時間（UE 反覆連線，同時用 nflog 抓 PFCP）
# 第 2 段：吞吐量（UE 連線後跑 iperf3 上行、下行；VM-UP 要同時跑 measure_up.sh 記錄 CPU）
# 只跑其中一段：PART=pfcp 或 PART=tput，例如 sudo PART=tput bash scripts/measure_cp.sh P3
set -e
P=$1; RUNS=${2:-20}; SECS=${3:-30}; PART=${PART:-all}
[[ "$P" =~ ^P[0-3]$ ]] || { echo "用法：sudo bash $0 <P0|P1|P2|P3> [輪數] [秒數]"; exit 1; }
[ "$(id -u)" = 0 ] || { echo "請用 sudo 執行"; exit 1; }
REPO=$(cd "$(dirname "$0")/.." && pwd); OUT=$REPO/data/$P; mkdir -p "$OUT"
cd "$REPO"

stop_ran() {
  local i
  pkill -INT srsue 2>/dev/null || true; pkill -INT srsenb 2>/dev/null || true; sleep 3
  pkill -9 srsue 2>/dev/null || true; pkill -9 srsenb 2>/dev/null || true
  tmux -L ran kill-server 2>/dev/null || true
  for i in $(seq 10); do ss -ltn | grep -qE ':200[01] ' || break; sleep 1; done
}
start_enb() {   # 啟動 srsenb，15 秒沒連上 AMF 就重啟（最多 5 次），原因見 ue_up.sh
  local i try
  for try in 1 2 3 4 5; do
    for i in $(seq 20); do ss -lnS 2>/dev/null | grep -q '192.168.56.10:38412' && break; sleep 1; done
    tmux -L ran new -d -s enb "stdbuf -oL srsenb > /tmp/enb.log 2>&1"
    for i in $(seq 15); do grep -aq 'NG connection successful' /tmp/enb.log 2>/dev/null && return 0; sleep 1; done
    stop_ran
  done
  echo "srsenb 連不上 AMF，看 /tmp/enb.log"; return 1
}

if [ "$PART" = all ] || [ "$PART" = pfcp ]; then
  echo "== [$P] 第 1 段：PFCP 延遲 + PDU session 建立時間，共 $RUNS 輪（每輪約 15 秒）"
  stop_ran; ip netns add ue1 2>/dev/null || true
  # nflog：output hook 在 IPsec 加密之前、input hook 在解密之後，四個階段都看得到明文 PFCP
  # queue-threshold 1：每個封包立刻送給 tshark；預設會累積後一次送出，時間戳記會差好幾秒
  nft -f - <<'NFT'
table inet meas
delete table inet meas
table inet meas {
  chain out { type filter hook output priority 0; ip daddr 192.168.56.20 udp dport 8805 log group 5 queue-threshold 1; }
  chain in  { type filter hook input  priority 0; ip saddr 192.168.56.20 udp sport 8805 log group 5 queue-threshold 1; }
}
NFT
  tshark -l -n -i nflog:5 -Y pfcp -T fields -E separator=, \
    -e frame.time_epoch -e pfcp.msg_type -e pfcp.seqno -e ip.src > "$OUT/pfcp_$P.csv" 2>/dev/null &
  TS_PID=$!; sleep 3
  : > "$OUT/attach_$P.csv"
  for i in $(seq 1 $RUNS); do
    start_enb
    T=$(python3 scripts/attach_once.py "$P" "$i" "$OUT/attach_$P.csv" || echo 失敗)
    sleep 2; stop_ran
    printf "  第 %2d 輪：%s 秒\n" $i "$T"
    sleep 2
  done
  kill $TS_PID 2>/dev/null; wait $TS_PID 2>/dev/null || true
  nft delete table inet meas
  python3 scripts/pfcp_rtt.py "$OUT/pfcp_$P.csv" | tee "$OUT/pfcp_rtt_$P.txt"
fi

if [ "$PART" = all ] || [ "$PART" = tput ]; then
  echo "== [$P] 第 2 段：吞吐量（上行、下行各 $SECS 秒）"
  bash scripts/ue_up.sh >/dev/null || { echo "UE 連不上"; exit 1; }
  echo "請在 VM-UP 執行：sudo bash scripts/measure_up.sh $P"
  read -rp "看到 VM-UP 顯示「iperf3 伺服器已就緒」後，按 Enter 開始 ... " _
  ip netns exec ue1 iperf3 -c 10.45.0.1 -t $SECS -J > "$OUT/iperf_ul_$P.json"
  sleep 5
  ip netns exec ue1 iperf3 -c 10.45.0.1 -t $SECS -R -J > "$OUT/iperf_dl_$P.json"
  python3 - "$OUT" "$P" <<'PY'
import json, sys
out, p = sys.argv[1], sys.argv[2]
for d in ("ul", "dl"):
    j = json.load(open(f"{out}/iperf_{d}_{p}.json"))
    print(f"  {'上行' if d=='ul' else '下行'}：{j['end']['sum_received']['bits_per_second']/1e6:.2f} Mbps")
PY
fi
chown -R "${SUDO_USER:-user}": "$OUT"
echo "== [$P] VM-CP 這邊完成，結果在 data/$P/"
