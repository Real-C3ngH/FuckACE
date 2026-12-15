# FuckACE

作者：C3ngH　文档协助：OpenAI Codex　版本：1.1

在 OPPO / 一加 / 真我 ColorOS 17 上卸载 ColorOS 内置的 `inte` 内核模块，并借助元模块的挂载注入能力遮蔽 `/vendor_dlkm/lib/modules/inte.ko`，使系统无法再把 `inte` 重新加载回来。

本模块自身不执行任何挂载操作，也不修改任何分区内容。

## 特性

- 模块自带 0 字节的 `vendor_dlkm/lib/modules/inte.ko`，由元模块按自身后端（OverlayFS / Magic Mount / VFS）注入真实路径
- 脚本仅保留 `rmmod inte`：`post-fs-data` 一次，`service` 阶段每 10 秒复核、共 10 分钟
- Action 菜单支持手动卸载与恢复
- 不修改 `/vendor_dlkm`，`/proc/mounts` 中不会出现本模块自己的挂载项（VFS 后端）
- 模块 ID 不变（`fuckace`），可直接覆盖安装 v1.0

## 原理

`inte.ko` 是 ColorOS 内置的内核完整性检测模块（一加开源内核源码注释中标注为“和平精英需求-内核完整性检测”，包含系统调用表劫持检测和 ko 完整性检测）。只要它处于加载状态，就会在系统里持续进行完整性检测。

本模块从两个层面处理：

1. **遮蔽文件**：模块内置 0 字节的 `vendor_dlkm/lib/modules/inte.ko`，由元模块注入到真实路径。此后任何进程读取该路径得到的都是空文件，`insmod` 会失败，系统无法重新加载 `inte`。
2. **卸载已加载实例**：`post-fs-data` 阶段与 `service` 阶段调用 `rmmod inte`，让已经加载进内核的实例执行退出流程。

`/vendor_dlkm` 不在主流 Root 方案的模块挂载分区范围内，因此需要在元模块中把 `vendor_dlkm` 加入额外挂载分区，模块才能生效：

- **Magisk**：magic mount 只处理 `/system`、`/vendor`、`/product`、`/system_ext`（`native/src/core/module.rs` 的 `SECONDARY_READ_ONLY_PARTITIONS`），模块目录中只有 `system/` 会被收集
- **KernelSU**：模块文件挂载由元模块完成（见 KernelSU 文档的 metamodule 章节），KernelSU 自身只约定 `system`、`vendor`、`product`、`system_ext`、`odm` 这几个分区目录
- **APatch**：模块通过 overlayfs 叠加在 `/system` 上，同样没有 `vendor_dlkm`
- **Hybrid Mount**：`MANAGED_PARTITIONS` 覆盖 `odm`、`product`、`system_ext`、`vendor` 及各家 OEM 分区，但不含 `vendor_dlkm`，需要用 `extra_mount` 追加

## 安装

