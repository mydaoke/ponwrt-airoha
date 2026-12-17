# PonWrt 自动构建（Airoha AN7581 / AN7583）

Airoha **AN7581 / AN7583** 平台光猫（Nokia XG-040G-MD、XG-040G-MF 等）的固件云端编译，基于 [wuziwei/ponwrt-AN7581](https://github.com/wuziwei/ponwrt-AN7581) 源码。

- 仓库里**没有源码树**，只有工作流、配置和脚本，全部公开可查
- 只有一条流水线：**PonWrt 云编译**（出 `.itb`）
- 固件每周一 01:00（北京时间）检查一次上游，有更新才编，没更新直接跳过
- 推送不会触发构建，改配置后需要手动 `Run workflow`

## 构建流程

```
周一 01:00（北京时间）
      │ 检查三个上游提交
      ▼
上游有更新 → PonWrt 云编译（14 台设备，约 2 小时）→ Release 里的 .itb
上游没变   → 跳过
```

编译时使用 GitHub Actions 缓存：`.ccache`、host / toolchain（`staging_dir/host*`、`staging_dir/tool*`）以及下载目录 `dl/`，后续构建可直接复用；配置或上游提交变化时会自动生成新的缓存键。

## 产物在哪

```
https://github.com/mydaoke/ponwrt-airoha/releases
  ├── ponwrt-airoha-<平台>-<设备>-squashfs-sysupgrade.itb   刷这个
  ├── ponwrt-airoha-<平台>-<设备>-initramfs-recovery.itb    救砖用
  ├── sha256sums                                            校验
  └── manifest.json                                         设备清单 + 哈希
```

## 快速开始

```sh
# 1. 刷机（第一次要先做 Stock2UBI，见 docs/firmware.md）
# 2. 登录后按需在 configs/custom.config 里加包，重跑云编译
```

## 设备支持

| 平台 | 台数 | 机型 |
|---|---|---|
| AN7581 | 12 | Nokia XG-040G-MD / TF；烽火 AN4475-g2 / HG5382a / HG5585f-ct / HG5585f-cu；Gemtek XG2010G / W1700K；Quantum Q1000K；Unionman UNG00A；ZNXT ZN504XG-D / ZN515XG-D |
| AN7583 | 2 | Nokia XG-040G-MF、XG-040G-MF-ubi |

`-usb-sfp` 变体和 `nokia_valyrian` 不编（前者 USB3 与第二个 2.5G 口二选一，后者上游没有固件镜像）。

所有设备**共用同一份内核**。

## 目录

```
.github/workflows/
  build.yml            固件：检查上游 → 编译 14 台设备 → 发布 Release
configs/
  devices/an7581.config   AN7581 要编哪 12 台
  devices/an7583.config   AN7583 要编哪 2 台
  custom.config           覆盖层（ONU 菜单、主题、软件包页、时区）
scripts/
  check-upstream.sh      三个上游提交 → 发布标签
  configure.sh           合并配置（上游基线 + 设备范围 + 自定义）
  build-local.sh         本地复现云端构建
files/etc/
  uci-defaults/92-…      首次启动：时区、NTP、简体中文
  uci-defaults/93-…      首次启动：移除官方 target 源
  uci-defaults/94-…      首次启动：注释掉公开镜像上 404 的 feed
tools/push.py            没有 git 时用 API 推送本仓库
docs/                    固件、包清单、声明
```

> 平台的基线配置（`configs/an7581.config`、`configs/release.config`）在上游源码里，
> 本仓库只提供设备范围和自定义覆盖层。

## 上游

| 上游 | 用途 |
|---|---|
| [wuziwei/ponwrt-AN7581](https://github.com/wuziwei/ponwrt-AN7581) | 固件源码（ImmortalWrt 衍生，GPL-2.0） |
| [pbs05/openwrt-pon-drivers](https://github.com/pbs05/openwrt-pon-drivers) | PON 驱动 |
| [naoki66/OpenWrt_ONU_CONFIG](https://github.com/naoki66/OpenWrt_ONU_CONFIG) | PON 用户态 + ONU 菜单 |

每次构建都会锁定到这三个仓库的具体提交，标签由三个提交哈希算出。

## 文档

- [docs/firmware.md](docs/firmware.md) —— 固件：设备、镜像、刷机、PON 校准、限制
- [docs/packages.md](docs/packages.md) —— 预装了什么、想加包改哪里

## 许可与声明

固件源码沿用上游许可（GPL-2.0）；本仓库的脚本与配置见 [LICENSE](LICENSE)。

**使用前请阅读 [郑重声明与合规免责条款](docs/DISCLAIMER.md)。** 刷机有变砖与数据丢失风险，
本项目按「现状」提供、不提供任何担保，也不收集任何用户数据。
