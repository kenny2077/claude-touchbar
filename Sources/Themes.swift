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
        case .moon:                                                    // a lunar lander: gold foil, four legs, a cabin
            p.px(cx - 15 + dx, 0, 4, 1, 0x9AA2AC); p.px(cx + 11 + dx, 0, 4, 1, 0x9AA2AC)
            p.poly([(cx - 13 + dx, 1), (cx - 9 + dx, 1), (cx - 5 + dx, 6), (cx - 8 + dx, 6)], 0x9AA2AC)
            p.poly([(cx + 13 + dx, 1), (cx + 9 + dx, 1), (cx + 5 + dx, 6), (cx + 8 + dx, 6)], 0x9AA2AC)
            p.px(cx - 9 + dx, 5, 18, 7, 0xC9A24A); p.px(cx - 9 + dx, 8, 18, 1, 0xA8862E); p.px(cx - 7 + dx, 6, 3, 1.5, 0xE8C25A)
            p.poly([(cx - 8 + dx, 12), (cx + 8 + dx, 12), (cx + 6 + dx, 19), (cx - 6 + dx, 19)], 0xC9CED6)
            p.poly([(cx - 3 + dx, 13.5), (cx + 1 + dx, 13.5), (cx - 1 + dx, 17)], 0x1C2430)
            p.px(cx + 3 + dx, 19, 0.8, 3, 0x9AA2AC); p.px(cx + 1.5 + dx, 21.5, 4, 1, 0xC9CED6)
        case .ocean:                                                   // an anemone reef with a clownfish
            for (i, bx) in ([-14, -9, -4, 1, 6, 11] as [CGFloat]).enumerated() {
                for k in 0..<7 {
                    let sway = CGFloat(sin(t * 1.6 + Double(k) * 0.5 + Double(i))) * CGFloat(k) * 0.25
                    p.px(cx + bx + sway + dx, CGFloat(k) * 2, 2, 2, k == 6 ? 0xF2B8C8 : (i % 2 == 0 ? 0xE88FA6 : 0xD9704A))
                }
            }
            p.px(cx - 16 + dx, 0, 32, 3, 0xB86AA0)
            if abs(w.claudeX - cx) > 50 && w.inside != .hedge {        // out swimming; hides when Claude comes close
                let fx = cx + CGFloat(sin(t * 0.9)) * 10, fy = 15 + CGFloat(sin(t * 1.7)) * 2
                p.px(fx, fy, 4, 2.5, 0xF27A2A); p.px(fx + 1.5, fy, 0.8, 2.5, 0xF4F1EA); p.px(fx - 1.5, fy + 0.3, 1.5, 2, 0xF27A2A)
            }
        case .pirate:                                                  // a treasure chest
            p.px(cx - 14 + dx, 0, 28, 12, 0x7A4A22); p.px(cx - 14 + dx, 12, 28, 5, 0x8C5A2A); p.px(cx - 12 + dx, 17, 24, 2, 0x8C5A2A)
            for bx in [cx - 14, cx + 11] { p.px(bx + dx, 0, 3, 17, 0xC9A25A) }
            p.px(cx - 2 + dx, 9, 4, 5, 0xE8C25A)
        case .village:                                                 // a few bamboo stalks with baby shoots between
            for (bx, h) in [(-14.0, 22.0), (-3, 25), (9, 20)] as [(CGFloat, CGFloat)] {
                p.px(cx + bx + dx, 0, 2.5, h, 0x5E8A3A)
                for j in stride(from: 4, to: Int(h), by: 5) { p.px(cx + bx + dx, CGFloat(j), 2.5, 0.8, 0x4A6E2E) }
                p.px(cx + bx + 2 + dx, h - 6, 6, 1.5, 0x6E9E46); p.px(cx + bx - 5 + dx, h - 10, 5, 1.5, 0x6E9E46); p.px(cx + bx + 2 + dx, h - 14, 4, 1.2, 0x6E9E46)
            }
            for (bx, h) in [(-8.5, 7.0), (4, 5), (14, 8)] as [(CGFloat, CGFloat)] {
                p.px(cx + bx + dx, 0, 1.8, h, 0x7AAA4A); p.px(cx + bx + 0.5 + dx, h, 1, 1.5, 0x8FC05A); p.px(cx + bx + 1.5 + dx, h - 3, 2.5, 1, 0x8FC05A)
            }
        case .western:                                                 // two barrels and a wagon wheel leaning on them
            for (bx, by) in [(-13.0, 0.0), (-1, 0)] as [(CGFloat, CGFloat)] {
                p.px(cx + bx + dx, by, 11, 13, 0x7A5230); p.px(cx + bx - 0.5 + dx, by + 2, 12, 9, 0x7A5230)
                for hy in [2.5, 9.5] as [CGFloat] { p.px(cx + bx - 0.5 + dx, by + hy, 12, 1.2, 0x4A505E) }
                p.px(cx + bx + 3 + dx, by, 0.6, 13, 0x5A3A20); p.px(cx + bx + 7 + dx, by, 0.6, 13, 0x5A3A20)
            }
            p.c.setStrokeColor(rgb(0x5A3A20)); p.c.setLineWidth(1.4)
            p.c.strokeEllipse(in: CGRect(x: cx + 6 + dx, y: p.groundY - 16, width: 14, height: 15))
            p.c.setLineWidth(0.8)
            for k in 0..<4 { let a = Double(k) / 4 * .pi; p.c.move(to: CGPoint(x: cx + 13 + dx - 6.5 * CGFloat(cos(a)), y: p.groundY - 8.5 - 7 * CGFloat(sin(a)))); p.c.addLine(to: CGPoint(x: cx + 13 + dx + 6.5 * CGFloat(cos(a)), y: p.groundY - 8.5 + 7 * CGFloat(sin(a)))) }
            p.c.strokePath()
            p.px(cx + 12 + dx, 7.5, 2, 2, 0x5A3A20)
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

    // MARK: Moon outpost (space films): no water, no fire, no ball. Greenhouse, hab, radio dish, rover, rocket.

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
        let bh = x0 + 205
        for j in 0..<12 {
            let a = Double(j) / 12 * 2 * .pi + t * 0.4
            p.px(bh + CGFloat(cos(a)) * 8, 25 + CGFloat(sin(a)) * 2, 1.2, 1, 0xF2B86A, 0.3 + 0.25 * CGFloat(cos(a)))
        }
        p.px(bh - 2, 24, 4, 2, 0x000000)
        for i in 0..<14 { if Int(t * 1.5 + Double(i) * 3) % 5 != 0 { p.px(x0 + CGFloat(i) * 71 + 20, 18 + CGFloat((i * 7) % 11), 0.8, 0.8, 0xE8E8F0, 0.4) } }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Greenhouse dome: glass, rows of crops, a tomato or two; Claude tends it from inside.
        let gx = x0 + X[.tree]!, gd = shake(w, .tree, dur: 0.6)
        p.px(gx - 22, 0, 44, 2, 0x8A929C)
        p.c.setFillColor(rgb(0x9FD8C8).copy(alpha: 0.14)!); p.c.fillEllipse(in: CGRect(x: gx - 20 + gd, y: p.groundY - 17, width: 40, height: 32))
        p.c.setStrokeColor(rgb(0xC9E0F0).copy(alpha: 0.55)!); p.c.setLineWidth(0.8)
        p.c.strokeEllipse(in: CGRect(x: gx - 20 + gd, y: p.groundY - 17, width: 40, height: 32))
        for k in [-10, 0, 10] as [CGFloat] { p.px(gx + k + gd, 2, 0.6, 14 - abs(k) * 0.6, 0xC9E0F0, 0.35) }
        for (i, k) in ([-14, -8, -2, 4, 10] as [CGFloat]).enumerated() {
            let h = 3 + CGFloat(abs(sin(t * 0.8 + Double(i)))) * 0.6
            p.px(gx + k + gd, 2, 4, h, 0x4E8E40); p.px(gx + k + 1 + gd, 2 + h, 2, 1.5, 0x5E9A45)
        }
        p.px(gx - 7 + gd, 4.5, 1.8, 1.8, 0xD8403A); p.px(gx + 6 + gd, 5, 1.8, 1.8, 0xD8403A)
        if w.inside == .tree {
            if w.peek { face(p, gx - 4 + gd, 8, w: 8, h: 4) }
            for j in 0..<3 { p.px(gx + 2 + CGFloat(j) * 2, 7 - CGFloat(Int(t * 6 + Double(j)) % 4), 0.6, 1, 0x9FD8F0, 0.8) }   // watering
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
        if w.dishBusy {                                                 // waves going out to the stars
            for j in 0..<3 {
                let u = CGFloat((t * 0.7 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
                p.c.setStrokeColor(rgb(sig ? 0x8FE8A8 : 0x9FD8F0).copy(alpha: 0.5 * (1 - u))!); p.c.setLineWidth(0.7)
                p.c.addArc(center: CGPoint(x: dc - 6, y: p.groundY - 22), radius: 3 + u * 10, startAngle: .pi * 1.1, endAngle: .pi * 1.6, clockwise: false)
                p.c.strokePath()
            }
        }
        // The rover garage, and the rover (parked, or out with Claude in it).
        let gc = x0 + X[.garage]!, gsh = shake(w, .garage)
        p.px(gc - 24, 0, 48, 12, 0xB8BEC6); p.px(gc - 20, 12, 40, 3, 0xA7AFB8); p.px(gc - 24, 4, 48, 0.8, 0x8A929C)
        p.px(gc - 16 + gsh, 0, 22, 10, w.roverX == nil ? 0x3A4048 : 0x15181E)
        for y in stride(from: 2.0, to: 10.0, by: 2.0) { p.px(gc - 16 + gsh, CGFloat(y), 22, 0.4, 0x5E6670) }
        p.px(gc + 10, 6, 6, 1.5, Int(t) % 3 == 0 ? 0xE8C23D : 0x6A5A2A)
        if let rx = w.roverX { rover(p, x0 + rx, w.roverDir, t, driver: true) }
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
            if r < 4 || r > 38 {                                          // dust at the base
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
        let bob = CGFloat(abs(sin(t * 6))) * 0.4
        p.px(x - 10, 2.5 + bob, 20, 4, 0xC9CED6); p.px(x - 10, 2.5 + bob, 20, 0.8, 0x8A929C)
        for wx in [x - 9, x - 1.5, x + 6] { p.px(wx, 0, 3.5, 3, 0x3A4048); p.px(wx + 1.2, 1, 1, 1, 0x8A929C) }
        let cab = dir < 0 ? x - 8 : x
        p.px(cab, 6.5 + bob, 8, 5, 0x9FC8E8, 0.45)
        if driver { face(p, cab + 0.5, 7 + bob, w: 7, h: 4) }
        p.px(dir < 0 ? x + 7 : x - 8, 6.5 + bob, 0.6, 5, 0x9AA2AC); p.px(dir < 0 ? x + 6.4 : x - 8.6, 11.5 + bob, 1.8, 0.8, 0xE8463D)
    }

    // MARK: Under the sea (ocean adventure): no fishing, no fire, no ball. Reef, kelp, wreck, trench, treasure, clam, vent.

    private static func ocean(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -2, 1004, 33, 0x0B2E50); p.px(x0, 18, 1004, 13, 0x0E3A62, 0.6)        // the sea: deep blue, lighter above
        p.px(x0, -1, 1004, 2, 0xC9B48A, 0.55)                                          // sandy floor
        for i in 0..<5 {                                                // light shafts from above, drifting
            let lx = x0 + CGFloat(i) * 220 + CGFloat(sin(t / 9 + Double(i))) * 30
            p.poly([(lx, 30), (lx + 8, 30), (lx + 22, 8), (lx + 16, 8)], 0x6FB7E8, 0.06)
        }
        if let s = w.surprise, s.kind == .whale {                     // a whale's shadow, far behind
            let wx = x0 + s.x
            p.c.setFillColor(rgb(0x2A4A6A).copy(alpha: 0.22)!)
            p.c.fillEllipse(in: CGRect(x: wx - 40, y: p.groundY - 27, width: 80, height: 12))
            p.poly([(wx + 36, 21), (wx + 54, 27), (wx + 52, 15)], 0x2A4A6A, 0.22)
            p.px(wx - 30, 19, 3, 1.5, 0x9FC8E8, 0.2)
        }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // Kelp, swaying.
        let tx = x0 + X[.tree]! - 17, dx = shake(w, .tree, dur: 0.6)
        for (i, kx) in [6, 12, 18, 25].enumerated() {
            for k in 0..<12 {
                let sway = CGFloat(sin(t * 1.2 + Double(k) * 0.35 + Double(i))) * CGFloat(k) * 0.3
                p.px(tx + CGFloat(kx) + sway + dx, CGFloat(k) * 2, 2.2, 2.2, k % 3 == 0 ? 0x4E8A3A : 0x3F7A34)
                if k % 3 == 1 { p.px(tx + CGFloat(kx) + sway + 2 + dx, CGFloat(k) * 2, 2.5, 1.2, 0x5E9A45) }
            }
        }
        if w.inside == .tree && w.peek { face(p, tx + 12 + dx, 14) }
        // Home: a big spiral seashell house with round windows and a bubbling chimney.
        let hx = x0 + X[.cottage]! - 32, hd = shake(w, .cottage)
        p.c.setFillColor(rgb(0xE8B8A0)); p.c.fillEllipse(in: CGRect(x: hx + 2, y: p.groundY - 24, width: 60, height: 26))
        p.c.setFillColor(rgb(0xF2CDB8)); p.c.fillEllipse(in: CGRect(x: hx + 8, y: p.groundY - 22, width: 46, height: 18))
        for (k, r) in ([10.0, 7, 4.5] as [CGFloat]).enumerated() {                       // the spiral
            p.c.setStrokeColor(rgb(0xC98A78).copy(alpha: 0.8)!); p.c.setLineWidth(0.8)
            p.c.strokeEllipse(in: CGRect(x: hx + 44 - r, y: p.groundY - 15 - r * 0.7 - CGFloat(k), width: r * 2, height: r * 1.4))
        }
        p.poly([(hx + 52, 22), (hx + 56, 27), (hx + 58, 20)], 0xE8B8A0)                  // the shell's tip
        for k in 0..<5 { p.px(hx + 6 + CGFloat(k) * 9, 1, 0.8, 18 - abs(CGFloat(k) - 2) * 3, 0xD9A08A) }
        p.c.setFillColor(rgb(w.doorOpen ? 0x0A1018 : 0x8A5A3A))
        p.c.fill(CGRect(x: hx + 12 + hd, y: p.groundY - 11, width: 10, height: 11)); p.c.fillEllipse(in: CGRect(x: hx + 12 + hd, y: p.groundY - 15, width: 10, height: 8))
        for wx in [hx + 30, hx + 44] {
            p.c.setFillColor(rgb(0xC98A78)); p.c.fillEllipse(in: CGRect(x: wx, y: p.groundY - 15, width: 9, height: 9))
            p.c.setFillColor(rgb(w.lit ? 0xF2C14E : 0x1C3A5A)); p.c.fillEllipse(in: CGRect(x: wx + 1, y: p.groundY - 14, width: 7, height: 7))
        }
        homeState(p, hx, w, t, windows: [30, 44], wy: 6, chimney: (20, 24))
        for j in 0..<3 {                                                                 // bubbles from the chimney
            let u = (t * 0.4 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(hx + 22 + CGFloat(sin(t * 2 + Double(j))) * 1.5, 24 + CGFloat(u) * 6, 1.4, 1.4, 0xBFE0F0, 0.6 * (1 - CGFloat(u)))
        }
        // The deep trench, with an anglerfish's lure moving in the dark.
        let tc = x0 + 600
        p.px(tc - 50, 0, 100, 3, 0x050A12); p.px(tc - 54, 0, 4, 4, 0x4A4440); p.px(tc + 50, 0, 4, 5, 0x4A4440)
        let lx = tc + CGFloat(sin(t / 5)) * 38, ly = 2 + CGFloat(sin(t / 2)) * 0.8
        p.px(lx - 2.5, ly - 1.5, 6, 6, 0xF7D06B, 0.12); p.px(lx, ly, 1.2, 1.2, 0xF7D06B, 0.9)
        p.px(lx - 5, ly - 2, 4, 2.5, 0x1A2430, 0.9)
        // The treasure chest: Claude opens it and the gold glints.
        let cc = x0 + X[.chest]!, cs = shake(w, .chest)
        let open = w.chestT.map { CGFloat(power2Out(seg($0, 0.5, 1.0)) * (1 - seg($0, 3.4, 3.9))) } ?? 0
        p.px(cc - 12 + cs, 0, 24, 9, 0x6A4422); for bx in [cc - 12, cc + 9] { p.px(bx + cs, 0, 3, 9, 0xC9A25A) }
        if open > 0.05 {
            p.px(cc - 10, 7, 20, 3, 0xF2C14E)
            for j in 0..<4 where Int(t * 6 + Double(j * 2)) % 3 == 0 { sparkle(p, cc - 8 + CGFloat(j) * 5, 11 + CGFloat(j % 2) * 2) }
        }
        p.px(cc - 12 + cs, 9 + 4 * open, 24, 4, 0x7A5030); p.px(cc - 2 + cs, 8 + 4 * open, 4, 3, 0xE8C25A)
        if w.inside == .chest && w.peek { face(p, cc - 5, 9, w: 10, h: 4) }
        // The giant clam (sleeping spot): a ridged bottom shell, the lid propped open, a pearl inside.
        let sc = x0 + X[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.c.setFillColor(rgb(0xB88AC8)); p.c.fillEllipse(in: CGRect(x: sc - 23 + sd, y: p.groundY - 9, width: 46, height: 10))
        p.c.saveGState(); p.c.translateBy(x: sc - 21 + sd, y: p.groundY - 6); p.c.rotate(by: -0.42)
        p.c.setFillColor(rgb(0xC9A0D8)); p.c.fillEllipse(in: CGRect(x: 0, y: -20, width: 44, height: 20))
        p.c.setStrokeColor(rgb(0x9A70AA)); p.c.setLineWidth(0.8)
        for k in 0..<6 { let a = Double(k) / 5 * .pi; p.c.move(to: CGPoint(x: 22, y: -2)); p.c.addLine(to: CGPoint(x: 22 - 20 * cos(a), y: -2 - 16 * sin(a))) }
        p.c.strokePath(); p.c.restoreGState()
        p.px(sc - 18 + sd, 3, 34, 3, 0x4A2E5A)                                         // the dark inside
        for k in 0..<7 { p.px(sc - 20 + CGFloat(k) * 6.5 + sd, 0.5, 1, 4, 0x9A70AA) }   // ridges on the bottom shell
        if w.inside != .tent { p.c.setFillColor(rgb(0xF4F1EA).copy(alpha: 0.8 + 0.15 * CGFloat(sin(t)))!); p.c.fillEllipse(in: CGRect(x: sc - 2, y: p.groundY - 6.5, width: 4, height: 4)) }
        sleepState(p, door + 9, w, t, top: 18, faceY: 3)
    }

    private static func sparkle(_ p: Pen, _ x: CGFloat, _ y: CGFloat) {
        p.px(x, y, 1, 3, 0xFFF0B0); p.px(x - 1, y + 1, 3, 1, 0xFFF0B0)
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
        // Sleeping spot: a hammock slung between two palm trees, a lantern on one.
        let sc = x0 + World.fixedX[.tent]!, sd = shake(w, .tent)
        for (i, px) in [sc - 24, sc + 22].enumerated() {
            let lean: CGFloat = i == 0 ? -0.35 : 0.35
            for k in 0..<11 { p.px(px + lean * CGFloat(k * k) * 0.12, CGFloat(k) * 2.2, 3, 2.4, k % 2 == 0 ? 0x7A5A3A : 0x8A6A44) }
            let tx = px + lean * 14.5 + 1.5
            for (a, l) in [(-160.0, 12.0), (-125, 10), (-55, 10), (-20, 12), (-90, 7)] as [(Double, Double)] {
                for k in 0..<Int(l / 2) {
                    let r = CGFloat(k * 2), ang = a * .pi / 180
                    p.px(tx + r * CGFloat(cos(ang)), 24 + r * CGFloat(-sin(ang)) * 0.6 - CGFloat(k * k) * 0.12, 2.4, 1.5, 0x3F7A34)
                }
            }
        }
        for k in 0..<21 { let u = CGFloat(k) / 20; p.px(sc - 20 + u * 40 + sd, 12 - 6 * 4 * u * (1 - u), 2.2, 2.2, k % 4 < 2 ? 0xC8302A : 0xE8D8B0) }
        p.px(sc + 23, 13, 2, 3, w.reading || Int(t) % 6 < 3 ? 0xF2C14E : 0x8A7A4A, 0.8)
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
        // Home: a frontier saloon: tall false front with a stepped top and a blank sign, a porch roof on posts,
        // swinging half doors and a hitching rail.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 16, 0x9A6A3A)
        for y in stride(from: 2.0, to: 16.0, by: 2.5) { p.px(hx + 4, CGFloat(y), 56, 0.5, 0x7A5230) }
        p.px(hx + 6, 16, 52, 9, 0xA8784A); p.px(hx + 14, 25, 36, 2, 0xA8784A); p.px(hx + 26, 27, 12, 1.5, 0xA8784A)
        p.px(hx + 14, 18, 36, 5, 0x5A3A20); p.px(hx + 15, 19, 34, 3, 0x6A4A2A)            // the sign board, no words
        p.px(hx, 12, 64, 2, 0x6A4228); for px in [hx + 2, hx + 31, hx + 60] { p.px(px, 0, 1.5, 12, 0x6A4228) }   // porch
        p.px(hx + 12, 0, 10, 13, w.doorOpen ? 0x1A1210 : 0x2A1A10)
        let swing = w.doorOpen ? 2.0 : 0 as CGFloat
        p.px(hx + 12 + hd - swing, 3, 4.8, 7, 0x7A5230); p.px(hx + 17.2 + hd + swing, 3, 4.8, 7, 0x7A5230)   // batwing doors
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x4A3020); p.px(wx + 1, 7, 8, 6, 0x1C2430) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (52, 28))
        p.px(hx - 10, 0, 1.2, 6, 0x5A3A20); p.px(hx - 3, 0, 1.2, 6, 0x5A3A20); p.px(hx - 11, 5, 9, 1.2, 0x6A4228)   // hitching rail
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
        // Home: a jungle hut on stilts: bamboo walls, a big leafy roof, round windows, flowers, a ladder.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        for sx in [hx + 6, hx + 22, hx + 40, hx + 56] { p.px(sx, 0, 2.5, 4, 0x5A4228) }
        p.px(hx + 2, 3.5, 60, 2, 0x7A5A3A)
        p.px(hx + 4, 5.5, 56, 11, 0xC9A86A); for bx in stride(from: 6.0, to: 60.0, by: 4.0) { p.px(hx + CGFloat(bx), 5.5, 0.6, 11, 0xA8864A) }
        p.poly([(hx - 4, 16), (hx + 68, 16), (hx + 50, 26), (hx + 14, 26)], 0x3F7A34)
        for k in 0..<10 { p.px(hx - 3 + CGFloat(k) * 7.5, 14.5 - CGFloat(k % 2), 3, 2.5, k % 2 == 0 ? 0x4E8E40 : 0x2F6A2E) }   // leaf tips
        p.px(hx + 20, 22, 24, 2, 0x5E9A45)
        p.px(hx + 12 + hd, 5.5, 10, 10, w.doorOpen ? 0x1A1210 : 0x6A4A2A)
        for k in 0..<4 { p.px(hx + 14, 0.5 + CGFloat(k) * 1.4, 6, 0.6, 0x5A4228) }; p.px(hx + 13.5, 0, 0.8, 5.5, 0x5A4228); p.px(hx + 20, 0, 0.8, 5.5, 0x5A4228)
        for wx in [hx + 30, hx + 44] {
            p.c.setFillColor(rgb(0x6A4A2A)); p.c.fillEllipse(in: CGRect(x: wx, y: p.groundY - 15, width: 9, height: 8))
            p.c.setFillColor(rgb(0x1C2430)); p.c.fillEllipse(in: CGRect(x: wx + 1, y: p.groundY - 14, width: 7, height: 6))
        }
        homeState(p, hx, w, t, windows: [30, 44], wy: 7.5, chimney: (40, 27))
        for (fx, col) in [(hx + 4.0, 0xE8668C), (hx + 60, 0xF2C14E), (hx + 26, 0xE8663D)] as [(CGFloat, UInt32)] { p.px(fx, 6, 2, 2, col) }
        // Water: a swamp with a log bridge.
        let rc = x0 + World.fixedX[.river]!, half = World.width[.river]! / 2
        p.px(rc - half - 4, 0, half * 2 + 8, 3, 0x2E4A2A); p.px(rc - half, 0.5, half * 2, 2.5, 0x3A5A30)
        for i in 0..<4 { p.px(rc - half + 8 + CGFloat(i) * 24, 2.4, 4, 1, 0x5E8A3A) }       // lily pads
        walkway(p, rc, deck: 0x7A5A3A, post: 0x5A4228, steps: 0x6A4A30)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 0.8, 0x8AB88A, 0.8 * (1 - CGFloat(r))) }
        // Sleeping spot: an old stepped stone temple with a dark doorway and hanging vines.
        let sc = x0 + World.fixedX[.tent]!, door = sc - 11, sd = shake(w, .tent)
        for (i, (hw, h)) in [(25.0, 6.0), (20, 5), (15, 5), (9, 5)].enumerated() {
            let y = CGFloat([0, 6, 11, 16][i])
            p.px(sc - hw + sd, y, hw * 2, h, i % 2 == 0 ? 0x8A8670 : 0x7A7662)
            for bx in stride(from: -hw + 3, to: hw, by: 6) { p.px(sc + bx + sd, y + h - 0.6, 0.6, 0.6, 0x5E5A4A) }
        }
        p.px(sc - 6 + sd, 21, 12, 2, 0x6E6A56)
        p.px(door - 5, 0, 10, 10, 0x1A1612); p.px(door - 6, 10, 12, 1.5, 0x6E6A56)
        for (vx, vl) in [(-20.0, 6.0), (-8, 9), (12, 7), (19, 5)] as [(CGFloat, CGFloat)] {
            for k in 0..<Int(vl) { p.px(sc + vx + sd + CGFloat(sin(Double(k) + t * 0.5)) * 0.4, 20 - CGFloat(k) * 1.6, 1.2, 1.6, 0x3F7A34) }
        }
        sleepState(p, door, w, t, top: 22)
        // Warm spot: a campfire ringed with big leaves.
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
    }

    // MARK: Neon city (cyberpunk night): no fishing, no fire, no ball. Alley, fire escape, noodle stall, vending
    // machine, arcade, capsule hotel, an elevated railway, flying cars, rain.

    private static func cyber(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        p.px(x0, -1, 1004, 1, 0x4FD8E8, 0.22)
        // Skyline in two depths: far towers dim and varied (spires, stepped tops, antennas, a rooftop ring), nearer ones
        // darker and lower; windows blink slowly. A big hologram koi drifts above the open street.
        let far: [(CGFloat, CGFloat, CGFloat, Int)] = [(8, 18, 16, 0), (40, 12, 22, 1), (88, 26, 14, 2), (150, 14, 19, 3), (205, 20, 24, 0),
            (262, 10, 17, 2), (380, 24, 21, 1), (430, 16, 26, 3), (520, 22, 15, 0), (566, 12, 23, 2), (640, 18, 18, 1),
            (700, 28, 13, 3), (770, 14, 25, 0), (850, 20, 16, 2), (905, 12, 22, 1), (950, 24, 19, 3)]
        for (i, (bx, bw, bh, top)) in far.enumerated() {
            let x = x0 + bx
            p.px(x, 0, bw, bh, 0x1E2236, 0.7)
            switch top {
            case 0: p.px(x + bw / 2 - 0.5, bh, 1, 5, 0x2A2E44, 0.7); p.px(x + bw / 2 - 0.5, bh + 5, 1, 0.8, 0xE84F4F, Int(t + Double(i)) % 2 == 0 ? 0.8 : 0.2)
            case 1: p.px(x + 3, bh, bw - 6, 3, 0x1E2236, 0.7); p.px(x + 6, bh + 3, bw - 12, 2, 0x1E2236, 0.7)
            case 2: p.px(x + 2, bh + 1, bw - 4, 0.8, i % 2 == 0 ? 0x4FD8E8 : 0xE84FA8, 0.35)
            default: p.poly([(x, bh), (x + bw, bh), (x + bw / 2, bh + 6)], 0x1E2236, 0.7)
            }
            for j in 0..<Int(bw / 5) where Int(t * 0.4 + Double(i * 5 + j)) % 5 != 0 {
                p.px(x + 2 + CGFloat(j) * 5, bh - 4 - CGFloat((i + j) % 4) * 3.5, 1.5, 1.5, [0xE8C23D, 0x9FD8F0, 0xE84FA8][(i + j) % 3], 0.22)
            }
        }
        let kx = x0 + 470 + CGFloat(sin(t / 7)) * 30, ky = 23 + CGFloat(sin(t / 3)) * 1.5      // the hologram koi
        let ha = 0.18 + 0.06 * CGFloat(sin(t * 3))
        p.c.setFillColor(rgb(0x4FD8E8).copy(alpha: ha)!); p.c.fillEllipse(in: CGRect(x: kx - 9, y: p.groundY - ky - 4, width: 18, height: 6))
        p.poly([(kx + 8, ky + 1), (kx + 14, ky + 4 + CGFloat(sin(t * 4)) * 1.5), (kx + 14, ky - 2 + CGFloat(sin(t * 4)) * 1.5)], 0x4FD8E8, ha)
        p.px(kx - 6, ky + 2, 1, 1, 0xE84FA8, ha * 2)
        for k in 0..<3 where Int(t * 8 + Double(k)) % 7 == 0 { p.px(kx - 9, ky - 1 + CGFloat(k) * 2, 18, 0.4, 0x4FD8E8, ha) }   // scan lines
        for i in 0..<4 {                                                // flying cars: pairs of lights crossing the sky
            let sp = 40 + Double(i) * 17, dir: Double = i % 2 == 0 ? 1 : -1
            let cx = x0 + CGFloat((Double(i) * 290 + t * sp * dir).truncatingRemainder(dividingBy: 1100) + (dir < 0 ? 1100 : 0)) - 50
            let cy = 24 + CGFloat(i % 3) * 1.6
            p.px(cx, cy, 5, 1.2, 0x3A3F4A, 0.8); p.px(cx + (dir > 0 ? 4 : 0), cy + 0.2, 1, 0.8, 0xF7F0C8, 0.8)
            p.px(cx + (dir > 0 ? 0 : 4), cy + 0.2, 1, 0.8, 0xE84F4F, 0.8)
        }
        // The elevated railway along the top, and a train now and then.
        p.px(x0, 20.5, 1004, 0.8, 0x3A3F4A, 0.45)
        for k in stride(from: 100.0, to: 1004.0, by: 220.0) { p.px(x0 + CGFloat(k), 0, 2, 20.5, 0x2A2E3A, 0.35) }
        if let s = w.surprise, s.kind == .train {
            let tx = x0 + s.x
            for car in 0..<4 {
                let cx = tx + CGFloat(car) * 42
                p.px(cx, 21.3, 40, 5, 0x5A5E6A); p.px(cx, 25.8, 40, 0.8, 0x4FD8E8, 0.6)
                for wdx in stride(from: 3.0, to: 38.0, by: 6.0) { p.px(cx + CGFloat(wdx), 22.8, 3.5, 2, 0xF2E8B0, 0.75) }
            }
        }
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        // A narrow building with a zig-zag fire escape (Claude climbs to the roof).
        let bx = x0 + X[.tree]!, bd = shake(w, .tree, dur: 0.6)
        p.px(bx - 18, 0, 36, 19, 0x2A2E3A); p.px(bx - 19, 19, 38, 1.5, 0x3A3F4A)
        for (i, (wx, wy)) in [(-14.0, 13.0), (-6, 13), (6, 13), (12, 13), (-14, 6), (6, 6), (12, 6)].enumerated() {
            p.px(bx + CGFloat(wx), CGFloat(wy), 4, 3, Int(t * 0.3 + Double(i * 2)) % 5 == 0 ? 0xE8C23D : 0x1C2430, 0.7)
        }
        for k in 0..<3 {                                                // the fire escape
            let y = 4 + CGFloat(k) * 5
            p.px(bx - 2 + bd, y, 10, 0.6, 0x6E747A)
            p.poly([(bx - 2 + bd, y), (bx - 1.3 + bd, y), (bx + 8 + bd, y + 5), (bx + 7.3 + bd, y + 5)], 0x6E747A)
        }
        p.px(bx + 10, 20.5, 1, 4, 0x6E747A); p.px(bx + 8, 24, 6, 0.8, 0xE84FA8, 0.6)
        if w.inside == .tree && w.peek { face(p, bx - 6 + bd, 20.5, w: 9, h: 4) }
        // Home: a brutalist apartment block: concrete, one warm window (Claude's), AC units, hanging cables, a neon
        // strip down the side, a lit keypad by the door, steam from a vent.
        let hx = x0 + World.fixedX[.cottage]! - 32, hd = shake(w, .cottage)
        p.px(hx + 4, 0, 56, 27, 0x3A3E48); p.px(hx + 4, 0, 56, 27, 0x000000, 0.0)
        for y in [9.0, 18.0] as [CGFloat] { p.px(hx + 4, y, 56, 1, 0x2A2E36) }
        for (i, wx) in [hx + 30, hx + 44, hx + 8, hx + 24, hx + 40].enumerated() where i > 1 {
            p.px(wx, 20, 9, 5, 0x15161E); if Int(t * 0.15 + Double(i)) % 4 == 0 { p.px(wx + 1, 21, 7, 3, 0x9FD8F0, 0.25) }
        }
        p.px(hx + 50, 11, 8, 5, 0x5A5E6A); p.px(hx + 51, 12, 6, 3, 0x3A3E48); p.px(hx + 6, 13, 7, 4, 0x5A5E6A)   // AC units
        let fan = Int(t * 8) % 2 == 0 ? 0x6E747A : 0x4A505E
        p.px(hx + 53, 13, 2, 1, UInt32(fan))
        p.px(hx + 2, 0, 1.5, 27, 0xE84FA8, 0.55 + 0.15 * CGFloat(sin(t * 2)))               // neon strip
        p.c.setStrokeColor(rgb(0x15161E)); p.c.setLineWidth(0.6)                            // cables
        p.c.move(to: CGPoint(x: hx + 60, y: p.groundY - 25)); p.c.addQuadCurve(to: CGPoint(x: hx + 86, y: p.groundY - 22), control: CGPoint(x: hx + 73, y: p.groundY - 17))
        p.c.strokePath()
        p.px(hx + 12 + hd, 0, 10, 13, w.doorOpen ? 0x0A0C12 : 0x5A5E6A); p.px(hx + 13 + hd, 12, 8, 0.6, 0x4FD8E8, 0.5)
        p.px(hx + 23.5, 6, 1.5, 2, Int(t * 2) % 2 == 0 ? 0x8FE8A8 : 0x3A5A40)               // keypad
        for wx in [hx + 30, hx + 44] { p.px(wx, 6, 10, 8, 0x15161E); p.px(wx + 1, 7, 8, 6, wx == hx + 30 ? 0xF2A33C : 0x1C2430, wx == hx + 30 ? 0.45 : 1) }
        homeState(p, hx, w, t, windows: [30, 44], chimney: (40, 27))
        for j in 0..<3 {                                                                   // steam from a roof vent
            let u = (t * 0.35 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            p.px(hx + 16 + CGFloat(u * 6), 27 + CGFloat(u) * 3, 3, 1.5, 0x8A8E96, 0.35 * (1 - CGFloat(u)))
        }
        // The vending machine: glowing rows; a can drops when Claude buys one.
        let vc = x0 + X[.vending]!, vs = shake(w, .vending)
        p.px(vc - 8 + vs, 0, 16, 24, 0x2A3A5A); p.px(vc - 7 + vs, 7, 11, 15, 0x4FD8E8, 0.22)
        for r in 0..<3 { for k in 0..<3 { p.px(vc - 6 + CGFloat(k) * 3.5 + vs, 9 + CGFloat(r) * 4.5, 2, 3, [0xE84FA8, 0xE8C23D, 0x8FE8A8][(r + k) % 3], 0.75) } }
        p.px(vc + 5 + vs, 12, 1.5, 3, 0x9AA2AC); p.px(vc - 6 + vs, 2, 12, 3, 0x15161E)
        if let v = w.vendT, v > 1.0 && v < 1.9 { p.px(vc - 2, 2.5, 4, 2, 0x4FD8E8) }
        // The arcade cabinet: a flickering screen, livelier when Claude plays.
        let ac = x0 + X[.arcade]!, ash = shake(w, .arcade)
        p.px(ac - 10 + ash, 0, 20, 24, 0x1E2230); p.px(ac - 10 + ash, 21, 20, 3, 0xE84FA8, 0.55)
        p.px(ac - 8 + ash, 11, 16, 9, 0x0A0C12)
        let fast = w.arcadeOn ? 8.0 : 1.5
        for k in 0..<5 {
            let gx = ac - 7 + CGFloat((Int(t * fast) + k * 3) % 14), gy = 12 + CGFloat((k * 5 + Int(t * fast / 2)) % 7)
            p.px(gx + ash, gy, 1.5, 1.5, [0x8FE8A8, 0xE8C23D, 0x4FD8E8][k % 3], w.arcadeOn ? 0.9 : 0.45)
        }
        p.px(ac - 9 + ash, 7, 18, 3, 0x2A2E3A); p.px(ac - 4 + ash, 10, 1, 2, 0x9AA2AC); p.px(ac + 2 + ash, 9.5, 2, 1, 0xE8463D)
        // The capsule hotel: four pods, Claude's is the lower left.
        let sc = x0 + X[.tent]!, door = sc - 11, sd = shake(w, .tent)
        p.px(sc - 28 + sd, 0, 56, 20, 0x3A3F4A); p.px(sc - 28 + sd, 10, 56, 0.8, 0x2A2E3A)
        for (i, (cx, cy)) in [(door, 1.0), (sc + 11, 1), (door, 11), (sc + 11, 11)].enumerated() {   // pods: frame, hatch, lamp
            p.px(cx - 10, CGFloat(cy), 20, 8, 0x5A5E6A); p.px(cx - 9, CGFloat(cy) + 0.8, 18, 6.4, 0x15161E)
            p.px(cx - 9, CGFloat(cy) + 0.8, 18, 0.8, 0x4FD8E8, 0.35)
            let lit = i == 3 && Int(t * 0.2) % 2 == 0
            if lit { p.px(cx - 7, CGFloat(cy) + 2, 14, 3.5, 0xE8C23D, 0.25) }
            p.px(cx + 7, CGFloat(cy) + 5.5, 1.2, 1.2, i == 0 ? 0x8FE8A8 : 0xE84FA8, 0.7)
        }
        p.px(sc - 28 + sd, 20, 56, 0.8, 0x4FD8E8, 0.4)
        sleepState(p, door, w, t, top: 20, faceY: 3)
        // Neon puddles on the wet street.
        for i in 0..<6 { p.px(x0 + 380 + CGFloat(i) * 33 + CGFloat(sin(t + Double(i))) * 2, -0.5, 8, 0.8, [0xE84FA8, 0x4FD8E8, 0xE8C23D][i % 3], 0.3) }
    }

    // MARK: Weather for worlds without seasons

    static func themedWeather(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        switch w.theme {
        case .ocean:                                                    // bubbles rising all over, and from Claude's helmet
            let hb = (t * 0.5).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + w.claudeX + 4 + CGFloat(sin(t * 4)), 23 + CGFloat(hb) * 6, 1.2, 1.2, 0xBFE0F0, 0.6 * (1 - CGFloat(hb)))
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
