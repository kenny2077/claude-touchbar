import CoreGraphics
import Foundation

// MARK: Samurai kingdom, in big pixels (one texel = 1 pt) with selective outlines: an original mountain castle of
// Japan's warring-states age, in autumn. The sky follows the real hour (a sea of cloud in the valley at dawn, a
// clear day, a red dusk, a moonlit night); layered blue ranges and a far snow-capped peak behind. Now and then a gust
// of wind bends the pampas grass and sends the maple leaves streaming the same way. From the left: a bamboo grove to
// hide in, the castle keep on its stone base, the sword hall (home), a practice yard with straw targets and a
// hanging log on a frame, stone lanterns and three little stone figures in red bibs, a hot spring steaming among
// rocks, a field of pampas grass under red maples, and at the end a red gate on the cliff's edge above a sea of cloud.
// No words: the hall's board is blank.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Samurai {
    static let strawX: CGFloat = 395, logX: CGFloat = 462, lanternA: CGFloat = 500, jizoX: CGFloat = 527, lanternB: CGFloat = 556
    static let onsenX: CGFloat = 605, maples: [CGFloat] = [690, 782], gateX: CGFloat = 905, zenX: CGFloat = 932, edgeX: CGFloat = 984
    // the cut
    static let draw = 1.2, drawn = 1.35, sheathe = 2.4, click = 3.4, regrow = 3.6, cutFor = 5.0
    // the parry
    static let hits = [1.0, 2.6, 4.2, 5.8], period = 1.6, freeze = 0.35, parryFor = 7.0, perfectFor = 9.4
    static let onsenFor = 9.0
    /// The wind: 0 still ... 1 a full gust, now and then.
    static func gust(_ clock: Double) -> CGFloat {
        let ph = clock.truncatingRemainder(dividingBy: 45)
        return ph < 7 ? CGFloat(sin(ph / 7 * .pi)) : 0
    }
    /// The hanging log's angle (radians, 0 hanging straight, negative swung toward Claude) parryT seconds in.
    static func logAngle(_ t: Double?, perfect: Bool, clock: Double) -> CGFloat {
        guard var e = t else { return CGFloat(sin(clock * 0.7)) * 0.06 }
        let last = hits[3]
        if perfect && e >= last && e < last + freeze { return -0.8 }                                   // the moment held
        if perfect && e >= last + freeze { e -= freeze }
        let amp = 0.8 * min(1, e / 0.8) * (e > last + 0.4 ? max(0.15, 1 - (e - last - 0.4) / 2) : 1)
        return CGFloat(-amp * cos(2 * .pi * (e - hits[0]) / period))
    }
}

private enum Sz {
    static let plaster: UInt32 = 0xE8E4DA, plasterLo: UInt32 = 0xC8C4BA, tile: UInt32 = 0x3A4048, tileHi: UInt32 = 0x5A626C, tileLo: UInt32 = 0x262A30
    static let stone: UInt32 = 0x8A8880, stoneHi: UInt32 = 0xAAA89E, stoneLo: UInt32 = 0x64625C, wood: UInt32 = 0x5A3A24, woodHi: UInt32 = 0x8A6A44
    static let shoji: UInt32 = 0xE8E0C8, straw: UInt32 = 0xC8B070, strawLo: UInt32 = 0x9A8450, red: UInt32 = 0xC8302A, maple: UInt32 = 0xD8442A
}

extension Scenery {
    // MARK: The world

