import CoreGraphics
import Foundation

// MARK: Alpine summit, in big pixels (one texel = 1 pt) with selective outlines, lit from the upper left. White, ice
// blue and deep pine green, with red kept for Claude's jacket, the summit flag and the cable car. The sky follows the
// real hour: pink peaks at dawn, a clear blue day, an orange-violet dusk, a starry night. Three ranges of peaks with
// snow blowing off their tops, a far chairlift, snowy pines. An ice cave to hide in, an ice cliff with a flag on top
// (Claude climbs it with ice axes), a log chalet under heavy snow, the ski slope with a kicker, the cable car
// station and its tower, an expedition tent and a campfire. Snow falls; now and then a gust blows it sideways.
// One time in twenty, when Claude tops out on the cliff, an aurora drifts over the sky for a minute.

/// The cable car and the climb: the lower station is the `.garage`, the cabin rides up to the tower.
enum Alpine {
    static var station: CGFloat { World.fixedX[.garage]! }
    static var tower: CGFloat { station + 175 }
    static func cableY(_ x: CGFloat) -> CGFloat { 23 + (x - station) / 175 * 3 }
    /// How far up the cliff face Claude climbs before going over the top (pt), and the kicker past the slope's foot.
    static let climbRise: CGFloat = 17, kickerFrom: CGFloat = 4, kickerTo: CGFloat = 12, kickerTop: CGFloat = 2.5
    static let auroraFor = 70.0
}

private enum Az {
    static let snow: UInt32 = 0xF4F8FC, snowMid: UInt32 = 0xDCE8F4, snowLo: UInt32 = 0xB8CCE0
    static let ice: UInt32 = 0x9AD0EC, iceHi: UInt32 = 0xD8F0FC, iceLo: UInt32 = 0x5A9AC8, iceDeep: UInt32 = 0x3A78A8
    static let log: UInt32 = 0x8A5A34, logLo: UInt32 = 0x6E4628, logHi: UInt32 = 0xA87448
    static let red: UInt32 = 0xD8342C, redLo: UInt32 = 0xA82420
}

extension Scenery {
    // MARK: The world

    static func alpine(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, now = Pirate.clock
        alpineSky(p, x0, light, w, t, now)
        put(p, sprite("a.ground", 1004, 2) { q in                                                              // snow on the ground
            for i in 0..<1004 {
                let h = hash3(i, 3, 3) % 9
                q.px(CGFloat(i), 0, 1, 1.5, h == 0 ? Az.snowLo : h < 3 ? Az.snowMid : Az.snow)
                if (i / 7) % 4 == 0 { q.px(CGFloat(i), 1.5, 1, 0.5, Az.snowMid) }
            }
        }, x0, -1.5)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        iceCliff(p, x0 + X[.tree]!, w, t)
        chalet(p, x0 + X[.cottage]! - 32, w, t)
        skiSlope(p, x0 + X[.dune]!, w, t)
        cableCar(p, x0, w, t)
        expeditionTent(p, x0 + X[.tent]!, w, t)
        driftwoodFire(p, x0 + X[.campfire]!, w, t, wood: (0x6B4B33, 0x5A3E2A))
        for (k, sx) in [-17.0, 16].enumerated() {                                                                 // snow on the fire's stones
            p.px(x0 + X[.campfire]! + CGFloat(sx) - 1, 3.5 + CGFloat(k) * 0.5, 4, 1, Az.snow)
        }
    }

