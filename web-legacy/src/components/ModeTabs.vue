<script setup lang="ts">
import { motion } from 'motion-v'
import { useTimerStore } from '@/stores/timer'
import { MODE_META } from '@/lib/time'
import type { Mode } from '@/types'

const MotionSpan = motion.span
const timer = useTimerStore()

const ORDER: Mode[] = ['focus', 'short', 'long']

const SPRING = { type: 'spring', stiffness: 420, damping: 34 } as const
</script>

<template>
  <div class="timer-modes" role="tablist" aria-label="计时模式">
    <button
      v-for="m in ORDER"
      :key="m"
      type="button"
      role="tab"
      :aria-selected="timer.mode === m"
      class="relative rounded-full px-4 py-[7px] text-[13px] font-semibold transition-colors duration-200"
      :class="
        timer.mode === m
          ? 'text-[var(--text)]'
          : 'text-[var(--text-dim)] hover:text-[var(--text)]'
      "
      @click="timer.switchMode(m)"
    >
      <MotionSpan
        v-if="timer.mode === m"
        class="absolute inset-0 -z-10 rounded-full bg-[var(--surface-3)]"
        layout-id="mode-pill"
        :transition="SPRING"
      />
      {{ MODE_META[m].short }}
    </button>
  </div>
</template>
