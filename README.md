# 番茄钟 · Focus

一个用 Flutter 写的番茄钟 Android 应用，主打深色霓虹渐变与流畅动效。

## 功能

- **三种阶段**：专注 25 分钟、短休息 5 分钟、长休息 15 分钟，每 4 个番茄进入一次长休
- **任务清单**：给每个番茄绑定任务，完成后自动累加该任务的番茄数
- **统计**：今日专注分钟数、连续打卡天数、近 7 天柱状图、最近完成记录
- **设置**：时长自定义、自动开始休息/专注、提示音、震动、主题切换
- **检查更新**：读取 GitHub Releases 最新版本，语义化版本对比，断点续传下载 APK，校验签名与版本号后引导系统安装；「已是最新版本」下可展开查看当前版本的更新内容（离线读取内置 `CHANGELOG.md`），也可点「重新检查」在原页面内刷新，结果以 toast 提示
- **多源下载加速**：下载前并行测速，自动在 GitHub 直连与多个国内加速镜像间挑选最快线路，速度过低自动切换并跨线路续传；校验仍基于 GitHub 官方摘要与 APK 签名，详见 [docs/update-download.md](docs/update-download.md)
- **三套主题**：默认莫兰迪奶油（`morandi`），可切换霓虹深色（`neon`）与樱花粉（`sakura`），每套主题下三个阶段各有独立配色

## 动效

- 极光背景：三个大半径模糊光斑在 28 秒周期内缓慢漂移
- 进度环：`SweepGradient` 渐变弧 + 外发光 + 60 个刻度点 + 运行时的流光带
- 翻牌数字：`AnimatedSwitcher` 上下位移 + 裁切，逐位翻转
- 完成庆祝：16 颗粒子从环边炸开 + 三圈波纹扩散
- 底部导航：弹簧曲线切换高亮

## 技术栈

| 项 | 选择 |
|---|---|
| 框架 | Flutter 3.50.1 / Dart 3.14 |
| 状态管理 | `ChangeNotifier` + `InheritedWidget`（零第三方依赖） |
| 持久化 | `shared_preferences`（JSON 存本地，重启保留） |
| 音效 | `SystemSound` + `HapticFeedback`（系统级，无需音频资源） |

除 `shared_preferences` 等 Flutter 官方插件外不引入第三方包，状态管理与网络请求都手写，保持依赖面最小。

## 本地开发

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # 需要连接 Android 设备或模拟器
```

## 构建 APK

本项目通过 GitHub Actions 云端构建，本地无需安装 Android SDK。

| 触发方式 | 行为 |
| --- | --- |
| push 到 `main`（改动命中 `lib/`、`android/`、`test/`、`pubspec.*`、workflow 本身） | 只跑 `analyze` + `test`，不构建 |
| push 且提交信息以 `[deploy]` 结尾 | 额外构建 release / debug APK 并上传 artifact（保留 30 天），**不发 Release** |
| 推送 `v*` tag（如 `v1.4.2`） | 构建并发布 GitHub Release 与 `pomodoro-<version>.apk` |
| 向 `main` 提 PR | 只跑 `analyze` + `test` |
| 手动 Run workflow | 只构建，不发 Release |

想在不发版的情况下验证完整构建，把 `[deploy]` 放在提交信息**结尾**即可：

```bash
git commit -m "fix: 调整计时结束逻辑 [deploy]"
```

判断用的是 `endsWith`，只看整条提交信息的最后 8 个字符；多行提交时 `[deploy]` 要写在最后一行末尾。

注意 GitHub Actions 没有按提交信息过滤触发的服务端能力，所以不符合条件的 push 仍会在 Actions 列表里留下一条几秒内被 skip 的记录，但不会占用 runner。

构建阶段还会额外做三件事：

1. 版本一致性自检：`pubspec.yaml` 的 `version` 必须与 `CHANGELOG.md` 最新小节一致，否则直接失败；
2. NDK 与 Gradle 依赖走 `actions/cache`，NDK 已存在时跳过安装，缺失时带 3 次重试；
3. 用正式密钥验签，若检测到 debug 签名（Secrets 缺失或配错）立即失败。

发新版本的步骤：

1. 改 `pubspec.yaml` 的 `version`（如当前为 `1.4.2+6`，则下一版写成 `1.4.3+7`），并更新 `CHANGELOG.md` 中对应版本小节；
2. 提交并推送到 `main`，等 `analyze` + `test` 通过（普通 push 不构建，版本一致性自检要到构建/发版时才生效）；
3. 打 tag 并推送：

```bash
git tag v1.4.3
git push origin v1.4.3
```

workflow 会先校验 tag 与 `pubspec.yaml` 的版本号一致（不一致直接失败），再用该 tag 对应的提交构建并发布 Release。同一个 tag 无法重复推送，所以已发布的包不会被意外覆盖，要发新版必须递增版本号。

安装方式二选一：从 Releases 下载 `pomodoro-<version>.apk`，或在 Actions 页面进入对应 run 下载 `pomodoro-release-apk`。

### 签名

release APK 使用仓库中配置的正式签名密钥，同一密钥签名的包可以直接覆盖安装，不需要先卸载旧版。

签名信息存放在仓库 Secrets 里，不随代码提交：

| Secret | 内容 |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | keystore 文件的 base64 编码 |
| `ANDROID_KEYSTORE_PASSWORD` | keystore 密码 |
| `ANDROID_KEY_ALIAS` | 密钥别名 |
| `ANDROID_KEY_PASSWORD` | 密钥密码 |

构建时 workflow 会把它们还原成 `android/release-key.jks` 与 `android/key.properties`（两者都在 `.gitignore` 里）。本地构建若没有 `android/key.properties`，会自动回退到 debug 签名。

**注意**：keystore 一旦丢失就无法再签发能覆盖安装的更新包，请单独备份。更换密钥后旧版本必须卸载重装。

## 目录结构

```
lib/
├── main.dart              入口，设置 edge-to-edge
├── app.dart               根组件，串联 6 个 controller
├── app_scope.dart         依赖注入
├── models/                领域模型（任务/设置/记录/版本信息），models.dart 汇总导出
├── theme/
│   ├── mode_palette.dart  主题 × 阶段的配色矩阵
│   └── app_theme.dart     圆角、时长、曲线等度量常量
├── state/                 6 个 ChangeNotifier
├── screens/               主壳与计时 / 任务 / 统计页
├── sheets/                设置抽屉、检查更新弹层
├── widgets/               极光背景、进度环、翻牌数字、庆祝、阶段切换、玻璃卡片、调时滚轮、Markdown 渲染、提示条
├── services/              存储、音效、更新检查、多源 APK 下载与安装、变更日志读取
└── utils/                 时间格式化、语义化版本比较、SHA-256 摘要
```

仓库只保留 Flutter 版本。

## 已知限制

- 后台计时依赖前台存活，切走太久可能不准
- 计时进度、当前阶段与长休周期计数不持久化，杀进程后会重新开始
- 当前绑定的任务不跨重启保存，重启后需要重新选择
- 检查更新依赖 GitHub API，国内网络可能连接超时；安装新版本需要在系统里手动授权“安装未知应用”
- 下载环节依赖的公益加速节点可用性会波动，失效时会自动回退官方源，节点列表需按 [docs/update-download.md](docs/update-download.md) 维护
