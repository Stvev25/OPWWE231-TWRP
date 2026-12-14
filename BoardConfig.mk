#
# TWRP device tree - OnePlus Watch 2 (OPWWE231), Qualcomm monaco (Snapdragon W5)
# Android 14 (SDK 34), 32-bit userspace, arm64 GKI kernel 5.15.185, A-only, dynamic partitions.
#

DEVICE_PATH := device/oneplus/OPWWE231

ALLOW_MISSING_DEPENDENCIES := true

# ---------------------------------------------------------------------------
# 架构：用户态纯 32 位（armeabi-v7a），内核是 arm64 Image
# 已由 stock recovery ramdisk 证实：ro.system.product.cpu.abilist 只有
# armeabi-v7a,armeabi（abilist64 为空），system/ 下只有 lib/ 没有 lib64/，
# system/bin/init 是 ELF 32-bit ARM。所以 TARGET_ARCH := arm 是对的，
# 64 位内核 + 32 位用户态靠 CONFIG_COMPAT 跑。
# ---------------------------------------------------------------------------
TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a53
TARGET_CPU_VARIANT_RUNTIME := cortex-a53
TARGET_USES_64_BIT_BINDER := false
TARGET_SUPPORTS_32_BIT_APPS := true
TARGET_SUPPORTS_64_BIT_APPS := false

# ---------------------------------------------------------------------------
# 平台
# ---------------------------------------------------------------------------
TARGET_BOARD_PLATFORM := monaco
TARGET_BOOTLOADER_BOARD_NAME := monaco
TARGET_NO_BOOTLOADER := true
TARGET_NO_RADIOIMAGE := true
TARGET_SCREEN_DENSITY := 320

# ---------------------------------------------------------------------------
# 内核 / boot 头（实测 stock：boot.img header v4 + 43,559,424B arm64 Image + 空 ramdisk；
# recovery.img header v4 + 0B kernel + 12,075,539B ramdisk，即"内核在 boot、ramdisk 在 recovery"，
# 进 recovery 时由 ABL 把两边拼起来。）
# prebuilt/kernel 与 stock boot.img 里的内核 md5 完全一致（6a029e93…），是原厂内核。
# 这里仍然把内核打进 recovery.img：内容与原厂内核逐字节相同，ABL 用不用它结果都一样。
# ---------------------------------------------------------------------------
BOARD_BOOTIMG_HEADER_VERSION := 4
BOARD_KERNEL_IMAGE_NAME := Image
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/kernel
BOARD_KERNEL_PAGESIZE := 4096

BOARD_MKBOOTIMG_ARGS += --header_version 4
BOARD_MKBOOTIMG_ARGS += --os_version 14.0.0 --os_patch_level 2026-05

# cmdline：实测 stock boot.img 与 recovery.img 的 header cmdline 都是空字符串，
# 说明 cmdline 由 vendor_boot.img（header v4 自带 2048B cmdline）或 ABL 提供，
# 不在 boot/recovery 里。因此这里保持空 = 与原厂行为一致，不要凭空编造。
# 若之后拿到 vendor_boot.img，用 tools/inspect-stock-images.py 读出来核对：
#     python3 tools/inspect-stock-images.py vendor_boot.img
#BOARD_KERNEL_CMDLINE :=

# ---------------------------------------------------------------------------
# 分区（实测：stock boot.img = 100,663,296B / recovery.img = 71,303,168B，
# 与下面两个值逐字节相等，说明这两个分区尺寸就是 96 MiB / 68 MiB）
# ---------------------------------------------------------------------------
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 71303168
BOARD_CACHEIMAGE_PARTITION_SIZE := 268435456
BOARD_FLASH_BLOCK_SIZE := 262144

BOARD_HAS_LARGE_FILESYSTEM := true
BOARD_SYSTEMIMAGE_PARTITION_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
TARGET_COPY_OUT_VENDOR := vendor

BOARD_USES_METADATA_PARTITION := true

# 动态分区：super 里有 system / system_ext / vendor / product / vendor_dlkm / system_dlkm
BOARD_SUPER_PARTITION_SIZE := 4294967296
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := system system_ext vendor product vendor_dlkm system_dlkm
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 4290772992

# ---------------------------------------------------------------------------
# Recovery
# ---------------------------------------------------------------------------
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
BOARD_HAS_NO_SELECT_BUTTON := true
BOARD_SUPPRESS_SECURE_ERASE := true

TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery/root/system/etc/recovery.fstab
TARGET_RECOVERY_DEVICE_DIRS += $(DEVICE_PATH)

# ---------------------------------------------------------------------------
# AVB（保持与原镜像一致；解锁状态下不校验）
# ---------------------------------------------------------------------------
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 0
PLATFORM_SECURITY_PATCH := 2099-12-31

# ---------------------------------------------------------------------------
# TWRP 基本配置（手表 UI）
# ---------------------------------------------------------------------------
TW_THEME := watch_mdpi
# 圆形屏已由 stock 属性证实：ro.oplus.wear.screen.round=true（另有大屏版本 .round.big=true）
TW_ROUND_SCREEN := true
TW_EXTRA_LANGUAGES := true
TW_DEFAULT_LANGUAGE := zh_CN
TW_SCREEN_BLANK_ON_BOOT := true
TW_USE_TOOLBOX := true
TW_EXCLUDE_TWRPAPP := true
TW_NO_SCREEN_TIMEOUT := true
TW_MAX_BRIGHTNESS := 255
TW_DEFAULT_BRIGHTNESS := 128
# 亮度节点已由原厂 init.recovery.qcom.rc 证实（on init 里就是写这个路径）。
TW_BRIGHTNESS_PATH := /sys/class/backlight/panel0-backlight/brightness
TW_DEVICE_VERSION := OPWWE231
TW_SKIP_COMPATIBILITY_CHECK := true
# 逗号分隔的裸字符串，不要加引号：TWRP 是拿这个值和 /dev/input 的设备名做字符串比较，
# 带引号会变成 "hbtp_vm" 这个永远匹配不上的名字。
# TODO(待确认)：hbtp_vm 是沿用上一棵树的名字，触摸驱动名要从 vendor_boot 的 dtb 里看
# （compatible = focaltech / fts 之类），实机 getevent -p 也能看到。填错只是"黑不掉"某个节点，不致命。
TW_INPUT_BLACKLIST := hbtp_vm
TW_EXCLUDE_DEFAULT_USB_INIT := true

TW_OVERRIDE_SYSTEM_PROPS := "ro.build.fingerprint=OnePlus/OPWWE231/OPWWE231:14/AW2A.240903.001.A3.OPWWE231_11_A.190.260521/01:user/release-keys;ro.product.name=OPWWE231;ro.product.device=OPWWE231;ro.product.model=OPWWE231;ro.product.brand=OnePlus;ro.product.manufacturer=OnePlus;ro.hardware=qcom"

TW_INCLUDE_LOGICAL := true
TW_INCLUDE_FASTBOOTD := true
TW_HAS_EDL_MODE := true
TW_HAS_DOWNLOAD_MODE := true

# /data 加密：先不编 crypto（与其它树一致），后续需要再打开
#TW_INCLUDE_CRYPTO := true
#TW_INCLUDE_CRYPTO_FBE := true
#TW_INCLUDE_FBE_METADATA_DECRYPT := true