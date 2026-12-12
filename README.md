# Group 4 Mini Project：N4/PFCP 介面防護

NTHU 115-1 Next Generation Mobile Networks　第 4 組（林祐陞、葉力誠、高銘佑）

把 Open5GS 的 UPF 拆到第二台 VM，讓 N4（PFCP，UDP 8805）真的走在網路上，然後一層一層加防護並量測代價：

| 階段 | 加上的防護 | 部署 |
|---|---|---|
| P0 | 無（拆分後的基準線） | 雲端的 VM 映像本身 |
| P1 | nftables 來源白名單（UPF 的 8805/2152 只收 .10，SMF 的 8805 只收 .20） | `deploy/p1.sh` |
| P2 | + strongSwan IPsec 保護 N4（PFCP） | `deploy/p2.sh` |
| P3 | + IPsec 也保護 N3（GTP-U） | `deploy/p3.sh` |
| 全程 | PFCP 監控程式（統計、未授權來源告警、Session Deletion 告警） | `scripts/pfcp_monitor.py` |

## 分工

| 組員 | 負責 |
|---|---|
| 林祐陞 | 環境拆分與 P0、P1 白名單、P2/P3 fail-closed IPsec、PFCP 監控程式、部署腳本（`deploy/`）、功能驗證、量測腳本與 P0～P3 量測、repo 與文件 |
| 高銘佑 | VM 部署（匯入 VM、用 `deploy/` 把 P0 帶到 P3）、Demo 影片錄製、期末簡報（Project_Group4） |
| 葉力誠 | 上台報告、報告後的書面報告（Report_Group4） |

功能驗證結果見 [`docs/verify.md`](docs/verify.md)；量測方法見 `group4_量測指南.pdf`（雲端硬碟）與 [`docs/measure.md`](docs/measure.md)。

## 拓撲

```
VM-CP  192.168.56.10  AMF、SMF 等、srsenb、srsue（ens37）
   │  N4 PFCP 8805 / N3 GTP-U 2152      LAN segment「N4-net」192.168.56.0/24
VM-UP  192.168.56.20  只跑 UPF、ogstun 10.45.0.1/16、NAT → N6（ens33）
VM-OBS 192.168.56.30  未授權主機（Kali），送測試封包
```

VM 帳號密碼與匯入方式見 `group4_架構與分工說明.pdf`（雲端硬碟）。

## 目錄

```
configs/
  vm-cp/   smf.yaml.diff amf.yaml.diff enb.conf.diff 90-n4.conf   P0 已套用（參考用）
           n4guard.nft                                            P1 白名單（VM-CP 版）
  vm-up/   upf.yaml.diff upf-nat.nft 90-n4.conf                   P0 已套用（參考用）
           n4guard.nft                                            P1 白名單（VM-UP 版）
           n4ipsec_p2.nft n4ipsec_p3.nft                          P2/P3：VM-UP 丟掉沒經過 IPsec 的封包
           mon.nft                                                監控程式用的 nflog（手動載入）
  common/  ipsec_p2.conf ipsec_p3.conf ipsec.secrets.example      P2/P3 的 strongSwan 設定
deploy/    p1.sh p2.sh p3.sh   從 P0 依序套用到各階段（兩台各跑一次，先 VM-UP 再 VM-CP）
           reset.sh            回到 P0
           status.sh           顯示目前階段與狀態
scripts/   p0_check.sh         檢查 VM 是否在 P0 狀態
           ue_up.sh            VM-CP 一鍵啟動 srsenb + srsue
           kill_pdu.sh         從 SBI 釋放 PDU Session（Lab 2 的 kill-pdu）
           obs_pfcp.py         VM-OBS 用：送 PFCP Heartbeat（可偽造來源）測試防護
           pfcp_monitor.py     PFCP 監控（網卡、nflog 或 pcap）
           measure_cp.sh measure_up.sh attach_once.py cpu_sample.py pfcp_rtt.py summarize.py   量測
data/      P0/ P1/ P2/ P3/  量測數據（results.md 由 summarize.py 產生）
docs/      verify.md demo.md measure.md changes.md challenges.md p0_pfcp.md
```

## 快速開始（匯入 VM 之後）

```bash
# 兩台各做一次
git clone https://github.com/sheng411/open5gs_project.git && cd open5gs_project
bash scripts/p0_check.sh                 # 全部 [OK] 才繼續
# VM-CP：讓 UE 上網
bash scripts/ue_up.sh
# 往上加防護：每一步都「先 VM-UP、再 VM-CP」各跑一次，跑完等 1～2 分鐘
sudo bash deploy/p1.sh
sudo bash deploy/p2.sh                   # 第一次會要你輸入 PSK（兩台要一樣）
sudo bash deploy/p3.sh
sudo bash deploy/status.sh               # 看目前階段
sudo bash deploy/reset.sh                # 回到 P0
```

## 規則

- **這個 repo 是公開的**：PSK（`ipsec.secrets`）、pcap、VM 檔案都不要 commit（`.gitignore` 已擋）。
- 每個人的 VM 是獨立副本；改了什麼都寫成 repo 裡的檔案，並記在 `docs/changes.md`。
- 正式數據要在**同一台電腦**上量完 P0～P3，放 `data/Px/`。
