#!/bin/bash
# 回到 P0：停用 IPsec、移除白名單（UPF 的 NAT 保留）。VM-CP、VM-UP 各跑一次：sudo bash deploy/reset.sh
source "$(dirname "$0")/common.sh"
ipsec stop >/dev/null 2>&1 || true
systemctl disable strongswan-starter >/dev/null 2>&1 || true
printf '# 已由 deploy/reset.sh 清空（P0 不使用 IPsec）\nconfig setup\n' > /etc/ipsec.conf
rm -f /etc/nftables.d/n4guard.nft /etc/nftables.d/n4ipsec.nft
systemctl restart nftables
nft delete table inet mon 2>/dev/null || true; nft delete table inet meas 2>/dev/null || true
echo "[OK] 已回到 P0（PSK 仍留在 /etc/ipsec.secrets，之後跑 p2.sh 會沿用）"
