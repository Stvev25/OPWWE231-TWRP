# OnePlus Watch 2 (OPWWE231) — TWRP 设备树

状态：**build 层已修好**；device 层参数已按本机 stock 镜像实测校准；**未上机验证**。

每条声明的证据见 `docs/06_OPWWE231_镜像实测.md`（数据来自本机 stock boot/recovery）。

| 项 | 值 | 证据 |
| --- | --- | --- |
| 机型 / 代号 | OnePlus Watch 2 / OPWWE231 | ramdisk `build_default.prop` |
| 硬件 id | XJ909，separate.soft 23911 | 同上 |
| 系统 | Android 14 / SDK 34（AW2A.240903.001.A3） | `default.prop` |
| 平台 | Qualcomm monaco（Snapdragon W5） | `ro.board.platform` |
| 用户态 | **纯 32 位**（只有 armeabi-v7a，无 lib64） | `abilist` + `system/bin/init` 是 ELF 32-bit |
| 内核 | ARM64 Image 5.15.185，43,559,424 B，与 stock boot 内核 md5 一致 | 实测 |
| boot 头 | header v4，pagesize 4096，**cmdline 为空** | 实测 |
| 分区 | boot 96 MiB / recovery 68 MiB；super 内 6 个 logical（含两个 dlkm） | 镜像大小 + 原厂 fstab |
| 屏幕 | 圆形，密度 320 | `ro.oplus.wear.screen.round=true` |
| 指纹 | `OnePlus/OPWWE231/OPWWE231:14/AW2A.240903.001.A3.OPWWE231_11_A.190.260521/01:user/release-keys` | 与原厂一致 |

结构要点：**内核在 boot，ramdisk 在 recovery**（stock recovery 的 kernel_size=0）。
进 recovery 时由 ABL 把 boot 的内核和 recovery 的 ramdisk 拼起来，本树把同一颗内核也打进
recovery.img，行为等价。

## 编译

manifest 用 **twrp-14.1** 分支，`lunch` 用**三段式** `twrp_OPWWE231-trunk_staging-eng`：

```bash
repo init --depth=1 -u https://github.com/minimal-manifest-twrp/platform_manifest_twrp_aosp.git -b twrp-14.1
repo sync -j8

mkdir -p device/oneplus
git clone <本仓库> device/oneplus/OPWWE231

source build/envsetup.sh
lunch twrp_OPWWE231-trunk_staging-eng
m recoveryimage
```

产物：`out/target/product/OPWWE231/recovery.img`（内核 43.5 MB + ramdisk，约 56 MB < 68 MB 分区）。

### 为什么是 twrp-14.1 + 三段式

`twrp-14` 分支不能用的原因不是"版本太新"，而是**它自己是拼接坏的**：那份 `twrp-default.xml`
只把 `build/make` 换成 `TeamWin/android_build@android-14.1`（AOSP 14 QPR3 派生），
`build/soong` 和 `prebuilts` 还留在 r17 那一代。后果是 `lunch` 直接死在

```
build/make/core/release_config.mk:237: error:
out/starlark_results/out_release_config_entrypoint.scl.mk: No such file or directory
```

——14.1 的 make 用 `KATI_shell_no_rerun` 去生成 release config 的中间文件，r17 时代的 ckati
不认这个宏，命令根本没执行，产物文件当然不存在。

`twrp-14.1` 里 `build/make` / `build/soong` / `bootable/recovery` 全是 `android-14.1`，自洽；
它的 `default.xml` 也带 `build/release` 仓库，release config 名单本来就有 `trunk_staging`。
本仓库的 `release/release_config_map.mk` 是双保险（同名允许重复声明），`values = []`
不覆盖任何构建 flag，避免 AOSP 取值影响 TWRP 产物。

所以：**基线和 lunch 必须配套**（twrp-14.1 + 三段式 + 设备树自带 release map）。
云编译见 `.github/workflows/build.yml`，里面有基线自检会核对这几点。

## 刷入 / 回滚

```sh
# 刷入
adb push recovery.img /tmp/
adb shell dd if=/tmp/recovery.img of=/dev/block/bootdevice/by-name/recovery
adb reboot recovery

# 回滚（务必先备份原厂 recovery）
adb shell dd if=/dev/block/bootdevice/by-name/recovery of=/sdcard/stock_recovery.img
adb push stock_recovery.img /tmp/
adb shell dd if=/tmp/stock_recovery.img of=/dev/block/bootdevice/by-name/recovery
```

## 还差的证据（2 项，都不阻塞编译）

1. **`vendor_boot.img` / `dtbo.img`**：cmdline、dtb、USB UDC 名在里面，还没拿到；
2. **USB UDC 名**：`init.recovery.qcom.rc` 里写死的 `4e00000.dwc3` 是沿用上一棵树的，
   写错会让 TWRP 里 adb / MTP / fastbootd 全废（屏幕还能亮）。实机 `ls /sys/class/udc` 一验即知。

拿到就补：

```bash
python3 tools/inspect-stock-images.py vendor_boot.img dtbo.img
```

## 目录

```
BoardConfig.mk                     # boot 头、分区、TW_* 开关（每条都标了证据或 TODO）
device.mk / twrp_OPWWE231.mk       # product 配置
AndroidProducts.mk                 # lunch 组合（两段式）
recovery/root/init.recovery.qcom.rc        # /dev/block 链接、UDC 兜底、亮度
recovery/root/init.recovery.usb.rc         # configfs gadget：adb / mtp / fastbootd / sideload
recovery/root/system/etc/twrp.fstab        # TWRP 挂载表
recovery/root/system/etc/recovery.fstab    # init + fastbootd 用（与原厂一致）
recovery/root/system/bin/rebootedl.sh      # EDL 兜底
prebuilt/kernel                    # 原厂内核（与 stock boot.img 内核 md5 一致）
tools/inspect-stock-images.py      # 解析 stock 镜像，产出要填进 BoardConfig 的字段
docs/                              # 06 是本机实测；01~05 是 OWW261 参考材料
.github/workflows/build.yml        # 云编译（手动触发）
```
