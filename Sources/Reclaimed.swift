import CoreGraphics
import Foundation

// MARK: Reclaimed city, in big pixels (one texel = 1 pt) with selective outlines: an original city years after the
// people left, taken back by nature. The sky follows the real hour (a misty dawn, a clear hazy day with shafts of
// sun between the ruins, a gold dusk, a starry night); a skyline of vine-hung towers, some leaning on their
// neighbours; fireflies drift over the grass at dusk and after dark, slowly glowing and dimming. From the left: a city
// bus grown over with moss and a small tree (the hiding spot), a half-fallen office tower, a brick townhouse with a
// porch and a guitar by the steps (home), a broken highway overpass with cars stranded on it and vines hanging down,
// a flooded stretch of street with a wooden pallet floating on it, a rusted car with its trunk open, a tree grown up
// through the road, a fallen traffic light, and a little park with a bench and a big leafy tree. Now and then a
// giraffe wanders through the park. No words anywhere.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Reclaimed {
    static let overFrom: CGFloat = 350, overTo: CGFloat = 516, pillars: [CGFloat] = [388, 470]
    static let floodFrom: CGFloat = 536, floodTo: CGFloat = 626, restL: CGFloat = 548, restR: CGFloat = 614
    static let carX: CGFloat = 676, crackTreeX: CGFloat = 716, lightX: CGFloat = 742
    static let benchX: CGFloat = 830, parkTreeX: CGFloat = 912, giraffeStop: CGFloat = 878
    static let can = 1.4, bandage = 2.3, tape = 3.2, zip = 4.2, scavFor = 5.2, comicFor = 9.5
    static let browseX: CGFloat = 936, petX: CGFloat = 846
    static let arrive = 10.0, eatTo = 16.0, stroll = 20.0, lowered = 22.0, raiseFrom = 28.0, leave = 30.0, giraffeFor = 44.0
    /// The giraffe: walks in from the right, browses the park tree, strolls on, lowers its head to Claude (0 up ...
    /// 1 down), raises it, and wanders off to the right; giraffeT seconds in.
    static func giraffe(_ t: Double) -> (x: CGFloat, low: CGFloat, eating: Bool, walking: Bool) {
        if t < arrive { return (1040 - (1040 - browseX) * CGFloat(power2Out(t / arrive)), 0, false, true) }
        if t < eatTo { return (browseX, 0, true, false) }
        if t < stroll { return (browseX - (browseX - giraffeStop) * CGFloat(power2InOut(seg(t, eatTo, stroll))), 0, false, true) }
        if t < lowered { return (giraffeStop, CGFloat(power2InOut(seg(t, stroll, lowered))), false, false) }
        if t < raiseFrom { return (giraffeStop, 1, false, false) }
        if t < leave { return (giraffeStop, 1 - CGFloat(power2InOut(seg(t, raiseFrom, leave))), false, false) }
        return (giraffeStop + (1080 - giraffeStop) * CGFloat(power2In(seg(t, leave, giraffeFor))), 0, false, true)
    }
    private static func power2In(_ x: Double) -> Double { x * x }
}

private enum Rz {
    static let brick: UInt32 = 0x8A4A3A, brickLo: UInt32 = 0x6A3628, mortar: UInt32 = 0x5A3A30
    static let concrete: UInt32 = 0x8A8A84, concreteHi: UInt32 = 0xA8A8A0, concreteLo: UInt32 = 0x64645E
    static let leaf: UInt32 = 0x4A7A3A, leafHi: UInt32 = 0x6A9A4A, leafLo: UInt32 = 0x2E5A2A, moss: UInt32 = 0x5A7A3A
    static let rust: UInt32 = 0x8A5A3A, wood: UInt32 = 0x7A5A3A, woodHi: UInt32 = 0x9A7A54
}

extension Scenery {
    // MARK: The world

