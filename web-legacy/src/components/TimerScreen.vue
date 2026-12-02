<script setup lang="ts">
import { computed } from 'vue'
import { motion, AnimatePresence } from 'motion-v'
import TimerRing from './TimerRing.vue'
import RollingTime from './RollingTime.vue'
import ModeTabs from './ModeTabs.vue'
import Celebration from './Celebration.vue'
import AppIcon from './AppIcon.vue'
import { useTimerStore } from '@/stores/timer'
import { useSettingsStore } from '@/stores/settings'
import { useTasksStore } from '@/stores/tasks'
import { useStatsStore } from '@/stores/stats'
import { useUiStore } from '@/stores/ui'
import { MODE_META, dateKey } from '@/lib/time'

const MotionDiv = motion.div
const MotionButton = motion.button
const MotionSpan = motion.span

const timer = useTimerStore()
const settings = useSettingsStore()
const tasks = useTasksStore()
const stats = useStatsStore()
const ui = useUiStore()

const EASE = [0.22, 1, 0.36, 1] as const

const running = computed(() => timer.endAt !== null)

// 统一用记录里的 date 字段：统计页也是按它聚合的，两边口径必须一致
const todayCount = computed(() => {
  const key = dateKey(new Date())
  return stats.records.filter((r) => r.date === key).length
})

const activeTask = computed(() =>
  tasks.tasks.find((t) => t.id === timer.activeTaskId),
)

const cycleDone = computed(() => timer.completedFocus % settings.longEvery)
const cycleLeft = computed(() => settings.longEvery - cycleDone.value)

const metaText = computed(() =>
  timer.mode === 'focus'
    ? `再 ${cycleLeft.value} 个番茄后长休`
    : `长休每 ${settings.longEvery} 个番茄`,
)
</script>

<template>
  <section class="timer-screen">
    <header class="timer-top">
      <span class="pill" data-active="true">今日 {{ todayCount }}</span>

      <div class="flex items-center gap-2">
        <button
          type="button"
          class="icon-btn"
          aria-label="任务"
          @click="ui.setTab('tasks')"
        >
          <AppIcon name="list" :size="19" />
        </button>
        <button
          type="button"
          class="icon-btn"
          aria-label="设置"
          @click="ui.openSettings()"
        >
          <AppIcon name="settings" :size="19" />
        </button>
      </div>
    </header>

    <ModeTabs />

    <div class="ring-stage">
      <Celebration />

      <TimerRing>
        <div class="ring-center" :data-mode="timer.mode">
          <AnimatePresence mode="wait" :initial="false">
            <MotionSpan
              :key="timer.mode"
              class="ring-label"
              :initial="{ opacity: 0, y: 6 }"
              :animate="{ opacity: 1, y: 0 }"
              :exit="{ opacity: 0, y: -6 }"
              :transition="{ duration: 0.24, ease: EASE }"
            >
              {{ MODE_META[timer.mode].label }}
            </MotionSpan>
          </AnimatePresence>

          <RollingTime :ms="timer.remainingMs" />

          <AnimatePresence mode="wait" :initial="false">
            <MotionDiv
              v-if="activeTask"
              :key="activeTask.id"
              class="ring-task"
              :initial="{ opacity: 0, scale: 0.94 }"
              :animate="{ opacity: 1, scale: 1 }"
              :exit="{ opacity: 0, scale: 0.94 }"
              :transition="{ duration: 0.22, ease: EASE }"
            >
              {{ activeTask.title }}
            </MotionDiv>
          </AnimatePresence>
        </div>
      </TimerRing>
    </div>

    <div class="timer-controls">
      <MotionButton
        type="button"
        class="ctrl-secondary"
        aria-label="重置"
        :while-press="{ scale: 0.9 }"
        :transition="{ type: 'spring', stiffness: 500, damping: 28 }"
        @click="timer.reset()"
      >
        <AppIcon name="reset" :size="21" />
      </MotionButton>

      <MotionButton
        type="button"
        class="ctrl-primary"
        :aria-label="running ? '暂停' : '开始'"
        :while-press="{ scale: 0.94 }"
        :transition="{ type: 'spring', stiffness: 500, damping: 26 }"
        @click="timer.toggle()"
      >
        <AnimatePresence mode="wait" :initial="false">
          <MotionSpan
            :key="running ? 'pause' : 'play'"
            class="grid place-items-center"
            :initial="{ opacity: 0, scale: 0.7, rotate: -20 }"
            :animate="{ opacity: 1, scale: 1, rotate: 0 }"
            :exit="{ opacity: 0, scale: 0.7, rotate: 20 }"
            :transition="{ duration: 0.22, ease: EASE }"
          >
            <AppIcon
              :name="running ? 'pause' : 'play'"
              :size="30"
              :style="running ? undefined : { marginLeft: '3px' }"
            />
          </MotionSpan>
        </AnimatePresence>
      </MotionButton>

      <MotionButton
        type="button"
        class="ctrl-secondary"
        aria-label="跳过"
        :while-press="{ scale: 0.9 }"
        :transition="{ type: 'spring', stiffness: 500, damping: 28 }"
        @click="timer.skip()"
      >
        <AppIcon name="skip" :size="21" />
      </MotionButton>
    </div>

    <p class="timer-meta">
      <span>{{ MODE_META[timer.mode].hint }}</span>
      <span class="dot" />
      <span>{{ metaText }}</span>
    </p>
  </section>
</template>
