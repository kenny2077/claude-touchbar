import CoreGraphics
import Foundation

// MARK: Reclaimed city, in big pixels (one texel = 1 pt) with selective outlines: an original city in spring, years
// after the people left, in the manner of the post-apocalyptic "nature takes the city back" genre. The sky follows the
// real hour (a misty dawn, a clear hazy day with shafts of sun between the ruins, a gold dusk, a starry night); vine-hung
// towers lean on one another; a small herd of giraffes wanders slowly through the ruins far off, browsing; fireflies
// drift over the grass at dusk and after dark. From the left: a pile of overgrown cars (the hiding spot), a half-fallen
// office tower, a brick safe house with a porch and a guitar by the steps (home), a workbench under a tarp with a vise
// and a pegboard of tools, an old mall with its glass front broken and a carousel inside (now and then its lights come
// softly on and it turns), a flooded stretch of street with a wooden pallet, a campfire by a fallen log, a tree grown
// up through the road, a fallen traffic light, and a little park with a bench and a big leafy tree, where now and then
// one of the giraffes comes close. No words anywhere.

/// Where things stand (stage points), and the timing of the acts (seconds into them).
enum Reclaimed {
    static let workX: CGFloat = 362, mallFrom: CGFloat = 392, mallTo: CGFloat = 522, carouselX: CGFloat = 470
    static let floodFrom: CGFloat = 545, floodTo: CGFloat = 635, restL: CGFloat = 557, restR: CGFloat = 623
    static let fireX: CGFloat = 700, logX: CGFloat = 682, crackTreeX: CGFloat = 740, lightX: CGFloat = 772
    static let benchX: CGFloat = 830, parkTreeX: CGFloat = 912, giraffeStop: CGFloat = 878, herd: [CGFloat] = [250, 540, 690]
    static let vise = 0.6, crank = 1.0, tape = 2.6, test = 3.9, workFor = 6.2
    static let sitTo = 0.6, shake = 0.9, wrap = 2.2, holdUp = 3.6, stow = 4.5, medFor = 5.6
    static let crouchTo = 0.5, pick = 1.9, throwAt = 2.8, land = 3.8, listenTo = 5.0, throwFor = 6.0
    static let carouselFor = 34.0
    /// How lit the carousel is (0 dark ... 1 lit and turning), carouselT seconds in.
    static func carouselLight(_ t: Double?) -> CGFloat {
        guard let t else { return 0 }
        return CGFloat(power2InOut(seg(t, 0, 3))) * (1 - CGFloat(power2InOut(seg(t, carouselFor - 4, carouselFor))))
    }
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
        herd(p, x0, t, light)
        mall(p, x0, w, t, light)
        lightShafts(p, x0, light, t)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        fallenTower(p, x0 + X[.tree]!, w, t)
        townhouse(p, x0 + X[.cottage]! - 32, w, t, night)
        workbench(p, x0 + Reclaimed.workX, w, t)
        flood(p, x0, w, t, light)
        rcCampfire(p, x0, w, t)
        crackTree(p, x0 + Reclaimed.crackTreeX, t)
        fallenLight(p, x0 + Reclaimed.lightX)
        park(p, x0, t)
        if let g = w.giraffeT { giraffe(p, x0, g, t) }
        if let b = w.throwT, b > Reclaimed.throwAt { bottleFlight(p, x0 + w.claudeX, b) }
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

