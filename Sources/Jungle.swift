import CoreGraphics
import Foundation

// MARK: Dino jungle, in big pixels (one texel = 1 pt) with selective outlines, lit from the upper left. The sky
// follows the real hour (misty dawn, a humid day, a sunset, a night with fireflies and a glowing volcano). Far off:
// the volcano smoking, layered treetops in the mist, a long-necked dinosaur walking by now and then; nearer, a frilled
// dinosaur pokes its head out of the bushes to browse. Rainforest plants on the left, a cycad, a hut on stilts, the
// fossil lab with an egg in a glowing vat, the old temple with its shrine, a campfire; vines hang from the top.

/// Where the lab's vat stands, and the egg check's timing (seconds into the act).
enum Jungle {
    static var vatX: CGFloat { World.fixedX[.lab]! - 12 }
    static let crack = 3.0, hatch = 3.6, babyOut = 4.2
}

private enum Jz {
    static let leaf: UInt32 = 0x3F7A34, leafHi: UInt32 = 0x6AAA4A, leafLo: UInt32 = 0x2A5A26, leafDeep: UInt32 = 0x1E4420
    static let stone: UInt32 = 0x7A7E6A, stoneHi: UInt32 = 0x9A9E86, stoneLo: UInt32 = 0x5A5E4E, moss: UInt32 = 0x4E7A3A
    static let bamboo: UInt32 = 0xC9A86A, bambooHi: UInt32 = 0xE0C488, bambooLo: UInt32 = 0x9A7A44
}

extension Scenery {
    // MARK: The world

    static func jungle(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, now = Pirate.clock
        jungleSky(p, x0, light, t, now)
        put(p, sprite("j.floor", 1004, 1.5) { q in                                                               // the forest floor
            for i in 0..<1004 {
                let h = hash3(i, 6, 6) % 5
                q.px(CGFloat(i), 0, 1, 1.5, h == 0 ? 0x3A2E20 : 0x4A3A28)
                q.px(CGFloat(i), 1, 1, 0.5, h < 2 ? 0x4E8A3A : 0x3E7030)
            }
        }, x0, -1)
        undergrowth(p, x0, t)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        cycad(p, x0 + X[.tree]!, w, t)
        stiltHut(p, x0 + X[.cottage]!, w, t, light)
        browser(p, x0 + 520, light, now)
        lab(p, x0, w, t)
        jungleTemple(p, x0 + X[.temple]!, w, t)
        driftwoodFire(p, x0 + X[.campfire]!, w, t, wood: (0x6B4B33, 0x5A3E2A))
        vines(p, x0, t)
        if light == .night {                                                                                    // fireflies
            for i in 0..<12 {
                let fx = x0 + CGFloat(hash3(i, 1, 2) % 1000) + CGFloat(sin(now * 0.5 + Double(i) * 2)) * 10
                let fy = 4 + CGFloat(hash3(i, 3, 4) % 14) + CGFloat(sin(now * 0.9 + Double(i))) * 2
                let a = CGFloat(max(0, sin(now * 1.9 + Double(i) * 1.7)))
                p.px(fx, fy, 0.6, 0.6, 0xE8F27A, 0.9 * a); p.px(fx - 0.7, fy - 0.7, 2, 2, 0xE8F27A, 0.15 * a)
            }
        } else {                                                                                                // blue morphos
            for i in 0..<2 {
                let ph = now * 0.11 + Double(i) * 0.5, bx = x0 + 30 + CGFloat((ph.truncatingRemainder(dividingBy: 1))) * 300
                let by = 9 + CGFloat(sin(now * 1.3 + Double(i) * 2)) * 4, open = Int(now * 9 + Double(i)) % 2 == 0
                p.px(bx - (open ? 1.5 : 0.8), by, open ? 3 : 1.6, open ? 1.5 : 2, 0x3A8AE8); p.px(bx - 0.3, by, 0.6, 1.5, 0x1A2A3A)
                if open { p.px(bx - 1.5, by + 1, 1, 0.5, 0x8AC8FF); p.px(bx + 0.5, by + 1, 1, 0.5, 0x8AC8FF) }
            }
        }
    }

