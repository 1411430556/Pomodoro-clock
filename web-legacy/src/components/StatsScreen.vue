<script setup lang="ts">
import { computed } from 'vue'
import { motion } from 'motion-v'
import AppIcon from './AppIcon.vue'
import { useStatsStore } from '@/stores/stats'
import { useTasksStore } from '@/stores/tasks'
import { dateKey, recentDateKeys, weekdayShort } from '@/lib/time'

const MotionDiv = motion.div

const stats = useStatsStore()
const tasks = useTasksStore()

const EASE = [0.22, 1, 0.36, 1] as const

function taskTitle(id: string | null): string {
  if (!id) return '未关联任务'
  return tasks.tasks.find((t) => t.id === id)?.title ?? '已删除的任务'
}

function calcStreak(dates: Set<string>): number {
  let streak = 0
  const cursor = new Date()
  cursor.setHours(12, 0, 0, 0)

  // 今天还没专注不该断掉连续记录，从昨天开始数
  if (!dates.has(dateKey(cursor))) {
    cursor.setDate(cursor.getDate() - 1)
  }

  while (dates.has(dateKey(cursor))) {
    streak += 1
    cursor.setDate(cursor.getDate() - 1)
  }

  return streak
}

const summary = computed(() => {
  const keys = recentDateKeys(7)
  const buckets = keys.map((key) => ({ key, count: 0, minutes: 0 }))
  const index = new Map(buckets.map((b) => [b.key, b]))

  const todayKey = dateKey(new Date())
  const dates = new Set<string>()

  for (const record of stats.records) {
    dates.add(record.date)
    const bucket = index.get(record.date)
    if (!bucket) continue
    bucket.count += 1
    bucket.minutes += record.minutes
  }

  const max = Math.max(1, ...buckets.map((b) => b.count))
  const totalCount = buckets.reduce((sum, b) => sum + b.count, 0)
  const totalMinutes = buckets.reduce((sum, b) => sum + b.minutes, 0)
  const todayBucket = index.get(todayKey)

  const recent = [...stats.records].sort((a, b) => b.at - a.at).slice(0, 12)

  return {
    buckets,
    max,
    totalCount,
    totalMinutes,
    todayCount: todayBucket?.count ?? 0,
    todayMinutes: todayBucket?.minutes ?? 0,
    activeDays: buckets.filter((b) => b.count > 0).length,
    streak: calcStreak(dates),
    recent,
    todayKey,
  }
})

const averageMinutes = computed(() =>
  summary.value.totalCount
    ? Math.round(summary.value.totalMinutes / summary.value.totalCount)
    : 0,
)

function clockOf(at: number) {
  const d = new Date(at)
  return `${String(d.getHours()).padStart(2, '0')}:${String(d.getMinutes()).padStart(2, '0')}`
}
</script>

<template>
  <section class="flex min-h-0 flex-1 flex-col">
    <header class="page-head">
      <div>
        <h1>统计</h1>
        <p class="sub">近 7 天的专注记录</p>
      </div>
      <span class="pill" data-active="true">{{ summary.streak }} 天连续</span>
    </header>

    <div class="stats-scroll scroll-y">
      <div class="stat-hero">
        <div class="stat-hero__glow" />
        <p class="stat-hero__label">今日专注</p>
        <p class="stat-hero__value">
          <strong>{{ summary.todayMinutes }}</strong>
          <span>分钟</span>
        </p>

        <div class="stat-grid">
          <div class="stat-cell">
            <b>{{ summary.todayCount }}</b>
            <small>今日番茄</small>
          </div>
          <div class="stat-cell">
            <b>{{ summary.activeDays }}</b>
            <small>本周天数</small>
          </div>
          <div class="stat-cell">
            <b>{{ summary.totalCount }}</b>
            <small>本周番茄</small>
          </div>
        </div>
      </div>

      <div class="chart-card">
        <div class="chart-card__head">
          <h2>专注分布</h2>
          <span>共 {{ summary.totalMinutes }} 分钟</span>
        </div>

        <div v-if="summary.totalCount === 0" class="chart-empty">
          <AppIcon name="tomato" :size="30" />
          <p>这一周还没有记录</p>
        </div>

        <div v-else class="bars">
          <div
            v-for="(bucket, i) in summary.buckets"
            :key="bucket.key"
            class="bar-col"
            :data-today="bucket.key === summary.todayKey"
          >
            <MotionDiv
              class="bar-col__count"
              :initial="{ opacity: 0, y: 4 }"
              :animate="{ opacity: bucket.count > 0 ? 1 : 0, y: 0 }"
              :transition="{ duration: 0.35, delay: 0.35 + i * 0.045, ease: EASE }"
            >
              {{ bucket.count }}
            </MotionDiv>

            <div class="bar-track" :data-empty="bucket.count === 0">
              <MotionDiv
                class="bar-fill"
                :initial="{ height: 0, opacity: 0 }"
                :animate="{
                  height: `${Math.max(6, (bucket.count / summary.max) * 100)}%`,
                  opacity: bucket.count > 0 ? 1 : 0,
                }"
                :transition="{
                  height: { duration: 0.7, delay: i * 0.045, ease: EASE },
                  opacity: { duration: 0.4 },
                }"
              />
            </div>

            <span class="bar-col__label">{{ weekdayShort(bucket.key) }}</span>
          </div>
        </div>
      </div>

      <div class="chart-card">
        <div class="chart-card__head">
          <h2>最近完成</h2>
          <span>{{ summary.recent.length }} 条</span>
        </div>

        <div v-if="!summary.recent.length" class="chart-empty">
          <AppIcon name="spark" :size="30" />
          <p>完成一个番茄就会出现在这里</p>
        </div>

        <div v-else class="history-list">
          <div
            v-for="(record, ri) in summary.recent"
            :key="`${record.at}-${ri}`"
            class="history-item"
          >
            <span class="history-item__dot" />
            <span class="history-item__text">{{ taskTitle(record.taskId) }}</span>
            <span class="history-item__time">{{ clockOf(record.at) }}</span>
          </div>
        </div>
      </div>

      <p class="py-2 text-center text-[11.5px] text-[var(--text-faint)]">
        平均每个番茄 {{ averageMinutes }} 分钟 · 共 {{ summary.totalMinutes }} 分钟
      </p>
    </div>
  </section>
</template>
