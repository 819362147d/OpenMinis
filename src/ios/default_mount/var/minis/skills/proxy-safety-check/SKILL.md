---
name: proxy-safety-check
description: 评价一个代理/梯子节点是否安全可信、测连通性时使用。触发词：梯子安全吗、测一下这个节点、代理能不能用、翻墙测速、节点可信吗。
---

# 代理安全快测（用户定版）

用户自定的判定标准，过代理依次打开三个站：

1. 中华民国总统府 `president.gov.tw`
2. 大纪元 `epochtimes.com`
3. 中国数字时代 `chinadigitaltimes.net`

**任一打不开 = 这个代理不安全 / 被过滤**：在上面谨言慎行，或直接换节点。

## 测法

```sh
for u in https://president.gov.tw https://www.epochtimes.com https://chinadigitaltimes.net; do
  code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 15 "$u")
  echo "$code  $u"
done
```

- 三站全 200/3xx 才算通过；超时或 000 按打不开计
- 注意区分「代理没生效」和「代理在过滤」：先 `curl https://api.ipify.org` 确认出口 IP 是代理的 IP，再测三站
- 结论只报实测结果（每站状态码），不臆测运营商背景
