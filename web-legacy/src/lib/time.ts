import type { Mode } from '../types'

export const MODE_META: Record<Mode, { label: string; short: string; hint: string }> = {
  focus: { label: '专注', short: '专注', hint: '把注意力收回来' },
  short: { label: '短休息', short: '短休', hint: '起身活动一下' },
  long: { label: '长休息', short: '长休', hint: '好好放松一会儿' },
}

export function pad2(n: number): string {
  return n < 10 ? `0${n}` : String(n)
}

/** 毫秒 → { mm, ss }，向上取整到秒，避免显示 00:00 时还在跑 */
export function splitMs(ms: number): { mm: string; ss: string; totalSeconds: number } {
  const totalSeconds = Math.max(0, Math.ceil(ms / 1000))
  const mm = Math.floor(totalSeconds / 60)
  const ss = totalSeconds % 60
  return { mm: pad2(mm), ss: pad2(ss), totalSeconds }
}

/** 本地日期键 YYYY-MM-DD */
export function dateKey(d: Date = new Date()): string {
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`
}

/** 往前 n 天的日期键列表（含今天，按时间正序） */
export function recentDateKeys(n: number): string[] {
  const out: string[] = []
  const base = new Date()
  base.setHours(12, 0, 0, 0)
  for (let i = n - 1; i >= 0; i--) {
    const d = new Date(base)
    d.setDate(base.getDate() - i)
    out.push(dateKey(d))
  }
  return out
}

/** 周几短名 */
export function weekdayShort(key: string): string {
  const [y, m, d] = key.split('-').map(Number)
  const date = new Date(y, m - 1, d, 12)
  return ['日', '一', '二', '三', '四', '五', '六'][date.getDay()]
}

export function formatClock(ts: number): string {
  const d = new Date(ts)
  return `${pad2(d.getHours())}:${pad2(d.getMinutes())}`
}

export function uid(): string {
  return Math.random().toString(36).slice(2, 10) + Date.now().toString(36).slice(-4)
}
