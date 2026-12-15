import CoreGraphics
import Foundation

// MARK: Fog town, in big pixels (one texel = 1 pt) with selective outlines: an original abandoned small town swallowed
// by fog, in the manner of the foggy-town horror genre. Layer on layer of fog drifts slowly across; far buildings are
// faint shapes, near things fade toward their tops; grey ash falls out of season; street lamps make haloes in the
// murk (stronger after dark). From the left: an old sedan with fogged windows (the hiding spot), a rusting water
// tower, a roadside diner with warm windows (home), a town map board, a red square painted on a brick wall, a chain
// fence with oil drums, a lakeside boardwalk ending at a mooring post with a rowboat, a lighthouse dimming in and out
// far over the water, and the road broken off into the fog behind a barricade. Every half hour or so a siren sounds
// and the town turns to its other side for a while: rust, a grating underfoot, flakes peeling up into a red murk.
// No words, no monsters: at most a tall shape far off in the fog.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum FogTown {
    static let mapX: CGFloat = 385, saveX: CGFloat = 448, fenceX: CGFloat = 528, lamps: [CGFloat] = [232, 478, 600]
    static let lakeFrom: CGFloat = 624, pierFrom: CGFloat = 640, pierTo: CGFloat = 772, boatX: CGFloat = 792, lighthouseX: CGFloat = 862
    static let barricadeX: CGFloat = 950, chasmX: CGFloat = 962, pierTop: CGFloat = 1.8
    static let circleFrom = 1.8, circleTo = 3.0, crossFrom = 3.3, crossTo = 4.0, mapFor = 6.0
    static let touch = 1.0, glowTo = 3.6, saveFor = 5.0
    static let staticFrom = 1.0, figureFrom = 2.0, figureTo = 7.0, radioFor = 6.0, figureFor = 9.0
    static let otherFor = 24.0, peelTo = 6.0, backFrom = 20.0
    /// How far the town has turned to its other side, 0 ... 1, otherT seconds after the siren.
    static func other(_ t: Double?) -> CGFloat {
        guard let t else { return 0 }
        if t < 2 { return 0 }
        if t < peelTo { return CGFloat((t - 2) / (peelTo - 2)) }
        if t < backFrom { return 1 }
        return CGFloat(max(0, 1 - (t - backFrom) / (otherFor - backFrom)))
    }
}

private enum Fz3 {
    static let fog: UInt32 = 0xC8CCC8, fogNight: UInt32 = 0x3A3E44
    static let rust: UInt32 = 0x7A4A32, rustLo: UInt32 = 0x5A3426, iron: UInt32 = 0x6A6E6A, ironLo: UInt32 = 0x4A4E4C
    static let brick: UInt32 = 0x6A4A3E, mortar: UInt32 = 0x4A3A34, wood: UInt32 = 0x5A4A3A, woodHi: UInt32 = 0x7A6A54
}

extension Scenery {
    // MARK: The world

