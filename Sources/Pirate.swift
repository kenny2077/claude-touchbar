import CoreGraphics
import Foundation

// MARK: Pirate island, in big pixels (one texel = 1 pt) with selective outlines, lit from the upper left. The sky
// follows the real hour: dawn, a tropical day, a sunset, a moonlit night. The sea runs behind the island to the
// horizon, with far islands; the near sea fills the right third, waves washing up the beach. A chest half-buried in
// the sand, a palm tree, a hut on stilts under a palm-leaf roof, a hammock between two palms, a driftwood fire, an X
// to dig at, and the pirate ship moored at the shore. Dolphins leap, a far sail crosses the horizon, a bottle washes
// up now and then.

enum Pirate {
    /// For offline renders: CT_HOUR fixes the hour, CT_CLOCK the clock that drives the sea's events.
    private static let env = ProcessInfo.processInfo.environment
    private static let hourOverride = env["CT_HOUR"].flatMap(Double.init), clockOverride = env["CT_CLOCK"].flatMap(Double.init)
    static var hour: Double {
        if let h = hourOverride { return h }
        let c = Calendar.current.dateComponents([.hour, .minute], from: Date())
        return Double(c.hour ?? 12) + Double(c.minute ?? 0) / 60
    }
    static var clock: Double { clockOverride ?? Date().timeIntervalSinceReferenceDate }
    enum Light: String { case dawn, day, dusk, night }
    static var light: Light {
        let h = hour
        return h >= 5 && h < 8 ? .dawn : h >= 8 && h < 17 ? .day : h >= 17 && h < 20 ? .dusk : .night
    }
    /// Where the X is, on the open sand between the hut and the hammock.
    static let digX: CGFloat = 405
    static let shore: CGFloat = 680
}

private enum Pz {
    static let sand: UInt32 = 0xE6CC92, sandHi: UInt32 = 0xF4E0B0, sandLo: UInt32 = 0xC8AA70, wet: UInt32 = 0xB8975E
    static let wood: UInt32 = 0x6A4422, woodHi: UInt32 = 0x8A5A2A, woodLo: UInt32 = 0x4A2E16
    static let thatch: UInt32 = 0xC9A24A, thatchHi: UInt32 = 0xE0C068, thatchLo: UInt32 = 0xA8862E
    static let frond: UInt32 = 0x3F7A34, frondHi: UInt32 = 0x6AAA4A, frondLo: UInt32 = 0x2E5E28
    static let sail: UInt32 = 0xE8DCC0, sailHi: UInt32 = 0xF6EEDC, sailLo: UInt32 = 0xC8B898
}

extension Scenery {
    // MARK: The world

