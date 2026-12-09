import CoreGraphics

// MARK: - The world Claude lives in when there is no work: layout, state and drawing

enum Prop: Int, CaseIterable { case cottage, tree, pond, campfire, barrel, bush, box, ball }

enum World {
    /// Centre x (stage points) of the fixed objects.
    static let fixedX: [Prop: CGFloat] = [.cottage: 52, .tree: 167, .pond: 330, .campfire: 482, .barrel: 622, .bush: 776]
    static let width: [Prop: CGFloat] = [.cottage: 64, .tree: 34, .pond: 72, .campfire: 48, .barrel: 22, .bush: 32, .box: 28, .ball: 10]
    static let doorX: CGFloat = 37
    static let hidingPlaces: [Prop] = [.cottage, .tree, .barrel, .box, .bush]
    static let minX: CGFloat = 20, maxX: CGFloat = 984
    static let ballSlop: CGFloat = 10

    static func centre(_ p: Prop, _ w: WorldState) -> CGFloat {
        switch p {
        case .box: return w.boxX
        case .ball: return w.ballX
        default: return fixedX[p]!
        }
    }

    /// The object under a touch at `x`: movable objects first (the ball with extra slop), then fixed ones.
    static func prop(at x: CGFloat, boxX: CGFloat, ballX: CGFloat) -> Prop? {
        if abs(x - ballX) <= width[.ball]! / 2 + ballSlop { return .ball }
        if abs(x - boxX) <= width[.box]! / 2 { return .box }
        return fixedX.first { abs(x - $0.value) <= width[$0.key]! / 2 }?.key
    }
}

/// Everything about the world that changes over time; carried in `Snapshot` for the renderer.
struct WorldState: Equatable {
    var boxX: CGFloat = 880
    var ballX: CGFloat = 960
    var ballV: CGFloat = 0
    var ballSpin: CGFloat = 0
    var inside: Prop?              // Claude is in / behind this object (its body is not drawn normally)
    var peek = false               // Claude's face shows (window, canopy, lid, box flap)
    var lit = false                // cottage windows
    var asleep = false             // Claude sleeping in the cottage: lights off, "z" from the chimney
    var doorOpen = false
    var boxWalking = false         // the box walks on Claude's legs
    var fireBright = false
    var apple: CGPoint?            // x, height above the ground
    var hop: Hop?                  // Claude hopping into / out of `Hop.prop`
    var reactions: [Prop: Double] = [:]   // seconds since a tap reaction began
}

/// A 0.35 s hop into or out of an object (k runs 0...1).
struct Hop: Equatable { var prop: Prop; var k: Double; var entering: Bool }

// MARK: - Drawing (stage points; a 2-pt pixel grid measured up from the ground)

enum Scenery {
    private struct Pen {
        let c: CGContext
        let groundY: CGFloat
        func px(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, _ a: CGFloat = 1) {
            c.setFillColor(a < 1 ? rgb(hex).copy(alpha: a)! : rgb(hex))
            c.fill(CGRect(x: x, y: groundY - y - h, width: w, height: h + (y == 0 ? 1 : 0)))   // base reaches below the line
        }
    }
    static let claude: UInt32 = 0xD97757, eye: UInt32 = 0x2A1B16
    /// The calm fire's flame and coals: its base never moves, so it stays dim (burn-in).
    static let dimFlameAlpha: CGFloat = 0.5

    /// Objects behind Claude, plus the parts of Claude that show while it is inside something.
    static func drawBack(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        let x0 = bounds.minX
        p.px(x0, -1, bounds.width, 1, 0x788C5D, 0.35)                      // ground line
        cottage(p, x0 + World.fixedX[.cottage]! - 32, w, t)
        tree(p, x0 + World.fixedX[.tree]! - 17, w, t)
        pond(p, x0 + World.fixedX[.pond]! - 36, w, t)
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
        barrel(p, x0 + World.fixedX[.barrel]! - 10, w)
        if w.inside != .bush { bush(p, x0 + World.fixedX[.bush]! - 16, w) }
        box(p, x0 + w.boxX - 14, w, t)
        ball(p, x0 + w.ballX - 5, w)
        if let a = w.apple { p.px(x0 + a.x - 1.5, a.y, 3, 3, 0xC8463D) }
    }

