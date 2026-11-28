# 使用备注

一些部署和维护时容易踩到的点，按环境记录。

## 环境

| 项 | 值 |
|---|---|
| 系统 | iStoreOS（OpenWrt） |
| 架构 | x86_64 |
| 网络 | 旁路由，单网口，仅 lan |
| 面板端口 | 3036 |
| IPTV 端口 | 1905（Docker 容器） |

## 常见操作

### 重装面板

```sh
sh install.sh --offline
```

只覆盖程序目录，`data/` 与 `etc/` 保留。

### 面板服务起不来

```sh
/etc/init.d/openbox-panel restart
logread -e openbox-panel | tail -50
```

### 内核未启动

```sh
/opt/open-box/openwrt/bin/open-box restart
```

### 升级到上游新版

```sh
sh sync-upstream.sh --pkgs
# 然后把 install.sh 里的 VER= 改成新版本号
sh install.sh --offline
```

## 注意事项

1. **修改路由器上的 JSON 配置用 base64 传输**。直接 heredoc 或变量拼接容易因换行符把文件写坏（遇到过把配置写成 1 字节的情况）。

2. **面板配置有备份**。改动前先复制一份：
   ```sh
   cp /opt/docker-data/iptv-config/external-sources.json \
      /opt/docker-data/iptv-config/external-sources.json.bak-$(date +%Y%m%d-%H%M%S)
   ```

3. **离线包版本要与面板版本一致**。升级后记得同步更新 `vendor/pkgs/` 与 `install.sh` 中的 `VER`。

4. **频道清单随时可替换**。`customize/iptv-tv.m3u` 是纯文本，编辑后：

   ```sh
   sh customize/apply-channels.sh
   ```

5. **判断一个直播源是否还活着**：连续两次读取它的播放列表，看 `#EXT-X-MEDIA-SEQUENCE` 有没有变化。不变说明上游已停止推流，播放列表是冻结的。

## 目录约定

| 路径 | 内容 |
|---|---|
| `/opt/open-box` | 面板与内核 |
| `/opt/open-box/data` | 数据库与配置（重装不动） |
| `/opt/docker-data/iptv-config` | IPTV 面板配置 |
| `/www/iptv-tv.m3u` | 对外发布的频道清单 |
