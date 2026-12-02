let ctx: AudioContext | null = null

function getCtx(): AudioContext | null {
  if (typeof window === 'undefined') return null
  if (!ctx) {
    const Ctor = window.AudioContext ?? (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext
    if (!Ctor) return null
    ctx = new Ctor()
  }
  return ctx
}

/** 用户手势中调用，解锁 iOS 的音频播放 */
export function unlockAudio() {
  const c = getCtx()
  if (!c) return
  if (c.state === 'suspended') void c.resume()
  // 播一段极短静音，确保后续可发声
  const buf = c.createBuffer(1, 1, c.sampleRate)
  const src = c.createBufferSource()
  src.buffer = buf
  src.connect(c.destination)
  src.start(0)
}

interface ToneOpts {
  freq: number
  start: number
  duration: number
  gain?: number
  type?: OscillatorType
}

function tone(c: AudioContext, { freq, start, duration, gain = 0.16, type = 'sine' }: ToneOpts) {
  const osc = c.createOscillator()
  const env = c.createGain()
  osc.type = type
  osc.frequency.setValueAtTime(freq, start)
  env.gain.setValueAtTime(0.0001, start)
  env.gain.exponentialRampToValueAtTime(gain, start + 0.02)
  env.gain.exponentialRampToValueAtTime(0.0001, start + duration)
  osc.connect(env)
  env.connect(c.destination)
  osc.start(start)
  osc.stop(start + duration + 0.05)
}

/** 阶段完成提示音：上行三音，柔和但不闷 */
export function playChime(emphasis = false) {
  const c = getCtx()
  if (!c) return
  if (c.state === 'suspended') void c.resume()
  const t = c.currentTime + 0.03
  const base = emphasis ? 523.25 : 440
  tone(c, { freq: base, start: t, duration: 0.5 })
  tone(c, { freq: base * 1.25, start: t + 0.14, duration: 0.5, gain: 0.13 })
  tone(c, { freq: base * 1.5, start: t + 0.28, duration: 0.75, gain: 0.12 })
  tone(c, { freq: base * 2, start: t + 0.3, duration: 0.9, gain: 0.05, type: 'triangle' })
}

/** 轻点反馈：极短的木质点击声 */
export function playTick() {
  const c = getCtx()
  if (!c) return
  if (c.state === 'suspended') void c.resume()
  const t = c.currentTime + 0.005
  tone(c, { freq: 880, start: t, duration: 0.06, gain: 0.06, type: 'triangle' })
}

export function vibrate(pattern: number | number[]) {
  if (typeof navigator === 'undefined' || !('vibrate' in navigator)) return
  try {
    navigator.vibrate(pattern)
  } catch {
    /* 忽略不支持的环境 */
  }
}
