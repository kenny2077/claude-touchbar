import CoreGraphics
import Foundation

// MARK: Moon outpost, in big pixels (one texel = 1 pt) with selective outlines. No air, so the light is hard: lit
// faces bright, shadows deep. The sky is always black: Earth turning with its clouds, a ringed planet, a black hole's
// spinning disc, stars, now and then a satellite. Grey regolith with craters, rocks, rover tracks; lit crater rims far
// off. The greenhouse, the hab, a field of solar panels turning through the day, the sample site, the radio dish,
// the rover pad, the rocket on its gantry. Dust kicked up by boots and wheels drifts down slowly.

/// Where the moon's sample site is, for the rock-sampling act.
enum Moon {
    static let sampleX: CGFloat = 530, solarX: CGFloat = 430
}

private enum Mz {
    static let soil: UInt32 = 0x8A8E96, soilHi: UInt32 = 0xA8ACB4, soilLo: UInt32 = 0x5E626A, deep: UInt32 = 0x34373E
    static let hull: UInt32 = 0xD8DCE2, hullHi: UInt32 = 0xF0F2F6, hullLo: UInt32 = 0x9AA2AC, steel: UInt32 = 0x6E747A
}

extension Scenery {
    private static var dust: [(x: CGFloat, t: Double, k: Int)] = []
    private static var dustLastX: CGFloat = -1, dustLastStep = 0, dustLastWheel = 0.0

    static func moon(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        moonSky(p, x0, t)
        put(p, sprite("m.ridge", 1004, 9) { q in                                                                  // lit crater rims far off
            for x in 0..<1004 {
                let fx = Double(x), h = 3 + 2.5 * abs(sin(fx * 0.021)) + 1.5 * abs(sin(fx * 0.057 + 1)) + (hash3(x / 4, 5, 5) % 3 == 0 ? 0.5 : 0)
                let rising = cos(fx * 0.021) * sin(fx * 0.021) < 0
                for y in 0..<Int(h) { q.px(CGFloat(x), CGFloat(y), 1, 1, y == Int(h) - 1 ? (rising ? 0x7A7E88 : 0x4A4E58) : rising ? 0x3E424C : 0x2A2E36) }
            }
        }, x0, 0)
        regolith(p, x0)
        greenhouse(p, x0 + X[.tree]!, w, t)
        hab(p, x0 + X[.cottage]! - 32, w, t)
        solarField(p, x0 + Moon.solarX, t)
        sampleSite(p, x0 + Moon.sampleX, w, t)
        dish(p, x0 + X[.dish]!, w, t)
        let gc = x0 + X[.garage]!                                                                                // the rover pad
        p.px(gc - 25, 0, 50, 1.6, 0x4A505E); p.px(gc - 25, 1.6, 50, 0.5, 0x8A929C)
        for k in 0..<6 { p.px(gc - 21 + CGFloat(k) * 7.6, 0.6, 4, 0.6, 0x4FD8E8, 0.3 + 0.45 * CGFloat(Int(t * 3 + Double(k)) % 6 == 0 ? 1 : 0)) }
        for (i, pyx) in [gc - 28, gc + 26].enumerated() {
            p.px(pyx, 0, 2, 11, Mz.hullLo); p.px(pyx, 0, 1, 11, Mz.hull); p.px(pyx - 0.5, 11, 3, 1, Mz.steel)
            p.px(pyx + 0.4, 7, 1.2, 2, Int(t * 1.5) % 2 == i ? 0x8FE8A8 : 0x2A4A30)
            if w.roverX == nil { p.px(i == 0 ? pyx + 2 : pyx - 4, 5, 4, 0.6, 0x3A4048) }
        }
        if let rx = w.roverX {
            rover(p, x0 + rx, w.roverDir, t, driver: true)
            if t - dustLastWheel > 0.18 || t < dustLastWheel { dustLastWheel = t; kick(x0 + rx - (w.roverDir < 0 ? -15 : 15), t) }
        } else { rover(p, gc, 1, 0, driver: false) }
        rocket(p, x0 + X[.rocket]!, w, t)
        // Boots kick up dust on each floaty step; it arcs up and drifts down slowly in the low gravity.
        let cx = x0 + w.claudeX, step = Int(t * 3 / .pi)
        if dustLastX >= 0 && abs(cx - dustLastX) > 0.02 && step != dustLastStep { kick(cx - 6, t); kick(cx + 6, t) }
        dustLastX = cx; dustLastStep = step
        dust.removeAll { t - $0.t > 2.2 || t < $0.t }
        for d in dust {
            let dt = t - d.t
            for j in 0..<4 {
                let vx = CGFloat(j - 2 + (d.k % 2)) * 2.2, vy = 3.0 + Double((j + d.k) % 3)
                let y = CGFloat(max(0, vy * dt - 2.4 * dt * dt))
                p.px((d.x + vx * CGFloat(dt)).rounded(), y.rounded(), 1, 1, j % 2 == 0 ? Mz.soilHi : Mz.soil, 0.75 * CGFloat(1 - dt / 2.2))
            }
        }
    }

