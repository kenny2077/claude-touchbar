import CoreGraphics
import Foundation

// MARK: Outbreak night, in big pixels (one texel = 1 pt) with selective outlines: an original survival-horror building
// on a night of rain. Always night; tall arched windows show the rain, and now and then lightning whites everything
// out. From the left: a wardrobe to hide in, the grand hall (twin stairs up to a gallery, a stone statue of a woman with
// an urn, a chandelier), the safe room (warm light, a typewriter, an item chest; Claude's home), an old hotel's
// reception (a bell, a key rack, a flickering lamp), a table of potted herbs, the corridor with a frosted window
// (something tall walks past it now and then), and a corner of the lab below (a culture tank with a one-eyed blob
// asleep in it, a sealed steel door). Crows on the sills; a hen pecking about. No logos, no words, nothing gory.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Biolab {
    static let deskX: CGFloat = 287, deskY: CGFloat = 0, herbX: CGFloat = 440, caseX: CGFloat = 524, frostX: CGFloat = 618
    static let labFrom: CGFloat = 770, tankX: CGFloat = 860, doorX: CGFloat = 940
    static let eyeOpen = 2.4, pick = 0.8, grind = 1.6, spray = 3.0, glow = 3.6, shut = 5.0
    static let stalkerFor = 11.0, stalkFrom = 2.0, stalkTo = 8.5
}

private enum Oz2 {
    static let wood: UInt32 = 0x3A2418, woodHi: UInt32 = 0x5A3A26, paper: UInt32 = 0x1E3A38, paperHi: UInt32 = 0x264644
    static let stone: UInt32 = 0x8A867A, stoneHi: UInt32 = 0xB0AA9C, stoneLo: UInt32 = 0x5E5A50
    static let steel: UInt32 = 0x5A6470, steelHi: UInt32 = 0x7A8692, steelLo: UInt32 = 0x3A424C
    static let goo: UInt32 = 0x3AE87A, gooHi: UInt32 = 0xA8FFC8
    static let warm: UInt32 = 0xF2C878
}

extension Scenery {
    // MARK: The world

    static func biolab(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, now = Pirate.clock
        let lp = now.truncatingRemainder(dividingBy: 23), flash: CGFloat = lp < 0.12 || lp > 0.3 && lp < 0.38 ? 1 : 0   // lightning
        put(p, sprite("re.walls", 1004, 32) { q in
            q.px(0, -2, 1004, 32, 0x0A0C0E)
            for x in stride(from: 0, to: Int(Biolab.labFrom), by: 1) {                                                // wallpaper, wainscot, moulding
                let dam = (x / 3 + 0) % 4 == 0
                for y in stride(from: 9, to: 27, by: 3) { q.px(CGFloat(x), CGFloat(y), 1, 3, dam && (y / 3) % 2 == 0 ? Oz2.paperHi : Oz2.paper) }
                q.px(CGFloat(x), 0, 1, 8, x % 14 == 0 || x % 14 == 13 ? 0x2A1810 : Oz2.wood); q.px(CGFloat(x), 7.5, 1, 1, Oz2.woodHi)
                q.px(CGFloat(x), 26, 1, 1.5, 0x4A3A2A); q.px(CGFloat(x), 27.5, 1, 0.5, 0x6A5440)
            }
            for x in stride(from: 4, to: Int(Biolab.labFrom), by: 14) { q.px(CGFloat(x), 2, 9, 4, 0x2E1C12) }        // wainscot panels
            for x in stride(from: Int(Biolab.labFrom), to: 1004, by: 1) {                                            // the lab: tiles
                for y in stride(from: 0, to: 28, by: 1) { q.px(CGFloat(x), CGFloat(y), 1, 1, x % 5 == 0 || y % 5 == 0 ? 0x1E2628 : 0x2A3436) }
            }
            q.px(Biolab.labFrom - 3, 0, 6, 28, 0x1A1A1C); q.px(Biolab.labFrom - 3, 0, 1, 28, 0x3A3A3E)               // the dividing wall
        }, x0, 0)
        put(p, sprite("re.floor", 1004, 2) { q in
            for i in 0..<1004 {
                let lab = CGFloat(i) >= Biolab.labFrom
                q.px(CGFloat(i), 0, 1, 1.5, lab ? (i % 6 == 0 ? 0x101416 : 0x1A2022) : (i % 9 == 0 ? 0x1E140C : 0x2E2016))
            }
        }, x0, -1.5)
        for wx in [205.0, 320, 480, 700] { rainWindow(p, x0 + CGFloat(wx), t, flash) }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        grandHall(p, x0 + X[.tree]!, w, t)
        safeRoom(p, x0 + X[.cottage]! - 32, w, t)
        reception(p, x0 + 365, t)
        herbTable(p, x0 + Biolab.herbX, w, t)
        attacheCase(p, x0 + Biolab.caseX, w.caseT ?? 99, t)
        grandfatherClock(p, x0 + 572, t)
        frostedWindow(p, x0 + Biolab.frostX, w, t)
        cultureTank(p, x0 + Biolab.tankX, w, t)
        sealedDoor(p, x0 + Biolab.doorX, t)
        for (k, lx) in [510.0, 660].enumerated() {                                                                      // wall lamps, one failing
            let on = k == 0 || hash3(Int(t * 9), 3, 3) % 4 != 0
            p.px(x0 + CGFloat(lx) - 1, 20, 2, 3, 0x4A3A2A); p.px(x0 + CGFloat(lx) - 1.5, 23, 3, 1.5, on ? Oz2.warm : 0x3A3020)
            if on { p.c.setFillColor(rgb(Oz2.warm).copy(alpha: 0.08)!); p.c.fillEllipse(in: CGRect(x: x0 + CGFloat(lx) - 14, y: p.groundY - 30, width: 28, height: 18)) }
        }
        if flash > 0 { p.px(x0, -2, 1004, 32, 0xE8F0FF, 0.22) }
    }

