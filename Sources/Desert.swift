import CoreGraphics
import Foundation

// MARK: Desert ruins: an original sun-washed desert. A banded blue sky, far hazy mesas with a lone tower, pale
// dunes, then sandstone ruins in big pixels (one texel = 1 pt), lit from the upper left: a stone gate, an obelisk,
// a half-buried temple (home), a dais, the big dune, a broken bridge over a dry gully, five carved steles. The
// ruins carry carved runes (our own set) that can wake and glow gold. Cloth banners and a loose silk ribbon ride
// the wind; a fennec fox and a lizard live here; a falcon perches on the obelisk.

private enum Dz {
    static let stoneHi: UInt32 = 0xF2D49A, stoneMid: UInt32 = 0xDDB477, stoneLo: UInt32 = 0xBC8E56, stoneDeep: UInt32 = 0x93653C
    static let carve: UInt32 = 0x7A5230
    static let sandHi: UInt32 = 0xF8E2A8, sandMid: UInt32 = 0xEDC883, sandLo: UInt32 = 0xD9AA66, slip: UInt32 = 0xCD945A
    static let gold: UInt32 = 0xFFC840, goldCore: UInt32 = 0xFFF3C4, goldHalo: UInt32 = 0xFFE9A0
    /// Our runes, 3 x 5 texels each: a sun, a wanderer, a river, a gate, a star, a seed.
    static let runes: [[String]] = [
        [".#.", "###", "#.#", "###", ".#."],
        [".#.", "###", ".#.", "#.#", "#.#"],
        ["#..", "##.", ".#.", ".##", "..#"],
        ["###", "#.#", "#.#", "#.#", "#.#"],
        ["#.#", ".#.", "###", ".#.", "#.#"],
        [".#.", "#.#", "#.#", ".#.", "###"],
    ]
    static func rune(_ k: Int, _ x: Int, _ y: Int, at gx: Int, _ gy: Int) -> Bool {
        let c = x - gx, r = y - gy
        guard c >= 0 && c < 3 && r >= 0 && r < 5 else { return false }
        return Array(runes[k][r])[c] == "#"
    }
    /// The wall clock, for life that must not restart when Claude's mood changes (the fox, the lizard, the ribbon).
    static var clock: Double { Date().timeIntervalSinceReferenceDate }
    /// Where the wake of the steles has reached: it starts at the first stele and runs left along the ruins.
    static let wakeStart = 3.2, wakeSpeed: CGFloat = 350, wakeOff = 6.4
}

extension Scenery {
    /// How brightly the runes of a ruin at stage `x` glow while the steles are awake (0...1).
    private static func wake(_ w: WorldState, _ x: CGFloat) -> CGFloat {
        guard let r = w.runeT, w.runeAwake, let s = World.fixedX[.steles] else { return 0 }
        let at = Dz.wakeStart + Double((s - 32 - x) / Dz.wakeSpeed)
        return CGFloat(min(seg(r, at, at + 0.25), 1 - seg(r, Dz.wakeOff, Dz.wakeOff + 1)))
    }

    /// A rune glowing gold over its carving; `top` is the height of its top row: a warm bloom, an amber rim round
    /// each stroke, the strokes themselves near white.
    private static func glow(_ p: Pen, _ k: Int, _ x: CGFloat, _ top: CGFloat, _ g: CGFloat) {
        guard g > 0.01 else { return }
        p.c.setFillColor(rgb(0xFFD25A).copy(alpha: 0.4 * g)!)
        p.c.fillEllipse(in: CGRect(x: x - 3.5, y: p.groundY - top - 3.5, width: 10, height: 11))
        let on = (0..<5).flatMap { r in Dz.runes[k][r].enumerated().filter { $0.element == "#" }.map { (CGFloat($0.offset), CGFloat(r)) } }
        for (c, r) in on { p.px(x + c - 1, top - r - 1, 3, 3, 0xFFA82A, 0.5 * g) }
        for (c, r) in on { p.px(x + c, top - r, 1, 1, c == 1 ? 0xFFFFFF : Dz.goldCore, g) }
    }

    // MARK: The world

