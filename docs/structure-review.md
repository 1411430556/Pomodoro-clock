# 目录结构审查与优化评估报告

审查对象：番茄钟（Flutter Android 应用，Dart 3.14 / Flutter 3.50.1）
审查范围：`lib/`（36 个 `.dart`）、`test/`（9 个用例文件）、`docs/`、`android/`、`.github/`、仓库根目录
审查方式：逐文件确认职责与所在目录、梳理 import 依赖方向、对照 Flutter 主流分层/特性架构规范
结论先行：**整体结构健康，未发现会导致无法启动、构建或运行的结构性错误；问题集中在少量文件的归属与一处相对导入写法，属于可维护性范畴。**

> 落地记录（2026-12-05）：P0-1、P1-1、P1-2、P1-3、P1-5、P1-6、P1-7 已完成，并通过 `flutter analyze`（0 error）与 `flutter test`（52 用例全部通过）。P1-4（更新模块 feature-first 迁移）按报告建议暂缓；P2 为可选整理，暂未执行。

***

## 一、现状总览

当前采用 Flutter 常见的 **layer-first（按层）** 组织方式，这也是官方模板与大多数中小型 Flutter 项目的主流做法：

```text
lib/
├── main.dart              入口
├── app.dart               根组件 + _Shell + _Toast（309 行）
├── app_scope.dart         InheritedWidget 依赖容器
├── models/                领域模型
├── state/                 6 个 ChangeNotifier 控制器
├── services/              存储 / 音效 / 更新检查 / 下载 / 安装
├── screens/               3 个主页面（计时 / 任务 / 统计）
├── sheets/                2 个模态弹层（设置 / 检查更新）
├── widgets/               可复用视觉组件
├── theme/                 配色与度量常量
└── utils/                 纯函数工具（时间、语义化版本、SHA-256、CHANGELOG）
```

对照主流规范的判定：

| 规范维度       | 现状                                                                           | 判定 |
| ---------- | ---------------------------------------------------------------------------- | -- |
| 分层清晰度      | `models → services/state → screens/sheets/widgets` 方向基本单向                    | 良好 |
| 依赖倒置       | 控制器依赖 service，UI 依赖控制器，未反向依赖                                                 | 良好 |
| 模块内聚       | 通用能力（存储/音效/主题）内聚良好；“更新”功能横跨 6 个目录                                            | 一般 |
| 目录冗余/嵌套    | 无可删的多余层级；`android/` 深层目录是 Flutter 模板标准                                       | 良好 |
| 生成物/IDE 文件 | `.idea/`、`*.iml`、`build/`、`.dart_tool/`、`local.properties` 均已 gitignore 且未提交 | 良好 |

***

## 二、逐目录 / 逐文件评估

