#!/bin/bash
# 檢查 VM-CP / VM-UP 是否在 P0 狀態（依 hostname 判斷是哪一台）。用法：bash p0_check.sh
ok(){ printf '  [OK]   %s\n' "$1"; }; ng(){ printf '  [FAIL] %s\n' "$1"; FAIL=1; }
chk(){ if eval "$2" >/dev/null 2>&1; then ok "$1"; else ng "$1"; fi; }
E=/home/user/open5gs/install/etc/open5gs
case "$(hostname)" in
upf)
  echo "== VM-UP"
  chk "ens37 = 192.168.56.20"            "ip -br addr show ens37 | grep -q 192.168.56.20/24"
  chk "ogstun = 10.45.0.1/16"            "ip -br addr show ogstun | grep -q 10.45.0.1/16"
  chk "只有 open5gs-upfd 在跑"            "[ \"\$(systemctl list-units 'open5gs-*' --state=running --no-legend | wc -l)\" = 1 ] && systemctl is-active -q open5gs-upfd"
  chk "PFCP 綁在 192.168.56.20:8805"     "sudo ss -lunp | grep -q '192.168.56.20:8805'"
  chk "GTP-U 綁在 192.168.56.20:2152"    "sudo ss -lunp | grep -q '192.168.56.20:2152'"
  chk "ip_forward = 1"                   "[ \"\$(sysctl -n net.ipv4.ip_forward)\" = 1 ]"
  chk "NAT 表 upfnat 已載入"             "sudo nft list table ip upfnat"
  chk "PFCP 已關聯（log 最後一筆）"       "grep -aE 'PFCP (de-)?associated' $E/../../var/log/open5gs/upf.log | tail -1 | grep -q ' associated'"
  chk "ping VM-CP"                       "ping -c1 -W2 192.168.56.10"
  chk "上網（N6）"                        "ping -c1 -W3 8.8.8.8" ;;
cp)
  echo "== VM-CP"
  chk "ens37 = 192.168.56.10"            "ip -br addr show ens37 | grep -q 192.168.56.10/24"
  chk "10.45.0.0/16 走 192.168.56.20"    "ip route get 10.45.0.2 | grep -q 'via 192.168.56.20'"
  chk "open5gs-upfd 已停用"              "! systemctl is-active -q open5gs-upfd"
  chk "SMF PFCP 綁在 192.168.56.10:8805" "sudo ss -lunp | grep -q '192.168.56.10:8805.*smfd'"
  chk "AMF NGAP 聽 192.168.56.10:38412"  "sudo ss -A sctp -lnp | grep -q '192.168.56.10:38412'"
  chk "enb.conf mme/gtp = 192.168.56.10" "grep -q '^mme_addr = 192.168.56.10' /etc/srsran/enb.conf && grep -q '^gtp_bind_addr = 192.168.56.10' /etc/srsran/enb.conf"
  chk "mongod 在跑"                       "systemctl is-active -q mongod"
  chk "ping VM-UP"                       "ping -c1 -W2 192.168.56.20"
  chk "上網"                              "ping -c1 -W3 8.8.8.8" ;;
*) echo "hostname 不是 cp 或 upf，請在 VM-CP / VM-UP 上執行"; exit 2 ;;
esac
[ -z "$FAIL" ] && echo "全部通過" || { echo "有項目失敗，見上方 [FAIL]"; exit 1; }
