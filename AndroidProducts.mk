#
# OPWWE231 (OnePlus Watch 2) TWRP 设备树
#
# lunch 用三段式：twrp_OPWWE231-trunk_staging-eng
#
# 为什么是三段式（这一条踩过一次，别再改）：
#   TWRP 的 twrp-14 manifest 并不是纯 AOSP 14.0.0_r17，它的 twrp-default.xml 把
#   build/make 换成了 TeamWin/android_build@android-14.1（AOSP 14 QPR3 派生），
#   那一版 lunch 强制 <product>-<release>-<variant>，写两段会直接
#   "Invalid lunch combo"。
#   同时它的 release config 名单是空的（manifest 没有 build/release），所以必须由
#   release/release_config_map.mk 自己声明一个 trunk_staging，见该文件注释。
#

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/twrp_OPWWE231.mk

COMMON_LUNCH_CHOICES := \
    twrp_OPWWE231-trunk_staging-eng