| 路径                               | 实际职责                                                                               | 当前位置合理性   | 说明                                             |
| -------------------------------- | ---------------------------------------------------------------------------------- | --------- | ---------------------------------------------- |
| `main.dart`                      | 绑定初始化、edge-to-edge、启动 App                                                          | ✅ 合理      | 标准入口                                           |
| `app.dart`                       | 根组件、`_Shell`、`BottomNav` 事件、`_Toast`                                               | ⚠️ 偏重     | 一个文件承担 3 类职责（见 P1-5）                           |
| `app_scope.dart`                 | `InheritedWidget` 依赖容器 + `ListenableBuilder2` + `PaletteContext`                   | ⚠️ 导入写法异常 | 见 P0-1                                         |
| `models/models.dart`             | `TimerMode`/`AppThemeMode`/`AppTab`/`Task`/`SessionRecord`/`Settings`/`FinishInfo` | ⚠️ 命名冗余   | `models/models.dart` 目录与文件同名；`AppTab` 属 UI 关注点 |
| `models/release_info.dart`       | `ReleaseAsset`/`ReleaseInfo`                                                       | ✅ 合理      | 但与 `models.dart` 的组织方式不统一                      |
| `state/update_controller.dart`   | 更新状态机（检查→下载→校验→安装）                                                                 | ✅ 合理      | 依赖 5 个 service，符合控制器定位                         |
| `state/settings_controller.dart` | 设置状态与持久化                                                                           | ✅ 合理      |                                                |
| `state/timer_controller.dart`    | 计时状态机                                                                              | ✅ 合理      |                                                |
| `state/tasks_controller.dart`    | 任务列表状态                                                                             | ✅ 合理      |                                                |
| `state/stats_controller.dart`    | 统计数据状态                                                                             | ✅ 合理      |                                                |
| `state/ui_controller.dart`       | 当前分页 + toast 文案                                                                    | ✅ 合理      |                                                |
| `services/storage_service.dart`  | `shared_preferences` 存取                                                            | ✅ 合理      |                                                |
| `services/audio_service.dart`    | 系统音效 / 震动                                                                          | ✅ 合理      |                                                |
| `services/update_service.dart`   | GitHub Releases API 拉取、ETag                                                        | ✅ 合理      |                                                |
| `services/apk_downloader.dart`   | 多源测速 / 断点续传 / 摘要校验                                                                 | ✅ 合理      |                                                |
| `services/apk_installer.dart`    | MethodChannel 拉起安装器                                                                | ✅ 合理      |                                                |
| `services/download_source.dart`  | 线路数据模型 + 内置线路配置                                                                    | ❌ 归属不当    | 纯数据/配置，无任何 I/O，却放在 services                    |
| `screens/timer_screen.dart`      | 计时页                                                                                | ✅ 合理      |                                                |
| `screens/task_screen.dart`       | 任务页                                                                                | ✅ 合理      |                                                |
| `screens/stats_screen.dart`      | 统计页                                                                                | ✅ 合理      |                                                |
| `sheets/settings_sheet.dart`     | 设置抽屉                                                                               | ✅ 合理      |                                                |
| `sheets/update_sheet.dart`       | 检查更新弹层                                                                             | ✅ 合理      |                                                |
| `widgets/aurora_background.dart` | 极光背景                                                                               | ✅ 合理      |                                                |
| `widgets/timer_ring.dart`        | 进度环                                                                                | ✅ 合理      |                                                |
| `widgets/rolling_time.dart`      | 翻牌数字                                                                               | ✅ 合理      |                                                |
| `widgets/celebration.dart`       | 完成庆祝粒子                                                                             | ✅ 合理      |                                                |
| `widgets/mode_tabs.dart`         | 阶段切换 + `BottomNav`                                                                 | ✅ 合理      |                                                |
| `widgets/glass_card.dart`        | 玻璃卡片                                                                               | ✅ 合理      |                                                |
| `widgets/duration_picker.dart`   | 调时滚轮                                                                               | ✅ 合理      |                                                |
| `widgets/release_notes.dart`     | 轻量 Markdown 渲染器                                                                    | ⚠️ 命名偏窄   | 实际是通用渲染组件，名字绑定了“更新”场景                          |
| `theme/mode_palette.dart`        | 主题 × 阶段配色矩阵                                                                        | ✅ 合理      |                                                |
| `theme/app_theme.dart`           | 圆角/时长/曲线 + `PaletteScope`                                                          | ⚠️ 轻微混杂   | `PaletteScope`（InheritedWidget）可独立             |
| `utils/time_utils.dart`          | 时间格式化                                                                              | ✅ 合理      | 依赖 models（可接受）                                 |
| `utils/semver.dart`              | 语义化版本比较                                                                            | ✅ 合理      |                                                |
| `utils/sha256.dart`              | 纯 Dart SHA-256                                                                     | ✅ 合理      | 也可视作 crypto 子目录                                |
| `utils/changelog.dart`           | 纯解析函数 + `rootBundle` 读取资产                                                          | ⚠️ 混合职责   | 一半纯函数、一半 I/O（见 P1-2）                           |
| `test/*.dart`                    | 9 个扁平用例文件                                                                          | ✅ 当前规模可接受 | 文件增多后可分组                                       |
| `docs/update-download.md`        | 多源下载技术文档                                                                           | ✅ 合理      | 可加 `docs/README.md` 索引                         |
| `android/**`                     | Flutter Android 模板                                                                 | ✅ 合理      | 深目录为标准结构，不要调整                                  |
| `.github/workflows/android.yml`  | CI 构建发布                                                                            | ✅ 合理      |                                                |

***

## 三、问题分级与优化方案

### P0 · 必须调整（结构正确性）

#### P0-1 `app_scope.dart` 的相对导入越过 `lib` 根

- **现状**：文件位于 `lib/app_scope.dart`，却写成
  `import '../models/models.dart';`、`import '../state/...';`。
- **问题**：`../` 从 `lib` 再向上一层即仓库根，语义上指向包外；当前 Dart 分析器规范化后仍能定位到 `lib/models`，所以能编译通过，但这是典型的“文件移动后未同步修改 import”遗留，后续迁移/重命名极易断链，且与同目录 `app.dart`（使用 `models/models.dart`）风格不一致。
- **方案**：去掉多余的 `../`：
  - `../models/models.dart` → `models/models.dart`
  - `../state/xxx.dart` → `state/xxx.dart`（共 5 条）
