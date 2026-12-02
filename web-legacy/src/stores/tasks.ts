import { defineStore } from 'pinia'
import { ref, watch } from 'vue'
import type { Task } from '../types'
import { uid } from '../lib/time'
import { loadState, saveState } from '../lib/storage'

const KEY = 'tomato.tasks.v1'
const VERSION = 1

interface Persisted {
  tasks: Task[]
}

export const useTasksStore = defineStore('tasks', () => {
  const stored = loadState<Persisted>(KEY, VERSION)
  const tasks = ref<Task[]>(Array.isArray(stored?.tasks) ? stored.tasks : [])

  function add(title: string, estimate = 4): string {
    const id = uid()
    tasks.value = [
      {
        id,
        title: title.trim(),
        estimate,
        done: 0,
        completed: false,
        createdAt: Date.now(),
      },
      ...tasks.value,
    ]
    return id
  }

  function update(id: string, patch: Partial<Omit<Task, 'id' | 'createdAt'>>) {
    tasks.value = tasks.value.map((t) => (t.id === id ? { ...t, ...patch } : t))
  }

  function remove(id: string) {
    tasks.value = tasks.value.filter((t) => t.id !== id)
  }

  function toggleDone(id: string) {
    tasks.value = tasks.value.map((t) =>
      t.id === id ? { ...t, completed: !t.completed } : t,
    )
  }

  function bump(id: string) {
    tasks.value = tasks.value.map((t) => (t.id === id ? { ...t, done: t.done + 1 } : t))
  }

  function clearCompleted() {
    tasks.value = tasks.value.filter((t) => !t.completed)
  }

  watch(
    tasks,
    (value) => saveState(KEY, VERSION, { tasks: value } satisfies Persisted),
    { deep: true, immediate: true },
  )

  return { tasks, add, update, remove, toggleDone, bump, clearCompleted }
})
