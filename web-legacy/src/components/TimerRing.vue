<script setup lang="ts">
import { computed } from 'vue'
import { motion } from 'motion-v'
import { useTimerStore } from '@/stores/timer'

const MotionDiv = motion.div
const MotionCircle = motion.circle

const timer = useTimerStore()

const SIZE = 300
const CENTER = 150
const RADIUS = 130
const STROKE = 9
const CIRC = 2 * Math.PI * RADIUS

const clamped = computed(() =>
  Math.min(1, Math.max(0, 1 - timer.remainingMs / timer.totalMs)),
)

const dashOffset = computed(() => CIRC * (1 - clamped.value))
const running = computed(() => timer.endAt !== null)

const showHead = computed(
  () => clamped.value > 0.004 && clamped.value < 0.999,
)

/** SVG 里 filter/gradient 的 id 必须全局唯一，这里用固定前缀即可（本页只渲染一个环） */
const GRAD_ID = 'ring-gradient'
const SHEEN_ID = 'ring-sheen'
const GLOW_ID = 'ring-glow-filter'
</script>

<template>
  <div class="ring-wrap">
    <!-- 呼吸光晕：只有运行时才起伏 -->
    <MotionDiv
      class="ring-glow"
      :animate="
        running
          ? { opacity: [0.42, 0.82, 0.42], scale: [1, 1.07, 1] }
          : { opacity: 0.4, scale: 1 }
      "
      :transition="
        running
          ? {
              duration: 4.2,
              repeat: Infinity,
              ease: 'easeInOut',
            }
          : { duration: 0.6 }
      "
    />

    <svg class="ring-svg" :viewBox="`0 0 ${SIZE} ${SIZE}`" aria-hidden="true">
      <defs>
        <linearGradient :id="GRAD_ID" x1="0%" y1="0%" x2="100%" y2="100%">
          <stop offset="0%" stop-color="var(--a1)" />
          <stop offset="55%" stop-color="var(--a2)" />
          <stop offset="100%" stop-color="var(--a3)" />
        </linearGradient>

        <linearGradient :id="SHEEN_ID" x1="0%" y1="0%" x2="100%" y2="0%">
          <stop offset="0%" stop-color="rgba(255,255,255,0)" />
          <stop offset="45%" stop-color="rgba(255,255,255,0.85)" />
          <stop offset="100%" stop-color="rgba(255,255,255,0)" />
        </linearGradient>

        <filter :id="GLOW_ID" x="-40%" y="-40%" width="180%" height="180%">
          <feGaussianBlur stdDeviation="7" result="blur" />
          <feMerge>
            <feMergeNode in="blur" />
            <feMergeNode in="SourceGraphic" />
          </feMerge>
        </filter>
      </defs>

      <!-- 轨道 -->
      <circle
        :cx="CENTER"
        :cy="CENTER"
        :r="RADIUS"
        fill="none"
        stroke="var(--track)"
        :stroke-width="STROKE"
      />

      <!-- 内圈细刻度 -->
      <circle
        :cx="CENTER"
        :cy="CENTER"
        :r="RADIUS - 22"
        fill="none"
        stroke="var(--border-strong)"
        stroke-width="1"
        stroke-dasharray="1 7"
        opacity="0.7"
      />

      <!-- 进度 -->
      <circle
        :cx="CENTER"
        :cy="CENTER"
        :r="RADIUS"
        fill="none"
        :stroke="`url(#${GRAD_ID})`"
        :stroke-width="STROKE"
        stroke-linecap="round"
        :stroke-dasharray="CIRC"
        :stroke-dashoffset="dashOffset"
        :filter="`url(#${GLOW_ID})`"
        style="transition: stroke-dashoffset 320ms linear"
      />

      <!-- 进度末端的高亮点 -->
      <circle
        v-if="showHead"
        :cx="CENTER + RADIUS * Math.cos(clamped * 2 * Math.PI - Math.PI / 2)"
        :cy="CENTER + RADIUS * Math.sin(clamped * 2 * Math.PI - Math.PI / 2)"
        :r="STROKE * 0.52"
        fill="#fff"
        opacity="0.95"
      />

      <!-- 运行时的流光带 -->
      <MotionCircle
        v-if="running"
        :cx="CENTER"
        :cy="CENTER"
        :r="RADIUS"
        fill="none"
        :stroke="`url(#${SHEEN_ID})`"
        :stroke-width="STROKE"
        stroke-linecap="round"
        :stroke-dasharray="`${CIRC * 0.13} ${CIRC * 0.87}`"
        :animate="{ strokeDashoffset: [0, -CIRC] }"
        :transition="{ duration: 3.4, repeat: Infinity, ease: 'linear' }"
        :style="{ opacity: 0.5, mixBlendMode: 'overlay' }"
      />
    </svg>

    <!-- 环心的内容由父组件注入，保证它和环处在同一个网格单元里 -->
    <slot />
  </div>
</template>