    /// The hiding spot: a pile of overgrown cars: a faded sedan on flat tyres with a second car on its side tipped onto
    /// it, windows gone, rust and moss, grass and a sapling growing out of the heap. Claude crouches behind it.
    static func overgrownBus(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        put(p, pixelArt("rc.carpile2", 50, 10) { x, y in
            let yu = 9 - y, fx = Double(x)
            for wx in [9.0, 38] {                                                                                    // the lower car's wheels
                let ddx = fx + 0.5 - wx, ddy = Double(yu) - 2
                if ddx * ddx + ddy * ddy * 1.5 <= 8 { return abs(ddx) < 1 && abs(ddy) < 1 ? 0x5A5E60 : 0x1E2022 }
            }
            if yu >= 2 && yu <= 6 && x >= 1 && x <= 46 {                                                             // the lower car: a faded blue sedan
                if hash3(x, yu, 6) % 6 == 0 || yu == 2 && x % 3 == 0 { return Rz.rust }
                return yu == 6 ? 0x6A8AA0 : x < 4 ? 0x5A7A90 : 0x4E6A7E
            }
            if yu >= 7 && yu <= 9 && fx >= 12 && fx <= 34 { return x == 22 || yu == 9 ? 0x4E6A7E : 0x1E2426 }       // its cabin, glass gone
            return nil
        }, cx - 25 + dx)
        p.c.saveGState(); p.c.translateBy(x: cx + 2 + dx, y: p.groundY - 9.6); p.c.rotate(by: -0.16)               // the upper car, tipped onto it
        if let top = pixelArt("rc.topcar", 32, 9, { x, y in
            let yu = 8 - y, fx = Double(x)
            for wx in [6.5, 25.5] {                                                                                    // its wheels
                let ddx = fx + 0.5 - wx, ddy = Double(yu) - 1.6
                if ddx * ddx + ddy * ddy * 1.4 <= 5.5 { return abs(ddx) < 0.8 && abs(ddy) < 0.8 ? 0x5A5E60 : 0x1E2022 }
            }
            if yu >= 5 && yu <= 8 {                                                                                   // its cabin, windows gone
                let l = 8.0 + Double(yu - 5) * 1.2, rr = 23.0 - Double(yu - 5) * 1.0
                guard fx >= l && fx <= rr else { return nil }
                return yu == 8 || x == 15 || fx < l + 1 || fx > rr - 1 ? 0xA85A3A : 0x1E2426
            }
            guard yu >= 1 && yu <= 4 && x >= 0 && x <= 31 else { return nil }
            if hash3(x, yu, 7) % 5 == 0 || yu == 1 && x % 3 == 0 { return Rz.rust }
            return yu == 4 ? 0xC87A5A : x < 3 ? 0xB86A4A : 0xA85A3A
        }) { p.c.interpolationQuality = .none; p.c.translateBy(x: -16, y: 0); p.c.scaleBy(x: 1, y: -1); p.c.draw(top, in: CGRect(x: 0, y: 0, width: 32, height: 9)) }
        p.c.restoreGState()
        for k in 0..<12 { p.px(cx - 24 + CGFloat(k) * 4.2 + dx, 0, 0.6, 2 + CGFloat(k % 3), Rz.leafHi) }          // grass round it
        for k in 0..<5 { p.px(cx - 10 + CGFloat(k) * 5 + dx, 16 - CGFloat(k) * 0.75, 2.6, 0.9, k % 2 == 0 ? Rz.moss : Rz.leafHi) }   // moss on top
        put(p, pixelArt("rc.sapling", 12, 9) { x, y in                                                          // a sapling out of the heap
            let yu = 8 - y
            if abs(Double(x) - 5.5) < 0.7 && yu < 4 { return 0x5A4030 }
            if inEllipse(x, y, 5.5, 3, 5, 2.8) { return y < 2 ? Rz.leafHi : y > 3 ? Rz.leafLo : Rz.leaf }
            return nil
        }, cx + 6 + dx + CGFloat(sin(t * 0.7)) * 0.2, 14.5)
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

    /// The herd: three giraffes far off among the ruins, hazy with distance, drifting slowly to and fro along the
    /// treeline; now and then one lowers its neck to browse.
    private static func herd(_ p: Pen, _ x0: CGFloat, _ t: Double, _ light: Pirate.Light) {
        let haze: UInt32 = light == .night ? 0x2A3450 : light == .dusk ? 0xE0A070 : light == .dawn ? 0xD8D4C8 : 0xC8D8DC
        let body = rcMix(0xC89A5A, haze, light == .night ? 0.75 : 0.45), spot = rcMix(0x8A5A32, haze, light == .night ? 0.75 : 0.45)
        for (k, bx) in Reclaimed.herd.enumerated() {
            let ph = t * 0.006 + Double(k) * 2.1, x = x0 + bx + CGFloat(sin(ph)) * 34, dir: CGFloat = cos(ph) >= 0 ? 1 : -1
            let walking = abs(cos(ph)) > 0.25, s: CGFloat = k == 1 ? 0.62 : 0.5
            let browse = CGFloat(max(0, sin(t * 0.09 + Double(k) * 2.7) - 0.6) * 2.5)            // 0 ... 1, now and then
            let step = walking ? CGFloat(sin(t * 1.6 + Double(k))) : 0, y0: CGFloat = 1.5
            for (i, lx) in [-5.0, -3.0, 3.5, 5.5].enumerated() as EnumeratedSequence<[CGFloat]> {
                p.px(x + (lx + (i % 2 == 0 ? step : -step) * 0.8) * s * dir, y0, 0.8 * s * 1.4, 9 * s, body)
            }
            p.c.setFillColor(rgb(body)); p.c.fillEllipse(in: CGRect(x: x - 7 * s, y: p.groundY - y0 - 12.5 * s, width: 14 * s, height: 5 * s))
            p.c.setFillColor(rgb(spot)); for j in 0..<3 { p.c.fillEllipse(in: CGRect(x: x + (-4 + CGFloat(j) * 3) * s, y: p.groundY - y0 - 11.5 * s, width: 1.8 * s, height: 1.6 * s)) }
            let nx = x + 5 * s * dir, ny = y0 + 11 * s, hx = nx + (4 + browse * 3) * s * dir, hy = ny + (12 - browse * 9) * s
            for j in 0...8 { let u = CGFloat(j) / 8; p.px(nx + (hx - nx) * u - 0.8 * s, ny + (hy - ny) * u, 1.8 * s, 1.6 * s, body) }
            p.px(hx - (dir > 0 ? 0 : 3.4 * s), hy - 0.4 * s, 3.4 * s, 1.6 * s, body)                // the head
            p.px(hx + 0.4 * s * dir, hy + 1.2 * s, 0.5 * s, 1.4 * s, spot)                         // an ossicone
        }
    }

    /// An old mall behind the street: a long low concrete block with a blank sign band, its tall glass front broken
    /// into dark gaps, vines down its face; through the glass a carousel stands under its scalloped canopy. Now and then
    /// its lights come softly on and it turns for a while, horses rising and falling, then it slowly goes dark again.
    private static func mall(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double, _ light: Pirate.Light) {
        let R = Reclaimed.self, a = x0 + R.mallFrom, b = x0 + R.mallTo, lit = R.carouselLight(w.carouselT)
        p.px(a, 0, b - a, 22, 0x6A6A66); p.px(a, 21, b - a, 1, 0x8A8A84); p.px(a, 17, b - a, 4, 0x5A5A56)            // the block, its blank sign band
        p.px(a + 4, 0, b - a - 8, 16, 0x232C30); p.px(a + 4, 0, b - a - 8, 3, 0x2C3438)                                // the dim inside, its floor
        let cx = x0 + R.carouselX                                                                                     // the carousel
        let glow = 0.12 + 0.6 * lit
        p.px(a + 4, 0, b - a - 8, 16, 0x6A4A2A, 0.35 * lit); p.c.setFillColor(rgb(0xFFD88A).copy(alpha: 0.3 * lit)!); p.c.fillEllipse(in: CGRect(x: cx - 26, y: p.groundY - 16, width: 52, height: 15))
        p.px(cx - 0.6, 0, 1.2, 14, rcMix(0x5A5A60, 0xE8C870, lit * 0.6))                                              // the centre pole
        p.px(cx - 19, 12, 38, 2, rcMix(0x5A3A40, 0xC84A4A, lit * 0.7)); p.poly([(cx - 20, 14), (cx + 20, 14), (cx, 17)], rcMix(0x4A3A4A, 0xE8D8B8, lit * 0.6))   // the canopy
        for k in 0..<10 { p.c.setFillColor(rgb(rcMix(0x5A3A40, 0xE8D8B8, lit * 0.7))); p.c.fillEllipse(in: CGRect(x: cx - 19 + CGFloat(k) * 3.8, y: p.groundY - 12.2, width: 3.8, height: 2)) }   // scallops
        for k in 0..<10 { p.px(cx - 18 + CGFloat(k) * 3.8, 13, 0.7, 0.7, 0xFFE8A0, glow) }                           // its lights
        p.px(cx - 19, 0, 38, 1.4, rcMix(0x3A3A3E, 0x8A6A4A, lit * 0.5))                                                // the platform
        for k in 0..<5 {                                                                                              // horses going round
            let ang = Double(k) / 5 * 2 * .pi + (w.carouselT ?? 0) * 0.35 * Double(lit), depth = CGFloat(sin(ang))
            let hx = cx + CGFloat(cos(ang)) * 15, bob = CGFloat(sin(ang * 2 + (w.carouselT ?? 0) * 1.4)) * 1.2 * lit
            let col = rcMix(rcMix(0x6A6A70, 0xF0E4D0, lit), 0x141A1C, depth < 0 ? 0.45 : 0)
            p.px(hx - 0.2, 1.4, 0.4, 10.6, rcMix(0x5A5A60, 0xE8C870, lit * 0.5))
            p.px(hx - 2, 4.5 + bob, 4, 2, col); p.px(hx + 1.2, 6 + bob, 1.4, 1.8, col); p.px(hx - 1.6, 3 + bob, 0.6, 1.6, col); p.px(hx + 1, 3 + bob, 0.6, 1.6, col)
        }
        for k in 0..<7 {                                                                                              // the glass front: mullions, panes, gaps
            let mx = a + 4 + CGFloat(k) * ((b - a - 8) / 6)
            p.px(mx - 0.5, 0, 1, 16, 0x8A8A84)
            if k < 6 && hash3(k, 3, 3) % 3 != 0 { let py = 3 + CGFloat(hash3(k, 4, 3) % 6); p.px(mx + 0.5, py, (b - a - 8) / 6 - 1, 16 - py, 0xA8C8D0, 0.16); p.poly([(mx + 2, 15), (mx + 5, 15), (mx + 1.5, py + 2)], 0xE8F4F8, 0.18) }   // what is left of a pane, a glint
        }
        p.px(a + 4, 15.6, b - a - 8, 0.8, 0x8A8A84)
        for k in 0..<9 {                                                                                              // vines down the face
            let vx = a + 2 + CGFloat(hash3(k, 5, 5) % UInt32(R.mallTo - R.mallFrom - 4)), len = 4 + CGFloat(hash3(k, 6, 5) % 10)
            for s in 0..<Int(len) { p.px(vx, 22 - CGFloat(s), 0.7, 1, s % 3 == 0 ? Rz.leafHi : Rz.leaf) }
        }
        for k in 0..<12 { p.px(a + CGFloat(k) * 11, 22, 4 + CGFloat(hash3(k, 7, 7) % 4), 1 + CGFloat(hash3(k, 8, 7) % 2), k % 2 == 0 ? Rz.leaf : Rz.leafHi) }   // grass on the roof
    }

    /// The workbench under a lean-to tarp: a heavy wooden bench, a vise at one end, a pegboard of tools behind (a saw,
    /// a wrench, a hammer, pliers), a roll of tape, scissors and odd parts. While Claude works, a slingshot sits in the
    /// vise, its jaws closing as the handle turns.
    private static func workbench(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let R = Reclaimed.self
        p.poly([(x - 14, 19), (x + 14, 21), (x + 14, 20), (x - 14, 18)], 0x3A5A6A); p.poly([(x - 14, 18), (x + 14, 20), (x + 15, 16), (x - 15, 14.5)], 0x4A7A8A)   // the tarp
        p.px(x - 14, 0, 0.8, 18, Rz.wood); p.px(x + 13.5, 0, 0.8, 20, Rz.wood)
        p.px(x - 11, 9, 22, 8, 0x7A6A54); p.px(x - 11, 9, 22, 0.4, 0x5A4A3A)                                        // the pegboard
        for k in 0..<10 { for j in 0..<4 { p.px(x - 10 + CGFloat(k) * 2.2, 10 + CGFloat(j) * 2, 0.3, 0.3, 0x4A3A2A) } }
        p.poly([(x - 9, 15), (x - 3, 15), (x - 3, 13), (x - 9, 13.6)], 0xA8ACB0); p.px(x - 10, 13.4, 1.5, 2, Rz.wood)   // a saw
        p.px(x - 1, 11, 0.8, 5, 0x8A8A90); p.px(x - 1.6, 15.6, 2, 1, 0x8A8A90)                                       // a wrench
        p.px(x + 3, 11, 0.7, 5, Rz.wood); p.px(x + 2, 15.4, 2.6, 1.2, 0x5A5A60)                                       // a hammer
        p.px(x + 7, 12, 0.5, 3.6, 0xC83A2A); p.px(x + 8, 12, 0.5, 3.6, 0xC83A2A); p.px(x + 7.2, 15.4, 1.1, 1, 0x8A8A90)   // pliers
        p.px(x - 12, 6, 24, 1.4, Rz.woodHi); p.px(x - 12, 5.4, 24, 0.6, Rz.wood)                                     // the top
        p.px(x - 11, 0, 1.4, 5.4, Rz.wood); p.px(x + 9.6, 0, 1.4, 5.4, Rz.wood); p.px(x - 11, 2, 22, 0.8, Rz.wood)   // legs, a shelf
        p.px(x - 8, 2.8, 4, 1.2, 0x5A5A60); p.px(x + 2, 2.8, 3, 1.6, 0x8A6A3A)                                       // parts on the shelf
        p.c.setFillColor(rgb(0xB8B4A8)); p.c.fillEllipse(in: CGRect(x: x - 4, y: p.groundY - 9.4, width: 3, height: 2))   // a roll of tape
        p.c.setFillColor(rgb(0x6A6A60)); p.c.fillEllipse(in: CGRect(x: x - 3.2, y: p.groundY - 8.9, width: 1.4, height: 1))
        p.px(x + 1, 7.4, 2.4, 0.4, 0xA8ACB0); p.px(x + 1, 7.9, 2.4, 0.4, 0xA8ACB0); p.px(x + 3.2, 7.4, 1, 0.9, 0x2A2A2A)   // scissors
        let e = w.workT ?? -1, jaw: CGFloat = e > R.crank ? 1.6 * (1 - CGFloat(seg(e, R.crank, R.tape - 0.3))) : 1.6
        p.px(x - 11.5, 7.4, 3, 2, 0x4A4E5A); p.px(x - 11.5 + 3 + jaw, 7.4, 1.4, 2, 0x4A4E5A)                         // the vise
        let crank = e > R.crank && e < R.tape - 0.3 ? CGFloat(sin(e * 8)) : 0
        p.px(x - 13.4, 8 + crank * 0.6, 2, 0.5, 0x8A8E9A)
        if e > R.vise && e < R.test - 0.3 {                                                                            // the slingshot in the vise
            p.px(x - 8.4, 9.4, 0.8, 2.4, 0x6A4A2A); p.px(x - 9.6, 11.6, 0.7, 2, 0x6A4A2A); p.px(x - 7.2, 11.6, 0.7, 2, 0x6A4A2A)
            if e > R.tape { p.px(x - 8.5, 9.6, 1, 1.2, 0xC8C4B8) }                                                    // tape on its handle
        }
    }

    /// The campfire by a fallen log: a ring of stones, a few logs, soft low flames and a curl of smoke; embers after dark.
    private static func rcCampfire(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let R = Reclaimed.self, fx = x0 + R.fireX, lx = x0 + R.logX
        p.px(lx - 12, 0, 24, 3.2, 0x5A4030); p.px(lx - 12, 2.6, 24, 0.6, 0x7A5A40); p.px(lx + 11.4, 0, 1.2, 3.2, 0x8A6A4A)   // the log
        for k in 0..<4 { p.px(lx - 9 + CGFloat(k) * 6, 3.2, 1.6, 0.8, Rz.moss) }
        for k in 0..<7 { let a = Double(k) / 7 * .pi; p.px(fx - 4.8 * CGFloat(cos(a)) - 0.8, 0, 1.6, 1.2 + CGFloat(k % 2) * 0.3, k % 2 == 0 ? 0x7A7A74 : 0x5A5A56) }
        p.px(fx - 3, 0.6, 6, 0.9, 0x4A3222); p.px(fx - 2, 1.2, 4, 0.8, 0x5A3E28)
        let f1 = CGFloat(sin(t * 6.1)) * 0.4 + CGFloat(sin(t * 9.7)) * 0.3
        p.poly([(fx - 2.4, 1.6), (fx + 2.4, 1.6), (fx + 0.4, 5.2 + f1)], 0xE8742A); p.poly([(fx - 1.4, 1.6), (fx + 1.4, 1.6), (fx - 0.2, 3.8 - f1 * 0.5)], 0xFFD06A)
        p.c.setFillColor(rgb(0xF0A040).copy(alpha: 0.12)!); p.c.fillEllipse(in: CGRect(x: fx - 7, y: p.groundY - 6, width: 14, height: 6))
        for k in 0..<3 {
            let u = CGFloat((t * 0.18 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
            p.px(fx + CGFloat(sin(Double(u) * 4 + Double(k))) * 1.5, 6 + u * 14, 1.6 + u * 1.4, 1, 0xB8B4AC, 0.35 * (1 - u))
        }
    }

    /// A thrown bottle: a glint of green glass arcing away, spinning, and breaking into a few shards on the road.
    private static func bottleFlight(_ p: Pen, _ cx: CGFloat, _ b: Double) {
        let R = Reclaimed.self, dist: CGFloat = 64
        if b < R.land {
            let u = CGFloat(seg(b, R.throwAt, R.land)), bx = cx + 10 + dist * u, by = 14 + 10 * CGFloat(sin(Double(u) * .pi)) - 12 * u
            p.c.saveGState(); p.c.translateBy(x: bx, y: p.groundY - by); p.c.rotate(by: u * 14)
            p.c.setFillColor(rgb(0x4A8A5A)); p.c.fill(CGRect(x: -0.7, y: -1.4, width: 1.4, height: 2.8)); p.c.fill(CGRect(x: -0.35, y: -2.2, width: 0.7, height: 0.9))
            p.c.setFillColor(rgb(0xC8F0D0)); p.c.fill(CGRect(x: -0.4, y: -1, width: 0.3, height: 1.6))
            p.c.restoreGState()
            return
        }
        guard b < R.land + 1.4 else { return }
        let u = CGFloat(seg(b, R.land, R.land + 1.4)), lx = cx + 10 + dist
        for k in 0..<6 {                                                                                             // shards
            let vx = CGFloat(k - 3) * 1.6, vy = 2.5 + CGFloat(k % 3)
            let sx = lx + vx * min(u * 3, 1), sy = max(0, vy * CGFloat(sin(Double(min(u * 3, 1)) * .pi)))
            p.px(sx, sy, 0.6, 0.5, k % 2 == 0 ? 0x6AA87A : 0xC8F0D0, 1 - u * 0.6)
        }
        if u < 0.4 { p.c.setStrokeColor(rgb(0xE8E8D8).copy(alpha: 0.6 * (1 - u / 0.4))!); p.c.setLineWidth(0.3); p.c.strokeEllipse(in: CGRect(x: lx - 2 - u * 8, y: p.groundY - 2 - u * 3, width: 4 + u * 16, height: 2 + u * 4)) }
    }

    /// The critter here: a wild brown rabbit, ears up, a white tail; it hops after Claude and dozes in the grass.
    static func wildRabbit(_ p: Pen, _ x: CGFloat, dir d: CGFloat, moving: Bool, step: Bool, wag: CGFloat, sleeping: Bool) {
        let fur: UInt32 = 0x8A6A4A, furLo: UInt32 = 0x6A4E36
        let hop: CGFloat = moving && step ? 1.2 : 0
        p.px(x - 3.4, 0.4 + hop, 6.4, 3.4, fur); p.px(x - 3.4, 0.4 + hop, 6.4, 1, furLo)
        let tx = d < 0 ? x + 2.8 : x - 4.2
        p.px(tx, 2 + hop, 1.4, 1.4, 0xF0ECE4)                                                                         // the tail
        let hx = d < 0 ? x - 5.6 : x + 2.4
        p.px(hx, 2.4 + hop, 3.2, 2.6, fur); p.px(hx + (d < 0 ? 0.4 : 2), 3.8 + hop, 0.6, 0.6, sleeping ? furLo : 0x1A1410)
        if sleeping { p.px(hx + 0.4, 4.6 + hop, 3, 0.8, furLo); return }                                              // ears laid back
        p.px(hx + 0.6, 4.8 + hop, 0.8, 3 + wag * 0.2, fur); p.px(hx + 1.8, 4.8 + hop, 0.8, 2.6, furLo)                 // ears up
    }

    /// The bird's role here: a pigeon, grey with a dark band, that sits on the mall's roof.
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
