import CoreGraphics
import Foundation

// MARK: Fallen kingdom, in big pixels (one texel = 1 pt) with selective outlines: an original ruined dark-fantasy
// kingdom out under the open sky. The sky follows the real hour (grey-blue dawn, a hazy gold day, a heavy amber
// dusk, a starry night); far off a vast golden tree spreads its glowing crown over half the sky and a broken castle
// stands on a cliff; gold leaves and embers drift. From the left: an upright stone sarcophagus, its lid leaned aside
// (the hiding spot), a broken castle tower with a tattered banner, a ruined chapel (home), a bonfire with a sword
// planted in its ashes, an ancient ring of broken pillars, a stone knight on a plinth, an open field with fallen
// walls and a broken column, a dead tree where a raven sits. No words, no emblems; the duel never draws blood.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Fallen {
    static let fireX: CGFloat = 410, altarX: CGFloat = 560, knightHome: CGFloat = 615, fieldFrom: CGFloat = 660
    static let fieldTo: CGFloat = 930, deadTreeX: CGFloat = 968
    static let duelStand: CGFloat = altarX - 20, knightStop: CGFloat = altarX + 10
    // the duel
    static let wake = 1.0, walkTo = 2.2, raise = 2.9, slam = 3.2, slash1 = 4.0, slash2 = 4.4, sweep = 4.9, finish = 5.8
    static let kneel = 6.2, fade = 7.0, faded = 8.2, reformed = 9.4, duelFor = 9.6
    static let pull = 8.0, pulled = 8.8, held = 10.8, swordGone = 11.6, rareReformed = 12.8, rareFor = 13.0
    static let restFor = 9.0, rise = 1.2, mount = 0.5
}

private enum Fz2 {
    static let stone: UInt32 = 0x8A8478, stoneHi: UInt32 = 0xACA698, stoneLo: UInt32 = 0x625E54, moss: UInt32 = 0x5A6438
    static let iron: UInt32 = 0x4A4E56, ironHi: UInt32 = 0x6E727A, ironLo: UInt32 = 0x2E3036, cloth: UInt32 = 0x5A2A22
    static let gold: UInt32 = 0xE8C25A, goldHi: UInt32 = 0xF8E08A, goldLo: UInt32 = 0xB8903A, grass: UInt32 = 0x6A6438
}

extension Scenery {
    // MARK: The world

    static func fallen(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light
        fallenSky(p, x0, light, t)
        put(p, sprite("fk.ground", 1004, 2) { q in
            for i in 0..<1004 {
                q.px(CGFloat(i), 0, 1, 1.5, hash3(i, 1, 9) % 5 == 0 ? 0x4A4628 : hash3(i, 2, 9) % 7 == 0 ? 0x7A7448 : Fz2.grass)
                q.px(CGFloat(i), 1.2, 1, 0.3, 0x8A8250)
            }
        }, x0, -1.5)
        for k in 0..<60 {                                                                                        // tufts of dry grass
            let gx = x0 + CGFloat(hash3(k, 4, 4) % 1000), sw = CGFloat(sin(t * 1.3 + Double(k))) * 0.3
            p.px(gx + sw, 0, 0.5, 1.5 + CGFloat(k % 3) * 0.5, 0x9A9058); p.px(gx + 1 + sw, 0, 0.5, 1 + CGFloat(k % 2), 0x7A7448)
        }
        themedHide(p, x0 + X[.hedge]!, w, t)
        brokenTower(p, x0 + X[.tree]!, w, t)
        ruinedChapel(p, x0 + X[.cottage]! - 32, w, t)
        bonfire(p, x0 + Fallen.fireX, w, t)
        stoneRing(p, x0 + Fallen.altarX, back: true)
        stoneKnight(p, x0, w, t)
        stoneRing(p, x0 + Fallen.altarX, back: false)
        fieldRuins(p, x0)
        deadTree(p, x0 + Fallen.deadTreeX)
        if light == .night { p.px(x0, -2, 1004, 32, 0x0A0E1A, 0.3) }
        if light == .night || light == .dusk {                                                                    // the fire's glow after dark
            p.c.setFillColor(rgb(0xF2A33C).copy(alpha: 0.10)!); p.c.fillEllipse(in: CGRect(x: x0 + Fallen.fireX - 20, y: p.groundY - 16, width: 40, height: 20))
        }
    }

