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
        case .moon, .western: break                                    // these worlds have no hiding spot on the left
        case .ocean:                                                   // a kelp bed: tall golden fronds with little gas bladders
            for (i, bx) in ([-13, -7, -1, 5, 11] as [CGFloat]).enumerated() {
                let h = CGFloat([24, 28, 22, 27, 20][i])
                for k in 0..<Int(h / 2) {
                    let sway = CGFloat(sin(t * 0.7 + Double(k) * 0.3 + Double(i))) * CGFloat(k) * 0.15
                    p.px(cx + bx + sway + dx, CGFloat(k) * 2, 1.2, 2.2, 0x8A7A2A)
                    if k % 2 == 1 { p.px(cx + bx + sway + dx + (k % 4 == 1 ? 1.2 : -2.8), CGFloat(k) * 2 - 0.4, 2.8, 1.6, i % 2 == 0 ? 0xB89A3A : 0xA8903A) }
                    if k % 4 == 3 { p.px(cx + bx + sway + dx + 0.2, CGFloat(k) * 2 + 1, 1.2, 1.2, 0xD8C25A) }
                }
            }
        case .pirate:                                                  // a treasure chest
            p.px(cx - 14 + dx, 0, 28, 12, 0x7A4A22); p.px(cx - 14 + dx, 12, 28, 5, 0x8C5A2A); p.px(cx - 12 + dx, 17, 24, 2, 0x8C5A2A)
            for bx in [cx - 14, cx + 11] { p.px(bx + dx, 0, 3, 17, 0xC9A25A) }
            p.px(cx - 2 + dx, 9, 4, 5, 0xE8C25A)
        case .village:                                                 // a little grove of young cherry trees
            for (bx, h, r) in [(-13.0, 11.0, 7.0), (0, 15, 9), (12, 10, 6)] as [(CGFloat, CGFloat, CGFloat)] {
                sakura(p, cx + bx + dx, h, r, w.season, t)
            }
        case .jungle:                                                  // a big fern with broad leaves around it
            for (a, l) in [(-60.0, 16.0), (-30, 20), (0, 22), (30, 20), (60, 16)] as [(Double, Double)] {
                for k in 0..<Int(l / 2) {
                    let r = CGFloat(k * 2), ang = (a - 90) * .pi / 180
                    p.px(cx + r * CGFloat(cos(ang)) * 0.8 + dx, r * CGFloat(-sin(ang)) * 0.9 - CGFloat(k * k) * 0.03, 3, 2, k % 2 == 0 ? 0x3F7A34 : 0x4E8E40)
                }
            }
            for (bx, s2) in [(-14.0, 1.0), (13, -1)] as [(CGFloat, CGFloat)] {    // broad leaves
                p.c.setFillColor(rgb(0x2F6A2E)); p.c.fillEllipse(in: CGRect(x: cx + bx - 5 + dx, y: p.groundY - 9, width: 10, height: 6))
                p.px(cx + bx - 0.4 + dx, 0, 0.8, 4, 0x2A5A28); p.px(cx + bx - 3 * s2 + dx, 6, 4, 0.6, 0x4E8E40)
            }
        case .cyber:                                                   // stacked crates with a hazard stripe
            p.px(cx - 15 + dx, 0, 16, 12, 0x3A3F4A); p.px(cx + 1 + dx, 0, 14, 16, 0x2E333D); p.px(cx - 10 + dx, 12, 12, 8, 0x444A56)
            p.px(cx + 1 + dx, 13, 14, 1, 0xE8C23D, 0.6); p.px(cx - 15 + dx, 6, 16, 0.8, 0x4FD8E8, 0.5)
        }
    }

    // MARK: Shared pieces

    /// A cherry tree by season: pink in spring, green in summer, red in autumn, bare with snow in winter.
    static func sakura(_ p: Pen, _ x: CGFloat, _ h: CGFloat, _ r: CGFloat, _ season: Season, _ t: Double) {
        // A cherry tree: a dark trunk that splits into spreading branches under a wide, layered cloud of blossom
        // (pink in spring, green in summer, red-orange in autumn, bare with snow in winter).
        p.px(x - 1.2, 0, 2.4, h * 0.6, 0x8A5A3A)
        p.poly([(x - 0.8, h * 0.55), (x + 0.8, h * 0.55), (x - r * 0.7, h - 1), (x - r * 0.7 - 1.2, h - 1.5)], 0x8A5A3A)
        p.poly([(x - 0.8, h * 0.5), (x + 0.8, h * 0.5), (x + r * 0.8 + 1, h - 2), (x + r * 0.8, h - 1.2)], 0x8A5A3A)
        let pal: [UInt32]
        switch season {
        case .spring: pal = [0xF7C6D6, 0xEFA8C0, 0xFCE0EA]
        case .summer: pal = [0x3C7038, 0x45803F, 0x5A9A4A]
        case .autumn: pal = [0xD9622E, 0xC8463D, 0xE8863D]
        case .winter: pal = []
        }
        if pal.isEmpty { p.px(x - r * 0.75, h - 1.5, r * 0.5, 0.8, snow, snowA); p.px(x + r * 0.4, h - 2, r * 0.5, 0.8, snow, snowA); return }
        for (i, (bx, by, bw, bh)) in [(-r * 1.1, h - 2.5, r * 1.1, r * 0.45), (-r * 0.1, h - 2, r * 1.15, r * 0.45),
                                      (-r * 0.8, h - 0.5 + r * 0.25, r * 1.6, r * 0.5), (-r * 0.4, h + r * 0.6, r * 0.9, r * 0.35)].enumerated() {
            p.px(x + bx, by, bw, bh, pal[i % 3]); p.px(x + bx + 1, by - 0.6, bw - 2, 0.6, pal[(i + 1) % 3])
        }
        if season == .spring {
            for k in 0..<5 { p.px(x - r + CGFloat((k * 7) % Int(r * 2 + 1)), h + CGFloat(k % 3) * 1.2, 0.9, 0.9, 0xFCF0F4, 0.9) }   // single blooms
            drift(p, x - 2, t + Double(x), 0xF7C6D6)
        }
    }

    // MARK: Moon outpost (space films): no water, no fire, no ball. A long greenhouse, the hab, a radio dish,
    // a rover station, a rocket.

    private static func moon(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -1, 1004, 1, 0x8A8E96, 0.4)
        // Sky (dim, always moving): Earth rising and setting, a ringed planet, a black hole's turning ring, stars.
        let ex = x0 + 450, ey = 21 + 5 * CGFloat(sin(t / 300))
        p.c.setFillColor(rgb(0x3A6AA8).copy(alpha: 0.45)!); p.c.fillEllipse(in: CGRect(x: ex - 4, y: p.groundY - ey - 8, width: 8, height: 8))
        p.px(ex - 2, ey + 4, 3, 2, 0x5E9A45, 0.4); p.px(ex + 0.5, ey + 1.5, 2.5, 1.5, 0x5E9A45, 0.4)
        let px = x0 + 560 + CGFloat(sin(t / 120)) * 12
        p.c.setFillColor(rgb(0xB8946A).copy(alpha: 0.35)!); p.c.fillEllipse(in: CGRect(x: px - 3, y: p.groundY - 29, width: 6, height: 6))
        p.c.setStrokeColor(rgb(0xD9C8A8).copy(alpha: 0.3)!); p.c.setLineWidth(0.7)
        p.c.strokeEllipse(in: CGRect(x: px - 7, y: p.groundY - 26.8, width: 14, height: 2.4))
        let bh = x0 + 220
        for j in 0..<12 {
            let a = Double(j) / 12 * 2 * .pi + t * 0.4
            p.px(bh + CGFloat(cos(a)) * 8, 25 + CGFloat(sin(a)) * 2, 1.2, 1, 0xF2B86A, 0.3 + 0.25 * CGFloat(cos(a)))
        }
        p.px(bh - 2, 24, 4, 2, 0x000000)
        for i in 0..<14 { if Int(t * 1.5 + Double(i) * 3) % 5 != 0 { p.px(x0 + CGFloat(i) * 71 + 20, 18 + CGFloat((i * 7) % 11), 0.8, 0.8, 0xE8E8F0, 0.4) } }
        // A glass greenhouse room: a metal frame with glass panels, a flat roof with a light strip, grow lights
        // glowing inside, over a long bed of many different crops.
        let gx = x0 + X[.tree]!, gd = shake(w, .tree, dur: 0.6), half: CGFloat = 70, top: CGFloat = 26
        p.px(gx - half - 2 + gd, 0, half * 2 + 4, 2, 0x6E747A)                                // base
        p.px(gx - half + gd, 2, half * 2, top - 2, 0x9FD8C8, 0.1)                            // glass
        p.px(gx - half + gd, 2, half * 2, 3, 0x3A2E24, 0.9)                                  // soil bed
        for k in stride(from: -half, through: half, by: 14) { p.px(gx + k - 0.5 + gd, 2, 1, top - 2, 0xB8BEC6, 0.75) }   // mullions
        p.px(gx - half + gd, 13, half * 2, 0.5, 0xC9E0F0, 0.25)                              // transom
        p.px(gx - half - 2 + gd, top, half * 2 + 4, 1.6, 0xC9CED6); p.px(gx - half - 2 + gd, top + 1.6, half * 2 + 4, 0.5, 0x8A929C)
        p.px(gx - half + gd, top - 0.6, half * 2, 0.6, 0x4FD8E8, 0.45 + 0.1 * CGFloat(sin(t * 0.8)))   // roof light strip
        for k in 0..<8 { p.px(gx - 62 + CGFloat(k) * 17.5 + gd, top - 3, 9, 1, 0xE88FD8, 0.55) }     // grow lights
        p.px(gx - half + gd, 3, half * 2, top - 5, 0xE88FD8, 0.04)                           // their pink glow
        p.px(gx + 30 + gd, top + 2.1, 8, 1.4, 0xA7AFB8)                                     // roof vent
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
        if w.inside == .tree {
            if w.peek { face(p, gx - 4 + gd, 13, w: 8, h: 4) }
            for j in 0..<3 { p.px(gx + 2 + CGFloat(j) * 2, 12 - CGFloat(Int(t * 6 + Double(j)) % 5), 0.6, 1, 0x9FD8F0, 0.8) }   // watering
        }
        // The hab module.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 15, 0xC9CED6); p.px(hx + 8, 15, 48, 4, 0xB8BEC6); p.px(hx + 16, 19, 32, 3, 0xA7AFB8)
        p.px(hx + 4, 4, 56, 1, 0x8A929C); p.px(hx, 0, 4, 3, 0x6E747A); p.px(hx + 60, 0, 4, 3, 0x6E747A)
        p.px(hx + 44, 22, 1, 5, 0x9AA2AC); p.px(hx + 42, 26, 5, 1, 0x9AA2AC)
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x101418 : 0x5E6670); p.px(hx + 13 + hd, 11, 8, 1, 0x4FD8E8, 0.5)
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x3A4048); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (44, 26))
        // The radio dish: it swings to listen while Claude works it; now and then a signal comes in.
        let dc = x0 + X[.dish]!, ang = w.dishBusy ? sin(t * 0.5) * 0.35 : 0.15, sig = w.dishBusy && fmod(t, 9) > 7.6
        p.px(dc - 6, 0, 12, 3, 0x6E747A); p.px(dc - 2, 3, 4, 9, 0x8A929C)
        p.c.saveGState(); p.c.translateBy(x: dc, y: p.groundY - 14); p.c.rotate(by: CGFloat(-0.5 + ang))
        p.c.setFillColor(rgb(sig ? 0xE8F0F8 : 0xC9CED6)); p.c.fillEllipse(in: CGRect(x: -15, y: -6, width: 30, height: 9))
        p.c.setFillColor(rgb(0x8A929C)); p.c.fillEllipse(in: CGRect(x: -13, y: -5, width: 26, height: 5))
        p.c.setFillColor(rgb(0x9AA2AC)); p.c.fill(CGRect(x: -0.5, y: -13, width: 1, height: 9)); p.c.fill(CGRect(x: -1.5, y: -14, width: 3, height: 2))
        p.c.restoreGState()
        if w.dishBusy {
            for j in 0..<3 {
                let u = CGFloat((t * 0.7 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
                p.c.setStrokeColor(rgb(sig ? 0x8FE8A8 : 0x9FD8F0).copy(alpha: 0.5 * (1 - u))!); p.c.setLineWidth(0.7)
                p.c.addArc(center: CGPoint(x: dc - 6, y: p.groundY - 22), radius: 3 + u * 10, startAngle: .pi * 1.1, endAngle: .pi * 1.6, clockwise: false)
                p.c.strokePath()
            }
        }
        // The rover station: an open charging pad with light strips, two charging posts with cables, a console.
        let gc = x0 + X[.garage]!
        p.px(gc - 25, 0, 50, 1.6, 0x4A505E); p.px(gc - 25, 1.6, 50, 0.5, 0x8A929C)
        for k in 0..<6 { p.px(gc - 21 + CGFloat(k) * 7.6, 0.6, 4, 0.6, 0x4FD8E8, 0.3 + 0.45 * CGFloat(Int(t * 3 + Double(k)) % 6 == 0 ? 1 : 0)) }
        for (i, pyx) in [gc - 28, gc + 26].enumerated() {
            p.px(pyx, 0, 2, 11, 0xA7AFB8); p.px(pyx - 0.5, 11, 3, 1, 0x6E747A); p.px(pyx + 0.4, 7, 1.2, 2, Int(t * 1.5) % 2 == i ? 0x8FE8A8 : 0x2A4A30)
            if w.roverX == nil { p.px(i == 0 ? pyx + 2 : pyx - 4, 5, 4, 0.6, 0x3A4048) }   // cable to the parked rover
        }
        if w.roverX == nil { rover(p, gc, 1, 0, driver: false) } else { rover(p, x0 + w.roverX!, w.roverDir, t, driver: true) }
        // The rocket on its pad: lifts off, is away for a while, lands again.
        let rc = x0 + X[.rocket]!
        for gyy in stride(from: 0.0, to: 24.0, by: 4.0) { p.px(rc + 9, CGFloat(gyy), 4, 0.8, 0x6E747A) }
        p.px(rc + 9, 0, 0.8, 24, 0x6E747A); p.px(rc + 12.2, 0, 0.8, 24, 0x6E747A); p.px(rc - 12, 0, 24, 1.5, 0x5E6168)
        var up: CGFloat = 0, flame = false, onPad = true
        if let r = w.rocketT {
            if r < 2 { flame = true; up = 0 }
            else if r < 8 { flame = true; up = CGFloat(pow((r - 2) / 6, 2)) * 40 }
            else if r < 38 { onPad = false }
            else { flame = true; up = CGFloat(1 - power2Out((r - 38) / 6)) * 40 }
            if r < 4 || r > 38 {
                for j in 0..<4 { p.px(rc - 10 + CGFloat(j) * 5 + CGFloat(sin(t * 5 + Double(j))) * 2, 0.5, 4, 2, 0xA7AFB8, 0.5) }
            }
        }
        if onPad && up < 30 {
            p.px(rc - 3, 3 + up, 6, 18, 0xE8E8EC); p.px(rc - 2, 21 + up, 4, 2, 0xE8E8EC); p.px(rc - 1, 23 + up, 2, 1.5, 0xD8403A)
            p.px(rc - 5, 3 + up, 2, 5, 0xD8403A); p.px(rc + 3, 3 + up, 2, 5, 0xD8403A); p.px(rc - 1, 14 + up, 2, 2, 0x3A6AA8)
            if flame { let f = CGFloat(abs(sin(t * 20))) * 2; p.px(rc - 2, up - 1 - f, 4, 4 + f, 0xF2A33C); p.px(rc - 1, up - f / 2, 2, 2.5, 0xF7D06B) }
        }
    }

    /// The moon rover: three wheels, a cab, an antenna; with Claude's face in the cab when it drives.
    private static func rover(_ p: Pen, _ x: CGFloat, _ dir: CGFloat, _ t: Double, driver: Bool) {
        // A six-wheeled moon rover (three wheels on this side): rocker suspension, a white chassis with an orange
        // stripe, a glass cab in front, a cargo box, a solar panel and a dish mast at the back, a headlight.
        let f: CGFloat = dir < 0 ? -1 : 1, bob = driver ? CGFloat(abs(sin(t * 6))) * 0.5 : 0
        func r(_ a: CGFloat, _ b: CGFloat, _ y: CGFloat, _ h: CGFloat, _ c: UInt32, _ al: CGFloat = 1) {
            p.px(x + min(f * a, f * b), y + bob, abs(b - a), h, c, al)
        }
        for wo in [-12.0, 0, 12] as [CGFloat] {                                     // wheels, hubs and struts
            let wx = x + f * wo, spin = driver ? CGFloat(t * 8) : 0
            p.c.setFillColor(rgb(0x2A2E36)); p.c.fillEllipse(in: CGRect(x: wx - 3.2, y: p.groundY - 6.4, width: 6.4, height: 6.4))
            p.c.setFillColor(rgb(0x5E6670)); p.c.fillEllipse(in: CGRect(x: wx - 1.5, y: p.groundY - 4.7, width: 3, height: 3))
            p.px(wx + 2 * CGFloat(cos(spin)) - 0.4, 3.2 + 2 * CGFloat(sin(spin)) - 0.4, 0.8, 0.8, 0x8A929C)
            p.px(wx - 0.4, 3.2, 0.8, 3 + bob, 0x8A929C)
        }
        r(-14, 14, 5.6, 0.9, 0x6E747A)                                               // rocker beam
        r(-17, 17, 6.5, 4.5, 0xE4E7EC); r(-17, 17, 6.5, 0.8, 0x9AA2AC); r(-17, 17, 9, 0.8, 0xE8863D)
        r(2, 15, 11, 6.5, 0x9FC8E8, 0.5); r(2, 15, 17, 1, 0xC9CED6); r(15, 17, 11, 4.5, 0x9FC8E8, 0.4)   // cab
        r(1, 2.2, 11, 7, 0xC9CED6)
        if driver { face(p, x + min(f * 3.5, f * 13.5), 11.5 + bob, w: 10, h: 5) }
        r(-16, -2, 11, 4, 0xB8BEC6); for k in 0..<3 { r(-14 + CGFloat(k) * 4, -12 + CGFloat(k) * 4, 12.5, 0.6, 0x8A929C) }   // cargo
        r(-17, -3, 15.5, 1.2, 0x2A3A6A); r(-17, -3, 16.2, 0.3, 0x6A8AC8)            // solar panel
        r(-10, -9.2, 15, 7, 0x9AA2AC)                                               // mast with a small dish
        let dx = x + f * -9.6
        p.c.setFillColor(rgb(0xC9CED6)); p.c.fillEllipse(in: CGRect(x: dx - 3, y: p.groundY - 23.5 - bob, width: 6, height: 2.5))
        r(17, 18.2, 7.5, 1.6, 0xF7F0C8)                                             // headlight
        r(-17.5, -16.5, 12, 1, Int(t * 2) % 2 == 0 && driver ? 0xE8463D : 0x5A2A2A)  // tail light
    }

    // MARK: Under the sea (a deep-sea research feel): blue water, glowing life, a sea base, a scanning site,
    // a little submarine, a leviathan's shadow far off.

    private static func ocean(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        // Water: deep blue below, warming to turquoise near the surface, rippling light at the top.
        let bands: [UInt32] = [0x0A3460, 0x0C3E6E, 0x0F4A7C, 0x13578A, 0x186698, 0x1E76A6, 0x2686B2]
        for (i, c) in bands.enumerated() { p.px(x0, -2 + CGFloat(i) * 4.7, 1004, 4.8, c) }
        for i in 0..<44 {                                               // caustics near the surface
            let cx = x0 + CGFloat(i) * 23 + CGFloat(sin(t * 0.7 + Double(i) * 1.7)) * 5
            p.px(cx, 27.5 + CGFloat(sin(t * 1.1 + Double(i))) * 1.2, 6 + CGFloat(i % 3) * 2, 0.6, 0xBFF0FF, 0.22)
        }
        for i in 0..<6 {                                                // light falling in
            let lx = x0 + CGFloat(i) * 180 + 40 + CGFloat(sin(t / 9 + Double(i))) * 25
            p.poly([(lx, 30), (lx + 10, 30), (lx + 26, 2), (lx + 18, 2)], 0x9FE0FF, 0.05)
        }
        if let s = w.surprise, s.kind == .whale {                     // a whale shark gliding by, far behind
            let lx = x0 + s.x, und = CGFloat(sin(s.t * 0.8)) * 1.2
            p.c.setFillColor(rgb(0x1A4A70).copy(alpha: 0.55)!)
            p.c.fillEllipse(in: CGRect(x: lx - 40, y: p.groundY - 26 - und, width: 80, height: 8))
            p.poly([(lx + 36, 22 + und), (lx + 54, 28 + und), (lx + 52, 16 + und)], 0x1A4A70, 0.55)
            p.poly([(lx - 4, 25 + und), (lx + 6, 25 + und), (lx + 4, 29 + und)], 0x1A4A70, 0.55)
            for k in 0..<10 { p.px(lx - 30 + CGFloat(k) * 6.5, 21.5 + und + CGFloat(k % 2) * 1.5, 1, 1, 0xBFE0F0, 0.35) }
        }
        for (rx, rw, rh) in [(60.0, 120.0, 7.0), (380, 160, 9), (560, 120, 6), (880, 130, 8)] as [(CGFloat, CGFloat, CGFloat)] {   // far reef
            let x = x0 + rx
            p.c.setFillColor(rgb(0x145A78).copy(alpha: 0.8)!); p.c.fillEllipse(in: CGRect(x: x, y: p.groundY - rh, width: rw, height: rh * 2))
            for k in 0..<Int(rw / 14) { p.px(x + 6 + CGFloat(k) * 14, rh * 0.6 + CGFloat(k % 3), 1.4, 3, 0x1E6A88, 0.8) }
        }
        // Fish: a silver school weaving across, a few reef fish here and there.
        let sch = (t * 9).truncatingRemainder(dividingBy: 1300) - 150
        for k in 0..<16 {
            let fx = x0 + CGFloat(sch) + CGFloat((k * 37) % 60) + CGFloat(sin(t * 1.4 + Double(k))) * 2
            let fy = 18 + CGFloat((k * 13) % 7) + CGFloat(sin(t * 0.9 + Double(k) * 0.5)) * 1.2
            p.px(fx, fy, 2.4, 1, 0xD8EEF8, 0.85); p.px(fx - 1, fy + 0.1, 1, 0.8, 0xA8C8D8, 0.85)
        }
        for (k, f) in ([(120.0, 12.0, 5.0, 0xF2D23A, 0xF2D23A), (470, 9, -4, 0x3A7AE8, 0xF2D23A), (700, 14, 6, 0xF27A2A, 0xF4F1EA),
                                           (930, 11, -5, 0xF2D23A, 0xF2D23A), (560, 20, 3.5, 0xE84F8A, 0x8A4FE8)] as [(CGFloat, CGFloat, Double, UInt32, UInt32)]).enumerated() {
            let (bx, by, sp, c1, c2) = f
            let fx = x0 + bx + CGFloat(sin(t / abs(sp) * 0.6 + Double(k))) * 40, dir: CGFloat = cos(t / abs(sp) * 0.6 + Double(k)) * sp > 0 ? 1 : -1
            let fy = by + CGFloat(sin(t * 1.3 + Double(k))) * 1.2
            p.px(fx - 2, fy, 4, 2.4, c1); p.px(fx - 0.4, fy, 0.8, 2.4, c2); p.px(fx - dir * 3, fy + 0.4, 1.4, 1.6, c1)
            p.px(fx + dir * 1.2 - 0.3, fy + 1.4, 0.6, 0.6, 0x1A1410)
        }
        // The sand: pale, with ripples, starfish and shells.
        p.px(x0, -2, 1004, 3.4, 0xE4D2A0); p.px(x0, 1, 1004, 0.4, 0xF2E4BC)
        for i in 0..<50 { p.px(x0 + CGFloat((i * 47) % 1000), 0.3, 3, 0.4, 0xC9B482) }
        for (sx, c) in [(255.0, 0xE8663D), (545, 0xF2A33C), (905, 0xE84F6A)] as [(CGFloat, UInt32)] {
            let x = x0 + sx
            p.px(x - 2.2, 1, 4.4, 1, c); p.px(x - 0.5, 1, 1, 2.6, c); p.px(x - 1.6, 1.6, 0.8, 0.8, c); p.px(x + 0.8, 1.6, 0.8, 0.8, c)
        }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Tall: a coral head: a rock crowned with orange staghorn, a purple sea fan, yellow tube sponges, a brain coral.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        coralHead(p, tx + dx, t, scale: 1)
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 20, w: 8, h: 4) }
        // An anemone with a clownfish on the open sand (low, Claude walks in front of it).
        anemone(p, x0 + 455, t, shy: abs(w.claudeX - 455) < 40)
        for (gx, h) in [(205.0, 5.0), (222, 7), (590, 6), (712, 5)] as [(CGFloat, CGFloat)] {    // sea grass
            for k in 0..<3 { p.px(x0 + gx + CGFloat(k) * 1.6 + CGFloat(sin(t + Double(k) + Double(gx))) * 0.5, 1, 0.7, h - CGFloat(k), 0x3F8A5A) }
        }
        p.px(x0 + 385, 1, 3, 2, 0x2A1A30); for k in 0..<6 { let a = Double(k) / 5 * .pi; p.px(x0 + 386.5 + CGFloat(cos(a)) * 2.6, 2 + CGFloat(sin(a)) * 2.6, 0.5, 0.5, 0x3A2A40) }   // sea urchin
        // Home: an ocean monument of prismarine: a wide base, wings, a stepped centre, sea lanterns glowing.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        let prism = UInt32(0x4E9A8E), dark = UInt32(0x2E6058), brick = UInt32(0x5FAEA0), lantern = UInt32(0xD8F6EE)
        p.px(hx - 4, 0, 72, 11, prism); p.px(hx + 4, 11, 56, 7, brick); p.px(hx + 16, 18, 32, 6, prism); p.px(hx + 26, 24, 12, 3, brick)
        for y in [3.0, 7.0] as [CGFloat] { p.px(hx - 4, y, 72, 0.5, dark) }
        for k in stride(from: 0.0, to: 72.0, by: 6.0) { p.px(hx - 4 + CGFloat(k), 0, 0.5, 11, dark, 0.6) }
        p.px(hx - 4, 10.5, 72, 0.8, dark); p.px(hx + 4, 17.5, 56, 0.8, dark); p.px(hx + 16, 23.5, 32, 0.8, dark)
        for (px2, py) in [(-4.0, 11.0), (64, 11), (4, 18), (56, 18), (16, 24), (44, 24)] as [(CGFloat, CGFloat)] { p.px(hx + px2, py, 4, 2, dark) }   // corner pillars
        let pulse = 0.75 + 0.2 * CGFloat(sin(t * 0.9))
        for (lx, ly) in [(6.0, 4.0), (16, 4), (46, 4), (56, 4), (14, 13), (30.5, 13), (46, 13), (30.5, 20), (30.5, 25)] as [(CGFloat, CGFloat)] {
            p.px(hx + lx, ly, 3, 3, lantern, pulse); p.px(hx + lx - 1, ly - 1, 5, 5, lantern, 0.12)
        }
        p.px(hx + 27 + hd, 0, 10, 9, w.doorOpen ? 0x0A1A18 : dark); p.px(hx + 26 + hd, 9, 12, 1.2, brick)        // the door, in the middle
        p.px(hx + 25 + hd, 0, 1.4, 10, dark); p.px(hx + 37.6 + hd, 0, 1.4, 10, dark)
        homeState(p, hx, w, t, windows: [27], wy: 0.5, chimney: (32, 27))
        // The scanning site: glowing alien plants and a little research beacon.
        let sc = x0 + X[.scanner]!
        for (i, (bx, h)) in [(-10.0, 7.0), (-4, 10), (3, 8), (9, 6)].enumerated() {
            let g = 0.55 + 0.35 * CGFloat(sin(t * 1.1 + Double(i) * 1.7)) + (w.scanT != nil ? 0.2 : 0)
            p.px(sc + bx, 0, 0.8, h, 0x2A6A5A)
            p.c.setFillColor(rgb(0x6FF2E0).copy(alpha: min(1, g))!); p.c.fillEllipse(in: CGRect(x: sc + bx - 1.6, y: p.groundY - h - 3, width: 4, height: 4))
            p.c.setFillColor(rgb(0x6FF2E0).copy(alpha: min(1, g) * 0.15)!); p.c.fillEllipse(in: CGRect(x: sc + bx - 4, y: p.groundY - h - 5.5, width: 9, height: 9))
        }
        p.px(sc + 14, 0, 1, 10, 0x9AA2AC); p.px(sc + 13, 10, 3, 2, 0xC9CED6); p.px(sc + 13.8, 12, 1.4, 1.2, Int(t * 2) % 2 == 0 ? 0x4FD8E8 : 0x1E4A5A)
        // The reef: a big coral outcrop full of colour.
        let rc = x0 + X[.reef]!, rs = shake(w, .reef)
        p.c.setFillColor(rgb(0x4A5A6A)); p.c.fillEllipse(in: CGRect(x: rc - 30 + rs, y: p.groundY - 9, width: 60, height: 18))
        p.c.setFillColor(rgb(0x5A6A7A)); p.c.fillEllipse(in: CGRect(x: rc - 18 + rs, y: p.groundY - 14, width: 34, height: 14))
        coralHead(p, rc - 12 + rs, t, scale: 0.8)
        for k in 0..<5 {                                                // table coral on the right
            p.px(rc + 8 + rs, 9 + CGFloat(k) * 0.4, 18 - CGFloat(k) * 2, 1.2, k % 2 == 0 ? 0x3AB89A : 0x2E9A80)
        }
        p.px(rc + 15 + rs, 5, 1.4, 4, 0x2E9A80)
        anemone(p, rc + 18 + rs, t + 1, shy: abs(w.claudeX - (rc - x0 + 18)) < 30)
        for (k, (bx, by)) in [(-24.0, 4.0), (-4, 11.5), (24, 4)].enumerated() {                    // little colourful bits
            p.px(rc + bx + rs, by, 2.4, 2.4, [0xE84F8A, 0xF2D23A, 0x8A4FE8][k]); p.px(rc + bx + 0.6 + rs, by + 2.4, 1.2, 1, 0xF4F1EA, 0.6)
        }
        p.px(rc - 26 + rs, 2, 3, 1, 0xE8663D); p.px(rc - 25 + rs, 1, 1, 3, 0xE8663D)                                  // a starfish on the rock
    }

    /// A coral head: orange staghorn branches, a purple sea fan, yellow tube sponges, a pink brain coral, on rock.
    private static func coralHead(_ p: Pen, _ x: CGFloat, _ t: Double, scale k: CGFloat) {
        p.poly([(x - 12 * k, 0), (x + 12 * k, 0), (x + 8 * k, 8 * k), (x - 8 * k, 9 * k)], 0x4A5A6A)
        p.px(x - 6 * k, 3 * k, 3, 1.6, 0x3A4A58); p.px(x + 3 * k, 6 * k, 2.4, 1.4, 0x3A4A58)
        // the sea fan: a lattice of purple lines
        let fx = x - 7 * k, sw = CGFloat(sin(t * 0.8)) * 0.6
        for a in stride(from: -60.0, through: 60.0, by: 15.0) {
            let r = a * .pi / 180
            p.c.setStrokeColor(rgb(0xA05AD8).copy(alpha: 0.9)!); p.c.setLineWidth(0.6)
            p.c.move(to: CGPoint(x: fx, y: p.groundY - 8 * k)); p.c.addLine(to: CGPoint(x: fx + CGFloat(sin(r)) * 10 * k + sw, y: p.groundY - 8 * k - CGFloat(cos(r)) * 14 * k)); p.c.strokePath()
        }
        for h in [12.0, 17, 21] as [CGFloat] { p.px(fx - h * 0.45 * k + sw, h * k, h * 0.9 * k, 0.5, 0xA05AD8, 0.7) }
        // staghorn: forked orange branches
        let sx = x + 5 * k
        for (bx, h, lean) in [(0.0, 15.0, -0.3), (3, 19, 0.2), (6, 13, 0.5)] as [(CGFloat, CGFloat, CGFloat)] {
            for j in 0..<Int(h * k / 1.5) { p.px(sx + bx * k + lean * CGFloat(j), 8 * k + CGFloat(j) * 1.5, 1.6, 1.6, 0xF2803A) }
            let tipX = sx + bx * k + lean * CGFloat(Int(h * k / 1.5)), tipY = 8 * k + CGFloat(Int(h * k / 1.5)) * 1.5
            p.px(tipX - 2, tipY - 3, 1.4, 3, 0xF2803A); p.px(tipX + 1.4, tipY - 2, 1.4, 2.4, 0xF2803A); p.px(tipX, tipY, 1.6, 1, 0xF7B07A)
        }
        // tube sponges and a brain coral at the foot
        for (bx, h) in [(-13.0, 6.0), (-11, 8), (-9, 5)] as [(CGFloat, CGFloat)] {
            p.px(x + bx * k, 0, 1.8, h * k, 0xE8C23D); p.px(x + bx * k + 0.4, h * k - 0.6, 1, 0.6, 0x8A6A2A)
        }
        p.c.setFillColor(rgb(0xD87AAA)); p.c.fillEllipse(in: CGRect(x: x + 9 * k, y: p.groundY - 6 * k, width: 9 * k, height: 6 * k))
        for j in 0..<3 { p.px(x + 10 * k + CGFloat(j) * 2.4 * k, 2 * k + CGFloat(j % 2), 1.6, 0.5, 0xA84A7A) }
    }

    /// A pink anemone, tentacles swaying, with a clownfish that ducks in when Claude comes close.
    private static func anemone(_ p: Pen, _ x: CGFloat, _ t: Double, shy: Bool) {
        p.px(x - 4, 0, 8, 2.5, 0xB84A7A)
        for k in 0..<9 {
            let a = Double(k) / 8 * .pi, sw = CGFloat(sin(t * 1.6 + Double(k))) * 0.6
            for j in 0..<3 { p.px(x + CGFloat(-cos(a)) * (2 + CGFloat(j) * 1.6) + sw * CGFloat(j) * 0.5, 2.4 + CGFloat(sin(a)) * CGFloat(j) * 1.5 + CGFloat(j), 1, 1.2, j == 2 ? 0xF7B8D8 : 0xE87AB0) }
        }
        let fy: CGFloat = shy ? 3.5 : 8 + CGFloat(sin(t * 1.5)) * 1.2, fx = x + (shy ? 0 : CGFloat(sin(t * 0.8)) * 5)
        p.px(fx - 2, fy, 4, 2.2, 0xF27A2A); p.px(fx - 0.6, fy, 0.8, 2.2, 0xF4F1EA); p.px(fx + 1.2, fy, 0.5, 2.2, 0xF4F1EA); p.px(fx - 3.2, fy + 0.4, 1.4, 1.4, 0xF27A2A)
    }

    // MARK: Pirate island: the island on the left two thirds, the sea on the right with a pirate ship.

    private static func pirate(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, shore = x0 + 680
        p.px(x0, -1, shore - x0 + 14, 2.4, 0xD9C08A)                                  // a thin layer of sand
        for i in 0..<60 { p.px(x0 + CGFloat((i * 53) % 690), 0.4 + CGFloat(i % 3) * 0.3, 0.8, 0.5, i % 2 == 0 ? 0xC4A870 : 0xE8D4A4) }
        p.px(shore - 30, -1, 44, 2.4, 0xB89A68, 0.5)                                       // wet sand at the waterline
        // The sea: waves rolling in, a beach slope.
        p.px(shore - 10, 0, 1004 - (shore - x0) + 10, 4, 0x1E5A7A); p.px(shore, 3, 1004 - (shore - x0), 1.2, 0x2E7A9A)
        for i in 0..<12 { p.px(shore + 6 + (CGFloat(i) * 29 + CGFloat(t * 7)).truncatingRemainder(dividingBy: 1004 - (shore - x0) - 12), 3.6, 6, 0.7, 0xBFE0EA, 0.7) }
        let sf = (t * 0.25).truncatingRemainder(dividingBy: 1)                         // foam on the beach
        p.px(shore - 4 - CGFloat(sf) * 8, 0.5, 6, 0.8, 0xF4F1EA, 0.6 * (1 - CGFloat(sf)))
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Tall: a palm tree with coconuts.
        let tx = x0 + X[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        palm(p, tx + 15, 0.15, dx, t)
        p.px(tx + 16 + dx, 19, 2.5, 2.5, 0x6A4A2A); p.px(tx + 19 + dx, 19.5, 2.5, 2.5, 0x5A3E2A)
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a beach hut on stilts with a straw roof and a flag.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        for sx in [hx + 6, hx + 56] { p.px(sx, 0, 2, 4, 0x6A4A2A) }
        p.px(hx + 4, 3, 56, 13, 0x9A7A4A); for bx in stride(from: 6.0, to: 60.0, by: 5.0) { p.px(hx + CGFloat(bx), 3, 0.8, 13, 0x7A5A3A) }
        p.poly([(hx - 2, 16), (hx + 66, 16), (hx + 46, 25), (hx + 18, 25)], 0xC9A24A)
        for k in 0..<8 { p.px(hx + CGFloat(k) * 8.5, 15, 1, 2, 0xA8862E) }
        p.px(hx + 12 + hd, 3, 10, 11, w.doorOpen ? 0x1A1210 : 0x6A4A2A)
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x4A3020); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (44, 25))
        // Sleeping spot: a hammock slung between two palm trees, a lantern on one.
        let sc = x0 + X[.tent]!, sd = shake(w, .tent)
        palm(p, sc - 24, -0.35, 0, t); palm(p, sc + 22, 0.35, 0, t)
        for k in 0..<21 { let u = CGFloat(k) / 20; p.px(sc - 20 + u * 40 + sd, 12 - 6 * 4 * u * (1 - u), 2.2, 2.2, k % 4 < 2 ? 0xC8302A : 0xE8D8B0) }
        p.px(sc + 23, 13, 2, 3, w.reading || Int(t) % 6 < 3 ? 0xF2C14E : 0x8A7A4A, 0.8)
        sleepState(p, sc - 4, w, t, top: 12, faceY: 7)
        // Warm spot: a beach campfire.
        campfire(p, x0 + X[.campfire]!, w, t)
        // The pirate ship moored at the shore, rocking gently; a gangplank up from the beach. Its hull is drawn in
        // front of Claude (shipHull), so on deck only Claude's feet are hidden.
        let sx = x0 + X[.ship]!, sh = shake(w, .ship)
        p.poly([(sx - 47, 0.5), (sx - 45, 0.5), (sx - 33, World.shipDeck + 0.6), (sx - 35, World.shipDeck + 0.6)], 0x8A6A44)   // gangplank
        p.px(sx - 30 + sh, World.shipDeck - 0.5, 62, 1, 0x7A5230)                                                           // the deck
        p.px(sx + 6 + sh, 7, 1.6, 22, 0x5A3E2A); p.px(sx - 4 + sh, 26, 20, 0.9, 0x5A3E2A); p.px(sx - 2 + sh, 14, 16, 0.7, 0x5A3E2A)   // mast and yards
        let billow = CGFloat(sin(t * 0.9)) * 0.8
        p.poly([(sx - 3 + sh, 25.5), (sx + 15 + sh, 25.5), (sx + 16 + sh + billow, 14.5), (sx - 4 + sh + billow, 14.5)], 0xE8DCC0)
        p.px(sx - 3 + sh + billow * 0.5, 19.5, 19, 0.5, 0xC9BCA0)
        p.px(sx + 7.5 + sh, 29, 7, 3.5, 0x1A1410)                                                                       // the flag
        p.px(sx + 10 + sh, 30.4, 1.8, 1.4, 0xF4F1EA); p.px(sx + 9.4 + sh, 29.8, 3, 0.4, 0xF4F1EA)
        p.c.setStrokeColor(rgb(0x5A3E2A).copy(alpha: 0.7)!); p.c.setLineWidth(0.4)                                      // rigging
        p.c.move(to: CGPoint(x: sx + 6.8 + sh, y: p.groundY - 28)); p.c.addLine(to: CGPoint(x: sx + 34 + sh, y: p.groundY - 9)); p.c.strokePath()
        p.c.move(to: CGPoint(x: sx + 6.8 + sh, y: p.groundY - 28)); p.c.addLine(to: CGPoint(x: sx - 30 + sh, y: p.groundY - 9)); p.c.strokePath()
    }

    /// The ship's hull: drawn in front of Claude.
    static func shipHull(_ p: Pen, _ sx: CGFloat, _ w: WorldState, _ t: Double) {
        let rock = CGFloat(sin(t * 1.1)) * 0.5, sh = shake(w, .ship)
        p.poly([(sx - 34 + sh, 8 + rock), (sx + 34 + sh, 8 - rock), (sx + 27 + sh, 0.5), (sx - 28 + sh, 0.5)], 0x6A4422)
        p.px(sx - 32 + sh, 7, 66, 1.2, 0x8A5A2A); p.px(sx - 29 + sh, 4, 58, 0.8, 0xC9A25A); p.px(sx - 28 + sh, 1.6, 55, 0.6, 0x4A2E16)
        p.px(sx + 27 + sh, 8 - rock, 8, 4, 0x6A4422); p.px(sx + 27 + sh, 11.5 - rock, 8, 0.8, 0x8A5A2A)       // raised stern
        p.px(sx - 36 + sh, 8 + rock, 6, 2.5, 0x6A4422); p.poly([(sx - 36 + sh, 10 + rock), (sx - 44 + sh, 14 + rock), (sx - 36 + sh, 9 + rock)], 0x5A3E2A)   // bow and bowsprit
        for k in 0..<4 { p.px(sx - 20 + CGFloat(k) * 12 + sh, 5, 2.4, 1.6, 0x2A1A10) }                         // gun ports
        p.px(sx + 30 + sh, 9.5 - rock, 2, 1.5, 0xF2C14E, 0.5 + 0.3 * CGFloat(sin(t * 2)))                         // stern lantern
    }

    /// A palm tree leaning by `lean` (trunk segments drift sideways as they rise).
    private static func palm(_ p: Pen, _ x: CGFloat, _ lean: CGFloat, _ dx: CGFloat, _ t: Double) {
        for k in 0..<11 { p.px(x + lean * CGFloat(k * k) * 0.12 + dx * CGFloat(k) / 10, CGFloat(k) * 2.2, 3, 2.4, k % 2 == 0 ? 0x7A5A3A : 0x8A6A44) }
        let tx = x + lean * 14.5 + 1.5 + dx
        for (a, l) in [(-160.0, 13.0), (-125, 11), (-55, 11), (-20, 13), (-90, 8)] as [(Double, Double)] {
            for k in 0..<Int(l / 2) {
                let r = CGFloat(k * 2), ang = (a + sin(t * 0.8) * 3) * .pi / 180
                p.px(tx + r * CGFloat(cos(ang)), 24 + r * CGFloat(-sin(ang)) * 0.6 - CGFloat(k * k) * 0.12, 2.5, 1.6, 0x3F7A34)
            }
        }
    }

    // MARK: Tea village: young cherry trees on the left, a big cherry tree, the tea house, the koi pond,
    // the pavilion with a bamboo grove around it, the tea brazier. Seasons apply.

    private static func village(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -1, 1004, 1, 0x8C9A6A, 0.35)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        sakura(p, x0 + 95, 12, 7, w.season, t + 3)                                // one more young tree
        // Tall: a big cherry tree.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        sakura(p, tx + dx, 13, 14, w.season, t)
        if w.season == .spring { drift(p, tx + 6, t + 2.7, 0xFCE0EA) }
        if w.season == .spring, let n = w.nest { nest(p, tx - 17, n, t) }
        if w.inside == .tree && w.peek { face(p, tx - 5 + dx, 16) }
        // Home: the tea house.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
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
        let rc = x0 + X[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 4, 0, half * 2 + 8, 3, 0x24476A); p.px(rc - half, 0.5, half * 2, 2.5, 0x2E5A84)
        for i in 0..<3 {
            let kx = rc - half + 10 + (CGFloat(i) * 31 + CGFloat(t * (4 + Double(i)))).truncatingRemainder(dividingBy: half * 2 - 20)
            p.px(kx, 1, 4, 1.5, i == 1 ? 0xF4F1EA : 0xE8663D); p.px(kx + (i == 1 ? 3 : 1), 1, 1.5, 1.5, 0xE8663D)
        }
        walkway(p, rc, deck: 0x9A9690, post: 0x6E6A64, steps: 0x8A8680)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 0.8, 0x9CC6E8, 0.8 * (1 - CGFloat(r))) }
        // The pavilion, in a bamboo grove.
        let sc = x0 + X[.tent]!, door = sc - 11, sd = shake(w, .tent)
        for (bx, h) in [(-44.0, 24.0), (-37, 20), (32, 23), (39, 26), (46, 19)] as [(CGFloat, CGFloat)] {
            p.px(sc + bx, 0, 2.2, h, 0x5E8A3A)
            for j in stride(from: 4, to: Int(h), by: 5) { p.px(sc + bx, CGFloat(j), 2.2, 0.7, 0x4A6E2E) }
            let sw = CGFloat(sin(t * 0.8 + Double(bx))) * 0.5
            p.px(sc + bx + 2 + sw, h - 5, 5, 1.3, 0x6E9E46); p.px(sc + bx - 4 + sw, h - 9, 4.5, 1.3, 0x6E9E46)
        }
        for (bx, h) in [(-40.5, 6.0), (35.5, 5), (43, 7)] as [(CGFloat, CGFloat)] {
            p.px(sc + bx, 0, 1.6, h, 0x7AAA4A); p.px(sc + bx + 1, h - 2, 2.4, 1, 0x8FC05A)
        }
        p.px(sc - 22, 0, 44, 3, 0x6A4A32)
        for px in [sc - 21, sc - 1, sc + 19] { p.px(px, 3, 2, 12, 0x8C2A22) }
        p.poly([(sc - 28 + sd, 15), (sc + 28 + sd, 15), (sc + 16 + sd, 21), (sc - 16 + sd, 21)], 0x3A3A44)
        p.px(sc - 2 + sd, 21, 4, 3, 0x3A3A44)
        if w.season == .winter { p.px(sc - 14 + sd, 20.5, 28, 1, snow, snowA) }
        p.px(door - 6, 3, 12, 10, 0x2A2420, 0.6)
        sleepState(p, door, w, t, top: 18)
        // Warm spot: a clay brazier with a kettle and steam.
        let fc = x0 + X[.campfire]!, bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1
        p.px(fc - 9, 0, 18, 9, 0x8A5A3A); p.px(fc - 10, 9, 20, 2, 0x6A4228)
        p.px(fc - 6, 3, 12, 4, 0xF2A33C, bright ? 0.9 : dimFlameAlpha)
        p.px(fc - 5, 11, 10, 6, 0x3A3A3A); p.px(fc + 5, 13, 4, 1.5, 0x3A3A3A); p.px(fc - 2, 17, 4, 1, 0x3A3A3A)
        for j in 0..<3 {
            let u = (t * 0.5 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(fc + 8 + CGFloat(u * 6), 15 + CGFloat(u * 10), 2, 1.5, 0xC9C4BD, 0.6 * (1 - CGFloat(u)))
        }
    }

    // MARK: Wild west (a frontier homestead): far mountains, a windmill pump, a two-storey clapboard house,
    // a hitching rail and trough, a covered wagon, a campfire with a coffee pot.

    private static func western(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -1, 1004, 1, 0xA88A5A, 0.4)
        // Far off: red-rock mesas and buttes, faint.
        for (mx, mw, mh, top) in [(10.0, 70.0, 11.0, 50.0), (130, 30, 16, 14), (230, 110, 9, 80), (420, 26, 18, 12), (520, 90, 12, 64),
                                  (660, 40, 15, 22), (740, 120, 10, 90), (900, 34, 17, 16), (950, 60, 9, 44)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            let x = x0 + mx
            p.poly([(x, 0), (x + mw, 0), (x + mw - (mw - top) / 2, mh), (x + (mw - top) / 2, mh)], 0x7A4030, 0.3)
            p.px(x + (mw - top) / 2, mh - 1.2, top, 1.2, 0x8A4A32, 0.35)
            p.px(x + (mw - top) / 2 + 2, mh * 0.55, top * 0.6, 0.6, 0x4A2A20, 0.3)
        }
        for i in 0..<9 {                                                 // a telegraph line along the back
            let px = x0 + 20 + CGFloat(i) * 120
            p.px(px, 0, 1, 18, 0x4A3A2A, 0.55); p.px(px - 3, 16, 7, 0.8, 0x4A3A2A, 0.55)
            if i < 8 { p.c.setStrokeColor(rgb(0x4A3A2A).copy(alpha: 0.4)!); p.c.setLineWidth(0.4)
                p.c.move(to: CGPoint(x: px + 3, y: p.groundY - 16.5)); p.c.addQuadCurve(to: CGPoint(x: px + 117, y: p.groundY - 16.5), control: CGPoint(x: px + 60, y: p.groundY - 13)); p.c.strokePath() }
        }
        // The mine railway: rails and ties from the gold mine to the right edge.
        let mc = x0 + X[.mine]!
        for k in stride(from: mc - 4, to: x0 + 1004, by: 5) { p.px(k, -0.4, 2.4, 0.8, 0x4A3220, 0.8) }
        p.px(mc - 4, 0.4, x0 + 1004 - mc + 4, 0.5, 0x8A8E96, 0.8)
        // The gold mine: a rocky hill, a dark mouth framed with timber, a lamp; the train goes in here.
        p.c.setFillColor(rgb(0x7A5A3A)); p.c.fillEllipse(in: CGRect(x: mc - 28, y: p.groundY - 22, width: 56, height: 44))
        p.c.setFillColor(rgb(0x8A6A44)); p.c.fillEllipse(in: CGRect(x: mc - 20, y: p.groundY - 18, width: 26, height: 20))
        for (rx, ry) in [(-20.0, 4.0), (12, 9), (-8, 15), (18, 3)] as [(CGFloat, CGFloat)] { p.px(mc + rx, ry, 4, 2, 0x5A4228) }
        p.px(mc - 9, 0, 18, 14, 0x0A0806)
        if let s = w.surprise, s.kind == .train {
            p.c.saveGState(); p.c.clip(to: CGRect(x: mc - 9, y: 0, width: 2000, height: p.groundY + 2))
            mineTrain(p, x0 + s.x, t); p.c.restoreGState()
            p.px(mc - 9, 0, 18, 14, 0x0A0806, 0.75)                     // the train fades into the dark
        }
        p.px(mc - 11, 0, 2.2, 15, 0x6A4A2A); p.px(mc + 8.8, 0, 2.2, 15, 0x6A4A2A); p.px(mc - 12, 14, 24, 2.4, 0x5A3A20)
        p.px(mc - 12, 16.2, 24, 0.5, 0x3A2818)
        p.px(mc + 12, 9, 0.6, 3, 0x3A3A3A); p.px(mc + 11.2, 6.5, 2.2, 2.6, 0xF2C14E, 0.55 + 0.2 * CGFloat(sin(t * 3)))   // lamp
        if let m = w.mineT, fmod(m, mineCycle) < mineSwings, fmod(fmod(m, mineCycle), 0.72) > 0.58 {                         // chips fly off the rock
            let u = CGFloat((fmod(fmod(m, mineCycle), 0.72) - 0.58) / 0.14)
            for k in 0..<4 { p.px(mc + 16 + CGFloat(k) * 1.5 * u, 6 + CGFloat(k) * 1.6 * u, 1, 1, k == 1 ? 0xF2C14E : 0xA88A5A) }
        }
        // Tall: a railroad water tower: a wooden tank with iron bands on a trestle, a spout.
        let wx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        for lx in [wx - 8, wx + 6] { p.px(lx + dx, 0, 2, 14, 0x5A3A20) }
        p.poly([(wx - 7 + dx, 1), (wx - 5.5 + dx, 1), (wx + 7 + dx, 12), (wx + 5.5 + dx, 12)], 0x6A4A2A)
        p.poly([(wx + 7 + dx, 1), (wx + 5.5 + dx, 1), (wx - 7 + dx, 12), (wx - 5.5 + dx, 12)], 0x6A4A2A)
        p.px(wx - 10 + dx, 14, 20, 1.2, 0x5A3A20)
        p.px(wx - 9 + dx, 15.2, 18, 10, 0x8A6038); for k in stride(from: -8.0, to: 9.0, by: 2.5) { p.px(wx + CGFloat(k) + dx, 15.2, 0.4, 10, 0x6A4A2A) }
        for y in [17.0, 22.0] as [CGFloat] { p.px(wx - 9 + dx, y, 18, 0.8, 0x3A3A3A) }
        p.poly([(wx - 10 + dx, 25), (wx + 10 + dx, 25), (wx + dx, 29)], 0x5A4A42)
        p.px(wx + 9 + dx, 16, 4, 1, 0x3A3A3A); p.px(wx + 12 + dx, 13, 1, 3, 0x3A3A3A)
        if w.inside == .tree && w.peek { face(p, wx - 4 + dx, 26, w: 8, h: 3) }
        // A cattle skull on a stake by the trail: cracked bone, deep black eye holes, one horn broken off,
        // a long snout with bared teeth, a crow perched on top now and then.
        let sk = x0 + 640, bone = UInt32(0xE0D6C2), shade = UInt32(0xB8AC96)
        p.px(sk - 0.6, 0, 1.4, 9, 0x4A3220); p.px(sk - 2, 0, 4, 0.8, 0x3A2818)
        p.px(sk - 4, 9, 8, 5, bone); p.px(sk - 3, 6, 6, 3, bone); p.px(sk - 2, 4, 4, 2, bone); p.px(sk - 4, 9, 8, 0.8, shade)
        p.px(sk - 3.4, 10.4, 2.4, 2.6, 0x0A0606); p.px(sk + 1, 10.4, 2.4, 2.6, 0x0A0606)                   // eye holes
        p.px(sk - 2.4, 11.4, 0.6, 0.6, 0xB8302A, 0.35 + 0.25 * CGFloat(sin(t * 0.7))); p.px(sk + 2, 11.4, 0.6, 0.6, 0xB8302A, 0.35 + 0.25 * CGFloat(sin(t * 0.7)))
        p.px(sk - 1.2, 6.6, 0.8, 1.4, 0x0A0606); p.px(sk + 0.4, 6.6, 0.8, 1.4, 0x0A0606)                   // nostrils
        for k in 0..<4 { p.px(sk - 1.8 + CGFloat(k) * 1.1, 4, 0.6, 0.9, 0xF4ECDC) }                       // teeth
        p.px(sk + 0.5, 12.6, 0.4, 1.4, shade); p.px(sk + 0.9, 13.4, 1.2, 0.4, shade); p.px(sk - 3, 7.2, 0.4, 1.6, shade)   // cracks
        p.px(sk - 10, 12.5, 6, 1.4, bone); p.px(sk - 11.5, 13.5, 1.6, 2.4, bone); p.px(sk - 12, 15.6, 1.2, 1.4, shade)   // horn
        p.px(sk + 4, 12.5, 3.5, 1.4, bone); p.px(sk + 7.2, 12.4, 0.8, 1.6, shade)                                       // broken horn
        if Int(t / 20) % 3 == 0 {                                                                                        // a crow
            p.px(sk - 2, 14, 4, 2.4, 0x1A1A20); p.px(sk + 1.6, 15.6, 1.8, 1.6, 0x1A1A20); p.px(sk + 3.2, 16, 1, 0.6, 0x5A5A50)
            p.px(sk - 3.6, 14.6, 1.8, 0.8, 0x1A1A20); p.px(sk + 2.2, 16.4, 0.5, 0.5, 0xC9C4BD)
        }
        // A gunsmith's armory cabinet: a tall wooden case with four rifles standing, two revolvers hanging, ammo
        // boxes below and a crossed-rifles sign on top (no words).
        let ac = x0 + 400
        p.px(ac - 13, 0, 26, 20, 0x5A3A20); p.px(ac - 11.5, 6, 23, 12.5, 0x2A1A10); p.px(ac - 13, 20, 26, 1.4, 0x6A4A2A)
        p.px(ac - 11.5, 5, 23, 1, 0x6A4A2A)
        for k in 0..<4 {
            let rx = ac - 9.5 + CGFloat(k) * 4.2
            p.px(rx, 6.5, 2, 3.5, 0x8A5A2A); p.px(rx + 0.6, 10, 0.9, 7.5, 0x5A5E66); p.px(rx + 0.4, 17, 1.3, 0.6, 0x8A8E96)
        }
        p.px(ac + 5.5, 12, 3.4, 1.8, 0x5A5E66); p.px(ac + 5.5, 10.5, 1.4, 1.6, 0x8A5A2A)                                      // revolvers
        p.px(ac + 5.5, 15.5, 3.4, 1.8, 0x5A5E66); p.px(ac + 5.5, 14, 1.4, 1.6, 0x8A5A2A)
        for k in 0..<3 { p.px(ac - 11 + CGFloat(k) * 7.5, 0.6, 6, 3.8, k == 1 ? 0x8A6A3A : 0x7A5A30); p.px(ac - 9.5 + CGFloat(k) * 7.5, 2, 3, 1, 0xC9A25A) }
        p.px(ac - 7, 21.4, 14, 5, 0x6A4A2A); p.px(ac - 6, 22.4, 12, 3, 0xC9B48A)                                               // the sign
        p.c.setStrokeColor(rgb(0x3A2818)); p.c.setLineWidth(0.7)
        p.c.move(to: CGPoint(x: ac - 4, y: p.groundY - 22.8)); p.c.addLine(to: CGPoint(x: ac + 4, y: p.groundY - 25.2)); p.c.strokePath()
        p.c.move(to: CGPoint(x: ac - 4, y: p.groundY - 25.2)); p.c.addLine(to: CGPoint(x: ac + 4, y: p.groundY - 22.8)); p.c.strokePath()
        // Saguaros and a prickly pear in the open (behind Claude).
        for (cx, h) in [(455.0, 17.0), (700, 14)] as [(CGFloat, CGFloat)] {
            let x = x0 + cx
            p.px(x - 1.6, 0, 3.2, h, 0x4E7A3A); p.px(x - 0.4, 0, 0.8, h, 0x5E8A46)
            p.px(x - 6, h * 0.45, 4.4, 2.4, 0x4E7A3A); p.px(x - 6, h * 0.45, 2.4, h * 0.35, 0x4E7A3A)
            p.px(x + 1.6, h * 0.6, 4, 2.2, 0x4E7A3A); p.px(x + 3.4, h * 0.6, 2.2, h * 0.3, 0x4E7A3A)
            p.px(x - 1.2, h, 2.4, 0.8, 0xE8668C, 0.8)
        }
        let pp = x0 + 610
        for (bx, by) in [(-3.0, 0.0), (1.5, 1.5), (-1, 4.5)] as [(CGFloat, CGFloat)] {
            p.c.setFillColor(rgb(0x5E8A46)); p.c.fillEllipse(in: CGRect(x: pp + bx - 2.4, y: p.groundY - by - 5, width: 4.8, height: 5))
        }
        p.px(pp - 1.4, 9, 1.4, 1.2, 0xC8305A); p.px(pp + 2.4, 6.4, 1.4, 1.2, 0xC8305A)
        // The bathtub: a wooden tub with iron hoops, a stool with soap beside it.
        let tc = x0 + X[.tub]!, td = shake(w, .tub)
        if !w.bathing { tubFront(p, tc + td, t) } else { p.px(tc - 11, 0, 22, 9, 0x5A3A20) }
        p.px(tc + 15, 0, 1, 4, 0x6A4A2A); p.px(tc + 20, 0, 1, 4, 0x6A4A2A); p.px(tc + 14, 4, 8, 1, 0x7A5A3A); p.px(tc + 16, 5, 3, 1.4, 0xE8C8D8)
        // A horse tied to a post by the wagon: it swishes its tail and now and then lowers its head to graze.
        horse(p, x0 + 842, t)
        // A wanted-poster board: blank sketches pinned up (no words).
        let wb = x0 + 500
        p.px(wb - 1, 0, 1.2, 10, 0x5A3A20); p.px(wb + 12, 0, 1.2, 10, 0x5A3A20); p.px(wb - 2, 9, 16, 9, 0x6A4A2A); p.px(wb - 2.5, 17.6, 17, 1.2, 0x4A3020)
        for (i, (px2, py)) in [(0.0, 10.5), (5.5, 11.5), (9, 10)].enumerated() {
            p.px(wb + px2, py, 4.2, 5.5, i == 1 ? 0xD8C8A0 : 0xE8DCC0)
            p.px(wb + px2 + 1.2, py + 2.6, 1.8, 1.8, 0x6A5A4A); p.px(wb + px2 + 0.8, py + 1.2, 2.6, 0.9, 0x6A5A4A); p.px(wb + px2 + 1.8, py + 4.8, 0.6, 0.6, 0xB8302A)
        }
        // Home: a two-storey clapboard house with a porch, a rocking chair, a lantern and a stone chimney.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 22, 0xB89A70)
        for y in stride(from: 1.5, to: 22.0, by: 1.8) { p.px(hx + 4, CGFloat(y), 56, 0.4, 0x9A7A52) }
        p.poly([(hx + 1, 22), (hx + 63, 22), (hx + 46, 28.5), (hx + 18, 28.5)], 0x5A4A42)
        for k in 0..<6 { p.px(hx + 6 + CGFloat(k) * 9, 23.5 + CGFloat(k % 2), 6, 0.5, 0x4A3C35) }
        p.px(hx + 52, 18, 5, 12, 0x8A8680); for y in stride(from: 19.0, to: 30.0, by: 2.5) { p.px(hx + 52, CGFloat(y), 5, 0.5, 0x6E6A64) }
        p.px(hx, 11, 64, 1.6, 0x6A4A2A); for px in [hx + 1, hx + 25, hx + 61] { p.px(px, 0, 1.2, 11, 0x6A4A2A) }   // porch
        p.px(hx, 0, 64, 1, 0x7A5A3A)
        for (i, ux) in [hx + 30, hx + 44, hx + 8].enumerated() {      // upstairs windows
            p.px(ux, 14, 7, 5.5, 0x4A3020); p.px(ux + 0.8, 14.8, 5.4, 4, i == 2 && Int(t * 0.1) % 2 == 0 ? 0xF2C14E : 0x1C2430, i == 2 ? 0.7 : 1)
        }
        p.px(hx + 12 + hd, 0, 10, 10, w.doorOpen ? 0x1A1210 : 0x5A3A20)
        for wx2 in [hx + 30, hx + 44] { p.px(wx2, 3, 10, 6, 0x4A3020); p.px(wx2 + 1, 4, 8, 4, 0x1C2430); p.px(wx2 + 4.5, 4, 1, 4, 0x4A3020) }
        homeState(p, hx, w, t, windows: [30, 44], wy: 2.5, chimney: (52, 29))
        let rk = CGFloat(sin(t * 1.2)) * 0.6                            // the rocking chair
        p.px(hx + 50 + rk, 3, 5, 1, 0x5A3A20); p.px(hx + 54 + rk, 3, 1, 6, 0x5A3A20); p.px(hx + 49, 0.5, 7, 0.8, 0x5A3A20)
        p.px(hx + 23, 8, 1.6, 2, 0xF2C14E, 0.5 + 0.2 * CGFloat(sin(t * 3)))   // porch lantern
        // Sleeping spot: a covered wagon.
        let sc = x0 + X[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 22 + sd, 4, 44, 5, 0x7A5230)
        p.poly([(sc - 22 + sd, 9), (sc + 22 + sd, 9), (sc + 20 + sd, 20), (sc - 20 + sd, 20)], 0xE8DCC0)
        for k in 0..<4 { p.px(sc - 15 + CGFloat(k) * 10 + sd, 9, 1, 11, 0xC9BCA0) }
        for wx2 in [sc - 14, sc + 14] { p.px(wx2 - 4, 0, 8, 8, 0x3A2414); p.px(wx2 - 3, 1, 6, 6, 0x7A5230); p.px(wx2 - 0.5, 3.5, 1, 1, 0x3A2414) }
        p.px(door - 6, 9, 12, 9, 0x2A2420)
        sleepState(p, door, w, t, top: 18)
        // Warm spot: a campfire with a coffee pot on a tripod.
        let fc = x0 + X[.campfire]!
        campfire(p, fc, w, t)
        p.px(fc - 10, 0, 1, 24, 0x4A3020); p.px(fc + 9, 0, 1, 24, 0x4A3020); p.px(fc - 10, 23, 20, 1, 0x4A3020)
        p.px(fc - 3, 19, 6, 4, 0x5A6670); p.px(fc + 3, 20.5, 2, 1, 0x5A6670)
    }

    /// The tub's front: drawn in front of Claude while it bathes, so only its top half shows; bubbles on top.
    static func tubFront(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x - 12, 0, 24, 9, 0x8A5A2A); p.px(x - 12.5, 8.4, 25, 1.2, 0x6A4228)
        for k in stride(from: -10.0, to: 12.0, by: 4.0) { p.px(x + CGFloat(k), 0, 0.5, 8.4, 0x6A4228) }
        for y in [2.0, 6.0] as [CGFloat] { p.px(x - 12, y, 24, 0.9, 0x4A4E56) }
        for k in 0..<5 {
            let u = (t * 0.4 + Double(k) / 5).truncatingRemainder(dividingBy: 1)
            p.c.setFillColor(rgb(0xF4F1EA).copy(alpha: 0.85 * (1 - CGFloat(u)))!)
            p.c.fillEllipse(in: CGRect(x: x - 10 + CGFloat(k) * 4.6, y: p.groundY - 10.5 - CGFloat(u) * 5, width: 2.6, height: 2.6))
        }
        p.px(x - 11, 9.6, 22, 1, 0xF4F1EA, 0.9)                                                       // foam
    }

    /// A little steam engine pulling three ore carts, chuffing smoke.
    private static func mineTrain(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x, 1, 16, 7, 0x2A2A30); p.px(x + 10, 1, 7, 11, 0x3A3A42); p.px(x + 10.5, 7.5, 5, 2.6, 0xF2C14E, 0.6)   // engine, cab
        p.px(x + 2, 8, 2.4, 4, 0x2A2A30); p.px(x + 1.4, 12, 3.6, 1.2, 0x2A2A30); p.px(x - 1.5, 1, 2, 2.4, 0x8A2A22)  // stack, cowcatcher
        p.px(x + 1, 3.6, 15, 0.6, 0xC9A25A)
        for wx in [x + 3, x + 8, x + 13] { p.c.setFillColor(rgb(0x5A1A16)); p.c.fillEllipse(in: CGRect(x: wx - 1.6, y: p.groundY - 3.2, width: 3.2, height: 3.2)) }
        for k in 0..<3 {
            let cx = x + 19 + CGFloat(k) * 11
            p.px(cx, 1.4, 9, 4.5, 0x6A4A2A); p.px(cx + 0.5, 5.9, 8, 1.4, 0xC9A25A); p.px(cx + 2, 7, 2, 1, 0xE8C23D)
            for wx in [cx + 2, cx + 7] { p.c.setFillColor(rgb(0x2A2A30)); p.c.fillEllipse(in: CGRect(x: wx - 1.3, y: p.groundY - 2.6, width: 2.6, height: 2.6)) }
            p.px(cx - 2, 2.4, 2, 0.6, 0x3A3A3A)
        }
        for j in 0..<4 {
            let u = (t * 0.9 + Double(j) / 4).truncatingRemainder(dividingBy: 1)
            p.px(x + 2.5 + CGFloat(u) * 12, 13 + CGFloat(u) * 8, 3 + CGFloat(u) * 3, 2, 0xC9C4BD, 0.5 * (1 - CGFloat(u)))
        }
    }

    /// A brown horse standing by a tie post.
    private static func horse(_ p: Pen, _ x: CGFloat, _ t: Double) {
        let graze = fmod(t, 14) > 10, tail = CGFloat(sin(t * 2.2)) * (fmod(t, 5) < 1.5 ? 1.2 : 0.3)
        p.px(x + 19, 0, 1.4, 9, 0x5A3A20); p.px(x + 18.4, 8.4, 2.6, 0.8, 0x4A3020)                       // tie post
        for lx in [x - 9, x - 6, x + 5, x + 8] { p.px(lx, 0, 1.8, 7, 0x6A3A20); p.px(lx - 0.2, 0, 2.2, 1, 0x2A1A10) }
        p.c.setFillColor(rgb(0x8A4A26)); p.c.fillEllipse(in: CGRect(x: x - 11, y: p.groundY - 13, width: 23, height: 7.5))
        p.px(x - 7, 9.4, 12, 1, 0xA85A30, 0.6)
        let hy: CGFloat = graze ? 3 : 0
        p.poly([(x + 8, 11), (x + 11, 9), (x + 15, 15 - hy), (x + 12.5, 16.5 - hy)], 0x8A4A26)               // neck
        p.px(x + 12, 14 - hy, 6.5, 3, 0x8A4A26); p.px(x + 17, 14.2 - hy, 1.5, 1.6, 0x6A3A20)                   // head, muzzle
        p.px(x + 13.4, 16.6 - hy, 1, 1.4, 0x6A3A20); p.px(x + 14.4, 15.6 - hy, 0.8, 0.8, 0x1A1410)             // ear, eye
        p.poly([(x + 9, 11), (x + 12.5, 16.5 - hy), (x + 11.5, 17 - hy), (x + 7.5, 12)], 0x2A1A10)              // mane
        p.poly([(x - 11, 10.5), (x - 12, 10), (x - 14.5 + tail, 3), (x - 12.5 + tail, 3.2)], 0x2A1A10)          // tail
        p.px(x + 17, 13.5 - hy, 2.2, 0.5, 0x4A3020); p.px(x + 19, 8.8, 0.5, 5, 0x4A3020, 0.7)                   // rope to the post
        p.px(x - 4, 12, 7, 2, 0x5A3A20); p.px(x - 3, 13.4, 5, 0.8, 0x7A5A3A)                                    // saddle blanket
    }

    // MARK: Dino jungle: rainforest plants on the left, a cycad, a hut on stilts, a swamp with a log bridge,
    // an old temple with a glowing shrine on top, a campfire.

    private static func jungle(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -1, 1004, 1, 0x5A7A3A, 0.4)
        let vx = x0 + 480                                               // a far volcano with a slow puff
        p.poly([(vx - 30, 0), (vx + 30, 0), (vx + 6, 16), (vx - 6, 16)], 0x4A3A30, 0.3)
        let u = (t / 8).truncatingRemainder(dividingBy: 1)
        p.px(vx - 4 + CGFloat(u * 8), 17 + CGFloat(u * 10), 6 + CGFloat(u * 6), 3, 0x8E8A86, 0.3 * (1 - CGFloat(u)))
        // Rainforest floor on the left: grass tufts, broad-leaf plants, flowers.
        for i in 0..<14 {
            let gx = x0 + 6 + CGFloat(i) * 9, h = 2 + CGFloat((i * 5) % 4)
            p.px(gx, 0, 0.8, h, 0x4E8E40); p.px(gx + 1.2, 0, 0.8, h + 1, 0x3F7A34); p.px(gx + 2.4, 0, 0.8, h - 0.5, 0x5E9A45)
        }
        for (bx, r) in [(78.0, 7.0), (112, 6), (138, 5)] as [(CGFloat, CGFloat)] {
            let sw = CGFloat(sin(t * 0.7 + Double(bx))) * 0.4
            p.c.setFillColor(rgb(0x2F6A2E)); p.c.fillEllipse(in: CGRect(x: x0 + bx - r + sw, y: p.groundY - r - 2, width: r * 2, height: r * 0.9))
            p.c.setFillColor(rgb(0x3F7A34)); p.c.fillEllipse(in: CGRect(x: x0 + bx - r * 0.6 + sw, y: p.groundY - r * 1.5 - 2, width: r * 1.3, height: r * 0.7))
            p.px(x0 + bx - 0.4, 0, 0.8, r * 0.5, 0x2A5A28)
        }
        for (fx, col) in [(70.0, 0xE8668C), (96, 0xF2C14E), (124, 0xE8663D), (150, 0xB28BE0)] as [(CGFloat, UInt32)] {
            p.px(x0 + fx, 0, 0.6, 3, 0x3F7A34); p.px(x0 + fx - 0.8, 3, 2, 1.6, col)
        }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Tall: a cycad with fruit.
        let tx = x0 + X[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        for k in 0..<7 { p.px(tx + 14 + dx, CGFloat(k) * 2.6, 6, 2.6, k % 2 == 0 ? 0x6A5A3A : 0x5A4A30) }
        for (a, l) in [(-170.0, 16.0), (-140, 14), (-110, 12), (-70, 12), (-40, 14), (-10, 16)] as [(Double, Double)] {
            for k in 0..<Int(l / 2) {
                let r = CGFloat(k * 2), ang = a * .pi / 180
                p.px(tx + 17 + r * CGFloat(cos(ang)) + dx, 18 + r * CGFloat(-sin(ang)) * 0.7 - CGFloat(k * k) * 0.1, 2.5, 1.8, k % 2 == 0 ? 0x2F6A2E : 0x3F7A34)
            }
        }
        p.px(tx + 15 + dx, 16, 3, 3, 0x8A6A3A); p.px(tx + 18 + dx, 15, 3, 3, 0x7A5A30)
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 16) }
        // Home: a hut on stilts: bamboo walls, a big leaf roof, shuttered windows, flowers, a ladder.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        for sx in [hx + 6, hx + 22, hx + 40, hx + 56] { p.px(sx, 0, 2.5, 4, 0x5A4228) }
        p.px(hx + 2, 3.5, 60, 2, 0x7A5A3A)
        p.px(hx + 4, 5.5, 56, 11, 0xC9A86A); for bx in stride(from: 6.0, to: 60.0, by: 4.0) { p.px(hx + CGFloat(bx), 5.5, 0.6, 11, 0xA8864A) }
        p.poly([(hx - 4, 16), (hx + 68, 16), (hx + 50, 26), (hx + 14, 26)], 0x3F7A34)
        for k in 0..<10 { p.px(hx - 3 + CGFloat(k) * 7.5, 14.5 - CGFloat(k % 2), 3, 2.5, k % 2 == 0 ? 0x4E8E40 : 0x2F6A2E) }
        p.px(hx + 20, 22, 24, 2, 0x5E9A45)
        p.px(hx + 12 + hd, 5.5, 10, 10, w.doorOpen ? 0x1A1210 : 0x6A4A2A)
        for k in 0..<4 { p.px(hx + 14, 0.5 + CGFloat(k) * 1.4, 6, 0.6, 0x5A4228) }; p.px(hx + 13.5, 0, 0.8, 5.5, 0x5A4228); p.px(hx + 20, 0, 0.8, 5.5, 0x5A4228)
        for wx in [hx + 30, hx + 44] {                                  // windows with bamboo blinds
            p.px(wx, 8, 10, 7, 0x6A4A2A); p.px(wx + 1, 9, 8, 5, 0x2A2016)
            for y in stride(from: 9.0, to: 14.0, by: 1.2) { p.px(wx + 1, CGFloat(y) + 2.5, 8, 0.5, 0xC9A86A, 0.8) }
        }
        homeState(p, hx, w, t, windows: [30, 44], wy: 8, chimney: (40, 27))
        for (fx, col) in [(hx + 4.0, 0xE8668C), (hx + 60, 0xF2C14E), (hx + 26, 0xE8663D)] as [(CGFloat, UInt32)] { p.px(fx, 6, 2, 2, col) }
        // A fossil lab in a clearing: a glass culture vat with a dinosaur egg floating in green fluid, and an analyzer.
        let lx = x0 + 600
        p.px(lx - 30, 0, 16, 2, 0x5E6670); p.px(lx - 29, 2, 14, 17, 0x8FE8A8, 0.3)                                  // the vat
        p.px(lx - 30, 2, 0.8, 17, 0xC9CED6); p.px(lx - 14.8, 2, 0.8, 17, 0xC9CED6); p.px(lx - 30, 19, 16, 2, 0x5E6670)
        p.px(lx - 23, 21, 2, 2, 0x6E747A); p.px(lx - 28, 3, 1, 15, 0xDFFAE8, 0.25)                                    // pipe, a shine on the glass
        let fl = CGFloat(sin(t * 0.8)) * 0.8, wob = Int(t * 4) % 12 == 0 ? 0.6 : 0 as CGFloat
        p.c.setFillColor(rgb(0xE8DCC0)); p.c.fillEllipse(in: CGRect(x: lx - 26 + wob, y: p.groundY - 15 - fl, width: 8, height: 10))
        p.px(lx - 24.4 + wob, 9 + fl, 1.6, 1.2, 0x7A9A5A); p.px(lx - 21.4 + wob, 11.5 + fl, 1.4, 1.1, 0x7A9A5A); p.px(lx - 23 + wob, 13 + fl, 1.1, 0.9, 0x7A9A5A)
        for j in 0..<3 { let u = (t * 0.5 + Double(j) / 3).truncatingRemainder(dividingBy: 1); p.px(lx - 27 + CGFloat(j) * 4, 2.5 + CGFloat(u) * 15, 0.9, 0.9, 0xDFFAE8, 0.7 * (1 - CGFloat(u))) }
        p.px(lx - 10, 0, 13, 12, 0x6E747A); p.px(lx - 9, 4, 11, 6.5, 0x15181E)                                          // the analyzer
        p.px(lx - 8, 5 + CGFloat(Int(t * 3) % 5), 9, 0.6, 0x8FE8A8, 0.8); p.px(lx - 8, 8.5, 3, 0.6, 0x8FE8A8, 0.5)
        p.px(lx - 9, 1.5, 2, 1.2, Int(t * 2) % 2 == 0 ? 0xE8C23D : 0x5A4A2A); p.px(lx - 5, 1.5, 2, 1.2, 0x4FD8E8, 0.7); p.px(lx - 10, 12, 13, 1.2, 0x5E6670)
        p.px(lx - 14, 3, 4, 0.8, 0x5E6670)                                                                              // a cable to the vat
        // The temple: mossy stepped stone, a carved band on each tier, a small shrine on top with a slow golden
        // glow (brighter while Claude meditates), torches on the second tier.
        let tc = x0 + X[.temple]!, ts = shake(w, .temple)
        for (i, (hw, y0, h)) in [(25.0, 0.0, 5.0), (20, 5, 5), (15, 10, 4.5), (10, 14.5, 4)].enumerated() {
            p.px(tc - hw + ts, y0, hw * 2, h, i % 2 == 0 ? 0x6E7262 : 0x7A7E6A)
            p.px(tc - hw + ts, y0 + h - 1, hw * 2, 0.7, 0x5A5E4E)
            for bx in stride(from: -hw + 2, to: hw - 2, by: 4) { p.px(tc + bx + ts, y0 + 1.5, 2, 1.4, 0x4E5242) }   // carvings
            p.px(tc - hw + 2 + CGFloat(i * 7 % 11) + ts, y0 + h - 1.4, 5, 1, 0x3F6A34, 0.8)                       // moss
            p.px(tc + hw - 9 - CGFloat(i * 5 % 7) + ts, y0 + 0.3, 4, 0.9, 0x3F6A34, 0.7)
        }
        p.px(tc - 2 + ts, 0, 4, 18.5, 0x5A5E4E, 0.5)                    // the stair up the middle
        for y in stride(from: 1.0, to: 18.0, by: 1.6) { p.px(tc - 2 + ts, CGFloat(y), 4, 0.4, 0x8A8E7A) }
        p.px(tc - 5 + ts, 18.5, 10, 4, 0x6E7262); p.px(tc - 6 + ts, 22.5, 12, 1.4, 0x5A5E4E); p.px(tc - 3 + ts, 23.9, 6, 1, 0x5A5E4E)
        let g = (w.templeGlow ? 0.55 : 0.28) + 0.15 * CGFloat(sin(t * 0.8))
        p.px(tc - 2.5 + ts, 19, 5, 3, 0xF2D08A, g)
        p.c.setFillColor(rgb(0xF2D08A).copy(alpha: g * 0.25)!); p.c.fillEllipse(in: CGRect(x: tc - 9 + ts, y: p.groundY - 27, width: 18, height: 12))
        for side in [-1.0, 1.0] as [CGFloat] {
            let fx = tc + side * 16 + ts, f = CGFloat(abs(sin(t * 7 + Double(side))))
            p.px(fx - 0.5, 10, 1, 3, 0x4A3020); p.px(fx - 1, 13, 2, 1.5 + f, 0xF2A33C, 0.85); p.px(fx - 0.5, 13.5, 1, 1, 0xF7D06B)
        }
        // Warm spot: a campfire.
        campfire(p, x0 + X[.campfire]!, w, t)
    }

    // MARK: Neon city (a cold, rainy megacity): hazy brutalist towers and a giant ziggurat far off, colour-block
    // billboards, a slim neon tower, Claude's concrete apartment, a vending machine, an arcade, a capsule hotel.

    private static func cyber(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -1, 1004, 1, 0x4FD8E8, 0.2)
        p.px(x0, 0, 1004, 10, 0xC87A3A, 0.05); p.px(x0, 0, 1004, 4, 0xC87A3A, 0.05)            // warm haze low down
        let zx = x0 + 560                                                                     // the ziggurat
        for (i, (hw, y0)) in [(70.0, 0.0), (56, 6), (42, 12), (28, 18), (14, 23)].enumerated() {
            p.px(zx - hw, y0, hw * 2, 6, 0x161A26, 0.75)
            if i < 4 { p.px(zx - hw + 4, y0 + 5.2, hw * 2 - 8, 0.4, 0xC87A3A, 0.18) }
        }
        let far: [(CGFloat, CGFloat, CGFloat)] = [(10, 30, 26), (60, 22, 29), (110, 34, 22), (200, 26, 28), (240, 18, 24),
                                                 (690, 28, 27), (740, 40, 23), (850, 24, 29), (900, 36, 25), (960, 30, 28)]
        for (i, (bx, bw, bh)) in far.enumerated() {                    // brutalist slabs: setbacks, a light strip, few windows
            let x = x0 + bx
            p.px(x, 0, bw, bh, 0x1A1E2C, 0.85); p.px(x + 3, bh, bw - 6, 1.5, 0x1A1E2C, 0.85)
            for j in 0..<Int(bw / 8) where (i + j) % 3 == 0 { p.px(x + 3 + CGFloat(j) * 8, bh - 5 - CGFloat((i * j) % 3) * 4, 4, 1, 0xE8C27A, 0.18) }
        }
        for (bx, by, bw, bh, c0, c1) in [(120.0, 12.0, 14.0, 8.0, 0xE84FA8, 0x8A4FE8), (775, 14, 16, 9, 0x4FD8E8, 0x4FE8A8)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32, UInt32)] {
            let k = 0.5 + 0.5 * CGFloat(sin(t / 6 + Double(bx)))       // billboards: soft colour fields, no words
            p.px(x0 + bx, by, bw, bh, c0, 0.18 * k + 0.05); p.px(x0 + bx, by, bw, bh, c1, 0.18 * (1 - k) + 0.05)
        }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Tall: a slim tower with setbacks and a neon seam; Claude climbs to the top ledge.
        let bx = x0 + X[.tree]!, bd = shake(w, .tree, dur: 0.6)
        p.px(bx - 9 + bd, 0, 18, 16, 0x2A2E3A); p.px(bx - 7 + bd, 16, 14, 6, 0x2A2E3A); p.px(bx - 5 + bd, 22, 10, 3, 0x2A2E3A)
        p.px(bx - 10 + bd, 15.6, 20, 0.6, 0x3A3F4A); p.px(bx - 8 + bd, 21.6, 16, 0.6, 0x3A3F4A)
        for (i, (wx, wy)) in [(-6.0, 12.0), (3, 12), (-6, 6), (3, 6), (-4, 18), (2, 18)].enumerated() {
            p.px(bx + CGFloat(wx) + bd, CGFloat(wy), 3, 2, Int(t * 0.2 + Double(i * 3)) % 5 == 0 ? 0xE8C27A : 0x15161E, 0.8)
        }
        p.px(bx + bd, 25, 0.6, 4, 0x6E747A); p.px(bx - 0.4 + bd, 28.6, 1.4, 0.8, 0xE84F4F, Int(t) % 2 == 0 ? 0.8 : 0.25)
        if w.inside == .tree && w.peek { face(p, bx - 4 + bd, 25, w: 8, h: 4) }
        // Home: a concrete apartment block.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 27, 0x3A3E48)
        for y in [9.0, 18.0] as [CGFloat] { p.px(hx + 4, y, 56, 1, 0x2A2E36) }
        for (i, wx) in [hx + 8, hx + 24, hx + 40].enumerated() {
            p.px(wx, 20, 9, 5, 0x15161E); if Int(t * 0.15 + Double(i)) % 4 == 0 { p.px(wx + 1, 21, 7, 3, 0x9FD8F0, 0.25) }
        }
        p.px(hx + 50, 11, 8, 5, 0x5A5E6A); p.px(hx + 51, 12, 6, 3, 0x3A3E48); p.px(hx + 6, 13, 7, 4, 0x5A5E6A)
        p.px(hx + 53, 13, 2, 1, Int(t * 8) % 2 == 0 ? 0x6E747A : 0x4A505E)
        p.c.setStrokeColor(rgb(0x15161E)); p.c.setLineWidth(0.6)
        p.c.move(to: CGPoint(x: hx + 60, y: p.groundY - 25)); p.c.addQuadCurve(to: CGPoint(x: hx + 86, y: p.groundY - 22), control: CGPoint(x: hx + 73, y: p.groundY - 17))
        p.c.strokePath()
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x0A0C12 : 0x5A5E6A); p.px(hx + 13 + hd, 12, 8, 0.6, 0x4FD8E8, 0.5)
        p.px(hx + 23.5, 6, 1.5, 2, Int(t * 2) % 2 == 0 ? 0x8FE8A8 : 0x3A5A40)
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x15161E); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (40, 27))
        for j in 0..<3 {
            let u = (t * 0.35 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(hx + 16 + CGFloat(u * 6), 27 + CGFloat(u) * 3, 3, 1.5, 0x8A8E96, 0.35 * (1 - CGFloat(u)))
        }
        // The vending machine.
        let vc = x0 + X[.vending]!, vs = shake(w, .vending)
        p.px(vc - 8 + vs, 0, 16, 24, 0x2A3A5A); p.px(vc - 7 + vs, 7, 11, 15, 0x4FD8E8, 0.22)
        for r in 0..<3 { for k in 0..<3 { p.px(vc - 6 + CGFloat(k) * 3.5 + vs, 9 + CGFloat(r) * 4.5, 2, 3, [0xE84FA8, 0xE8C23D, 0x8FE8A8][(r + k) % 3], 0.75) } }
        p.px(vc + 5 + vs, 12, 1.5, 3, 0x9AA2AC); p.px(vc - 6 + vs, 2, 12, 3, 0x15161E)
        if let v = w.vendT, v > 1.0 && v < 1.9 { p.px(vc - 2, 2.5, 4, 2, 0x4FD8E8) }
        // The arcade cabinet.
        let ac = x0 + X[.arcade]!, ash = shake(w, .arcade)
        p.px(ac - 10 + ash, 0, 20, 24, 0x1E2230); p.px(ac - 10 + ash, 21, 20, 3, 0xE84FA8, 0.55)
        p.px(ac - 8 + ash, 11, 16, 9, 0x0A0C12)
        let fast = w.arcadeOn ? 8.0 : 1.5
        for k in 0..<5 {
            let gx = ac - 7 + CGFloat((Int(t * fast) + k * 3) % 14), gy = 12 + CGFloat((k * 5 + Int(t * fast / 2)) % 7)
            p.px(gx + ash, gy, 1.5, 1.5, [0x8FE8A8, 0xE8C23D, 0x4FD8E8][k % 3], w.arcadeOn ? 0.9 : 0.45)
        }
        p.px(ac - 9 + ash, 7, 18, 3, 0x2A2E3A); p.px(ac - 4 + ash, 10, 1, 2, 0x9AA2AC); p.px(ac + 2 + ash, 9.5, 2, 1, 0xE8463D)
        // The capsule hotel.
        let sc = x0 + X[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 28 + sd, 0, 56, 20, 0x3A3F4A); p.px(sc - 28 + sd, 10, 56, 0.8, 0x2A2E3A)
        for (i, (cx, cy)) in [(door, 1.0), (sc + 11, 1), (door, 11), (sc + 11, 11)].enumerated() {
            p.px(cx - 10, CGFloat(cy), 20, 8, 0x5A5E6A); p.px(cx - 9, CGFloat(cy) + 0.8, 18, 6.4, 0x15161E)
            p.px(cx - 9, CGFloat(cy) + 0.8, 18, 0.8, 0x4FD8E8, 0.35)
            if i == 3 && Int(t * 0.2) % 2 == 0 { p.px(cx - 7, CGFloat(cy) + 2, 14, 3.5, 0xE8C23D, 0.25) }
            p.px(cx + 7, CGFloat(cy) + 5.5, 1.2, 1.2, i == 0 ? 0x8FE8A8 : 0xE84FA8, 0.7)
        }
        p.px(sc - 28 + sd, 20, 56, 0.8, 0x4FD8E8, 0.4)
        sleepState(p, door, w, t, top: 20, faceY: 3)
        for i in 0..<6 { p.px(x0 + 380 + CGFloat(i) * 33 + CGFloat(sin(t + Double(i))) * 2, -0.5, 8, 0.8, [0xE84FA8, 0x4FD8E8, 0xE8C23D][i % 3], 0.25) }
    }

    // MARK: Weather for worlds without seasons

    static func themedWeather(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        switch w.theme {
        case .ocean:                                                    // marine snow drifting down, a few bubbles rising
            for i in 0..<16 {
                let u = (t * 0.03 + Double(i) * 0.113).truncatingRemainder(dividingBy: 1)
                p.px(b.minX + CGFloat(i) * 63 + 12 + CGFloat(sin(t * 0.3 + Double(i))) * 4, 30 * CGFloat(1 - u), 0.7, 0.7, 0xC9E0F0, 0.35)
            }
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
        case .ocean:                                                    // a little octopus
            let bob = CGFloat(sin(t * 3)) * 0.5
            p.c.setFillColor(rgb(0xB86AA0)); p.c.fillEllipse(in: CGRect(x: x - 4, y: p.groundY - 9 - bob, width: 8, height: 6))
            for k in 0..<4 {
                let wig = CGFloat(sin(t * 6 + Double(k))) * (moving ? 1 : 0.4) + (k < 2 ? -wag : wag) * 0.3
                p.px(x - 4 + CGFloat(k) * 2.2 + wig, 0, 1.4, 3.5 + bob, 0xA85A90)
            }
            p.px(x - 2, 5.5 + bob, 1.2, 1.2, 0x1A1410); p.px(x + 1, 5.5 + bob, 1.2, 1.2, 0x1A1410)
        case .pirate:                                                   // a crab
            let c: UInt32 = 0xD8503A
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
        let perch = w.theme == .moon ? (treeX + 104, CGFloat(14)) : (treeX + 31, CGFloat(19))   // moon: beside the greenhouse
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
