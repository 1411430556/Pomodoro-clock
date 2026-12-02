<script setup lang="ts">
import { onMounted, onUnmounted, ref } from 'vue'
import { motion, useReducedMotion } from 'motion-v'
import { onFinish } from '@/stores/timer'

const MotionDiv = motion.div

const PARTICLES = 16
const LIFE = 1600
const START_R = 126

const reduce = useReducedMotion()
const burstKey = ref(0)
const visible = ref(false)

let hideTimer: ReturnType<typeof setTimeout> | undefined
let offFinish: (() => void) | undefined

function angleOf(i: number) {
  return (360 / PARTICLES) * i + ((i * 37) % 21) - 10
}

function distanceOf(i: number) {
  return 74 + (i % 5) * 22 + ((i * 13) % 19)
}

const particles = Array.from({ length: PARTICLES }, (_, i) => {
  const rad = (angleOf(i) * Math.PI) / 180
  const cos = Math.cos(rad)
  const sin = Math.sin(rad)
  const dist = distanceOf(i)
  return {
    i,
    x0: cos * START_R,
    y0: sin * START_R,
    x1: cos * (START_R + dist),
    y1: sin * (START_R + dist),
    tone: i % 3,
  }
})

const rings = [0, 1, 2]

onMounted(() => {
  offFinish = onFinish((info) => {
    if (!info.wasFocus || info.skipped) return
    if (reduce.value) return
    burstKey.value += 1
    visible.value = true
    if (hideTimer) clearTimeout(hideTimer)
    hideTimer = setTimeout(() => {
      visible.value = false
    }, LIFE)
  })
})

onUnmounted(() => {
  offFinish?.()
  if (hideTimer) clearTimeout(hideTimer)
})
</script>

<template>
  <div class="celebrate">
    <!--
      专注结束后页面已经切到休息模式，配色会跟着变绿/变黄。
      这里把 data-mode 钉死在 focus，保证庆祝色永远是专注紫。
    -->
    <div v-if="visible" :key="burstKey" class="celebrate__burst" data-mode="focus">
      <MotionDiv
        v-for="r in rings"
        :key="`ring-${r}`"
        class="celebrate__ring"
        :initial="{ scale: 0.86, opacity: 0.9 }"
        :animate="{ scale: 1.72, opacity: 0 }"
        :transition="{
          duration: 1.2,
          delay: r * 0.13,
          ease: [0.16, 1, 0.3, 1],
        }"
      />

      <MotionDiv
        v-for="p in particles"
        :key="`dot-${p.i}`"
        class="celebrate__dot"
        :data-tone="p.tone"
        :initial="{ x: p.x0, y: p.y0, scale: 0.4, opacity: 0 }"
        :animate="{
          x: p.x1,
          y: p.y1,
          scale: [0.4, 1, 0.1],
          opacity: [0, 0.95, 0],
        }"
        :transition="{
          duration: 1.05,
          delay: p.i * 0.02,
          ease: [0.16, 1, 0.3, 1],
        }"
      />
    </div>
  </div>
</template>
