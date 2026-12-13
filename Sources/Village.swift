import CoreGraphics
import Foundation

// MARK: Tea village, in big pixels (one texel = 1 pt) with selective outlines, lit from the upper left. The sky
// follows the season, which follows the hour: a spring morning, a summer noon, an autumn sunset, a winter night.
// Misty mountains and tea terraces far off; young cherry trees and a stone lantern on the left; the big cherry tree;
// the tea house; the koi pond under a vermilion arched bridge; the pavilion in its bamboo grove; the brazier with an
// iron kettle and a low tea table. Petals in spring, dragonflies in summer, falling leaves in autumn, ice in winter.

private enum Vz {
    static let woodHi: UInt32 = 0x8A6440, wood: UInt32 = 0x6A4A32, woodLo: UInt32 = 0x4A3020
    static let paper: UInt32 = 0xEADFC4, paperLo: UInt32 = 0xD2C4A4
    static let tile: UInt32 = 0x3A4050, tileHi: UInt32 = 0x5A6278, tileLo: UInt32 = 0x2A2E3A
    static let red: UInt32 = 0xC8402A, redHi: UInt32 = 0xE8604A, redLo: UInt32 = 0x8A2A1E, gold: UInt32 = 0xE8C25A
    static let stone: UInt32 = 0x8A867E, stoneHi: UInt32 = 0xA8A49C, stoneLo: UInt32 = 0x6A665F
    static let snow: UInt32 = 0xE4EAF0
    /// The bridge's arch: Claude walks up it and down again.
    static let archTop: CGFloat = 5.5, archHalf: CGFloat = 56
    static func canopy(_ s: Season) -> (hi: UInt32, mid: UInt32, lo: UInt32, accent: UInt32) {
        switch s {
        case .spring: return (0xFCE2EC, 0xF4B8CC, 0xDC8CAA, 0xFFF4F8)
        case .summer: return (0x8AC060, 0x5A9A44, 0x356E30, 0xA8D878)
        case .autumn: return (0xF4A848, 0xDC6430, 0xA83A2A, 0xFFD070)
        case .winter: return (0, 0, 0, 0)
        }
    }
}

extension World {
    /// The village bridge's deck height at `x` (0 off the bridge).
    static func archLift(_ x: CGFloat, _ c: CGFloat) -> CGFloat {
        let d = abs(x - c) / Vz.archHalf
        return d >= 1 ? 0 : Vz.archTop * (1 - d * d)
    }
}

extension Scenery {
    // MARK: Shared pieces

    /// A cherry tree in texels: a gnarled trunk splitting into branches, and (but in winter) a cloud of blossom or
    /// leaves made of rounded clusters, lit from the upper left with a few brighter flecks and airy gaps at its edge.
    /// In winter the bare branches carry snow along their tops.
    private static func cherry(_ key: String, _ w: Int, _ h: Int, _ s: Season,
                               limbs: [((Double, Double), (Double, Double), (Double, Double), Double, Double)],
                               clusters: [(Double, Double, Double, Double)]) -> CGImage? {
        let pal = Vz.canopy(s)
        func bark(_ x: Int, _ y: Int) -> Bool {
            limbs.contains { l in nearCurve(x, y, l.0, l.1, l.2) { l.3 + (l.4 - l.3) * $0 } }
        }
        return pixelArt("v.\(key).\(s)", w, h) { x, y in
            if s != .winter {
                var best = 9.0, n = (0.0, 0.0)
                for c in clusters {
                    let nx = (Double(x) + 0.5 - c.0) / c.2, ny = (Double(y) + 0.5 - c.1) / c.3, d = nx * nx + ny * ny
                    if d < best { best = d; n = (nx, ny) }
                }
                if best <= 1 && !(best > 0.75 && hash3(x, y, w) % 3 == 0) {
                    let l = -(n.0 * 0.55 + n.1 * 0.85), r = hash3(x, y, h) % 11
                    if r == 0 { return pal.accent }
                    if r == 1 { return pal.lo }
                    return l > 0.35 ? pal.hi : l < -0.25 ? pal.lo : pal.mid
                }
            }
            if bark(x, y) { return (x + y) % 4 == 0 ? 0x3E2618 : hash3(x, y, 3) % 3 == 0 ? 0x7A5038 : 0x5A3A2A }
            if s == .winter && bark(x, y + 1) && !bark(x, y - 1) && y > 2 { return Vz.snow }                         // snow on top
            return nil
        }
    }

