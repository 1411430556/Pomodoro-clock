import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import zlib from 'node:zlib'

const __dirname = path.dirname(fileURLToPath(import.meta.url))
const outDir = path.resolve(__dirname, '../public/icons')
fs.mkdirSync(outDir, { recursive: true })

/* ---------- 极简 PNG 编码器（RGBA，无依赖） ---------- */

const crcTable = (() => {
  const t = new Uint32Array(256)
  for (let n = 0; n < 256; n++) {
    let c = n
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1
    t[n] = c >>> 0
  }
  return t
})()

function crc32(buf) {
  let c = 0xffffffff
  for (let i = 0; i < buf.length; i++) c = crcTable[(c ^ buf[i]) & 0xff] ^ (c >>> 8)
  return (c ^ 0xffffffff) >>> 0
}

function chunk(type, data) {
  const len = Buffer.alloc(4)
  len.writeUInt32BE(data.length, 0)
  const typeBuf = Buffer.from(type, 'ascii')
  const body = Buffer.concat([typeBuf, data])
  const crc = Buffer.alloc(4)
  crc.writeUInt32BE(crc32(body), 0)
  return Buffer.concat([len, body, crc])
}

function encodePng(width, height, rgba) {
  const sig = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])
  const ihdr = Buffer.alloc(13)
  ihdr.writeUInt32BE(width, 0)
  ihdr.writeUInt32BE(height, 4)
  ihdr[8] = 8
  ihdr[9] = 6
  ihdr[10] = 0
  ihdr[11] = 0
  ihdr[12] = 0

  const stride = width * 4
  const raw = Buffer.alloc((stride + 1) * height)
  for (let y = 0; y < height; y++) {
    raw[y * (stride + 1)] = 0
    rgba.copy(raw, y * (stride + 1) + 1, y * stride, (y + 1) * stride)
  }
  const idat = zlib.deflateSync(raw, { level: 9 })
  return Buffer.concat([sig, chunk('IHDR', ihdr), chunk('IDAT', idat), chunk('IEND', Buffer.alloc(0))])
}

/* ---------- 绘制工具 ---------- */

function makeCanvas(size) {
  return { size, data: Buffer.alloc(size * size * 4) }
}

function blendPixel(c, x, y, r, g, b, a) {
  if (x < 0 || y < 0 || x >= c.size || y >= c.size || a <= 0) return
  const i = (y * c.size + x) * 4
  const sa = a
  const da = c.data[i + 3] / 255
  const outA = sa + da * (1 - sa)
  if (outA <= 0) return
  const sr = r * sa
  const sg = g * sa
  const sb = b * sa
  const dr = c.data[i] * da * (1 - sa)
  const dg = c.data[i + 1] * da * (1 - sa)
  const db = c.data[i + 2] * da * (1 - sa)
  c.data[i] = Math.round((sr + dr) / outA)
  c.data[i + 1] = Math.round((sg + dg) / outA)
  c.data[i + 2] = Math.round((sb + db) / outA)
  c.data[i + 3] = Math.round(outA * 255)
}

function fillRoundedRect(c, x0, y0, x1, y1, radius, color) {
  for (let y = Math.floor(y0); y < Math.ceil(y1); y++) {
    for (let x = Math.floor(x0); x < Math.ceil(x1); x++) {
      const px = x + 0.5
      const py = y + 0.5
      const cx = Math.min(Math.max(px, x0 + radius), x1 - radius)
      const cy = Math.min(Math.max(py, y0 + radius), y1 - radius)
      const d = Math.hypot(px - cx, py - cy)
      const cov = Math.min(1, Math.max(0, radius + 0.5 - d))
      if (cov > 0) blendPixel(c, x, y, color[0], color[1], color[2], color[3] * cov)
    }
  }
}

