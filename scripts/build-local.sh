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

echo "==> 更新并安装 feeds"
./scripts/feeds update -a
./scripts/feeds install -a

echo "==> 准备上游定制包"
python3 - <<'PY'
import pathlib

p = pathlib.Path("scripts/customize.sh")
s = p.read_text(encoding="utf-8")
for patch in (
    "05-pon-drivers-xgpon-rx-mbi-recovery.patch",
    "07-pon-userspace-ctc-preserve-all-vlans.patch",
    "08-pon-userspace-huawei-omci-me.patch",
    "04-luci-flash-wait-offline-before-reconnect.patch",
):
    needle = f'&& git apply "$TOP_DIR/patches/{patch}")'
    repl = f'&& git apply "$TOP_DIR/patches/{patch}") || true'
    if needle in s and repl not in s:
        s = s.replace(needle, repl)
old_check = 'if ! grep -q "xgpon_rx_overrun_recovery" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-xgpon.c" 2>/dev/null; then'
new_check = 'if ! grep -qs "xgpon_rx_overrun_recovery" "./feeds/pon_drivers/airoha-xpon/src/airoha-xpon-xgpon.c" "./feeds/pon_drivers/airoha-xpon/src/xpon_mac/xgpon.c" 2>/dev/null; then'
s = s.replace(old_check, new_check)
p.write_text(s, encoding="utf-8")
print("已为上游 PON/LuCI 补丁加入失败容错")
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

echo "==> 修复上网时间控制 Hosts 接口兼容"
python3 - <<'PY'
import pathlib

p = pathlib.Path("package/extra/luci-app-timecontrol/htdocs/luci-static/resources/view/timecontrol/rules.js")
if p.exists():
    s = p.read_text(encoding="utf-8")
    if "'require network';" not in s:
        s = s.replace("'require rpc';\n", "'require rpc';\n'require network';\n", 1)
    old = """	callHostHints: rpc.declare({
    		object: 'luci-rpc',
    		method: 'getHostHints',
    		expect: { '': {} }
    	}),

    """
    if old in s:
        s = s.replace(old, "", 1)
    s = s.replace("\t\t\tthis.callHostHints(),\n", "\t\t\tnetwork.getHostHints(),\n", 1)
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
