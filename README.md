# 国行小米 13 · HE160 Magisk 修复

修复国行小米 13（`2211133C` / `fuxi`）运行 LineageOS 时，连上 5 GHz Wi-Fi 6（160 MHz）后出现的网关超时和断流。

**适用版本**为 `24.0-20261123-NIGHTLY-fuxi`，已用 Magisk 31.1 验证。模块每次开机核对系统版本和 ODM 配置，升级到其他版本后会跳过修复。

## 安装与回退

1. 下载 [v1.1 安装 ZIP](https://github.com/luodaoyi/fuxi-he160-magisk/releases/download/v1.1/fuxi-he160-ueventd-magisk.zip)。
2. 打开 **Magisk → 模块 → 从本地安装**，选择下载的 ZIP，然后重启。
3. 连上原有的 5 GHz 网络测试。需要回退时，在 Magisk 中停用或卸载 **Xiaomi 13 HE160 board data**，然后重启。

## 原因与验证

这台国行小米 13 在原厂驱动中使用 M3 WLAN 板级数据。受测 LineageOS 构建加载通用 `kiwi/bdwlan.elf` 时，在 HE160 下出现断流。模块开机时为现有 `ueventd` 配置追加规则，匹配国行硬件 ID 后改用固件里已有的 `kiwi/bd_m3.elf`。

实机重启后自动连回信道 56、160 MHz，网关探测 **20/20**，DNS 和 HTTPS 均通过。测试环境使用内核 `5.15.223-g86c2c5c4787b`、WLAN 驱动 `5.2.1.66J` 和小米固件 `OS3.0.307.0.WMCCNXM`。

上游跟踪见 [LineageOS Issue #1234](https://github.com/LineageOS/issues/issues/1234)、[设备修复 515644](https://review.lineageos.org/c/LineageOS/android_device_xiaomi_fuxi/+/515644) 和 [构建依赖 515647](https://review.lineageos.org/c/LineageOS/android_device_xiaomi_sm8550-common/+/515647)。发布包中的选择器来自[已验证的 GitHub Actions 构建](https://github.com/luodaoyi/android_kernel_xiaomi_sm8550-modules/actions/runs/46250152735)。
