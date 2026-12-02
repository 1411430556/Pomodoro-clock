<script setup lang="ts">
import { motion } from 'motion-v'
import AppIcon from './AppIcon.vue'
import { useUiStore } from '@/stores/ui'
import { vibrate, playTick } from '@/lib/audio'

const MotionSpan = motion.span

const ui = useUiStore()

const ITEMS = [
  { key: 'timer' as const, label: '计时', icon: 'timer' as const },
  { key: 'tasks' as const, label: '任务', icon: 'list' as const },
  { key: 'stats' as const, label: '统计', icon: 'chart' as const },
]

const SPRING = { type: 'spring', stiffness: 460, damping: 26 } as const

function select(key: 'timer' | 'tasks' | 'stats') {
  if (ui.tab === key) return
  vibrate(6)
  playTick()
  ui.setTab(key)
}
</script>

<template>
  <nav class="bottom-nav" aria-label="主导航">
    <div class="bottom-nav__inner">
      <button
        v-for="item in ITEMS"
        :key="item.key"
        type="button"
        class="bottom-nav__btn"
        :data-active="ui.tab === item.key"
        :aria-current="ui.tab === item.key ? 'page' : undefined"
        @click="select(item.key)"
      >
        <MotionSpan
          v-if="ui.tab === item.key"
          class="bottom-nav__glow absolute inset-0 -z-10 rounded-[16px]"
          layout-id="nav-glow"
          :transition="SPRING"
        />
        <MotionSpan
          class="relative grid place-items-center"
          :animate="{ y: ui.tab === item.key ? -1 : 0, scale: ui.tab === item.key ? 1.06 : 1 }"
          :transition="SPRING"
        >
          <AppIcon :name="item.icon" :size="21" />
        </MotionSpan>
        <span>{{ item.label }}</span>
      </button>
    </div>
  </nav>
</template>
