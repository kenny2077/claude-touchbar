import CoreGraphics
import Foundation

// MARK: Neon city, in big pixels (one texel = 1 pt) with selective outlines, lit mostly by its own signs. Always
// night: a violet evening, a blue-black deep night, mist before dawn. Three ranges of towers with lit windows and red
// beacons, a giant stepped tower with light bands, lanes of flying cars, picture signs (no words) that move and now
// and then flicker, a hologram koi swimming over the roofs. Rain that splashes on wet asphalt that mirrors the neon,
// steam from a manhole. Crates, a slim neon tower, Claude's apartment, a street sign that keeps
// flickering, the vending machine, the arcade, the capsule hotel.

/// The broken sign Claude fixes, and the timing of the act (seconds into it).
enum Neon {
    static let signX: CGFloat = 410, manholeX: CGFloat = 520
    static let tap = 1.6, wave = 2.4
    /// The four neon colours; the street's palette turns by `shift` after a spark.
    static let colours: [UInt32] = [0xE84FA8, 0x4FD8E8, 0xE8C23D, 0x8FE8A8]
}

private enum Cz {
    static let wall: UInt32 = 0x3A3E48, wallHi: UInt32 = 0x4E5260, wallLo: UInt32 = 0x2A2E36, dark: UInt32 = 0x15161E
}

extension Scenery {
    /// Neon colour `i` at stage x: while a colour wave runs out from the sign, places it has not reached keep the old palette.
    private static var cityX0: CGFloat = 0
    private static func neon(_ i: Int, _ x: CGFloat, _ w: WorldState) -> UInt32 {
        var s = w.neonShift
        if w.signSpark, let e = w.signT, e >= Neon.wave, abs(x - cityX0 - Neon.signX) > CGFloat(e - Neon.wave) * 500 { s -= 1 }
        return Neon.colours[((i + s) % 4 + 4) % 4]
    }

    // MARK: The world

    static func cyber(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, now = Pirate.clock
        cityX0 = x0
        citySky(p, x0, light, w, t, now)
        put(p, sprite("c.street", 1004, 1.5) { q in                                                           // wet asphalt
            for i in 0..<1004 { q.px(CGFloat(i), 0, 1, 1.5, hash3(i, 2, 2) % 5 == 0 ? 0x1C1E28 : 0x14161E) }
        }, x0, -1.5)
        for (k, rx) in [120.0, 300, 410, 600, 680, 775, 900].enumerated() {                                     // the neon mirrored in it
            let c = neon(k, x0 + CGFloat(rx), w)
            for j in 0..<5 { p.px(x0 + CGFloat(rx) - 5 + CGFloat(j) * 2.5 + CGFloat(sin(t * 3 + Double(j + k))) * 0.5, -1.5, 1, 1.5, c, 0.35 - CGFloat(j % 2) * 0.12) }
        }
        for (k, px) in [235.0, 470, 860].enumerated() {                                                         // puddles with ripples
            p.px(x0 + px - 8, -0.5, 16, 0.5, neon(k + 1, x0 + px, w), 0.3)
            let u = CGFloat((t * 0.8 + Double(k) * 0.37).truncatingRemainder(dividingBy: 1))
            p.px(x0 + px - 1 - u * 4, -0.5, 2 + u * 8, 0.5, 0xC8D8F0, 0.5 * (1 - u))
        }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        slimTower(p, x0 + X[.tree]!, w, t)
        apartment(p, x0 + X[.cottage]! - 32, w, t)
        signPost(p, x0 + Neon.signX, w, t)
        steam(p, x0 + Neon.manholeX, 0, t, 0.6)
        p.px(x0 + Neon.manholeX - 4, -0.5, 8, 0.5, 0x3A3E48); p.px(x0 + Neon.manholeX - 3, -0.5, 1, 0.5, 0x5A5E6A)
        vending(p, x0 + X[.vending]!, w, t)
        arcadeCab(p, x0 + X[.arcade]!, w, t)
        capsules(p, x0 + X[.tent]!, w, t)
        for k in 0..<10 {                                                                                       // rain splashing on the street
            let s = Int(t * 6) + k * 7, sx = x0 + CGFloat(hash3(s, k, 4) % 1000)
            p.px(sx - 1, 0, 0.5, 0.5, 0xA8C0E0, 0.6); p.px(sx + 0.5, 0, 0.5, 0.5, 0xA8C0E0, 0.6); p.px(sx - 0.25, 0.5, 0.5, 0.5, 0xA8C0E0, 0.4)
        }
    }