    /// The big cherry tree.
    private static func bigCherry(_ p: Pen, _ tx: CGFloat, _ s: Season, _ dx: CGFloat) {
        let limbs: [((Double, Double), (Double, Double), (Double, Double), Double, Double)] = [
            ((22, 28), (20, 21), (22, 14), 2.4, 1.6),                    // the trunk, with a bend
            ((21, 17), (14, 13), (7, 9), 1.4, 0.6), ((22, 16), (29, 12), (37, 8), 1.3, 0.6),
            ((22, 15), (20, 10), (22, 4), 1.1, 0.5), ((15, 13), (12, 8), (13, 4), 0.7, 0.4),
            ((29, 12), (32, 7), (30, 3), 0.7, 0.4), ((8, 9), (4, 8), (2, 10), 0.5, 0.3), ((36, 8), (40, 7), (42, 9), 0.5, 0.3),
        ]
        let clusters: [(Double, Double, Double, Double)] = [(9, 9, 8, 5), (21, 6, 11, 5.5), (34, 8, 9, 5), (15, 13, 7, 3.2), (29, 12.5, 8, 3.2), (40, 11, 4, 3), (4, 12, 4, 2.6)]
        put(p, cherry("big", 44, 28, s, limbs: limbs, clusters: clusters), tx - 22 + dx)
    }

    /// A young cherry tree, `v` picks one of three shapes; `lift` raises its crown (the hiding grove stands taller).
    private static func youngCherry(_ p: Pen, _ x: CGFloat, _ s: Season, _ v: Int, lift: Int = 0) {
        let lean = Double([-1, 0, 1][v % 3]), h = 16 + lift, d = Double(lift)
        let limbs: [((Double, Double), (Double, Double), (Double, Double), Double, Double)] = [
            ((9, Double(h)), (9 + lean, 11 + d * 0.6), (9, 7), 1.0, 0.7), ((9, 9), (6, 7), (3, 5), 0.5, 0.3), ((9, 8), (12, 6), (15, 5), 0.5, 0.3)]
        let clusters: [(Double, Double, Double, Double)] = [(5, 5, 4.5, 3.2), (10.5, 3.5, 5, 3.2), (14, 6, 3.5, 2.6), (9, 7, 5, 2.4)]
        put(p, cherry("young\(v).\(lift)", 18, h, s, limbs: limbs, clusters: clusters), x - 9)
    }

    /// A stone lantern: base, post, a fire box with a window (lit in the evening and at night), a cap with turned-up
    /// corners, a finial. Moss on it in spring and summer, snow on the cap in winter.
    private static func stoneLantern(_ p: Pen, _ x: CGFloat, _ s: Season, _ t: Double) {
        put(p, pixelArt("v.lantern.\(s)", 9, 14) { x, y in
            let mossy = (s == .spring || s == .summer) && hash3(x, y, 13) % 5 == 0
            func stone(_ edge: Bool = false) -> UInt32 { mossy ? 0x5E7A4A : x <= 2 ? Vz.stoneHi : x >= 6 ? Vz.stoneLo : Vz.stone }
            switch y {
            case 0: return x == 4 ? stone() : nil                                                               // finial
            case 1: return x >= 3 && x <= 5 ? stone() : nil
            case 2: return s == .winter && x >= 1 && x <= 7 ? Vz.snow : (x == 0 || x == 8 || (x >= 2 && x <= 6) ? stone() : nil)
            case 3: return stone()                                                                             // the cap
            case 4, 5, 6: return x >= 2 && x <= 6 ? (x >= 3 && x <= 5 && y <= 5 ? 0x2A2420 : stone()) : nil  // fire box
            case 7: return x >= 1 && x <= 7 ? stone() : nil
            case 8, 9, 10, 11: return x >= 3 && x <= 5 ? stone() : nil                                          // post
            default: return x >= 1 && x <= 7 ? stone() : nil                                                   // base
            }
        }, x - 4.5)
        if s == .autumn || s == .winter {                                                                       // lit
            let f = 0.85 + 0.15 * CGFloat(sin(t * 6) * sin(t * 2.3))
            p.px(x - 1.5, 8, 3, 2, 0xFFD07A, f); p.px(x - 3.5, 7, 7, 4, 0xFFD07A, 0.18 * f)
        }
    }

    /// The hiding spot: three young cherry trees and a stone lantern.
    static func teaGrove(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        youngCherry(p, cx - 12 + dx, w.season, 0, lift: 4); youngCherry(p, cx + 10 + dx, w.season, 2, lift: 3); youngCherry(p, cx - 1 + dx, w.season, 1, lift: 6)
        stoneLantern(p, cx + 22, w.season, t)
    }

    // MARK: The world

