#
# OPWWE231 release config 声明
#
# 为什么设备树里需要这个文件：
#   TWRP 的 `twrp-14` manifest 在 twrp-default.xml 里 remove 掉 AOSP 的 platform/build，
#   换成 TeamWin/android_build@android-14.1（由 AOSP android-14.0.0_r67 派生）。
#   那一版 build/make 带 release config 机制（build/make/core/release_config.mk），
#   而 manifest 里并没有 build/release 仓库，AOSP 自带的 trunk_staging 等配置一个都不存在，
#   于是 build/make/core/release_config.mk:145 直接报：
#       No release config found for TARGET_RELEASE: trunk_staging. Available releases are: .
#   release_config.mk 会自己 wildcard 扫描 device/*/*/release/release_config_map.mk，
#   所以设备树自带一份就能把 "trunk_staging" 这个名字注册进去。
#
# 这里刻意不覆盖任何构建 flag（values 为空），只是让 lunch 的
# twrp_OPWWE231-trunk_staging-eng 能解析通过，避免 AOSP 的 flag 值影响 TWRP 产物。
#
$(call declare-release-config, trunk_staging, device/oneplus/OPWWE231/release/trunk_staging.scl)
