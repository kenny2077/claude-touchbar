import CoreGraphics
import Foundation

// MARK: Abandoned lab, in big pixels (one texel = 1 pt) with selective outlines. Underground and dark: the light comes
// from green tank fluid, red warning lamps, a terminal's glow, ceiling tubes (one of them failing) and Claude's
// flashlight. At night the lab drops to red emergency lighting. Lockers to hide in, a vent shaft to climb, the
// guard office (home), a broken jar in a glowing puddle, three culture tanks (something curled up asleep in the
// middle one), a chemistry bench, an old terminal, the isolation door and a first-aid case. Pipes drip, vents breathe
// steam, now and then the alarm beacon turns. Mild, never gory: the thing in the tank is a one-eyed blob.

/// Where things stand in the lab (stage points), and the timing of its acts (seconds into them).
enum Biolab {
    static let jarX: CGFloat = 365, tankX: CGFloat = 480, benchX: CGFloat = 600, termX: CGFloat = 720, doorX: CGFloat = 850, kitX: CGFloat = 908
    static let eyeOpen = 2.4, unlock = 3.0, doorFrom = 3.2, doorTo = 5.4, pour = 1.0, puff = 2.8
}

private enum Bz {
    static let wall: UInt32 = 0x161B20, wallHi: UInt32 = 0x1E252C, floor: UInt32 = 0x101418
    static let steel: UInt32 = 0x5A6470, steelHi: UInt32 = 0x7A8692, steelLo: UInt32 = 0x3A424C
    static let goo: UInt32 = 0x3AE87A, gooHi: UInt32 = 0xA8FFC8, gooLo: UInt32 = 0x1E8A4A
}

extension Scenery {
    // MARK: The world

