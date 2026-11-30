# 量測（詳細步驟見雲端硬碟的 group4_量測指南.pdf）

在**同一台電腦**上，依序在 P0、P1、P2、P3 各量一次。每個階段：

```bash
# 0. 兩台確認階段正確、PFCP 已關聯（剛切換要等 1～2 分鐘）
sudo bash deploy/status.sh
# 1. VM-CP：PFCP 延遲 + PDU session 建立時間（20 輪，約 5 分鐘）
sudo PART=pfcp bash scripts/measure_cp.sh P0
# 2. 吞吐量 + CPU：先 VM-UP，再 VM-CP（照畫面提示按 Enter；上行、下行各 30 秒）
sudo bash scripts/measure_up.sh P0          # VM-UP
sudo PART=tput bash scripts/measure_cp.sh P0  # VM-CP
# 3. 把 VM-UP 的檔案複製到 VM-CP（密碼見架構與分工說明 PDF）
scp user@192.168.56.20:open5gs_project/data/P0/* ~/open5gs_project/data/P0/
```

四個階段都量完後，在 VM-CP：`python3 scripts/summarize.py` → `data/results.md`、`data/results.csv`。

| 量測 | 檔案（data/Px/） | 產生者 |
|---|---|---|
| PFCP 往返延遲（Est / Mod / Del / Heartbeat） | `pfcp_Px.csv`、`pfcp_rtt_Px.txt` | measure_cp.sh 第 1 段 |
| PDU session 建立時間 | `attach_Px.csv` | measure_cp.sh 第 1 段 |
| 吞吐量（上行 / 下行） | `iperf_ul_Px.json`、`iperf_dl_Px.json` | measure_cp.sh 第 2 段 |
| VM-UP 的 CPU（%soft、UPF 程序 CPU%） | `cpu_ul_Px.csv`、`cpu_dl_Px.csv`、`iperf_srv_*_Px.json` | measure_up.sh |

量測時：不要開監控程式（tshark 會吃 CPU）、主機不要跑其他吃資源的東西、VM-OBS 可以關掉。