    private static func fk(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// The sky for the hour; low dark plains; a broken castle on a far cliff; the vast golden tree, its crown
    /// glowing over half the sky; a few stars at night.
    private static func fallenSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let sky: (UInt32, UInt32), far: UInt32, plain: UInt32
        switch light {
        case .dawn: sky = (0x4A5468, 0xC8B49A); far = 0x5A5E6A; plain = 0x4A4A48
        case .day: sky = (0x6A7E8E, 0xD8CCA8); far = 0x7A7A70; plain = 0x5E5C44
        case .dusk: sky = (0x3A2E40, 0xE89A4A); far = 0x4A3A3E; plain = 0x3A3230
        case .night: sky = (0x0A0E1A, 0x1E2638); far = 0x1A1E2A; plain = 0x14161E
        }
        put(p, sprite("fk.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, fk(sky.1, sky.0, CGFloat(y) / 31)) }
            for x in 0..<1004 {                                                                                   // the far cliff and castle
                let fx = Double(x)
                let cliff = x > 150 && x < 330 ? 9 + sin((fx - 150) / 180 * .pi) * 5 : 0
                var h = max(cliff, 4 + sin(fx * 0.013) * 2 + sin(fx * 0.041) * 1.2)
                if x >= 205 && x <= 262 {
                    let cx = x - 205
                    h += [0, 1, 2, 3].contains(cx / 6 % 4) && cx % 6 < 4 ? 4 : 2                                 // walls and merlons
                    if (cx >= 6 && cx <= 10) { h += 9 - (cx == 8 ? 0 : 3) }                                     // a tall tower, its spire broken
                    if (cx >= 34 && cx <= 39) { h += cx >= 37 ? 4 : 7 }                                         // another, half fallen
                    if (cx >= 50 && cx <= 54) { h += 5 }
                }
                q.px(CGFloat(x), 0, 1, CGFloat(h), fk(far, sky.1, 0.25))
                q.px(CGFloat(x), 0, 1, CGFloat(2 + sin(fx * 0.03) * 1.5 + 1.5), plain)                             // the near plain
            }
        }, x0, 0)
        if light == .night { for (k, sx) in [40.0, 130, 290, 380, 470, 520, 610].enumerated() { p.px(x0 + CGFloat(sx), 21 + CGFloat(k % 3) * 2.5, 0.5, 0.5, 0xE8ECF4, 0.7) } }
        let dim: CGFloat = light == .night ? 0.55 : 1, haze = fk(sky.1, sky.0, 0.4)
        let tx = x0 + 800                                                                                         // the golden tree, far off
        p.c.setFillColor(rgb(Fz2.gold).copy(alpha: 0.10 * dim)!); p.c.fillEllipse(in: CGRect(x: tx - 220, y: p.groundY - 46, width: 440, height: 44))
        put(p, sprite("fk.tree2.\(light)", 400, 28) { q in
            func tint(_ c: UInt32) -> UInt32 { fk(c, haze, 0.35) }
            for x in 0..<400 {
                let fx = Double(x) - 200
                for y in 0..<18 {                                                                                 // the trunk, flared at the foot
                    let half = 3.2 - Double(y) * 0.08 + (y < 3 ? Double(3 - y) * 1.6 : 0)
                    if abs(fx) <= half { q.px(CGFloat(x), CGFloat(y), 1, 1, tint(abs(fx) < 1 ? Fz2.goldHi : fx < 0 ? Fz2.gold : Fz2.goldLo)) }
                }
                for (sx, k) in [(-1.0, 0.0), (1, 1)] as [(Double, Double)] {                                    // boughs reaching out
                    for d in 0..<70 { let bx = 200 + sx * Double(d), by = 15 + Double(d) * (0.07 + k * 0.02); if Int(bx) == x { q.px(CGFloat(x), CGFloat(by), 1, 1, tint(Fz2.goldLo)) } }
                }
                let u = fx / 190
                guard abs(u) < 1 else { continue }
                let lobe = sin(fx * 0.11) * 1.4 + sin(fx * 0.27 + 1) * 0.8
                let bottom = 18 + u * u * 6 + lobe                                                                  // the crown's ragged underside
                for y in Int(bottom.rounded())..<28 {
                    let cell = hash3(x / 3, y / 2, 17) % 6, edge = Double(y) < bottom + 1.2
                    let c: UInt32 = edge ? Fz2.goldLo : cell == 0 ? Fz2.goldHi : (u < -0.2 && cell < 3) ? Fz2.goldHi : cell == 5 ? Fz2.goldLo : Fz2.gold
                    q.px(CGFloat(x), CGFloat(y), 1, 1, tint(c))
                }
            }
        }, tx - 200, 3)
        if dim < 1 { p.px(tx - 200, 3, 400, 28, 0x0A0E1A, 0.35) }
    }

