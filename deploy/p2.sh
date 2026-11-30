#!/bin/bash
# P2：strongSwan IPsec，只保護 N4（PFCP，UDP 8805）。先做完 P1。VM-CP、VM-UP 各跑一次：
#   sudo bash deploy/p2.sh                  # 會要你貼上 PSK
#   sudo N4_PSK='群組裡的字串' bash deploy/p2.sh
source "$(dirname "$0")/common.sh"
source "$(dirname "$0")/ipsec_common.sh"
nft list table inet n4guard >/dev/null 2>&1 || echo "[!] 還沒做 P1（找不到 n4guard），建議先跑 deploy/p1.sh"
install_ipsec ipsec_p2.conf "n4" n4ipsec_p2.nft
echo "檢查：sudo ipsec statusall；sudo tcpdump -ni ens37 -Q out 'esp or udp port 8805'（應該只看到 ESP）"