    static func reclaimed(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, light = Pirate.light, night = light == .night
        reclaimedSky(p, x0, light, t)
        put(p, sprite("rc.ground", 1004, 2) { q in
            for i in 0..<1004 {
                let park = i >= 760
                q.px(CGFloat(i), 0, 1, 1.5, park ? (hash3(i, 1, 4) % 4 == 0 ? 0x4A6A30 : 0x5A7A3A) : (hash3(i, 2, 4) % 7 == 0 ? 0x3A3C3C : hash3(i, 3, 4) % 9 == 0 ? 0x5A7A3A : 0x4E504E))
                q.px(CGFloat(i), 1.2, 1, 0.3, park ? 0x7A9A4A : (hash3(i, 5, 4) % 5 == 0 ? 0x6A8A44 : 0x6A6A66))
            }
        }, x0, -1.5)
        for k in 0..<70 {                                                                                          // grass through the cracks
            let gx = x0 + CGFloat(hash3(k, 6, 6) % 1000), sw = CGFloat(sin(t * 1.1 + Double(k))) * 0.3
            guard gx - x0 < Reclaimed.floodFrom || gx - x0 > Reclaimed.floodTo else { continue }
            let h = 1.2 + CGFloat(hash3(k, 7, 6) % 3) * 0.6
            p.px(gx + sw, 0, 0.5, h, Rz.leafHi); p.px(gx + 0.8 + sw, 0, 0.5, h * 0.7, Rz.leaf)
        }
        overpass(p, x0, w, t)
        lightShafts(p, x0, light, t)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        fallenTower(p, x0 + X[.tree]!, w, t)
        townhouse(p, x0 + X[.cottage]! - 32, w, t, night)
        flood(p, x0, w, t, light)
        trunkCar(p, x0 + Reclaimed.carX, w, t)
        crackTree(p, x0 + Reclaimed.crackTreeX, t)
        fallenLight(p, x0 + Reclaimed.lightX)
        park(p, x0, t)
        if let g = w.giraffeT { giraffe(p, x0, g, t) }
        if let gt = w.guitarT, gt > 0.8 {                                                                          // notes rising from the strings
            for k in 0..<3 {
                let u = CGFloat((gt * 0.4 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
                let nx = x0 + w.claudeX + 10 + u * 8 + CGFloat(sin(Double(u) * 5 + Double(k))) * 2, ny = 12 + u * 14
                p.px(nx, ny, 1.2, 0.9, 0x2A2A2A, 0.8 * (1 - u)); p.px(nx + 1, ny, 0.35, 2.6, 0x2A2A2A, 0.8 * (1 - u))
                if k % 2 == 0 { p.px(nx + 1, ny + 2.2, 1, 0.4, 0x2A2A2A, 0.8 * (1 - u)) }
            }
        }
        if light == .night { p.px(x0, -2, 1004, 32, 0x0A1020, 0.3) }
        if light == .dusk || light == .night { fireflies(p, x0, t, night) }
    }

    private static func rcMix(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> CGFloat { CGFloat((a >> s) & 0xFF) + (CGFloat((b >> s) & 0xFF) - CGFloat((a >> s) & 0xFF)) * k }
        return UInt32(ch(16).rounded()) << 16 | UInt32(ch(8).rounded()) << 8 | UInt32(ch(0).rounded())
    }

    /// The sky for the hour; a far skyline of towers with dark window rows, vines and trees on their roofs, two of
    /// them leaning together; a nearer line of treetops; the moon and stars at night.
    private static func reclaimedSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        let sky: (UInt32, UInt32), haze: UInt32
        switch light {
        case .dawn: sky = (0x8A9AAE, 0xE8D8C0); haze = 0xD8D4C8
        case .day: sky = (0x6A9ACA, 0xC8DCE4); haze = 0xC8D8DC
        case .dusk: sky = (0x4A3A5A, 0xF0B060); haze = 0xE0A070
        case .night: sky = (0x0A1028, 0x1E2A48); haze = 0x2A3450
        }
        put(p, sprite("rc.sky.\(light)", 1004, 32) { q in
            for y in 0..<32 { q.px(0, CGFloat(y) - 2, 1004, 1, rcMix(sky.1, sky.0, CGFloat(y) / 31)) }
            let tower = rcMix(0x5A6A66, haze, 0.55), green = rcMix(0x4A6A3A, haze, 0.5), win = rcMix(0x3A4442, haze, 0.45)
            var x = 6
            while x < 1004 {
                let wdt = 12 + Int(hash3(x, 1, 3) % 16), h = 10 + Int(hash3(x, 2, 3) % 14), lean = hash3(x, 3, 3) % 7 == 0 ? 0.25 : 0.0
                for xx in x..<min(1004, x + wdt) {
                    for y in 0..<h {
                        let sx = CGFloat(xx) + CGFloat(Double(y) * lean)
                        let isWin = (xx - x) % 3 == 1 && y % 3 == 1 && y < h - 1 && hash3(xx, y, 4) % 4 != 0
                        let vine = (xx - x < 3 || hash3(xx / 2, 6, 5) % 5 == 0) && y < h - Int(hash3(xx, 7, 5) % 6) && y > 2
                        q.px(sx, CGFloat(y), 1, 1, vine ? green : isWin ? win : tower)
                    }
                }
                for j in 0..<(1 + Int(hash3(x, 8, 5) % 2)) {                                                    // tufts of trees on the roof
                    let tx = CGFloat(x + 2 + Int(hash3(x, j, 9) % UInt32(max(1, wdt - 5)))) + CGFloat(Double(h) * lean)
                    q.px(tx, CGFloat(h), 4, 1.2, green); q.px(tx + 0.8, CGFloat(h) + 1.2, 2.4, 1, green)
                }
                x += wdt + 4 + Int(hash3(x, 4, 3) % 18)
            }
            for x in 0..<1004 {                                                                                    // nearer treetops
                let h = 3 + sin(Double(x) * 0.09) * 1.5 + sin(Double(x) * 0.23 + 1) * 1 + (hash3(x / 3, 1, 9) % 3 == 0 ? 1 : 0)
                q.px(CGFloat(x), 0, 1, CGFloat(h), rcMix(0x3A5A30, haze, 0.35))
            }
        }, x0, 0)
        if light == .night {
            for (k, sx) in [70.0, 190, 300, 450, 600, 690, 820, 940].enumerated() { p.px(x0 + CGFloat(sx), 23 + CGFloat(k % 3) * 2, 0.5, 0.5, 0xE8ECF4, 0.7) }
            p.c.setFillColor(rgb(0xF4ECD0).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: x0 + 634, y: p.groundY - 30, width: 16, height: 16))
            p.c.setFillColor(rgb(0xF4ECD0)); p.c.fillEllipse(in: CGRect(x: x0 + 638, y: p.groundY - 26, width: 8, height: 8))
        }
    }