    /// Layers in front of Claude (Claude hiding behind the bush).
    static func drawFront(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        if w.inside == .bush { bush(p, bounds.minX + World.fixedX[.bush]! - 16, w) }
    }

    /// A little shake that dies down over `dur` seconds after a tap.
    private static func shake(_ w: WorldState, _ prop: Prop, dur: Double = 0.5) -> CGFloat {
        guard let r = w.reactions[prop], r < dur else { return 0 }
        return CGFloat(sin(r * 40) * 1.5 * (1 - r / dur))
    }

    private static func face(_ p: Pen, _ x: CGFloat, _ y: CGFloat, w: CGFloat = 10, h: CGFloat = 5) {
        p.px(x, y, w, h, claude)
        p.px(x + w * 0.15, y + h * 0.3, 1.8, 2, eye); p.px(x + w * 0.62, y + h * 0.3, 1.8, 2, eye)
    }

    private static func cottage(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        if w.lit || w.asleep {
            for i in 0..<3 {   // puffs drift up and to the right, staying under the top edge
                let u = (t * 0.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let sx = x + 45 + CGFloat(u * 10), sy = 24.5 + CGFloat(u * 3.5), a = CGFloat(1 - u) * 0.8
                if w.asleep {   // a pixel "z"
                    p.px(sx, sy + 2, 3, 0.8, 0xC9C4BD, a); p.px(sx + 1, sy + 1, 1, 1, 0xC9C4BD, a); p.px(sx, sy, 3, 0.8, 0xC9C4BD, a)
                } else {
                    p.px(sx, sy, 4, 2, 0x8E8A86, a)
                }
            }
        }
        let roof: [(CGFloat, CGFloat)] = [(0, 64), (4, 56), (8, 48), (12, 40), (16, 32), (20, 24)]
        for (i, r) in roof.enumerated() { p.px(x + r.0, 16 + CGFloat(i) * 2, r.1, 2, i % 2 == 0 ? 0x7A3B2E : 0x8C4636) }
        p.px(x + 44, 18, 6, 6, 0x5A4A42); p.px(x + 43, 23, 8, 1.5, 0x4A3C35)   // chimney over the roof, top at 24.5 pt
        for row in 0..<4 {                                                   // block walls, running bond, straight sides
            for col in 0..<8 {
                let bx = x + 4 + CGFloat(col) * 8 - (row % 2 == 0 ? 0 : 4)    // odd rows start with a half block
                let l = max(bx, x + 4), r = min(bx + 8, x + 60)
                if r <= l { continue }
                p.px(l, CGFloat(row) * 4, r - l, 4, (row + col) % 2 == 0 ? 0x6B5A48 : 0x5E4F40)
            }
        }
        let dx = shake(w, .cottage)
        p.px(x + 12 + dx, 0, 10, 13, w.doorOpen ? 0x1A1210 : 0x4A3020)
        if !w.doorOpen { p.px(x + 19 + dx, 6, 2, 2, 0xC9A25A) }
        for wx in [x + 30, x + 44] {
            p.px(wx, 6, 10, 8, 0x2B2622)
            p.px(wx + 1, 7, 8, 6, w.lit ? 0xF2C14E : 0x1C2430, w.lit ? 0.85 : 1)
            p.px(wx + 4.5, 7, 1, 6, 0x2B2622); p.px(wx + 1, 9.5, 8, 1, 0x2B2622)
        }
        if w.inside == .cottage && w.peek { face(p, x + 31, 7, w: 8, h: 5) }
    }

    private static func tree(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x + 14, 0, 6, 13, 0x5A3E2A); p.px(x + 15, 0, 2, 13, 0x6B4B33)
        let dx = shake(w, .tree, dur: 0.6)
        let canopy: [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] = [
            (0, 11, 34, 8, 0x2F5A2E), (3, 19, 28, 5, 0x356634), (8, 24, 18, 4, 0x3C7038),
            (4, 15, 8, 4, 0x45803F), (20, 20, 8, 3, 0x45803F), (12, 25, 6, 2, 0x4E8E46)]
        for (cx, cy, cw, ch, col) in canopy { p.px(x + cx + dx, cy, cw, ch, col) }
        p.px(x + 26 + dx, 13, 3, 3, 0xC8463D); p.px(x + 7 + dx, 21, 3, 3, 0xC8463D)
        if w.inside == .tree && w.peek { face(p, x + 12 + dx, 16) }
    }