    static func village(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, s = w.season
        sky(p, x0, s, t)
        hills(p, x0, s)
        put(p, sprite("v.ground.\(s)", 1004, 1.5) { q in                                                       // grass, leaves or snow
            for i in 0..<1004 {
                let h = hash3(i, 5, 5) % 6
                let c: UInt32
                switch s {
                case .spring: c = h == 0 ? 0x8ABA5A : h == 1 ? 0x5E8A3E : 0x6E9E4A
                case .summer: c = h == 0 ? 0x6EA04A : h == 1 ? 0x3E6E30 : 0x4E8038
                case .autumn: c = h == 0 ? 0xC8783A : h == 1 ? 0x7A7A3A : 0x8A8A44
                case .winter: c = h == 0 ? 0xAAB4C0 : 0xC4CCD6
                }
                q.px(CGFloat(i), 0, 1, 1.5, c)
            }
        }, x0, -1)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        youngCherry(p, x0 + 95, s, 1)
        // Tall: the big cherry tree; petals or leaves drift off it.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        bigCherry(p, tx, s, dx)
        if s == .spring || s == .autumn {
            for k in 0..<8 {
                let u = (t * 0.11 + Double(k) / 8).truncatingRemainder(dividingBy: 1)
                let px = tx - 18 + CGFloat(k * 5) + CGFloat(u) * 70, py = 22 - CGFloat(u) * 22 + CGFloat(sin(u * 12 + Double(k))) * 1.2
                let flip = Int(t * 4 + Double(k)) % 2 == 0
                p.px(px, py, flip ? 1 : 0.5, flip ? 0.5 : 1, s == .spring ? 0xFCE0EA : (k % 2 == 0 ? 0xDC6430 : 0xF4A848), 0.9)
            }
        }
        if s == .spring, let n = w.nest { nest(p, tx - 17, n, t) }
        if w.inside == .tree && w.peek { face(p, tx - 5 + dx, 16) }
        teaHouse(p, x0 + X[.cottage]!, w, t)
        pond(p, x0 + X[.river]!, w, t)
        stoneLantern(p, x0 + X[.river]! - 64, s, t)
        pavilion(p, x0 + X[.tent]!, w, t)
        brazier(p, x0 + X[.campfire]!, w, t)
    }

    /// The sky for the season's hours, with the sun or the moon, and (at night) stars.
    private static func sky(_ p: Pen, _ x0: CGFloat, _ s: Season, _ t: Double) {
        let stops: [UInt32]
        switch s {
        case .spring: stops = [0x7AA4D6, 0xB4C4E2, 0xEED6DC, 0xF8E2D6]
        case .summer: stops = [0x3A80D0, 0x5E9CDC, 0x9AC8EA, 0xCCE6F2]
        case .autumn: stops = [0x2A3060, 0x7A5478, 0xDC8458, 0xF6BE6A]
        case .winter: stops = [0x050816, 0x0A1228, 0x121E3C, 0x1C2A4A]
        }
        put(p, sprite("v.sky.\(s)", 1004, 30) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<60 {
                let f = Double(59 - y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
        }, x0, 0)
        func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: UInt32, _ halo: UInt32, _ ha: CGFloat) {
            for (rr, a) in [(r * 2.6, ha * 0.5), (r * 1.8, ha)] as [(CGFloat, CGFloat)] {
                p.c.setFillColor(rgb(halo).copy(alpha: a)!); p.c.fillEllipse(in: CGRect(x: x - rr, y: p.groundY - y - rr, width: rr * 2, height: rr * 2))
            }
            var dy = -r
            while dy <= r { let half = (sqrt(max(0, r * r - dy * dy)) * 2).rounded() / 2; p.px(x - half, y + dy, half * 2, 1, c); dy += 1 }
        }
        switch s {
        case .spring: disc(x0 + 110, 19, 2.5, 0xFFF0D8, 0xFFE8D0, 0.25)                                          // morning sun, low
        case .summer: disc(x0 + 690, 24, 2.5, 0xFFFCEC, 0xFFF6D0, 0.25)
        case .autumn: disc(x0 + 760, 7, 4.5, 0xFFB050, 0xFF9A3A, 0.3)                                            // setting
        case .winter:
            disc(x0 + 820, 23, 2.5, 0xEEF0F4, 0xC8D4F0, 0.15); p.px(x0 + 819, 22, 2.5, 3, 0x0A1228)                // a crescent
            for i in 0..<22 {
                let tw = Int(t * 1.3 + Double(i) * 2.7) % 6 != 0
                p.px(x0 + CGFloat(hash3(i, 1, 1) % 1000), 14 + CGFloat(hash3(i, 2, 2) % 15), 0.5, 0.5, 0xE8ECF4, tw ? 0.7 : 0.25)
            }
        }
    }

