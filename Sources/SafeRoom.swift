import CoreGraphics
import Foundation

// MARK: Safe room, in big pixels (one texel = 1 pt) with selective outlines: an original save room in a rural Spanish
// village, in the manner of the survival-horror genre's typewriter save rooms. Outside it rains softly on a village
// path (a grey overcast by day, a murky orange dusk, a dark blue night); inside, under wooden beams hung with strings of
// dried chillies and garlic, an oil lamp lights a warm room: a shelf of potted herbs (green, red, yellow), a table with a
// typewriter and its lamp, a crate with a leather attaché case on it, a rain-streaked window with a candle, a door into a
// back room (home), and a board of blue request notes. On the left, outside: barrels and crates (the hiding spot) and a
// wooden watchtower with a ladder (crows on its roof); on the right: an empty trader's stall under an awning, lit by a
// blue-flamed torch, and a crate that can be broken open. Now and then the rain stops and the moon comes out, and a
// chicken wanders up and lays an egg. No words, no people.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum SafeRoom {
    static let roomFrom: CGFloat = 240, roomTo: CGFloat = 772, herbX: CGFloat = 300, tableX: CGFloat = 418, caseX: CGFloat = 474
    static let windowX: CGFloat = 532, boardX: CGFloat = 690, stallX: CGFloat = 846, torchX: CGFloat = 816, crateX: CGFloat = 912
    static let eggX: CGFloat = 878, beams: [CGFloat] = [262, 360, 458, 556, 654, 752]
    static let typeFrom = 0.7, dings = [2.2, 3.8], typeTo = 4.4, pullTo = 5.0, saveFor = 6.0
    static let lidOpen = 0.9, items = [1.5, 2.3, 3.1], lidShut = 4.0, caseFor = 5.2
    static let pickGreen = 0.7, pickRed = 1.5, mixFrom = 2.1, mixTo = 3.3, glowTo = 4.0, herbFor = 4.8
    static let slash = 0.9, popTo = 2.0, crateFor = 3.2, crateBack = 40.0
    static let take = 1.0, readTo = 3.2, noteFor = 4.6, noteBack = 60.0
    static let coinAt = 2.6, boxAt = 3.2, shopFor = 5.0
    static let walkIn = 6.0, layAt = 10.0, pickFrom = 11.0, pickAt = 11.6, leaveFrom = 13.0, chickenFor = 20.0
    static let clearFor = 90.0
    /// How hard it is raining (1 ... 0 while the rain stops for a while), clearT seconds in.
    static func rain(_ t: Double?) -> CGFloat {
        guard let t else { return 1 }
        return 1 - CGFloat(power2InOut(seg(t, 0, 6))) * (1 - CGFloat(power2InOut(seg(t, clearFor - 8, clearFor))))
    }
    /// The chicken: walking in from the right, pecking, laying, walking off; chickenT seconds in.
    static func chicken(_ t: Double) -> (x: CGFloat, walking: Bool, dir: CGFloat) {
        if t < walkIn { return (1020 - (1020 - eggX - 6) * CGFloat(power2Out(t / walkIn)), true, -1) }
        if t < leaveFrom { return (eggX + 6, false, -1) }
        return (eggX + 6 + (1030 - eggX - 6) * CGFloat(power2InOut(seg(t, leaveFrom, chickenFor))), true, 1)
    }
}

private enum Sz {
    static let plaster: UInt32 = 0xB89A72, plasterLo: UInt32 = 0x9A7E5A, plasterHi: UInt32 = 0xCAAE86, stone: UInt32 = 0x6A5E52
    static let stoneLo: UInt32 = 0x4E443C, beam: UInt32 = 0x4A3424, beamHi: UInt32 = 0x6A4A32, wood: UInt32 = 0x7A5A3A, woodHi: UInt32 = 0x9A7A52
    static let woodLo: UInt32 = 0x5A3E28, floor: UInt32 = 0x6A4E36, lamp: UInt32 = 0xFFD88A, iron: UInt32 = 0x3A3A40
}

extension Scenery {
    // MARK: The world

    static func saferoom(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, S = SafeRoom.self, rain = S.rain(w.clearT)
        outsideSky(p, x0, light, rain, t)
        put(p, sprite("sr.ground", 1004, 3) { q in
            for i in 0..<1004 {
                let inside = CGFloat(i) >= S.roomFrom && CGFloat(i) < S.roomTo
                if inside { q.px(CGFloat(i), -1.5, 1, 2, i % 11 == 0 ? 0x4A3624 : (hash3(i / 11, 1, 2) % 3 == 0 ? 0x5E4430 : Sz.floor)); continue }   // floorboards
                q.px(CGFloat(i), -1.5, 1, 1.5, hash3(i, 1, 4) % 5 == 0 ? 0x3A3228 : 0x4A3E30)                    // a muddy path
                q.px(CGFloat(i), 0, 1, 0.4, hash3(i, 2, 4) % 3 == 0 ? 0x5A6A3A : 0x4A4A36)
                if hash3(i, 3, 4) % 4 == 0 { q.px(CGFloat(i), 0.4, 1, CGFloat(hash3(i, 4, 4) % 3) * 0.4 + 0.3, 0x5A6A3A) }
            }
        }, x0, -1.5)
        for k in 0..<5 { p.px(x0 + 60 + CGFloat(k) * 37 + (k > 2 ? 620 : 0), -0.2, 6 + CGFloat(k % 2) * 3, 0.4, 0x6A7A8A, 0.5 * rain) }   // puddles
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        watchtower(p, x0 + X[.tree]!, w, t)
        room(p, x0, w, t, light, rain)
        stall(p, x0, w, t)
        breakable(p, x0 + S.crateX, w, t)
        if let c = w.chickenT { chickenVisit(p, x0, c, w.eggTaken, w.goldEgg, t) }
        if light == .night { p.px(x0, -2, S.roomFrom, 32, 0x060A18, 0.3); p.px(x0 + S.roomTo, -2, 1004 - S.roomTo, 32, 0x060A18, 0.3) }
    }

