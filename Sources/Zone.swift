import CoreGraphics
import Foundation

// MARK: Extraction zone, in big pixels (one texel = 1 pt) with selective outlines, lit from the upper left. An
// abandoned industrial military area in grey-green, rust and concrete, with army green and hazard yellow. The sky
// follows the real hour: cold mist at dawn, an overcast day, a rust-red dusk, a dark night where the fire and the
// candles show. Far off, a dead factory (stacks, sheds), pylons and power lines, low fog. A rusting van to hide
// behind, a panel dormitory (its top-floor end room marked by the cult), a ritual circle, a Quonset hut (home), a
// checkpoint whose barrier lifts as Claude passes, supply crates, a radio post, a workbench and an armory display, a
// burning oil drum, the extraction gate; now and then an airdrop. Crows, a stray dog, drizzle, a far flare. The
// guns only ever sit in their cabinet.

/// Where things stand in the zone (stage points), and the timing of a search (seconds into it).
enum Zone {
    static let ritualX: CGFloat = 212, checkX: CGFloat = 372, crateX: CGFloat = 470, dropX: CGFloat = 532, radioX: CGFloat = 592
    static let benchX: CGFloat = 690, armoryX: CGFloat = 752
    static let lid = 0.6, find = 3.6, dropFall = 18.0
}

private enum Zz {
    static let olive: UInt32 = 0x5A6440, oliveHi: UInt32 = 0x707A52, oliveLo: UInt32 = 0x434A30
    static let rust: UInt32 = 0x8A4A2A, rustHi: UInt32 = 0xA8603A, steel: UInt32 = 0x5E6268, steelHi: UInt32 = 0x7E8288, steelLo: UInt32 = 0x3E4248
    static let sand: UInt32 = 0xA89A6A, sandHi: UInt32 = 0xC0B282, sandLo: UInt32 = 0x7E7250
    static let concrete: UInt32 = 0x8A8A84, concreteLo: UInt32 = 0x6A6A64
}

extension Scenery {
    // MARK: The world

    static func zone(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, now = Pirate.clock
        zoneSky(p, x0, light, t, now)
        put(p, sprite("ez.ground", 1004, 2) { q in                                                              // cracked ground, weeds
            for i in 0..<1004 {
                let h = hash3(i, 2, 8) % 11
                q.px(CGFloat(i), 0, 1, 1.5, h == 0 ? 0x3A3A34 : h < 3 ? 0x5E5C50 : 0x52524A)
                if hash3(i, 3, 8) % 13 == 0 { q.px(CGFloat(i), 1.5, 1, 0.5 + CGFloat(hash3(i, 4, 8) % 2), 0x6A7A40) }
            }
            for px in [200.0, 430, 655, 870] { q.px(CGFloat(px), 1, 14, 0.5, 0x3A4048) }                      // puddles
        }, x0, -1.5)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        dormitory(p, x0 + X[.tree]!, w, t)
        ritualCircle(p, x0 + Zone.ritualX, t)
        quonset(p, x0 + X[.cottage]! - 32, w, t)
        checkpoint(p, x0 + Zone.checkX, w, t)
        radioPost(p, x0 + Zone.radioX, w, t)
        supplyCrates(p, x0 + Zone.crateX, w, t)
        workbench(p, x0 + Zone.benchX, w, t)
        armory(p, x0 + Zone.armoryX, w, t)
        airdrop(p, x0, w, t)
        oilDrumFire(p, x0 + X[.campfire]!, w, t)
        extractionGate(p, x0 + X[.gate]!, w, t)
        let fog = CGFloat(0.5 + 0.5 * sin(now * 0.02))                                                        // low fog drifting
        for k in 0..<5 {
            let fx = x0 + CGFloat((now * 3 + Double(k) * 230).truncatingRemainder(dividingBy: 1200)) - 100
            p.px(fx.rounded(), 0, 120, 3, 0xC8CCC4, (light == .dawn ? 0.18 : 0.08) * fog)
            p.px(fx.rounded() + 20, 3, 70, 1.5, 0xC8CCC4, (light == .dawn ? 0.12 : 0.05) * fog)
        }
    }

