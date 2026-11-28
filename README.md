# simei-box

一套自用的 Open-Box 部署包，用于快速搭建和维护软路由上的分流代理环境。

包含完整离线安装包与常用的维护脚本，装完即可开箱使用。

## 这是什么

**Open-Box** 是一个运行在 OpenWrt 上的 sing-box 管理面板。

本仓库基于它的官方发布产物，做了一层部署封装：

- 把官方 Release 的安装包一并打包，**断网也能重装**
- 补充几个日常维护脚本，减少手工操作
- 附带一份我这边验证过的频道清单

> 本仓库**不是** Open-Box 的源码分支，也不修改其程序。
> `vendor/` 下均为上游原样文件，版权归原作者所有。
> 上游项目：<https://github.com/liandu2024/Open-Box>

## 目录

```
simei-box/
├── get.sh                 一键安装（下载仓库并执行安装）
├── install.sh             安装器（离线 / 在线 / 仅应用定制）
├── sync-upstream.sh       同步上游脚本与最新发布包
├── vendor/
│   ├── install.sh         上游安装脚本
│   ├── update.sh          上游升级脚本
│   ├── uninstall.sh       上游卸载脚本
│   └── pkgs/              官方发布包（面板 / 内核 / 地理数据）
├── customize/
│   ├── *.sh               维护脚本
│   ├── iptv-tv.m3u        频道清单
│   └── my-playlist-config.json
└── docs/
    └── notes.md           使用备注
```

## 安装

在软路由上执行：

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/simei502/simei-box/main/get.sh)"
```

也可以只用维护脚本，不重装面板：

```sh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/simei502/simei-box/main/get.sh)" -s -- --custom-only
```

其他参数：

| 参数 | 作用 |
|---|---|
| （无） | 完整安装，优先使用本地离线包 |
| `--custom-only` | 面板已存在，只应用维护脚本与配置 |
| `--offline` | 强制用本地离线包安装 |
| `--online` | 强制从上游下载最新版安装 |
| `--with-iptv` | 同时处理 IPTV 容器的网络访问 |
| `--no-cron` | 不安装定时任务 |

## 安装后

| 服务 | 地址 |
|---|---|
| 面板 | `http://<路由器IP>:3036` |
| 频道清单 | `http://<路由器IP>/iptv-tv.m3u` |

## 维护

```sh
# 重新应用维护脚本与配置
sh install.sh --custom-only

# 同步上游最新安装脚本
sh sync-upstream.sh

# 同步上游最新安装脚本 + 发布包
sh sync-upstream.sh --pkgs
```

## 离线恢复

`vendor/pkgs/` 内置官方发布包，路由器重装后无需联网即可恢复：

```sh
sh install.sh --offline
```

解包时只覆盖程序目录，**不会动 `data/` 和 `etc/`**，配置与数据库保留。

## 许可

上游遵循其原始许可，见 [LICENSE](LICENSE)。
本仓库中的封装脚本可自由使用。