    private static func srMix(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// Outside: the sky for the hour, heavy cloud (it clears when the rain stops, a moon and stars at night), a hillside
    /// village far off with a church tower and a few warm windows, dark trees.
    private static func outsideSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ rain: CGFloat, _ t: Double) {
        let top: UInt32, low: UInt32
        switch light {
        case .dawn: top = 0x4A4E5A; low = 0x9A8A7A
        case .day: top = 0x6A6E68; low = 0xA8A894
        case .dusk: top = 0x3A2E34; low = 0xA8683A
        case .night: top = 0x0A0E1E; low = 0x1E2638
        }
        put(p, sprite("sr.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, srMix(low, top, CGFloat(y) / 31)) }
            let hill = srMix(0x1E2420, low, 0.35), house = srMix(0x2A2622, low, 0.3)
            for x in 0..<1004 { q.px(CGFloat(x), 0, 1, CGFloat(6 + sin(Double(x) * 0.012) * 3 + sin(Double(x) * 0.05) * 0.8), hill) }   // the hills
            var x = 10
            while x < 1004 {                                                                                       // far houses
                let wd = 7 + Int(hash3(x, 1, 2) % 7), h = 3 + Int(hash3(x, 2, 2) % 3), base = 6 + sin(Double(x) * 0.012) * 3
                for xx in x..<min(1004, x + wd) {
                    let roof = min(xx - x, x + wd - 1 - xx)
                    q.px(CGFloat(xx), CGFloat(base), 1, CGFloat(h) + CGFloat(min(roof, 2)) * 0.6, house)
                }
                if hash3(x, 3, 2) % 3 == 0 { q.px(CGFloat(x + 2), CGFloat(base + 1), 1, 1, 0xE8B060) }           // a warm window
                x += wd + 8 + Int(hash3(x, 4, 2) % 30)
            }
            let cx = 905, cb: Double = 6 + sin(905.0 * 0.012) * 3                                                            // the church on the hill
            let ccx = CGFloat(cx), ccb = CGFloat(cb)
            q.px(ccx - 9, ccb, 14, 6, house); q.px(ccx + 2, ccb, 4, 12, house)
            q.poly([(ccx + 1.5, ccb + 12), (ccx + 4, ccb + 15), (ccx + 6.5, ccb + 12)], house)
            let fx = CGFloat(cx), fb = CGFloat(cb)
            q.px(fx + 3.6, fb + 15, 0.8, 1.6, house); q.px(fx + 3, fb + 16, 2, 0.5, house)
            for k in 0..<26 {                                                                                       // dark trees
                let tx = CGFloat(hash3(k, 5, 2) % 1000), th = 5 + CGFloat(hash3(k, 6, 2) % 5)
                q.c.setFillColor(rgb(srMix(0x141A16, low, 0.25))); q.c.fillEllipse(in: CGRect(x: tx - 3, y: q.groundY - th - 3, width: 6, height: th + 1))
            }
        }, x0, 0)
        let clear = 1 - rain                                                                                        // the cloud, thinning when it clears
        p.px(x0, 18, 1004, 12, srMix(0x2A2C30, top, 0.4), 0.55 * rain)
        for k in 0..<6 {
            let cx = x0 + CGFloat((t * 0.8 + Double(k) * 190).truncatingRemainder(dividingBy: 1200)) - 100
            p.c.setFillColor(rgb(srMix(0x3A3C40, low, 0.3)).copy(alpha: 0.35 * rain)!); p.c.fillEllipse(in: CGRect(x: cx, y: p.groundY - 30, width: 160, height: 9))
        }
        if light == .night && clear > 0 {
            for (k, sx) in [60.0, 150, 210, 800, 880, 960].enumerated() { p.px(x0 + CGFloat(sx), 22 + CGFloat(k % 3) * 2, 0.5, 0.5, 0xE8ECF4, 0.7 * clear) }
            p.c.setFillColor(rgb(0xF0ECD8).copy(alpha: clear)!); p.c.fillEllipse(in: CGRect(x: x0 + 180, y: p.groundY - 27, width: 6, height: 6))
            p.c.setFillColor(rgb(0xF0ECD8).copy(alpha: 0.12 * clear)!); p.c.fillEllipse(in: CGRect(x: x0 + 175, y: p.groundY - 32, width: 16, height: 16))
        }
    }

