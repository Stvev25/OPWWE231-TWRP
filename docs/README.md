# docs 目录说明（请先读这一页）

## 结论：01~05 不是 OPWWE231 的证据

`01_镜像头信息.txt`、`02_关键属性.txt`、`03_原厂recovery.fstab.txt`、`04_与OWW251树的差异.md`、
`05_实机验证清单.md` 这五份描述的都是 **OPPO Watch X（OWW261）/ Watch X2（OWW251）**，
不是本树目标机 **OnePlus Watch 2（OPWWE231）**。它们属于"同平台另一棵树留下的推导过程"。

两者在关键维度上是矛盾的：

| 项 | 这五份文档（OWW261） | 本机实测（OPWWE231，见 06） |
| --- | --- | --- |
| Android 版本 | 11 / SDK 30 | **14 / SDK 34** |
| boot 头 | header v2 | **header v4** |
| 内核 | 32 位 ARM zImage，约 14 MB | **ARM64 Image，43.5 MB** |
| 用户态位数 | 32 位 | **32 位**（唯一一致的一点） |
| GKI | 无 | **5.15.185-android14，含 init_boot / vendor_boot** |

所以：文档里的 cmdline、分区尺寸、dtb/dtbo、header 参数，**一条都不能直接抄**。

## 唯一的本机证据在 06

`06_OPWWE231_镜像实测.md` 是从本机 stock `boot.img` / `recovery.img` 解出来的实测数据，
包括 header 字段、内核 md5、属性表、原厂 fstab 和分区清单。**以它为准。**

## 还缺的（补这些，而不是补文档）

1. `vendor_boot.img`（cmdline、dtb、UDC 名都在里面）和 `dtbo.img`；
2. 实机 `ls /sys/class/udc`、`getevent -p`、`ls -l /dev/block/by-name`；
3. super / cache 的真实分区大小。

```bash
python3 tools/inspect-stock-images.py vendor_boot.img dtbo.img
```