    private static func kick(_ x: CGFloat, _ t: Double) { if dust.count < 40 { dust.append((x, t, dust.count)) } }

    /// The black sky: stars (a few twinkle), Earth turning with drifting clouds and a night side, a ringed planet,
    /// a black hole with its spinning disc, now and then a satellite crossing.
    private static func moonSky(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        put(p, sprite("m.stars", 1004, 30) { q in
            for i in 0..<70 {
                let x = CGFloat(hash3(i, 1, 9) % 1004), y = 8 + CGFloat(hash3(i, 2, 9) % 22), big = hash3(i, 3, 9) % 7 == 0
                let c: UInt32 = [0xE8ECF4, 0xE8ECF4, 0xC8D8FF, 0xFFE8C8][Int(hash3(i, 4, 9) % 4)]
                q.px(x, y, big ? 1 : 0.5, big ? 1 : 0.5, c, big ? 0.9 : 0.55)
            }
        }, x0, 0)
        for i in 0..<6 { let k = (Int(t * 0.7) + i * 11) % 70; p.px(x0 + CGFloat(hash3(k, 1, 9) % 1004), 8 + CGFloat(hash3(k, 2, 9) % 22), 0.5, 0.5, 0x0A0A10, 0.8) }
        // Earth: oceans, continents and clouds turning, the right side in night, a thin blue rim.
        let ex = x0 + 450, ey = (22 + 2 * CGFloat(sin(t / 300))).rounded(), r = 5.5
        p.c.setFillColor(rgb(0x6AA8F0).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: ex - 8, y: p.groundY - ey - 8, width: 16, height: 16))
        for dy in -5...5 {
            for dx in -5...5 {
                let fx = Double(dx), fy = Double(dy)
                guard fx * fx + fy * fy <= r * r else { continue }
                let lon = asin(max(-1, min(1, fx / sqrt(max(0.01, r * r - fy * fy))))) + t * 0.02, lat = fy / r
                let land = sin(lon * 3) + cos(lon * 2 + lat * 3) * 0.8 > 0.7 && abs(lat) < 0.8
                let cloud = sin(lon * 5 + t * 0.03 + lat * 4) > 0.82
                var c: UInt32 = abs(lat) > 0.85 ? 0xE8F0F8 : cloud ? 0xF4F6FA : land ? (lat < -0.2 ? 0xC8A868 : 0x4E8A3E) : 0x2A5AB8
                if dx >= 2 { c = shade(c, dx >= 4 ? 0.25 : 0.55) }
                if fx * fx + fy * fy > (r - 1) * (r - 1) && dx < 2 { c = shade(c, 1.15) }
                p.px(ex + CGFloat(dx), ey + CGFloat(dy), 1, 1, c)
            }
        }
        // A ringed planet drifting slowly: banded, its ring behind and in front.
        let px = (x0 + 590 + CGFloat(sin(t / 120)) * 12).rounded(), py: CGFloat = 25
        func ring(front: Bool) {
            for k in 0..<28 {
                let a = Double(k) / 28 * 2 * .pi
                guard (sin(a) < 0) == front else { continue }
                p.px((px + CGFloat(cos(a)) * 7).rounded(), (py + CGFloat(sin(a)) * 1.6).rounded(), 1, 0.5, cos(a) < 0 ? 0xE8D8B8 : 0xB8A888, 0.85)
            }
        }
        ring(front: false)
        for dy in -3...3 { for dx in -3...3 where dx * dx + dy * dy <= 10 {
            let band = [0xC89A6A, 0xD8B888, 0xB8885A, 0xE8C898][(dy + 3) % 4] as UInt32
            p.px(px + CGFloat(dx), py + CGFloat(dy), 1, 1, dx >= 2 ? shade(band, 0.6) : band)
        } }
        ring(front: true)
        // A black hole: a bright disc spinning around a dark core, light bent over the top.
        let bh = x0 + 222, by: CGFloat = 23
        p.c.setFillColor(rgb(0xF2A04A).copy(alpha: 0.1)!); p.c.fillEllipse(in: CGRect(x: bh - 12, y: p.groundY - by - 6, width: 24, height: 12))
        func disc(front: Bool) {
            for k in 0..<40 {
                let a = Double(k) / 40 * 2 * .pi + t * 0.5, cx = CGFloat(cos(a)), sy = CGFloat(sin(a))
                guard (sy < 0) == front else { continue }
                let bright = 0.5 + 0.5 * Double(-cx)                                                        // the side coming at us is brighter
                p.px((bh + cx * 10).rounded(), (by + sy * 2).rounded(), 1, 1, k % 4 == 0 ? 0xFFF0C8 : 0xF2A04A, CGFloat(bright))
            }
        }
        disc(front: false)
        for k in 0..<20 {                                                                                    // the ring of bent light
            let a = Double(k) / 20 * 2 * .pi
            p.px((bh + CGFloat(cos(a)) * 3.5 - 0.5).rounded(), (by + CGFloat(sin(a)) * 3.5 - 0.5).rounded(), 1, 1, sin(a) > 0 ? 0xFFD890 : 0xE8883A, 0.9)
        }
        p.px(bh - 2.5, by - 2, 5, 4, 0x000000); p.px(bh - 2, by - 2.5, 4, 5, 0x000000)
        disc(front: true)
        // A satellite crosses now and then, its light blinking.
        let sp = t.truncatingRemainder(dividingBy: 47)
        if sp < 14 {
            let sx = x0 - 10 + CGFloat(sp / 14) * 1024, sy: CGFloat = 28
            p.px(sx - 2.5, sy, 2, 0.6, 0x3A5A9A); p.px(sx, sy - 0.2, 1.2, 1, 0xC9CED6); p.px(sx + 1.7, sy, 2, 0.6, 0x3A5A9A)
            if Int(t * 2) % 2 == 0 { p.px(sx + 0.3, sy + 0.8, 0.6, 0.6, 0xE8463D) }
        }
    }

    /// The near ground: regolith grains, small craters with lit far rims, rocks, rover tracks.
    private static func regolith(_ p: Pen, _ x0: CGFloat) {
        put(p, sprite("m.ground", 1004, 3) { q in
            for i in 0..<1004 {
                let h = hash3(i, 7, 3) % 6
                q.px(CGFloat(i), 0, 1, 1, h == 0 ? Mz.soilLo : h == 1 ? Mz.soilHi : Mz.soil)
                if (i > 560 && i < 724) || (i > 776 && i < 990) { if i % 3 == 0 { q.px(CGFloat(i), 0.5, 1, 0.5, Mz.soilLo) } }   // tracks
            }
            for (cx, rw) in [(240.0, 8.0), (372, 5), (488, 6), (690, 7), (835, 4), (990, 6)] as [(CGFloat, CGFloat)] {     // craters
                q.px(cx - rw, 1, rw * 2, 1, Mz.deep); q.px(cx - rw + 1, 1.5, rw * 2 - 2, 0.5, Mz.soilLo)
                q.px(cx - rw - 1, 2, 1.5, 1, Mz.soilLo); q.px(cx + rw - 0.5, 2, 1.5, 1, Mz.soilHi)
            }
            for (k, rx) in [205.0, 352, 395, 505, 668, 812, 846, 958].enumerated() {                                  // rocks
                let s = CGFloat(1 + k % 3)
                q.px(CGFloat(rx), 1, s + 1, s * 0.7 + 0.5, Mz.soilLo); q.px(CGFloat(rx), 1 + s * 0.7, s, 0.5, Mz.soilHi)
            }
        }, x0, -1)
    }

    /// A glass greenhouse room: a steel frame, glass panels with glints, a roof with a light strip, grow lights
    /// glowing over a long bed of many different crops.
    private static func greenhouse(_ p: Pen, _ gxIn: CGFloat, _ w: WorldState, _ t: Double) {
        let gd = shake(w, .tree, dur: 0.6), gx = gxIn, half: CGFloat = 70, top: CGFloat = 26
        p.px(gx - half + gd, 2, half * 2, top - 2, 0x9FD8C8, 0.1)                                           // glass
        p.px(gx - half + gd, 2, half * 2, 3, 0x3A2E24, 0.9); p.px(gx - half + gd, 4.5, half * 2, 0.5, 0x5A4632)   // soil bed
        for k in 0..<8 { p.px(gx - 62 + CGFloat(k) * 17.5 + gd, top - 3, 9, 1, 0xE88FD8, 0.6) }               // grow lights
        p.px(gx - half + gd, 3, half * 2, top - 5, 0xE88FD8, 0.05)
        let crops: [(CGFloat, Int)] = (0..<20).map { (-64 + CGFloat($0) * 6.7, [0, 5, 2, 8, 3, 1, 9, 6, 4, 11, 0, 7, 10, 2, 5, 3, 1, 8, 6, 9][$0]) }
        for (i, (cx, kind)) in crops.enumerated() {
            let x = gx + cx + gd, sway = CGFloat(sin(t * 0.7 + Double(i))) * 0.3
            switch kind {
            case 0:                                                     // corn: tall stalks, a cob
                p.px(x, 2, 1, 16, 0x6E9E46); p.px(x - 1.5 + sway, 9, 2, 0.8, 0x8FC05A); p.px(x + 1 + sway, 13, 2, 0.8, 0x8FC05A); p.px(x + 0.8, 11, 1.4, 3.5, 0xE8C23D)
            case 1:                                                     // sunflower
                p.px(x, 2, 0.8, 15, 0x5E9A45); p.px(x - 1.2 + sway, 16, 3, 3, 0xF2C14E); p.px(x - 0.2 + sway, 17, 1, 1, 0x6A4A2A); p.px(x + 0.8, 9, 2, 0.8, 0x5E9A45)
            case 2:                                                     // tomatoes on a vine
                p.px(x - 0.2, 2, 0.6, 10, 0x8A7A5A); p.px(x - 1.5, 2, 4, 9, 0x4E8E40); p.px(x - 1 + sway, 4, 1.6, 1.6, 0xD8403A); p.px(x + 1, 6.5, 1.6, 1.6, 0xD8403A); p.px(x - 1.2 + sway, 9, 1.6, 1.6, 0xE8663D)
            case 3:                                                     // lettuce heads
                p.px(x - 2, 2, 5, 3, 0x8FD18F); p.px(x - 1, 4.5, 3, 1.2, 0xB8E8A8)
            case 4:                                                    // carrots: feathery tops, orange shoulders
                p.px(x - 0.5, 2, 1, 0.8, 0xE8863D); p.px(x - 1.5 + sway, 2.8, 1, 3, 0x6EAA4A); p.px(x + 0.8 + sway, 2.8, 1, 3.5, 0x6EAA4A)
            case 5:                                                     // wheat: thin stalks with golden heads
                for k in 0..<3 { p.px(x - 1.5 + CGFloat(k) * 1.4, 2, 0.5, 9 + CGFloat(k % 2) * 2, 0xB8A050); p.px(x - 1.8 + CGFloat(k) * 1.4 + sway, 10 + CGFloat(k % 2) * 2, 1, 2.5, 0xE8C86A) }
            case 6:                                                     // pumpkins on a low vine
                p.px(x - 3, 2, 6, 1.2, 0x4E8E40); p.px(x - 2.5, 2.4, 4, 3, 0xE8863D); p.px(x - 0.9, 2.4, 0.6, 3, 0xC8662A); p.px(x - 0.7, 5.4, 0.8, 1, 0x5A7A3A)
            case 7:                                                     // strawberries: a low bush with red dots
                p.px(x - 2.5, 2, 5, 3.5, 0x3F7A34); p.px(x - 2 + sway, 2.6, 1.2, 1.2, 0xE84050); p.px(x + 1, 3.6, 1.2, 1.2, 0xE84050); p.px(x - 0.5, 5, 1.2, 0.8, 0xF4F1EA)
            case 8:                                                     // aubergines hanging on a bush
                p.px(x - 2, 2, 4, 8, 0x3F6A34); p.px(x - 1.8 + sway, 4, 1.4, 2.6, 0x6A3A8A); p.px(x + 0.8, 6, 1.4, 2.6, 0x6A3A8A)
            case 9:                                                     // beans climbing a pole
                p.px(x, 2, 0.6, 18, 0xA88A5A)
                for k in 0..<6 { p.px(x + (k % 2 == 0 ? -1.6 : 0.6) + sway, 3 + CGFloat(k) * 2.6, 1.6, 1.4, 0x5E9A45) }
                p.px(x + 0.8, 9, 0.7, 2.5, 0x8FC05A); p.px(x - 1.4, 13, 0.7, 2.5, 0x8FC05A)
            case 10:                                                    // peppers: a bush with red and yellow fruit
                p.px(x - 2, 2, 4, 6, 0x4E8E40); p.px(x - 1.6 + sway, 4, 1.2, 2, 0xE8463D); p.px(x + 0.6, 5.5, 1.2, 2, 0xF2C14E)
            default:                                                    // cabbage: a round blue-green head
                p.px(x - 2.5, 2, 5, 3.5, 0x6E9E8A); p.px(x - 1.5, 3, 3, 2, 0x9FC8B0); p.px(x - 3, 2, 1.2, 1.5, 0x5E8A7A); p.px(x + 2, 2, 1.2, 1.5, 0x5E8A7A)
            }
        }
        for (i, k) in stride(from: -half, to: half, by: 14).enumerated() {                                     // glints on the panes
            let x = gx + k + gd + 3
            for j in 0..<4 { p.px(x + CGFloat(j), 16 + CGFloat(j), 1, 1, 0xFFFFFF, i % 2 == 0 ? 0.22 : 0.12); p.px(x + 3 + CGFloat(j), 15 + CGFloat(j), 1, 1, 0xFFFFFF, 0.1) }
        }
        for k in stride(from: -half, through: half, by: 14) {                                                   // mullions
            p.px(gx + k - 0.5 + gd, 2, 1.5, top - 2, Mz.hullLo); p.px(gx + k - 0.5 + gd, 2, 0.5, top - 2, Mz.hullHi)
        }
        p.px(gx - half + gd, 13, half * 2, 1, Mz.hullLo, 0.8); p.px(gx - half + gd, 13.5, half * 2, 0.5, Mz.hullHi, 0.6)   // transom
        p.px(gx - half - 2 + gd, top, half * 2 + 4, 2, Mz.hull); p.px(gx - half - 2 + gd, top + 1.5, half * 2 + 4, 0.5, Mz.hullHi)
        p.px(gx - half - 2 + gd, top - 0.5, half * 2 + 4, 0.5, Mz.steel)                                        // roof
        p.px(gx - half + gd, top - 1, half * 2, 0.5, 0x4FD8E8, 0.45 + 0.1 * CGFloat(sin(t * 0.8)))               // light strip
        p.px(gx + 30 + gd, top + 2, 8, 1.5, Mz.hullLo); p.px(gx + 30 + gd, top + 3, 8, 0.5, Mz.hull)            // vent
        p.px(gx - half - 3 + gd, 0, half * 2 + 6, 2, Mz.steel); p.px(gx - half - 3 + gd, 1.5, half * 2 + 6, 0.5, Mz.hullLo)   // base
        for k in stride(from: -half, through: half, by: 7) { p.px(gx + k + gd, 0.5, 0.5, 0.5, Mz.hullHi) }      // bolts
        if w.inside == .tree {
            if w.peek { face(p, gx - 4 + gd, 13, w: 8, h: 4) }
            for j in 0..<3 { p.px(gx + 2 + CGFloat(j) * 2, 12 - CGFloat(Int(t * 6 + Double(j)) % 5), 0.6, 1, 0x9FD8F0, 0.8) }   // watering
        }
    }

    /// Home: the hab, a long rounded module of riveted panels on short legs: an airlock door with hazard
    /// stripes, two round-cornered windows, status lights, an antenna with a blinking tip, a solar wing.
    private static func hab(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double) {
        let hd = shake(w, .cottage)
        put(p, pixelArt("m.hab", 64, 21) { x, y in
            let yu = 20 - y, u = (Double(x) - 31.5) / 30.5, v = Double(yu - 2) / 18
            if yu < 2 { return [5, 6, 57, 58].contains(x) ? (x % 2 == 1 ? Mz.hullLo : Mz.steel) : nil }        // legs
            guard v >= 0, pow(abs(u), 5) + pow(v, 5) <= 1 else { return nil }
            if yu == 2 { return Mz.steel }
            if (x - 1) % 10 == 0 { return Mz.hullLo }                                                         // panel seams
            if yu == 6 || yu == 15 { return x % 3 == 0 ? Mz.hullLo : Mz.hull }                              // bands of rivets
            if pow(abs(u), 5) + pow(v, 5) > 0.82 { return u < 0 || v > 0.8 && u < 0.4 ? Mz.hullHi : Mz.hullLo }   // lit and shaded edges
            return u > 0.6 ? 0xC4C9D0 : Mz.hull
        }, hx + hd)
        let door = w.doorOpen ? 0x101418 : 0x5E6670 as UInt32                                                // the airlock
        for k in 0..<7 { p.px(hx + 11 + hd, 2 + CGFloat(k) * 2, 1, 1, k % 2 == 0 ? 0xE8B030 : 0x2A2A2A); p.px(hx + 22 + hd, 2 + CGFloat(k) * 2, 1, 1, k % 2 == 0 ? 0x2A2A2A : 0xE8B030) }
        p.px(hx + 12 + hd, 2, 10, 13, door); p.px(hx + 11 + hd, 15, 12, 1, 0xE8B030)
        if !w.doorOpen { p.px(hx + 15 + hd, 9, 4, 3, 0x1C2430); p.px(hx + 15 + hd, 11, 1, 1, 0x9FD8F0, 0.6); p.px(hx + 12 + hd, 2, 0.5, 13, 0x8A929C) }
        p.px(hx + 13 + hd, 13.5, 8, 0.6, 0x4FD8E8, 0.6)
        for wx in [hx + 30, hx + 44] {                                                                         // windows
            p.px(wx, 6, 10, 8, 0x4A505A); p.px(wx + 1, 7, 8, 6, 0x1C2430); p.px(wx + 1, 7, 1, 1, 0x4A505A); p.px(wx + 8, 12, 1, 1, 0x4A505A)
            if !w.lit { p.px(wx + 2, 11, 2, 1, 0x9FD8F0, 0.5); p.px(wx + 2, 10, 1, 1, 0x9FD8F0, 0.3) }
        }
        for k in 0..<4 { p.px(hx + 25 + CGFloat(k) * 1.5, 16.5, 0.8, 0.8, [0x8FE8A8, 0x4FD8E8, 0xE8C23D, 0xE8463D][k], Int(t * 1.2 + Double(k) * 1.7) % 4 == 0 ? 0.3 : 1) }
        p.px(hx + 44, 20, 1, 6, Mz.hullLo); p.px(hx + 42, 24, 5, 0.6, Mz.hullLo)                             // antenna
        p.px(hx + 44, 26, 1, 1, Int(t) % 2 == 0 ? 0xE8463D : 0x5A2A2A)
        p.px(hx + 63, 4, 1, 10, Mz.steel)                                                                     // the solar wing
        for k in 0..<3 { p.px(hx + 64, 6 + CGFloat(k) * 3, 4, 2.5, 0x2A3A6A); p.px(hx + 64, 8 + CGFloat(k) * 3, 4, 0.5, 0x6A8AC8) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (44, 26))
    }

    /// A field of solar panels on masts; they turn slowly to follow the sun through the day, a glint along them.
    private static func solarField(_ p: Pen, _ x: CGFloat, _ t: Double) {
        let hr = Double(Pirate.hour) + Pirate.clock.truncatingRemainder(dividingBy: 3600) / 3600
        let a = max(-0.6, min(0.6, (hr - 12) / 12 * 0.9))                                                   // tilt, up to about 35 degrees
        for (i, off) in [-30.0, -10, 10, 30].enumerated() {
            let cx = x + CGFloat(off)
            p.px(cx - 0.5, 0, 1.5, 7, Mz.hullLo); p.px(cx - 0.5, 0, 0.5, 7, Mz.hullHi); p.px(cx - 2, 0, 4.5, 1, Mz.steel)   // mast
            let glint = Int((t * 5 + Double(i) * 4).truncatingRemainder(dividingBy: 26)) - 13
            for k in -8...8 {
                let px = (cx + CGFloat(cos(a)) * CGFloat(k)).rounded(), py = (7.5 + CGFloat(sin(a)) * CGFloat(k)).rounded()
                p.px(px, py - 1, 1, 3, abs(k) % 4 == 0 ? 0x16204A : 0x2A3A6A)                                 // cells
                p.px(px, py + 1.5, 1, 0.5, abs(k - glint) <= 1 ? 0xC8E0FF : 0x6A8AC8)                         // the lit edge, a glint running along
                p.px(px, py - 1, 1, 0.5, 0x0E1430)
            }
        }
        p.px(x - 32, 0.5, 64, 0.5, 0x3A4048)                                                                // cable
    }

    /// Where Claude samples the regolith: a crater lip, a little orange flag, a sample case; while digging, a hole
    /// opens and grey dust flies; the rare blue crystal glows from it.
    private static func sampleSite(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x + 14, 0, 0.6, 9, Mz.hullLo); p.px(x + 14.6, 6.5, 4, 2.5, 0xE8863D); p.px(x + 14.6, 6.5, 4, 0.5, 0xB8662A)   // flag
        p.px(x + 7, 0, 5, 3, Mz.hull); p.px(x + 7, 2.5, 5, 0.5, Mz.hullHi); p.px(x + 7, 1.2, 5, 0.4, Mz.hullLo); p.px(x + 11, 0, 1, 3, Mz.hullLo)   // case
        guard w.theme == .moon, let d = w.digT else {
            p.px(x - 4, 0, 8, 0.6, Mz.soilLo); p.px(x - 3, 0.6, 1.5, 1, Mz.soilHi); p.px(x + 1.5, 0.6, 2, 1.2, Mz.soilLo)   // a few loose rocks
            return
        }
        let gem = w.digFind == 2, fill = gem ? digFillGold : digFill
        let open = CGFloat(min(1, d / digStrokes)) * CGFloat(1 - seg(d, fill, fill + 0.8))
        if open > 0 { p.px(x - 4 * open, 0, 8 * open, 1, Mz.deep); p.px(x - 4 * open - 1, 0, 1, 1.5, Mz.soilHi) }
        if d < digStrokes && (d.truncatingRemainder(dividingBy: 0.8)) > 0.45 { kick(x + 2, t) }
        if gem && d > digStrokes && open > 0.3 {
            let g = CGFloat(seg(d, digStrokes, digStrokes + 0.4)) * open
            p.px(x - 2, 1, 4, 14, 0x6FE8FF, 0.14 * g); p.px(x - 0.5, 1, 1, 16, 0xC8F8FF, 0.3 * g)
            for k in 0..<5 { let u = CGFloat((t * 0.6 + Double(k) / 5).truncatingRemainder(dividingBy: 1)); p.px(x - 2 + CGFloat(k), 2 + u * 10, 0.6, 0.6, 0xC8F8FF, g * (1 - u)) }
        }
    }

    /// The radio dish: a ribbed reflector on a turntable with stairs, a feed on struts; it swings to listen
    /// while Claude works it, and now and then a signal comes in.
    private static func dish(_ p: Pen, _ dc: CGFloat, _ w: WorldState, _ t: Double) {
        let ang = w.dishBusy ? sin(t * 0.5) * 0.35 : 0.15, sig = w.dishBusy && fmod(t, 9) > 7.6
        p.px(dc - 7, 0, 14, 3, Mz.steel); p.px(dc - 7, 2.5, 14, 0.5, Mz.hullLo); p.px(dc - 6, 1, 1, 1, 0xE8463D, Int(t) % 3 == 0 ? 1 : 0.3)
        p.px(dc - 2, 3, 4, 9, Mz.hullLo); p.px(dc - 2, 3, 1, 9, Mz.hull); p.px(dc + 1, 3, 1, 9, Mz.steel)
        for k in 0..<3 { p.px(dc + 7 + CGFloat(k) * 2, 0, 2, 2.5 - CGFloat(k) * 0.8, Mz.hullLo) }               // stairs
        p.c.saveGState(); p.c.translateBy(x: dc, y: p.groundY - 14); p.c.rotate(by: CGFloat(-0.5 + ang))
        p.c.setFillColor(rgb(sig ? 0xF0F6FA : Mz.hull)); p.c.fillEllipse(in: CGRect(x: -15, y: -6, width: 30, height: 9))
        p.c.setFillColor(rgb(0x8A929C)); p.c.fillEllipse(in: CGRect(x: -13, y: -5, width: 26, height: 5))
        p.c.setFillColor(rgb(0x7A828C)); for k in [-9.0, -4.5, 0, 4.5, 9] as [CGFloat] { p.c.fill(CGRect(x: k - 0.25, y: -5, width: 0.5, height: 5)) }   // ribs
        p.c.setFillColor(rgb(Mz.hullHi)); p.c.fill(CGRect(x: -14, y: -2.5, width: 6, height: 0.6))
        p.c.setStrokeColor(rgb(0x9AA2AC)); p.c.setLineWidth(0.6)
        p.c.move(to: CGPoint(x: -11, y: -3)); p.c.addLine(to: CGPoint(x: 0, y: -13)); p.c.move(to: CGPoint(x: 11, y: -3)); p.c.addLine(to: CGPoint(x: 0, y: -13)); p.c.strokePath()
        p.c.setFillColor(rgb(0xB8BEC6)); p.c.fill(CGRect(x: -1.5, y: -14.5, width: 3, height: 2))
        p.c.restoreGState()
        if w.dishBusy {
            for j in 0..<3 {
                let u = CGFloat((t * 0.7 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
                p.c.setStrokeColor(rgb(sig ? 0x8FE8A8 : 0x9FD8F0).copy(alpha: 0.5 * (1 - u))!); p.c.setLineWidth(0.7)
                p.c.addArc(center: CGPoint(x: dc - 6, y: p.groundY - 22), radius: 3 + u * 10, startAngle: .pi * 1.1, endAngle: .pi * 1.6, clockwise: false)
                p.c.strokePath()
            }
        }
    }

    /// The rocket on its gantry: a lattice tower with a swing arm that pulls back for launch; the rocket lifts off
    /// on a flickering flame in a billow of dust, is away a while, lands again.
    private static func rocket(_ p: Pen, _ rc: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("m.gantry", 6, 26) { x, y in
            let yu = 25 - y
            if x == 0 || x == 5 { return x == 0 ? Mz.hullLo : Mz.steel }
            if yu % 5 == 0 { return Mz.steel }
            return x - 1 == ((yu / 5) % 2 == 0 ? yu % 5 - 1 : 4 - yu % 5) ? 0x5A6068 : nil                // zigzag braces
        }, rc + 8)
        p.px(rc + 8, 26, 6, 1, Mz.steel); p.px(rc + 10.5, 27, 1, 1, Int(t) % 2 == 0 ? 0xE8463D : 0x5A2A2A)
        p.px(rc - 13, 0, 26, 1.5, 0x4A505A); p.px(rc - 13, 1, 26, 0.5, Mz.hullLo); p.px(rc - 4, 0, 8, 1.5, 0x2A2E34)   // the pad, its flame pit
        var up: CGFloat = 0, flame = false, onPad = true, arm: CGFloat = 1, smoke: CGFloat = 0
        if let r = w.rocketT {
            arm = CGFloat(1 - seg(r, 0, 1)) + CGFloat(seg(r, 44, 45))
            if r < 2 { flame = true } else if r < 8 { flame = true; up = CGFloat(pow((r - 2) / 6, 2)) * 40 }
            else if r < 38 { onPad = false } else { flame = true; up = CGFloat(1 - power2Out((r - 38) / 6)) * 40 }
            smoke = r < 7 ? CGFloat(seg(r, 0.5, 2.5)) * CGFloat(1 - seg(r, 4, 7)) : r > 39 ? CGFloat(seg(r, 41, 43)) * CGFloat(1 - seg(r, 44, 47)) : 0
        }
        p.px(rc + 3 + (1 - arm) * 4, 17, 5 * arm + 0.5, 1, Mz.hullLo)                                         // the swing arm
        if onPad && up < 32 {
            let ry = 2 + up
            put(p, pixelArt("m.rocket", 10, 23) { x, y in
                let yu = 22 - y, fx = Double(x) - 4.5
                if yu < 5 && abs(fx) >= 3 { return abs(fx) > 4 && yu > 3 ? nil : 0xD8403A }                   // fins
                guard abs(fx) <= 2.5 else { return nil }
                if yu >= 17 { let half = 2.5 * Double(22 - yu) / 5; guard abs(fx) <= half + 0.3 else { return nil }; return fx < 0 ? 0xE85A4A : 0xB8302A }   // nose
                if yu == 0 { return Mz.steel }
                if yu == 12 || yu == 6 { return Mz.hullLo }                                                     // stage joints
                if yu >= 13 && yu <= 14 && abs(fx) < 1.5 { return 0x3A6AA8 }                                    // window
                return fx < -1 ? Mz.hullHi : fx > 1 ? 0xB8BEC6 : Mz.hull
            }, rc - 5, ry)
            if flame {
                let f = hash3(Int(t * 20), 3, 3) % 3
                for k in 0..<3 {
                    let h = CGFloat(2 + (Int(f) + k) % 3)
                    p.px(rc - 1.5 + CGFloat(k), ry - h, 1, h, k == 1 ? 0xFFF0A0 : 0xF2A33C)
                }
                p.px(rc - 2.5, ry - 1, 5, 1, 0xF7D06B)
            }
        }
        if smoke > 0 {                                                                                         // dust billows out
            for k in 0..<10 {
                let side: CGFloat = k % 2 == 0 ? -1 : 1, d = CGFloat(k / 2) * 4 * smoke + 2
                let r = 2 + CGFloat(k % 3)
                p.c.setFillColor(rgb(k % 3 == 0 ? Mz.soilHi : Mz.soil).copy(alpha: 0.7 * smoke)!)
                p.c.fill(CGRect(x: (rc + side * d - r).rounded(), y: p.groundY - r * 1.4 - CGFloat(k % 2), width: r * 2, height: r * 1.4))
            }
        }
    }

    /// The moon rover: six wheels (three this side) on a rocker, a white chassis with an orange stripe, a glass cab,
    /// a cargo box, a solar panel and a dish mast; Claude's face in the cab when it drives.
    private static func rover(_ p: Pen, _ x: CGFloat, _ dir: CGFloat, _ t: Double, driver: Bool) {
        let f: CGFloat = dir < 0 ? -1 : 1, bob = driver ? CGFloat(abs(sin(t * 6))) * 0.5 : 0
        func r(_ a: CGFloat, _ b: CGFloat, _ y: CGFloat, _ h: CGFloat, _ c: UInt32, _ al: CGFloat = 1) {
            p.px(x + min(f * a, f * b), y + bob, abs(b - a), h, c, al)
        }
        for wo in [-12.0, 0, 12] as [CGFloat] {                                     // wheels: pixel tyres with treads, hubs
            let wx = (x + f * wo).rounded(), spin = driver ? Int(t * 10) % 2 : 0
            p.px(wx - 2, 0, 4, 6, 0x2A2E36); p.px(wx - 3, 1, 6, 4, 0x2A2E36)
            for k in 0..<3 { p.px(wx - 2 + CGFloat(k) * 1.5 + CGFloat(spin) * 0.5, 0, 0.5, 0.5, 0x4A505A); p.px(wx - 2 + CGFloat(k) * 1.5 + CGFloat(spin) * 0.5, 5.5, 0.5, 0.5, 0x4A505A) }
            p.px(wx - 1, 2, 2, 2, 0x8A929C); p.px(wx - 1, 3.5, 1, 0.5, 0xB8BEC6)
            p.px(wx - 0.4, 3.2, 0.8, 3 + bob, 0x8A929C)
        }
        r(-14, 14, 5.6, 0.9, Mz.steel)                                               // rocker beam
        r(-17, 17, 6.5, 4.5, 0xE4E7EC); r(-17, 17, 6.5, 0.8, 0x9AA2AC); r(-17, 17, 9, 0.8, 0xE8863D); r(-17, 17, 10.5, 0.5, Mz.hullHi)
        r(2, 15, 11, 6.5, 0x9FC8E8, 0.5); r(2, 15, 17, 1, 0xC9CED6); r(15, 17, 11, 4.5, 0x9FC8E8, 0.4)   // cab
        r(12, 13, 14, 2, 0xFFFFFF, 0.35); r(1, 2.2, 11, 7, 0xC9CED6)
        if driver { face(p, x + min(f * 3.5, f * 13.5), 11.5 + bob, w: 10, h: 5) }
        r(-16, -2, 11, 4, 0xB8BEC6); for k in 0..<3 { r(-14 + CGFloat(k) * 4, -12 + CGFloat(k) * 4, 12.5, 0.6, 0x8A929C) }   // cargo
        r(-17, -3, 15.5, 1.2, 0x2A3A6A); r(-17, -3, 16.2, 0.3, 0x6A8AC8)            // solar panel
        r(-10, -9, 15, 7, 0x9AA2AC); r(-12.5, -6.5, 22, 1, 0xC9CED6); r(-11.5, -7.5, 23, 0.6, Mz.hullHi)   // mast and dish
        r(17, 18.2, 7.5, 1.6, 0xF7F0C8)                                             // headlight
        if driver { r(18.2, 24, 7.2, 2, 0xF7F0C8, 0.15) }
        r(-17.5, -16.5, 12, 1, Int(t * 2) % 2 == 0 && driver ? 0xE8463D : 0x5A2A2A)  // tail light
    }
}
