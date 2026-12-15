#!/system/bin/sh
# FuckACE 卸载：让元模块运行时卸下本模块注入，并尝试把 inte 重新加载回来。
# 模块目录删除后，重启时元模块自然不会再注入空文件。

KO="/vendor_dlkm/lib/modules/inte.ko"

for p in /data/adb/modules/hybrid_mount/hybrid-mount /data/adb/modules/hybrid_mount/bin/hybrid-mount; do
  if [ -x "$p" ]; then
    "$p" runtime unload fuckace >/dev/null 2>&1
    break
  fi
done

if ! grep -qw inte /proc/modules 2>/dev/null && [ -s "$KO" ]; then
  insmod "$KO" >/dev/null 2>&1
  if ! grep -qw inte /proc/modules 2>/dev/null; then
    for b in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /system/bin/busybox; do
      if [ -x "$b" ]; then
        "$b" insmod "$KO" >/dev/null 2>&1
        grep -qw inte /proc/modules 2>/dev/null && break
      fi
    done
  fi
fi
