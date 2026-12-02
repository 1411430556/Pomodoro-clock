<script setup lang="ts">
import { computed } from 'vue'

export type IconName =
  | 'play'
  | 'pause'
  | 'reset'
  | 'skip'
  | 'settings'
  | 'timer'
  | 'list'
  | 'chart'
  | 'plus'
  | 'check'
  | 'trash'
  | 'target'
  | 'close'
  | 'minus'
  | 'tomato'
  | 'spark'
  | 'bell'

const props = withDefaults(
  defineProps<{
    name: IconName
    /** 传数字按 px 处理，也可以传任意 CSS 长度 */
    size?: number | string
    /** 线条粗细，默认 1.8 */
    strokeWidth?: number
  }>(),
  { size: 20, strokeWidth: 1.8 },
)

interface IconDef {
  body: string
  /** 番茄这类实心图标用 fill 而不是 stroke */
  solid?: boolean
  strokeWidth?: number
}

/**
 * 图标全部是 24×24 视口的手写路径。
 * 这里用 v-html 注入的是本文件的常量字符串，不涉及任何外部输入。
 */
const ICONS: Record<IconName, IconDef> = {
  play: {
    solid: true,
    body: '<path d="M8.5 5.6v12.8a1 1 0 0 0 1.53.85l10.1-6.4a1 1 0 0 0 0-1.7L10.03 4.75a1 1 0 0 0-1.53.85Z" fill="currentColor" stroke="none"/>',
  },
  pause: {
    solid: true,
    body: '<rect x="7" y="5" width="3.6" height="14" rx="1.6" fill="currentColor" stroke="none"/><rect x="13.4" y="5" width="3.6" height="14" rx="1.6" fill="currentColor" stroke="none"/>',
  },
  reset: {
    body: '<path d="M3.5 12a8.5 8.5 0 1 0 2.6-6.1"/><path d="M3.2 4.6v4.6h4.6"/>',
  },
  skip: {
    body: '<path d="M5 6.4v11.2a.9.9 0 0 0 1.38.76l8.4-5.6a.9.9 0 0 0 0-1.52l-8.4-5.6A.9.9 0 0 0 5 6.4Z" fill="currentColor" stroke="none"/><path d="M18.6 5.4v13.2"/>',
  },
  settings: {
    body: '<circle cx="12" cy="12" r="3.1"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06A1.65 1.65 0 0 0 9 4.6a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1Z"/>',
  },
  timer: {
    body: '<circle cx="12" cy="13.4" r="7.6"/><path d="M12 10.2v3.4l2.2 1.6"/><path d="M9.4 2.8h5.2"/><path d="M12 2.8v2.6"/>',
  },
  list: {
    body: '<path d="M9 6.5h11"/><path d="M9 12h11"/><path d="M9 17.5h11"/><circle cx="4.6" cy="6.5" r="1.3" fill="currentColor" stroke="none"/><circle cx="4.6" cy="12" r="1.3" fill="currentColor" stroke="none"/><circle cx="4.6" cy="17.5" r="1.3" fill="currentColor" stroke="none"/>',
  },
  chart: {
    body: '<path d="M4 20V10.5"/><path d="M10 20V4.5"/><path d="M16 20v-6.5"/><path d="M21.5 20H2.5"/>',
  },
  plus: {
    strokeWidth: 2.2,
    body: '<path d="M12 5.5v13"/><path d="M5.5 12h13"/>',
  },
  check: {
    strokeWidth: 2.6,
    body: '<path d="M4.5 12.5 9.5 17.5 19.5 7"/>',
  },
  trash: {
    body: '<path d="M4 6.6h16"/><path d="M9.4 6.6V4.8a1.2 1.2 0 0 1 1.2-1.2h2.8a1.2 1.2 0 0 1 1.2 1.2v1.8"/><path d="M6.4 6.6 7.3 19a1.4 1.4 0 0 0 1.4 1.3h6.6a1.4 1.4 0 0 0 1.4-1.3l.9-12.4"/>',
  },
  target: {
    body: '<circle cx="12" cy="12" r="8.2"/><circle cx="12" cy="12" r="3.6"/><circle cx="12" cy="12" r="0.9" fill="currentColor" stroke="none"/>',
  },
  close: {
    strokeWidth: 2,
    body: '<path d="M6 6l12 12"/><path d="M18 6L6 18"/>',
  },
  minus: {
    strokeWidth: 2.2,
    body: '<path d="M5.5 12h13"/>',
  },
  tomato: {
    solid: true,
    body: '<circle cx="12" cy="14" r="7.4" fill="currentColor" opacity="0.9"/><path d="M12 7.2 9.4 4.6M12 7.2l2.6-2.6M12 7.2V3.6M12 7.2 7.8 6.2M12 7.2l4.2-1" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" fill="none" opacity="0.75"/>',
  },
  spark: {
    body: '<path d="M12 3.2l1.9 5.1 5.1 1.9-5.1 1.9L12 17.2l-1.9-5.1L5 10.2l5.1-1.9Z"/><path d="M18.4 16.2l.8 2.1 2.1.8-2.1.8-.8 2.1-.8-2.1-2.1-.8 2.1-.8Z"/>',
  },
  bell: {
    body: '<path d="M18 8.6a6 6 0 1 0-12 0c0 5.2-1.6 6.6-1.6 6.6h15.2S18 13.8 18 8.6Z"/><path d="M13.7 19a2 2 0 0 1-3.4 0"/>',
  },
}

const def = computed(() => ICONS[props.name])

const dimension = computed(() =>
  typeof props.size === 'number' ? `${props.size}px` : props.size,
)

const width = computed(() => (def.value.strokeWidth ?? props.strokeWidth))
</script>

<template>
  <svg
    viewBox="0 0 24 24"
    :style="{ width: dimension, height: dimension }"
    fill="none"
    stroke="currentColor"
    :stroke-width="width"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
    focusable="false"
    v-html="def.body"
  />
</template>
