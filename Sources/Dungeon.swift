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
        // A crystal ball on a clawed stand: purple mist swirling inside; brighter and faster while Claude gazes.
        let bc = x0 + X[.orb]!, bs = shake(w, .orb), g = w.gazeT
        let power = g.map { CGFloat(min(1, $0 / 1.2)) * (($0 > 4.6) ? CGFloat(max(0, (5.2 - $0) / 0.6)) : 1) } ?? 0
        put(p, pixelArt("d.stand", 12, 6) { x, y in
            if y >= 4 { return x >= 1 && x <= 10 ? 0x5A3A20 : nil }                                           // foot
            if y >= 2 { return x >= 3 && x <= 8 ? 0x6A4A2A : nil }
            if y == 1 { return x == 1 || x == 10 || (x >= 3 && x <= 8) ? 0xC9A24A : nil }                     // gold claws
            return x == 0 || x == 2 || x == 9 || x == 11 ? 0xC9A24A : nil
        }, bc - 6 + bs)
        if power > 0 { p.c.setFillColor(rgb(0xB88AF8).copy(alpha: 0.18 * power)!); p.c.fillEllipse(in: CGRect(x: bc - 12 + bs, y: p.groundY - 25, width: 24, height: 22)) }
        put(p, pixelArt("d.ball", 14, 14) { x, y in
            guard inEllipse(x, y, 7, 7, 7, 7) else { return nil }
            return inEllipse(x, y, 7, 7, 6, 6) ? 0x2A1E4A : 0x6A5A9A
        }, bc - 7 + bs, 5)
        let spin = t * (0.9 + 3 * Double(power))
        for k in 0..<9 {                                                                                      // the mist
            let a = spin + Double(k) * 0.7, r = 1.5 + Double(k % 3) * 1.4
            p.px(bc - 0.5 + bs + CGFloat(cos(a) * r).rounded(), 11.5 + CGFloat(sin(a) * r * 0.8).rounded(), 1, 1, [0xB88AF8, 0x8A5AD8, 0xE0C8FF][k % 3], 0.6 + 0.4 * power)
        }
        p.px(bc - 4 + bs, 15, 2, 2, 0xFFFFFF, 0.75); p.px(bc - 2 + bs, 16, 1, 1, 0xFFFFFF, 0.5)                   // a shine on the glass
        if let g, g > 2.8 && g < 4 {                                                                           // the vision: a flash and stars
            let u = CGFloat((g - 2.8) / 1.2)
            p.c.setFillColor(rgb(0xFFF4FF).copy(alpha: 0.5 * (1 - u))!); p.c.fillEllipse(in: CGRect(x: bc - 6 + bs, y: p.groundY - 18, width: 12, height: 12))
            for k in 0..<8 {
                let a = Double(k) / 8 * 2 * .pi, d = 8 + u * 8
                p.px(bc + (CGFloat(cos(a)) * d).rounded(), 12 + (CGFloat(sin(a)) * d * 0.6).rounded(), 1, 1, k % 2 == 0 ? 0xE0C8FF : 0xFFF4B0, 1 - u)
            }
        }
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
        // The sword in the stone: a boulder, the blade glowing blue, a gold guard, a gem in the pommel. Claude heaves at
        // it; it wobbles; now and then it comes free, rises in a shaft of gold light and slides back once Claude leaves.
        let sc = x0 + X[.sword]!, ss = shake(w, .sword), st = w.swordT ?? 0
        let pulling = w.swordT != nil && st < 3, rise: CGFloat = (w.swordFree && st >= 3) ? CGFloat(min(1, (st - 3) / 0.6)) * 2 : 0
        let wob = pulling ? CGFloat(Int(st * 18) % 2) * 0.5 : 0
        if rise > 0 {                                                                                          // a shaft of light
            p.px(sc - 4 + ss, 8, 8, 22, 0xFFE07A, 0.14 * rise / 2); p.px(sc - 2 + ss, 8, 4, 22, 0xFFF4B0, 0.18 * rise / 2)
        }
        let glow = 0.55 + 0.25 * CGFloat(sin(t * 2.2)), sx = sc + ss + wob
        p.px(sx - 2, 8 + rise, 5, 14, 0x6FC8FF, 0.16 * glow)                                                   // the blade's glow
        p.px(sx - 1, 8 + rise, 2, 13, 0xD8E8F0); p.px(sx, 8 + rise, 1, 13, 0xA8C4D8); p.px(sx - 1, 21 + rise, 1, 1, 0xFFFFFF, glow)
        p.px(sx - 1, 8 + rise, 2, 1, 0x9AB8CC)
        p.px(sx - 5, 20.5 + rise, 10, 1.5, 0xE8C25A); p.px(sx - 5, 20.5 + rise, 1, 1.5, 0xFFE08A); p.px(sx + 4, 20.5 + rise, 1, 1.5, 0xB8902A)   // guard
        p.px(sx - 1, 22 + rise, 2, 4, 0x3A5AA8); p.px(sx - 1, 23 + rise, 2, 0.5, 0x5A7AC8)                       // grip
        p.px(sx - 1.5, 26 + rise, 3, 2, 0xD83A4A); p.px(sx - 1, 27 + rise, 1, 1, 0xFF9AA8)                       // pommel gem
        put(p, pixelArt("d.stone", 32, 11) { x, y in
            let top = 11 - y, hgt = 10 * sqrt(max(0, 1 - pow((Double(x) + 0.5 - 16) / 16, 2))) + Double(hash3(x / 4, 2, 2) % 2)
            guard Double(top) <= hgt else { return nil }
            if x >= 15 && x <= 16 && top >= Int(hgt) - 1 { return 0x2A2826 }                                    // the slot
            if hash3(x, y, 11) % 9 == 0 { return 0x5E7A4A }                                                      // moss
            return [0x8A867E, 0x7A766E, 0x6E6A62][Int(hash3(x / 3, y / 2, 4) % 3)]
        }, sc - 16 + ss)
        if pulling && Int(st * 6) % 3 == 0 { for k in 0..<3 { p.px(sc - 6 + CGFloat(k) * 6 + ss, 9 + CGFloat(k % 2), 1, 1, 0x9A968E, 0.7) } }   // grit
        if rise > 0 {
            for k in 0..<8 {
                let a = Double(k) / 8 * 2 * .pi + t, d = 6 + CGFloat(st - 3).truncatingRemainder(dividingBy: 1.2) * 8
                p.px(sc + (CGFloat(cos(a)) * d).rounded(), 16 + rise / 2 + (CGFloat(sin(a)) * d * 0.5).rounded(), 1, 1, k % 2 == 0 ? 0xFFE07A : 0xFFFFFF, 0.9)
            }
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
        // An open treasure chest on the hoard, behind the dragon's head: full of gold, glinting.
        let oc = gx - 50
        put(p, chestBody(), oc, 3)
        p.px(oc + 1, 15, 16, 7, 0x4A2E14); p.px(oc + 1, 21, 16, 1, 0x6A4220); p.px(oc + 2, 15, 1, 7, 0x3A3E46); p.px(oc + 15, 15, 1, 7, 0x3A3E46)
        for k in 0..<8 { p.px(oc + 1 + CGFloat(k) * 2, 9 + CGFloat(k % 2), 2, 1.5, [0xF2C84A, 0xFFE07A, 0xE8B030][k % 3]) }
        p.px(oc + 1, 10, 16, 6, 0xFFE07A, 0.15 + 0.05 * CGFloat(sin(t * 2)))
        for k in 0..<4 {
            let u = CGFloat((t * 0.5 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px(oc + 3 + CGFloat(k) * 4, 11 + u * 12, 1, 1, 0xFFF4B0, 1 - u)
        }
        dragonTail(p, dl, 3 + breath, t, awake: (w.dragonT ?? 0) > 2.45)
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

    private static func chestBody() -> CGImage? {
        pixelArt("d.chestBody", 18, 6) { x, _ in
            if x == 2 || x == 15 { return 0x4A4E56 }
            if x >= 8 && x <= 9 { return 0xE8C23D }
            return x % 4 == 0 ? 0x6A4220 : 0x8A5A2A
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
            return nil
        }
    }

    /// The dragon's long tail: from its back, over the hoard and down onto the floor, spikes along the top, a tan
    /// underside, a spade at the tip. Cached in six poses; it swishes now and then and lashes when the dragon wakes.
    private static func dragonTail(_ p: Pen, _ dl: CGFloat, _ base: CGFloat, _ t: Double, awake: Bool) {
        let swish = awake ? (sin(t * 9) + 1) * 2.5 : (fmod(t, 6) < 1.2 ? sin(fmod(t, 6) / 1.2 * .pi) * 3 : 0)
        let k = max(0, min(5, Int(swish.rounded())))
        put(p, pixelArt("d.tail\(k)", 58, 24) { x, y in
            let a = (2.0, 12.0), b = (28.0, 6.0), c = (50.0, 22.0 - Double(k))
            func at(_ s: Double) -> (Double, Double) {
                let u = 1 - s; return (u * u * a.0 + 2 * u * s * b.0 + s * s * c.0, u * u * a.1 + 2 * u * s * b.1 + s * s * c.1)
            }
            var best = 99.0, bestS = 0.0, below = false
            for i in 0...60 {
                let s = Double(i) / 60, q = at(s), d = hypot(Double(x) + 0.5 - q.0, Double(y) + 0.5 - q.1)
                if d < best { best = d; bestS = s; below = Double(y) + 0.5 > q.1 }
            }
            let r = 3.4 - bestS * 2.4
            if best <= r { return below && best > r * 0.35 ? 0xD89850 : (bestS < 0.5 && !below ? 0x9A2420 : 0xC0302A) }
            let q = at(bestS)                                                                                    // spikes on top
            if !below && bestS < 0.85 && Int(bestS * 60) % 7 == 3 && best <= r + 2 && abs(Double(x) + 0.5 - q.0) < 1 { return 0xE07040 }
            let tip = (c.0 + 3, c.1)                                                                              // the spade
            if abs(Double(x) + 0.5 - tip.0) + abs(Double(y) + 0.5 - tip.1) * 0.8 <= 3.2 && Double(x) > c.0 - 1 { return 0xB82A24 }
            return nil
        }, dl + 56, 0)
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
