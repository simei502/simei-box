# 已知问题与排查记录

## 1. 节点全部失效（RESOLVED，已由自愈脚本兜住）

### 现象
面板「代理」页 48 个节点只有 1–2 个可用；测速全部报：

```
lookup yydsnwhgwlsgxjp.jiedddym.com: (exchange4: REFUSED | exchange6: REFUSED)
lookup crgwntjqdnlmyxnlggbrdnlm.jiedddym.com: (exchange6: REFUSED | exchange4: REFUSED)
```

sing-box 日志：

```
ERROR connection: open connection to example.com:80: failed to create session:
  lookup <node-host>: (exchange4: REFUSED | exchange6: REFUSED)
```

国内直连正常，所有走代理的流量 0.2 秒内快速失败。

### 根因
面板的 `nodeDnsAutocurl` 给订阅写入了「节点专用私有 DoH」：

```
{
  "bootstrap": "223.5.5.5",
  "url": "https://scwlxzpd.jiedddym.com/private-node-dns/<token>/dns-query"
}
```

sing-box 的 outbounds 因此带上 `domain_resolver: dns-sub-<id>`，全部节点域名走这个 DoH。
而该 DoH 对所有节点域名返回 **REFUSED**（实测：无论 GET `?dns=` 还是 POST
`application/dns-message` 都返回 HTTP 400 `Bad Request`；正常域名也一样）。

### 排查中确认的事实
| 假设 | 验证结果 |
|---|---|
| 订阅源里有这个 DoH | ❌ 用 6 种 UA（Clash/mihomo/sing-box/SFA/v2rayN/空UA）抓订阅源，全部**不含** `private-node-dns`，且 `proxies: []` |
| 面板 UI 有开关 | ❌ 前端包里 `nodeDns` 命中 **0 次** |
| 降级能解决 | ❌ v0.1.491 与 v0.1.500 的二进制里 `nodeDns` 各 **17 处**，`nodeDnsAutocurl` 各 1 处 |
| 有环境变量开关 | ❌ 共 9 个 `OPENBOX_*` 变量，无一与节点 DNS 相关 |
| 改成可用 DoH 可以 | ❌ 改成 `dns.alidns.com` 后节点从 43 掉到 **7**（阿里 DoH 对这些域名也不行），且重启后被 autocurl 覆盖 |
| 面板自动更新导致 | ⚠️ 面板 `autoUpdate` 为空，但订阅响应头有 `Profile-Update-Interval: 24`，面板会每天刷新 |

结论：这是面板服务端（闭源 Go 二进制）的行为，**无法通过配置关闭**。

### 修复
`scripts/fix-nodedns.sh`：检测 `nodeDns` 存在 → PATCH 为 null → 内核重启。
配合 cron 在订阅刷新后 2/5/10 分钟及每 5 分钟巡检。

效果：节点可用 **42–43 / 48**（剩余 5–6 个是节点自身失效，非配置问题）。

### 建议
向作者反馈：`nodeDnsAutocurl` 抓到的 DoH 对节点域名返回 REFUSED，导致全部节点不可用，
且手动设置会被覆盖，缺少关闭开关。

---

## 2. IPTV 容器无法使用宿主代理（RESOLVED）

面板是 Docker 容器 `172.17.0.3`，sing-box 只监听 `127.0.0.1:7891`，容器连不上。
`firewall.user` 写规则**不生效**（fw4 不执行该文件）。

修复：`scripts/iptv-proxy.sh` 做 `route_localnet` + iptables DNAT + `nft insert rule inet fw4 input`，
并落地为 `/etc/init.d/dsh-iptv-proxy`（开机自启）。面板 proxy 填 `http://172.17.0.1:7891`。

验证：容器内 `TCP_OK`、`PROXY_HTTP 204`、`CONNECT 200`。

---

## 3. 无法获取的频道（UNRESOLVED，源已死）

| 频道 | 实测 | 原因 |
|---|---|---|
| 龙华电影 | 播放列表正常（3373B），末分片 502 | `MEDIA-SEQUENCE` 冻结在 21937（15 秒无变化）→ 上游停止推流 |
| 龙华卡通 | 末分片 502 | 同上，冻结在 21894 |
| 龙华戏剧 | 末分片 404，偶发 200/3MB | 同上，冻结在 5324 |
| 明珠台 | 全部失败 | `cdn.qd.je`/`t.freetv.fun` 解析到 **Facebook IP**（`2a03:2880::`/`face:b00c`、`157.240.20.8`）；`cdn6/cdn9.163189.xyz` 返回「链接已失效」页面 |
| 中天/其他旧源 | 错误页 | `iptv.4666888.xyz` 返回 138B HTML |
| RTHK TV 35/36 | 0 字节 | 源失效 |

判断「列表是活的」的方法：连续采样两次 `#EXT-X-MEDIA-SEQUENCE`，若数值不变即为死流。

---

## 4. 面板播放列表分组重复（RESOLVED）

`港澳台` 分组曾出现 128 个条目、凤凰中文重复 14 次、并混入死链。
修复：在 `config/my-playlist-config.json` 的 `deletedGroups` 加入 `港澳台`、`电影频道`，
并去掉 `澳门莲花`（与 `澳门莲花卫视` 同台，保留更快的）。

---

## 5. 面板配置被写坏的一次事故（RESOLVED）

修改 `my-playlist-config.json` 时因 SSH 传输换行问题把文件写成 1 字节，
导致分组/隐藏规则全丢。已从备份重建。

教训：改路由器上的 JSON 一律用 base64 传输，不要用 heredoc 或变量拼接。
备份位置：`/opt/docker-data/iptv-config/external-sources.json.bak-*`