1. 安装一个支持额外分区注入的元模块（如 [Hybrid Mount](https://github.com/Hybrid-Mount/meta-hybrid_mount)）
2. 在元模块配置中把 `vendor_dlkm` 加入 `extra_mount`，见下方“配置”
3. Root 管理器中选择本模块 zip 安装，重启生效

升级安装会保留配置，直接覆盖即可。

## 配置

以 Hybrid Mount 为例，编辑 `/data/adb/hybrid-mount/config.toml`：

```toml
extra_mount = ["vendor_dlkm"]
```

后端不限定，跟随全局 `default_mode`（`overlay`、`magic`、`vfs` 均可）。如需单独指定：

```toml
[rules.fuckace]
default_mode = "vfs"   # 或 overlay / magic

[rules.fuckace.paths]
"vendor_dlkm/lib/modules/inte.ko" = "vfs"
```

注意事项：

- `overlay` / `magic` 是真实挂载，`/proc/mounts` 中会出现元模块的挂载点；`vfs` 注入不是挂载，没有对应挂载项
- 首次启用 `vendor_dlkm` 时无法热加载，需要重启
- 元模块不可用或 VFS 规则降级为 `ignore` 时，`service.sh` 会在 `log.txt` 中记录 WARNING，模块只剩 `rmmod` 效果

## 使用

- 安装后重启生效
- Action 菜单：
  - 音量上：卸载 `inte`
  - 音量下：尝试让元模块运行时卸下注入并 `insmod` 恢复 `inte`（仅纯 VFS 规则可热撤销，`overlay` / `magic` 需停用模块后重启）
- 手动恢复：`sh /data/adb/modules/fuckace/restore.sh`
- 卸载模块后重启，元模块不再扫描本模块，遮蔽自然消失

## 日志与排查

日志位于 `/data/adb/modules/fuckace/log.txt`：

| 日志 | 含义 |
| --- | --- |
| `inte.ko 已遮蔽 (0 bytes)` | 元模块注入成功 |
| `inte.ko 未被遮蔽 (size=...)` | 元模块未注入或未配置 `vendor_dlkm` |
| `inte unloaded` | 成功卸载一次 `inte` |
| `rmmod inte failed` | `rmmod` 失败 |
| `monitor window done` | 10 分钟盯防窗口结束，进程退出 |

也可手动检查：

```sh
wc -c /vendor_dlkm/lib/modules/inte.ko   # 应为 0
grep -w inte /proc/modules               # 应无输出
ls /proc/inte_*                          # 应不存在
```

## 验证记录

以下结果来自 ColorOS 17（`PKG110` / `V17.0.0`，内核 `6.1.157-android14-11`），Hybrid Mount 6.2.6，`vfs` 后端：

- 注入后 `/vendor_dlkm/lib/modules/inte.ko` 读取为 0 字节，对该路径执行 `insmod` 返回 `short read`
- `/proc/mounts` 中无 `inte.ko` 相关条目
- `inte` 开机时被系统加载，随后被 `rmmod` 卸载（`/proc/modules` 中不再出现），`/proc/inte_ko`、`/proc/inte_systbl`、`/proc/inte_status` 节点消失，内核日志出现 `[KERNEL_SECURITY_CHECK]: exit success!`
- `overlay` / `magic` 后端未逐一验证

## 文件

| 文件 | 说明 |
| --- | --- |
| `module.prop` | 模块信息 |
| `customize.sh` | 安装提示与权限设置 |
| `post-fs-data.sh` | 开机早期卸载 `inte` |
| `service.sh` | `rmmod` 盯防并检查遮蔽状态 |
| `action.sh` | KernelSU Action 菜单 |
| `restore.sh` | 运行时撤销注入并尝试恢复 `inte` |
| `uninstall.sh` | 卸载时撤销注入并尝试恢复 `inte` |
| `vendor_dlkm/lib/modules/inte.ko` | 0 字节占位文件，由元模块注入 |

## 参考资料

1. [OnePlusOSS 内核源码：`oplus_kernel_security_check.c`](https://github.com/OnePlusOSS/android_kernel_modules_and_devicetree_oneplus_mt6993/blob/oneplus/mt6993_b_16.0_ace_6_ultra/vendor/oplus/kernel/secureguard/gki2.0/rootguard_new/oplus_kernel_security_check.c) —— 文件注释说明其为《和平精英》内核完整性检测需求。
2. [NkBe：一加内核开源，发现新增“和平精英”专项检测](https://www.nkbe.top/posts/oplus-kernel-security-check/) —— 对公开源码中的检测机制作了分析。
3. [社区讨论：ColorOS 17 与腾讯 ACE 及 `inte.ko`](https://post.smzdm.com/p/ae6qgrzk/) —— 汇总了社区自查和源码讨论；文章也指出厂商尚未正式确认关联。
4. [Hybrid Mount](https://github.com/Hybrid-Mount/meta-hybrid_mount) —— `extra_mount`、`MANAGED_PARTITIONS` 与 `runtime unload` 的文档与源码。
5. [Magisk `module.rs`](https://github.com/topjohnwu/Magisk/blob/master/native/src/core/module.rs) —— magic mount 的挂载分区列表。
6. [KernelSU 模块开发指南](https://github.com/tiann/KernelSU/blob/main/website/docs/zh_CN/guide/module.md) 与 [metamodule 文档](https://github.com/tiann/KernelSU/blob/main/website/docs/zh_CN/guide/metamodule.md) —— 模块分区与元模块挂载机制。
7. [APatch 模块文档](https://github.com/bmax121/APatch/blob/main/docs/cn/ap_module.md) —— overlayfs 挂载方式。

## 免责声明

本项目仅供学习与交流使用。卸载内核模块属于高风险操作，请在确认理解后果后使用，作者不对设备损坏负责。