    static func desert(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, now = Dz.clock
        // The sky: bands of blue, palest at the horizon, a little dither where they meet.
        put(p, sprite("z.sky", 1004, 30) { q in
            let stops: [(Double, Double, Double)] = [(0x3A, 0x7C, 0xCE), (0x5C, 0x9C, 0xDE), (0x92, 0xC2, 0xEC), (0xD2, 0xE6, 0xF0)]
            for y in 0..<60 {                                                                                     // device rows, smooth
                let f = Double(59 - y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = UInt32(a.0 + (b.0 - a.0) * k) << 16 | UInt32(a.1 + (b.1 - a.1) * k) << 8 | UInt32(a.2 + (b.2 - a.2) * k)
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
        }, x0, 0)
        // The sun crosses the sky with the hours.
        let cal = Calendar.current.dateComponents([.hour, .minute], from: Date())
        let hour = Double(cal.hour ?? 12) + Double(cal.minute ?? 0) / 60
        let sx = x0 + 60 + CGFloat((min(19, max(5, hour)) - 5) / 14) * 884
        for (r, a) in [(9.0, 0.1), (6.5, 0.2)] as [(CGFloat, CGFloat)] {
            p.c.setFillColor(rgb(0xFFF6D0).copy(alpha: a)!); p.c.fillEllipse(in: CGRect(x: sx - r, y: p.groundY - 22 - r, width: r * 2, height: r * 2))
        }
        for (dy, half) in [(-3, 1), (-2, 2), (-1, 3), (0, 3), (1, 3), (2, 2), (3, 1)] as [(CGFloat, CGFloat)] {
            p.px(sx - half, 22 + dy, half * 2, 1, abs(dy) == 3 || half < 2 ? 0xFFF0C0 : 0xFFFCEC)
        }
        // Wisps of high cloud drifting with the wind.
        for k in 0..<3 {
            let len = CGFloat([34, 22, 46][k]), speed = [1.6, 2.4, 1.1][k]
            let cx = x0 + CGFloat((now * speed + Double(k) * 377).truncatingRemainder(dividingBy: 1100)) - 60, cy = CGFloat([26, 23, 27][k])
            p.px(cx, cy, len, 1, 0xFFFFFF, 0.75); p.px(cx + len * 0.2, cy - 1, len * 0.55, 1, 0xE4EEF8, 0.7)
        }
        // Far mesas in the haze, and a lone ruined tower on one of them.
        put(p, sprite("z.far", 1004, 14) { q in
            let mesas: [(CGFloat, CGFloat, CGFloat)] = [(10, 150, 8), (220, 300, 5), (370, 470, 10), (530, 650, 6), (700, 760, 4), (810, 990, 11)]
            for (a, b, h) in mesas {
                for x in Int(a)..<Int(b) {
                    let fx = CGFloat(x), edge = min((fx - a) * 1.5, (b - fx) * 1.5), hh = min(h, edge + 1).rounded()
                    q.px(fx, 0, 1, hh, fx - a < (b - a) * 0.35 ? 0xC2BEDC : 0xACA8CC)                             // lit, shaded
                    if hh == h { q.px(fx, h - 1, 1, 1, 0xD0CCE6); q.px(fx, h - 4, 1, 1, 0xB8B4D4) }               // rim, strata
                }
            }
            q.px(588, 5, 4, 8, 0xA4A8C6); q.px(588, 5, 1, 8, 0xB4B8D2)                                          // the tower
            q.px(588, 13, 1, 1, 0xA4A8C6); q.px(590, 13, 1, 1, 0xA4A8C6); q.px(591, 12, 1, 1, 0xA4A8C6)
            q.px(589.5, 9, 1, 2, 0x8A8EAE)
        }, x0, 0)
        let tg = wake(w, 590)
        if tg > 0 {                                                                                           // its beacon wakes
            p.px(x0 + 587, 12, 6, 4, Dz.goldHalo, 0.35 * tg); p.px(x0 + 589, 14, 2, 1, Dz.goldCore, tg)
            for k in 0..<6 {
                let a = Double(k) / 6 * 2 * .pi + t, d = 3 + CGFloat(fmod(t * 2, 1)) * 3
                p.px(x0 + 589.5 + (CGFloat(cos(a)) * d).rounded(), 14 + (CGFloat(sin(a)) * d * 0.6).rounded(), 1, 1, Dz.gold, tg * 0.8)
            }
        }
        // Pale dunes between the mesas and the ruins.
        put(p, sprite("z.dunes", 1004, 7) { q in
            func h(_ x: Double) -> Double { max(0.5, min(7, 3.2 + 2.2 * sin(x * 0.012 + 1) + 1.4 * sin(x * 0.029 + 2) + 0.8 * sin(x * 0.067))) }
            for x in 0..<1004 {
                let hh = h(Double(x)), slope = h(Double(x) + 1) - h(Double(x) - 1), top = Int(hh.rounded())
                for y in 0..<top {
                    let c: UInt32 = y == top - 1 ? (slope >= 0 ? 0xFAE8BC : 0xE0BC84) : slope > 0.04 ? 0xF0D49A : slope < -0.04 ? 0xD6AE76 : 0xE6C78E
                    q.px(CGFloat(x), CGFloat(y), 1, 1, c)
                }
            }
        }, x0, 0)
        // The sand underfoot.
        put(p, sprite("z.ground", 1004, 1.5) { q in
            for i in 0..<1004 {
                let h = hash3(i, 4, 4) % 7
                q.px(CGFloat(i), 0, 1, 1.5, h == 0 ? Dz.sandLo : h == 1 ? Dz.sandHi : Dz.sandMid)
            }
        }, x0, -1)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        obelisk(p, x0 + X[.tree]!, w, t)
        temple(p, x0 + X[.cottage]!, w, t, now: now)
        dais(p, x0 + X[.dais]!, w, t)
        dune(p, x0, x0 + X[.dune]!, w, t, now: now)
        brokenBridge(p, x0 + X[.river]!, w, t, now: now)
        steles(p, x0, x0 + X[.steles]!, w, t)
        fennec(p, x0 + 948, now)
        silk(p, x0, now)
    }

    /// The hiding spot: a stone gate standing alone, its two doors shut, a ring carved on them, cloth banners hanging
    /// from the lintel and a drift of sand against it.
    static func stoneGate(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("z.gate", 30, 24) { x, y in
            let drift = 2 + Double(x) / 29 * 2.5
            if Double(23 - y) < drift - 0.5 { return y == Int(23.5 - drift) + 1 ? Dz.sandHi : Dz.sandMid }        // the drift
            if y <= 3 {                                                                                            // the lintel
                if y == 0 && x >= 27 { return nil }                                                               // a chip
                return y == 0 ? Dz.stoneHi : y == 3 ? Dz.stoneLo : (hash3(x, y, 21) % 6 == 0 ? Dz.stoneLo : Dz.stoneMid)
            }
            if (x >= 2 && x <= 6) || (x >= 23 && x <= 27) {                                                       // the jambs
                if (y - 4) % 6 == 5 { return Dz.stoneLo }
                return x == 2 || x == 23 ? Dz.stoneHi : x == 6 || x == 27 ? Dz.stoneLo : Dz.stoneMid
            }
            guard x >= 7 && x <= 22 else { return nil }
            if y == 4 { return Dz.stoneDeep }                                                                      // shadow under the lintel
            if x == 14 || x == 15 { return x == 14 ? Dz.stoneDeep : Dz.stoneLo }                                  // the doors' seam
            let d = hypot(Double(x) + 0.5 - 15, Double(y) + 0.5 - 13.5)
            if (d > 4.3 && d < 5.4) || Dz.rune(0, x, y, at: 13, 11) { return Dz.carve }                          // ring and sun
            if hash3(x, y, 22) % 11 == 0 { return Dz.stoneLo }                                                     // pits
            return x <= 8 ? Dz.stoneHi : Dz.stoneMid
        }, cx - 15 + dx)
        glow(p, 0, cx - 2 + dx, 12, wake(w, cx))
        // Banners from the lintel's ends, pushed by the wind.
        for (bx, body, trim, phase) in [(cx - 13, 0xB8452E, 0xE8B04A, 0.0), (cx + 10, 0x34449A, 0xE8DCC0, 1.3)] as [(CGFloat, UInt32, UInt32, Double)] {
            for k in 0..<13 {
                let kk = Double(k), off = CGFloat((kk * 0.28 + sin(t * 2.6 - kk * 0.45 + phase) * kk * 0.1).rounded())
                let y = 19 - CGFloat(k), x = bx + dx + off
                if k == 12 { p.px(x, y, 1, 1, body); p.px(x + 2, y, 1, 1, body); continue }                     // swallowtail
                p.px(x, y, 3, 1, body); p.px(x + 1, y, 1, 1, k % 4 == 1 ? trim : body)
                p.px(x + 2, y, 1, 1, shade(body, 0.8))
            }
        }
    }

    /// The tall thing: an obelisk with a gilded tip, three runes down its lit face, a red ribbon tied under the tip.
    private static func obelisk(_ p: Pen, _ tx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), ox = tx - 6 + dx
        put(p, pixelArt("z.obelisk", 12, 26) { x, y in
            if y <= 3 {                                                                                            // the tip
                let half = [0.5, 1.5, 2.5, 2.5][y]
                guard abs(Double(x) - 5.5) <= half + 0.01 else { return nil }
                return y == 0 ? 0xFFF0B0 : x <= 5 ? 0xF6D86A : 0xC89A38
            }
            if y >= 24 { return y == 24 ? Dz.stoneHi : Dz.stoneMid }                                               // plinth
            let l = 3 - (y - 4) / 10, r = 8 + (y - 4) / 10
            guard x >= l && x <= r else { return nil }
            if x == r && y >= 14 && y <= 16 { return nil }                                                         // a chipped edge
            if Dz.rune(1, x, y, at: 4, 6) || Dz.rune(4, x, y, at: 4, 12) || Dz.rune(2, x, y, at: 4, 18) { return Dz.carve }
            if hash3(x, y, 31) % 13 == 0 { return Dz.stoneLo }
            return x <= l + 1 ? Dz.stoneHi : x >= r - 1 ? Dz.stoneLo : Dz.stoneMid
        }, ox)
        p.px(ox - 2, 0, 16, 1, Dz.sandMid); p.px(ox - 1, 1, 14, 0.6, Dz.sandHi)                                   // sand round the foot
        let g = wake(w, tx)
        for (k, top) in [(1, 19), (4, 13), (2, 7)] as [(Int, CGFloat)] { glow(p, k, ox + 4, top, g) }
        // The ribbon, tied under the tip, streaming in the wind.
        p.px(ox + 8, 20, 1, 1, 0x8A2A1A)
        for k in 0..<18 {
            let kk = Double(k), y = 20 + CGFloat((sin(t * 3.2 - kk * 0.5) * (0.3 + kk * 0.09) - kk * 0.12).rounded())
            p.px(ox + 9 + CGFloat(k), y, 1, 1, 0xC8402A)
            if k < 12 { p.px(ox + 9 + CGFloat(k), y + 1, 1, 1, 0xE86A48) }
        }
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 26, w: 8, h: 4) }                                   // up on the tip
    }

    /// Home: a temple half-buried in sand: a pediment with a sun rune (its right corner broken), columns, a stone door,
    /// two niches that light up when Claude is in, a fallen column drum where a lizard suns itself.
    private static func temple(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double, now: Double) {
        let hx = cx - 32, hd = shake(w, .cottage)
        put(p, pixelArt("z.temple", 64, 24) { x, y in
            let fx = Double(x) + 0.5
            let driftR = max(0, (fx - 34) * 0.32), driftL = max(0, 3.5 - fx * 0.45), drift = max(driftR, driftL)
            if Double(23 - y) < drift - 0.3 {                                                                      // sand against it
                let topRow = Int((23.7 - drift).rounded(.up))
                return y == topRow ? Dz.sandHi : (hash3(x, y, 41) % 5 == 0 ? Dz.sandLo : Dz.sandMid)
            }
            if y <= 5 {                                                                                            // pediment
                let half = 4 + Double(y) * 4.4
                guard abs(fx - 32) <= half else { return nil }
                if x >= 50 && y >= 3 && y <= 5 && x - 50 > 5 - y { return nil }                                   // broken corner
                if abs(fx - 32) > half - 1.2 { return fx < 32 ? Dz.stoneHi : Dz.stoneLo }                          // raking cornice
                if Dz.rune(0, x, y, at: 31, 1) { return Dz.carve }
                return Dz.stoneMid
            }
            guard x >= 3 && x <= 60 else { return nil }
            if y <= 8 { return y == 6 ? Dz.stoneHi : y == 8 ? Dz.stoneLo : (x % 3 == 0 ? Dz.carve : Dz.stoneMid) }   // entablature
            for (c0, c1) in [(6, 9), (24, 27), (41, 43), (56, 59)] where x >= c0 - (y == 9 ? 1 : 0) && x <= c1 + (y == 9 ? 1 : 0) {
                if y == 9 { return Dz.stoneHi }                                                                    // capitals
                return x == c0 ? Dz.stoneHi : x == c1 ? Dz.stoneLo : (x - c0) % 2 == 1 ? Dz.stoneMid : shade(Dz.stoneMid, 0.94)
            }
            if x >= 12 && x <= 21 && y >= 10 { return Dz.stoneDeep }                                               // doorway
            if ((x >= 30 && x <= 39) || (x >= 45 && x <= 54)) && y >= 9 && y <= 17 { return 0x5A3A22 }           // niches
            let row = (y - 9) / 3, off = row % 2 == 0 ? 0 : 3
            return (y - 9) % 3 == 2 || (x + off) % 6 == 0 ? Dz.stoneDeep : Dz.stoneLo                            // back wall
        }, hx + hd)
        if !w.lit { for nx in [30.0, 45] { p.px(hx + hd + CGFloat(nx) + 3, 7, 3, 4, 0x8A5A34); p.px(hx + hd + CGFloat(nx) + 4, 11, 1, 1, 0x8A5A34) } }   // jars in the niches
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x2A1A10 : Dz.stoneMid)                                        // the door
        if !w.doorOpen {
            p.px(hx + 12 + hd, 0, 1, 13, Dz.stoneHi); p.px(hx + 21 + hd, 0, 1, 13, Dz.stoneLo); p.px(hx + 16.5 + hd, 0, 1, 13, Dz.stoneLo)
            for r in 0..<5 { for (c, ch) in Dz.runes[3][r].enumerated() where ch == "#" { p.px(hx + 13.5 + hd + CGFloat(c), 10 - CGFloat(r), 1, 1, Dz.carve) } }
        }
        homeState(p, hx + hd, w, t, windows: [30, 45], wy: 6, chimney: (31, 24))
        glow(p, 0, hx + hd + 31, 22, wake(w, cx))
        // A fallen column drum, and the lizard that lives on it.
        let fx = hx + 66
        put(p, pixelArt("z.drum", 11, 4) { x, y in
            if x <= 2 { return y == 0 || y == 3 ? (x == 0 ? nil : Dz.stoneMid) : (x == 0 ? Dz.stoneMid : Dz.stoneHi) }   // its round end
            return y == 0 ? Dz.stoneHi : y == 3 ? Dz.stoneLo : (x % 3 == 0 ? shade(Dz.stoneMid, 0.92) : Dz.stoneMid)
        }, fx)
        lizard(p, fx + 3, 4, now)
    }

    /// A lizard basking: now and then three push-ups and a tail flick; now and then a dash along the drum and back.
    private static func lizard(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ now: Double) {
        let ph = now.truncatingRemainder(dividingBy: 14)
        let dash: CGFloat = ph < 9 ? 0 : ph < 9.4 ? CGFloat((ph - 9) / 0.4) * 4 : ph < 12 ? 4 : ph < 12.4 ? 4 - CGFloat((ph - 12) / 0.4) * 4 : 0
        let lx = x + dash.rounded(), bob: CGFloat = ph > 4 && ph < 5.2 && Int(ph * 5) % 2 == 0 ? 1 : 0
        let face: CGFloat = ph >= 12 && ph < 12.4 ? -1 : 1
        let body: UInt32 = 0x8E9A4A, dark: UInt32 = 0x5E6A2E
        p.px(lx + 1, y + bob, 3, 1, body); p.px(lx + 2, y + bob, 1, 1, dark)                                        // body, a spot
        p.px(face > 0 ? lx + 4 : lx - 1, y + bob, 2, 1, 0x9EAA5A)                                                  // head
        p.px(face > 0 ? lx + 5 : lx - 1, y + bob + 0.5, 0.5, 0.5, 0x1A1A10)
        let flick: CGFloat = ph > 5.2 && ph < 5.8 ? 0.5 : 0
        p.px(face > 0 ? lx - 2 : lx + 4, y + flick, 3, 0.5, dark)                                                  // tail
        p.px(lx + 1, y - 0.5 + bob, 0.5, 0.5, dark); p.px(lx + 3.5, y - 0.5 + bob, 0.5, 0.5, dark)                // feet
    }

    /// The dais where Claude meditates: a low stone platform with steps, two broken column stumps, a seed rune on
    /// the left stump that glows while Claude meditates.
    private static func dais(_ p: Pen, _ dx: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("z.dais", 44, 9) { x, y in
            if x >= 4 && x <= 8 && y <= 5 {                                                                        // left stump
                if y == 0 && (x == 4 || x == 7) { return nil }
                if Dz.rune(5, x, y, at: 5, 1) { return Dz.carve }
                return x == 4 ? Dz.stoneHi : x == 8 ? Dz.stoneLo : Dz.stoneMid
            }
            if x >= 35 && x <= 38 && y >= 3 && y <= 5 {                                                            // right stump
                if y == 3 && x >= 37 { return nil }
                return x == 35 ? Dz.stoneHi : x == 38 ? Dz.stoneLo : Dz.stoneMid
            }
            if y == 8 && (x >= 1 && x <= 42) { return x <= 3 || x >= 40 ? Dz.stoneLo : Dz.stoneMid }            // the lower step
            if y >= 6 && x >= 4 && x <= 39 {
                if y == 6 { return x % 7 == 0 ? Dz.stoneMid : Dz.stoneHi }                                         // flagstones
                return x % 6 == 0 ? Dz.stoneLo : Dz.stoneMid
            }
            if y >= 7 && x >= 36 && x <= 42 { return Dz.sandMid }                                                  // sand on the right
            return nil
        }, dx - 22)
        let g = max(wake(w, dx), w.templeGlow ? 0.55 + 0.25 * CGFloat(sin(t * 1.6)) : 0)
        glow(p, 5, dx - 17, 7, g)
        if w.templeGlow {                                                                                      // motes of gold rising
            for k in 0..<6 {
                let u = CGFloat((t * 0.18 + Double(k) / 6).truncatingRemainder(dividingBy: 1))
                p.px(dx - 12 + CGFloat(k) * 5 + CGFloat(sin(t + Double(k))) * 1.5, 4 + u * 22, 1, 1, Dz.goldHalo, 0.8 * sin(u * .pi))
            }
        }
    }

    /// The big dune: wind ripples on the long lit slope, a sharp crest smoking with blown sand, the slip face in
    /// shade. Claude's slide leaves a track; sand sprays behind it and puffs up where it lands.
    private static func dune(_ p: Pen, _ x0: CGFloat, _ dc: CGFloat, _ w: WorldState, _ t: Double, now: Double) {
        put(p, sprite("z.dune", 125, 10) { q in
            for i in 0..<125 {
                let u = CGFloat(i) - 70 + 0.5, h = World.duneHeight(u), top = Int(h.rounded())
                for y in 0..<top {
                    var c: UInt32
                    if u <= World.duneCrest {
                        let f = Double(y) + sin(Double(u) * 0.35) * 0.6 - Double(u) * 0.05
                        let m = f - 3 * (f / 3).rounded(.down)
                        c = y == top - 1 ? Dz.sandHi : m < 0.6 ? Dz.sandLo : m < 1.3 ? Dz.sandHi : Dz.sandMid
                    } else {
                        c = y == top - 1 ? 0xB67A48 : CGFloat(y) > h * 0.5 ? Dz.slip : 0xD8A468
                    }
                    q.px(CGFloat(i), CGFloat(y), 1, 1, c)
                }
            }
        }, dc - 70)
        let crest = dc + World.duneCrest
        for k in 0..<7 {                                                                                        // blown off the crest
            let u = CGFloat((now * 0.7 + Double(k) / 7).truncatingRemainder(dividingBy: 1))
            p.px(crest + u * 15, World.duneTop + CGFloat(sin(Double(u) * .pi)) * 1.5 - u * 4, 1, 0.5, Dz.sandHi, 0.65 * (1 - u))
        }
        guard let st = w.slideT, st > Director.slideCrouch else { return }
        let cx = x0 + w.claudeX, fade = CGFloat(max(0, 1 - (w.slideLand ?? 0) / 3))
        var x = crest + 2
        while x < min(cx - 4, dc + World.duneFoot) {                                                            // the track
            p.px(x, World.lift(x - x0) - 0.5, 1, 1, 0xA86A3C, 0.55 * fade); x += 1
        }
        if w.slideLand == nil {                                                                                 // spray
            for k in 0..<9 {
                let a = CGFloat((t * 3 + Double(k) / 9).truncatingRemainder(dividingBy: 1))
                let gx = cx - 9 - a * 14
                p.px(gx, World.lift(gx - x0) + 1 + CGFloat(sin(Double(a) * .pi)) * 5, 1, 1, k % 2 == 0 ? Dz.sandHi : Dz.sandMid, 0.85 * (1 - a))
            }
        } else if let l = w.slideLand, l < 0.6 {                                                                 // the landing puff
            let k = CGFloat(l / 0.6)
            for j in 0..<6 {
                let a = Double(j) / 5 * .pi
                p.px(cx + CGFloat(cos(a)) * (4 + k * 9), CGFloat(sin(a)) * (1 + k * 4), 1.5, 1, Dz.sandHi, 0.8 * (1 - k))
            }
        }
    }

    /// The broken bridge: a stone arch bridge over a dry, cracked gully, a span missing near the middle; sand pours
    /// through the gap onto a little cone below.
    private static func brokenBridge(_ p: Pen, _ rc: CGFloat, _ w: WorldState, _ t: Double, now: Double) {
        let half = World.width[.river]! / 2
        put(p, pixelArt("z.bed", Int(half * 2), 2, outline: false) { x, y in                                     // the dry bed
            if y == 0 { return hash3(x, 2, 51) % 5 == 0 ? 0xA8805A : 0xC49A6A }
            return hash3(x / 3, 3, 52) % 4 == 0 || hash3(x, 9, 53) % 6 == 0 ? 0x7A5638 : 0x9A7250
        }, rc - half, -1)
        let gap = World.bridgeGap! - rc + 66                                                                       // in sprite texels
        put(p, pixelArt("z.bridge", 132, 4) { x, y in
            let fx = Double(x) + 0.5, inGully = abs(fx - 66) < Double(half)
            if y <= 1 && abs(fx - gap) < (y == 0 ? 5.5 : 4.5) + (hash3(y, 5, 5) % 2 == 0 ? 0 : 0.6) {           // the gap
                return inGully && y == 1 ? 0x5A3A24 : nil
            }
            if y <= 1 {
                guard x >= 14 - (y == 0 ? 0 : 1) && x <= 117 + (y == 0 ? 0 : 1) else {                          // steps up
                    let s = x < 14 ? x : 131 - x
                    return (y == 1 && s >= 6) ? Dz.stoneMid : nil
                }
                return y == 0 ? (x % 5 == 0 ? Dz.stoneMid : Dz.stoneHi) : (x % 5 == 0 ? Dz.stoneDeep : Dz.stoneMid)
            }
            if x < 14 || x > 117 { let s = x < 14 ? x : 131 - x; return s >= 2 + (3 - y) * 2 ? Dz.stoneMid : nil }   // lower steps
            for pc in [32.0, 62, 98] {                                                                             // piers and arch springs
                let d = abs(fx - pc)
                if d <= 3 || (y == 2 && d <= 6) { return fx < pc - 1 ? Dz.stoneHi : fx > pc + 1 ? Dz.stoneLo : Dz.stoneMid }
            }
            if !inGully { return y == 2 ? Dz.stoneLo : Dz.stoneMid }                                               // abutments
            return y == 2 ? 0x6A4428 : 0x5A3A24                                                                    // the shadowed gully
        }, rc - 66, 0)
        for k in 0..<17 {                                                                                       // a low parapet
            let bx = rc - 51 + CGFloat(k) * 6.2
            guard abs(bx + 1.5 - World.bridgeGap!) > 8 else { continue }
            p.px(bx, 4, 3, 1.2, Dz.stoneMid); p.px(bx, 4, 1, 1.2, Dz.stoneHi); p.px(bx + 2, 4, 1, 1.2, Dz.stoneLo)
        }
        let g = wake(w, rc)
        if g > 0 { p.px(rc - 52, 3.5, 104, 0.5, Dz.gold, g * 0.8) }                                                // the wake runs along it
        // Sand pours through the gap from both broken edges onto a cone below.
        let gx = rc - 66 + gap
        p.px(gx - 3, 0, 6, 0.6, Dz.sandMid); p.px(gx - 1.5, 0.6, 3, 0.6, Dz.sandHi)
        for (sx, sp) in [(gx - 4.5, 6.0), (gx + 3.5, 7.0)] as [(CGFloat, Double)] {
            p.px(sx, 0, 1, 3, Dz.sandMid, 0.55)
            for k in 0..<4 {
                let u = CGFloat((now * sp / 3.5 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
                p.px(sx + (hash3(k, Int(now * sp), 3) % 2 == 0 ? 0 : 0.5), 3 - u * 3, 0.5, 0.5, Dz.sandHi, 0.9)
            }
        }
        for (bx, bw) in [(-30.0, 3.0), (-24, 2), (36, 2)] as [(CGFloat, CGFloat)] { p.px(rc + bx, 0, bw, 1.5, Dz.stoneLo); p.px(rc + bx, 1, bw - 1, 0.5, Dz.stoneMid) }   // rubble
    }

    /// Five carved steles: a palm on the first wakes its rune; one time in twenty all five wake, one after another,
    /// and the wake runs left through every ruin to the gate, a line of light along the ground.
    private static func steles(_ p: Pen, _ x0: CGFloat, _ sc: CGFloat, _ w: WorldState, _ t: Double) {
        let offs: [CGFloat] = [-32, -16, 0, 16, 32], hs = [14, 19, 23, 18, 13], ws = [7, 8, 9, 8, 7], runeOf = [4, 1, 0, 2, 5]
        let r = w.runeT ?? -1, awake = w.runeAwake
        let off = awake ? 1 - CGFloat(seg(r, Dz.wakeOff, Dz.wakeOff + 1)) : 1 - CGFloat(seg(r, 1.6, 2.4))
        p.px(sc - 40, 0, 82, 1, Dz.sandMid); p.px(sc - 37, 1, 76, 0.6, Dz.sandHi)
        for i in 0..<5 {
            let h = hs[i], wd = ws[i], broken = i == 1 || i == 4, rx = wd / 2 - 1, ry = h / 3
            let sx = sc + offs[i] - CGFloat(wd) / 2
            put(p, pixelArt("z.stele\(i)", wd, h) { x, y in
                let fx = Double(x) + 0.5
                if broken {
                    if Double(y) < 2 + (fx / Double(wd)) * 2.5 + Double(hash3(x, i, 61) % 2) { return nil }       // a slanting break
                } else if y < 3, !inEllipse(x, y, Double(wd) / 2, 3.2, Double(wd) / 2, 3.2) { return nil }      // a rounded top
                if Dz.rune(runeOf[i], x, y, at: rx, ry) { return Dz.carve }
                if hash3(x, y, 60 + i) % 9 == 0 { return Dz.stoneLo }
                return x <= 1 ? Dz.stoneHi : x >= wd - 2 ? Dz.stoneLo : Dz.stoneMid
            }, sx)
            var g = wake(w, sc + offs[i])
            if r >= 0 {
                let touch = CGFloat(seg(r, 0.3, 1.3))
                g = max(g, i == 0 ? touch * off : awake ? CGFloat(seg(r, 1.6 + 0.3 * Double(i), 1.8 + 0.3 * Double(i))) * off : 0)
            }
            glow(p, runeOf[i], sx + CGFloat(rx), CGFloat(h - 1 - ry), g)
            if awake && g > 0.01 {                                                                              // a pillar of light
                p.px(sc + offs[i] - 2, CGFloat(h), 4, 30 - CGFloat(h), Dz.goldHalo, 0.12 * g)
                p.px(sc + offs[i] - 0.5, CGFloat(h), 1, 30 - CGFloat(h), 0xFFFBE8, 0.35 * g)
            }
        }
        // The line of light running left along the ground, and gold motes over the steles while they are awake.
        guard awake, r > Dz.wakeStart else { return }
        let front = sc - 32 - CGFloat(r - Dz.wakeStart) * Dz.wakeSpeed
        if front > x0 + 20 {
            p.px(front - 3, 0, 6, 1, Dz.gold, 0.9); p.px(front - 8, 0, 16, 3, Dz.goldHalo, 0.22)
        }
        for k in 0..<8 {
            let u = CGFloat((t * 0.3 + Double(k) / 8).truncatingRemainder(dividingBy: 1))
            p.px(sc - 36 + CGFloat(k) * 10, 6 + u * 20, 1, 1, Dz.goldHalo, off * 0.8 * sin(u * .pi))
        }
    }

    /// A fennec fox's burrow: every half minute or so two big ears come up, then the head looks about; every other
    /// time the fox climbs out, sits by the hole with its tail round its feet, then pops back in.
    private static func fennec(_ p: Pen, _ x: CGFloat, _ now: Double) {
        put(p, pixelArt("z.burrow", 14, 3) { x, y in
            let h = 3 - abs(Double(x) - 6.5) * 0.42
            guard Double(3 - y) <= h else { return nil }
            if x >= 5 && x <= 8 && y >= 1 { return 0x4A2E1C }                                                       // the hole
            return y == 0 || Double(3 - y) > h - 1 ? Dz.sandHi : Dz.sandMid
        }, x - 7)
        let ph = now.truncatingRemainder(dividingBy: 26), out = Int(now / 26) % 2 == 0
        let fur: UInt32 = 0xE2B47A, pale: UInt32 = 0xF4E0C0, ear: UInt32 = 0xE8A08A, ink: UInt32 = 0x2A1A14
        func head(_ hx: CGFloat, _ hy: CGFloat, look: CGFloat, twitch: Bool) {
            p.px(hx, hy, 5, 3, fur); p.px(hx + (look > 0 ? 3 : 0), hy, 2, 1, pale)                                  // head, muzzle
            p.px(look > 0 ? hx + 5 : hx - 1, hy + 0.5, 1, 1, ink)                                                   // nose
            p.px(hx + (look > 0 ? 3 : 1), hy + 1.5, 1, 1, ink)                                                      // eye
            p.px(hx, hy + 3, 2, twitch ? 2 : 3, fur); p.px(hx + 3, hy + 3, 2, 3, fur)                              // big ears
            p.px(hx + 0.5, hy + 3.5, 1, twitch ? 1 : 2, ear); p.px(hx + 3.5, hy + 3.5, 1, 2, ear)
        }
        let look: CGFloat = Int(ph / 1.5) % 2 == 0 ? 1 : -1, twitch = Int(ph * 3) % 7 == 0
        if ph >= 3 && ph < 3.6 {                                                                                // ears first
            let k = CGFloat((ph - 3) / 0.6) * 3
            p.px(x - 2.5, 1 + k - 3, 2, 3, fur); p.px(x + 0.5, 1 + k - 3, 2, 3, fur)
            p.px(x - 2.5, 0, 6, 1.5, 0x4A2E1C)
        } else if ph >= 3.6 && (ph < 9 || (!out && ph < 9.4)) {                                                // peeking
            let sink: CGFloat = ph >= 9 ? CGFloat((ph - 9) / 0.4) * 4 : 0
            p.c.saveGState(); p.c.clip(to: CGRect(x: x - 10, y: p.groundY - 30, width: 20, height: 29))
            head(x - 2.5, 1 - sink, look: look, twitch: twitch); p.c.restoreGState()
        } else if out && ph >= 9 && ph < 16.4 {                                                                 // out, sitting
            let sx = x + 7
            p.px(sx, 0, 4, 3, fur); p.px(sx + 2, 0.5, 2, 2, pale)                                                   // body, chest
            p.px(sx - 4, 0, 4, 1.5, fur); p.px(sx - 5, 0, 2, 1.5, 0x5A3A2A)                                        // tail, dark tip
            head(sx - 0.5, 3, look: look, twitch: twitch)
        }
    }

    /// Now and then a loose silk ribbon is carried across the sky by the wind.
    private static func silk(_ p: Pen, _ x0: CGFloat, _ now: Double) {
        let ph = now.truncatingRemainder(dividingBy: 48)
        guard ph < 15 else { return }
        let hx = x0 - 30 + CGFloat(ph) * 72, hy = 20 + CGFloat(sin(ph * 0.8)) * 3
        for k in 0..<22 {
            let kk = Double(k), y = hy + CGFloat((sin(ph * 5 - kk * 0.55) * (1 + kk * 0.08)).rounded())
            p.px(hx - CGFloat(k), y, 1, 1, 0xC8402A)
            if k < 15 { p.px(hx - CGFloat(k), y + 1, 1, 1, k % 5 == 0 ? 0xF0C048 : 0xE0603E) }
        }
    }

    /// The bird's role here: a falcon that perches on the obelisk's tip.
    static func falcon(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        let brown: UInt32 = 0x7A5636, dark: UInt32 = 0x4A3220
        if !flying {
            p.px(x, y, 2, 3, brown); p.px(x + 1, y + 0.5, 1, 2, 0xE8D8B8)                                           // body, chest
            p.px(x, y + 3, 2, 1, dark); p.px(x + 2, y + 3, 0.6, 0.6, 0xE8B84A)                                     // head, beak
            p.px(x - 1, y, 1, 1.5, dark)                                                                            // tail
            return
        }
        p.px(x, y, 3, 1.5, brown); p.px(x + 3, y + 0.5, 1, 1, dark)
        p.px(x - 2, y + (up ? 1.5 : -0.5), 3, 1, dark); p.px(x + 2, y + (up ? 1.5 : -0.5), 3, 1, dark)
    }

    /// Sand blowing along the ground.
    static func desertWind(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<10 {
            let u = (t * 0.35 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + CGFloat(u) * 1100 - 50, 0.5 + CGFloat(i % 4) * 1.2, 6, 0.5, 0xF4DCA8, 0.35 * CGFloat(sin(u * .pi)))
        }
    }
}
