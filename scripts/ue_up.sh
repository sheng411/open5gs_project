#!/bin/bash
# VM-CP：啟動 srsenb + srsue，等到 UE 拿到 IP 並設好預設路由。用法：bash ue_up.sh
# 停止：sudo pkill -INT srsue; sudo pkill -INT srsenb
set -e
stop_ran() {
  local i
  sudo pkill -INT srsue 2>/dev/null || true; sudo pkill -INT srsenb 2>/dev/null || true; sleep 3
  sudo pkill -9 srsue 2>/dev/null || true; sudo pkill -9 srsenb 2>/dev/null || true
  sudo tmux -L ran kill-server 2>/dev/null || true
  for i in $(seq 10); do ss -ltn | grep -qE ':200[01] ' || break; sleep 1; done
}
stop_ran
sudo ip netns add ue1 2>/dev/null || true
# Open5GS 2.4.9 的已知問題：kill-pdu 之後關掉 UE，AMF 偶爾會 assert 當掉，systemd 約 2 秒後自動重啟它。
# srsenb 若在 AMF 沒起來時啟動，之後的自動重連都不會成功，所以 15 秒內沒連上就整個重啟 srsenb（最多 5 次）。
for try in 1 2 3 4 5; do
  for i in $(seq 20); do ss -lnS 2>/dev/null | grep -q '192.168.56.10:38412' && break; sleep 1; done
  sudo tmux -L ran new -d -s enb "stdbuf -oL srsenb > /tmp/enb.log 2>&1"
  for i in $(seq 15); do grep -aq 'NG connection successful' /tmp/enb.log 2>/dev/null && break; sleep 1; done
  grep -aq 'NG connection successful' /tmp/enb.log && break
  echo "srsenb 第 $try 次沒連上 AMF，重啟 srsenb"; stop_ran
done
grep -aq 'NG connection successful' /tmp/enb.log || { echo "srsenb 沒連上 AMF，看 /tmp/enb.log 與 amf.log"; exit 1; }
sudo tmux -L ran new -d -s ue "stdbuf -oL srsue < /dev/null > /tmp/ue.log 2>&1"
for i in $(seq 60); do grep -aq 'PDU Session Establishment successful' /tmp/ue.log 2>/dev/null && break; sleep 1; done
IP=$(grep -aoE 'IP: [0-9.]+' /tmp/ue.log | tail -1 | cut -d' ' -f2)
[ -n "$IP" ] || { echo "UE 沒拿到 IP，看 /tmp/ue.log"; exit 1; }
sudo ip netns exec ue1 ip route replace default via 10.45.0.1 dev tun_srsue
echo "UE IP = $IP；畫面：sudo tmux -L ran attach -t enb（或 -t ue），離開按 Ctrl-b d"
sudo ip netns exec ue1 ping -c3 -W2 8.8.8.8