    /// Soft shafts of sunlight slanting down between the ruins (morning and day only), very slowly shifting.
    private static func lightShafts(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ t: Double) {
        guard light == .day || light == .dawn else { return }
        let warm: UInt32 = light == .dawn ? 0xF8E0B0 : 0xFFF4D0
        for (k, sx) in [228.0, 520, 760].enumerated() {
            let d = CGFloat(sin(t * 0.05 + Double(k))) * 3
            p.poly([(x0 + CGFloat(sx) + d, 30), (x0 + CGFloat(sx) + 9 + d, 30), (x0 + CGFloat(sx) + 26 + d, 0), (x0 + CGFloat(sx) + 12 + d, 0)], warm, 0.07)
        }
    }

    /// The hiding spot: a city bus left to rot: faded cream and teal, rust along its skirt, broken windows, moss on
    /// the roof and a small tree growing from it, grass round the flat wheels. Claude climbs in; its eyes show in a
    /// window.
    static func overgrownBus(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("rc.bus", 50, 18) { x, y in
            let yu = 17 - y, fx = Double(x)
            for wx in [9.0, 40] {                                                                                    // wheels, sunk in grass
                let ddx = fx + 0.5 - wx, ddy = Double(yu) - 2
                if ddx * ddx + ddy * ddy * 1.5 <= 8 { return abs(ddx) < 1 && abs(ddy) < 1 ? 0x5A5E60 : 0x1E2022 }
            }
            guard x >= 1 && x <= 48 && yu >= 2 && yu <= 15 else { return nil }
            if yu == 15 { return hash3(x, 1, 2) % 3 == 0 ? Rz.leafHi : Rz.moss }                                  // moss on the roof
            if yu >= 9 && yu <= 13 && x >= 4 && x <= 45 && (x - 4) % 6 != 5 {                                     // windows
                let broken = hash3((x - 4) / 6, 2, 2) % 3 == 0
                return broken ? 0x1A1E1C : (yu == 13 ? 0x9AAAAA : 0x6A7E7E)
            }
            if x >= 45 && yu >= 3 && yu <= 13 { return 0x2A2E2E }                                                  // the front door
            if yu <= 4 { return hash3(x, yu, 3) % 4 == 0 ? Rz.rust : 0x4A7A78 }                                    // teal skirt, rusting
            if yu == 7 { return 0x4A7A78 }
            if hash3(x, yu, 5) % 12 == 0 { return 0xA89A7A }                                                       // grime
            return x < 4 ? 0xE0D8C0 : 0xD0C8B0
        }, cx - 25 + dx)
        put(p, pixelArt("rc.bustree", 14, 10) { x, y in                                                            // a small tree from the roof
            let yu = 9 - y
            if abs(Double(x) - 6.5) < 0.8 && yu < 5 { return 0x5A4030 }
            if inEllipse(x, y, 6.5, 3.5, 6, 3.2) { return y < 2 ? Rz.leafHi : y > 4 ? Rz.leafLo : Rz.leaf }
            return nil
        }, cx + 2 + dx + CGFloat(sin(t * 0.7)) * 0.2, 16)
        for k in 0..<10 { p.px(cx - 24 + CGFloat(k) * 5 + dx, 0, 0.6, 2 + CGFloat(k % 3), Rz.leafHi) }          // grass round it
    }

    /// The tall thing: an office tower, its upper floors sheared off and slumped, a grid of windows mostly broken,
    /// vines down its face, small trees on its ledges. Claude's face shows at a high broken window.
    private static func fallenTower(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), x = cx + dx
        put(p, pixelArt("rc.tower", 36, 29) { xx, y in
            let yu = 28 - y, fx = Double(xx)
            let top = 26 - (fx > 22 ? (fx - 22) * 0.9 : 0) + sin(fx * 1.3) * 0.8
            guard Double(yu) <= top && xx >= 3 && xx <= 32 else { return nil }
            if (xx <= 6 || xx == 18) && yu > 3 && hash3(xx, yu / 2, 3) % 3 != 0 { return yu % 2 == 0 ? Rz.leaf : Rz.leafLo }   // vines
            if (xx - 3) % 4 == 0 || yu % 4 == 0 { return yu % 4 == 0 ? Rz.concreteLo : Rz.concrete }              // the frame
            let broken = hash3((xx - 3) / 4, yu / 4, 7) % 3 != 0
            return broken ? 0x1E2422 : (yu % 4 == 3 ? 0xA8C0C8 : 0x7A9AA4)
        }, x - 18)
        for (lx, ly) in [(-9.0, 20.0), (4, 12), (-2, 25)] as [(CGFloat, CGFloat)] {                                // little trees on the ledges
            p.c.setFillColor(rgb(Rz.leaf)); p.c.fillEllipse(in: CGRect(x: x + lx - 2.5, y: p.groundY - ly - 3.4, width: 5, height: 3.4))
            p.c.setFillColor(rgb(Rz.leafHi)); p.c.fillEllipse(in: CGRect(x: x + lx - 1.5, y: p.groundY - ly - 3.4, width: 3, height: 1.6))
        }
        for (rx, rw) in [(10.0, 6.0), (15, 4)] as [(CGFloat, CGFloat)] { p.px(x + rx, 0, rw, 1.5, Rz.concreteLo); p.px(x + rx, 1.5, rw - 1.5, 0.6, Rz.concrete) }   // rubble
        if w.inside == .tree && w.peek { face(p, x - 3.5, 20.6, w: 7, h: 2.6) }
    }

    /// Home: a brick townhouse: two storeys, a stone cornice, boarded windows downstairs, an upstairs window with a
    /// curtain (lit after dark), a door under a little porch roof on posts with steps; ivy up one side; a guitar
    /// leaning by the steps (taken up when Claude plays).
    private static func townhouse(_ p: Pen, _ hx: CGFloat, _ w: WorldState, _ t: Double, _ night: Bool) {
        let hd = shake(w, .cottage), bx = hx + hd
        put(p, pixelArt("rc.house", 64, 24) { x, y in
            let yu = 23 - y
            if yu >= 22 { return x >= 0 && x <= 63 ? (yu == 23 ? Rz.concreteHi : Rz.concrete) : nil }             // the cornice
            guard x >= 2 && x <= 61 else { return nil }
            if x >= 54 && (x + yu) % 3 != 0 && yu > 1 { return yu % 2 == 0 ? Rz.leaf : Rz.leafLo }              // ivy
            if x >= 12 && x <= 21 && yu <= 11 { return x == 12 || x == 21 || yu == 11 ? Rz.concrete : nil }      // the doorway
            for wx in [28, 42] where x >= wx && x <= wx + 8 && yu >= 4 && yu <= 10 {                              // boarded windows
                if x == wx || x == wx + 8 || yu == 10 { return Rz.concrete }
                return (x + yu) % 4 < 2 ? Rz.woodHi : Rz.wood
            }
            for wx in [14, 30, 44] where x >= wx && x <= wx + 6 && yu >= 14 && yu <= 19 {                         // windows upstairs
                if x == wx || x == wx + 6 || yu == 19 || yu == 14 { return Rz.concrete }
                return nil
            }
            if yu <= 1 { return Rz.concreteLo }
            if yu % 3 == 0 || (x + (yu / 3 % 2) * 3) % 6 == 0 { return Rz.mortar }
            return hash3(x / 6, yu / 3, 2) % 5 == 0 ? Rz.brickLo : Rz.brick
        }, bx)
        for (k, wx) in [14.0, 30, 44].enumerated() {                                                                // what shows in the upper windows
            let lit = night && k == 1
            p.px(bx + wx + 1, 15, 5, 4, lit ? 0xE8C878 : 0x2A2E30); if k == 1 { p.px(bx + wx + 1, 15, 1.5, 4, 0xC8B89A); p.px(bx + wx + 4.5, 15, 1.5, 4, 0xC8B89A) }   // a curtain
            if k == 2 { p.px(bx + wx + 2, 16, 3, 0.4, 0x6A7A7A) }
        }
        if w.doorOpen { p.px(bx + 13, 0, 8, 11, 0x14100C) } else { p.px(bx + 13, 0, 8, 11, 0x4A3424); p.px(bx + 13, 0, 1, 11, 0x5A4434); p.px(bx + 19, 5, 0.8, 1, 0xC8B080) }
        p.px(bx + 10, 12, 14, 1.2, Rz.woodHi); p.px(bx + 10, 11.6, 14, 0.4, Rz.wood); p.px(bx + 10.5, 0, 0.8, 12, Rz.wood); p.px(bx + 22.7, 0, 0.8, 12, Rz.wood)   // the porch
        p.px(bx + 11, 0, 12, 1, Rz.concreteHi); p.px(bx + 11.5, 1, 11, 0.8, Rz.concrete)                              // its steps
        if w.guitarT == nil {                                                                                        // the guitar, leaning
            p.c.saveGState(); p.c.translateBy(x: bx + 26, y: p.groundY); p.c.rotate(by: -0.25)
            p.c.setFillColor(rgb(0xB8783A)); p.c.fillEllipse(in: CGRect(x: -2.4, y: -5, width: 4.8, height: 5)); p.c.fillEllipse(in: CGRect(x: -1.8, y: -8, width: 3.6, height: 3.6))
            p.c.setFillColor(rgb(0x2A1A10)); p.c.fillEllipse(in: CGRect(x: -0.7, y: -5.2, width: 1.4, height: 1.4)); p.c.fill(CGRect(x: -0.35, y: -14, width: 0.7, height: 6.5)); p.c.fill(CGRect(x: -0.6, y: -15.2, width: 1.2, height: 1.4))
            p.c.restoreGState()
        }
        homeState(p, hx, w, t, windows: [29, 43], wy: 3, chimney: (50, 24))
    }

    /// The broken overpass: a highway deck on two pillars, a concrete barrier along it, its end snapped off with rebar
    /// sticking out and a slab sagging to the ground; two rusted cars stranded up there, one hanging over the edge;
    /// vines hanging from the deck.
    private static func overpass(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let a = x0 + Reclaimed.overFrom, b = x0 + Reclaimed.overTo
        for px in Reclaimed.pillars { p.px(x0 + px - 2.5, 0, 5, 16, Rz.concrete); p.px(x0 + px - 2.5, 0, 1.2, 16, Rz.concreteHi); p.px(x0 + px - 4, 14.5, 8, 1.5, Rz.concreteLo) }
        p.px(a, 16, b - a, 2.6, Rz.concrete); p.px(a, 16, b - a, 0.5, Rz.concreteLo); p.px(a, 18.6, b - a, 1.6, Rz.concreteHi)   // the deck, its barrier
        for k in stride(from: a, to: b, by: 12) { p.px(k, 18.6, 0.4, 1.6, Rz.concreteLo) }
        for k in 0..<5 { p.px(b - 1 + CGFloat(k % 2), 15 + CGFloat(k) * 1.2, 0.4 + CGFloat(k % 3) * 0.6, 0.4, 0x5A3A2A) }   // rebar
        p.poly([(b - 2, 16), (b + 12, 0), (b + 16, 0), (b + 2, 18.6)], Rz.concreteLo, 1); p.poly([(b - 2, 16), (b + 12, 0), (b + 13.5, 0), (b, 16.8)], Rz.concrete, 1)   // the slab, sagging
        for (cx, tilt) in [(a + 40, 0.0), (b - 10, 0.18)] as [(CGFloat, CGFloat)] {                                 // stranded cars
            p.c.saveGState(); p.c.translateBy(x: cx, y: p.groundY - 20.2); p.c.rotate(by: tilt)
            p.c.setFillColor(rgb(0x7A5A44)); p.c.fill(CGRect(x: -7, y: -3, width: 14, height: 3)); p.c.fill(CGRect(x: -4, y: -5.2, width: 8, height: 2.4))
            p.c.setFillColor(rgb(0x4A5A5A)); p.c.fill(CGRect(x: -3.2, y: -4.8, width: 6.4, height: 1.6))
            p.c.setFillColor(rgb(0x1E2022)); p.c.fill(CGRect(x: -5.5, y: -0.6, width: 2.6, height: 1.2)); p.c.fill(CGRect(x: 3, y: -0.6, width: 2.6, height: 1.2))
            p.c.restoreGState()
        }
        for k in 0..<16 {                                                                                            // vines hanging from the deck
            let vx = a + 6 + CGFloat(hash3(k, 3, 8) % UInt32(Reclaimed.overTo - Reclaimed.overFrom - 12)), len = 3 + CGFloat(hash3(k, 4, 8) % 9)
            let sw = CGFloat(sin(t * 0.6 + Double(k))) * 0.4
            for s in 0..<Int(len) { p.px(vx + sw * CGFloat(s) / len, 16 - CGFloat(s), 0.6, 1, s % 3 == 0 ? Rz.leafHi : Rz.leaf) }
        }
        for k in 0..<8 { p.px(a + CGFloat(k) * 21 + 3, 20.2, 2, 0.8, Rz.leaf); p.px(a + CGFloat(k) * 21 + 4, 20.8, 1, 0.6, Rz.leafHi) }   // weeds on top
    }

    /// The flooded street: still water over the road, sky glinting on it, rings spreading now and then; a wooden
    /// pallet floats at one side (or carries Claude across).
    private static func flood(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let a = x0 + Reclaimed.floodFrom, b = x0 + Reclaimed.floodTo
        let water: UInt32 = light == .night ? 0x1A2838 : light == .dusk ? 0x8A6A58 : 0x4A7A88, deep: UInt32 = light == .night ? 0x101A26 : light == .dusk ? 0x6A4A40 : 0x3A6472
        p.px(a + 1, -2, b - a - 2, 3.4, water); p.px(a + 4, -2, b - a - 8, 1.4, deep)
        p.px(a + 1, 1.2, b - a - 2, 0.3, light == .night ? 0x3A4A5A : 0xC8E0E8, 0.8)                            // the waterline, catching the sky
        for k in 0..<5 { p.px(a + 10 + CGFloat(k) * 17, -0.6, 7, 0.3, light == .night ? 0x2A3A4C : 0x6A9AA8, 0.8) }   // reflections of the ruins
        for k in 0..<6 { let sx = a + 6 + CGFloat(k) * 14 + CGFloat(sin(t * 0.2 + Double(k))) * 3; p.px(sx, 0.5, 5, 0.25, 0xE0F0F4, 0.5) }   // glints
        p.px(a - 1, -1.5, 3, 2.6, 0x4A4030); p.px(b - 2, -1.5, 3, 2.6, 0x4A4030); p.px(a - 1, 1.1, 2, 0.4, Rz.leafHi); p.px(b - 1, 1.1, 2, 0.4, Rz.leafHi)   // muddy edges
        for k in 0..<2 {
            let u = CGFloat((t * 0.25 + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)), rx = a + 30 + CGFloat(k) * 34
            p.c.setStrokeColor(rgb(0xD8E8EC).copy(alpha: 0.5 * (1 - u))!); p.c.setLineWidth(0.3)
            p.c.strokeEllipse(in: CGRect(x: rx - 2 - u * 5, y: p.groundY - 0.9 - u * 0.4, width: 4 + u * 10, height: 1 + u * 0.8))
        }
        let px = x0 + (w.palletAt ?? (w.palletRight ? Reclaimed.restR : Reclaimed.restL)), bob = CGFloat(sin(t * 1.1)) * 0.2
        p.px(px - 7, 0.6 + bob, 14, 1.3, Rz.wood); p.px(px - 7, 1.5 + bob, 14, 0.4, Rz.woodHi)                      // the pallet
        for k in 0..<5 { p.px(px - 6.5 + CGFloat(k) * 3.1, 0.6 + bob, 0.4, 1.3, 0x4A3424) }
    }

    /// A rusted car by the road, weeds through its floor, its trunk lid up. While Claude rummages, finds come up
    /// out of it.
    private static func trunkCar(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("rc.car", 42, 12) { x, y in
            let yu = 11 - y, fx = Double(x)
            for wx in [8.0, 33] {
                let ddx = fx + 0.5 - wx, ddy = Double(yu) - 2
                if ddx * ddx + ddy * ddy * 1.6 <= 7 { return abs(ddx) < 1 && abs(ddy) < 1 ? 0x5A5E60 : 0x1E2022 }
            }
            if yu >= 6 && yu <= 10 {
                let l = 11.0 + Double(yu - 6) * 1.0, r = 31.0 - Double(yu - 6) * 1.2
                guard fx >= l && fx <= r else { return nil }
                if yu >= 7 && yu <= 9 && fx >= l + 1.2 && fx <= r - 1.2 && x != 21 { return hash3(x, yu, 4) % 3 == 0 ? 0x1E2422 : 0x7A8A88 }
                return 0x6A5A4A
            }
            guard yu >= 2 && yu <= 5 && x >= 1 && x <= 41 else { return nil }
            if x <= 2 && yu >= 4 { return nil }                                                                    // the open trunk
            if hash3(x, yu, 6) % 5 == 0 { return Rz.rust }
            return yu == 5 ? 0x8A7058 : 0x7A604A
        }, cx - 21)
        p.px(cx - 23, 5, 1, 6, 0x6A5444); p.px(cx - 22.5, 10.5, 5, 0.8, 0x7A604A)                                       // the lid, up
        for k in 0..<4 { p.px(cx - 10 + CGFloat(k) * 6, 5.5, 0.6, 2.5 + CGFloat(k % 2), Rz.leafHi) }                   // weeds through the floor
        guard let s = w.scavT else { return }
        for (k, at) in [Reclaimed.can, Reclaimed.bandage, Reclaimed.tape].enumerated() where s > at - 0.4 && s < at {   // a find comes up
            let u = CGFloat((s - at + 0.4) / 0.4), fx = cx - 20, fy = 4 + u * 3
            switch k {
            case 0: p.px(fx - 1, fy, 2, 2.4, 0xA8ACB0); p.px(fx - 1, fy + 0.8, 2, 0.8, 0xC8642A)
            case 1: p.px(fx - 1.2, fy, 2.4, 1.6, 0xF0ECE0); p.px(fx - 0.4, fy + 0.4, 0.8, 0.8, 0xB8B4A8)
            default: p.px(fx - 1.4, fy, 2.8, 1.8, w.scavComic ? 0xE8C23D : 0x2A2A2E); p.px(fx - 0.8, fy + 0.5, 1.6, 0.8, w.scavComic ? 0x4A7AC8 : 0xC8C0A8)
            }
        }
    }

    /// A young tree grown up through a crack in the road, the asphalt heaved up round its roots.
    private static func crackTree(_ p: Pen, _ x: CGFloat, _ t: Double) {
        put(p, pixelArt("rc.cracktree", 22, 22) { xx, y in
            let yu = 21 - y, fx = Double(xx)
            let trunk = 11 + sin(Double(yu) * 0.4) * 0.8
            for (cx, cy, rx, ry) in [(8.0, 6.0, 6.5, 4.0), (14, 5, 6.5, 4.5), (11, 2.5, 7, 3), (11, 9, 8, 3)] as [(Double, Double, Double, Double)] {
                let u = (fx + 0.5 - cx) / rx, v = (Double(y) + 0.5 - cy) / ry
                if u * u + v * v <= 1 { return v < -0.3 ? Rz.leafHi : v > 0.5 ? Rz.leafLo : (hash3(xx, y, 2) % 5 == 0 ? Rz.leafHi : Rz.leaf) }
            }
            if abs(fx - trunk) <= (yu < 3 ? 1.3 : 0.8) && yu <= 12 { return fx < trunk ? 0x6A5040 : 0x4A3628 }
            return nil
        }, x - 11 + CGFloat(sin(t * 0.5)) * 0.15)
        p.px(x - 4, 0, 3, 1, 0x4E504E); p.px(x + 1.5, 0, 3, 1.4, 0x4E504E); p.px(x - 3.5, 1, 2, 0.4, 0x6A6A66); p.px(x + 2, 1.4, 2.5, 0.4, 0x6A6A66)   // heaved asphalt
    }

    /// A traffic light lying where it fell, its signal box in the grass, the lenses dark.
    private static func fallenLight(_ p: Pen, _ x: CGFloat) {
        p.c.saveGState(); p.c.translateBy(x: x - 10, y: p.groundY - 0.6); p.c.rotate(by: -0.12)
        p.c.setFillColor(rgb(0x4A5048)); p.c.fill(CGRect(x: 0, y: -0.9, width: 18, height: 0.9))
        p.c.setFillColor(rgb(0x3A4038)); p.c.fill(CGRect(x: 17, y: -2.6, width: 6, height: 2.6))
        p.c.setFillColor(rgb(0x1E2220)); for k in 0..<3 { p.c.fillEllipse(in: CGRect(x: 17.6 + CGFloat(k) * 1.8, y: -2.1, width: 1.4, height: 1.4)) }
        p.c.restoreGState()
        for k in 0..<3 { p.px(x - 6 + CGFloat(k) * 5, 0, 0.6, 2, Rz.leafHi) }
    }

    /// The little park: a bench with a broken slat, low bushes, a big leafy tree the giraffe browses.
    private static func park(_ p: Pen, _ x0: CGFloat, _ t: Double) {
        let bx = x0 + Reclaimed.benchX
        p.px(bx - 7, 0, 0.8, 3, 0x3A3A38); p.px(bx + 6, 0, 0.8, 3, 0x3A3A38); p.px(bx - 7.5, 3, 15, 0.8, Rz.woodHi); p.px(bx - 7.5, 3.8, 15, 0.3, Rz.wood)
        p.px(bx - 7.5, 5, 6, 0.7, Rz.woodHi); p.px(bx + 1, 4.6, 6.5, 0.7, Rz.woodHi); p.px(bx - 7, 3.8, 0.6, 2, 0x3A3A38); p.px(bx + 6.2, 3.8, 0.6, 2, 0x3A3A38)
        for (k, bsx) in [790.0, 862, 975].enumerated() {
            p.c.setFillColor(rgb(k % 2 == 0 ? Rz.leaf : Rz.leafLo)); p.c.fillEllipse(in: CGRect(x: x0 + CGFloat(bsx) - 6, y: p.groundY - 5, width: 12, height: 6))
            p.c.setFillColor(rgb(Rz.leafHi)); p.c.fillEllipse(in: CGRect(x: x0 + CGFloat(bsx) - 4, y: p.groundY - 5, width: 6, height: 2))
        }
        put(p, pixelArt("rc.parktree", 34, 28) { xx, y in
            let yu = 27 - y, fx = Double(xx)
            let trunk = 17 + sin(Double(yu) * 0.3) * 1
            for (cx, cy, rx, ry) in [(10.0, 8.0, 9.0, 6.0), (24, 7, 9, 6), (17, 4, 11, 4.5), (17, 12, 13, 4)] as [(Double, Double, Double, Double)] {
                let u = (fx + 0.5 - cx) / rx, v = (Double(y) + 0.5 - cy) / ry
                if u * u + v * v <= 1 { return v < -0.35 ? Rz.leafHi : v > 0.5 ? Rz.leafLo : (hash3(xx / 2, y / 2, 3) % 6 == 0 ? Rz.leafHi : Rz.leaf) }
            }
            if abs(fx - trunk) <= (yu < 3 ? 2 : 1.3) && yu <= 15 { return fx < trunk ? 0x6A5040 : 0x4A3628 }
            return nil
        }, x0 + Reclaimed.parkTreeX - 17)
    }

    /// The giraffe: tall, patched in warm brown on cream, ossicones and ears, a long neck; it walks in slowly, browses
    /// the big tree, lowers its head to Claude (who strokes its nose), then wanders off again.
    private static func giraffe(_ p: Pen, _ x0: CGFloat, _ g: Double, _ t: Double) {
        let s = Reclaimed.giraffe(g), gx = x0 + s.x, step = s.walking ? CGFloat(sin(g * 3.2)) : 0
        let cream: UInt32 = 0xE8D4A8, patch: UInt32 = 0xA8643A, dark: UInt32 = 0x6A3A22
        for (k, lx) in [-6.0, -3.5, 5, 7.5].enumerated() as EnumeratedSequence<[CGFloat]> {                         // legs
            let sw = (k % 2 == 0 ? step : -step) * 1.2
            p.px(gx + lx + sw * 0.5, 0, 1, 10, cream); p.px(gx + lx + sw * 0.5, 0, 1, 0.8, dark)
        }
        p.c.setFillColor(rgb(cream)); p.c.fillEllipse(in: CGRect(x: gx - 9, y: p.groundY - 15, width: 19, height: 7))  // the body
        p.c.setFillColor(rgb(patch)); for (px, py) in [(-6.0, 12.5), (-2.5, 11), (1, 13), (4.5, 11.5), (-4, 9.2), (2, 9.4)] as [(CGFloat, CGFloat)] { p.c.fillEllipse(in: CGRect(x: gx + px - 1.2, y: p.groundY - py - 1, width: 2.4, height: 2)) }
        p.px(gx + 9.5, 12, 1.2, 0.6, dark); p.px(gx + 10, 9.5, 0.6, 3, cream)                                         // a tail
        let low = s.low, eat = s.eating ? CGFloat(sin(g * 4)) * 0.6 : 0
        let nx0 = gx - 6, ny0: CGFloat = 13, hx = gx - 12 - low * 6, hy = 27 - low * 3.5 + eat                      // the neck, from the shoulder to the head
        for k in 0...12 {
            let u = CGFloat(k) / 12, cxn = nx0 + (hx - nx0) * u, cyn = ny0 + (hy - ny0) * u
            p.px(cxn - 1.3, cyn - 0.6, 2.6, 1.6, cream)
            if k % 3 == 1 { p.px(cxn - 0.8, cyn - 0.4, 1.4, 1, patch) }
            if k % 2 == 0 { p.px(cxn + 1, cyn, 0.6, 0.8, dark) }                                                      // the mane
        }
        p.px(hx - 3.5, hy - 0.8, 4.5, 2.2, cream); p.px(hx - 4.2, hy - 0.8, 1.2, 1.6, 0xD8C090)                        // the head, the muzzle
        p.px(hx - 1.5, hy + 0.6, 0.6, 0.6, 0x1A1410)
        p.px(hx - 0.6, hy + 1.4, 0.5, 1.6, patch); p.px(hx + 0.6, hy + 1.4, 0.5, 1.6, patch); p.px(hx - 0.8, hy + 2.8, 0.9, 0.6, dark); p.px(hx + 0.4, hy + 2.8, 0.9, 0.6, dark)   // ossicones
        p.px(hx + 1, hy + 0.6, 1.4, 0.6, cream)                                                                         // an ear
        if s.eating { for k in 0..<2 { p.px(hx - 5 - CGFloat(k), hy + 0.5 + CGFloat(sin(g * 3 + Double(k))) * 0.5, 1, 0.6, Rz.leafHi) } }
    }

    /// Fireflies over the grass and the water at dusk and after dark, each slowly glowing and dimming.
    private static func fireflies(_ p: Pen, _ x0: CGFloat, _ t: Double, _ night: Bool) {
        for k in 0..<18 {
            let bx = x0 + 40 + CGFloat(hash3(k, 1, 7) % 950), by = 2 + CGFloat(hash3(k, 2, 7) % 9)
            let fx = bx + CGFloat(sin(t * 0.3 + Double(k))) * 6, fy = by + CGFloat(sin(t * 0.45 + Double(k) * 2)) * 2
            let a = CGFloat(max(0, sin(t * 0.8 + Double(k) * 1.3))) * (night ? 1 : 0.6)
            p.px(fx - 0.3, fy - 0.3, 0.6, 0.6, 0xF2F08A, a); p.px(fx - 1.2, fy - 1.2, 2.4, 2.4, 0xE8F05A, 0.18 * a)
        }
    }

    /// The bird's role here: a pigeon, grey with a dark band, that sits on the overpass.
    static func pigeon(_ p: Pen, _ x: CGFloat, _ y: CGFloat, flying: Bool, up: Bool) {
        p.px(x, y + 0.8, 3, 1.6, 0x8A8E96); p.px(x + 2.6, y + 1.6, 1.2, 1.2, 0x6A6E78); p.px(x + 3.6, y + 2, 0.5, 0.3, 0x3A3A3A)
        p.px(x + 1, y + 1.2, 1.4, 0.4, 0x4A4E58); p.px(x - 0.8, y + 1, 1, 0.6, 0x6A6E78)
        if flying { p.px(x + 0.4, y + (up ? 2.4 : 0.2), 2.6, 0.7, 0xA8ACB4) } else { p.px(x + 1, y, 0.3, 0.8, 0xC86A5A); p.px(x + 2, y, 0.3, 0.8, 0xC86A5A) }
    }

    /// Weather: a little pollen and seed fluff drifting in the light.
    static func reclaimedFluff(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<12 {
            let u = (t * 0.02 + Double(i) * 0.149).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + CGFloat(i) * 83 + CGFloat(u) * 30 + CGFloat(sin(t * 0.7 + Double(i))) * 4, 4 + CGFloat(sin(u * 6 + Double(i))) * 2 + CGFloat(u) * 20, 0.5, 0.5, 0xF4F0E0, 0.6)
        }
    }
}
