<script setup lang="ts">
import { computed, ref } from 'vue'
import { motion, AnimatePresence } from 'motion-v'
import { NInput } from 'naive-ui'
import AppIcon from './AppIcon.vue'
import { useTasksStore } from '@/stores/tasks'
import { useTimerStore } from '@/stores/timer'
import { useUiStore } from '@/stores/ui'
import { vibrate } from '@/lib/audio'
import type { Task } from '@/types'

const MotionDiv = motion.div

const tasks = useTasksStore()
const timer = useTimerStore()
const ui = useUiStore()

const draft = ref('')
const inputRef = ref<InstanceType<typeof NInput> | null>(null)

const EASE = [0.22, 1, 0.36, 1] as const

const pending = computed(() => tasks.tasks.filter((t) => !t.completed))
const done = computed(() => tasks.tasks.filter((t) => t.completed))

function submit() {
  const title = draft.value.trim()
  if (!title) return
  const id = tasks.add(title, 4)
  timer.setActiveTask(id)
  draft.value = ''
  vibrate(10)
  inputRef.value?.focus()
}

function handlePick(task: Task) {
  timer.setActiveTask(timer.activeTaskId === task.id ? null : task.id)
  vibrate(5)
}

function handleToggleDone(task: Task) {
  tasks.toggleDone(task.id)
  if (!task.completed && timer.activeTaskId === task.id) {
    timer.setActiveTask(null)
  }
  vibrate(5)
}
</script>

<template>
  <section class="flex min-h-0 flex-1 flex-col">
    <header class="page-head">
      <div>
        <h1>任务</h1>
        <p class="sub">选一个，专注时它会一直显示</p>
      </div>
      <span class="pill">{{ pending.length }} 个待办</span>
    </header>

    <form class="task-input" @submit.prevent="submit">
      <NInput
        ref="inputRef"
        v-model:value="draft"
        class="task-input__field"
        placeholder="要专注做什么？"
        :maxlength="80"
        :bordered="false"
        :input-props="{ enterkeyhint: 'done', autocomplete: 'off' }"
        @keyup.enter="submit"
      />
      <button type="submit" :disabled="!draft.trim()" aria-label="添加任务">
        <AppIcon name="plus" :size="20" />
      </button>
    </form>

    <div class="task-list scroll-y">
      <AnimatePresence :initial="false">
        <MotionDiv
          v-for="task in pending"
          :key="task.id"
          class="task-item"
          layout
          :data-active="timer.activeTaskId === task.id"
          :initial="{ opacity: 0, y: -8, scale: 0.98 }"
          :animate="{ opacity: 1, y: 0, scale: 1 }"
          :exit="{ opacity: 0, x: -30, height: 0, marginBottom: -10 }"
          :transition="{ duration: 0.26, ease: EASE }"
        >
          <button
            type="button"
            class="task-check"
            aria-label="完成"
            @click="handleToggleDone(task)"
          >
            <AppIcon name="check" :size="14" />
          </button>

          <div class="min-w-0 flex-1" @click="handlePick(task)">
            <p class="task-item__title">{{ task.title }}</p>
            <p class="task-item__meta">
              <span class="task-tomato">
                <AppIcon name="tomato" :size="11" />
                <span>{{ task.done }} / {{ task.estimate }}</span>
              </span>
              <span v-if="timer.activeTaskId === task.id" class="text-[var(--accent)]">
                正在专注
              </span>
            </p>
          </div>

          <div class="task-actions">
            <button
              type="button"
              aria-label="设为当前"
              @click="handlePick(task)"
            >
              <AppIcon name="target" :size="16" />
            </button>
            <button type="button" aria-label="删除" @click="tasks.remove(task.id)">
              <AppIcon name="trash" :size="16" />
            </button>
          </div>
        </MotionDiv>
      </AnimatePresence>

      <div v-if="!pending.length && !done.length" class="empty">
        <AppIcon name="target" :size="46" />
        <p>还没有任务</p>
        <p class="text-[var(--text-faint)]">添加一个，番茄会记在它头上</p>
        <button type="button" class="pill mt-1" @click="ui.setTab('timer')">
          回到计时
        </button>
      </div>

      <template v-if="done.length">
        <p class="mt-4 text-[11px] font-bold uppercase tracking-[0.12em] text-[var(--text-faint)]">
          已完成
        </p>
        <AnimatePresence :initial="false">
          <MotionDiv
            v-for="task in done"
            :key="task.id"
            class="task-item"
            layout
            :data-completed="true"
            :initial="{ opacity: 0 }"
            :animate="{ opacity: 1 }"
            :exit="{ opacity: 0, x: -24, height: 0 }"
            :transition="{ duration: 0.26, ease: EASE }"
          >
            <button
              type="button"
              class="task-check"
              data-checked="true"
              aria-label="取消完成"
              @click="handleToggleDone(task)"
            >
              <AppIcon name="check" :size="14" />
            </button>
            <div class="min-w-0 flex-1">
              <p class="task-item__title">{{ task.title }}</p>
              <p class="task-item__meta">
                <span class="task-tomato">
                  <AppIcon name="tomato" :size="11" />
                  <span>{{ task.done }} / {{ task.estimate }}</span>
                </span>
              </p>
            </div>
            <div class="task-actions">
              <button type="button" aria-label="删除" @click="tasks.remove(task.id)">
                <AppIcon name="trash" :size="16" />
              </button>
            </div>
          </MotionDiv>
        </AnimatePresence>
      </template>
    </div>
  </section>
</template>
