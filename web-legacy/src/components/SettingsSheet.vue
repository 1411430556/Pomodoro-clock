<script setup lang="ts">
import { computed, ref } from 'vue'
import { motion, AnimatePresence } from 'motion-v'
import { NInputNumber, NSwitch } from 'naive-ui'
import AppIcon from './AppIcon.vue'
import { useSettingsStore } from '@/stores/settings'
import { useStatsStore } from '@/stores/stats'
import { useUiStore } from '@/stores/ui'
import { vibrate, playTick } from '@/lib/audio'
import { useAlerts } from '@/composables/useAlerts'

const MotionDiv = motion.div

const settings = useSettingsStore()
const stats = useStatsStore()
const ui = useUiStore()
const alerts = useAlerts()

/** 四个时长项的取值边界，交给 NInputNumber 约束 */
const RANGES = {
  focusMinutes: { min: 1, max: 90, step: 1 },
  shortMinutes: { min: 1, max: 30, step: 1 },
  longMinutes: { min: 5, max: 60, step: 5 },
  longEvery: { min: 2, max: 8, step: 1 },
} as const

const confirmClear = ref(false)

const notifyHint = computed(() => {
  switch (alerts.permission.value) {
    case 'unsupported':
      return '当前浏览器不支持通知'
    case 'denied':
      return '通知权限已被拒绝，请在浏览器设置里开启'
    case 'granted':
      return '专注结束时会弹出系统通知'
    default:
      return '开启后会请求通知权限'
  }
})

function patch(partial: Parameters<typeof settings.patch>[0]) {
  vibrate(5)
  if (!('soundOn' in partial)) playTick()
  settings.patch(partial)
}

function step(key: keyof typeof RANGES, value: number | null) {
  if (value === null) return
  const { min, max } = RANGES[key]
  const next = Math.min(max, Math.max(min, value))
  patch({ [key]: next } as never)
}

async function toggleNotify(on: boolean) {
  if (!on) {
    patch({ notifyOn: false })
    return
  }
  const result = await alerts.requestPermission()
  if (result === 'granted') {
    patch({ notifyOn: true })
  } else {
    vibrate([20, 60, 20])
  }
}

function clearStats() {
  if (!confirmClear.value) {
    confirmClear.value = true
    vibrate(12)
    return
  }
  stats.clear()
  confirmClear.value = false
  vibrate([20, 50, 20])
}

function resetAll() {
  settings.reset()
  vibrate(10)
}

function onDragEnd(_e: unknown, info: { offset: { y: number }; velocity: { y: number } }) {
  if (info.offset.y > 110 || info.velocity.y > 620) ui.closeSettings()
}
</script>

