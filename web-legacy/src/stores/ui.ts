import { defineStore } from 'pinia'
import { ref } from 'vue'
import type { Tab } from '../types'

export const useUiStore = defineStore('ui', () => {
  const tab = ref<Tab>('timer')
  const settingsOpen = ref(false)

  function setTab(next: Tab) {
    tab.value = next
  }

  function openSettings() {
    settingsOpen.value = true
  }

  function closeSettings() {
    settingsOpen.value = false
  }

  return { tab, settingsOpen, setTab, openSettings, closeSettings }
})
