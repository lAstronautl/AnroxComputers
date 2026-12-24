'use strict'
// ANROX OS wallpaper. Layers: grid -> current -> emblem and name -> interference. All settings come from project.json.
const BG = '#050000', RED = '#9e0000'
const S = {
    background: 'grid', logosize: 100, gridlight: 100, cell: 40,
    noise: true, noiserate: 12, noisesize: 30, noisefrom: 'random', noisekind: 'both', noisepower: 60, noisetime: 450,
    current: true, onclick: true, clickcount: 8, idlerate: 20, speed: 22, smooth: 70, reach: 18, tail: 7, thick: 2, branch: 12, schemecolor: '0.91 0.13 0.13',
    sound: true, volume: 30
}
const canvas = document.getElementById('screen'), ctx = canvas.getContext('2d', { alpha: false })
const gridLayer = document.createElement('canvas'), logoLayer = document.createElement('canvas'), snow = document.createElement('canvas')
let W = 0, H = 0, unit = 1, cell = 40, offX = 0, offY = 0, fps = 60, paused = false, dirty = true
let sparks = [], flashes = [], bursts = []
const mouse = { x: 0, y: 0 }
const rnd = (a, b) => a + Math.random() * (b - a)
const pick = list => list[Math.floor(Math.random() * list.length)]

// ---------- still picture ----------
function rebuild() {
    const dpr = window.devicePixelRatio || 1
    W = Math.max(1, Math.round(innerWidth * dpr)); H = Math.max(1, Math.round(innerHeight * dpr))
    for (const c of [canvas, gridLayer, logoLayer]) { c.width = W; c.height = H }
    unit = Math.min(H / 1080, W / 1200)
    cell = Math.max(8, Math.round(S.cell * unit))
    // a vertical line through the middle, horizontal ones half a cell off it
    offX = Math.round(W / 2) % cell; offY = Math.round(H / 2 + cell / 2) % cell
    mouse.x = mouse.x || W / 2; mouse.y = mouse.y || H / 2

    const g = gridLayer.getContext('2d')
    g.fillStyle = BG; g.fillRect(0, 0, W, H)
    if (S.background === 'grid') {
        const k = S.gridlight / 100, line = Math.max(1, Math.round(unit))
        g.fillStyle = `rgb(${Math.min(255, 5 + 61 * k)},${Math.min(90, 6 * k)},${Math.min(90, 6 * k)})`
        for (let x = offX; x < W; x += cell) g.fillRect(x, 0, line, H)
        for (let y = offY; y < H; y += cell) g.fillRect(0, y, W, line)
    }

    const l = logoLayer.getContext('2d'), named = S.background !== 'logo'
    const px = Math.max(1, Math.round((named ? 9 : 12) * unit * S.logosize / 100))   // whole pixels only: nothing blurs
    const cw = px, ch = px * 2, gap = named ? px * 5 : 0, th = Math.max(1, Math.round(px / 9)), mid = Math.floor(px / 2)
    let x0 = Math.round((W - 38 * px) / 2), y0 = Math.round((H - 55 * px - (named ? gap + 6 * ch : 0)) / 2)
    l.clearRect(0, 0, W, H)
    EMBLEM.forEach((row, y) => [...row].forEach((c, x) => {
        if (c !== '.') { l.fillStyle = EMBLEM_COLORS[c.charCodeAt(0) - 97]; l.fillRect(x0 + x * px, y0 + y * px, px, px) }
    }))
    if (named) {
        const SIDES = { '═': 'lr', '║': 'ud', '╗': 'ld', '╔': 'rd', '╝': 'lu', '╚': 'ru' }
        x0 = Math.round((W - Math.max(...NAME.map(r => r.length)) * cw) / 2); y0 += 55 * px + gap
        l.fillStyle = RED
        NAME.forEach((row, r) => [...row].forEach((s, c) => {
            const x = x0 + c * cw, y = y0 + r * ch, d = SIDES[s] || ''
            if (s === '█') l.fillRect(x, y, cw, ch)
            if (d.includes('l')) l.fillRect(x, y + px - 1, mid + th, th)
            if (d.includes('r')) l.fillRect(x + mid, y + px - 1, cw - mid, th)
            if (d.includes('u')) l.fillRect(x + mid, y, th, px)
            if (d.includes('d')) l.fillRect(x + mid, y + px - 1, th, ch - px + 1)
        }))
    }
    sparks = []; flashes = []; dirty = true
}

