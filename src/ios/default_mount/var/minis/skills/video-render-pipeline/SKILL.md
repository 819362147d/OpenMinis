---
name: video-render-pipeline
description: 在 Minis 里用 ffmpeg 分段渲染、拼接、抽帧、转码视频时使用。触发词：渲染、ffmpeg、concat、拼接、分段、抽帧、视频合成、找不到文件。
---

# 视频渲染流水线（iSH 专属坑）

## 铁律：不用 /tmp

iSH 的 /tmp 不持久：App 重启、会话切换就可能清空或换映射。分段渲染和 concat 不在同一次会话跑时，/tmp 里的分段会「凭空消失」——这是实测过的坑，不是猜测。

## 标准布局

```sh
WORK=$HOME/render_out
mkdir -p $WORK/parts $WORK/tmp
export TMPDIR=$WORK/tmp
```

- 分段全部渲染到 `$WORK/parts/`
- 中间产物只进 `$WORK/tmp`

## concat 的路径陷阱

concat 列表里的相对路径按**列表文件所在目录**解析，不按当前目录。一律用绝对路径生成列表：

```sh
printf "file '%s'\n" $WORK/parts/*.mp4 > $WORK/list.txt
ffmpeg -f concat -safe 0 -i $WORK/list.txt -c copy $WORK/final.mp4
```

## 流程

1. 先单段试渲染，确认参数和画质再批量
2. 分段落盘后 `ls -lh $WORK/parts/` 核对数量和大小，再 concat
3. 成品验：`ffprobe` 看时长/分辨率/编码，和预期对不上先查缺段，不要重渲全部
4. 抽帧验画：`ffmpeg -ss <秒> -i final.mp4 -frames:v 1 frame.png`
