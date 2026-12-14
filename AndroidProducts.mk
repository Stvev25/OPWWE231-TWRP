#
# OPWWE231 (OnePlus Watch 2) TWRP 设备树
#
# lunch 组合形式取决于源码基线，不是"越新越对"：
#   - twrp-14   (AOSP android-14.0.0_r17)：lunch 只接受两段式  product-variant
#   - twrp-14.1 (AOSP android-14.0.0_r67)：lunch 强制三段式  product-release-variant，
#     且 product 必须能解析出 release config，否则报
#     "No release config found for TARGET_RELEASE: ... Available releases are: ."
# 本树按 twrp-14 基线维护，因此保持两段式。
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_OPWWE231.mk

COMMON_LUNCH_CHOICES := \
    twrp_OPWWE231-eng
