import { computed, nextTick, ref, watch, type ComputedRef } from 'vue'
import {
  darkTheme,
  lightTheme,
  type GlobalTheme,
  type GlobalThemeOverrides,
} from 'naive-ui'
import { useSettingsStore } from '../stores/settings'
import { useTimerStore } from '../stores/timer'

/**
 * naive-ui 的主题桥接。
 *
 * 配色不在这里重新定义一遍，而是直接读 theme.css 里的 CSS 变量，
 * 保证「自定义组件」和「naive-ui 组件」永远共用同一套色板。
 *
 * 时序问题：App.vue 里用 watch 把 data-theme / data-mode 写回 <html>，
 * 而 computed 可能在同一个 tick 里先求值，读到的还是旧变量。
 * 所以这里用 version 计数，等 DOM 更新完再自增，强制重新取色。
 */
function readVar(name: string, fallback: string): string {
  if (typeof window === 'undefined') return fallback
  const value = getComputedStyle(document.documentElement).getPropertyValue(name).trim()
  return value || fallback
}

export function useNaiveTheme(): {
  theme: ComputedRef<GlobalTheme>
  overrides: ComputedRef<GlobalThemeOverrides>
} {
  const settings = useSettingsStore()
  const timer = useTimerStore()

  const version = ref(0)

  watch(
    () => [settings.theme, timer.mode] as const,
    async () => {
      await nextTick()
      version.value += 1
    },
    { flush: 'post' },
  )

  const theme = computed<GlobalTheme>(() =>
    settings.theme === 'morandi' ? lightTheme : darkTheme,
  )

  const overrides = computed<GlobalThemeOverrides>(() => {
    // 显式触碰依赖，让 computed 在主题 / 阶段切换后重新求值
    void version.value

    const a1 = readVar('--a1', '#6d5efc')
    const a2 = readVar('--a2', '#22d3ee')
    const accent = readVar('--accent', '#8b7bff')
    const text = readVar('--text', '#f4f4f8')
    const textDim = readVar('--text-dim', 'rgba(244,244,248,0.58)')
    const textFaint = readVar('--text-faint', 'rgba(244,244,248,0.3)')
    const surface = readVar('--surface-2', 'rgba(255,255,255,0.075)')
    const border = readVar('--border', 'rgba(255,255,255,0.085)')
    const borderStrong = readVar('--border-strong', 'rgba(255,255,255,0.16)')
    const track = readVar('--track', 'rgba(255,255,255,0.06)')
    const bg = readVar('--bg', '#08080e')

    return {
      common: {
        fontFamily:
          '"Inter", "PingFang SC", "Hiragino Sans GB", "Microsoft YaHei", system-ui, sans-serif',
        primaryColor: accent,
        primaryColorHover: a2,
        primaryColorPressed: a1,
        primaryColorSuppl: a2,
        textColorBase: text,
        textColor1: text,
        textColor2: textDim,
        textColor3: textFaint,
        borderColor: border,
        dividerColor: border,
        bodyColor: bg,
        cardColor: surface,
        modalColor: bg,
        popoverColor: bg,
        borderRadius: '14px',
        borderRadiusSmall: '10px',
        fontSize: '14px',
        fontSizeSmall: '12.5px',
      },
      Input: {
        color: surface,
        colorFocus: surface,
        textColor: text,
        placeholderColor: textFaint,
        border: `1px solid ${border}`,
        borderHover: `1px solid ${borderStrong}`,
        borderFocus: `1px solid ${borderStrong}`,
        boxShadowFocus: 'none',
        caretColor: accent,
        borderRadius: '16px',
        heightSmall: '44px',
        heightMedium: '46px',
      },
      InputNumber: {
        peers: {
          Input: {
            color: surface,
            colorFocus: surface,
            textColor: text,
            border: `1px solid ${border}`,
            borderHover: `1px solid ${borderStrong}`,
            borderFocus: `1px solid ${borderStrong}`,
            boxShadowFocus: 'none',
            borderRadius: '13px',
            heightSmall: '32px',
          },
          Button: {
            textColor: textDim,
            textColorHover: text,
            textColorPressed: text,
            color: 'transparent',
            colorHover: track,
            colorPressed: track,
          },
        },
      },
      Switch: {
        railColor: track,
        railColorActive: accent,
        buttonColor: '#ffffff',
        boxShadowFocus: 'none',
        railHeight: '26px',
        railWidth: '46px',
        buttonHeight: '20px',
        buttonWidth: '20px',
      },
      Button: {
        textColor: textDim,
        textColorHover: text,
        textColorPressed: text,
        color: surface,
        colorHover: track,
        colorPressed: track,
        border: `1px solid ${border}`,
        borderHover: `1px solid ${borderStrong}`,
        borderPressed: `1px solid ${borderStrong}`,
        borderRadiusMedium: '14px',
        borderRadiusSmall: '12px',
        heightSmall: '30px',
        heightMedium: '38px',
        fontWeight: '600',
        fontWeightStrong: '600',
      },
      Popconfirm: {
        peers: {
          Popover: {
            color: bg,
            textColor: text,
            border: `1px solid ${borderStrong}`,
            borderRadius: '16px',
          },
        },
      },
      Empty: {
        textColor: textFaint,
        iconColor: textFaint,
        fontSizeSmall: '12.5px',
      },
    }
  })

  return { theme, overrides }
}
