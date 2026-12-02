/**
 * localStorage 持久化。
 * 存储格式与旧的 zustand persist 完全一致（`{ state, version }`），
 * 这样从 React 版迁移过来的用户数据可以直接被读取，不会丢。
 */

interface Envelope<T> {
  state: T
  version: number
}

export function loadState<T extends object>(key: string, version: number): Partial<T> | null {
  try {
    const raw = localStorage.getItem(key)
    if (!raw) return null
    const parsed = JSON.parse(raw) as Partial<Envelope<Partial<T>>>
    if (!parsed || typeof parsed !== 'object') return null
    if (parsed.version !== version) return null
    return parsed.state ?? null
  } catch {
    return null
  }
}

export function saveState<T extends object>(key: string, version: number, state: T): void {
  try {
    localStorage.setItem(key, JSON.stringify({ state, version } satisfies Envelope<T>))
  } catch {
    /* 隐私模式或配额用尽，静默降级为不持久化 */
  }
}

export function clearState(key: string): void {
  try {
    localStorage.removeItem(key)
  } catch {
    /* 忽略 */
  }
}
