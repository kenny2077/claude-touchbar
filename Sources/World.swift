import CoreGraphics

// MARK: - The world Claude lives in when there is no work: layout, state and drawing

enum Prop: Int, CaseIterable { case cottage, tree, river, campfire, ball, tent, hedge }

enum World {
    // "Riverside home", read left to right: a hedge, the football field with the ball, home about a third along
    // (apple tree, cottage), open ground where Claude usually stands and works, the river with a plank bridge,
    // then the camp (tent, campfire).
    /// Centre x (stage points) of the fixed objects.
    static let fixedX: [Prop: CGFloat] = [.hedge: 40, .tree: 270, .cottage: 345, .river: 650, .tent: 795, .campfire: 915]
    static let width: [Prop: CGFloat] = [.hedge: 32, .tree: 34, .cottage: 64, .river: 96, .tent: 50, .campfire: 48, .ball: 10]
    static let doorX: CGFloat = 330                       // the cottage door, on its left side
    static var fishX: CGFloat { fixedX[.river]! - 16 }    // Claude fishes from the left third of the bridge
    static let hidingPlaces: [Prop] = [.cottage, .tree, .hedge, .tent]
    static let minX: CGFloat = 20, maxX: CGFloat = 984
    static let ballSlop: CGFloat = 10

    static func centre(_ p: Prop, _ w: WorldState) -> CGFloat {
        p == .ball ? w.ballX : fixedX[p]!
    }

    /// The bridge deck (pt above the ground) under a Claude standing at `x`: flat over the river, gentle ramps at
    /// each end, so walking across lifts Claude onto the planks instead of through the water.
    static let deck: CGFloat = 4
    static func lift(_ x: CGFloat) -> CGFloat {
        let c = fixedX[.river]!, flat = width[.river]! / 2 + 4, ramp: CGFloat = 12
        let d = abs(x - c)
        if d <= flat { return deck }
        if d >= flat + ramp { return 0 }
        return deck * (1 - (d - flat) / ramp)
    }

    /// The object under a touch at `x`: the ball first (with extra slop), then fixed ones.
    static func prop(at x: CGFloat, ballX: CGFloat) -> Prop? {
        if abs(x - ballX) <= width[.ball]! / 2 + ballSlop { return .ball }
        return fixedX.first { abs(x - $0.value) <= width[$0.key]! / 2 }?.key
    }
}

/// Everything about the world that changes over time; carried in `Snapshot` for the renderer.
struct WorldState: Equatable {
    var ballX: CGFloat = 140            // on the football field left of the tree
    var ballV: CGFloat = 0
    var ballSpin: CGFloat = 0
    var inside: Prop?              // Claude is in / behind this object (its body is not drawn normally)
    var peek = false               // Claude's face shows (window, canopy, lid, box flap)
    var lit = false                // cottage windows
    var asleep = false             // Claude asleep in `inside` (cottage: lights off, "z" from the chimney; tent: "z" over it)
    var doorOpen = false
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
        /// A filled polygon; points are (x, height above the ground).
        func poly(_ pts: [(CGFloat, CGFloat)], _ hex: UInt32) {
            c.setFillColor(rgb(hex))
            c.addLines(between: pts.map { CGPoint(x: $0.0, y: groundY - $0.1 + ($0.1 == 0 ? 1 : 0)) })
            c.closePath(); c.fillPath()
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
        if w.inside != .hedge { bush(p, x0 + World.fixedX[.hedge]! - 16, w, .hedge) }
        tree(p, x0 + World.fixedX[.tree]! - 17, w, t)
        cottage(p, x0 + World.fixedX[.cottage]! - 32, w, t)
        river(p, x0 + World.fixedX[.river]!, w, t)
        tent(p, x0 + World.fixedX[.tent]!, w, t)
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
        ball(p, x0 + w.ballX - 5, w)
        if let a = w.apple { p.px(x0 + a.x - 1.5, a.y, 3, 3, 0xC8463D) }
    }

