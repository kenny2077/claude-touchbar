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
        // The hoard and the dragon curled up asleep on it: breathing, smoke from its nose, a tail-tip that flicks,
        // glinting gold. An open chest of gold stands on the floor beyond.
        let gx = x0 + X[.dragon]!
        put(p, hoardSprite(), gx - 65)
        for k in 0..<9 {
            let gxk = gx - 55 + CGFloat(Int(hash3(k, Int(t / 1.7), 4) % 110)), gyk = 2 + CGFloat(Int(hash3(k, Int(t / 1.7), 8) % 8))
            let a = CGFloat(max(0, sin((t / 1.7).truncatingRemainder(dividingBy: 1) * .pi)))
            p.px(gxk, gyk, 1, 1, 0xFFFFF0, a); p.px(gxk - 1, gyk, 3, 1, 0xFFF4B0, a * 0.3); p.px(gxk, gyk - 1, 1, 3, 0xFFF4B0, a * 0.3)
        }
        let oc = gx + 62                                                                                        // the open chest
        put(p, chestBody(), oc, 0)
        p.px(oc + 1, 6, 16, 7, 0x4A2E14); p.px(oc + 1, 12, 16, 1, 0x6A4220); p.px(oc + 2, 6, 1, 7, 0x3A3E46); p.px(oc + 15, 6, 1, 7, 0x3A3E46)
        for k in 0..<8 { p.px(oc + 1 + CGFloat(k) * 2, 6 + CGFloat(k % 2), 2, 1.5, [0xF2C84A, 0xFFE07A, 0xE8B030][k % 3]) }
        p.px(oc + 1, 7, 16, 6, 0xFFE07A, 0.15 + 0.05 * CGFloat(sin(t * 2)))
        for k in 0..<4 {
            let u = CGFloat((t * 0.5 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px(oc + 3 + CGFloat(k) * 4, 8 + u * 12, 1, 1, 0xFFF4B0, 1 - u)
        }
        let breath = sin(t * 0.8) > 0.2 ? 1.0 : 0 as CGFloat, base = 3 + breath
        let dl = gx - 43, awake = (w.dragonT ?? 0) > 2.45
        put(p, dragonSprite(), dl, base)
        // the tail's spade tip, by the nose: it flicks now and then, and lashes up when the dragon wakes
        let flick = awake ? (sin(t * 10) + 1) * 1.5 : (fmod(t, 6) < 1 ? sin(fmod(t, 6) * .pi) * 2 : 0)
        let tipY = base + 4 + CGFloat(flick).rounded()
        if flick > 0.5 { p.px(dl + 26, base + 4, 2, CGFloat(flick).rounded() + 1, 0xB8302A) }                  // the tail's end, lifted
        for (dy, x0, x1) in [(0, 20, 27), (1, 21, 26), (-1, 21, 26), (2, 23, 25), (-2, 23, 25)] as [(CGFloat, CGFloat, CGFloat)] {   // the spade
            p.px(dl + x0, tipY + dy, x1 - x0, 1, abs(dy) == 2 ? 0xC0402A : 0xE8743A)
            p.px(dl + x0, tipY + dy, 1, 1, 0x4A0E18)
        }
        p.px(dl + 22, tipY + 1, 2, 1, 0xF8A060)
        for j in 0..<3 {                                                                                         // smoke
            let u = (t * 0.25 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(dl + 1 - CGFloat(u) * 8, base + 5 + CGFloat(u) * 9, 2 + CGFloat(u) * 2, 2, 0x8A8680, 0.45 * (1 - CGFloat(u)))
        }
        if awake {                                                                                                // one eye opens
            p.px(dl + 9, base + 7, 5, 1, 0xF2D040); p.px(dl + 11, base + 7, 1, 1, 0x1A0606)
            p.px(dl + 8, base + 8, 7, 1, 0x86202A)
            if let d = w.dragonT, d < 3.2 {                                                                      // and snorts
                let u = CGFloat((d - 2.45) / 0.75)
                p.px(dl - 3 - u * 10, base + 5 + u * 3, 3 + u * 3, 2, 0x9A968E, 0.7 * (1 - u))
            }
        }
        for i in 0..<3 where !awake {                                                                            // z z z
            let u = (t * 0.4 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
            zee(p, dl + 4 + CGFloat(u) * 6, base + 12 + CGFloat(u) * 8, 0.7 * (1 - CGFloat(u)))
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

    /// The hoard: a wide mound of coins (each coin a lit texel over a shadowed one), gems, a crown and a goblet.
    private static func hoardSprite() -> CGImage? {
        pixelArt("d.hoard", 130, 15) { x, y in
            let top = 15 - y, fx = Double(x) + 0.5
            let hgt = 12.5 * sqrt(max(0, 1 - pow((fx - 65) / 65, 2))) + Double(hash3(x / 4, 1, 1) % 2)
            // a crown on the left slope, a goblet on the right
            if x >= 14 && x <= 21 && top >= Int(hgt) && top <= Int(hgt) + 3 {
                if top == Int(hgt) + 3 { return x % 2 == 0 ? 0xFFD84A : nil }
                return x == 17 && top == Int(hgt) + 1 ? 0xD83A4A : 0xE8B030
            }
            if x >= 104 && x <= 108 && top >= Int(hgt) && top <= Int(hgt) + 4 {
                if top == Int(hgt) + 4 { return 0xF2C84A }
                if top >= Int(hgt) + 2 { return x >= 104 && x <= 108 ? 0xE8B030 : nil }
                return x == 106 ? 0xD89820 : nil
            }
            guard Double(top) <= hgt else { return nil }
            let h = hash3(x / 2, y, 77) % 45
            if h == 0 { return 0xD83A4A } else if h == 1 { return 0x3A8AE8 } else if h == 2 { return 0x3AC87A }
            let coinTop = (y + (x / 2) % 2) % 2 == 0
            return coinTop ? [0xFFE07A, 0xF2C84A, 0xFFEC9A][Int(hash3(x, y, 5) % 3)] : [0xD89820, 0xC88A1A, 0xE8B030][Int(hash3(x, y, 6) % 3)]
        }
    }

    /// The dragon, curled up asleep like a cat, facing left: a round scaled body lit from the top left, a folded wing
    /// on top, the head low on its front paws (closed eye, horns, a fin), the hind foot tucked up, a pale ridged belly,
    /// and the tail wrapped round the front of it toward the nose (its spade tip is drawn live, so it can flick).
    private static func dragonSprite() -> CGImage? {
        pixelArt("d.dragon2", 86, 26) { x, y in
            let fx = Double(x) + 0.5, fy = Double(y) + 0.5
            let hi: UInt32 = 0xDE4A30, mid: UInt32 = 0xB8302A, lo: UInt32 = 0x86202A, belly: UInt32 = 0xEAB86A
            let horn: UInt32 = 0xF0E4CA, claw: UInt32 = 0xF6EEDC
            func lit(_ nx: Double, _ ny: Double) -> UInt32 { let l = -(nx * 0.5 + ny * 0.85); return l > 0.3 ? hi : l < -0.4 ? lo : mid }
            func seg(_ a: (Double, Double), _ b: (Double, Double)) -> (Double, Double) {
                let s = max(0, min(1, ((fx - a.0) * (b.0 - a.0) + (fy - a.1) * (b.1 - a.1)) / ((b.0 - a.0) * (b.0 - a.0) + (b.1 - a.1) * (b.1 - a.1))))
                return (hypot(fx - (a.0 + s * (b.0 - a.0)), fy - (a.1 + s * (b.1 - a.1))), s)
            }
            // front paws under the chin, claws out
            if x >= 8 && x <= 22 && y >= 23 && y <= 25 {
                if y == 25 { return [9, 12, 15, 18].contains(x) ? claw : (x <= 20 ? lo : nil) }
                return y == 23 ? mid : lo
            }
            // the head, low on its paws
            let inHead = inEllipse(x, y, 13, 19, 9.5, 4.6) || (x >= 1 && x <= 9 && y >= 18 && y <= 23 && !(x == 1 && (y == 18 || y == 23)))
            if inHead {
                if y == 18 && x >= 9 && x <= 14 { return 0x2A0A0A }                                             // closed eye
                if y == 17 && x >= 8 && x <= 15 { return lo }                                                    // heavy brow
                if x == 3 && y == 19 { return 0x2A0A0A }                                                         // nostril
                if y >= 22 { return belly }                                                                       // jaw
                if y == 21 && x <= 13 { return x % 3 == 1 ? horn : lo }                                          // teeth peeking
                return lit((fx - 13) / 9.5, (fy - 19) / 4.6)
            }
            for (a, b, w) in [((18.5, 16.0), (29.0, 8.5), 1.4), ((15.5, 15.0), (22.0, 9.5), 1.0)] {           // horns sweeping back
                let (d, s) = seg(a, b)
                if d <= w - s * 0.6 { return s > 0.5 ? horn : 0xC8BCA0 }
            }
            if x >= 20 && x <= 24 && y >= 14 && y <= 17 && (x - 20) <= (17 - y) * 2 { return 0xF08A3A }        // fin
            // the wing, folded on top: three bones fanning out, darker membrane between
            let corners = [(33.0, 10.0), (44.0, 2.0), (58.0, 0.5), (73.0, 5.5), (71.0, 11.0), (40.0, 12.5)]
            var inWing = true
            for i in 0..<corners.count {
                let p1 = corners[i], p2 = corners[(i + 1) % corners.count]
                if (p2.0 - p1.0) * (fy - p1.1) - (p2.1 - p1.1) * (fx - p1.0) < 0 { inWing = false; break }
            }
            if inWing {
                let root = (48.0, 12.0)
                for tip in [(44.0, 2.0), (58.0, 0.5), (73.0, 5.5)] where seg(root, tip).0 < 0.75 { return 0x4A0E1A }
                if seg((33.0, 10.0), (44.0, 2.0)).0 < 0.8 || seg((44.0, 2.0), (58.0, 0.5)).0 < 0.8 { return 0x5A1222 }
                return fy < 6 ? 0x9E2C44 : 0x7A1E34
            }
            for (sx, sy) in [(26.0, 9.0), (30.0, 8.0), (75.0, 8.0), (78.0, 11.0)] where abs(fx - sx) < 1 && fy > sy - 2.5 && fy <= sy {
                return 0xF08A3A                                                                                    // back spikes
            }
            // the tail, wrapped round the front, spikes along it, curling up toward the nose
            func inTail(_ qx: Double, _ qy: Double) -> Bool {
                func d(_ a: (Double, Double), _ b: (Double, Double)) -> (Double, Double) {
                    let s = max(0, min(1, ((qx - a.0) * (b.0 - a.0) + (qy - a.1) * (b.1 - a.1)) / ((b.0 - a.0) * (b.0 - a.0) + (b.1 - a.1) * (b.1 - a.1))))
                    return (hypot(qx - (a.0 + s * (b.0 - a.0)), qy - (a.1 + s * (b.1 - a.1))), s)
                }
                let t1 = d((73, 15), (80, 21)), t2 = d((80, 21), (72, 24.3)), t3 = d((72, 24.3), (32, 23.6)), t4 = d((32, 23.6), (27, 20.5))
                return t1.0 <= 3.4 || t2.0 <= 3.2 || t3.0 <= 3.0 - t3.1 * 0.9 || t4.0 <= 2.0 - t4.1 * 0.7
            }
            // the hind foot, tucked up on the tail: a dark paw, three toes, pale claws, outlined
            if x == 55 && (y == 18 || y == 20) { return claw }                                                  // toes pointing forward
            if x == 54 && y == 19 { return claw }
            let inFoot = inEllipse(x, y, 62, 19, 6.5, 2.6)
            if inFoot {
                if !inEllipse(x, y, 62, 19, 5.5, 1.8) { return 0x4A0E18 }
                return y <= 18 ? mid : lo
            }
            if inTail(fx, fy) {
                if !inTail(fx, fy - 1) && fy > 19 { return 0x4A0E18 }                                           // a dark line where it lies on the body
                if fy < 22 && x % 5 == 0 && !inTail(fx, fy - 1.5) { return 0xF08A3A }                           // spikes
                return fy > 24.6 ? lo : (fy < 22.8 ? hi : mid)
            }
            // the neck, down from the shoulders to the head
            let (dn, sn) = seg((32.0, 12.0), (20.0, 17.0))
            if dn <= 5.0 - sn * 0.6 { return fy < 12 ? hi : (fy > 17 ? lo : mid) }
            // the haunch, then the round body with a pale ridged belly
            if inEllipse(x, y, 63, 15, 11, 8) { return lit((fx - 63) / 11, (fy - 15) / 8) }
            if inEllipse(x, y, 50, 15, 24, 10.5) {
                let ny = (fy - 15) / 10.5
                if ny > 0.25 && fx < 50 { return y % 2 == 0 ? 0xC8964A : belly }
                let c = lit((fx - 50) / 24, ny)
                return (x + (y % 2) * 2) % 4 == 0 && y % 2 == 0 ? shade(c, 0.88) : c
            }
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
