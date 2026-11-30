# 環境變更紀錄（改 VM 前先拍快照，改了什麼寫在這裡）

## 2026-11-30　P0（林祐陞）
- 從 Lab VM 的關機快照 `before-split` 完整複製出 Open5GS-CP、Open5GS-UPF，原 VM 不動。
- 兩台都是 ens33 = NAT、ens37 = LAN segment N4-net；VM-CP 4 vCPU / 6 GB，VM-UP 2 vCPU / 2 GB。
- VM-CP：hostname `cp`；n4net 192.168.56.10/24，路由 10.45.0.0/16 via 192.168.56.20；停用 open5gs-upfd；
  `smf.yaml`、`amf.yaml`、`enb.conf` 的改動見 `configs/vm-cp/*.diff`；`ip_nonlocal_bind=1`。
- VM-UP：hostname `upf`；n4net 192.168.56.20/24；只留 open5gs-upfd（停用其他 open5gs、mongod、dnsmasq）；
  `upf.yaml` 見 `configs/vm-up/upf.yaml.diff`；`ip_forward=1`；NAT 在 `/etc/nftables.d/upf-nat.nft`；開機進 multi-user。
- 兩台：`/etc/resolv.conf` → `/run/NetworkManager/no-stub-resolv.conf`（8.8.8.8 + DHCP 給的 DNS，換電腦也能用）；
  裝了 strongswan、tshark、iperf3、sysstat、moreutils。
- VM-OBS（Kali）：唯一一張網卡接 N4-net，192.168.56.30/24。
- P0 驗證通過：CP→UE、UE→10.45.0.1、UE→8.8.8.8 都通；pcap 三段（p0_assoc / p0_attach / p0_killpdu）已給葉力誠，摘要見 `docs/p0_pfcp.md`。

## 2026-11-30　P1～P3 部署腳本（林祐陞）
- P1：`configs/vm-*/n4guard.nft`，`deploy/p1.sh` 安裝到 `/etc/nftables.d/` 並啟用 nftables（兩台）。
- P2/P3：`configs/common/ipsec_p2.conf`、`ipsec_p3.conf`（IKEv2、ESP transport、AES-256-GCM、PSK）。
  VM-CP `auto=route`、VM-UP `auto=add` ＋ `configs/vm-up/n4ipsec_p*.nft`（fail-closed，理由見 `deploy/README.md`）；`strongswan-starter` 開機啟動。
- `deploy/reset.sh` 回到 P0、`deploy/status.sh` 顯示目前階段。
- 監控：`pfcp_monitor.py` 支援 pcap 離線重播；`configs/vm-up/mon.nft`（nflog group 6，`queue-threshold 1`）。
- 量測：`measure_cp.sh`、`measure_up.sh`、`attach_once.py`、`cpu_sample.py`、`summarize.py`（取代說明書的 attach_bench.sh 與手動 mpstat/pidstat）。
- `ue_up.sh`：srsenb 15 秒沒連上 AMF 就重啟（最多 5 次）；srsue 的 stdin 改為 /dev/null。
- 從 `P0-split-ok` 快照還原後依序跑 p1→p2→p3、reset、重開機，都驗證過（`docs/verify.md`）。
