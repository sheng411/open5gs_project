# Challenges（三人各自記錄，報告的 Challenges 從這裡整理）

## 林祐陞
- **srsenb 連不上 AMF（NG SCTP INIT 沒有回應）**：srsRAN 22.04 的 NGAP 會綁在 `gtp_bind_addr`（改成 192.168.56.10）而不是 `s1c_bind_addr`；
  AMF 只聽 127.0.0.5，Linux SCTP 不接受非 loopback 來源連到只綁 loopback 的 socket。解法：AMF 的 ngap 加聽 192.168.56.10，enb.conf 的 `mme_addr` 改成 192.168.56.10（都還在 VM-CP 本機）。
- **複製 VM 後網卡設定錯**：把原本的 NAT 網卡改成 LAN segment，導致 VM 上不了網；要改回 NAT，另外新增第二張網卡接 N4-net。
- **主機開著全流量 WireGuard 時 ssh / ping VM 都失敗**（Permission denied / General failure），斷 VPN 或改用 VMware 視窗。
- **Lab 3 留下的 DNS（10.45.0.1）**：拆分後 VM-CP 沒有 ogstun，DNS 失效；改成跟著 DHCP 走並加 8.8.8.8。

## 葉力誠

## 高銘佑
P0 重量過兩次原因：
匯入的 VM 殘留了 P3 的 IPsec 設定（strongSwan 開機自動建立 n4/n3 SA），第一次量的 P0 其實帶著 IPsec。用 deploy/reset.sh 兩台重設、status.sh 確認 P0 後重量。
重設後的 P0 和 P1～P3 量測時的主機負載不同，連線時間和吞吐量差了約 3 倍，所以在和 P1～P3 相同的條件下又量了一次 P0。