    /// The sky for the hour (always night), three ranges of towers with lit windows and beacons, a giant stepped
    /// tower with bands of light, picture signs, lanes of flying cars, a hologram koi now and then.
    private static func citySky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ w: WorldState, _ t: Double, _ now: Double) {
        let key = light == .night ? "n" : light == .dawn ? "m" : "e", stops: [UInt32]
        switch light {
        case .night: stops = [0x1A1A30, 0x10122A, 0x080A1A, 0x04050E]
        case .dawn: stops = [0x4A5068, 0x2E3450, 0x1A1E36, 0x0E1022]
        default: stops = [0x5A2A5A, 0x3A1E50, 0x1A1238, 0x0A0818]
        }
        put(p, sprite("c.sky.\(key)", 1004, 30) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<60 {
                let f = Double(y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
            // The giant stepped tower far off, with bands of amber light.
            for (i, (hw, y0)) in [(70.0, 0.0), (56, 6), (42, 12), (28, 18), (14, 23)].enumerated() {
                q.px(560 - CGFloat(hw), CGFloat(y0), CGFloat(hw) * 2, 6, shade(stops[1], 0.75))
                q.px(560 - CGFloat(hw), CGFloat(y0) + 5, CGFloat(hw) * 2, 1, shade(stops[1], 0.95))
                if i < 4 { for x in stride(from: 560 - hw + 3, to: 560 + hw - 3, by: 2) { q.px(CGFloat(x), CGFloat(y0) + 4, 1, 0.5, 0xC87A3A, hash3(Int(x), i, 1) % 3 == 0 ? 0.2 : 0.5) } }
            }
            // Three ranges of towers, farther ones paler in the haze, windows lit here and there.
            for (layer, (tone, win, step)) in [(shade(stops[1], 0.95), 0.25, 23), (shade(stops[0], 0.55), 0.4, 31), (shade(stops[0], 0.35), 0.6, 41)].enumerated() {
                var x = layer * 9
                while x < 1004 {
                    let bw = 12 + Int(hash3(x, layer, 3) % 16), bh = 20 - layer * 4 + Int(hash3(x, layer, 4) % 9)
                    if layer < 2 && abs(x + bw / 2 - 560) < 70 { x += bw + 2; continue }
                    for yy in 0..<bh { for xx in 0..<bw {
                        let lit = xx % 3 == 1 && yy % 3 == 1 && yy < bh - 2 && hash3(x + xx, yy, layer) % 4 == 0
                        q.px(CGFloat(x + xx), CGFloat(yy), 1, 1, lit ? (hash3(xx, yy, x) % 3 == 0 ? 0x9FD8F0 : 0xE8C27A) : yy == bh - 1 ? shade(tone, 1.3) : tone, lit ? CGFloat(win) : 1)
                    } }
                    if bw > 18 { q.px(CGFloat(x + 3), CGFloat(bh), CGFloat(bw - 6), 1, tone) }                 // a setback
                    x += bw + step / 6 + Int(hash3(x, layer, 5) % 4)
                }
            }
            if light == .dawn { for y in 0..<8 { q.px(0, CGFloat(y), 1004, 1, 0x8A90A8, 0.06) } }             // mist
        }, x0, 0)
        for (k, bx) in [70.0, 250, 640, 930].enumerated() where Int(t * 0.8 + Double(k)) % 2 == 0 {           // red beacons
            p.px(x0 + CGFloat(bx), 26 - CGFloat(k % 2) * 3, 1, 1, 0xE8463D)
        }
        // Lanes of flying cars: white lights one way, red the other.
        for k in 0..<7 {
            let lane = k % 2, sp = lane == 0 ? 22.0 : -17.0, u = (now * sp / 1100 + Double(k) * 0.29).truncatingRemainder(dividingBy: 1)
            let fx = x0 + CGFloat((u + 1).truncatingRemainder(dividingBy: 1)) * 1100 - 50, fy: CGFloat = lane == 0 ? 25 : 22.5
            p.px(fx, fy, 1.5, 0.5, lane == 0 ? 0xF4F0E0 : 0xE8463D, 0.85); p.px(fx + (lane == 0 ? -2.5 : 2.5), fy, 1, 0.5, lane == 0 ? 0xE8463D : 0xF4F0E0, 0.5)
        }
        billboards(p, x0, w, t)
        // A hologram koi swims over the roofs now and then.
        let kp = now.truncatingRemainder(dividingBy: 140)
        if kp < 36 {
            let kx = x0 + 1040 - CGFloat(kp / 36) * 1100, a: CGFloat = 0.45 * CGFloat(min(1, min(kp, 36 - kp) / 3))
            let hs: [CGFloat] = [2, 3, 4, 4, 3.5, 3, 2, 1.5, 1]
            for (s, h) in hs.enumerated() {                                                                 // a fish body tapering to the tail
                let sx = kx + CGFloat(s), sy = (24 + CGFloat(sin(now * 2.5 - Double(s) * 0.5)) * CGFloat(s) * 0.15).rounded()
                p.px(sx, sy - h / 2, 1, h, s == 2 || s == 5 ? 0xF4A0D0 : 0x8FE8F8, a)
                if s == 8 { p.px(sx + 1, sy - 2, 1, 1.5, 0x8FE8F8, a); p.px(sx + 1, sy + 0.5, 1, 1.5, 0x8FE8F8, a) }   // the tail fork
                if s == 3 { p.px(sx, sy - 3, 1.5, 1, 0x8FE8F8, a * 0.8); p.px(sx, sy + 2, 1.5, 1, 0x8FE8F8, a * 0.8) }  // fins
            }
            p.px(kx + 1, 24.5, 0.5, 0.5, 0xFFFFFF, min(1, a * 2))
            if Int(now * 7) % 9 == 0 { p.px(kx, 21, 14, 6, 0x8FE8F8, a * 0.3) }                                   // a glitch
        }
    }

    /// Picture signs on the towers (no words): a steaming bowl, a cat face that blinks, a koi in a frame, a turning
    /// diamond; each now and then flickers.
    private static func billboards(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        func frame(_ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat, _ c: UInt32, _ k: Int) -> CGFloat {
            let on: CGFloat = hash3(Int(t * 9), k, 7) % 40 == 0 ? 0.25 : 1
            p.px(x - 1, y - 1, bw + 2, bh + 2, c, 0.1 * on); p.px(x, y, bw, bh, 0x0A0A14, 0.85)
            p.px(x, y, bw, 0.5, c, 0.9 * on); p.px(x, y + bh - 0.5, bw, 0.5, c, 0.9 * on); p.px(x, y, 0.5, bh, c, 0.9 * on); p.px(x + bw - 0.5, y, 0.5, bh, c, 0.9 * on)
            return on
        }
        var x = x0 + 112, c = neon(0, x0 + 120, w), on = frame(x, 14, 16, 10, c, 0)                                   // a bowl of noodles, steaming
        p.px(x + 4, 16, 8, 1, c, on); p.px(x + 3, 17, 10, 1, c, on); p.px(x + 4, 18, 8, 0.5, neon(2, x0 + 120, w), on)
        for k in 0..<3 { let u = CGFloat((t * 0.7 + Double(k) / 3).truncatingRemainder(dividingBy: 1)); p.px(x + 5 + CGFloat(k) * 2.5 + CGFloat(sin(Double(u) * 6)) * 0.5, 19 + u * 3.5, 0.5, 1, 0xF4F0E0, on * (1 - u)) }
        x = x0 + 462; c = neon(1, x0 + 470, w); on = frame(x, 18, 14, 9, c, 1)                                         // a cat face
        p.px(x + 3, 24, 1, 2, c, on); p.px(x + 10, 24, 1, 2, c, on); p.px(x + 3, 20, 8, 0.5, c, on)
        let blink = Int(t * 0.8) % 4 == 0
        p.px(x + 4.5, 22, 1.5, blink ? 0.5 : 1.5, neon(2, x0 + 470, w), on); p.px(x + 8, 22, 1.5, blink ? 0.5 : 1.5, neon(2, x0 + 470, w), on)
        x = x0 + 710; c = neon(3, x0 + 775, w); on = frame(x, 13, 18, 10, c, 2)                                        // a koi in a frame
        let kx = x + 4 + CGFloat((Int(t * 4)) % 10)
        p.px(kx, 17, 4, 2, neon(0, x0 + 775, w), on); p.px(kx - 1.5, 17.5, 1.5, 1, neon(0, x0 + 775, w), on); p.px(kx + 3, 18, 0.5, 0.5, 0xFFFFFF, on)
        x = x0 + 893; c = neon(2, x0 + 900, w); on = frame(x, 16, 14, 11, c, 3)                                        // a turning diamond
        let wd = CGFloat(abs(cos(t * 1.2))) * 4 + 0.5
        for k in 0..<4 { let hw = wd * (1 - CGFloat(abs(k - 2)) / 2.5); p.px((x + 7 - hw).rounded(), 18 + CGFloat(k) * 1.5, hw * 2, 1.5, k % 2 == 0 ? c : neon(1, x0 + 900, w), on) }
    }

    /// Rising steam.
    private static func steam(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ t: Double, _ a: CGFloat) {
        for k in 0..<4 {
            let u = CGFloat((t * 0.3 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
            p.px((x - 2 + CGFloat(sin(Double(u) * 5 + Double(k))) * 2 - u * 2).rounded(), (y + u * 12).rounded(), 3 + u * 3, 2, 0xC8CCD8, a * (1 - u) * 0.5)
        }
    }

    /// The hiding spot: crates stacked under a tarp, hazard stripes, a neon strip.
    static func crateStack(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("c.crates", 32, 20) { x, y in
            let yu = 19 - y
            if x < 16 && yu < 12 { return x == 0 || x == 15 || yu == 0 || yu == 11 || x == yu + 2 ? 0x2A2E36 : x < 3 ? 0x4E5260 : 0x3A3F4A }
            if x >= 16 && yu < 16 {
                if yu == 12 || yu == 13 { return (x + yu) % 4 < 2 ? 0xE8C23D : 0x1A1A1E }
                return x == 16 || x == 31 || yu == 0 || yu == 15 ? 0x23262E : 0x2E333D
            }
            if x >= 5 && x < 17 && yu >= 12 && yu < 20 { return yu == 19 || x == 5 ? 0x5A6A50 : (x + yu) % 5 == 0 ? 0x3A4A34 : 0x4A5A42 }   // the tarp
            return nil
        }, cx - 15 + dx)
        p.px(cx - 15 + dx, 6, 16, 0.5, neon(1, cx, w), 0.6 + 0.2 * CGFloat(sin(t * 2)))
    }

    /// The tall thing: a slim concrete tower with setbacks, a few windows, an antenna.
    private static func slimTower(_ p: Pen, _ bx: CGFloat, _ w: WorldState, _ t: Double) {
        let bd = shake(w, .tree, dur: 0.6)
        put(p, pixelArt("c.tower", 20, 26) { x, y in
            let yu = 25 - y, fx = Double(x) - 9.5
            let half: Double = yu < 16 ? 9 : yu < 22 ? 7 : 5
            guard abs(fx) <= half else { return nil }
            if yu == 15 || yu == 21 || yu == 25 { return Cz.wallHi }                                         // ledges
            if yu % 4 == 0 { return Cz.wallLo }                                                              // floor joints
            return fx < -half + 2 ? Cz.wallHi : fx > half - 2 ? Cz.wallLo : Cz.wall
        }, bx - 10 + bd)
        for (i, (wx, wy)) in [(-6.0, 12.0), (3, 12), (-6, 6), (3, 6), (-4, 18), (2, 18)].enumerated() {
            p.px(bx + CGFloat(wx) + bd, CGFloat(wy), 3, 2, Int(t * 0.2 + Double(i * 3)) % 5 == 0 ? 0xE8C27A : Cz.dark, 0.9)
        }
        p.px(bx + bd, 26, 1, 3, 0x6E747A); p.px(bx + bd, 29, 1, 1, Int(t) % 2 == 0 ? 0xE84F4F : 0x5A2020)
        if w.inside == .tree && w.peek { face(p, bx - 4 + bd, 25, w: 8, h: 4) }
    }

    /// Home: old shipping containers stacked into a home: teal and rust ones side by side on the street, a grey
    /// one across them, a short mustard one on top with a lamp and an antenna. Ribbed sides, corner castings, a
    /// doorway set into the teal one with a step, windows, a ladder up the side, an air-con box.
    private static func apartment(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage)
        put(p, pixelArt("c.containers", 64, 27) { x, y in
            let yu = 26 - y
            // (x from, x to, y from, y to, body, light, dark)
            let boxes: [(Int, Int, Int, Int, UInt32, UInt32, UInt32)] = [
                (30, 53, 21, 26, 0xB8902A, 0xD8AE48, 0x8A6A1E),          // mustard, on top
                (6, 49, 11, 20, 0x5E646E, 0x7A808A, 0x464B54),           // grey, across
                (1, 35, 0, 10, 0x2E6A6A, 0x4A8A88, 0x1E4A4A),            // teal, the door's
                (36, 62, 0, 10, 0x8A4A32, 0xA8644A, 0x6A3424)]           // rust
            for (x0, x1, y0, y1, body, hi, lo) in boxes where x >= x0 && x <= x1 && yu >= y0 && yu <= y1 {
                let corner = (x <= x0 + 1 || x >= x1 - 1) && (yu <= y0 + 1 || yu >= y1 - 1)
                if corner { return 0x2A2A2E }                                                               // corner castings
                if yu == y1 { return hi }                                                                   // top rail, lit
                if yu == y0 { return lo }                                                                   // bottom rail
                if x == x0 { return hi }
                if x == x1 { return lo }
                if (x - x0) % 2 == 0 { return lo }                                                          // ribs
                return hash3(x, y, 5) % 11 == 0 ? shade(body, 0.85) : body
            }
            if x >= 50 && x <= 52 && yu >= 11 && yu <= 21 { return x == 51 ? (yu % 2 == 0 ? 0x6E747A : nil) : 0x6E747A }   // the ladder
            return nil
        }, hx)
        p.px(hx + 11 + hd, 0, 12, 10, 0x1A1C22); p.px(hx + 10, 0, 14, 0.6, 0x5A5E6A)                          // the doorway, a step
        if w.doorOpen { p.px(hx + 12 + hd, 0.6, 10, 9, 0x0A0C12) }
        else {
            p.px(hx + 12 + hd, 0.6, 10, 9, 0x3A5A5E); p.px(hx + 12 + hd, 9, 10, 0.6, 0x4A6E72)
            p.px(hx + 14 + hd, 5, 6, 2.5, 0x1C2430); p.px(hx + 14 + hd, 7, 2, 0.5, 0x9FD8F0, 0.4)                  // its little window
            p.px(hx + 20 + hd, 4, 1, 1, 0x9AA2AC)                                                               // the handle
        }
        let strip = neon(1, hx + 17, w)
        p.px(hx + 11 + hd, 10.5, 12, 0.5, strip, 0.85); p.px(hx + 11 + hd, 10, 12, 2, strip, 0.12)
        for wx in [hx + 24.5, hx + 45] { p.px(wx, 3, 10, 7, 0x23262E); p.px(wx + 1, 4, 8, 5, 0x1C2430); if !w.lit { p.px(wx + 2, 7, 2, 1, 0x9FD8F0, 0.35) } }
        p.px(hx + 12, 14, 22, 4, 0x23262E); p.px(hx + 13, 15, 20, 2, 0x1C2430)                                   // a long window upstairs
        if Int(t * 0.15) % 3 != 1 { p.px(hx + 13, 15, 20, 2, 0xE8C27A, 0.4) }
        p.px(hx + 55, 11, 6, 4, 0x6E747A); p.px(hx + 56, 12, 3, 2, 0x4A505A); p.px(hx + 55, 14.5, 6, 0.5, 0x8A929C)   // air-con box
        p.px(hx + 57, 12.5, 1, 1, Int(t * 8) % 2 == 0 ? 0x6E747A : 0x4A505E)
        p.px(hx + 46, 27, 0.6, 3, 0x6E747A); p.px(hx + 45, 29, 2.5, 0.5, 0x6E747A)                                // antenna
        p.px(hx + 34, 27, 3, 1, 0x4A505A); p.px(hx + 34.5, 28, 2, 1, 0xF2D08A, 0.9); p.px(hx + 33, 27, 5, 3, 0xF2D08A, 0.12)   // the lamp
        homeState(p, hx, w, t, windows: [24.5, 45], wy: 3, chimney: (40, 27))
    }

    /// The broken sign on its post: a blade with a picture of a bowl and chopsticks that flickers and buzzes until
    /// Claude gives it a tap; one time in twenty it sparks and every sign in the street changes colour.
    private static func signPost(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 0.5, 0, 1.5, 27, 0x4A505A); p.px(x - 0.5, 0, 0.5, 27, 0x6E747A); p.px(x - 2, 0, 4, 1, 0x3A3E48); p.px(x, 26, 3, 0.5, 0x6E747A)
        let c = neon(2, x, w), e = w.signT ?? -1
        let flicker = !w.signOK && !(e >= Neon.tap) && (hash3(Int(t * 12), 5, 5) % 3 == 0 || Int(t * 2) % 5 == 0)
        let a: CGFloat = flicker ? 0.15 : 1, bx = x + 1, by: CGFloat = 15
        p.px(bx, by, 8, 11, 0x0A0A14); p.px(bx, by, 8, 0.5, c, a); p.px(bx, by + 10.5, 8, 0.5, c, a); p.px(bx + 7.5, by, 0.5, 11, c, a); p.px(bx, by, 0.5, 11, c, a)
        p.px(bx + 2, by + 3, 4, 1, c, a); p.px(bx + 1.5, by + 4, 5, 1, c, a); p.px(bx + 2.5, by + 5, 0.5, 3, c, a); p.px(bx + 4.5, by + 5, 0.5, 4, c, a)   // a bowl, chopsticks
        p.px(bx - 1, by - 1, 10, 13, c, 0.1 * a)
        if w.signSpark && e >= Neon.tap && e < Neon.wave + 0.4 {                                                 // sparks
            let u = CGFloat((e - Neon.tap) / (Neon.wave + 0.4 - Neon.tap))
            for k in 0..<7 { let a2 = Double(k) / 7 * 2 * .pi; p.px((bx + 4 + CGFloat(cos(a2)) * 7 * u).rounded(), (20 + CGFloat(sin(a2)) * 5 * u - 6 * u * u).rounded(), 0.6, 0.6, k % 2 == 0 ? 0xFFF4B0 : 0xF2A33C, 1 - u) }
        }
    }

    /// The vending machine: a lit panel of drinks in rows, buttons, a coin slot, the tray where a can drops.
    private static func vending(_ p: Pen, _ vc: CGFloat, _ w: WorldState, _ t: Double) {
        let vs = shake(w, .vending), c = neon(1, vc, w)
        p.px(vc - 10 + vs, 0, 20, 26, c, 0.08)
        put(p, pixelArt("c.vend", 16, 24) { x, y in
            let yu = 23 - y
            if x >= 1 && x <= 11 && yu >= 7 && yu <= 21 { return nil }                                       // the window, drawn live
            if x >= 2 && x <= 13 && yu >= 2 && yu <= 4 { return yu == 4 ? 0x23324E : Cz.dark }               // the tray
            if yu == 23 { return 0x3A4E78 }
            return x == 0 ? 0x3A4E78 : x == 15 ? 0x1E2A44 : 0x2A3A5A
        }, vc - 8 + vs)
        p.px(vc - 7 + vs, 7, 11, 15, 0xD8F4FF, 0.9); p.px(vc - 7 + vs, 7, 11, 15, c, 0.3)
        for r in 0..<3 { for k in 0..<3 {
            let col = Neon.colours[(r + k) % 4]
            p.px(vc - 6 + CGFloat(k) * 3.5 + vs, 9 + CGFloat(r) * 4.5, 2, 3, col); p.px(vc - 6 + CGFloat(k) * 3.5 + vs, 11.5 + CGFloat(r) * 4.5, 2, 0.5, 0xFFFFFF, 0.6)
            p.px(vc - 6.5 + CGFloat(k) * 3.5 + vs, 8.5 + CGFloat(r) * 4.5, 3, 0.5, 0x6E747A)
        } }
        p.px(vc + 5 + vs, 16, 2, 4, 0x9AA2AC); for k in 0..<3 { p.px(vc + 5.5 + vs, 16.5 + CGFloat(k) * 1.2, 1, 0.6, Neon.colours[k], Int(t * 2 + Double(k)) % 3 == 0 ? 1 : 0.4) }
        p.px(vc + 5.5 + vs, 12, 1, 2, 0x15161E)                                                                 // coin slot
        if let v = w.vendT, v > 1.0 && v < 1.9 { p.px(vc - 2, 2.5, 4, 2, c) }
    }

    /// The arcade cabinet: a lit marquee with a pixel pattern, a screen with a little game, a stick and buttons,
    /// stripes down its side.
    private static func arcadeCab(_ p: Pen, _ ac: CGFloat, _ w: WorldState, _ t: Double) {
        let ash = shake(w, .arcade), c = neon(0, ac, w)
        put(p, pixelArt("c.arcade", 20, 25) { x, y in
            let yu = 24 - y
            if yu < 8 { return x >= 2 && x <= 17 ? (x == 2 ? 0x2A2E3A : 0x1E2230) : nil }                   // the base
            if yu < 11 { return x >= 0 && x <= 19 ? (yu == 10 ? 0x3A3F4A : 0x2A2E3A) : nil }                 // the panel
            if yu < 21 { return x == 0 || x == 19 ? 0x2A2E3A : x == 1 || x == 18 ? 0x1E2230 : nil }          // the screen's bezel
            return x >= 0 && x <= 19 ? 0x1E2230 : nil
        }, ac - 10 + ash)
        p.px(ac - 9 + ash, 21, 18, 3, c, 0.85); for k in 0..<6 { p.px(ac - 8 + CGFloat(k) * 3 + ash, 22, 1, 1, 0xFFFFFF, Int(t * 3 + Double(k)) % 3 == 0 ? 0.9 : 0.3) }
        p.px(ac - 8 + ash, 11, 16, 10, 0x0A0C12); p.px(ac - 8 + ash, 11, 16, 10, c, 0.08)
        let fast = w.arcadeOn ? 8.0 : 1.5
        for k in 0..<5 {                                                                                         // the little game
            let gx = ac - 7 + CGFloat((Int(t * fast) + k * 3) % 13), gy = 12 + CGFloat((k * 5 + Int(t * fast / 2)) % 7)
            p.px(gx + ash, gy, 1, 1, Neon.colours[(k + 1) % 4], w.arcadeOn ? 1 : 0.5)
        }
        p.px(ac - 3 + ash, 12, 6, 0.5, 0x8FE8A8, w.arcadeOn ? 0.9 : 0.4)                                        // the player's paddle
        p.px(ac - 4 + ash, 10, 1, 2, 0x9AA2AC); p.px(ac - 4.5 + ash, 11.5, 2, 1, 0xE8463D)                      // stick
        p.px(ac + 1 + ash, 10, 1.5, 0.6, 0xE8C23D); p.px(ac + 3.5 + ash, 10, 1.5, 0.6, 0x4FD8E8)                // buttons
        for k in 0..<3 { p.px(ac - 8 + ash, 1 + CGFloat(k) * 2.5, 1, 1.5, Neon.colours[k], 0.7) }               // side stripes
    }

    /// The capsule hotel: two rows of capsules with round-cornered hatches, some lit, some curtained, a ladder,
    /// a neon strip along the top.
    private static func capsules(_ p: Pen, _ sc: CGFloat, _ w: WorldState, _ t: Double) {
        let door = sc - 11, sd = shake(w, .tent)
        put(p, pixelArt("c.capsules", 56, 21) { x, y in
            let yu = 20 - y
            if yu == 10 || yu == 0 || yu == 20 { return Cz.wallHi }
            if x == 0 || x == 55 || x == 27 || x == 28 { return Cz.wallLo }
            return Cz.wall
        }, sc - 28 + sd)
        for (i, (cx, cy)) in [(door, 1.0), (sc + 11, 1), (door, 11), (sc + 11, 11)].enumerated() {
            p.px(cx - 10 + sd, CGFloat(cy), 20, 8, 0x5A5E6A); p.px(cx - 9 + sd, CGFloat(cy) + 1, 18, 6, Cz.dark)
            p.px(cx - 10 + sd, CGFloat(cy), 1, 1, Cz.wall); p.px(cx + 9 + sd, CGFloat(cy), 1, 1, Cz.wall); p.px(cx - 10 + sd, CGFloat(cy) + 7, 1, 1, Cz.wall); p.px(cx + 9 + sd, CGFloat(cy) + 7, 1, 1, Cz.wall)
            p.px(cx - 9 + sd, CGFloat(cy) + 6.5, 18, 0.5, neon(1, cx, w), 0.5)
            if i == 3 && Int(t * 0.2) % 2 == 0 { p.px(cx - 8 + sd, CGFloat(cy) + 2, 16, 4, 0xE8C27A, 0.3) }
            if i == 1 { for k in 0..<5 { p.px(cx - 8 + CGFloat(k) * 3.4 + sd, CGFloat(cy) + 1.5, 2.5, 5, 0x5A3A6A) } }   // a curtain drawn
            p.px(cx + 7 + sd, CGFloat(cy) + 5, 1, 1, i == 0 ? 0x8FE8A8 : 0xE84FA8, 0.8)
        }
        for k in 0..<4 { p.px(sc - 1 + sd, 2 + CGFloat(k) * 2.5, 3, 0.5, 0x6E747A) }                            // the ladder
        p.px(sc - 28 + sd, 20.5, 56, 0.5, neon(1, sc, w), 0.6); p.px(sc - 28 + sd, 20, 56, 2, neon(1, sc, w), 0.1)
        sleepState(p, door, w, t, top: 20, faceY: 3)
    }
}
