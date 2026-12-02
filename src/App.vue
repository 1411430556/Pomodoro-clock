<script setup lang="ts">
import { computed, onMounted, onUnmounted, ref, watch } from 'vue'
import { motion, AnimatePresence } from 'motion-v'
import { NConfigProvider } from 'naive-ui'
import TimerScreen from './components/TimerScreen.vue'
import TaskScreen from './components/TaskScreen.vue'
import StatsScreen from './components/StatsScreen.vue'
import BottomNav from './components/BottomNav.vue'
import SettingsSheet from './components/SettingsSheet.vue'
import { useTimerStore } from './stores/timer'
import { useSettingsStore } from './stores/settings'
import { useUiStore } from './stores/ui'
import { useNaiveTheme } from './lib/naiveTheme'
import { useTicker } from './composables/useTicker'
import { useWakeLock } from './composables/useWakeLock'
import { useAlerts } from './composables/useAlerts'
import { onFinish } from './stores/timer'

const MotionDiv = motion.div

const timer = useTimerStore()
const settings = useSettingsStore()
const ui = useUiStore()
const { theme: naiveTheme, overrides: naiveOverrides } = useNaiveTheme()

useTicker()
useWakeLock()
useAlerts()

const EASE = [0.22, 1, 0.36, 1] as const

const toast = ref('')
let toastTimer: ReturnType<typeof setTimeout> | undefined

const screens = { timer: TimerScreen, tasks: TaskScreen, stats: StatsScreen } as const
const currentScreen = computed(() => screens[ui.tab])

let offFinish: (() => void) | undefined

onMounted(() => {
  settings.applyTheme()
  offFinish = onFinish((info) => {
    toast.value = info.skipped
      ? '已跳过这一轮'
      : info.wasFocus
        ? '专注完成，休息一下'
        : '休息结束，继续加油'
    if (toastTimer) clearTimeout(toastTimer)
    toastTimer = setTimeout(() => {
      toast.value = ''
    }, 2600)
  })
})

onUnmounted(() => {
  offFinish?.()
  if (toastTimer) clearTimeout(toastTimer)
})

watch(
  () => settings.theme,
  () => settings.applyTheme(),
  { immediate: true },
)

watch(
  () => timer.mode,
  (mode) => {
    document.documentElement.dataset.mode = mode
  },
  { immediate: true },
)

// 时长设置变了要立刻反映到「还没开始」的计时上，
// 否则用户改完设置得手动切一次模式才生效。
watch(
  () => [settings.focusMinutes, settings.shortMinutes, settings.longMinutes],
  () => timer.refreshDuration(),
)

/** 手机上禁止双指缩放，避免 PWA 里误触 */
function blockGesture(event: TouchEvent) {
  if (event.touches.length > 1) event.preventDefault()
}

onMounted(() => {
  document.addEventListener('touchstart', blockGesture, { passive: false })
})

onUnmounted(() => {
  document.removeEventListener('touchstart', blockGesture)
})
</script>

<template>
  <NConfigProvider :theme="naiveTheme" :theme-overrides="naiveOverrides">
    <div class="app">
      <div class="aurora" aria-hidden="true">
        <span />
        <span />
        <span />
      </div>
      <div class="grain" aria-hidden="true" />

      <div class="screen">
        <AnimatePresence mode="wait" :initial="false">
          <MotionDiv
            :key="ui.tab"
            class="flex min-h-0 flex-1 flex-col"
            :initial="{ opacity: 0, y: 14, scale: 0.99 }"
            :animate="{ opacity: 1, y: 0, scale: 1 }"
            :exit="{ opacity: 0, y: -10, scale: 0.995 }"
            :transition="{ duration: 0.3, ease: EASE }"
          >
            <component :is="currentScreen" />
          </MotionDiv>
        </AnimatePresence>
      </div>

      <BottomNav />
      <SettingsSheet />

      <AnimatePresence :initial="false">
        <MotionDiv
          v-if="toast"
          :key="toast"
          class="toast"
          :initial="{ opacity: 0, y: 16, scale: 0.94 }"
          :animate="{ opacity: 1, y: 0, scale: 1 }"
          :exit="{ opacity: 0, y: 10, scale: 0.96 }"
          :transition="{ duration: 0.26, ease: EASE }"
        >
          {{ toast }}
        </MotionDiv>
      </AnimatePresence>
    </div>
  </NConfigProvider>
</template>
