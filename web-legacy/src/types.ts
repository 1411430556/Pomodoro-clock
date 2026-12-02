export type Mode = 'focus' | 'short' | 'long'
export type Theme = 'neon' | 'morandi'
export type Tab = 'timer' | 'tasks' | 'stats'

export interface Task {
  id: string
  title: string
  /** 预估番茄数，0 表示不限 */
  estimate: number
  /** 已完成番茄数 */
  done: number
  completed: boolean
  createdAt: number
}

export interface SessionRecord {
  /** 本地日期 YYYY-MM-DD */
  date: string
  /** 完成时间戳 */
  at: number
  mode: Mode
  /** 该番茄对应的任务 id */
  taskId: string | null
  /** 该番茄实际时长（分钟） */
  minutes: number
}

export interface Settings {
  focusMinutes: number
  shortMinutes: number
  longMinutes: number
  /** 每几个番茄进入一次长休息 */
  longEvery: number
  autoStartBreak: boolean
  autoStartFocus: boolean
  soundOn: boolean
  vibrateOn: boolean
  notifyOn: boolean
  theme: Theme
}

export interface TimerState {
  mode: Mode
  /** 当前阶段总时长（毫秒） */
  totalMs: number
  /** 剩余毫秒（暂停时为准；运行中以 endAt 计算） */
  remainingMs: number
  /** 运行中的结束时间戳，null 表示已暂停/未开始 */
  endAt: number | null
  /** 本次已完成的专注番茄数（用于判断长休息） */
  completedFocus: number
  /** 当前绑定的任务 id */
  activeTaskId: string | null
}
