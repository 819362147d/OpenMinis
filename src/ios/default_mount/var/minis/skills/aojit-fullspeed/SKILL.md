---
name: aojit-fullspeed
description: AOJIT 优化项未全速、命令变慢、或要检查/修复 AOJIT 状态时使用。触发词：AOJIT、慢、全速、未安装、python 慢、node 慢、aojit-bootstrap。
---

# AOJIT 全速维护

AOJIT 是预录的 AOT 镜像：guest 程序版本与录制版**一字不差**才全速，差一个小版本就掉回模拟。

## 一键修复

- `aojit-bootstrap` — 首次启动已自动跑；手动再跑也安全（幂等，已装的跳过）
- 它把下面 10 个包钉版安装并逐项验版，全过才写 `~/.minis-bootstrap/done`

## 钉版表（录制版本）

| 包 | 版本 | 覆盖 |
|---|---|---|
| python3 | 3.12.15-r0 | Python 本体 + json/hashlib/socket 等 11 项 |
| nodejs | 22.23.2-r0 | node / npm / npx |
| py3-pillow | 11.0.0-r0 | Pillow 图像处理 |
| py3-numpy | 2.1.3-r0 | NumPy |
| libwebp | 1.4.0-r0 | libwebp |
| libjpeg-turbo | 3.0.4-r0 | libjpeg |
| sqlite-libs | 3.48.0-r4 | SQLite |
| pcre2 | 10.43-r0 | PCRE2（grep -P 等） |
| openssh-client-default | 9.9_p2-r0 | ssh |
| openssh-client-common | 9.9_p2-r0 | scp / sftp |

## 注意

- musl、BusyBox、zlib、OpenSSL 是 rootfs 核心包，没有安装入口，别乱 apk 升级它们 — `apk upgrade` 会把钉版包冲掉，升级后重跑 `aojit-bootstrap` 恢复
- 查已装版本：读 `/lib/apk/db/installed` 里对应 `P:` 段的 `V:`，或 `apk info -v <包>`
- 设置页（Rootfs 管理 → AOJIT）显示的状态以文件 build-id 为准；验版通过但页面不认时，先重启 App 让它重扫