    static func fogtown(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, night = light == .night, o = FogTown.other(w.otherT)
        let fog: UInt32 = night ? Fz3.fogNight : light == .dusk ? 0xA8A098 : Fz3.fog
        fogSky(p, x0, light, t)
        fogBands(p, x0, t, fog, alpha: 0.28, rows: [8, 13, 18], speed: 0.6)
        put(p, sprite("ft.road", 1004, 2) { q in
            for i in 0..<1004 {
                q.px(CGFloat(i), 0, 1, 1.5, hash3(i, 1, 2) % 6 == 0 ? 0x3E4042 : hash3(i, 3, 2) % 9 == 0 ? 0x5A5C5C : 0x4A4C4E)
                if i % 24 < 10 && i > 60 && i < 620 { q.px(CGFloat(i), 1.1, 1, 0.3, 0x8A8A80) }                      // a faded centre line
            }
        }, x0, -1.5)
        lake(p, x0, t, light)
        sedan(p, x0 + X[.hedge]!, w, t)
        waterTower(p, x0 + X[.tree]!, w, t)
        diner(p, x0 + X[.cottage]! - 32, w, t, light)
        mapBoard(p, x0 + FogTown.mapX, w, t)
        brickWall(p, x0 + FogTown.saveX, w, t)
        chainFence(p, x0 + FogTown.fenceX)
        for (k, lx) in FogTown.lamps.enumerated() { streetLamp(p, x0 + lx, lean: k == 1, light) }
        pier(p, x0, t)
        brokenRoad(p, x0, t, fog)
        if w.fogFigure, let r = w.staticT, r > FogTown.figureFrom && r < FogTown.figureTo {                      // a tall shape far off in the fog
            let u = (r - FogTown.figureFrom) / (FogTown.figureTo - FogTown.figureFrom), a = CGFloat(sin(u * .pi)) * 0.55
            let fx = x0 + FogTown.fenceX + 120 + CGFloat(u) * 6
            p.c.saveGState(); p.c.setAlpha(a)
            p.px(fx - 2, 0, 4, 15, 0x2A2C30); p.px(fx - 1.5, 15, 3, 3.5, 0x2A2C30); p.px(fx - 3, 6, 1, 8, 0x2A2C30); p.px(fx + 2, 5, 1, 9, 0x2A2C30)
            p.c.restoreGState()
        }
        if let r = w.staticT, r > FogTown.staticFrom && r < (w.fogFigure ? FogTown.figureTo : 4.5) {               // the radio's static, wavering lines
            let loud: CGFloat = w.fogFigure && r > FogTown.figureFrom ? 2 : 1, sx = x0 + w.claudeX + 12
            for k in 0..<3 {
                for j in 0..<10 {
                    let yy = 17 + CGFloat(k) * 2.2 + CGFloat(sin(r * 9 + Double(j) * 1.7 + Double(k))) * 0.7 * loud
                    p.px(sx + CGFloat(j) * 0.9, yy, 0.8, 0.4, 0x5A5E60, 0.7 - CGFloat(k) * 0.15)
                }
            }
        }
        fogBands(p, x0, t, fog, alpha: 0.18, rows: [3, 7, 21], speed: 1.1)                                       // fog drifting in front
        p.px(x0, -2, 1004, 5, fog, night ? 0.2 : 0.28)                                                             // ground mist
        if o > 0 { otherSide(p, x0, w, t, o) }
        if night { p.px(x0, -2, 1004, 32, 0x080A10, 0.25) }
        for lx in FogTown.lamps {                                                                                   // lamp haloes, over the murk
            let hx = x0 + lx + (lx == FogTown.lamps[1] ? 3 : 0)
            for (rr, al) in [(10.0, 0.05), (6.5, 0.07), (3.5, 0.12)] as [(CGFloat, CGFloat)] {                       // a soft halo, brighter at its heart
                p.c.setFillColor(rgb(0xF2E4B0).copy(alpha: (night ? al * 1.6 : al * 0.7) * (1 - o))!); p.c.fillEllipse(in: CGRect(x: hx + 3.5 - rr, y: p.groundY - 18.5 - rr * 0.8, width: rr * 2, height: rr * 1.6))
            }
            p.c.setFillColor(rgb(0xF2E4B0).copy(alpha: (night ? 0.1 : 0.04) * (1 - o))!); p.c.fillEllipse(in: CGRect(x: hx - 14, y: p.groundY - 6, width: 28, height: 6))
        }
    }

    private static func ftMix(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// The sky (always a white-grey murk; grey-blue at night), and two layers of town far off in it: roofs, a spire,
    /// chimneys, poles and wires, the farther fainter.
    private static func fogSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let top: UInt32, low: UInt32
        switch light {
        case .night: top = 0x1A1E24; low = 0x3A3E44
        case .dusk: top = 0x8A8480; low = 0xB8AEA2
        case .dawn: top = 0x9AA0A4; low = 0xC8CCC8
        case .day: top = 0xB0B6B6; low = 0xD8DAD4
        }
        put(p, sprite("ft.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, ftMix(low, top, CGFloat(y) / 31)) }
            for (layer, fade) in [(0, 0.82), (1, 0.62)] as [(Int, CGFloat)] {
                let c = ftMix(0x3A3C3E, low, fade)
                var x = layer * 17
                while x < 1004 {
                    let wdt = 10 + Int(hash3(x, layer, 3) % 20), h = (layer == 0 ? 9 : 5) + Int(hash3(x, layer, 7) % (layer == 0 ? 11 : 8))
                    let pitched = hash3(x, layer, 9) % 3 == 0
                    for xx in x..<min(1004, x + wdt) {
                        let roof = pitched ? CGFloat(min(xx - x, x + wdt - xx)) * 0.6 : 0
                        q.px(CGFloat(xx), 0, 1, CGFloat(h) + min(roof, 3.5), c)
                        if !pitched && (xx == x || xx == x + wdt - 1) { q.px(CGFloat(xx), CGFloat(h), 1, 1, c) }      // a parapet's ends
                        if (xx - x) % 4 == 2 && xx < x + wdt - 2 {                                                         // rows of dark windows
                            for wy in stride(from: 2, to: h - 1, by: 3) where hash3(xx, wy, layer) % 3 != 0 { q.px(CGFloat(xx), CGFloat(wy), 1.2, 1.2, ftMix(c, 0x1A1C1E, 0.25)) }
                        }
                    }
                    if hash3(x, layer, 13) % 6 == 0 { q.px(CGFloat(x + wdt / 2), CGFloat(h), 0.5, 5, c); q.px(CGFloat(x + wdt / 2 - 2), CGFloat(h + 3), 4.5, 0.4, c) }   // an aerial
                    if hash3(x, layer, 11) % 5 == 0 { q.px(CGFloat(x + 3), CGFloat(h), 1.5, 3, c) }                // a chimney
                    x += wdt + Int(hash3(x, layer, 5) % 14)
                }
                if layer == 0 { for y in 0..<20 { q.px(CGFloat(700) - CGFloat(y) * 0.12, CGFloat(y), CGFloat(max(1, 5 - y / 4)), 1, c) } }   // a far spire
            }
            for px in stride(from: 40, to: 1004, by: 140) {                                                         // poles and sagging wires
                q.px(CGFloat(px), 0, 0.8, 16, ftMix(0x3A3C3E, low, 0.55)); q.px(CGFloat(px) - 2, 15, 4.8, 0.5, ftMix(0x3A3C3E, low, 0.55))
                for k in 0...28 { let u = Double(k) / 28; q.px(CGFloat(px) + CGFloat(u * 140), 15.5 - CGFloat(sin(u * .pi)) * 2.5, 1, 0.3, ftMix(0x3A3C3E, low, 0.6)) }
            }
        }, x0, 0)
    }

