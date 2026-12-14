import CoreGraphics
import Foundation

// MARK: Extraction zone, in big pixels (one texel = 1 pt) with selective outlines, lit from the upper left. An
// abandoned industrial military area in grey-green, rust and concrete, with army green and hazard yellow. The sky
// follows the real hour: cold mist at dawn, an overcast day, a rust-red dusk, a dark night where the searchlight and
// the fire show. Far off, a dead factory (stacks, sheds, tanks), pylons and power lines, low fog. Sandbags to hide
// behind, a watchtower, a Quonset hut (home), a checkpoint whose barrier lifts as Claude passes, supply crates to
// search, a rusted armoured car with grass on it, a workbench, a burning oil drum, the extraction gate. Crows, a stray
// dog, drizzle now and then, a flare rising far off. No guns anywhere.

/// Where things stand in the zone (stage points), and the timing of a search (seconds into it).
enum Zone {
    static let checkX: CGFloat = 372, crateX: CGFloat = 470, carX: CGFloat = 590, benchX: CGFloat = 700
    static let lid = 0.6, find = 3.6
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
        watchtower(p, x0 + X[.tree]!, w, t, light)
        quonset(p, x0 + X[.cottage]! - 32, w, t)
        checkpoint(p, x0 + Zone.checkX, w, t)
        armouredCar(p, x0 + Zone.carX, t)
        supplyCrates(p, x0 + Zone.crateX, w, t)
        workbench(p, x0 + Zone.benchX, w, t)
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

    /// The hiding spot: a wall of sandbags laid like bricks, seams and sags, the top row lit.
    static func sandbags(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("ez.sandbags", 44, 19) { x, y in
            let yu = 18 - y, row = yu / 3, off = (row % 2) * 4, bx = (x + off) % 8, inRow = yu % 3
            let half = 22 - Double(row) * 1.5
            guard abs(Double(x) - 21.5) <= half else { return nil }
            if bx == 0 || inRow == 0 && (bx == 1 || bx == 7) { return Zz.sandLo }                           // seams between bags
            if inRow == 2 { return row == 5 || bx < 4 ? Zz.sandHi : Zz.sand }                                 // the bulging top of each bag
            if inRow == 1 && bx == 4 { return 0x8E8258 }                                                     // a stitch
            return Zz.sand
        }, cx - 22 + dx)
    }

    /// The tall thing: a watchtower: steel legs with braces, a ladder, a plank cabin with a tin roof, a searchlight
    /// that sweeps (brighter at night); Claude's face shows in the cabin's window.
    private static func watchtower(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let dx = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("ez.tower", 30, 28) { x, y in
            let yu = 27 - y
            if yu >= 26 { return x >= 0 && x <= 29 ? (yu == 27 ? 0x8A8E90 : 0x5E6266) : nil }               // the tin roof
            if yu >= 17 {                                                                                    // the cabin
                guard x >= 3 && x <= 26 else { return nil }
                if yu == 17 { return 0x4A3A2A }
                if x >= 10 && x <= 19 && yu >= 20 && yu <= 24 { return 0x1A1C20 }                            // its window
                if x == 3 || x == 26 { return 0x4A3A2A }
                return x % 3 == 0 ? 0x5A4630 : 0x6E5638
            }
            if (x == 4 || x == 25) || (x == 5 || x == 24) && yu < 16 { return x < 15 ? Zz.steelHi : Zz.steelLo }   // legs
            if yu == 8 && x > 4 && x < 25 { return Zz.steel }
            if (x - 5 == yu % 8 * 20 / 8 || 24 - x == yu % 8 * 20 / 8) && yu < 16 && yu % 8 != 0 { return Zz.steelLo }   // braces
            if x >= 13 && x <= 16 && yu < 17 { return x == 13 || x == 16 ? 0x6A6E72 : (yu % 2 == 0 ? 0x6A6E72 : nil) }   // the ladder
            return nil
        }, cx - 15 + dx)
        let a = sin(t * 0.4) * 0.8, lx = cx + 13 + dx, ly: CGFloat = 26                                       // the searchlight
        p.px(lx - 1, ly, 3, 2, 0x3A3E42); p.px(lx + 1.5, ly + 0.5, 1, 1, 0xF7F0C8)
        let reach: CGFloat = 60, ex = lx + CGFloat(cos(a)) * reach, ey = ly - CGFloat(abs(sin(a))) * 4 - 22
        let bright: CGFloat = light == .night ? 0.22 : light == .dusk ? 0.12 : 0.05
        p.poly([(lx + 2, ly + 1.5), (lx + 2, ly + 0.5), (ex, max(0, ey)), (ex + 14, max(0, ey + 4))], 0xF7F0C8, bright)
        if w.inside == .tree && w.peek { face(p, cx - 4 + dx, 20, w: 8, h: 4) }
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

    /// The rusted armoured car: an angular hull on eight flat tyres (one gone), hatches, rust, grass on its roof, a
    /// broken aerial whipping in the wind; no gun.
    private static func armouredCar(_ p: Pen, _ cx: CGFloat, _ t: Double) {
        put(p, pixelArt("ez.car", 66, 18) { x, y in
            let yu = 17 - y, fx = Double(x)
            for wx in [8, 20, 44, 56] where (fx - Double(wx)) * (fx - Double(wx)) + Double(yu - 3) * Double(yu - 3) * 1.4 <= 13 {
                if wx == 20 { return nil }                                                                    // a wheel gone
                return abs(fx - Double(wx)) < 1.5 && abs(yu - 3) < 2 ? Zz.steelLo : (yu == 0 ? 0x1A1A1A : 0x2A2A2A)   // flat tyres
            }
            if wx20(x, yu) { return 0x2A2A28 }
            let top = yu <= 13 ? (fx > 8 && fx < 58) : yu <= 15 ? (fx > 18 && fx < 42) : false
            let nose = yu >= 4 && yu <= 11 && fx >= 2 + Double(11 - yu) * 0.8 && fx <= 64 - Double(yu - 4) * 0.5
            guard nose || top else { return nil }
            if (x * 5 + yu * 11) % 23 == 0 || yu == 4 && x % 5 == 0 { return Zz.rust }                       // rust
            if yu == 11 && x > 8 && x < 58 { return Zz.oliveLo }
            if yu == 15 || yu == 13 && (fx <= 18 || fx >= 42) { return Zz.oliveHi }
            if x >= 26 && x <= 32 && yu >= 7 && yu <= 9 { return 0x2A2E2A }                                  // a vision slit
            return fx < 14 ? Zz.oliveHi : Zz.olive
        }, cx - 33)
        for (k, gx) in [22.0, 27, 33, 38].enumerated() {                                                         // grass on the roof
            let sway = CGFloat(sin(t * 1.5 + Double(k))) * 0.5
            p.px(cx - 33 + CGFloat(gx) + sway, 16, 1, 1.5 + CGFloat(k % 2), 0x6A7A40); p.px(cx - 32 + CGFloat(gx), 16, 1, 1, 0x7A8A48)
        }
        let whip = CGFloat(sin(t * 2.2)) * 1.5                                                                    // a bent aerial
        p.px(cx + 16, 14, 0.6, 4, 0x3A3E42); p.px(cx + 16 + whip * 0.5, 18, 0.6, 3, 0x3A3E42)
    }
    private static func wx20(_ x: Int, _ yu: Int) -> Bool { abs(x - 20) <= 3 && yu <= 5 && yu >= 1 }   // the hub where the wheel was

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
