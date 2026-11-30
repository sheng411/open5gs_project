# deploy 腳本共用：判斷在哪一台、確認以 root 執行
set -e
[ "$(id -u)" = 0 ] || { echo "請用 sudo 執行：sudo bash $0"; exit 1; }
REPO=$(cd "$(dirname "$0")/.." && pwd)
case "$(ip -4 -o addr show | grep -o '192\.168\.56\.[0-9]*' | head -1)" in
  192.168.56.10) ROLE=cp ;;
  192.168.56.20) ROLE=up ;;
  *) echo "找不到 192.168.56.10 / .20，這台不是 VM-CP 或 VM-UP（先確認 N4-net 網卡）"; exit 1 ;;
esac
echo "== 這台是 VM-$(echo $ROLE | tr a-z A-Z)"
