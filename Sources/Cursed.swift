import CoreGraphics
import Foundation

// MARK: Cursed island, in big pixels (one texel = 1 pt) with selective outlines: an original island in the manner of
// the roguelite action-platformer genre: saturated purples and oranges, Celtic-flavoured stone, a touch of alchemy.
// The sky follows the real hour (a rose dawn, a turquoise day, an orange-to-violet dusk, a deep violet night with
// stars); across the sea a castle stands on basalt columns, and beside it a clock tower whose hands show the real
// time. A few blue glowing motes ("cells") drift in the air. From the left: a ruined stretch of wall with a broken
// arch window, grown with ivy (the hiding spot), a rampart watchtower with a plain banner and a brazier, a squat stone
// prison keep with a barred window and a blue torch (home), a healing fountain running red, a training ground (a
// straw dummy, a weapon rack), and the cliff's end: basalt columns and a broken stone bridge out over the sea.
// A cursed chest turns up now and then. No words, no emblems, no monsters.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Cursed {
    static let fountainX: CGFloat = 405, dummyX: CGFloat = 548, rackX: CGFloat = 590, cellX: CGFloat = 680
    static let chestX: CGFloat = 830, cliffX: CGFloat = 872, castleX: CGFloat = 700, clockX: CGFloat = 770
    static let hits = [0.9, 1.5, 2.1], rollFrom = 2.9, rollTo = 3.5, backTo = 4.4, block = 5.0, drillFor = 6.6
    static let parryFreeze = 1.4, parryFor = 8.4
    static let fillFrom = 0.7, fillTo = 2.6, drinkFrom = 3.0, drinkTo = 3.8, flaskFor = 6.0
    static let riseTo = 1.8, driftTo = 3.6, cellFor = 5.4
    static let hesitate = 1.4, lidOpen = 2.0, curseTo = 4.6, shrug = 5.2, scrollTo = 6.6, fadeTo = 8.4, chestFor = 9.0
    static let chestWait = 900.0
    /// Where the roll carries Claude back (stage points), drillT seconds in.
    static func rollBack(_ t: Double) -> CGFloat {
        if t < rollFrom { return 0 }
        if t < rollTo { return -12 * CGFloat(power2Out(seg(t, rollFrom, rollTo))) }
        return -12 * (1 - CGFloat(power2InOut(seg(t, rollTo + 0.3, backTo))))
    }
    /// How far the dummy leans (degrees; + away from Claude), drillT seconds in.
    static func dummyLean(_ t: Double, parry: Bool) -> CGFloat {
        var a: CGFloat = 0
        for h in hits where t > h && t < h + 0.8 { a += 14 * CGFloat(exp(-(t - h) * 4) * cos((t - h) * 16)) }
        let swing = parry ? block - 0.45 : block - 0.3
        if t > swing - 0.4 && t < swing { a -= 18 * CGFloat(seg(t, swing - 0.4, swing)) }                   // it swings back at Claude
        if t >= swing && t < swing + 0.9 { a -= 18 * CGFloat(exp(-(t - swing) * 5) * cos((t - swing) * 12)) }
        return a
    }
}

private enum Cz {
    static let stone: UInt32 = 0x5A5A78, stoneHi: UInt32 = 0x7A7A9A, stoneLo: UInt32 = 0x3E3E5A, mortar: UInt32 = 0x2E2E46
    static let moss: UInt32 = 0x4A7A3A, mossHi: UInt32 = 0x6AA04A, ivy: UInt32 = 0x3A6A3A
    static let wood: UInt32 = 0x6A4A32, woodHi: UInt32 = 0x8A6A44, iron: UInt32 = 0x3A3A48
    static let cell: UInt32 = 0x5AC8F0, cellHi: UInt32 = 0xD8F4FF, heal: UInt32 = 0xD8283A, healHi: UInt32 = 0xFF6A6A
}

extension Scenery {
    // MARK: The world