function fillCircle(c, cx, cy, r, color) {
  const x0 = Math.floor(cx - r - 2)
  const x1 = Math.ceil(cx + r + 2)
  const y0 = Math.floor(cy - r - 2)
  const y1 = Math.ceil(cy + r + 2)
  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) {
      const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy)
      const cov = Math.min(1, Math.max(0, r + 0.5 - d))
      if (cov > 0) blendPixel(c, x, y, color[0], color[1], color[2], color[3] * cov)
    }
  }
}

function radialGlow(c, cx, cy, r, color) {
  const x0 = Math.max(0, Math.floor(cx - r))
  const x1 = Math.min(c.size, Math.ceil(cx + r))
  const y0 = Math.max(0, Math.floor(cy - r))
  const y1 = Math.min(c.size, Math.ceil(cy + r))
  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) {
      const d = Math.hypot(x + 0.5 - cx, y + 0.5 - cy) / r
      if (d >= 1) continue
      const a = Math.pow(1 - d, 2.2) * color[3]
      blendPixel(c, x, y, color[0], color[1], color[2], a)
    }
  }
}

function linearBg(c, top, bottom) {
  for (let y = 0; y < c.size; y++) {
    const t = y / (c.size - 1)
    const r = top[0] + (bottom[0] - top[0]) * t
    const g = top[1] + (bottom[1] - top[1]) * t
    const b = top[2] + (bottom[2] - top[2]) * t
    for (let x = 0; x < c.size; x++) blendPixel(c, x, y, r, g, b, 1)
  }
}

/* ---------- 番茄图形 ---------- */

function drawTomato(canvas, opts) {
  const S = canvas.size
  const { inset = 0.14, showBg = true } = opts
  const cx = S / 2
  const cy = S * 0.545
  const R = S * (0.5 - inset) * 0.98

  if (showBg) {
    linearBg(canvas, [13, 13, 22], [10, 10, 16])
    radialGlow(canvas, cx, cy, R * 2.1, [255, 96, 120, 0.26])
    radialGlow(canvas, cx - R * 0.9, cy - R * 0.9, R * 1.5, [120, 90, 255, 0.22])
    radialGlow(canvas, cx + R * 1.0, cy + R * 0.7, R * 1.4, [80, 220, 220, 0.16])
  }

  // 主体外发光
  radialGlow(canvas, cx, cy + R * 0.5, R * 1.28, [255, 60, 90, 0.3])

  // 番茄主体：逐像素球面光照
  const lightX = -0.46
  const lightY = -0.52
  const lightZ = 0.72
  const lightLen = Math.hypot(lightX, lightY, lightZ)
  const lx = lightX / lightLen
  const ly = lightY / lightLen
  const lz = lightZ / lightLen

  const x0 = Math.max(0, Math.floor(cx - R - 2))
  const x1 = Math.min(S, Math.ceil(cx + R + 2))
  const y0 = Math.max(0, Math.floor(cy - R - 2))
  const y1 = Math.min(S, Math.ceil(cy + R + 2))

  for (let y = y0; y < y1; y++) {
    for (let x = x0; x < x1; x++) {
      const px = x + 0.5 - cx
      const py = y + 0.5 - cy
      const d = Math.hypot(px, py)
      const cov = Math.min(1, Math.max(0, R + 0.5 - d))
      if (cov <= 0) continue

      const nx = px / R
      const ny = py / R
      const nz = Math.sqrt(Math.max(0, 1 - nx * nx - ny * ny))
      const lambert = Math.max(0, nx * lx + ny * ly + nz * lz)
      const diff = Math.pow(lambert, 0.85)
      const rim = Math.pow(1 - nz, 2.4)
      const spec = Math.pow(lambert, 26) * 0.9

      // 基色（暗红 → 亮红）
      const base = [214, 40, 74]
      const lit = [255, 138, 150]
      const shade = 0.5 + 0.62 * diff
      let r = base[0] + (lit[0] - base[0]) * diff * 0.55
      let g = base[1] + (lit[1] - base[1]) * diff * 0.55
      let b = base[2] + (lit[2] - base[2]) * diff * 0.55

      r = r * shade + 26
      g = g * shade + 8
      b = b * shade + 16

      // 边缘偏青紫的环境反射
      r += rim * 40
      g += rim * 18
      b += rim * 62

      // 高光
      r += spec * 255
      g += spec * 245
      b += spec * 240

      blendPixel(canvas, x, y, Math.min(255, r), Math.min(255, g), Math.min(255, b), cov)
    }
  }

  // 叶子
  const leafCol = [86, 214, 158]
  const leafDark = [40, 160, 118]
  const leaves = [-0.95, -0.42, 0.12, 0.66, 1.12]
  for (let i = 0; i < leaves.length; i++) {
    const ang = -Math.PI / 2 + leaves[i]
    const len = R * (0.62 - Math.abs(leaves[i]) * 0.14)
    const wid = R * 0.17
    for (let s = 0; s <= 1; s += 0.004) {
      const dist = R * 0.06 + len * s
      const px = cx + Math.cos(ang) * dist
      const py = cy - R * 0.86 + Math.sin(ang) * dist * 0.42
      const w = wid * Math.sin(Math.PI * Math.min(1, s * 1.06)) + 1
      for (let k = -w; k <= w; k += 0.5) {
        const ox = -Math.sin(ang) * k
        const oy = Math.cos(ang) * k * 0.5
        const t = 1 - Math.abs(k) / w
        blendPixel(
          canvas,
          Math.round(px + ox),
          Math.round(py + oy),
          leafCol[0] * (0.75 + 0.25 * t),
          leafCol[1] * (0.75 + 0.25 * t),
          leafCol[2] * (0.75 + 0.25 * t),
          0.96,
        )
      }
    }
  }

  // 叶心
  fillCircle(canvas, cx, cy - R * 0.88, R * 0.16, [leafDark[0], leafDark[1], leafDark[2], 1])
  fillCircle(canvas, cx, cy - R * 0.9, R * 0.1, [leafCol[0], leafCol[1], leafCol[2], 0.9])
}

