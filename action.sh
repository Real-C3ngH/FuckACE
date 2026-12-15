#!/system/bin/sh
# FuckACE - KernelSU 管理器 Action 菜单
# 音量上：卸载 inte；音量下：撤销元模块注入并尝试加载 inte

MODDIR=${0%/*}
KO="/vendor_dlkm/lib/modules/inte.ko"

ui_print() { echo "$1"; }

find_ge() {
  for b in /system/bin/getevent /system/bin/toybox; do
    [ -x "$b" ] && { echo "$b"; return 0; }
  done
  return 1
}

find_timeout() {
  if command -v timeout >/dev/null 2>&1; then
    command -v timeout
    return 0
  fi
  for b in /system/bin/timeout /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /system/bin/busybox; do
    [ -x "$b" ] && { echo "$b"; return 0; }
  done
  return 1
}

read_keys() {
  # 输出 1 秒内的 getevent 事件
  case "$TO" in
    *busybox) "$TO" timeout 1 "$GE" 2>/dev/null ;;
    *) "$TO" 1 "$GE" 2>/dev/null ;;
  esac
}

# wait_key <秒数>  返回 0=音量上 2=音量下 1=超时
wait_key() {
  local deadline now ev
  deadline=$(( $(date +%s) + $1 ))
  while :; do
    now=$(date +%s)
    [ "$now" -lt "$deadline" ] || return 1
    ev=$(read_keys)
    [ -n "$ev" ] || continue
    case "$ev" in
      *"0001 0073 "*) return 0 ;;   # VOLUMEUP
      *"0001 0072 "*) return 2 ;;   # VOLUMEDOWN
    esac
  done
}

do_disable_ace() {
  ui_print "==> 卸载 inte"
  if [ -s "$KO" ]; then
    ui_print "  [!!] inte.ko 未被遮蔽，请检查元模块的 vendor_dlkm 分区注入"
  else
    ui_print "  [OK] inte.ko 已被遮蔽 (0 bytes)"
  fi
  if grep -qw inte /proc/modules 2>/dev/null; then
    rmmod inte 2>/dev/null || for b in /data/adb/ksu/bin/busybox /data/adb/ap/bin/busybox /system/bin/busybox; do
      [ -x "$b" ] && "$b" rmmod inte 2>/dev/null && break
    done
    if grep -qw inte /proc/modules 2>/dev/null; then
      ui_print "  [!!] inte 卸载失败，请查看 log.txt"
    else
      ui_print "  [OK] inte 已从内核卸载"
    fi
  else
    ui_print "  [--] inte 当前未加载，跳过"
  fi
}

ui_print " "
ui_print "========================================"
ui_print "   FuckACE 操作菜单"
ui_print "----------------------------------------"
ui_print "   音量上 (+) : 卸载 inte"
ui_print "   音量下 (-) : 撤销注入并尝试加载 inte"
ui_print "   不按  (5s) : 退出"
ui_print "========================================"
ui_print " "

GE=$(find_ge)
TO=$(find_timeout)
if [ -z "$GE" ] || [ -z "$TO" ]; then
  ui_print ">>> getevent/timeout 不可用，退出"
  exit 0
fi

wait_key 5
case "$?" in
  0) do_disable_ace ;;
  2) sh "$MODDIR/restore.sh" ;;
  *) ui_print ">>> 5 秒内未检测到按键，退出" ;;
esac
