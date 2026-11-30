# deploy/

把一台剛從雲端匯入的 **P0 VM** 套用到各階段。每個腳本在兩台各跑一次，**先 VM-UP、再 VM-CP**；腳本會用 192.168.56.10 / .20 判斷自己在哪一台。

| 腳本 | 做什麼 |
|---|---|
| `p1.sh` | 安裝 `configs/vm-*/n4guard.nft` 到 `/etc/nftables.d/`，重新載入 nftables（UPF 的 NAT 一起保留） |
| `p2.sh` | 寫 `/etc/ipsec.secrets`（PSK）、安裝 `configs/common/ipsec_p2.conf`（只有 conn n4）；VM-UP 另外裝 `n4ipsec_p2.nft` |
| `p3.sh` | 換成 `ipsec_p3.conf`（再加 conn n3）；VM-UP 換成 `n4ipsec_p3.nft` |
| `reset.sh` | 停用 IPsec、移除白名單與 n4ipsec，回到 P0（PSK 保留） |
| `status.sh` | 顯示目前階段、SA 數量、PFCP 是否關聯、UE 能否上網 |

PSK：`sudo bash deploy/p2.sh` 會要你貼上；也可以 `sudo N4_PSK='字串' bash deploy/p2.sh`。自己的兩台 VM 用同一把就好（每個人的 VM 互相獨立）。

## IPsec 的設計（為什麼 VM-CP 是 route、VM-UP 是 add）

- **VM-CP `auto=route`**：kernel 一直保留「這類流量必須走 IPsec」的規則，SA 不在時封包被擋下並觸發協商，**不會退回明文**（fail-closed）。
  用 `auto=start` 的話，SA 被 DPD 刪掉後 PFCP 會直接以明文送出（fail-open），實測過，見 `docs/challenges.md`。
- **VM-UP `auto=add`**：只回應、不主動發起，避免兩邊同時發起而產生重複的 SA。
  為了讓 VM-UP 也是 fail-closed，`n4ipsec_p*.nft` 會丟掉來自 192.168.56.10、但沒經過 IPsec 的 PFCP（P3 再加 GTP-U）。
- 實測（`docs/verify.md`）：任一台或兩台重開機，約 45 秒內自動恢復，期間線上沒有任何明文 PFCP / GTP-U。

## 注意

- 切換階段時兩台不是同時改，PFCP association 會中斷一下，**兩台都跑完後約 1～2 分鐘自動恢復**；之後再用 `status.sh` 確認、再量測。
- 開機會自動載入：白名單與 n4ipsec 放在 `/etc/nftables.d/`，strongSwan 用 `strongswan-starter`。
- n3 是 route 模式：UE 有資料流量時才會建立 SA，在那之前 `status.sh` 會顯示「n3 已設定」。
