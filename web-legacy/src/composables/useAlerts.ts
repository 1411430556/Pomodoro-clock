import { computed, onMounted, onUnmounted, ref } from 'vue'
import { onFinish } from '../stores/timer'
import { useSettingsStore } from '../stores/settings'
import { playChime, unlockAudio, vibrate } from '../lib/audio'
import { MODE_META } from '../lib/time'

export type NotifyPermission = 'unsupported' | 'default' | 'granted' | 'denied'

function currentPermission(): NotifyPermission {
  if (typeof Notification === 'undefined') return 'unsupported'
  return Notification.permission as NotifyPermission
}

/**
 * 负责阶段完成时的提醒：音效、震动、系统通知。
 * 通知权限必须在用户手势里申请（iOS 还要求先「添加到主屏幕」）。
 *
 * 这个 composable 会被 App.vue 和 SettingsSheet.vue 各调用一次，
 * 所以副作用（onFinish 订阅、音频解锁监听）必须收成模块级单例，
 * 否则完成时会响两遍提示音、震两下。
 */
let bound = false
/** 绑定的归属者：只有真正注册订阅的那个实例才负责解绑 */
let owner: object | null = null
let off: (() => void) | null = null
const permission = ref<NotifyPermission>(currentPermission())

export function useAlerts() {
  const settings = useSettingsStore()
  const self = {}

  onMounted(() => {
    if (bound) return
    bound = true
    owner = self

    // 首次用户手势时解锁音频
    const unlock = () => unlockAudio()
    window.addEventListener('pointerdown', unlock, { once: true })
    window.addEventListener('touchstart', unlock, { once: true })

    off = onFinish((info) => {
      const nextLabel = MODE_META[info.next].label

      // 跳过的轮次没有真正走完，不该有完成反馈
      if (info.skipped) return

      if (settings.soundOn) playChime(info.wasFocus)

      if (settings.vibrateOn) {
        vibrate(info.wasFocus ? [40, 90, 40, 90, 120] : [30, 60, 30])
      }

      if (
        settings.notifyOn &&
        typeof Notification !== 'undefined' &&
        Notification.permission === 'granted' &&
        document.visibilityState !== 'visible'
      ) {
        try {
          new Notification(info.wasFocus ? '专注完成 🍅' : '休息结束', {
            body: info.wasFocus
              ? `该${nextLabel}了，${info.minutes} 分钟已记录`
              : '回来继续专注吧',
            tag: 'tomato-phase',
            icon: '/icons/icon-192.png',
            badge: '/icons/icon-192.png',
            silent: true,
          })
        } catch {
          /* 某些浏览器在无 SW 时禁止构造通知 */
        }
      }
    })
  })

  onUnmounted(() => {
    // 只有当初注册订阅的那个实例才解绑，避免设置面板卸载时把全局提醒也带走
    if (owner !== self) return
    off?.()
    off = null
    bound = false
    owner = null
  })

  const canRequest = computed(
    () => permission.value !== 'unsupported' && permission.value !== 'granted',
  )

  const requestPermission = async (): Promise<NotifyPermission> => {
    if (typeof Notification === 'undefined') {
      permission.value = 'unsupported'
      return 'unsupported'
    }
    if (Notification.permission === 'granted') {
      permission.value = 'granted'
      return 'granted'
    }
    try {
      const result = (await Notification.requestPermission()) as NotifyPermission
      permission.value = result
      return result
    } catch {
      permission.value = 'denied'
      return 'denied'
    }
  }

  return { permission, canRequest, requestPermission }
}
