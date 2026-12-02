import { onUnmounted, watch } from 'vue'
import { useTimerStore } from '../stores/timer'

interface WakeLockSentinelLike {
  released: boolean
  release: () => Promise<void>
  addEventListener: (type: 'release', listener: () => void) => void
}

type WakeLockNavigator = Navigator & {
  wakeLock?: { request: (type: 'screen') => Promise<WakeLockSentinelLike> }
}

/**
 * 计时运行时尽量让屏幕保持常亮（Android Chrome / 部分桌面浏览器支持）。
 * 不支持的环境静默降级——计时本身仍按时间戳计算，不受影响。
 */
export function useWakeLock() {
  const timer = useTimerStore()
  let sentinel: WakeLockSentinelLike | null = null
  const nav = navigator as WakeLockNavigator

  const acquire = async () => {
    if (!nav.wakeLock) return
    if (timer.endAt === null || document.visibilityState !== 'visible') return
    if (sentinel && !sentinel.released) return
    try {
      const next = await nav.wakeLock.request('screen')
      sentinel = next
      next.addEventListener('release', () => {
        if (sentinel === next) sentinel = null
      })
    } catch {
      /* 电量低或系统拒绝，忽略 */
    }
  }

  const release = async () => {
    const current = sentinel
    sentinel = null
    if (current && !current.released) {
      try {
        await current.release()
      } catch {
        /* 忽略 */
      }
    }
  }

  void acquire()

  const stopWatch = watch(
    () => timer.endAt,
    (endAt) => {
      if (endAt !== null) void acquire()
      else void release()
    },
  )

  const onVisible = () => {
    if (document.visibilityState === 'visible') void acquire()
    else void release()
  }
  document.addEventListener('visibilitychange', onVisible)

  onUnmounted(() => {
    stopWatch()
    document.removeEventListener('visibilitychange', onVisible)
    void release()
  })
}
