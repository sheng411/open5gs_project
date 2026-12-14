# Challenges（三人各自記錄，報告的 Challenges 從這裡整理）

## 林祐陞
- **srsenb 連不上 AMF（NG SCTP INIT 沒有回應）**：srsRAN 22.04 的 NGAP 會綁在 `gtp_bind_addr`（改成 192.168.56.10）而不是 `s1c_bind_addr`；
  AMF 只聽 127.0.0.5，Linux SCTP 不接受非 loopback 來源連到只綁 loopback 的 socket。解法：AMF 的 ngap 加聽 192.168.56.10，enb.conf 的 `mme_addr` 改成 192.168.56.10（都還在 VM-CP 本機）。
- **複製 VM 後網卡設定錯**：把原本的 NAT 網卡改成 LAN segment，導致 VM 上不了網；要改回 NAT，另外新增第二張網卡接 N4-net。
- **主機開著全流量 WireGuard 時 ssh / ping VM 都失敗**（Permission denied / General failure），斷 VPN 或改用 VMware 視窗。
- **Lab 3 留下的 DNS（10.45.0.1）**：拆分後 VM-CP 沒有 ogstun，DNS 失效；改成跟著 DHCP 走並加 8.8.8.8。
- **IPsec 的 fail-open**：一開始兩台都用 `auto=start`。只重開 VM-UP 後，VM-CP 的 DPD 刪掉 SA 卻沒有重建，PFCP 直接以**明文**送出（tcpdump 看到 UDP 8805），association 也照樣建立 —
  也就是 SA 掉了防護就默默消失。改成 VM-CP `auto=route`（kernel 保留必須加密的規則，沒有 SA 就擋下並觸發協商）＋ VM-UP 用 nft 丟掉沒經過 IPsec 的封包後，三種重開機情境都約 45 秒恢復、期間明文為 0。
- **重複的 SA 與每 10 秒重建一次**：兩台都主動發起時會產生重複的 IKE/CHILD SA；再加上 `uniqueids=yes` 與 `closeaction=restart`，n4、n3 兩個 conn 會互相刪掉對方的 IKE SA，每幾秒重建一次。最後改成只有 VM-CP 發起（VM-UP `auto=add`），並拿掉 `closeaction`。
- **nflog 的時間戳記差了好幾秒**：說明書的 PFCP 延遲量法（nflog + tshark）量出 0.002 ms 和 11 秒這種不合理的數字。原因是 nfnetlink_log 預設會累積封包再一次送出，tshark 記的是收到的時間。nft 的 log 規則加上 `queue-threshold 1` 後，延遲變成合理的約 1 ms。
- **IPsec 生效後，監控程式在網卡上看不到 PFCP**（與說明書的預測一致）：改用 nflog（input hook 在解密之後）。
- **Open5GS 2.4.9 的 AMF 會 assert 當掉**：kill-pdu 之後關掉 UE，`amf_nsmf_pdusession_handle_update_sm_context` 的 assertion 失敗，systemd 2 秒後重啟 AMF；
  srsenb 如果在 AMF 沒起來時啟動，之後的自動重連都不會成功。`ue_up.sh` 改成 15 秒沒連上就重啟 srsenb。
- **量測腳本每輪都要等 60 秒**：`ts`（Perl）的輸出有緩衝，awk 要等 srsue 結束才收到資料；另外 srsue 會讀 stdin，把透過 stdin 執行的腳本吃掉。改用 Python 的 `attach_once.py` 直接啟動並結束 srsue，每輪約 13 秒。

## 葉力誠

## 高銘佑
P0 重量過兩次原因：
匯入的 VM 殘留了 P3 的 IPsec 設定（strongSwan 開機自動建立 n4/n3 SA），第一次量的 P0 其實帶著 IPsec。用 deploy/reset.sh 兩台重設、status.sh 確認 P0 後重量。
重設後的 P0 和 P1～P3 量測時的主機負載不同，連線時間和吞吐量差了約 3 倍，所以在和 P1～P3 相同的條件下又量了一次 P0。