    static func samurai(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, g = Samurai.gust(Pirate.clock)
        samuraiSky(p, x0, light, t)
        put(p, sprite("sk.ground", 1004, 2) { q in
            for i in 0..<1004 {
                let path = i >= 340 && i <= 580
                q.px(CGFloat(i), 0, 1, 1.5, path ? (hash3(i, 1, 3) % 4 == 0 ? 0x8A8070 : 0x9A9080) : (hash3(i, 2, 3) % 5 == 0 ? 0x5A5A30 : 0x6A6A3A))
                q.px(CGFloat(i), 1.2, 1, 0.3, path ? 0xB0A894 : 0x8A8A4A)
            }
        }, x0, -1.5)
        themedHide(p, x0 + X[.hedge]!, w, t)
        castleKeep(p, x0 + X[.tree]!, w, t)
        swordHall(p, x0 + X[.cottage]! - 32, w, t)
        strawTargets(p, x0 + Samurai.strawX, w, t)
        logFrame(p, x0 + Samurai.logX, w, t)
        stoneLantern2(p, x0 + Samurai.lanternA, light); stoneLantern2(p, x0 + Samurai.lanternB, light)
        jizo(p, x0 + Samurai.jizoX)
        hotSpring(p, x0 + Samurai.onsenX, w, t)
        pampas(p, x0, t, g)
        for (k, mx) in Samurai.maples.enumerated() { mapleTree(p, x0 + mx, k, t, g) }
        cliffGate(p, x0, t)
        if let a = w.ropeTo {                                                                                      // the grappling rope
            let hy = CGFloat(w.grappleY ?? 0) + 10 * (1 - 0.5 * CGFloat(w.grappleK)), hx = x0 + w.claudeX
            let ax = x0 + a.x, ay = a.y
            for k in 0...24 { let u = CGFloat(k) / 24; p.px((hx + (ax - hx) * u).rounded(), hy + (ay - hy) * u + CGFloat(sin(Double(u) * .pi)) * -0.8, 0.6, 0.6, 0x3A3028) }
            p.px(ax - 1, ay - 0.5, 2, 1, 0x8A8E96); p.px(ax - 1.5, ay, 0.6, 1, 0x8A8E96); p.px(ax + 1, ay, 0.6, 1, 0x8A8E96)   // the hook
        }
        if w.perfectParry, let e = w.parryT, e >= Samurai.hits[3] {                                             // a ring, then a storm of red leaves
            let u = CGFloat(min(1, (e - Samurai.hits[3]) / 0.6)), cx = x0 + Samurai.logX - 10
            if u < 1 { p.c.setStrokeColor(rgb(0xFFF4D8).copy(alpha: 0.8 * (1 - u))!); p.c.setLineWidth(0.6); p.c.strokeEllipse(in: CGRect(x: cx - 3 - u * 16, y: p.groundY - 15 - u * 10, width: 6 + u * 32, height: 6 + u * 20)) }
            let s = e - Samurai.hits[3] - 0.2
            if s > 0 && s < 3.4 {
                for k in 0..<46 {
                    let start = Double(k % 9) * 0.3, v = (s - start) / 2.6
                    guard v > 0 && v < 1 else { continue }
                    let lx = x0 + 1004 - CGFloat(v) * (700 + CGFloat(hash3(k, 2, 2) % 300)) - CGFloat(hash3(k, 7, 7) % 80)
                    let ly = 28 - CGFloat(v) * CGFloat(14 + hash3(k, 3, 3) % 14) + CGFloat(sin(v * 9 + Double(k))) * 2
                    p.px(lx, ly, sin(s * 6 + Double(k)) > 0 ? 1.2 : 0.6, 0.9, [Sz.maple, 0xE8742A, 0xB8302A][k % 3], 0.95 * CGFloat(min(1, (1 - v) * 4)))
                }
            }
        }
        if light == .night { p.px(x0, -2, 1004, 32, 0x0A1028, 0.3) }
        if light == .dusk { p.px(x0, -2, 1004, 32, 0xF07A4A, 0.05) }
    }