/* ---------- 输出 ---------- */

const targets = [
  { name: 'icon-192.png', size: 192, inset: 0.16, showBg: true },
  { name: 'icon-512.png', size: 512, inset: 0.16, showBg: true },
  { name: 'maskable-512.png', size: 512, inset: 0.26, showBg: true },
  { name: 'apple-touch-icon.png', size: 180, inset: 0.16, showBg: true },
]

for (const t of targets) {
  const canvas = makeCanvas(t.size)
  drawTomato(canvas, { inset: t.inset, showBg: t.showBg })
  fs.writeFileSync(path.join(outDir, t.name), encodePng(t.size, t.size, canvas.data))
  console.log(`wrote ${t.name} (${t.size}x${t.size})`)
}

// favicon.svg（矢量版，浏览器标签页用）
const favicon = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
  <defs>
    <radialGradient id="g" cx="35%" cy="30%" r="80%">
      <stop offset="0%" stop-color="#ff8fa3"/>
      <stop offset="55%" stop-color="#ff5f7e"/>
      <stop offset="100%" stop-color="#d63355"/>
    </radialGradient>
  </defs>
  <circle cx="32" cy="36" r="21" fill="url(#g)"/>
  <ellipse cx="24" cy="26" rx="7" ry="5" fill="#fff" opacity=".35" transform="rotate(-28 24 26)"/>
  <path d="M32 20 L26 12 M32 20 L38 12 M32 20 L32 10 M32 20 L22 16 M32 20 L42 16"
        stroke="#56d69e" stroke-width="3.2" stroke-linecap="round" fill="none"/>
  <circle cx="32" cy="19" r="3.4" fill="#2ba578"/>
</svg>
`
fs.writeFileSync(path.join(outDir, 'favicon.svg'), favicon)
console.log('wrote favicon.svg')