    static func cursed(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light
        cursedSky(p, x0, light, t)
        put(p, sprite("ci.seawall", 1004, 5) { q in                                                                // a low sea wall behind the path
            for i in 0..<Int(Cursed.cliffX + 2) {
                let course = (i + 2) % 7 == 0, top = 2.6 + (hash3(i / 7, 1, 8) % 3 == 0 ? 0.4 : 0)
                q.px(CGFloat(i), 0, 1, CGFloat(top), course ? Cz.mortar : (hash3(i / 7, 2, 8) % 3 == 0 ? Cz.stoneLo : Cz.stone))
                q.px(CGFloat(i), 1.2, 1, 0.3, Cz.mortar)
                q.px(CGFloat(i), CGFloat(top), 1, 0.5, hash3(i, 3, 8) % 4 == 0 ? Cz.mossHi : Cz.moss)
                if hash3(i, 4, 8) % 5 == 0 { q.px(CGFloat(i), CGFloat(top) + 0.5, 1, CGFloat(hash3(i, 5, 8) % 3) * 0.4 + 0.3, Cz.mossHi) }
            }
        }, x0, 0)
        put(p, sprite("ci.ground", 1004, 3) { q in
            for i in 0..<Int(Cursed.cliffX + 8) {
                q.px(CGFloat(i), -1.5, 1, 1.5, hash3(i, 1, 4) % 5 == 0 ? 0x3A2E3A : 0x4A3A44)
                q.px(CGFloat(i), 0, 1, 0.5, hash3(i, 2, 4) % 4 == 0 ? Cz.mossHi : Cz.moss)
                if hash3(i, 3, 4) % 3 == 0 { q.px(CGFloat(i), 0.5, 1, CGFloat(hash3(i, 4, 4) % 3) * 0.5 + 0.4, hash3(i, 5, 4) % 2 == 0 ? Cz.mossHi : Cz.moss) }   // grass tufts
            }
        }, x0, -1.5)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        watchtower(p, x0 + X[.tree]!, w, t)
        keep(p, x0 + X[.cottage]! - 32, w, t, light)
        fountain(p, x0 + Cursed.fountainX, w, t)
        trainingGround(p, x0, w, t)
        cliffEnd(p, x0, t, light)
        if let c = w.chestT { cursedChest(p, x0 + Cursed.chestX, c, w.chestOpenT, t) }
        if let c = w.cellT { gatherCells(p, x0 + w.claudeX, c, t) }
        if let f = w.flaskT, f > Cursed.drinkTo && f < Cursed.drinkTo + 1.6 {                                       // a little red healing glow rising
            for k in 0..<5 {
                let u = CGFloat(seg(f, Cursed.drinkTo + Double(k) * 0.15, Cursed.drinkTo + 1.2 + Double(k) * 0.15))
                guard u > 0 && u < 1 else { continue }
                p.px(x0 + w.claudeX - 8 + CGFloat(k) * 4, 6 + u * 16, 0.8, 0.8, Cz.healHi, 0.8 * (1 - u))
            }
        }
        if w.perfectParry, let d = w.drillT, d > Cursed.block - 0.05 && d < Cursed.block + Cursed.parryFreeze {   // a perfect parry: a soft gold ring
            let u = CGFloat(seg(d, Cursed.block - 0.05, Cursed.block + Cursed.parryFreeze)), cx = x0 + w.claudeX + 13, cy = p.groundY - 11
            p.c.setStrokeColor(rgb(0xF8E08A).copy(alpha: 0.7 * (1 - u))!); p.c.setLineWidth(0.6)
            p.c.strokeEllipse(in: CGRect(x: cx - 3 - u * 10, y: cy - 3 - u * 8, width: 6 + u * 20, height: 6 + u * 16))
            p.c.setFillColor(rgb(0xF8E08A).copy(alpha: 0.25 * (1 - u))!); p.c.fillEllipse(in: CGRect(x: cx - 3, y: cy - 3, width: 6, height: 6))
        }
        if light == .night { p.px(x0, -2, 1004, 32, 0x0A0418, 0.25) }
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

    /// The hiding spot: a ruined stretch of old wall, its top broken, a small round-arched window high up, carved
    /// knotwork bands on its face (no symbols), ivy over one side, moss at its foot. Claude crouches behind it.
    static func ruinedArch(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("ci.arch", 40, 23) { x, y in
            let yu = 22 - y, fx = Double(x)
            let top = 21 - abs(fx - 12) * 0.25 - (fx > 26 ? (fx - 26) * 1.1 : 0) + Double(hash3(x, 1, 3) % 2)
            guard Double(yu) <= top && x >= 1 && x <= 38 else { return nil }
            let ax = fx + 0.5 - 13, ay = Double(yu) - 16                                                           // the arch window
            if abs(ax) < 3 && ay > -1 && (ay < 2 || ax * ax + (ay - 2) * (ay - 2) < 9) { return nil }
            if abs(ax) < 4 && ay > -2 && (ay < 2 || ax * ax + (ay - 2) * (ay - 2) < 16) { return Cz.stoneHi }   // its frame
            if x <= 5 && yu > 2 && (x + yu) % 4 != 0 { return yu % 2 == 0 ? Cz.ivy : Cz.moss }                   // ivy
            if yu <= 1 { return yu == 1 && x % 3 == 0 ? Cz.mossHi : Cz.moss }
            if yu == 9 || yu == 10 { return (x + yu) % 3 == 0 ? Cz.stoneLo : Cz.stoneHi }                          // a knotwork band
            if yu % 4 == 0 || (x + (yu / 4 % 2) * 3) % 7 == 0 { return Cz.mortar }
            return hash3(x / 7, yu / 4, 5) % 4 == 0 ? Cz.stoneLo : x > 30 ? Cz.stoneLo : Cz.stone
        }, cx - 20 + dx)
        for (k, rx) in [(0, 22.0), (1, 26)] as [(Int, CGFloat)] { p.px(cx + rx + dx, 0, k == 0 ? 4 : 2.5, k == 0 ? 2 : 1.4, Cz.stoneLo) }   // fallen stones
    }

