#!/usr/bin/env python3
"""解析 OPWWE231 的 stock boot / recovery / vendor_boot / init_boot 镜像。

只依赖标准库。输出的是能直接填进 BoardConfig.mk 的字段，目的是把"猜参数"
换成"读参数"——本树 docs/ 里那份 cmdline / 分区尺寸属于 OWW261，不能抄。

用法：
    python3 tools/inspect-stock-images.py boot.img recovery.img vendor_boot.img

也可以直接跟一个目录，脚本会自己找 *.img：
    python3 tools/inspect-stock-images.py stock/
"""

import os
import struct
import sys

BOOT_MAGIC = b"ANDROID!"
VENDOR_BOOT_MAGIC = b"VNDRBOOT"

VENDOR_BOOT_LAYOUTS = {
    3: ("kernel_addr u64", "ramdisk_addr u64", "vendor_ramdisk_size u32"),
    4: ("kernel_addr u64", "ramdisk_addr u64", "vendor_ramdisk_size u32",
        "cmdline 2048s", "tags_addr u64", "name 16s", "header_size u32", "dtb_size u32", "dtb_addr u64"),
}


def os_version_str(v):
    major = (v >> 25) & 0x7F
    minor = (v >> 18) & 0x7F
    patch = (v >> 11) & 0x7F
    year = ((v >> 4) & 0x7F) + 2000
    month = v & 0xF
    return "%d.%d.%d / patch %04d-%02d" % (major, minor, patch, year, month)


def detect_kernel_kind(blob):
    if not blob:
        return "空"
    if blob[:2] == b"\x1f\x8b":
        return "gzip 压缩的内核（mkbootimg 里 BOOT_KERNEL_COMPRESSION 需要一致）"
    if len(blob) > 0x3C and blob[0x38:0x3C] == b"ARMd":
        return "ARM64 Image（arm64 内核，64 位）"
    if len(blob) > 0x28 and blob[0x24:0x28] == b"\x18\x28\x6f\x01":
        return "ARM zImage（32 位 arm 内核）"
    if blob[:4] == b"\xfd7zXZ":
        return "xz 压缩内核"
    if blob[:4] == b"\x04\x22\x4d\x18":
        return "lz4 压缩内核"
    return "未识别（前 8 字节: %s）" % blob[:8].hex()


def parse_android_boot(data):
    hdr_ver = struct.unpack_from("<I", data, 40)[0]
    info = {"kind": "boot", "header_version": hdr_ver}
    if hdr_ver in (0, 1, 2):
        (info["kernel_size"], info["kernel_addr"], info["ramdisk_size"],
         info["ramdisk_addr"], info["second_size"], _, _, info["page_size"],
         _, info["os_version"], info["name"], info["cmdline"],
         _, info["extra_cmdline"]) = struct.unpack_from("<10I16s512s32s1024s", data, 8)
        info["os_version"] = os_version_str(info["os_version"])
        info["name"] = info["name"].rstrip(b"\x00").decode("utf-8", "replace")
        info["cmdline"] = info["cmdline"].rstrip(b"\x00").decode("utf-8", "replace")
        info["extra_cmdline"] = info["extra_cmdline"].rstrip(b"\x00").decode("utf-8", "replace")
        if hdr_ver >= 1:
            info["recovery_dtbo_size"] = struct.unpack_from("<I", data, 1632)[0]
            info["recovery_dtbo_offset"] = struct.unpack_from("<Q", data, 1636)[0]
            info["header_size"] = struct.unpack_from("<I", data, 1644)[0]
        if hdr_ver >= 2:
            info["dtb_size"] = struct.unpack_from("<I", data, 1648)[0]
            info["dtb_addr"] = struct.unpack_from("<Q", data, 1652)[0]
        kernel_off = info["page_size"]
    elif hdr_ver in (3, 4):
        (info["kernel_size"], info["ramdisk_size"], osv, info["header_size"]) = \
            struct.unpack_from("<4I", data, 8)
        info["os_version"] = os_version_str(osv)
        info["cmdline"] = data[44:44 + 1536].rstrip(b"\x00").decode("utf-8", "replace")
        info["page_size"] = 4096
        info["name"] = ""
        kernel_off = 4096
    else:
        raise ValueError("未知 boot header version: %d" % hdr_ver)

    info["kernel_kind"] = detect_kernel_kind(data[kernel_off:kernel_off + 64])
    return info


