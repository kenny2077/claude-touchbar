import CoreGraphics
import Foundation

// MARK: Bio lab, in big pixels (one texel = 1 pt) with selective outlines: an original island research facility in
// the survival-horror manner: gritty concrete and steel, cold fluorescent light, sickly green fluid. Behind, a catwalk
// runs along the wall under ducts and pipes. From the left: cryo storage units, a tall incubation tube with something
// gaunt asleep in the frost (the tall thing, a ladder up its side), the staff quarters (home), a rack of specimen
// jars, three culture tanks (an amber one, the green one with a one-eyed blob, a cracked one drained into a puddle),
// strip curtains over a dark doorway, a microscope desk, an old terminal, an empty cage with its bars bent apart, the
// containment door, a first-aid station. Pipes drip, vents breathe. Steady light, nothing flashing; never gory.

/// Where things stand in the lab (stage points), and the timing of its acts (seconds into them).
enum Biolab {
    static let shelfX: CGFloat = 362, tankX: CGFloat = 478, curtainX: CGFloat = 572, microX: CGFloat = 640
    static let termX: CGFloat = 738, cageX: CGFloat = 812, doorX: CGFloat = 905, kitX: CGFloat = 962
    static let eyeOpen = 2.4, unlock = 3.0, doorFrom = 3.2, doorTo = 5.4, look = 2.8
}

private enum Bz {
    static let wall: UInt32 = 0x1E2528, wallHi: UInt32 = 0x262E32, wallLo: UInt32 = 0x171C1F
    static let paint: UInt32 = 0x24302E, paintHi: UInt32 = 0x2E3C3A
    static let steel: UInt32 = 0x5A6470, steelHi: UInt32 = 0x7A8692, steelLo: UInt32 = 0x3A424C, dark: UInt32 = 0x2A3236
    static let goo: UInt32 = 0x3AE87A, gooHi: UInt32 = 0xA8FFC8, hazard: UInt32 = 0xD8A82A
    static let tube: UInt32 = 0xD8F4EC, emergency: UInt32 = 0xE8463D
}

extension Scenery {
    // MARK: The world

