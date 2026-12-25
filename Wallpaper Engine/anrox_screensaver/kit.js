'use strict'
// общее: крупные пиксели, буквы, помехи, случайности
const rnd = (a, b) => a + Math.random() * (b - a), int = (a, b) => Math.floor(rnd(a, b + 1)), pick = a => a[Math.floor(Math.random() * a.length)], clamp = (v, a, b) => Math.max(a, Math.min(b, v))
const two = n => String(Math.floor(n)).padStart(2, '0'), hms = s => `${two(s / 3600)}:${two(s / 60 % 60)}:${two(s % 60)}`
const K = { bg: '#050000', k: '#0d0d0d', m: '#42464b', g: '#2b2f35', n: '#1e2124', s: '#161718', l: '#f05a5a', r: '#d21e1e', c: '#b30e0e', v: '#870000', d: '#620505', w: '#fff1f1', x: '#3a0c0c', y: '#1a0303' }
const S = { scene: 'auto', minutes: 5, lines: 35, noise: 100, clock: true, pause: 60 }
let away = 0                                  // сколько секунд нет оператора
let W = 640, H = 360, g                       // размер в крупных пикселях и холст

const box = (x, y, w, h, c) => { g.fillStyle = c; g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)) }

const glyphs = new Map()
function letter(ch, color) {
    const id = ch + color; let c = glyphs.get(id)
    if (!c) {
        c = document.createElement('canvas'); c.width = 5; c.height = 7; const q = c.getContext('2d'); q.fillStyle = color
        ;(ART.font[ch] || ART.font['?']).forEach((b, y) => { for (let x = 0; x < 5; x++) if (b >> 4 - x & 1) q.fillRect(x, y, 1, 1) }); glyphs.set(id, c)
    }
    return c
}
function text(s, x, y, color = K.r, k = 1) { s = String(s).toUpperCase(); for (let i = 0; i < s.length; i++) if (s[i] !== ' ') g.drawImage(letter(s[i], color), Math.round(x) + i * 6 * k, Math.round(y), 5 * k, 7 * k) }
const wide = (s, k = 1) => String(s).length * 6 * k - k

// снег: несколько готовых кадров, меняются по кругу
const snow = Array.from({ length: 6 }, () => {
    const c = document.createElement('canvas'); c.width = 256; c.height = 200; const q = c.getContext('2d'), d = q.createImageData(256, 200)
    for (let i = 0; i < d.data.length; i += 4) { const v = Math.random() ** 2; d.data[i] = 20 + v * 215; d.data[i + 1] = v * 50; d.data[i + 2] = v * 50; d.data[i + 3] = 255 }
    q.putImageData(d, 0, 0); return c
})
function hiss(x, y, w, h, a) { g.globalAlpha = a; g.drawImage(pick(snow), int(0, Math.max(0, 256 - w)), int(0, Math.max(0, 200 - h)), Math.min(w, 256), Math.min(h, 200), x, y, w, h); g.globalAlpha = 1 }

function logo(x, y, k, squeeze = 1) {         // squeeze -1..1 - поворот вокруг оси
    const m = 19 * k, a = Math.abs(squeeze)
    ART.logo.forEach((l, j) => { for (let i = 0; i < 38; i++) if (l[i] !== '.') { const c = ART.pal[l.charCodeAt(i) - (l[i] >= 'a' ? 97 : 39)], u = squeeze < 0 ? 37 - i : i; g.fillStyle = c; const p = Math.round(m + (u * k - m) * a), q = Math.round(m + ((u + 1) * k - m) * a); if (q > p) g.fillRect(Math.round(x) + p, Math.round(y) + j * k, q - p, k) } })
}
