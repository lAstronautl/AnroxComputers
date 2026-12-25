'use strict'
const SCENES = { build: Build, term: Term }, ORDER = ['build', 'term'], Q = new URLSearchParams(location.search)
const view = document.getElementById('c'), out = view.getContext('2d'), low = document.createElement('canvas'); g = low.getContext('2d', { alpha: false })
let scale = 3, now = null, left = 0, cut = 0, last = 0, lines = null

function resize() {
    if (view.width === innerWidth && view.height === innerHeight && lines && lines.tag === S.lines) return
    view.width = innerWidth; view.height = innerHeight; scale = Math.max(1, Math.floor(Math.min(innerWidth / 600, innerHeight / 330))); W = low.width = Math.ceil(innerWidth / scale); H = low.height = Math.ceil(innerHeight / scale); g.imageSmoothingEnabled = false
    lines = document.createElement('canvas'); lines.width = 1; lines.height = scale; const q = lines.getContext('2d'); q.fillStyle = `rgba(0,0,0,${S.lines / 100})`; q.fillRect(0, scale - Math.max(1, Math.round(scale / 3)), 1, scale); lines = out.createPattern(lines, 'repeat'); lines.tag = S.lines
    if (now) { SCENES[now].reset(); skip(); paint() }
}
function skip() { if (Q.has('ff')) { for (let i = 0; i < +Q.get('ff') * 20; i++) away += 0.05, SCENES[now].update(0.05); cut = 0 } }      // проверка: ?scene=term&ff=60 проматывает минуту вперёд
function show(name) { now = name; SCENES[name].reset(); left = S.minutes * 60; cut = 0.5 }
function choose() { if (S.scene === 'auto') { if (!now) show(Q.get('scene') || pick(ORDER)); left = S.minutes * 60 } else if (now !== S.scene) show(S.scene) }
function step(dt) { away += dt; SCENES[now].update(dt); if (cut > 0) cut -= dt; if (S.scene === 'auto' && (left -= dt) <= 0) show(ORDER[(ORDER.indexOf(now) + 1) % ORDER.length]) }
function paint() {
    SCENES[now].draw(); if (cut > 0) hiss(0, 0, W, H, Math.min(1, cut * 3))
    out.imageSmoothingEnabled = false; out.drawImage(low, 0, 0, W * scale, H * scale); if (SCENES[now].over && cut <= 0) SCENES[now].over(out, scale)
    if (S.lines > 0 && scale > 1) { out.fillStyle = lines; out.fillRect(0, 0, view.width, view.height) }
}
function frame(t) { requestAnimationFrame(frame); if (t - last < 48) return; const dt = Math.min(0.25, (t - last) / 1000); last = t; step(dt); paint() }     // 20 кадров в секунду: старой технике хватает

window.wallpaperPropertyListener = {
    applyUserProperties(p) {
        for (const k in p) if (k in S) S[k] = p[k].value
        S.minutes = Math.max(1, S.minutes); if ('lines' in p) resize(); if ('scene' in p || 'minutes' in p || !now) choose()
    }
}
addEventListener('resize', resize); addEventListener('contextmenu', e => e.preventDefault())
if (Q.has('pause')) S.pause = +Q.get('pause')
resize(); choose(); skip()
requestAnimationFrame(frame)