    /// The hiding spot: an upright stone sarcophagus in a broken niche, carved with a knight's effigy on its lid;
    /// the lid leans beside it. When Claude hides, the lid slides back over, a gap left for Claude's eyes.
    static func sarcophagus(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge), shut = w.inside == .hedge
        put(p, pixelArt("fk.coffin", 28, 27) { x, y in
            let yu = 26 - y
            if yu <= 1 { return Fz2.stoneLo }
            let base = 10.5 + Double(min(yu, 20)) / 20 * 3, top = yu > 21 ? sqrt(max(0, 1 - pow(Double(yu - 21) / 5.5, 2))) : 1
            let half = base * top, dx = abs(Double(x) - 13.5)
            guard dx <= half else { return nil }
            if dx > half - 2.5 || yu >= 23 || yu <= 3 {                                                          // its rim, carved
                if yu % 5 == 2 && dx > half - 2 { return Fz2.stoneLo }
                return x <= 13 ? Fz2.stoneHi : Fz2.stone
            }
            if dx > half - 3.2 || yu == 22 { return 0x3A3228 }                                                    // the inner rim
            if (x - 5) == (21 - yu) && x < 9 || x == 6 && yu == 18 { return 0x5A5248 }                          // a cobweb
            return yu > 12 ? 0x221E18 : 0x1A1612                                                                  // dark inside
        }, cx - 14 + dx)
        let lidX = shut ? cx - 11 + dx : cx + 14 + dx
        put(p, pixelArt("fk.lid", 22, 24) { x, y in                                                              // the lid, a carved knight
            let yu = 23 - y, d = abs(Double(x) - 10.5)
            if yu > 20 && d > 11 - Double(yu - 20) * 2 { return nil }
            if inEllipse(x, y, 10.5, 5, 3, 3) { return Fz2.stoneHi }                                            // the effigy's helm
            if x >= 7 && x <= 14 && yu >= 6 && yu <= 15 { return (x + yu) % 4 == 0 ? Fz2.stoneLo : 0x9A9488 }  // its chest, hands
            if x == 10 || x == 11 { return yu < 16 ? Fz2.stoneHi : Fz2.stone }                                  // a sword along it
            if hash3(x, yu, 6) % 11 == 0 { return Fz2.moss }
            return x < 3 ? Fz2.stoneHi : Fz2.stone
        }, lidX, shut ? 2 : 0)
        if shut { p.px(cx + 11 + dx, 2, 3, 22, 0x1E1A16); face(p, cx + 10.5 + dx, 16, w: 4, h: 3) }               // the gap, Claude's eyes
    }

    /// The tall thing: a broken round tower: courses of stone, arrow slits, a hole blown through, a jagged top with
    /// one merlon left, ivy; a tattered banner on a pole stirring. Claude peeks out of the gap at the top.
    private static func brokenTower(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        put(p, pixelArt("fk.tower", 26, 28) { xx, y in
            let yu = 27 - y, fx = Double(xx)
            let top = 22 + sin(fx * 0.9) * 2 + (xx >= 3 && xx <= 6 ? 5 : 0) - (xx >= 14 && xx <= 19 ? 6 : 0)
            guard Double(yu) <= top, xx >= 1, xx <= 24 else { return nil }
            if xx >= 15 && xx <= 18 && yu >= 9 && yu <= 13 { return 0x1A1612 }                                 // a hole blown through
            if (xx == 7 || xx == 8) && (yu >= 4 && yu <= 7 || yu >= 13 && yu <= 16) { return 0x1A1612 }       // arrow slits
            if xx >= 20 && (yu + xx) % 3 == 0 && yu > 6 && yu < 20 { return Fz2.moss }                          // ivy
            if yu % 3 == 0 { return Fz2.stoneLo }                                                                 // courses
            if (xx + (yu / 3) * 3) % 6 == 0 { return Fz2.stoneLo }
            return xx <= 4 ? Fz2.stoneHi : xx >= 21 ? Fz2.stoneLo : Fz2.stone
        }, x - 13)
        p.px(x - 9, 27, 0.6, 3, 0x3A2A1E)                                                                          // the banner pole
        for k in 0..<5 {
            let wave = CGFloat(sin(t * 2.2 - Double(k) * 0.8)) * 0.6
            p.px(x - 8.5 + CGFloat(k) * 1.2, 26 - CGFloat(k) * 0.3 + wave, 1.2, 2.8 - CGFloat(k) * 0.35, k % 2 == 0 ? 0x6A2A22 : 0x5A2420)
        }
        for (rx, ry) in [(-14.0, 0.0), (12, 0), (14.5, 0.8)] as [(CGFloat, CGFloat)] { p.px(x + rx, ry, 2, 1.2, Fz2.stoneLo) }   // rubble
        if w.inside == .tree && w.peek { face(p, x + 0, 16.5, w: 8, h: 3.5) }
    }

    /// Home: a ruined chapel: pale stone walls, a wooden door under a pointed arch, two lancet windows (one with a
    /// shard of amber glass left), the left half of the slate roof still on, the right fallen in to bare rafters; a
    /// broken bell-cote; moss and rubble.
    private static func ruinedChapel(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage), bx = hx + hd
        put(p, pixelArt("fk.chapel", 64, 27) { x, y in
            let yu = 26 - y, fx = Double(x)
            if yu >= 15 {                                                                                         // the roof
                let ridge = 26 - abs(fx - 30) * 0.42
                if x <= 30 && Double(yu) <= ridge { return x % 3 == 0 ? 0x2E323A : (yu > 23 ? 0x4A505A : 0x3A3E48) }   // slates, still on
                if x > 30 && x <= 60 && Double(yu) <= ridge && Double(yu) >= ridge - 1.2 { return 0x4A3828 }   // a bare rafter line
                if x > 30 && x <= 60 && (x - 31) % 7 == 0 && Double(yu) <= ridge { return 0x4A3828 }           // rafters
                if x >= 57 && x <= 62 && yu <= 22 {                                                                // the bell-cote
                    if yu == 22 { return x >= 58 && x <= 61 ? Fz2.stone : nil }
                    if x == 57 || x == 62 { return Fz2.stone }
                    return yu >= 18 && yu <= 20 && x >= 59 && x <= 60 ? 0x6A5A3A : nil                                 // its bell
                }
                return nil
            }
            guard x >= 1 && x <= 62 else { return nil }
            if x >= 11 && x <= 22 && yu <= 12 {                                                                    // the door, a pointed arch
                let ax = fx - 16.5
                if yu >= 9 && abs(ax) > 5.5 - Double(yu - 9) * 1.6 { return Fz2.stone }
                if yu <= 11 && abs(ax) <= 5.5 { return x % 3 == 0 ? 0x3A2416 : 0x5A3A24 }
            }
            for wx in [32, 46] where x >= wx && x <= wx + 7 && yu >= 5 && yu <= 13 {                             // lancet windows
                let ax = abs(fx - Double(wx) - 3.5)
                if yu >= 11 && ax > 3.5 - Double(yu - 11) * 1.4 { return Fz2.stone }
                if wx == 46 && yu <= 7 && x <= wx + 3 { return 0xC88A3A }                                        // a shard of amber glass
                return 0x14120E
            }
            if x >= 52 && yu >= 6 && Double(x - 52) > Double(14 - yu) * 0.9 + Double(hash3(yu, 3, 3) % 2) { return nil }   // a broken corner
            if hash3(x, yu, 7) % 9 == 0 || (yu <= 2 && x % 3 == 0) { return Fz2.moss }
            if yu % 4 == 0 { return Fz2.stoneLo }
            return x <= 3 ? Fz2.stoneHi : Fz2.stone
        }, bx)
        if w.doorOpen { p.px(bx + 12, 0, 10, 11, 0x100C08) }
        for (rx, rw) in [(58.0, 4.0), (63, 3), (66, 2)] as [(CGFloat, CGFloat)] { p.px(bx + rx, 0, rw, 1.5, Fz2.stoneLo); p.px(bx + rx, 1.5, rw - 1, 0.5, Fz2.stone) }   // rubble
        homeState(p, hx, w, t, windows: [32, 46], wy: 6, chimney: (20, 24))
    }

    /// The bonfire: a mound of grey ash and charred logs, a straight sword planted in it, slightly leaning; steady
    /// flames, embers and gold motes rising; while Claude rests by it the flames stand a little taller.
    private static func bonfire(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let resting = w.restT != nil
        p.c.setFillColor(rgb(0xF2A33C).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: x - 16, y: p.groundY - 1.5, width: 32, height: 3))
        put(p, pixelArt("fk.ash", 14, 4) { xx, y in
            let yu = 3 - y, d = abs(Double(xx) - 6.5)
            guard Double(yu) <= 3.5 - d * 0.5 else { return nil }
            if yu == 1 && (xx == 3 || xx == 10) { return 0x2A1E16 }                                               // charred logs
            return (xx + yu) % 3 == 0 ? 0x4A4440 : 0x6A6460
        }, x - 7)
        let tall: CGFloat = resting ? 1.3 : 1
        for (k, (fx, fh)) in [(-2.5, 4.0), (-0.5, 6.5), (1.5, 5.0), (3, 3.5)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat)]> {   // flames
            let h = fh * tall * (0.85 + 0.15 * CGFloat(sin(t * 5 + Double(k) * 1.7)))
            p.px(x + fx - 1, 2.5, 2, h, 0xE8742A, 0.9); p.px(x + fx - 0.5, 2.5, 1, h * 0.65, 0xF2C14E, 0.95)
            p.px(x + fx - 0.25, 2.5, 0.5, h * 0.3, 0xFFF0B0)
        }
        p.c.saveGState(); p.c.translateBy(x: x + 0.5, y: p.groundY - 2.5); p.c.rotate(by: 0.12)                 // the planted sword
        p.c.setFillColor(rgb(0x5A5A60)); p.c.fill(CGRect(x: -0.6, y: -12, width: 1.2, height: 12))
        p.c.setFillColor(rgb(0x8A8A92)); p.c.fill(CGRect(x: -0.6, y: -12, width: 0.4, height: 12))
        p.c.setFillColor(rgb(0x3A3028)); p.c.fill(CGRect(x: -2.2, y: -12.6, width: 4.4, height: 0.9)); p.c.fill(CGRect(x: -0.45, y: -15, width: 0.9, height: 2.4))
        p.c.setFillColor(rgb(0x8A6A3A)); p.c.fill(CGRect(x: -0.7, y: -15.6, width: 1.4, height: 0.8))
        p.c.restoreGState()
        for j in 0..<(resting ? 9 : 5) {                                                                           // embers and gold motes
            let u = CGFloat((t * 0.22 + Double(j) / Double(resting ? 9 : 5)).truncatingRemainder(dividingBy: 1))
            let mx = x + CGFloat(sin(Double(u) * 5 + Double(j) * 2)) * (3 + u * 6), gold = j % 2 == 0
            p.px(mx, 4 + u * 22, 0.6, 0.6, gold ? Fz2.goldHi : 0xFF8A3A, 0.9 * (1 - u))
        }
    }

    /// The ancient ring: broken pillars round a carved stone circle; the back ones drawn before the knight, the front
    /// ones after. A faint gold line runs in the carving.
    private static func stoneRing(_ p: Pen, _ x: CGFloat, back: Bool) {
        if back {
            put(p, pixelArt("fk.dais", 90, 2) { xx, y in y == 0 ? (xx % 9 == 4 ? Fz2.stoneLo : Fz2.stoneHi) : (xx < 3 || xx > 86 ? nil : Fz2.stone) }, x - 45, -0.2)
            for k in 0..<28 {
                let a = Double(k) / 28 * 2 * .pi, gx = x + CGFloat(cos(a)) * 38
                p.px(gx.rounded(), sin(a) > 0 ? 0.5 : -0.2, 2, 0.5, Fz2.stoneHi, 0.8)
                if k % 2 == 0 { p.px(gx.rounded(), sin(a) > 0 ? 0.5 : -0.2, 1, 0.5, Fz2.gold, 0.35) }
            }
        }
        let pillars: [(Double, CGFloat, Bool)] = [(160, 12, true), (115, 17, true), (65, 17, true), (25, 10, true), (200, 7, false), (335, 4, false)]
        if back {                                                                                                  // a lintel still across two pillars
            let a1 = x + CGFloat(cos(115 * Double.pi / 180)) * 40, a2 = x + CGFloat(cos(65 * Double.pi / 180)) * 40
            p.px(a1 - 3.5, 17, a2 - a1 + 7, 2.2, 0x7A746A); p.px(a1 - 3.5, 18.8, a2 - a1 + 7, 0.4, Fz2.stone)
        }
        for (deg, h, isBack) in pillars where isBack == back {
            let a = deg * .pi / 180, px = x + CGFloat(cos(a)) * 40, sc: CGFloat = isBack ? 0.85 : 1
            let pw = 6 * sc
            p.px(px - pw / 2, 0, pw, h, isBack ? 0x7A746A : Fz2.stone); p.px(px - pw / 2, 0, 1, h, isBack ? Fz2.stone : Fz2.stoneHi)
            p.px(px - pw / 2 - 0.5, h - 0.8, pw + 1, 0.8, Fz2.stoneLo)                                          // a broken top
            p.px(px - pw / 2 + 1, h, 1, 0.8, isBack ? 0x7A746A : Fz2.stone)
            if h > 10 { p.px(px - pw / 2, 3, pw, 0.5, Fz2.stoneLo); p.px(px - pw / 2 + 0.5, 6, 1, 3, Fz2.moss, 0.8) }
            for k in stride(from: 1.5, to: Double(h) - 1, by: 2.5) { p.px(px + pw / 2 - 1, CGFloat(k), 1, 1.2, Fz2.stoneLo) }   // its shaded edge
        }
    }

    /// Where the stone knight is and what it is doing at duelT seconds into the duel.
    private static func knightState(_ w: WorldState) -> (x: CGFloat, awake: CGFloat, sword: CGFloat, kneel: CGFloat, alpha: CGFloat, step: Bool) {
        guard let d = w.duelT else { return (Fallen.knightHome, 0, 0, 0, 1, false) }
        let F = Fallen.self, rare = w.duelRare
        let reformAt = rare ? F.swordGone : F.faded, reformed = rare ? F.rareReformed : F.reformed
        if d >= reformAt { return (F.knightHome, 0, 0, 0, CGFloat(min(1, (d - reformAt) / (reformed - reformAt))), false) }   // the statue comes back
        let awake = CGFloat(min(1, d / F.wake))
        let walk = CGFloat(power2InOut(seg(d, F.wake, F.walkTo))), kx = F.knightHome + (F.knightStop - F.knightHome) * walk
        var sword: CGFloat = 0
        if d >= F.walkTo && d < F.raise { sword = 0.9 * CGFloat(seg(d, F.walkTo, F.raise)) }                       // raised overhead
        else if d >= F.raise && d < F.slam { sword = 0.9 - 2.4 * CGFloat(seg(d, F.raise, F.slam)) }               // brought down
        else if d >= F.slam && d < F.slash1 { sword = -1.5 }
        else if d >= F.slash1 && d < F.sweep { sword = -1.5 + 0.9 * CGFloat(seg(d, F.slash1, F.slash2)) }
        else if d >= F.sweep && d < F.finish { sword = -0.6 - 0.9 * CGFloat(sin(seg(d, F.sweep - 0.3, F.sweep + 0.3) * .pi)) }
        else if d >= F.finish { sword = -1.2 }
        let kneel = d >= F.kneel ? CGFloat(min(1, (d - F.kneel) / 0.5)) : 0
        let alpha = d >= F.fade ? CGFloat(max(0, 1 - (d - F.fade) / (F.faded - F.fade))) : 1
        return (kx, awake, sword, kneel, alpha, d > F.wake && d < F.walkTo && Int(d * 4) % 2 == 0)
    }

    /// The stone knight: a great helm with an eye slit, pauldrons, a tattered tabard, a greatsword. As a statue it
    /// stands on its plinth, hands on the sword's pommel; woken by Claude it turns to iron, its eye slit glowing, steps
    /// down, fights, kneels and comes apart into gold motes that drift into Claude; then the statue gathers again.
    private static func stoneKnight(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let s = knightState(w), kx = x0 + s.x, F = Fallen.self
        put(p, pixelArt("fk.plinth2", 20, 2) { x, y in y == 0 ? Fz2.stoneHi : x <= 1 ? Fz2.stone : Fz2.stoneLo }, x0 + F.knightHome - 10)
        let onPlinth: CGFloat = abs(s.x - F.knightHome) < 1 ? 2 : 0
        let rows = [".......######.......", "......########......", ".....##########.....", ".....##ee######.....", ".....##########.....",
                    ".....##########.....", "......########......", ".......######.......", "..################..", ".##################.",
                    ".##################.", ".#AA############BB#.", ".#AA############BB..", ".#AA############BB..", ".#AA############BB..",
                    ".hhA#####G#######...", ".hh.TTTTTTTTTTTT....", "....TTTTTTTTTTTT....", "....TTTTTTTTTTTT....", "....TT.TTT.TT.TT....",
                    "....###....###......", "....###....###......", "....###....###......", "....###....###......", "....###....###......",
                    "...####...####......", "..#####..#####......"]
        func art(_ stone: Bool) -> CGImage? {
            pixelArt(stone ? "fk.knight2.s" : "fk.knight2.i", 20, 27) { x, y in
                let ch = Array(rows[y])[x]
                switch ch {
                case "#": return stone ? (x < 7 ? Fz2.stoneHi : Fz2.stone) : (x < 7 ? Fz2.ironHi : Fz2.iron)
                case "B": return stone ? Fz2.stoneLo : Fz2.ironLo                                                 // the far arm
                case "G": return stone ? Fz2.stoneLo : Fz2.gold
                case "e": return stone ? Fz2.stoneLo : 0x14161A
                case "A": return stone ? Fz2.stone : Fz2.ironLo                                                    // the near arm
                case "h": return stone ? Fz2.stoneHi : 0x3A3028                                                   // gauntlets
                case "T": return stone ? Fz2.stoneLo : (y == 19 ? 0x4A2018 : Fz2.cloth)                          // the tabard, tattered
                default: return nil
                }
            }
        }
        let bob: CGFloat = s.step ? 0.5 : 0, sink = s.kneel * 5, by = onPlinth - sink + bob
        p.c.saveGState()
        p.c.clip(to: CGRect(x: kx - 30, y: p.groundY - 40 - onPlinth, width: 60, height: 40 + onPlinth))
        p.c.setAlpha(s.alpha)
        let swordAngle = s.awake > 0.5 ? s.sword : 0
        func sword() {                                                                                            // the greatsword, from the hands
            let hx = kx - 8.5, hy = by + 11
            p.c.saveGState(); p.c.translateBy(x: hx, y: p.groundY - hy); p.c.rotate(by: -swordAngle)
            let stone = s.awake < 0.5
            if swordAngle == 0 {                                                                                   // planted, point down
                p.c.setFillColor(rgb(stone ? Fz2.stone : 0x8A8E96)); p.c.fill(CGRect(x: -1.1, y: 0, width: 2.2, height: hy))
                p.c.setFillColor(rgb(stone ? Fz2.stoneLo : 0x3A3028)); p.c.fill(CGRect(x: -2.5, y: -0.6, width: 5, height: 1)); p.c.fill(CGRect(x: -0.5, y: -3, width: 1, height: 2.5))
            } else {
                p.c.setFillColor(rgb(0x8A8E96)); p.c.fill(CGRect(x: -1.1, y: -21, width: 2.2, height: 19)); p.c.setFillColor(rgb(0xC8CCD4)); p.c.fill(CGRect(x: -1.1, y: -21, width: 0.6, height: 19))
                p.c.setFillColor(rgb(0x3A3028)); p.c.fill(CGRect(x: -2.5, y: -2.4, width: 5, height: 1)); p.c.fill(CGRect(x: -0.5, y: -1.4, width: 1, height: 2.5))
            }
            p.c.restoreGState()
        }
        if swordAngle != 0 { sword() }
        if s.awake < 1 { put(p, art(true), kx - 10, by) }
        if s.awake > 0 { p.c.setAlpha(s.alpha * s.awake); put(p, art(false), kx - 10, by); p.c.setAlpha(s.alpha) }
        if swordAngle == 0 { sword() }
        if s.awake > 0.3 { p.px(kx - 3, by + 23.3, 2, 0.6, Fz2.goldHi, s.awake); p.px(kx - 4.5, by + 22.8, 5, 1.6, Fz2.gold, 0.25 * s.awake) }   // the eye slit glows
        p.c.restoreGState()
        guard let d = w.duelT else { return }
        for at in [F.slam, F.slash1, F.slash2, F.sweep, F.finish] where d > at && d < at + 0.25 {                 // sparks where steel meets
            let u = CGFloat((d - at) / 0.25), sx = x0 + F.duelStand + 16, sy: CGFloat = at == F.slam ? 6 : 12
            for k in 0..<6 {
                let a = Double(k) / 6 * 2 * .pi + at
                p.px(sx + CGFloat(cos(a)) * (1 + u * 4), sy + CGFloat(sin(a)) * (1 + u * 3), 0.7, 0.7, k % 2 == 0 ? 0xFFF4C0 : 0xF2C14E, 1 - u)
            }
        }
        if d >= F.fade && d < F.faded + 0.4 {                                                                       // gold motes drift into Claude
            for k in 0..<10 {
                let u = CGFloat(min(1, max(0, (d - F.fade) / 1.2 - Double(k) * 0.04)))
                let sx = kx + CGFloat(hash3(k, 3, 3) % 10) - 5, sy = by + CGFloat(hash3(k, 4, 4) % 16) + 2
                let ex = x0 + F.duelStand, ey: CGFloat = 12
                p.px(sx + (ex - sx) * u, sy + (ey - sy) * u + CGFloat(sin(Double(u) * .pi)) * 4, 0.8, 0.8, Fz2.goldHi, 0.9 * (1 - u * 0.6))
            }
        }
        if w.duelRare && d >= F.fade && d < F.pulled {                                                             // the legendary greatsword, left in the ground
            let gx = x0 + F.knightStop - 6, a = CGFloat(min(1, (d - F.fade) / 0.8))
            p.c.saveGState(); p.c.setAlpha(a)
            p.px(gx - 1.2, 0, 2.4, 16, 0xE8ECF4); p.px(gx - 1.2, 0, 0.8, 16, 0xFFFFFF); p.px(gx - 3.5, 16, 7, 1.2, Fz2.gold)
            p.px(gx - 0.6, 17.2, 1.2, 3.5, 0x5A3A24); p.px(gx - 1, 20.7, 2, 1, Fz2.gold)
            p.px(gx - 5, -1, 10, 24, Fz2.goldHi, 0.12 + 0.06 * CGFloat(sin(t * 2))); p.c.restoreGState()
        }
    }

    /// The open field: two stretches of fallen wall and a broken column in the grass.
    private static func fieldRuins(_ p: Pen, _ x0: CGFloat) {
        put(p, pixelArt("fk.walls", 240, 10) { x, y in
            let yu = 9 - y, fx = Double(x)
            func wall(_ a: Double, _ b: Double, _ h: Double) -> Bool { fx >= a && fx <= b && Double(yu) <= h - abs(sin(fx * 0.7)) * 2 - (fx - a < 3 ? 3 - (fx - a) : 0) }
            if wall(20, 52, 9) || wall(170, 196, 7) {
                if yu % 3 == 0 { return Fz2.stoneLo }
                if (x + (yu / 3) * 4) % 8 == 0 { return Fz2.stoneLo }
                return hash3(x, yu, 2) % 8 == 0 ? Fz2.moss : Fz2.stone
            }
            if x >= 110 && x <= 114 && yu <= 8 - (x == 114 ? 2 : 0) { return x == 110 ? Fz2.stoneHi : x % 2 == 0 ? Fz2.stoneLo : Fz2.stone }   // a broken column
            if x >= 116 && x <= 125 && yu <= 1 { return (x % 3 == 0) ? Fz2.stoneLo : Fz2.stone }                   // its fallen drum
            return nil
        }, x0 + 680)
    }

    /// A dead tree, bare and crooked, where the raven sits.
    private static func deadTree(_ p: Pen, _ x: CGFloat) {
        put(p, pixelArt("fk.deadtree", 30, 26) { xx, y in
            let yu = 25 - y, fx = Double(xx)
            let trunk = 14 + sin(Double(yu) * 0.3) * 1.5
            if abs(fx - trunk) <= (yu < 3 ? 2.2 : 1.2) && yu <= 18 { return fx < trunk ? 0x5A4A3A : 0x3A2E24 }
            for (sx, sy, dx, len) in [(14.0, 18.0, -1.0, 10.0), (15, 15, 1, 11), (13, 11, -1, 8), (16, 20, 1, 6)] as [(Double, Double, Double, Double)] {
                let k = (fx - sx) * dx
                if k >= 0 && k <= len && abs(Double(yu) - (sy + k * 0.55)) < 0.7 { return 0x3A2E24 }
            }
            return nil
        }, x - 15)
    }

    /// The bird's role here: a raven (the zone's crow, a touch bigger in spirit).
    static func raven(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) { crow(p, x, y, flying: flying, up: up) }

    /// Weather: gold leaves blown off the far tree, and embers.
    static func fallenMotes(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<12 {
            let u = (t * 0.03 + Double(i) * 0.131).truncatingRemainder(dividingBy: 1)
            let x = b.minX + CGFloat(i) * 85 + CGFloat(u) * 60 + CGFloat(sin(t * 0.8 + Double(i))) * 5, y = 28 - CGFloat(u) * 28
            p.px(x, y, sin(t * 3 + Double(i)) > 0 ? 1 : 0.5, 0.7, i % 3 == 0 ? 0xFF9A4A : Fz2.gold, 0.8)
        }
    }
}
