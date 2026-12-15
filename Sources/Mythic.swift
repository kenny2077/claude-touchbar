import CoreGraphics
import Foundation

// MARK: Mythic mountain, in big pixels (one texel = 1 pt) with selective outlines: an original old temple deep in the
// mountains of Chinese myth (Journey to the West), in the manner of the old timber temples of Shanxi. Ink-wash
// ranges fade into mist behind, cloud bands drift; the sky follows the real hour (misty dawn, pale jade day, a
// copper dusk, a moonlit night). From the left: a sleeping stone lion (it opens one eye when Claude hides behind
// it), a five-eaved timber pagoda with wind bells, the temple hall (home), the little earth-god shrine with its
// incense burner, the practice ground with a staff rack and an old pine hung with a gourd, a stone arch bridge over
// a gully with a waterfall, a seated stone Buddha carved in a sandstone cliff, a stone lantern, a pine where a crane
// rests. Ginkgo and maple leaves drift down. No words anywhere: plaques and couplets are blank.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Mythic {
    static let shrineX: CGFloat = 400, rackX: CGFloat = 455, trainX: CGFloat = 500, gourdPineX: CGFloat = 600
    static let bridgeX: CGFloat = 690, bridgeHalf: CGFloat = 30, bridgeTop: CGFloat = 5, buddhaX: CGFloat = 830
    static let lanternX: CGFloat = 910, pineX: CGFloat = 965
    static let light = 3.2, spark = 6.0
    static let spinTo = 2.6, sweepTo = 3.4, thrustTo = 4.4, growTo = 5.8, plantTo = 6.6, drinkTo = 8.0
    static let pluck = 8.0, blow = 8.6, clonesIn = 9.1, clonesOut = 12.3, clonesGone = 13.0
    static let rise = 1.2, cloneOffsets: [CGFloat] = [-32, 34, 64]
    /// The arch bridge's deck height at stage x (0 off the bridge).
    static func deck(_ x: CGFloat) -> CGFloat {
        let d = (x - bridgeX) / bridgeHalf
        return abs(d) < 1 ? bridgeTop * (1 - d * d) : 0
    }
}

private enum Mz2 {
    static let stone: UInt32 = 0x8E8A80, stoneHi: UInt32 = 0xB0AA9E, stoneLo: UInt32 = 0x66625A, moss: UInt32 = 0x5E6E40
    static let red: UInt32 = 0xA83A2A, redLo: UInt32 = 0x7A2A1E, tile: UInt32 = 0x4E5450, tileHi: UInt32 = 0x6E746E, tileLo: UInt32 = 0x34383A
    static let wood: UInt32 = 0x5A3020, gold: UInt32 = 0xD8B04A, pine: UInt32 = 0x2E4A34, pineHi: UInt32 = 0x4A6A44, pineLo: UInt32 = 0x1E3226
    static let sand: UInt32 = 0x9A8A6E, sandHi: UInt32 = 0xB8A684, sandLo: UInt32 = 0x75684F
}

extension Scenery {
    // MARK: The world

    static func mythic(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light
        mythSky(p, x0, light, t)
        put(p, sprite("my.ground", 1004, 2) { q in
            for i in 0..<1004 {
                let paved = i >= 240 && i <= 640, seam = paved && (i % 9 == 0)
                q.px(CGFloat(i), 0, 1, 1.5, paved ? (seam ? 0x5E5A52 : hash3(i, 1, 6) % 5 == 0 ? 0x8A867C : 0x7A766C) : (hash3(i, 2, 6) % 4 == 0 ? Mz2.moss : 0x4A3E30))
                q.px(CGFloat(i), 1.2, 1, 0.3, paved ? 0x9A968C : 0x5E6A3A)
            }
        }, x0, -1.5)
        themedHide(p, x0 + X[.hedge]!, w, t)
        pagoda(p, x0 + X[.tree]!, w, t)
        templeHall(p, x0 + X[.cottage]! - 47, w, t)
        earthShrine(p, x0 + Mythic.shrineX, w, t)
        staffRack(p, x0 + Mythic.rackX)
        oldPine(p, x0 + Mythic.gourdPineX, gourd: true, t)
        archBridge(p, x0 + Mythic.bridgeX, t)
        buddhaCliff(p, x0 + Mythic.buddhaX, w, t)
        stoneLantern(p, x0 + Mythic.lanternX, light)
        oldPine(p, x0 + Mythic.pineX, gourd: false, t)
        if light == .night { p.px(x0, -2, 1004, 32, 0x0A1020, 0.3) }
        if light == .dusk { p.px(x0, -2, 1004, 32, 0xE8884A, 0.06) }
        if light == .night || light == .dusk {                                                                       // lamps that glow after dark
            for lx in [X[.cottage]! - 43, X[.cottage]! + 12] { p.px(x0 + lx - 3, 9, 6, 7, 0xF2A33C, 0.12) }
            p.px(x0 + Mythic.lanternX - 4, 6, 8, 8, 0xF2C878, 0.14)
        }
    }

