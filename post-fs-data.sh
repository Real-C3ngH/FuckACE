#!/system/bin/sh
# FuckACE：post-fs-data 阶段卸载已加载的 inte。
# inte.ko 路径的遮蔽由元模块在其挂载阶段注入空文件完成。

MODDIR=${0%/*}
LOG="$MODDIR/log.txt"

unload_inte() {
  grep -qw inte /proc/modules 2>/dev/null || return 0
  if command -v rmmod >/dev/null 2>&1; then
    rmmod inte 2>>"$LOG" && return 0
  fi
  for b in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /system/bin/busybox; do
    [ -x "$b" ] && "$b" rmmod inte 2>>"$LOG" && return 0
  done
  return 1
}

if grep -qw inte /proc/modules 2>/dev/null; then
  if unload_inte; then
    echo "[post-fs-data] inte unloaded $(date)" >> "$LOG"
  else
    echo "[post-fs-data] rmmod inte failed $(date)" >> "$LOG"
  fi
fi
