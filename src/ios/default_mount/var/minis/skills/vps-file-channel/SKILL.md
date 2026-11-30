---
name: vps-file-channel
description: 从用户的 VPS 文件通道取文件到 Minis（getvps / lsvps）、或把直链文件下载到工作区时使用。触发词：取文件、拉文件、VPS 文件、上传包到不了、文件传不进来、getvps、lsvps、inbox。
---

# VPS 文件通道

自签版 Minis 的文件选择器 / FileProvider 不可靠。把文件弄进 Minis 的正道是让 Minis 自己从 VPS 拉，绕开选择器。

## 通道事实

- VPS：`minis@198.99.12.27`，SFTP 牢笼账号，只能访问 `/files`（服务器 `/srv/minis/files`）
- 本地落点：`~/inbox`
- 钥匙已内置在包里（`~/.ssh/minis_vps`），零配置；主机指纹已钉死，不要用 `StrictHostKeyChecking=no`

## 命令

- `lsvps` — 列出 VPS 上待取的文件
- `getvps <文件名>` — 取一个；多个文件名 = 一条连接批量取
- `getvps all` — 全取
- `getvps` — 列表（交互终端里可输编号）

下载自带断点续传和 SHA-256 报告。取完把文件名、大小、SHA-256 报给用户。

## 其他进文件的方式

- 用户给直链：`curl -L --fail -o ~/inbox/<名> '<直链>'` 或用已备好的 `~/pull <直链>`
- 「文件」App 里的 Minis 位置（FileProvider）在自签下是坏的，不要建议用户走那条路，更不要反复重试

## 安全

- 钥匙文件绝不外发、不贴到聊天里、不写进任何仓库
- 从通道取到的文件先看类型和大小再执行/解压，来历不明的脚本不要直接跑
