# simei-box

把 **Open-Box** 在我这套网络环境下的完整可用状态，打包成一个能离线恢复的仓库。

> **这不是 Open-Box 的分支。** Open-Box 的面板本体是闭源的 Go 二进制（`bin/openbox-panel`，21MB）。
> 本仓库打包的是**官方 Release 的原始产物**（`vendor/pkgs/`），不做任何篡改；
> 定制只体现在**配置、脚本、自愈逻辑**上。上游项目：<https://github.com/liandu2024/Open-Box>

## 为什么有这个东西

我这台路由器（iStoreOS 旁路由）上的 Open-Box 有个硬伤：

**面板的 `nodeDnsAutocurl` 会往订阅里塞一个「节点专用私有 DoH」，那个 DoH 对所有节点域名返回 `REFUSED`，导致 48 个节点只剩 1–2 个能用。**

排查结论（详见 [docs/known-issues.md](docs/known-issues.md)）：

- 面板 UI 没有开关；前端包里 `nodeDns` 命中 0 次
- 手动改会被覆盖
- v0.1.491 / v0.1.500 都有这功能，降级无效
- 没有任何环境变量能关

所以做了这个仓库：**打包 + 自愈**。装完节点可用 42–43 / 48，掉了会自己恢复。

## 内容

```
simei-box/
├── install.sh                    一键安装器（离线/在线/只应用定制）
├── sync-upstream.sh              从上游拉取最新安装器脚本
├── vendor/
│   ├── install.sh                上游 OpenWrt 安装器（80KB，原样）
│   ├── update.sh                 上游升级脚本（147KB，原样）
│   ├── uninstall.sh              上游卸载脚本（21KB，原样）
│   └── pkgs/                     官方 Release 原始产物（v0.1.492，共 32MB）
│       ├── open-box-v0.1.492-linux-x64-app.tar.gz      11.7MB  面板+前端+initd
│       ├── open-box-v0.1.492-linux-x64-kernel.tar.gz   15.7MB  sing-box 内核
│       └── open-box-v0.1.492-linux-x64-geo.tar.gz       4.7MB  地理数据
├── customize/
│   ├── fix-nodedns.sh            节点自愈（核心修复）
│   ├── install-cron.sh           定时任务
│   ├── iptv-proxy.sh             让 IPTV 容器用上宿主代理
│   ├── apply-channels.sh         发布频道清单
│   ├── iptv-tv.m3u               44 个验证过的港澳台频道
│   └── my-playlist-config.json   面板分组配置（已去重）
└── docs/known-issues.md          完整排查记录
```

## 用法

```sh
# 完整安装（优先用本地离线包，无需联网）
sh install.sh

# 强制在线装最新版
sh install.sh --online

# Open-Box 已装，只叠加定制（最常用）
sh install.sh --custom-only

# 连 IPTV 容器代理一起打通
sh install.sh --with-iptv
```

安装后：

- 面板：<http://192.168.2.4:3036>
- IPTV：<http://192.168.2.4:1905/admin>
- 电视订阅：<http://192.168.2.4/iptv-tv.m3u>

## 离线恢复流程

路由器重装后，把本仓库拷进去（或从 GitHub 拉），然后：

```sh
sh install.sh
```

它做的事：

1. 解包 app / kernel / geo 到 `/opt/open-box`（**不覆盖 `data/` 和 `etc/`**，配置和数据库都保留）
2. 铺装 `/etc/init.d/openbox`、`/etc/init.d/openbox-panel` 并设为开机自启
3. 装节点自愈脚本 + 定时任务
4. 发布 44 个频道清单到 `/www`
5. 启动服务

## 已知未解决

| 频道 | 原因 |
|---|---|
| 龙华电影 / 卡通 / 戏剧 | 上游播放列表冻结（`MEDIA-SEQUENCE` 不再增长），分片 502/404 |
| 明珠台 | `cdn.qd.je`、`t.freetv.fun` 解析到 Facebook IP；`cdn6/cdn9.163189.xyz` 返回「链接已失效」 |

## 同步上游

```sh
sh sync-upstream.sh          # 更新 vendor/ 下的安装器脚本
sh sync-upstream.sh --pkgs   # 同时重新下载最新 Release 包
```

## 许可

上游为 GPL 相关许可，见 [LICENSE](LICENSE)。`vendor/` 下均为上游原样文件，未修改。