    private static func blend(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// The sky for the hour, three ink-wash ranges fading into mist (a far pagoda on one peak), cloud bands drifting;
    /// the moon and a few stars at night.
    private static func mythSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let sky: (UInt32, UInt32), hills: [UInt32], mist: UInt32
        switch light {
        case .dawn: sky = (0x8A96A8, 0xE8D4C0); hills = [0xA8A8B4, 0x7E8090, 0x5A5C6A]; mist = 0xF0E0D0
        case .day: sky = (0x7EA8C0, 0xDCE8E0); hills = [0x9AB0B4, 0x6E8A88, 0x4A625C]; mist = 0xE0EAE4
        case .dusk: sky = (0x4A3E5E, 0xE8A870); hills = [0x8A6A7A, 0x5E4A5A, 0x3A2E3A]; mist = 0xE8B890
        case .night: sky = (0x0A1020, 0x22304A); hills = [0x2A3448, 0x1E2638, 0x141A28]; mist = 0x3A4458
        }
        put(p, sprite("my.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, blend(sky.1, sky.0, CGFloat(y) / 31)) }
            for (layer, base) in [(0, 13.0), (1, 9.0), (2, 5.0)] {
                for x in 0..<1004 {
                    let fx = Double(x), s = Double(layer) * 1.7
                    let ridge = sin(fx * (0.011 + Double(layer) * 0.006) + s) * 5 + sin(fx * (0.031 + Double(layer) * 0.01) + s * 2) * 3
                    let h = max(1, base + ridge + abs(sin(fx * 0.05 + s)) * Double(3 - layer))
                    for y in 0..<Int(h) {
                        let k = CGFloat(1 - Double(y) / h)                                                         // ink on top, mist below
                        q.px(CGFloat(x), CGFloat(y), 1, 1, blend(hills[layer], mist, min(0.85, k * k * 0.9)))
                    }
                }
            }
            let pk: CGFloat = 563                                                                                 // a far pagoda on a peak
            for (k, hw) in [3.0, 2.5, 2, 1.5].enumerated() { q.px(pk - CGFloat(hw), 15 + CGFloat(k) * 2, CGFloat(hw) * 2, 1, hills[0]); q.px(pk - CGFloat(hw) + 0.5, 16 + CGFloat(k) * 2, CGFloat(hw) * 2 - 1, 1, blend(hills[0], hills[1], 0.4)) }
            q.px(pk - 0.25, 23, 0.5, 2, hills[0])
        }, x0, 0)
        if light == .night {
            for (k, sx) in [60.0, 210, 340, 470, 620, 760, 880, 980].enumerated() { p.px(x0 + CGFloat(sx), 22 + CGFloat(k % 3) * 2, 0.5, 0.5, 0xE8ECF4, 0.7) }
            p.c.setFillColor(rgb(0xF4ECD0).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: x0 + 774, y: p.groundY - 30, width: 16, height: 16))
            p.c.setFillColor(rgb(0xF4ECD0)); p.c.fillEllipse(in: CGRect(x: x0 + 778, y: p.groundY - 26, width: 8, height: 8))
            p.px(x0 + 780, 21, 1.5, 1, 0xD8CCA8); p.px(x0 + 782.5, 22.5, 1, 1, 0xD8CCA8)
        }
        let cloud: UInt32 = light == .night ? 0x3A4458 : light == .dusk ? 0xF2C8A0 : 0xF4F4F0
        for k in 0..<4 {                                                                                         // cloud bands
            let cx = x0 + CGFloat((t * (1.2 + Double(k) * 0.4) + Double(k) * 290).truncatingRemainder(dividingBy: 1180)) - 90
            let cy: CGFloat = [16, 12, 19, 14][k]
            p.c.setFillColor(rgb(cloud).copy(alpha: 0.45)!)
            p.c.fillEllipse(in: CGRect(x: cx, y: p.groundY - cy - 2.5, width: 70, height: 3))
            p.c.fillEllipse(in: CGRect(x: cx + 16, y: p.groundY - cy - 4, width: 34, height: 3))
        }
    }

    /// The hiding spot: a stone guardian lion asleep on its plinth, a carved ball under one paw, curls in its mane,
    /// moss on its haunch. While Claude hides behind it, it lazily opens one eye.
    static func stoneLion(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("my.plinth", 26, 5) { x, y in
            if y == 0 { return x == 0 ? Mz2.stoneHi : Mz2.stone }
            if y == 2 && x % 4 == 1 { return Mz2.stoneLo }                                                     // a carved band
            return x <= 1 ? Mz2.stone : Mz2.stoneLo
        }, cx - 13 + dx)
        let rows = ["........#####.......", "......#########.....", ".....###########....", ".....#####@@####....", "....####@@##ee###...",
                    "....###@@####FFFFF..", "....##@@@####FFFFFF.", "...###@@@###FFNFFF..", "..T##@@@@####FFFF...", ".TT#####@@##BBB.....",
                    "TT.######BBBBBB.....", "T..#######BBBBB.....", "..#########BBLLL....", ".##########BBLLL....", ".###########BLLLOOO.",
                    ".###########.LLOOOOO", ".###########.LLOOOOO", ".##########..LLLOOO.", "PP########...LLLL...", "PPPPPPPP.....PPPP..."]
        put(p, pixelArt("my.lion2", 20, 20) { x, y in                                                          // seated, upright, facing right
            let ch = Array(rows[y])[x]
            switch ch {
            case "#": return y < 9 && (x + y) % 3 == 0 ? Mz2.stoneLo : (y > 15 && hash3(x, y, 2) % 3 == 0 ? Mz2.moss : Mz2.stone)   // mane curls, moss low
            case "@", "e", "N": return Mz2.stoneLo
            case "F", "L": return Mz2.stoneHi
            case "B", "T": return Mz2.stone
            case "O": return (x + y) % 3 == 0 ? Mz2.stoneLo : 0xA09684                                              // the ball
            case "P": return Mz2.stoneLo
            default: return nil
            }
        }, cx - 10 + dx, 5)
        let ex = cx + 2 + dx, ey: CGFloat = 5 + 15
        if w.inside == .hedge {                                                                                  // one eye, open
            let k = CGFloat(min(1, max(0, sin(t * 0.6) * 2)))
            p.px(ex, ey, 2, 0.6 + 0.8 * k, 0x2A2620); if k > 0.5 { p.px(ex + 0.6, ey + 0.4, 0.6, 0.6, 0xE8D8A0) }
        } else { p.px(ex, ey + 0.3, 2, 0.5, Mz2.stoneLo) }
    }

    /// The tall thing: a five-eaved timber pagoda on a stone platform: faded vermilion walls with doors on each
    /// storey, grey tiled eaves upturned at the tips, a gilded spire; little bells at the eave tips sway in the wind.
    /// Claude's face shows on the top storey.
    private static func pagoda(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        // (wall from, wall to, wall half-width, eave row, eave half-width)
        let tiers: [(Int, Int, Double, Int, Double)] = [(2, 6, 8, 7, 12.5), (9, 11, 7, 12, 11), (14, 16, 6, 17, 9.5), (19, 20, 5, 21, 8)]
        put(p, pixelArt("my.pagoda", 26, 29) { xx, y in
            let yu = 28 - y, d = abs(Double(xx) - 12.5)
            if yu <= 1 { return d <= 12 ? (yu == 1 ? Mz2.stoneHi : Mz2.stone) : nil }                            // the platform
            if yu >= 23 {                                                                                        // the spire
                if (yu == 24 || yu == 26) && d <= 1.5 { return Mz2.gold }
                return d <= 0.5 ? (yu == 28 ? 0xF2D070 : 0xB8902A) : nil
            }
            for (w0, w1, wh, er, eh) in tiers {
                if yu >= w0 && yu <= w1 && d <= wh {
                    if yu == w0 { return 0xB8B0A0 }                                                              // a railing
                    if d >= wh - 1 { return Mz2.redLo }                                                          // corner posts
                    if d <= 1.5 { return yu == w1 ? Mz2.wood : 0x2A1A14 }                                        // a door
                    return xx < 12 ? 0xB04A34 : Mz2.red
                }
                if yu == er && d <= eh - 1 { return 0x3A2A22 }                                                    // the eave's underside
                if yu == er + 1 && d <= eh { return d >= eh - 1 ? Mz2.tileLo : xx % 2 == 0 ? Mz2.tileHi : Mz2.tile }   // tiles
                if yu == er + 2 && d > eh - 1.5 && d <= eh { return Mz2.tile }                                   // the upturned tips
            }
            return nil
        }, x - 13)
        for (k, (eh, er)) in [(12.5, 7.0), (11, 12), (9.5, 17), (8, 21)].enumerated() {                           // wind bells
            let sw = CGFloat(sin(t * 1.6 + Double(k))) * 0.4
            for s in [-1.0, 1.0] as [CGFloat] { p.px(x + s * CGFloat(eh) - 0.3 + sw, CGFloat(er) - 1.3, 0.6, 1.2, Mz2.gold, 0.9) }
        }
        if w.inside == .tree && w.peek { face(p, x - 4, 19.5, w: 8, h: 3) }
    }

    /// Home: the temple hall on a stone platform: red columns, grey brick below lattice windows, a studded door
    /// in the middle, a painted bracket band, a blank red plaque, a grey tiled roof with upturned corners and ridge
    /// ornaments, red lanterns at the corners.
    private static func templeHall(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage), bx = hx + hd
        put(p, pixelArt("my.hall", 64, 25) { x, y in
            let yu = 24 - y
            if yu <= 2 { return yu == 2 ? Mz2.stoneHi : x >= 24 && x <= 39 && yu == 1 ? 0xA09A8E : Mz2.stone }   // platform, steps
            if yu >= 16 {                                                                                         // the roof
                if yu >= 22 {
                    if (x >= 11 && x <= 13 || x >= 50 && x <= 52) && yu <= 24 { return Mz2.tileLo }              // ridge ornaments
                    return yu == 22 && x >= 13 && x <= 50 ? Mz2.tileLo : nil
                }
                if yu == 16 { return x % 2 == 0 ? Mz2.tileHi : Mz2.tileLo }                                    // tile ends
                if yu == 17 && (x <= 1 || x >= 62) { return Mz2.tile }                                          // upturned corners
                let inset = Double(yu - 17) * 2.6 + 2
                guard Double(x) >= inset && Double(x) <= 63 - inset else { return nil }
                return x % 2 == 0 ? Mz2.tile : (x < 20 ? Mz2.tileHi : Mz2.tileLo)
            }
            guard x >= 4 && x <= 59 else { return nil }
            if yu >= 14 { return (x / 4) % 2 == 0 ? (yu == 15 && x % 4 == 1 ? Mz2.gold : 0x2E6A6A) : 0x2A4A7A } // painted brackets
            if yu == 13 { return 0x5A2A1E }                                                                       // the lintel
            if [6, 7, 20, 21, 42, 43, 56, 57].contains(x) { return x % 2 == 0 ? 0xC04A34 : Mz2.red }            // columns
            if x >= 26 && x <= 37 && yu <= 12 {                                                                   // the door
                if x == 31 || x == 32 { return 0x3A1A12 }
                if (yu == 5 || yu == 8 || yu == 11) && x % 2 == 0 { return Mz2.gold }                             // studs
                return x < 31 ? 0x9A3424 : 0x8A2A20
            }
            if yu <= 4 { return (x + yu * 3) % 6 == 0 ? 0x5E5A54 : 0x7A7670 }                                   // brick below
            if (x >= 9 && x <= 17 || x >= 46 && x <= 54) && yu >= 5 && yu <= 11 {                                 // lattice windows
                let ix = x - (x <= 17 ? 9 : 46)
                if ix == 0 || ix == 8 || yu == 5 || yu == 11 { return Mz2.wood }
                return (ix + yu) % 3 == 0 || (ix - yu + 30) % 3 == 0 ? 0x6A3A22 : 0xB8A888
            }
            return x < 9 ? 0xA8443A : 0x943A2C                                                                    // plastered walls
        }, bx)
        p.px(bx + 27, 14.2, 10, 1.6, 0x7A1E18); p.px(bx + 27, 14.2, 10, 0.3, Mz2.gold); p.px(bx + 27, 15.5, 10, 0.3, Mz2.gold)   // a blank plaque
        if w.doorOpen { p.px(bx + 26, 3, 12, 10, 0x140A06) }
        for lx in [bx + 4, bx + 59] {                                                                              // red lanterns
            let sw = CGFloat(sin(t * 1.1 + Double(lx))) * 0.3
            p.px(lx - 0.25, 14, 0.5, 1, 0x3A2A22); p.px(lx - 1.2 + sw, 11.5, 2.4, 2.6, 0xC8302A); p.px(lx - 0.8 + sw, 13.8, 1.6, 0.4, Mz2.gold)
            p.px(lx - 0.2 + sw, 10.8, 0.4, 0.8, Mz2.gold)
        }
        homeState(p, hx, w, t, windows: [9, 46], wy: 5, chimney: (32, 24))
    }

    /// The earth-god shrine: a little stone shrine under a tiled roof, blank red couplets, a small seated figure with
    /// a white beard in the niche; a bronze incense burner in front, one stick always smouldering. When Claude offers
    /// incense, three sticks glow, the smoke curls round the shrine and the niche warms with light.
    private static func earthShrine(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let lit = (w.incenseT ?? -1) >= Mythic.light, glow = lit ? CGFloat(min(1, ((w.incenseT ?? 0) - Mythic.light) / 0.6)) : 0
        put(p, pixelArt("my.shrine", 18, 15) { xx, y in
            let yu = 14 - y
            if yu <= 1 { return yu == 1 ? Mz2.stoneHi : Mz2.stone }
            if yu >= 11 {                                                                                         // its roof
                if yu == 11 { return xx % 2 == 0 ? Mz2.tileHi : Mz2.tileLo }
                if yu == 12 { return xx <= 0 || xx >= 17 ? Mz2.tile : xx >= 2 && xx <= 15 ? Mz2.tile : nil }
                if yu == 13 { return xx >= 4 && xx <= 13 ? Mz2.tile : nil }
                return xx >= 5 && xx <= 12 ? Mz2.tileLo : nil
            }
            if yu == 10 { return xx >= 1 && xx <= 16 ? Mz2.wood : nil }
            guard xx >= 2 && xx <= 15 else { return nil }
            if xx == 3 || xx == 14 { return yu >= 3 && yu <= 8 ? 0xA8302A : Mz2.stone }                         // blank couplets
            if xx >= 5 && xx <= 12 && yu >= 3 && yu <= 8 { return nil }                                          // the niche
            return xx <= 3 ? Mz2.stoneHi : Mz2.stone
        }, x - 6)
        p.px(x - 1, 3, 8, 6, 0x2A2018); p.px(x - 1, 3, 8, 6, 0xF2C878, 0.25 * glow)                              // the niche
        p.px(x + 1.5, 3, 3, 2.5, 0x8A6A3A); p.px(x + 2, 5.5, 2, 1.8, 0xE8C8A0); p.px(x + 2.3, 5, 1.4, 1, 0xF0F0E8)   // the earth god
        p.px(x + 1.8, 7.2, 2.4, 0.6, 0x3A2A22)
        p.px(x + 0.2, 3, 1.2, 1, 0xE8923A); p.px(x + 4.8, 3, 1.2, 1, 0xE8923A)                                    // two mandarins
        let bx = x - 12                                                                                           // the incense burner
        p.px(bx - 3, 0, 0.8, 1.5, 0x4A3A22); p.px(bx + 2.2, 0, 0.8, 1.5, 0x4A3A22); p.px(bx - 0.4, 0, 0.8, 1.2, 0x4A3A22)
        p.px(bx - 3.5, 1.5, 7, 3, 0x6A5A3A); p.px(bx - 3.5, 4, 7, 0.6, 0x9A8A5A); p.px(bx - 3.5, 1.5, 1, 3, 0x8A7A4A)
        p.px(bx - 4.5, 3.5, 1, 1.2, 0x6A5A3A); p.px(bx + 3.5, 3.5, 1, 1.2, 0x6A5A3A)
        let sticks: [CGFloat] = lit ? [-1.5, 0, 1.5] : [0.5]
        for s in sticks { p.px(bx + s - 0.2, 4.6, 0.4, 3.5, 0xA8302A); p.px(bx + s - 0.25, 8, 0.5, 0.5, 0xFF8A3A) }
        for (k, s) in sticks.enumerated() {                                                                        // smoke
            for j in 0..<6 {
                let u = CGFloat((t * 0.25 + Double(j) / 6 + Double(k) * 0.3).truncatingRemainder(dividingBy: 1))
                p.px(bx + s + CGFloat(sin(Double(u) * 7 + t + Double(k))) * 1.2 * u, 8.5 + u * 14, 0.6, 0.6, 0xC8C8C4, 0.55 * (1 - u))
            }
        }
        if glow > 0 {                                                                                              // it curls round the shrine
            for j in 0..<14 {
                let u = (t * 0.35 + Double(j) / 14).truncatingRemainder(dividingBy: 1), a = u * 4 * .pi
                p.px(x + 3 + CGFloat(cos(a)) * (9 - CGFloat(u) * 4), 3 + CGFloat(u) * 18 + CGFloat(sin(a)) * 1.2, 0.8, 0.8, 0xE8E4DA, 0.5 * glow * CGFloat(1 - u))
            }
            p.px(x - 4, 1, 14, 12, 0xF2C878, 0.06 * glow)
        }
    }

    /// The staff rack at the edge of the practice ground: a wooden frame, three staves leaning in it.
    private static func staffRack(_ p: Pen, _ x: CGFloat) {
        p.px(x - 6, 0, 1, 11, Mz2.wood); p.px(x + 5, 0, 1, 11, Mz2.wood); p.px(x - 7, 10.5, 14, 1, 0x6A3A22); p.px(x - 6, 4, 12, 0.6, Mz2.wood)
        for (k, c) in ([0x8A5A30, 0xA83A2A, 0x6A4A2A] as [UInt32]).enumerated() {
            let sx = x - 3 + CGFloat(k) * 3
            p.px(sx, 0.5, 0.8, 13, c); p.px(sx, 13.5, 0.8, 0.8, k == 1 ? Mz2.gold : shade(c, 1.2))
        }
    }

    /// An old pine, twisted, its needles in flat layered pads; the one by the practice ground has a big gourd hung
    /// from a low branch, swaying a little.
    private static func oldPine(_ p: Pen, _ x: CGFloat, gourd: Bool, _ t: Double) {
        put(p, pixelArt("my.pine", 34, 29) { xx, y in
            let yu = 28 - y, fx = Double(xx)
            let trunkX = 16 + sin(Double(yu) * 0.25) * 2.5
            for (cx, cy, rx, ry) in [(12.0, 6.0, 10.0, 2.6), (22, 11, 9, 2.4), (10, 16, 8, 2.2), (19, 21, 7, 2)] as [(Double, Double, Double, Double)] {
                let u = (fx + 0.5 - cx) / rx, v = (Double(y) + 0.5 - cy) / ry
                if u * u + v * v <= 1 { return v < -0.3 ? Mz2.pineHi : v > 0.5 ? Mz2.pineLo : Mz2.pine }        // needle pads
            }
            if abs(fx - trunkX) <= (yu < 4 ? 2 : 1.2) && yu <= 22 { return fx < trunkX ? 0x7A5A3A : 0x5A3E28 }  // the trunk
            if yu >= 12 && yu <= 13 && fx > trunkX && fx < 26 { return 0x5A3E28 }                                // a branch
            if yu >= 17 && yu <= 18 && fx < trunkX && fx > 6 { return 0x5A3E28 }
            return nil
        }, x - 17)
        guard gourd else { return }
        let sw = CGFloat(sin(t * 0.9)) * 0.6, gx = x + 5 + sw
        p.px(x + 5, 13, 0.4, 2.5, 0x3A2A22)
        p.c.setFillColor(rgb(0xC89A4A)); p.c.fillEllipse(in: CGRect(x: gx - 2.2, y: p.groundY - 10.5, width: 4.4, height: 4.4))
        p.c.fillEllipse(in: CGRect(x: gx - 1.5, y: p.groundY - 13, width: 3, height: 3))
        p.px(gx - 1, 10.3, 2, 0.5, 0xC8302A); p.px(gx - 1.6, 7.5, 1, 1.2, 0xE8C27A, 0.7)                          // its cord, a shine
    }

    /// A single-arch stone bridge over a gully: a waterfall falls behind it into mist, posts and rails along the
    /// deck, the arch ringed with wedge stones. Claude walks up and over it.
    private static func archBridge(_ p: Pen, _ x: CGFloat, _ t: Double) {
        put(p, pixelArt("my.banks", 76, 17) { xx, y in                                                         // rock banks either side
            let yu = 16 - y, fx = Double(xx)
            let right = 16 - abs(fx - 66) * 0.9 + sin(fx * 0.9) * 1.2, left = 7 - abs(fx - 6) * 0.8 + sin(fx * 1.3)
            guard (xx >= 54 && Double(yu) <= right) || (xx <= 14 && Double(yu) <= left) else { return nil }
            if Double(yu) > (xx >= 54 ? right : left) - 1.2 && hash3(xx, 4, 4) % 3 != 0 { return Mz2.moss }
            return yu % 4 == 0 ? Mz2.stoneLo : xx < 60 && xx >= 54 ? Mz2.stoneHi : Mz2.stone
        }, x - 38)
        for k in 0..<6 {                                                                                         // the waterfall off the right bank
            let u = CGFloat((t * 1.3 + Double(k) * 0.19).truncatingRemainder(dividingBy: 1))
            p.px(x + 13 + CGFloat(k) * 0.8, 15 - u * 15, 0.8, 2.5, 0xF0F8FA, 0.75)
        }
        p.px(x + 12.5, 0, 5.5, 15, 0xB8D8E0, 0.4)
        for j in 0..<6 {                                                                                         // mist where it lands
            let u = CGFloat((t * 0.3 + Double(j) / 6).truncatingRemainder(dividingBy: 1))
            p.px(x + 6 + CGFloat(j) * 2.5 - u * 4, u * 5, 4 + u * 4, 1.6, 0xF0F4F4, 0.4 * (1 - u))
        }
        put(p, pixelArt("my.bridge", 62, 8) { xx, y in
            let yu = 7 - y, dx = Double(xx) - 30.5
            let top = 5 * (1 - (dx / 31) * (dx / 31)), under = abs(dx) < 18 ? sqrt(max(0, 324 - dx * dx)) / 18 * 3.6 : 0
            guard Double(yu) <= top + 0.3 && Double(yu) >= under - 0.3 else { return nil }
            if Double(yu) < under + 0.9 && abs(dx) < 19 { return Int(atan2(Double(yu), dx) * 6) % 2 == 0 ? Mz2.stoneLo : 0x76726A }   // wedge stones
            if Double(yu) > top - 0.8 { return Mz2.stoneHi }
            return (xx + yu * 3) % 7 == 0 ? Mz2.stoneLo : Mz2.stone
        }, x - 31)
        for k in stride(from: -27.0, through: 27, by: 6) {                                                         // posts and rails
            let px = x + CGFloat(k), d = Mythic.deck(px)
            p.px(px - 0.5, d, 1, 2.5, Mz2.stone); p.px(px - 0.7, d + 2.5, 1.4, 0.6, Mz2.stoneHi)
            if k < 27 { for s in 0..<6 { let sx = px + CGFloat(s); p.px(sx, Mythic.deck(sx) + 1.8, 1, 0.5, Mz2.stoneLo) } }
        }
    }

    /// The cliff Buddha: a sandstone cliff, layered and weathered, moss along its top; in an arched niche a seated
    /// Buddha on a lotus, hands in the lap, eyes closed, a carved halo; an oil lamp on a stone table before it. While
    /// Claude meditates the halo warms, and at the end a mote of gold light drifts over into Claude.
    private static func buddhaCliff(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let buddha = ["........###........", ".......#####.......", "......#######......", ".....##ee#ee##.....", ".....#########.....",
                      "....h####e####h....", ".....#########.....", "......#######......", ".......#####.......", "....###########....",
                      "...#############...", "..###############..", "..####/######\\####.", "..###/###HH###\\###.", "..##/###HHHH###\\##.",
                      ".#################.", "###################", "###################", ".#################.", "LLLLLLLLLLLLLLLLLLL",
                      ".L.L.L.L.L.L.L.L.L.", "LLLLLLLLLLLLLLLLLLL"]
        put(p, pixelArt("my.cliff2", 64, 29) { xx, y in
            let yu = 28 - y, fx = Double(xx)
            let top = min(28, 25.5 + sin(fx * 0.17) * 1.5 + sin(fx * 0.61 + 1) * 0.8 - (fx < 8 ? (8 - fx) * 2.2 : 0) - (fx > 55 ? (fx - 55) * 2.2 : 0))
            guard Double(yu) <= top else { return nil }
            let nx = fx - 31.5, ny = Double(yu) - 14
            let inNiche = yu >= 1 && abs(nx) <= 12.5 && (yu <= 14 || nx * nx + ny * ny * 1.4 <= 156)
            if inNiche {
                let r = 23 - yu, col = xx - 22
                if r >= 0 && r < buddha.count && col >= 0 && col < 19 {
                    let row = Array(buddha[r]), ch = row[col]
                    switch ch {
                    case "#": return col < 8 ? 0xC4B494 : col > 12 ? 0x948468 : 0xAC9C7C
                    case "e", "h", "/", "\\": return 0x7A6A50
                    case "H": return 0xCCBC98
                    case "L": return col % 2 == 0 ? 0xB0A07E : 0x8A7A5E
                    default: break
                    }
                }
                let hr = sqrt(nx * nx + (Double(yu) - 19) * (Double(yu) - 19))
                if abs(hr - 6.5) < 0.55 && yu > 13 { return 0x8A7A5E }                                            // the carved halo
                return yu <= 2 ? 0x2A241C : 0x3A3226                                                                // the niche's shadow
            }
            if abs(nx) <= 13.5 && (yu <= 14 || nx * nx + ny * ny * 1.4 <= 190) && yu >= 1 { return Mz2.sandLo }    // its rim
            if Double(yu) > top - 1.5 && hash3(xx, 1, 8) % 3 != 0 { return Mz2.moss }                             // moss along the top
            if yu % 5 == 0 && hash3(xx / 3, yu, 4) % 3 != 0 { return Mz2.sandLo }                                // strata
            if hash3(xx, yu, 5) % 17 == 0 { return Mz2.sandLo }
            return xx < 8 ? Mz2.sandHi : xx > 56 ? Mz2.sandLo : Mz2.sand
        }, x - 32)
        let zen = w.zenT ?? -1, warm = zen >= 0 ? CGFloat(min(1, zen / 2)) : 0
        if warm > 0 {
            p.c.setStrokeColor(rgb(0xF2D070).copy(alpha: 0.55 * warm)!); p.c.setLineWidth(0.6)
            p.c.strokeEllipse(in: CGRect(x: x - 6, y: p.groundY - 26, width: 12, height: 12))
            p.px(x - 9, 2, 18, 22, 0xF2D070, 0.05 * warm)
        }
        p.px(x - 17, 0, 1, 4, Mz2.stoneLo); p.px(x - 15, 0, 1, 4, Mz2.stoneLo); p.px(x - 18, 4, 5, 1, Mz2.stone)   // the lamp's table
        p.px(x - 16.6, 5, 2, 0.8, 0x8A6A3A); let f = 1 + 0.15 * CGFloat(sin(t * 3))
        p.px(x - 16, 5.8, 0.8, 1.2 * f, 0xF2A33C); p.px(x - 15.85, 5.9, 0.5, 0.6, 0xFFF0B0); p.px(x - 19, 3, 7, 6, 0xF2C878, 0.08)
        if zen >= Mythic.spark && zen < Mythic.spark + 2 {                                                         // a mote of gold light
            let u = CGFloat((zen - Mythic.spark) / 2), sx = x - (40 * u), sy = 20 - 12 * u + CGFloat(sin(Double(u) * .pi)) * 4
            p.px(sx - 0.6, sy - 0.6, 1.2, 1.2, 0xFFE89A, 1 - u * 0.4); p.px(sx - 2, sy - 2, 4, 4, 0xF2D070, 0.2 * (1 - u))
        }
    }

    /// A stone lantern: a footed post, a little house with a window that glows warm after dark, a curled cap.
    private static func stoneLantern(_ p: Pen, _ x: CGFloat, _ light: Pirate.Light) {
        put(p, pixelArt("my.lantern", 9, 15) { xx, y in
            let yu = 14 - y, d = abs(Double(xx) - 4)
            if yu <= 1 { return d <= 3.5 ? Mz2.stone : nil }
            if yu <= 6 { return d <= 1 ? (xx == 3 ? Mz2.stoneHi : Mz2.stone) : nil }
            if yu == 7 { return d <= 3 ? Mz2.stone : nil }
            if yu <= 10 { if d <= 1 { return nil }; return d <= 2.5 ? Mz2.stone : nil }                       // its window
            if yu == 11 { return d <= 4.5 ? Mz2.stoneLo : nil }
            if yu == 12 { return d <= 3 ? Mz2.stone : nil }
            return d <= 0.5 ? Mz2.stoneHi : nil
        }, x - 4.5)
        let dark = light == .night || light == .dusk
        p.px(x - 1, 4, 2, 3, dark ? 0xF2C878 : 0x2A2420)
    }

    /// The friend here: a little red fox with a white-tipped brush; it trots after Claude and sleeps curled up with
    /// its tail round its nose by the hall.
    static func fox(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let fur: UInt32 = 0xD8742A, dark: UInt32 = 0x9A4A1E, cream: UInt32 = 0xF2E6D0
        if sleeping {
            p.px(x - 5, 0, 10, 3.5, fur); p.px(x - 4, 0, 8, 1, dark); p.px(x + 2.5, 0.5, 3.5, 2.5, fur)
            p.px(x + 4.5, 2.5, 1, 1.2, dark); p.px(x - 6.5, 0.5, 8, 1.8, fur); p.px(x - 6.5, 0.5, 2.5, 1.8, cream)      // the brush round its nose
            p.px(x + 4, 1.2, 0.8, 0.4, 0x2A1A14)
            return
        }
        for (i, lx) in [x - 4, x - 2.5, x + 2, x + 3.5].enumerated() { p.px(lx - 0.4, moving && (i % 2 == 0) == step ? 0.5 : 0, 0.9, 2.5, 0x3A2418) }
        p.px(x - 5, 2.5, 10, 3, fur); p.px(x - 3, 2.5, 6, 0.8, cream)
        let hx = d < 0 ? x - 8.5 : x + 4.5
        p.px(hx, 4.5, 4, 3, fur); p.px(d < 0 ? hx - 2 : hx + 3.5, 4.8, 2.5, 1.5, cream); p.px(d < 0 ? hx - 2.2 : hx + 5.6, 5.2, 0.6, 0.6, 0x1A1410)
        p.px(hx + 0.5, 7.5, 1, 1.5, dark); p.px(hx + 2.5, 7.5, 1, 1.5, dark); p.px(hx + (d < 0 ? 1 : 2.4), 6, 0.6, 0.6, 0x1A1410)   // ears, eye
        let tx = d < 0 ? x + 5 : x - 10.5
        p.px(tx, 3.5 + wag, 5.5, 2.2, fur); p.px(d < 0 ? tx + 4 : tx, 3.6 + wag, 1.8, 2, cream)                      // the brush
    }

    /// The bird's role here: a red-crowned crane, white with black flight feathers; it stands on one leg on the pine.
    static func crane(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        let white: UInt32 = 0xF2F2EC
        if flying {
            p.px(x - 1, y + 1, 5, 1.4, white); p.px(x + 4, y + 1.6, 3, 0.5, 0x1A1A1A); p.px(x + 6.8, y + 1.5, 0.8, 0.6, 0xC8302A)
            p.px(x - 3, y + 1.4, 2, 0.4, 0x3A3A3A)
            p.px(x - 0.5, y + (up ? 2.4 : -0.6), 5, 0.8, white); p.px(x - 1.5, y + (up ? 3 : -1), 1.5, 0.6, 0x1A1A1A)
            return
        }
        p.px(x + 1.2, y - 3, 0.4, 3, 0x3A3A3A)                                                                     // one leg
        p.px(x, y, 3.5, 2.2, white); p.px(x - 0.5, y + 0.3, 1.5, 1.4, 0x1A1A1A)                                      // body, tail
        p.px(x + 2.8, y + 2, 0.6, 2.4, 0x1A1A1A); p.px(x + 2.8, y + 4.4, 1.2, 0.9, white); p.px(x + 3.1, y + 5.1, 0.7, 0.4, 0xC8302A)
        p.px(x + 4, y + 4.6, 1.2, 0.3, 0xB8A070)
    }

    /// Weather: ginkgo and maple leaves drifting down, turning as they fall.
    static func mythLeaves(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<12 {
            let u = (t * 0.035 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            let x = b.minX + CGFloat(i) * 87 + CGFloat(u) * 40 + CGFloat(sin(t * 0.9 + Double(i))) * 4, y = 28 - CGFloat(u) * 28
            let flip = sin(t * 3 + Double(i)) > 0
            p.px(x, y, flip ? 1.2 : 0.6, 0.8, [0xE8B83A, 0xC8442A, 0xD8902A][i % 3], 0.85)
        }
    }
}
