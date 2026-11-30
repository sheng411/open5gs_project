#!/bin/bash
# P1：nftables 來源白名單。VM-CP、VM-UP 各跑一次：sudo bash deploy/p1.sh
source "$(dirname "$0")/common.sh"
mkdir -p /etc/nftables.d
install -m 644 "$REPO/configs/vm-$ROLE/n4guard.nft" /etc/nftables.d/n4guard.nft
grep -q '^include "/etc/nftables.d/\*.nft"' /etc/nftables.conf || echo 'include "/etc/nftables.d/*.nft"' >> /etc/nftables.conf
systemctl enable nftables >/dev/null 2>&1
systemctl restart nftables              # 重新載入 nftables.conf 與 nftables.d/*.nft（UPF 的 NAT 也在裡面）
nft list table inet n4guard >/dev/null && echo "[OK] n4guard 已載入，開機會自動載入"
[ $ROLE = up ] && { nft list table ip upfnat >/dev/null && echo "[OK] UPF NAT 仍在"; }
echo "看計數器：sudo nft list table inet n4guard　看被擋的紀錄：sudo journalctl -k | grep -E 'N4-DENY|N3-DENY'"