    /// Two ranges of misty mountains in the season's light, and a near hill with rows of tea bushes on its terraces.
    private static func hills(_ p: Pen, _ x0: CGFloat, _ s: Season) {
        let (far, near, mist): (UInt32, UInt32, UInt32)
        let (tea, teaLo): (UInt32, UInt32)
        switch s {
        case .spring: (far, near, mist) = (0xB4B4D2, 0x96A2C0, 0xF4DCDC); (tea, teaLo) = (0x7AB04A, 0x5A8A3A)
        case .summer: (far, near, mist) = (0x9AB6D0, 0x7896B6, 0xD6EAF4); (tea, teaLo) = (0x4E8A3A, 0x356A2E)
        case .autumn: (far, near, mist) = (0xA86878, 0x74486A, 0xF2B67A); (tea, teaLo) = (0x8A863A, 0x66622E)
        case .winter: (far, near, mist) = (0x1A2442, 0x131B34, 0x24304E); (tea, teaLo) = (0x2C3A34, 0x1E2A26)
        }
        put(p, sprite("v.hills.\(s)", 1004, 18) { q in
            for x in 0..<1004 {
                let fx = Double(x)
                func range(_ peaks: [(Double, Double, Double)]) -> (Double, Bool) {                              // height, lit side
                    var best = 0.0, lit = true
                    for (c, h, k) in peaks { let v = h - abs(fx - c) * k; if v > best { best = v; lit = fx < c } }
                    return (best, lit)
                }
                let (f, fl) = range([(60, 15, 0.22), (170, 11, 0.25), (300, 16, 0.2), (420, 12, 0.3), (560, 17, 0.18), (700, 13, 0.24),
                                     (820, 16, 0.2), (950, 12, 0.26)])
                let (n, nl) = range([(110, 9, 0.16), (250, 7, 0.2), (380, 10, 0.15), (520, 8, 0.2), (650, 9, 0.17), (790, 7, 0.2), (930, 9, 0.16)])
                for y in 0..<Int(f) {                                                                            // far peaks
                    let ridge = y >= Int(f) - 1
                    q.px(CGFloat(x), CGFloat(y), 1, 1, ridge && s == .winter ? 0x4A5A80 : fl ? shade(far, 1.06) : far)
                }
                for y in 0..<Int(n) { q.px(CGFloat(x), CGFloat(y), 1, 1, y == Int(n) - 1 ? shade(near, 1.12) : nl ? shade(near, 1.05) : near) }   // near range
                let tHill = 3 + 4.5 * pow(max(0, sin(fx * 0.0105 - 1.2)), 2)                                    // the tea hill
                for y in 0..<Int(tHill) {
                    let row = y % 2 == 1, bump = (x + y * 3) % 5 < 3
                    var c = row ? (bump ? tea : teaLo) : teaLo
                    if s == .winter && row && bump { c = 0x5A6A7E }                                                  // snow on the rows
                    q.px(CGFloat(x), CGFloat(y), 1, 1, c)
                }
            }
            for y in 0..<8 {                                                                                    // mist along the foot
                q.c.setFillColor(rgb(mist).copy(alpha: 0.32 * (1 - CGFloat(y) / 8))!)
                q.c.fill(CGRect(x: 0, y: 18 - CGFloat(y) - 3, width: 1004, height: 1))
            }
        }, x0, 0)
    }

