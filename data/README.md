# data/

各階段的量測數據，檔名由 `scripts/measure_cp.sh`（VM-CP）與 `scripts/measure_up.sh`（VM-UP）自動產生，做法見 `docs/measure.md`。
**四個階段要在同一台電腦上量**。VM-UP 的檔案要複製到 VM-CP 的同一個 `data/Px/` 後，再跑 `python3 scripts/summarize.py` 產生 `results.md`、`results.csv`。
pcap 不進 repo。
