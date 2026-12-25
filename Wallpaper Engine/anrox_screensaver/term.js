'use strict'
// «Терминал сошёл с ума»: одно сообщение в минуту. Место в истории хранится между запусками, по кругу ничего не ходит.
const Term = (() => {
    const KEY = 'anrox-journal'
    let mem, log, cur, shown, wait, age, shake, rowsMax, cols, k, fresh
    const save = () => { try { localStorage.setItem(KEY, JSON.stringify(mem)) } catch (e) { } }
    const recall = () => { try { const m = JSON.parse(localStorage.getItem(KEY)); if (m && m.left && m.last && m.said) return m } catch (e) { } return null }
    const stamp = d => `${two(d.getDate())}.${two(d.getMonth() + 1)} ${two(d.getHours())}:${two(d.getMinutes())}`
    const shuffled = n => { const a = Array.from({ length: n }, (_, i) => i); for (let i = n - 1; i > 0; i--) { const j = int(0, i); [a[i], a[j]] = [a[j], a[i]] } return a }

    // куски фраз берутся из перемешанных стопок: пока стопка не кончится, кусок не повторится
    function draw1(name) { const b = mem.bags || (mem.bags = {}); if (!b[name] || !b[name].length) { const old = b[name + '_last']; b[name] = shuffled(MORE[name].length); if (b[name][b[name].length - 1] === old) b[name].reverse() } const i = b[name].pop(); b[name + '_last'] = i; return MORE[name][i] }
    function invent() { let s, key, tries = 0; do { s = `${pick(MORE.who)}${two(int(0, 19))}${two(int(0, 99))} ${draw1('did')} ${draw1('where')}. ${draw1('then')}. ${draw1('end')}.`; key = s.replace(/\d{4}/, '') } while (mem.said.includes(key) && ++tries < 50); mem.said.push(key); if (mem.said.length > 5000) mem.said.shift(); return s }
    function take() {                                                       // следующая запись истории
        while (mem.part < STORY.length && !mem.left.length) if (++mem.part < STORY.length) mem.left = shuffled(STORY[mem.part].length)
        mem.count++; return mem.part < STORY.length ? { s: STORY[mem.part][mem.left.pop()], m: mem.part } : { s: invent(), m: [0, 1, 2, 3, 2, 1][Math.floor(mem.count / 9) % 6] }
    }
    function wrap(s) { const out = ['']; for (const w of s.toUpperCase().split(' ')) { const l = out[out.length - 1]; if (l && l.length + w.length + 1 > cols) out.push(w); else out[out.length - 1] = l ? l + ' ' + w : w } return out }
    function add(e, at, now) {
        const t = `[${at}] #${String(e.n).padStart(4, '0')}`, x = { t, lines: wrap(e.s), c: e.m === 3 ? K.l : K.r, m: e.m }; log.push(x); if (now) { cur = x; shown = 0 }
    }
    function next() {
        const e = take(); e.n = mem.count; const d = new Date(), at = e.m > 1 && Math.random() < 0.35 ? `${two(int(30, 99))}.${two(int(13, 99))} ${two(int(24, 99))}:${two(int(60, 99))}` : stamp(d)
        add(e, at, true); mem.last.push({ s: e.s, m: e.m, n: e.n, at }); mem.last = mem.last.slice(-14); save(); wait = S.pause; if (e.m > 1 && Math.random() < 0.5) shake = 0.35
    }
    function reset() {
        k = W > 1000 ? 2 : 1; cols = Math.max(30, Math.floor((W - 40) / (6 * k) * 0.66)); log = []; cur = null; shown = 0; age = 0; shake = 0; wait = 2.5; mem = recall(); fresh = !mem
        if (!mem) {                                                         // первый запуск: журнал уже кто-то вёл
            mem = { part: 0, left: shuffled(STORY[0].length), count: 0, last: [], said: [] }
            for (let i = 5; i > 0; i--) { const e = take(); e.n = mem.count; mem.last.push({ s: e.s, m: 0, n: e.n, at: stamp(new Date(Date.now() - i * 60000)) }) }
        }
        for (const e of mem.last) add(e, e.at)
        log.push({ t: '', lines: wrap(fresh ? 'Оператор отошёл. Веду журнал сам.' : pick(['Оператор снова отошёл. Продолжаю журнал.', 'Вы вернулись и ушли. Записал и то, и другое.', 'Снова один. На чём мы остановились?', 'Я подождал, пока вы уйдёте. Продолжаю.'])), c: K.w, m: 0 })
    }
    function update(dt) {
        age += dt; if (shake > 0) shake -= dt
        if (cur && shown < cur.t.length + cur.lines.join('').length) shown += dt * (cur.m === 3 ? rnd(6, 50) : 24)
        if ((wait -= dt) <= 0) next()
    }
    function draw() {
        box(0, 0, W, H, K.bg); const lh = 11 * k, gap = 6 * k, mad = mem.last.length ? mem.last[mem.last.length - 1].m : 0, top = 30, bottom = H - 26
        g.globalAlpha = 0.14; logo(W - 38 * 4 - 20 + Math.sin(age / 47) * 12, H / 2 - 110 + Math.sin(age / 61) * 22, 4, mad === 3 ? Math.cos(age * 1.4) : mad === 2 ? Math.cos(age * 0.3) : 1); g.globalAlpha = 1
        const high = e => (e.lines.length + (e.t ? 1 : 0)) * lh + gap; let sum = 0; for (const e of log) sum += high(e); while (log.length > 1 && sum > bottom - top) sum -= high(log.shift())
        let y = top
        for (const e of log) {
            let left = e === cur ? Math.floor(shown) : 1e9; const ox = shake > 0 ? int(-3, 3) : 0, end = [0, 0]
            const put = (s, c, x) => { const q = s.slice(0, Math.max(0, left)); if (left > 0) { text(q, x + ox, y, c, k); end[0] = x + q.length * 6 * k; end[1] = y } left -= s.length; y += lh }
            if (e.t) put(e.t, e.m > 1 ? K.l : K.c, 16); for (const l of e.lines) put(l, e === cur ? K.l : e.c, e.t ? 28 : 16)
            if (e === cur && end[0] && age % 1 < 0.6) box(end[0], end[1], 5 * k, 7 * k, K.l); y += gap
        }
        box(0, 0, W, 18, K.y); box(0, 18, W, 1, K.v); text('ANROX OS // ТЕРМИНАЛ ДЕЖУРНОГО', 8, 6, K.l); if (S.clock) { const n = new Date(), c = `${two(n.getHours())}:${two(n.getMinutes())}:${two(n.getSeconds())}`; text(c, W - wide(c) - 8, 6, K.w) }
        const y0 = H - 14, blink = Date.now() % 1000 < 600, m = away > 1800 ? 'КАМЕРЫ СМОТРЯТ НА ВАС' : away > 600 ? 'ВЕРНИТЕСЬ НА ПОСТ' : 'ПОСТОРОННИХ НЕ ОБНАРУЖЕНО'
        box(0, y0 - 5, W, 1, K.v); box(0, y0 - 4, W, 20, K.y); text('ОПЕРАТОР ОТСУТСТВУЕТ: ' + hms(away), 8, y0, blink ? K.l : K.r); text(m, W - wide(m) - 8, y0, K.v)
        if (mad > 1) hiss(0, 0, W, H, 0.025 * mad * S.noise / 100); if (shake > 0) box(0, int(0, H), W, 3, K.r)
    }
    return { reset, update, draw, get state() { return { stage: mem.part, mem, log } } }
})()
