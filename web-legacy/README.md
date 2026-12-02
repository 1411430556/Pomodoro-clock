# 番茄钟 · Focus

一个装进手机的番茄钟 PWA。深色霓虹渐变是主基调，另有莫兰迪奶油色主题；环形进度、滚动数字、阶段完成时的波纹粒子都是手写动效。

## 功能

- **计时**：专注 / 短休息 / 长休息三阶段自动流转，每完成 N 个番茄进入一次长休息
- **自定义**：三阶段时长与长休间隔都可调
- **任务清单**：每个番茄可以绑定一个任务，完成后自动累加该任务的番茄数
- **统计**：今日专注、连续天数、近 7 天柱状图、最近记录
- **提醒**：阶段结束的提示音、震动、系统通知（可分别开关）
- **主题**：深色霓虹 / 莫兰迪奶油，切换后配色、光晕、按钮全部跟随
- **离线**：Service Worker 预缓存，断网也能用

## 技术栈

| 层 | 选择 |
|---|---|
| 框架 | Vue 3.5（`<script setup>` + TypeScript） |
| 状态 | Pinia（setup store）+ localStorage 持久化 |
| 动效 | motion-v |
| UI 组件 | naive-ui（配置面板的开关、数字输入、任务输入框） |
| 样式 | Tailwind CSS 4 + 手写 CSS 变量主题 |
| 构建 | Vite 7 + vite-plugin-pwa |
| 包管理 | pnpm |

## 开始

```bash
pnpm install
pnpm dev          # 开发，监听 0.0.0.0:5173
pnpm build        # 类型检查 + 生产构建到 dist/
pnpm preview      # 预览构建产物
pnpm icons        # 重新生成 PWA 图标
```

## 装到手机

1. 手机与电脑连同一个 WiFi
2. 电脑上跑 `pnpm dev`，记下终端里的 Network 地址（形如 `http://192.168.x.x:5173`）
3. 手机浏览器打开该地址
4. **iOS Safari**：分享 → 添加到主屏幕
5. **Android Chrome**：菜单 → 安装应用 / 添加到主屏幕

安装后是全屏无地址栏的独立应用。iOS 上系统通知要求先添加到主屏幕才可用。

> 开发服务器是 HTTP，`navigator.wakeLock` 和通知权限在非 HTTPS 下可能受限。正式部署建议用 HTTPS 静态托管（`dist/` 直接丢上去即可）。

## 目录

```
src/
├── App.vue                 # 壳层：主题同步、tab 切换、toast
├── main.ts                 # 入口，按序引入样式
├── components/
│   ├── TimerScreen.vue     # 计时页
│   ├── TimerRing.vue       # SVG 环形进度（呼吸光晕 + 流光）
│   ├── RollingTime.vue     # 翻牌数字
│   ├── Celebration.vue     # 完成时的波纹与粒子
│   ├── ModeTabs.vue        # 阶段切换
│   ├── TaskScreen.vue      # 任务清单
│   ├── StatsScreen.vue     # 统计
│   ├── SettingsSheet.vue   # 设置抽屉
│   ├── BottomNav.vue       # 底部导航
│   └── AppIcon.vue         # 内联 SVG 图标
├── stores/                 # timer / settings / tasks / stats / ui
├── composables/            # 计时驱动、屏幕常亮、完成提醒
├── lib/                    # 时间、音频、存储、naive-ui 主题桥接
└── styles/
    ├── tailwind.css        # Tailwind 入口与 @theme 设计令牌
    ├── theme.css           # 两套主题 × 三种阶段的配色变量
    ├── components.css      # 组件样式
    └── animations.css      # naive-ui 弹层微调
```

## 设计说明

**配色走 CSS 变量**。`theme.css` 里 `[data-theme][data-mode]` 的六种组合各自定义 `--a1/--a2/--a3/--accent`，环形、按钮、背景光晕、庆祝粒子全部引用这几个变量。切主题或切阶段时只改 `<html>` 上的两个 dataset，整页配色一起走。

**naive-ui 不重复定义色板**。`lib/naiveTheme.ts` 从 CSS 变量里读色值喂给 naive-ui 的 theme-overrides，保证原生组件和手写组件共用同一套颜色。

**动效尊重系统设置**。所有大幅动效都检查 `prefers-reduced-motion`，开启减弱动效时庆祝粒子直接不渲染。

## 数据

全部存在浏览器 localStorage，不上传任何服务器。键名：

- `tomato.timer.v1` — 当前计时状态（含结束时间戳，刷新页面按真实时间补算）
- `tomato.settings.v1` — 设置
- `tomato.tasks.v1` — 任务
- `tomato.stats.v1` — 专注记录，保留最近 90 天且不超过 2000 条

清除浏览器数据会一并清空。设置面板里可以单独清除统计或恢复默认。