function makeSnow() {
    snow.width = 256; snow.height = 256
    const s = snow.getContext('2d')
    for (let y = 0; y < 256; y += 1) for (let x = 0; x < 256;) {
        const w = 1 + Math.floor(Math.random() * Math.random() * 12)
        if (Math.random() < 0.45) { s.fillStyle = pick(['#620505', '#9e0000', '#d21e1e', '#f05a5a', '#fff1f1']); s.globalAlpha = rnd(0.2, 1); s.fillRect(x, y, w, 1) }
        x += w
    }
}

// ---------- current ----------
const DIRS = [[1, 0], [0, 1], [-1, 0], [0, -1]]
function spark(ix, iy, dir, reach) {
    if (reach >= 1 && sparks.length < 260) sparks.push({ nodes: [[ix, iy]], dir, way: 0, reach })
}
function discharge(x, y, count) {
    const ix = Math.round((x - offX) / cell), iy = Math.round((y - offY) / cell)
    const first = Math.floor(rnd(0, 4))
    for (let i = 0; i < count; i++) spark(ix, iy, (first + i) % 4, S.reach * rnd(0.5, 1.2))
    flashes.push({ ix, iy, age: 0 })
}
function moveSparks(dt) {
    for (const s of [...sparks]) {
        // the smoother, the softer it slows down towards the end of its way
        s.way += S.speed * dt * (1 - 0.75 * S.smooth / 100 * Math.min(1, Math.max(0, s.way / s.reach)) ** 2)
        while (s.nodes.length - 1 < Math.min(s.way, s.reach)) {
            const last = s.nodes[s.nodes.length - 1]
            if (s.nodes.length > 1) {
                if (Math.random() < 0.38) s.dir = (s.dir + pick([1, 3])) % 4
                if (Math.random() * 100 < S.branch) spark(last[0], last[1], (s.dir + pick([1, 3])) % 4, (s.reach - s.nodes.length) * 0.7)
            }
            s.nodes.push([last[0] + DIRS[s.dir][0], last[1] + DIRS[s.dir][1]])
        }
    }
    sparks = sparks.filter(s => s.way - S.tail < Math.min(s.reach, s.nodes.length - 1))
    for (const f of flashes) f.age += dt
    flashes = flashes.filter(f => f.age < 0.45)
}
function drawSparks() {
    const [r, g, b] = String(S.schemecolor).split(' ').map(v => Math.round(Number(v) * 255))
    const color = a => `rgba(${r},${g},${b},${a})`, line = Math.max(1, Math.round(S.thick * unit)), half = Math.floor(line / 2)
    const X = i => offX + i * cell, Y = i => offY + i * cell
    ctx.globalCompositeOperation = 'lighter'
    // 0: jumps from crossing to crossing, 100: glides, and the tail fades in many small steps
    const jumps = S.smooth >= 100 ? 0 : 1 + Math.round(S.smooth / 100 * 15)
    const parts = Math.max(1, Math.min(1 + Math.round(S.smooth / 100 * 7), Math.ceil(64 / S.tail)))
    const glow = line * 2, main = color(1)
    for (const s of sparks) {
        ctx.fillStyle = main
        const way = jumps ? Math.floor(s.way * jumps) / jumps : s.way
        const head = Math.min(way, s.nodes.length - 1), from = Math.max(0, way - S.tail)
        for (let i = Math.floor(from); i < head; i++) {
            const a = s.nodes[i], b = s.nodes[i + 1]
            if (!b) break
            const dx = b[0] - a[0], dy = b[1] - a[1]
            for (let n = 0; n < parts; n++) {
                const t0 = Math.max(from - i, n / parts), t1 = Math.min(head - i, (n + 1) / parts)
                if (t1 <= t0) continue
                const k = Math.max(0, 1 - (way - i - t1) / S.tail), p0 = Math.round(t0 * cell), p1 = Math.round(t1 * cell)
                if (p1 <= p0) continue
                // parts lie end to end and never overlap, otherwise bright dots appear at the joints
                const x = X(a[0]) - half + (dx > 0 ? p0 : dx < 0 ? line - p1 : 0), y = Y(a[1]) - half + (dy > 0 ? p0 : dy < 0 ? line - p1 : 0)
                const w = dx ? p1 - p0 : line, h = dy ? p1 - p0 : line
                ctx.globalAlpha = k * k * 0.16; ctx.fillRect(x - (dx ? 0 : glow), y - (dy ? 0 : glow), w + (dx ? 0 : glow * 2), h + (dy ? 0 : glow * 2))
                ctx.globalAlpha = k * k; ctx.fillRect(x, y, w, h)
            }
        }
        if (s.way < s.reach) {      // the bright square running in front
            const i = Math.floor(head), a = s.nodes[i], b = s.nodes[i + 1] || a, t = head - i, d = line * 3
            ctx.globalAlpha = 1 - S.smooth / 100 * Math.max(0, s.way / s.reach - 0.7) / 0.3
            ctx.fillStyle = '#ffd0d0'
            ctx.fillRect(Math.round(X(a[0] + (b[0] - a[0]) * t) - half - line), Math.round(Y(a[1] + (b[1] - a[1]) * t) - half - line), d, d)
            ctx.globalAlpha = 1
        }
    }
    ctx.globalAlpha = 1
    for (const f of flashes) {
        const k = 1 - f.age / 0.45, d = Math.round(cell * (0.3 + f.age * 4))
        ctx.strokeStyle = color(k); ctx.lineWidth = line
        ctx.strokeRect(X(f.ix) - d / 2, Y(f.iy) - d / 2, d, d)
    }
    ctx.globalCompositeOperation = 'source-over'
}

