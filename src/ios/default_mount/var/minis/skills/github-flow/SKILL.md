---
name: github-flow
description: 用 gh / git 操作用户的 GitHub（账号 819362147d）时使用：查仓库、看 Actions、下载产物、挂 release。触发词：GitHub、gh、仓库、Actions、构建、release、草稿、产物、IPA 挂上去。
---

# GitHub 工作流

## 登录（一次永久）

- gh 已预装。没登录时让用户在终端跑 `gh auth login` 走设备码（浏览器输码），不要让用户把 token 贴进聊天
- 登录态保存在 rootfs 里，重启不丢

## 铁律

- **写操作每次都要用户当场批准**：push、建/改 release、改仓库设置，动手前先说清要写什么，等用户点头
- 改过的第三方 App 包（币安、PayPal 等）只能挂**草稿（draft）release**，绝不公开发布，除非用户拿出可核验的权利方授权
- 含私钥/钥匙的私人包（如 Minis fix3/fix4）只能进私人草稿，绝不外传、不挂公开 release
- 推 workflow 文件需要 workflow 权限；构建用 `gh workflow run`，盯进度用 `gh run watch`

## 常用动作

- 看构建：`gh run list -R <owner>/<repo>` / `gh run view <id> -R <owner>/<repo>`
- 下载产物：`gh run download <id> -R <owner>/<repo> -n <artifact> -D <dir>`
- 挂草稿：`gh release create <tag> -R <owner>/<repo> --draft --notes-file <notes> <file>`
- 挂完必须回读核对：`gh release view <tag>` 看 isDraft 和资产大小，再把大小 + SHA-256 报给用户

## 验包（挂任何 IPA 前必做）

- `unzip -t` 完整性、读 Info.plist 核对 bundle / 版本 / 最低系统
- 记录字节数和 SHA-256，写进 release notes
