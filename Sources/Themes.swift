import CoreGraphics
import Foundation

// MARK: - The other worlds. Same places in the same spots as the riverside (World.fixedX), drawn their own way.
//
// Slots (stage points): hide 24...56, tall thing 253...287 (peek face at +12, 16), home 313...377 (door at
// +12...+22, windows at +30 and +44, peek face at +31, 7), water 602...698 with a walkway at World.deck,
// sleeping spot centred 795 (door at -11), warm spot centred 915 (+-24). Static parts stay dim (burn-in).

extension Scenery {
    static func fruitColor(_ theme: WorldTheme) -> UInt32 {
        switch theme {
        case .riverside, .village: return 0xC8463D
        case .moon: return 0xB8C0C8        // a ration pack
        case .ocean: return 0xE88FA6       // a shell
        case .pirate, .jungle: return 0x8A6A3A   // a coconut
        case .western: return 0xE8668C     // cactus fruit
        case .cyber: return 0x4FD8E8       // a can
        }
    }

    // MARK: Shared state overlays

    /// Lit windows, a face at the first window, chimney smoke or a sleeping "z".
    static func homeState(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double, windows: [CGFloat], wy: CGFloat = 6,
                          chimney: (CGFloat, CGFloat)) {
        if w.lit { for wx in windows { p.px(x + wx + 1, wy + 1, 8, 6, 0xF2C14E, 0.8) } }
        if w.inside == .cottage && w.peek { face(p, x + windows[0] + 1, wy + 1, w: 8, h: 5) }
        if w.inside == .cottage && (w.lit || w.asleep) {
            for i in 0..<3 {
                let u = (t * 0.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let sx = x + chimney.0 + CGFloat(u * 10), sy = chimney.1 + CGFloat(u * 3.5), a = CGFloat(1 - u) * 0.8
                if w.asleep { zee(p, sx, sy, a) } else { p.px(sx, sy, 4, 2, 0x8E8A86, a) }
            }
        }
    }

    static func zee(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ a: CGFloat) {
        p.px(x, y + 2, 3, 0.8, 0xC9C4BD, a); p.px(x + 1, y + 1, 1, 1, 0xC9C4BD, a); p.px(x, y, 3, 0.8, 0xC9C4BD, a)
    }

    /// The sleeping spot: a reading light, a face at the door, or "z"s.
    static func sleepState(_ p: Pen, _ door: CGFloat, _ w: WorldState, _ t: Double, top: CGFloat = 20, faceY: CGFloat = 3) {
        guard w.inside == .tent else { return }
        if w.reading {
            let f = 0.75 + 0.1 * CGFloat(sin(t * 7)) + 0.05 * CGFloat(sin(t * 17))
            p.px(door - 4, 0, 8, 6, 0xF2C14E, 0.35 * f); p.px(door - 2, 1, 4, 3, 0xF7D06B, 0.45 * f)
        } else if w.asleep {
            for i in 0..<3 {
                let u = (t * 0.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                zee(p, door + 4 + CGFloat(u * 8), top + 2 + CGFloat(u * 5), CGFloat(1 - u) * 0.8)
            }
        } else if w.peek { face(p, door - 4, faceY, w: 8, h: 4) }
    }

    /// A walkway across the water at the deck height Claude walks on (World.lift), with steps down at both ends.
    static func walkway(_ p: Pen, _ cx: CGFloat, deck: UInt32, post: UInt32, steps: UInt32) {
        let half = World.width[.river]! / 2, l = cx - half - 4, r = cx + half + 4, d = World.deck
        p.px(l, d - 1, r - l, 1, deck)
        for i in stride(from: l + 3, to: r, by: 5) { p.px(i, d - 1, 0.6, 1, post) }
        for px in [cx - half / 2, cx + half / 2] { p.px(px - 1, 0, 2.5, d - 1, post) }
        for (sx, dir) in [(l, -1), (r, 1)] as [(CGFloat, CGFloat)] {
            for k in 0..<4 { p.px(sx + dir * CGFloat(k) * 3 - (dir < 0 ? 3 : 0), d - 1 - CGFloat(k + 1), 3, 1, steps) }
        }
    }

    // MARK: Dispatch

    static func themedBack(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        switch w.theme {
        case .riverside: break
        case .moon: moon(p, x0, w, t)
        case .ocean: ocean(p, x0, w, t)
        case .pirate: pirate(p, x0, w, t)
        case .village: village(p, x0, w, t)
        case .western: western(p, x0, w, t)
        case .jungle: jungle(p, x0, w, t)
        case .cyber: cyber(p, x0, w, t)
        }
    }

    /// The hiding spot, drawn again in front of Claude when it hides there.
    static func themedHide(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .hedge)
        switch w.theme {
        case .riverside: break
        case .moon:                                                    // a heap of moon boulders
            p.px(cx - 16 + dx, 0, 18, 11, 0x6E7178); p.px(cx - 2 + dx, 0, 16, 15, 0x80848C); p.px(cx - 10 + dx, 9, 14, 9, 0x8C9098)
            p.px(cx - 6 + dx, 14, 4, 2, 0x5E6168); p.px(cx + 4 + dx, 6, 3, 2, 0x5E6168)
        case .ocean:                                                   // a coral clump
            for (bx, bh, col) in [(-14, 12, 0xD9704A), (-8, 18, 0xE88FA6), (-2, 14, 0xD9704A), (4, 20, 0xB86AA0), (10, 13, 0xE88FA6)] as [(CGFloat, CGFloat, UInt32)] {
                p.px(cx + bx + dx, 0, 4, bh, col); p.px(cx + bx - 2 + dx, bh - 4, 8, 2, col)
            }
        case .pirate:                                                  // a treasure chest
            p.px(cx - 14 + dx, 0, 28, 12, 0x7A4A22); p.px(cx - 14 + dx, 12, 28, 5, 0x8C5A2A); p.px(cx - 12 + dx, 17, 24, 2, 0x8C5A2A)
            for bx in [cx - 14, cx + 11] { p.px(bx + dx, 0, 3, 17, 0xC9A25A) }
            p.px(cx - 2 + dx, 9, 4, 5, 0xE8C25A)
        case .village:                                                 // a bamboo grove
            for i in 0..<6 {
                let bx = cx - 15 + CGFloat(i) * 6, h = CGFloat([20, 23, 18, 24, 19, 22][i])
                p.px(bx + dx, 0, 2.5, h, 0x5E8A3A)
                for j in stride(from: 4, to: Int(h), by: 5) { p.px(bx + dx, CGFloat(j), 2.5, 0.8, 0x4A6E2E) }
                p.px(bx + 2 + dx, h - 6, 5, 1.5, 0x6E9E46)
            }
        case .western:                                                 // hay bales
            p.px(cx - 15 + dx, 0, 18, 9, 0xC9A24A); p.px(cx - 2 + dx, 0, 17, 9, 0xB8913E); p.px(cx - 9 + dx, 9, 18, 9, 0xC9A24A)
            for bx in [cx - 10, cx + 5, cx - 3] { p.px(bx + dx, 0, 1, 18, 0x9A7A30) }
        case .jungle:                                                  // a giant fern
            for (a, l) in [(-60.0, 18.0), (-30, 22), (0, 24), (30, 22), (60, 18)] as [(Double, Double)] {
                for k in 0..<Int(l / 2) {
                    let r = CGFloat(k * 2), ang = (a - 90) * .pi / 180
                    p.px(cx + r * CGFloat(cos(ang)) * 0.8 + dx, r * CGFloat(-sin(ang)) * 0.9 - CGFloat(k * k) * 0.03, 3, 2, k % 2 == 0 ? 0x3F7A34 : 0x4E8E40)
                }
            }
        case .cyber:                                                   // stacked crates with a hazard stripe
            p.px(cx - 15 + dx, 0, 16, 12, 0x3A3F4A); p.px(cx + 1 + dx, 0, 14, 16, 0x2E333D); p.px(cx - 10 + dx, 12, 12, 8, 0x444A56)
            p.px(cx + 1 + dx, 13, 14, 1, 0xE8C23D, 0.6); p.px(cx - 15 + dx, 6, 16, 0.8, 0x4FD8E8, 0.5)
        }
    }

    // MARK: Moon outpost (space films: a ringed planet, three small wandering suns, a far-off black hole)

    private static func moon(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0x8A8E96, 0.4)
        // Sky: slow, dim, always moving.
        let px = x0 + 470 + CGFloat(sin(t / 120)) * 20
        p.c.setFillColor(rgb(0xB8946A).copy(alpha: 0.4)!)                // a ringed planet
        p.c.fillEllipse(in: CGRect(x: px - 4, y: p.groundY - 28, width: 8, height: 8))
        p.c.setStrokeColor(rgb(0xD9C8A8).copy(alpha: 0.35)!); p.c.setLineWidth(0.8)
        p.c.strokeEllipse(in: CGRect(x: px - 9, y: p.groundY - 25, width: 18, height: 3))
        for i in 0..<3 {                                                // three suns that never settle
            let a = t / 40 + Double(i) * 2.1
            p.px(x0 + 820 + CGFloat(cos(a) * 30 + sin(a * 1.7) * 12), 24 + CGFloat(sin(a * 1.3)) * 3, 2, 2, 0xF2D08A, 0.5)
        }
        let bh = x0 + 150                                               // a black hole: a dark eye in a turning ring
        for j in 0..<10 {
            let a = Double(j) / 10 * 2 * .pi + t * 0.4
            p.px(bh + CGFloat(cos(a)) * 7, 24 + CGFloat(sin(a)) * 2, 1.2, 1, 0xF2B86A, 0.35 + 0.25 * CGFloat(cos(a)))
        }
        p.px(bh - 2, 23, 4, 2, 0x000000)
        for i in 0..<12 { if Int(t * 1.5 + Double(i) * 3) % 5 != 0 { p.px(x0 + CGFloat(i) * 83 + 20, 18 + CGFloat((i * 7) % 10), 0.8, 0.8, 0xE8E8F0, 0.4) } }
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: an antenna mast with a dish and a blinking light.
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        p.px(tx + 14 + dx, 0, 1.2, 24, 0x9AA2AC); p.px(tx + 19 + dx, 0, 1.2, 24, 0x9AA2AC)
        for y in stride(from: 2, to: 24, by: 4) { p.px(tx + 14 + dx, CGFloat(y), 6, 0.8, 0x7D858F) }
        p.px(tx + 4 + dx, 16, 9, 2, 0xC9CED6); p.px(tx + 6 + dx, 18, 6, 2, 0xB8BEC6); p.px(tx + 12 + dx, 16.5, 2, 1, 0x7D858F)
        if Int(t * 1.2) % 2 == 0 { p.px(tx + 16 + dx, 24, 2, 2, 0xE8463D) }
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 14) }
        // Home: a landing pod / hab module.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 15, 0xC9CED6); p.px(hx + 8, 15, 48, 4, 0xB8BEC6); p.px(hx + 16, 19, 32, 3, 0xA7AFB8)
        p.px(hx + 4, 4, 56, 1, 0x8A929C); p.px(hx, 0, 4, 3, 0x6E747A); p.px(hx + 60, 0, 4, 3, 0x6E747A)
        p.px(hx + 44, 22, 1, 5, 0x9AA2AC); p.px(hx + 42, 26, 5, 1, 0x9AA2AC)
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x101418 : 0x5E6670); p.px(hx + 13 + hd, 11, 8, 1, 0x4FD8E8, 0.5)
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x3A4048); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (44, 26))
        // Water: an ice lake in a crater, a metal catwalk across.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 8, 0, half * 2 + 16, 1.5, 0x5E6168); p.px(rc - half, 0.5, half * 2, 2.5, 0x6A8AA8)
        for i in 0..<4 { p.px(rc - half + CGFloat(i) * 25 + CGFloat(t * 2).truncatingRemainder(dividingBy: 20), 2, 6, 0.6, 0xC9E0F0, 0.6) }
        walkway(p, rc, deck: 0x9AA2AC, post: 0x5E6670, steps: 0x7D858F)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2, 2 + CGFloat(r) * 28, 0.8, 0xE8F0F8, 0.8 * (1 - CGFloat(r))) }
        // Sleeping spot: a sleep capsule with a round glass door.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 24 + sd, 0, 48, 14, 0xB8BEC6); p.px(sc - 22 + sd, 14, 44, 3, 0xA7AFB8); p.px(sc - 24 + sd, 5, 48, 1, 0x7D858F)
        p.px(door - 7, 0, 14, 12, 0x1C2430); p.px(door - 6, 1, 12, 10, 0x2A3A4A, 0.9); p.px(door - 5, 8, 4, 1, 0x9FC8E8, 0.5)
        p.px(sc + 8 + sd, 9, 10, 1.5, Int(t) % 3 == 0 ? 0x8FD18F : 0x4E7A4E)
        sleepState(p, door, w, t, top: 17)
        // Warm spot: a heater coil with a glowing core.
        let fc = x0 + World.fixedX[.campfire]!, bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1
        p.px(fc - 8, 0, 16, 3, 0x6E747A); p.px(fc - 5, 3, 10, 14, 0x8A929C); p.px(fc - 6, 17, 12, 2, 0x6E747A)
        let glow = bright ? 1 : dimFlameAlpha
        for y in stride(from: 4.0, to: 16.0, by: 3.0) { p.px(fc - 4, CGFloat(y), 8, 1.2, 0xF2A33C, glow * (0.7 + 0.3 * CGFloat(abs(sin(t * 2 + y))))) }
        p.px(fc - 10, 0, 20, 1, 0xE8663D, bright ? 0.3 : 0.15)
    }

    // MARK: Under the sea (ocean adventure)

    private static func ocean(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0xC9B48A, 0.4)
        for i in 0..<5 {                                                // light shafts from above, drifting
            let lx = x0 + CGFloat(i) * 220 + CGFloat(sin(t / 9 + Double(i))) * 30
            p.poly([(lx, 30), (lx + 8, 30), (lx + 22, 8), (lx + 16, 8)], 0x6FB7E8, 0.06)
        }
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: kelp, swaying.
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        for (i, kx) in [6, 12, 18, 25].enumerated() {
            for k in 0..<12 {
                let sway = CGFloat(sin(t * 1.2 + Double(k) * 0.35 + Double(i))) * CGFloat(k) * 0.3
                p.px(tx + CGFloat(kx) + sway + dx, CGFloat(k) * 2, 2.2, 2.2, k % 3 == 0 ? 0x4E8A3A : 0x3F7A34)
                if k % 3 == 1 { p.px(tx + CGFloat(kx) + sway + 2 + dx, CGFloat(k) * 2, 2.5, 1.2, 0x5E9A45) }
            }
        }
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 14) }
        // Home: a sunken ship's hull, tilted, with portholes.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.poly([(hx, 4), (hx + 64, 0), (hx + 64, 18), (hx + 4, 22)], 0x5A3E2A)
        for y in stride(from: 4.0, to: 20.0, by: 4.0) { p.px(hx + 4, CGFloat(y), 58, 0.8, 0x4A3020) }
        p.px(hx + 30, 21, 2, 8, 0x4A3020); p.px(hx + 26, 26, 12, 1, 0x4A3020)          // broken mast
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x0A1018 : 0x3A281C)
        for wx in [hx + 30, hx + 44] { p.px(wx + 1, 6, 8, 8, 0x2B2622); p.px(wx + 2, 7, 6, 6, 0x1C3040) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (30, 26))
        // Water slot: a deep trench and a rock arch to stand on.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half, 0, half * 2, 3, 0x0E2236)
        walkway(p, rc, deck: 0x6E6A64, post: 0x4E4A44, steps: 0x5E5A54)
        if let r = w.reactions[.river], r < 1.2 {
            for j in 0..<3 { p.px(rc + 20 + CGFloat(j) * 3, 2 + CGFloat(r) * 14 + CGFloat(j) * 2, 1.5, 1.5, 0x9FD8F0, 0.7 * (1 - CGFloat(r / 1.2))) }
        }
        // Sleeping spot: a giant clam with a pearl.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 24 + sd, 0, 48, 6, 0xB89AC0); p.poly([(sc - 24 + sd, 6), (sc + 24 + sd, 6), (sc + 18 + sd, 18), (sc - 18 + sd, 18)], 0xC9A8D0)
        for k in 0..<6 { p.px(sc - 20 + CGFloat(k) * 8 + sd, 7, 1, 10, 0xA888B0) }
        p.px(door - 7, 0, 14, 6, 0x2A1E30)
        if !(w.inside == .tent) { p.px(door - 1.5, 1, 3, 3, 0xF4F1EA, 0.6 + 0.2 * CGFloat(sin(t))) }
        sleepState(p, door, w, t, top: 17)
        // Warm spot: a hot vent with rising bubbles.
        let fc = x0 + World.fixedX[.campfire]!, bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1
        p.poly([(fc - 12, 0), (fc + 12, 0), (fc + 4, 12), (fc - 4, 12)], 0x4A4440)
        p.px(fc - 3, 11, 6, 2, bright ? 0xF2A33C : 0x8A4A2A, bright ? 0.9 : 0.6)
        for j in 0..<(bright ? 6 : 3) {
            let u = (t * 0.4 + Double(j) / 6).truncatingRemainder(dividingBy: 1)
            p.px(fc - 2 + CGFloat(sin(t + Double(j))) * 3, 13 + CGFloat(u) * 16, 1.5, 1.5, 0xC9E8F8, 0.6 * (1 - CGFloat(u)))
        }
    }

    // MARK: Pirate island

    private static func pirate(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0xD9C08A, 0.4)
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: a palm tree with coconuts.
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        for k in 0..<10 { p.px(tx + 15 + CGFloat(k) * 0.4 + dx * CGFloat(k) / 10, CGFloat(k) * 2.2, 3.5, 2.4, k % 2 == 0 ? 0x7A5A3A : 0x8A6A44) }
        for (a, l) in [(-160.0, 14.0), (-130, 12), (-50, 12), (-20, 14), (-90, 9)] as [(Double, Double)] {
            for k in 0..<Int(l / 2) {
                let r = CGFloat(k * 2), ang = a * .pi / 180
                p.px(tx + 18 + r * CGFloat(cos(ang)) + dx, 22 + r * CGFloat(-sin(ang)) * 0.6 - CGFloat(k * k) * 0.12, 2.5, 1.6, 0x3F7A34)
            }
        }
        p.px(tx + 16 + dx, 19, 2.5, 2.5, 0x6A4A2A); p.px(tx + 19 + dx, 19.5, 2.5, 2.5, 0x5A3E2A)
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a beach hut on stilts with a straw roof and a flag.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        for sx in [hx + 6, hx + 56] { p.px(sx, 0, 2, 4, 0x6A4A2A) }
        p.px(hx + 4, 3, 56, 13, 0x9A7A4A); for bx in stride(from: 6.0, to: 60.0, by: 5.0) { p.px(hx + CGFloat(bx), 3, 0.8, 13, 0x7A5A3A) }
        p.poly([(hx - 2, 16), (hx + 66, 16), (hx + 46, 25), (hx + 18, 25)], 0xC9A24A)
        for k in 0..<8 { p.px(hx + CGFloat(k) * 8.5, 15, 1, 2, 0xA8862E) }
        p.px(hx + 50, 25, 1, 5, 0x5A3E2A); p.px(hx + 51, 27, 5, 2.5, 0x1E1E1E); p.px(hx + 53, 28, 1.2, 1, 0xF4F1EA)
        p.px(hx + 12 + hd, 3, 10, 11, w.doorOpen ? 0x1A1210 : 0x6A4A2A)
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x4A3020); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (44, 25))
        // Water: the sea with a wooden pier.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 8, 0, half * 2 + 16, 3, 0x1E5A7A)
        for i in 0..<6 { p.px(rc - half + (CGFloat(i) * 19 + CGFloat(t * 8)).truncatingRemainder(dividingBy: half * 2), 2.2, 5, 0.8, 0xBFE0EA, 0.7) }
        walkway(p, rc, deck: 0x8A6A4A, post: 0x5A4030, steps: 0x7A5A3C)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 0.8, 0xE8F4F8, 0.8 * (1 - CGFloat(r))) }
        // Sleeping spot: a hammock between two posts, a lantern on one.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 22, 0, 2, 16, 0x6A4A2A); p.px(sc + 20, 0, 2, 16, 0x6A4A2A)
        for k in 0..<21 { let u = CGFloat(k) / 20; p.px(sc - 20 + u * 40 + sd, 13 - 7 * 4 * u * (1 - u), 2.2, 2.2, k % 4 < 2 ? 0xC8302A : 0xE8D8B0) }
        p.px(sc + 22, 13, 2, 3, w.reading || Int(t) % 6 < 3 ? 0xF2C14E : 0x8A7A4A, 0.8)
        sleepState(p, sc - 4, w, t, top: 12, faceY: 7)   // Claude lies in the hammock
        // Warm spot: a beach campfire.
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
    }

    // MARK: Tea village (hand-drawn countryside): seasons apply

    private static func village(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0x8C9A6A, 0.35)
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: a blossom / maple tree by season.
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        p.px(tx + 15, 0, 4, 12, 0x4A3226); p.px(tx + 12, 10, 4, 2, 0x4A3226); p.px(tx + 18, 11, 5, 2, 0x4A3226)
        let leaf: [UInt32]
        switch w.season {
        case .spring: leaf = [0xF2B8C8, 0xE8A0B8, 0xF7CCD8]
        case .summer: leaf = [0x3C7038, 0x45803F, 0x4E8E46]
        case .autumn: leaf = [0xC8463D, 0xD9622E, 0xB8302A]
        case .winter: leaf = []
        }
        if leaf.isEmpty { p.px(tx + 6 + dx, 12, 22, 1.5, 0x4A3226); p.px(tx + 6 + dx, 13.5, 22, 1, snow, snowA) }
        else {
            for (i, b) in [(2, 11, 14, 6), (14, 13, 18, 7), (6, 17, 22, 6), (12, 22, 12, 4)].enumerated() {
                p.px(tx + CGFloat(b.0) + dx, CGFloat(b.1), CGFloat(b.2), CGFloat(b.3), leaf[i % 3])
            }
        }
        if w.season == .spring { drift(p, tx + 10, t, 0xF2B8C8) }
        if w.season == .autumn { drift(p, tx + 8, t, 0xD9622E) }
        if w.season == .spring, let n = w.nest { nest(p, tx, n, t) }
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a tea house with a curved tiled roof and paper windows.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 15, 0x6A4A32); p.px(hx + 4, 0, 56, 1.5, 0x4A3226)
        p.poly([(hx - 4, 17), (hx + 68, 17), (hx + 56, 23), (hx + 8, 23)], 0x3A3A44)
        p.px(hx - 5, 17, 4, 1.5, 0x3A3A44); p.px(hx + 65, 17, 4, 1.5, 0x3A3A44); p.px(hx - 6, 18, 2, 1.5, 0x3A3A44); p.px(hx + 68, 18, 2, 1.5, 0x3A3A44)
        p.px(hx + 12, 23, 40, 2, 0x2E2E38); p.px(hx + 4, 15, 56, 2, 0x4A3226)
        if w.season == .winter { p.px(hx + 10, 22.5, 44, 1, snow, snowA); p.px(hx + 14, 25, 36, 1, snow, snowA) }
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x1A1210 : 0xE8DCC0); p.px(hx + 16.5 + hd, 0, 1, 13, 0x6A4A32)
        for wx in [hx + 30, hx + 44] {
            p.px(wx, 6, 10, 8, 0x4A3226); p.px(wx + 1, 7, 8, 6, 0xD8CCB0, 0.85)
            p.px(wx + 4.5, 7, 1, 6, 0x4A3226); p.px(wx + 1, 9.5, 8, 0.8, 0x4A3226)
        }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (50, 25))
        // Water: a koi pond with a flat stone bridge.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 4, 0, half * 2 + 8, 3, 0x24476A); p.px(rc - half, 0.5, half * 2, 2.5, 0x2E5A84)
        for i in 0..<3 {
            let kx = rc - half + 10 + (CGFloat(i) * 31 + CGFloat(t * (4 + Double(i)))).truncatingRemainder(dividingBy: half * 2 - 20)
            p.px(kx, 1, 4, 1.5, i == 1 ? 0xF4F1EA : 0xE8663D); p.px(kx + (i == 1 ? 3 : 1), 1, 1.5, 1.5, 0xE8663D)
        }
        walkway(p, rc, deck: 0x9A9690, post: 0x6E6A64, steps: 0x8A8680)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 0.8, 0x9CC6E8, 0.8 * (1 - CGFloat(r))) }
        // Sleeping spot: a small roofed pavilion.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 22, 0, 44, 3, 0x6A4A32)
        for px in [sc - 21, sc - 1, sc + 19] { p.px(px, 3, 2, 12, 0x8C2A22) }
        p.poly([(sc - 28 + sd, 15), (sc + 28 + sd, 15), (sc + 16 + sd, 21), (sc - 16 + sd, 21)], 0x3A3A44)
        p.px(sc - 2 + sd, 21, 4, 3, 0x3A3A44)
        if w.season == .winter { p.px(sc - 14 + sd, 20.5, 28, 1, snow, snowA) }
        p.px(door - 6, 3, 12, 10, 0x2A2420, 0.6)
        sleepState(p, door, w, t, top: 18)
        // Warm spot: a clay brazier with a kettle and steam.
        let fc = x0 + World.fixedX[.campfire]!, bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1
        p.px(fc - 9, 0, 18, 9, 0x8A5A3A); p.px(fc - 10, 9, 20, 2, 0x6A4228)
        p.px(fc - 6, 3, 12, 4, 0xF2A33C, bright ? 0.9 : dimFlameAlpha)
        p.px(fc - 5, 11, 10, 6, 0x3A3A3A); p.px(fc + 5, 13, 4, 1.5, 0x3A3A3A); p.px(fc - 2, 17, 4, 1, 0x3A3A3A)
        for j in 0..<3 {
            let u = (t * 0.5 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(fc + 8 + CGFloat(u * 6), 15 + CGFloat(u * 10), 2, 1.5, 0xC9C4BD, 0.6 * (1 - CGFloat(u)))
        }
    }

    // MARK: Wild west

    private static func western(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0xC9945A, 0.4)
        for (mx, mw, mh) in [(120.0, 44.0, 7.0), (950, 40, 6)] as [(CGFloat, CGFloat, CGFloat)] {   // far mesas, faint
            p.poly([(x0 + mx, 0), (x0 + mx + mw, 0), (x0 + mx + mw - 6, mh), (x0 + mx + 6, mh)], 0x6A3A22, 0.16)
        }
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: a saguaro cactus.
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        p.px(tx + 14 + dx, 0, 6, 25, 0x4E7A3A); p.px(tx + 15 + dx, 0, 1, 25, 0x5E8A45)
        p.px(tx + 6 + dx, 8, 8, 3, 0x4E7A3A); p.px(tx + 6 + dx, 8, 3, 10, 0x4E7A3A)
        p.px(tx + 20 + dx, 12, 8, 3, 0x4E7A3A); p.px(tx + 25 + dx, 12, 3, 9, 0x4E7A3A)
        p.px(tx + 16 + dx, 25, 2, 1.5, 0xE8668C)
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a timber cabin with a tall flat front.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 18, 0x8A5A32); p.px(hx + 10, 18, 44, 7, 0x8A5A32); p.px(hx + 10, 24, 44, 1.5, 0x6A4228)
        for y in stride(from: 3.0, to: 18.0, by: 3.0) { p.px(hx + 4, CGFloat(y), 56, 0.6, 0x6A4228) }
        p.px(hx + 2, 15, 60, 1.5, 0x6A4228); for sx in [hx + 3, hx + 60] { p.px(sx, 0, 1.5, 15, 0x6A4228) }
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x1A1210 : 0x5A3A20); p.px(hx + 16.5 + hd, 4, 1, 8, 0x3A2414)
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x4A3020); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (46, 25))
        // Water: a creek with a plank boardwalk.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 4, 0, half * 2 + 8, 2.5, 0x2E5A84); p.px(rc - half - 8, 0, 4, 1.5, 0xA8784A); p.px(rc + half + 4, 0, 4, 1.5, 0xA8784A)
        walkway(p, rc, deck: 0x9A6A3A, post: 0x5A3A20, steps: 0x7A5230)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2, 2 + CGFloat(r) * 28, 0.8, 0x9CC6E8, 0.8 * (1 - CGFloat(r))) }
        // Sleeping spot: a covered wagon.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 22 + sd, 4, 44, 5, 0x7A5230)
        p.poly([(sc - 22 + sd, 9), (sc + 22 + sd, 9), (sc + 20 + sd, 20), (sc - 20 + sd, 20)], 0xE8DCC0)
        for k in 0..<4 { p.px(sc - 15 + CGFloat(k) * 10 + sd, 9, 1, 11, 0xC9BCA0) }
        for wx in [sc - 14, sc + 14] { p.px(wx - 4, 0, 8, 8, 0x3A2414); p.px(wx - 3, 1, 6, 6, 0x7A5230); p.px(wx - 0.5, 3.5, 1, 1, 0x3A2414) }
        p.px(door - 6, 9, 12, 9, 0x2A2420)
        sleepState(p, door, w, t, top: 18)
        // Warm spot: a campfire with a coffee pot on a tripod.
        let fc = x0 + World.fixedX[.campfire]!
        campfire(p, fc, w, t)
        p.px(fc - 10, 0, 1, 24, 0x4A3020); p.px(fc + 9, 0, 1, 24, 0x4A3020); p.px(fc - 10, 23, 20, 1, 0x4A3020)
        p.px(fc - 3, 19, 6, 4, 0x5A6670); p.px(fc + 3, 20.5, 2, 1, 0x5A6670)
    }

    // MARK: Dino jungle

    private static func jungle(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0x5A7A3A, 0.4)
        let vx = x0 + 480                                               // a far volcano with a slow puff
        p.poly([(vx - 30, 0), (vx + 30, 0), (vx + 6, 16), (vx - 6, 16)], 0x4A3A30, 0.3)
        let u = (t / 8).truncatingRemainder(dividingBy: 1)
        p.px(vx - 4 + CGFloat(u * 8), 17 + CGFloat(u * 10), 6 + CGFloat(u * 6), 3, 0x8E8A86, 0.3 * (1 - CGFloat(u)))
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: a cycad with fruit.
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        for k in 0..<7 { p.px(tx + 14 + dx, CGFloat(k) * 2.6, 6, 2.6, k % 2 == 0 ? 0x6A5A3A : 0x5A4A30) }
        for (a, l) in [(-170.0, 16.0), (-140, 14), (-110, 12), (-70, 12), (-40, 14), (-10, 16)] as [(Double, Double)] {
            for k in 0..<Int(l / 2) {
                let r = CGFloat(k * 2), ang = a * .pi / 180
                p.px(tx + 17 + r * CGFloat(cos(ang)) + dx, 18 + r * CGFloat(-sin(ang)) * 0.7 - CGFloat(k * k) * 0.1, 2.5, 1.8, k % 2 == 0 ? 0x2F6A2E : 0x3F7A34)
            }
        }
        p.px(tx + 15 + dx, 16, 3, 3, 0x8A6A3A); p.px(tx + 18 + dx, 15, 3, 3, 0x7A5A30)
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a hollow tree stump house.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 20, 0x6A4A2A); p.px(hx + 2, 0, 60, 4, 0x5A3E22); p.px(hx + 6, 20, 52, 2, 0x7A5A34)
        for bx in stride(from: 8.0, to: 60.0, by: 7.0) { p.px(hx + CGFloat(bx), 2, 0.8, 18, 0x5A3E22) }
        p.px(hx + 10, 22, 44, 3, 0x3F7A34); p.px(hx + 18, 25, 26, 2, 0x4E8E40)            // moss on top
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x1A1210 : 0x2A1E14)
        for wx in [hx + 30, hx + 44] { p.px(wx + 1, 6, 8, 8, 0x2A1E14) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (30, 27))
        // Water: a swamp with a log bridge.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 4, 0, half * 2 + 8, 3, 0x2E4A2A); p.px(rc - half, 0.5, half * 2, 2.5, 0x3A5A30)
        for i in 0..<4 { p.px(rc - half + 8 + CGFloat(i) * 24, 2.4, 4, 1, 0x5E8A3A) }       // lily pads
        walkway(p, rc, deck: 0x7A5A3A, post: 0x5A4228, steps: 0x6A4A30)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 0.8, 0x8AB88A, 0.8 * (1 - CGFloat(r))) }
        // Sleeping spot: a giant cracked egg shell.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 20 + sd, 0, 40, 14, 0xE8E0C8); p.px(sc - 16 + sd, 14, 32, 4, 0xE8E0C8); p.px(sc - 10 + sd, 18, 20, 2, 0xE8E0C8)
        for k in 0..<6 { p.px(sc - 18 + CGFloat(k) * 7 + sd, 18 - CGFloat(k % 2) * 3, 3, 2, 0xD8D0B0) }
        p.px(sc + 6 + sd, 4, 3, 2, 0x8FB87A); p.px(sc + 12 + sd, 9, 2, 2, 0x8FB87A)
        p.px(door - 6, 0, 12, 11, 0x2A2420)
        sleepState(p, door, w, t, top: 18)
        // Warm spot: a campfire ringed with big leaves.
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
    }

    // MARK: Neon city (cyberpunk night)

    private static func cyber(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0x4FD8E8, 0.25)
        for i in 0..<14 {                                               // far towers with a few blinking windows
            let bx = x0 + CGFloat(i) * 74 + 10, bh = CGFloat(14 + (i * 7) % 12)
            p.px(bx, 0, 22, bh, 0x1A1E2E, 0.6)
            for j in 0..<3 where Int(t * 0.5 + Double(i * 3 + j)) % 4 != 0 { p.px(bx + 4 + CGFloat(j) * 6, bh - 4 - CGFloat((i + j) % 3) * 3, 1.5, 1.5, 0xE8C23D, 0.3) }
        }
        if w.inside != .hedge { themedHide(p, x0 + World.fixedX[.hedge]!, w, t) }
        // Tall: a neon sign tower (shapes only, cycling colours).
        let tx = x0 + World.fixedX[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        p.px(tx + 16 + dx, 0, 2, 12, 0x5A5E6A)
        let cols: [UInt32] = [0xE84FA8, 0x4FD8E8, 0xE8C23D]
        let c0 = cols[Int(t * 0.7) % 3], c1 = cols[(Int(t * 0.7) + 1) % 3]
        p.px(tx + 4 + dx, 12, 26, 12, 0x15161E); p.px(tx + 4 + dx, 12, 26, 1, c0, 0.8); p.px(tx + 4 + dx, 23, 26, 1, c0, 0.8)
        p.px(tx + 4 + dx, 12, 1, 12, c0, 0.8); p.px(tx + 29 + dx, 12, 1, 12, c0, 0.8)
        p.px(tx + 9 + dx, 16, 6, 4, c1, 0.7); p.px(tx + 18 + dx, 15, 2, 6, c0, 0.7); p.px(tx + 22 + dx, 17, 4, 2, c1, 0.7)
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a noodle-stand kiosk with a shutter and a neon trim.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 18, 0x2A2E3A); p.px(hx + 2, 18, 60, 3, 0x3A3F4A); p.px(hx + 2, 21, 60, 0.8, 0xE84FA8, 0.7)
        p.poly([(hx, 16), (hx + 64, 16), (hx + 60, 12), (hx + 4, 12)], 0x8C2A3A)
        for k in 0..<8 { p.px(hx + 4 + CGFloat(k) * 7.5, 12, 3.5, 4, 0xC8C0B0, 0.6) }
        p.px(hx + 12 + hd, 0, 10, 12, w.doorOpen ? 0x0A0C12 : 0x4A505E)
        for y in stride(from: 1.0, to: 12.0, by: 1.5) { p.px(hx + 12 + hd, CGFloat(y), 10, 0.4, 0x2A2E3A) }
        for wx in [hx + 30, hx + 44] { p.px(wx, 4, 10, 7, 0x15161E); p.px(wx + 1, 5, 8, 5, 0x2A3A5A) }
        homeState(p, hx, w, t, windows: [30, 44], wy: 4, chimney: (50, 22))
        // Water: a canal with a metal grate bridge and neon reflections.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 4, 0, half * 2 + 8, 3, 0x0E1424)
        for i in 0..<5 { p.px(rc - half + CGFloat(i) * 20 + CGFloat(sin(t * 2 + Double(i))) * 3, 1.2, 6, 0.6, [0xE84FA8, 0x4FD8E8][i % 2], 0.4) }
        walkway(p, rc, deck: 0x5A5E6A, post: 0x3A3F4A, steps: 0x4A505E)
        // Sleeping spot: a capsule pod with a glowing hatch.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 24 + sd, 0, 48, 16, 0x3A3F4A); p.px(sc - 22 + sd, 16, 44, 2, 0x4A505E)
        p.px(door - 7, 1, 14, 12, 0x15161E); p.px(door - 7, 13, 14, 0.8, 0x4FD8E8, 0.6)
        p.px(sc + 6 + sd, 6, 12, 1, 0xE84FA8, Int(t * 2) % 2 == 0 ? 0.7 : 0.3)
        sleepState(p, door, w, t, top: 17)
        // Warm spot: a fire in an old barrel.
        let fc = x0 + World.fixedX[.campfire]!, bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1
        p.px(fc - 7, 0, 14, 13, 0x4A3A30); p.px(fc - 8, 3, 16, 1.5, 0x5E4A3A); p.px(fc - 8, 9, 16, 1.5, 0x5E4A3A)
        let a: CGFloat = bright ? 1 : dimFlameAlpha
        for k in 0..<4 {
            let h = 4 + CGFloat(abs(sin(t * 3 + Double(k)))) * 4
            p.px(fc - 6 + CGFloat(k) * 3, 13, 3, h, k % 2 == 0 ? 0xD9532B : 0xF2A33C, a)
        }
    }

    // MARK: Weather for worlds without seasons

    static func themedWeather(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        switch w.theme {
        case .ocean:                                                    // bubbles rising all over
            for i in 0..<10 {
                let u = (t * 0.12 + Double(i) * 0.173).truncatingRemainder(dividingBy: 1)
                p.px(b.minX + CGFloat(i) * 97 + 30 + CGFloat(sin(t + Double(i))) * 3, 29 * CGFloat(u), 1.2, 1.2, 0xBFE0F0, 0.4)
            }
        case .cyber:                                                    // a fine rain
            for i in 0..<26 {
                let u = (t * 0.9 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
                p.px(b.minX + (CGFloat(i) * 38.7 + CGFloat(u) * 6).truncatingRemainder(dividingBy: b.width), 29 * CGFloat(1 - u), 0.5, 2.5, 0x8AA8C8, 0.35)
            }
        case .moon:                                                     // drifting dust
            for i in 0..<6 {
                let u = (t * 0.03 + Double(i) * 0.31).truncatingRemainder(dividingBy: 1)
                p.px(b.minX + b.width * CGFloat(u), 3 + CGFloat(i % 3) * 2, 1, 1, 0xC9CED6, 0.3)
            }
        default: break
        }
    }

    // MARK: Critters, flyers and balls per world

    /// The cat's role in each world: a rover, a crab, a dog, a little dinosaur or a robot cat.
    static func themedCritter(_ p: Pen, _ x: CGFloat, _ cat: Cat, _ theme: WorldTheme, _ t: Double, doorX: CGFloat) {
        let moving = cat.phase != .sleep && cat.phase != .inTent, step = Int(t * 8) % 2 == 0
        let wag = cat.wag.map { $0 < 1.2 ? CGFloat(sin($0 * 14)) * 1.5 : 0 } ?? 0
        if cat.phase == .inTent { p.px(doorX + 4, 0.5, 3, 1.5 + max(0, wag), 0x8A8278); return }
        switch theme {
        case .moon:                                                     // a little rover
            p.px(x - 5, 2, 10, 4, 0xC9CED6); p.px(x - 3, 6, 6, 2, 0x9AA2AC)
            for wx in [x - 5, x + 2] { p.px(wx, 0, 3, 2.5, 0x4A505E) }
            p.px(x + 1, 8, 0.8, 3 + wag, 0x9AA2AC); p.px(x + 0.5, 11 + wag, 2, 1, moving || Int(t * 2) % 2 == 0 ? 0x4FD8E8 : 0x2A5A60)
        case .ocean, .pirate:                                           // a crab
            let c: UInt32 = theme == .ocean ? 0xE8663D : 0xD8503A
            p.px(x - 4, 1.5, 8, 3.5, c)
            for (i, lx) in [x - 5, x - 3.5, x + 2.5, x + 4].enumerated() { p.px(lx, (moving && (i % 2 == 0) == step) ? 0.5 : 0, 1, 2, c) }
            p.px(x - 7, 3.5 + max(0, wag), 2.5, 2, c); p.px(x + 4.5, 3.5 + max(0, -wag), 2.5, 2, c)
            p.px(x - 1.5, 5, 0.8, 1.5, c); p.px(x + 0.7, 5, 0.8, 1.5, c); p.px(x - 1.6, 6.3, 1, 1, 0x1A1410); p.px(x + 0.6, 6.3, 1, 1, 0x1A1410)
        case .western:                                                  // a dog
            let d: CGFloat = moving ? cat.dir : 1
            p.px(x - 5, 2.5, 10, 3.5, 0xA8784A)
            if moving { for (i, lx) in [x - 4, x - 1.5, x + 1.5, x + 4].enumerated() { p.px(lx - 0.5, (i % 2 == 0) == step ? 0.6 : 0, 1.2, 2.5, 0xA8784A) } }
            else { p.px(x - 5, 0, 10, 2.5, 0xA8784A) }
            let hx = d < 0 ? x - 8 : x + 4
            p.px(hx, 4, 4.5, 4, 0xA8784A); p.px(hx + (d < 0 ? -1 : 3.5), 4.5, 1.5, 1.5, 0x3A2414)
            p.px(hx + (d < 0 ? 3 : 0), 6.5, 1.5, 2.5, 0x6A4A2A)
            p.px(d < 0 ? x + 5 : x - 7, 5 + wag, 2, 1, 0xA8784A)
        case .jungle:                                                   // a baby dinosaur
            let d: CGFloat = moving ? cat.dir : 1
            p.px(x - 5, 2, 9, 4.5, 0x6AAA4A); p.px(x - 3, 6.5, 6, 1, 0x8FD18F)
            for (i, lx) in [x - 3, x + 1.5].enumerated() { p.px(lx, moving && (i % 2 == 0) == step ? 0.6 : 0, 2, 2.5, 0x5A9A3A) }
            let hx = d < 0 ? x - 9 : x + 4
            p.px(hx, 5, 5, 4, 0x6AAA4A); p.px(hx + (d < 0 ? 1 : 3), 7, 1, 1, 0x1A1410)
            p.px(d < 0 ? x + 4 : x - 9, 2.5 + wag, 5, 2, 0x5A9A3A)
        case .cyber:                                                    // a robot cat
            let d: CGFloat = moving ? cat.dir : 1
            p.px(x - 5, 2.5, 10, 3.5, 0x8A929C)
            for (i, lx) in [x - 4, x - 1.5, x + 1.5, x + 4].enumerated() { p.px(lx - 0.5, moving && (i % 2 == 0) == step ? 0.6 : 0, 1.2, 2.5, 0x6E747A) }
            let hx = d < 0 ? x - 8 : x + 4
            p.px(hx, 5, 4, 3.5, 0x8A929C); p.px(hx + 0.5, 8.5, 1, 1, 0x8A929C); p.px(hx + 2.5, 8.5, 1, 1, 0x8A929C)
            p.px(hx + 0.5, 6.5, 3, 0.8, moving ? 0x4FD8E8 : 0x2A5A60)
            p.px(d < 0 ? x + 5 : x - 6, 6 + max(0, wag), 1, 4, 0x6E747A)
        case .riverside, .village:                                      // a cat (the village keeps one)
            let fur: UInt32 = 0x8A8278
            if moving {
                p.px(x - 5, 3, 10, 3.5, fur)
                for (i, lx) in [x - 4, x - 1.5, x + 1.5, x + 4].enumerated() { p.px(lx - 0.5, (i % 2 == 0) == step ? 0.6 : 0, 1.2, 3, fur) }
                let hx = cat.dir < 0 ? x - 8 : x + 4
                p.px(hx, 5, 4, 3.5, fur); p.px(hx + 0.5, 8.5, 1, 1, fur); p.px(hx + 2.5, 8.5, 1, 1, fur)
            } else {
                p.px(x - 6, 0, 12, 4, fur); p.px(x + 4, 0, 4, 4, fur); p.px(x + 4.5, 4, 1, 1, fur); p.px(x + 6.5, 4, 1, 1, fur)
                p.px(x - 9, 0.5 + max(0, wag), 4, 1.2, fur)
            }
        }
    }

    /// The bird's role: a little drone, a fish, a parrot, a swallow, a hawk, a pterosaur or a neon drone.
    static func themedFlyer(_ p: Pen, _ treeX: CGFloat, _ w: WorldState, _ t: Double) {
        guard let b = w.bird else { return }
        let perch = (treeX + 31, CGFloat(19))
        var bx = perch.0, by = perch.1
        switch b.phase {
        case .flyIn: let k = CGFloat(power2Out(b.k)); bx = perch.0 - 120 * (1 - k); by = perch.1 + 9 * (1 - k) * (1 - k)
        case .perched: break
        case .flyAway: let k = CGFloat(b.k * b.k); bx = perch.0 + 90 * k; by = perch.1 + 14 * k
        }
        let up = b.phase != .perched && Int(t * 12) % 2 == 0
        switch w.theme {
        case .moon, .cyber:                                             // a drone with a blinking light
            p.px(bx - 1, by + 1, 5, 2, 0x8A929C); p.px(bx - 3, by + 3, 9, 0.6, 0x5E6670)
            p.px(bx - 3, by + 3.6, 2, 0.5, 0xC9CED6, up ? 1 : 0.4); p.px(bx + 4, by + 3.6, 2, 0.5, 0xC9CED6, up ? 0.4 : 1)
            p.px(bx + 1, by + 0.4, 1, 0.8, Int(t * 3) % 2 == 0 ? (w.theme == .cyber ? 0xE84FA8 : 0xE8463D) : 0x3A3A3A)
        case .ocean:                                                    // a small bright fish
            let wig = CGFloat(sin(t * 8)) * 0.5
            p.px(bx, by + 1, 4, 2, 0xF2C14E); p.px(bx - 1.5, by + 0.6 + wig, 1.5, 2.8, 0xE8A23D); p.px(bx + 3, by + 1.8, 0.7, 0.7, 0x1A1410)
        case .pirate:                                                   // a parrot
            p.px(bx, by, 3, 3.5, 0xD8302A); p.px(bx + 2.5, by + 2.5, 2, 2, 0xD8302A); p.px(bx + 4.5, by + 3, 1, 1, 0xE8C23D)
            p.px(bx + 0.5, by + (up ? 3 : 1), 2.5, up ? 2 : 1.5, 0x3A7AD8); p.px(bx - 1.5, by - 1, 1.5, 2, 0x3FAA4A)
        case .jungle:                                                   // a little pterosaur
            p.px(bx, by + 1, 4, 2, 0x8A6A5A); p.px(bx + 4, by + 2, 2.5, 1, 0x8A6A5A); p.px(bx + 2, by + 3, 1, 1.5, 0x8A6A5A)
            p.px(bx - 3, by + (up ? 3 : 1.5), 4, 0.8, 0x7A5A4A); p.px(bx + 3, by + (up ? 3 : 1.5), 4, 0.8, 0x7A5A4A)
        case .western:                                                  // a hawk
            p.px(bx, by, 4, 3, 0x6A4A32); p.px(bx + 3, by + 2, 2, 2, 0xE8DCC0); p.px(bx + 5, by + 2.5, 1, 0.8, 0xE8A23D)
            p.px(bx + 0.5, by + (up ? 3 : 1), 3, up ? 2 : 1.2, 0x4A3226)
        case .riverside, .village:                                      // a swallow
            p.px(bx, by, 4, 2.5, 0x2A3A5A); p.px(bx + 3, by + 1.5, 2, 2, 0x2A3A5A); p.px(bx + 3.2, by + 1, 1.5, 1, 0xE8DCC0)
            p.px(bx - 2, by + 0.5, 2.5, 0.8, 0x2A3A5A); p.px(bx + 0.5, by + (up ? 2.5 : 0.5), 2.5, up ? 2 : 1.2, 0x3A4A6A)
            if w.season == .spring && w.nest == 0 && b.phase != .flyAway { p.px(bx + 5.5, by + 1.6, 4, 0.6, 0x7A5A3C) }
        }
    }

    /// The ball in each world: a moon rock, a bubble, a coconut, a temari ball, a tumbleweed, a fruit, a neon ball.
    static func themedBall(_ p: Pen, _ x: CGFloat, _ w: WorldState, lift: CGFloat) {
        let b = min(4, abs(w.ballV) / 60) * CGFloat(abs(sin(Double(w.ballSpin) / 6))) + World.lift(w.ballX) + lift
        let spin = Int(w.ballSpin / 3) % 4
        func round(_ c: UInt32, _ a: CGFloat = 1) { p.px(x + 1.5, b, 4, 6, c, a); p.px(x, b + 1.5, 7, 3, c, a) }
        switch w.theme {
        case .moon: round(0x8C9098); p.px(x + 1.5 + CGFloat(spin), b + 2, 1.5, 1.5, 0x5E6168)
        case .ocean: round(0x9FD8F0, 0.45); p.px(x + 2, b + 4, 1.5, 1, 0xF4F1EA, 0.8)
        case .pirate, .jungle: round(theme: w.theme)
        case .village: round(0xF4F1EA); p.px(x + 1, b + 2.5, 5, 1, 0xC8302A); p.px(x + 3 - CGFloat(spin) * 0.5, b + 0.5, 1, 5, 0x3A7AD8)
        case .western:                                                  // a tumbleweed: a tangle of twigs
            for k in 0..<6 { let a = Double(k) / 6 * .pi + Double(w.ballSpin) / 8; p.px(x + 3.5 + CGFloat(cos(a)) * 3, b + 3 + CGFloat(sin(a)) * 3, 1.2, 1.2, 0xA8864A) }
            p.px(x + 1.5, b + 1.5, 4, 3, 0x8A6A3A, 0.6)
        case .cyber: round(0x15161E); p.px(x + 1, b + 2.5, 5, 1, 0xE84FA8, 0.9); p.px(x + 3, b + 0.5, 1, 5, 0x4FD8E8, 0.6)
        case .riverside: break
        }
        func round(theme: WorldTheme) {
            round(theme == .pirate ? 0x6A4A2A : 0xC9B84A)
            p.px(x + 2 + CGFloat(spin) * 0.6, b + 3.5, 1, 1, 0x3A2414); p.px(x + 4 - CGFloat(spin) * 0.4, b + 3.5, 1, 1, 0x3A2414)
        }
    }
}