// ---------- interference ----------
function burst() {
    let from = S.noisefrom
    if (from === 'any') from = pick(['top', 'bottom', 'left', 'right', 'center', 'random'])
    const size = Math.max(3, (from === 'left' || from === 'right' ? W : H) * (0.004 + 0.35 * Math.pow(S.noisesize / 100, 1.4)))
    // several strips of unequal thickness make one burst
    const strips = Array.from({ length: 3 + Math.floor(Math.random() * 4) }, () => ({ at: rnd(-0.5, 0.5), thick: rnd(0.12, 0.6), shift: rnd(-1, 1), jump: 0 }))
    bursts.push({ from, size, strips, age: 0, life: S.noisetime / 1000 * rnd(0.7, 1.3), x: mouse.x, y: from === 'cursor' ? mouse.y : rnd(0, H) })
}
function drawBursts(dt) {
    const power = S.noisepower / 100
    for (const b of bursts) {
        b.age += dt
        const t = Math.min(1, b.age / b.life), vertical = b.from === 'left' || b.from === 'right', length = vertical ? W : H
        const run = -b.size / 2 + (length + b.size) * t
        const centers = b.from === 'top' || b.from === 'left' ? [run] : b.from === 'bottom' || b.from === 'right' ? [length - run]
            : b.from === 'center' ? [H / 2 - (H / 2 + b.size / 2) * t, H / 2 + (H / 2 + b.size / 2) * t] : [b.y]
        const fade = b.from === 'random' || b.from === 'cursor' ? Math.min(1, (1 - t) * 4) : 1
        for (const center of centers) for (const s of b.strips) {
            if (Math.random() < 0.3) s.jump = rnd(-1, 1)
            const thick = Math.max(2, Math.round(s.thick * b.size)), at = Math.round(center + s.at * b.size - thick / 2)
            const a0 = Math.max(0, at), a1 = Math.min(length, at + thick)
            if (a1 <= a0) continue
            const n = a1 - a0
            if (S.noisekind !== 'static') {
                const shift = Math.round((s.shift * 0.6 + s.jump * 0.4) * 160 * unit * power * fade)
                if (vertical) ctx.drawImage(canvas, a0, 0, n, H, a0, shift, n, H); else ctx.drawImage(canvas, 0, a0, W, n, shift, a0, W, n)
            }
            ctx.globalCompositeOperation = 'lighter'
            if (S.noisekind !== 'shift') {
                // from the cursor the ripple keeps close to it
                const near = b.from === 'cursor', x = near ? Math.max(0, b.x - b.size * 2) : 0, w = near ? Math.min(W, b.x + b.size * 2) - x : W
                const grain = Math.max(1, Math.round(3 * unit))
                ctx.globalAlpha = power * fade * 0.75; ctx.imageSmoothingEnabled = false
                const sx = Math.floor(rnd(0, 128)), sy = Math.floor(rnd(0, 128))
                if (vertical) for (let y = 0; y < H; y += 128 * grain) ctx.drawImage(snow, sx, sy, Math.min(128, Math.max(1, n / grain)), 128, a0, y, n, 128 * grain)
                else for (let q = x; q < x + w; q += 128 * grain * 2) {
                    const part = Math.min(128 * grain * 2, x + w - q)
                    ctx.drawImage(snow, sx, sy, Math.max(1, part / grain / 2), Math.min(128, Math.max(1, n / grain)), q, a0, part, n)
                }
            } else { ctx.globalAlpha = power * fade * 0.25; ctx.fillStyle = '#620505'; if (vertical) ctx.fillRect(a0, 0, n, H); else ctx.fillRect(0, a0, W, n) }
            ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over'
        }
    }
    bursts = bursts.filter(b => b.age < b.life)
}

