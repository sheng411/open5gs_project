#!/bin/bash
# 看這台目前在哪個階段、狀態對不對：sudo bash deploy/status.sh（VM-CP、VM-UP 都可以跑）
source "$(dirname "$0")/common.sh"
ST=$(ipsec status 2>/dev/null || true)
cnt() { echo "$ST" | grep -cE "$1" || true; }
G=$(nft list table inet n4guard >/dev/null 2>&1 && echo 1 || echo 0)
N4=$(cnt "n4\{[0-9]+\}:  INSTALLED"); N3=$(cnt "n3\{[0-9]+\}:  INSTALLED")
# 「已設定」看 /etc/ipsec.conf 與 strongSwan 是否在跑（VM-UP 是 auto=add，沒有 SA 時不會顯示 ROUTED）
RUN=$(ipsec status >/dev/null 2>&1 && echo 1 || echo 0)
C4=$([ $RUN = 1 ] && grep -q "^conn n4" /etc/ipsec.conf && echo 1 || echo 0)
C3=$([ $RUN = 1 ] && grep -q "^conn n3" /etc/ipsec.conf && echo 1 || echo 0)
IKE=$(cnt "ESTABLISHED")
[ $ROLE = up ] && UPG=$(nft list table inet n4ipsec >/dev/null 2>&1 && echo 有 || echo 無)
if   [ $G = 1 ] && [ $C4 -ge 1 ] && [ $C3 -ge 1 ]; then PH=P3
elif [ $G = 1 ] && [ $C4 -ge 1 ]; then PH=P2
elif [ $G = 1 ]; then PH=P1
elif [ $C4 -ge 1 ]; then PH="不完整（有 IPsec 但沒有白名單）"
else PH=P0; fi
echo "目前階段：$PH　（白名單 $( [ $G = 1 ] && echo 有 || echo 無 )；IPsec SA：IKE $IKE、n4 $N4、n3 $N3$( [ $ROLE = up ] && echo "；n4ipsec $UPG" )）"
[ $ROLE = up ] && [ $C4 = 1 ] && [ "$UPG" = 無 ] && echo "[!] VM-UP 有 IPsec 但沒有 n4ipsec：重跑 sudo bash deploy/p2.sh（或 p3.sh）"
if [ $C4 -ge 1 ] && [ $N4 = 0 ]; then echo "[..] n4 已設定但 SA 還沒建立：另一台也要跑完同一個 deploy 腳本；剛切換的話等 1 分鐘"; fi
if [ $C3 -ge 1 ] && [ $N3 = 0 ]; then echo "[OK] n3 已設定，UE 有資料流量時才會建立 SA"; fi
{ [ "$N4" -gt 1 ] || [ "$N3" -gt 1 ]; } && echo "[!] 有重複的 SA（不影響功能）。要清乾淨：先在 VM-UP、再在 VM-CP 各跑 sudo ipsec restart" || true
LOG=/home/user/open5gs/install/var/log/open5gs/$( [ $ROLE = cp ] && echo smf || echo upf ).log
if grep -aE 'PFCP (de-)?associated' "$LOG" | tail -1 | grep -q ' associated'; then echo "[OK] PFCP 已關聯"
else echo "[..] PFCP 還沒關聯：剛切換階段的話等 1～2 分鐘再看（兩台都要跑完同一個 deploy 腳本）"; fi
if [ $ROLE = cp ] && ip netns exec ue1 ip route 2>/dev/null | grep -q default; then
  ip netns exec ue1 ping -c2 -W2 8.8.8.8 >/dev/null 2>&1 && echo "[OK] UE 可以上網" || echo "[..] UE 不通：重跑 bash scripts/ue_up.sh"
fi
