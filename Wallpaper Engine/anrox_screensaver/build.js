'use strict'
// «Сборка»: логотип в центре экрана складывается из падающих кусочков, рассыпается и собирается снова
const Build = (() => {
    let parts, phase, t, x0, y0, k, dust
    function reset() {
        k = Math.max(1, Math.round((innerWidth > innerHeight ? innerHeight / 120 : innerWidth / 96) / scale));      // размер логотипа как на обоях
        const free = new Set(); parts = []; dust = []
        ART.logo.forEach((l, y) => { for (let x = 0; x < 38; x++) if (l[x] !== '.') free.add(y * 38 + x) })
        for (let y = 54; y >= 0; y--) for (let x = 0; x < 38; x++) {
            if (!free.has(y * 38 + x)) continue
            const p = [[x, y]]; free.delete(y * 38 + x)
            while (p.length < 4) { const n = []; for (const [a, b] of p) for (const [i, j] of [[1, 0], [-1, 0], [0, -1]]) { const q = (b + j) * 38 + a + i; if (a + i >= 0 && a + i < 38 && b + j >= 0 && free.has(q)) n.push([a + i, b + j]) } if (!n.length) break; const c = pick(n); free.delete(c[1] * 38 + c[0]); p.push(c) }
            parts.push({ p, y: -80, v: 0, on: false, flash: 0 })
        }
        const lw = 38 * k, lh = 55 * k; x0 = Math.round((W - lw) / 2); y0 = Math.round((H - lh - 17 * k) / 2)      // по центру вместе с надписью, как на обоях
        parts.forEach(q => { q.drop = Math.ceil((y0 + lh) / k) + int(2, 20); q.y = -q.drop }); parts.next = 0; phase = 'fall'; t = 0
    }
    function update(dt) {
        t += dt; for (const q of parts) if (q.flash > 0) q.flash -= dt
        dust = dust.filter(d => { d.x += d.vx * dt; d.y += d.vy * dt; d.vy += 220 * dt; return (d.t -= dt) > 0 })
        if (phase === 'fall') {
            const due = Math.min(parts.length, Math.floor(t * 11)); while (parts.next < due) parts[parts.next++].on = true
            for (const q of parts) { if (!q.on || q.y === 0) continue; q.v += dt; while (q.v > 0.022 && q.y < 0) { q.v -= 0.022; if (++q.y === 0) { q.flash = 0.18; const [a, b] = q.p[0]; for (let i = 0; i < 2; i++) dust.push({ x: x0 + a * k, y: y0 + b * k + k, vx: rnd(-30, 30), vy: rnd(-50, -10), t: 0.4 }) } } }
            if (parts.next === parts.length && parts.every(q => q.y === 0)) { phase = 'hold'; t = 0 }
        } else if (phase === 'hold') { if (t > 14) { phase = 'break'; t = 0; parts.forEach(q => { q.wait = rnd(0, 5); q.v = 0; q.vx = rnd(-14, 14); q.x = 0 }) } }
        else { let left = 0; for (const q of parts) { if ((q.wait -= dt) > 0) { left++; continue } q.v += 90 * dt; q.y += q.v * dt; q.x += q.vx * dt; if (y0 / k + q.y < H / k + 4) left++ } if (!left) reset() }
    }
    function draw() {
        box(0, 0, W, H, K.bg); const c = 13 * k > 40 ? 40 : 26; for (let x = Math.floor(W / 2) % c; x < W; x += c) box(x, 0, 1, H, K.y); for (let y = Math.floor(H / 2) % c; y < H; y += c) box(0, y, W, 1, K.y)
        for (const q of parts) if (q.on || phase !== 'fall') for (const [a, b] of q.p) { const s = ART.logo[b][a], col = q.flash > 0 ? K.w : ART.pal[s.charCodeAt(0) - (s >= 'a' ? 97 : 39)]; box(x0 + (a + Math.round(q.x || 0)) * k, y0 + (b + Math.round(q.y)) * k, k, k, col) }
        for (const d of dust) box(d.x, d.y, 1, 1, K.l)
        text('ОПЕРАТОР ОТСУТСТВУЕТ: ' + hms(away), 10, H - 17, K.r); if (S.clock) { const n = new Date(), u = `${two(n.getHours())}:${two(n.getMinutes())}`; text(u, W - wide(u, 2) - 10, H - 24, K.v, 2) }
    }
    // надпись ANROX OS рисуется поверх в полном размере экрана: тонкие линии в один пиксель, как на обоях
    const SIDES = { '═': 'lr', '║': 'ud', '╗': 'ld', '╔': 'rd', '╝': 'lu', '╚': 'ru' }, COLS = Math.max(...ART.name.map(l => l.length))
    function over(o, scale) {
        const seen = phase === 'hold' ? Math.floor(t * 50) : phase === 'break' ? COLS - Math.floor(t * 90) : 0; if (seen <= 0) return
        const p = k * scale, w = p, h = p * 2, th = Math.max(1, Math.round(p / 9)), mx = (w - th) >> 1, my = (h - th) >> 1, X = Math.round((x0 + 19 * k) * scale - COLS * w / 2), Y = (y0 + 60 * k) * scale
        o.fillStyle = '#9e0000'
        ART.name.forEach((l, j) => { for (let i = 0; i < Math.min(l.length, seen); i++) { const c = l[i], x = X + i * w, y = Y + j * h, d = SIDES[c] || ''; if (c === '█') o.fillRect(x, y, w, h); if (d.includes('l')) o.fillRect(x, y + my, mx + th, th); if (d.includes('r')) o.fillRect(x + mx, y + my, w - mx, th); if (d.includes('u')) o.fillRect(x + mx, y, th, my + th); if (d.includes('d')) o.fillRect(x + mx, y + my, th, h - my) } })
    }
    return { reset, update, draw, over, get state() { return { phase, parts } } }
})()