- **影响评估**：仅修改 6 行 import 字符串；不改变任何运行逻辑与依赖关系；不影响构建流程。
- **风险等级**：低（改后跑 `flutter analyze` + `flutter test` 即可确认）

### P1 · 建议优化（归属与内聚）

#### P1-1 `services/download_source.dart` → `models/download_source.dart`

- **问题**：文件只包含 `DownloadSource`、`DownloadSourceKind`、`DownloadSourceConfig`，是纯数据与配置，没有任何网络/文件 I/O，放在 `services` 与“服务”语义不符。
- **方案**：移动到 `lib/models/download_source.dart`（或新建 `lib/config/`）。
- **需同步修改**：`state/update_controller.dart`、`services/apk_downloader.dart`、`test/apk_downloader_test.dart`、`test/download_source_test.dart` 的 import。
- **影响评估**：纯移动 + import 重写，零逻辑变更；编译器会暴露所有遗漏引用。
- **风险等级**：低。

#### P1-2 `utils/changelog.dart` 拆分纯函数与 I/O

- **问题**：`extractChangelogSection` 是纯字符串处理，`loadChangelogSection` 依赖 `rootBundle`（资产 I/O），两者职责不同却同处 `utils`。
- **方案**：纯函数保留在 `utils/changelog.dart`；读取资产部分移到 `services/changelog_service.dart`。
- **需同步修改**：`sheets/update_sheet.dart`、`test/changelog_test.dart`。
- **影响评估**：逻辑不变，仅拆分与 import 调整。
- **风险等级**：低。

#### P1-3 `models/models.dart` 命名与组织统一

- **问题**：目录名与文件名重复（`models/models.dart`），且与单文件的 `release_info.dart` 风格不一致；`AppTab` 是导航 UI 枚举，混在领域模型中。
- **方案（二选一）**：
  1. 轻量：重命名为 `models/domain.dart`，并在其中拆分注释分区；`AppTab` 迁到 `state/ui_controller.dart`。
  2. 彻底：按实体拆为 `models/task.dart`、`session_record.dart`、`settings.dart`、`timer_mode.dart`，加 `models/models.dart` 作为 barrel 导出，保持现有 import 不变。
- **影响评估**：方案 1 影响约 15 处 import；方案 2 通过 barrel 可做到零 import 改动。均无运行逻辑变化。
- **风险等级**：中（churn 较大，建议用 IDE 重命名重构，改后全量 analyze/test）。

#### P1-4 “更新”功能跨 6 个目录分散（可选 feature-first）

- **现状**：更新相关代码散落在 `models/release_info.dart`、`services/{update_service,apk_downloader,apk_installer,download_source}.dart`、`state/update_controller.dart`、`sheets/update_sheet.dart`、`widgets/release_notes.dart`、`utils/{sha256,changelog}.dart`。
- **判定**：这符合 layer-first 分层，不算错误；但对新维护者而言，定位一个功能需要跨 6 个目录。
- **方案（可选）**：项目规模扩大后，把更新模块收敛为 `lib/features/update/{data,domain,presentation}/`。当前 36 个文件规模下不建议立即做。
- **影响评估**：改动面大（涉及 10 个文件与多个测试），但均为移动 + import；不改逻辑。
- **风险等级**：中偏高（churn 大），建议暂缓，待更新逻辑继续增长再迁移。

#### P1-5 `app.dart` 拆分 `_Shell` 与 `_Toast`

- **问题**：309 行内同时包含根组件、Shell 布局、toast 渲染。
- **方案**：将 `_Shell` 抽到 `lib/screens/shell.dart`（或 `lib/app/shell.dart`），`_Toast` 抽到 `lib/widgets/toast.dart`；`app.dart` 只保留控制器装配与 `MaterialApp`。
- **影响评估**：私有类改为库内可见，import 调整；无行为变化。
- **风险等级**：低到中（需保证 `_Toast` 私有可见性转换正确）。

#### P1-6 `widgets/release_notes.dart` 命名收窄

- **问题**：组件只做通用 Markdown 渲染（标题/列表/代码/加粗/链接），名字却绑定 Release 场景。
- **方案**：重命名 `widgets/markdown_view.dart`，类名 `MarkdownView`（或保留类名仅移动）。
- **需同步修改**：`sheets/update_sheet.dart`、`test/release_notes_test.dart`。
- **风险等级**：低。

#### P1-7 `AppScope` 与 `UpdateController` 注入方式不统一

