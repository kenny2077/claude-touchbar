import CoreGraphics
import Foundation

// MARK: Cursed island, in big pixels (one texel = 1 pt) with selective outlines: an original island in the manner of
// the roguelite action-platformer genre, laid out as one run from the cells to the cliff. On the left, inside the
// prisoners' quarters: dark teal stone, arches of cells with broken bars, blue torches, a big alchemy vat glowing green
// (the hiding spot), a giant skeleton slumped against the wall, a glass chute coming down from the ceiling (the tall
// thing), and Claude's own cell (home); a heavy wooden door leads out. Outside, on the cliff path: a sky that follows
// the real hour, gallows with two hanging cages and crows, a resting place (a glass tank that fills with blue cells,
// the healing fountain, an anvil by a forge), the ramparts with a tower and banner, a pedestal with a glowing scroll,
// and the cliff's end, where a broken bridge points across the sea at a castle on basalt columns, a clock tower beside
// it showing the real time. A cursed chest turns up now and then. No words, no emblems, no monsters.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Cursed {
    static let skelX: CGFloat = 100, wallEnd: CGFloat = 300, doorX: CGFloat = 293, torches: [CGFloat] = [72, 188, 272]
    static let gallowsX: CGFloat = 368, tankX: CGFloat = 470, fountainX: CGFloat = 540, anvilX: CGFloat = 606
    static let rampFrom: CGFloat = 650, towerX: CGFloat = 712, pedestalX: CGFloat = 772
    static let chestX: CGFloat = 858, cliffX: CGFloat = 905, castleX: CGFloat = 935, clockX: CGFloat = 832
    static let jumpTo = 0.35, slideTo = 1.3, fallTo = 1.6, rollTo = 2.3, shakeTo = 3.0, chuteFor = 3.4
    static let streamFrom = 0.6, streamTo = 3.0, depositFor = 4.4
    static let strikes = [0.9, 1.5, 2.1], quenchFrom = 3.3, quenchTo = 4.3, raiseTo = 5.6, forgeFor = 6.2
    static let fillFrom = 0.7, fillTo = 2.6, drinkFrom = 3.0, drinkTo = 3.8, flaskFor = 6.0
    static let kickAt = 0.7, rollFrom = 1.1, rollFor = 1.0, doorBack = 20.0, doorWhole = 23.0
    static let take = 1.0, ringFrom = 1.6, ringTo = 2.8, scrollFor = 4.6
    static let hesitate = 1.4, lidOpen = 2.0, curseTo = 4.6, shrug = 5.2, scrollTo = 6.6, fadeTo = 8.4, chestFor = 9.0
    static let chestWait = 900.0, skullFor = 6.0, spookFor = 3.0
    static let scrollColours: [UInt32] = [0xE8483A, 0xA85AE8, 0x5AC85A]   // red, violet, green
    /// How far the skull has turned to look (0 slumped ... 1 looking straight out), skullT seconds in.
    static func skullTurn(_ t: Double?) -> CGFloat {
        guard let t else { return 0 }
        return CGFloat(power2InOut(seg(t, 0, 1.2))) * (1 - CGFloat(power2InOut(seg(t, skullFor - 1.4, skullFor))))
    }
}

private enum Cz {
    static let stone: UInt32 = 0x5A5A78, stoneHi: UInt32 = 0x7A7A9A, stoneLo: UInt32 = 0x3E3E5A, mortar: UInt32 = 0x2E2E46
    static let moss: UInt32 = 0x4A7A3A, mossHi: UInt32 = 0x6AA04A, ivy: UInt32 = 0x3A6A3A
    static let wood: UInt32 = 0x6A4A32, woodHi: UInt32 = 0x8A6A44, iron: UInt32 = 0x3A3A48
    static let cell: UInt32 = 0x5AC8F0, cellHi: UInt32 = 0xD8F4FF, heal: UInt32 = 0xD8283A, healHi: UInt32 = 0xFF6A6A
    static let dun: UInt32 = 0x24384A, dunHi: UInt32 = 0x2E4658, dunLo: UInt32 = 0x182634, dunMortar: UInt32 = 0x121C28
    static let bone: UInt32 = 0xD8D0B8, boneLo: UInt32 = 0xA89E86, goo: UInt32 = 0x6AE85A, gooLo: UInt32 = 0x2E8A3A
}

extension Scenery {
    // MARK: The world

    static func cursed(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, C = Cursed.self
        cursedSky(p, x0, light, t)
        put(p, sprite("ci.seawall2", 1004, 5) { q in                                                               // a low sea wall behind the path
            for i in Int(C.wallEnd)..<Int(C.cliffX + 2) {
                let course = (i + 2) % 7 == 0, top = 2.6 + (hash3(i / 7, 1, 8) % 3 == 0 ? 0.4 : 0)
                q.px(CGFloat(i), 0, 1, CGFloat(top), course ? Cz.mortar : (hash3(i / 7, 2, 8) % 3 == 0 ? Cz.stoneLo : Cz.stone))
                q.px(CGFloat(i), 1.2, 1, 0.3, Cz.mortar)
                q.px(CGFloat(i), CGFloat(top), 1, 0.5, hash3(i, 3, 8) % 4 == 0 ? Cz.mossHi : Cz.moss)
                if hash3(i, 4, 8) % 5 == 0 { q.px(CGFloat(i), CGFloat(top) + 0.5, 1, CGFloat(hash3(i, 5, 8) % 3) * 0.4 + 0.3, Cz.mossHi) }
            }
        }, x0, 0)
        rampart(p, x0, t)
        put(p, sprite("ci.ground2", 1004, 3) { q in
            for i in 0..<Int(C.cliffX + 8) {
                if CGFloat(i) < C.wallEnd {                                                                        // the quarters' flagstones
                    q.px(CGFloat(i), -1.5, 1, 2, i % 9 == 0 ? Cz.dunMortar : (hash3(i / 9, 1, 4) % 3 == 0 ? Cz.dunLo : 0x2A3C4C))
                    q.px(CGFloat(i), 0.2, 1, 0.3, i % 9 == 0 ? Cz.dunMortar : 0x3E5466)
                    continue
                }
                q.px(CGFloat(i), -1.5, 1, 1.5, hash3(i, 1, 4) % 5 == 0 ? 0x3A2E3A : 0x4A3A44)
                q.px(CGFloat(i), 0, 1, 0.5, hash3(i, 2, 4) % 4 == 0 ? Cz.mossHi : Cz.moss)
                if hash3(i, 3, 4) % 3 == 0 { q.px(CGFloat(i), 0.5, 1, CGFloat(hash3(i, 4, 4) % 3) * 0.5 + 0.4, hash3(i, 5, 4) % 2 == 0 ? Cz.mossHi : Cz.moss) }   // grass tufts
            }
        }, x0, -1.5)
        quarters(p, x0, w, t, light)
        skeleton(p, x0 + C.skelX, w, t)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        chute(p, x0 + X[.tree]!, w, t)
        prisonCell(p, x0 + X[.cottage]! - 32, w, t)
        heavyDoor(p, x0 + C.doorX, w, t, light)
        gallows(p, x0 + C.gallowsX, t)
        cellTank(p, x0 + C.tankX, w, t)
        fountain(p, x0 + C.fountainX, w, t)
        forge(p, x0 + C.anvilX, w, t)
        pedestal(p, x0 + C.pedestalX, w, t)
        cliffEnd(p, x0, t, light)
        if let c = w.chestT { cursedChest(p, x0 + C.chestX, c, w.chestOpenT, t) }
        if let d = w.depositT { depositCells(p, x0 + w.claudeX, x0 + C.tankX, d) }
        if let f = w.flaskT, f > C.drinkTo && f < C.drinkTo + 1.6 {                                                // a little red healing glow rising
            for k in 0..<5 {
                let u = CGFloat(seg(f, C.drinkTo + Double(k) * 0.15, C.drinkTo + 1.2 + Double(k) * 0.15))
                guard u > 0 && u < 1 else { continue }
                p.px(x0 + w.claudeX - 8 + CGFloat(k) * 4, 6 + u * 16, 0.8, 0.8, Cz.healHi, 0.8 * (1 - u))
            }
        }
        if let s = w.scrollT, s > C.ringFrom && s < C.ringTo {                                                     // the scroll's power: a ring in its colour
            let u = CGFloat(seg(s, C.ringFrom, C.ringTo)), col = C.scrollColours[w.scrollKind % 3], cx = x0 + w.claudeX, cy = p.groundY - 11
            p.c.setStrokeColor(rgb(col).copy(alpha: 0.75 * (1 - u))!); p.c.setLineWidth(0.7)
            p.c.strokeEllipse(in: CGRect(x: cx - 8 - u * 8, y: cy - 8 - u * 5, width: 16 + u * 16, height: 16 + u * 10))
            p.c.setFillColor(rgb(col).copy(alpha: 0.14 * (1 - u))!); p.c.fillEllipse(in: CGRect(x: cx - 14, y: cy - 12, width: 28, height: 24))
        }
        if light == .night { p.px(x0 + C.wallEnd, -2, 1004 - C.wallEnd, 32, 0x0A0418, 0.25) }
    }

