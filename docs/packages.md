# 软件包说明

这份文档说明：**保留了什么**、**想加包该改哪里**、**怎么确认装上了**。

## 一、配置来源

最终配置由三部分合并：

- 上游 [pbs05/ponwrt](https://github.com/pbs05/ponwrt) 的
  `configs/an7581.config` + `configs/release.config`
- 本仓库的 `configs/custom.config`（PON/ONU 菜单、Argon、USB、eBPF/BTF、底层模块）
- 只编译 Nokia XG-040G-MD UBI（`configs/devices/an7581.config`）

## 二、保留的组件

| 类别 | 包/配置 | 作用 |
|---|---|---|
| PON 菜单 | `luci-app-pon` + 中文（pbs05 上游默认） | PON 状态、配置、硬件身份与调试日志 |
| ONU 菜单 | `luci-app-onu` + 中文（naoki66 前端） | ONU 状态、硬件身份、认证、Internet/IPTV/Voice 配置 |
| NPU 状态页 | `luci-app-airoha-npu` | Airoha SoC NPU、CPU、Frame Engine 状态 |
| PON 用户态 | `airoha-pon-daemons`、`airoha-ponctl`、`airoha-pon-debug` | PON 用户态与调试工具 |
| PON 驱动 | `kmod-airoha-xpon`、`kmod-airoha-pon-frontend` | PON 内核驱动 |
| PON 固件 | `airoha-en7581-npu-firmware`、`airoha-en8811h-firmware`、`kmod-phy-airoha-en8811h` | NPU/PHY 固件与驱动 |
| 主题 | `luci-theme-argon`（jerrykuku，默认）、`luci-theme-bootstrap`（基础回退） | LuCI 界面主题 |
| USB 3.0 / 2.0 | `kmod-usb-core`、`kmod-usb2`、`kmod-usb3`、`kmod-usb-storage`、`kmod-usb-storage-uas`、`kmod-usb-xhci-hcd`、`kmod-usb-xhci-mtk` | USB 主机与存储支持 |
| 文件系统 | `kmod-fs-ext4`、`kmod-fs-exfat`、`kmod-fs-ntfs3`、`kmod-fs-vfat`、`e2fsprogs`、`usbutils` | U 盘/移动硬盘挂载与识别 |
| 内核 eBPF / BTF | `CONFIG_KERNEL_DEBUG_INFO_BTF`、`BPF_EVENTS`、`BPF_STREAM_PARSER`、`bpftool-minimal`、`kmod-sched-core`、`kmod-sched-bpf` | eBPF 与 BTF 支持 |
| 基础架构 | `luci-app-package-manager` + 中文、`zoneinfo-asia`、`dnsmasq-full`、`firewall4`、`uhttpd`、`dropbear`、`odhcpd`、SSL、`iwinfo` | LuCI、软件包管理、DNS、防火墙、基础网络 |
| 常用底层模块 | crypto 模块、`kmod-veth`、`kmod-dummy`、`kmod-nft-queue`、`kmod-nfnetlink-queue`、`kmod-mtd-rw` 等 | 后续安装软件所需的常用内核能力 |
| Tailscale NG | `tailscale`、`luci-app-tailscale-ng` + 中文 | Tailscale 组网与 LuCI 管理 |
| 上网时间控制 | `luci-app-timecontrol` | 上网时间 / 黑白名单控制 |
| KMS 服务器 | `vlmcsd`、`luci-app-vlmcsd` + 中文 | KMS 激活服务（菜单名：KMS 服务器） |
| 网络唤醒 | `etherwake`、`luci-app-wol` + 中文 | Wake-on-LAN |
| SmartDNS | `smartdns`、`luci-app-smartdns` + 中文 | DNS 分流与缓存 |
| NATMap | `natmap`、`luci-app-natmap` + 中文 | NAT 端口映射 |
| GitHub 加速 | `ghboost`、`luci-app-ghboost` + Lua 兼容依赖 | 黑猫加速（默认未启用，需安装页面生成的 CA 证书） |
| RTP2HTTPD | `rtp2httpd`、`luci-app-rtp2httpd` + 中文 | IPTV 组播/RTSP 转 HTTP |
| Ttyd | `ttyd`、`luci-app-ttyd` + 中文 | Web 终端 |
| DDNS | `ddns-scripts`、`ddns-scripts-cloudflare`、`luci-app-ddns` + 中文 | 动态 DNS |

上游默认配置里的其它基础库、内核模块和设备固件也会保留。

### 主要第三方来源

| 组件 | 来源 |
|---|---|
| 固件源码 | [pbs05/ponwrt](https://github.com/pbs05/ponwrt) |
| PON 驱动 | [pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers) |
| PON 用户态 / PON 菜单 | [pbs05/openwrt-pon-userspace](https://github.com/pbs05/openwrt-pon-userspace) |
| ONU 菜单 | [naoki66/OpenWrt_ONU_CONFIG](https://github.com/naoki66/OpenWrt_ONU_CONFIG) |
| Argon 主题 | [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) |
| NPU 状态页 | [rchen14b/luci-app-airoha-npu](https://github.com/rchen14b/luci-app-airoha-npu) |
| Tailscale NG | [vad-b/luci-app-tailscale-ng](https://github.com/vad-b/luci-app-tailscale-ng) |
| 上网时间控制 | [gaobin89/luci-app-timecontrol](https://github.com/gaobin89/luci-app-timecontrol) |
| GitHub 加速 | [wzdddyy/luci-app-ghboost](https://github.com/wzdddyy/luci-app-ghboost) |
| RTP2HTTPD | [stackia/rtp2httpd](https://github.com/stackia/rtp2httpd) |
| 其它基础包 | ImmortalWrt / OpenWrt feeds |

## 三、不预装的第三方软件

以下软件不再随固件预装，需要时自行安装或改配置后重新编译：

- Hqos、Diskman、CPU 频率、zram、htop、coremark 等
- Maofan、Footstrap、Vantage 等主题及其配套包
- Passwall、Rclone、UPnP 等额外应用

## 四、想加包？改 `configs/custom.config`

1. 编辑 `configs/custom.config`：

   ```
   CONFIG_PACKAGE_luci-app-xxx=y
   CONFIG_PACKAGE_luci-i18n-xxx-zh-cn=y
   ```

2. 跑一次 **PonWrt 云编译**（勾 `force`）
3. 刷 Release 里新的 `.itb`

官方 feed 里没有的第三方包，需要在工作流里补 `git clone` 步骤。

## 五、怎么确认装上了

```sh
apk info -e <包名>                       # 是否已安装
ls /usr/share/luci/menu.d/ | grep xxx    # 菜单是否写入
ls /usr/lib/lua/luci/i18n/ | grep xxx    # 中文翻译是否在
```

LuCI 界面强刷（`Ctrl+F5`）后菜单才会出现。

## 六、已知装不了的

| 包 | 原因 |
|---|---|
| `passwall` / `ssr-plus` / `mwan3` / `syncdial` | 依赖 iptables，本固件是纯 nftables，内核里没有 `xt_*` / `iptable_*` |
| `luci-app-appfilter`（OAF） | 后端 `appfilter` 不在官方 feed，且历史实现是 iptables |
| 需要 WiFi 的插件（`wifischedule` 等） | 本机没有 WiFi |
| `docker` / `dockerman` | 需要额外内核模块和较大存储 |