    static func biolab(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, night = Pirate.light == .night
        put(p, sprite("bl2.wall", 1004, 32) { q in
            for x in 0..<1004 {                                                                                     // concrete over a painted band
                let col = x / 48, grime = hash3(x / 2, col, 5) % 13 == 0 ? CGFloat(4 + hash3(x, 2, 2) % 10) : 0
                for y in stride(from: 6, to: 30, by: 1) {
                    let n = hash3(x, y, 9) % 9
                    q.px(CGFloat(x), CGFloat(y), 1, 1, x % 48 == 0 || y == 18 ? Bz.wallLo : n == 0 ? Bz.wallHi : Bz.wall)
                }
                if grime > 0 { q.px(CGFloat(x), 30 - grime, 1, grime, 0x14181A) }                                     // stains running down
                q.px(CGFloat(x), 0, 1, 6, hash3(x, 1, 4) % 11 == 0 ? 0x202A28 : Bz.paint); q.px(CGFloat(x), 5.5, 1, 0.5, Bz.paintHi)
            }
            q.px(0, 18.5, 1004, 1, 0x2A3236); q.px(0, 19.5, 1004, 0.5, 0x3A4448)                                  // the catwalk behind
            for x in stride(from: 0, to: 1004, by: 2) { q.px(CGFloat(x), 18.5, 1, 0.5, 0x1A2022) }
            q.px(0, 22.8, 1004, 0.5, 0x3A4448); q.px(0, 21, 1004, 0.3, 0x2E363A)                                   // its rails
            for x in stride(from: 8, to: 1004, by: 16) { q.px(CGFloat(x), 19.5, 0.6, 3.6, 0x2E363A) }
            for x in stride(from: 40, to: 1004, by: 96) {                                                          // brackets under it
                q.px(CGFloat(x), 12, 1, 6.5, 0x262E32)
                for k in 0..<6 { q.px(CGFloat(x) + 1 + CGFloat(k), 17.5 - CGFloat(k), 1, 1, 0x262E32) }
            }
            q.px(0, 25, 1004, 3, Bz.dark); q.px(0, 27.5, 1004, 0.5, 0x3A4448); q.px(0, 25, 1004, 0.5, 0x1A2022)   // a big duct
            for x in stride(from: 14, to: 1004, by: 32) { q.px(CGFloat(x), 25, 1, 3, 0x22292C) }
            q.px(0, 23.8, 1004, 0.8, 0x2E363A)                                                                       // a pipe
            for x in stride(from: 60, to: 1004, by: 130) { q.px(CGFloat(x), 23.4, 2, 1.6, 0x4A3A32); q.px(CGFloat(x) + 0.5, 25, 1, 0.5, 0x7A2A22) }   // valves
            q.px(0, 28, 1004, 2, 0x0E1214)                                                                           // the ceiling
            for x in [190, 420, 600, 860] { q.px(CGFloat(x), 0, 2, 25, 0x262E32); q.px(CGFloat(x), 0, 0.5, 25, 0x323C40); q.px(CGFloat(x) - 0.5, 8, 3, 1, 0x323C40) }   // down pipes
            for x in [96, 538, 930] {                                                                                // vent grates
                q.px(CGFloat(x), 9, 10, 6, 0x0C0E10); q.px(CGFloat(x) - 0.5, 8.5, 11, 0.5, 0x323C40)
                for k in 0..<3 { q.px(CGFloat(x), 10 + CGFloat(k) * 2, 10, 0.8, 0x2E363E) }
            }
        }, x0, 0)
        put(p, sprite("bl2.floor", 1004, 2) { q in                                                                 // steel grating
            for i in 0..<1004 {
                q.px(CGFloat(i), 0, 1, 1.5, i % 3 == 0 ? 0x14181A : hash3(i, 3, 1) % 6 == 0 ? 0x2A3034 : 0x222A2D)
                q.px(CGFloat(i), 1.2, 1, 0.3, 0x3A4246)
            }
        }, x0, -1.5)
        for (k, lx) in [80.0, 225, 400, 530, 690, 860, 960].enumerated() {                                          // tube lights, steady
            let x = x0 + CGFloat(lx), on = !night || k % 2 == 0
            p.px(x - 7, 27.5, 14, 1, 0x2A3236); p.px(x - 6, 27, 12, 0.5, on ? Bz.tube : 0x3A4248)
            if on { p.poly([(x - 6, 27), (x + 6, 27), (x + 24, 0), (x - 24, 0)], 0xC8F0E4, night ? 0.03 : 0.05) }
        }
        if night { for lx in [150.0, 450, 760] { p.px(x0 + CGFloat(lx) - 1, 26, 2, 1, Bz.emergency, 0.9); p.poly([(x0 + CGFloat(lx) - 1, 26), (x0 + CGFloat(lx) + 1, 26), (x0 + CGFloat(lx) + 12, 0), (x0 + CGFloat(lx) - 12, 0)], Bz.emergency, 0.05) } }
        for wx in [420.0, 880] {                                                                                     // warning signs (a symbol, no words)
            let sx = x0 + CGFloat(wx)
            put(p, pixelArt("bl2.warn2", 9, 7) { xx, y in
                let yu = 6 - y
                guard abs(Double(xx) - 4) <= 4.4 - Double(yu) * 0.7 else { return nil }
                if xx == 4 && (yu == 1 || yu == 3 || yu == 4) { return 0x1A1A1A }                                   // an exclamation mark
                return Bz.hazard
            }, sx - 4.5, 14)
        }
        for (a, b) in [(150.0, 205.0), (300, 340), (600, 660), (780, 840)] as [(CGFloat, CGFloat)] {               // cables drooping from the duct
            for k in 0...20 {
                let u = CGFloat(k) / 20, sag = 4 * u * (1 - u) * 4
                p.px((x0 + a + (b - a) * u).rounded(), 24.8 - sag, 1, 0.5, 0x14181A)
            }
        }
        themedHide(p, x0 + X[.hedge]!, w, t)
        cryoTube(p, x0 + X[.tree]!, w, t)
        staffQuarters(p, x0 + X[.cottage]! - 32, w, t)
        specimenRack(p, x0 + Biolab.shelfX, t)
        cultureTanks(p, x0 + Biolab.tankX, w, t)
        stripCurtain(p, x0 + Biolab.curtainX, t)
        microscopeDesk(p, x0 + Biolab.microX, w, t)
        terminal(p, x0 + Biolab.termX, w, t)
        brokenCage(p, x0 + Biolab.cageX)
        containmentDoor(p, x0 + Biolab.doorX, w, t)
        firstAid(p, x0 + Biolab.kitX)
        for (k, dx) in [255.0, 420.5, 690].enumerated() {                                                          // drips, ripples
            let u = CGFloat((t * 0.6 + Double(k) * 0.37).truncatingRemainder(dividingBy: 1))
            p.px(x0 + CGFloat(dx), (23 - u * 23).rounded(), 0.5, 1, 0x8AB8C8, 0.7)
            if u > 0.85 { p.px(x0 + CGFloat(dx) - 2 * (u - 0.85) / 0.15 * 2, 0, 1 + 4 * (u - 0.85) / 0.15 * 2, 0.5, 0x8AB8C8, 0.4) }
        }
        for v in [101.0, 543, 935] {                                                                              // the vents breathe
            for k in 0..<3 {
                let u = CGFloat((t * 0.25 + Double(k) / 3 + v * 0.01).truncatingRemainder(dividingBy: 1))
                p.px(x0 + CGFloat(v) + u * 4, 15 + u * 6, 3 + u * 3, 1.5, 0xA8B0B8, 0.18 * (1 - u))
            }
        }
        if night { p.px(x0, -2, 1004, 32, 0x0A0608, 0.2) }
    }

