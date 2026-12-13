import Cocoa
import QuartzCore

// All the extra moods beyond the original four (idle, building, needs you, done).
// Same style as Mascot.swift: only rectangles (and a few circles) in the 1-unit grid where the body spans
// x 11...96 and the feet touch the ground at y = 86. Headroom above the head is about 21 units.

// MARK: - Tiny helpers

private func box(_ c: CGContext, _ col: CGColor, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
    c.setFillColor(col); c.fill(CGRect(x: x, y: y, width: w, height: h))
}
private func fade(_ col: CGColor, _ a: Double) -> CGColor { col.copy(alpha: CGFloat(clamp01(a))) ?? col }
private func pulse(_ t: Double, _ period: Double) -> Double { 0.5 - 0.5 * cos(t * 2 * .pi / period) }   // 0...1...0

/// 3x5 pixel font for the short words on the bar.
private let pixelFont: [Character: [String]] = [
    "H": ["#.#", "#.#", "###", "#.#", "#.#"], "I": ["###", ".#.", ".#.", ".#.", "###"],
    "!": [".#.", ".#.", ".#.", "...", ".#."], "B": ["##.", "#.#", "##.", "#.#", "##."],
    "Y": ["#.#", "#.#", ".#.", ".#.", ".#."], "E": ["###", "#..", "##.", "#..", "###"],
    "O": ["###", "#.#", "#.#", "#.#", "###"], "P": ["###", "#.#", "###", "#..", "#.."],
    "S": ["###", "#..", "###", "..#", "###"], "N": ["###", "#.#", "#.#", "#.#", "#.#"],
    "?": ["###", "..#", ".##", "...", ".#."], "A": [".#.", "#.#", "###", "#.#", "#.#"],
    "+": ["...", ".#.", "###", ".#.", "..."], "R": ["##.", "#.#", "##.", "#.#", "#.#"],
    "Z": ["###", "..#", ".#.", "#..", "###"],
]

private func glyphs(_ c: CGContext, _ text: String, x: CGFloat, y: CGFloat, px: CGFloat, color: CGColor) {
    var cx = x
    var rects: [CGRect] = []
    for ch in text {
        if let g = pixelFont[ch] {
            for (r, row) in g.enumerated() {
                for (col, v) in row.enumerated() where v == "#" {
                    rects.append(CGRect(x: cx + CGFloat(col) * px, y: y + CGFloat(r) * px, width: px, height: px))
                }
            }
        }
        cx += 4 * px
    }
    c.setFillColor(color)
    c.beginPath(); c.addRects(rects); c.fillPath()
}

private func sparkle(_ c: CGContext, _ col: CGColor, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat) {
    guard s > 0.4 else { return }
    box(c, col, x - s, y - s / 3, 2 * s, 2 * s / 3)
    box(c, col, x - s / 3, y - s, 2 * s / 3, 2 * s)
}

private let noteGlyph = ["..##", "..#.", "..#.", "##..", "##.."]
private let checkGlyph = ["....#", "...#.", "#.#..", ".#..."]

// MARK: - Renderer extension

extension Renderer {
    /// Draws the stage of an extra mood. Returns false for the original moods and the first extras (Mascot.swift).
    static func drawExtraMood(_ c: CGContext, _ sc: Scene) -> Bool {
        let t = sc.t
        switch sc.mood {
        case .surfing: surfing(c, t)
        case .typing: typing(c, t)
        case .testing: testing(c, t)
        case .installing: installing(c, t)
        case .shipping: shipping(c, t)
        case .planning: planning(c, t)
        case .plugging: plugging(c, t)
        case .oops: oops(c, t)
        case .denied: denied(c, t)
        case .broken: broken(c, t)
        case .dancing: dancing(c, t)
        case .fishing: fishing(c, t, sc.world)
        case .stargazing: stargazing(c, t)
        default: return false
        }
        return true
    }

    // MARK: Tools

    /// Sunglasses and a spinning globe: surfing the web.
    /// Pixel sunglasses over the eyes, in body space (surfing, and the victory flag).
    static func drawSunglasses(_ c: CGContext) {
        let black = rgb(0x111111)
        box(c, black, 13, 9, 36, 16); box(c, black, 58, 9, 36, 16); box(c, black, 49, 12, 9, 4)
        box(c, C.paper, 18, 12, 5, 3); box(c, C.paper, 63, 12, 5, 3)
    }