    /// The tall thing: a rampart watchtower: a square stone tower, a door low down, an arrow slit, a machicolated top
    /// with crenels, a plain banner rippling from a pole and a brazier burning softly. Claude peeks between crenels.
    private static func watchtower(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        put(p, pixelArt("ci.tower", 28, 26) { xx, y in
            let yu = 25 - y
            if yu >= 21 {                                                                                         // the top: corbels and crenels
                guard xx >= 0 && xx <= 27 else { return nil }
                if yu >= 24 { return (xx / 3) % 2 == 0 ? (xx % 3 == 0 ? Cz.stoneHi : Cz.stone) : nil }
                if yu == 21 { return xx % 3 == 1 ? Cz.mortar : Cz.stoneLo }
                return xx == 0 ? Cz.stoneHi : Cz.stone
            }
            guard xx >= 3 && xx <= 24 else { return nil }
            if xx >= 10 && xx <= 16 && yu <= 7 { return yu == 7 || xx == 10 || xx == 16 ? Cz.stoneHi : (xx == 13 ? Cz.iron : Cz.wood) }   // the door
            if xx == 13 && yu >= 12 && yu <= 16 { return 0x1A1428 }                                              // an arrow slit
            if xx <= 5 && yu > 1 && yu < 18 && hash3(xx, yu / 2, 5) % 3 != 0 { return Cz.ivy }
            if yu % 4 == 0 || (xx + (yu / 4 % 2) * 3) % 6 == 0 { return Cz.mortar }
            return xx < 6 ? Cz.stoneHi : xx > 21 ? Cz.stoneLo : (hash3(xx / 6, yu / 4, 2) % 4 == 0 ? Cz.stoneLo : Cz.stone)
        }, x - 14)
        p.px(x + 11, 26, 0.7, 4, Cz.iron)                                                                            // the banner's pole
        for k in 0..<9 {                                                                                             // the banner, rippling
            let wave = CGFloat(sin(t * 2.4 - Double(k) * 0.7)) * 0.4 * CGFloat(k) / 8
            p.px(x + 11.7 + CGFloat(k) * 0.8, 26.4 + wave, 0.8, 3.2 - CGFloat(k) * 0.12, k % 4 == 3 ? 0x8A1E2A : 0xA82838)
        }
        let fl = CGFloat(sin(t * 7)) * 0.3 + CGFloat(sin(t * 11.3)) * 0.2                                           // the brazier
        p.px(x - 11, 26, 4, 1.2, Cz.iron); p.px(x - 10.4, 25, 0.8, 1, Cz.iron); p.px(x - 8.4, 25, 0.8, 1, Cz.iron)
        p.px(x - 10.6, 27.2, 3.2, 1.4 + fl, 0xF08A2A); p.px(x - 10, 27.4, 2, 1 + fl * 0.6, 0xFFD86A)
        p.c.setFillColor(rgb(0xF08A2A).copy(alpha: 0.14)!); p.c.fillEllipse(in: CGRect(x: x - 15, y: p.groundY - 33, width: 12, height: 9))
        if w.inside == .tree && w.peek { face(p, x - 4, 22.4, w: 8, h: 2.6) }
    }