    /// A tall arched window: rain running down outside, the frame; lightning lights it up.
    private static func rainWindow(_ p: Pen, _ x: CGFloat, _ t: Double, _ flash: CGFloat) {
        put(p, pixelArt("re.arch", 12, 16) { xx, y in
            let yu = 15 - y, fx = Double(xx) - 5.5
            let top = 11 + sqrt(max(0, 25 - fx * fx)) * 0.8
            guard Double(yu) <= top else { return nil }
            if xx == 0 || xx == 11 || yu == 0 || Double(yu) > top - 1 || xx == 5 || xx == 6 || yu == 7 { return 0x2A1C14 }
            return 0x10182A
        }, x - 6, 11)
        for k in 0..<4 {
            let u = CGFloat((t * 1.4 + Double(k) * 0.29).truncatingRemainder(dividingBy: 1))
            p.px(x - 4 + CGFloat(k) * 2.5, 25 - u * 12, 0.5, 2, 0x6A7A9A, 0.6)
        }
        if flash > 0 { p.px(x - 5, 12, 10, 13, 0xD8E4FF, 0.7) }
        p.px(x - 7, 10.5, 14, 1, 0x4A3A2A)                                                                              // the sill
    }

    /// The hiding spot: a tall wooden wardrobe with slatted doors and carved feet.
    static func wardrobe(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("re.wardrobe", 26, 27) { x, y in
            let yu = 26 - y
            if yu < 2 { return x == 1 || x == 2 || x == 23 || x == 24 ? 0x2A1810 : nil }
            guard x >= 0 && x <= 25 else { return nil }
            if yu >= 25 { return yu == 26 ? 0x6A4630 : 0x4A2E1C }
            if x == 0 || x == 25 || x == 12 || x == 13 || yu == 2 { return 0x3A2414 }
            if yu >= 12 && yu <= 22 && yu % 2 == 0 && (x >= 3 && x <= 10 || x >= 15 && x <= 22) { return 0x1A100A }   // slats
            if (x == 10 || x == 15) && yu >= 8 && yu <= 10 { return 0xC8A24A }                                       // handles
            return x < 3 ? 0x6A4630 : 0x5A3A24
        }, cx - 13 + dx)
    }

    /// The tall thing: the grand hall: twin stairs curving up to a gallery with a balustrade, a stone statue of a
    /// woman holding an urn on a pedestal between them, a chandelier swaying a little.
    private static func grandHall(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("re.hall2", 90, 20) { x, y in
            let yu = 19 - y, lx = x <= 44 ? x : 89 - x                                                              // the two stairs mirror
            if lx >= 4 && lx <= 30 {                                                                                // a stair: treads, a rail
                let h = (lx - 4) * 14 / 26 / 2 * 2
                if yu < h { return lx % 2 == 0 && yu == h - 1 ? 0x2A1810 : 0x3A2414 }
                if yu == h { return 0x5A3A24 }
                if yu == h + 1 { return 0x7A2A26 }                                                                 // carpet
                if yu == h + 6 { return 0x6A4630 }                                                                 // the handrail
                if yu > h + 1 && yu < h + 6 && lx % 3 == 0 { return 0x4A2E1C }
                return nil
            }
            guard lx > 30 else { return nil }
            if yu == 14 { return 0x3A2414 }                                                                         // the gallery
            if yu == 15 { return 0x7A2A26 }
            if yu == 19 { return 0x6A4630 }
            if yu > 15 && yu < 19 && x % 3 == 0 { return 0x4A2E1C }
            if yu < 14 && (lx == 31 || lx == 32) { return 0x3A2414 }                                                 // posts
            return nil
        }, cx - 45 + dx)
        let rows = [".....##.....", "....####.uu.", ".....##.uuuu", "....####.uu.", "...######u..", "...#####.#..", "....####....",
                    "....#####...", "...######...", "...#######..", "..########..", "..#########.", "PPPPPPPPPPPP", ".PPPPPPPPPP.", ".PPPPPPPPPP."]
        put(p, pixelArt("re.statue2", 12, 15) { x, y in                                                             // a woman with an urn
            let row = Array(rows[y]), ch = row[x]
            guard ch != "." else { return nil }
            let lEmpty = x == 0 || row[x - 1] == ".", rEmpty = x == 11 || row[x + 1] == "."
            if ch == "P" { return y == 12 ? Oz2.stoneHi : x <= 1 ? Oz2.stone : Oz2.stoneLo }
            if ch == "u" { return lEmpty ? Oz2.stoneHi : Oz2.stoneLo }
            return lEmpty ? Oz2.stoneHi : rEmpty ? Oz2.stoneLo : Oz2.stone
        }, cx - 6 + dx)
        let sway = CGFloat(sin(t * 0.7)) * 0.5                                                                      // the chandelier
        p.px(cx + dx, 26, 0.5, 2, 0x6A5440)
        p.px(cx - 4 + dx + sway, 24, 8, 1, 0x8A6A3A); p.px(cx - 3 + dx + sway, 23, 6, 1, 0x6A5440)
        for k in 0..<4 { p.px(cx - 4 + CGFloat(k) * 2.5 + dx + sway, 25, 0.6, 1, Oz2.warm, 0.7 + 0.3 * CGFloat(hash3(Int(t * 6), k, 2) % 2)) }
        if w.inside == .tree && w.peek { face(p, cx - 24 + dx, 18, w: 8, h: 4) }
    }

    /// Home: the safe room: a plastered wall with a door, a wide window full of warm light: inside, the item chest,
    /// the typewriter on its desk, a lamp; through it Claude's face shows while it types, the carriage moving, the
    /// paper rising, a little bell at the end of the line.
    private static func safeRoom(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage)
        put(p, pixelArt("re.safe", 64, 22) { x, y in
            let yu = 21 - y
            if yu >= 20 { return yu == 21 ? 0x8A7A62 : 0x6A5A46 }
            if x == 0 || x == 63 || yu == 0 { return 0x4A3A2A }
            return (x / 6 + yu / 4) % 2 == 0 ? 0x5E5244 : 0x584C3E
        }, hx)
        p.px(hx + 12 + hd, 0, 10, 14, w.doorOpen ? 0x120C08 : 0x5A3A24); p.px(hx + 12 + hd, 14, 10, 0.6, 0x3A2414)
        if !w.doorOpen { p.px(hx + 14 + hd, 8, 6, 4, Oz2.warm, 0.55); p.px(hx + 20 + hd, 5, 1, 1.5, 0xC8A24A) }
        let wx = hx + 28                                                                                             // the wide window
        p.px(wx, 4, 32, 13, 0x3A2A1C); p.px(wx + 1, 5, 30, 11, 0x5A3A1E); p.px(wx + 1, 5, 30, 11, Oz2.warm, 0.35)
        p.px(wx + 2, 5, 9, 4, 0x6A4626); p.px(wx + 2, 8.5, 9, 0.5, 0x8A6236); p.px(wx + 6, 6.5, 1, 1, 0xC8A24A)    // the item chest
        p.px(wx + 15, 5, 14, 0.6, 0x4A3020); p.px(wx + 16, 5, 1, 4, 0x4A3020); p.px(wx + 27, 5, 1, 4, 0x4A3020)     // the desk
        p.px(wx + 15, 9, 14, 1, 0x6A4626)
        let typing = w.typeT != nil, line = w.typeT.map { CGFloat($0.truncatingRemainder(dividingBy: 2.4) / 2.4) } ?? 0.4
        p.px(wx + 18, 10, 8, 2.5, 0x2A2A2A); p.px(wx + 18, 12.5, 8, 0.5, 0x4A4A4A)                                  // the typewriter
        p.px(wx + 17 + line * 3, 13, 10, 0.8, 0x6A6A6A)                                                              // its carriage
        let paper: CGFloat = typing ? 2 + CGFloat(w.typeT! / 8) * 2 : 2
        p.px(wx + 19.5 + line * 3, 13.5, 5, paper, 0xF0EEE6); for k in 0..<Int(paper) where k > 0 { p.px(wx + 20 + line * 3, 13.5 + CGFloat(k), 3, 0.3, 0x8A8A8A) }
        p.px(wx + 28, 10, 1, 4, 0x4A3A2A); p.px(wx + 26.5, 14, 4, 1.5, 0x8A6A3A); p.px(wx + 24, 9, 9, 7, Oz2.warm, 0.12)   // a lamp
        if typing { face(p, wx + 19, 13.5, w: 7, h: 3.5) }
        if let tt = w.typeT, tt.truncatingRemainder(dividingBy: 2.4) > 2.2 { p.px(wx + 29, 13, 1, 1, 0xFFF4B0) }    // ding
        for k in [10.0, 20] { p.px(wx + CGFloat(k), 5, 0.6, 11, 0x3A2A1C) }; p.px(wx + 1, 10.5, 30, 0.6, 0x3A2A1C)   // window bars
        p.px(hx + 4, 0, 5, 4, 0x6A4A2A); p.px(hx + 4.5, 4, 4, 3, 0x3A7A3A); p.px(hx + 5.5, 7, 2, 1.5, 0x4A8A4A)      // a plant by the door
        homeState(p, hx, w, t, windows: [32, 46], wy: 6, chimney: (44, 22))
    }

    /// An old hotel's reception: a wooden counter with a bell and a ledger, a key rack behind, a desk lamp flickering.
    private static func reception(_ p: Pen, _ x: CGFloat, _ t: Double) {
        put(p, pixelArt("re.counter", 30, 10) { xx, y in
            let yu = 9 - y
            if yu >= 8 { return yu == 9 ? 0x8A6236 : 0x6A4626 }
            if xx % 6 == 0 { return 0x3A2414 }
            return yu == 0 ? 0x2A1810 : 0x5A3A24
        }, x - 15)
        p.px(x + 6, 10, 3, 1.2, 0xC8A24A); p.px(x + 7, 11.2, 1, 0.6, 0xC8A24A)                                        // the bell
        p.px(x - 8, 10, 6, 1, 0x6A2A26); p.px(x - 8, 10.8, 6, 0.3, 0xE8E0C8)                                         // the ledger
        p.px(x - 12, 15, 16, 8, 0x3A2414); for r in 0..<2 { for k in 0..<5 { p.px(x - 10.5 + CGFloat(k) * 3, 16.5 + CGFloat(r) * 3.5, 0.6, 2, 0xC8A24A); p.px(x - 10.8 + CGFloat(k) * 3, 16, 1.2, 1, 0x8A6A3A) } }   // keys
        let on = hash3(Int(t * 7), 5, 5) % 5 != 0
        p.px(x + 11, 10, 1, 4, 0x3A3A3A); p.px(x + 9.5, 14, 4, 1.5, on ? Oz2.warm : 0x5A4A30)
        if on { p.px(x + 4, 9, 14, 6, Oz2.warm, 0.08) }
    }

    /// The herb table: a little table with two pots, a green herb and a red one, and a mortar; while Claude mixes,
    /// a green puff, and then a ring of green light around Claude.
    private static func herbTable(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 8, 0, 1, 7, 0x3A2414); p.px(x + 7, 0, 1, 7, 0x3A2414); p.px(x - 9, 7, 18, 1.2, 0x6A4626)
        let h = w.herbT ?? -1, pickedG = h > Biolab.pick, pickedR = h > Biolab.pick + 0.5
        for (k, (px, c)) in [(-5.0, 0x3A9A3A), (2, 0xC83A3A)].enumerated() as EnumeratedSequence<[(Double, UInt32)]> {
            let pot = x + CGFloat(px)
            p.px(pot - 1.5, 8.2, 4, 3, 0x8A4A2A); p.px(pot - 1.5, 10.8, 4, 0.5, 0xA8603A)
            let full = !(k == 0 ? pickedG : pickedR)
            p.px(pot - 1, 11.3, 1, 2, 0x2A6A2A); p.px(pot + 1, 11.3, 1, full ? 3 : 2, 0x2A6A2A)
            p.px(pot - 2, 12.5, 2, 1.5, c); p.px(pot + 1, 13.5, 2, 1.5, c); if full { p.px(pot, 14.5, 1.5, 1.5, c) }
        }
        p.px(x + 5.5, 8.2, 3, 1.5, 0x8A867A); p.px(x + 5.5, 9.5, 3, 0.4, 0xB0AA9C)                                  // the mortar
        if h > Biolab.grind && h < Biolab.spray {
            for k in 0..<3 { let u = CGFloat(((h - Biolab.grind) * 1.2 + Double(k) / 3).truncatingRemainder(dividingBy: 1)); p.px(x + 6 + CGFloat(k), 10 + u * 4, 1, 1, 0x8AF28A, 0.7 * (1 - u)) }
        }
    }

    /// The attaché case on the floor, shut; while Claude sorts it: open, a grid inside, items being turned and slotted in place, then shut.
    private static func attacheCase(_ p: Pen, _ x: CGFloat, _ c: Double, _ t: Double) {
        let open = c < Biolab.shut ? 1 : CGFloat(max(0, 1 - (c - Biolab.shut) / 0.3))
        p.px(x - 8, 0, 16, 2.5, 0x3A2414); p.px(x - 8, 2, 16, 0.5, 0x6A4626); p.px(x - 1, 0.8, 2, 0.8, 0xC8A24A)   // the case
        if open > 0 {
            p.px(x - 8, 2.5, 16, 8 * open, 0x4A2A18); p.px(x - 7, 3, 14, 7 * open, 0x2A1A14)                         // the lid up
            for k in 0..<7 { p.px(x - 7 + CGFloat(k) * 2, 0.6, 0.3, 1.6, 0x6A4626, 0.6) }                            // the grid
            let step = Int(c * 1.5)
            for (k, (gx, gw, col)) in [(-7.0, 4.0, 0x5A606A), (-3, 2, 0x3A9A3A), (-1, 3, 0x8A8A86), (2.5, 2, 0xC8A24A), (4.5, 2.5, 0x2A2A2A)].enumerated() as EnumeratedSequence<[(Double, Double, UInt32)]> {
                let lifted = k == step % 5 && c < Biolab.shut
                p.px(x + CGFloat(gx), 0.6 + (lifted ? 2 + CGFloat(sin(c * 6)) * 0.5 : 0), CGFloat(gw), 1.4, col)
            }
        }
    }

    /// A grandfather clock: a tall case, a pale face, a brass pendulum swinging behind the glass.
    private static func grandfatherClock(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x - 4, 0, 8, 21, Oz2.wood); p.px(x - 4, 0, 1, 21, Oz2.woodHi); p.px(x - 5, 21, 10, 1.5, Oz2.woodHi); p.px(x - 3, 22.5, 6, 1, Oz2.wood)
        p.px(x - 2.5, 15, 5, 5, 0xE8E0C8); p.px(x - 0.25, 17.5, 0.5, 2, 0x1A1410); p.px(x - 0.25, 17.5, 1.5, 0.5, 0x1A1410)   // the face
        p.px(x - 2.5, 3, 5, 10, 0x1A100A)
        let sw = CGFloat(sin(t * 2.4)) * 1.4
        p.px(x - 0.25 + sw * 0.4, 7, 0.5, 6, 0x8A6A3A); p.px(x - 1 + sw, 5, 2, 2, 0xC8A24A)                          // the pendulum
    }

    /// The corridor's frosted window, lit from the far side; now and then a tall shadow in a long coat and a hat
    /// walks slowly past behind it, and dust falls from the ceiling at each heavy step.
    private static func frostedWindow(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 14, 6, 28, 19, 0x3A2A1C); p.px(x - 13, 7, 26, 17, 0x7A8A98); p.px(x - 13, 7, 26, 17, 0xC8D4E0, 0.25)
        for k in 0..<3 { p.px(x - 13, 12 + CGFloat(k) * 5, 26, 0.6, 0x3A2A1C) }; p.px(x - 0.5, 7, 1, 17, 0x3A2A1C)
        guard let s = w.stalkerT, s > Biolab.stalkFrom, s < Biolab.stalkTo else { return }
        let u = CGFloat((s - Biolab.stalkFrom) / (Biolab.stalkTo - Biolab.stalkFrom)), sx = x - 22 + u * 44
        let bob = CGFloat(abs(sin(s * 2.2))) * 0.6
        p.c.saveGState(); p.c.clip(to: CGRect(x: x - 13, y: p.groundY - 24, width: 26, height: 17))
        p.px(sx - 4, 7, 8, 12 + bob, 0x2A3038, 0.85); p.px(sx - 3, 19 + bob, 6, 3, 0x2A3038, 0.85)                 // the coat, the head
        p.px(sx - 5, 21.5 + bob, 10, 1, 0x2A3038, 0.85); p.px(sx - 3, 22.5 + bob, 6, 1.5, 0x2A3038, 0.85)          // the hat
        p.c.restoreGState()
        if Int(s * 2.2 / .pi) % 2 == 0 { for k in 0..<4 { p.px(x - 30 + CGFloat(hash3(Int(s * 2), k, 1) % 60), 27 - CGFloat((s * 2.2).truncatingRemainder(dividingBy: .pi)) * 3, 0.5, 0.5, 0x8A8A86, 0.6) } }   // dust
    }

    /// The lab below: one culture tank of bubbling green fluid with a one-eyed blob asleep in it; one time in twenty,
    /// while Claude looks, its eye snaps open.
    private static func cultureTank(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let e = w.tankT ?? -1, awake = w.tankEye && e >= Biolab.eyeOpen
        p.px(x - 6, 3, 12, 19, Oz2.goo, 0.28); p.px(x - 6, 20.5, 12, 0.5, Oz2.gooHi, 0.5); p.px(x - 12, 0, 24, 24, Oz2.goo, 0.05)
        for j in 0..<4 {
            let u = CGFloat((t * 0.4 + Double(j) / 4).truncatingRemainder(dividingBy: 1))
            p.px((x - 4 + CGFloat(j) * 2.5).rounded(), 3.5 + u * 16, 1, 1, Oz2.gooHi, 0.7 * (1 - u))
        }
        let bob = CGFloat(sin(t * 0.6)) * 0.8, jolt: CGFloat = awake && e < Biolab.eyeOpen + 0.4 ? CGFloat(sin(e * 60)) * 0.7 : 0
        let by = 9 + bob, bx = x + jolt
        for (tx, len) in [(-3.0, 5.0), (-1, 6), (1.5, 5), (3, 4)] as [(CGFloat, CGFloat)] {
            for s in 0..<Int(len) { p.px((bx + tx + CGFloat(sin(t * 1.5 + Double(s) * 0.8 + Double(tx))) * 0.6).rounded(), by - CGFloat(s), 1, 1, 0x5A3A4A, 0.85) }
        }
        put(p, pixelArt("re.blob", 9, 8, outline: false) { xx, y in
            let u = (Double(xx) - 4) / 4.5, v = (Double(y) - 3.5) / 4
            guard u * u + v * v <= 1 else { return nil }
            return xx <= 3 && y <= 3 ? 0x8A5A6E : (xx + y) % 4 == 0 ? 0x5A3A4A : 0x6E4658
        }, bx - 4.5, by)
        if awake {
            p.px(bx - 2, by + 3, 4, 3, 0xF2E05A); p.px(bx - 0.5, by + 3.5, 1.5, 2, 0x1A1410); p.px(bx - 1.5, by + 5, 1, 0.5, 0xFFFFFF)
            p.px(bx - 5, by, 10, 9, 0xF2E05A, 0.12)
            if e < Biolab.eyeOpen + 1.2 { let u = CGFloat((e - Biolab.eyeOpen) / 1.2); for j in 0..<8 { p.px(bx - 4 + CGFloat(j), by + 8 + u * (10 + CGFloat(j % 3) * 2), 1, 1, 0xFFFFFF, 0.9 * (1 - u)) } }
        } else { p.px(bx - 1.5, by + 4, 3, 0.5, 0x2A1A22) }
        put(p, pixelArt("re.tank", 14, 27) { xx, y in
            let yu = 26 - y
            if yu <= 2 { return yu == 2 ? Oz2.steelHi : (xx % 4 == 0 ? Oz2.steelLo : Oz2.steel) }
            if yu >= 22 && yu <= 24 { return yu == 24 ? Oz2.steelHi : Oz2.steel }
            if yu >= 25 { return xx == 5 || xx == 8 ? 0x2A3038 : nil }
            if xx == 0 || xx == 13 { return 0xA8C8D0 }
            if xx == 2 && yu > 3 && yu < 21 { return 0xE8FFF8 }
            return nil
        }, x - 7)
        p.px(x - 4, 1, 1, 1, Int(t * 1.5) % 2 == 0 ? 0x6FF2A0 : 0x1E4A2A)
    }

    /// A sealed steel door into the deeper lab: hazard stripes, a little window, a red lamp blinking over it.
    private static func sealedDoor(_ p: Pen, _ x: CGFloat, _ t: Double) {
        put(p, pixelArt("re.door", 30, 25) { xx, y in
            let yu = 24 - y
            if yu >= 22 { return (xx / 2) % 2 == 0 ? 0xE8C23D : 0x1A1A1A }
            if xx < 3 || xx > 26 { return ((xx + yu) / 2) % 2 == 0 ? 0xE8C23D : 0x2A2A2A }
            if xx >= 13 && xx <= 16 && yu >= 13 && yu <= 18 { return 0x0C1014 }
            return yu % 5 == 0 ? Oz2.steelLo : xx < 6 ? Oz2.steelHi : Oz2.steel
        }, x - 15)
        let on = Int(t * 1.5) % 2 == 0
        p.px(x - 2, 25.5, 4, 1.5, on ? 0xE8463D : 0x5A1A18); if on { p.px(x - 5, 24, 10, 5, 0xE8463D, 0.15) }
    }

    /// The friend here: a hen, white with a red comb; she pecks as she goes, and sleeps tucked up, an egg beside her.
    static func hen(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool, _ t: Double) {
        let white: UInt32 = 0xF0EEE6, shade: UInt32 = 0xC8C4B8
        if sleeping {
            p.px(x - 3, 0, 6, 4, white); p.px(x - 3, 0, 6, 1, shade); p.px(x + 1, 4, 2, 1, 0xD83A2A); p.px(x + 2, 3, 0.6, 0.5, 0x2A2A2A)
            p.px(x + 5, 0, 2, 2.5, 0xF4EEDC); p.px(x + 5, 0, 2, 0.5, 0xD8D0BC)                                        // her egg
            return
        }
        let peck = !moving && Int(t * 1.5) % 3 == 0
        for (i, lx) in [x - 1.5, x + 0.5].enumerated() { p.px(lx, moving && (i % 2 == 0) == step ? 0.5 : 0, 0.6, 2, 0xE8A23D) }
        p.px(x - 3, 2, 6, 3.5, white); p.px(x - 3, 2, 6, 1, shade); p.px(d > 0 ? x - 4.5 : x + 3, 3.5 + wag * 0.3, 1.5, 2, white)   // body, tail
        let hx = d > 0 ? x + 2 : x - 4, hy: CGFloat = peck ? 3 : 5
        p.px(hx, hy, 2, 2.5, white); p.px(hx + 0.5, hy + 2.5, 1, 0.8, 0xD83A2A); p.px(d > 0 ? hx + 2 : hx - 1, hy + 1, 1, 0.6, 0xE8A23D)
        p.px(d > 0 ? hx + 1.2 : hx + 0.3, hy + 1.6, 0.5, 0.5, 0x1A1410); p.px(hx + 0.5, hy - 0.3, 1, 0.5, 0xD83A2A)
    }

    /// Weather: nothing indoors but motes in the lamplight.
    static func labDust(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<14 {
            let u = (t * 0.02 + Double(i) * 0.173).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + CGFloat(i) * 71 + CGFloat(sin(t * 0.3 + Double(i))) * 6, 4 + CGFloat(u) * 20, 0.5, 0.5, 0xC8D0D8, 0.25)
        }
    }
}
