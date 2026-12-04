# 更新包多源下载与自动切换

应用内「检查更新」下载 APK 时，部分国内网络直连 GitHub 的下载地址（`release-assets.githubusercontent.com`）速度很慢甚至中断。
本文说明多源下载的设计、配置方式、校验逻辑与验证方法。相关代码：

- `lib/services/download_source.dart`：线路模型与默认线路列表
- `lib/services/apk_downloader.dart`：探测、排序、下载、切换、续传
- `lib/utils/sha256.dart`：安装包摘要校验（纯 Dart 实现）
- `lib/state/update_controller.dart`：下载状态对外暴露
- `lib/sheets/update_sheet.dart`：下载进度展示

## 1. 整体流程

```
下载开始
  ├─ 并行探测所有启用线路（Range 请求 sample 字节，统计速度）
  ├─ 按实测速度从快到慢排序，探测失败的线路排到最后兜底
  ├─ 依次尝试线路：
  │    ├─ 保留 .part，用 Range 从已下载位置续传
  │    ├─ 运行中持续计算滑动窗口速度
  │    ├─ 超过宽限期且速度低于阈值 → 中断当前线路，换下一条（.part 保留）
  │    └─ 大小不一致 / 摘要不一致 → 丢弃文件，换下一条
  └─ 所有线路都失败才报错
下载完成
  ├─ 大小校验（GitHub API 返回的 size）
  ├─ SHA-256 摘要校验（GitHub API 返回的 digest，与下载线路无关）
  └─ 原有 APK 校验（包名、签名、versionCode）后引导系统安装
```

## 2. 线路配置

默认线路定义在 `DownloadSourceConfig.defaults`，顺序即探测前的初始顺序：

| id | 名称 | 类型 | 说明 |
| --- | --- | --- | --- |
| `github` | GitHub 官方 | 直连 | `browser_download_url`，会 302 到官方 CDN |
| `ghfast` | ghfast 加速 | 前缀代理 | `https://ghfast.top/` |
| `gh-proxy` | GH-Proxy 加速 | 前缀代理 | `https://gh-proxy.com/` |
| `ghproxy-net` | ghproxy.net 加速 | 前缀代理 | `https://ghproxy.net/` |
| `moeyy` | Moeyy 加速 | 前缀代理 | `https://github.moeyy.xyz/` |

前缀代理的拼接方式与常见 GitHub 加速站一致：

```
原始地址：https://github.com/{owner}/{repo}/releases/download/{tag}/{file}
代理地址：https://ghfast.top/https://github.com/{owner}/{repo}/releases/download/{tag}/{file}
```

### 新增加速节点

在 `DownloadSourceConfig.defaults` 中追加一条即可，探测、排序与失败切换会自动生效：

```dart
DownloadSource(
  id: 'my-mirror',           // 稳定标识，用于日志与去重
  name: '我的加速节点',        // 展示在下载进度里
  prefix: 'https://mirror.example.com/', // 必须 HTTPS，建议以 / 结尾
),
```

### 临时停用线路

把对应条目的 `enabled` 改为 `false`；也可以按需传入自定义列表（测试或企业内网场景）：

```dart
UpdateController(downloadSources: const [
  DownloadSource(id: 'github', name: 'GitHub 官方', kind: DownloadSourceKind.direct),
])
```

传入列表为空或全部停用时，下载会直接报「没有配置可用的下载线路」。

## 3. 探测与切换策略

阈值集中在 `DownloadTuning`，默认值与含义：

| 参数 | 默认值 | 作用 |
| --- | --- | --- |
| `probeSampleBytes` | 256 KB | 探测时最多读取的数据量 |
| `probeTimeout` | 6 s | 单条线路探测的总超时 |
| `minProbeBytes` | 16 KB | 探测至少读到的字节数，低于视为不可用 |
| `speedWindow` | 3 s | 瞬时速度的滑动窗口 |
| `slowGrace` | 5 s | 起步宽限期，期内不判慢 |
| `minSpeedBytesPerSecond` | 64 KB/s | 低于该速度触发切换 |
| `maxAttempts` | 5 | 最多尝试的线路数 |

要点：

