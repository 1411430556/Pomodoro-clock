import { defineStore } from 'pinia'
import { ref, watch } from 'vue'
import type { Mode, Settings, Theme } from '../types'
import { loadState, saveState } from '../lib/storage'

export const DEFAULT_SETTINGS: Settings = {
  focusMinutes: 25,
  shortMinutes: 5,
  longMinutes: 15,
  longEvery: 4,
  autoStartBreak: true,
  autoStartFocus: false,
  soundOn: true,
  vibrateOn: true,
  notifyOn: false,
  theme: 'neon',
}

const KEY = 'tomato.settings.v1'
const VERSION = 1

export const useSettingsStore = defineStore('settings', () => {
  const stored = loadState<Settings>(KEY, VERSION)
  const initial = { ...DEFAULT_SETTINGS, ...(stored ?? {}) }

  const focusMinutes = ref(initial.focusMinutes)
  const shortMinutes = ref(initial.shortMinutes)
  const longMinutes = ref(initial.longMinutes)
  const longEvery = ref(initial.longEvery)
  const autoStartBreak = ref(initial.autoStartBreak)
  const autoStartFocus = ref(initial.autoStartFocus)
  const soundOn = ref(initial.soundOn)
  const vibrateOn = ref(initial.vibrateOn)
  const notifyOn = ref(initial.notifyOn)
  const theme = ref<Theme>(initial.theme)

  function snapshot(): Settings {
    return {
      focusMinutes: focusMinutes.value,
      shortMinutes: shortMinutes.value,
      longMinutes: longMinutes.value,
      longEvery: longEvery.value,
      autoStartBreak: autoStartBreak.value,
      autoStartFocus: autoStartFocus.value,
      soundOn: soundOn.value,
      vibrateOn: vibrateOn.value,
      notifyOn: notifyOn.value,
      theme: theme.value,
    }
  }

  /** 统一入口：写入后自动持久化 */
  function patch(partial: Partial<Settings>) {
    if (partial.focusMinutes !== undefined) focusMinutes.value = partial.focusMinutes
    if (partial.shortMinutes !== undefined) shortMinutes.value = partial.shortMinutes
    if (partial.longMinutes !== undefined) longMinutes.value = partial.longMinutes
    if (partial.longEvery !== undefined) longEvery.value = partial.longEvery
    if (partial.autoStartBreak !== undefined) autoStartBreak.value = partial.autoStartBreak
    if (partial.autoStartFocus !== undefined) autoStartFocus.value = partial.autoStartFocus
    if (partial.soundOn !== undefined) soundOn.value = partial.soundOn
    if (partial.vibrateOn !== undefined) vibrateOn.value = partial.vibrateOn
    if (partial.notifyOn !== undefined) notifyOn.value = partial.notifyOn
    if (partial.theme !== undefined) theme.value = partial.theme
  }

  function reset() {
    patch({ ...DEFAULT_SETTINGS })
  }

  function toggleTheme() {
    theme.value = theme.value === 'neon' ? 'morandi' : 'neon'
  }

  function minutesFor(mode: Mode): number {
    if (mode === 'focus') return focusMinutes.value
    if (mode === 'short') return shortMinutes.value
    return longMinutes.value
  }

  /** 把主题落到 <html>，同时更新地址栏颜色 */
  function applyTheme() {
    document.documentElement.dataset.theme = theme.value
    const meta = document.querySelector('meta[name="theme-color"]')
    if (meta) {
      meta.setAttribute('content', theme.value === 'neon' ? '#0a0a0f' : '#f6f1ea')
    }
  }

  watch(snapshot, (value) => saveState(KEY, VERSION, value), { deep: true, immediate: true })

  return {
    focusMinutes,
    shortMinutes,
    longMinutes,
    longEvery,
    autoStartBreak,
    autoStartFocus,
    soundOn,
    vibrateOn,
    notifyOn,
    theme,
    snapshot,
    patch,
    reset,
    toggleTheme,
    minutesFor,
    applyTheme,
  }
})
