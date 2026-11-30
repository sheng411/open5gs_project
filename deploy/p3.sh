#!/bin/bash
# P3：IPsec 再加上 N3（GTP-U，UDP 2152）。先做完 P2。VM-CP、VM-UP 各跑一次：sudo bash deploy/p3.sh
source "$(dirname "$0")/common.sh"
source "$(dirname "$0")/ipsec_common.sh"
install_ipsec ipsec_p3.conf "n4 n3" n4ipsec_p3.nft
echo "檢查：sudo ipsec statusall；UE 連線後 sudo tcpdump -ni ens37 -Q out 'udp port 2152'（應該看不到，只剩 ESP）"