    /// Layers in front of Claude (Claude hiding behind the bush).
    static func drawFront(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        if w.inside == .hedge { bush(p, bounds.minX + World.fixedX[.hedge]! - 16, w, .hedge) }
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
        if w.inside == .cottage && (w.lit || w.asleep) {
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

    /// The river, with a plank bridge on posts across it (the deck height matches World.lift).
    private static func river(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let half = World.width[.river]! / 2, x = cx - half, wd = half * 2
        p.px(x - 4, 0, wd + 8, 3, 0x24476A); p.px(x, 0.3, wd, 2.7, 0x2E6A9E)              // water, banks slope in
        for i in 0..<5 {                                                                 // drifting glints
            let gx = (CGFloat(i) * 21 + CGFloat(t * 6)).truncatingRemainder(dividingBy: wd)
            p.px(x + gx, 1.6, 5, 0.8, 0x8FC1E8, 0.8)
        }
        if let r = w.reactions[.river], r < 1.2 {                                       // ripple + a leaping fish
            let k = CGFloat(r / 1.2), rw = 8 + 30 * k
            p.px(cx + 20 - rw / 2, 3, rw, 0.8, 0x9CC6E8, 0.8 * (1 - k))
            let jump = CGFloat(sin(Double(k) * .pi) * 9)
            p.px(cx + 30 - CGFloat(r) * 10, 3 + jump, 5, 3, 0x6FB7E8); p.px(cx + 35 - CGFloat(r) * 10, 3 + jump, 2, 4, 0x6FB7E8)
        }
        for bx in [x - 18, x + wd + 14] { p.px(bx, 0, 4, 1, 0x4F6B3A); p.px(bx + 1, 1, 2, 2, 0x5E7D45) }   // reeds
        let deck = World.deck, l = x - 4, r = x + wd + 4
        for px in [x + wd * 0.25, x + wd * 0.75] { p.px(px - 1, 0, 2.5, deck - 1, 0x3A2A1C) }   // piles in the water
        p.px(l, deck - 1, r - l, 1, 0x8A6A4A)                                             // planks
        for i in stride(from: l + 3, to: r, by: 5) { p.px(i, deck - 1, 0.6, 1, 0x5A4030) }
        for (sx, dir) in [(l, -1), (r, 1)] as [(CGFloat, CGFloat)] {                      // steps down to the banks
            for k in 0..<4 { p.px(sx + dir * CGFloat(k) * 3 - (dir < 0 ? 3 : 0), deck - 1 - CGFloat(k + 1), 3, 1, 0x7A5A3C) }
            p.px(sx - (dir < 0 ? 0 : 2), deck, 2, 5, 0x6B4B33)                            // entrance posts
        }
    }

    /// A ridge tent in three-quarter view: the front triangle with its door flaps tied back around a dark doorway,
    /// the long side of the roof running back to the right, the ridge pole poking out and a guy rope at each end.
    private static func tent(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let x = cx + shake(w, .tent), h: CGFloat = 19
        let fl = x - 25, fr = x + 3, apex = (fl + fr) / 2                   // front triangle
        let back = (apex + 20, h - 1), br = x + 25                          // ridge runs back and to the right
        p.poly([(apex, h), back, (br, 0), (fr, 0)], 0x2F5F69)                // side of the roof, in shade
        p.poly([(apex, h), back, (back.0 + 1, back.1 - 1.5), (apex + 1.5, h - 1.5)], 0x4D8E99)   // light along the ridge
        p.poly([(fl, 0), (apex, h), (fr, 0)], 0x3E7A86)                      // front canvas
        p.poly([(apex - 8, 0), (apex, 16), (apex + 8, 0)], 0x1E1A18)        // doorway
        p.poly([(apex - 8, 0), (apex - 1.5, 13), (apex - 11, 0)], 0x5B9AA5)  // flaps rolled back
        p.poly([(apex + 8, 0), (apex + 1.5, 13), (apex + 11, 0)], 0x5B9AA5)
        p.px(apex - 10, 5, 2.5, 1.2, 0xC9B48A); p.px(apex + 7.5, 5, 2.5, 1.2, 0xC9B48A)   // ties
        p.px(apex - 0.75, h - 0.5, 1.5, 3, 0x5A4030); p.px(back.0 - 0.75, back.1 - 0.5, 1.5, 3, 0x5A4030)   // pole tips
        p.c.setStrokeColor(rgb(0xB8AE9C).copy(alpha: 0.8)!); p.c.setLineWidth(0.6)                       // guy ropes
        p.c.move(to: CGPoint(x: apex - 0.5, y: p.groundY - h + 1)); p.c.addLine(to: CGPoint(x: fl - 6, y: p.groundY - 0.5))
        p.c.move(to: CGPoint(x: back.0 + 0.5, y: p.groundY - back.1 + 1)); p.c.addLine(to: CGPoint(x: br + 6, y: p.groundY - 0.5))
        p.c.strokePath()
        p.px(fl - 7, 0, 2, 1.5, 0x5A4030); p.px(br + 5, 0, 2, 1.5, 0x5A4030)                              // pegs
        if w.inside == .tent && w.peek && !w.asleep { face(p, apex - 4, 3, w: 8, h: 4) }
        if w.inside == .tent && w.asleep {
            for i in 0..<3 {
                let u = (t * 0.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let sx = apex + 4 + CGFloat(u * 8), sy = 21 + CGFloat(u * 5), a = CGFloat(1 - u) * 0.8
                p.px(sx, sy + 2, 3, 0.8, 0xC9C4BD, a); p.px(sx + 1, sy + 1, 1, 1, 0xC9C4BD, a); p.px(sx, sy, 3, 0.8, 0xC9C4BD, a)
            }
        }
    }

    private static func bush(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ which: Prop) {
        let dx = shake(w, which)
        p.px(x + dx, 0, 32, 12, 0x2F4A2C); p.px(x + 2 + dx, 12, 28, 5, 0x2F4A2C); p.px(x + 6 + dx, 17, 20, 4, 0x2F4A2C)
        p.px(x + 4 + dx, 10, 8, 4, 0x3F5F38); p.px(x + 18 + dx, 14, 8, 4, 0x3F5F38); p.px(x + 10 + dx, 6, 6, 3, 0x3F5F38)
    }

    /// A black-and-white football: white with black patches that roll by as the ball spins.
    private static func ball(_ p: Pen, _ x: CGFloat, _ w: WorldState) {
        let bounce = min(4, abs(w.ballV) / 60) * CGFloat(abs(sin(Double(w.ballSpin) / 6))) + World.lift(w.ballX)
        p.px(x + 2, bounce, 6, 8, 0xF2F0EA); p.px(x, bounce + 2, 10, 4, 0xF2F0EA)
        let roll = (w.ballSpin / 4).truncatingRemainder(dividingBy: 8), r = roll < 0 ? roll + 8 : roll
        for (px, py) in [(1, 4.5), (5, 2.5), (3, 0.5), (7, 5.5)] as [(CGFloat, CGFloat)] {
            let cx = (px + r).truncatingRemainder(dividingBy: 8) + 1                  // 1...9 across the ball
            let edge = py < 2 || py > 5                                             // top and bottom rows are narrower
            if edge && (cx < 2.5 || cx > 6.5) { continue }
            p.px(x + cx - 1, bounce + py, 2, 2, 0x1E1E1E)
        }
    }
}