    /// The sky for the hour, with stars at night; three ranges of peaks (snow lit on the left, alpenglow at dawn and
    /// dusk), snow blown off the tallest tops, a far chairlift, snowy pines; the aurora when it comes.
    private static func alpineSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ w: WorldState, _ t: Double, _ now: Double) {
        let stops: [UInt32], snowLit: UInt32, snowShade: UInt32, rock: [UInt32], pine: UInt32
        switch light {
        case .dawn: stops = [0xF8D8C8, 0xE8A8B8, 0x8A8AB8, 0x3A4A7A]; snowLit = 0xF8D4D4; snowShade = 0x9A9ABE; rock = [0x8A86A8, 0x5E5A80, 0x3E3A5A]; pine = 0x2A3A44
        case .day: stops = [0xDCEEF8, 0x9ACCF0, 0x5AA0E0, 0x2A70C8]; snowLit = 0xF4F8FC; snowShade = 0xB8CCE0; rock = [0x8A9AB0, 0x5A6A80, 0x3A4A5E]; pine = 0x2A4A44
        case .dusk: stops = [0xF8B080, 0xD8708A, 0x6A4A8A, 0x2A2A5A]; snowLit = 0xF8BC94; snowShade = 0x8A7AA8; rock = [0x7A6A90, 0x52466E, 0x342A4E]; pine = 0x22263A
        case .night: stops = [0x1A2A4A, 0x101C38, 0x0A1228, 0x050A18]; snowLit = 0x9AAAC8; snowShade = 0x5A6A8A; rock = [0x2A3450, 0x1E2640, 0x141A30]; pine = 0x0E1828
        }
        put(p, sprite("a.sky.\(light.rawValue)", 1004, 30) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<60 {
                let f = Double(y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
            if light == .night { for i in 0..<70 { q.px(CGFloat(hash3(i, 1, 7) % 1004), 12 + CGFloat(hash3(i, 2, 7) % 18), hash3(i, 3, 7) % 6 == 0 ? 1 : 0.5, hash3(i, 3, 7) % 6 == 0 ? 1 : 0.5, 0xE8ECF8, 0.8) } }
            let ranges: [([(Int, Int)], Double, Int)] = [
                ([(60, 20), (205, 25), (330, 18), (520, 27), (700, 22), (860, 24), (985, 19)], 0.55, 0),
                ([(130, 15), (280, 18), (430, 14), (610, 19), (790, 16), (935, 17)], 0.7, 1)]
            for (peaks, slope, li) in ranges {
                for x in 0..<1004 {
                    var top = 0.0, peakX = 0
                    for (px, ph) in peaks { let h = Double(ph) - abs(Double(x - px)) * slope; if h > top { top = h; peakX = px } }
                    top += Double(hash3(x / 2, li, 9) % 2) * 0.5
                    guard top > 0 else { continue }
                    let snowDepth = 4 + Double(hash3(x / 3, li, 4) % 3) + max(0, top - 12) * 0.4
                    for y in 0..<Int(top) {
                        let inSnow = Double(y) > top - snowDepth, lit = x < peakX
                        let c: UInt32 = inSnow ? (lit ? snowLit : snowShade) : (lit ? shade(rock[li], 1.12) : rock[li])
                        q.px(CGFloat(x), CGFloat(y), 1, 1, c)
                    }
                }
                q.px(0, 0, 1004, li == 0 ? 20 : 12, stops[0], li == 0 ? 0.45 : 0.2)                             // haze
            }
            for x in 0..<1004 {                                                                                   // near hills with pines
                let h = 4 + 2 * sin(Double(x) * 0.02) + 1.2 * sin(Double(x) * 0.07)
                for y in 0..<Int(h) { q.px(CGFloat(x), CGFloat(y), 1, 1, y == Int(h) - 1 ? snowLit : shade(snowShade, 1.05)) }
            }
            for i in 0..<46 {
                let tx = CGFloat(hash3(i, 5, 5) % 1000), th = 5 + Int(hash3(i, 6, 5) % 5), base = CGFloat(4 + 2 * sin(Double(tx) * 0.02))
                for k in 0..<th {
                    let half = CGFloat(th - k) * 0.45 + 0.5
                    q.px((tx - half).rounded(), base + CGFloat(k), (half * 2).rounded(), 1, k % 2 == 1 ? shade(snowLit, 0.92) : pine)
                }
                q.px(tx, base + CGFloat(th), 1, 1, snowLit)
            }
        }, x0, 0)
        // Snow streaming off the tallest tops.
        for (k, (px, ph)) in [(205.0, 25.0), (520, 27), (860, 24)].enumerated() {
            for j in 0..<5 {
                let u = CGFloat((t * 0.25 + Double(j) / 5 + Double(k) * 0.3).truncatingRemainder(dividingBy: 1))
                p.px((x0 + CGFloat(px) + u * 22).rounded(), (CGFloat(ph) - 1 + u * 2).rounded(), 2 + u * 3, 0.5, 0xFFFFFF, 0.45 * (1 - u))
            }
        }
        // A far chairlift up the hills: its line, and small chairs going up.
        let fa: CGFloat = light == .night ? 0.35 : 0.6
        for x in stride(from: 360, to: 560, by: 2) { p.px(x0 + CGFloat(x), 8 + CGFloat(x - 360) / 200 * 9, 2, 0.5, 0x3A3A48, fa) }
        for k in 0..<6 {
            let u = CGFloat((now * 0.004 + Double(k) / 6).truncatingRemainder(dividingBy: 1)), cx = x0 + 360 + u * 200
            p.px(cx.rounded(), (8 + u * 9 - 2).rounded(), 0.5, 2, 0x3A3A48, fa); p.px(cx.rounded() - 1, (8 + u * 9 - 2.5).rounded(), 2, 1, 0xC84A3A, fa)
        }
        // The aurora: in daylight the sky darkens first; green curtains with violet tops, drifting.
        if let a0 = w.auroraT {
            let a = CGFloat(min(1, a0 / 6, max(0, (Alpine.auroraFor - a0) / 8)))
            if light != .night { p.px(x0, 0, 1004, 30, 0x0A1430, 0.72 * a) }
            for i in 0..<30 where light != .night { p.px(x0 + CGFloat(hash3(i, 1, 7) % 1004), 14 + CGFloat(hash3(i, 2, 7) % 15), 0.5, 0.5, 0xE8ECF8, 0.7 * a) }
            for xi in 0..<502 {
                let x = Double(xi) * 2, s = sin(x * 0.02 + t * 0.3)
                let band = CGFloat(s * s) * a
                guard band > 0.05 else { continue }
                let cy = 21 + 3 * CGFloat(sin(x * 0.012 + t * 0.15)) + 1.5 * CGFloat(sin(x * 0.031 - t * 0.23))
                p.px(x0 + CGFloat(x), cy.rounded() - 3, 2, 4, 0x6AF2A0, 0.5 * band)
                p.px(x0 + CGFloat(x), cy.rounded() + 1, 2, 3, 0xB87AE8, 0.35 * band)
                p.px(x0 + CGFloat(x), cy.rounded() - 4, 2, 1, 0xC8FFD8, 0.35 * band)
            }
        }
    }

    /// Icicles hanging from a line at height `y`: uneven lengths, lit on one side; now and then a drop falls.
    private static func icicles(_ p: Pen, _ x: CGFloat, _ y: CGFloat, width: Int, seed: Int, _ t: Double) {
        for i in stride(from: 0, to: width, by: 2) {
            let len = CGFloat(1 + hash3(i, seed, 2) % 4)
            guard hash3(i, seed, 3) % 3 != 0 else { continue }
            p.px(x + CGFloat(i), y - len, 1, len, Az.iceHi, 0.95); p.px(x + CGFloat(i), y - len, 1, 1, Az.ice)
            let ph = (t * 0.35 + Double(hash3(i, seed, 4) % 100) / 100).truncatingRemainder(dividingBy: 6)
            if ph < 1 { p.px(x + CGFloat(i), (y - len - CGFloat(ph) * (y - len)).rounded(), 0.5, 0.5, 0xBFE8FF, 0.9) }   // a drop
        }
    }

    /// The hiding spot: an ice cave: a mound of blue ice under snow, a dark arch, crystals glowing inside, icicles.
    static func iceCave(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("a.cave", 50, 28) { x, y in
            let yu = 27 - y, fx = Double(x) - 24.5
            let top = 27 - fx * fx / 24
            guard Double(yu) <= top else { return nil }
            if Double(yu) > top - 2.5 { return fx < 4 ? Az.snow : Az.snowMid }                                   // snow cap
            let arch = abs(fx + 1) <= 8 - Double(max(0, yu - 10)) * 0.6 && yu < 18
            if arch { return yu < 3 ? 0x1A3050 : 0x0E1A30 }
            if abs(fx + 1) <= 9 - Double(max(0, yu - 10)) * 0.6 && yu < 19 { return Az.iceDeep }              // the arch's rim
            if (x + yu * 2) % 9 == 0 { return Az.iceHi }                                                        // facets
            return fx < -8 ? Az.iceHi : fx > 10 ? Az.iceLo : Az.ice
        }, cx - 25 + dx)
        for (k, (gx, gy)) in [(-4.0, 3.0), (2, 5), (-1, 9)].enumerated() {                                       // crystals glowing inside
            let g = 0.55 + 0.35 * CGFloat(sin(t * 1.4 + Double(k) * 2))
            p.px(cx + gx + dx, gy, 1, 2, 0x8FF0FF, g); p.px(cx + gx - 1 + dx, gy - 0.5, 3, 3, 0x8FF0FF, 0.15 * g)
        }
        icicles(p, cx - 8 + dx, 18, width: 14, seed: 1, t)
    }

    /// The tall thing: an ice cliff: a jagged tower of blue ice, lit facets on the left, cracks, snow on its ledges,
    /// icicles under them, a red flag waving on top. Claude climbs its face; at the top only a face peeks out.
    private static func iceCliff(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("a.cliff", 40, 26) { x, y in
            let yu = 25 - y, fx = Double(x), jag = Double(hash3(yu / 2, 1, 1) % 2)
            var left = 1 + jag + max(0, Double(yu) - 16) * 1.1, right = 38 - Double(yu) * 0.5 - jag
            if yu > 21 { left = max(left, 14 + Double(yu - 21) * 1.4); right = min(right, 26 - Double(yu - 21) * 1.3) }   // the peak
            guard fx >= left && fx <= right else { return nil }
            if yu >= 23 || yu == 9 && x < 16 || yu == 17 && x > 19 && x < 31 { return fx < 20 ? Az.snow : Az.snowMid }   // the top, ledges
            if yu == 8 && x < 16 || yu == 16 && x > 19 && x < 31 { return Az.snowLo }
            if (x * 3 + yu * 7) % 29 == 0 { return Az.iceDeep }                                                 // cracks
            if fx <= left + 1.5 { return Az.iceHi }                                                              // the lit edge
            if fx >= right - 1.5 { return Az.iceLo }
            if x % 5 == 2 { return Az.iceHi }                                                                    // frozen falls down the face
            return x % 5 == 4 ? 0x7AB8E0 : Az.ice
        }, cx - 20 + dx)
        icicles(p, cx - 19 + dx, 9, width: 14, seed: 2, t); icicles(p, cx + dx, 17, width: 11, seed: 3, t)
        p.px(cx + 0.5 + dx, 25, 0.6, 5, 0x6E747A)                                                                 // the flag
        let wave = Int(t * 4) % 2
        p.px(cx + 1.1 + dx, 27.5, 3, 2, Az.red); p.px(cx + 4.1 + dx, 27.5 + CGFloat(wave) * 0.5, 1.5, 1.5, Az.red); p.px(cx + 1.1 + dx, 27.5, 3, 0.5, Az.redLo)
        if w.inside == .tree && w.peek { face(p, cx - 5 + dx, 22, w: 8, h: 4) }
        if let h = w.hop, h.prop == .tree {                                                                        // ice chips falling while Claude climbs
            let k = CGFloat(h.entering ? h.k : 1 - h.k)
            for j in 0..<3 {
                let u = CGFloat((t * 2 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
                p.px(cx - 3 + CGFloat(j) * 3 + dx, (k * Alpine.climbRise + 4) * (1 - u), 0.6, 0.6, Az.iceHi, 1 - u)
            }
        }
    }

    /// Home: a log chalet under heavy snow: log walls with round ends at the corners, a stone footing, a steep roof
    /// with a thick lip of snow, icicles along the eaves, red shutters, a round gable window, a stone chimney that
    /// smokes, skis leaning by the door, a stack of firewood.
    private static func chalet(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage)
        put(p, pixelArt("a.chalet", 66, 27) { x, y in
            let yu = 26 - y, l = x - 1
            if yu >= 14 {                                                                                        // the roof
                let half = 34 - Double(yu - 14) * 2.6, fx = Double(x) - 32.5
                if x >= 45 && x <= 50 && yu <= 25 && Double(abs(fx)) > half - 3 { return yu == 25 ? Az.snow : (x + yu) % 3 == 0 ? 0x6A6A70 : 0x8A8A90 }   // chimney
                guard abs(fx) <= half else { return nil }
                if abs(fx) > half - 3.5 || yu >= 24 { return fx < 0 ? Az.snow : Az.snowMid }                      // the snow on it
                if abs(fx) < 2.5 && yu >= 18 && yu <= 21 { return yu == 18 || yu == 21 || abs(fx) > 1.5 ? 0x4A3020 : 0xE8C27A }   // gable window
                if yu == 14 { return 0x3A2414 }
                return yu % 2 == 0 ? 0x5A3A24 : 0x4E3220
            }
            guard x >= 1 && x <= 64 else { return nil }
            if yu < 2 { return (x + yu) % 4 == 0 ? 0x6A6A70 : 0x8A8A90 }                                            // stone footing
            if (x <= 4 || x >= 61) && yu % 2 == 0 { return (x == 2 || x == 63) ? 0xC89A6A : Az.logHi }           // log ends
            if (l >= 29 && l <= 30) || (l >= 39 && l <= 40) || (l >= 43 && l <= 44) || (l >= 53 && l <= 54) {     // shutters
                if yu >= 6 && yu <= 13 { return yu % 2 == 0 ? Az.red : Az.redLo }
            }
            return yu % 2 == 0 ? Az.log : (x % 9 == 0 ? 0x4E3220 : Az.logLo)
        }, hx - 1)
        for wx in [hx + 30, hx + 44] {                                                                            // windows
            p.px(wx + 1, 6, 8, 8, 0x4A3020); p.px(wx + 2, 7, 6, 6, 0x1C2430)
            p.px(wx + 4.5, 7, 1, 6, 0x4A3020); p.px(wx + 2, 9.5, 6, 1, 0x4A3020)
            if !w.lit { p.px(wx + 2, 11, 1, 1, 0x9FD8F0, 0.5) }
            p.px(wx + 1, 13.5, 8, 1, Az.snow)                                                                      // snow on the sill
        }
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x120C08 : 0x7A4A2A)                                         // the door
        if !w.doorOpen {
            for k in 0..<3 { p.px(hx + 12 + hd + CGFloat(k) * 3.5, 0, 0.5, 13, 0x5A3420) }
            p.px(hx + 12 + hd, 3, 4, 0.8, 0x3A3A40); p.px(hx + 12 + hd, 9, 4, 0.8, 0x3A3A40); p.px(hx + 20 + hd, 6, 1, 1, 0xC8A24A)
        }
        p.px(hx + 11, 13, 12, 0.8, 0x4A3020)
        p.px(hx + 24, 0, 1, 10, Az.red); p.px(hx + 26, 0, 1, 10, Az.red); p.px(hx + 24, 9, 1, 1.5, 0xF4F8FC); p.px(hx + 26, 9, 1, 1.5, 0xF4F8FC)   // skis
        for k in 0..<3 { for j in 0..<(3 - k) { p.px(hx + 57 + CGFloat(j) * 2 + CGFloat(k), CGFloat(k) * 1.6 + 2, 1.6, 1.6, 0xA87448); p.px(hx + 57.5 + CGFloat(j) * 2 + CGFloat(k), CGFloat(k) * 1.6 + 2.5, 0.6, 0.6, 0x6E4628) } }   // firewood
        icicles(p, hx - 1, 14, width: 66, seed: 4, t)
        for j in 0..<4 {                                                                                          // chimney smoke
            let u = CGFloat((t * 0.25 + Double(j) / 4).truncatingRemainder(dividingBy: 1))
            p.px((hx + 46 + u * 8 + CGFloat(sin(Double(u) * 6)) * 1).rounded(), 27 + u * 3, 3 + u * 2, 1.5, 0xD8DCE4, 0.5 * (1 - u))
        }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (46, 27))
    }

    /// The ski slope: a long run up from the left to the start (two little flags), a steeper face down, tracks in
    /// it, a kicker past the foot; snow sprays behind Claude, puffs on landing, a sparkle after a big trick.
    private static func skiSlope(_ p: Pen, _ dc: CGFloat, _ w: WorldState, _ t: Double) {
        let foot = World.duneFoot
        put(p, pixelArt("a.slope", 150, 11) { x, y in
            let u = CGFloat(x - 72), yu = CGFloat(10 - y)
            var h = World.duneHeight(u)
            let k = u - foot - Alpine.kickerFrom, kw = Alpine.kickerTo - Alpine.kickerFrom
            if k >= 0 && k < kw { h = max(h, Alpine.kickerTop * (k + 1) / kw) }
            guard yu < h.rounded() else { return nil }
            if yu >= h.rounded() - 1 { return u < World.duneCrest ? Az.snow : 0xE8F0F8 }                     // the lit surface
            if k >= 0 && k < kw { return Az.snowLo }                                                          // the kicker's face
            if u > World.duneCrest && (Int(u) + Int(yu) * 3) % 11 == 0 { return Az.snowLo }                   // tracks
            return u < World.duneCrest ? Az.snowMid : 0xC8D8EA
        }, dc - 72)
        for (k, fx) in [World.duneCrest - 5, World.duneCrest + 5].enumerated() {                               // the start's flags
            let x = dc + fx, base = World.duneTop - 0.5
            p.px(x, base, 0.5, 5, 0x6E747A); p.px(x + 0.5, base + 3.5, 2, 1.5, k == 0 ? Az.red : 0x3A6AC8)
        }
        guard w.theme == .alpine, let st = w.slideT, st > Director.slideCrouch else { return }
        let cx = dc - World.fixedX[.dune]! + w.claudeX
        if w.slideLand == nil {
            let u = w.claudeX - World.fixedX[.dune]! - foot - Alpine.kickerTo
            if u < 0 || u > 26 {                                                                                  // spray behind the board
                let gy = World.lift(w.claudeX)
                for j in 0..<6 {
                    let a = CGFloat((st * 3 + Double(j) / 6).truncatingRemainder(dividingBy: 1))
                    p.px((cx - 8 - a * 10).rounded(), (gy + a * 3 * CGFloat(1 + j % 2)).rounded(), 1, 1, 0xFFFFFF, 0.85 * (1 - a))
                }
            }
        } else if let l = w.slideLand, l < 0.7 {                                                                  // the landing puff
            let u = CGFloat(l / 0.7)
            for j in 0..<8 { let s: CGFloat = j % 2 == 0 ? -1 : 1; p.px((cx + s * (3 + CGFloat(j) * 1.5) * u).rounded(), (1 + CGFloat(j % 3) * u * 2).rounded(), 1.5, 1.5, 0xFFFFFF, 0.8 * (1 - u)) }
        }
        if w.slideTumble, let l = w.slideLand, l < 1.6 {                                                         // a sparkle after the trick
            for j in 0..<4 {
                let a = Double(j) / 4 * 2 * .pi + l * 3, r = 12 + CGFloat(l) * 3
                let s = Int(l * 8 + Double(j)) % 2 == 0
                p.px((cx + CGFloat(cos(a)) * r).rounded(), (14 + CGFloat(sin(a)) * 7).rounded(), s ? 1 : 0.5, s ? 1 : 0.5, 0xFFF4B0, CGFloat(1 - l / 1.6))
            }
        }
    }

    /// The cable car: the lower station (a hut under snow with its big wheel), the line up to a lattice tower, and
    /// the red cabin, parked in the station, or riding with Claude's face in its window.
    private static func cableCar(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let sx = x0 + Alpine.station, tx = x0 + Alpine.tower
        put(p, pixelArt("a.tower", 7, 28) { x, y in                                                               // the tower
            let yu = 27 - y
            if yu >= 25 { return x >= 1 && x <= 5 ? (yu == 27 ? Az.snow : 0x4A505A) : nil }
            let half = 3 - Double(yu) * 0.06
            guard abs(Double(x) - 3) <= half + 0.5 else { return nil }
            if abs(Double(x) - 3) > half - 0.5 { return x < 3 ? 0x8A929C : 0x5A606A }
            if yu % 5 == 0 { return 0x6E747A }
            return x - 1 == ((yu / 5) % 2 == 0 ? yu % 5 - 1 : 4 - yu % 5) ? 0x6E747A : nil                     // zigzag braces
        }, tx - 3.5)
        p.px(tx - 1, 26, 2, 2, 0x2A2E36); p.px(tx - 0.5, 26.5, 1, 1, 0x8A929C)
        for x in stride(from: sx + 6, to: tx, by: 1) { p.px(x, (Alpine.cableY(x - x0) * 2).rounded() / 2, 1, 0.5, 0x2A2E36) }   // the line
        put(p, pixelArt("a.station", 30, 22) { x, y in                                                            // the station
            let yu = 21 - y
            if yu >= 19 { return x >= 2 && x <= 27 ? (yu == 21 ? Az.snow : yu == 20 ? Az.snowMid : 0x4A3020) : nil }   // roof under snow
            if yu >= 17 { return x >= 0 && x <= 29 ? (yu == 18 ? Az.snow : 0x5A3A24) : nil }
            if x >= 6 && x <= 23 && yu >= 2 && yu <= 15 { return nil }                                            // the open bay
            guard x >= 2 && x <= 27 else { return nil }
            if yu < 2 { return (x + yu) % 4 == 0 ? 0x6A6A70 : 0x8A8A90 }
            return yu % 2 == 0 ? Az.log : Az.logLo
        }, sx - 15)
        p.px(sx - 9, 2, 18, 14, 0x2A2420)                                                                         // inside the bay
        let spin = Int(t * 3) % 2
        p.px(sx + 4, 21, 5, 5, 0x3A3E46); p.px(sx + 5, 22, 3, 3, 0x8A929C); p.px(sx + 6 + CGFloat(spin) * 0.5 - 0.25, 22.5, 0.5, 2, 0x3A3E46)   // the bullwheel
        let cabX = w.roverX.map { x0 + $0 } ?? sx, ride = w.roverX != nil
        let cy = ride ? Alpine.cableY(cabX - x0) : 15, sway = ride ? CGFloat(sin(t * 2)) * 0.5 : 0
        if !ride { p.px(sx - 9, 15, 18, 0.5, 0x6E747A) }                                                          // the rail in the station
        p.px(cabX - 0.5, cy - 3, 1, 3, 0x4A505A); p.px(cabX - 1.5, cy - 0.5, 3, 1, 0x4A505A)                     // grip and hanger
        let top = cy - 3, cx = (cabX + sway).rounded()
        p.px(cx - 6, top - 10, 12, 10, Az.red); p.px(cx - 6, top - 1, 12, 1, 0xE8564A); p.px(cx - 6, top - 10, 12, 1, Az.redLo)   // the cabin
        p.px(cx - 5, top - 7, 10, 5, 0x9FD8F0, 0.9); p.px(cx - 5, top - 3, 10, 0.5, 0xFFFFFF, 0.6); p.px(cx - 0.5, top - 7, 1, 5, Az.redLo)
        if ride { face(p, cx - 5, top - 7, w: 10, h: 5) }
    }

    /// The sleeping spot: an orange expedition tent, guy lines to stakes, snow drifted round its foot.
    private static func expeditionTent(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let sd = shake(w, .tent)
        put(p, pixelArt("a.tent", 44, 15) { x, y in
            let yu = 14 - y, fx = Double(x) - 21.5
            let top = 14 - fx * fx / 34
            guard Double(yu) <= top else { return nil }
            if yu < 2 { return Az.snow }                                                                         // drift at its foot
            if abs(fx) < 4 && Double(yu) < 10 - abs(fx) * 0.5 { return 0x7A2E14 }                               // the door
            if abs(fx + 9) < 0.6 || abs(fx - 9) < 0.6 || abs(fx) < 0.6 && yu > 10 { return 0x2A2E36 }            // poles
            if Double(yu) > top - 1 { return fx < 0 ? 0xF8A04A : 0xD86A20 }
            return fx < -6 ? 0xF0883A : fx > 8 ? 0xC85A1A : 0xE8742A
        }, cx - 22 + sd)
        for (s, len) in [(-1.0, 8.0), (1, 8)] as [(CGFloat, CGFloat)] {                                           // guy lines
            for k in 0..<Int(len) { p.px(cx + s * (20 + CGFloat(k)) + sd, 8 - CGFloat(k), 1, 0.5, 0xE8E4D8, 0.6) }
            p.px(cx + s * 28 + sd, 0, 1, 1.5, 0x6E747A)
        }
        sleepState(p, cx + sd, w, t, top: 14, faceY: 3)
    }

    /// The friend here: a snow hare, white with grey ear tips; it hops, and naps curled up by the fire.
    static func snowHare(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool, _ t: Double) {
        let white: UInt32 = 0xF4F8FC, shade: UInt32 = 0xC8D4E4, tip: UInt32 = 0x6E6E7A
        if sleeping {
            p.px(x - 4, 0, 8, 3.5, white); p.px(x - 4, 0, 8, 1, shade); p.px(x - 3, 3.5, 6, 0.5, white)
            p.px(x + 2, 3, 3, 1, white); p.px(x + 4, 3, 1, 1, tip)                                                // ears laid back
            p.px(x + 2.5, 1.5, 1, 0.5, 0x3A3A44)                                                                  // a closed eye
            return
        }
        let hop: CGFloat = moving ? (step ? 1.5 : 0) : 0
        p.px(x - 3, hop, 6, 4, white); p.px(x - 3, hop, 6, 1, shade)
        p.px(x - 3.5 * d - (d > 0 ? 0 : 1), 1 + hop + wag * 0.3, 1.5, 1.5, white)                                 // tail puff
        let hx = d > 0 ? x + 2 : x - 5
        p.px(hx, 2.5 + hop, 3, 3, white); p.px(hx + (d > 0 ? 2 : 0), 3.5 + hop, 0.8, 0.8, 0x1A1418); p.px(hx + (d > 0 ? 3 : -0.5), 3 + hop, 0.6, 0.6, 0xE88FA6)
        p.px(hx + (d > 0 ? 0.5 : 1.5), 5.5 + hop, 0.8, 3, white); p.px(hx + (d > 0 ? 1.5 : 0.5), 5.5 + hop, 0.8, 2.5, shade)   // ears
        p.px(hx + (d > 0 ? 0.5 : 1.5), 8 + hop, 0.8, 0.5, tip); p.px(hx + (d > 0 ? 1.5 : 0.5), 7.5 + hop, 0.8, 0.5, tip)
    }

    /// The bird's role here: an alpine chough, black with a yellow beak and red legs.
    static func chough(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        let c: UInt32 = 0x1A1A22
        p.px(x, y + 1, 3.5, 1.5, c); p.px(x + 3, y + 1.8, 1.5, 1.5, c); p.px(x + 4.5, y + 2.2, 1, 0.6, 0xF2C14E); p.px(x + 3.5, y + 2.5, 0.5, 0.5, 0xE8ECF4)
        p.px(x - 1.5, y + 1.2, 1.5, 0.8, c)
        if flying { p.px(x - 1, y + (up ? 2.5 : 0.2), 4, 0.8, c) } else { p.px(x + 1, y, 0.5, 1, 0xD8342C); p.px(x + 2.5, y, 0.5, 1, 0xD8342C) }
    }

    /// Snow falling, drifting; now and then a gust drives it sideways with streaks of wind.
    static func alpineSnow(_ p: Pen, _ b: CGRect, _ t: Double) {
        let g = t.truncatingRemainder(dividingBy: 23), gust = g < 4 ? CGFloat(sin(g / 4 * .pi)) : 0
        for i in 0..<34 {
            let u = (t * (0.05 + Double(i % 3) * 0.015) + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            let x = (b.minX + CGFloat(i) * 29.5 + CGFloat(sin(t * 0.8 + Double(i))) * 4 + gust * CGFloat(u) * 60).truncatingRemainder(dividingBy: b.width)
            p.px(x.rounded(), (30 * CGFloat(1 - u)).rounded(), i % 4 == 0 ? 1 : 0.5, i % 4 == 0 ? 1 : 0.5, 0xFFFFFF, 0.85)
        }
        if gust > 0.05 {
            for i in 0..<9 {
                let u = CGFloat((t * 1.6 + Double(i) * 0.37).truncatingRemainder(dividingBy: 1))
                p.px(b.minX + u * b.width + CGFloat(i * 53 % 200), 6 + CGFloat(i * 7 % 20), 6 + CGFloat(i % 3) * 4, 0.5, 0xFFFFFF, 0.45 * gust)
            }
        }
    }
}