// ---------- clock ----------
let before = 0, untilNoise = 2, untilSpark = 1
const wait = perMinute => -Math.log(1 - Math.random()) * 60 / perMinute     // uneven, like real interference
function frame(now) {
    requestAnimationFrame(frame)
    if (paused || now - before < 1000 / fps - 2) return
    const dt = Math.min(0.1, (now - before) / 1000); before = now
    if (S.noise && (untilNoise -= dt) <= 0) { burst(); untilNoise = wait(S.noiserate) }
    if (S.current && S.idlerate > 0 && (untilSpark -= dt) <= 0) { discharge(rnd(0, W), rnd(0, H), Math.ceil(rnd(0, 3))); untilSpark = wait(S.idlerate) }
    const busy = sparks.length || flashes.length || bursts.length
    if (!busy && !dirty) return     // nothing moves: the processor rests
    dirty = !!busy                  // one more pass afterwards to wipe the last traces
    moveSparks(dt)
    ctx.drawImage(gridLayer, 0, 0); drawSparks(); ctx.drawImage(logoLayer, 0, 0); drawBursts(dt)
}

function point(e) { const k = W / innerWidth; mouse.x = e.clientX * k; mouse.y = e.clientY * k }
addEventListener('mousemove', point)
addEventListener('mousedown', e => { point(e); if (S.current && S.onclick) discharge(mouse.x, mouse.y, S.clickcount); tuneSound() })
addEventListener('contextmenu', e => e.preventDefault())
addEventListener('resize', rebuild)

// ---------- sound: two players overlap, so the loop has no gap ----------
const FADE = 2, players = [new Audio('hum.mp3'), new Audio('hum.mp3')]
let lead = 0
players.forEach(p => { p.preload = 'auto' })
function tuneSound() {
    const on = S.sound && S.volume > 0 && !paused
    if (!on) { players.forEach(p => p.pause()); return }
    if (players[lead].paused) players[lead].play().catch(() => {})     // an ordinary browser waits for the first click
}
setInterval(() => {
    const a = players[lead], b = players[1 - lead], loud = Math.pow(S.volume / 100, 1.5)
    if (a.paused || !a.duration) return
    const left = a.duration - a.currentTime
    if (left < FADE && b.paused) { b.currentTime = 0; b.volume = 0; b.play().catch(() => {}) }
    const k = Math.max(0, Math.min(1, left / FADE))
    a.volume = loud * Math.sin(k * Math.PI / 2)
    if (!b.paused) b.volume = loud * Math.cos(k * Math.PI / 2)
    if (left < 0.06 || a.ended) { a.pause(); lead = 1 - lead }
}, 50)
players.forEach((p, i) => p.addEventListener('ended', () => { if (lead === i) { lead = 1 - i; tuneSound() } }))

// ---------- Wallpaper Engine ----------
window.wallpaperPropertyListener = {
    applyUserProperties(props) {
        for (const key in props) if (key in S) {
            const v = props[key].value
            S[key] = typeof S[key] === 'number' ? Number(v) : typeof S[key] === 'boolean' ? v === true || v === 'true' : v
        }
        if (['background', 'logosize', 'gridlight', 'cell'].some(k => k in props)) rebuild()
        if ('noiserate' in props || 'noisefrom' in props || 'noisesize' in props || 'noisekind' in props) untilNoise = 0.3     // show the change at once
        if ('idlerate' in props) untilSpark = 0.3
        if (!S.current) sparks = []
        if (!S.noise) bursts = []
        dirty = true
        tuneSound()
    },
    applyGeneralProperties(props) { if (props.fps) fps = Number(props.fps.value ?? props.fps) || 60 },
    setPaused(state) { paused = state; tuneSound() }
}
makeSnow(); rebuild(); tuneSound(); requestAnimationFrame(frame)
