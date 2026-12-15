#!/system/bin/sh
# FuckACE 恢复：让元模块运行时卸下本模块的注入，再尝试 insmod inte。
# 仅纯 VFS 规则可热撤销；overlay / magic 需停用模块后重启。
# 恢复只影响本次开机；重启后元模块会重新注入。

MODDIR=${0%/*}
LOG="$MODDIR/restore.log"
KO="/vendor_dlkm/lib/modules/inte.ko"

find_hm() {
  for p in /data/adb/modules/hybrid_mount/hybrid-mount /data/adb/modules/hybrid_mount/bin/hybrid-mount; do
    [ -x "$p" ] && { echo "$p"; return 0; }
  done
  return 1
}

insmod_inte() {
  if command -v insmod >/dev/null 2>&1; then
    insmod "$KO" 2>>"$LOG" && return 0
  fi
  for b in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /system/bin/busybox; do
    [ -x "$b" ] && "$b" insmod "$KO" 2>>"$LOG" && return 0
  done
  return 1
}

echo "[restore] start $(date)" > "$LOG"

HM=$(find_hm) && "$HM" runtime unload fuckace >> "$LOG" 2>&1

if [ -s "$KO" ]; then
  if grep -qw inte /proc/modules 2>/dev/null; then
    echo "[restore] inte already loaded $(date)" >> "$LOG"
  elif insmod_inte; then
    echo "[restore] inte reloaded $(date)" >> "$LOG"
  else
    echo "[restore] insmod FAILED $(date)" >> "$LOG"
  fi
else
  echo "[restore] inte.ko 仍被遮蔽：当前后端无法热撤销，请停用模块后重启 $(date)" >> "$LOG"
fi

if grep -qw inte /proc/modules 2>/dev/null; then
  echo "[restore] RESULT: inte is loaded" >> "$LOG"
else
  echo "[restore] RESULT: inte NOT loaded" >> "$LOG"
fi
tail -n 20 "$LOG"
