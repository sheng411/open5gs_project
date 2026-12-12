# Demo 腳本（3 分鐘）

分工：**高銘佑部署 VM、照這份腳本操作並錄製 Demo 影片**；葉力誠上台報告時負責旁白；林祐陞負責 Demo 環境與腳本，並記錄老師與助教的提問（交給葉力誠寫進報告）。

## Demo 前（提早 10 分鐘）

1. 三台 VM 開機（VM-CP、VM-UP、VM-OBS）。兩台各跑 `sudo bash deploy/status.sh`，確認是 **P3**、PFCP 已關聯。
   還在 P0 的話：先 VM-UP 再 VM-CP，依序跑 `deploy/p1.sh`、`p2.sh`、`p3.sh`，等 2 分鐘。
2. VM-CP：`bash scripts/ue_up.sh`，看到 ping 8.8.8.8 成功。
3. 開好四個終端機視窗，字放大：

| 視窗 | 在哪台 | 預先輸入（先不要按 Enter 的加 ⏸） |
|---|---|---|
| A | VM-CP | `sudo ip netns exec ue1 ping 8.8.8.8` |
| B | VM-CP | ⏸ `sudo tcpdump -ni ens37 -Q out 'esp or udp port 8805 or udp port 2152'` |
| C | VM-UP | `sudo nft -f configs/vm-up/mon.nft && sudo python3 scripts/pfcp_monitor.py nflog:6 0`（門檻 0，先跑起來） |
| D | VM-OBS | ⏸ `sudo python3 obs_pfcp.py --spoof 192.168.56.10` |

## 3 分鐘

| 時間 | 操作（高銘佑） | 旁白重點（葉力誠） |
|---|---|---|
| 0:00–0:30 | 視窗 A 的 ping 持續；VM-CP 執行 `sudo ipsec statusall \| grep INSTALLED` | UPF 已經拆到另一台，UE 正常上網；n4、n3 兩條 IPsec SA 都已建立 |
| 0:30–1:30 | 視窗 B 按 Enter，等 5 秒；視窗 D 送偽造封包，再送一次 `sudo python3 obs_pfcp.py`；VM-UP 執行 `sudo journalctl -k \| grep -E 'N4-DENY\|N4-NOIPSEC' \| tail -2` | 線上只剩 ESP，看不到 PFCP 與 GTP-U 明文；OBS 用自己的 IP 被白名單擋（N4-DENY），冒充 SMF 的也被擋（N4-NOIPSEC，沒經過 IPsec）；視窗 C 出現未授權來源告警；ping 沒有中斷 |
| 1:30–2:30 | VM-CP 執行 `bash scripts/kill_pdu.sh` | 視窗 C 印出 `Session Deletion 來自 192.168.56.10` 與告警；UE 的 ping 斷了 — 這是**合法的 SMF** 送的，所有防護都會放行 |
| 2:30–3:00 | （停在視窗 C） | 結論：N4 防護擋得住未授權主機、偽造與竊聽，擋不住被誤導的 SMF；所以還需要監控與控制面本身的防護 |

## 出狀況時

- 視窗 A 不通：`bash scripts/ue_up.sh` 重來（約 30 秒）；來不及就切備用影片。
- `status.sh` 顯示 PFCP 還沒關聯：剛開機或剛切換，等 1～2 分鐘。
- kill-pdu 之後要再示範：`bash scripts/ue_up.sh`（AMF 偶爾會自動重啟，腳本會等它）。