    /// The sky for the hour; the volcano and its smoke (its crater glows at night); two ranges of treetops in mist;
    /// now and then a long-necked dinosaur walks along between them.
    private static func jungleSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double, _ now: Double) {
        let stops: [UInt32], far: UInt32, mid: UInt32, mist: UInt32, cone: UInt32
        switch light {
        case .dawn: stops = [0x5A6A8A, 0x9AA8A8, 0xE8C8A8, 0xF4E0C0]; far = 0x8A9A8A; mid = 0x5A7A5A; mist = 0xF0E0D0; cone = 0x7A7A82
        case .day: stops = [0x5A9AC8, 0x8ABCD8, 0xC8E0D8, 0xE8F0D8]; far = 0x7AA08A; mid = 0x4A7A4A; mist = 0xE8F0E4; cone = 0x6A7078
        case .dusk: stops = [0x2A2A50, 0x7A4A5A, 0xE07A4A, 0xF8B060]; far = 0x7A5A5A; mid = 0x4A3E44; mist = 0xF0A070; cone = 0x5A4450
        case .night: stops = [0x040A10, 0x081620, 0x0E2228, 0x142E30]; far = 0x0E2024; mid = 0x0A181A; mist = 0x1A3436; cone = 0x0E1A20
        }
        put(p, sprite("j.sky.\(light.rawValue)", 1004, 30) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<60 {
                let f = Double(59 - y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
        }, x0, 0)
        if light == .night { for i in 0..<18 { p.px(x0 + CGFloat(hash3(i, 7, 7) % 1000), 17 + CGFloat(hash3(i, 8, 8) % 12), 0.5, 0.5, 0xE8ECF4, Int(now + Double(i)) % 5 == 0 ? 0.2 : 0.6) } }
        // The volcano: a cone with a notched crater, lit on its left flank.
        let vx = x0 + 480
        put(p, pixelArt("j.volcano.\(light.rawValue)", 120, 22, outline: false) { x, y in
            let u = abs(Double(x) - 59.5), top = 22 - y
            let h = u < 7 ? 21 - (u < 4 ? 1 : 0) : 21 - (u - 7) * 0.33
            guard Double(top) <= h else { return nil }
            if light == .night && u < 6 && top >= 19 { return 0xC8402A }                                           // the crater glows
            return Double(x) < 59.5 - Double(top) * 0.2 ? shade(cone, 1.15) : cone
        }, vx - 60)
        if light == .night {
            p.px(vx - 4, 20, 8, 2, 0xFF7A3A, 0.4 + 0.15 * CGFloat(sin(t * 2)))
            p.px(vx + 3, 12, 1, 8, 0xC8402A, 0.5); p.px(vx + 4, 9, 1, 4, 0xC8402A, 0.35)                         // a thread of lava
        }
        for k in 0..<4 {                                                                                         // smoke
            let u = CGFloat((now / 9 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px(vx - 3 + u * 16, 22 + u * 8, 5 + u * 6, 2 + u, light == .night ? 0x3A3A44 : 0xB8B4AE, 0.4 * (1 - u))
        }
        put(p, sprite("j.far.\(light.rawValue)", 1004, 16) { q in                                                 // far treetops in mist
            for x in 0..<1004 {
                let fx = Double(x)
                let hf = 9 + 3 * sin(fx * 0.05) + 2 * abs(sin(fx * 0.13)) + 1.5 * sin(fx * 0.31)
                for y in 0..<Int(hf) { q.px(CGFloat(x), CGFloat(y), 1, 1, y == Int(hf) - 1 ? shade(far, 1.1) : far) }
            }
            for y in 0..<5 { q.c.setFillColor(rgb(mist).copy(alpha: 0.3 * (1 - CGFloat(y) / 5))!); q.c.fill(CGRect(x: 0, y: 16 - CGFloat(y) - 6, width: 1004, height: 1)) }
        }, x0, 0)
        // A long-necked dinosaur walks by between the treetops, now and then.
        let sph = now.truncatingRemainder(dividingBy: 300)
        if sph < 150 {
            let sx = x0 - 40 + CGFloat(sph / 150) * 1084, step = Int(now * 2) % 2 == 0
            let c: UInt32 = shade(mid, 1.12)
            p.px(sx - 9, 6, 18, 5, c); p.px(sx - 7, 11, 13, 1, c)                                                 // body
            for (i, lx) in [sx - 8, sx - 4, sx + 2, sx + 6].enumerated() { p.px(lx, (i % 2 == 0) == step ? 1 : 0.5, 2, 6, c) }   // legs
            for k in 0..<9 { p.px(sx + 7 + CGFloat(k) * 0.9, 10 + CGFloat(k) * 1.2, 2, 2, c) }                  // neck
            p.px(sx + 14, 21, 3.5, 2, c); p.px(sx + 16, 21.5, 0.6, 0.6, shade(mid, 0.6))                          // head
            for k in 0..<9 { p.px(sx - 10 - CGFloat(k) * 1.4, 9 - CGFloat(k) * 0.6, 2 - CGFloat(k) * 0.15, 1.5, c) }   // tail
        }
        put(p, sprite("j.mid.\(light.rawValue)", 1004, 16) { q in                                                 // nearer treetops
            for x in 0..<1004 {
                let fx = Double(x)
                let hm = 4.5 + 2.5 * abs(sin(fx * 0.07 + 1)) + 1.2 * sin(fx * 0.21) + (hash3(x / 3, 2, 2) % 2 == 0 ? 0.5 : 0)
                for y in 0..<Int(hm) {
                    let lit = sin(fx * 0.07 + 1) * cos(fx * 0.07 + 1) > 0
                    q.px(CGFloat(x), CGFloat(y), 1, 1, y == Int(hm) - 1 ? shade(mid, 1.2) : lit ? shade(mid, 1.08) : mid)
                }
            }
        }, x0, 0)
    }

    /// The rainforest floor on the left: ferns, broad leaves with split edges, big flowers, a few mushrooms.
    private static func undergrowth(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        put(p, pixelArt("j.under", 150, 12) { x, y in
            let fx = Double(x), top = Double(11 - y)
            for (cx, r, h) in [(78.0, 8.0, 7.0), (112, 7, 6), (138, 6, 5), (56, 6, 5)] {                           // broad leaves
                let dx = (fx - cx) / r, dy = (top - h) / (h * 0.55)
                if dx * dx + dy * dy <= 1 {
                    if abs(fx - cx) < 0.6 { return Jz.leafDeep }                                                   // the midrib
                    if (x + y) % 7 == 0 && abs(dx) > 0.5 { return nil }                                            // splits
                    return dy > 0.2 ? Jz.leafHi : dx < -0.3 ? Jz.leaf : Jz.leafLo
                }
                if abs(fx - cx) < 0.6 && top < h - h * 0.5 { return Jz.leafDeep }                                  // the stalk
            }
            for (cx, col) in [(70.0, 0xE8668C), (96, 0xF2C14E), (124, 0xE8663D), (146, 0xB28BE0), (30, 0xE8668C)] as [(Double, UInt32)] {
                if abs(fx - cx) < 0.6 && top < 4 { return Jz.leafLo }
                if abs(fx - cx) <= 1.5 && top >= 4 && top <= 5 { return abs(fx - cx) < 0.6 && top == 5 ? 0xFFF0A0 : col }   // flowers
            }
            for cx in [18.0, 92] where abs(fx - cx) <= 1.5 && top <= 2 { return top == 2 ? 0xD84A3A : top == 1 && abs(fx - cx) < 1 ? 0xF4E8D8 : (abs(fx - cx) < 1 ? 0xE8DCC8 : nil) }   // mushrooms
            if top < 3 + Double(hash3(x / 2, 1, 1) % 3) && hash3(x, 1, 5) % 3 == 0 { return x % 2 == 0 ? Jz.leaf : Jz.leafHi }   // grass
            return nil
        }, x0)
    }

    /// The hiding spot: a big fern, drooping fronds with leaflets, and two broad split leaves.
    static func jungleFern(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        for (i, a) in [-160.0, -130, -100, -80, -50, -20, -112, -68].enumerated() {
            let sway = sin(t * 0.7 + Double(i)) * 2, ang = (a + sway) * .pi / 180, n = 11
            for k in 0..<n {
                let r = CGFloat(k) * 1.9
                let fx = (cx + dx + r * CGFloat(cos(ang))).rounded(), fy = (2 + r * CGFloat(-sin(ang)) * 1.1 - CGFloat(k * k) * 0.09).rounded()
                p.px(fx, fy, 1, 1, Jz.leafLo)
                if k > 0 { p.px(fx - 1, fy - 0.5, 1, 1, i % 2 == 0 ? Jz.leaf : Jz.leafHi); p.px(fx + 1, fy - 0.5, 1, 1, Jz.leaf) }
            }
        }
        for (bx, s) in [(-12.0, 1.0), (12, -1)] as [(CGFloat, CGFloat)] {
            put(p, pixelArt("j.bigleaf\(Int(s))", 12, 8) { x, y in
                let u = (Double(x) - 5.5) / 6, v = (Double(y) - 3.5) / 4
                guard u * u + v * v <= 1 else { return nil }
                if abs(Double(y) - 3.5) < 0.6 { return Jz.leafDeep }
                if (x + y) % 5 == 0 && abs(u) > 0.5 { return nil }
                return y < 3 ? Jz.leafHi : Jz.leaf
            }, cx + bx - 6 + dx, 1)
            p.px(cx + bx - 0.5 + dx, 0, 1, 2, Jz.leafDeep)
        }
    }

    /// The tall thing: a cycad: a squat trunk of diamond scales, a crown of stiff fronds, a fruit cone.
    private static func cycad(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("j.cycad", 8, 18) { x, y in
            let half = 3.5 - Double(y) * 0.04
            guard abs(Double(x) - 3.5) <= half else { return nil }
            let d = (x + (y / 2) * 2) % 4, row = y % 2
            if d == 0 || row == 1 && d == 2 { return 0x4A3A24 }                                                     // scale edges
            return x <= 2 ? 0x8A7A54 : 0x6A5A3A
        }, cx - 4 + dx)
        for (i, a) in [-172.0, -150, -128, -106, -74, -52, -30, -8, -90].enumerated() {
            let sway = sin(t * 0.6 + Double(i)) * 1.5, ang = (a + sway) * .pi / 180, n = i == 8 ? 5 : 8
            for k in 0..<n {
                let r = CGFloat(k) * 1.8
                let fx = (cx + dx + r * CGFloat(cos(ang))).rounded(), fy = (18 + r * CGFloat(-sin(ang)) * 0.8 - CGFloat(k * k) * 0.07).rounded()
                p.px(fx, fy, 1, 1, Jz.leafLo)
                if k > 0 && k < n - 1 { p.px(fx, fy + 1, 1, 1, Jz.leaf); p.px(fx, fy - 1, 1, 1, Jz.leafHi) }   // stiff leaflets
            }
        }
        p.px(cx - 2 + dx, 17, 4, 3, 0xC8782A); p.px(cx - 1.5 + dx, 19.5, 3, 1, 0xE8A04A); p.px(cx - 1 + dx, 17.5, 1, 1, 0xA85A1A)   // the cone
        if w.inside == .tree && w.peek { face(p, cx - 4 + dx, 16) }
    }

    /// Home: a hut on stilts: bamboo stilts and walls, a deep roof of overlapping broad leaves, windows with bamboo
    /// blinds, a ladder, flowers.
    private static func stiltHut(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let hx = cx - 32, hd = shake(w, .cottage)
        put(p, pixelArt("j.hut", 74, 27) { x, y in
            let l = x - 5, yu = 26 - y
            if yu < 4 { return [11, 12, 27, 28, 45, 46, 61, 62].contains(x) ? (x % 2 == 1 ? Jz.bambooHi : Jz.bambooLo) : nil }   // stilts
            if yu < 6 { return x >= 6 && x <= 66 ? (yu == 5 ? 0x8A6A40 : 0x6A4A2A) : nil }                     // the floor
            if yu >= 16 {                                                                                       // the leaf roof
                let half = 37 - Double(yu - 16) * 2.4, fx = Double(x) + 0.5
                guard abs(fx - 37) <= half else { return nil }
                if yu == 16 && x % 3 == 0 { return nil }                                                         // leaf tips
                let band = (yu - 16) % 3, lobe = (x + (yu / 3) * 4) % 8
                if band == 0 && lobe < 2 { return Jz.leafDeep }
                return band == 2 ? Jz.leafHi : fx < 37 - half + 4 ? Jz.leafHi : Jz.leaf
            }
            guard x >= 8 && x <= 64 else { return nil }
            if (l >= 30 && l <= 40) || (l >= 44 && l <= 54) {                                                   // windows
                if yu >= 8 && yu <= 15 { return l == 30 || l == 40 || l == 44 || l == 54 || yu == 15 || yu == 8 ? 0x6A4A2A : (yu % 2 == 0 ? Jz.bamboo : 0x2A2016) }
            }
            if (x - 8) % 4 == 0 { return Jz.bambooLo }                                                           // culms
            return yu % 5 == 0 ? Jz.bambooLo : (x - 8) % 4 == 1 ? Jz.bambooHi : Jz.bamboo
        }, hx - 5)
        p.px(hx + 12 + hd, 5.5, 10, 10, w.doorOpen ? 0x1A1210 : 0x6A4A2A)                                         // the door
        if !w.doorOpen { for k in 0..<3 { p.px(hx + 12 + hd + CGFloat(k) * 3.5, 5.5, 0.6, 10, 0x4A3020) } }
        for k in 0..<4 { p.px(hx + 14, 0.5 + CGFloat(k) * 1.4, 6, 0.6, 0x7A5A34) }                                // ladder
        p.px(hx + 13.5, 0, 0.8, 5.5, 0x7A5A34); p.px(hx + 20, 0, 0.8, 5.5, 0x7A5A34)
        homeState(p, hx, w, t, windows: [30, 44], wy: 8, chimney: (40, 27))
        for (fx, col) in [(hx + 3.0, 0xE8668C), (hx + 61, 0xF2C14E), (hx + 26, 0xE8663D)] as [(CGFloat, UInt32)] {   // flowers in pots
            p.px(fx, 5.5, 2, 1.5, 0x8A4A2A); p.px(fx - 0.5, 7, 3, 1, Jz.leaf); p.px(fx + 0.5, 8, 1.2, 1.2, col)
        }
        if light == .night || light == .dusk { p.px(hx + 25, 11, 1.5, 2, 0xF2C14E); p.px(hx + 23.5, 10, 4.5, 4, 0xF2C14E, 0.18) }
    }

    /// The frilled browser: now and then it lifts its head out of a clump of bushes, munches a while, blinks, and
    /// ducks back down.
    private static func browser(_ p: Pen, _ x: CGFloat, _ light: Pirate.Light, _ now: Double) {
        let ph = now.truncatingRemainder(dividingBy: 90)
        let rise: CGFloat = ph < 30 ? 0 : ph < 31.5 ? CGFloat((ph - 30) / 1.5) : ph < 41 ? 1 : ph < 42.5 ? CGFloat((42.5 - ph) / 1.5) : 0
        if rise > 0 {
            let hy = 2 + rise * 7, chew = Int(now * 4) % 2 == 0 ? 0.5 : 0 as CGFloat
            let skin: UInt32 = 0x7A8A4A, dark: UInt32 = 0x5A6A34, frill: UInt32 = 0xC8783A
            p.px(x - 2, 2, 6, hy - 1, skin); p.px(x - 2, 2, 1, hy - 1, shade(skin, 1.15))                              // the neck
            p.px(x - 6, hy + 1, 4, 6, frill); p.px(x - 6, hy + 1, 4, 0.8, 0xE8A04A); p.px(x - 5.5, hy + 3, 1, 1, 0x8A3A2A)   // the frill
            p.px(x - 3, hy, 8, 4, skin); p.px(x - 3, hy, 8, 0.8, dark); p.px(x - 1, hy + 3, 3, 1, shade(skin, 1.15))   // head
            p.px(x + 5, hy + 0.5 + chew, 2.5, 2, 0xB8A86A); p.px(x + 6.5, hy + 0.5, 1, 1.2, dark)                    // beak
            p.px(x + 1, hy + 4, 1, 2.5, 0xF4E8D0); p.px(x - 1.5, hy + 4, 1, 2, 0xF4E8D0); p.px(x + 5.5, hy + 2.5, 0.8, 1.5, 0xF4E8D0)   // horns
            let blink = Int(now * 0.7) % 5 == 0
            p.px(x + 2, hy + 2, 1, blink ? 0.4 : 1, 0x1A1410)
            if chew > 0 { p.px(x + 7, hy + 2.5, 1.5, 0.6, Jz.leafHi) }                                               // a leaf
        }
        put(p, pixelArt("j.bush", 22, 8) { x, y in                                                                   // the bushes in front
            let fx = Double(x), top = Double(7 - y)
            let h = 5.5 + 1.5 * sin(fx * 0.7) + (x > 6 && x < 15 ? 1.5 : 0)
            guard top <= h else { return nil }
            if Int(top) == Int(h) { return (x + y) % 2 == 0 ? Jz.leafHi : nil }
            return (x * 3 + y) % 5 == 0 ? Jz.leafLo : Jz.leaf
        }, x - 11)
    }

    /// The fossil lab: a glass vat of glowing green fluid with a dinosaur egg floating in it, bubbles rising; an
    /// analyzer with a heartbeat on its screen (faster while Claude checks the egg). One time in twenty the egg
    /// cracks and a baby dinosaur hops out; the vat stays empty while it is about.
    private static func lab(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let vx = x0 + Jungle.vatX, ax = vx + 22, e = w.eggT ?? -1, hatching = w.eggHatch && e >= Jungle.crack
        p.px(vx - 6, 4, 13, 15, 0x3AC86A, 0.32); p.px(vx - 6, 4, 13, 15, 0x8FE8A8, 0.12)                          // the fluid
        p.px(vx - 6, 17.5, 13, 0.5, 0xC8F8D8, 0.5)
        for j in 0..<4 {                                                                                         // bubbles
            let u = CGFloat((t * 0.45 + Double(j) / 4).truncatingRemainder(dividingBy: 1))
            p.px(vx - 4 + CGFloat(j) * 3, 4.5 + u * 12.5, 0.8, 0.8, 0xDFFAE8, 0.8 * (1 - u))
        }
        let showEgg = !w.hatched && !(w.eggHatch && e >= Jungle.hatch)
        if showEgg {
            let fl = CGFloat(sin(t * 0.8)) * 0.8, jit: CGFloat = e > 1 && e < 4.5 ? CGFloat(Int(t * 10) % 2) * 0.5 : (Int(t * 4) % 12 == 0 ? 0.5 : 0)
            put(p, pixelArt("j.egg", 8, 10) { x, y in
                let u = (Double(x) - 3.5) / 4, v = (Double(y) - 5) / 5
                guard u * u + v * v * (v < 0 ? 1.25 : 1) <= 1 else { return nil }
                if (x == 2 && y == 3) || (x == 5 && y == 6) || (x == 3 && y == 7) { return 0x7A9A5A }          // spots
                return x <= 2 && y <= 4 ? 0xF8F0DC : 0xE8DCC0
            }, vx - 4 + jit, 6 + fl)
            if hatching {                                                                                        // cracks
                p.px(vx - 2 + jit, 11 + fl, 1, 0.5, 0x4A3A24); p.px(vx - 1 + jit, 11.5 + fl, 1, 0.5, 0x4A3A24); p.px(vx + jit, 11 + fl, 1.5, 0.5, 0x4A3A24)
            }
        } else if w.hatched || e >= Jungle.hatch {                                                               // shell bits at the bottom
            p.px(vx - 3, 4, 2, 1, 0xE8DCC0); p.px(vx + 1, 4, 2.5, 0.8, 0xE8DCC0)
        }
        if w.eggHatch && e >= Jungle.hatch && e < Jungle.babyOut {                                              // the baby leaps out
            let k = CGFloat((e - Jungle.hatch) / (Jungle.babyOut - Jungle.hatch))
            babyDino(p, vx - k * 10, 12 + 10 * CGFloat(sin(Double(k) * .pi)) - k * 12, dir: -1, moving: true, step: false, wag: 0, sleeping: false)
        }
        put(p, pixelArt("j.vat", 15, 21) { x, y in                                                              // glass, cap, base
            if y <= 2 { return y == 0 ? (x >= 6 && x <= 8 ? 0x6E747A : nil) : (x == 0 || x == 14 ? 0x4E545A : 0x8A929C) }
            if y >= 19 { return y == 19 ? 0x8A929C : (x % 4 == 0 ? 0x4E545A : 0x6E747A) }
            if x == 0 || x == 14 { return 0xC9CED6 }
            if x == 2 && y > 3 && y < 17 { return 0xF0FFF4 }                                                      // a shine
            return nil
        }, vx - 7)
        put(p, pixelArt("j.analyzer", 14, 13) { x, y in
            if y == 0 { return 0x8A929C }
            if x >= 1 && x <= 12 && y >= 2 && y <= 7 { return 0x10161C }                                           // the screen
            if y == 10 && (x == 2 || x == 5) { return nil }
            return x == 0 ? 0x8A929C : x == 13 ? 0x4E545A : 0x6E747A
        }, ax - 7)
        let rate = e >= 0 && e < 6 ? 3.0 : 1.2                                                                   // the heartbeat
        for k in 0..<12 {
            let u = Line.wrap(Double(k) / 12 - t * rate * 0.25, 1), spike = u < 0.08 ? CGFloat(sin(u / 0.08 * .pi)) * 3 : 0
            p.px(ax - 6 + CGFloat(k), 7.5 + spike - (spike > 0 ? 0 : 0), 1, 0.6, 0x6FF2A0, 0.4 + 0.6 * CGFloat(1 - u))
        }
        p.px(ax - 5, 2.5, 1.5, 1, Int(t * 2) % 2 == 0 ? 0xE8C23D : 0x5A4A2A); p.px(ax - 2, 2.5, 1.5, 1, 0x4FD8E8, 0.8)
        p.px(vx + 7, 3, 8, 0.8, 0x5E6670); p.px(vx - 1, 21, 1.5, 2, 0x6E747A); p.px(vx - 1, 22.5, 6, 0.6, 0x6E747A)   // cables, pipe
    }

    /// The temple: a stepped pyramid of mossy stone blocks with a carved band on each tier, a stair up the middle,
    /// vines over its edges, a shrine on top glowing gold (brighter while Claude meditates), torches on the second tier.
    private static func jungleTemple(_ p: Pen, _ tc: CGFloat, _ w: WorldState, _ t: Double) {
        let ts = shake(w, .temple)
        put(p, pixelArt("j.temple", 52, 25) { x, y in
            let yu = 24 - y, fx = Double(x) + 0.5 - 26
            let tiers: [(Double, Int, Int)] = [(26, 0, 5), (21, 5, 10), (16, 10, 14), (11, 14, 18)]
            if yu >= 18 {                                                                                       // the shrine
                if yu >= 23 { return abs(fx) <= 4 ? (yu == 24 ? Jz.stoneLo : Jz.stoneHi) : nil }               // its roof
                guard abs(fx) <= 5 else { return nil }
                if abs(fx) < 2.5 && yu <= 21 { return 0x2A2418 }                                                  // the doorway
                return fx < -3 ? Jz.stoneHi : Jz.stone
            }
            for (hw, y0, y1) in tiers where yu >= y0 && yu < y1 {
                guard abs(fx) <= hw else { return nil }
                if abs(fx) < 2.5 { return yu % 2 == 0 ? Jz.stoneHi : Jz.stoneLo }                               // the stair
                if yu == y1 - 1 { return fx < 0 ? Jz.stoneHi : Jz.stone }                                        // ledge
                if yu == y0 + 1 && x % 4 < 2 { return Jz.stoneLo }                                               // carved band
                if hash3(x, y, 17) % 6 == 0 { return Jz.moss }
                if (x + (yu / 2) * 3) % 6 == 0 || yu % 2 == 0 && x % 6 == 3 { return Jz.stoneLo }               // joints
                return fx < -hw + 3 ? Jz.stoneHi : Jz.stone
            }
            return nil
        }, tc - 26 + ts)
        for (vx, len) in [(-20.0, 6.0), (-9, 4), (13, 5), (21, 7)] as [(CGFloat, CGFloat)] {                       // vines over the edges
            let top: CGFloat = abs(vx) > 18 ? 5 : abs(vx) > 14 ? 10 : 14
            for k in 0..<Int(len) { p.px(tc + vx + ts + CGFloat(sin(t + Double(k))) * 0.3, top - CGFloat(k), 0.6, 1, Jz.leafLo); if k % 2 == 1 { p.px(tc + vx + ts + 0.5, top - CGFloat(k), 1, 0.6, Jz.leafHi) } }
        }
        let g = (w.templeGlow ? 0.75 : 0.4) + 0.15 * CGFloat(sin(t * 0.8))
        p.px(tc - 2.5 + ts, 19, 5, 3, 0xF2D08A, g)
        p.c.setFillColor(rgb(0xF2D08A).copy(alpha: g * 0.25)!); p.c.fillEllipse(in: CGRect(x: tc - 10 + ts, y: p.groundY - 27, width: 20, height: 12))
        if w.templeGlow { for k in 0..<5 { let u = CGFloat((t * 0.25 + Double(k) / 5).truncatingRemainder(dividingBy: 1)); p.px(tc - 4 + CGFloat(k) * 2 + ts, 22 + u * 7, 0.6, 0.6, 0xFFF0B0, 0.8 * (1 - u)) } }
        for side in [-1.0, 1.0] as [CGFloat] {                                                                   // torches
            let fx = tc + side * 17 + ts, f = Int(t * 9 + Double(side) * 3)
            p.px(fx - 0.5, 10, 1, 3, 0x4A3020)
            for k in 0..<3 { p.px(fx - 1 + CGFloat(k), 13, 1, CGFloat(1 + hash3(k, f, 2) % 3), k == 1 ? 0xF7D06B : 0xF2A33C) }
        }
    }

    /// Vines hanging from the top of the bar, leaves along them, swaying a little.
    private static func vines(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        for (i, (vx, len)) in [(28.0, 7.0), (92, 5), (230, 6), (405, 4), (690, 5), (860, 7), (975, 5)].enumerated() {
            for k in 0..<Int(len) {
                let sway = CGFloat(sin(t * 0.6 + Double(i))) * CGFloat(k) * 0.12
                let y = 30 - CGFloat(k) - 1
                p.px(x0 + CGFloat(vx) + sway, y, 0.6, 1, Jz.leafLo)
                if k % 2 == 1 { p.px(x0 + CGFloat(vx) + sway + (k % 4 == 1 ? 0.6 : -1.4), y, 1.4, 0.8, k % 4 == 1 ? Jz.leafHi : Jz.leaf) }
            }
        }
    }

    /// The friend here once it hatches: a baby dinosaur: green with a pale belly and stripes, a big eye, a wagging
    /// tail; curled up asleep by the fire.
    static func babyDino(_ p: Pen, _ x: CGFloat, _ y: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let body: UInt32 = 0x6AAA4A, hi: UInt32 = 0x8ACA6A, belly: UInt32 = 0xD8E8A0, stripe: UInt32 = 0x4A8A3A, eye: UInt32 = 0x1A1410
        if sleeping {
            p.px(x - 5, y, 10, 3.5, body); p.px(x - 4, y + 3.5, 8, 0.8, hi); p.px(x - 2, y, 4, 1, belly)
            p.px(x - 2, y + 1.5, 1, 2, stripe); p.px(x + 1, y + 1.5, 1, 2, stripe)
            p.px(x + 4, y, 4, 3, body); p.px(x + 5.5, y + 2, 2, 0.5, eye)                                            // head, closed eye
            p.px(x - 8, y + 0.5 + max(0, wag), 3.5, 1.2, body)                                                       // tail round
            return
        }
        for (i, lx) in [x - 2.5, x + 1.5].enumerated() { p.px(lx, y + (moving && (i % 2 == 0) == step ? 0.6 : 0), 1.5, 2.5, stripe) }   // legs
        p.px(x - 4, y + 2, 8, 3.5, body); p.px(x - 3, y + 2, 6, 1, belly); p.px(x - 4, y + 5, 8, 0.5, hi)
        p.px(x - 1.5, y + 3, 1, 2.5, stripe); p.px(x + 1, y + 3, 1, 2.5, stripe)
        let hx = d < 0 ? x - 8 : x + 3
        p.px(hx, y + 4, 5, 3.5, body); p.px(hx, y + 7, 5, 0.5, hi)                                                  // head
        p.px(hx + (d < 0 ? 1 : 3), y + 5.5, 1, 1, 0xF4F1EA); p.px(hx + (d < 0 ? 1.2 : 3.2), y + 5.5, 0.6, 0.6, eye)
        p.px(d < 0 ? hx - 0.5 : hx + 4.5, y + 4.5, 1, 0.5, 0x3A6A2A)                                                 // a smile
        p.px(d < 0 ? x + 3 : x - 4.5, y + 4.5, 1, 1, body)                                                           // little arm
        p.px(d < 0 ? x + 4 : x - 8.5, y + 2.5 + wag, 4.5, 1.5, body); p.px(d < 0 ? x + 7.5 : x - 9.5, y + 3 + wag * 1.4, 1.5, 1, body)   // tail
    }

    /// The bird's role here: a little pterosaur.
    static func pterosaur(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        let c: UInt32 = 0x9A6A5A, wing: UInt32 = 0x7A4E44, crest: UInt32 = 0xD8783A
        p.px(x, y + 1, 3.5, 1.5, c); p.px(x + 3.5, y + 1.5, 3, 0.8, c); p.px(x + 2.5, y + 2.3, 1, 1, c); p.px(x + 1.5, y + 2.5, 1.5, 0.8, crest)   // body, beak, head, crest
        p.px(x + 3, y + 2, 0.5, 0.5, 0x1A1410)
        if flying { p.px(x - 3.5, y + (up ? 3 : 0.5), 4, 0.8, wing); p.px(x + 2.5, y + (up ? 3 : 0.5), 4, 0.8, wing) }
        else { p.px(x - 0.5, y + 1.5, 2, 1.5, wing); p.px(x + 0.5, y - 1, 0.6, 2, c); p.px(x + 2, y - 1, 0.6, 2, c) }
    }
}