    /// Bands of fog: long soft shapes drifting slowly across, at a few heights.
    private static func fogBands(_ p: Pen, _ x0: CGFloat, _ t: Double, _ fog: UInt32, alpha: CGFloat, rows: [CGFloat], speed: Double) {
        for (k, y) in rows.enumerated() {
            for j in 0..<4 {
                let cx = x0 + CGFloat((t * speed * (1 + Double(k) * 0.3) + Double(j) * 300 + Double(k) * 97).truncatingRemainder(dividingBy: 1200)) - 120
                p.c.setFillColor(rgb(fog).copy(alpha: alpha)!)
                p.c.fillEllipse(in: CGRect(x: cx, y: p.groundY - y - 3, width: 190, height: 6))
                p.c.fillEllipse(in: CGRect(x: cx + 40, y: p.groundY - y - 4.5, width: 100, height: 5))
            }
        }
    }

    /// The hiding spot: an old sedan, faded grey-green with rust, flat tyres, windows fogged and beaded, a door left
    /// ajar. Claude climbs in; its eyes show in the rear window.
    static func sedan(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("ft.sedan", 46, 14) { x, y in
            let yu = 13 - y, fx = Double(x)
            for wx in [9.0, 36] {                                                                                    // flat tyres
                let ddx = fx + 0.5 - wx, ddy = Double(yu) - 2.2
                if ddx * ddx + ddy * ddy * 1.6 <= 9 { return abs(ddx) < 1.2 && abs(ddy) < 1 ? 0x5A5E60 : 0x1E2022 }
            }
            let cabinL = 13.0 + Double(yu - 7) * 1.1, cabinR = 33.0 - Double(yu - 7) * 0.9
            if yu >= 7 && yu <= 12 {                                                                              // the cabin
                guard fx >= cabinL && fx <= cabinR else { return nil }
                if yu == 12 { return 0x7A8A86 }
                if yu >= 8 && yu <= 11 && fx >= cabinL + 1.2 && fx <= cabinR - 1.2 && !(x >= 22 && x <= 23) {   // fogged windows
                    return hash3(x, yu, 4) % 5 == 0 ? 0xB8C0C0 : 0x9AA4A6
                }
                return 0x6A7A76
            }
            guard yu >= 2 && yu <= 6 && x >= 1 && x <= 44 else { return nil }
            if yu == 4 && (x <= 2 || x >= 43) { return 0xA8ACA8 }                                                 // chrome bumpers
            if x == 24 && yu >= 3 { return 0x1A1C1C }                                                             // the door, ajar
            if hash3(x, yu, 6) % 11 == 0 || yu == 2 && x % 3 == 0 { return Fz3.rust }
            if yu == 6 { return 0x8A9A96 }
            return x < 4 ? 0x7A8A86 : 0x667672
        }, cx - 23 + dx)
        p.px(cx + 1.5 + dx, 2.5, 1.2, 4, 0x5A6A66)                                                                   // the door, swung out a little
        p.px(cx + 20 + dx, 4, 1.5, 1, 0xC8C0A0, 0.5)                                                                // a dull headlamp
        if w.inside == .hedge { face(p, cx - 7 + dx, 8.2, w: 7, h: 2.6) }
    }

    /// The tall thing: a rusting water tower: four splayed legs braced with crossed rods, a ladder, a walkway round
    /// the tank, a riveted tank with streaks of rust, a cone roof. Claude's face shows over the walkway rail.
    private static func waterTower(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        put(p, pixelArt("ft.tower2", 30, 29, outline: false) { xx, y in
            let yu = 28 - y, fx = Double(xx)
            if yu <= 14 {                                                                                         // legs and bracing
                let spread = Double(14 - yu) * 0.28
                for lx in [4.0 - spread, 25 + spread] where abs(fx - lx) < 0.8 { return Fz3.iron }
                func legL(_ v: Double) -> Double { 4 - Double(14 - v) * 0.28 }
                func legR(_ v: Double) -> Double { 25 + Double(14 - v) * 0.28 }
                if yu == 7 || yu == 13 { if fx > legL(Double(yu)) && fx < legR(Double(yu)) { return Fz3.ironLo } }   // rings
                for (lo, hi, up) in [(7.0, 13.0, true), (1, 7, false)] where Double(yu) > lo && Double(yu) < hi {      // one brace across each bay
                    let k = (Double(yu) - lo) / (hi - lo)
                    let a1 = up ? legL(lo) + (legR(hi) - legL(lo)) * k : legR(lo) + (legL(hi) - legR(lo)) * k
                    if abs(fx - a1) < 0.6 { return 0x5A5E5A }
                }
                if xx >= 26 && xx <= 28 && (xx != 27 || yu % 2 == 0) { return 0x5A5E5A }                         // the ladder
                return nil
            }
            if yu == 15 || yu == 16 { return yu == 16 ? (xx % 3 == 0 ? Fz3.ironLo : nil) : (xx >= 1 && xx <= 28 ? Fz3.ironLo : nil) }   // the walkway, its rail
            if yu >= 17 && yu <= 24 {                                                                             // the tank
                guard xx >= 4 && xx <= 25 else { return nil }
                if xx % 2 == 1 && hash3(xx, 1, 5) % 4 == 0 && yu >= 21 - Int(hash3(xx, 2, 5) % 3) && yu <= 23 { return 0x7A6E62 }   // faint rust drips
                if yu == 20 && xx % 3 == 1 { return 0x5A5E5A }                                                     // rivets
                return xx < 8 ? 0x8A8E88 : xx > 21 ? 0x5A5E5A : Fz3.iron
            }
            let half = 11.5 - Double(yu - 25) * 3.5                                                               // the cone roof
            if abs(fx - 14.5) <= half { return yu == 25 ? Fz3.ironLo : (xx < 14 ? 0x7A7E78 : Fz3.ironLo) }
            return nil
        }, x - 15)
        p.px(x - 0.25, 28.5, 0.5, 1.5, Fz3.ironLo)
        if w.inside == .tree && w.peek { face(p, x - 5, 16.5, w: 8, h: 2.8) }
    }

    /// Home: a roadside diner: a long low building, faded cream with a teal band, a row of windows warm with light,
    /// an awning over a glass door, a cup-shaped sign on a pole above the roof (steady, no words).
    private static func diner(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let hd = shake(w, .cottage), bx = hx + hd
        p.px(bx + 26, 5, 34, 7, 0xE8C878); p.px(bx + 26, 5, 34, 7, 0xF2D898, 0.4)                                   // warm light inside
        p.px(bx + 28, 5, 3, 3, 0x6A4A32); p.px(bx + 38, 5, 3, 3, 0x6A4A32); p.px(bx + 48, 5, 3, 3, 0x6A4A32)        // booths
        p.px(bx + 26, 5, 34, 1.2, 0x8A6A44)
        put(p, pixelArt("ft.diner", 64, 16) { x, y in
            let yu = 15 - y
            if yu == 15 { return x >= 1 && x <= 62 ? 0x8A8A82 : nil }                                             // the roof's lip
            guard x >= 0 && x <= 63 else { return nil }
            let corner = (x <= 1 || x >= 62) && (yu >= 13)
            if corner { return nil }
            if x >= 12 && x <= 21 && yu <= 10 { return x == 12 || x == 21 || yu == 10 ? 0x8A8E8A : nil }        // the door's frame
            if x >= 26 && x <= 59 && yu >= 5 && yu <= 11 {                                                         // windows
                if yu == 5 || yu == 11 || (x - 26) % 11 == 0 { return 0x8A8E8A }
                return nil
            }
            if yu == 12 || yu == 13 { return 0x4A7A78 }                                                          // the teal band
            if yu <= 1 { return 0x6A6A66 }
            if yu == 4 && x > 22 { return 0xA8A090 }
            if hash3(x, yu, 3) % 13 == 0 { return 0xA89C84 }                                                        // grime
            return x <= 3 ? 0xD8D0B8 : 0xC8C0A8
        }, bx)
        if w.doorOpen { p.px(bx + 13, 0, 8, 10, 0x14120E) } else { p.px(bx + 13, 0, 8, 10, 0x6A7A7A); p.px(bx + 13, 0, 8, 10, 0xE8C878, 0.25); p.px(bx + 19, 4.5, 0.8, 1.5, 0xC8C8C0) }
        for k in 0..<5 { p.px(bx + 10 + CGFloat(k) * 2.6, 11, 2.6, 1.4, k % 2 == 0 ? 0x4A7A78 : 0xC8C0A8) }          // the awning
        p.px(bx + 10, 10.6, 13, 0.4, 0x2A3A3A)
        let sx = bx + 50                                                                                            // the cup sign
        p.px(sx, 16, 0.8, 4, 0x4A4E4C)
        let lit: CGFloat = light == .night || light == .dusk ? 1 : 0.55
        p.px(sx - 3, 20, 6, 4, 0x2A2C2C); p.px(sx - 2.4, 20.6, 4.8, 2.8, 0xE8B85A, 0.75 * lit); p.px(sx + 2.4, 21.2, 1.4, 1.6, 0xE8B85A, 0.75 * lit)
        p.px(sx - 2, 24.4, 0.5, 1.3, 0xE8E0C8, 0.6 * lit); p.px(sx - 0.2, 24.6, 0.5, 1.6, 0xE8E0C8, 0.6 * lit); p.px(sx + 1.6, 24.4, 0.5, 1.3, 0xE8E0C8, 0.6 * lit)   // steam
        p.c.setFillColor(rgb(0xE8B85A).copy(alpha: 0.12 * lit)!); p.c.fillEllipse(in: CGRect(x: sx - 8, y: p.groundY - 28, width: 16, height: 12))
        homeState(p, hx, w, t, windows: [27, 46], wy: 4, chimney: (8, 16))
    }

    /// The town map board: a small roofed board on two posts with a faded street map (streets, a lake, a park), two
    /// old red marks; while Claude studies it, a red circle is drawn, then a cross.
    private static func mapBoard(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x - 10, 0, 1.2, 15, Fz3.wood); p.px(x + 9, 0, 1.2, 15, Fz3.wood)
        put(p, pixelArt("ft.map", 22, 14) { xx, y in
            let yu = 13 - y
            if yu >= 12 { return xx % 2 == 0 ? 0x4A4038 : 0x5A5048 }                                             // a little roof
            if xx == 0 || xx == 21 || yu == 0 || yu == 11 { return Fz3.woodHi }
            if xx >= 14 && xx <= 19 && yu >= 5 && yu <= 9 { return 0x9AAAB0 }                                     // the lake
            if xx >= 3 && xx <= 6 && yu >= 2 && yu <= 4 { return 0x9AAA88 }                                       // a park
            if yu == 6 || yu == 3 || xx == 8 || xx == 12 { return 0x8A8478 }                                      // streets
            return 0xD8D0B8
        }, x - 11, 4)
        p.px(x - 6.5, 13, 3, 0.5, 0xB82A2A, 0.8); p.px(x - 6.5, 11, 3, 0.5, 0xB82A2A, 0.8); p.px(x - 7, 11.5, 0.5, 1.5, 0xB82A2A, 0.8); p.px(x - 4, 11.5, 0.5, 1.5, 0xB82A2A, 0.8)   // old marks
        p.px(x + 4, 7.5, 1.5, 0.4, 0xB82A2A, 0.8)
        guard let m = w.mapT else { return }
        if m > FogTown.circleFrom {                                                                                  // a new circle, drawn round
            let u = CGFloat(min(1, (m - FogTown.circleFrom) / (FogTown.circleTo - FogTown.circleFrom)))
            p.c.setStrokeColor(rgb(0xC8202A)); p.c.setLineWidth(0.5)
            p.c.addArc(center: CGPoint(x: x + 1, y: p.groundY - 9.5), radius: 2.2, startAngle: 0, endAngle: -2 * .pi * u, clockwise: true); p.c.strokePath()
        }
        if m > FogTown.crossFrom {                                                                                   // and a cross in it
            let u = CGFloat(min(1, (m - FogTown.crossFrom) / (FogTown.crossTo - FogTown.crossFrom)))
            p.c.setStrokeColor(rgb(0xC8202A)); p.c.setLineWidth(0.5)
            p.c.move(to: CGPoint(x: x, y: p.groundY - 10.5)); p.c.addLine(to: CGPoint(x: x + 2 * min(1, u * 2), y: p.groundY - 10.5 + 2 * min(1, u * 2)))
            if u > 0.5 { let v = (u - 0.5) * 2; p.c.move(to: CGPoint(x: x + 2, y: p.groundY - 10.5)); p.c.addLine(to: CGPoint(x: x + 2 - 2 * v, y: p.groundY - 10.5 + 2 * v)) }
            p.c.strokePath()
        }
    }

    /// A stretch of brick wall with a boarded window and a red square painted on it. When Claude lays a hand on the
    /// square it brightens and a soft red ring spreads, then it settles again.
    private static func brickWall(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("ft.bricks", 46, 18) { xx, y in
            let yu = 17 - y
            if yu >= 17 - (xx > 34 ? (xx - 34) / 2 : 0) { return nil }                                             // a broken top corner
            if xx >= 31 && xx <= 41 && yu >= 6 && yu <= 13 { return yu % 3 == 0 ? 0x4A3A2A : Fz3.woodHi }        // a boarded window
            if yu % 3 == 0 || (xx + (yu / 3 % 2) * 3) % 6 == 0 { return Fz3.mortar }
            return hash3(xx / 6, yu / 3, 8) % 4 == 0 ? 0x5E4236 : Fz3.brick
        }, x - 23)
        let s = w.saveT ?? -1
        let glow: CGFloat = s >= FogTown.touch && s < FogTown.glowTo ? CGFloat(sin((s - FogTown.touch) / (FogTown.glowTo - FogTown.touch) * .pi)) : 0
        p.px(x - 16, 7, 7, 7, 0x6A1418); p.px(x - 15.5, 7.5, 6, 6, 0xA81E24); p.px(x - 15.5, 7.5, 6, 6, 0xF04A4A, 0.6 * glow)   // the red square
        if glow > 0 {
            p.c.setFillColor(rgb(0xE83A3A).copy(alpha: 0.18 * glow)!); p.c.fillEllipse(in: CGRect(x: x - 22, y: p.groundY - 17, width: 19, height: 13))
            let u = CGFloat((s - FogTown.touch) / (FogTown.glowTo - FogTown.touch))
            p.c.setStrokeColor(rgb(0xF06A6A).copy(alpha: 0.5 * (1 - u))!); p.c.setLineWidth(0.4)
            p.c.strokeEllipse(in: CGRect(x: x - 12.5 - 4 - u * 8, y: p.groundY - 10.5 - 4 - u * 6, width: 8 + u * 16, height: 8 + u * 12))
        }
    }

    /// A chain fence: posts and a top rail, diamond mesh, a section torn and curled back; two rusting oil drums.
    private static func chainFence(_ p: Pen, _ x: CGFloat) {
        for k in 0..<5 { p.px(x - 30 + CGFloat(k) * 15, 0, 0.8, 12, 0x6A6E6A) }
        p.px(x - 30, 11.5, 60, 0.5, 0x7A7E7A)
        for k in 0..<30 {
            let mx = x - 30 + CGFloat(k) * 2
            guard !(mx > x + 4 && mx < x + 12) else { continue }                                                    // the torn section
            for j in 0..<6 { p.px(mx + CGFloat(j % 2), CGFloat(j) * 2, 0.4, 1.2, 0x8A8E8A, 0.5) }
        }
        p.px(x + 4, 2, 2, 8, 0x8A8E8A, 0.35); p.px(x + 4, 0, 8, 2, 0x8A8E8A, 0.3)                                    // curled back
        for (k, dxx) in [18.0, 23.5].enumerated() as EnumeratedSequence<[CGFloat]> {
            let dx = x + dxx
            p.px(dx - 2.2, 0, 4.4, 6, k == 0 ? Fz3.rust : 0x5A5E5A); p.px(dx - 2.2, 0, 1, 6, k == 0 ? 0x9A6A4A : 0x7A7E7A)
            p.px(dx - 2.2, 2, 4.4, 0.4, Fz3.rustLo); p.px(dx - 2.2, 4, 4.4, 0.4, Fz3.rustLo); p.px(dx - 2.2, 6, 4.4, 0.5, 0x3A3A38)
        }
    }

    /// A street lamp: a thin pole, a curved arm, a hooded lamp (one of them leaning).
    private static func streetLamp(_ p: Pen, _ x: CGFloat, lean: Bool, _ light: Pirate.Light) {
        for y in 0..<20 { p.px(x + (lean ? CGFloat(y) * 0.15 : 0), CGFloat(y), 0.9, 1, 0x4A4E4C) }
        let tx = x + (lean ? 3 : 0)
        p.px(tx, 19.5, 3.5, 0.6, 0x4A4E4C); p.px(tx + 2.5, 18.5, 2.5, 1.2, 0x3A3C3C)
        p.px(tx + 2.8, 18, 1.8, 0.6, light == .night || light == .dusk ? 0xF2E4B0 : 0xC8C0A0)
    }

    /// The lake behind the boardwalk: grey water with slow ripples, fading into fog; a lighthouse far out whose lamp
    /// dims in and out, slow and soft.
    private static func lake(_ p: Pen, _ x0: CGFloat, _ t: Double, _ light: Pirate.Light) {
        let a = x0 + FogTown.lakeFrom, b = x0 + FogTown.chasmX - 20
        p.px(a, 0, b - a, 5, light == .night ? 0x2A3238 : 0x7A868A); p.px(a, 4, b - a, 1, light == .night ? 0x3A4248 : 0x9AA4A6, 0.8)
        for k in 0..<14 {
            let u = CGFloat((t * 0.08 + Double(k) * 0.13).truncatingRemainder(dividingBy: 1))
            p.px(a + CGFloat(hash3(k, 4, 4) % 280), 0.5 + CGFloat(k % 4), 4 + u * 3, 0.3, 0xB8C0C0, 0.4 * (1 - u))
        }
        let lx = x0 + FogTown.lighthouseX, pulse = CGFloat(0.5 + 0.5 * sin(t * 1.05))
        p.px(lx - 1.2, 3, 2.4, 10, 0xB8BCBA, 0.55); p.px(lx - 1.6, 13, 3.2, 1, 0x6A6E6C, 0.55); p.px(lx - 1, 14, 2, 1.5, 0xF2E4B0, 0.3 + 0.5 * pulse)
        p.c.setFillColor(rgb(0xF2E4B0).copy(alpha: 0.12 * pulse)!); p.c.fillEllipse(in: CGRect(x: lx - 10, y: p.groundY - 20, width: 20, height: 10))
    }

    /// The boardwalk along the shore on posts, ending at a mooring post; a rowboat tied to it, bobbing.
    private static func pier(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        let a = x0 + FogTown.pierFrom, b = x0 + FogTown.pierTo
        for px in stride(from: a + 2, to: b, by: 9) { p.px(px, 0, 1, FogTown.pierTop, 0x3A3028) }
        p.px(a, FogTown.pierTop - 0.6, b - a, 0.6, Fz3.wood); p.px(a, FogTown.pierTop - 0.2, b - a, 0.2, Fz3.woodHi)
        for px in stride(from: a, to: b, by: 3) { p.px(px, FogTown.pierTop - 0.6, 0.3, 0.6, 0x3A3028) }
        p.px(b - 1, 0, 1.6, 5, 0x4A3E30); p.px(b - 1.2, 5, 2, 0.6, 0x5A4A3A)                                           // the mooring post
        let bob = CGFloat(sin(t * 0.8)) * 0.3, bx = x0 + FogTown.boatX
        for k in 0...10 { let u = CGFloat(k) / 10; p.px(b + (bx - 6 - b) * u, 4 - u * 2.5 + CGFloat(sin(Double(u) * .pi)) * -0.8, 0.5, 0.4, 0x8A7A5A) }   // the rope
        p.px(bx - 7, 0.6 + bob, 14, 1.6, 0x5A4A3A); p.px(bx - 8, 2 + bob, 16, 0.6, 0x7A6A54); p.px(bx - 7, 0.4 + bob, 14, 0.4, 0x3A3028)
        p.px(bx - 1, 1.8 + bob, 2, 0.5, 0x7A6A54)                                                                      // a seat
    }

    /// The road broken off into the fog: a jagged edge of asphalt, a drop into grey nothing, a striped barricade.
    private static func brokenRoad(_ p: Pen, _ x0: CGFloat, _ t: Double, _ fog: UInt32) {
        let e = x0 + FogTown.chasmX
        p.px(e, -2, 1004 - FogTown.chasmX, 9, fog)
        for k in 0..<8 { p.px(e + CGFloat(k), -2, 1, CGFloat(hash3(k, 3, 3) % 3) + 1, 0x4A4C4E) }                    // the jagged edge
        for k in 0..<3 {
            let u = CGFloat((t * 0.15 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
            p.c.setFillColor(rgb(fog).copy(alpha: 0.6 * (1 - u))!); p.c.fillEllipse(in: CGRect(x: e + 4 + CGFloat(k) * 12, y: p.groundY - 4 - u * 8, width: 16, height: 5))
        }
        let bx = x0 + FogTown.barricadeX
        p.px(bx - 5, 0, 0.8, 5, 0x6A6A66); p.px(bx + 4, 0, 0.8, 5, 0x6A6A66)
        for k in 0..<6 { p.px(bx - 6 + CGFloat(k) * 2, 4, 2, 1.6, k % 2 == 0 ? 0xE8E4DA : 0xC8642A) }
    }

    /// The town's other side, k of the way there: rust over everything, a grating underfoot, flakes peeling and
    /// drifting up, the murk gone red-dark. Gradual, never a flash.
    private static func otherSide(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double, _ k: CGFloat) {
        p.px(x0, -2, 1004, 32, 0x2A0E08, 0.5 * k)
        p.px(x0, -2, 1004, 32, 0x6A2A1A, 0.15 * k)
        for i in stride(from: 0, to: 1004, by: 3) { p.px(x0 + CGFloat(i), -1.5, 0.6, 1.5, 0x1A0E0A, 0.7 * k) }         // a grating underfoot
        p.px(x0, -0.2, 1004, 0.3, 0x5A3A2A, 0.7 * k)
        let e = w.otherT ?? 0
        if e > 2 && e < FogTown.otherFor {                                                                          // flakes peeling up
            let n = e < FogTown.peelTo || e > FogTown.backFrom ? 60 : 18
            for j in 0..<n {
                let u = CGFloat((t * 0.12 + Double(j) * 0.0173 * 7).truncatingRemainder(dividingBy: 1))
                let fx = x0 + CGFloat(hash3(j, 9, 9) % 1000), fy = CGFloat(hash3(j, 5, 5) % 12) + u * 20
                p.px(fx + CGFloat(sin(Double(u) * 6 + Double(j))) * 2, fy, j % 3 == 0 ? 1.2 : 0.7, 0.7, j % 2 == 0 ? 0x2A1A14 : 0x8A6A5A, 0.8 * (1 - u))
            }
        }
    }

    /// The friend here: a black cat with yellow eyes; it slinks after Claude and sleeps curled by the diner.
    static func blackCat(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let fur: UInt32 = 0x1A1A1E
        if sleeping {
            p.px(x - 4, 0, 8, 2.8, fur); p.px(x + 2, 0.4, 3, 2.4, fur); p.px(x + 2.4, 2.6, 0.8, 0.8, fur); p.px(x + 4, 2.6, 0.8, 0.8, fur)
            p.px(x - 5, 0.4, 5, 1, fur); p.px(x + 3, 1.4, 1.2, 0.3, 0x6A6A40)
            return
        }
        for (i, lx) in [x - 3, x - 1.8, x + 1.8, x + 3].enumerated() { p.px(lx - 0.4, moving && (i % 2 == 0) == step ? 0.4 : 0, 0.8, 2.6, fur) }
        p.px(x - 4, 2.4, 8, 2.4, fur)
        let hx = d < 0 ? x - 6.5 : x + 3.5
        p.px(hx, 3.8, 3, 2.6, fur); p.px(hx + 0.2, 6.4, 0.8, 0.9, fur); p.px(hx + 2, 6.4, 0.8, 0.9, fur)
        p.px(hx + (d < 0 ? 0.4 : 1.6), 5, 0.7, 0.6, 0xE8D04A)                                                        // an eye
        let tx = d < 0 ? x + 3.8 : x - 4.8
        p.px(tx, 4 + wag * 0.4, 1, 4, fur); p.px(tx + (d < 0 ? 0.6 : -0.6), 7.6 + wag * 0.4, 1, 0.9, fur)            // the tail, up
    }

    /// Weather: grey ash falling slowly, out of season, drifting a little.
    static func fogAsh(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<22 {
            let u = (t * 0.025 + Double(i) * 0.0457 * 3).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + CGFloat(i) * 46 + CGFloat(sin(t * 0.5 + Double(i))) * 5, 29 - CGFloat(u) * 30, 0.6, 0.6, i % 3 == 0 ? 0xD8D8D2 : 0xA8A8A2, 0.7)
        }
    }
}
