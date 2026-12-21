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
  echo "==> 克隆 pbs05/ponwrt 到 $SRC"
  git clone --filter=blob:none https://github.com/pbs05/ponwrt.git "$SRC"
fi

cd "$SRC"
echo "==> 当前上游提交：$(git log -1 --format='%h %ci %s')"

echo "==> 更新并安装 feeds"
./scripts/feeds update -a
./scripts/feeds install -a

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

echo "==> 移除 Honk 与多余主题残留文件"
rm -rf package/luci-theme-maofan package/luci-app-maofan package/maofan-data package/maofan-stun \
       package/luci-theme-footstrap package/luci-theme-vantage package/luci-app-vantage \
       files/etc/config/vantage files/etc/config/vantage_theme \
       files/usr/lib/lua/luci/i18n/vantage-theme.zh-cn.lmo files/usr/lib/lua/luci/i18n/vantage.zh-cn.lmo \
       files/usr/share/luci/menu.d/luci-app-vantage.json \
       files/usr/share/rpcd/acl.d/luci-app-vantage.json files/usr/share/rpcd/acl.d/luci-theme-vantage.json \
       files/usr/share/rpcd/ucode/luci.vantage \
       files/usr/share/ucode/luci/template/themes/vantage \
       files/www/luci-static/resources/menu-vantage.js \
       files/www/luci-static/resources/vantage-theme files/www/luci-static/resources/vantage \
       files/www/luci-static/resources/view/vantage files/www/luci-static/vantage \
       files/usr/bin/sb-honk

echo "==> 移除 WiFi 相关文件（XG-040G-MD 无 WiFi）"
rm -rf files/etc/Wireless
rm -f files/etc/init.d/mt7916-an-eeprom \
      files/etc/hotplug.d/firmware/10-mt7916-an-eeprom \
      files/etc/hotplug.d/net/99-mt7916-cpu-affinity \
      files/usr/libexec/mt7916-cpu-affinity.sh

echo "==> 拉取保留的第三方组件"
mkdir -p package/extra
tmp=$(mktemp -d)
# Airoha NPU / PPE 状态页
rm -rf package/extra/luci-app-airoha-npu
git clone --depth 1 https://github.com/rchen14b/luci-app-airoha-npu.git "$tmp/npu"
cp -a "$tmp/npu" package/extra/luci-app-airoha-npu
# jerrykuku/luci-theme-argon
rm -rf package/extra/luci-theme-argon
git clone --depth 1 https://github.com/jerrykuku/luci-theme-argon.git "$tmp/argon"
mkdir -p package/extra/luci-theme-argon
cp -a "$tmp/argon/." package/extra/luci-theme-argon/
rm -rf package/extra/luci-theme-argon/.git package/extra/luci-theme-argon/compat package/feeds/luci/luci-theme-argon
# naoki66 ONU 菜单：只取 LuCI 前端，后端继续用 pbs05 用户态
rm -rf package/extra/luci-app-onu
git clone --depth 1 https://github.com/naoki66/OpenWrt_ONU_CONFIG.git "$tmp/onu"
mkdir -p package/extra/luci-app-onu
cp -a "$tmp/onu/luci-app-onu/." package/extra/luci-app-onu/
rm -rf package/extra/luci-app-onu/.git package/extra/luci-app-onu/src
rm -f package/extra/luci-app-onu/root/usr/libexec/airoha-pon-data \
      package/extra/luci-app-onu/root/usr/libexec/pon-board-identity
cp -f "$tmp/onu/luci-app-onu/root/usr/libexec/airoha-pon-data" \
      feeds/pon_userspace/luci-app-pon/root/usr/libexec/airoha-pon-data
cp -f "$tmp/onu/luci-app-onu/root/usr/libexec/pon-board-identity" \
      feeds/pon_userspace/luci-app-pon/root/usr/libexec/pon-board-identity
# Tailscale NG
rm -rf package/extra/luci-app-tailscale-ng
git clone --depth 1 https://github.com/vad-b/luci-app-tailscale-ng.git package/extra/luci-app-tailscale-ng
# 上网时间控制
rm -rf package/extra/luci-app-timecontrol
git clone --depth 1 https://github.com/gaobin89/luci-app-timecontrol.git "$tmp/timecontrol"
cp -a "$tmp/timecontrol/luci-app-timecontrol" package/extra/luci-app-timecontrol
# GitHub 加速 ghboost
rm -rf package/extra/ghboost package/extra/luci-app-ghboost
git clone --depth 1 https://github.com/wzdddyy/luci-app-ghboost.git "$tmp/ghboost"
cp -a "$tmp/ghboost/ghboost" package/extra/ghboost
cp -a "$tmp/ghboost/luci-app-ghboost" package/extra/luci-app-ghboost
# stackia/rtp2httpd
rm -rf package/extra/rtp2httpd package/extra/luci-app-rtp2httpd
git clone --depth 1 https://github.com/stackia/rtp2httpd.git "$tmp/rtp2httpd"
mkdir -p package/extra/rtp2httpd package/extra/luci-app-rtp2httpd
cp -a "$tmp/rtp2httpd/openwrt-support/rtp2httpd/." package/extra/rtp2httpd/
cp "$tmp/rtp2httpd/openwrt-support/rtp2httpd/Makefile.versioned" package/extra/rtp2httpd/Makefile
cp -a "$tmp/rtp2httpd/openwrt-support/luci-app-rtp2httpd/." package/extra/luci-app-rtp2httpd/
cp "$tmp/rtp2httpd/openwrt-support/luci-app-rtp2httpd/Makefile.versioned" package/extra/luci-app-rtp2httpd/Makefile
rm -rf package/feeds/packages/rtp2httpd package/feeds/luci/luci-app-rtp2httpd

rm -rf "$tmp"

echo "==> 修复上网时间控制 Hosts 接口兼容"
python3 - <<'PY'
import pathlib, re
p = pathlib.Path("package/extra/luci-app-timecontrol/htdocs/luci-static/resources/view/timecontrol/rules.js")
if p.exists():
    s = p.read_text(encoding="utf-8")
    if "'require network';" not in s:
        s = s.replace("'require rpc';\n", "'require rpc';\n'require network';\n", 1)
    s = s.replace("this.callHostHints(),", "network.getHostHints(),")
    s = re.sub(r"\n\s*callHostHints:\s*rpc\.declare\(\{.*?\}\),\n", "\n", s, count=1, flags=re.S)
    p.write_text(s, encoding="utf-8")
    print("已修复 luci-app-timecontrol 的 getHostHints 调用")
PY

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
