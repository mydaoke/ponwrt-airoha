# 软件包说明

这份文档回答三件事：**固件里预装了什么**、**还能不能装额外包**、**想加包该改哪里**。

## 一、固件里预装的（精简版）

只保留四类，全部在 `configs/custom.config` 里显式选中：

| 类别 | 包 | 作用 |
|---|---|---|
| PON | `luci-app-onu` + `luci-i18n-onu-zh-cn` | 配置、状态、认证、IPTV、语音 |
| PON | `luci-app-pon-status` | 状态页的 PON 卡片（光功率、速率） |
| 主题 | `luci-theme-argon` | 默认主题 |
| 系统 | `zoneinfo-asia` | 时区数据 |
| 界面 | `luci-app-package-manager` + 中文 | 「系统 → 软件包」页面 |

其余都是上游基线（`configs/an7581.config` + `configs/release.config`）带出来的基础件——
内核、`base-files`、`dnsmasq`、`firewall4`、`odhcpd`、PON 驱动与用户态栈等，不在这里重复列。

## 二、不再提供独立 kmod 软件源

本项目不再维护单独的 kmod / 插件软件源，固件里也不再有 `90-kmod.list` 和 `kmod-core.pem`。
内核模块与固件内核版本严格绑定，官方 target 源已在首次启动时移除，因此不能用
`apk add kmod-xxx` 追加内核模块。

固件保留上游官方用户态软件包源（base / luci / packages / routing / telephony），只适合安装
纯用户态包；是否能与当前固件 ABI 匹配需自行验证。需要稳定增加功能，推荐直接加进固件重新编译。

## 三、想加包？改 `configs/custom.config`

1. 编辑 `configs/custom.config`：
   ```
   CONFIG_PACKAGE_luci-app-xxx=y
   CONFIG_PACKAGE_luci-i18n-xxx-zh-cn=y
   ```
2. 跑一次 **PonWrt 云编译**（勾 `force`）
3. 刷 Release 里新的 `.itb`

官方 feed 里没有的第三方包，需要在工作流里补 `git clone` 步骤；不再有白名单 / 软件源构建流程。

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
| `docker` / `dockerman` | 要额外 kmod 和较大存储 |
