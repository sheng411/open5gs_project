# 功能驗證（說明書 5.1）

2026-11-30 由林祐陞在自己電腦的 VM 上驗證。測試封包用 `scripts/obs_pfcp.py` 從 VM-OBS（Kali，192.168.56.30）送出 **PFCP Heartbeat Request**（無害的保活訊息，不會改動 session）：
一次用 OBS 自己的 IP，一次**偽造成 SMF 的 192.168.56.10**。

## 結果表

| # | 檢查項目 | P0 | P1 | P2 | P3 |
|---|---|---|---|---|---|
| 1 | PFCP association 建立、Heartbeat 持續 | ✓ | ✓ | ✓ | ✓ |
| 2 | UE 取得 IP、可 ping 8.8.8.8 | ✓ | ✓ | ✓ | ✓ |
| 3 | VM-OBS 用自己的 IP 送 PFCP → 被拒絕 | ✗（送到 UPF 程式） | ✓ N4-DENY | ✓ N4-DENY | ✓ N4-DENY |
| 3b | VM-OBS **偽造成 SMF** 送 PFCP → 被拒絕 | ✗（UPF 回應） | ✗（UPF 回應） | ✓（沒經過 IPsec 被丟掉） | ✓ |
| 4 | VM-CP 送出的 N4 是 ESP | ✗ | ✗ | ✓ | ✓ |
| 5 | VM-CP 送出的 N3 是 ESP | ✗ | ✗ | ✗（GTP-U 明文，符合設計） | ✓ |
| 6 | kill-pdu 被監控程式記錄（來源是合法 SMF） | ✓ | ✓ | ✓（要用 nflog 模式） | ✓（nflog） |
| 7 | 重開機（任一台或兩台）後自動恢復、期間沒有明文 | — | — | — | ✓ 約 45 秒 |

第 6 列四個階段都是 ✓，正是想證明的結論：N4 防護擋得住未授權主機、偽造與竊聽，但擋不住「被誤導的 SMF」送出的合法刪除。

## 證據摘要

**P0**
- OBS 用自己的 IP 送：`upf.log` 出現 `ogs_pfcp_connect() [192.168.56.30]:8805` 與 `cannot handle PFCP message type[1]` → 封包進到 UPF 程式（沒回應只是因為沒有 association）。
- 偽造成 SMF 送（seq=9684178）：VM-UP 的 tshark 看到 `192.168.56.20 → 192.168.56.10 type 2 seq 9684178` → **UPF 接受了偽造的 PFCP 並回應**。

**P1**（`sudo bash deploy/p1.sh`）
- OBS 用自己的 IP：n4guard 的 drop 計數器 +1，`journalctl -k` 出現 `N4-DENY ... SRC=192.168.56.30`，upf.log 沒有新紀錄。
- 偽造成 SMF（seq=16540180）：UPF 仍回應 → **白名單只看來源 IP，擋不住偽造**。
- UE 照常上網。

**P2**（`sudo bash deploy/p2.sh`）
- VM-CP 送出方向 25 秒：ESP 6 個、明文 UDP 8805 0 個；N3 仍是明文 GTP-U。
- 偽造成 SMF（seq=7239618）：封包到了 VM-UP 但沒有回應 → 沒經過 IPsec 被丟掉（kernel `XfrmInTmplMismatch` +1；最終版由 `n4ipsec` 的 `N4-NOIPSEC` 計數器記錄）。
- 監控程式：網卡模式（`ens37`）只看得到明文的 OBS 封包，**看不到合法的 PFCP**；改用 `nflog:6` 後看得到解密後的 Session Deletion。

**P3**（`sudo bash deploy/p3.sh`）
- VM-CP 送出的 N3：ESP 8 個、明文 GTP-U 0 個。
- OBS、偽造測試結果同 P2；UE 照常上網；nflog 監控印出 `Session Deletion 來自 192.168.56.10` 與告警。
- 重開機：只重開 VM-UP、只重開 VM-CP、兩台一起重開，三種情況都約 45 秒恢復到 P3 且 PFCP 關聯；VM-UP 重開期間在 VM-CP 監看 7 分鐘，明文 PFCP/GTP-U 為 0。

## 自己重做一次

```bash
# VM-UP：開一個視窗看結果（P2 起改用 nflog）
sudo nft -f configs/vm-up/mon.nft && sudo python3 scripts/pfcp_monitor.py nflog:6 0
# VM-OBS（Kali）：先把 scripts/obs_pfcp.py 複製過去
sudo python3 obs_pfcp.py                         # 用 OBS 自己的 IP
sudo python3 obs_pfcp.py --spoof 192.168.56.10   # 偽造成 SMF
# VM-UP：被擋的紀錄
sudo nft list table inet n4guard; sudo nft list table inet n4ipsec 2>/dev/null
sudo journalctl -k | grep -E 'N4-DENY|N4-NOIPSEC'
# VM-CP：線上是不是只剩 ESP
sudo tcpdump -ni ens37 -Q out 'esp or udp port 8805 or udp port 2152'
# VM-CP：kill-pdu（之後要重開 UE：bash scripts/ue_up.sh）
bash scripts/kill_pdu.sh
```