    /// The prisoners' quarters: a dark teal stone hall with a low vaulted ceiling hung with moss, arches of old cells
    /// with their bars broken, chains on the wall, blue torches burning softly. The wall ends in a thick pier at the door.
    private static func quarters(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let C = Cursed.self
        put(p, pixelArt("ci.quarters", 300, 32, outline: false) { x, y in
            let yu = 31 - y - 2                                                                                     // -2 ... 29 pt up
            if yu >= 26 {                                                                                           // the ceiling, moss dripping
                if yu == 26 && hash3(x, 1, 3) % 4 == 0 { return Cz.moss }
                return yu == 26 ? 0x14202C : (x % 11 == 0 ? Cz.dunMortar : 0x1A2834)
            }
            if yu == 25 && hash3(x / 2, 2, 3) % 5 == 0 { return Cz.ivy }
            if yu == 24 && hash3(x / 2, 2, 3) % 10 == 0 { return Cz.moss }
            if x >= 286 { return x == 286 ? Cz.dunLo : (x > 296 ? Cz.dunLo : Cz.dunHi) }                          // the pier at the door
            let ax = x % 72, arch = ax >= 8 && ax <= 30 && x > 20                                                  // arches of cells
            if arch {
                let cx = 19.0, dx = Double(ax) - cx, top = 17.0 + sqrt(max(0, 121 - dx * dx)) * 0.4
                if Double(yu) <= top && abs(dx) <= 10.5 {
                    if Double(yu) > top - 1 || abs(dx) > 9.5 { return Cz.dunHi }                                     // the arch's rim
                    let bar = (ax - 9) % 3 == 0, broken = hash3(x / 3, 4, 3) % 3 == 0 && yu > 4 && yu < 6 + Int(hash3(x, 5, 3) % 8)
                    if bar && !broken && yu > 0 { return 0x4E6070 }
                    return yu < 1 ? 0x0E1620 : 0x101A24
                }
            }
            if ax == 48 && yu >= 12 && yu <= 18 { return yu % 2 == 0 ? 0x4A5460 : 0x3A4450 }                        // a chain on the wall
            if yu % 5 == 0 || (x + (yu / 5 % 2) * 4) % 9 == 0 { return Cz.dunMortar }
            if yu < 2 && hash3(x, 6, 3) % 3 == 0 { return Cz.moss }
            return hash3(x / 9, yu / 5, 7) % 4 == 0 ? Cz.dunLo : (hash3(x / 9, yu / 5, 8) % 5 == 0 ? Cz.dunHi : Cz.dun)
        }, x0, -2)
        for tx in C.torches {                                                                                       // blue torches
            let fl = CGFloat(sin(t * 8 + Double(tx))) * 0.3 + CGFloat(sin(t * 13.7 + Double(tx))) * 0.2, bx = x0 + tx
            p.px(bx - 0.4, 11, 0.8, 3, Cz.wood); p.px(bx - 1, 13.6, 2, 0.6, Cz.iron)
            p.px(bx - 0.9, 14.2, 1.8, 1.8 + fl, 0x3A8AF0); p.px(bx - 0.5, 14.4, 1, 1.1 + fl * 0.6, 0xC8F0FF)
            p.c.setFillColor(rgb(0x4A9AF0).copy(alpha: 0.1)!); p.c.fillEllipse(in: CGRect(x: bx - 7, y: p.groundY - 20, width: 14, height: 11))
        }
    }

