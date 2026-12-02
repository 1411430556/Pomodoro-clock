import { fileURLToPath, URL } from 'node:url'
import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import tailwindcss from '@tailwindcss/vite'
import { VitePWA } from 'vite-plugin-pwa'

export default defineConfig({
  resolve: {
    alias: {
      '@': fileURLToPath(new URL('./src', import.meta.url)),
    },
  },
  server: {
    host: true,
    port: 5173,
    watch: {
      // 编辑器写文件时会留下临时目录，watcher 撞上会 EBUSY 崩掉
      ignored: ['**/.*.tmpdir/**', '**/*.tmp', '**/.tmp/**'],
    },
  },
  build: {
    rollupOptions: {
      output: {
        /**
         * 必须手动分包：esbuild 在压缩单个超过 1MB 的 chunk 时会改用临时文件中转，
         * 而本机（Windows + 安全软件）上这个临时文件删不掉，构建直接报
         * `[vite:esbuild-transpile] remove ...: Access is denied`。
         * 拆成几个都小于 1MB 的包既绕开这个坑，也顺带改善了缓存粒度。
         */
        manualChunks: {
          'vendor-vue': ['vue'],
          'vendor-motion': ['motion-v'],
          'vendor-naive': ['naive-ui'],
        },
      },
    },
  },
  plugins: [
    vue(),
    tailwindcss(),
    VitePWA({
      registerType: 'autoUpdate',
      includeAssets: ['icons/apple-touch-icon.png', 'icons/favicon.svg'],
      manifest: {
        name: '番茄钟 · Focus',
        short_name: '番茄钟',
        description: '一个好看、顺手的番茄钟',
        lang: 'zh-CN',
        start_url: '/',
        scope: '/',
        display: 'standalone',
        orientation: 'portrait',
        background_color: '#0a0a0f',
        theme_color: '#0a0a0f',
        icons: [
          { src: '/icons/icon-192.png', sizes: '192x192', type: 'image/png' },
          { src: '/icons/icon-512.png', sizes: '512x512', type: 'image/png' },
          {
            src: '/icons/maskable-512.png',
            sizes: '512x512',
            type: 'image/png',
            purpose: 'maskable',
          },
        ],
      },
      workbox: {
        globPatterns: ['**/*.{js,css,html,svg,png,woff2}'],
        cleanupOutdatedCaches: true,
        navigateFallback: '/index.html',
      },
      devOptions: {
        enabled: false,
      },
    }),
  ],
})