    private static func pond(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x, 0, 72, 6, 0x24476A); p.px(x + 4, 1, 64, 4, 0x2E5A84)
        for i in 0..<4 { p.px(x + 8 + CGFloat(i) * 16 + CGFloat(sin(t + Double(i)) * 2), 3.5, 6, 1, 0x6FA3CF, 0.7) }
        if let r = w.reactions[.pond], r < 1.2 {
            let k = CGFloat(r / 1.2), rw = 8 + 30 * k
            p.px(x + 36 - rw / 2, 5.5, rw, 1, 0x9CC6E8, 0.8 * (1 - k))
            let jump = sin(Double(k) * .pi) * 10                             // a fish jumps out and back in
            p.px(x + 44 - CGFloat(r) * 10, 5 + CGFloat(jump), 5, 3, 0x6FB7E8); p.px(x + 49 - CGFloat(r) * 10, 5 + CGFloat(jump), 2, 4, 0x6FB7E8)
        }
        for rx in [x - 3, x + 71] { p.px(rx, 0, 2, 12, 0x4F6B3A); p.px(rx + 2, 0, 2, 8, 0x5E7D45) }
    }

    /// Flame silhouettes, bottom row first (2 pt rows): (width, x offset). The two base rows are the same in every
    /// frame so the fire sits still and only the tip licks around.
    private static let flameFrames: [[(CGFloat, CGFloat)]] = [   // calm: small tip sway, same base and height
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, 0.5), (4, 0.5), (2, 0.5)],
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, 0), (4, 0), (2, 0)],
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, -0.5), (4, -0.5), (2, -0.5)],
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, 0), (4, 0), (2, 0)],
    ]
    static let flameFPS = 3.0

    /// Campfire: stones, two logs crossed in an X with their ends sticking out, a tapering flame with a hot golden
    /// base (4 silhouette frames at 3 fps, only the tip sways a little) and a spark now and then.
    private static func campfire(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1.0
        let a: CGFloat = bright ? 1 : dimFlameAlpha
        p.px(cx - 16, -1, 32, 1.5, 0xE8663D, bright ? 0.35 : 0.2)                    // ember glow on the ground
        // crossed logs (stepped diagonals) whose outer ends show either side of the flame
        for i in 0..<8 {
            let k = CGFloat(i)
            p.px(cx - 15 + k * 3, k * 0.9, 4, 2.4, i % 2 == 0 ? 0x5A3E2A : 0x6B4B33)
            p.px(cx + 11 - k * 3, k * 0.9, 4, 2.4, i % 2 == 0 ? 0x6B4B33 : 0x5A3E2A)
        }
        p.px(cx - 16, 0.6, 2, 1.6, 0x8A6A4A); p.px(cx + 14, 0.6, 2, 1.6, 0x8A6A4A)     // cut log ends
        let f = Int(t * flameFPS) % flameFrames.count
        for (i, row) in flameFrames[f].enumerated() {                                  // outer -> mid -> core
            let y = 3 + CGFloat(i) * 2
            p.px(cx - row.0 / 2 + row.1, y, row.0, 2, 0xD9532B, a)
            if row.0 >= 6 { p.px(cx - (row.0 - 3) / 2 + row.1, y, row.0 - 3, 2, 0xF2A33C, a) }
            if i < 3 { p.px(cx - (row.0 - 7) / 2 + row.1, y, row.0 - 7, 2, 0xF7D06B, a) }
        }
        p.px(cx - 3, 1.2, 2, 1.2, 0xF7D06B, a); p.px(cx + 2, 1.2, 2, 1.2, 0xF2A33C, a)    // glowing coals
        for (sx, sw, sh, col) in [(-19, 5, 3, 0x55524D), (-24, 4, 2, 0x68645E), (14, 5, 3, 0x68645E), (19, 4, 2, 0x55524D)] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
            p.px(cx + sx, 0, sw, sh, col)                                              // stones around the fire
        }
        let period = bright ? 1.2 : 4.0                                                // a spark now and then
        let u = (t.truncatingRemainder(dividingBy: period)) / period
        if bright || u < 0.5 {
            let k = CGFloat(bright ? u : u * 2)
            p.px(cx + CGFloat(sin(t * 5)) * 3, 21 + k * 6, 1.2, 1.2, 0xF7D06B, 1 - k)
        }
    }

    private static func barrel(_ p: Pen, _ x: CGFloat, _ w: WorldState) {
        let dx = shake(w, .barrel)
        p.px(x + dx, 0, 20, 18, 0x6A4527); p.px(x - 1 + dx, 2, 22, 14, 0x6A4527)
        for sx in [x + 4, x + 9, x + 14] { p.px(sx + dx, 0, 1, 18, 0x553621) }
        for by in [3, 13] as [CGFloat] { p.px(x - 1 + dx, by, 22, 2, 0x707780) }
        let pop = w.reactions[.barrel].map { $0 < 0.5 ? CGFloat(sin($0 / 0.5 * .pi) * 6) : 0 } ?? 0
        if w.inside == .barrel && w.peek {
            face(p, x + 4, 18, w: 12, h: 5)
            p.px(x - 2, 23 + pop, 24, 2, 0x7A5030)                           // lid on Claude's head
        } else {
            p.px(x - 1, 18 + pop, 22, 2, 0x7A5030)
        }
    }

    private static func bush(_ p: Pen, _ x: CGFloat, _ w: WorldState) {
        let dx = shake(w, .bush)
        p.px(x + dx, 0, 32, 12, 0x2F4A2C); p.px(x + 2 + dx, 12, 28, 5, 0x2F4A2C); p.px(x + 6 + dx, 17, 20, 4, 0x2F4A2C)
        p.px(x + 4 + dx, 10, 8, 4, 0x3F5F38); p.px(x + 18 + dx, 14, 8, 4, 0x3F5F38); p.px(x + 10 + dx, 6, 6, 3, 0x3F5F38)
    }

    private static func box(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        let lift: CGFloat = w.boxWalking ? 6 : 0
        let dx = shake(w, .box)
        if w.boxWalking {   // Claude's legs scuttling under the box
            for (i, lx) in [x + 4, x + 10, x + 16, x + 22].enumerated() {
                let up: CGFloat = sin(t * 24 + (i % 2 == 0 ? 0 : .pi)) > 0 ? 2 : 0
                p.px(lx, up, 3, 6 - up, claude)
            }
        }
        p.px(x + dx, lift, 28, 18, 0xA07C4E); p.px(x + dx, lift + 16, 28, 2, 0x8C6A40)
        p.px(x + 12 + dx, lift + 10, 4, 8, 0xC9B07A, 0.8)
        p.px(x + 4 + dx, lift + 3, 8, 1, 0x6E5434); p.px(x + 4 + dx, lift + 5, 6, 1, 0x6E5434)
        if w.inside == .box && w.peek && !w.boxWalking {   // eyes through a lifted flap
            p.px(x + 2 + dx, 18, 12, 3, 0x8C6A40); face(p, x + 4 + dx, 14, w: 10, h: 4)
        }
    }

    private static func ball(_ p: Pen, _ x: CGFloat, _ w: WorldState) {
        let bounce = min(4, abs(w.ballV) / 60) * CGFloat(abs(sin(Double(w.ballSpin) / 6)))
        p.px(x + 2, bounce, 6, 8, 0xEDE6D8); p.px(x, bounce + 2, 10, 4, 0xEDE6D8)
        let stripe = (w.ballSpin / 3).truncatingRemainder(dividingBy: 6)   // the stripe rolls with the ball
        p.px(x + 2 + abs(stripe) * 0.8, bounce, 2, 8, claude); p.px(x, bounce + 3, 10, 2, 0x6A9BCC)
    }
}