    /// Home: the tea house: a tiled roof with turned-up eaves on a ridge, paper walls on a dark wood frame, a sliding
    /// door with an indigo curtain, two paper windows, a veranda and a stone step, a paper lantern under the eave.
    private static func teaHouse(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let hx = cx - 32, hd = shake(w, .cottage), s = w.season
        put(p, pixelArt("v.house.\(s == .winter ? "snow" : "bare")", 76, 26) { x, y in
            let fx = Double(x) + 0.5
            if y <= 1 {                                                                                         // ridge
                if (x == 19 || x == 56) && y == 0 { return Vz.tileLo }                                          // curled ends
                return x >= 20 && x <= 55 ? (y == 0 ? Vz.tileHi : Vz.tileLo) : nil
            }
            if y <= 8 {                                                                                         // the roof
                let half = 17 + Double(y - 2) * 3
                if y >= 7 && (x <= 1 || x >= 74) { return Vz.tileLo }                                           // turned-up tips
                guard abs(fx - 38) <= half else { return nil }
                if s == .winter && (y == 2 || y == 5) && abs(fx - 38) < half - 1 { return Vz.snow }
                if y == 8 { return Vz.tileHi }                                                                   // eave edge
                return x % 3 == 0 ? Vz.tileLo : fx < 38 ? Vz.tileHi : Vz.tile
            }
            if y == 9 { return x >= 5 && x <= 70 ? 0x2A1E16 : nil }                                              // shadow under the eave
            if y >= 24 { return y == 24 ? (x >= 2 && x <= 73 ? Vz.woodHi : nil) : (x >= 2 && x <= 73 ? Vz.woodLo : nil) }   // veranda
            guard x >= 7 && x <= 68 else { return nil }
            if [7, 8, 31, 32, 67, 68].contains(x) { return x % 2 == 1 ? Vz.wood : Vz.woodLo }                  // posts
            if y == 10 || y == 20 { return Vz.wood }                                                             // beams
            if y > 20 { return (x / 3) % 2 == 0 ? Vz.wood : Vz.woodLo }                                         // wainscot
            let l = x - 6                                                                                        // house units
            if (l >= 30 && l <= 40) || (l >= 44 && l <= 54) {                                                   // paper windows
                if y < 11 || y > 19 { return Vz.wood }
                return (l - 30) % 5 == 0 || (l - 44) % 5 == 0 || y == 15 ? Vz.woodLo : Vz.paper
            }
            return y % 3 == 0 ? Vz.paperLo : Vz.paper                                                           // plaster
        }, hx - 6)
        let dX = hx + 12 + hd
        if w.doorOpen { p.px(dX, 2, 10, 12, 0x1A1210) } else {                                                 // the sliding door
            p.px(dX, 2, 10, 12, Vz.paper)
            for k in 0..<3 { p.px(dX + CGFloat(k) * 4.5, 2, 1, 12, Vz.woodLo) }
            for k in 0..<4 { p.px(dX, 2 + CGFloat(k) * 3.5, 10, 0.5, Vz.woodLo) }
        }
        for k in 0..<2 {                                                                                        // the curtain
            let sway = CGFloat(sin(t * 1.4 + Double(k))) * 0.3
            p.px(dX + CGFloat(k) * 5 + sway, 10, 4.8, 4, 0x2E3E6E); p.px(dX + CGFloat(k) * 5 + sway, 10, 4.8, 0.5, 0x4A5A8E)
        }
        p.px(dX + 3.5, 11.5, 3, 1.5, 0xE8E4DA)                                                                 // a white circle on it
        p.px(dX - 1, 0, 12, 1, Vz.stoneHi); p.px(dX - 1, 0, 12, 0.4, Vz.stone)                                  // the step
        homeState(p, hx, w, t, windows: [30, 44], wy: 6, chimney: (50, 25))
        let lx = hx + 66, lit = w.lit || s == .autumn || s == .winter, sw = CGFloat(sin(t * 1.1)) * 0.3     // paper lantern
        p.px(lx + sw, 16, 0.5, 1, Vz.woodLo)
        p.px(lx - 1.5 + sw, 12, 3.5, 4, lit ? 0xF26A3A : 0xC84A2A); p.px(lx - 1 + sw, 13.5, 2.5, 0.4, 0x8A2A1A); p.px(lx - 1 + sw, 15, 2.5, 0.4, 0x8A2A1A)
        p.px(lx - 1 + sw, 11.5, 2.5, 0.5, Vz.woodLo); p.px(lx - 1 + sw, 16, 2.5, 0.5, Vz.woodLo)
        if lit { p.px(lx - 3.5 + sw, 10.5, 7.5, 7, 0xFFB060, 0.18) }
    }