    private static func sk(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// The sky for the hour; a far snow-capped peak; two blue ranges with pines along their ridges; a sea of cloud in
    /// the valley (thick at dawn); the moon at night.
    private static func samuraiSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let sky: (UInt32, UInt32), hills: [UInt32], cloud: UInt32
        switch light {
        case .dawn: sky = (0x7A8AA8, 0xF2D0B0); hills = [0x9AA0B8, 0x6A7290]; cloud = 0xF4E8DC
        case .day: sky = (0x6AA0D0, 0xD8E8F0); hills = [0x8AA4C0, 0x5A7898]; cloud = 0xF2F4F4
        case .dusk: sky = (0x3A2A4A, 0xF0905A); hills = [0x7A5A70, 0x4A3A54]; cloud = 0xF2B898
        case .night: sky = (0x0A1028, 0x1E2A48); hills = [0x2A3454, 0x1A2238]; cloud = 0x3A4460
        }
        put(p, sprite("sk.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, sk(sky.1, sky.0, CGFloat(y) / 31)) }
            for x in 0..<1004 {                                                                                   // the far peak, its snow
                let d = abs(Double(x) - 640), h = 22 - d * 0.24
                if h > 3 { for y in 0..<Int(h) { q.px(CGFloat(x), CGFloat(y), 1, 1, Double(y) > h - 5 + sin(Double(x) * 0.7) ? sk(0xF4F6F8, sky.0, 0.25) : sk(hills[0], sky.1, 0.45)) } }
            }
            for (layer, base) in [(0, 9.0), (1, 5.0)] {
                for x in 0..<1004 {
                    let fx = Double(x), s = Double(layer) * 2.3
                    let h = base + sin(fx * 0.017 + s) * 3.5 + sin(fx * 0.05 + s * 2) * 1.5 + abs(sin(fx * 0.11 + s)) * 1.2
                    let pine = hash3(x / 2, layer, 5) % 5 == 0 ? 1.0 : 0
                    q.px(CGFloat(x), 0, 1, CGFloat(h + pine), hills[layer])
                }
            }
        }, x0, 0)
        let thick: CGFloat = light == .dawn ? 1 : 0.5
        for k in 0..<5 {                                                                                         // the sea of cloud, drifting
            let cx = x0 + CGFloat((t * 0.8 + Double(k) * 230).truncatingRemainder(dividingBy: 1150)) - 80
            p.c.setFillColor(rgb(cloud).copy(alpha: 0.55 * thick)!)
            p.c.fillEllipse(in: CGRect(x: cx, y: p.groundY - 7, width: 120, height: 5)); p.c.fillEllipse(in: CGRect(x: cx + 30, y: p.groundY - 9, width: 60, height: 4))
        }
        if light == .night {
            p.c.setFillColor(rgb(0xF4ECD0).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: x0 + 214, y: p.groundY - 30, width: 16, height: 16))
            p.c.setFillColor(rgb(0xF4ECD0)); p.c.fillEllipse(in: CGRect(x: x0 + 218, y: p.groundY - 26, width: 8, height: 8))
            for (k, sx) in [80.0, 330, 470, 560, 720, 850, 960].enumerated() { p.px(x0 + CGFloat(sx), 21 + CGFloat(k % 3) * 2, 0.5, 0.5, 0xE8ECF4, 0.7) }
        }
    }

    /// The hiding spot: a bamboo grove, green stalks with nodes, leaves in sprays, swaying a little in the wind.
    static func bamboo(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge), g = Samurai.gust(Pirate.clock)
        for (k, (ox, h)) in [(-13.0, 26.0), (-10.5, 29), (-8, 24), (-5.5, 28), (-3, 29), (-0.5, 25), (2, 29), (4.5, 27), (7, 29), (9.5, 24), (12, 27), (14, 22)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat)]> {
            let sway = (CGFloat(sin(t * 0.8 + Double(k))) * 0.5 + g * 1.5)
            for y in stride(from: 0.0, to: Double(h), by: 1) {
                let lean = sway * CGFloat(y / Double(h)) * CGFloat(y / Double(h))
                let node = Int(y) % 6 == 5
                p.px(cx + ox + dx + lean, CGFloat(y), 1.6, 1, node ? 0x4A6A2A : (k % 2 == 0 ? 0x6A9A3A : 0x5A8A34))
                if !node { p.px(cx + ox + dx + lean, CGFloat(y), 0.5, 1, 0x8ABA5A) }
            }
            for j in 0..<3 {                                                                                     // sprays of leaves
                let ly = h - 3 - CGFloat(j) * 5, lx = cx + ox + dx + sway * (ly / h) * (ly / h)
                let side: CGFloat = (k + j) % 2 == 0 ? 1 : -1
                for n in 0..<3 { p.px(lx + side * (1.5 + CGFloat(n) * 1.3), ly - CGFloat(n) * 0.6 + g * side * 0.3, 1.6, 0.6, n == 0 ? 0x5A8A34 : 0x4A7A2A) }
            }
        }
        if w.inside == .hedge { face(p, cx - 4 + dx, 13, w: 7, h: 3) }
    }

    /// The tall thing: the castle keep on a curved stone base: white plaster walls with black boards below, small
    /// windows, three tiers of dark tiled roofs upturned at the eaves, a gable on the middle roof, gilded fish on the
    /// ridge. Claude's face shows at the top window.
    private static func castleKeep(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        put(p, pixelArt("sk.keep", 40, 27) { xx, y in
            let yu = 26 - y, fx = Double(xx), d = abs(fx - 19.5)
            if yu <= 6 {                                                                                          // the stone base, curving in
                let half = 19.5 - pow(Double(yu) / 6, 2) * 3.5
                guard d <= half else { return nil }
                if (yu + (xx / 4) % 2) % 2 == 0 && xx % 4 == 0 || yu % 2 == 0 && (xx + yu) % 7 == 0 { return Sz.stoneLo }
                return xx < 6 ? Sz.stoneHi : Sz.stone
            }
            func walls(_ y0: Int, _ y1: Int, _ half: Double, _ windows: [Double]) -> UInt32? {
                guard yu >= y0 && yu <= y1 && d <= half else { return nil }
                if yu == y0 { return 0x2A2A30 }                                                                  // black boards below
                for wx in windows where abs(fx - 19.5 - wx) <= 1 && yu >= y0 + 1 && yu <= y1 - 1 { return 0x2A2A30 }
                return fx > 19.5 + half - 2 ? Sz.plasterLo : Sz.plaster
            }
            func roof(_ yr: Int, _ half: Double) -> UInt32? {
                if yu == yr && d <= half - 1 { return Sz.tileLo }                                                // the eave's underside
                if yu == yr + 1 && d <= half { return xx % 2 == 0 ? Sz.tileHi : Sz.tile }
                if yu == yr + 2 && d > half - 1.5 && d <= half + 0.5 { return Sz.tile }                           // upturned tips
                return nil
            }
            if let c = walls(7, 11, 13.5, [-8, 0, 8]) { return c }
            if let c = roof(12, 17.5) { return c }
            if let c = walls(14, 17, 10.5, [-5, 5]) { return c }
            if yu >= 20 && yu <= 21 && d <= 4 - Double(yu - 20) * 2 { return Sz.tile }                          // the gable
            if let c = roof(18, 14) { return c }
            if let c = walls(20, 22, 7.5, [0]) { return c }
            if yu >= 23 && yu <= 25 && d <= 11 - Double(yu - 23) * 2.5 { return yu == 25 ? Sz.tileLo : (xx % 2 == 0 ? Sz.tileHi : Sz.tile) }   // the top roof
            if yu == 26 && (xx == 14 || xx == 25) { return 0xD8B04A }                                            // gilded fish
            return nil
        }, x - 20)
        if w.inside == .tree && w.peek { face(p, x - 4, 19.8, w: 8, h: 2.8) }
    }

    /// Home: the sword hall: a timber hall on a raised floor with a veranda, posts and paper screens, a bamboo blind,
    /// a blank wooden board by the door, a hip-and-gable roof of dark tiles with end tiles on the ridge.
    private static func swordHall(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage), bx = hx + hd
        put(p, pixelArt("sk.hall", 64, 18) { x, y in
            let yu = 17 - y, fx = Double(x)
            if yu <= 2 {                                                                                          // footings, the veranda
                if yu == 2 { return x % 8 == 0 ? Sz.wood : Sz.woodHi }
                return x % 10 == 2 ? 0x5A5A58 : nil
            }
            if yu >= 11 {                                                                                         // the roof
                if yu == 11 { return x <= 63 ? Sz.tileLo : nil }
                if yu == 12 && (x <= 1 || x >= 62) { return Sz.tile }
                let inset = Double(yu - 12) * 3 + 2
                if yu == 17 { return fx >= 12 && fx <= 51 ? (x == 12 || x == 51 ? 0x1A1E22 : Sz.tileLo) : nil }  // the ridge, its end tiles
                guard fx >= inset && fx <= 63 - inset else { return nil }
                return x % 2 == 0 ? Sz.tile : (x < 20 ? Sz.tileHi : Sz.tileLo)
            }
            guard x >= 3 && x <= 60 else { return nil }
            if x % 10 == 3 { return Sz.wood }                                                                     // posts
            if x >= 12 && x <= 22 && yu <= 9 { return w.doorOpen ? nil : ((x - 12) % 3 == 0 || yu % 3 == 0 ? 0xB8A888 : Sz.shoji) }   // the sliding door
            if x >= 40 && x <= 55 && yu >= 4 && yu <= 9 { return yu % 2 == 0 ? 0x8A7A4A : 0xA8905A }           // a bamboo blind
            if yu == 10 { return Sz.wood }
            return (x % 3 == 0 || yu % 3 == 0) ? 0xB8A888 : Sz.shoji                                             // paper screens
        }, bx)
        if w.doorOpen { p.px(bx + 12, 3, 11, 7, 0x1A140E) }
        p.px(bx + 24, 6, 3, 4.5, 0x8A6A44); p.px(bx + 24, 10.5, 3, 0.4, Sz.wood)                                  // a blank board
        homeState(p, hx, w, t, windows: [29, 43], wy: 3, chimney: (32, 17))
    }

    /// The practice yard's straw targets: rolled straw on wooden stands, bound in two places. When Claude cuts, the
    /// top of the first slides away and drops; a fresh one is soon in its place.
    private static func strawTargets(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let e = w.cutT ?? -1
        for (k, tx) in [x, x + 16].enumerated() {
            p.px(tx - 0.5, 0, 1, 3, Sz.wood); p.px(tx - 2.5, 0, 5, 0.6, Sz.wood)
            let cut = k == 0 && e >= Samurai.drawn && e < Samurai.regrow + 0.9
            let topA: CGFloat = k == 0 && e >= Samurai.regrow ? CGFloat(min(1, (e - Samurai.regrow) / 0.9)) : 1
            p.px(tx - 1.5, 3, 3, 5.5, Sz.straw); p.px(tx - 1.5, 3, 1, 5.5, 0xE0CC90); p.px(tx - 1.5, 5, 3, 0.5, Sz.strawLo)
            if !cut { p.c.saveGState(); p.c.setAlpha(topA); p.px(tx - 1.5, 8.5, 3, 4, Sz.straw); p.px(tx - 1.5, 8.5, 1, 4, 0xE0CC90); p.px(tx - 1.5, 10.5, 3, 0.5, Sz.strawLo); p.c.restoreGState() }
            if cut {                                                                                             // the cut top slides off and falls
                let u = CGFloat(min(1, (e - Samurai.drawn) / 1.0)), fall = u * u
                p.c.saveGState(); p.c.translateBy(x: tx + 2 * u + 3 * fall, y: p.groundY - 8.5 + 8.5 * fall); p.c.rotate(by: 1.4 * fall)
                p.c.setFillColor(rgb(Sz.straw)); p.c.fill(CGRect(x: -1.5, y: -4, width: 3, height: 4)); p.c.setFillColor(rgb(Sz.strawLo)); p.c.fill(CGRect(x: -1.5, y: -2, width: 3, height: 0.5))
                p.c.restoreGState()
                p.px(tx - 1.6, 8.3, 3.2, 0.4, 0xF0E0A8)                                                         // a clean cut
            }
        }
        if e >= Samurai.draw && e < Samurai.draw + 0.3 {                                                         // the flash of the stroke, a thin arc
            let u = CGFloat((e - Samurai.draw) / 0.3)
            p.c.setStrokeColor(rgb(0xF4F6F8).copy(alpha: 0.85 * (1 - u))!); p.c.setLineWidth(0.6)
            p.c.addArc(center: CGPoint(x: x - 9, y: p.groundY - 9), radius: 9, startAngle: -0.9, endAngle: 0.5 * (0.5 + u), clockwise: false); p.c.strokePath()
        }
    }

    /// The hanging log: two posts and a crossbeam, a rope, a padded log that swings. While Claude practises it swings
    /// in again and again and Claude turns it aside, sparks at each parry.
    private static func logFrame(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 9, 0, 1.6, 26, Sz.wood); p.px(x + 8, 0, 1.6, 26, Sz.wood); p.px(x - 10, 26, 21, 1.6, Sz.woodHi); p.px(x - 10, 27.3, 21, 0.4, Sz.wood)
        let a = Samurai.logAngle(w.parryT, perfect: w.perfectParry, clock: Pirate.clock)
        p.c.saveGState(); p.c.translateBy(x: x, y: p.groundY - 26); p.c.rotate(by: -a)
        p.c.setFillColor(rgb(0x6A5A3A)); p.c.fill(CGRect(x: -0.25, y: 0, width: 0.5, height: 8))                // the rope
        p.c.setFillColor(rgb(0x7A5A36)); p.c.fill(CGRect(x: -2, y: 8, width: 4, height: 9))                      // the log
        p.c.setFillColor(rgb(0x9A7A4A)); p.c.fill(CGRect(x: -2, y: 8, width: 1.2, height: 9))
        p.c.setFillColor(rgb(Sz.straw)); p.c.fill(CGRect(x: -2.3, y: 11, width: 4.6, height: 3.5))               // its padding
        p.c.setFillColor(rgb(Sz.strawLo)); p.c.fill(CGRect(x: -2.3, y: 12.5, width: 4.6, height: 0.5))
        p.c.restoreGState()
        guard let e = w.parryT else { return }
        for h in Samurai.hits where e > h && e < h + 0.25 {                                                      // sparks
            let u = CGFloat((e - h) / 0.25), sx = x - 11, sy: CGFloat = 13
            for k in 0..<6 { let ang = Double(k) / 6 * 2 * .pi + h; p.px(sx + CGFloat(cos(ang)) * (1 + u * 4), sy + CGFloat(sin(ang)) * (1 + u * 3), 0.7, 0.7, k % 2 == 0 ? 0xFFF4C0 : 0xF2C14E, 1 - u) }
        }
    }

    /// A tall stone lantern: a footed post, a light box with a window (lit after dark), a curled cap.
    private static func stoneLantern2(_ p: Pen, _ x: CGFloat, _ light: Pirate.Light) {
        put(p, pixelArt("sk.lantern", 9, 14) { xx, y in
            let yu = 13 - y, d = abs(Double(xx) - 4)
            if yu <= 1 { return d <= 3.5 ? Sz.stone : nil }
            if yu <= 6 { return d <= 1 ? (xx == 3 ? Sz.stoneHi : Sz.stone) : nil }
            if yu == 7 { return d <= 3 ? Sz.stone : nil }
            if yu <= 9 { return d <= 1 ? nil : d <= 2.5 ? Sz.stone : nil }
            if yu == 10 { return d <= 4.5 ? Sz.stoneLo : nil }
            if yu == 11 { return d <= 3 ? Sz.stone : nil }
            return d <= 0.5 ? Sz.stoneHi : nil
        }, x - 4.5)
        let lit = light == .night || light == .dusk
        p.px(x - 1, 4, 2, 2, lit ? 0xF2C878 : 0x2A2420)
        if lit { p.c.setFillColor(rgb(0xF2C878).copy(alpha: 0.14)!); p.c.fillEllipse(in: CGRect(x: x - 6, y: p.groundY - 10, width: 12, height: 10)) }
    }

    /// Three little stone figures by the path, round-headed, in red cloth bibs, a tiny cap on the middle one.
    private static func jizo(_ p: Pen, _ x: CGFloat) {
        for (k, ox) in [-5.0, 0, 5].enumerated() as EnumeratedSequence<[CGFloat]> {
            let fx = x + ox, h: CGFloat = k == 1 ? 5.5 : 4.5
            p.px(fx - 1.5, 0, 3, h - 1.5, Sz.stone); p.px(fx - 1.5, 0, 1, h - 1.5, Sz.stoneHi)
            p.c.setFillColor(rgb(Sz.stone)); p.c.fillEllipse(in: CGRect(x: fx - 1.4, y: p.groundY - h - 0.6, width: 2.8, height: 2.8))
            p.px(fx - 1.6, h - 3, 3.2, 1.4, Sz.red); p.px(fx - 0.6, h - 3.8, 1.2, 0.8, Sz.red)                      // a bib
            p.px(fx - 0.6, h - 0.6, 0.4, 0.3, Sz.stoneLo); p.px(fx + 0.3, h - 0.6, 0.4, 0.3, Sz.stoneLo)         // closed eyes
            if k == 1 { p.px(fx - 1.2, h + 1.6, 2.4, 0.7, Sz.red) }
        }
    }

    /// A hot spring: a pool of milky green water ringed with rocks at the back and sides, steam always rising, a small
    /// wooden bucket by it. While Claude soaks, rings spread round Claude.
    private static func hotSpring(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.c.setFillColor(rgb(0x8AC8B8)); p.c.fillEllipse(in: CGRect(x: x - 20, y: p.groundY - 1.2, width: 40, height: 2.4))
        p.c.setFillColor(rgb(0xB8E0D4)); p.c.fillEllipse(in: CGRect(x: x - 16, y: p.groundY - 1.1, width: 26, height: 1))
        for (k, (rx, rh, rw)) in [(-22.0, 3.5, 6.0), (-16, 4.5, 7), (-8, 3, 6), (0, 4, 7), (8, 3.5, 6), (15, 5, 7), (21, 3, 5)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat, CGFloat)]> {
            p.c.setFillColor(rgb(k % 2 == 0 ? Sz.stone : 0x7A7870)); p.c.fillEllipse(in: CGRect(x: x + rx - rw / 2, y: p.groundY - rh - 0.5, width: rw, height: rh + 1))
            p.px(x + rx - rw / 4, rh - 1, rw / 3, 0.6, Sz.stoneHi)
        }
        p.px(x + 24, 0, 3.5, 3, 0x9A7A4A); p.px(x + 24, 2.5, 3.5, 0.5, 0x5A3A24); p.px(x + 24, 1, 3.5, 0.4, 0x5A3A24)   // a bucket
        for j in 0..<6 {                                                                                         // steam
            let u = CGFloat((t * 0.18 + Double(j) / 6).truncatingRemainder(dividingBy: 1))
            p.px(x - 14 + CGFloat(j) * 5 + CGFloat(sin(Double(u) * 4 + Double(j))) * 2, 1 + u * 14, 4 + u * 3, 2, 0xF4F6F6, 0.35 * (1 - u))
        }
        if let e = w.onsenT, e > 0.8 {
            for k in 0..<2 {
                let u = CGFloat(((e - 0.8) * 0.5 + Double(k) * 0.5).truncatingRemainder(dividingBy: 1))
                p.c.setStrokeColor(rgb(0xE8F4F0).copy(alpha: 0.6 * (1 - u))!); p.c.setLineWidth(0.4)
                p.c.strokeEllipse(in: CGRect(x: x - 9 - u * 8, y: p.groundY - 0.6 - u * 0.5, width: 18 + u * 16, height: 1.2 + u))
            }
        }
    }

    /// A field of pampas grass: thin stems with silver plumes, swaying, bending hard in a gust.
    private static func pampas(_ p: Pen, _ x0: CGFloat, _ t: Double, _ g: CGFloat) {
        for k in 0..<70 {
            let sx = x0 + 640 + CGFloat(hash3(k, 9, 9) % 160), h = 5 + CGFloat(hash3(k, 4, 9) % 6)
            let bend = CGFloat(sin(t * 1.1 + Double(k) * 0.7)) * 0.6 - g * 3
            for s in 0..<Int(h) { let u = CGFloat(s) / h; p.px((sx + bend * u * u).rounded(), CGFloat(s), 0.5, 1, 0x8A8A5A) }
            p.px(sx + bend - 0.5, h - 0.5, 1.5, 2.5, k % 3 == 0 ? 0xF0E8D8 : 0xD8D0C0, 0.9)
            p.px(sx + bend * 1.2 - 1 - g * 1.5, h + 0.5, 1.5, 1, 0xF0E8D8, 0.6)
        }
    }

    /// A maple in autumn: a dark trunk, a broad crown of red and orange, a few leaves falling and blown in the wind.
    private static func mapleTree(_ p: Pen, _ x: CGFloat, _ k: Int, _ t: Double, _ g: CGFloat) {
        put(p, pixelArt("sk.maple\(k)", 28, 22) { xx, y in
            let yu = 21 - y, fx = Double(xx)
            let trunk = 14 + sin(Double(yu) * 0.35 + Double(k)) * 1.2
            for (cx, cy, rx, ry) in [(9.0, 7.0, 8.0, 5.0), (19, 6, 8, 5), (14, 3.5, 9, 4), (14, 9.5, 12, 4)] as [(Double, Double, Double, Double)] {
                let u = (fx + 0.5 - cx) / rx, v = (Double(y) + 0.5 - cy) / ry
                if u * u + v * v <= 1 {
                    let n = hash3(xx / 2, y / 2, 21 + k) % 6
                    return v < -0.4 ? (n == 0 ? 0xF2A04A : 0xE8742A) : v > 0.5 ? 0x9A2A1E : (n == 0 ? 0xE8742A : Sz.maple)
                }
            }
            if abs(fx - trunk) <= (yu < 3 ? 1.6 : 1) && yu <= 12 { return fx < trunk ? 0x5A3A2A : 0x3A2418 }
            if yu >= 9 && yu <= 10 && abs(fx - trunk - 3) < 3 { return 0x3A2418 }
            return nil
        }, x - 14)
        for j in 0..<4 {                                                                                         // leaves falling
            let u = CGFloat((t * 0.12 + Double(j) / 4 + Double(k) * 0.3).truncatingRemainder(dividingBy: 1))
            p.px(x - 8 + CGFloat(j) * 5 + u * (4 - g * 30) + CGFloat(sin(Double(u) * 8 + Double(j))) * 1.5, 14 - u * 14, sin(t * 3 + Double(j)) > 0 ? 1 : 0.5, 0.8, j % 2 == 0 ? Sz.maple : 0xE8742A, 0.9)
        }
    }

    /// The cliff's end: a red gate on the edge, a flat rock beside it, a pine leaning out over the drop, and beyond
    /// it the sea of cloud.
    private static func cliffGate(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        let gx = x0 + Samurai.gateX
        p.px(gx - 8, 0, 1.6, 15, Sz.red); p.px(gx + 6.4, 0, 1.6, 15, Sz.red); p.px(gx - 8, 0, 0.5, 15, 0xE85A4A)  // the gate's pillars
        p.px(gx - 9.5, 11.5, 19, 1.2, Sz.red)                                                                      // its tie beam
        p.px(gx - 11, 15, 22, 1.4, Sz.red); p.px(gx - 12, 16.4, 24, 1.2, 0x2A2020)                               // its top beams
        p.px(gx - 12.5, 16.9, 1, 0.8, 0x2A2020); p.px(gx + 11.5, 16.9, 1, 0.8, 0x2A2020)
        p.px(gx - 0.6, 12.7, 1.2, 2.3, Sz.red)
        p.px(gx - 9, 0, 3, 0.6, 0x2A2020); p.px(gx + 5.6, 0, 3, 0.6, 0x2A2020)
        put(p, pixelArt("sk.rock", 12, 3) { xx, y in y == 0 ? (xx >= 1 && xx <= 10 ? Sz.stoneHi : nil) : Sz.stone }, x0 + Samurai.zenX - 6)
        let ex = x0 + Samurai.edgeX
        put(p, pixelArt("sk.edge", 24, 8) { xx, y in                                                              // the cliff's lip
            let yu = 7 - y, top = 7 - Double(xx) * 0.35 - (xx > 14 ? Double(xx - 14) * 0.6 : 0)
            guard Double(yu) <= top else { return nil }
            return yu == Int(top) ? 0x6A6A3A : (xx + yu) % 4 == 0 ? Sz.stoneLo : Sz.stone
        }, ex - 12, -2)
        p.px(ex + 6, -2, 30, 4, 0xF2F4F4, 0.9)                                                                     // the sea of cloud beyond
        for k in 0..<3 { p.c.setFillColor(rgb(0xF2F4F4).copy(alpha: 0.85)!); p.c.fillEllipse(in: CGRect(x: ex + 4 + CGFloat(k) * 6 + CGFloat(sin(t * 0.3 + Double(k))), y: p.groundY - 3, width: 10, height: 5)) }
        put(p, pixelArt("sk.pine", 22, 16) { xx, y in                                                             // a pine leaning out
            let yu = 15 - y, fx = Double(xx)
            for (cx, cy, rx, ry) in [(13.0, 4.0, 7.0, 2.2), (17, 8, 5, 1.8), (9, 8.5, 5, 1.8)] as [(Double, Double, Double, Double)] {
                let u = (fx + 0.5 - cx) / rx, v = (Double(y) + 0.5 - cy) / ry
                if u * u + v * v <= 1 { return v < -0.3 ? 0x4A6A44 : 0x2E4A34 }
            }
            let tx = 4 + Double(yu) * 0.55
            if abs(fx - tx) <= 0.9 && yu <= 12 { return 0x4A3424 }
            return nil
        }, ex - 22)
    }

    /// The friend here: a little shiba: russet with a cream face and belly, pricked ears, a tail curled over its back.
    static func shiba(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let fur: UInt32 = 0xD8863A, cream: UInt32 = 0xF2E6D0, dark: UInt32 = 0x8A4A1E
        if sleeping {
            p.px(x - 5, 0, 10, 3.2, fur); p.px(x - 4, 0, 8, 1, cream); p.px(x + 3, 0.5, 3.5, 2.6, fur); p.px(x + 5, 0.6, 1.5, 1.2, cream)
            p.px(x + 3.5, 3, 1, 1, dark); p.px(x + 5.4, 3, 1, 1, dark); p.px(x - 6, 1.2, 2.5, 2, fur); p.px(x - 6, 2.4, 1.5, 0.8, cream)
            return
        }
        for (i, lx) in [x - 4, x - 2.5, x + 2, x + 3.5].enumerated() { p.px(lx - 0.5, moving && (i % 2 == 0) == step ? 0.5 : 0, 1, 2.5, i % 2 == 0 ? fur : shade(fur, 0.85)) }
        p.px(x - 5, 2.5, 10, 3.2, fur); p.px(x - 4, 2.5, 8, 0.8, cream)
        let hx = d < 0 ? x - 8.5 : x + 4.5
        p.px(hx, 4.5, 4, 3.2, fur); p.px(d < 0 ? hx - 1.5 : hx + 2.5, 4.6, 3, 1.6, cream); p.px(d < 0 ? hx - 1.7 : hx + 5.2, 5.4, 0.6, 0.6, 0x1A1410)
        p.px(hx + 0.5, 7.7, 1, 1.4, dark); p.px(hx + 2.5, 7.7, 1, 1.4, dark); p.px(hx + (d < 0 ? 1 : 2.4), 6.3, 0.6, 0.6, 0x1A1410)
        let tx = d < 0 ? x + 3.5 : x - 6                                                                          // the curled tail
        p.px(tx, 5.5 + wag * 0.4, 2.5, 2, fur); p.px(tx + (d < 0 ? 0.5 : 0.8), 6.4 + wag * 0.4, 1.2, 0.8, cream)
    }

    /// The bird's role here: a little golden bird that leads the way.
    static func goldenBird(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        p.px(x, y + 1, 3, 1.6, 0xF2C14E); p.px(x + 2.5, y + 1.6, 1.4, 1.3, 0xF2C14E); p.px(x + 3.9, y + 2, 0.6, 0.4, 0x3A2A1A)
        p.px(x + 3, y + 2.2, 0.4, 0.4, 0x1A1410); p.px(x - 1.2, y + 1.4, 1.4, 0.6, 0xC89A2A)
        if flying { p.px(x + 0.3, y + (up ? 2.4 : 0.2), 2.6, 0.8, 0xC89A2A) } else { p.px(x + 0.5, y + 1.3, 2, 0.6, 0xC89A2A); p.px(x + 1, y, 0.4, 1, 0x5A4A2A) }
    }

    /// Weather: maple leaves drifting, streaming sideways in a gust; a few bamboo leaves by the grove.
    static func samuraiLeaves(_ p: Pen, _ b: CGRect, _ t: Double) {
        let g = Samurai.gust(Pirate.clock)
        for i in 0..<12 {
            let u = (t * (0.035 + Double(g) * 0.05) + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            let x = b.minX + CGFloat(i) * 87 + CGFloat(u) * (30 - g * 120) + CGFloat(sin(t * 0.9 + Double(i))) * 4
            let y = 28 - CGFloat(u) * 28 * (1 - g * 0.4)
            p.px(x, y, sin(t * 3 + Double(i)) > 0 ? 1.2 : 0.6, 0.8, i < 2 ? 0x6A9A3A : [Sz.maple, 0xE8742A, 0xB8302A][i % 3], 0.85)
        }
    }
}
