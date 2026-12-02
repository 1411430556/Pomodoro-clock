<script setup lang="ts">
import { computed } from 'vue'
import { motion, AnimatePresence, useReducedMotion } from 'motion-v'
import { splitMs } from '@/lib/time'

const props = defineProps<{ ms: number }>()

const MotionSpan = motion.span
const reduce = useReducedMotion()

const parts = computed(() => splitMs(props.ms))

const groups = computed(() => [parts.value.mm, parts.value.ss])

const EASE = [0.22, 1, 0.36, 1] as const

const digitMotion = {
  initial: { y: '0.5em', opacity: 0, filter: 'blur(4px)' },
  animate: { y: 0, opacity: 1, filter: 'blur(0px)' },
  exit: { y: '-0.5em', opacity: 0, filter: 'blur(4px)' },
  transition: { duration: 0.3, ease: EASE },
}
</script>

<template>
  <div class="ring-time">
    <template v-if="reduce">
      <span>{{ groups[0] }}</span>
      <span class="colon">:</span>
      <span>{{ groups[1] }}</span>
    </template>

    <template v-else>
      <span class="digit-group">
        <span
          v-for="(ch, ci) in groups[0].split('')"
          :key="`m-${ci}`"
          class="digit"
        >
          <AnimatePresence :initial="false">
            <MotionSpan
              :key="ch"
              class="digit__face"
              :initial="digitMotion.initial"
              :animate="digitMotion.animate"
              :exit="digitMotion.exit"
              :transition="digitMotion.transition"
            >
              {{ ch }}
            </MotionSpan>
          </AnimatePresence>
        </span>
      </span>
      <span class="colon">:</span>
      <span class="digit-group">
        <span
          v-for="(ch, ci) in groups[1].split('')"
          :key="`s-${ci}`"
          class="digit"
        >
          <AnimatePresence :initial="false">
            <MotionSpan
              :key="ch"
              class="digit__face"
              :initial="digitMotion.initial"
              :animate="digitMotion.animate"
              :exit="digitMotion.exit"
              :transition="digitMotion.transition"
            >
              {{ ch }}
            </MotionSpan>
          </AnimatePresence>
        </span>
      </span>
    </template>
  </div>
</template>