    /// The koi pond: a stone rim, water in the season's colours with moving glints, three koi, lily pads (a lotus in
    /// summer, fallen leaves in autumn, a skin of ice in winter); dragonflies dart over it in summer. The vermilion
    /// arched bridge crosses it.
    private static func pond(_ p: Pen, _ rc: CGFloat, _ w: WorldState, _ t: Double) {
        let half = World.width[.river]! / 2, s = w.season
        let (deep, top): (UInt32, UInt32) = s == .summer ? (0x2A6474, 0x3A8A8C) : s == .autumn ? (0x2E4A66, 0x44647E)
            : s == .winter ? (0x3A5468, 0x6A8AA0) : (0x2E5A80, 0x4A7CA0)
        p.px(rc - half, 0, half * 2, 1.5, deep); p.px(rc - half, 1.5, half * 2, 1, top)
        for k in 0..<6 {                                                                                       // glints
            let gx = (CGFloat(k) * 17 + CGFloat(t * 3)).truncatingRemainder(dividingBy: half * 2 - 6)
            p.px(rc - half + 3 + gx, 2.2, 2 + CGFloat(k % 2), 0.3, 0xE8F4FF, 0.5 + 0.2 * CGFloat(sin(t * 2 + Double(k))))
        }
        let pace = s == .winter ? 0.35 : 1.0                                                                   // koi
        for (i, (c1, c2)) in [(0xE8663D, 0xF4F1EA), (0xF4F1EA, 0xE84A3A), (0xF2C14E, 0xF2C14E)].enumerated() as EnumeratedSequence<[(UInt32, UInt32)]> {
            let span = Double(half * 2 - 16), raw = (t * (4 + Double(i)) * pace + Double(i) * 29).truncatingRemainder(dividingBy: span * 2)
            let back = raw > span, kx = rc - half + 8 + CGFloat(back ? span * 2 - raw : raw), d: CGFloat = back ? -1 : 1
            let tail = CGFloat(sin(t * 7 + Double(i))) * 0.4
            p.px(kx - 2, 0.6 + CGFloat(i % 2) * 0.4, 4, 1, c1, 0.9); p.px(kx + (d > 0 ? 0 : -1.5), 0.6 + CGFloat(i % 2) * 0.4, 1.5, 1, c2, 0.9)
            p.px(kx - d * 2.5 - 0.5, 0.6 + CGFloat(i % 2) * 0.4 + tail, 1, 1, c1, 0.8)
        }
        if s == .winter {                                                                                       // ice
            p.px(rc - half, 2, half * 2, 0.5, 0xD8E6F0, 0.55)
            for k in 0..<5 { p.px(rc - half + 6 + CGFloat(k) * 19, 1.6, 8, 0.6, 0xC8DCE8, 0.4) }
        } else {
            for (k, px) in [-30.0, 4, 27].enumerated() {                                                           // lily pads
                let bob = CGFloat(sin(t * 1.2 + Double(k))) * 0.2
                let pad: UInt32 = s == .autumn ? 0x8A7A3A : 0x4E8E40
                p.px(rc + CGFloat(px) - 2, 2.2 + bob, 4.5, 0.6, pad); p.px(rc + CGFloat(px) - 1.5, 2.5 + bob, 3, 0.4, shade(pad, 1.2))
                if s == .summer && k == 1 { p.px(rc + 3.5, 2.8 + bob, 2, 1.5, 0xF2A0C0); p.px(rc + 4, 3.8 + bob, 1, 1, 0xFCE0EA) }   // a lotus
            }
            if s == .autumn {
                for k in 0..<4 {
                    let lx = (CGFloat(k) * 23 + CGFloat(t * 0.8)).truncatingRemainder(dividingBy: half * 2 - 4)
                    p.px(rc - half + 2 + lx, 2.4, 1.5, 0.5, k % 2 == 0 ? 0xDC6430 : 0xF4A848)
                }
            }
        }
        put(p, pixelArt("v.rim", Int(half * 2) + 16, 3) { x, y in                                               // stones at each end
            let u = x < 10 ? x : Int(half * 2) + 15 - x
            guard u < 10 else { return nil }
            let h = 3 - (u > 6 ? 1 : 0) - (u > 8 ? 1 : 0)
            guard 3 - y <= h else { return nil }
            return (x / 3 + y) % 2 == 0 ? Vz.stoneHi : Vz.stone
        }, rc - half - 8)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 0.8, 0x9CC6E8, 0.8 * (1 - CGFloat(r))) }
        if s == .summer {                                                                                       // dragonflies
            for k in 0..<2 {
                let ph = (t + Double(k) * 4.5).truncatingRemainder(dividingBy: 9)
                let bx = rc + CGFloat(sin(t * 0.35 + Double(k) * 2)) * 36, dip = ph > 7 && ph < 7.6
                let by: CGFloat = dip ? 2.8 + CGFloat(abs(ph - 7.3)) * 10 : 8 + CGFloat(sin(t * 0.9 + Double(k))) * 3
                p.px(bx - 1.5, by, 3, 0.6, k == 0 ? 0x3AC8C8 : 0xE8503A); p.px(bx + 1.5, by, 0.6, 0.6, 0x2A2A2A)
                let up = Int(t * 30 + Double(k)) % 2 == 0
                p.px(bx - 0.5, by + (up ? 0.6 : -0.4), 2, 0.4, 0xE8F4FF, 0.7)
                if ph > 7.3 && ph < 8.6 {                                                                         // its ripple
                    let r = CGFloat((ph - 7.3) / 1.3) * 6
                    p.px(bx - r, 2.3, r * 2, 0.3, 0xE8F4FF, 0.6 * (1 - r / 6))
                }
            }
        }
        // The arched bridge: a vermilion deck following the arch, a girder under it, two piers, a rail with posts.
        let a = Vz.archHalf
        var x = -a
        while x < a {
            let h = World.archLift(rc + x + 0.5, rc)
            p.px(rc + x, h - 1, 1, 1, Vz.red); p.px(rc + x, h - 0.5, 1, 0.5, Vz.redHi)
            if abs(x) < a - 4 { p.px(rc + x, h - 2, 1, 1, Vz.redLo) }
            x += 1
        }
        for px in [-30.0, 30] as [CGFloat] { p.px(rc + px - 1, 0, 2, World.archLift(rc + px, rc) - 1.5, Vz.redLo); p.px(rc + px - 1, 0, 0.5, World.archLift(rc + px, rc) - 1.5, Vz.red) }
        var rx = -a + 4
        while rx <= a - 4 {
            let h = World.archLift(rc + rx, rc), end = abs(rx) > a - 9
            p.px(rc + rx - 0.5, h, 1, 3, Vz.red)
            if end { p.px(rc + rx - 1, h + 3, 2, 1.2, Vz.gold) }                                                   // gold caps
            rx += 9.6
        }
        x = -a + 4
        while x < a - 4 { let h = World.archLift(rc + x, rc); p.px(rc + x, h + 2.5, 1, 0.6, Vz.redHi); p.px(rc + x, h + 1.2, 1, 0.4, Vz.redLo); x += 1 }
        if s == .winter { x = -a + 4; while x < a - 4 { p.px(rc + x, World.archLift(rc + x, rc) + 3.1, 1, 0.4, Vz.snow, 0.8); x += 1 } }
    }

    /// The sleeping spot: a pavilion with vermilion pillars and a tiled roof with turned-up eaves, a bamboo blind,
    /// a lantern and a wind chime, in a grove of bamboo whose leaves sway.
    private static func pavilion(_ p: Pen, _ sc: CGFloat, _ w: WorldState, _ t: Double) {
        let s = w.season, sd = shake(w, .tent), door = sc - 11
        for (i, (bx, h)) in [(-44.0, 25.0), (-38, 21), (-48, 17), (33, 24), (39, 27), (45, 20), (50, 15)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat)]> {
            let culm: UInt32 = s == .autumn ? 0x8A9A4A : s == .winter ? 0x4E6A4A : 0x5E9A3A
            p.px(sc + bx, 0, 2, h, culm); p.px(sc + bx, 0, 0.5, h, shade(culm, 1.25))
            var j: CGFloat = 4
            while j < h { p.px(sc + bx - 0.2, j, 2.4, 0.5, shade(culm, 0.7)); p.px(sc + bx, j + 0.5, 2, 0.5, shade(culm, 1.2)); j += 5 }
            let leaf: UInt32 = s == .autumn ? 0xA8A040 : s == .winter ? 0x3E5A44 : (i % 2 == 0 ? 0x6EAA4A : 0x4E8A3A)
            for k in 0..<3 {
                let ly = h - 3 - CGFloat(k) * 4, sw = CGFloat(sin(t * 0.8 + Double(i) + Double(k))) * 0.6, dir: CGFloat = k % 2 == 0 ? 1 : -1
                for b in 0..<3 {
                    let bb = CGFloat(b)
                    p.px(sc + bx + 1 + dir * (1 + bb * 1.5) + sw, ly - bb * 0.6, 2, 0.6, leaf)
                }
                if s == .winter { p.px(sc + bx + 1 + dir * 1 + sw, ly + 0.5, 3, 0.4, Vz.snow, 0.8) }
            }
        }
        put(p, pixelArt("v.pavilion.\(s == .winter ? "snow" : "bare")", 56, 24) { x, y in
            let fx = Double(x) + 0.5
            if y == 0 { return x >= 27 && x <= 28 ? Vz.gold : nil }                                               // finial
            if y <= 7 {
                let half = 6 + Double(y - 1) * 3.6
                if y >= 6 && (x <= 1 || x >= 54) { return Vz.tileLo }
                guard abs(fx - 28) <= half else { return nil }
                if s == .winter && (y == 2 || y == 4) && abs(fx - 28) < half - 1 { return Vz.snow }
                if y == 7 { return Vz.tileHi }
                return x % 3 == 0 ? Vz.tileLo : fx < 28 ? Vz.tileHi : Vz.tile
            }
            if y == 8 { return x >= 4 && x <= 51 ? Vz.redLo : nil }                                                // bracket beam
            if y == 9 { return x >= 6 && x <= 49 ? (x % 4 == 0 ? Vz.gold : Vz.red) : nil }
            if y >= 21 {                                                                                          // the platform
                if y == 21 { return x >= 4 && x <= 51 ? Vz.woodHi : nil }
                if y == 22 { return x >= 4 && x <= 51 ? Vz.wood : (x >= 0 && x <= 3 ? Vz.stoneHi : nil) }        // a step
                return x >= 2 && x <= 53 ? Vz.stone : nil
            }
            for c in [8, 27, 46] where x >= c && x <= c + 1 { return x == c ? Vz.redHi : Vz.red }                // pillars
            if x >= 10 && x <= 26 && y >= 10 && y <= 15 { return y % 2 == 0 ? 0xC8A86A : 0xA88A4A }            // a bamboo blind
            return nil
        }, sc - 28 + sd)
        p.px(door - 6, 3, 12, 6, 0x2A2420, 0.35)
        sleepState(p, door, w, t, top: 18)
        let lx = sc + 10 + sd, lit = w.reading || s == .autumn || s == .winter                                   // lantern
        p.px(lx, 13, 0.5, 2, Vz.woodLo); p.px(lx - 1.5, 10, 3.5, 3, lit ? 0xF26A3A : 0xC84A2A); p.px(lx - 1, 11.2, 2.5, 0.4, 0x8A2A1A)
        if lit { p.px(lx - 3.5, 8.5, 7.5, 6, 0xFFB060, 0.18) }
        let cx = sc + 24 + sd, sway = CGFloat(sin(t * 2.2)) * (s == .summer ? 1 : 0.4)                          // wind chime
        p.px(cx, 14, 0.4, 1.5, 0x8A94A0); p.px(cx - 1, 12.5, 2.4, 1.5, 0xC8E4F0, 0.85); p.px(cx - 0.5 + sway * 0.5, 10.5, 0.4, 2, 0x8A94A0)
        p.px(cx - 0.8 + sway, 8.5, 1.6, 2, s == .summer ? 0xE8503A : 0xE8DCC0)
    }

    /// The warm spot: a round clay brazier with glowing charcoal, an iron kettle steaming on it, a low tea table with a
    /// cup. While Claude pours, the kettle is in its hand; while Claude drinks, so is the cup.
    private static func brazier(_ p: Pen, _ fc: CGFloat, _ w: WorldState, _ t: Double) {
        let bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1, tea = w.teaT ?? -1
        put(p, pixelArt("v.brazier", 18, 8) { x, y in
            let fx = Double(x) + 0.5, half = y == 0 ? 9.0 : 8.6 - Double(y) * 0.35
            guard abs(fx - 9) <= half else { return nil }
            if y == 0 { return 0xB8805A }                                                                         // rim
            if y == 3 { return 0x6A3A22 }                                                                         // a band
            return fx < 6 ? 0xA87048 : fx > 13 ? 0x6E4428 : 0x8A5A3A
        }, fc - 9)
        let fr = Int(t * 6)
        for k in 0..<12 {                                                                                       // charcoal
            let glow = hash3(k, fr, 3) % 3
            p.px(fc - 6 + CGFloat(k), 8, 1, 0.6, glow == 0 ? 0xFFB040 : glow == 1 ? 0xE8642A : 0x3A2A22, bright ? 1 : dimFlameAlpha + 0.2)
        }
        if bright { p.px(fc - 8, 8, 16, 3, 0xFF8A3A, 0.15) }
        let pouring = tea >= 1.2 && tea < 3.0
        if !pouring {                                                                                           // the kettle
            put(p, pixelArt("v.kettle", 13, 8) { x, y in
                if y <= 2 { return (y == 0 && x >= 5 && x <= 6) || (y >= 1 && (x == 2 || x == 9) && y == 2) || (y == 1 && x >= 3 && x <= 8) ? 0x2A2A2E : nil }   // handle
                if x >= 10 { return y == 4 && x <= 12 || y == 5 && x <= 11 ? 0x3A3A3E : nil }                    // spout
                guard x >= 1 && x <= 9 && !(y == 7 && (x == 1 || x == 9)) else { return nil }
                if y == 3 { return x >= 4 && x <= 6 ? 0x4A4A50 : nil }                                            // lid
                return (x + y) % 2 == 0 ? 0x2E2E32 : x <= 3 ? 0x5A5A60 : 0x3A3A3E                                 // hobnails
            }, fc - 6, 9)
            for j in 0..<3 {                                                                                    // steam
                let u = (t * 0.5 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
                p.px(fc + 7 + CGFloat(u * 5) + CGFloat(sin(u * 8)) * 0.6, 13 + CGFloat(u * 11), 1.5 + CGFloat(u) * 1.5, 1, 0xE0E4E8, 0.6 * (1 - CGFloat(u)))
            }
        }
        p.px(fc - 18, 2, 8, 0.8, Vz.woodHi); p.px(fc - 17, 0, 1, 2, Vz.woodLo); p.px(fc - 12, 0, 1, 2, Vz.woodLo)   // the low table
        if !(tea >= 3.2 && tea < 8.6) { p.px(fc - 15.5, 2.8, 2, 1.4, 0x9AC8B0); p.px(fc - 15.5, 4, 2, 0.3, 0xC8E8D8) }   // a cup
    }
}
