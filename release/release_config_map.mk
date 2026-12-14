#
# OPWWE231 release config 声明
#
# 为什么设备树里需要这个文件：
#   编译基线是 minimal-manifest-twrp 的 twrp-14.1（AOSP android-14.0.0_r67 派生），
#   其中 build/make 被换成 TeamWin/android_build@android-14.1，带 release config 机制
#   （build/make/core/release_config.mk）。该分支的 default.xml 虽然带了 build/release，
#   但为了不依赖它（twrp-14 分支就没带，会报 "Available releases are: ."），
#   设备树自己再声明一次 trunk_staging。同名 release 允许多处声明，文件会累加。
#   release_config.mk 会自动 wildcard 扫描 device/*/*/release/release_config_map.mk。
#
# 这里刻意不覆盖任何构建 flag（values 为空），只是让 lunch 的
# twrp_OPWWE231-trunk_staging-eng 能解析通过，避免 AOSP 的 flag 值影响 TWRP 产物。
#
$(call declare-release-config, trunk_staging, device/oneplus/OPWWE231/release/trunk_staging.scl)
