import CoreGraphics
import Foundation

// MARK: Under the sea, in big pixels (one texel = 1 pt) with selective outlines, lit from the surface above. The
// water follows the real hour: bright blue-green by day with shafts of sun, warm near the surface at dawn and dusk,
// near black at night when jellyfish, plankton, coral and the scan site's plants glow. Far off, two reefs in the
// haze and a sunken ship; a silver school that turns as one; a whale shark now and then. A kelp bed, a coral head,
// an anemone with its clownfish, the research station (Claude's home), the scan site, a vent breathing bubbles,
// the big reef.

/// Where the fish get fed, and the timing of the act (seconds into it).
enum Ocean {
    static let feedX: CGFloat = 540, ventX: CGFloat = 722
    static let toss = 1.4, turtleIn = 2.6, turtleEat = 5.0
}

private enum Oz {
    static let rock: UInt32 = 0x4A5A6A, rockHi: UInt32 = 0x6A7E8E, rockLo: UInt32 = 0x34424E
    static let hull: UInt32 = 0xD8E0E6, hullHi: UInt32 = 0xF2F6FA, hullLo: UInt32 = 0x8A98A6, rib: UInt32 = 0x6A7886
}

extension Scenery {
    // MARK: The world

    static func ocean(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, now = Pirate.clock, night = light == .night
        seaWater(p, x0, light, t)
        if let s = w.surprise, s.kind == .whale { whaleShark(p, x0 + s.x, s.t, night) }
        school(p, x0, now, night)
        put(p, sprite("o.sand", 1004, 3.5) { q in                                                                 // the sand
            for i in 0..<1004 {
                let h = hash3(i, 4, 4) % 7
                q.px(CGFloat(i), 0, 1, 2.5, h == 0 ? 0xC9B482 : h == 1 ? 0xF0E2BA : 0xE4D2A0)
                if (i / 9) % 3 == 0 && i % 9 < 5 { q.px(CGFloat(i), 2, 1, 0.5, 0xC9B482) }                          // ripples
                if hash3(i, 5, 5) % 41 == 0 { q.px(CGFloat(i), 2.5, 1, 1, [0x9A8A7A, 0xF4F1EA, 0xE88FA6][Int(hash3(i, 6, 6) % 3)]) }   // pebbles, shells
            }
            for (sx, c) in [(255.0, 0xE8663D), (545, 0xF2A33C), (905, 0xE84F6A)] as [(CGFloat, UInt32)] {          // starfish
                q.px(sx - 2, 2.5, 5, 1, c); q.px(sx, 2.5, 1, 3, c); q.px(sx - 1, 3, 1, 1, shade(c, 1.2))
            }
        }, x0, -2.5)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        put(p, coralSprite(), tx - 16 + dx)
        coralGlow(p, tx - 16 + dx, t, night)
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 20, w: 8, h: 4) }
        anemone(p, x0 + 455, t, shy: abs(w.claudeX - 455) < 40)
        for (gx, h) in [(205.0, 5.0), (222, 7), (590, 6), (690, 5)] as [(CGFloat, CGFloat)] {                       // sea grass
            for k in 0..<3 { for j in 0..<Int(h) - k { p.px((x0 + gx + CGFloat(k) * 2 + CGFloat(sin(t + Double(k) + Double(gx))) * CGFloat(j) * 0.15).rounded(), 1 + CGFloat(j), 1, 1, j % 2 == 0 ? 0x3F8A5A : 0x4E9A68) } }
        }
        p.px(x0 + 385, 1, 3, 2, 0x2A1A30); for k in 0..<5 { p.px(x0 + 384 + CGFloat(k), 3 + CGFloat(k % 2), 0.6, 1, 0x3A2A40) }   // sea urchin
        station(p, x0 + X[.cottage]!, w, t, light)
        feeding(p, x0, w, t)
        scanSite(p, x0 + X[.scanner]!, w, t, night)
        vent(p, x0 + Ocean.ventX, t, night)
        reef(p, x0 + X[.reef]!, w, t, night)
        jellies(p, x0, now, night)
        if night {                                                                                                // glowing plankton
            for i in 0..<22 {
                let a = CGFloat(max(0, sin(now * 0.8 + Double(i) * 2.3)))
                p.px(x0 + CGFloat(hash3(i, 9, 2) % 1000) + CGFloat(sin(now * 0.2 + Double(i))) * 6, 3 + CGFloat(hash3(i, 3, 2) % 24), 0.5, 0.5, 0x6FF2E0, 0.8 * a)
            }
        }
    }

    /// The water for the hour, shimmering light at the surface, shafts of sun; two reefs far off and a sunken ship.
    private static func seaWater(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let stops: [UInt32]
        switch light {
        case .dawn: stops = [0x0A2E54, 0x174A78, 0x3E6A92, 0x9A9AAE]
        case .day: stops = [0x0A3A64, 0x125A88, 0x1E7EAE, 0x46B0D0]
        case .dusk: stops = [0x081E40, 0x143A64, 0x46487A, 0xB07A70]
        case .night: stops = [0x020810, 0x04101E, 0x06182C, 0x0C2638]
        }
        put(p, sprite("o.water.\(light.rawValue)", 1004, 32) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<64 {
                let f = Double(y) / 63 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
            let far = shade(stops[1], 1.15), mid = shade(stops[0], 1.1)
            for x in 0..<1004 {                                                                                   // the far reefs
                let fx = Double(x)
                let hf = 4 + 3 * abs(sin(fx * 0.017)) + 1.5 * sin(fx * 0.09) + (hash3(x / 3, 1, 1) % 3 == 0 ? 1 : 0)
                for y in 0..<Int(hf) { q.px(CGFloat(x), CGFloat(y) + 2, 1, 1, y == Int(hf) - 1 ? shade(far, 1.1) : far) }
            }
            for x in 0..<70 {                                                                                     // the sunken ship
                let fx = Double(x), deck = 7 + fx * 0.06, keel = 2 + abs(fx - 35) * 0.06
                for y in Int(keel)..<Int(deck) { q.px(CGFloat(880 + x), CGFloat(y) + 2, 1, 1, far) }
                if (x == 22 || x == 48) { for y in Int(deck)..<Int(deck) + (x == 22 ? 12 : 7) { q.px(CGFloat(880 + x + (y - Int(deck)) / 4), CGFloat(y) + 2, 1, 1, far) } }
                if x % 9 == 4 { q.px(CGFloat(880 + x), 6, 1.5, 1, shade(far, 0.8)) }                              // portholes
            }
            for x in 0..<1004 {                                                                                   // nearer reef
                let fx = Double(x)
                let hm = 2 + 2.5 * abs(sin(fx * 0.031 + 2)) + (hash3(x / 2, 2, 2) % 4 == 0 ? 1 : 0)
                for y in 0..<Int(hm) { q.px(CGFloat(x), CGFloat(y) + 2, 1, 1, y == Int(hm) - 1 ? shade(mid, 1.25) : mid) }
            }
        }, x0, -2)
        let night = light == .night
        for i in 0..<48 {                                                                                         // shimmer at the surface
            let cx = (x0 + CGFloat(i) * 21 + CGFloat(sin(t * 0.7 + Double(i) * 1.7)) * 5).rounded()
            p.px(cx, (28 + CGFloat(sin(t * 1.1 + Double(i))) * 1).rounded(), 4 + CGFloat(i % 3) * 2, 0.5, 0xD8F6FF, night ? 0.08 : 0.3)
        }
        if !night {
            for i in 0..<6 {                                                                                      // shafts of sun
                let lx = x0 + CGFloat(i) * 180 + 40 + CGFloat(sin(t / 9 + Double(i))) * 25
                p.poly([(lx, 30), (lx + 10, 30), (lx + 26, 1), (lx + 18, 1)], light == .day ? 0xBFF0FF : 0xFFD8B0, light == .day ? 0.08 : 0.05)
            }
        }
    }

    /// A whale shark gliding by far behind: a spotted grey-blue body, a tall tail, a wide mouth.
    private static func whaleShark(_ p: Pen, _ lx: CGFloat, _ st: Double, _ night: Bool) {
        let und = (CGFloat(sin(st * 0.8)) * 1.2).rounded()
        p.c.saveGState(); p.c.setAlpha(night ? 0.35 : 0.6)
        put(p, pixelArt("o.shark", 96, 14, outline: false) { x, y in
            let yu = Double(13 - y), fx = Double(x)
            if fx >= 78 { let k = (fx - 78) / 18; return abs(yu - 6) <= 1 + k * 6 && (yu > 6 || fx > 84) ? 0x1A4A70 : nil }   // the tail
            let half = fx < 8 ? 2.5 + fx * 0.25 : 4.5 - (fx - 8) * 0.04
            guard abs(yu - 6) <= half else { return nil }
            if yu > 6 + half - 1.5 && fx > 34 && fx < 44 && yu > 9 { return 0x1A4A70 }
            if fx < 3 && abs(yu - 5.5) < 0.6 { return 0x0E2A44 }                                                // mouth
            if (x * 3 + y * 5) % 13 == 0 && yu > 5 && fx > 6 { return 0x6A9AC0 }                                // spots
            return yu < 5 ? 0x2A5A80 : 0x1A4A70
        }, lx - 40, 13 + und)
        p.c.restoreGState()
        p.px(lx - 30, 20 + und, 6, 1, 0x1A4A70, night ? 0.35 : 0.6)                                               // the dorsal fin's base
        p.poly([(lx - 2, 25 + und), (lx + 6, 25 + und), (lx + 3, 29 + und)], 0x1A4A70, night ? 0.35 : 0.6)
    }

    /// A silver school weaving across; every so often all of it turns and heads back.
    private static func school(_ p: Pen, _ x0: CGFloat, _ now: Double, _ night: Bool) {
        let ph = now * 0.012, cx = x0 + 500 + CGFloat(sin(ph)) * 440, dir: CGFloat = cos(ph) >= 0 ? 1 : -1
        for k in 0..<18 {
            let fx = (cx + CGFloat((k * 37) % 50) - 25 + CGFloat(sin(now * 1.4 + Double(k))) * 2).rounded()
            let fy = (17 + CGFloat((k * 13) % 8) + CGFloat(sin(now * 0.9 + Double(k) * 0.5)) * 1.2).rounded()
            p.px(fx, fy, 2, 1, night ? 0x5A7A8A : 0xD8EEF8); p.px(fx - dir, fy, 1, 1, night ? 0x3A5A6A : 0x9AB8C8)
            if dir > 0 { p.px(fx + 1, fy + 0.5, 0.5, 0.5, 0x1A2430) } else { p.px(fx, fy + 0.5, 0.5, 0.5, 0x1A2430) }
        }
        for (k, f) in ([(120.0, 12.0, 0xF2D23A, 0xF2D23A), (470, 9, 0x3A7AE8, 0xF2D23A), (700, 14, 0xF27A2A, 0xF4F1EA),
                        (930, 11, 0xF2D23A, 0x3A3A3A), (580, 21, 0xE84F8A, 0x8A4FE8)] as [(CGFloat, CGFloat, UInt32, UInt32)]).enumerated() {   // reef fish
            let (bx, by, c1, c2) = f, a = now * 0.08 + Double(k) * 1.3
            let fx = (x0 + bx + CGFloat(sin(a)) * 40).rounded(), d: CGFloat = cos(a) > 0 ? 1 : -1
            let fy = (by + CGFloat(sin(now * 1.3 + Double(k))) * 1.2).rounded()
            p.px(fx - 2, fy, 4, 2, c1); p.px(fx - 1, fy + 2, 2, 0.5, c1); p.px(fx, fy, 1, 2, c2); p.px(fx - d * 3 - (d < 0 ? 0 : 0), fy, 1, 2, shade(c1, 0.8))
            p.px(fx + d * 1 + (d > 0 ? 0 : -0.5), fy + 1, 0.5, 0.5, 0x1A1410)
        }
    }

    /// A coral head: rock crowned with a purple sea fan, forked orange staghorn, yellow tube sponges, a pink brain coral.
    private static func coralSprite() -> CGImage? {
        pixelArt("o.coral", 32, 24) { x, y in
            let yu = 23 - y, fx = Double(x)
            for (bx, h, lean) in [(18, 18, -0.15), (21, 22, 0.1), (25, 16, 0.3)] as [(Int, Int, Double)] where yu >= 7 && yu <= h {   // staghorn
                let cx = bx + Int((lean * Double(yu - 7)).rounded())
                if x == cx { return yu >= h - 1 ? 0xFFC890 : 0xFF9A4A }
                if x == cx + 1 && yu < h - 1 { return 0xE8702A }
                if yu >= h - 4 && yu < h - 1 && x == cx + (yu - (h - 4)) + 1 { return 0xF2803A }               // forks
                if yu >= h - 5 && yu < h - 2 && x == cx - (yu - (h - 5)) - 1 { return 0xF2803A }
            }
            let rx = fx - 8, ry = Double(yu - 7), r = (rx * rx + ry * ry).squareRoot(), ang = atan2(rx, max(0.01, ry))
            if yu >= 7 && r <= 12 && abs(ang) <= 1.0 {                                                     // the sea fan: ribs and rings
                if r > 11 { return 0xC88AF0 }
                if abs((ang + 1) / 0.25 - ((ang + 1) / 0.25).rounded()) < 0.5 / max(1, r * 0.25) * 1.2 || Int(r) % 4 == 3 { return r > 7 ? 0xB070E8 : 0xA05AD8 }
                return nil
            }
            if x == 8 && yu >= 5 && yu < 8 { return 0x7A3AA8 }
            if x >= 1 && x <= 5 && yu <= 8 - abs(x - 3) {                                                     // tube sponges
                if yu == 8 - abs(x - 3) { return 0x8A6A2A }
                return x % 2 == 0 ? 0xE8C23D : 0xF2D86A
            }
            if inEllipse(x, y, 26, 23 - 2.5, 5, 3.5) && yu <= 5 {                                            // brain coral
                return (x + (yu % 2) * 2) % 4 == 0 ? 0xA84A7A : yu >= 4 ? 0xE89ABE : 0xD87AAA
            }
            let half = 13 - Double(yu) * 0.9
            guard yu < 8 && abs(fx - 15.5) <= half else { return nil }                                       // the rock
            if hash3(x, y, 3) % 7 == 0 { return Oz.rockLo }
            return fx < 15.5 - half + 3 || yu == 7 ? Oz.rockHi : fx > 15.5 + half - 3 ? Oz.rockLo : Oz.rock
        }
    }

    /// Polyps that glow on the coral at night.
    private static func coralGlow(_ p: Pen, _ x: CGFloat, _ t: Double, _ night: Bool) {
        guard night else { return }
        for (k, (cx, cy)) in [(18.0, 16.0), (21, 21), (25, 15), (6, 18), (10, 12), (26, 4)].enumerated() {
            let a = 0.5 + 0.4 * CGFloat(sin(t * 1.3 + Double(k) * 1.9))
            p.px(x + CGFloat(cx), CGFloat(cy), 1, 1, [0x6FF2E0, 0xF27AE8, 0xE8F27A][k % 3], a)
        }
    }

    /// A pink anemone, tentacles swaying, with a clownfish that ducks in when Claude comes close.
    private static func anemone(_ p: Pen, _ x: CGFloat, _ t: Double, shy: Bool) {
        p.px(x - 4, 0, 8, 2.5, 0xB84A7A); p.px(x - 4, 0, 2, 2.5, 0xD86A9A); p.px(x - 4, 2, 8, 0.5, 0x8A2A5A)
        for k in 0..<9 {
            let a = Double(k) / 8 * .pi, sw = CGFloat(sin(t * 1.6 + Double(k))) * 0.6
            for j in 0..<3 {
                p.px((x + CGFloat(-cos(a)) * (2 + CGFloat(j) * 1.6) + sw * CGFloat(j) * 0.5).rounded(), (2.5 + CGFloat(sin(a)) * CGFloat(j) * 1.5 + CGFloat(j)).rounded(), 1, 1, j == 2 ? 0xF7B8D8 : 0xE87AB0)
            }
        }
        let fy: CGFloat = shy ? 3 : (8 + CGFloat(sin(t * 1.5)) * 1.2).rounded(), fx = (x + (shy ? 0 : CGFloat(sin(t * 0.8)) * 5)).rounded()
        p.px(fx - 2, fy, 4, 2, 0xF27A2A); p.px(fx - 1, fy, 1, 2, 0xF4F1EA); p.px(fx + 1, fy, 0.5, 2, 0xF4F1EA); p.px(fx - 3, fy, 1, 2, 0xE0602A)
        p.px(fx + 1.5, fy + 1, 0.5, 0.5, 0x1A1410)
    }

    /// The hiding spot: a kelp bed, tall golden-olive stipes with blades and little gas bladders, swaying.
    static func kelpBed(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        for (i, bx) in ([-13, -7, -1, 5, 11] as [CGFloat]).enumerated() {
            let h = [24, 28, 22, 27, 20][i]
            for k in 0..<h {
                let sway = (CGFloat(sin(t * 0.7 + Double(k) * 0.12 + Double(i))) * CGFloat(k) * 0.08).rounded()
                let x = cx + bx + sway + dx, y = CGFloat(k)
                p.px(x, y, 1, 1, k % 3 == 0 ? 0x6A5A1E : 0x8A7A2A)
                if k % 4 == 2 { let s: CGFloat = (k / 4) % 2 == 0 ? 1 : -3; p.px(x + s, y, 3, 1, i % 2 == 0 ? 0xB89A3A : 0xA8903A); p.px(x + s + (s > 0 ? 2 : 0), y + 1, 1, 1, 0xC8AA4A) }
                if k % 8 == 6 { p.px(x, y + 0.5, 1, 1, 0xD8C25A) }                                              // a bladder
            }
        }
    }

    /// Home: a research station: a riveted dome on a ring with an orange band, round-cornered portholes, a hatch,
    /// searchlights either side, a mast with a light, a line up to a buoy, barnacles; bubbles from its vent.
    private static func station(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let hx = cx - 38, hd = shake(w, .cottage), night = light == .night
        put(p, pixelArt("o.station", 76, 24) { x, y in
            let yu = 23 - y, fx = Double(x) + 0.5 - 38
            if yu < 3 { return abs(fx) <= 37 ? (yu == 2 ? 0xE8863D : yu == 1 ? 0xC86A2A : Oz.rib) : nil }      // the ring
            let u = fx / 34, v = Double(yu - 3) / 20
            guard u * u + v * v <= 1 else { return nil }
            if u * u + v * v > 0.86 { return u < 0.2 && v > 0.2 ? Oz.hullHi : Oz.hullLo }                    // the lit rim
            if (yu - 3) % 6 == 5 { return x % 3 == 0 ? Oz.hullLo : Oz.rib }                                  // ribs with rivets
            if abs(fx) > 8 && Int(abs(fx)) % 12 == 0 { return Oz.rib }
            if yu < 6 && hash3(x, y, 8) % 5 == 0 { return 0x5A8A6A }                                          // barnacles, weed
            return u < -0.3 && v > 0.3 ? Oz.hullHi : u > 0.5 ? 0xB8C4CE : Oz.hull
        }, hx + hd)
        for wx in [hx + 12, hx + 54] {                                                                         // portholes
            p.px(wx + hd, 9, 10, 8, Oz.rib); p.px(wx + 1 + hd, 10, 8, 6, 0x0E2A3E)
            p.px(wx + hd, 9, 1, 1, Oz.hull); p.px(wx + 9 + hd, 9, 1, 1, Oz.hull); p.px(wx + hd, 16, 1, 1, Oz.hull); p.px(wx + 9 + hd, 16, 1, 1, Oz.hull)
            if !w.lit { p.px(wx + 2 + hd, 14, 2, 1, 0x9FE0FF, 0.5) }
        }
        let door: UInt32 = w.doorOpen ? 0x06141C : 0x5E6E7A                                                   // the hatch
        p.px(hx + 32 + hd, 2, 12, 10, Oz.rib); p.px(hx + 33 + hd, 2, 10, 9, door); p.px(hx + 34 + hd, 11, 8, 1, door)
        if !w.doorOpen { p.px(hx + 36 + hd, 5, 4, 3, 0x9AA8B4); p.px(hx + 37 + hd, 6, 2, 1, door); p.px(hx + 33 + hd, 2, 0.5, 9, 0x8A98A6) }   // its wheel
        p.px(hx + 37 + hd, 23, 1.5, 4, Oz.rib); p.px(hx + 36 + hd, 27, 3.5, 1, Oz.hullLo)                        // mast and light
        p.px(hx + 37 + hd, 28, 1.5, 1, Int(t * 1.2) % 2 == 0 ? 0x6FF2E0 : 0x1E4A5A)
        for k in 0..<3 { p.px(hx + 47 + hd + CGFloat(k % 2), 23 + CGFloat(k) * 2.5, 0.5, 2, 0x8A98A6, 0.6) }     // the buoy line
        for (side, lx) in [(-1.0, hx - 1), (1, hx + 75)] as [(CGFloat, CGFloat)] {                              // searchlights
            p.px(lx + hd - 1, 0, 2, 7, Oz.rib); p.px(lx + hd - 1.5, 7, 3, 2, Oz.hullLo); p.px(lx + hd + side * 1.5 - (side > 0 ? 0 : 1), 7.5, 1, 1, 0xF7F0C8)
            p.poly([(lx + side * 2, 8.5), (lx + side * 2, 7.5), (lx + side * 18, 0), (lx + side * 12, 0)], 0xF7F0C8, night ? 0.18 : 0.07)
        }
        for k in 0..<4 {                                                                                       // bubbles from the vent
            let u = CGFloat((t * 0.35 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px((hx + 30 + hd + CGFloat(sin(Double(u) * 9)) * 1).rounded(), 23 + u * 7, 1, 1, 0xBFE8F8, 0.7 * (1 - u))
        }
        homeState(p, hx, w, t, windows: [12, 54], wy: 9, chimney: (30, 25))
    }

    /// Claude scatters food: flakes drift down; fish dash in and circle while they eat; one time in twenty a sea
    /// turtle glides in from the right for its share.
    private static func feeding(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        guard let f = w.feedT, f > Ocean.toss else { return }
        let fx = x0 + Ocean.feedX, u = f - Ocean.toss
        for k in 0..<9 where u < 5 {                                                                           // flakes
            let fy = 18 - CGFloat(u) * (2.5 + CGFloat(k % 3) * 0.6)
            if fy > 1 { p.px((fx - 6 + CGFloat(k) * 1.6 + CGFloat(sin(u * 2 + Double(k))) * 1).rounded(), fy.rounded(), 0.6, 0.6, 0xC8945A) }
        }
        let gather = CGFloat(seg(u, 0.2, 1.4)) * CGFloat(1 - seg(f, Director.feedFor - 0.8, Director.feedFor + 0.6))
        for k in 0..<8 {                                                                                       // fish dash in and circle
            let a = Double(k) / 8 * 2 * .pi + t * (1.2 + Double(k % 3) * 0.2), home = k % 2 == 0 ? -60.0 : 70.0
            let cx = fx + CGFloat(home) * (1 - gather) + CGFloat(cos(a)) * 8 * gather, cy = 12 + CGFloat(sin(a)) * 4 * gather + CGFloat(k % 3)
            let d: CGFloat = -sin(a) >= 0 ? 1 : -1, c: UInt32 = [0xF2D23A, 0x3A7AE8, 0xF27A2A, 0xE84F8A][k % 4]
            let ax = cx.rounded(), ay = cy.rounded()
            p.px(ax - 1.5, ay, 3, 2, c); p.px(ax - 1.5 - d * 2 + (d > 0 ? 0 : 2), ay + 0.5, 1, 1, shade(c, 0.75)); p.px(ax + d * 0.5, ay + 1, 0.5, 0.5, 0x1A1410)
        }
        guard w.feedTurtle && f > Ocean.turtleIn else { return }
        let k = CGFloat(power2Out(seg(f, Ocean.turtleIn, Ocean.turtleEat))), lx = (fx + 80 - 70 * k).rounded(), ly = (14 + CGFloat(sin(f * 1.5)) * 1).rounded()
        let flap = Int(f * 3) % 2 == 0
        put(p, pixelArt("o.turtle", 18, 9) { x, y in                                                           // a green sea turtle
            let yu = 8 - y
            if x <= 3 && yu >= 3 && yu <= 5 { return x == 1 && yu == 5 ? 0x1A1410 : 0x7AA05A }               // head
            if inEllipse(x, y, 10, 4.5, 6.5, 3.8) {                                                         // the shell
                return (x + (yu / 3) * 3) % 5 == 0 || yu == 4 ? 0x4A6A2A : yu >= 6 ? 0x9AB86A : 0x6A8A3A
            }
            return nil
        }, lx - 9, ly)
        p.px(lx - 4, ly + (flap ? 0 : -1.5), 3, 1.5, 0x7AA05A); p.px(lx + 5, ly + (flap ? -1 : 0.5), 2.5, 1, 0x7AA05A)   // flippers
    }

    /// The scan site: a research beacon on a tripod with a lamp and a little dish over a bed of glowing plants;
    /// while Claude scans, a fan of light sweeps the plants.
    private static func scanSite(_ p: Pen, _ sc: CGFloat, _ w: WorldState, _ t: Double, _ night: Bool) {
        for (i, (bx, h)) in [(-10.0, 7.0), (-4, 10), (3, 8), (9, 6)].enumerated() {
            let g = min(1, 0.55 + 0.35 * CGFloat(sin(t * 1.1 + Double(i) * 1.7)) + (w.scanT != nil ? 0.2 : 0) + (night ? 0.2 : 0))
            for j in 0..<Int(h) { p.px(sc + CGFloat(bx) + (j % 3 == 1 ? 0.5 : 0), CGFloat(j), 1, 1, 0x2A6A5A) }
            p.px(sc + bx - 1, h, 3, 3, 0x6FF2E0, g); p.px(sc + bx - 2, h + 1, 5, 1, 0x6FF2E0, g); p.px(sc + bx, h + 2, 1, 1, 0xD8FFF8, g)
            p.px(sc + bx - 3, h - 1, 7, 6, 0x6FF2E0, g * (night ? 0.2 : 0.1))
        }
        let bx = sc + 15
        p.px(bx - 3, 0, 1, 4, Oz.rib); p.px(bx + 3, 0, 1, 4, Oz.rib); p.px(bx - 2, 3, 5, 1, Oz.hullLo)              // tripod
        p.px(bx - 0.5, 4, 1.5, 9, Oz.hullLo); p.px(bx - 0.5, 4, 0.5, 9, Oz.hullHi)
        p.px(bx - 2, 13, 4, 3, Oz.hull); p.px(bx - 2, 15.5, 4, 0.5, Oz.hullHi); p.px(bx - 1, 14, 2, 1, Int(t * 2) % 2 == 0 ? 0x4FD8E8 : 0x1E4A5A)
        p.px(bx + 2, 16, 3, 1, Oz.hullLo); p.px(bx + 3, 17, 1, 2, Oz.hullLo)                                    // dish
        if let s = w.scanT {
            let sweep = CGFloat(sin(s * 2)) * 10
            p.poly([(bx - 2, 14), (bx - 2, 15), (sc + sweep - 6, 0), (sc + sweep + 6, 0)], 0x6FF2E0, 0.18)
            p.px(sc + sweep - 6, 0, 12, 0.5, 0xD8FFF8, 0.6)
        }
    }

    /// A vent in the sand, a little rock chimney breathing chains of bubbles; it glows faintly at night.
    private static func vent(_ p: Pen, _ x: CGFloat, _ t: Double, _ night: Bool) {
        put(p, pixelArt("o.vent", 9, 7) { x, y in
            let yu = 6 - y, half = 4 - Double(yu) * 0.4
            guard abs(Double(x) - 4) <= half else { return nil }
            if yu == 6 && abs(x - 4) <= 1 { return 0x1A1A20 }
            return x < 3 ? Oz.rockHi : x > 5 ? Oz.rockLo : Oz.rock
        }, x - 4.5)
        if night { p.px(x - 1, 6, 2, 1, 0xF2803A, 0.6 + 0.2 * CGFloat(sin(t * 2))); p.px(x - 3, 6, 6, 4, 0xF2803A, 0.08) }
        for k in 0..<7 {
            let u = CGFloat((t * 0.4 + Double(k) / 7).truncatingRemainder(dividingBy: 1))
            p.px((x - 0.5 + CGFloat(sin(Double(u) * 12 + Double(k))) * 1.2).rounded(), (7 + u * 22).rounded(), k % 3 == 0 ? 1.5 : 1, k % 3 == 0 ? 1.5 : 1, 0xBFE8F8, 0.75 * (1 - u))
        }
    }

    /// The big reef: a mound of rock with a coral head, a table coral, colourful bits, a second anemone.
    private static func reef(_ p: Pen, _ rc: CGFloat, _ w: WorldState, _ t: Double, _ night: Bool) {
        let rs = shake(w, .reef)
        put(p, pixelArt("o.reef", 64, 13) { x, y in
            let yu = 12 - y, fx = Double(x) - 31.5
            if yu >= 8 && x >= 38 && x <= 58 { return yu == 9 ? (x % 3 == 0 ? 0x2E9A80 : 0x3AB89A) : yu == 8 && x == 47 ? 0x2E9A80 : nil }   // table coral
            if yu < 8 && x == 47 { return 0x2E9A80 }
            let h = 9 - fx * fx / 120
            guard Double(yu) <= h else { return nil }
            if hash3(x, y, 9) % 6 == 0 { return Oz.rockLo }
            if Double(yu) > h - 1 { return fx < 0 ? Oz.rockHi : Oz.rock }
            return fx < -18 ? Oz.rockHi : fx > 18 ? Oz.rockLo : Oz.rock
        }, rc - 32 + rs)
        put(p, coralSprite(), rc - 30 + rs, 6)
        coralGlow(p, rc - 30 + rs, t + 2, night)
        anemone(p, rc + 18 + rs, t + 1, shy: abs(w.claudeX - (rc - World.fixedX[.reef]! + 18)) < 30)
        for (k, (bx, by)) in [(-24.0, 4.0), (8, 8), (26, 4)].enumerated() {                                    // little colourful bits
            p.px(rc + bx + rs, by, 2, 2, [0xE84F8A, 0xF2D23A, 0x8A4FE8][k]); p.px(rc + bx + rs, by + 2, 1, 1, 0xF4F1EA, 0.6)
        }
        p.px(rc - 27 + rs, 2, 3, 1, 0xE8663D); p.px(rc - 26 + rs, 1, 1, 3, 0xE8663D)                             // a starfish on the rock
    }

    /// Jellyfish drifting up and down; they glow at night.
    private static func jellies(_ p: Pen, _ x0: CGFloat, _ now: Double, _ night: Bool) {
        for (k, jc) in ([(110.0, 0xE8A8D8), (590, 0xB8A8F0), (880, 0xE8A8D8)] as [(Double, UInt32)]).enumerated() {
            let (jx, c) = jc
            let pulse = Int(now * 1.5 + Double(k)) % 3 == 0
            let x = (x0 + CGFloat(jx) + CGFloat(sin(now * 0.05 + Double(k))) * 30).rounded(), y = (17 + CGFloat(sin(now * 0.2 + Double(k) * 2)) * 6).rounded()
            let a: CGFloat = night ? 0.9 : 0.6
            if night { p.px(x - 3, y - 4, 7, 8, c, 0.12) }
            p.px(x - (pulse ? 2.5 : 2), y, pulse ? 5 : 4, 2, c, a); p.px(x - 1, y + 2, 2, 1, c, a); p.px(x - 1, y + 1, 1, 1, 0xFFFFFF, a * 0.6)
            for j in 0..<3 { for s in 0..<4 { p.px(x - 1.5 + CGFloat(j) * 1.5 + (CGFloat(s % 2) * 0.5), y - 1 - CGFloat(s), 0.5, 1, c, a * (1 - CGFloat(s) * 0.2)) } }
        }
    }

    /// The pet here: a little octopus: a round head with a lit side, big eyes, curling arms.
    static func octopus(_ p: Pen, _ x: CGFloat, _ t: Double, moving: Bool, wag: CGFloat) {
        let bob = (CGFloat(sin(t * 3)) * 0.5).rounded()
        for k in 0..<4 {
            let wig = (CGFloat(sin(t * 6 + Double(k))) * (moving ? 1 : 0.4) + (k < 2 ? -wag : wag) * 0.3).rounded()
            p.px(x - 4 + CGFloat(k) * 2 + wig, 0, 1, 3 + bob, 0xA85A90); p.px(x - 4 + CGFloat(k) * 2 + wig + (k < 2 ? -1 : 1), 0, 1, 1, 0xA85A90)
        }
        p.px(x - 4, 3 + bob, 8, 4, 0xB86AA0); p.px(x - 3, 7 + bob, 6, 1, 0xB86AA0); p.px(x - 3, 6 + bob, 2, 1, 0xD88AC0)
        p.px(x - 2, 4 + bob, 1.5, 1.5, 0xF4F1EA); p.px(x + 0.5, 4 + bob, 1.5, 1.5, 0xF4F1EA)
        p.px(x - 1.5, 4 + bob, 1, 1, 0x1A1410); p.px(x + 1, 4 + bob, 1, 1, 0x1A1410)
    }
}