    /// The hiding spot: a big alchemy vat of staves and iron hoops, brimming with green liquid that glows and bubbles; a
    /// copper pipe runs from it up into the ceiling. Claude crouches behind it.
    static func alchemyVat(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge), x = cx + dx
        p.px(x + 12, 17, 1.6, 13, 0xB8743A); p.px(x + 12, 17, 0.5, 13, 0xD8945A); p.px(x + 10.6, 16.2, 4.4, 1.2, 0x8A5428)   // the copper pipe
        put(p, pixelArt("ci.vat", 40, 18) { xx, y in
            let yu = 17 - y, fx = Double(xx) + 0.5
            let half = 17.5 - abs(Double(yu) - 8) * 0.18
            guard abs(fx - 20) <= half && yu <= 16 else { return nil }
            if yu >= 15 { return yu == 16 ? 0x8A8A9A : Cz.iron }                                                     // the rim
            if yu == 3 || yu == 11 { return xx % 5 == 0 ? 0x8A8A9A : Cz.iron }                                       // hoops
            if xx % 5 == 0 { return 0x4A3222 }                                                                       // staves
            return abs(fx - 20) > half - 2.5 ? 0x5A3E28 : (fx < 14 ? Cz.woodHi : Cz.wood)
        }, x - 20)
        p.px(x - 15, 16.6, 30, 0.9, Cz.goo); p.px(x - 13, 17, 8, 0.4, 0xC8FFB0, 0.8)                                    // the green surface
        for k in 0..<4 {                                                                                             // bubbles
            let u = CGFloat((t * 0.5 + Double(k) * 0.27).truncatingRemainder(dividingBy: 1)), bx = x - 10 + CGFloat(hash3(k, 2, 2) % 20)
            p.px(bx, 17.2 + u * 2.4, 0.9, 0.9, 0xA8FF8A, 0.8 * (1 - u))
        }
        p.c.setFillColor(rgb(Cz.goo).copy(alpha: 0.1)!); p.c.fillEllipse(in: CGRect(x: x - 16, y: p.groundY - 22, width: 32, height: 9))
        for k in 0..<2 { p.px(x - 6 + CGFloat(k) * 9, 8 - CGFloat(k) * 2, 0.8, 1.6 + CGFloat(k), Cz.goo, 0.7) }       // drips down the side
    }

    /// The giant skeleton slumped against the wall: knees up, one arm over a knee, the other hand on the floor, the
    /// skull hanging to one side. Now and then the skull slowly turns to look out, then sags back.
    private static func skeleton(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        func near(_ fx: Double, _ fy: Double, _ a: (Double, Double), _ b: (Double, Double), _ r: Double) -> Bool {
            let vx = b.0 - a.0, vy = b.1 - a.1, k = max(0, min(1, ((fx - a.0) * vx + (fy - a.1) * vy) / (vx * vx + vy * vy)))
            let dx = fx - a.0 - vx * k, dy = fy - a.1 - vy * k
            return dx * dx + dy * dy <= r * r
        }
        put(p, pixelArt("ci.skeleton", 34, 22) { xx, y in
            let fx = Double(xx) + 0.5, fy = Double(y) + 0.5                                                          // y from the top
            let legs: [((Double, Double), (Double, Double), Double, Bool)] = [
                ((15, 14), (23, 6), 1.3, false), ((23, 6), (27, 21), 1.1, false),                                 // the near leg
                ((13, 15), (20, 9), 1.2, true), ((20, 9), (22, 21), 1.0, true),                                   // the far leg
                ((8, 3), (5, 10), 0.9, false), ((5, 10), (4, 20), 0.8, false),                                    // an arm down to the floor
                ((15, 3), (19, 8), 0.9, false), ((19, 8), (24, 7), 0.8, false)]                                    // an arm over the knee
            for (a, b, r, far) in legs where near(fx, fy, a, b, r) { return far ? Cz.boneLo : Cz.bone }
            for (cx, cy) in [(23.0, 6.0), (27.0, 21.0), (4.0, 20.0)] where (fx - cx) * (fx - cx) + (fy - cy) * (fy - cy) < 2.6 { return Cz.bone }   // knee, foot, hand
            if fx >= 9 && fx <= 17 && fy >= 15 && fy <= 18 { return fy < 16 ? Cz.bone : Cz.boneLo }                // the pelvis
            if abs(fx - 12) < 0.9 && fy >= 3 && fy <= 15 { return Cz.boneLo }                                       // the spine
            let rx = (fx - 12) / 5.2, ry = (fy - 7.5) / 4.6
            if rx * rx + ry * ry <= 1 { return Int(fy) % 2 == 0 ? Cz.bone : nil }                                    // ribs
            if fy >= 2 && fy <= 3.4 && fx >= 6 && fx <= 18 { return Cz.bone }                                        // the shoulders
            return nil
        }, x - 17, 0)
        let look = Cursed.skullTurn(w.skullT), sx = x - 5 + look * 1.5, sy = p.groundY - 22.5 + (1 - look) * 1.2   // the skull
        p.c.saveGState(); p.c.translateBy(x: sx, y: sy); p.c.rotate(by: 0.42 * (1 - look))
        p.c.setFillColor(rgb(Cz.bone)); p.c.fillEllipse(in: CGRect(x: -4.2, y: -4, width: 8.4, height: 7.4))
        p.c.fill(CGRect(x: -2.8, y: 2.2, width: 5.6, height: 2.4))
        p.c.setFillColor(rgb(Cz.boneLo)); p.c.fill(CGRect(x: -2.8, y: 3.6, width: 5.6, height: 0.5))
        p.c.setFillColor(rgb(0x1A1420)); let ed = look * 0.8
        p.c.fillEllipse(in: CGRect(x: -2.9 + ed, y: -1.2, width: 2.2, height: 2.2)); p.c.fillEllipse(in: CGRect(x: 0.7 + ed, y: -1.2, width: 2.2, height: 2.2))
        p.c.fill(CGRect(x: -0.4 + ed, y: 1.3, width: 0.8, height: 0.9))
        for k in 0..<4 { p.c.fill(CGRect(x: -2.2 + CGFloat(k) * 1.4, y: 3.1, width: 0.4, height: 1.1)) }
        if look > 0.6 {                                                                                              // a faint glint in the sockets
            p.c.setFillColor(rgb(0x8AE8FF).copy(alpha: (look - 0.6) * 1.6)!)
            p.c.fill(CGRect(x: -2.1 + ed, y: -0.5, width: 0.7, height: 0.7)); p.c.fill(CGRect(x: 1.5 + ed, y: -0.5, width: 0.7, height: 0.7))
        }
        p.c.restoreGState()
    }

    /// The tall thing: a glass chute coming down from the ceiling, banded with iron, flaring at its mouth; a faint
    /// green sheen on the glass. Claude climbs up into it (its face shows behind the glass), and now and then comes
    /// sliding down it.
    private static func chute(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), cx = x + dx
        p.px(cx - 6, 10, 12, 20, 0x0A1418, 0.55); p.px(cx - 6, 10, 12, 20, 0x6AD8A8, 0.16)                             // the glass, a green sheen
        p.px(cx - 5.2, 10, 1.2, 20, 0xC8FFE8, 0.5); p.px(cx - 3.6, 10, 0.4, 20, 0xC8FFE8, 0.25); p.px(cx + 3.8, 10, 0.6, 20, 0xC8FFE8, 0.3)   // highlights
        p.px(cx - 6, 10, 0.5, 20, 0x4A6A6A); p.px(cx + 5.5, 10, 0.5, 20, 0x2A3A3A)                                       // its edges
        for by in [CGFloat(16), 24] { p.px(cx - 6.6, by, 13.2, 1.2, Cz.iron); p.px(cx - 6.6, by + 0.9, 13.2, 0.3, 0x7A7A8A); p.px(cx - 5.6, by + 0.2, 0.8, 0.8, 0x8A8A9A); p.px(cx + 4.8, by + 0.2, 0.8, 0.8, 0x8A8A9A) }   // riveted bands
        p.poly([(cx - 6, 10), (cx + 6, 10), (cx + 8, 8.2), (cx - 8, 8.2)], Cz.iron); p.px(cx - 8, 8.2, 16, 0.5, 0x7A7A8A)   // its flared mouth
        p.c.setFillColor(rgb(0x6AD8A8).copy(alpha: 0.08)!); p.c.fillEllipse(in: CGRect(x: cx - 10, y: p.groundY - 12, width: 20, height: 6))
        if let c = w.chuteT, c > Cursed.jumpTo && c < Cursed.slideTo {                                                 // Claude sliding down inside
            let u = CGFloat(power2In(seg(c, Cursed.jumpTo, Cursed.slideTo)))
            let sy = 29 - u * 17
            p.px(cx - 4, sy - 2, 8, 4.4, 0xD97757, 0.85); p.px(cx - 2, sy, 1, 1.2, 0x1A1410); p.px(cx + 1, sy, 1, 1.2, 0x1A1410)
        }
        if w.inside == .tree && w.peek { face(p, cx - 4, 18, w: 8, h: 3.4) }
    }
    private static func power2In(_ x: Double) -> Double { x * x }

    /// Home: Claude's cell: a stone frame with a heavy lintel, bars across the front, a barred door that swings open;
    /// inside, a straw bed, a bucket and a chain on the wall; a candle when lit.
    private static func prisonCell(_ p: Pen, _ bx0: CGFloat, _ w: WorldState, _ t: Double) {
        let bx = bx0 + shake(w, .cottage)
        p.px(bx + 2, 0, 58, 17, 0x0C121A)                                                                             // inside, dark
        p.px(bx + 34, 0, 16, 2.4, 0xB89A4A); p.px(bx + 36, 2.4, 11, 0.8, 0xD8BA6A)                                       // the straw bed
        p.px(bx + 52, 0, 3, 3, 0x5A4A3A); p.px(bx + 52, 2.6, 3, 0.4, 0x7A6A54)                                          // a bucket
        for k in 0..<4 { p.px(bx + 28, 12 - CGFloat(k) * 1.4, 0.8, 1, 0x4A5460) }
        if w.lit || w.asleep {                                                                                         // a candle
            let f = 0.8 + 0.1 * CGFloat(sin(t * 7)) + 0.05 * CGFloat(sin(t * 17))
            p.px(bx + 30, 0, 1, 2, 0xE8E0C8); p.px(bx + 29.9, 2, 1.2, 1.2, 0xFFD86A, f)
            p.c.setFillColor(rgb(0xF2C14E).copy(alpha: 0.2 * f)!); p.c.fillEllipse(in: CGRect(x: bx + 16, y: p.groundY - 12, width: 30, height: 12))
        }
        if w.inside == .cottage && w.asleep {
            for i in 0..<3 { let u = (t * 0.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1); zee(p, bx + 40 + CGFloat(u * 8), 5 + CGFloat(u * 7), CGFloat(1 - u) * 0.8) }
        }
        if w.inside == .cottage && w.peek && !w.asleep { face(p, bx + 13, 6, w: 8, h: 4) }
        let open = w.doorOpen
        for k in 0..<20 {                                                                                             // the bars
            let barX = bx + 3 + CGFloat(k) * 3
            let inDoor = barX >= bx + 12 && barX <= bx + 22
            if inDoor && open { continue }
            p.px(barX, 0, 0.7, 17, 0x5A6A7A); p.px(barX, 0, 0.25, 17, 0x7A8A9A)
        }
        p.px(bx + 2, 4, 58, 0.7, 0x4A5A6A); p.px(bx + 2, 12, 58, 0.7, 0x4A5A6A)                                          // crossbars
        if open { for k in 0..<4 { p.px(bx + 4 + CGFloat(k) * 1.4, 0, 0.6, 17, 0x5A6A7A) } }                             // the door, swung back
        else { p.px(bx + 20.6, 7.4, 1.4, 1.8, 0x8A7A4A) }                                                               // its lock
        p.px(bx, 17, 62, 2.4, Cz.dunHi); p.px(bx, 19.4, 62, 0.6, 0x3E5466); p.px(bx, 0, 2, 17, Cz.dunHi); p.px(bx + 60, 0, 2, 17, Cz.dunHi)   // the stone frame
    }

    /// The way out: a heavy door of planks and iron in the pier at the end of the quarters. Kicked, it bursts into
    /// planks; the bright doorway stands open a while, then the door is slowly whole again.
    private static func heavyDoor(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let out: UInt32 = light == .night ? 0x2A1A52 : light == .dusk ? 0xC8703A : light == .dawn ? 0xB07A8A : 0x4A9AB0
        p.px(x - 4.5, 0, 9, 11, out)                                                                                   // the doorway, the outside showing
        p.c.setFillColor(rgb(out)); p.c.fillEllipse(in: CGRect(x: x - 4.5, y: p.groundY - 14, width: 9, height: 6))
        let b = w.doorBreakT
        var a: CGFloat = 1
        if let b { a = b < Cursed.doorBack ? 0 : CGFloat(seg(b, Cursed.doorBack, Cursed.doorWhole)) }
        if a > 0 {
            p.c.saveGState(); p.c.setAlpha(a)
            p.px(x - 4.5, 0, 9, 11, Cz.wood); p.c.setFillColor(rgb(Cz.wood)); p.c.fillEllipse(in: CGRect(x: x - 4.5, y: p.groundY - 14, width: 9, height: 6))
            for k in 0..<3 { p.px(x - 4.5 + CGFloat(k) * 3, 0, 0.4, 13, 0x4A3222) }
            p.px(x - 4.5, 3, 9, 0.7, Cz.iron); p.px(x - 4.5, 8.5, 9, 0.7, Cz.iron); p.px(x + 2.6, 5.4, 0.9, 0.9, 0x9A9AB0)
            p.c.restoreGState()
        }
        if let b, b < 1.6 {                                                                                            // planks flying
            let u = CGFloat(b / 1.6)
            for k in 0..<5 {
                let vx = 6 + CGFloat(k) * 3, vy = 7 + CGFloat(k % 3) * 3
                let px = x + vx * u * 1.6, py = 5 + CGFloat(k) * 1.6 + vy * u - 16 * u * u
                guard py > -1 else { continue }
                p.c.saveGState(); p.c.translateBy(x: px, y: p.groundY - py); p.c.rotate(by: u * CGFloat(4 + k))
                p.c.setFillColor(rgb(k % 2 == 0 ? Cz.wood : Cz.woodHi).copy(alpha: 1 - u * 0.5)!); p.c.fill(CGRect(x: -1.5, y: -0.4, width: 3, height: 0.8))
                p.c.restoreGState()
            }
        }
    }

    /// Gallows on the cliff path: a post, a beam and a brace; two iron cages hanging on chains, swaying slowly; a crow
    /// sitting on the beam (another comes and goes on a cage).
    private static func gallows(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x - 1, 0, 2, 23, Cz.wood); p.px(x - 1, 0, 0.6, 23, Cz.woodHi); p.px(x - 2, 22.4, 30, 1.6, Cz.wood); p.px(x - 2, 23.6, 30, 0.4, Cz.woodHi)
        for k in 0..<6 { p.px(x + 1 + CGFloat(k), 21.5 - CGFloat(k), 0.9, 0.9, Cz.wood) }                               // the brace
        p.px(x - 3, 0, 6, 1, 0x4A3A2E)
        for (k, (cx, top)) in [(x + 10, 15.0), (x + 22, 12.0)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat)]> {
            let sway = CGFloat(sin(t * 0.7 + Double(k) * 1.9)) * 0.06, len = 22.4 - CGFloat(top)
            p.c.saveGState(); p.c.translateBy(x: cx, y: p.groundY - 22.4); p.c.rotate(by: sway)
            let c = p.c
            c.setFillColor(rgb(0x4A4E5A)); for j in 0..<Int(len / 1.2) { c.fill(CGRect(x: -0.4, y: CGFloat(j) * 1.2, width: 0.8, height: 0.8)) }   // the chain
            c.setFillColor(rgb(0x3A3E4A)); c.fillEllipse(in: CGRect(x: -3.6, y: len, width: 7.2, height: 3.6))             // the cage's dome
            c.setFillColor(rgb(0x2A2E38)); c.fill(CGRect(x: -3.6, y: len + 1.8, width: 7.2, height: 0.6)); c.fill(CGRect(x: -3.6, y: len + 9.6, width: 7.2, height: 0.9))
            c.setFillColor(rgb(0x4A4E5A)); for j in 0..<5 { c.fill(CGRect(x: -3.4 + CGFloat(j) * 1.6, y: len + 1.8, width: 0.5, height: 8)) }
            c.restoreGState()
        }
        let bob = CGFloat(max(0, sin(t * 1.3))) * 0.3                                                                   // the crow on the beam
        raven(p, x + 3, 24 + bob * 0, flying: false, up: false)
        p.px(x + 6.9, 25.6 + bob, 0.7, 0.5, 0x14121C)
    }

    /// The resting place's glass tank: a brass base, a glass cylinder marked in four parts, blue liquid with cells
    /// drifting in it, a funnel and pipe on top; each part glows as it fills.
    private static func cellTank(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let C = Cursed.self
        var fill = CGFloat(w.tankFill)
        if let d = w.depositT { fill = CGFloat(w.tankFrom) + (CGFloat(w.tankFill) - CGFloat(w.tankFrom)) * CGFloat(seg(d, C.streamFrom + 0.4, C.streamTo + 0.3)) }
        p.px(x - 7, 0, 14, 3, 0x8A6A2A); p.px(x - 7, 2.4, 14, 0.6, 0xC8A04A); p.px(x - 6, 0.6, 12, 0.5, 0x6A4A1A)       // the base
        p.px(x - 4, 3, 8, 16, 0x0E1A24, 0.6)                                                                            // the glass
        let h = 15 * fill
        if h > 0 {
            p.px(x - 3.6, 3.4, 7.2, h, 0x2A7AC8, 0.85); p.px(x - 3.6, 3.4 + h - 0.5, 7.2, 0.5, Cz.cellHi, 0.8)
            for k in 0..<6 {
                let u = CGFloat((t * 0.12 + Double(k) * 0.17).truncatingRemainder(dividingBy: 1)), cy = 3.6 + u * max(0.5, h - 1)
                p.px(x - 2.6 + CGFloat(hash3(k, 3, 3) % 5), cy, 0.9, 0.9, Cz.cellHi, 0.9)
            }
            p.c.setFillColor(rgb(Cz.cell).copy(alpha: 0.1 + 0.12 * fill)!); p.c.fillEllipse(in: CGRect(x: x - 10, y: p.groundY - 3.4 - h - 4, width: 20, height: h + 8))
        }
        for k in 1..<4 { p.px(x - 4, 3 + CGFloat(k) * 3.75, 1.4, 0.4, 0xC8A04A) }                                       // its marks
        p.px(x - 4, 3, 0.6, 16, 0xC8E8F8, 0.5); p.px(x + 2.6, 3, 0.4, 16, 0xC8E8F8, 0.3)
        p.px(x - 4.6, 19, 9.2, 1, 0x8A6A2A); p.poly([(x - 3.6, 20), (x + 3.6, 20), (x + 1, 22.4), (x - 1, 22.4)], 0xC8A04A)   // the cap, the funnel
        p.px(x - 0.6, 22.4, 1.2, 2.4, 0x8A6A2A); p.px(x - 0.6, 24.4, 6, 1.2, 0x8A6A2A)
    }

    /// The anvil on its stump, a stone forge with glowing coals behind, a water bucket; a blade on the anvil that
    /// reddens as it is struck, and steam from the bucket when it is quenched.
    private static func forge(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let C = Cursed.self
        p.px(x + 10, 0, 14, 9, Cz.stoneLo); p.px(x + 10, 9, 14, 0.8, Cz.stone); p.px(x + 13, 9.8, 8, 9, Cz.stoneLo); p.px(x + 14, 18.8, 6, 1, Cz.stone)   // the forge, its hood
        let glow = 0.7 + 0.15 * CGFloat(sin(t * 3)) + 0.1 * CGFloat(sin(t * 7.3))
        p.px(x + 12, 5, 10, 3, 0x2A1A14); p.px(x + 12.5, 5.4, 9, 1.6, 0xF08A2A, glow); p.px(x + 14, 5.8, 5, 0.8, 0xFFD86A, glow)
        p.c.setFillColor(rgb(0xF08A2A).copy(alpha: 0.18 * glow)!); p.c.fillEllipse(in: CGRect(x: x + 7, y: p.groundY - 14, width: 20, height: 12))
        p.px(x - 3.5, 0, 6, 4, 0x5A3E28); p.px(x - 3.5, 3.6, 6, 0.4, Cz.woodHi)                                          // the stump
        p.px(x - 4.5, 4, 8, 1.6, 0x2A2A34); p.px(x - 2.5, 5.6, 4, 0.8, 0x2A2A34); p.px(x - 5, 6.4, 10, 1.8, 0x3A3A48)   // the anvil
        p.poly([(x + 5, 8.2), (x + 8.5, 7.6), (x + 5, 6.8)], 0x3A3A48); p.px(x - 5, 7.8, 10, 0.4, 0x6A6A7A)
        p.px(x - 11.5, 0, 4.5, 3.4, 0x5A4A3A); p.px(x - 11.5, 3, 4.5, 0.4, 0x7A6A54); p.px(x - 11, 2.6, 3.5, 0.4, 0x4A7AA8)   // the trough
        let f = w.forgeT
        if f == nil || f! < C.quenchFrom - 0.2 {                                                                          // the blade on the anvil
            let heat = f.map { CGFloat(seg($0, C.strikes[0], C.strikes[2] + 0.6)) } ?? 0
            let col: UInt32 = heat > 0.66 ? 0xF0A03A : heat > 0.33 ? 0xD8603A : heat > 0 ? 0xA8504A : 0x9A9AAE
            p.px(x - 4, 8.2, 8, 0.8, col); p.px(x - 6, 8.1, 2, 1, 0x5A3A22)
            if heat > 0 { p.c.setFillColor(rgb(0xF0A03A).copy(alpha: 0.2 * heat)!); p.c.fillEllipse(in: CGRect(x: x - 6, y: p.groundY - 11, width: 12, height: 5)) }
        }
        if let f {
            for s in C.strikes where f > s && f < s + 0.45 {                                                              // sparks
                let u = CGFloat((f - s) / 0.45)
                for k in 0..<6 {
                    let a = Double(k) * 0.5 + 0.3, sx = x + 1 + CGFloat(cos(a)) * 7 * u, sy = 9 + CGFloat(sin(a)) * 6 * u - 5 * u * u
                    p.px(sx, sy, 0.6, 0.6, k % 2 == 0 ? 0xFFD86A : 0xF08A2A, 1 - u)
                }
            }
            if f > C.quenchFrom && f < C.quenchTo + 1 {                                                                   // steam from the bucket
                for k in 0..<4 {
                    let u = CGFloat(seg(f, C.quenchFrom + Double(k) * 0.15, C.quenchTo + 0.6 + Double(k) * 0.1))
                    guard u > 0 && u < 1 else { continue }
                    p.c.setFillColor(rgb(0xE8ECF4).copy(alpha: 0.5 * (1 - u))!)
                    p.c.fillEllipse(in: CGRect(x: x - 11 + CGFloat(k) * 1.2 + CGFloat(sin(Double(u) * 4 + Double(k))) * 1.5, y: p.groundY - 5 - u * 10 - 2, width: 2.5 + u * 3, height: 2 + u * 2))
                }
            }
        }
    }

    /// The ramparts beyond the resting place: a crenellated stretch of wall with a tower, arrow slits and a plain red
    /// banner rippling; a brazier on the tower.
    private static func rampart(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        let C = Cursed.self, a = x0 + C.rampFrom
        put(p, pixelArt("ci.rampart", 180, 26, outline: false) { xx, y in
            let yu = 25 - y, tx = Double(xx) - Double(C.towerX - C.rampFrom)
            if abs(tx) <= 9 {                                                                                           // the tower
                if yu >= 23 { return (xx / 3) % 2 == 0 ? Cz.stone : nil }
                if yu == 22 { return Cz.stoneLo }
                if abs(tx) < 0.8 && (yu >= 13 && yu <= 16 || yu >= 5 && yu <= 8) { return 0x1A1428 }
                if yu % 4 == 0 || (xx + (yu / 4 % 2) * 3) % 6 == 0 { return Cz.mortar }
                return tx < -6 ? Cz.stoneHi : tx > 6 ? Cz.stoneLo : Cz.stone
            }
            let top = 11 - (xx > 160 ? (xx - 160) / 2 : 0)
            guard yu <= top else { return yu <= top + 1 && (xx / 3) % 2 == 0 && xx <= 160 ? Cz.stone : nil }             // crenels
            if yu == top { return Cz.stoneLo }
            if yu % 4 == 0 || (xx + (yu / 4 % 2) * 3) % 7 == 0 { return Cz.mortar }
            if yu < 3 && hash3(xx, 2, 2) % 3 == 0 { return Cz.moss }
            return hash3(xx / 7, yu / 4, 4) % 4 == 0 ? Cz.stoneLo : Cz.stone
        }, a)
        let tx = x0 + C.towerX
        p.px(tx + 6, 26, 0.7, 4, Cz.iron)                                                                                 // the banner
        for k in 0..<8 {
            let wave = CGFloat(sin(t * 2.4 - Double(k) * 0.7)) * 0.4 * CGFloat(k) / 7
            p.px(tx + 6.7 + CGFloat(k) * 0.8, 26.4 + wave, 0.8, 3 - CGFloat(k) * 0.12, k % 4 == 3 ? 0x8A1E2A : 0xA82838)
        }
        let fl = CGFloat(sin(t * 7)) * 0.3 + CGFloat(sin(t * 11.3)) * 0.2                                                // the brazier
        p.px(tx - 6, 26, 4, 1.2, Cz.iron); p.px(tx - 5.6, 27.2, 3.2, 1.4 + fl, 0xF08A2A); p.px(tx - 5, 27.4, 2, 1 + fl * 0.6, 0xFFD86A)
        p.c.setFillColor(rgb(0xF08A2A).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: tx - 10, y: p.groundY - 33, width: 12, height: 9))
    }

    /// A carved stone pedestal with a scroll floating over it, glowing in turn red, violet and green; gone while Claude
    /// holds it.
    private static func pedestal(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let C = Cursed.self
        p.px(x - 4.5, 0, 9, 1.2, Cz.stoneLo); p.px(x - 3, 1.2, 6, 5.4, Cz.stone); p.px(x - 3, 1.2, 1.2, 5.4, Cz.stoneHi)
        p.px(x - 4, 6.6, 8, 1, Cz.stoneHi); p.px(x - 2, 3, 4, 0.5, Cz.stoneLo); p.px(x - 0.3, 2.2, 0.6, 2.6, Cz.stoneLo)   // carving
        if let s = w.scrollT, s > C.take { return }
        let phase = (t / 4).truncatingRemainder(dividingBy: 3), i = Int(phase), k = CGFloat(phase - Double(i))
        var col = C.scrollColours[i]
        if let _ = w.scrollT { col = C.scrollColours[w.scrollKind % 3] } else if k > 0.8 { col = ciMix(C.scrollColours[i], C.scrollColours[(i + 1) % 3], (k - 0.8) * 5) }
        let bob = CGFloat(sin(t * 1.6)) * 0.6, sy = 10 + bob
        p.c.setFillColor(rgb(col).copy(alpha: 0.22)!); p.c.fillEllipse(in: CGRect(x: x - 6, y: p.groundY - sy - 5, width: 12, height: 9))
        p.px(x - 2.6, sy, 5.2, 2.4, 0xF0E4C0); p.px(x - 3, sy - 0.2, 0.9, 2.8, 0xC8A86A); p.px(x + 2.2, sy - 0.2, 0.9, 2.8, 0xC8A86A)
        p.px(x - 1.2, sy + 0.8, 2.4, 0.9, col)
        for j in 0..<3 {                                                                                                  // motes rising
            let u = CGFloat((t * 0.4 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
            p.px(x - 3 + CGFloat(j) * 3, sy + 2 + u * 6, 0.5, 0.5, col, 0.8 * (1 - u))
        }
    }

    /// Cells flowing out of Claude in a soft arc into the tank's funnel.
    private static func depositCells(_ p: Pen, _ cx: CGFloat, _ tank: CGFloat, _ d: Double) {
        let C = Cursed.self
        for k in 0..<8 {
            let u = CGFloat(seg(d, C.streamFrom + Double(k) * 0.22, C.streamFrom + 0.9 + Double(k) * 0.22))
            guard u > 0 && u < 1 else { continue }
            let sx = cx + 6, sy: CGFloat = 13, ex = tank, ey: CGFloat = 23
            let fx = sx + (ex - sx) * u, fy = sy + (ey - sy) * u + CGFloat(sin(Double(u) * .pi)) * 7
            p.c.setFillColor(rgb(Cz.cell).copy(alpha: 0.25)!); p.c.fillEllipse(in: CGRect(x: fx - 2.4, y: p.groundY - fy - 2.4, width: 4.8, height: 4.8))
            p.c.setFillColor(rgb(Cz.cell)); p.c.fillEllipse(in: CGRect(x: fx - 1, y: p.groundY - fy - 1, width: 2, height: 2))
            p.px(fx - 0.5, fy, 0.6, 0.6, Cz.cellHi)
        }
    }

    private static func ciMix(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// The sky for the hour; the sea; the castle across the water on its basalt columns, warm windows lit, and the
    /// clock tower beside it showing the real time; far rocks; stars and a moon at night.
    private static func cursedSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let sky: (UInt32, UInt32), sea: UInt32, far: UInt32
        switch light {
        case .dawn: sky = (0x6A4A8A, 0xF0A07A); sea = 0x7A5A8A; far = 0x5A3E6A
        case .day: sky = (0x2A8AA8, 0xC8E8C0); sea = 0x2A6A8A; far = 0x3A5A7A
        case .dusk: sky = (0x3A1E5A, 0xF08A3A); sea = 0x5A2E5A; far = 0x2E1A42
        case .night: sky = (0x0E0828, 0x2E1A52); sea = 0x1A1238; far = 0x140C2A
        }
        put(p, sprite("ci.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, ciMix(sky.1, sky.0, CGFloat(y) / 31)) }
            q.px(0, -2, 1004, 9, sea)                                                                              // the sea up to the horizon
            q.px(0, 6.6, 1004, 0.4, ciMix(sea, sky.1, 0.6))
            for k in 0..<60 { q.px(CGFloat(hash3(k, 1, 2) % 1000), CGFloat(1 + hash3(k, 2, 2) % 5), CGFloat(2 + hash3(k, 3, 2) % 5), 0.3, ciMix(sea, sky.1, 0.45)) }   // light on the water
            for (cx, wd, ht) in [(90.0, 60.0, 4.0), (240, 40, 3), (470, 70, 5), (960, 50, 4)] as [(Double, Double, Double)] {   // far rocky isles
                for x in Int(cx - wd / 2)..<Int(cx + wd / 2) {
                    let u = (Double(x) - cx) / (wd / 2), h = ht * (1 - u * u) + sin(Double(x) * 0.7) * 0.5
                    if h > 0 { q.px(CGFloat(x), 6.6, 1, CGFloat(h), far) }
                }
            }
            let isle = ciMix(far, 0x000000, 0.15), cx = Int(Cursed.castleX)
            for x in (cx - 70)..<(cx + 90) {                                                                       // the castle's island: basalt columns
                let col = (x - cx + 70) / 3, h = 7 + Double(hash3(col, 4, 4) % 4) + (abs(x - cx) < 40 ? 3 : 0) - (x < cx - 50 || x > cx + 70 ? 4 : 0)
                q.px(CGFloat(x), 6.6, 1, CGFloat(h), (x - cx + 70) % 3 == 0 ? ciMix(isle, 0x000000, 0.2) : isle)
            }
            let wall = ciMix(far, 0x000000, 0.3)
            for (tx, tw, th) in [(-34, 8, 14), (-20, 22, 9), (-4, 10, 18), (8, 20, 10), (26, 7, 15)] as [(Int, Int, Int)] {   // the castle
                let bx = CGFloat(cx + tx), base: CGFloat = 16
                q.px(bx, base, CGFloat(tw), CGFloat(th), wall)
                for k in stride(from: 0, to: tw, by: 2) { q.px(bx + CGFloat(k), base + CGFloat(th), 1, 1, wall) }        // crenels
                if tw <= 10 { q.poly([(bx - 1, base + CGFloat(th)), (bx + CGFloat(tw) / 2, base + CGFloat(th) + 4), (bx + CGFloat(tw) + 1, base + CGFloat(th))], wall) }   // a cone roof
                for k in 0..<(th / 4) where hash3(tx, k, 6) % 2 == 0 { q.px(bx + CGFloat(tw) / 2 - 0.5, base + 2 + CGFloat(k) * 4, 1, 1.4, 0xF0B04A) }   // lit windows
            }
            let ck = Int(Cursed.clockX)                                                                            // the clock tower's isle and shaft
            for x in (ck - 16)..<(ck + 16) { q.px(CGFloat(x), 6.6, 1, CGFloat(5 + hash3(x / 3, 7, 7) % 3), isle) }
            q.px(CGFloat(ck) - 3.5, 11, 7, 13, wall); q.poly([(CGFloat(ck) - 4.5, 24), (CGFloat(ck), 29), (CGFloat(ck) + 4.5, 24)], wall)
        }, x0, 0)
        let ck = x0 + Cursed.clockX, cy = p.groundY - 19.5                                                        // the clock face: the real time
        p.c.setFillColor(rgb(light == .night ? 0xE8D8A0 : 0xD8D0B8)); p.c.fillEllipse(in: CGRect(x: ck - 2.4, y: cy - 2.4, width: 4.8, height: 4.8))
        if light == .night { p.c.setFillColor(rgb(0xF0D890).copy(alpha: 0.15)!); p.c.fillEllipse(in: CGRect(x: ck - 6, y: cy - 6, width: 12, height: 12)) }
        let h = Pirate.hour, ha = (h.truncatingRemainder(dividingBy: 12) / 12) * 2 * .pi, ma = (h - floor(h)) * 2 * .pi
        p.c.setStrokeColor(rgb(0x2A1A2A)); p.c.setLineWidth(0.5)
        p.c.move(to: CGPoint(x: ck, y: cy)); p.c.addLine(to: CGPoint(x: ck + CGFloat(sin(ha)) * 1.3, y: cy - CGFloat(cos(ha)) * 1.3))
        p.c.move(to: CGPoint(x: ck, y: cy)); p.c.addLine(to: CGPoint(x: ck + CGFloat(sin(ma)) * 2, y: cy - CGFloat(cos(ma)) * 2)); p.c.strokePath()
        if light == .night {
            for (k, sx) in [40.0, 160, 290, 380, 520, 610, 860, 930].enumerated() {
                let tw = 0.5 + 0.3 * sin(t * 0.7 + Double(k))
                p.px(x0 + CGFloat(sx), 22 + CGFloat(k % 4) * 1.7, 0.5, 0.5, 0xF0E8FF, CGFloat(tw))
            }
            p.c.setFillColor(rgb(0xF0E0F0)); p.c.fillEllipse(in: CGRect(x: x0 + 520, y: p.groundY - 28, width: 6, height: 6))
            p.c.setFillColor(rgb(0xF0E0F0).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: x0 + 515, y: p.groundY - 33, width: 16, height: 16))
        }
    }

    /// The healing fountain: a stone basin on a step, a carved pillar with a spout pouring red water in a soft arc, the
    /// pool rippling, a soft red glow; two little empty flasks on the rim. While Claude fills one, the stream bends to it.
    private static func fountain(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 14, 0, 28, 1.2, Cz.stoneLo); p.px(x - 13, 1.2, 26, 4.2, Cz.stone); p.px(x - 13, 5, 26, 0.8, Cz.stoneHi)   // the step and the basin
        for k in 0..<5 { p.px(x - 11 + CGFloat(k) * 5.2, 2.2, 3, 0.4, Cz.stoneLo) }
        p.px(x - 12, 5.2, 24, 0.5, Cz.heal); p.px(x - 11, 5.4, 6, 0.3, Cz.healHi, 0.8)
        for k in 0..<2 {
            let u = CGFloat((t * 0.4 + Double(k) * 0.5).truncatingRemainder(dividingBy: 1))
            p.c.setStrokeColor(rgb(Cz.healHi).copy(alpha: 0.5 * (1 - u))!); p.c.setLineWidth(0.3)
            p.c.strokeEllipse(in: CGRect(x: x + 3 - 1.5 - u * 5, y: p.groundY - 5.6 - u * 0.3, width: 3 + u * 10, height: 0.6 + u * 0.6))
        }
        p.px(x + 6, 5.8, 3.4, 10, Cz.stone); p.px(x + 6, 5.8, 1, 10, Cz.stoneHi); p.px(x + 5.4, 15.8, 4.6, 1.2, Cz.stoneHi)   // the pillar
        p.px(x + 6.4, 10, 2.6, 0.4, Cz.stoneLo); p.px(x + 6.4, 12, 2.6, 0.4, Cz.stoneLo)
        p.px(x + 4.6, 13, 1.6, 1, Cz.stoneLo)                                                                        // the spout
        let filling = (w.flaskT ?? -1) > Cursed.fillFrom && (w.flaskT ?? 99) < Cursed.fillTo
        for k in 0..<10 {                                                                                            // the stream
            let u = CGFloat(k) / 9, sx = x + 4.6 - u * (filling ? 2.4 : 3.2), sy = 13.2 - u * u * 7.6
            let s = CGFloat(sin(t * 9 - Double(k)))
            p.px(sx - 0.4, sy, 0.8, 0.9, s > 0.4 ? Cz.healHi : Cz.heal)
        }
        p.c.setFillColor(rgb(Cz.healHi).copy(alpha: 0.1)!); p.c.fillEllipse(in: CGRect(x: x - 9, y: p.groundY - 8, width: 18, height: 5))
        for k in 0..<2 { let fx = x - 10 + CGFloat(k) * 3.4; p.px(fx, 5.8, 2, 2, 0xB8C8D8, 0.7); p.px(fx + 0.5, 7.8, 1, 0.8, Cz.wood) }   // empty flasks
    }

    /// The cliff's end: the ground breaking off into basalt columns stepping down to the sea, and a broken stone bridge
    /// reaching out over the water on two piers, its last span gone.
    private static func cliffEnd(_ p: Pen, _ x0: CGFloat, _ t: Double, _ light: Pirate.Light) {
        let e = x0 + Cursed.cliffX
        put(p, pixelArt("ci.basalt", 40, 9, outline: false) { x, y in
            let yu = 8 - y, col = x / 4, h = 8 - col - Int(hash3(col, 3, 3) % 2)
            guard yu <= h else { return nil }
            if x % 4 == 0 { return 0x1E1A2E }
            if yu == h { return x % 4 == 1 ? 0x6A6A8A : 0x4E4E6A }
            return x % 4 == 1 ? 0x4A4A66 : 0x3A3A52
        }, e, -1.5)
        let bx = e + 30
        for (k, px) in [bx + 12, bx + 44].enumerated() { p.px(px, -2, 4, 9 - CGFloat(k), Cz.stoneLo); p.px(px, -2, 1, 9 - CGFloat(k), Cz.stone) }
        p.px(bx, 7, 62, 2, Cz.stone); p.px(bx, 8.6, 62, 0.6, Cz.stoneHi)                                              // the deck
        for k in stride(from: bx, to: bx + 62, by: 4) { p.px(k, 9.2, 1.6, 1.2, Cz.stoneHi) }                          // its parapet
        for k in 0..<5 { p.px(bx + 62 + CGFloat(k), 7 + CGFloat(hash3(k, 2, 2) % 2), 1, 2 - CGFloat(k) * 0.3, Cz.stone) }   // the broken end
        p.poly([(bx + 16, 7), (bx + 28, 7), (bx + 22, 4.5)], Cz.stoneLo)                                               // an arch's shadow
        for k in 0..<3 {
            let u = CGFloat((t * 0.12 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
            p.px(bx + 4 + CGFloat(k) * 22 + u * 8, -1.2, 5, 0.3, 0xE8E8F8, 0.4 * (1 - u))                            // foam on the rocks
        }
    }

    /// The cursed chest: an iron-bound chest wrapped in violet-black smoke that rises in slow curls; it fades in, sits,
    /// opens (a curse curls out round Claude), gives a glowing scroll, and fades away.
    private static func cursedChest(_ p: Pen, _ x: CGFloat, _ c: Double, _ open: Double?, _ t: Double) {
        let C = Cursed.self, o = open ?? -1
        var a = CGFloat(min(1, c / 2))
        if o > C.scrollTo { a *= 1 - CGFloat(seg(o, C.scrollTo, C.fadeTo)) }
        if open == nil && c > C.chestWait - 3 { a *= CGFloat(max(0, (C.chestWait - c) / 3)) }
        guard a > 0 else { return }
        p.c.saveGState(); p.c.setAlpha(a)
        for k in 0..<5 {                                                                                             // smoke curling up
            let u = CGFloat((t * 0.25 + Double(k) / 5).truncatingRemainder(dividingBy: 1))
            p.c.setFillColor(rgb(k % 2 == 0 ? 0x5A2A7A : 0x2A1440).copy(alpha: 0.45 * (1 - u))!)
            p.c.fillEllipse(in: CGRect(x: x - 5 + CGFloat(sin(Double(u) * 5 + Double(k))) * 3, y: p.groundY - 6 - u * 12, width: 4 + u * 3, height: 3 + u * 2))
        }
        p.px(x - 6, 0, 12, 4.6, 0x3A2440); p.px(x - 6, 0, 12, 0.8, 0x2A1830); p.px(x - 6, 4, 12, 0.6, 0x5A3A6A)
        for bxx in [x - 5, x + 4] { p.px(bxx, 0, 1, 4.6, Cz.iron) }
        let lid = CGFloat(seg(o, C.hesitate, C.lidOpen))
        if lid > 0 {                                                                                                 // the lid swung up, light within
            p.px(x - 6, 4.6, 1, 4 * lid, 0x4A2E52); p.px(x - 5, 4.4, 10, 0.4, 0xC88AF0, 0.8)
            p.c.setFillColor(rgb(0xB06AE8).copy(alpha: 0.18)!); p.c.fillEllipse(in: CGRect(x: x - 8, y: p.groundY - 10, width: 16, height: 8))
        } else { p.px(x - 6.4, 4.6, 12.8, 2, 0x4A2E52); p.px(x - 6.4, 6.2, 12.8, 0.4, 0x6A4A7A); p.px(x - 0.8, 3.4, 1.6, 1.6, 0x8A7A9A) }
        p.c.restoreGState()
        curseWisp(p, x, open, front: false)
        if o > C.shrug && o < C.fadeTo {                                                                             // the scroll rising out
            let u = CGFloat(min(1, seg(o, C.shrug, C.scrollTo))), sy = 5 + u * 8, fade = o > C.scrollTo ? 1 - CGFloat(seg(o, C.scrollTo, C.fadeTo)) : 1
            p.c.setFillColor(rgb(0xF0D88A).copy(alpha: 0.2 * fade)!); p.c.fillEllipse(in: CGRect(x: x - 5, y: p.groundY - sy - 5, width: 10, height: 8))
            p.px(x - 2.4, sy, 4.8, 2.2, 0xF0E4C0, fade); p.px(x - 2.8, sy - 0.2, 0.8, 2.6, 0xC8A86A, fade); p.px(x + 2, sy - 0.2, 0.8, 2.6, 0xC8A86A, fade)
            p.px(x - 1.4, sy + 0.9, 2.8, 0.3, 0xB89A5A, fade)
        }
    }

    /// The curse: a violet wisp circling Claude after the chest opens: the half of its orbit behind Claude is drawn with
    /// the scenery, the half in front over Claude.
    static func curseWisp(_ p: Pen, _ chestX: CGFloat, _ open: Double?, front: Bool) {
        let C = Cursed.self
        guard let o = open, o > C.lidOpen && o < C.curseTo + 0.6 else { return }
        let u = (o - C.lidOpen) / (C.curseTo - C.lidOpen), fade = CGFloat(o > C.curseTo ? 1 - (o - C.curseTo) / 0.6 : min(1, u * 4))
        let cxc = chestX - 24
        for k in 0..<10 {
            let ang = u * 9 - Double(k) * 0.2, r = 16 - CGFloat(k) * 0.3
            guard (sin(ang) < 0) == front else { continue }
            let wx = cxc + CGFloat(cos(ang)) * r, wy = 9 + CGFloat(u) * 6 + CGFloat(sin(ang * 2)) * 1.5
            let sz = 1.8 - CGFloat(k) * 0.13
            p.c.setFillColor(rgb(0xB06AE8).copy(alpha: 0.25 * fade)!); p.c.fillEllipse(in: CGRect(x: wx - sz, y: p.groundY - wy - sz, width: sz * 2, height: sz * 2))
            p.px(wx - sz / 2, wy - sz / 2, sz, sz, k < 2 ? 0xE8C8FF : 0x8A4AC8, 0.9 * fade * (1 - CGFloat(k) / 11))
        }
    }

    /// The bird here: a crow, black with a blue sheen, on the gallows' cages.
    static func raven(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        p.px(x, y + 0.6, 3.4, 1.8, 0x14121C); p.px(x + 2.8, y + 1.6, 1.4, 1.3, 0x14121C); p.px(x + 4.1, y + 2, 0.7, 0.4, 0x2A2830)
        p.px(x + 3.2, y + 2.3, 0.4, 0.4, 0xE8D86A); p.px(x - 1.2, y + 0.8, 1.4, 0.7, 0x14121C); p.px(x + 0.6, y + 1.8, 1.8, 0.3, 0x3A3A6A)
        if flying { p.px(x + 0.4, y + (up ? 2.4 : -0.2), 2.8, 0.8, 0x1E1C28) } else { p.px(x + 1, y, 0.3, 0.7, 0x3A3A3A); p.px(x + 2, y, 0.3, 0.7, 0x3A3A3A) }
    }

    /// Weather: a few blue cells drifting slowly through the air, each glowing softly.
    static func cursedMotes(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<9 {
            let u = (t * 0.015 + Double(i) * 0.113).truncatingRemainder(dividingBy: 1)
            let x = b.minX + CGFloat(i) * 111 + 30 + CGFloat(sin(t * 0.3 + Double(i))) * 8, y = 4 + CGFloat(u) * 22
            let a = CGFloat(sin(u * .pi)) * 0.8
            p.c.setFillColor(rgb(Cz.cell).copy(alpha: 0.15 * a)!); p.c.fillEllipse(in: CGRect(x: x - 1.6, y: p.groundY - y - 1.6, width: 3.2, height: 3.2))
            p.px(x - 0.4, y - 0.4, 0.8, 0.8, Cz.cellHi, a)
        }
    }
}