    private static func surfing(_ c: CGContext, _ t: Double) {
        let cx: CGFloat = 134, cy: CGFloat = 36, r: CGFloat = 15
        for k in 0..<2 {                                                    // signal rings
            let ph = fmod(t / 1.4 + Double(k) / 2, 1)
            c.setStrokeColor(fade(C.blue, 0.8 * (1 - ph)))
            c.setLineWidth(2)
            let rr = r + 3 + CGFloat(ph) * 12
            c.strokeEllipse(in: CGRect(x: cx - rr, y: cy - rr, width: rr * 2, height: rr * 2))
        }
        c.saveGState()
        c.addEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2)); c.clip()
        box(c, rgb(0x2F6FB0), cx - r, cy - r, r * 2, r * 2)
        let off = CGFloat(fmod(t * 12, 44))
        for (dx, dy, w, h) in [(0, -8, 14, 8), (16, 0, 12, 10), (28, -10, 10, 6), (8, 8, 10, 6)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
            for rep in [CGFloat(-44), 0, 44] {
                box(c, C.green, cx - r - 6 + dx + rep - off + 44, cy + dy, w, h)
            }
        }
        c.restoreGState()
        c.setStrokeColor(C.paper); c.setLineWidth(1.5)
        c.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))

        var p = Pose(); breathe(&p, t)
        let s = sin(t * 2 * .pi / 1.6)
        p.bodyRot = CGFloat(3 * s); p.bodyDX = CGFloat(2 * s)
        p.rArm.rot = CGFloat(-18 + 12 * s); p.lArm.rot = CGFloat(18 - 12 * s)
        drawMascot(c, p, bodyProp: { c in drawSunglasses(c) })
    }

    /// A laptop on a desk with scrolling code and a blinking cursor; fast tapping hand.
    private static func typing(_ c: CGContext, _ t: Double) {
        box(c, C.wood, 98, 58, 76, 5); box(c, C.wood, 104, 63, 5, 23); box(c, C.wood, 163, 63, 5, 23)
        box(c, C.steel, 110, 22, 46, 31)                                     // screen frame
        box(c, rgb(0x14181C), 113, 25, 40, 25)
        c.saveGState(); c.clip(to: CGRect(x: 113, y: 25, width: 40, height: 25))
        let widths: [CGFloat] = [22, 30, 14, 26, 18, 32, 24, 12]
        let scroll = t * 9, base = Int(scroll / 6)
        for i in 0..<6 {
            let y = 26 + CGFloat(i) * 6 - CGFloat(fmod(scroll, 6))
            box(c, i % 3 == 0 ? C.blue : C.green, 116, y, widths[(base + i) % widths.count], 3)
        }
        c.restoreGState()
        if Int(t * 2) % 2 == 0 { box(c, C.paper, 116 + widths[(base + 5) % widths.count] + 3, 44, 4, 4) }
        box(c, C.steel, 106, 53, 54, 5); box(c, C.steelDark, 110, 58, 46, 2)

        var p = Pose(); breathe(&p, t)
        p.rArmReach = 11
        p.rArm.rot = CGFloat(50 + 7 * sin(t * 2 * .pi / 0.26))
        p.eyeDX = 4; p.eyeDY = 1
        if fmod(t, 3.1) > 2.98 { p.blink = 0.15 }
        drawMascot(c, p)
    }

    /// Holding a bubbling flask; green ticks float up out of it.
    private static func testing(_ c: CGContext, _ t: Double) {
        for k in 0..<2 {
            let ph = fmod(t / 1.3 + Double(k) * 0.5, 1)
            let x: CGFloat = 138 + CGFloat(k) * 16
            var rects: [CGRect] = []
            for (r, row) in checkGlyph.enumerated() {
                for (col, v) in row.enumerated() where v == "#" {
                    rects.append(CGRect(x: x + CGFloat(col) * 3.4, y: 22 - CGFloat(ph) * 40 + CGFloat(r) * 3.4, width: 3.4, height: 3.4))
                }
            }
            c.setFillColor(fade(C.green, sin(ph * .pi)))
            c.beginPath(); c.addRects(rects); c.fillPath()
        }
        var p = Pose(); breathe(&p, t)
        p.rArmReach = 11
        p.rArm.rot = CGFloat(-22 + 4 * sin(t * 2 * .pi / 0.5))
        p.eyeDX = 3; p.eyeDY = -1
        blink(&p, t)
        drawMascot(c, p, prop: { c in
            let glass = rgb(0xC9DCE8)
            box(c, glass, 114, -8, 9, 14)
            box(c, glass, 110, 6, 17, 6)
            box(c, glass, 105, 12, 27, 8)
            box(c, glass, 101, 20, 35, 14)
            box(c, C.green, 106, 16, 25, 5)
            box(c, C.green, 102, 21, 33, 12)
            for i in 0..<4 {
                let y = 30 - CGFloat(fmod(t * 16 + Double(i) * 6, 20))
                box(c, C.paper, 106 + CGFloat(i) * 8, y, 3, 3)
            }
            c.setFillColor(C.clay)
            c.fill(CGRect(x: G.rArm.minX, y: G.rArm.minY + 12, width: G.rArm.width + 11, height: G.rArm.height - 12))
        })
    }

    /// Packages drop into a crate one after another.
    private static func installing(_ c: CGContext, _ t: Double) {
        var p = Pose(); breathe(&p, t)
        p.rArm.rot = CGFloat(-40 + 22 * sin(t * 2 * .pi / 0.9))
        p.eyeDX = 3; p.eyeDY = 2
        drawMascot(c, p)
        var hit = 0.0
        for i in 0..<3 {
            let ph = fmod(t / 0.9 + Double(i) / 3, 1)
            let y = CGFloat(-26 + 84 * pow(ph, 1.7))
            if ph > 0.93 { hit = 1 }
            box(c, C.brickNew, 126 + CGFloat(i % 2) * 12, y, 16, 14)
            box(c, C.steelDark, 133 + CGFloat(i % 2) * 12, y, 3, 14)
        }
        let dy = CGFloat(hit * 2)
        box(c, C.wood, 120, 62 + dy, 44, 24 - dy)
        box(c, rgb(0x6E4529), 120, 70 + dy, 44, 2); box(c, rgb(0x6E4529), 120, 78 + dy, 44, 2)
        box(c, rgb(0xA9754C), 118, 60 + dy, 48, 4)
    }

    /// A rocket on the pad, counting down, then lifting off with flame and smoke.
    private static func shipping(_ c: CGContext, _ t: Double) {
        let cycle = 2.8, u = fmod(t, cycle)
        let launch = 1.1
        var y0: CGFloat = 56, dx: CGFloat = 0
        if u < launch { dx = CGFloat(u > 0.6 ? sin(u * 90) * 1.2 : 0) }
        else { let k = (u - launch) / (cycle - launch); y0 = 56 - CGFloat(190 * k * k) }
        if u > 0.6 && u < 2.0 {                                              // smoke at the pad
            for j in 0..<4 {
                let ph = clamp01((u - 0.6 - Double(j) * 0.1) / 1.0)
                let s = CGFloat(5 + 12 * ph)
                box(c, fade(C.paper, 0.55 * (1 - ph)), 126 + CGFloat(j) * 8 - CGFloat(ph) * CGFloat(j - 2) * 6, 80 - s / 2, s, s)
            }
        }
        let x0: CGFloat = 133 + dx
        if u > 0.6 {
            let f = Int(t * 24) % 2 == 0
            box(c, C.gold, x0 + 2, y0 + 30, 10, f ? 9 : 6)
            box(c, rgb(0xE8873A), x0 + 4, y0 + 30, 6, f ? 14 : 10)
        }
        box(c, C.red, x0 + 4, y0 - 4, 6, 4); box(c, C.red, x0 + 1, y0, 12, 6)
        box(c, C.paper, x0, y0 + 6, 14, 24)
        box(c, C.blue, x0 + 4, y0 + 12, 6, 7)
        box(c, C.red, x0 - 4, y0 + 20, 4, 12); box(c, C.red, x0 + 14, y0 + 20, 4, 12)
        var p = Pose(); breathe(&p, t)
        p.eyes = .happy
        p.rArm.rot = CGFloat(-62 + 16 * sin(t * 2 * .pi / 0.6))
        p.gy = u > launch ? CGFloat(-2 * abs(sin(t * 14))) : 0
        drawMascot(c, p)
    }

    /// A clipboard whose checklist ticks itself off while a pencil scribbles.
    private static func planning(_ c: CGContext, _ t: Double) {
        box(c, C.wood, 122, 6, 40, 76)
        box(c, C.paper, 125, 12, 34, 67)
        box(c, C.steel, 134, 3, 16, 7)
        let done = Int(t / 0.75) % 6
        for i in 0..<4 {
            let y = 19 + CGFloat(i) * 15
            box(c, C.grey, 128, y, 9, 9)
            box(c, C.paper, 129.5, y + 1.5, 6, 6)
            if i < done {
                box(c, C.green, 129.5, y + 1.5, 6, 6)
            }
            box(c, i < done ? C.grey : rgb(0x9A9A9A), 140, y + 3, 15 - CGFloat(i % 2) * 4, 3)
        }
        var p = Pose(); breathe(&p, t)
        p.rArmReach = 11
        p.rArm.rot = CGFloat(3 + 4 * sin(t * 2 * .pi / 0.3))
        p.eyeDX = 4; p.eyeDY = 3
        drawMascot(c, p, prop: { c in
            box(c, C.gold, 108, 31, 16, 4); box(c, rgb(0xEACB9A), 124, 31, 4, 4); box(c, C.ink, 128, 32, 2, 2)
            box(c, C.clay, G.rArm.minX + 14, G.rArm.minY + 4, 14, 14)
        })
    }

    /// A plug on an extending arm, pushed into a wall socket (MCP tools): sparks when it connects.
    private static func plugging(_ c: CGContext, _ t: Double) {
        let e = max(0, min(1, 1.4 * pulse(t, 2.4) - 0.2))
        box(c, C.paper, 150, 20, 11, 36)
        box(c, C.ink, 150, 29, 5, 3); box(c, C.ink, 150, 36, 5, 3)
        if e > 0.96 {
            let f = Int(t * 18) % 3
            for (dx, dy) in [(-5, -6), (-8, 4), (-3, 10), (-9, -1)] as [(CGFloat, CGFloat)] {
                box(c, C.gold, 150 + dx - CGFloat(f), 33 + dy, 3, 3)
            }
        }
        var p = Pose(); breathe(&p, t)
        let reach = CGFloat(11 + 20 * e)
        p.rArmReach = reach
        p.eyeDX = 4
        blink(&p, t)
        drawMascot(c, p, prop: { c in
            let end = G.rArm.maxX + reach          // end of the arm
            box(c, C.steelDark, end - 2, 26, 11, 14)
            box(c, C.steel, end + 9, 29, 8, 3); box(c, C.steel, end + 9, 36, 8, 3)
            box(c, C.clay, G.rArm.minX, G.rArm.minY, G.rArm.width + reach, G.rArm.height)
            box(c, C.steelDark, end - 2, 26, 11, 14)
        })
    }

    // MARK: The turn

    // MARK: Feelings

    /// A tool failed: startled jump, wide eyes, smoke, a red "!?".
    private static func oops(_ c: CGContext, _ t: Double) {
        for j in 0..<3 {
            let q = fmod(t / 1.5 + Double(j) / 3, 1)
            let s = CGFloat(6 + 8 * q)
            box(c, fade(rgb(0xB0B0B0), 0.9 * (1 - q)), 30 + CGFloat(j) * 22, -2 - CGFloat(q * 20), s, s)
        }
        var p = Pose()
        p.eyes = .wide
        let jump = t < 0.28 ? sin(t / 0.28 * .pi) : 0
        p.gy = CGFloat(-11 * jump)
        if t > 0.1 { p.lArm.rot = 62; p.rArm.rot = -62 }
        p.bodyDX = CGFloat(1.6 * sin(t * 38)) * CGFloat(max(0, 1 - t / 1.4))
        drawMascot(c, p)
        glyphs(c, "!?", x: 112, y: -20, px: 4, color: C.red)
    }

    /// Permission denied: head shaking "no", hand up, a red no-entry sign.
    private static func denied(_ c: CGContext, _ t: Double) {
        let cx: CGFloat = 130, cy: CGFloat = -9, r: CGFloat = 10
        c.setStrokeColor(C.red); c.setLineWidth(4)
        c.strokeEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
        c.move(to: CGPoint(x: cx - 7, y: cy - 7)); c.addLine(to: CGPoint(x: cx + 7, y: cy + 7)); c.strokePath()
        var p = Pose(); breathe(&p, t)
        p.bodyDX = CGFloat(4 * sin(t * 2 * .pi / 0.5) * max(0, 1 - t / 2.6))
        p.eyeDX = CGFloat(3 * sin(t * 2 * .pi / 0.5 + 0.6))
        p.eyes = .focused
        p.rArm.rot = -86
        drawMascot(c, p)
    }

    /// An API error ended the turn: X eyes, a bandage, dizzy stars.
    private static func broken(_ c: CGContext, _ t: Double) {
        var p = Pose()
        p.eyes = .cross
        p.bodyRot = CGFloat(3 * sin(t * 2 * .pi / 1.6)); p.bodyDY = 3
        p.lArm.dy = 5; p.rArm.dy = 5
        drawMascot(c, p, bodyProp: { c in
            box(c, C.paper, 62, 3, 20, 20)
            box(c, C.red, 69, 6, 6, 14); box(c, C.red, 65, 10, 14, 6)
        })
        for i in 0..<3 {
            let a = t * 2 * .pi / 1.8 + Double(i) * 2 * .pi / 3
            sparkle(c, C.gold, CGFloat(53 + 34 * cos(a)), CGFloat(-9 + 8 * sin(a)), 5)
        }
    }

    // MARK: Hobbies

    private static func dancing(_ c: CGContext, _ t: Double) {
        let w = t * 2 * .pi / 0.8
        var p = Pose()
        p.eyes = .happy
        p.bodyRot = CGFloat(8 * sin(w)); p.bodyDX = CGFloat(4 * sin(w))
        p.bodyDY = CGFloat(-3 * abs(sin(w)))
        p.lArm.rot = CGFloat(45 + 40 * sin(w)); p.rArm.rot = CGFloat(-45 - 40 * sin(w + .pi))
        p.legLift = [CGFloat(6 * max(0, sin(w))), CGFloat(6 * max(0, sin(w))), CGFloat(6 * max(0, -sin(w))), CGFloat(6 * max(0, -sin(w)))]
        drawMascot(c, p)
        for j in 0..<3 {
            let ph = fmod(t / 2.0 + Double(j) / 3, 1)
            var rects: [CGRect] = []
            let x = 108 + CGFloat(j) * 18 + CGFloat(5 * sin(ph * 9)), y = 6 - CGFloat(ph) * 32
            for (r, row) in noteGlyph.enumerated() {
                for (col, v) in row.enumerated() where v == "#" {
                    rects.append(CGRect(x: x + CGFloat(col) * 3.2, y: y + CGFloat(r) * 3.2, width: 3.2, height: 3.2))
                }
            }
            c.setFillColor(fade(C.confetti[(j + 1) % C.confetti.count], sin(ph * .pi)))
            c.beginPath(); c.addRects(rects); c.fillPath()
        }
    }

    /// Fishing from the bank: rod, line, bobber and an occasional jumping fish.
    private static func fishing(_ c: CGContext, _ t: Double, _ w: WorldState) {
        // Standing on the bridge planks (World.lift raises Claude onto the deck), line down into the river below.
        // A catch (w.fish, w.fishT 0...3.2 s): pulled out, held up dangling for a look, then dropped back in.
        var p = Pose(); breathe(&p, t)
        p.rArmReach = 11
        p.rArm.rot = -12
        p.eyeDX = 3; p.eyeDY = 2                                           // eyes on the bobber
        if fmod(t, 3.7) > 3.58 { p.blink = 0.15 }
        let water = 93 + max(0, World.lift(w.claudeX) - World.deck) * 110 / 30   // the water band under the planks (or a high arch)
        var end = water + CGFloat(1.6 * sin(t * 2 * .pi / 1.8))           // where the line ends
        var fishAt: CGPoint?
        if let f = w.fish {
            let u = w.fishT
            let up = CGFloat(power2Out(seg(u, 0, 0.6)) * (1 - seg(u, 2.2, 2.4)))
            end = water - 58 * up                                           // reeled up to dangle by the rod tip
            p.rArm.rot = -12 - 10 * up
            p.eyeDX = 4; p.eyeDY = 2 - 6 * up
            if u > 0.6 && u < 2.2 { p.bodyDY = -2 * CGFloat(abs(sin(u * 6))) }   // a little happy bounce
            if f == .goldenCarp && u > 0.6 && u < 2.3 { p.eyes = .happy }   // the rarest catch: sunglasses on
            if u < 2.3 { fishAt = CGPoint(x: 156 + CGFloat(sin(u * 9)) * 2 * up, y: end + 8) }
            else {                                                         // let go: falls back into the river
                let k = f == .boot && !w.bootPot ? 0 : CGFloat(seg(u, 2.3, 2.7))   // the first boot is kept
                fishAt = k < 1 ? CGPoint(x: 156, y: end + 8 + (water - end) * k) : nil
                if k >= 1 {                                                // splash rings
                    let r = CGFloat(seg(u, 2.7, 3.2))
                    box(c, fade(C.paper, 0.6 * Double(1 - r)), 156 - 6 - 14 * r, water - 2, 12 + 28 * r, 2)
                }
            }
            if let at = fishAt { drawMascot(c, p); drawFish(c, f, at); drawRod(c, end, bobber: false); return }
        }
        drawMascot(c, p)
        drawRod(c, end, bobber: w.fish == nil)
        let u = fmod(t, 7)
        if w.fish == nil && u > 5.4 && u < 6.4 {                             // a fish leaps out of the river
            let k = u - 5.4
            let fx = 176 - CGFloat(k) * 22, fy = water - CGFloat(sin(k * .pi)) * 34
            box(c, C.blue, fx, fy, 12, 6); box(c, C.blue, fx + 12, fy - 2, 4, 10); box(c, C.eye, fx + 2, fy + 1, 2, 2)
        }
    }

    private static func drawRod(_ c: CGContext, _ end: CGFloat, bobber: Bool) {
        c.setStrokeColor(C.wood); c.setLineWidth(2.6)                      // the rod, flat enough to stay on the bar
        c.move(to: CGPoint(x: 106, y: 30)); c.addLine(to: CGPoint(x: 152, y: -2)); c.strokePath()
        c.setStrokeColor(fade(C.paper, 0.8)); c.setLineWidth(1)            // the line
        c.move(to: CGPoint(x: 152, y: -2)); c.addLine(to: CGPoint(x: 156, y: end)); c.strokePath()
        if bobber { box(c, C.red, 153, end - 3, 6, 4); box(c, C.paper, 153, end + 1, 6, 3) }
    }

    /// The catch, hanging head-up from the line at `at` (its mouth).
    private static func drawFish(_ c: CGContext, _ f: Fish, _ at: CGPoint) {
        let (body, accent) = f.colors
        if f == .boot {
            box(c, rgb(body), at.x - 6, at.y, 12, 16); box(c, rgb(body), at.x - 6, at.y + 12, 20, 8)
            box(c, rgb(accent), at.x - 6, at.y + 18, 20, 3); box(c, rgb(accent), at.x - 6, at.y + 3, 12, 2)
            return
        }
        box(c, rgb(body), at.x - 5, at.y, 10, 20)                           // body, head up
        box(c, rgb(accent), at.x - 5, at.y + 6, 10, 3)                      // a band / markings
        box(c, rgb(body), at.x - 8, at.y + 20, 16, 5)                       // tail
        box(c, C.eye, at.x + 1, at.y + 3, 2, 2)
        if f == .catfish { box(c, rgb(accent), at.x - 9, at.y + 1, 5, 1); box(c, rgb(accent), at.x + 4, at.y + 1, 5, 1) }
        if f == .goldenCarp { sparkle(c, C.paper, at.x + 12, at.y + 2, 5) }
    }

    /// A telescope, twinkling stars and a shooting star.
    private static func stargazing(_ c: CGContext, _ t: Double) {
        let stars: [(CGFloat, CGFloat)] = [(112, -14), (150, -12), (172, 6), (160, 36), (122, -2), (184, -16), (140, 8)]
        for (i, s) in stars.enumerated() {
            sparkle(c, i % 2 == 0 ? C.paper : C.gold, s.0, s.1, CGFloat(4 * abs(sin(t * 1.6 + Double(i) * 1.3))))
        }
        let u = fmod(t, 6)
        if u < 0.9 {
            let k = CGFloat(u / 0.9)
            let x = 196 - 60 * k, y = -20 + 38 * k
            box(c, C.paper, x, y, 5, 5)
            for j in 1..<5 { box(c, fade(C.paper, 0.6 - 0.14 * Double(j)), x + CGFloat(j) * 7, y - CGFloat(j) * 4.6, 4, 4) }
        }
        c.setStrokeColor(C.steelDark); c.setLineWidth(3)                      // tripod
        for fx in [120.0, 138.0, 156.0] {
            c.move(to: CGPoint(x: 138, y: 50)); c.addLine(to: CGPoint(x: fx, y: 86)); c.strokePath()
        }
        c.saveGState()
        c.translateBy(x: 138, y: 48); c.rotate(by: rad(-38))
        box(c, C.steel, -8, -7, 42, 12)
        box(c, C.steelDark, -8, -7, 9, 12)
        box(c, rgb(0x6A9BCC), 34, -9, 5, 16)
        c.restoreGState()
        var p = Pose(); breathe(&p, t)
        p.eyeDX = 3; p.eyeDY = -3; p.bodyRot = -2
        drawMascot(c, p)
    }
}
