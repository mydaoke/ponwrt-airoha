# 软件包说明

这份文档说明：**固件里预装了什么**、**想加包该改哪里**、**怎么确认装上了**、
**哪些软件不适用**。

## 一、预装配置来源

预装配置由两部分合并：

- 上游 [pbs05/ponwrt](https://github.com/pbs05/ponwrt) 的
  `configs/an7581.config` + `configs/release.config`
- 本仓库的 `configs/custom.config`（叠加 / 覆盖少量项）

## 二、预装软件

主要用户可见软件：

| 类别 | 包 | 作用 |
|---|---|---|
| ONU 菜单 | `luci-app-onu` + 中文、`luci-app-pon-status` | ONU 状态、硬件身份、认证、Internet/IPTV/Voice 配置与光功率状态 |
| PON / 硬件 | `luci-app-airoha-npu`、`airoha-ponctl`、`airoha-pond`、`airoha-pon-debug`、`airoha-en7581-npu-firmware`、`airoha-en8811h-firmware`、`kmod-airoha-xpon`、`kmod-airoha-pon-frontend` | PON 用户态、驱动、调试与 NPU |
| 主题 | `luci-theme-argon`、`luci-theme-bootstrap` | Argon 默认主题；已移除 Maofan、Footstrap |
| Tailscale NG | `tailscale`、`luci-app-tailscale-ng` + 中文 | Tailscale 组网与 LuCI 管理 |
| 上网时间控制 | `luci-app-timecontrol` | 上网时间 / 黑白名单控制 |
| KMS 服务器 | `vlmcsd`、`luci-app-vlmcsd` + 中文 | KMS 激活服务（菜单名：KMS 服务器） |
| 网络唤醒 | `etherwake`、`luci-app-wol` + 中文 | Wake-on-LAN |
| SmartDNS | `smartdns`、`luci-app-smartdns` + 中文 | DNS 分流与缓存 |
| NATMap | `natmap`、`luci-app-natmap` + 中文 | NAT 端口映射 |
| GitHub 加速 | `ghboost`、`luci-app-ghboost` + Lua 兼容依赖 | 黑猫加速，默认未启用 |
| DNS / 网络 | `luci-app-ddns` + 中文、`ddns-scripts`、`ddns-scripts-cloudflare`、`dnsmasq-full`、`luci-app-firewall` + 中文、`luci-app-hqos`、`luci-app-rtp2httpd` + `rtp2httpd` + 中文、`luci-app-ttyd` + 中文 | DDNS、DNS、防火墙、流控、IPTV、Web 终端 |
| 存储 / USB | `luci-app-diskman` + 中文、`e2fsprogs`、`f2fs-tools`、`mount-utils`、`usbutils`、`pciutils`、`kmod-fs-ext4` / `exfat` / `ntfs3` / `vfat`、`kmod-usb3` 等 | 磁盘管理与 USB 存储 |
| CPU / 性能 | `luci-app-cpufreq` + `cpufreq` + 中文、`zram-swap`、`kmod-zram`、`coremark`、`bpftool-minimal`、`autocore`、`htop`、`iperf3`、`ethtool`、`tcpdump`、`yq`、`curl` | CPU 调频、ZRAM、性能测试 |
| 系统 / 界面 | `luci-app-package-manager` + 中文、`zoneinfo-asia`、简体中文、国内 NTP、`dropbear`、`uhttpd`、`firewall4`、`odhcpd`、`dnsmasq` 等 | 基础管理与界面 |

其余是上游带出的基础库、内核模块、设备固件和驱动，不在这里逐一列出。

> XG-040G-MD 没有 WiFi，不预装 WiFi 驱动和无线工具（`wpad-openssl`、`wireless-regdb`、
> `iw`、`kmod-cfg80211`、`kmod-mac80211`、`kmod-mt7915e`、`kmod-mt7916-firmware`）；
> `iwinfo` / `rpcd-mod-iwinfo` 等 LuCI 状态页基础依赖保留。
>
> `ghboost` 默认处于关闭状态；首次使用请在 LuCI「服务 → 黑猫加速」启用，并把页面生成的
> CA 证书安装到客户端。

### 主要第三方来源

| 软件 | 来源 |
|---|---|
| Tailscale NG | [vad-b/luci-app-tailscale-ng](https://github.com/vad-b/luci-app-tailscale-ng) |
| 上网时间控制 | [gaobin89/luci-app-timecontrol](https://github.com/gaobin89/luci-app-timecontrol) |
| PON 用户态与 ONU 菜单 | [naoki66/OpenWrt_ONU_CONFIG](https://github.com/naoki66/OpenWrt_ONU_CONFIG) |
| PON 驱动 | [pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers) |
| rtp2httpd / LuCI 支持 | [stackia/rtp2httpd](https://github.com/stackia/rtp2httpd) |
| Argon 主题 | [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) |
| GitHub 加速 | [wzdddyy/luci-app-ghboost](https://github.com/wzdddyy/luci-app-ghboost) |
| Airoha NPU 状态页 | [rchen14b/luci-app-airoha-npu](https://github.com/rchen14b/luci-app-airoha-npu) |
| 其它社区应用 | ImmortalWrt / OpenWrt feeds |

## 三、想加包？改 `configs/custom.config`

1. 编辑 `configs/custom.config`：

   ```
   CONFIG_PACKAGE_luci-app-xxx=y
   CONFIG_PACKAGE_luci-i18n-xxx-zh-cn=y
   ```

2. 跑一次 **PonWrt 云编译**（勾 `force`）
3. 刷 Release 里新的 `.itb`

官方 feed 里没有的第三方包，需要在工作流里补 `git clone` 步骤。

## 四、怎么确认真的装上了

```sh
apk info -e <包名>                       # 是否已安装
ls /usr/share/luci/menu.d/ | grep xxx    # 菜单是否写入
ls /usr/lib/lua/luci/i18n/ | grep xxx    # 中文翻译是否在
```

LuCI 界面强刷（`Ctrl+F5`）后菜单才会出现。

## 五、已知装不了的

| 包 | 原因 |
|---|---|
| `passwall` / `ssr-plus` / `mwan3` / `syncdial` | 依赖 iptables，本固件是纯 nftables，内核里没有 `xt_*` / `iptable_*` |
| `luci-app-appfilter`（OAF） | 后端 `appfilter` 不在官方 feed，且历史实现是 iptables |
| 需要 WiFi 的插件（`wifischedule` 等） | 本机没有 WiFi |
| `docker` / `dockerman` | 需要额外内核模块和较大存储 |
