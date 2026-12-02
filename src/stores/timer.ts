import { defineStore } from 'pinia'
import { ref, watch } from 'vue'
import type { Mode } from '../types'
import { loadState, saveState } from '../lib/storage'
import { useSettingsStore } from './settings'
import { useStatsStore } from './stats'
import { useTasksStore } from './tasks'

const KEY = 'tomato.timer.v1'
const VERSION = 1

export interface FinishInfo {
  /** 刚刚结束的阶段 */
  finished: Mode
  /** 即将进入的阶段 */
  next: Mode
  /** 结束阶段的实际时长（分钟） */
  minutes: number
  /** 本次是否为专注阶段 */
  wasFocus: boolean
  /** 用户主动跳过，而非自然走完 */
  skipped: boolean
}

type FinishHandler = (info: FinishInfo) => void
const finishHandlers = new Set<FinishHandler>()

/** 订阅阶段结束事件；返回取消订阅函数 */
export function onFinish(handler: FinishHandler): () => void {
  finishHandlers.add(handler)
  return () => {
    finishHandlers.delete(handler)
  }
}

/** 上次把剩余时间写进 store 的时刻，用于给 sync 做节流 */
let lastSyncAt = 0
/** 两次写入的最小间隔：10 次/秒足够让进度环看起来连续，又不会每帧重渲染 */
const SYNC_INTERVAL = 100

interface Persisted {
  mode: Mode
  totalMs: number
  remainingMs: number
  endAt: number | null
  completedFocus: number
  activeTaskId: string | null
}

export const useTimerStore = defineStore('timer', () => {
  const settings = useSettingsStore()

  const stored = loadState<Persisted>(KEY, VERSION)

  const mode = ref<Mode>(stored?.mode ?? 'focus')
  const totalMs = ref(stored?.totalMs ?? settings.minutesFor(mode.value) * 60_000)
  const remainingMs = ref(stored?.remainingMs ?? totalMs.value)
  const endAt = ref<number | null>(stored?.endAt ?? null)
  const completedFocus = ref(stored?.completedFocus ?? 0)
  const activeTaskId = ref<string | null>(stored?.activeTaskId ?? null)

  // 冷启动时按真实时间补算，避免关闭页面期间「偷时间」
  if (endAt.value !== null) {
    const left = endAt.value - Date.now()
    remainingMs.value = left <= 0 ? 0 : left
  }

  function durationOf(target: Mode): number {
    return settings.minutesFor(target) * 60_000
  }

  function nextModeAfter(finished: Mode, focusCount: number): Mode {
    if (finished !== 'focus') return 'focus'
    return focusCount % settings.longEvery === 0 ? 'long' : 'short'
  }

  function start() {
    if (endAt.value !== null) return
    const remaining = remainingMs.value > 0 ? remainingMs.value : totalMs.value
    lastSyncAt = 0
    remainingMs.value = remaining
    endAt.value = Date.now() + remaining
  }

  function pause() {
    if (endAt.value === null) return
    remainingMs.value = Math.max(0, endAt.value - Date.now())
    endAt.value = null
  }

  function toggle() {
    if (endAt.value === null) start()
    else pause()
  }

  function reset() {
    const total = durationOf(mode.value)
    lastSyncAt = 0
    totalMs.value = total
    remainingMs.value = total
    endAt.value = null
  }

  function switchMode(next: Mode) {
    const total = durationOf(next)
    lastSyncAt = 0
    mode.value = next
    totalMs.value = total
    remainingMs.value = total
    endAt.value = null
  }

  function skip() {
    const total = durationOf(mode.value)
    lastSyncAt = 0
    totalMs.value = total
    remainingMs.value = total
    endAt.value = null
    finish(true)
  }

  function setActiveTask(id: string | null) {
    activeTaskId.value = id
  }

  /** 按真实时间同步剩余时长；返回是否刚好结束 */
  function sync(): boolean {
    if (endAt.value === null) return false
    const remaining = endAt.value - Date.now()
    if (remaining <= 0) {
      lastSyncAt = 0
      remainingMs.value = 0
      return true
    }
    // 节流：每帧写会让整个计时页 60 次/秒重渲染，手机上既掉帧又费电。
    // 100ms 一次（10fps）配合进度环 320ms 的 CSS 过渡，肉眼看不出差别。
    const now = Date.now()
    if (now - lastSyncAt < SYNC_INTERVAL) return false
    lastSyncAt = now
    remainingMs.value = remaining
    return false
  }

  /**
   * 结束时推进到下一阶段。
   * skipped 表示用户点了「跳过」：不记统计、不算完成、不放庆祝，
   * 跳过专注时固定进短休息（否则 focusCount 没加会命中 % longEvery === 0 错误进长休）。
   */
  function finish(skipped = false) {
    const finished = mode.value
    const minutes = Math.round(totalMs.value / 60_000)
    const wasFocus = finished === 'focus'
    const counts = wasFocus && !skipped

    let focusCount = completedFocus.value
    if (counts) {
      focusCount += 1
      useStatsStore().push({
        at: Date.now(),
        mode: finished,
        taskId: activeTaskId.value,
        minutes,
      })
      if (activeTaskId.value) {
        const tasks = useTasksStore()
        const task = tasks.tasks.find((t) => t.id === activeTaskId.value)
        if (task && !task.completed) tasks.bump(activeTaskId.value)
      }
    }

    const next = skipped && wasFocus ? 'short' : nextModeAfter(finished, focusCount)
    const total = durationOf(next)
    const autoStart = wasFocus ? settings.autoStartBreak : settings.autoStartFocus

    lastSyncAt = 0
    mode.value = next
    totalMs.value = total
    remainingMs.value = total
    endAt.value = autoStart ? Date.now() + total : null
    completedFocus.value = focusCount

    const info: FinishInfo = { finished, next, minutes, wasFocus, skipped }
    finishHandlers.forEach((handler) => handler(info))
  }

  /** 设置变更后同步「未开始」阶段的时长 */
  function refreshDuration() {
    if (endAt.value !== null) return
    // 只有「未开始」（剩余等于总时长）或已归零时才跟随设置变化
    if (remainingMs.value === totalMs.value || remainingMs.value === 0) {
      const total = durationOf(mode.value)
      lastSyncAt = 0
      totalMs.value = total
      remainingMs.value = total
    }
  }

  watch(
    [mode, totalMs, remainingMs, endAt, completedFocus, activeTaskId],
    () => {
      saveState(KEY, VERSION, {
        mode: mode.value,
        totalMs: totalMs.value,
        remainingMs: remainingMs.value,
        endAt: endAt.value,
        completedFocus: completedFocus.value,
        activeTaskId: activeTaskId.value,
      } satisfies Persisted)
    },
    { immediate: true },
  )

  return {
    mode,
    totalMs,
    remainingMs,
    endAt,
    completedFocus,
    activeTaskId,
    start,
    pause,
    toggle,
    reset,
    switchMode,
    skip,
    setActiveTask,
    sync,
    finish,
    refreshDuration,
  }
})