    /// The hiding spot: barrels and crates stacked by the path, a sack slumped against them, wet with rain.
    static func barrelStack(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("sr.barrels", 44, 19) { x, y in
            let yu = 18 - y, fx = Double(x) + 0.5
            for bx in [7.0, 19] where abs(fx - bx) <= 5.5 - abs(Double(yu) - 4.5) * 0.1 && yu <= 9 {             // two barrels
                if yu == 2 || yu == 7 { return Sz.iron }
                return abs(fx - bx) > 4.2 ? Sz.woodLo : (Int(fx) % 3 == 0 ? Sz.woodLo : Sz.wood)
            }
            if x >= 26 && x <= 42 && yu <= 11 {                                                                     // a crate
                if x == 26 || x == 42 || yu == 0 || yu == 11 || abs(Double(x - 26) - Double(yu) * 16 / 11) < 0.8 { return Sz.woodLo }
                return yu % 3 == 0 ? 0x8A6A44 : Sz.woodHi
            }
            if x >= 9 && x <= 33 && yu >= 12 && yu <= 18 {                                                          // a crate on top
                if x == 9 || x == 33 || yu == 12 || yu == 18 || abs(Double(x - 9) - Double(yu - 12) * 4) < 0.8 { return Sz.woodLo }
                return yu % 3 == 0 ? 0x8A6A44 : Sz.woodHi
            }
            if x >= 0 && x <= 5 && yu >= 10 && yu <= 14 && (fx - 2.5) * (fx - 2.5) + Double(yu - 12) * Double(yu - 12) <= 7 { return 0xA89A72 }   // a sack
            return nil
        }, cx - 22 + dx)
        for k in 0..<4 { p.px(cx - 18 + CGFloat(k) * 12 + dx, 0, 1.6, 0.3, 0x8A9AAA, 0.5) }                           // drips at the foot
    }

    /// The tall thing: a wooden watchtower on four legs braced with crossed timbers, a ladder up one side, a little
    /// platform with a rail and a pitched roof of boards. Crows sit on the roof; Claude peeks over the rail.
    private static func watchtower(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        put(p, pixelArt("sr.tower", 26, 29) { xx, y in
            let yu = 28 - y, fx = Double(xx)
            if yu >= 23 {                                                                                          // the roof
                let half = 13.0 - Double(yu - 23) * 2.2
                guard abs(fx + 0.5 - 13) <= half else { return nil }
                return yu == 23 ? Sz.woodLo : (xx % 3 == 0 ? Sz.beam : 0x5A4030)
            }
            if yu >= 17 {                                                                                          // the platform: posts, a rail
                if xx == 3 || xx == 22 { return Sz.wood }
                if yu == 17 { return xx >= 2 && xx <= 23 ? Sz.woodLo : nil }
                if yu == 20 { return xx >= 3 && xx <= 22 ? Sz.woodHi : nil }
                return nil
            }
            let spread = Double(16 - yu) * 0.2
            for lx in [4.0 - spread, 21 + spread] where abs(fx - lx) < 0.9 { return Sz.wood }                       // legs
            if yu == 8 || yu == 15 { if fx > 4 - spread && fx < 21 + spread { return Sz.woodLo } }
            for (lo, hi) in [(8.0, 15.0), (0, 8)] where Double(yu) > lo && Double(yu) < hi {                       // crossed braces
                let k = (Double(yu) - lo) / (hi - lo)
                if abs(fx - (5 + 15 * k)) < 0.6 || abs(fx - (20 - 15 * k)) < 0.6 { return Sz.beam }
            }
            if xx >= 23 && xx <= 25 && (xx != 24 || yu % 2 == 0) { return Sz.woodHi }                              // the ladder
            return nil
        }, x - 13)
        if w.inside == .tree && w.peek { face(p, x - 4, 18.6, w: 8, h: 2.6) }
    }

    /// The room: thick stone side walls with doorways, the cut-away back wall of worn plaster over a stone footing,
    /// wooden beams with chillies and garlic hanging, the oil lamp's warm light over everything.
    private static func room(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light, _ rain: CGFloat) {
        let S = SafeRoom.self, a = x0 + S.roomFrom, b = x0 + S.roomTo
        put(p, pixelArt("sr.wall", Int(S.roomTo - S.roomFrom), 32, outline: false) { x, y in
            let yu = 29 - y
            if yu >= 26 { return yu == 26 ? Sz.beamHi : (x % 13 == 0 ? Sz.beamHi : Sz.beam) }                       // the ceiling boards
            if yu <= 3 { return yu == 3 ? Sz.stone : ((x + yu * 3) % 7 == 0 ? Sz.stoneLo : (hash3(x / 7, yu, 3) % 3 == 0 ? 0x5A5046 : Sz.stone)) }   // the stone footing
            if hash3(x / 5, yu / 3, 9) % 23 == 0 { return Sz.stone }                                               // stones showing through
            if hash3(x, yu, 4) % 41 == 0 { return Sz.plasterLo }                                                    // cracks and stains
            return yu > 20 ? Sz.plasterLo : (hash3(x / 3, yu / 2, 5) % 6 == 0 ? Sz.plasterHi : Sz.plaster)
        }, a, -2)
        for bx in S.beams { p.px(x0 + bx - 1.5, 24, 3, 2.4, Sz.beam); p.px(x0 + bx - 1.5, 26, 3, 0.4, Sz.beamHi) }   // beam ends
        for (k, hx) in [348.0, 506, 568, 642, 736].enumerated() {                                                   // strings of dried chillies, garlic braids
            let sx = x0 + CGFloat(hx), sway = CGFloat(sin(t * 0.5 + Double(k))) * 0.12, garlic = k % 2 == 1
            p.px(sx - 0.2, 17.6, 0.4, 8.4, 0x8A7A5A)
            for j in 0..<6 {
                let jy = 24.6 - CGFloat(j) * 1.3, jx = sx + sway * CGFloat(j) + (j % 2 == 0 ? -0.9 : 0.5)
                if garlic { p.c.setFillColor(rgb(j % 2 == 0 ? 0xE8E0CC : 0xD8CCB4)); p.c.fillEllipse(in: CGRect(x: jx - 0.5, y: p.groundY - jy - 1.5, width: 1.9, height: 1.6)) }
                else { p.px(jx, jy - 1.6, 0.9, 1.8, j % 2 == 0 ? 0xC8302A : 0xA8221E); p.px(jx + 0.2, jy + 0.1, 0.5, 0.4, 0x4A6A2A) }
            }
        }
        herbShelf(p, x0 + S.herbX, w, t)
        typewriterTable(p, x0 + S.tableX, w, t)
        caseCrate(p, x0 + S.caseX, w, t)
        window(p, x0 + S.windowX, light, rain, t)
        backDoor(p, x0 + World.fixedX[.cottage]! - 15, w, t)
        requestBoard(p, x0 + S.boardX, w, t)
        p.px(a, -2, b - a, 30, 0x1A0E06, light == .night ? 0.34 : 0.24)                                               // dim at the edges...
        let fl = 0.93 + 0.04 * CGFloat(sin(t * 3.1)) + 0.03 * CGFloat(sin(t * 7.7))                                // ...warm round the lamp, steady but alive
        for (rw, al) in [(300.0, 0.08), (200, 0.1), (110, 0.12)] as [(CGFloat, CGFloat)] {
            p.c.setFillColor(rgb(Sz.lamp).copy(alpha: al * fl)!); p.c.fillEllipse(in: CGRect(x: x0 + S.tableX + 12 - rw / 2, y: p.groundY - 15 - rw * 0.09, width: rw, height: rw * 0.18))
        }
        for (wx, k) in [(a, 0), (b - 9, 1)] {                                                                        // the side walls, doorways in them
            p.px(wx, -2, 9, 31, Sz.stone); p.px(wx + (k == 0 ? 7.5 : 0), -2, 1.5, 31, Sz.stoneLo)
            for j in 0..<8 { p.px(wx, CGFloat(j) * 3.6 - 1, 9, 0.4, Sz.stoneLo) }
            p.px(wx + 1.5, 0, 6, 14, 0x141820); p.c.setFillColor(rgb(0x141820)); p.c.fillEllipse(in: CGRect(x: wx + 1.5, y: p.groundY - 16.5, width: 6, height: 5))
            p.px(wx + 1.5, 0, 6, 14, 0x3A5068, 0.35 * rain)                                                           // rain-lit dark beyond
            p.px(wx + (k == 0 ? 8.6 : -1), 11, 1, 2, Sz.iron); p.px(wx + (k == 0 ? 8.4 : -1.2), 13, 1.4, 1.2, 0xFFD06A, 0.9)   // a little lantern by the door
        }
    }

    /// Potted herbs on a wall shelf: a green herb, a red herb, a yellow herb, each in a clay pot; a mortar on a stool below.
    private static func herbShelf(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self, h = w.herbT ?? -1
        p.px(x - 14, 12, 28, 1, Sz.woodHi); p.px(x - 14, 11.4, 28, 0.6, Sz.woodLo); p.px(x - 12, 9.4, 0.8, 2, Sz.woodLo); p.px(x + 11, 9.4, 0.8, 2, Sz.woodLo)
        for (k, (px, leaf, leafHi)) in [(x - 9, UInt32(0x4A8A3A), UInt32(0x7AC85A)), (x, 0xA8322A, 0xE8584A), (x + 9, 0xC8A83A, 0xF0D85A)].enumerated() {
            p.px(px - 2, 13, 4, 2.6, 0xA85A3A); p.px(px - 2.4, 15.4, 4.8, 0.6, 0xC87A4A)                             // the pot
            let picked = (k == 0 && h > S.pickGreen) || (k == 1 && h > S.pickRed)
            let n = picked && h < S.herbFor ? 3 : 4
            for j in 0..<n {                                                                                        // leaves
                let a = Double(j) / 3 * 2.4 - 1.2, sway = CGFloat(sin(t * 0.8 + Double(k + j))) * 0.15
                p.c.setFillColor(rgb(j % 2 == 0 ? leaf : leafHi)); p.c.fillEllipse(in: CGRect(x: px - 1.2 + CGFloat(sin(a)) * 2 + sway, y: p.groundY - 18.4 - CGFloat(cos(a)) * 1.6, width: 2.4, height: 1.6))
            }
        }
        p.px(x - 3, 0, 0.8, 4, Sz.woodLo); p.px(x + 2.2, 0, 0.8, 4, Sz.woodLo); p.px(x - 3.6, 4, 7.2, 0.8, Sz.woodHi)   // a stool
        p.c.setFillColor(rgb(0x8A8278)); p.c.fillEllipse(in: CGRect(x: x - 2, y: p.groundY - 6.6, width: 4, height: 2.2))  // a mortar
        if h > S.mixTo && h < S.glowTo {                                                                             // the mixed herb's glow
            let u = CGFloat(seg(h, S.mixTo, S.glowTo)), cx = x + 20, cy = p.groundY - 11
            p.c.setStrokeColor(rgb(0x9AE86A).copy(alpha: 0.7 * (1 - u))!); p.c.setLineWidth(0.5)
            p.c.strokeEllipse(in: CGRect(x: cx - 3 - u * 7, y: cy - 3 - u * 5, width: 6 + u * 14, height: 6 + u * 10))
        }
    }

    /// The save point: a sturdy table with a black typewriter on it, paper in the roller, the oil lamp beside it; a
    /// wooden chair. While Claude types, the paper rises line by line, the carriage creeps along and returns with a ring.
    private static func typewriterTable(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self, e = w.typeT ?? -1
        p.px(x - 30, 0, 0.9, 7, Sz.woodLo); p.px(x - 30, 7, 0.9, 7, Sz.woodLo); p.px(x - 31, 6.2, 7, 1, Sz.wood)     // the chair's back and seat
        p.px(x - 26, 0, 0.9, 6.2, Sz.woodLo)
        p.px(x - 15, 9, 30, 1.4, Sz.woodHi); p.px(x - 15, 8.4, 30, 0.6, Sz.woodLo)                                    // the table
        p.px(x - 13.5, 0, 1.4, 8.4, Sz.wood); p.px(x + 12, 0, 1.4, 8.4, Sz.wood); p.px(x - 12, 6, 24, 0.6, Sz.woodLo)
        let carriage: CGFloat = e > S.typeFrom && e < S.typeTo ? {                                                   // the carriage creeping along
            var start = S.typeFrom
            for d in S.dings where e > d { start = d }
            return -2.6 * CGFloat(min(1, (e - start) / 1.5))
        }() : 0
        p.px(x - 6, 10.4, 12, 2.4, 0x1E1E22); p.px(x - 5.4, 12.8, 10.8, 1.2, 0x2A2A30)                               // the body
        for k in 0..<3 { for j in 0..<6 { p.px(x - 4.6 + CGFloat(j) * 1.6 + CGFloat(k) * 0.3, 10.8 + CGFloat(k) * 0.6, 0.8, 0.4, 0x8A8A90) } }   // keys
        p.px(x - 7 + carriage, 14, 14, 1.4, 0x2A2A30); p.px(x - 7.8 + carriage, 14.2, 0.8, 1, 0x9A9AA0); p.px(x + 7 + carriage, 14.2, 0.8, 1, 0x9A9AA0)   // the roller
        p.px(x + 7.6 + carriage, 15, 1.8, 0.4, 0x9A9AA0)                                                              // the return lever
        let paperH: CGFloat = e > S.typeFrom ? (e < S.pullTo ? 2.4 + 3.6 * CGFloat(seg(e, S.typeFrom, S.typeTo)) : 0) : 2.4
        if paperH > 0 {
            p.px(x - 3.6 + carriage, 15.2, 7.2, paperH, 0xF0ECE0)
            let lines = Int(paperH / 1.1)
            for k in 0..<max(0, lines - 1) where e > S.typeFrom { p.px(x - 3 + carriage, 15.6 + CGFloat(k) * 1.1, 5 - CGFloat(k % 2), 0.35, 0x3A3A40, 0.7) }   // typed lines
        }
        for d in S.dings where e > d && e < d + 0.6 {                                                                // the ring at each line's end
            let u = CGFloat((e - d) / 0.6)
            p.c.setStrokeColor(rgb(0xF0E0B0).copy(alpha: 0.6 * (1 - u))!); p.c.setLineWidth(0.3)
            p.c.addArc(center: CGPoint(x: x + 9 + carriage, y: p.groundY - 15), radius: 1.5 + u * 3, startAngle: -0.8, endAngle: 0.8, clockwise: false); p.c.strokePath()
        }
        p.px(x + 9.5, 10.4, 3, 0.8, 0x6A5A3A); p.px(x + 10.6, 11.2, 0.8, 3, 0x8A7A5A)                                  // the oil lamp
        p.c.setFillColor(rgb(0xF0E0B0).copy(alpha: 0.7)!); p.c.fillEllipse(in: CGRect(x: x + 9.4, y: p.groundY - 17.4, width: 3.2, height: 3.4))
        let fl = 0.85 + 0.08 * CGFloat(sin(t * 4.3)) + 0.05 * CGFloat(sin(t * 9.1))
        p.px(x + 10.6, 14.6, 0.8, 1.2, 0xFFE8A0, fl)
        p.c.setFillColor(rgb(Sz.lamp).copy(alpha: 0.22 * fl)!); p.c.fillEllipse(in: CGRect(x: x + 3, y: p.groundY - 22, width: 18, height: 14))
    }

    /// A crate with the leather attaché case on it: shut, its handle and clasps showing; open, a grid inside and a few
    /// things fitted into it one by one.
    private static func caseCrate(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self, e = w.caseT ?? -1
        p.px(x - 8, 0, 16, 8, Sz.woodHi); p.px(x - 8, 0, 16, 0.8, Sz.woodLo); p.px(x - 8, 7.2, 16, 0.8, Sz.woodLo)   // the crate
        p.px(x - 8, 0, 0.8, 8, Sz.woodLo); p.px(x + 7.2, 0, 0.8, 8, Sz.woodLo)
        for k in 0..<10 { p.px(x - 7 + CGFloat(k) * 1.5, CGFloat(k) * 0.75 + 0.3, 1.1, 0.7, Sz.woodLo) }
        let open = e > S.lidOpen - 0.4 && e < S.lidShut + 0.4
        let lid = e < 0 ? 0 : CGFloat(seg(e, S.lidOpen - 0.4, S.lidOpen)) * (1 - CGFloat(seg(e, S.lidShut, S.lidShut + 0.4)))
        p.px(x - 7, 8, 14, 2.6, 0x5A3A22); p.px(x - 7, 10.2, 14, 0.4, 0x7A5232)                                       // the case
        if !open || lid < 0.5 {
            p.px(x - 1.5, 10.6, 3, 0.8, 0x3A2416); p.px(x - 5.5, 9.4, 1.2, 0.8, 0xC8A85A); p.px(x + 4.3, 9.4, 1.2, 0.8, 0xC8A85A)
            return
        }
        p.px(x - 7, 10.6, 14, 6 * lid, 0x4A2E1A); p.px(x - 6.4, 11, 12.8, 5 * lid, 0x2A3A2E)                           // the lid up, its lining
        p.px(x - 6.4, 8.6, 12.8, 1.8, 0x2A3A2E)                                                                       // the grid inside
        for k in 0..<8 { p.px(x - 6.4 + CGFloat(k) * 1.6, 8.6, 0.2, 1.8, 0x4A5A4E) }
        let things: [(CGFloat, CGFloat, UInt32)] = [(x - 5.6, 3.2, 0x5A5A60), (x - 1.6, 2.4, 0x6AA84A), (x + 1.6, 3.6, 0xB8A070)]   // a box, a herb, a pouch
        for (k, at) in S.items.enumerated() where e > at - 0.5 {
            let u = CGFloat(power2Out(seg(e, at - 0.5, at))), (ix, iw, col) = things[k]
            let iy = 8.8 + (1 - u) * 5
            p.c.saveGState(); p.c.translateBy(x: ix + iw / 2, y: p.groundY - iy - 0.7); p.c.rotate(by: (1 - u) * 1.57 * (k == 1 ? -1 : 1))
            p.c.setFillColor(rgb(col)); p.c.fill(CGRect(x: -iw / 2, y: -0.7, width: iw, height: 1.4)); p.c.restoreGState()
        }
    }

    /// A small window in the back wall: a wooden frame and cross bars, the dark rainy outside, drops running down the
    /// glass, a candle on the sill.
    private static func window(_ p: Pen, _ x: CGFloat, _ light: Pirate.Light, _ rain: CGFloat, _ t: Double) {
        let out: UInt32 = light == .night ? 0x141E30 : light == .dusk ? 0x5A3E34 : 0x5A6A6E
        p.px(x - 7, 10, 14, 11, out); p.px(x - 7, 10, 14, 11, 0x8AA0B8, 0.1)
        for k in 0..<5 {                                                                                             // drops running down
            let u = CGFloat((t * 0.12 + Double(k) * 0.23).truncatingRemainder(dividingBy: 1)), dx = x - 5.5 + CGFloat(k) * 2.6
            p.px(dx, 20.4 - u * 10, 0.4, 1.2, 0xB8C8D8, 0.6 * rain)
            p.px(dx, 20.4 - u * 10 + 1.2, 0.2, min(3, u * 10), 0xB8C8D8, 0.25 * rain)
        }
        p.px(x - 7.6, 9.4, 15.2, 0.9, Sz.woodHi); p.px(x - 7.6, 20.8, 15.2, 0.9, Sz.woodLo); p.px(x - 7.6, 9.4, 0.9, 12.3, Sz.wood); p.px(x + 6.7, 9.4, 0.9, 12.3, Sz.wood)
        p.px(x - 0.4, 10, 0.8, 11, Sz.wood); p.px(x - 7, 15.2, 14, 0.7, Sz.wood)                                        // cross bars
        p.px(x - 8.5, 8.6, 17, 0.9, Sz.woodHi)                                                                          // the sill
        let f = 0.8 + 0.1 * CGFloat(sin(t * 6.3)) + 0.06 * CGFloat(sin(t * 13))
        p.px(x + 3, 9.5, 1.1, 2.2, 0xE8E0C8); p.px(x + 3.05, 11.7, 1, 1.2, 0xFFD06A, f)                                // a candle
        p.c.setFillColor(rgb(Sz.lamp).copy(alpha: 0.14 * f)!); p.c.fillEllipse(in: CGRect(x: x - 2, y: p.groundY - 16, width: 11, height: 8))
    }

    /// Home: a heavy plank door into the back room, iron straps, a small barred grille that glows when the room is lit.
    private static func backDoor(_ p: Pen, _ dx: CGFloat, _ w: WorldState, _ t: Double) {
        let d = dx + shake(w, .cottage)
        p.px(d - 6, 0, 12, 17, Sz.beam); p.px(d - 6.6, 17, 13.2, 1.2, Sz.beamHi)                                        // the frame
        if w.doorOpen { p.px(d - 5, 0, 10, 16.4, 0x140E08) }
        else {
            p.px(d - 5, 0, 10, 16.4, Sz.wood); for k in 0..<4 { p.px(d - 5 + CGFloat(k) * 2.5, 0, 0.3, 16.4, Sz.woodLo) }
            p.px(d - 5, 3, 10, 0.8, Sz.iron); p.px(d - 5, 12, 10, 0.8, Sz.iron); p.px(d + 3, 7.4, 1, 1, 0xB8A060)
        }
        p.px(d - 2, 13, 4, 2.4, w.lit || w.asleep ? 0xE8B85A : 0x1A120A)                                                 // the grille
        for k in 0..<3 { p.px(d - 1.6 + CGFloat(k) * 1.4, 13, 0.4, 2.4, Sz.iron) }
        if w.inside == .cottage && w.peek && !w.asleep { face(p, d - 2, 13.2, w: 4, h: 2) }
        if w.inside == .cottage && w.asleep {
            for i in 0..<3 { let u = (t * 0.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1); zee(p, d + 2 + CGFloat(u * 6), 16 + CGFloat(u * 6), CGFloat(1 - u) * 0.8) }
        }
    }

    /// A board on the wall with blue request notes pinned to it (one taken now and then, back a while later).
    private static func requestBoard(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self
        p.px(x - 9, 8, 18, 12, 0x8A6A44); p.px(x - 9, 8, 18, 0.8, Sz.woodLo); p.px(x - 9, 19.2, 18, 0.8, Sz.woodLo); p.px(x - 9, 8, 0.8, 12, Sz.woodLo); p.px(x + 8.2, 8, 0.8, 12, Sz.woodLo)
        let gone = w.noteT.map { $0 > S.take - 0.1 } ?? false
        for (k, (nx, ny)) in [(x - 6.5, 12.0), (x - 1, 13.4), (x + 4, 11.4)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat)]> {
            if k == 1 && gone { continue }
            p.px(nx - 0.2, ny - 0.2, 4.4, 5.4, 0x1E3A6A, 0.3); p.px(nx, ny, 4, 5, 0x3A6AC8); p.px(nx, ny + 4.2, 4, 0.8, 0x2A58A8)
            for j in 0..<3 { p.px(nx + 0.6, ny + 1 + CGFloat(j) * 1.1, 2.8 - CGFloat(j % 2) * 0.8, 0.3, 0xD8E4F8, 0.7) }
            p.px(nx + 1.6, ny + 4.6, 0.8, 0.8, 0xC8302A)                                                              // a pin
        }
    }

    /// Outside on the right: an empty trader's stall under a sagging canvas awning: a counter of crates with a cloth,
    /// things laid out (a small box, a pouch), a rack of tools on the back board; a torch on a pole burning blue, its
    /// light pooled round the stall. A coin glints on the counter while Claude trades.
    private static func stall(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self, x = x0 + S.stallX, e = w.shopT ?? -1
        p.px(x - 16, 0, 1, 19, Sz.woodLo); p.px(x + 15, 0, 1, 19, Sz.woodLo)                                         // the posts
        p.poly([(x - 18, 19), (x + 18, 19), (x + 16, 15.5), (x + 6, 16.6), (x - 6, 15.4), (x - 16, 16.4)], 0x6A6250)  // the awning, sagging
        p.poly([(x - 18, 19), (x + 18, 19), (x + 18, 19.8), (x - 18, 19.8)], 0x8A8068)
        p.px(x - 13, 6, 26, 9, 0x3A2E24); p.px(x - 13, 14.4, 26, 0.6, Sz.woodLo)                                        // the back board
        for k in 0..<4 { p.px(x - 10 + CGFloat(k) * 6, 8, 0.6, 5, 0x8A8A90); p.px(x - 10.6 + CGFloat(k) * 6, 12.4, 1.8, 0.8, Sz.woodHi) }   // tools on the rack
        p.px(x - 12, 0, 24, 6, Sz.wood); p.px(x - 12, 0, 24, 0.6, Sz.woodLo)                                           // the counter
        for k in 0..<3 { p.px(x - 12 + CGFloat(k) * 8, 0, 0.6, 6, Sz.woodLo) }
        p.px(x - 13, 5.6, 26, 1.2, 0x7A3A3A); p.px(x - 13, 4.6, 26, 1, 0x6A2E2E)                                        // the cloth
        if !(e > S.boxAt && e < S.shopFor) { p.px(x + 3, 6.8, 3, 2, 0x5A5A60); p.px(x + 3, 8.6, 3, 0.3, 0x8A8A90) }   // a small box
        p.px(x - 7, 6.8, 2.6, 1.6, 0x8A6A3A)                                                                          // a pouch
        if e > S.coinAt && e < S.shopFor { p.c.setFillColor(rgb(0xE8C85A)); p.c.fillEllipse(in: CGRect(x: x - 2, y: p.groundY - 7.6, width: 1.6, height: 0.8)) }   // a coin
        let tx = x0 + S.torchX                                                                                          // the blue torch
        let fl = CGFloat(sin(t * 7.2)) * 0.35 + CGFloat(sin(t * 11.9)) * 0.2
        p.px(tx - 0.5, 0, 1, 15, Sz.woodLo); p.px(tx - 1.4, 14.6, 2.8, 1, Sz.iron)
        p.poly([(tx - 1.4, 15.6), (tx + 1.4, 15.6), (tx + 0.3, 19.8 + fl)], 0x2A6AE8); p.poly([(tx - 0.7, 15.6), (tx + 0.7, 15.6), (tx, 18 + fl * 0.6)], 0xA8E0FF)
        p.c.setFillColor(rgb(0x3A7AF0).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: tx - 6, y: p.groundY - 22, width: 12, height: 9))
        p.c.setFillColor(rgb(0x3A7AF0).copy(alpha: 0.08)!); p.c.fillEllipse(in: CGRect(x: tx - 12, y: p.groundY - 3, width: 44, height: 4))
    }

    /// A wooden crate by the path. Struck with a knife, it bursts into planks and something glints out of it; a while
    /// later another crate stands there again (faded in).
    private static func breakable(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self
        var a: CGFloat = 1
        if let b = w.crateBrokeT { a = b < S.crateBack - 4 ? 0 : CGFloat(seg(b, S.crateBack - 4, S.crateBack)) }
        if a > 0 {
            p.c.saveGState(); p.c.setAlpha(a)
            p.px(x - 5, 0, 10, 9, Sz.woodHi); p.px(x - 5, 0, 10, 0.7, Sz.woodLo); p.px(x - 5, 8.3, 10, 0.7, Sz.woodLo); p.px(x - 5, 0, 0.7, 9, Sz.woodLo); p.px(x + 4.3, 0, 0.7, 9, Sz.woodLo)
            for k in 0..<8 { p.px(x - 4 + CGFloat(k) * 1.1, CGFloat(k) * 1.05 + 0.3, 0.9, 0.7, Sz.woodLo) }
            p.c.restoreGState()
        }
        guard let b = w.crateBrokeT, b < 2 else { return }
        let u = CGFloat(b / 2)
        for k in 0..<6 {                                                                                             // planks flying
            let vx = CGFloat(k - 3) * 2.2 + 1, vy = 5 + CGFloat(k % 3) * 2
            let px = x + vx * u * 2, py = 4 + vy * u * 1.6 - 14 * u * u
            guard py > -0.5 else { continue }
            p.c.saveGState(); p.c.translateBy(x: px, y: p.groundY - py); p.c.rotate(by: u * CGFloat(3 + k))
            p.c.setFillColor(rgb(k % 2 == 0 ? Sz.woodHi : Sz.wood).copy(alpha: 1 - u * 0.6)!); p.c.fill(CGRect(x: -1.6, y: -0.35, width: 3.2, height: 0.7)); p.c.restoreGState()
        }
        if b > 0.3 && b < S.popTo {                                                                                  // a coin glinting out
            let v = CGFloat(seg(b, 0.3, S.popTo)), cy = 3 + 6 * CGFloat(sin(Double(v) * .pi))
            p.c.setFillColor(rgb(0xE8C85A)); p.c.fillEllipse(in: CGRect(x: x - 0.8 - v * 6, y: p.groundY - cy - 0.8, width: 1.6, height: 1.6))
            p.c.setFillColor(rgb(0xFFF0A0).copy(alpha: 0.4)!); p.c.fillEllipse(in: CGRect(x: x - 2.4 - v * 6, y: p.groundY - cy - 2.4, width: 4.8, height: 4.8))
        }
    }

    /// The chicken's visit: a brown hen walks up the path, pecks, settles and lays an egg (a golden one, rarely), and
    /// wanders off; the egg stays until Claude picks it up (or the hen has gone).
    private static func chickenVisit(_ p: Pen, _ x0: CGFloat, _ c: Double, _ taken: Bool, _ gold: Bool, _ t: Double) {
        let S = SafeRoom.self, s = S.chicken(c), x = x0 + s.x
        let peck = !s.walking && c < S.layAt ? CGFloat(max(0, sin(c * 5))) : 0, squat: CGFloat = c > S.layAt - 0.8 && c < S.layAt + 0.3 ? 1 : 0
        let step = s.walking ? CGFloat(sin(c * 10)) : 0
        p.px(x - 1.4 + step * 0.4, 0, 0.5, 2.2 - squat, 0xD8A03A); p.px(x + 1 - step * 0.4, 0, 0.5, 2.2 - squat, 0xD8A03A)
        p.c.setFillColor(rgb(0x9A5A2A)); p.c.fillEllipse(in: CGRect(x: x - 3.2, y: p.groundY - 6.2 + squat, width: 6.4, height: 4.4))
        p.c.setFillColor(rgb(0x7A4220)); p.c.fillEllipse(in: CGRect(x: x - 2, y: p.groundY - 5.4 + squat, width: 3.6, height: 2.4))   // a wing
        p.px(x - s.dir * 3.6 - 0.6, 4.4 - squat, 1.2, 2, 0x6A3A1A)                                                      // the tail
        let hx = x + s.dir * (2.8 + peck * 0.8), hy = 5.6 - peck * 2.6 - squat
        p.c.setFillColor(rgb(0x9A5A2A)); p.c.fillEllipse(in: CGRect(x: hx - 1.3, y: p.groundY - hy - 2.2, width: 2.6, height: 2.6))
        p.px(hx - 0.5, hy + 0.4, 1, 0.8, 0xC8302A); p.px(hx + s.dir * 1.2 - 0.4, hy - 0.4, 0.9, 0.5, 0xE8B83A)          // comb, beak
        p.px(hx + s.dir * 0.4 - 0.2, hy - 0.1, 0.4, 0.4, 0x1A1410)
        if c > S.layAt && !taken {                                                                                    // the egg
            let ex = x0 + S.eggX
            p.c.setFillColor(rgb(gold ? 0xE8C23D : 0xF0ECE0)); p.c.fillEllipse(in: CGRect(x: ex - 0.9, y: p.groundY - 2.2, width: 1.8, height: 2.2))
            if gold { p.c.setFillColor(rgb(0xFFE88A).copy(alpha: 0.3 + 0.1 * CGFloat(sin(t * 2)))!); p.c.fillEllipse(in: CGRect(x: ex - 3, y: p.groundY - 4, width: 6, height: 5)) }
        }
    }

    /// The bird here: crows, black, sitting on the watchtower's roof.
    static func srCrow(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) { raven(p, x, y, flying: flying, up: up) }

    /// Weather: soft rain outside (never inside the room), thinning to nothing while it clears; splashes in puddles.
    static func srRain(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        let S = SafeRoom.self, k = S.rain(w.clearT)
        guard k > 0.02 else { return }
        for i in 0..<70 {
            let u = (t * 0.9 + Double(i) * 0.0731 * 7).truncatingRemainder(dividingBy: 1)
            let rx = CGFloat(hash3(i, 3, 3) % 1004) - CGFloat(u) * 3, ry = 30 - CGFloat(u) * 32
            guard rx < S.roomFrom - 1 || rx > S.roomTo + 1 else { continue }
            p.px(b.minX + rx, ry, 0.3, 1.8, 0xA8B8C8, 0.45 * k)
        }
        for i in 0..<10 {
            let u = CGFloat((t * 1.3 + Double(i) * 0.37).truncatingRemainder(dividingBy: 1)), sx = CGFloat(hash3(i, 7, 7) % 1004)
            guard sx < S.roomFrom - 4 || sx > S.roomTo + 4 else { continue }
            p.px(b.minX + sx - u * 1.5, 0, 0.4 + u * 3, 0.3, 0xC8D8E8, 0.5 * (1 - u) * k)
        }
    }
}
