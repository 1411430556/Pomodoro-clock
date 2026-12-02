import { defineStore } from 'pinia'
import { ref, watch } from 'vue'
import type { SessionRecord } from '../types'
import { dateKey } from '../lib/time'
import { loadState, saveState } from '../lib/storage'

const KEY = 'tomato.stats.v1'
const VERSION = 1
const MAX_RECORDS = 2000
const KEEP_DAYS = 90

interface Persisted {
  records: SessionRecord[]
}

/** 只保留最近 90 天，且总数不超过 2000 条 */
function prune(records: SessionRecord[]): SessionRecord[] {
  const cutoff = new Date()
  cutoff.setHours(0, 0, 0, 0)
  cutoff.setDate(cutoff.getDate() - KEEP_DAYS)
  const cutoffKey = dateKey(cutoff)
  return records.filter((r) => r.date >= cutoffKey).slice(-MAX_RECORDS)
}

export const useStatsStore = defineStore('stats', () => {
  const stored = loadState<Persisted>(KEY, VERSION)
  const records = ref<SessionRecord[]>(
    Array.isArray(stored?.records) ? prune(stored.records) : [],
  )

  function push(record: Omit<SessionRecord, 'date'>) {
    records.value = prune([
      ...records.value,
      { ...record, date: dateKey(new Date(record.at)) },
    ])
  }

  function clear() {
    records.value = []
  }

  watch(
    records,
    (value) => saveState(KEY, VERSION, { records: value } satisfies Persisted),
    { deep: true, immediate: true },
  )

  return { records, push, clear }
})
