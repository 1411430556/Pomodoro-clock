import { createApp } from 'vue'
import { createPinia } from 'pinia'

import './styles/tailwind.css'
import './styles/theme.css'
import './styles/components.css'
import './styles/animations.css'

import App from './App.vue'

/**
 * naive-ui 的样式表是运行时注入的，默认插在 <head> 末尾。
 * Tailwind v4 的 preflight 也由 Vite 注入到 head 尾部，会覆盖 naive 组件样式。
 * 官方给出的解法：放一个 <meta name="naive-ui-style">，naive 会把样式插到它前面。
 */
const naiveStyleAnchor = document.createElement('meta')
naiveStyleAnchor.name = 'naive-ui-style'
document.head.appendChild(naiveStyleAnchor)

createApp(App).use(createPinia()).mount('#app')