    static func biolab(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, emergency = Pirate.light == .night, now = Pirate.clock
        put(p, sprite("bl.wall", 1004, 32) { q in                                                               // tiled walls, pipes along the top
            q.px(0, -2, 1004, 32, Bz.wall)
            for y in stride(from: 0, to: 30, by: 4) { q.px(0, CGFloat(y), 1004, 0.5, Bz.wallHi) }
            for x in stride(from: 0, to: 1004, by: 6) { for y in stride(from: 0, to: 28, by: 4) { q.px(CGFloat(x + (y / 4 % 2) * 3), CGFloat(y), 0.5, 4, Bz.wallHi) } }
            q.px(0, 25, 1004, 2, 0x2A3038); q.px(0, 26.5, 1004, 0.5, 0x3A424C)                                    // a pipe
            q.px(0, 22, 1004, 1, 0x242A30)                                                                         // a thinner one
            for x in stride(from: 30, to: 1004, by: 90) { q.px(CGFloat(x), 24.5, 2, 3, 0x3A424C); q.px(CGFloat(x + 40), 21.5, 1.5, 2, 0x3A424C) }   // joints
            for x in [190, 420, 655, 800] { q.px(CGFloat(x), 0, 2, 25, 0x242A30); q.px(CGFloat(x), 0, 0.5, 25, 0x2E363E) }   // down pipes
            for x in [100, 540, 950] {                                                                              // vent grates
                q.px(CGFloat(x), 14, 10, 6, 0x0C0E10); for k in 0..<3 { q.px(CGFloat(x), 15 + CGFloat(k) * 2, 10, 0.8, 0x2E363E) }
            }
        }, x0, 0)
        put(p, sprite("bl.floor", 1004, 2) { q in
            for i in 0..<1004 { q.px(CGFloat(i), 0, 1, 1.5, i % 8 == 0 ? 0x080A0C : (hash3(i, 1, 3) % 7 == 0 ? 0x161A1E : Bz.floor)) }
        }, x0, -1.5)
        ceilingLights(p, x0, t, emergency)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        ventShaft(p, x0 + X[.tree]!, w, t)
        guardOffice(p, x0 + X[.cottage]! - 32, w, t)
        brokenJar(p, x0 + Biolab.jarX, t)
        cultureTanks(p, x0 + Biolab.tankX, w, t)
        chemBench(p, x0 + Biolab.benchX, w, t)
        terminal(p, x0 + Biolab.termX, w, t)
        isolationDoor(p, x0 + Biolab.doorX, w, t)
        put(p, pixelArt("bl.kit", 10, 8) { x, y in                                                              // the first-aid case
            if x == 0 || x == 9 || y == 0 || y == 7 { return 0xA8ACB0 }
            if (x >= 4 && x <= 5 && y >= 2 && y <= 5) || (y >= 3 && y <= 4 && x >= 3 && x <= 6) { return 0x3AB86A }
            return y == 1 ? 0xF4F6F8 : 0xDCE0E4
        }, x0 + Biolab.kitX - 5, 12)
        for (k, dx) in [255.0, 470, 690].enumerated() {                                                          // drips, ripples
            let u = CGFloat((t * 0.6 + Double(k) * 0.37).truncatingRemainder(dividingBy: 1))
            p.px(x0 + CGFloat(dx), (22 - u * 22).rounded(), 0.5, 1, 0x8AB8C8, 0.8)
            if u > 0.85 { p.px(x0 + CGFloat(dx) - 2 * (u - 0.85) / 0.15 * 2, 0, 1 + 4 * (u - 0.85) / 0.15 * 2, 0.5, 0x8AB8C8, 0.5) }
        }
        for v in [105.0, 545, 955] {                                                                             // steam from the vents
            for k in 0..<3 {
                let u = CGFloat((t * 0.3 + Double(k) / 3 + v * 0.01).truncatingRemainder(dividingBy: 1))
                p.px(x0 + CGFloat(v) + u * 4, 20 + u * 6, 3 + u * 3, 1.5, 0xA8B0B8, 0.25 * (1 - u))
            }
        }
        let ap = now.truncatingRemainder(dividingBy: 75)                                                          // the alarm beacon turns now and then
        if ap < 6 || emergency {
            let a = (emergency ? t * 1.2 : ap * 2.5)
            let sweep = CGFloat(cos(a)), bx = x0 + Biolab.doorX
            p.px(bx - 2, 27.5, 4, 2, 0xE8463D); p.px(bx - 1, 28, 2, 1, 0xFFA898)
            p.poly([(bx, 28), (bx + sweep * 140 - 30, 0), (bx + sweep * 140 + 30, 0)], 0xE8463D, emergency ? 0.06 : 0.1)
        } else { p.px(x0 + Biolab.doorX - 2, 27.5, 4, 2, 0x5A1A18) }
        if emergency { p.px(x0, -2, 1004, 32, 0xE8463D, 0.06) }
    }

    /// Ceiling tubes with a soft cone of light under each; one of them failing. At night only red emergency lamps.
    private static func ceilingLights(_ p: Pen, _ x0: CGFloat, _ t: Double, _ emergency: Bool) {
        for (k, lx) in [70.0, 230, 400, 560, 720, 880].enumerated() {
            let x = x0 + CGFloat(lx)
            p.px(x - 6, 28.5, 12, 1, 0x2A3038)
            if emergency {
                p.px(x - 1, 27.5, 2, 1, 0xE8463D, 0.9); p.poly([(x - 1, 27.5), (x + 1, 27.5), (x + 14, 0), (x - 14, 0)], 0xE8463D, 0.05)
                continue
            }
            let failing = k == 3, on = !failing || hash3(Int(t * 9), 7, 7) % 5 != 0 && Int(t * 0.5) % 3 != 0
            p.px(x - 5, 27.5, 10, 1, on ? 0xE8FFF4 : 0x3A4248)
            if on { p.poly([(x - 5, 27.5), (x + 5, 27.5), (x + 22, 0), (x - 22, 0)], 0xC8FFE8, 0.05) }
        }
    }