    static func pirate(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, now = Pirate.clock, shore = x0 + Pirate.shore
        pirateSky(p, x0, light, now)
        farSea(p, x0, light, t, now)
        // The beach: sand with soft mounds, shells, a starfish, tufts of grass; darker where the waves reach.
        put(p, sprite("p.beach", Pirate.shore + 14, 4) { q in
            for x in 0..<Int(Pirate.shore) + 14 {
                let fx = Double(x), wetK = max(0, (fx - Double(Pirate.shore) + 30) / 30)
                let mound = max(0, 1.6 * sin(fx * 0.045) + 0.8 * sin(fx * 0.11)) * (fx > 560 ? 0.3 : 1)
                let top = 1 + Int(mound.rounded())
                for y in 0..<top {
                    var c = y == top - 1 ? Pz.sandHi : hash3(x, y, 3) % 5 == 0 ? Pz.sandLo : Pz.sand
                    if wetK > 0.5 { c = y == top - 1 ? 0xC8A86E : Pz.wet }
                    q.px(CGFloat(x), CGFloat(y), 1, 1, c)
                }
                if hash3(x, 9, 9) % 37 == 0 && wetK == 0 { q.px(CGFloat(x), CGFloat(top), 1, 1, [0xF2C8C0, 0xF4F1EA, 0xE8A880][Int(hash3(x, 1, 1) % 3)]) }   // shells
                if hash3(x, 7, 7) % 61 == 0 && wetK == 0 && fx > 60 {                                               // grass tufts
                    q.px(CGFloat(x), CGFloat(top), 1, 2, 0x7A9A4A); q.px(CGFloat(x) + 1, CGFloat(top), 1, 1.5, 0x5E8A3A); q.px(CGFloat(x) - 1, CGFloat(top), 1, 1, 0x8AAA5A)
                }
            }
            for (sx, c) in [(212.0, 0xE8803A), (590, 0xE8603A)] as [(CGFloat, UInt32)] {                          // starfish
                q.px(sx, 1, 3, 1, c); q.px(sx + 1, 0, 1, 3, c); q.px(sx + 1, 1, 1, 1, shade(c, 1.2))
            }
        }, x0, -1)
        nearSea(p, x0, shore, light, t, now)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Tall: a palm tree with coconuts.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        palmTree(p, tx, 0.15, dx, t, coconuts: true)
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 16) }
        hut(p, x0 + X[.cottage]!, w, t, light)
        xMarks(p, x0 + Pirate.digX, w, t)
        hammock(p, x0 + X[.tent]!, w, t, light)
        driftwoodFire(p, x0 + X[.campfire]!, w, t)
        shipRigging(p, x0 + X[.ship]!, w, t)
    }

    /// The sky for the hour, with the sun or the moon, clouds by day, stars by night.
    private static func pirateSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ now: Double) {
        let stops: [UInt32]
        switch light {
        case .dawn: stops = [0x4A5A9A, 0x9A8AB8, 0xF0A8A0, 0xFFD2A4]
        case .day: stops = [0x2E7ED8, 0x4E9CE4, 0x8AC8F0, 0xCDEBF6]
        case .dusk: stops = [0x2A2A5A, 0x7A4A7A, 0xE87A5A, 0xFFB65A]
        case .night: stops = [0x04081A, 0x0A1430, 0x14224A, 0x1E3060]
        }
        put(p, sprite("p.sky.\(light.rawValue)", 1004, 30) { q in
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
        switch light {
        case .dawn: disc(x0 + 90, 10, 3.5, 0xFFD8A8, 0xFFC0A0, 0.3)
        case .day: disc(x0 + 560, 25, 2.5, 0xFFFCEC, 0xFFF6D0, 0.25)
        case .dusk: disc(x0 + 930, 9, 4.5, 0xFFA848, 0xFF8A3A, 0.35)
        case .night:
            for i in 0..<26 {
                let tw = Int(now * 1.3 + Double(i) * 2.7) % 6 != 0
                p.px(x0 + CGFloat(hash3(i, 4, 4) % 1000), 12 + CGFloat(hash3(i, 5, 5) % 17), 0.5, 0.5, 0xE8ECF4, tw ? 0.75 : 0.25)
            }
            disc(x0 + 860, 23, 2.5, 0xF2F0E4, 0xC8D4F0, 0.18)
            p.px(x0 + 859, 23, 1, 1, 0xD8D6CA); p.px(x0 + 861, 22, 1, 1, 0xD8D6CA)                                     // its seas
        }
        if light != .night {                                                                                      // clouds
            let (c1, c2): (UInt32, UInt32) = light == .day ? (0xFFFFFF, 0xD8E6F2) : light == .dawn ? (0xFCE0E0, 0xD8A8B8) : (0xFFC8A0, 0xC87A7A)
            for k in 0..<4 {
                let len = CGFloat([26, 18, 34, 22][k]), y = CGFloat([22, 26, 19, 24][k])
                let cx = x0 + CGFloat((now * [1.2, 0.8, 1.5, 1.0][k] + Double(k) * 271).truncatingRemainder(dividingBy: 1100)) - 50
                p.px(cx, y, len, 1.5, c2); p.px(cx + 2, y + 1, len - 4, 1.5, c1)
                p.px(cx + len * 0.2, y + 2.5, len * 0.35, 1.5, c1); p.px(cx + len * 0.5, y + 2, len * 0.3, 1.5, c1)
            }
        }
    }

    private static func seaColors(_ light: Pirate.Light) -> (deep: UInt32, mid: UInt32, shallow: UInt32, line: UInt32, glint: UInt32) {
        switch light {
        case .dawn: return (0x4A5A8A, 0x6A7AA8, 0x7AA8B8, 0xF0B8A8, 0xFFE0D0)
        case .day: return (0x1E6A9A, 0x2A84B4, 0x3ABAB8, 0x9AD8EC, 0xFFFFFF)
        case .dusk: return (0x4A3A6A, 0x6A4A7A, 0x5A8A9A, 0xF0A060, 0xFFD0A0)
        case .night: return (0x0C1834, 0x12244A, 0x1E4A6A, 0x2A3A68, 0xC8D4F0)
        }
    }

    /// The open sea behind the island, out to the horizon: glints, two far islands, and now and then a far sail.
    private static func farSea(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double, _ now: Double) {
        let c = seaColors(light)
        p.px(x0, 0, 1004, 7, c.deep); p.px(x0, 5, 1004, 2, c.mid); p.px(x0, 6.5, 1004, 0.5, c.line)
        let isle: UInt32 = light == .night ? 0x0A1228 : light == .day ? 0x6A9AB0 : 0x6A5A7A
        p.poly([(x0 + 130, 7), (x0 + 150, 10), (x0 + 170, 11), (x0 + 195, 9), (x0 + 215, 7)], isle)
        p.poly([(x0 + 440, 7), (x0 + 452, 9), (x0 + 466, 8.5), (x0 + 478, 7)], isle)
        for k in 0..<14 {
            let gx = (CGFloat(k) * 73 + CGFloat(t * 2)).truncatingRemainder(dividingBy: 1004)
            p.px(x0 + gx, 3 + CGFloat(k % 3), 2 + CGFloat(k % 2), 0.4, c.glint, 0.35 + 0.2 * CGFloat(sin(t * 1.5 + Double(k))))
        }
        if light == .night {                                                                                     // moonlight on the water
            for k in 0..<6 { p.px(x0 + 856 + CGFloat(hash3(k, Int(now * 2), 1) % 5) - 2, 6 - CGFloat(k), 3 - CGFloat(k) * 0.3, 0.4, 0xE8ECF4, 0.6) }
        }
        let ph = now.truncatingRemainder(dividingBy: 240)                                                         // a far sail
        if ph < 120 {
            let sx = x0 - 20 + CGFloat(ph / 120) * 1044, col: UInt32 = light == .night ? 0x2A3A5A : 0x5A6A80
            p.px(sx - 3, 7, 6, 1, col); p.px(sx, 8, 0.5, 4, col); p.px(sx - 2, 9, 2, 2.5, col); p.px(sx + 0.5, 9, 2, 2, col)
        }
    }

    /// The near sea off the beach: shallow turquoise turning deep, rows of waves rolling in, foam washing up the sand;
    /// a dolphin now and then; a bottle washed up now and then.
    private static func nearSea(_ p: Pen, _ x0: CGFloat, _ shore: CGFloat, _ light: Pirate.Light, _ t: Double, _ now: Double) {
        let c = seaColors(light), right = x0 + 1004
        var x = shore - 4
        while x < right {
            let k = min(1, (x - shore) / 90)
            p.px(x, 0, 2, 4.5, k < 0.3 ? c.shallow : k < 0.7 ? c.mid : c.deep); x += 2
        }
        p.px(shore - 4, 4.3, right - shore + 4, 0.5, c.line)
        for row in 0..<3 {                                                                                       // waves rolling in
            for k in 0..<7 {
                let span = right - shore - 10
                let wx = right - 6 - (CGFloat(k) * 47 + CGFloat(row) * 19 + CGFloat(t * (6 + Double(row) * 2))).truncatingRemainder(dividingBy: span)
                p.px(wx, 1.2 + CGFloat(row) * 1.2, 4 - CGFloat(row), 0.5, c.glint, 0.55 - CGFloat(row) * 0.1)
            }
        }
        let wash = (t * 0.2).truncatingRemainder(dividingBy: 1)                                                     // foam up the sand
        let reach = CGFloat(sin(wash * .pi)) * 16
        p.px(shore - 2 - reach, 0, reach + 4, 1, c.shallow, 0.7); p.px(shore - 3 - reach, 0.6, 3, 0.6, 0xF4F1EA, 0.8)
        let dph = now.truncatingRemainder(dividingBy: 23)                                                          // a dolphin
        if dph < 1.6 {
            let k = dph / 1.6, dx = shore + 120 + CGFloat(hash3(Int(now / 23), 2, 2) % 160)
            let bx = dx + CGFloat(k) * 22, by = 2 + CGFloat(sin(k * .pi)) * 9, up = k < 0.5
            let body: UInt32 = light == .night ? 0x3A4A66 : 0x6A8AA8
            p.px(bx - 3, by, 6, 1.5, body); p.px(bx - 2, by - 0.3, 4, 0.6, 0xC8D8E4)                                  // body, belly
            p.px(bx + (up ? 2.5 : 3), by + (up ? 1.2 : -0.2), 1.5, 1, body)                                           // snout
            p.px(bx - 0.5, by + 1.5, 1.2, 1.2, body); p.px(bx - 4.5, by + (up ? -0.5 : 1), 1.5, 1.2, body)           // fin, tail
            if k < 0.15 || k > 0.85 { p.px((k < 0.5 ? dx : dx + 22) - 2, 4, 4, 1.5, 0xF4F1EA, 0.7) }                 // splash
        }
        let bph = now.truncatingRemainder(dividingBy: 150)                                                         // a bottle
        if bph < 46 {
            let k = bph < 3 ? CGFloat(bph / 3) : bph > 43 ? CGFloat((46 - bph) / 3) : 1
            let bx = shore + 10 - k * 24
            p.px(bx, 0.4, 4, 1.4, 0x3A8A5A, 0.85); p.px(bx + 4, 0.7, 1, 0.8, 0x8A6A4A); p.px(bx + 0.8, 0.8, 2, 0.6, 0xF4E8C8)
        }
    }

    /// A palm tree: a ringed trunk curving by `lean`, drooping fronds with leaflets that sway, coconuts.
    private static func palmTree(_ p: Pen, _ x: CGFloat, _ lean: CGFloat, _ dx: CGFloat, _ t: Double, coconuts: Bool) {
        for k in 0..<12 {
            let kx = x - 1.5 + lean * CGFloat(k * k) * 0.1 + dx * CGFloat(k) / 11, y = CGFloat(k) * 2
            p.px(kx, y, 3, 2, 0x8A6A44); p.px(kx, y, 1, 2, 0xA8865A); p.px(kx + 2, y, 1, 2, 0x6A4A2E)
            p.px(kx, y + 1.5, 3, 0.5, 0x5A3E26)                                                                    // rings
        }
        let cx = x + lean * 12.1 + dx, cy: CGFloat = 24
        for (i, a) in [-168.0, -140, -112, -68, -40, -12, -90].enumerated() {
            let sway = sin(t * 0.8 + Double(i)) * 3, ang = (a + sway) * .pi / 180, n = i == 6 ? 4 : 8
            for k in 0..<n {
                let r = CGFloat(k) * 1.7
                let fx = (cx + r * CGFloat(cos(ang))).rounded(), fy = (cy + r * CGFloat(-sin(ang)) * 0.55 - CGFloat(k * k) * 0.13).rounded()
                p.px(fx, fy, 1.5, 1, Pz.frond)
                if k > 0 && k < n - 1 {
                    p.px(fx - 0.5, fy - 1, 1, 1, Pz.frondLo); p.px(fx + 1, fy - 1, 1, 1, Pz.frondLo)               // leaflets
                    p.px(fx, fy + 0.5, 1, 0.5, Pz.frondHi)
                }
            }
        }
        if coconuts { for (ox, oy) in [(-1.5, 22.5), (0.5, 21.8), (2, 22.8)] as [(CGFloat, CGFloat)] { p.px(cx + ox, oy, 2, 2, 0x5A3E22); p.px(cx + ox, oy + 1.5, 1, 0.5, 0x8A6A3A) } }
    }

    /// Home: a hut on stilts: plank walls, a roof of palm leaves in layers, shutters, a rope ladder, a net with floats.
    private static func hut(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let hx = cx - 32, hd = shake(w, .cottage)
        put(p, pixelArt("p.hut", 72, 27) { x, y in
            let l = x - 4
            if y >= 24 { return [8, 9, 30, 31, 58, 59, 66, 67].contains(x) ? (x % 2 == 0 ? Pz.woodHi : Pz.woodLo) : (y == 25 && x > 9 && x < 58 && (x + y) % 6 == 0 ? Pz.woodLo : nil) }   // stilts, braces
            if y >= 22 { return x >= 4 && x <= 70 ? (y == 22 ? Pz.woodHi : Pz.wood) : nil }                       // the floor
            if y <= 10 {                                                                                         // the roof
                let half = 12 + Double(y) * 2.6
                guard abs(Double(x) + 0.5 - 37) <= half else { return nil }
                if y == 10 && x % 2 == 0 { return nil }                                                           // ragged edge
                if y == 0 { return Pz.thatchLo }
                return y % 3 == 0 ? Pz.thatchLo : Double(x) < 37 - half + 3 + Double(y % 3) ? Pz.thatchHi : (x + y) % 5 == 0 ? Pz.thatchLo : Pz.thatch
            }
            guard x >= 6 && x <= 68 else { return nil }
            if (l >= 30 && l <= 40) || (l >= 44 && l <= 54) {                                                    // windows
                if y >= 12 && y <= 20 { return l == 30 || l == 40 || l == 44 || l == 54 || y == 12 || y == 20 ? Pz.woodLo : 0x1C2430 }
            }
            if (l == 28 || l == 29 || l == 41 || l == 42 || l == 55 || l == 56) && y >= 12 && y <= 20 { return y % 2 == 0 ? Pz.woodHi : Pz.wood }   // shutters
            if x == 6 || x == 68 { return Pz.woodLo }
            return x % 4 == 0 ? 0x7A5A3A : x % 4 == 1 ? 0xA8885A : 0x9A7A4A                                     // boards
        }, hx - 4)
        p.px(hx + 12 + hd, 4, 10, 11, w.doorOpen ? 0x1A1210 : 0x6A4A2A)                                          // the door
        if !w.doorOpen { p.px(hx + 12 + hd, 4, 1, 11, 0x8A6440); p.px(hx + 19 + hd, 9, 1.5, 1.5, 0xC8A86A) }
        for k in 0..<3 { p.px(hx + 13, 0.5 + CGFloat(k) * 1.2, 8, 0.4, 0xC8A86A) }                               // rope ladder
        p.px(hx + 13, 0, 0.5, 4, 0xC8A86A); p.px(hx + 20.5, 0, 0.5, 4, 0xC8A86A)
        for k in 0..<5 { p.px(hx + 58 + CGFloat(k) * 1.4, 7, 0.4, 7, 0x8A7A5A, 0.8) }                            // a net
        for k in 0..<4 { p.px(hx + 58, 8 + CGFloat(k) * 1.6, 6, 0.4, 0x8A7A5A, 0.8) }
        p.px(hx + 59, 9, 1.5, 1.5, 0xE8803A); p.px(hx + 62, 11, 1.5, 1.5, 0x5AB89A)                              // floats
        homeState(p, hx, w, t, windows: [30, 44], chimney: (44, 25))
        if light == .night || light == .dusk || w.lit {                                                         // a lantern by the door
            p.px(hx + 25, 12, 1.5, 2, 0xF2C14E); p.px(hx + 23.5, 11, 4.5, 4, 0xF2C14E, 0.18)
        } else { p.px(hx + 25, 12, 1.5, 2, 0x8A7A4A) }
    }

    /// The hiding spot: a treasure chest half-buried in the sand, its lid not quite shut, a shovel stuck beside it.
    static func pirateChest(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("p.chest", 34, 18) { x, y in
            let mound = 3.5 - abs(Double(x) - 15) * 0.16
            if Double(17 - y) < mound { return y == Int((17 - mound).rounded(.up)) ? Pz.sandHi : Pz.sand }       // sand
            if x >= 29 && x <= 30 { return y < 4 ? (x == 29 ? 0x8A6A44 : 0x6A4A2E) : y < 6 ? 0x5A3E26 : y < 12 ? (x == 29 ? 0x9AA4B0 : 0x6E7884) : nil }   // shovel
            guard x >= 5 && x <= 26 && y >= 4 else { return nil }
            if y <= 6 {                                                                                         // the domed lid
                if y == 4 && (x <= 6 || x >= 25) { return nil }
                if x == 9 || x == 10 || x == 21 || x == 22 { return 0x4A4E56 }
                return y == 4 ? Pz.woodHi : Pz.wood
            }
            if y == 7 { return x % 3 == 0 ? 0xFFE07A : 0xC89A30 }                                                 // gold showing
            if x == 9 || x == 10 || x == 21 || x == 22 { return y % 3 == 0 ? 0x9AA4B0 : 0x4A4E56 }               // iron bands
            if x >= 14 && x <= 17 && y >= 8 && y <= 10 { return y == 10 && (x == 15 || x == 16) ? 0x2A1A10 : 0xE8C25A }   // the lock
            return y % 2 == 0 ? Pz.wood : 0x7A4E26
        }, cx - 17 + dx)
        if Int(t * 0.7) % 4 == 0 { p.px(cx - 8 + CGFloat(Int(t * 3) % 12) + dx, 11, 1, 1, 0xFFFBE0, 0.9) }             // a glint
    }

    /// The X on the sand, and the dig: a hole that deepens, sand flying onto a pile, then what Claude finds; one
    /// time in twenty a little chest of gold that glows.
    private static func xMarks(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        guard let d = w.digT else {
            for k in 0..<5 { let o = CGFloat(k) - 2; p.px(x + o - 0.5, 0.6 + CGFloat(k) * 0.3, 1, 0.5, 0xC83A2A); p.px(x - o - 0.5, 0.6 + CGFloat(k) * 0.3, 1, 0.5, 0xC83A2A) }
            return
        }
        let gold = w.digFind == 2, fill = gold ? digFillGold : digFill
        let open = CGFloat(min(1, d / digStrokes)) * CGFloat(1 - seg(d, fill, fill + 0.8))
        let pile = max(open, CGFloat(1 - seg(d, fill, fill + 1)))
        p.px(x + 6, 0, 3 + 4 * pile, 1 + 2 * pile, Pz.sand); p.px(x + 7, 1 + 2 * pile, 2 + 2 * pile, 0.6, Pz.sandHi)   // the pile
        if open > 0 {
            p.c.setFillColor(rgb(0x6A4A2A)); p.c.fillEllipse(in: CGRect(x: x - 4 * open, y: p.groundY - 1.2 * open, width: 8 * open, height: 2 * open))
            p.px(x - 4 * open, 0, 8 * open, 0.4, Pz.wet)
        }
        if d < digStrokes && (d.truncatingRemainder(dividingBy: 0.8)) > 0.45 {                                      // sand flying
            let k = CGFloat((d.truncatingRemainder(dividingBy: 0.8) - 0.45) / 0.35)
            for j in 0..<4 { p.px(x + 2 + k * (4 + CGFloat(j)), 1 + CGFloat(sin(Double(k) * .pi)) * (3 + CGFloat(j)), 1, 1, Pz.sand, 1 - k * 0.5) }
        }
        if gold && d > digStrokes && open > 0.3 {                                                              // the gold
            p.px(x - 3, 0.5, 6, 1.5, 0x7A4A22); p.px(x - 3, 2, 6, 0.6, 0xFFD84A)
            let g = CGFloat(seg(d, digStrokes, digStrokes + 0.4)) * open
            p.px(x - 2, 2, 4, 14, 0xFFE07A, 0.16 * g); p.px(x - 0.5, 2, 1, 16, 0xFFF4C0, 0.3 * g)
            for k in 0..<6 {
                let u = CGFloat((t * 0.8 + Double(k) / 6).truncatingRemainder(dividingBy: 1))
                p.px(x - 3 + CGFloat(k), 3 + u * 12, 0.6, 0.6, 0xFFF4C0, g * (1 - u))
            }
        }
    }

    /// The sleeping spot: a striped hammock slung between two palms, swinging a little; a lantern on one.
    private static func hammock(_ p: Pen, _ sc: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let sd = shake(w, .tent)
        palmTree(p, sc - 24, -0.3, 0, t + 1, coconuts: false); palmTree(p, sc + 23, 0.3, 0, t + 2, coconuts: false)
        let sag = 6 + CGFloat(sin(t * 0.9)) * 0.5
        var k: CGFloat = 0
        while k <= 40 {
            let u = k / 40, y = (12 - sag * 4 * u * (1 - u)).rounded()
            p.px(sc - 20 + k + sd, y - 1, 1, 2, Int(k / 2) % 2 == 0 ? 0xC8302A : 0xE8D8B0)
            p.px(sc - 20 + k + sd, y - 1.5, 1, 0.5, 0x8A6A44)
            k += 1
        }
        p.px(sc - 22 + sd, 11, 2, 0.5, 0x8A6A44); p.px(sc + 20 + sd, 11, 2, 0.5, 0x8A6A44)                          // ropes
        let lit = w.reading || light == .night || light == .dusk
        p.px(sc + 23, 13, 2, 3, lit ? 0xF2C14E : 0x8A7A4A); p.px(sc + 23, 16, 2, 0.5, 0x3A2A1A)
        if lit { p.px(sc + 21, 11.5, 6, 6, 0xF2C14E, 0.18) }
        sleepState(p, sc - 4, w, t, top: 12, faceY: 7)
    }

    /// The warm spot: a ring of stones, wood crossed (bleached driftwood on the beach), a fire of flickering columns, sparks.
    static func driftwoodFire(_ p: Pen, _ fc: CGFloat, _ w: WorldState, _ t: Double, wood: (UInt32, UInt32) = (0xB8A890, 0x9A8A74)) {
        let bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1, a: CGFloat = bright ? 1 : dimFlameAlpha + 0.15
        p.px(fc - 16, -1, 32, 1.5, 0xE8663D, bright ? 0.35 : 0.2)
        for i in 0..<7 {                                                                                        // driftwood
            let k = CGFloat(i)
            p.px(fc - 14 + k * 3, k * 0.8, 4, 2, i % 2 == 0 ? wood.0 : wood.1)
            p.px(fc + 10 - k * 3, k * 0.8, 4, 2, i % 2 == 0 ? wood.1 : wood.0)
        }
        let fr = Int(t * 8)
        for k in -5...5 {                                                                                       // the flames
            let kk = CGFloat(k), base = (bright ? 15 : 10) * (1 - (kk / 6) * (kk / 6))
            let h = max(1, (base * (0.75 + 0.25 * CGFloat(hash3(k + 9, fr, 3) % 5) / 4)).rounded())
            p.px(fc + kk - 0.5, 2, 1, h, 0xD9532B, a)
            if h > 3 { p.px(fc + kk - 0.5, 2, 1, h - 2.5, 0xF2A33C, a) }
            if h > 6 && abs(k) < 3 { p.px(fc + kk - 0.5, 2, 1, h - 6, 0xF7D06B, a) }
        }
        for (sx, sw, sh, col) in [(-20.0, 5.0, 3.0, 0x7A766E), (-25, 4, 2, 0x8A867E), (15, 5, 3, 0x8A867E), (20, 4, 2, 0x6E6A64)] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
            p.px(fc + sx, 0, sw, sh, col); p.px(fc + sx, sh - 0.5, sw - 1, 0.5, shade(col, 1.25))                  // stones
        }
        let period = bright ? 0.9 : 2.5, u = (t.truncatingRemainder(dividingBy: period)) / period
        p.px(fc + CGFloat(sin(t * 5)) * 3, 17 + CGFloat(u) * 8, 0.6, 0.6, 0xF7D06B, 1 - CGFloat(u))
    }

    /// The ship's masts, sails, flag and rigging (behind Claude); the hull is drawn in front (shipHull).
    private static func shipRigging(_ p: Pen, _ sx: CGFloat, _ w: WorldState, _ t: Double) {
        let sh = shake(w, .ship), x = sx + sh
        p.poly([(x - 47, 0.5), (x - 45, 0.5), (x - 33, World.shipDeck + 0.6), (x - 35, World.shipDeck + 0.6)], 0x8A6A44)   // gangplank
        p.px(x - 30, World.shipDeck - 0.5, 62, 1, 0x7A5230)                                                                  // the deck
        p.c.setStrokeColor(rgb(0x4A3A2A).copy(alpha: 0.8)!); p.c.setLineWidth(0.4)                                       // rigging
        for (a, b) in [((x + 6.8, 28.0), (x - 44, 12.0)), ((x + 6.8, 28), (x + 38, 13)), ((x - 19.5, 23), (x - 44, 12)), ((x - 19.5, 23), (x + 6.8, 26))] as [((CGFloat, CGFloat), (CGFloat, CGFloat))] {
            p.c.move(to: CGPoint(x: a.0, y: p.groundY - a.1)); p.c.addLine(to: CGPoint(x: b.0, y: p.groundY - b.1)); p.c.strokePath()
        }
        p.px(x + 6, 4, 2, 24, 0x6A4A2A); p.px(x + 6, 4, 0.6, 24, 0x8A6440)                                         // main mast
        p.px(x - 20, 4, 1.5, 19, 0x6A4A2A)                                                                         // foremast
        for (yx, yy, yw) in [(x - 6, 26.0, 26.0), (x - 7, 15, 28), (x - 28, 21, 18), (x - 28, 12.5, 18)] as [(CGFloat, CGFloat, CGFloat)] {
            p.px(yx, yy, yw, 0.8, 0x5A3E2A)                                                                       // yards
        }
        func sail(_ l: CGFloat, _ r: CGFloat, _ top: CGFloat, _ bottom: CGFloat, _ ph: Double) {
            let billow = 1.2 + 0.5 * CGFloat(sin(t * 0.9 + ph))
            var y = bottom
            while y < top {
                let u = (y - bottom) / (top - bottom), bulge = billow * CGFloat(sin(Double(u) * .pi))
                let left = (l + bulge).rounded(), right = (r + bulge).rounded()
                p.px(left, y, right - left, 1, Int(y - bottom) % 3 == 2 ? Pz.sailLo : Pz.sail)
                p.px(left, y, 1, 1, Pz.sailHi); p.px(right - 1, y, 1, 1, Pz.sailLo)
                y += 1
            }
        }
        sail(x - 4, x + 18, 25.5, 15.5, 0)
        p.px(x + 2, 18, 3, 2, 0xD8C8A0)                                                                           // a patch
        sail(x - 26, x - 12, 20.5, 13, 1.3)
        p.poly([(x - 44, 12.5), (x - 21, 22.5), (x - 23, 13)], Pz.sail)                                            // jib
        p.px(x + 4.5, 22, 5, 1.5, 0x5A3A1C); p.px(x + 4.5, 23.5, 5, 0.5, 0x7A5A30)                                 // crow's nest
        for k in 0..<8 {                                                                                         // the flag
            let fy = 27 + CGFloat(sin(t * 4 - Double(k) * 0.7)) * 0.5
            p.px(x + 8 + CGFloat(k), fy, 1, 3, 0x1A1410)
        }
        let fy0 = 27 + CGFloat(sin(t * 4 - 3 * 0.7)) * 0.5
        p.px(x + 10.5, fy0 + 1.4, 2, 1.2, 0xF4F1EA); p.px(x + 11, fy0 + 0.9, 1, 0.5, 0x1A1410)                     // skull
        p.px(x + 10, fy0 + 0.4, 0.6, 0.6, 0xF4F1EA); p.px(x + 12.4, fy0 + 0.4, 0.6, 0.6, 0xF4F1EA)                  // crossed bones
    }

    /// The ship's hull, drawn in front of Claude: planks lit from above, a gilt stripe, gun ports with cannon,
    /// a raised forecastle and a stern castle with windows and a lantern, the bowsprit, foam at the waterline.
    static func shipHull(_ p: Pen, _ sx: CGFloat, _ w: WorldState, _ t: Double) {
        let sh = shake(w, .ship), bob = (CGFloat(sin(t * 1.1)) * 0.5 * 2).rounded() / 2, light = Pirate.light
        let hx = sx - 44 + sh
        p.px(hx - 8, 10 + bob, 14, 0.8, 0x5A3E2A); p.px(hx - 8, 10.8 + bob, 4, 0.6, 0x5A3E2A)                    // bowsprit
        put(p, pixelArt("p.hull", 88, 14) { x, y in
            let yu = Double(13 - y), fx = Double(x)
            let top: Double = fx < 14 ? 10 : fx < 64 ? 8 : 13
            let bottom = 0.5 + max(0, abs(fx - 44) - 30) * 0.4
            guard yu <= top && yu >= bottom else { return nil }
            if fx < 4 && yu < 6 + fx { return nil }                                                               // the prow
            if yu == top { return Pz.woodHi }                                                                     // rails
            if yu == top - 1 { return Pz.woodLo }
            if fx >= 68 && fx <= 82 && yu >= 9 && yu <= 11 { return x % 4 == 0 || yu == 9 || yu == 11 ? Pz.woodHi : 0x3A4A5A }   // stern windows
            for gx in [20.0, 32, 44, 56] where fx >= gx && fx <= gx + 1 && (yu == 5 || yu == 6) { return yu == 6 ? 0x1A1008 : 0x2E2E34 }   // gun ports
            if yu == 4 { return 0xC9A25A }                                                                         // gilt stripe
            if yu <= 1 { return 0x3A2412 }
            let c: UInt32 = y % 2 == 0 ? Pz.wood : 0x5E3C1E
            return fx < 10 ? shade(c, 1.12) : c
        }, hx, bob)
        if light == .night || light == .dusk {                                                                   // the windows lit
            p.px(hx + 69, 9 + bob, 13, 3, 0xF2C14E, 0.55)
        }
        p.px(hx + 86, 13 + bob, 2, 2, 0xF2C14E, 0.6 + 0.3 * CGFloat(sin(t * 2))); p.px(hx + 86, 15 + bob, 2, 0.5, 0x3A2A1A)   // lantern
        let f = (t * 0.6).truncatingRemainder(dividingBy: 1)                                                     // foam
        for k in 0..<6 { p.px(hx + 10 + CGFloat(k) * 12 + CGFloat(f) * 6, 0.4, 3, 0.5, 0xF4F1EA, 0.5) }
    }

    /// The bird's role here: a parrot, red with blue and yellow wings and a long tail.
    static func parrot(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        if !flying {
            p.px(x, y, 2, 3, 0xD8302A); p.px(x + 0.5, y + 3, 2, 1.5, 0xD8302A); p.px(x + 2.5, y + 3.2, 0.8, 0.8, 0xE8C23D)   // body, head, beak
            p.px(x + 1.2, y + 3.6, 0.6, 0.6, 0xF4F1EA); p.px(x - 0.2, y + 0.5, 1, 2, 0x3A7AD8); p.px(x - 0.2, y + 0.5, 1, 0.6, 0xF2C14E)   // eye, wing
            p.px(x - 0.3, y - 2, 0.8, 2.2, 0x3A7AD8)                                                                // tail
            return
        }
        p.px(x, y, 3.5, 1.5, 0xD8302A); p.px(x + 3.5, y + 0.5, 1, 1, 0xE8C23D); p.px(x - 2, y + 0.3, 2, 0.6, 0x3A7AD8)
        p.px(x + 0.5, y + (up ? 1.5 : -1), 2.5, 1, 0x3A7AD8); p.px(x + 0.5, y + (up ? 2.5 : -1.5), 2.5, 0.5, 0xF2C14E)
    }

    /// The friend here: a crab, scuttling sideways, claws up when tapped.
    static func crab(_ p: Pen, _ x: CGFloat, moving: Bool, step: Bool, wag: CGFloat) {
        let c: UInt32 = 0xD8503A, hi: UInt32 = 0xF07050, lo: UInt32 = 0xA83A2A
        for (i, lx) in [x - 5, x - 4, x - 3, x + 2, x + 3, x + 4].enumerated() {
            p.px(lx, (moving && (i % 2 == 0) == step) ? 0.5 : 0, 1, 1.5, lo)                                      // legs
        }
        p.px(x - 4, 1.5, 8, 2.5, c); p.px(x - 3, 3.5, 6, 0.6, hi); p.px(x - 4, 1.5, 8, 0.5, lo)                     // shell
        p.px(x - 6.5, 2.5 + max(0, wag), 2.5, 2, c); p.px(x - 6.5, 4 + max(0, wag), 1, 0.6, hi)                     // claws
        p.px(x + 4, 2.5 + max(0, -wag), 2.5, 2, c); p.px(x + 5.5, 4 + max(0, -wag), 1, 0.6, hi)
        p.px(x - 1.5, 4, 0.6, 1.2, lo); p.px(x + 1, 4, 0.6, 1.2, lo)                                                // eye stalks
        p.px(x - 1.8, 5, 1, 1, 0xF4F1EA); p.px(x + 0.7, 5, 1, 1, 0xF4F1EA); p.px(x - 1.5, 5.2, 0.5, 0.5, 0x1A1410); p.px(x + 1, 5.2, 0.5, 0.5, 0x1A1410)
    }
}

/// Seconds into a dig: four strokes, a look, the find held up, the hole filled in.
let digStrokes = 3.2, digFill = 5.6, digFillGold = 6.4
