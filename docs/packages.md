# 软件包说明

这份文档回答三件事：**固件里预装了什么**、**想加包该改哪里**、**已知装不了什么**。

## 一、固件里预装的

预装配置由两部分合并：

- 上游 [wuziwei/ponwrt-AN7581](https://github.com/wuziwei/ponwrt-AN7581) 的
  `configs/an7581.config` + `configs/release.config`
- 本仓库的 `configs/custom.config`（叠加 / 覆盖少量项）

主要用户可见软件：

| 类别 | 包 | 作用 |
|---|---|---|
| ONU / PON | `luci-app-onu` + 中文、`luci-app-pon-status` | ONU 菜单与状态卡片（本仓库叠加；上游的 `luci-app-pon` 已关闭） |
| PON / 硬件 | `luci-app-airoha-npu`、`airoha-ponctl`、`airoha-pond`、`airoha-pon-debug` | PON 驱动、调试与 NPU 控制 |
| 主题 | `luci-theme-argon`、`luci-theme-bootstrap`、`luci-theme-footstrap`、`luci-theme-maofan`、`luci-app-maofan` | 默认主题 Maofan（由上游 `99-custom-settings` 设置） |
| 网络 | `luci-app-ddns` + 中文、`ddns-scripts`、`ddns-scripts-cloudflare`、`dnsmasq-full`、`luci-app-firewall`、`luci-app-hqos`、`luci-app-rtp2httpd` + `rtp2httpd`、`luci-app-ttyd` + 中文 | DDNS、DNS、防火墙、流控、IPTV、终端 |
| Tailscale NG | `tailscale`、`luci-app-tailscale-ng` + 中文 | Tailscale 组网与 LuCI 管理 |
| 上网时间控制 | `luci-app-timecontrol` | 上网时间/黑白名单控制 |
| Vlmcsd KMS | `vlmcsd`、`luci-app-vlmcsd` + 中文 | KMS 激活服务 |
| 网络唤醒 | `etherwake`、`luci-app-wol` + 中文 | Wake-on-LAN |
| SmartDNS | `smartdns`、`luci-app-smartdns` + 中文 | DNS 分流与缓存 |
| NATMap | `natmap`、`luci-app-natmap` + 中文 | NAT 端口映射 |
| 存储 / USB | `luci-app-diskman` + 中文、`e2fsprogs`、`f2fs-tools`、`kmod-fs-ext4` / `exfat` / `ntfs3` / `vfat`、`kmod-usb3` 等、`usbutils`、`pciutils` | 磁盘管理与 USB 存储 |
| CPU / 性能 | `luci-app-cpufreq` + `cpufreq`、`zram-swap`、`coremark`、`bpftool-minimal`、`htop`、`iperf3`、`ethtool` | CPU 调频、内存压缩与性能工具 |
| 系统 / 界面 | `luci-app-package-manager` + 中文、`zoneinfo-asia`、简体中文、国内 NTP、`dropbear`、`uhttpd`、`firewall4`、`odhcpd` | 基础管理与界面 |

其余是上游带出的基础库、内核模块、WiFi 与 PON 驱动等，不在这里逐一列出。

> `passwall`、`rclone` 相关配置已全部关闭；`msd_lite`、Honk 相关包也已关闭，因此都不会预装。

## 二、想加包？改 `configs/custom.config`

1. 编辑 `configs/custom.config`：
   ```
   CONFIG_PACKAGE_luci-app-xxx=y
   CONFIG_PACKAGE_luci-i18n-xxx-zh-cn=y
   ```
2. 跑一次 **PonWrt 云编译**（勾 `force`）
3. 刷 Release 里新的 `.itb`

官方 feed 里没有的第三方包，需要在工作流里补 `git clone` 步骤。

## 三、怎么确认真的装上了

```sh
apk info -e <包名>                       # 是否已安装
ls /usr/share/luci/menu.d/ | grep xxx    # 菜单是否写入
ls /usr/lib/lua/luci/i18n/ | grep xxx    # 中文翻译是否在
```

LuCI 界面强刷（`Ctrl+F5`）后菜单才会出现。

## 四、已知装不了的

| 包 | 原因 |
|---|---|
| `passwall` / `ssr-plus` / `mwan3` / `syncdial` | 依赖 iptables，本固件是纯 nftables，内核里没有 `xt_*` / `iptable_*` |
| `luci-app-appfilter`（OAF） | 后端 `appfilter` 不在官方 feed，且历史实现是 iptables |
| 需要 WiFi 的插件（`wifischedule` 等） | 本机没有 WiFi |
| `docker` / `dockerman` | 要额外 kmod 和较大存储 |
