# 番茄钟 · Focus

一个用 Flutter 写的番茄钟 Android 应用，主打深色霓虹渐变与流畅动效。

## 功能

- **三种阶段**：专注 25 分钟、短休息 5 分钟、长休息 15 分钟，每 4 个番茄进入一次长休
- **任务清单**：给每个番茄绑定任务，完成后自动累加该任务的番茄数
- **统计**：今日专注分钟数、连续打卡天数、近 7 天柱状图、最近完成记录
- **设置**：时长自定义、自动开始休息/专注、提示音、震动、主题切换
- **两套主题**：霓虹深色（`neon`）、莫兰迪奶油（`morandi`），每套主题下三个阶段各有独立配色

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

除 `shared_preferences` 外不引入第三方包，保持依赖面最小。

## 本地开发

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # 需要连接 Android 设备或模拟器
```

## 构建 APK

本项目通过 GitHub Actions 云端构建，本地无需安装 Android SDK。

推送到 `main` 分支后，workflow 会自动：

1. 跑 `flutter analyze` 与 `flutter test`
2. 构建 release 与 debug 两个 APK
3. 作为 artifact 上传，保留 30 天
4. 读取 `pubspec.yaml` 的 `version`，自动发布到 Releases（tag 为 `v<version>`，例如 `v1.1.0`）

安装方式二选一：从 Releases 下载 `pomodoro-<version>.apk`，或在 Actions 页面进入对应 run 下载 `pomodoro-release-apk`。

发新版本只需改 `pubspec.yaml` 的 `version`（例如 `1.2.0+3`）再推送，会自动建新 Release。

手动触发：Actions → Build Android APK → Run workflow。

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
├── app.dart               根组件，串联 5 个 controller
├── app_scope.dart         依赖注入
├── models/models.dart     数据模型
├── theme/
│   ├── mode_palette.dart  主题 × 阶段的配色矩阵
│   └── app_theme.dart     圆角、时长、曲线等度量常量
├── state/                 5 个 ChangeNotifier
├── screens/               计时 / 任务 / 统计
├── sheets/                设置抽屉
├── widgets/               光环、进度环、翻牌数字、庆祝、导航
├── services/              存储、音效
└── utils/                 时间格式化
```

`web-legacy/` 是重构前的 Vue 3 版本，仅作留档，不参与构建。

## 已知限制

- 后台计时依赖前台存活，切走太久可能不准
