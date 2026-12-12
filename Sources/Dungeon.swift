import CoreGraphics

// MARK: Dungeon: an original fantasy dungeon. Big pixels (one texel = 1 pt = 2 x 2 device pixels), every object
// with a selective outline: its own colour darkened on the bottom/right edge, lightened on the top/left. Most of
// the stage stays black; torches light warm pools of brick wall that flicker. Still things are drawn once into
// sprites; only what moves (flames, smoke, water, glints, the bat) is drawn each frame.

extension Scenery {
    /// A sprite `w` x `h` texels (1 pt each); `f(x, y)` gives each texel's colour, y counted from the top.
    /// With `outline`, edge texels are shaded: darker toward the bottom/right, lighter toward the top/left.
    static func pixelArt(_ key: String, _ w: Int, _ h: Int, outline: Bool = true, _ f: (Int, Int) -> UInt32?) -> CGImage? {
        sprite(key, CGFloat(w), CGFloat(h)) { q in
            var g = [[UInt32?]](repeating: [UInt32?](repeating: nil, count: w), count: h)
            for y in 0..<h { for x in 0..<w { g[y][x] = f(x, y) } }
            func on(_ x: Int, _ y: Int) -> Bool { x >= 0 && y >= 0 && x < w && y < h && g[y][x] != nil }
            for y in 0..<h {
                for x in 0..<w {
                    guard var c = g[y][x] else { continue }
                    if outline {
                        if !on(x, y + 1) || !on(x + 1, y) { c = shade(c, 0.55) } else if !on(x, y - 1) || !on(x - 1, y) { c = shade(c, 1.22) }
                    }
                    q.px(CGFloat(x), CGFloat(h - 1 - y), 1, 1, c)
                }
            }
        }
    }

    private static func inEllipse(_ x: Int, _ y: Int, _ cx: Double, _ cy: Double, _ rx: Double, _ ry: Double) -> Bool {
        let dx = (Double(x) + 0.5 - cx) / rx, dy = (Double(y) + 0.5 - cy) / ry
        return dx * dx + dy * dy <= 1
    }

    /// True when (x, y) lies within `r` of the quadratic curve a-b-c.
    private static func nearCurve(_ x: Int, _ y: Int, _ a: (Double, Double), _ b: (Double, Double), _ c: (Double, Double),
                                  _ r: (Double) -> Double) -> Bool {
        for i in 0...24 {
            let s = Double(i) / 24, u = 1 - s
            let px = u * u * a.0 + 2 * u * s * b.0 + s * s * c.0, py = u * u * a.1 + 2 * u * s * b.1 + s * s * c.1
            let dx = Double(x) + 0.5 - px, dy = Double(y) + 0.5 - py
            if dx * dx + dy * dy <= r(s) * r(s) { return true }
        }
        return false
    }

    // MARK: The world

