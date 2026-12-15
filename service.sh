#!/system/bin/sh
# FuckACE：service 阶段做 rmmod 盯防，不再自行挂载。

MODDIR=${0%/*}
LOG="$MODDIR/log.txt"
KO="/vendor_dlkm/lib/modules/inte.ko"

echo "[service] start $(date)" >> "$LOG"

if [ -s "$KO" ]; then
  echo "[service] WARNING: inte.ko 未被遮蔽 (size=$(wc -c < "$KO" 2>/dev/null))，请检查元模块的 vendor_dlkm 分区注入" >> "$LOG"
else
  echo "[service] inte.ko 已遮蔽 (0 bytes)" >> "$LOG"
fi

# 返回 0=已卸载，1=卸载失败，2=未加载
unload_inte() {
  grep -qw inte /proc/modules 2>/dev/null || return 2
  if command -v rmmod >/dev/null 2>&1; then
    rmmod inte 2>>"$LOG" && return 0
  fi
  for b in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /system/bin/busybox; do
    [ -x "$b" ] && "$b" rmmod inte 2>>"$LOG" && return 0
  done
  return 1
}

watch_once() {
  unload_inte
  case "$?" in
    0) echo "[service] inte unloaded $(date)" >> "$LOG" ;;
    1) echo "[service] rmmod inte failed $(date)" >> "$LOG" ;;
  esac
}

watch_once
i=0
while [ "$i" -lt 60 ]; do
  sleep 10
  watch_once
  i=$((i + 1))
done
echo "[service] monitor window done $(date)" >> "$LOG"
