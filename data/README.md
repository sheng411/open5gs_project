# data/

正式數據只放在**同一台電腦**（林祐陞的電腦）上量的結果，檔名照 `docs/measure.md`。
pcap 不進 repo。

量測條件

電腦：ASUS TUF Gaming F16 筆電，Intel Core i5-14450HX（10 核 16 執行緒）、16 GB RAM（DDR5 5600）、Windows 11、VMware Workstation Pro 17
VM 規格：VM-CP 4 vCPU / 6 GB、VM-UP 2 vCPU / 2 GB（未更動），量測時 VM-OBS 關閉
每階段：PFCP + PDU session 建立 20 輪，iperf3 上行、下行各 30 秒（單次）
