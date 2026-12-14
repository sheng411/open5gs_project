# data/

各階段的量測數據，檔名由 `scripts/measure_cp.sh`（VM-CP）與 `scripts/measure_up.sh`（VM-UP）自動產生，做法見 `docs/measure.md`。
**四個階段要在同一台電腦上量**。VM-UP 的檔案要複製到 VM-CP 的同一個 `data/Px/` 後，再跑 `python3 scripts/summarize.py` 產生 `results.md`、`results.csv`。
pcap 不進 repo。

量測條件

電腦：ASUS TUF Gaming F16 筆電，Intel Core i5-14450HX（10 核 16 執行緒）、16 GB RAM（DDR5 5600）、Windows 11、VMware Workstation Pro 17
VM 規格：VM-CP 4 vCPU / 6 GB、VM-UP 2 vCPU / 2 GB（未更動），量測時 VM-OBS 關閉
每階段：PFCP + PDU session 建立 20 輪，iperf3 上行、下行各 30 秒（單次）