<template>
  <AnimatePresence>
    <template v-if="ui.settingsOpen">
      <MotionDiv
        key="backdrop"
        class="sheet-backdrop"
        :initial="{ opacity: 0 }"
        :animate="{ opacity: 1 }"
        :exit="{ opacity: 0 }"
        :transition="{ duration: 0.22 }"
        @click="ui.closeSettings()"
      />

      <MotionDiv
        key="sheet"
        class="sheet"
        :initial="{ y: '100%' }"
        :animate="{ y: 0 }"
        :exit="{ y: '100%' }"
        :transition="{ type: 'spring', stiffness: 340, damping: 34 }"
        drag="y"
        :drag-constraints="{ top: 0, bottom: 0 }"
        :drag-elastic="{ top: 0, bottom: 0.42 }"
        @drag-end="onDragEnd"
      >
        <div class="sheet__handle" />

        <header class="sheet__head">
          <h2>设置</h2>
          <button type="button" class="icon-btn" aria-label="关闭" @click="ui.closeSettings()">
            <AppIcon name="close" :size="18" />
          </button>
        </header>

        <div class="sheet__body scroll-y">
          <div class="setting-group">
            <p class="setting-group__title">时长</p>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>专注</b>
                <small>一个番茄有多长</small>
              </div>
              <NInputNumber
                :value="settings.focusMinutes"
                size="small"
                class="setting-num"
                :min="RANGES.focusMinutes.min"
                :max="RANGES.focusMinutes.max"
                :step="RANGES.focusMinutes.step"
                :show-button="true"
                @update:value="step('focusMinutes', $event)"
              >
                <template #suffix>分</template>
              </NInputNumber>
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>短休息</b>
                <small>番茄之间的喘息</small>
              </div>
              <NInputNumber
                :value="settings.shortMinutes"
                size="small"
                class="setting-num"
                :min="RANGES.shortMinutes.min"
                :max="RANGES.shortMinutes.max"
                :step="RANGES.shortMinutes.step"
                :show-button="true"
                @update:value="step('shortMinutes', $event)"
              >
                <template #suffix>分</template>
              </NInputNumber>
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>长休息</b>
                <small>完成一组后的放松</small>
              </div>
              <NInputNumber
                :value="settings.longMinutes"
                size="small"
                class="setting-num"
                :min="RANGES.longMinutes.min"
                :max="RANGES.longMinutes.max"
                :step="RANGES.longMinutes.step"
                :show-button="true"
                @update:value="step('longMinutes', $event)"
              >
                <template #suffix>分</template>
              </NInputNumber>
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>长休间隔</b>
                <small>每几个番茄进入长休息</small>
              </div>
              <NInputNumber
                :value="settings.longEvery"
                size="small"
                class="setting-num"
                :min="RANGES.longEvery.min"
                :max="RANGES.longEvery.max"
                :step="RANGES.longEvery.step"
                :show-button="true"
                @update:value="step('longEvery', $event)"
              >
                <template #suffix>个</template>
              </NInputNumber>
            </div>
          </div>

          <div class="setting-group">
            <p class="setting-group__title">自动化</p>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>自动开始休息</b>
                <small>专注结束后直接进入休息</small>
              </div>
              <NSwitch
                :value="settings.autoStartBreak"
                @update:value="patch({ autoStartBreak: $event })"
              />
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>自动开始专注</b>
                <small>休息结束后直接进入专注</small>
              </div>
              <NSwitch
                :value="settings.autoStartFocus"
                @update:value="patch({ autoStartFocus: $event })"
              />
            </div>
          </div>

          <div class="setting-group">
            <p class="setting-group__title">提醒</p>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>提示音</b>
                <small>阶段结束时播放柔和音效</small>
              </div>
              <NSwitch :value="settings.soundOn" @update:value="patch({ soundOn: $event })" />
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>震动</b>
                <small>结束时轻震一下</small>
              </div>
              <NSwitch
                :value="settings.vibrateOn"
                @update:value="patch({ vibrateOn: $event })"
              />
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>系统通知</b>
                <small>{{ notifyHint }}</small>
              </div>
              <NSwitch :value="settings.notifyOn" @update:value="toggleNotify($event)" />
            </div>
          </div>

          <div class="setting-group">
            <p class="setting-group__title">外观</p>

            <div class="theme-picker">
              <button
                v-for="option in [
                  { key: 'neon' as const, title: '深色霓虹', desc: '渐变光晕 · 夜间', swatch: ['#6d5efc', '#22d3ee', '#ff5f9e'] },
                  { key: 'morandi' as const, title: '莫兰迪奶油', desc: '柔和低饱和 · 白天', swatch: ['#8d9bb5', '#a8b5a2', '#c9a0a8'] },
                ]"
                :key="option.key"
                type="button"
                class="theme-option"
                :class="`theme-option--${option.key}`"
                :data-active="settings.theme === option.key"
                @click="patch({ theme: option.key })"
              >
                <span class="theme-option__swatch">
                  <i
                    v-for="color in option.swatch"
                    :key="color"
                    :style="{ background: color }"
                  />
                </span>
                <span class="theme-option__text">
                  <b>{{ option.title }}</b>
                  <small>{{ option.desc }}</small>
                </span>
              </button>
            </div>
          </div>

          <div class="setting-group">
            <p class="setting-group__title">数据</p>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>清除统计</b>
                <small>只删除记录，任务保留</small>
              </div>
              <button
                type="button"
                class="rounded-[11px] px-3 py-2 text-[12.5px] font-semibold"
                :style="{
                  background: confirmClear ? 'rgba(255,107,107,0.14)' : 'var(--surface-2)',
                  color: confirmClear ? '#ff6b6b' : 'var(--text-dim)',
                }"
                @click="clearStats"
              >
                {{ confirmClear ? '再点一次确认' : '清除' }}
              </button>
            </div>

            <div class="setting-row">
              <div class="setting-row__label">
                <b>恢复默认</b>
                <small>时长、提醒和外观全部回到初始值</small>
              </div>
              <button
                type="button"
                class="rounded-[11px] px-3 py-2 text-[12.5px] font-semibold text-[var(--text-dim)]"
                style="background: var(--surface-2)"
                @click="resetAll"
              >
                重置
              </button>
            </div>
          </div>

          <p class="sheet__foot">
            数据保存在本机浏览器，不会上传<br />
            番茄钟 · v1.0
          </p>
        </div>
      </MotionDiv>
    </template>
  </AnimatePresence>
</template>