    /// Home: a squat stone prison keep: a round-topped heavy door banded with iron, a blue torch beside it, a barred
    /// window above, a lower wing of cells with barred windows (one with its bars bent apart), moss and ivy.
    private static func keep(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let hd = shake(w, .cottage), bx = hx + hd
        put(p, pixelArt("ci.keep", 64, 25) { x, y in
            let yu = 24 - y
            let main = x <= 32, h = main ? 24 : 15
            guard yu <= h && x >= 0 && x <= 63 else { return nil }
            if yu >= h - 1 { return (x / 3) % 2 == 0 ? (yu == h ? Cz.stoneHi : Cz.stone) : (yu == h ? nil : Cz.stoneLo) }   // crenels
            if x >= 12 && x <= 22 && yu <= 12 {                                                                  // the door's arch
                let ax = Double(x) + 0.5 - 17.5, ay = Double(yu) - 8
                if ay < 0 || ax * ax + ay * ay < 25 { return ax * ax + ay * ay > 16 && ay >= 0 || x == 12 || x == 22 ? Cz.stoneHi : nil }
            }
            if x >= 14 && x <= 20 && yu >= 15 && yu <= 20 {                                                     // the barred window
                if yu == 15 || yu == 20 || x == 14 || x == 20 { return Cz.stoneHi }
                return x % 2 == 1 ? Cz.iron : nil
            }
            for wx in [38, 50] where x >= wx && x <= wx + 6 && yu >= 6 && yu <= 10 {                              // the cells' windows
                if yu == 6 || yu == 10 || x == wx || x == wx + 6 { return Cz.stoneHi }
                if wx == 50 && (x == 53 || x == 54) { return nil }                                               // bars bent apart
                return x % 2 == 1 ? Cz.iron : 0x140E22
            }
            if x >= 58 && yu > 1 && (x + yu) % 3 != 0 { return yu % 2 == 0 ? Cz.ivy : Cz.moss }                   // ivy
            if yu <= 1 { return Cz.moss }
            if x == 33 { return Cz.stoneLo }
            if yu % 4 == 0 || (x + (yu / 4 % 2) * 3) % 7 == 0 { return Cz.mortar }
            if hash3(x, yu, 9) % 17 == 0 { return Cz.moss }
            return x < 3 ? Cz.stoneHi : (hash3(x / 7, yu / 4, 3) % 4 == 0 ? Cz.stoneLo : Cz.stone)
        }, bx)
        let night = light == .night || light == .dusk
        p.px(bx + 15, 16, 5, 4, night || w.lit ? 0xE8B85A : 0x1A1228, night || w.lit ? 0.9 : 1)                        // behind the bars
        for k in 0..<3 { p.px(bx + 15.5 + CGFloat(k) * 2, 16, 0.6, 4, Cz.iron) }
        if w.doorOpen { p.px(bx + 13, 0, 9, 8, 0x0E0A16); p.c.setFillColor(rgb(0x0E0A16)); p.c.fillEllipse(in: CGRect(x: bx + 13, y: p.groundY - 12, width: 9, height: 8)) }
        else {
            p.px(bx + 13, 0, 9, 8, Cz.wood); p.c.setFillColor(rgb(Cz.wood)); p.c.fillEllipse(in: CGRect(x: bx + 13, y: p.groundY - 12, width: 9, height: 8))
            p.px(bx + 13, 2, 9, 0.6, Cz.iron); p.px(bx + 13, 6, 9, 0.6, Cz.iron); p.px(bx + 15.5, 0, 0.4, 10, 0x4A3222); p.px(bx + 18.5, 0, 0.4, 10, 0x4A3222)
            p.px(bx + 20, 4, 0.8, 0.8, 0x9A9AB0)
        }
        let fl = CGFloat(sin(t * 8)) * 0.3 + CGFloat(sin(t * 13.7)) * 0.2, tx = bx + 25                               // the blue torch
        p.px(tx, 9, 0.8, 3, Cz.wood); p.px(tx - 0.6, 11.6, 2, 0.6, Cz.iron)
        p.px(tx - 0.5, 12.2, 1.8, 1.6 + fl, 0x3A8AF0); p.px(tx - 0.1, 12.4, 1, 1 + fl * 0.6, 0xC8F0FF)
        p.c.setFillColor(rgb(0x4A9AF0).copy(alpha: night ? 0.22 : 0.12)!); p.c.fillEllipse(in: CGRect(x: tx - 7, y: p.groundY - 19, width: 15, height: 12))
        homeState(p, hx, w, t, windows: [39, 51], wy: 6, chimney: (6, 24))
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

    /// The training ground: a straw dummy on a post with a crossbar and a sack head, swaying when struck; a weapon rack
    /// (a sword, a round shield, a bow); a worn patch of earth.
    private static func trainingGround(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let dxx = x0 + Cursed.dummyX
        p.px(dxx - 12, -0.2, 24, 0.7, 0x5A4A3E)                                                                      // the worn earth
        let lean = Cursed.dummyLean(w.drillT ?? -9, parry: w.perfectParry) * .pi / 180
        p.c.saveGState(); p.c.translateBy(x: dxx, y: p.groundY); p.c.rotate(by: lean)
        let c = p.c
        c.setFillColor(rgb(Cz.wood)); c.fill(CGRect(x: -0.6, y: -14, width: 1.2, height: 14))
        c.setFillColor(rgb(Cz.woodHi)); c.fill(CGRect(x: -5, y: -13, width: 10, height: 1))                       // the crossbar
        c.setFillColor(rgb(0xC8A84A)); c.fill(CGRect(x: -2.6, y: -13.6, width: 5.2, height: 6.6))                  // the straw body
        c.setFillColor(rgb(0xA8883A)); c.fill(CGRect(x: -2.6, y: -10.6, width: 5.2, height: 0.6)); c.fill(CGRect(x: -2.6, y: -8, width: 5.2, height: 0.6))
        c.setFillColor(rgb(0xE8C86A)); c.fill(CGRect(x: -5.6, y: -13.4, width: 1, height: 1.6)); c.fill(CGRect(x: 4.6, y: -13.4, width: 1, height: 1.6))   // straw tufts
        c.setFillColor(rgb(0xB89A6A)); c.fillEllipse(in: CGRect(x: -2.2, y: -18.2, width: 4.4, height: 4.6))      // the sack head
        c.setFillColor(rgb(0x8A6A4A)); c.fill(CGRect(x: -2.2, y: -14.6, width: 4.4, height: 0.6))
        c.restoreGState()
        let rx = x0 + Cursed.rackX                                                                                   // the weapon rack
        p.px(rx - 8, 0, 0.8, 9, Cz.wood); p.px(rx + 7, 0, 0.8, 9, Cz.wood); p.px(rx - 8.5, 8.5, 17, 0.8, Cz.woodHi); p.px(rx - 8.5, 3, 17, 0.6, Cz.wood)
        p.px(rx - 5, 2.4, 0.7, 7.8, 0xC8CCD8); p.px(rx - 5.6, 3.6, 1.9, 0.5, 0x8A6A3A); p.px(rx - 5.1, 2.4, 0.5, 1.2, 0x5A3A2A)   // a sword
        p.c.setFillColor(rgb(0x7A4A2A)); p.c.fillEllipse(in: CGRect(x: rx - 2.4, y: p.groundY - 9, width: 5, height: 5))     // a round shield
        p.c.setFillColor(rgb(0x9A9AAE)); p.c.fillEllipse(in: CGRect(x: rx - 0.6, y: p.groundY - 7.2, width: 1.4, height: 1.4))
        p.c.setStrokeColor(rgb(0x9A6A3A)); p.c.setLineWidth(0.5)                                                     // a bow
        p.c.addArc(center: CGPoint(x: rx + 3, y: p.groundY - 5.5), radius: 4, startAngle: -.pi / 2.6, endAngle: .pi / 2.6, clockwise: false); p.c.strokePath()
        p.px(rx + 6.2, 1.8, 0.2, 7.4, 0xE8E0D0, 0.8)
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

    /// Cells: little blue glowing orbs rising out of the grass round Claude, drifting in, and sinking into it.
    private static func gatherCells(_ p: Pen, _ cx: CGFloat, _ c: Double, _ t: Double) {
        let C = Cursed.self
        for k in 0..<7 {
            let ox = CGFloat(hash3(k, 4, 4) % 40) - 20 + (k % 2 == 0 ? 10 : -10), oy = 1 + CGFloat(k % 3)
            let rise = CGFloat(power2Out(seg(c, Double(k) * 0.12, C.riseTo))), drift = CGFloat(power2InOut(seg(c, C.riseTo + Double(k) * 0.08, C.driftTo)))
            guard rise > 0 && drift < 1 else { continue }
            let sx = cx + ox, sy = oy + rise * (5 + CGFloat(k % 3) * 2) + CGFloat(sin(c * 3 + Double(k))) * 0.5
            let fx = sx + (cx - sx) * drift, fy = sy + (11 - sy) * drift, a = rise * (1 - drift * drift)
            p.c.setFillColor(rgb(Cz.cell).copy(alpha: 0.25 * a)!); p.c.fillEllipse(in: CGRect(x: fx - 3, y: p.groundY - fy - 3, width: 6, height: 6))
            p.c.setFillColor(rgb(Cz.cell).copy(alpha: a)!); p.c.fillEllipse(in: CGRect(x: fx - 1.2, y: p.groundY - fy - 1.2, width: 2.4, height: 2.4))
            p.px(fx - 0.6, fy, 0.7, 0.7, Cz.cellHi, a)
        }
    }

    /// The bird here: a raven, black with a blue sheen, on the watchtower.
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