def parse_vendor_boot(data, size):
    hdr_ver = struct.unpack_from("<I", data, 8)[0]
    if hdr_ver not in VENDOR_BOOT_LAYOUTS:
        return {"kind": "vendor_boot", "header_version": hdr_ver,
                "note": "header v%d 需要人工看（QPR 之后的布局）" % hdr_ver}
    # v3: magic(8) header_version(4) page_size(4) kernel_addr(8) ramdisk_addr(8) vendor_ramdisk_size(4) cmdline(2048) tags_addr(8) name(16) header_size(4) dtb_size(4) dtb_addr(8)
    off = 8
    hdr_ver, page_size = struct.unpack_from("<2I", data, off)
    off += 8
    kernel_addr, ramdisk_addr = struct.unpack_from("<2Q", data, off)
    off += 16
    vendor_ramdisk_size = struct.unpack_from("<I", data, off)[0]
    off += 4
    cmdline = data[off:off + 2048].rstrip(b"\x00").decode("utf-8", "replace")
    return {"kind": "vendor_boot", "header_version": hdr_ver, "page_size": page_size,
            "kernel_addr": kernel_addr, "ramdisk_addr": ramdisk_addr,
            "vendor_ramdisk_size": vendor_ramdisk_size, "cmdline": cmdline}


def dump(path):
    with open(path, "rb") as f:
        data = f.read()
    size = len(data)
    head = data[:8]
    print("=" * 78)
    print("%s  (%d 字节 / %.1f MiB)" % (path, size, size / 1048576.0))
    try:
        if head == BOOT_MAGIC:
            info = parse_android_boot(data)
        elif head == VENDOR_BOOT_MAGIC:
            info = parse_vendor_boot(data, size)
        else:
            print("  不是 Android boot / vendor_boot 镜像（magic=%r）" % head)
            if data[:4] == b"\x3a\xff\x26\xed" or data[0x400:0x404] == b"\x3a\xff\x26\xed":
                print("  看起来是 Android sparse image 或 GPT，先转成 raw 再跑本脚本。")
            return
    except Exception as e:
        print("  解析失败：%s" % e)
        return

    for k, v in info.items():
        if k == "cmdline" and v:
            print("  cmdline        : %s" % v)
        elif k == "cmdline":
            print("  cmdline        : （空！这个镜像没带 cmdline）")
        else:
            print("  %-14s : %s" % (k, v))

    if info.get("kind") == "boot":
        if info.get("header_version", 0) >= 4 and not info.get("cmdline"):
            print("  -> header v4 + 空 cmdline：本树 BoardConfig 必须补 BOARD_KERNEL_CMDLINE，")
            print("     否则刷进去内核拿不到 androidboot.*，init 起不来。")
        if not info.get("dtb_size") and info.get("header_version", 0) < 3:
            print("  -> 该镜像不带 dtb，dtb 可能在 dtbo.img 或 vendor_boot 里。")
    print()


def main(argv):
    targets = []
    for arg in argv[1:]:
        if os.path.isdir(arg):
            targets += [os.path.join(arg, f) for f in sorted(os.listdir(arg)) if f.endswith(".img")]
        else:
            targets.append(arg)
    if not targets:
        print(__doc__)
        return 2
    for t in targets:
        if not os.path.exists(t):
            print("跳过（不存在）：%s" % t)
            continue
        dump(t)
    print("把上面 cmdline / dtb_size / kernel 类型填进 BoardConfig.mk 对应 TODO，")
    print("再用真实 GPT（ls -l /dev/block/by-name）核对各 *_PARTITION_SIZE。")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