- **探测并行**：所有线路同时探测，总耗时约等于最慢一次探测，而不是串行累加。
- **失败兜底**：探测失败的线路排在可用户线路之后仍会尝试，避免探测误判导致完全无法下载。
- **切换不丢进度**：切换时不断开 `.part`，下一条线路用 `Range` 从已下载字节继续。
- **不反复横跳**：每条线路在单次下载中只尝试一次，总尝试次数受 `maxAttempts` 限制。

## 4. 断点续传

- 下载先写 `{asset.name}.part`，完成后改名为正式文件；应用被杀或线路切换都不会丢已下载部分。
- 续传时发送 `Range: bytes=<已下载>-`，只有收到 `206 Partial Content` 才追加写入。
- 若某条线路不支持 Range（返回 200 全量），会清空 `.part` 从头写，避免不同线路的字节拼成损坏文件。
- 启动时会清理缓存目录中超过 7 天的旧安装包。

## 5. 完整性与安全

线路只影响「从哪里取字节」，不影响校验逻辑，全部校验在下载完成后统一执行：

1. **大小校验**：最终文件长度必须等于 GitHub API 返回的 `size`；
2. **SHA-256 摘要**：GitHub API 的 `digest`（`sha256:...`）与本地计算结果比对，摘要来自官方 API，不信任任何镜像；接口未返回 `digest` 时跳过该项；
3. **APK 校验**（原有逻辑，未改动）：包名一致、签名与当前应用一致、`versionCode` 高于当前版本，任一不满足拒绝安装。

摘要不一致或大小不一致的文件会被立即删除并换下一条线路；全部线路都失败则提示「安装包摘要校验失败」。

> 第三方公益加速代理仅作为传输通道。由于摘要与签名校验都基于 GitHub 官方元数据/本机已安装应用，代理无法构造出能通过校验的安装包。

## 6. 界面展示

下载阶段依次展示：

- 百分比与当前线路名称（选择线路阶段显示「正在选择最优线路」）
- 实时速度与 `已下载 / 总大小`
- 进度条与提示「速度过慢会自动切换线路，中断后可从已下载的位置续传」

线路由程序自动决定，不提供手动选择，避免用户在弱网下误选不可用节点。

## 7. 调研记录与默认线路取舍

2026-12-04 在开发机（国内网络）对 `v1.5.1` 安装包做 Range 探测，仅用于说明「不同网络下可用线路差异极大」，不代表全国用户：

| 线路 | 结果 |
| --- | --- |
| GitHub 直连 | 可用，约 70 KB/s |
| ghfast.top | 连接超时 |
| gh-proxy.com | 有响应但 20 s 内无数据 |
| ghproxy.net | 可用，约 15–20 KB/s |

因此采用「运行时实测排序」而不是写死优先级：网络环境不同，最优线路也不同；单条线路失效时也能自动降级。

## 8. 测试与验证

### 单元测试

`test/apk_downloader_test.dart` 覆盖：

- 完整下载与进度回调
- `.part` 存在时用 Range 续传
- 服务端忽略 Range 时从头重写
- 摘要一致 / 不一致
- 首选线路不可用时自动回退
- 速度低于阈值时切换线路并跨线路续传
- 所有线路不可用时抛出可读错误

`test/download_source_test.dart` 覆盖地址拼接与默认配置；`test/sha256_test.dart` 使用标准测试向量校验摘要实现。

### 真机验证清单（建议在国内网络、不挂 VPN 的条件下执行）

1. 设置页进入「检查更新」，触发一次下载；
2. 观察进度文字中的线路名、实时速度与已下载大小；
3. 进入下载后临时切换网络（如 Wi-Fi ↔ 移动数据）或开启飞行模式再恢复，确认能续传而不是从 0 开始；
4. 若当前线路速度长时间低于 64 KB/s，确认会自动换线（线路名变化，百分比不回 0）；
5. 下载完成后确认能进入「安装包已就绪」以及系统安装器正常拉起；
6. 用 1.5.1 及以下版本对比同样网络下的下载耗时，记录优化前后数据。

## 9. 已知限制

- 公益加速节点的可用性和速度会随运营情况波动，默认列表需要长期维护；
- GitHub API 元数据请求（`releases/latest`）仍直连 GitHub，弱网下检查更新本身可能超时，与下载加速无关；
- 探测会额外消耗约 `线路数 × 256 KB` 流量，已通过 6 s 超时限制最坏耗时；
- 运营商、省份、时段差异较大，线上效果应以真机清单的实测记录为准。
