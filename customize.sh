#!/system/bin/sh
# FuckACE 安装脚本

ui_print "- FuckACE v1.1 安装完成"
ui_print "- 本模块不自行挂载，inte.ko 的遮蔽由元模块注入完成"
ui_print "- 请确认元模块已开启 vendor_dlkm 分区的额外挂载："
ui_print "    extra_mount = [\"vendor_dlkm\"]"
ui_print "  （Hybrid Mount: /data/adb/hybrid-mount/config.toml）"
ui_print "- 未开启前 inte.ko 不会被遮蔽，仅保留 rmmod"
ui_print "- Action: 音量上=卸载 inte；音量下=撤销注入并尝试恢复 inte"
ui_print "- 手动恢复: sh /data/adb/modules/fuckace/restore.sh"

if command -v set_perm >/dev/null 2>&1; then
  set_perm_recursive "$MODPATH" 0 0 0755 0644
  for f in customize.sh post-fs-data.sh service.sh action.sh restore.sh uninstall.sh; do
    set_perm "$MODPATH/$f" 0 0 0755
  done
  set_perm "$MODPATH/vendor_dlkm/lib/modules/inte.ko" 0 0 0644
else
  chmod 0755 "$MODPATH"/*.sh 2>/dev/null
  chmod 0644 "$MODPATH/vendor_dlkm/lib/modules/inte.ko" 2>/dev/null
fi