    /// Cryo storage: two upright freezer units in white enamel, frost on their tops, a blue readout each, a blank
    /// yellow label, hoses up into the duct; a little cold mist creeping out at their feet.
    static func freezers(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("bl2.freezer", 40, 18) { x, y in
            let yu = 17 - y, u = x % 21
            guard x < 41, u <= 18 else { return nil }
            if yu == 0 { return u == 1 || u == 17 ? 0x2A3034 : nil }                                               // feet
            if yu >= 15 && (u + yu * 3 + x / 21) % 5 < 2 { return 0xE8F4F8 }                                       // frost
            if yu == 17 { return 0xC8D0D4 }
            if u >= 3 && u <= 8 && yu >= 13 && yu <= 14 { return 0x1A3A5A }                                         // the readout
            if u >= 4 && u <= 6 && yu == 14 { return 0x6FC8F2 }
            if u >= 11 && u <= 15 && yu >= 9 && yu <= 11 { return Bz.hazard }                                      // a blank label
            if u == 16 && yu >= 4 && yu <= 11 { return 0x6A7478 }                                                   // the handle
            if yu == 2 { return 0x8A9498 }                                                                          // the kick seam
            return u <= 1 ? 0xD8E0E4 : u >= 17 ? 0x8E989C : 0xB4BCC0
        }, cx - 20)
        p.px(cx - 12, 17.5, 1, 7, 0x2A3236); p.px(cx + 9, 17.5, 1, 7, 0x2A3236)                                     // hoses
        for k in 0..<4 {
            let u = CGFloat((t * 0.15 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px(cx - 18 + CGFloat(k) * 10 + u * 6, 0, 4 + u * 3, 1.2, 0xE8F4F8, 0.25 * (1 - u))
        }
    }

    /// The tall thing: an incubation tube from floor to ceiling: a plinth with hazard stripes, frosted glass, cold
    /// fluid, something gaunt and still inside, head bowed; a riveted cap with hoses, a ladder up its side. Claude
    /// peeks over the cap from the top.
    private static func cryoTube(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        p.px(x - 9, 5, 18, 18, 0x1E4448); p.px(x - 9, 15, 18, 8, 0x3A6A70, 0.5); p.px(x - 9, 20, 18, 3, 0xD8F0F4, 0.3)   // fluid, frost
        p.px(x - 14, 0, 28, 26, 0x6AC8D0, 0.04)
        let bob = CGFloat(sin(t * 0.4)) * 0.5
        let rows = ["....##....", "...###....", "...####...", "....##....", "..######..", ".#######..", ".#.#####.#", "#..####..#",
                    "#..####...", "#...###...", "#..####...", "...##.#...", "...#..##..", "..##...#..", "..#....#..", "..#....##."]
        for (r, row) in rows.enumerated() {                                                                         // gaunt, bowed, still
            for (i, ch) in row.enumerated() where ch == "#" { p.px(x - 5 + CGFloat(i), 21 - CGFloat(r) + bob, 1, 1, 0x0E2224, 0.62) }
        }
        p.px(x - 4, 16 + bob, 1, 2, 0x4A8A90, 0.35); p.px(x - 2, 20 + bob, 1, 1, 0x4A8A90, 0.35)                     // rim light on its shoulder
        p.px(x - 1, 21.5 + bob, 0.5, 1.5, 0x14282A, 0.8); p.px(x + 1, 21 + bob, 0.5, 2, 0x14282A, 0.8)               // hoses into its head
        p.px(x - 9, 5, 18, 5, 0xD8F0F4, 0.18)                                                                         // frost settles low
        for j in 0..<3 {
            let u = CGFloat((t * 0.25 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
            p.px((x - 6 + CGFloat(j) * 6).rounded(), 6 + u * 15, 1, 1, 0xC8F0F4, 0.6 * (1 - u))
        }
        put(p, pixelArt("bl2.cryo", 26, 29) { xx, y in
            let yu = 28 - y
            if xx >= 23 {                                                                                            // the ladder
                if xx == 23 || xx == 25 { return yu <= 25 ? 0x3A4448 : nil }
                return yu % 3 == 0 && yu <= 25 ? 0x5A666C : nil
            }
            if xx == 22 { return nil }
            if yu <= 4 {                                                                                             // the plinth
                if yu == 2 { return (xx / 2) % 2 == 0 ? Bz.hazard : 0x1A1A1A }
                if yu == 4 { return Bz.steelHi }
                return xx < 4 ? Bz.steelHi : xx > 18 ? Bz.steelLo : Bz.steel
            }
            if yu >= 26 {                                                                                            // the cap's top
                guard xx >= 5 && xx <= 16 else { return nil }
                return yu == 28 ? (xx % 4 == 1 ? 0x2A3236 : nil) : xx < 8 ? Bz.steelHi : Bz.steel
            }
            if yu >= 23 {
                if yu == 23 { return Bz.steelLo }
                if yu == 24 && xx % 3 == 1 { return 0x9AA6AC }                                                     // rivets
                return xx < 4 ? Bz.steelHi : xx > 18 ? Bz.steelLo : Bz.steel
            }
            return xx == 2 || xx == 21 ? 0x6A8A90 : nil                                                              // the glass's edges
        }, x - 12)
        p.px(x - 7, 6, 0.6, 16, 0xE8FFF8, 0.45); p.px(x - 5.5, 8, 0.4, 10, 0xE8FFF8, 0.2); p.px(x + 7, 6, 0.4, 16, 0xE8FFF8, 0.15)   // shine
        p.px(x - 3, 28, 1, 2, 0x2A3236); p.px(x + 2, 28, 1, 2, 0x2A3236)                                               // hoses to the ceiling
        p.px(x + 6, 1, 1, 1, Int(t * 0.8) % 2 == 0 ? 0x6FC8F2 : 0x1A3A5A)                                             // a slow status light
        if w.inside == .tree && w.peek { face(p, x - 4, 25.5, w: 8, h: 3.5) }
    }

    /// Home: the staff quarters: a two-storey block of cast concrete panels under a flat overhang, a heavy steel
    /// door with a small window and a card reader (red; green as it opens), a wide wired-glass window onto a bunk
    /// and a locker, a row of small frosted windows upstairs, a duct up into the ceiling. Grey and cold, nothing else.
    private static func staffQuarters(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage), bx = hx + hd
        p.px(bx + 27, 4, 31, 7, 0x0C1012)                                                                          // inside, dim
        p.px(bx + 29, 4, 12, 1.2, 0x3A4044); p.px(bx + 29, 7, 12, 1, 0x3A4044); p.px(bx + 29, 4, 0.8, 5, 0x3A4044)   // a bunk
        p.px(bx + 30, 5.2, 10, 0.8, 0x6A7074); p.px(bx + 30, 8, 10, 0.8, 0x6A7074)
        p.px(bx + 49, 4, 5, 6.5, 0x2E3438); p.px(bx + 51.3, 4, 0.4, 6.5, 0x1A1E20)                                  // a locker
        put(p, pixelArt("bl3.quarters", 64, 24) { x, y in
            let yu = 23 - y
            if yu == 23 { return x == 0 ? 0x8A9092 : 0x6E7476 }                                                    // the overhang
            if yu == 22 { return x >= 1 && x <= 62 ? 0x2E3234 : nil }                                              // its shadow
            guard x >= 1 && x <= 62 else { return nil }
            if yu <= 1 { return 0x2A2E30 }                                                                         // the plinth
            if x >= 7 && x <= 19 && yu <= 15 {                                                                     // the door
                if x == 7 || x == 19 || yu == 15 { return 0x2A2E30 }
                if x >= 10 && x <= 16 && yu >= 9 && yu <= 12 { return x == 10 || x == 16 || yu == 9 || yu == 12 ? 0x4A5054 : 0x1A2226 }   // its window
                if yu == 6 && x >= 16 && x <= 17 { return 0xA8B0B4 }                                               // the handle
                if yu == 2 || yu == 13 { return 0x4A5054 }
                return x <= 9 ? 0x7A8286 : 0x626A6E
            }
            if x >= 26 && x <= 58 && yu >= 3 && yu <= 11 {                                                         // the wired-glass window
                return x == 26 || x == 58 || yu == 3 || yu == 11 ? 0x3A3E40 : nil
            }
            for wx in [26, 35, 44, 53] where x >= wx && x <= wx + 5 && yu >= 15 && yu <= 19 {                      // frosted windows upstairs
                if x == wx || x == wx + 5 || yu == 15 || yu == 19 { return 0x3A3E40 }
                return yu == 18 ? 0xC8D4D8 : 0xA8B4B8
            }
            if yu == 13 || x % 16 == 0 { return 0x44484A }                                                          // panel seams
            if hash3(x, yu, 3) % 13 == 0 { return 0x52565A }                                                         // pitting
            return x <= 3 ? 0x6E7274 : x >= 60 ? 0x4A4E50 : 0x5A5E60
        }, bx)
        for k in 0..<5 { p.px(bx + 27 + CGFloat(k) * 6.5, 4, 0.3, 7, 0x6A7074, 0.35) }; p.px(bx + 27, 7.4, 31, 0.3, 0x6A7074, 0.35)   // the wire in the glass
        p.px(bx + 21, 7, 2, 3, 0x1A1E20); p.px(bx + 21.5, 9, 1, 0.6, w.doorOpen ? 0x6FF2A0 : Bz.emergency)           // card reader
        if w.doorOpen { p.px(bx + 8, 2, 11, 13, 0x0A0C0E) }
        p.px(bx + 48, 24, 6, 4, 0x2E3438); p.px(bx + 48, 24, 1, 4, 0x3E464A)                                        // the duct up
        homeState(p, hx, w, t, windows: [28, 44], wy: 3, chimney: (50, 24))
    }

    /// A steel rack of specimen jars: murky amber, green and grey fluid, a little thing curled in each, tendrils
    /// swaying; blank tags; one jar glowing faintly.
    private static func specimenRack(_ p: Pen, _ x: CGFloat, _ t: Double) {
        put(p, pixelArt("bl2.rack", 30, 21) { xx, y in
            let yu = 20 - y
            if xx <= 1 || xx >= 28 { return xx == 0 || xx == 28 ? Bz.steelHi : Bz.steelLo }
            if yu == 0 || yu == 7 || yu == 14 || yu == 20 { return Bz.steel }
            return nil
        }, x - 15)
        let jars: [(CGFloat, CGFloat, UInt32, Int)] = [(-12, 1, 0xC8A04A, 0), (-7, 1, 0x6AB87A, 1), (-2, 1, 0x8A9A8A, 2), (4, 1, 0xC8A04A, 1), (9, 1, 0x6AB87A, 0),
                                                       (-12, 8, 0x8A9A8A, 1), (-6, 8, 0xC8A04A, 2), (1, 8, 0x6AB87A, 0), (7, 8, 0x8A9A8A, 2),
                                                       (-10, 15, 0x6AB87A, 2), (-3, 15, 0x3AE87A, 0), (5, 15, 0xC8A04A, 1)]
        for (k, (jx, jy, c, kind)) in jars.enumerated() {
            let bx = x + jx, sw = CGFloat(sin(t * 0.9 + Double(k))) * 0.4
            p.px(bx, jy, 4, 4, c, 0.38); p.px(bx + 0.5, jy + 4, 3, 0.6, c, 0.38)                                          // rounded glass
            switch kind {
            case 0: for s in 0..<4 { p.px((bx + 1.5 + CGFloat(sin(t * 1.2 + Double(s) + Double(k))) * 0.6).rounded(), jy + 0.5 + CGFloat(s), 1, 1, 0x4A2A2A, 0.85) }   // a tendril
            case 1: p.px(bx + 1, jy + 1.5 + sw, 2, 2, 0xD8C8B0, 0.9); p.px(bx + 1.5, jy + 2 + sw, 1, 1, 0x3A2A20)                   // an eye
            default: p.px(bx + 0.5, jy + 1, 3, 1.5, 0x6A4A3A, 0.9); p.px(bx + 2.5, jy + 2.5 + sw, 1, 1, 0x6A4A3A, 0.9)            // a curled larva
            }
            p.px(bx + 0.5, jy + 4.6, 3, 0.8, 0x6A7478); p.px(bx + 0.3, jy + 0.8, 0.4, 3, 0xFFFFFF, 0.45)                   // lid, shine
            p.px(bx, jy, 4, 0.3, c, 0.6)
            if k % 3 == 1 { p.px(bx + 3.2, jy + 1, 1.2, 1.4, 0xE8E0C8, 0.85) }                                     // a blank tag on a string
        }
        p.px(x - 6, 14, 8, 8, Bz.goo, 0.06 + 0.02 * CGFloat(sin(t * 0.8)))
    }

    /// The culture tanks: an amber one with a knot of tendrils, the green one where a one-eyed blob floats asleep
    /// (one time in twenty, while Claude looks, its eye snaps open), and a cracked one, drained into a puddle.
    private static func cultureTanks(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let e = w.tankT ?? -1, awake = w.tankEye && e >= Biolab.eyeOpen
        for (k, off) in [-22.0, 0, 22].enumerated() {
            let x = cx + CGFloat(off), fluid: UInt32 = k == 0 ? 0xC8A04A : Bz.goo, level: CGFloat = k == 2 ? 3 : 19
            p.px(x - 6, 3, 12, level, fluid, 0.28); p.px(x - 6, 3 + level - 0.5, 12, 0.5, k == 0 ? 0xF2D08A : Bz.gooHi, 0.5)
            if k != 2 { p.px(x - 10, 0, 20, 24, fluid, 0.04) }
            for j in 0..<(k == 2 ? 0 : 4) {
                let u = CGFloat((t * (0.35 + Double(k) * 0.07) + Double(j) / 4).truncatingRemainder(dividingBy: 1))
                p.px((x - 4 + CGFloat(j) * 2.5 + CGFloat(sin(Double(u) * 6 + Double(j))) * 0.6).rounded(), 3.5 + u * 16, 1, 1, k == 0 ? 0xFFF0C8 : Bz.gooHi, 0.6 * (1 - u))
            }
            if k == 0 {                                                                                              // a knot of tendrils
                for s in 0..<5 { for j in 0..<6 { p.px((x - 3 + CGFloat(s) * 1.5 + CGFloat(sin(t * 0.8 + Double(j) * 0.7 + Double(s))) * 0.7).rounded(), 8 + CGFloat(j) * 1.2, 1, 1, 0x6A3A2A, 0.75) } }
                p.px(x - 2.5, 11, 5, 3, 0x7A4A36, 0.85)
            }
            if k == 1 {                                                                                              // the thing inside
                let bob = CGFloat(sin(t * 0.6)) * 0.8, jolt: CGFloat = awake && e < Biolab.eyeOpen + 0.4 ? CGFloat(sin(e * 60)) * 0.7 : 0
                let by = 9 + bob, bx = x + jolt
                for (tx, len) in [(-3.0, 5.0), (-1, 6), (1.5, 5), (3, 4)] as [(CGFloat, CGFloat)] {
                    for s in 0..<Int(len) { p.px((bx + tx + CGFloat(sin(t * 1.5 + Double(s) * 0.8 + Double(tx))) * 0.6).rounded(), by - CGFloat(s), 1, 1, 0x5A3A4A, 0.85) }
                }
                put(p, pixelArt("bl.blob", 9, 8, outline: false) { xx, y in
                    let u = (Double(xx) - 4) / 4.5, v = (Double(y) - 3.5) / 4
                    guard u * u + v * v <= 1 else { return nil }
                    return xx <= 3 && y <= 3 ? 0x8A5A6E : (xx + y) % 4 == 0 ? 0x5A3A4A : 0x6E4658
                }, bx - 4.5, by)
                if awake {
                    p.px(bx - 2, by + 3, 4, 3, 0xF2E05A); p.px(bx - 0.5, by + 3.5, 1.5, 2, 0x1A1410); p.px(bx - 1.5, by + 5, 1, 0.5, 0xFFFFFF)
                    p.px(bx - 5, by, 10, 9, 0xF2E05A, 0.12)
                    if e < Biolab.eyeOpen + 1.2 { let u = CGFloat((e - Biolab.eyeOpen) / 1.2); for j in 0..<8 { p.px(bx - 4 + CGFloat(j), by + 8 + u * (10 + CGFloat(j % 3) * 2), 1, 1, 0xFFFFFF, 0.9 * (1 - u)) } }
                } else { p.px(bx - 1.5, by + 4, 3, 0.5, 0x2A1A22) }
            }
            put(p, pixelArt("bl.tank", 14, 27) { xx, y in
                let yu = 26 - y
                if yu <= 2 { return yu == 2 ? Bz.steelHi : (xx % 4 == 0 ? Bz.steelLo : Bz.steel) }
                if yu >= 22 && yu <= 24 { return yu == 24 ? Bz.steelHi : Bz.steel }
                if yu >= 25 { return xx == 5 || xx == 8 ? 0x2A3038 : nil }
                if xx == 0 || xx == 13 { return 0xA8C8D0 }
                if xx == 2 && yu > 3 && yu < 21 { return 0xE8FFF8 }
                return nil
            }, x - 7)
            p.px(x - 2.5, 27, 1, 3, 0x2A3038); p.px(x + 1.5, 27, 1, 3, 0x2A3038)
            p.px(x - 4, 1, 1, 1, k == 2 ? 0x5A1A18 : 0x6FF2A0)                                                     // status lights, steady
        }
        let cx2 = cx + 22                                                                                            // the cracked one
        for k in 0..<7 {                                                                                             // a star of cracks
            let a = Double(k) / 7 * 2 * .pi + 0.3, len = 2 + Double(hash3(k, 5, 5) % 3)
            for s in 1...Int(len) { p.px((cx2 + 1 + CGFloat(cos(a) * Double(s))).rounded(), (14 + CGFloat(sin(a) * Double(s))).rounded(), 0.6, 0.6, 0xE8FFF8, 0.75) }
        }
        p.px(cx2 + 0.5, 13.5, 1.2, 1.2, 0x0A0E10, 0.7)
        p.c.setFillColor(rgb(Bz.goo).copy(alpha: 0.35)!); p.c.fillEllipse(in: CGRect(x: cx2 - 6, y: p.groundY - 0.6, width: 24, height: 1.4))   // the puddle
        p.px(cx2 + 2, 0, 8, 0.4, Bz.gooHi, 0.4)
    }

    /// Strip curtains over a dark doorway: a steel frame, clouded plastic strips stirring a little in the draught.
    private static func stripCurtain(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x - 14, 0, 28, 23, 0x080C0E); p.px(x - 10, 0, 20, 16, Bz.goo, 0.05)                                       // dark, a green haze far in
        p.px(x - 15, 23, 30, 1.5, Bz.steel); p.px(x - 15, 24, 30, 0.5, Bz.steelHi); p.px(x - 15, 0, 1, 23, Bz.steelLo); p.px(x + 14, 0, 1, 23, Bz.steelLo)
        for k in 0..<11 {
            let sx = x - 13 + CGFloat(k) * 2.5, sway = CGFloat(sin(t * 0.7 + Double(k) * 0.9)) * 0.4
            p.px(sx, 12, 2, 11, 0xC8DCDC, 0.34); p.px(sx + sway, 0.5, 2, 11.5, 0xC8DCDC, 0.3)
            p.px(sx, 12, 0.4, 11, 0xF0F8F8, 0.4); p.px(sx + sway, 0.5, 0.4, 11.5, 0xF0F8F8, 0.32)
            if k % 4 == 2 { p.px(sx + sway, 0.5, 2, 3, 0x3A4A3A, 0.3) }                                                // grime at the hem
        }
        for k in 0..<6 { p.px(x - 14 + CGFloat(k) * 5, -0.2, 2.5, 0.4, k % 2 == 0 ? Bz.hazard : 0x1A1A1A) }        // tape on the floor
    }

    /// The microscope desk: a steel table, a microscope, a rack of sample tubes, a little centrifuge, and a monitor
    /// showing what is on the slide: a curled thing that wriggles (bright while Claude looks).
    private static func microscopeDesk(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 16, 0, 1, 8, Bz.steelLo); p.px(x + 15, 0, 1, 8, Bz.steelLo); p.px(x - 16, 3, 32, 0.6, Bz.steelLo)
        p.px(x - 17, 8, 34, 1.5, Bz.steelHi); p.px(x - 17, 8, 34, 0.5, 0xA8B0B8)
        put(p, pixelArt("bl2.scope", 7, 10) { xx, y in                                                              // the microscope
            let yu = 9 - y
            if yu == 0 { return xx >= 1 && xx <= 6 ? Bz.dark : nil }
            if xx >= 5 && yu >= 1 && yu <= 6 { return xx == 5 ? 0xC8D0D4 : 0xA8B0B8 }                              // the arm
            if yu >= 3 && yu <= 4 && xx >= 1 && xx <= 4 { return 0x3A4448 }                                        // the stage
            if xx >= 2 && xx <= 4 && yu >= 5 { return yu >= 8 ? 0x1A1E20 : 0xD8DCE0 }                              // the tube
            return nil
        }, x - 14, 9.5)
        p.px(x - 7, 9.5, 8, 0.6, Bz.steelLo)
        for (k, c) in ([0xE8463D, 0x6FC8F2, 0xF2E05A, 0x8AF28A] as [UInt32]).enumerated() { p.px(x - 6.5 + CGFloat(k) * 2, 10, 1, 4, 0xC8E8F0, 0.7); p.px(x - 6.5 + CGFloat(k) * 2, 10, 1, 2, c) }
        p.px(x - 1, 9.5, 4, 3, 0xD8DCE0); p.px(x - 1, 12.5, 4, 0.5, 0x8A9498)                                       // the centrifuge
        let busy = w.microT != nil
        put(p, pixelArt("bl2.mon", 13, 10) { xx, y in
            let yu = 9 - y
            if yu == 0 { return xx >= 5 && xx <= 7 ? Bz.dark : nil }
            if xx >= 1 && xx <= 11 && yu >= 2 && yu <= 8 { return nil }
            return xx == 0 ? 0x4A5458 : 0x2A3236
        }, x + 3, 9.5)
        p.px(x + 4, 11.5, 11, 7, 0x061008)
        for s in 0..<9 {                                                                                             // the thing on the slide
            let u = Double(s) / 8, yy = 14.5 + CGFloat(sin(u * 5 + t * (busy ? 3 : 0.6))) * 1.6
            p.px(x + 5 + CGFloat(s), yy, 1, 1.2, 0x8AF28A, busy ? 0.95 : 0.4)
        }
        p.px(x + 4, 11.5, 11, 7, 0x8AF28A, busy ? 0.06 : 0.02)
        if busy { p.px(x - 15, 8, 14, 10, 0xF2F0D8, 0.05) }
    }

