# p2.sh / p3.sh 共用：寫 PSK、安裝 ipsec.conf、啟動並等待 SA
# 參數：$1 = configs/common 下的 conf 檔名，$2 = 要等的 conn 名稱（空白分隔），$3 = VM-UP 要裝的 configs/vm-up 下的 nft 檔
install_ipsec() {
  local conf=$1 conns=$2 upnft=$3
  if [ -n "$N4_PSK" ]; then PSK=$N4_PSK
  elif grep -q '^192.168.56.10 192.168.56.20 : PSK' /etc/ipsec.secrets 2>/dev/null; then PSK=""; echo "== 沿用 /etc/ipsec.secrets 裡的 PSK"
  else read -rsp "貼上群組裡的 PSK（兩台要一樣，輸入時不會顯示）：" PSK; echo; [ -n "$PSK" ] || { echo "沒有 PSK"; exit 1; }
  fi
  if [ -n "$PSK" ]; then
    umask 077; printf '192.168.56.10 192.168.56.20 : PSK "%s"\n' "$PSK" > /etc/ipsec.secrets; chmod 600 /etc/ipsec.secrets
  fi
  install -m 644 "$REPO/configs/common/$conf" /etc/ipsec.conf
  if [ "$ROLE" = up ]; then
    # VM-UP 只回應（auto=add），避免兩邊同時發起而產生重複的 SA；沒經過 IPsec 的封包交給 nft 丟掉（fail-closed）
    sed -i "s/^    auto=route /    auto=add   /" /etc/ipsec.conf
    install -m 644 "$REPO/configs/vm-up/$upnft" /etc/nftables.d/n4ipsec.nft
    nft -f /etc/nftables.d/n4ipsec.nft
    echo "[OK] 已載入 n4ipsec（沒經過 IPsec 的 $( [ "$conns" = n4 ] && echo PFCP || echo 'PFCP、GTP-U' ) 會被丟掉）"
  fi
  systemctl enable strongswan-starter >/dev/null 2>&1
  if ipsec status >/dev/null 2>&1; then
    # 已經在跑（例如 P2 → P3）：只重讀設定與 PSK，已建立的 n4 不受影響，也不會產生重複的 SA
    ipsec rereadsecrets; ipsec update >/dev/null
  else
    ipsec start >/dev/null 2>&1
  fi
  sleep 2
  if [ "$ROLE" = up ]; then
    echo "[OK] VM-UP 設定完成。接著馬上到 VM-CP 跑 sudo bash deploy/$(basename $0)（在那之前 N4 會暫時不通）"
    return 0
  fi
  # auto=route：有流量才協商。PFCP 每 10 秒就有 Heartbeat，所以 n4 很快會建立；n3 要等 UE 有資料流量才會建立（之前顯示 ROUTED）
  echo "== 等待 n4 的 SA 建立（最多 60 秒）"
  for i in $(seq 30); do ipsec status | grep -q "n4{[0-9]*}:  INSTALLED" && break; sleep 2; done
  for c in $conns; do
    if ipsec status | grep -q "$c{[0-9]*}:  INSTALLED"; then echo "[OK] $c 的 SA 已建立（INSTALLED, TRANSPORT）"
    elif ipsec status | grep -q "$c{[0-9]*}:  ROUTED"; then echo "[OK] $c 已設定（ROUTED）：UE 有資料流量時才會建立 SA，在那之前 GTP-U 不會以明文送出"
    else echo "[!!] $c 沒有建立：確認 VM-UP 已先跑過 $(basename $0)、兩台 PSK 一樣，再看 sudo journalctl -u strongswan-starter"; fi
  done
  echo "兩台都跑完了。PFCP 可能短暫中斷，約 1～2 分鐘內自動恢復；之後用 sudo bash deploy/status.sh 確認"
}