    /// The sky for the hour; far off a dead factory with stacks (one still smoking), sheds, pylons with lines
    /// sagging between them and crows on them; a flare rising and fading now and then.
    private static func zoneSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double, _ now: Double) {
        let stops: [UInt32], far: UInt32
        switch light {
        case .dawn: stops = [0xA8B0A8, 0x8A9498, 0x6A7480, 0x4A5462]; far = 0x7A8484
        case .day: stops = [0xB8BEB4, 0xA0A8A4, 0x8A9496, 0x707C82]; far = 0x8A928C
        case .dusk: stops = [0xC8805A, 0x9A5A4A, 0x5E3E44, 0x302A36]; far = 0x6A4A44
        case .night: stops = [0x1E2226, 0x16191E, 0x101216, 0x0A0B0E]; far = 0x22262A
        }
        put(p, sprite("ez.sky.\(light.rawValue)", 1004, 30) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<60 {
                let f = Double(y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
            for i in 0..<8 { q.px(CGFloat(i) * 140 + CGFloat(hash3(i, 1, 1) % 60), 22 + CGFloat(hash3(i, 2, 1) % 5), 60 + CGFloat(hash3(i, 3, 1) % 50), 2, shade(stops[2], 1.06), 0.6) }   // cloud bands
            // The dead factory: sheds with saw-tooth roofs, stacks, round tanks.
            for (sx, sw, sh) in [(20, 90, 9), (240, 70, 11), (520, 120, 8), (780, 80, 10), (920, 70, 7)] as [(Int, Int, Int)] {
                for x in sx..<(sx + sw) { let tooth = (x - sx) % 10; q.px(CGFloat(x), 0, 1, CGFloat(sh + (tooth < 6 ? tooth / 2 : 3 - (tooth - 6))), far) }
                for k in 0..<(sw / 12) where k % 2 == 0 { q.px(CGFloat(sx + 4 + k * 12), CGFloat(sh - 3), 3, 1, shade(far, 1.2), 0.6) }   // broken windows
            }
            for (sx, h) in [(110, 21), (128, 17), (600, 23), (860, 19)] as [(Int, Int)] {                       // stacks
                q.px(CGFloat(sx), 0, 4, CGFloat(h), far); q.px(CGFloat(sx), CGFloat(h - 3), 4, 1, shade(far, 0.8)); q.px(CGFloat(sx) - 0.5, CGFloat(h), 5, 1, far)
            }
            q.px(0, 0, 1004, 6, stops[0], 0.35)                                                                   // haze at the foot
        }, x0, 0)
        for j in 0..<5 {                                                                                         // smoke from one stack
            let u = CGFloat((t * 0.15 + Double(j) / 5).truncatingRemainder(dividingBy: 1))
            p.px((x0 + 600 + u * 18 + CGFloat(sin(Double(u) * 5)) * 2).rounded(), (24 + u * 6).rounded(), 3 + u * 5, 2, light == .night ? 0x2A2C30 : 0x9A9C98, 0.5 * (1 - u))
        }
        // Pylons with sagging lines, crows on the lines.
        let pc: UInt32 = light == .night ? 0x2A2E30 : 0x3E4246
        let pylons: [CGFloat] = [60, 330, 640, 950]
        for px in pylons {
            let x = x0 + px
            for y in 0..<20 { let half = 3 - CGFloat(y) * 0.12; p.px((x - half).rounded(), CGFloat(y), 1, 1, pc); p.px((x + half).rounded(), CGFloat(y), 1, 1, pc); if y % 4 == 0 { p.px((x - half).rounded(), CGFloat(y), (half * 2).rounded() + 1, 0.5, pc) } }
            p.px(x - 4, 19, 9, 1, pc); p.px(x - 3, 21, 7, 0.5, pc); p.px(x - 0.5, 20, 1, 2, pc)
        }
        for i in 0..<(pylons.count - 1) {
            let a = x0 + pylons[i], b = x0 + pylons[i + 1]
            for k in 0..<Int(b - a) where k % 2 == 0 {
                let u = CGFloat(k) / (b - a), sag = 4 * u * (1 - u) * 4
                p.px(a + CGFloat(k), (19.5 - sag).rounded(), 2, 0.5, pc, 0.8)
            }
        }
        for (k, cx) in [470.0, 505, 515, 800].enumerated() {                                                     // crows on the line
            let a = x0 + 330, b = x0 + 640, xx = x0 + CGFloat(cx)
            let u = (xx < b ? (xx - a) / (b - a) : (xx - b) / 310), sag = 4 * u * (1 - u) * 4
            let peck = Int(now * 0.7 + Double(k) * 1.3) % 6 == 0
            p.px(xx, 20 - sag, 2, 1.2, 0x1A1A1E); p.px(xx + (peck ? 1.5 : 2), 20.5 - sag - (peck ? 0.5 : 0), 1, 1, 0x1A1A1E); p.px(xx - 1, 20 - sag, 1, 0.6, 0x1A1A1E)
        }
        // A flare now and then: up it goes far off, hangs, drifts down and fades.
        let fp = now.truncatingRemainder(dividingBy: 97)
        if fp < 9 {
            let green = Int(now / 97) % 2 == 0, fx = x0 + 140 + CGFloat(Int(now / 97) % 5) * 170
            let rise = fp < 1.5 ? CGFloat(fp / 1.5) : 1, fall = fp > 1.5 ? CGFloat((fp - 1.5) / 7.5) : 0
            let fy = 12 + rise * 15 - fall * 9, a = CGFloat(1 - max(0, fall - 0.6) / 0.4)
            let c: UInt32 = green ? 0x8AF27A : 0xF2643A
            if fp < 1.5 { for k in 0..<5 { p.px(fx, fy - CGFloat(k), 0.5, 1, 0xD8D8D0, 0.5 * (1 - CGFloat(k) / 5)) } }
            p.px(fx - 0.5, fy, 1.5, 1.5, c, a); p.px(fx - 4, fy - 3, 8, 8, c, 0.12 * a)
        }
    }

    /// The hiding spot: an old Soviet "loaf" van, faded olive and rusting on flat tyres, a spare wheel on its back.
    static func loafVan(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("ez.van", 42, 19) { x, y in
            let yu = 18 - y, fx = Double(x)
            let dy = Double(yu - 2)
            for wx in [9.0, 32] {                                                                                    // flat tyres
                let ddx = fx - wx
                guard ddx * ddx + dy * dy * 1.3 <= 10 else { continue }
                let hub: Bool = abs(ddx) < 1.2 && abs(dy) < 1.5
                return hub ? UInt32(0x6E7276) : (yu == 0 ? UInt32(0x161616) : UInt32(0x242424))
            }
            if x <= 1 && yu >= 5 && yu <= 11 { return x == 0 ? 0x2A2A2A : 0x3A3A3A }                           // the spare wheel
            let top = 17 - (fx < 6 ? (6 - fx) * 0.5 : fx > 36 ? (fx - 36) * 0.8 : 0)
            guard x >= 2 && x <= 41 && Double(yu) <= top && yu >= 2 else { return nil }
            if yu >= 10 && yu <= 14 && ((x >= 6 && x <= 12) || (x >= 15 && x <= 21) || (x >= 24 && x <= 29)) { return yu == 14 ? 0x2A2E2A : 0x1A201E }   // side windows
            if yu >= 9 && yu <= 15 && x >= 35 && x <= 39 { return 0x24302C }                                      // the windscreen
            if hash3(x, yu, 7) % 23 == 0 || yu < 4 && hash3(x, 1, 7) % 3 == 0 { return Zz.rust }
            if yu == 7 { return 0x5A6A4A }                                                                          // a waist line
            return Double(yu) > top - 1.5 ? 0x8A9A72 : x < 6 ? 0x7A8A62 : 0x6A7A54
        }, cx - 21 + dx)
        p.px(cx + 17 + dx, 5, 2, 1, 0xC8C0A0, 0.6)                                                                  // a headlamp
    }

    /// One of the cult's marks: a ring with a spine and a peak, three dots under it, in dried red-brown paint.
    private static func glyph(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ a: CGFloat = 0.85) {
        let rows = ["..###..", ".#.#.#.", "#..#..#", "#.###.#", "#..#..#", ".#...#.", "..###..", ".......", "..#.#.#"]
        for (r, row) in rows.enumerated() {
            for (i, ch) in row.enumerated() where ch == "#" { p.px(x + CGFloat(i), y + CGFloat(rows.count - 1 - r), 1, 1, 0x8A2A22, a) }
        }
    }

    /// The tall thing: a three-storey panel dormitory: concrete slabs with seams, rows of windows (some broken, some
    /// boarded, a few lit), balconies, a slab canopy over the door, colour-block graffiti. Its top-floor end room is
    /// the cult's marked room: marks painted round the window, candles on the sill, red light flickering inside.
    private static func dormitory(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), bx = cx - 38 + dx
        put(p, pixelArt("ez.dorm", 76, 27) { x, y in
            let yu = 26 - y
            if yu == 26 { return x >= 1 && x <= 74 ? 0x5A5A56 : nil }                                                 // the roof edge
            guard x >= 2 && x <= 73 else { return nil }
            if yu < 2 { return 0x5A5A54 }
            let floor = (yu - 2) / 8, inF = (yu - 2) % 8, bay = (x - 2) / 9, inB = (x - 2) % 9
            if inF == 0 { return 0x6E6E68 }                                                                         // slab seams
            if inB == 0 { return 0x7A7A74 }
            if inF >= 3 && inF <= 6 && inB >= 2 && inB <= 6 {                                                      // windows
                if floor == 0 && bay == 4 { return nil }                                                           // the doorway (drawn live)
                if floor == 2 && bay == 7 { return nil }                                                           // the marked room (live)
                let kind = hash3(bay, floor, 11) % 6
                if kind == 0 { return (inB + inF) % 3 == 0 ? 0x1A1A1A : 0x2A2E30 }                                // broken
                if kind == 1 { return inF % 2 == 0 ? 0x7A5A36 : 0x5A4026 }                                         // boarded up
                return inF == 6 ? 0x4A4E52 : 0x1E2428
            }
            if floor == 1 && inF <= 1 && inB >= 1 { return 0x4A4E52 }                                                // balcony slabs
            if floor == 0 && inF >= 1 && inF <= 2 && (bay == 1 || bay == 6) { return [0xC8642A, 0x4A7AC8, 0xC8C23A][(x / 3) % 3] }   // graffiti blocks
            return (x + yu) % 7 == 0 ? 0x8E8E86 : x < 6 ? 0x9A9A92 : 0x86867E
        }, bx)
        for k in 0..<8 where k != 4 { p.px(bx + 3 + CGFloat(k) * 9, 10.5, 7, 0.5, 0x5A5E62) }                     // balcony rails
        let lit = Int(Pirate.clock / 40) % 3
        p.px(bx + 4 + CGFloat(lit) * 9, 6 + 8 * CGFloat(lit % 2 + 1) - 1, 5, 4, 0xE8C27A, 0.45)                   // a lit window somewhere
        p.px(bx + 38, 0, 5, 7, 0x161616); p.px(bx + 36, 7, 9, 1, 0x6A6A64)                                          // the door, its canopy
        glyph(p, bx + 47, 2.5, 0.75)                                                                                // a mark by the entrance
        let mx = bx + 65, my: CGFloat = 21                                                                           // the marked room
        let fl = 0.55 + 0.35 * CGFloat(hash3(Int(t * 7), 9, 9) % 3) / 2
        p.px(mx, my, 5, 4, 0x2A0A08); p.px(mx, my, 5, 4, 0xC83A2A, 0.35 * fl); p.px(mx + 1.5, my + 1, 2, 2, 0x8A2A22, 0.9)   // red light, a mark on the far wall
        for (k, (gx, gy)) in [(-1.5, 20.0), (5.5, 20.5), (-1.5, 23.5), (5.5, 24), (1, 25.5), (3.5, 25.5)].enumerated() {   // marks round the frame
            p.px(mx + CGFloat(gx), CGFloat(gy), 1, k < 4 ? 1.5 : 1, 0x8A2A22, 0.85)
        }
        for k in 0..<3 { p.px(mx + 0.5 + CGFloat(k) * 1.8, my - 1, 0.6, 1, 0xE8E0C8); p.px(mx + 0.5 + CGFloat(k) * 1.8, my, 0.6, 0.6, 0xF2C14E, fl) }   // candles on the sill
        p.px(mx - 2, my - 2, 9, 8, 0xC83A2A, 0.08 * fl)
        if w.inside == .tree && w.peek { face(p, bx + 22, 22, w: 6, h: 3) }
        for k in 0..<2 { p.px(bx + 10 + CGFloat(k) * 40, 27, 0.6, 3, 0x3A3E42) }                                     // aerials on the roof
    }

    /// The ritual circle by the dorm: a chalk ring on the ground ringed with candles, a mark drawn inside it, a pole
    /// with antlers tied at its top; the candles glow brighter after dark.
    private static func ritualCircle(_ p: Pen, _ x: CGFloat, _ t: Double) {
        let night = Pirate.light == .night || Pirate.light == .dusk
        for k in 0..<24 {
            let a = Double(k) / 24 * 2 * .pi
            p.px((x + CGFloat(cos(a)) * 12).rounded(), sin(a) > 0 ? 0.5 : 0, 1, 0.5, 0xE8E4D8, 0.95)                   // the chalk ring
        }
        p.px(x - 6, 0.4, 12, 0.4, 0x8A2A22, 0.8); p.px(x - 0.5, 0, 1, 1, 0x8A2A22, 0.8)                            // a mark inside
        for (k, cxo) in [-12.0, -7, 0, 7, 12].enumerated() {                                                         // candles
            let cx = x + CGFloat(cxo), f = 0.6 + 0.4 * CGFloat(hash3(Int(t * 8), k, 4) % 3) / 2
            p.px(cx - 0.5, 0, 1, 2 + CGFloat(k % 2), 0xE8E0C8)
            p.px(cx - 0.5, 2 + CGFloat(k % 2), 1, 1, 0xF2C14E, f); p.px(cx - 0.25, 3 + CGFloat(k % 2), 0.5, 0.5, 0xFFF0B0, f)
            if night { p.px(cx - 2, 1, 4, 4, 0xF2A33C, 0.12 * f) }
        }
        let px = x + 15                                                                                              // the pole with antlers
        p.px(px, 0, 1, 11, 0x5A4030); p.px(px - 1, 10, 3, 1, 0x5A4030)
        for (s, k) in [(-1.0, 0), (1, 1)] as [(CGFloat, Int)] {
            p.px(px + s * 1.5, 11, 1, 2, 0xD8CCB0); p.px(px + s * 2.5, 13, 1, 2, 0xD8CCB0); p.px(px + s * 3.5, 14.5, 1, 1.5, 0xD8CCB0)
            p.px(px + s * 1.5 + (k == 0 ? -1 : 1), 13.5, 1, 1, 0xD8CCB0)
        }
        p.px(px - 0.5, 8, 2, 1.5, 0x8A2A22, 0.8)                                                                     // a rag tied on
    }

    /// The radio post: a folding table with a big field radio (dials, a waveform on its screen), a rugged laptop,
    /// headphones hung on the side; a mast with guy wires and a blinking light.
    private static func radioPost(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let busy = w.radioT != nil
        p.px(x - 16, 0, 1, 8, 0x3A3E42); p.px(x + 14, 0, 1, 8, 0x3A3E42); p.px(x - 17, 8, 33, 1.5, 0x5A5E50); p.px(x - 17, 9, 33, 0.5, 0x7A7E6A)   // the table
        put(p, pixelArt("ez.radio", 14, 8) { xx, y in
            let yu = 7 - y
            if xx >= 2 && xx <= 7 && yu >= 3 && yu <= 6 { return nil }                                               // its screen (live)
            if yu == 7 { return Zz.oliveHi }
            if yu == 1 && (xx == 9 || xx == 12) || yu == 4 && (xx == 10 || xx == 12) { return 0x1A1A1A }            // dials
            return xx == 0 ? Zz.oliveHi : xx == 13 ? Zz.oliveLo : Zz.olive
        }, x - 15, 9.5)
        p.px(x - 13, 12.5, 6, 4, 0x061208)
        for k in 0..<6 {                                                                                              // the waveform
            let h = CGFloat(abs(sin(t * (busy ? 9 : 2) + Double(k) * 1.3))) * (busy ? 3 : 1.2) + 0.5
            p.px(x - 13 + CGFloat(k), 12.5 + (4 - h) / 2, 1, h, 0x6FF2A0, 0.9)
        }
        p.px(x - 15, 17.5, 1, 4, 0x2A2E30)                                                                          // its whip aerial
        p.px(x + 2, 9.5, 10, 1, 0x4A4E52); p.px(x + 3, 10.5, 8, 6, 0x3A3E42); p.px(x + 4, 11.5, 6, 4, 0x0C1418)     // the laptop
        for row in 0..<3 { p.px(x + 4.5, 14.5 - CGFloat(row) * 1.2, 2 + CGFloat(hash3(Int(t * (busy ? 5 : 0.5)) + row, 2, 2) % 4), 0.6, 0x6FF2A0, 0.8) }
        if !busy { p.px(x + 15, 5, 3, 3, 0x2A2A2A); p.px(x + 15.5, 8, 2, 1, 0x2A2A2A) }                             // headphones hung up
        let mx = x + 22                                                                                              // the mast
        p.px(mx, 0, 1, 26, 0x4A4E52); p.px(mx - 3, 26, 7, 0.6, 0x4A4E52); p.px(mx - 0.5, 27, 2, 1, Int(t) % 2 == 0 ? 0xE8463D : 0x4A2020)
        for k in 0..<10 { p.px(mx - 1 - CGFloat(k) * 0.9, 24 - CGFloat(k) * 2.4, 0.5, 0.5, 0x6A6E72, 0.6); p.px(mx + 1 + CGFloat(k) * 0.9, 24 - CGFloat(k) * 2.4, 0.5, 0.5, 0x6A6E72, 0.6) }   // guy wires
    }

    /// The armory display: a glass-fronted cabinet, two columns of three: a scoped bolt-action rifle and a wood-stocked
    /// assault rifle, a pump shotgun and a suppressed marksman rifle, a compact PDW and a carbine; on top, a heavy
    /// helmet with a dark face shield. Pixel silhouettes of our own; no one ever fires them.
    private static func armory(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("ez.armory", 32, 22) { xx, y in
            let yu = 21 - y
            if xx == 0 || xx == 31 || yu == 0 || yu == 21 || xx == 15 || xx == 16 { return xx == 0 || yu == 21 ? 0x6A4A2A : 0x4A3020 }   // the frame
            if yu == 7 || yu == 14 { return 0x3A2818 }                                                            // shelves
            return (xx + yu) % 3 == 0 ? 0x7A6648 : 0x8E7A58                                                          // the pegboard behind
        }, x - 16)
        let guns: [[String]] = [
            ["...ssss.....", "ooobbbbbbbbb", "oo..b.......", "o..........."],          // a scoped bolt-action rifle
            ["............", "wwbbbbWWbbbb", "w..b.b......", "...b.bb.....", "......b....."],   // a wood-stocked assault rifle
            ["............", "wwwbbbbbbbbb", "ww..bWWWbbbb", "w..........."],          // a pump shotgun
            ["............", "gg.bbbkkkkkk", "g.gbbbkkkkkk", "....b.b.....", ".....b......"],   // a suppressed marksman rifle
            ["....bbbb....", "..gbbbbbbb..", "....b..b....", "....b......."],          // a compact PDW
            ["...bbb......", "bbbbbbbbbbbb", "bb..b.b.....", "......b....."]]           // a carbine
        let pal: [Character: UInt32] = ["b": 0x1E2024, "k": 0x2E3034, "g": 0x3A3E44, "w": 0x7A4A2A, "W": 0x9A6236, "o": 0x4E5636, "s": 0x5A6068]
        for (i, g) in guns.enumerated() {
            let col = i % 2, row = i / 2, gx = x - 14 + CGFloat(col) * 16, gy = 15 - CGFloat(row) * 7 + 1
            for (r, line) in g.enumerated() {
                for (c, ch) in line.enumerated() { if let colr = pal[ch] { p.px(gx + CGFloat(c), gy + CGFloat(g.count - 1 - r), 1, 1, colr) } }
            }
            p.px(gx, gy + CGFloat(g.count), 12, 0.3, 0xC8B89A, 0.25)                                                 // a glint on each
        }
        p.px(x - 15, 20, 30, 0.5, 0xF2D08A, 0.5); p.px(x - 15, 14, 30, 6, 0xF2D08A, 0.04)                          // a strip light inside
        for k in 0..<3 { p.px(x - 12 + CGFloat(k) * 9 + CGFloat(Int(t * 0.3) % 3), 3 + CGFloat(k) * 6, 3, 0.5, 0xFFFFFF, 0.18) }   // glass
        put(p, pixelArt("ez.helmet", 11, 7) { xx, y in                                                               // the heavy helmet on top
            let yu = 6 - y, u = (Double(xx) - 5) / 5.5, v = Double(yu) / 6.5
            guard u * u + v * v <= 1 else { return nil }
            if yu <= 3 && xx >= 2 && xx <= 9 { return yu == 3 ? 0x4A5A5A : 0x1E2A2C }                               // the face shield
            if yu == 4 && (xx == 1 || xx == 9) { return 0x3A3E30 }
            return xx <= 3 && yu >= 5 ? 0x7A8A52 : 0x5A6A40
        }, x - 5.5, 22)
        p.px(x - 2, 23.5, 2, 0.5, 0x8AA0A0, 0.7)
    }

    /// The airdrop: an olive crate under an orange canopy, swaying down; on the ground its canopy slumps beside it
    /// and a red smoke flare marks it; once Claude has opened it, its lid stands up.
    private static func airdrop(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        guard let d = w.dropT else { return }
        let falling = d < Zone.dropFall, k = CGFloat(min(1, d / Zone.dropFall))
        let sway = falling ? CGFloat(sin(d * 0.9)) * 4 * (1 - k) : 0
        let x = (x0 + Zone.dropX + sway).rounded(), y = falling ? (34 * (1 - k)).rounded() : 0
        if falling {
            for s in [-1.0, 1.0] as [CGFloat] { for j in 0..<10 { p.px(x + s * CGFloat(j) * 0.9, y + 8 + CGFloat(j) * 0.9, 0.5, 0.5, 0xC8C0A8, 0.8) } }   // lines
            put(p, pixelArt("ez.canopy", 22, 6, outline: false) { xx, yy in
                let u = (Double(xx) - 10.5) / 11, v = Double(5 - yy) / 6
                guard u * u + v * v <= 1 else { return nil }
                return (xx / 4) % 2 == 0 ? 0xE8742A : 0xF2E8D8
            }, x - 11, y + 16)
        } else {
            put(p, pixelArt("ez.slump", 14, 3, outline: false) { xx, yy in yy == 2 || xx % 4 != 0 ? ((xx / 4) % 2 == 0 ? 0xE8742A : 0xF2E8D8) : nil }, x + 7, 0)
            let since = d - Zone.dropFall
            if since < 180 {                                                                                         // red smoke
                for j in 0..<6 {
                    let u = CGFloat((t * 0.22 + Double(j) / 6).truncatingRemainder(dividingBy: 1))
                    p.px((x - 9 + CGFloat(sin(Double(u) * 4 + Double(j))) * 3 - u * 6).rounded(), (1 + u * 26).rounded(), 3 + u * 5, 2.5, 0xD84A3A, 0.45 * (1 - u) * CGFloat(max(0, 1 - since / 180)))
                }
                p.px(x - 9, 0, 1.5, 1.5, 0x3A1A18)
            }
        }
        let open = w.dropOpenT.map { CGFloat(min(1, $0 / Zone.lid)) } ?? (w.dropLooted ? 1 : 0)
        p.px(x - 6, y, 12, 7, Zz.olive); p.px(x - 6, y, 1, 7, Zz.oliveHi); p.px(x + 5, y, 1, 7, Zz.oliveLo)          // the crate
        p.px(x - 6, y + 3, 12, 0.6, 0xE8C23D); for cx in [x - 6, x + 5] { p.px(cx, y, 1, 1, Zz.steelHi); p.px(cx, y + 6, 1, 1, Zz.steelHi) }
        if open > 0 { p.px(x - 6, y + 7, 12, 0.5, 0x1A1C18); p.px(x - 6, y + 7 + open * 5, 12, 1.2, Zz.oliveHi); p.px(x - 6, y + 7, 1, open * 5, Zz.oliveLo) }
        else { p.px(x - 6, y + 7, 12, 1, Zz.oliveHi) }
    }

    /// Home: a Quonset hut seen end on: a half-round shell of corrugated iron (rust streaks), a plank end wall with a
    /// door and two windows, a lamp over the door, sandbags along its foot, an aerial.
    private static func quonset(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage)
        put(p, pixelArt("ez.hut", 62, 25) { x, y in
            let yu = 24 - y, u = (Double(x) - 30.5) / 30.5, v = Double(yu) / 24
            let r = u * u + v * v
            guard r <= 1 else { return nil }
            if r > 0.8 {                                                                                    // the corrugated shell
                let rib = Int((atan2(v, u) * 30).rounded()) % 2 == 0
                if yu < 14 && hash3(x, yu / 3, 5) % 7 == 0 { return 0x6A4A32 }                               // rust streaks
                return u < 0 ? (rib ? 0x8A9086 : 0x6E746C) : (rib ? 0x6E746C : 0x585E58)
            }
            if yu == 0 { return 0x4A4A44 }
            return x % 4 == 0 ? 0x4A5038 : u < -0.3 ? Zz.oliveHi : Zz.olive                                  // plank end wall
        }, hx - 1)
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x0E0E0C : 0x4A4A3E); p.px(hx + 12 + hd, 13, 10, 0.6, 0x2A2A24)
        if !w.doorOpen { p.px(hx + 20 + hd, 6, 1, 1.5, 0xA8A89A); p.px(hx + 12 + hd, 4, 10, 0.5, 0x3A3A30); p.px(hx + 12 + hd, 9, 10, 0.5, 0x3A3A30) }
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x3A3A30); p.px(wx + 1, 7, 8, 6, 0x1C2024); p.px(wx + 1, 10, 8, 0.5, 0x3A3A30); if !w.lit { p.px(wx + 2, 11, 2, 1, 0xA8B8C0, 0.4) } }
        p.px(hx + 15, 15, 4, 1.5, 0x3A3A30); p.px(hx + 16, 14, 2, 1, 0xF2D08A, 0.9); p.px(hx + 13, 11, 8, 4, 0xF2D08A, 0.1)   // the lamp
        p.px(hx + 40, 23, 0.6, 6, 0x3A3E42); p.px(hx + 40, 29, 1, 1, Int(t) % 3 == 0 ? 0xE8463D : 0x4A2020)            // aerial
        for k in 0..<4 { p.px(hx + 46 + CGFloat(k) * 4, 0, 4, 2.5, k % 2 == 0 ? Zz.sand : Zz.sandLo); p.px(hx + 46 + CGFloat(k) * 4, 2, 4, 0.5, Zz.sandHi) }   // sandbags
        for k in 0..<2 { p.px(hx + 50 + CGFloat(k) * 4, 2.5, 4, 2.5, k == 0 ? Zz.sand : Zz.sandLo); p.px(hx + 50 + CGFloat(k) * 4, 4.5, 4, 0.5, Zz.sandHi) }
        glyph(p, hx + 22.5, 3, 0.8)                                                                                // a cult mark on the end wall
        homeState(p, hx, w, t, windows: [30, 44], chimney: (40, 24))
    }

    /// The checkpoint: a little booth with a striped band and a window, concrete blocks, a red and white barrier
    /// that lifts as Claude comes near and comes down again behind.
    private static func checkpoint(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("ez.booth", 14, 17) { xx, y in
            let yu = 16 - y
            if yu >= 15 { return Zz.steelLo }
            if yu == 11 || yu == 12 { return (xx / 2) % 2 == 0 ? 0xE8C23D : 0x2A2A2A }                     // hazard band
            if xx >= 3 && xx <= 10 && yu >= 6 && yu <= 10 { return 0x2A3238 }                               // the window
            return xx == 0 ? 0xC8C8C0 : xx == 13 ? 0x8A8A84 : 0xAEAEA6
        }, x - 22)
        p.px(x - 19, 8.5, 2, 1, 0x8AB8C8, 0.5)
        for bx in [x - 26, x + 26] { p.px(bx - 2, 0, 5, 2.5, Zz.concrete); p.px(bx - 2, 2, 5, 0.5, 0xA8A8A0); p.px(bx + 2, 0, 1, 2.5, Zz.concreteLo) }   // concrete blocks
        p.px(x - 7, 0, 2, 7, 0x4A4E52); p.px(x + 23, 0, 1, 5.5, 0x4A4E52); p.px(x + 22, 5.5, 3, 0.5, 0x4A4E52)                 // the barrier's post and rest
        let d = abs(w.claudeX - Zone.checkX), lift = CGFloat(min(1, max(0, (34 - d) / 12)))                    // up as Claude comes near
        let ang = -Double(lift) * 1.35
        p.px(x - 11, 6.5, 4, 2, 0x3A3E42)                                                                          // counterweight
        for k in 0..<30 {
            let px = (x - 6 + CGFloat(cos(ang)) * CGFloat(k)).rounded(), py = (7 - CGFloat(sin(ang)) * CGFloat(k)).rounded()
            p.px(px, py, 1, 1.5, (k / 4) % 2 == 0 ? 0xD8342C : 0xF0EEE6)
        }
    }

    /// Supply crates: two green steel boxes with latches and a painted band, a wooden crate on top; Claude lifts the
    /// front lid to search, and finds go up and drop back; the rare find glows.
    private static func supplyCrates(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("ez.crates", 40, 15) { xx, y in
            let yu = 14 - y
            if xx >= 20 && xx <= 37 && yu >= 8 {                                                               // the wooden crate
                if xx == 20 || xx == 37 || yu == 8 || yu == 14 { return 0x6A4A2A }
                if (xx - 20) == (yu - 8) * 3 || yu == 11 { return 0x7A5632 }
                return xx < 24 ? 0xB0884E : 0x9A7442
            }
            if xx >= 20 && xx <= 39 && yu < 8 {                                                                // a long steel box
                if yu == 7 { return Zz.oliveHi }
                if yu == 4 && xx % 2 == 0 { return 0xE8C23D }
                if (xx == 23 || xx == 36) && yu >= 2 && yu <= 5 { return Zz.steelHi }
                return xx == 39 ? Zz.oliveLo : Zz.olive
            }
            return nil
        }, x - 10)
        let open = w.lootT.map { CGFloat(seg($0, 0, Zone.lid)) * CGFloat(1 - seg($0, (w.lootRare > 0 ? 6.4 : 4.6), (w.lootRare > 0 ? 6.9 : 5.1))) } ?? 0
        p.px(x - 11, 0, 20, 8, Zz.olive); p.px(x - 11, 0, 1, 8, Zz.oliveHi); p.px(x + 8, 0, 1, 8, Zz.oliveLo)     // the front box
        p.px(x - 11, 4, 20, 0.6, 0xE8C23D); p.px(x - 8, 2, 1.5, 3, Zz.steelHi); p.px(x + 4, 2, 1.5, 3, Zz.steelHi)
        if open > 0 {
            p.px(x - 11, 8, 20, 0.5, 0x1A1C18)                                                                     // inside
            p.px(x - 11, 8 + open * 6, 20, 1.2, Zz.oliveHi); p.px(x - 11, 8, 1, open * 6, Zz.oliveLo)             // the lid up
        } else { p.px(x - 11, 8, 20, 1, Zz.oliveHi) }
        guard let l = w.lootT, l > Zone.lid, l < Zone.find else {
            if w.lootRare > 0, let l = w.lootT, l >= Zone.find, l < Zone.find + 0.8 {                             // a glow from the box
                p.px(x - 6, 8, 10, 10, w.lootRare == 1 ? 0xFFE07A : 0x8AF27A, 0.25 * CGFloat(1 - (l - Zone.find) / 0.8))
            }
            return
        }
        for k in 0..<3 {                                                                                         // finds going up and dropping back
            let u = CGFloat(((l - Zone.lid) * 1.1 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
            let fx = x - 4 + CGFloat(k) * 4 + u * CGFloat(k - 1) * 4, fy = 8 + CGFloat(sin(Double(u) * .pi)) * 8
            switch (Int((l - Zone.lid) * 1.1) + k) % 4 {
            case 0: p.px(fx, fy, 2, 2.5, 0x9AA0A6); p.px(fx, fy + 2, 2, 0.5, 0xC8CCD0)                         // a can
            case 1: p.px(fx, fy, 3, 1.5, 0xF0EEE6); p.px(fx + 1, fy, 0.6, 1.5, 0x4A7AC8)                        // a bandage roll
            case 2: p.px(fx, fy, 1.5, 3, 0x2A2A2A); p.px(fx, fy + 2.5, 1.5, 0.5, 0xC88A3A)                      // a battery
            default: p.px(fx, fy, 2, 1, 0x8A8E92); p.px(fx + 0.5, fy - 1, 1, 1, 0x8A8E92)                       // a bolt
            }
        }
    }

    /// The workbench: a table with a vice, a pegboard of tools, an angled lamp, a stool, a helmet and a radio on it;
    /// the lamp is bright and sparks fly now and then while Claude works.
    private static func workbench(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("ez.bench", 34, 20) { xx, y in
            let yu = 19 - y
            if yu >= 11 && xx >= 8 && xx <= 31 {                                                               // the pegboard
                if xx == 8 || xx == 31 || yu == 19 { return 0x5A4A36 }
                if xx == 12 && yu >= 13 && yu <= 17 || xx == 11 && yu == 17 || xx == 13 && yu == 17 { return Zz.steelHi }   // a wrench
                if (xx == 17 || xx == 19) && yu >= 13 && yu <= 16 || xx == 18 && yu == 16 { return 0xC8402A }           // pliers
                if xx == 24 && yu >= 12 && yu <= 17 { return yu > 15 ? 0xE8C23D : Zz.steelHi }                          // a screwdriver
                if xx == 28 && yu >= 13 && yu <= 16 { return Zz.steelHi }
                return (xx + yu) % 3 == 0 ? 0x8A7656 : 0x9A8660
            }
            if yu == 7 || yu == 8 { return xx >= 4 && xx <= 33 ? (yu == 8 ? 0x8A6A44 : 0x6A5034) : nil }      // the top
            if yu < 7 && (xx == 5 || xx == 32) { return 0x4A3A2A }                                             // legs
            if yu == 2 && xx > 5 && xx < 32 { return 0x4A3A2A }
            if yu >= 9 && yu <= 10 && xx >= 6 && xx <= 9 { return Zz.steel }                                   // the vice
            return nil
        }, x - 17)
        p.px(x + 2, 9, 5, 3, Zz.olive); p.px(x + 2, 11.5, 5, 0.5, Zz.oliveHi)                                    // a helmet
        p.px(x + 9, 9, 4, 3, 0x3A3E36); p.px(x + 11.5, 12, 0.5, 3, 0x2A2A2A); p.px(x + 10, 10, 1, 1, Int(t * 2) % 2 == 0 ? 0x8AF27A : 0x2A4A2A)   // a radio
        let on = w.benchOn
        p.px(x + 13, 11, 0.6, 6, 0x3A3E42); p.px(x + 10, 16.5, 4, 1.5, 0x3A3E42)                                 // the lamp
        p.px(x + 10.5, 16, 3, 0.5, 0xF7F0C8, on ? 1 : 0.4); p.poly([(x + 10, 16), (x + 14, 16), (x + 8, 9), (x - 2, 9)], 0xF7F0C8, on ? 0.16 : 0.04)
        if on && Int(t * 3) % 5 == 0 {                                                                           // sparks
            for k in 0..<4 { let a = Double(k) * 1.4 + t * 9; p.px(x + 4 + CGFloat(cos(a)) * 3, 11 + CGFloat(abs(sin(a))) * 3, 0.5, 0.5, 0xFFE07A) }
        }
        p.px(x - 15, 0, 1, 5, 0x4A3A2A); p.px(x - 10, 0, 1, 5, 0x4A3A2A); p.px(x - 16, 5, 7, 1, 0x6A5034)        // the stool
    }

    /// The warm spot: a rusted oil drum with holes glowing, flames licking out of the top, sparks and smoke.
    private static func oilDrumFire(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("ez.drum", 10, 11) { xx, y in
            let yu = 10 - y
            if yu == 0 || yu == 10 || yu == 4 || yu == 7 { return Zz.steelLo }                                  // hoops
            if xx == 0 { return Zz.rustHi }
            if xx == 9 { return 0x5A2E1A }
            return (xx * 3 + yu) % 5 == 0 ? 0x6A3A22 : Zz.rust
        }, x - 5)
        let glow = 0.7 + 0.3 * CGFloat(hash3(Int(t * 8), 1, 1) % 2)
        for (hx, hy) in [(-2.0, 2.0), (1, 5), (-1, 8), (2, 2)] as [(CGFloat, CGFloat)] { p.px(x + hx, hy, 1, 1, 0xF2A33C, glow) }   // holes
        let f = Int(t * 10), bright: CGFloat = w.fireBright ? 1.3 : 1
        for k in 0..<5 {
            let h = CGFloat(2 + Int(hash3(k, f, 3) % 4)) * bright
            p.px(x - 4 + CGFloat(k) * 2, 11, 2, h, k % 2 == 0 ? 0xF2A33C : 0xE8642A)
            p.px(x - 3.5 + CGFloat(k) * 2, 11, 1, h * 0.6, 0xF7D06B)
        }
        p.px(x - 6, 9, 12, 8, 0xF2A33C, 0.1)
        for k in 0..<4 {                                                                                         // sparks, smoke
            let u = CGFloat((t * 0.7 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px((x - 2 + CGFloat(sin(Double(u) * 7 + Double(k))) * 3).rounded(), 15 + u * 10, 0.5, 0.5, 0xFFD27A, 1 - u)
            p.px((x - 1 + u * 6).rounded(), 17 + u * 9, 3 + u * 3, 2, 0x6A6A66, 0.35 * (1 - u))
        }
    }

    /// The extraction gate: two tall steel leaves with bars between concrete posts, barbed wire along the top, a signal
    /// lamp (red; green with green smoke rising while Claude heads out); the leaves swing open as Claude goes through.
    private static func extractionGate(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let open: CGFloat = w.hop?.prop == .gate ? CGFloat(sin((w.hop!.k) * .pi)) : 0
        for side in [-1.0, 1.0] as [CGFloat] {                                                                  // posts
            let px = x + side * 22 - (side > 0 ? 0 : 4)
            p.px(px, 0, 4, 24, Zz.concrete); p.px(px, 0, 1, 24, 0xA8A8A0); p.px(px + 3, 0, 1, 24, Zz.concreteLo); p.px(px - 0.5, 24, 5, 1, Zz.concreteLo)
        }
        for side in [-1.0, 1.0] as [CGFloat] {                                                                  // the two leaves
            let width = 18 * (1 - 0.8 * open), lx = side < 0 ? x - 18 : x + 18 - width
            p.px(lx, 1, width, 1, Zz.steelLo); p.px(lx, 19, width, 1, Zz.steelLo); p.px(lx, 10, width, 1, Zz.steelLo)
            var bx = lx
            while bx <= lx + width - 1 { p.px(bx, 1, 1, 19, Zz.steel); p.px(bx, 1, 0.5, 19, Zz.steelHi); bx += max(1.5, 3 * (1 - 0.8 * open)) }
            p.px(lx, 4 + 0, width, 0.5, Zz.rust, 0.6)
        }
        for k in 0..<22 { p.px(x - 22 + CGFloat(k) * 2, 21 + CGFloat(k % 2), 1, 1, 0x4A4E52); if k % 3 == 0 { p.px(x - 21.5 + CGFloat(k) * 2, 21.5, 1, 0.5, 0x8A8E92) } }   // barbed wire
        let out = w.extracting || w.inside == .gate
        let lamp: UInt32 = out ? 0x6AF27A : 0xE8463D, blink = Int(t * 2) % 2 == 0
        p.px(x + 23, 25, 3, 2, 0x3A3E42); p.px(x + 23.5, 25.5, 2, 1.5, lamp, blink || out ? 1 : 0.4); p.px(x + 21, 23.5, 7, 5, lamp, 0.12)
        if out {                                                                                                // green smoke
            for k in 0..<6 {
                let u = CGFloat((t * 0.25 + Double(k) / 6).truncatingRemainder(dividingBy: 1))
                p.px((x + 26 + CGFloat(sin(Double(u) * 4 + Double(k))) * 3 - u * 6).rounded(), (2 + u * 24).rounded(), 3 + u * 5, 2.5, 0x7AD87A, 0.45 * (1 - u))
            }
            p.px(x + 25, 0, 2, 2, 0x3A5A3A); p.px(x + 25.5, 2, 1, 0.5, 0xC8F8C8)
        }
    }

    /// The friend here: a stray dog, sandy with a dark saddle and floppy ears; it trots, and sleeps curled by the fire.
    static func strayDog(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let fur: UInt32 = 0xB8945E, dark: UInt32 = 0x5A4230, belly: UInt32 = 0xD8C08A
        if sleeping {
            p.px(x - 6, 0, 12, 3.5, fur); p.px(x - 3, 2.5, 6, 1, dark); p.px(x - 5, 0, 10, 0.8, belly)
            p.px(x + 4, 0.5, 4, 3, fur); p.px(x + 6.5, 0.5, 1.5, 1, 0x2A2420); p.px(x + 4.5, 3, 1.5, 1, dark)       // head on the paws, an ear
            p.px(x - 9, 0.5 + max(0, wag), 3.5, 1, fur)
            return
        }
        for (i, lx) in [x - 4.5, x - 2.5, x + 2, x + 4].enumerated() { p.px(lx - 0.5, moving && (i % 2 == 0) == step ? 0.6 : 0, 1.2, 3, i % 2 == 0 ? fur : shade(fur, 0.85)) }
        p.px(x - 5.5, 3, 11, 3.5, fur); p.px(x - 3, 5.5, 6, 1, dark); p.px(x - 5, 3, 10, 0.8, belly)
        let hx = d < 0 ? x - 9 : x + 4.5
        p.px(hx, 5, 4.5, 3.5, fur); p.px(d < 0 ? hx - 1.5 : hx + 3.5, 5.5, 2, 2, fur); p.px(d < 0 ? hx - 1.5 : hx + 5, 6.5, 0.8, 0.8, 0x2A2420)   // head, muzzle, nose
        p.px(hx + (d < 0 ? 3 : 0.5), 6, 1.2, 2.5, dark); p.px(hx + (d < 0 ? 1.5 : 2.5), 7, 0.8, 0.8, 0x1A1410)                     // ear, eye
        p.px(d < 0 ? x + 5.5 : x - 7.5, 5 + wag, 2, 1, fur); p.px(d < 0 ? x + 7 : x - 8.5, 5.5 + wag * 1.4, 1.5, 1, fur)           // tail
    }

    /// The bird's role here: a crow.
    static func crow(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        let c: UInt32 = 0x1A1A1E
        p.px(x, y + 1, 3.5, 1.5, c); p.px(x + 3, y + 1.8, 1.5, 1.5, c); p.px(x + 4.5, y + 2.2, 1, 0.6, 0x3A3A40); p.px(x + 3.6, y + 2.6, 0.4, 0.4, 0xC8C8C0)
        p.px(x - 1.5, y + 1.2, 1.5, 0.8, c)
        if flying { p.px(x - 1, y + (up ? 2.5 : 0.2), 4.5, 0.8, c) } else { p.px(x + 1, y, 0.5, 1, 0x3A3A40); p.px(x + 2.5, y, 0.5, 1, 0x3A3A40) }
    }

    /// Weather: drizzle now and then (a third of the time), fine and slanting.
    static func zoneDrizzle(_ p: Pen, _ b: CGRect, _ t: Double) {
        let phase = t.truncatingRemainder(dividingBy: 300)
        guard phase < 100 else { return }
        let a = CGFloat(min(1, min(phase, 100 - phase) / 10))
        for i in 0..<28 {
            let u = (t * 0.8 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            p.px((b.minX + (CGFloat(i) * 36.1 + CGFloat(u) * 5).truncatingRemainder(dividingBy: b.width)).rounded(), 29 * CGFloat(1 - u), 0.5, 2, 0xA8B0B4, 0.35 * a)
        }
    }
}