    /// The old terminal: a chunky beige monitor on a desk, green bars scrolling (no real words), a keyboard, a tower,
    /// a keycard slot. The cursor blinks slowly when nobody types.
    private static func terminal(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 12, 0, 1, 8, 0x3A3028); p.px(x + 11, 0, 1, 8, 0x3A3028); p.px(x - 13, 8, 26, 1.5, 0x5A4A3A); p.px(x - 13, 9, 26, 0.5, 0x7A6650)
        p.px(x + 4, 0, 6, 7, 0x8A8478); p.px(x + 4, 6.5, 6, 0.5, 0xA8A294); p.px(x + 5, 4, 3, 0.5, 0x2A2A28); p.px(x + 8, 5, 1, 0.6, 0x6FF2A0)
        put(p, pixelArt("bl.crt", 16, 13) { xx, y in
            let yu = 12 - y
            if yu == 0 { return xx >= 5 && xx <= 10 ? 0x7A7468 : nil }
            if xx >= 2 && xx <= 13 && yu >= 3 && yu <= 10 { return nil }
            return xx == 0 ? 0xC8C2B0 : xx == 15 ? 0x8A8478 : yu == 12 ? 0xC8C2B0 : 0xA8A294
        }, x - 8, 9.5)
        p.px(x - 6, 12.5, 12, 8, 0x06140C)
        let typing = w.termT != nil, rate = typing ? 6.0 : 0.4
        for row in 0..<4 {
            let line = Int(t * rate) + row, len = 3 + CGFloat(hash3(line, 4, 4) % 8)
            p.px(x - 5, 18.5 - CGFloat(row) * 1.8, len, 0.8, 0x6FF2A0, row == 0 ? 0.95 : 0.6)
        }
        if !typing && Int(t) % 2 == 0 { p.px(x - 5, 13.5, 1, 1, 0x6FF2A0) }
        p.px(x - 6, 12.5, 12, 8, 0x6FF2A0, 0.06); p.px(x - 9, 10, 18, 12, 0x6FF2A0, 0.03)
        p.px(x - 9, 9.5, 9, 1, 0x3A3A38); p.px(x - 9, 10, 9, 0.4, 0x6A6A66)
        if typing { for k in 0..<3 where Int(t * 12 + Double(k)) % 3 == 0 { p.px(x - 8 + CGFloat(k) * 3, 10.2, 1, 0.4, 0xC8C8C0) } }
    }

    /// An empty specimen cage: heavy bars, two of them bent wide apart from inside, a snapped chain on the floor.
    private static func brokenCage(_ p: Pen, _ x: CGFloat) {
        put(p, pixelArt("bl2.cage", 24, 18) { xx, y in
            let yu = 17 - y
            if yu >= 16 || yu <= 1 { return yu == 17 || yu == 1 ? Bz.steelHi : Bz.steelLo }
            let bend = Double(yu - 1) / 14, bow = sin(bend * .pi) * 4
            for (bx, s) in [(10.0, -1.0), (13, 1)] where abs(Double(xx) - (bx + s * bow)) < 0.7 { return Bz.steelHi }
            if xx % 3 == 1 && xx != 10 && xx != 13 { return xx < 3 ? Bz.steelHi : Bz.steel }
            if yu == 9 && xx % 3 != 1 { return Bz.steelLo }                                                          // a cross bar
            return nil
        }, x - 12)
        p.px(x - 10, 0, 20, 16, 0x0A0E10, 0.35)                                                                       // its dark inside
        for k in 0..<9 { p.px(x - 9 + CGFloat(hash3(k, 7, 7) % 18), 2, 1.5, 0.4, 0x8A7A4A, 0.7) }                    // old straw
        for k in 0..<5 { p.px(x + 6 + CGFloat(k) * 1.6, 1.5 - CGFloat(k % 2) * 0.5, 1.2, 0.8, 0x6A7478) }           // a snapped chain
        p.px(x + 14, 1, 1.5, 0.8, 0x6A7478)
    }

    /// The containment door: a heavy steel frame with hazard stripes, two leaves with narrow windows that slide
    /// apart once the terminal unlocks them, a lamp over it (red; green when unlocked).
    private static func containmentDoor(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let e = w.termT ?? -1, unlocked = e >= Biolab.unlock
        let open = e < Biolab.doorFrom || e > Biolab.doorTo ? 0 : CGFloat(min(1, min(e - Biolab.doorFrom, Biolab.doorTo - e) / 0.6))
        p.px(x - 14, 0, 28, 22, 0x06080A)
        if open > 0 { p.px(x - 6 * open, 0, 12 * open, 22, Bz.goo, 0.06 * open) }                                    // a green haze beyond
        for side in [-1.0, 1.0] as [CGFloat] {
            let lw = 14 * (1 - 0.85 * open), lx = side < 0 ? x - 14 : x + 14 - lw
            p.px(lx, 0, lw, 22, Bz.steel); p.px(lx, 21.5, lw, 0.5, Bz.steelHi); p.px(side < 0 ? lx : lx + lw - 1, 0, 1, 22, side < 0 ? Bz.steelHi : Bz.steelLo)
            if lw > 6 { p.px(side < 0 ? lx + lw - 4 : lx + 2, 9, 2, 9, 0x0C1014); p.px(side < 0 ? lx + lw - 4 : lx + 2, 17.5, 2, 0.5, 0x6A7480) }
            for y in stride(from: 2.0, to: 21, by: 5) { p.px(lx, CGFloat(y), lw, 0.5, Bz.steelLo) }
        }
        put(p, pixelArt("bl.doorframe", 36, 26) { xx, y in
            let yu = 25 - y
            if xx >= 4 && xx <= 31 && yu < 22 { return nil }
            if yu >= 22 && yu <= 23 { return (xx / 2) % 2 == 0 ? 0xE8C23D : 0x1A1A1A }
            if xx < 4 || xx > 31 { return ((xx + yu) / 2) % 2 == 0 && yu < 22 ? 0xE8C23D : 0x2A2A2A }
            return Bz.steelLo
        }, x - 18)
        p.px(x - 2, 24.5, 4, 1.5, unlocked ? 0x6FF2A0 : Bz.emergency); p.px(x - 4, 23.5, 8, 4, unlocked ? 0x6FF2A0 : Bz.emergency, 0.12)
    }

    /// The first-aid station: a white wall case with a green cross, a red extinguisher beside it.
    private static func firstAid(_ p: Pen, _ x: CGFloat) {
        put(p, pixelArt("bl.kit", 10, 8) { xx, y in
            if xx == 0 || xx == 9 || y == 0 || y == 7 { return 0xA8ACB0 }
            if (xx >= 4 && xx <= 5 && y >= 2 && y <= 5) || (y >= 3 && y <= 4 && xx >= 3 && xx <= 6) { return 0x3AB86A }
            return y == 1 ? 0xF4F6F8 : 0xDCE0E4
        }, x - 5, 12)
        put(p, pixelArt("bl2.ext", 4, 9) { xx, y in
            if y == 0 { return xx >= 1 && xx <= 2 ? 0x1A1A1A : nil }
            if y == 1 { return xx >= 1 && xx <= 2 ? 0x3A3A3A : nil }
            return xx == 0 ? 0xE85A4A : y == 4 ? 0xE8E0C8 : 0xC83A2A
        }, x + 12, 0)
        p.px(x + 15.5, 3, 0.5, 4, 0x1A1A1A)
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

    /// Dust drifting in the cold light.
    static func labDust(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<14 {
            let u = (t * 0.02 + Double(i) * 0.173).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + CGFloat(i) * 71 + CGFloat(sin(t * 0.3 + Double(i))) * 6, 4 + CGFloat(u) * 20, 0.5, 0.5, 0xC8D0D8, 0.25)
        }
    }
}