- **问题**：`AppScope` 只挂了 5 个控制器，`UpdateController` 由 `_Shell`/`SettingsSheet` 逐层透传，注入方式不一致。
- **方案**：要么把 `UpdateController` 纳入 `AppScope`，要么明确其为“可选能力”并在文档注明；建议纳入以统一。
- **影响评估**：涉及 `app.dart`、`app_scope.dart`、`update_sheet.dart`、`settings_sheet.dart` 及测试；无运行逻辑变化。
- **风险等级**：中。

### P2 · 无风险整理（可选）

| 项                                        | 方案                                                     | 影响           | 风险 |
| ---------------------------------------- | ------------------------------------------------------ | ------------ | -- |
| `test/` 扁平                               | 按模块分 `test/update/`、`test/core/`；`flutter test` 自动递归发现 | 仅移动文件        | 低  |
| `docs/` 索引                               | 新增 `docs/README.md` 汇总文档入口                             | 纯新增          | 无  |
| `theme/app_theme.dart` 内的 `PaletteScope` | 抽到 `theme/palette_scope.dart`                          | 少量 import 调整 | 低  |
| `utils/sha256.dart`                      | 如需，归入 `utils/crypto/`                                  | 少量 import    | 低  |

> 说明：`.idea/`、`*.iml`、`build/`、`.dart_tool/`、`android/local.properties`、`.screenshots/` 均已被 `.gitignore` 覆盖且未提交，无需清理；`android/` 深层目录为 Flutter 模板标准，不应“扁平化”。

***

## 四、逐项影响与风险汇总

| 编号    | 调整项                              | 影响运行/启动 | 影响 import          | 影响构建 | 风险等级 | 回滚难度 |
| ----- | -------------------------------- | ------- | ------------------ | ---- | ---- | ---- |
| P0-1  | `app_scope.dart` 去掉 `../`        | 否       | 6 行                | 否    | 低    | 极低   |
| P1-1  | `download_source.dart` 移入 models | 否       | 4 文件               | 否    | 低    | 低    |
| P1-2  | `changelog` 拆分 I/O               | 否       | 2 文件               | 否    | 低    | 低    |
| P1-3  | `models.dart` 重命名/拆分             | 否       | 约 15 处（方案 2 可 0 处） | 否    | 中    | 中    |
| P1-4  | 更新模块 feature-first               | 否       | 10+ 文件             | 否    | 中偏高  | 中高   |
| P1-5  | 拆分 `app.dart`                    | 否       | 少量                 | 否    | 低中   | 低    |
| P1-6  | `release_notes` 重命名              | 否       | 2 文件               | 否    | 低    | 低    |
| P1-7  | `UpdateController` 纳入 AppScope   | 否       | 4 文件               | 否    | 中    | 中    |
| P2-\* | 文档/测试分组                          | 否       | 无                  | 否    | 低/无  | 低    |

> 所有条目均为“文件移动 / 重命名 / import 重写 / 类抽取”，不涉及业务逻辑和第三方依赖变更；因此不会引入运行时兼容性问题。

***

## 五、推荐执行顺序与验证

1. **先做 P0-1**（1 个文件、6 行 import），立即可验证。
2. 再做 P1-1、P1-2、P1-6（低风险、收益明确）。
3. P1-5、P1-7 可视维护需要安排。
4. P1-3、P1-4 属于大范围 churn，建议项目继续变大时再用 IDE 的 Rename/Move 重构执行。

每步完成后统一验证：

```bash
flutter analyze          # 期望：0 error（现有 26 条 info 为项目原有提示）
flutter test             # 期望：52 个用例全部通过
flutter build apk --debug  # 可选：确认真机包可产出
```

由于改动只涉及文件位置与导入路径，`flutter analyze` 会立即暴露任何遗漏的引用；`flutter test` 覆盖更新、下载、摘要、版本比较等核心逻辑，可作为回归基线。

***

## 六、结论

- 当前目录结构**不存在会导致无法启动、构建或运行的问题**，符合 Flutter layer-first 主流实践。
- 唯一需要“必须调整”的是 `app_scope.dart` 中越过 `lib` 根的多余 `../` 相对导入（写法问题，非运行时错误）。
- 其余均为归属优化与内聚改进，可按 P1、P2 渐进处理；其中“更新功能跨目录分散”是现阶段最值得关注的内聚问题，但因其改动面大，建议随项目规模增长再迁移为 feature-first。
- 按本报告方案调整后，项目可正常启动、构建并运行全部现有功能；验证以 `flutter analyze` + `flutter test`（52 用例）为基线即可。
