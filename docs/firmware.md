# 固件说明

云端自动编译的 PonWrt 固件，面向 Nokia XG-040G-MD（Airoha AN7581）光猫。

## 一、这是什么

- 上游：[pbs05/ponwrt](https://github.com/pbs05/ponwrt)，每次构建锁定到具体提交
- 只编译 **Nokia XG-040G-MD**（`nokia_xg-040g-md-ubi`）
- 预装软件由上游 `configs/an7581.config`、`configs/release.config` 和本仓库
  `configs/custom.config` 合并决定，主要包括 PON 管理菜单、Airoha NPU 状态页、Argon 默认主题、
  USB 3.0/2.0 与存储、内核 eBPF/BTF、Tailscale NG、上网时间控制、KMS 服务器、网络唤醒、
  SmartDNS、NATMap、ghboost、RTP2HTTPD、Ttyd、DDNS 以及常用底层模块；完整列表见
  [packages.md](packages.md)
- 每次构建使用 GitHub Actions 缓存（ccache、host / toolchain、下载目录），后续编译更快

## 二、支持设备

| 平台 | 设备 | 说明 |
|---|---|---|
| AN7581 | `nokia_xg-040g-md-ubi` | Nokia XG-040G-MD，当前唯一编译的机型 |

其它机型不编译；需要时可在 `configs/devices/an7581.config` 中调整设备开关后重新构建。

## 三、镜像文件

命名规则：

```
ponwrt-airoha-<平台>-<设备>-<类型>.itb
```

| 类型 | 用途 |
|---|---|
| `squashfs-sysupgrade` | **刷这个**，U-Boot Web 恢复和 LuCI 升级都认 |
| `initramfs-recovery` | 恢复镜像，救砖时在 U-Boot Web 恢复里用 |

Release 里另有 `sha256sums` 和 `manifest.json`：
`sha256sum -c sha256sums` 校验全部镜像，`manifest.json` 列出每个镜像的平台、设备、
类型、大小和 sha256。

Release 只保留最近 3 个版本。

## 四、刷入

**第一次**必须先把原厂分区改成 UBI：

1. 用 [AN758x-Stock2UBI](https://github.com/pbs05/an758x-stock2ubi) 备份原厂固件、建立 UBI 卷
2. **务必先备份**，原厂校准和身份数据丢了很难恢复
3. 之后用 [AN758x U-Boot](https://github.com/pbs05/uboot-an758x) 的 Web 恢复页刷 `.itb`

已经在跑 UBI 版固件的机器：直接在 LuCI「系统 → 备份/升级」里刷 `sysupgrade` 镜像即可。

## 五、首次启动做了什么

`files/etc/uci-defaults/` 里的脚本会在首次启动时跑一次（跑完自动删除）：

| 脚本 | 作用 |
|---|---|
| `92-ponwrt-defaults` | 时区 `Asia/Shanghai`、国内 NTP、LuCI 默认简体中文 |
| `93-remove-target-feed` | 去掉官方 target 源 |
| `94-clean-feeds` | 注释掉公开镜像上不存在的 feed（`pon_drivers` / `pon_userspace` / `video`），避免 `apk update` 刷 404 警告 |
| `99-luci-theme-argon` | 将 Argon 设为默认主题，清理已移除主题的残留设置（保留 Bootstrap 回退） |

## 六、登录

- 后台：**http://192.168.1.1**（默认 LAN 地址，按实际情况修改）
- 用户：`root`，密码：**无** —— 首次登录请立刻设置密码

## 七、恢复 PON 校准数据（必做）

全新刷入后 PON 一般**注册不上**，需要先写入原厂校准：

- 位置：LuCI → **网络 → PON → 配置 / 硬件身份**
- 需要 `bosa` / `ri` 等校准文件，从原厂固件里备份出来
- 写入后重启，再去做认证

校准数据不随固件走，每次全新刷机都要重写。

## 八、拨号 / 上网

- 认证：LuCI → **网络 → PON → 配置**（GPON SN / 密码、EPON 逻辑 ID）
- 拨号：**网络 → 接口**，PPPoE 或 DHCP
- 认证成功但没网 → 检查 VLAN、看 PON → 状态页的光功率

## 九、预装了什么

主要保留组件：

| 类别 | 内容 |
|---|---|
| PON 菜单 | `luci-app-pon` + 中文、`luci-app-airoha-npu`、`airoha-ponctl` / `airoha-pond` |
| 主题 | `luci-theme-argon`（jerrykuku，默认）、`luci-theme-bootstrap`（基础回退） |
| USB 3.0 / 2.0 与存储 | `kmod-usb2` / `kmod-usb3`、`kmod-usb-storage*`、`kmod-usb-xhci-*`、`kmod-fs-ext4` / `exfat` / `ntfs3` / `vfat`、`usbutils`、`e2fsprogs` |
| 内核 eBPF / BTF | 开启 `DEBUG_INFO_BTF`、`BPF_EVENTS`、`BPF_STREAM_PARSER`；`bpftool-minimal`、`kmod-sched-core` / `kmod-sched-bpf` |
| 基础架构 / 常用底层 | `luci-app-package-manager` + 中文、`zoneinfo-asia`、`dnsmasq-full`、`firewall4`、`uhttpd`、`dropbear`、SSL、`iwinfo`、常用 crypto/USB/网络模块 |
| 组网 / 控制 | `tailscale`、`luci-app-tailscale-ng` + 中文、`luci-app-timecontrol` |
| KMS 服务器 / 网络唤醒 | `vlmcsd`、`luci-app-vlmcsd` + 中文、`etherwake`、`luci-app-wol` + 中文 |
| DNS / NAT | `smartdns`、`luci-app-smartdns` + 中文、`natmap`、`luci-app-natmap` + 中文 |
| GitHub 加速 | `ghboost`、`luci-app-ghboost`（默认未启用，需安装 CA 证书） |
| IPTV / 终端 / 动态 DNS | `rtp2httpd`、`luci-app-rtp2httpd` + 中文、`ttyd`、`luci-app-ttyd` + 中文、`ddns-scripts`、`ddns-scripts-cloudflare`、`luci-app-ddns` + 中文 |

其余是上游带出的基础组件（内核、`base-files`、`dnsmasq`、`firewall4`、`odhcpd`、
PON 驱动等）。除上述指定组件外，不再预装 Hqos、Diskman、CPU 频率、zram、htop、coremark 等
其它额外第三方软件。naoki66 ONU 菜单已移除，仅保留固件默认 PON 菜单。完整说明见 [packages.md](packages.md)。

## 十、添加额外功能

固件内置了上游官方用户态软件包源（base / luci / packages / routing / telephony），
可按需用 `apk` 安装纯用户态包；是否能与当前固件 ABI 匹配需自行确认。

更稳妥的方式是在 `configs/custom.config` 里加包后重新编译固件：

```
CONFIG_PACKAGE_luci-app-xxx=y
CONFIG_PACKAGE_luci-i18n-xxx-zh-cn=y
```

## 十一、已知限制

| 限制 | 影响 |
|---|---|
| **纯 nftables，无 iptables** | passwall、ssr-plus、mwan3、syncdial 等不适用 |
| **无 WiFi** | XG-040G-MD 没有无线网卡，只能通过有线 LAN 使用 |
| **旁路由模式** | 只有把网关指向它的设备，防火墙规则和 DNS 才经过它 |
| **PON 校准数据不随固件走** | 每次全新刷机都要重新写 |

## 十二、出问题

| 现象 | 排查 |
|---|---|
| 刷完起不来 | 用 `initramfs-recovery.itb` 进 Web 恢复，再刷 sysupgrade |
| PON 注册不上 | 先确认校准数据写了（网络 → PON → 配置 / 硬件身份） |
| `apk update` 有 404 警告 | `94-clean-feeds` 没跑（升级后首次启动才跑），可手动注释对应行 |
| 想退回旧版本 | Release 里保留最近 3 个版本，直接刷旧的 `.itb` |

## 十三、许可

固件源码沿用上游许可（GPL-2.0）；本仓库的脚本与配置见 [../LICENSE](../LICENSE)。
