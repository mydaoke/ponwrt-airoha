#!/usr/bin/env bash
# 本地复现云端构建（Ubuntu 22.04/24.04 或 WSL，至少 20 GB 空闲磁盘、8 GB 内存）。
#
#   ./scripts/build-local.sh an7581              # 源码放在 ./ponwrt
#   ./scripts/build-local.sh an7581 ./work/ponwrt
#
# 首次会克隆上游源码（约 300 MB），之后复用同一份目录。
set -euo pipefail

TARGET="${1:-}"
SRC="${2:-./ponwrt}"

case "$TARGET" in
  an7581) ;;
  *) echo "用法: $0 an7581 [源码目录]" >&2; exit 1 ;;
esac

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)

if [ ! -d "$SRC/.git" ]; then
  echo "==> 克隆 wuziwei/ponwrt-AN7581 到 $SRC"
  git clone --filter=blob:none https://github.com/wuziwei/ponwrt-AN7581.git "$SRC"
fi

cd "$SRC"
echo "==> 当前上游提交：$(git log -1 --format='%h %ci %s')"

echo "==> 切换 PON 用户态 feed"
grep -q pon_userspace feeds.conf.default || {
  echo "feeds.conf.default 里没有 pon_userspace"; exit 1; }
sed -i "s|https://github.com/pbs05/openwrt-pon-userspace.git|https://github.com/naoki66/OpenWrt_ONU_CONFIG.git|" \
  feeds.conf.default
grep -q "github.com/naoki66/OpenWrt_ONU_CONFIG.git" feeds.conf.default || {
  echo "feed 地址替换失败"; exit 1; }

echo "==> 更新并安装 feeds"
./scripts/feeds update -a
./scripts/feeds install -a

echo "==> 准备上游定制包"
python3 - <<'PY'
import pathlib

p = pathlib.Path("scripts/customize.sh")
s = p.read_text(encoding="utf-8")
old = 'if [ -d "./feeds/pon_userspace" ] && [ -f "$TOP_DIR/patches/08-pon-userspace-huawei-omci-me.patch" ]; then'
if old in s:
    p.write_text(s.replace(old, "if false; then", 1), encoding="utf-8")
    print("已跳过与 naoki66 用户态不兼容的 OMCI 补丁")
PY
bash scripts/customize.sh

echo "==> 移除 Honk 加速配置"
python3 - <<'PY'
import pathlib

p = pathlib.Path("files/etc/uci-defaults/99-custom-settings")
if p.exists():
    s = p.read_text(encoding="utf-8")
    for line in (
        "set firewall.honk_ppe_gate=include\n",
        "set firewall.honk_ppe_gate.type='script'\n",
        "set firewall.honk_ppe_gate.path='/usr/libexec/honk-ppe-gate.sh'\n",
        "set firewall.honk_ppe_gate.fw4_compatible='1'\n",
        "set firewall.honk_ppe_gate.enabled='1'\n",
    ):
        s = s.replace(line, "")
    p.write_text(s, encoding="utf-8")
pathlib.Path("files/usr/libexec/honk-ppe-gate.sh").unlink(missing_ok=True)
PY

echo "==> 移除 WiFi 相关文件（XG-040G-MD 无 WiFi）"
rm -rf files/etc/Wireless
rm -f files/etc/init.d/mt7916-an-eeprom \
      files/etc/hotplug.d/firmware/10-mt7916-an-eeprom \
      files/etc/hotplug.d/net/99-mt7916-cpu-affinity \
      files/usr/libexec/mt7916-cpu-affinity.sh

echo "==> 拉取第三方插件"
mkdir -p package/extra
rm -rf package/extra/luci-app-tailscale-ng
git clone --depth 1 https://github.com/vad-b/luci-app-tailscale-ng.git package/extra/luci-app-tailscale-ng
tmp=$(mktemp -d)
git clone --depth 1 https://github.com/gaobin89/luci-app-timecontrol.git "$tmp/timecontrol"
rm -rf package/extra/luci-app-timecontrol
cp -a "$tmp/timecontrol/luci-app-timecontrol" package/extra/luci-app-timecontrol
rm -rf package/extra/ghboost package/extra/luci-app-ghboost
git clone --depth 1 https://github.com/wzdddyy/luci-app-ghboost.git "$tmp/ghboost"
cp -a "$tmp/ghboost/ghboost" package/extra/ghboost
cp -a "$tmp/ghboost/luci-app-ghboost" package/extra/luci-app-ghboost
rm -rf "$tmp"

echo "==> 叠加 files/ 覆盖层"
mkdir -p files
cp -a "$REPO_ROOT/files/." files/

echo "==> 生成 .config"
bash "$REPO_ROOT/scripts/configure.sh" "$TARGET"

echo "==> 开始编译（首次约 2-4 小时）"
make -j"$(nproc)"

echo
echo "==> 固件目录：$(pwd)/bin/targets/airoha/$TARGET"
ls -lh "bin/targets/airoha/$TARGET"
