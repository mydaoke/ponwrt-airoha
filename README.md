# PonWrt 自动构建（Nokia XG-040G-MD）

Nokia **XG-040G-MD**（Airoha AN7581）光猫的固件云端编译，基于
[pbs05/ponwrt](https://github.com/pbs05/ponwrt) 源码。

- 仓库里**没有源码树**，只有工作流、配置和脚本，全部公开可查
- 只有一条流水线：**PonWrt 云编译**（产出 `.itb`）
- 只编译 **Nokia XG-040G-MD**（`nokia_xg-040g-md-ubi`）一台设备
- 每周一 01:00（北京时间）检查上游，有更新才编，没更新直接跳过
- 推送不会触发构建，改配置后需要手动 `Run workflow`

## 构建流程

```
周一 01:00（北京时间）
      │ 检查三个上游提交
      ▼
上游有更新 → PonWrt 云编译 → Release 里的 .itb
上游没变   → 跳过
```

编译使用 GitHub Actions 缓存：`.ccache`、host / toolchain（`staging_dir/host*`、
`staging_dir/tool*`）以及下载目录 `dl/`。后续构建可直接复用；配置、脚本或上游提交变化时
会自动生成新的缓存键。

## 产物在哪

```
https://github.com/mydaoke/ponwrt-airoha/releases
  ├── ponwrt-airoha-an7581-nokia_xg-040g-md-ubi-squashfs-sysupgrade.itb   刷这个
  ├── ponwrt-airoha-an7581-nokia_xg-040g-md-ubi-initramfs-recovery.itb    救砖用
  ├── sha256sums                                                          校验
  └── manifest.json                                                       设备清单 + 哈希
```

Release 只保留最近 3 个版本。

## 快速开始

```sh
# 1. 刷机（第一次要先做 Stock2UBI，见 docs/firmware.md）
# 2. 需要额外软件：编辑 configs/custom.config 加包，重跑云编译
```

> 手动触发时如果上游提交没有变化，需要勾选 `force` 才会强制重新编译。

## 设备支持

| 平台 | 设备 | 镜像 |
|---|---|---|
| AN7581 | Nokia XG-040G-MD | `ponwrt-airoha-an7581-nokia_xg-040g-md-ubi-*.itb` |

当前只编译 `nokia_xg-040g-md-ubi` 这一台；其它机型不编译。需要其它机型时，在
`configs/devices/an7581.config` 里调整对应设备的 `=y` / `is not set`。

## 目录

```
.github/workflows/
  build.yml              固件构建：检查上游 → 编译 → 发布 Release
configs/
  devices/an7581.config  设备范围：只保留 Nokia XG-040G-MD
  custom.config          自定义覆盖层（菜单、Argon、USB、eBPF/BTF、常用应用、底层模块等）
scripts/
  check-upstream.sh      三个上游提交 → 发布标签
  configure.sh           合并配置（上游基线 + 设备范围 + 自定义）
  build-local.sh         本地复现云端构建
files/etc/
  uci-defaults/92-…      首次启动：时区、NTP、简体中文
  uci-defaults/93-…      首次启动：移除官方 target 源
  uci-defaults/94-…      首次启动：注释掉公开镜像上 404 的 feed
tools/push.py            没有 git 时用 API 推送本仓库
docs/                    固件、软件包、声明文档
```

> 平台基线配置（`configs/an7581.config`、`configs/release.config`）和 rootfs 覆盖层
> 来自上游源码；本仓库只提供设备范围、自定义配置与构建工作流。

## 上游

| 上游 | 用途 |
|---|---|
| [pbs05/ponwrt](https://github.com/pbs05/ponwrt) | 固件源码（ImmortalWrt 衍生，GPL-2.0） |
| [pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers) | PON 驱动 |
| [pbs05/openwrt-pon-userspace](https://github.com/pbs05/openwrt-pon-userspace) | PON 用户态（含 `luci-app-pon` 默认菜单） |
| [naoki66/OpenWrt_ONU_CONFIG](https://github.com/naoki66/OpenWrt_ONU_CONFIG) | ONU 管理菜单（`luci-app-onu`） |
| [jerrykuku/luci-theme-argon](https://github.com/jerrykuku/luci-theme-argon) | Argon 主题（默认主题） |
| [rchen14b/luci-app-airoha-npu](https://github.com/rchen14b/luci-app-airoha-npu) | Airoha NPU/PPE 状态页 |
| [vad-b/luci-app-tailscale-ng](https://github.com/vad-b/luci-app-tailscale-ng) | Tailscale NG 管理页面 |
| [gaobin89/luci-app-timecontrol](https://github.com/gaobin89/luci-app-timecontrol) | 上网时间控制 |
| [wzdddyy/luci-app-ghboost](https://github.com/wzdddyy/luci-app-ghboost) | GitHub 加速（ghboost） |
| [stackia/rtp2httpd](https://github.com/stackia/rtp2httpd) | RTP2HTTPD 与 LuCI 支持 |

每次构建会锁定固件、PON 驱动、PON 用户态三个上游仓库的具体提交，发布标签由这三个提交哈希计算得出；
ONU 菜单、Argon 主题、NPU 状态页、Tailscale NG、上网时间控制、ghboost、rtp2httpd 在构建时
从各自上游仓库拉取。

## 文档

- [docs/firmware.md](docs/firmware.md) —— 固件：设备、镜像、刷机、PON 校准、限制
- [docs/packages.md](docs/packages.md) —— 预装软件、加包方法、已知装不了的软件
- [docs/DISCLAIMER.md](docs/DISCLAIMER.md) —— 郑重声明与合规免责条款

## 许可与声明

固件源码沿用上游许可（GPL-2.0）；本仓库的脚本与配置见 [LICENSE](LICENSE)。

**使用前请阅读 [郑重声明与合规免责条款](docs/DISCLAIMER.md)。** 刷机有变砖与数据丢失风险，
本项目按「现状」提供、不提供任何担保。
