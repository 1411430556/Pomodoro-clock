import { onUnmounted, watch } from 'vue'
import { useTimerStore } from '../stores/timer'

/**
 * 用 rAF 驱动渲染：运行中每帧同步剩余时间，并在到点时触发 finish。
 * 页面隐藏时浏览器会暂停 rAF，回到前台后立刻按时间戳重算，不会跑偏。
 */
export function useTicker() {
  const timer = useTimerStore()
  let rafId: number | null = null
  let lastSecond = -1

  const loop = () => {
    if (timer.endAt !== null) {
      if (timer.sync()) timer.finish()
    }
    rafId = requestAnimationFrame(loop)
  }

  const onVisible = () => {
    if (document.visibilityState !== 'visible') return
    if (timer.endAt !== null && timer.sync()) timer.finish()
  }

  rafId = requestAnimationFrame(loop)
  document.addEventListener('visibilitychange', onVisible)

  // 秒数变化时更新文档标题，方便切到别的 App 前扫一眼
  const stopTitle = watch(
    () => [timer.remainingMs, timer.endAt] as const,
    ([remainingMs, endAt]) => {
      const seconds = Math.max(0, Math.ceil(remainingMs / 1000))
      if (seconds === lastSecond) return
      lastSecond = seconds
      const mm = String(Math.floor(seconds / 60)).padStart(2, '0')
      const ss = String(seconds % 60).padStart(2, '0')
      document.title = endAt !== null ? `${mm}:${ss} · 番茄钟` : '番茄钟 · Focus'
    },
    { immediate: true },
  )

  onUnmounted(() => {
    if (rafId !== null) cancelAnimationFrame(rafId)
    document.removeEventListener('visibilitychange', onVisible)
    stopTitle()
  })
}