    static func dungeon(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        // Torches light warm pools of brick wall; everything else stays dark.
        let torches: [(CGFloat, CGFloat)] = [(X[.tree]!, 28), (300, 19), (440, 19), (560, 19), (690, 19), (805, 19)]
        for (i, (tx, ty)) in torches.enumerated() {
            let fl = 0.82 + 0.12 * CGFloat(sin(t * 7.3 + Double(i) * 2.1)) + 0.06 * CGFloat(sin(t * 17 + Double(i)))
            p.c.setAlpha(fl); put(p, wallGlow(), x0 + tx - 35, max(0, ty - 22)); p.c.setAlpha(1)
        }
        p.c.setAlpha(0.45 + 0.05 * CGFloat(sin(t * 2))); put(p, wallGlow(), x0 + X[.dragon]! - 35, 0); p.c.setAlpha(1)   // the hoard's glow
        // The ceiling: stalactites along the top, a drip now and then.
        put(p, sprite("d.ceiling", 1004, 4) { q in
            for i in 0..<70 {
                let x = CGFloat(Int(hash3(i, 5, 5) % 1000)), len = 1 + Int(hash3(i, 6, 6) % 4)
                for k in 0..<len { q.px(x + CGFloat(k) * 0.5, 4 - CGFloat(len - k), CGFloat(len - k) + 1 - CGFloat(k), CGFloat(len - k), k == 0 ? 0x3A3634 : 0x2A2624) }
            }
        }, x0, 26)
        for d in 0..<3 {
            let dx = x0 + [180.0, 520, 760][d], u = (t / 3.5 + Double(d) * 0.37).truncatingRemainder(dividingBy: 1)
            if u < 0.7 { p.px(dx, 26 - CGFloat(pow(u / 0.7, 2)) * 26, 1, 1, 0x7AB8D8, 0.7) }
        }
        // The floor: worn flagstones.
        put(p, sprite("d.floor", 1004, 1.5) { q in
            for i in 0..<1004 {
                let stone = Int(hash3(i / 7, 2, 2) % 3), joint = i % 7 == 0
                q.px(CGFloat(i), 0, 1, 1, joint ? 0x1E1C1A : [0x4A4642, 0x56524C, 0x403C38][stone])
                if !joint && hash3(i, 3, 3) % 5 == 0 { q.px(CGFloat(i), 1, 1, 0.5, 0x6A6660) }
            }
        }, x0, -1)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Tall: a stone pillar with a torch on top.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("d.pillar", 14, 26) { x, y in
            if y <= 2 { return x >= 0 && x <= 13 ? (y == 0 ? 0x9A968E : 0x86827A) : nil }                     // capital
            if y >= 24 { return x >= 0 && x <= 13 ? 0x7A766E : nil }                                          // base
            guard x >= 2 && x <= 11 else { return nil }
            if (y - 3) % 6 == 5 { return 0x55524C }                                                              // mortar
            return x <= 4 ? 0xA8A49C : x <= 8 ? 0x8A867E : 0x6E6A64
        }, tx - 7 + dx)
        flame(p, tx + dx, 26, t, seed: 0)
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 20, w: 8, h: 4) }
        // Home: Claude's room in the wall: stone blocks, an arched door, a barred window, a banner, battlements.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        put(p, pixelArt("d.room", 64, 26) { x, y in
            let top = 26 - y
            if top >= 22 { return (x / 4) % 2 == 0 ? 0x7A766E : nil }                                         // battlements
            if x >= 13 && x <= 22 && top <= 17 {                                                                // the door, arched
                let r = Double(x) + 0.5 - 17.75, arch = top <= 14 || r * r + Double((top - 14) * (top - 14)) * 1.2 <= 25
                if arch { return nil }
            }
            if x >= 36 && x <= 45 && top >= 7 && top <= 14 { return nil }                                       // the window
            let row = top / 3, off = row % 2 == 0 ? 0 : 3, joint = top % 3 == 0 || (x + off) % 7 == 0
            if joint { return 0x3E3A36 }
            return [0x6E6A62, 0x7A766E, 0x66625A, 0x726E66][Int(hash3((x + off) / 7, row, 9) % 4)]
        }, hx)
        put(p, pixelArt("d.door", 10, 17) { x, y in                                                              // the door
            let top = 17 - y, r = Double(x) + 0.5 - 4.75
            guard top <= 14 || r * r + Double((top - 14) * (top - 14)) * 1.2 <= 25 else { return nil }
            if top == 4 || top == 11 { return 0x3A3E46 }                                                         // iron bands
            if x == 7 && top == 8 { return 0xC9A24A }                                                            // ring
            return x % 3 == 0 ? 0x5A3A20 : 0x7A5230
        }, hx + 13 + hd)
        if w.doorOpen { p.px(hx + 13 + hd, 0, 10, 14, 0x0A0806) }
        p.px(hx + 36, 7, 10, 8, 0x14100C)                                                                         // the window
        p.px(hx + 40, 8, 1.5, 2.5, 0xF2E0B0, 0.6 + 0.2 * CGFloat(sin(t * 5)))                                    // a candle inside
        p.px(hx + 39, 7, 3.5, 4, 0xF2A33C, 0.12)
        for bx in [38.0, 41, 44] { p.px(hx + CGFloat(bx), 7, 1, 8, 0x3A3E46) }                                    // bars
        put(p, pixelArt("d.banner", 7, 12) { x, y in                                                             // a banner
            if y >= 10 && (x + y) % 2 == 1 { return nil }                                                        // the swallowtail
            if x == 0 || x == 6 { return 0xC9A24A }
            return abs(x - 3) == (y / 2) % 4 ? 0xE8C25A : 0x5A2A8A
        }, hx + 52, 10)
        homeState(p, hx, w, t, windows: [36], wy: 7, chimney: (41, 16))
        // The giant twenty-sided die, resting in the open.
        let dc = x0 + X[.die]!, ds = shake(w, .die)
        if let r = w.dieT, r > 0.6 && r < 2.4 {
            let u = (r - 0.6) / 1.8, hop = CGFloat(sin(u * .pi)) * 11
            p.c.setFillColor(rgb(0x000000).copy(alpha: 0.4)!); p.c.fillEllipse(in: CGRect(x: dc - 6 + hop * 0.2, y: p.groundY - 1, width: 12 - hop * 0.4, height: 2))
            putTurned(p, d20Sprite(), dc - 8 + ds, (hop * 2).rounded() / 2, quarter: Int(r / 0.15))
        } else { put(p, d20Sprite(), dc - 8 + ds) }
        if let r = w.dieT, r >= 2.4 && r < 2.8 {                                                               // it lands with a puff
            let u = CGFloat((r - 2.4) / 0.4)
            for k in 0..<4 { p.px(dc - 10 - u * 4 + CGFloat(k) * 7 + u * CGFloat(k) * 2.5, 0.5 + u * 2, 2, 1, 0x6A6660, 0.6 * (1 - u)) }
        }
        if let r = w.dieT, w.crit, r >= 2.4 {                                                                   // a critical success
            let u = CGFloat((r - 2.4) / 1.4)
            p.px(dc - 7, 1, 14, 14, 0xFFE07A, 0.35 * max(0, 1 - u * 1.5))                                    // the die flashes gold
            for k in 0..<14 {
                let a = Double(k) / 14 * 2 * .pi, d = 6 + u * 18
                p.px(dc + (CGFloat(cos(a)) * d).rounded(), 8 + (CGFloat(sin(a)) * d * 0.55).rounded(), 2, 2, k % 2 == 0 ? 0xFFE07A : 0xFFFFFF, max(0, 1 - u))
            }
        }
        if w.dieT == nil && fmod(t, 7) < 0.6 { let u = CGFloat(fmod(t, 7) / 0.6); p.px(dc - 5 + ds + u * 9, 3 + u * 9, 1, 1, 0xFFFFFF, 0.9) }   // a gleam
        // Water: an underground channel with glowing cave fish, a stone bridge with steps.
        let rc = x0 + X[.river]!, half = World.width[.river]! / 2
        p.px(rc - half, 0, half * 2, 2.5, 0x123A44); p.px(rc - half, 2, half * 2, 0.5, 0x2A6A78)
        for k in 0..<3 {
            let fx = rc - half + 8 + (CGFloat(k) * 31 + CGFloat(t * (5 + Double(k)))).truncatingRemainder(dividingBy: half * 2 - 16)
            p.px(fx, 0.5 + CGFloat(k % 2), 2, 1, 0x6FF2E0, 0.8); p.px(fx - 1, 0.5 + CGFloat(k % 2), 1, 1, 0x6FF2E0, 0.35)
        }
        put(p, sprite("d.bridge", 132, 4.5) { q in
            for i in 0..<104 {
                let x = 14 + CGFloat(i), joint = i % 6 == 0
                q.px(x, 2, 1, 1, joint ? 0x2E2A26 : 0x5E5A52); q.px(x, 3, 1, 1, joint ? 0x2E2A26 : (hash3(i, 1, 1) % 3 == 0 ? 0x8A867E : 0x7A766E))
            }
            for k in 0..<3 {
                let hgt = CGFloat(k + 1) * 4 / 3
                for sx in [2 + CGFloat(k) * 4, 126 - CGFloat(k) * 4] { q.px(sx, 0, 4, hgt, 0x6E6A62); q.px(sx, hgt - 1, 4, 1, 0x8A867E); q.px(sx + 3, 0, 1, hgt, 0x4A4640) }
            }
            for px in [14.0, 64, 114] { q.px(CGFloat(px), 0, 4, 2, 0x55524C); q.px(CGFloat(px), 0, 1, 2, 0x6E6A62) }
        }, rc - 66, 0)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 1, 0x6FF2E0, 0.6 * (1 - CGFloat(r))) }
        // Two chests: one is a mimic. Now and then its lid lifts a crack and teeth show.
        let cc = x0 + X[.chests]!, cs = shake(w, .chests)
        let ct = w.chestT, realOpen = ct.map { !w.mimic && $0 > 0.8 && $0 < 4.4 } ?? false
        let mimicOpen = ct.map { w.mimic && $0 > 0.8 && $0 < 3.7 } ?? false
        put(p, chestBody(), cc - 22 + cs)
        if realOpen {                                                                                         // treasure!
            p.px(cc - 21 + cs, 5, 16, 2, 0x1A0E06)
            for k in 0..<8 { p.px(cc - 20 + cs + CGFloat(k) * 2, 6 + CGFloat(k % 2), 2, 1, [0xF2C84A, 0xFFE07A, 0xE8B030][k % 3]) }
            let r = ct! - 0.8, glow = CGFloat(min(1, r / 0.3))
            p.px(cc - 21 + cs, 7, 16, 6, 0xFFE07A, 0.18 * glow)
            for k in 0..<5 {
                let u = CGFloat((r * 0.7 + Double(k) / 5).truncatingRemainder(dividingBy: 1))
                p.px(cc - 19 + cs + CGFloat(k) * 3, 7 + u * 12, 1, 1, 0xFFF4B0, glow * (1 - u))
            }
            p.px(cc - 21 + cs, 9, 16, 7, 0x4A2E14); p.px(cc - 21 + cs, 15, 16, 1, 0x6A4220)              // the lid, swung up: its inside
            p.px(cc - 20 + cs, 9, 1, 7, 0x3A3E46); p.px(cc - 7 + cs, 9, 1, 7, 0x3A3E46)
        } else { put(p, chestLid(), cc - 22 + cs, 6) }
        let mx = cc + 4 + cs
        put(p, chestBody(), mx)
        if mimicOpen {                                                                                        // the mimic
            let r = ct! - 0.8, gape = 2 + (r < 0.25 ? CGFloat(r / 0.25) * 4 : 3 + CGFloat(abs(sin(r * 7))) * 2)
            p.px(mx + 1, 6, 16, gape, 0x4A0A12)
            for k in 0..<8 { p.px(mx + 1 + CGFloat(k) * 2, 6, 1, 1, 0xF4F1EA); p.px(mx + 2 + CGFloat(k) * 2, 5 + gape, 1, 1, 0xF4F1EA) }   // teeth
            let wag = CGFloat(sin(r * 9)) * 1.5                                                                      // the tongue, out toward Claude
            p.px(mx + 14, 6.5, 6, 1.5, 0xE8506A); p.px(mx + 19, 6.5 + wag * 0.5, 3, 1.5, 0xE8506A); p.px(mx + 21, 7 + wag, 2, 1, 0xC83A54)
            put(p, chestLid(), mx, 6 + gape)
            p.px(mx + 5, 8 + gape, 2, 2, 0xF2D040); p.px(mx + 11, 8 + gape, 2, 2, 0xF2D040)                   // eyes on the lid
            p.px(mx + 6, 8 + gape, 1, 1, 0x1A0606); p.px(mx + 12, 8 + gape, 1, 1, 0x1A0606)
        } else {
            let twitch = fmod(t, 13) > 12.5
            put(p, chestLid(), mx, 6 + (twitch ? 1.5 : 0))
            if twitch { for k in 0..<4 { p.px(mx + 2 + CGFloat(k) * 3, 6, 1, 1, 0xF4F1EA) }; p.px(mx, 6, 16, 0.5, 0x2A0A0A) }
        }
        // The hoard and the dragon asleep on it: breathing, smoke from its nose, glinting gold.
        let gx = x0 + X[.dragon]!
        put(p, hoardSprite(), gx - 50)
        for k in 0..<7 {
            let gxk = gx - 40 + CGFloat(Int(hash3(k, Int(t / 1.7), 4) % 80)), gyk = 1 + CGFloat(Int(hash3(k, Int(t / 1.7), 8) % 6))
            let a = CGFloat(max(0, sin((t / 1.7).truncatingRemainder(dividingBy: 1) * .pi)))
            p.px(gxk, gyk, 1, 1, 0xFFFFF0, a); p.px(gxk - 1, gyk, 3, 1, 0xFFF4B0, a * 0.3); p.px(gxk, gyk - 1, 1, 3, 0xFFF4B0, a * 0.3)
        }
        let breath = sin(t * 0.8) > 0.2 ? 1.0 : 0 as CGFloat
        let dl = gx - 36
        put(p, dragonSprite(), dl, 3 + breath)
        for j in 0..<3 {                                                                                         // smoke
            let u = (t * 0.25 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(dl + 2 - CGFloat(u) * 8, 9 + breath + CGFloat(u) * 9, 2 + CGFloat(u) * 2, 2, 0x8A8680, 0.45 * (1 - CGFloat(u)))
        }
        let awake = (w.dragonT ?? 0) > 2.45
        if awake {                                                                                                // one eye opens
            p.px(dl + 9, 3 + breath + 7, 3, 1, 0xF2D040); p.px(dl + 10, 3 + breath + 7, 1, 1, 0x1A0606)
            p.px(dl + 9, 3 + breath + 8, 3, 0.5, 0x8E2220)
            if let d = w.dragonT, d < 3.2 {                                                                      // and snorts
                let u = CGFloat((d - 2.45) / 0.75)
                p.px(dl - 2 - u * 10, 6 + breath + u * 3, 3 + u * 3, 2, 0x9A968E, 0.7 * (1 - u))
            }
        }
        for i in 0..<3 where !awake {                                                                            // z z z
            let u = (t * 0.4 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            zee(p, dl + 4 + CGFloat(u) * 6, 22 + CGFloat(u) * 5, 0.7 * (1 - CGFloat(u)))
        }
        // Wall torches.
        for (i, (tx2, ty)) in torches.dropFirst().enumerated() {
            p.px(x0 + tx2 - 1, ty - 3, 2, 3, 0x5A3A20); p.px(x0 + tx2 - 2, ty - 0.5, 4, 1, 0x3A3E46)
            flame(p, x0 + tx2, ty + 0.5, t, seed: i + 1)
        }
    }

    /// Puts a sprite turned by `quarter` quarter turns about its centre (crisp: right angles only).
    private static func putTurned(_ p: Pen, _ img: CGImage?, _ x: CGFloat, _ y: CGFloat, quarter: Int) {
        guard let img else { return }
        let w = CGFloat(img.width) / 2, h = CGFloat(img.height) / 2
        p.c.saveGState(); p.c.interpolationQuality = .none
        p.c.translateBy(x: (x * 2).rounded() / 2 + w / 2, y: ((p.groundY - y) * 2).rounded() / 2 - h / 2)
        p.c.rotate(by: CGFloat(quarter % 4) * .pi / 2); p.c.scaleBy(x: 1, y: -1)
        p.c.draw(img, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h))
        p.c.restoreGState()
    }

    /// A small fire: a bowl of flame texels, flickering.
    private static func flame(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ t: Double, seed: Int) {
        let f = Int(t * 9) + seed * 7
        p.px(x - 2, y, 4, 1, 0x3A3E46)
        for k in 0..<4 {
            let h = CGFloat(2 + hash3(k, f, seed) % 3) - (k == 0 || k == 3 ? 1 : 0)
            p.px(x - 2 + CGFloat(k), y + 1, 1, h, 0xE8642A); p.px(x - 2 + CGFloat(k), y + 1, 1, max(1, h - 1), 0xF2A33C)
        }
        p.px(x - 1, y + 1, 2, 1, 0xFFE08A)
        if hash3(f, seed, 3) % 4 == 0 { p.px(x - 1 + CGFloat(hash3(f, 1, seed) % 3), y + 5, 1, 1, 0xFFD06A, 0.8) }   // a spark
    }

    /// A pool of lit brick wall, brightest at the top middle, fading out.
    private static func wallGlow() -> CGImage? {
        sprite("d.glow", 70, 30) { q in
            for y in 0..<30 {
                for x in 0..<70 {
                    let dx = Double(x - 35) / 35, dy = Double(y - 22) / 26
                    let k = max(0, 1 - sqrt(dx * dx + dy * dy)), lit = pow(k, 1.5)
                    guard lit > 0.02 else { continue }
                    let row = y / 3, off = row % 2 == 0 ? 0 : 3, joint = y % 3 == 0 || (x + off) % 7 == 0
                    let base: UInt32 = joint ? 0x1E1A16 : [0x5A4E44, 0x66584C, 0x52463E][Int(hash3((x + off) / 7, row, 3) % 3)]
                    q.px(CGFloat(x), CGFloat(y), 1, 1, base, CGFloat(lit))
                }
            }
        }
    }

    private static func d20Sprite() -> CGImage? {
        // A twenty-sided die seen face-on: a hexagon, a central upward triangle, the faces round it shaded by
        // how much they face the light (top left), edges picked out. A gold mark instead of a number.
        pixelArt("d.d20", 16, 16) { x, y in
            let fx = Double(x) + 0.5, fy = Double(y) + 0.5
            let corners = [(8.0, 0.0), (15.5, 4.0), (15.5, 12.0), (8.0, 16.0), (0.5, 12.0), (0.5, 4.0)]
            func side(_ a: (Double, Double), _ b: (Double, Double)) -> Double { (b.0 - a.0) * (fy - a.1) - (b.1 - a.1) * (fx - a.0) }
            for i in 0..<6 where side(corners[i], corners[(i + 1) % 6]) < 0 { return nil }
            let p1 = (8.0, 4.0), p2 = (2.8, 12.0), p3 = (13.2, 12.0)
            func seg(_ a: (Double, Double), _ b: (Double, Double)) -> Double {
                let s = max(0, min(1, ((fx - a.0) * (b.0 - a.0) + (fy - a.1) * (b.1 - a.1)) / ((b.0 - a.0) * (b.0 - a.0) + (b.1 - a.1) * (b.1 - a.1))))
                return hypot(fx - (a.0 + s * (b.0 - a.0)), fy - (a.1 + s * (b.1 - a.1)))
            }
            let edges = [(p1, p2), (p2, p3), (p3, p1), (p1, corners[5]), (p1, corners[1]), (p1, corners[0]), (p2, corners[5]),
                         (p2, corners[4]), (p2, corners[3]), (p3, corners[1]), (p3, corners[2]), (p3, corners[3])]
            if edges.contains(where: { seg($0.0, $0.1) < 0.36 }) { return 0xC4A8F8 }
            let inCentre = side(p1, p2) <= 0 && side(p2, p3) <= 0 && side(p3, p1) <= 0
            if inCentre { return abs(fx - 8) < 1.1 && abs(fy - 9.3) < 1.1 ? 0xE8C25A : 0x9A6AE8 }
            if fy < 6 { return fx < 8 ? 0x8A5ADC : 0x7A4AC8 }
            if fy > 12 { return 0x4A2A88 }
            return fx < 8 ? 0x6E3EBC : 0x5A2EA0
        }
    }

    private static func chestBody() -> CGImage? {
        pixelArt("d.chestBody", 18, 6) { x, _ in
            if x == 2 || x == 15 { return 0x4A4E56 }
            if x >= 8 && x <= 9 { return 0xE8C23D }
            return x % 4 == 0 ? 0x6A4220 : 0x8A5A2A
        }
    }

    private static func chestLid() -> CGImage? {
        pixelArt("d.chestLid", 18, 5) { x, y in
            if y == 0 && (x == 0 || x == 17) { return nil }
            if x == 2 || x == 15 { return 0x4A4E56 }
            if x >= 8 && x <= 9 && y >= 3 { return 0xE8C23D }
            return y == 0 ? 0x9A6A32 : 0x8A5A2A
        }
    }

    private static func hoardSprite() -> CGImage? {
        pixelArt("d.hoard", 100, 12) { x, y in
            let top = 12 - y, hgt = 11 * sqrt(max(0, 1 - pow((Double(x) + 0.5 - 50) / 50, 2))) + Double(hash3(x / 3, 1, 1) % 2)
            guard Double(top) <= hgt else { return nil }
            let h = hash3(x, y, 77) % 40
            if h == 0 { return 0xD83A4A } else if h == 1 { return 0x3A8AE8 } else if h == 2 { return 0x3AC87A }         // gems
            return [0xF2C84A, 0xE8B030, 0xD89820, 0xFFE07A, 0xE8B030][Int(hash3(x, y, 5) % 5)]
        }
    }

    /// The dragon, curled up asleep facing left: a scaled red body, a folded wing, back spikes, horns, a tail that
    /// wraps round the front with a spade tip.
    private static func dragonSprite() -> CGImage? {
        pixelArt("d.dragon", 72, 24) { x, y in
            let red: UInt32 = 0xC0302A, dark: UInt32 = 0x8E2220, belly: UInt32 = 0xE0A458, horn: UInt32 = 0xE8DCC0
            // the head, resting on its paw
            if inEllipse(x, y, 10.5, 17, 7.5, 4.6) || (x >= 1 && x <= 7 && y >= 16 && y <= 21) {
                if (x == 9 || x == 10 || x == 11) && y == 16 { return 0x2A0A0A }                                  // closed eye
                if x == 2 && y == 17 { return 0x2A0A0A }                                                          // nostril
                if y >= 20 { return belly }
                return y <= 14 ? dark : red
            }
            // horns sweeping back
            for (a, b) in [((13.0, 13.5), (19.0, 9.5)), ((10.5, 13.0), (14.0, 9.0))] {
                let s = max(0, min(1, ((Double(x) - a.0) * (b.0 - a.0) + (Double(y) - a.1) * (b.1 - a.1)) / ((b.0 - a.0) * (b.0 - a.0) + (b.1 - a.1) * (b.1 - a.1))))
                let px = a.0 + s * (b.0 - a.0), py = a.1 + s * (b.1 - a.1)
                if hypot(Double(x) + 0.5 - px, Double(y) + 0.5 - py) <= 0.85 - s * 0.35 { return s > 0.6 ? horn : 0xC8BCA0 }
            }
            // a paw under the chin, claws out
            if x >= 14 && x <= 20 && y >= 20 && y <= 23 { return y == 23 && x % 2 == 0 ? horn : red }
            // the wing, folded on the back
            let inWing: Bool = {
                func side(_ p1: (Double, Double), _ p2: (Double, Double)) -> Double {
                    (p2.0 - p1.0) * (Double(y) + 0.5 - p1.1) - (p2.1 - p1.1) * (Double(x) + 0.5 - p1.0)
                }
                let a = (30.0, 7.0), b = (54.0, 1.5), c = (58.0, 11.0), d = (36.0, 12.0)
                return side(a, b) >= 0 && side(b, c) >= 0 && side(c, d) >= 0 && side(d, a) >= 0
            }()
            if inWing {
                let bone = abs(Double(y) - (1.5 + (Double(x) - 54) * -0.45)) < 0.7 && x <= 54 || abs(Double(x) - 54 + (Double(y) - 1.5) * 0.4) < 0.7
                return bone ? 0x4A0E14 : (y < 6 ? 0x8A2030 : 0x6E1A28)
            }
            // the neck
            if nearCurve(x, y, (30, 13), (22, 10), (13, 15), { _ in 4.6 }) { return y <= 11 ? dark : red }
            if x >= 14 && x <= 32 && y >= 16 && y <= 22 { return 0x6E1A18 }                                     // tucked in, in shadow
            // the body, with back spikes
            if inEllipse(x, y, 44, 15, 20, 8) {
                if y >= 19 && x < 52 { return belly }
                let scale = (x + y * 2) % 6 == 0 && y < 18
                let c: UInt32 = y < 11 ? dark : red
                return scale ? shade(c, 0.82) : c
            }
            if x >= 30 && x <= 60 && x % 5 == 0 {
                let topY = 15 - 8 * sqrt(max(0, 1 - pow((Double(x) + 0.5 - 44) / 20, 2)))
                if Double(y) >= topY - 3 && Double(y) < topY { return 0xE07040 }
            }
            // the tail, curling round the front, a spade at the tip
            if nearCurve(x, y, (62, 16), (73, 23), (44, 22), { s in 3.2 - s * 2 }) { return red }
            if x >= 36 && x <= 44 && y >= 19 && y <= 23 && abs(Double(x) - 40) + abs(Double(y) - 21) <= 3 { return 0xE07040 }
            return nil
        }
    }

    /// A bat: hanging asleep (folded), or flying with flapping wings.
    static func bat(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        if !flying {
            p.px(x, y - 4, 2, 4, 0x3A2E3E); p.px(x - 0.5, y - 4, 3, 1, 0x4A3A4E); p.px(x + 0.5, y, 1, 0.5, 0x6A5A6E)
            return
        }
        p.px(x, y, 2, 2, 0x3A2E3E); p.px(x + 0.4, y + 0.6, 0.5, 0.5, 0xE84F4F)
        p.px(x - 3, y + (up ? 1.5 : 0), 3, 1, 0x4A3A4E); p.px(x + 2, y + (up ? 1.5 : 0), 3, 1, 0x4A3A4E)
    }

    /// The portcullis at the dungeon's mouth: a stone arch, iron bars with spiked feet, a chain.
    static func portcullis(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("d.gate", 34, 28, outline: false) { x, y in
            let top = 28 - y
            if x <= 3 || x >= 30 { return (top / 3 + x) % 2 == 0 ? 0x7A766E : 0x6E6A62 }                          // pillars
            if top >= 24 { return (x / 4 + top) % 2 == 0 ? 0x7A766E : 0x6E6A62 }                                // lintel
            if (x - 4) % 4 == 1 { return top == 0 ? nil : (top == 1 ? 0x8A8E96 : 0x5A5E66) }                   // bars, spiked
            if (x - 4) % 4 == 2 && top >= 1 { return 0x3A3E46 }
            if top == 8 || top == 16 || top == 22 { return 0x4A4E56 }                                           // cross bars
            return 0x08080A                                                                                       // the dark beyond
        }, cx - 17 + shake(w, .hedge))
        for k in 0..<5 { p.px(cx + 15, 23 - CGFloat(k) * 1.6, 1, 1, k % 2 == 0 ? 0x8A8E96 : 0x5A5E66) }           // a chain
    }
}