    /// The hiding spot: three steel lockers, dented, vents near the top, handles; one stands a little open.
    static func lockers(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("bl.lockers", 40, 22) { x, y in
            let yu = 21 - y, col = x / 13, lx = x % 13
            guard col < 3, x < 39 else { return nil }
            if lx == 0 || lx == 12 { return Bz.steelLo }
            if yu == 21 { return Bz.steelHi }
            if yu >= 16 && yu <= 19 && yu % 2 == 0 && lx >= 3 && lx <= 9 { return 0x1A1E22 }                     // vents
            if lx == 10 && yu >= 9 && yu <= 12 { return 0xA8B0B8 }                                                // the handle
            if col == 1 && lx == 5 && yu == 7 || col == 0 && lx == 7 && yu == 13 { return Bz.steelLo }           // dents
            if col == 2 && lx >= 11 { return 0x0C0E10 }                                                           // one ajar
            return lx < 3 ? Bz.steelHi : col == 1 ? 0x56606C : Bz.steel
        }, cx - 20 + dx)
    }

    /// The tall thing: a vent shaft up to the ceiling: riveted duct, a ladder on the wall beside it, a grate at the
    /// top that Claude peeks out of.
    private static func ventShaft(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("bl.vent", 20, 29) { x, y in
            let yu = 28 - y
            if x >= 2 && x <= 13 {
                if yu >= 19 && yu <= 26 && x >= 3 && x <= 12 { return yu % 2 == 0 ? 0x2E363E : 0x0C0E10 }        // the grate
                if yu % 7 == 0 { return Bz.steelLo }                                                              // seams
                if (x == 3 || x == 12) && yu % 7 == 3 { return 0xA8B0B8 }                                         // rivets
                return x < 5 ? Bz.steelHi : x > 11 ? Bz.steelLo : Bz.steel
            }
            if x == 15 || x == 19 { return yu < 26 ? 0x4A525C : nil }                                             // the ladder
            if x > 15 && x < 19 && yu % 3 == 0 && yu < 26 { return 0x4A525C }
            return nil
        }, cx - 8 + dx)
        if w.inside == .tree && w.peek { face(p, cx - 6 + dx, 21, w: 8, h: 4) }
    }

    /// Home: the guard office: concrete walls, a slab roof, a big window onto a monitor that flickers, a door with a
    /// card reader beside it.
    private static func guardOffice(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage)
        put(p, pixelArt("bl.office", 62, 22) { x, y in
            let yu = 21 - y
            if yu >= 20 { return yu == 21 ? 0x5A626C : 0x4A525C }                                                 // the roof slab
            if x == 0 || x == 61 { return 0x2A3038 }
            if yu == 0 { return 0x2A3038 }
            return (x / 8 + yu / 5) % 2 == 0 ? 0x3A424C : 0x363E48
        }, hx + 1)
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x06080A : 0x4A5260); p.px(hx + 12 + hd, 13, 10, 0.6, 0x2A3038)
        if !w.doorOpen { p.px(hx + 14 + hd, 8, 6, 3, 0x1A2028); p.px(hx + 20 + hd, 5, 1, 1.5, 0xA8B0B8) }
        p.px(hx + 23.5, 6, 1.5, 2.5, 0x1A1E22); p.px(hx + 23.8, 7.5, 1, 0.6, Int(t * 0.7) % 2 == 0 ? 0x6FF2A0 : 0x2A4A30)   // card reader
        p.px(hx + 29, 5, 26, 10, 0x2A3038); p.px(hx + 30, 6, 24, 8, 0x0C1418)                                       // the big window
        let fl = 0.5 + 0.3 * CGFloat(hash3(Int(t * 6), 2, 2) % 3) / 2
        p.px(hx + 44, 7, 7, 5, 0x4FD8E8, w.lit ? 0.3 : fl * 0.6); p.px(hx + 45, 8, 5, 0.5, 0xC8F8FF, 0.5)           // the monitor
        p.px(hx + 30, 13, 24, 0.5, 0x8AB8C8, 0.2)
        homeState(p, hx, w, t, windows: [30, 44], wy: 6, chimney: (40, 22))
    }

    /// A broken jar: a cracked base, jagged glass, a glowing puddle spreading, shards.
    private static func brokenJar(_ p: Pen, _ x: CGFloat, _ t: Double) {
        let g = 0.6 + 0.2 * CGFloat(sin(t * 1.3))
        p.px(x - 14, 0, 28, 0.6, Bz.goo, 0.5 * g); p.px(x - 10, 0.5, 20, 0.5, Bz.gooHi, 0.3 * g)
        put(p, pixelArt("bl.jar", 14, 9) { xx, y in
            let yu = 8 - y
            if yu <= 1 { return yu == 0 ? Bz.steelLo : Bz.steel }
            let edge = [6, 8, 5, 7, 4, 6, 8, 5, 6, 7, 4, 6][max(0, min(11, xx - 1))]
            guard xx >= 1 && xx <= 12 && yu <= edge else { return nil }
            if xx == 1 || xx == 12 || yu == edge { return 0xC8E8F0 }
            return yu < 3 ? Bz.gooLo : nil
        }, x - 7)
        for (sx, sy) in [(-11.0, 0.0), (9, 0), (13, 0.5), (-15, 0.5)] as [(CGFloat, CGFloat)] { p.px(x + sx, sy, 1.5, 0.5, 0xC8E8F0, 0.8) }
    }

    /// The culture tanks: three tall glass cylinders with steel caps, green fluid, bubbles, cables to the ceiling;
    /// in the middle one a one-eyed blob floats asleep. One time in twenty, while Claude looks, its eye snaps open.
    private static func cultureTanks(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let e = w.tankT ?? -1, awake = w.tankEye && e >= Biolab.eyeOpen
        for (k, off) in [-30.0, 0, 30].enumerated() {
            let x = cx + CGFloat(off)
            p.px(x - 6, 3, 12, 19, Bz.goo, 0.28); p.px(x - 6, 3, 12, 19, Bz.gooHi, 0.06)                          // the fluid
            p.px(x - 6, 20.5, 12, 0.5, Bz.gooHi, 0.5)
            p.px(x - 10, 0, 20, 24, Bz.goo, 0.04)                                                                  // its glow
            for j in 0..<4 {
                let u = CGFloat((t * (0.35 + Double(k) * 0.07) + Double(j) / 4).truncatingRemainder(dividingBy: 1))
                p.px((x - 4 + CGFloat(j) * 2.5 + CGFloat(sin(Double(u) * 6 + Double(j))) * 0.6).rounded(), 3.5 + u * 16, 1, 1, Bz.gooHi, 0.7 * (1 - u))
            }
            if k == 1 {                                                                                              // the thing inside
                let bob = CGFloat(sin(t * 0.6)) * 0.8, jolt: CGFloat = awake && e < Biolab.eyeOpen + 0.4 ? CGFloat(sin(e * 60)) * 0.7 : 0
                let by = 9 + bob, bx = x + jolt
                for (tx, len) in [(-3.0, 5.0), (-1, 6), (1.5, 5), (3, 4)] as [(CGFloat, CGFloat)] {               // tentacles
                    for s in 0..<Int(len) { p.px((bx + tx + CGFloat(sin(t * 1.5 + Double(s) * 0.8 + Double(tx))) * 0.6).rounded(), by - CGFloat(s), 1, 1, 0x5A3A4A, 0.85) }
                }
                put(p, pixelArt("bl.blob", 9, 8, outline: false) { xx, y in
                    let u = (Double(xx) - 4) / 4.5, v = (Double(y) - 3.5) / 4
                    guard u * u + v * v <= 1 else { return nil }
                    return xx <= 3 && y <= 3 ? 0x8A5A6E : (xx + y) % 4 == 0 ? 0x5A3A4A : 0x6E4658
                }, bx - 4.5, by)
                if awake {                                                                                           // the eye snaps open
                    p.px(bx - 2, by + 3, 4, 3, 0xF2E05A); p.px(bx - 0.5, by + 3.5, 1.5, 2, 0x1A1410); p.px(bx - 1.5, by + 5, 1, 0.5, 0xFFFFFF)
                    p.px(bx - 5, by, 10, 9, 0xF2E05A, 0.12)
                } else { p.px(bx - 1.5, by + 4, 3, 0.5, 0x2A1A22) }
                if awake && e < Biolab.eyeOpen + 1.2 {                                                               // a rush of bubbles
                    let u = CGFloat((e - Biolab.eyeOpen) / 1.2)
                    for j in 0..<8 { p.px(bx - 4 + CGFloat(j), by + 8 + u * (10 + CGFloat(j % 3) * 2), 1, 1, 0xFFFFFF, 0.9 * (1 - u)) }
                }
            }
            put(p, pixelArt("bl.tank", 14, 27) { xx, y in                                                           // glass, caps, cables
                let yu = 26 - y
                if yu <= 2 { return yu == 2 ? Bz.steelHi : (xx % 4 == 0 ? Bz.steelLo : Bz.steel) }
                if yu >= 22 && yu <= 24 { return yu == 24 ? Bz.steelHi : Bz.steel }
                if yu >= 25 { return xx == 5 || xx == 8 ? 0x2A3038 : nil }
                if xx == 0 || xx == 13 { return 0xA8C8D0 }
                if xx == 2 && yu > 3 && yu < 21 { return 0xE8FFF8 }                                                   // a shine
                return nil
            }, x - 7)
            p.px(x - 2.5, 27, 1, 3, 0x2A3038); p.px(x + 1.5, 27, 1, 3, 0x2A3038)
            p.px(x - 4, 1, 1, 1, Int(t * 1.5 + Double(k)) % 2 == 0 ? 0x6FF2A0 : 0x1E4A2A)                           // a status light
        }
    }

    /// The chemistry bench: a steel table, a microscope, a rack of test tubes, a little burner, and the beaker that
    /// changes colour and puffs while Claude mixes.
    private static func chemBench(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 16, 0, 1, 8, Bz.steelLo); p.px(x + 15, 0, 1, 8, Bz.steelLo); p.px(x - 16, 3, 32, 0.6, Bz.steelLo)   // legs, shelf
        p.px(x - 17, 8, 34, 1.5, Bz.steelHi); p.px(x - 17, 8, 34, 0.5, 0xA8B0B8)                                    // the top
        p.px(x - 13, 9.5, 5, 1, 0x2A3038); p.px(x - 11.5, 10.5, 1.5, 6, 0x3A424C); p.px(x - 12, 15, 4, 1.5, 0x2A3038)   // microscope
        p.px(x - 9.5, 14, 2, 3, 0x3A424C); p.px(x - 10.5, 12, 3, 0.6, 0xA8B0B8)
        p.px(x - 5, 9.5, 8, 0.6, Bz.steelLo)                                                                          // a rack of tubes
        for (k, c) in ([0xE8463D, 0x4FD8E8, 0xF2E05A, 0x8A6AE8] as [UInt32]).enumerated() {
            p.px(x - 4.5 + CGFloat(k) * 2, 10, 1, 4, 0xC8E8F0, 0.7); p.px(x - 4.5 + CGFloat(k) * 2, 10, 1, 2, c)
        }
        p.px(x + 10, 9.5, 2, 2, 0x3A424C); p.px(x + 10.5, 11.5, 1, 1, 0x4F8AE8, 0.6 + 0.3 * CGFloat(sin(t * 12)))      // burner
        let m = w.mixT ?? -1, k = CGFloat(min(1, max(0, (m - Biolab.pour) / 1.4)))
        let c: UInt32 = m < Biolab.pour ? 0x4FD8E8 : k < 0.5 ? 0x8AE8A8 : 0xE86AD8
        put(p, pixelArt("bl.beaker", 6, 7) { xx, y in
            let yu = 6 - y
            if xx == 0 || xx == 5 { return yu < 6 ? 0xC8E8F0 : nil }
            return yu == 0 ? 0xC8E8F0 : nil
        }, x + 2, 9.5)
        p.px(x + 3, 10, 4, 3 + k, c, 0.85); p.px(x + 3, 12.5 + k, 4, 0.5, 0xFFFFFF, 0.4)
        if m > Biolab.pour && m < Biolab.puff + 1 {
            for j in 0..<3 { let u = CGFloat(((m - Biolab.pour) * 1.5 + Double(j) / 3).truncatingRemainder(dividingBy: 1)); p.px(x + 4 + CGFloat(j), 12 + u * 3, 0.6, 0.6, 0xFFFFFF, 0.8 * (1 - u)) }
        }
        if m > Biolab.puff && m < Biolab.puff + 1.4 {                                                                // the puff
            let u = CGFloat((m - Biolab.puff) / 1.4)
            p.px(x + 5 - 3 - u * 4, 14 + u * 6, 6 + u * 8, 3 + u * 3, 0xE86AD8, 0.5 * (1 - u))
            p.px(x + 5 - 1 - u * 2, 15 + u * 7, 3 + u * 4, 2 + u * 2, 0xFFC8F4, 0.5 * (1 - u))
        }
    }

    /// The old terminal: a chunky beige monitor on a desk, green bars of text scrolling (no real words), a keyboard,
    /// a tower with a blinking light. The cursor blinks when nobody types.
    private static func terminal(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 12, 0, 1, 8, 0x3A3028); p.px(x + 11, 0, 1, 8, 0x3A3028); p.px(x - 13, 8, 26, 1.5, 0x5A4A3A); p.px(x - 13, 9, 26, 0.5, 0x7A6650)   // desk
        p.px(x + 4, 0, 6, 7, 0x8A8478); p.px(x + 4, 6.5, 6, 0.5, 0xA8A294); p.px(x + 8, 5, 1, 0.6, Int(t * 3) % 2 == 0 ? 0x6FF2A0 : 0x2A4A30)   // tower
        put(p, pixelArt("bl.crt", 16, 13) { xx, y in
            let yu = 12 - y
            if yu == 0 { return xx >= 5 && xx <= 10 ? 0x7A7468 : nil }
            if xx >= 2 && xx <= 13 && yu >= 3 && yu <= 10 { return nil }                                            // the screen, drawn live
            return xx == 0 ? 0xC8C2B0 : xx == 15 ? 0x8A8478 : yu == 12 ? 0xC8C2B0 : 0xA8A294
        }, x - 8, 9.5)
        p.px(x - 6, 12.5, 12, 8, 0x06140C)
        let typing = w.termT != nil, rate = typing ? 6.0 : 0.6
        for row in 0..<4 {
            let line = Int(t * rate) + row, len = 3 + CGFloat(hash3(line, 4, 4) % 8)
            p.px(x - 5, 18.5 - CGFloat(row) * 1.8, len, 0.8, 0x6FF2A0, row == 0 ? 0.95 : 0.6)
        }
        if !typing && Int(t * 2) % 2 == 0 { p.px(x - 5, 13.5, 1, 1, 0x6FF2A0) }
        p.px(x - 6, 12.5, 12, 8, 0x6FF2A0, 0.06); p.px(x - 9, 10, 18, 12, 0x6FF2A0, 0.04)
        p.px(x - 9, 9.5, 9, 1, 0x3A3A38); p.px(x - 9, 10, 9, 0.4, 0x6A6A66)                                        // keyboard
        if typing { for k in 0..<3 where Int(t * 12 + Double(k)) % 3 == 0 { p.px(x - 8 + CGFloat(k) * 3, 10.2, 1, 0.4, 0xC8C8C0) } }
    }

    /// The isolation door: a heavy steel frame with hazard stripes, two leaves with little windows that slide apart,
    /// a lamp over it (red; green once the terminal unlocks it).
    private static func isolationDoor(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let e = w.termT ?? -1, unlocked = e >= Biolab.unlock
        let open = e < Biolab.doorFrom || e > Biolab.doorTo ? 0 : CGFloat(min(1, min(e - Biolab.doorFrom, Biolab.doorTo - e) / 0.6))
        p.px(x - 14, 0, 28, 22, 0x06080A)                                                                           // the dark beyond
        for side in [-1.0, 1.0] as [CGFloat] {                                                                    // the two leaves
            let lw = 14 * (1 - 0.85 * open), lx = side < 0 ? x - 14 : x + 14 - lw
            p.px(lx, 0, lw, 22, Bz.steel); p.px(lx, 21.5, lw, 0.5, Bz.steelHi)
            if lw > 6 { p.px(side < 0 ? lx + lw - 4 : lx + 2, 9, 2, 9, 0x0C1014); p.px(side < 0 ? lx + lw - 4 : lx + 2, 17.5, 2, 0.5, 0x6A7480) }   // narrow windows
            for y in stride(from: 2.0, to: 21, by: 5) { p.px(lx, CGFloat(y), lw, 0.5, Bz.steelLo) }
        }
        put(p, pixelArt("bl.doorframe", 36, 26) { xx, y in
            let yu = 25 - y
            if xx >= 4 && xx <= 31 && yu < 22 { return nil }
            if yu >= 22 && yu <= 23 { return (xx / 2) % 2 == 0 ? 0xE8C23D : 0x1A1A1A }                           // hazard stripes
            if xx < 4 || xx > 31 { return ((xx + yu) / 2) % 2 == 0 && yu < 22 ? 0xE8C23D : 0x2A2A2A }
            return Bz.steelLo
        }, x - 18)
        p.px(x - 2, 24.5, 4, 1.5, unlocked ? 0x6FF2A0 : 0xE8463D); p.px(x - 4, 23.5, 8, 4, unlocked ? 0x6FF2A0 : 0xE8463D, 0.15)
    }

    /// The friend here: a white lab mouse with pink ears and tail; it scurries, and sleeps curled by the office.
    static func labMouse(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let fur: UInt32 = 0xF0F0EC, pink: UInt32 = 0xF2A8B8
        if sleeping {
            p.px(x - 2.5, 0, 5, 2.5, fur); p.px(x - 2, 2.5, 4, 0.5, fur); p.px(x + 1.5, 2, 1, 1, pink)
            p.px(x - 4, 0.5 + max(0, wag) * 0.5, 2, 0.5, pink); p.px(x + 1.5, 1, 0.5, 0.5, 0x3A2A2A)
            return
        }
        let hop: CGFloat = moving && step ? 0.5 : 0
        p.px(x - 2.5, hop, 5, 2.5, fur); p.px(d > 0 ? x + 2 : x - 4, hop + 0.5, 2, 1.5, fur)
        p.px(d > 0 ? x + 3.5 : x - 4.5, hop + 1, 0.6, 0.6, pink); p.px(d > 0 ? x + 2.5 : x - 3, hop + 2, 1, 1, pink)
        p.px(d > 0 ? x + 2.8 : x - 3.2, hop + 1.3, 0.5, 0.5, 0x1A1410)
        p.px(d > 0 ? x - 5.5 : x + 2.5, 0.5 + wag * 0.3, 3, 0.5, pink)
    }

    /// The bird's role here: a moth, pale, fluttering.
    static func moth(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        p.px(x + 1, y + 1, 1.5, 1, 0x8A8270)
        let span: CGFloat = flying ? (up ? 1.6 : 0.8) : 1.2
        p.px(x + 1 - span, y + 1.2, span, 1.2, 0xC8C0A8); p.px(x + 2.5, y + 1.2, span, 1.2, 0xC8C0A8)
    }

    /// Dust drifting in the dark.
    static func labDust(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<14 {
            let u = (t * 0.02 + Double(i) * 0.173).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + CGFloat(i) * 71 + CGFloat(sin(t * 0.3 + Double(i))) * 6, 4 + CGFloat(u) * 20, 0.5, 0.5, 0xC8D0D8, 0.25)
        }
    }
}
