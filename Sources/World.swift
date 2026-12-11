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
    static let snowmanX: CGFloat = 215                    // winter only, between the football field and the tree
    static let catX: CGFloat = 960                        // where the cat sleeps, right of the fire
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

/// Owner: the four seasons cycle once per real day, six hours each (local clock).
enum Season: Int, CaseIterable { case winter, spring, summer, autumn }
func season(hour: Int) -> Season { Season(rawValue: ((hour % 24 + 24) % 24) / 6)! }
/// Night for the tent's reading light: 20:00 to 06:00 local.
func isNight(hour: Int) -> Bool { hour >= 20 || hour < 6 }

/// What Claude can pull out of the river, commonest first. Weights add up to 100.
enum Fish: Int, CaseIterable {
    case minnow, perch, trout, catfish, koi, boot, goldenCarp
    static let weights = [40, 25, 15, 10, 6, 3, 1]
    var name: String {
        switch self {
        case .minnow: return "Minnow"
        case .perch: return "Perch"
        case .trout: return "Trout"
        case .catfish: return "Catfish"
        case .koi: return "Koi"
        case .boot: return "Old boot"
        case .goldenCarp: return "Golden carp"
        }
    }
    /// Body and accent colours.
    var colors: (UInt32, UInt32) {
        switch self {
        case .minnow: return (0x9FB4C4, 0x6F8797)
        case .perch: return (0x8FA94A, 0x3F5A2A)
        case .trout: return (0x8FA39A, 0xD98C8C)
        case .catfish: return (0x6E5A48, 0x4A3C30)
        case .koi: return (0xF2EEE6, 0xE8663D)
        case .boot: return (0x5A3E2A, 0x3A281C)
        case .goldenCarp: return (0xF2C14E, 0xFFE89A)
        }
    }
    /// A weighted pick from a number in 0..<100.
    static func pick(_ roll: Int) -> Fish {
        var r = roll
        for (f, w) in zip(Fish.allCases, weights) { if r < w { return f }; r -= w }
        return .minnow
    }
}

/// A cat that now and then comes to sleep by the fire.
struct Cat: Equatable {
    enum Phase: Equatable { case walkIn, sleep, walkOut }
    var x: CGFloat
    var phase: Phase
    var wag: Double? = nil        // seconds since a tap made it wag its tail
}

/// A small bird that lands on the tree and flies off when Claude comes near.
struct Bird: Equatable {
    enum Phase: Equatable { case flyIn, perched, flyAway }
    var phase: Phase
    var k: Double                 // 0...1 through flyIn / flyAway; seconds perched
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
    var season = Season.summer
    var night = false
    var reading = false            // Claude reads in the tent with a flashlight (night): the tent glows
    var ballHeld = false           // keepy-uppy: the ball is drawn by Claude's animation, not on the ground
    var marshmallowBurns = false   // this roast catches fire
    var fish: Fish?                // the catch Claude is holding up
    var fishT = 0.0                // seconds since the catch came out of the water
    var cat: Cat?
    var bird: Bird?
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
        if w.season == .winter { snowman(p, x0 + World.snowmanX) }
        tree(p, x0 + World.fixedX[.tree]! - 17, w, t)
        bird(p, x0 + World.fixedX[.tree]! - 17, w, t)
        cottage(p, x0 + World.fixedX[.cottage]! - 32, w, t)
        river(p, x0 + World.fixedX[.river]!, w, t)
        tent(p, x0 + World.fixedX[.tent]!, w, t)
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
        if let cat = w.cat { self.cat(p, x0 + cat.x, cat, t) }
        if !w.ballHeld { ball(p, x0 + w.ballX - 3.5, w) }
        if let a = w.apple { p.px(x0 + a.x - 1.5, a.y, 3, 3, 0xC8463D) }
    }

    /// Layers in front of Claude (Claude hiding behind the bush).
    static func drawFront(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        if w.inside == .hedge { bush(p, bounds.minX + World.fixedX[.hedge]! - 16, w, .hedge) }
        weather(p, bounds, w, t)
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
        if w.season == .winter {                                                 // snow on the roof (dim: burn-in)
            for (i, r) in roof.enumerated() where i % 2 == 1 { p.px(x + r.0 + 1, 17 + CGFloat(i) * 2, r.1 - 2, 1, snow, snowA) }
            p.px(x + 20, 27, 24, 1, snow, snowA); p.px(x + 43, 24.5, 8, 1, snow, snowA)
        }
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
        let canopy: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(0, 11, 34, 8), (3, 19, 28, 5), (8, 24, 18, 4),
                                                              (4, 15, 8, 4), (20, 20, 8, 3), (12, 25, 6, 2)]
        let palette: [UInt32]
        switch w.season {
        case .spring: palette = [0x3A6A36, 0x427A3C, 0x4A8642, 0x5A9650, 0x5A9650, 0x64A058]
        case .summer: palette = [0x2F5A2E, 0x356634, 0x3C7038, 0x45803F, 0x45803F, 0x4E8E46]
        case .autumn: palette = [0x8A4A22, 0xA35A26, 0xB8702E, 0xC98A34, 0xC98A34, 0xD9A040]
        case .winter: palette = []
        }
        if w.season == .winter {                                  // bare branches forking up from the trunk, snow on top
            p.px(x + 15.5 + dx, 13, 3, 11, 0x5A3E2A)
            let limbs: [(CGFloat, CGFloat, CGFloat, CGFloat, Int)] = [   // start x, start y, step x, step y, steps
                (14, 13, -2.6, 1.8, 5), (19, 14, 2.6, 1.6, 5), (15.5, 19, -2, 1.8, 4), (18, 20, 2, 1.6, 4), (17, 23, 0.6, 1.6, 2)]
            for (sx, sy, stx, sty, n) in limbs {
                for k in 0..<n { p.px(x + sx + stx * CGFloat(k) + dx, sy + sty * CGFloat(k), 2.4, 1.5, 0x5A3E2A) }
                let ex = x + sx + stx * CGFloat(n - 1) + dx, ey = sy + sty * CGFloat(n - 1)
                p.px(ex - 0.5, ey + 1.5, 3.4, 1, snow, snowA)
            }
        } else {
            for (i, cp) in canopy.enumerated() { p.px(x + cp.0 + dx, cp.1, cp.2, cp.3, palette[i]) }
        }
        switch w.season {
        case .spring:                                             // blossom, and a petal drifting down now and then
            for (bx, by) in [(5, 17), (13, 21), (24, 18), (18, 26), (9, 13), (28, 14)] as [(CGFloat, CGFloat)] {
                p.px(x + bx + dx, by, 2, 2, 0xF2B8C8)
            }
            drift(p, x + 10, t, 0xF2B8C8)
        case .summer:
            p.px(x + 26 + dx, 13, 3, 3, 0xC8463D); p.px(x + 7 + dx, 21, 3, 3, 0xC8463D)
        case .autumn:
            p.px(x + 26 + dx, 13, 3, 3, 0xC8463D)
            drift(p, x + 8, t, 0xD9862E)
        case .winter:
            if let r = w.reactions[.tree], r < 0.8 {               // a shake knocks a little snow off
                for i in 0..<5 { p.px(x + 6 + CGFloat(i) * 5, 18 - CGFloat(r) * 22 + CGFloat(i % 2) * 2, 1.5, 1.5, snow, 0.7 * (1 - CGFloat(r / 0.8))) }
            }
        }
        if w.inside == .tree && w.peek { face(p, x + 12 + dx, 16) }
    }

    /// One leaf or petal at a time drifting from the canopy down to the ground (6 s cycle, 3 s falling).
    private static func drift(_ p: Pen, _ x: CGFloat, _ t: Double, _ col: UInt32) {
        let u = t.truncatingRemainder(dividingBy: 6) / 3
        guard u < 1 else { return }
        p.px(x + CGFloat(u * 18 + sin(u * 9) * 3), 14 * CGFloat(1 - u), 2, 1.5, col, 0.9)
    }

    static let snow: UInt32 = 0xD8DEE6, snowA: CGFloat = 0.55     // dim, so static snow is safe for the OLED

    private static func snowman(_ p: Pen, _ x: CGFloat) {
        p.px(x - 5, 0, 10, 7, snow, 0.6); p.px(x - 4, 7, 8, 1, snow, 0.6)
        p.px(x - 3.5, 8, 7, 6, snow, 0.6)
        p.px(x - 1.5, 10.5, 1, 1, 0x2A2420); p.px(x + 0.5, 10.5, 1, 1, 0x2A2420); p.px(x + 1, 9.5, 2, 0.8, 0xE8863D)
        p.px(x - 4, 14, 8, 1, 0x3A3A3A); p.px(x - 2.5, 15, 5, 3, 0x3A3A3A)              // hat
        p.px(x - 9, 9, 5, 0.8, 0x5A3E2A); p.px(x + 4, 10, 5, 0.8, 0x5A3E2A)             // twig arms
    }

    /// Falling snow (winter): a few slow flakes over the whole bar, dim.
    private static func weather(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        guard w.season == .winter else { return }
        for i in 0..<14 {
            let fx = (CGFloat(i) * 71.3 + CGFloat(t * (6 + Double(i % 3)))).truncatingRemainder(dividingBy: b.width)
            let u = (t * 0.07 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + fx + CGFloat(sin(t + Double(i)) * 2), 29 * CGFloat(1 - u), 1, 1, snow, 0.5)
        }
    }

    /// The bird on the tree: flies in from the left, perches on the canopy's right shoulder, flies off up and right.
    private static func bird(_ p: Pen, _ treeX: CGFloat, _ w: WorldState, _ t: Double) {
        guard let b = w.bird else { return }
        let perch = (treeX + 31, CGFloat(19))
        var bx = perch.0, by = perch.1, flap = false
        switch b.phase {
        case .flyIn:
            let k = CGFloat(power2Out(b.k)); bx = perch.0 - 120 * (1 - k); by = perch.1 + 9 * (1 - k) * (1 - k) + 2 * sin(k * .pi)
            flap = true
        case .perched:
            if Int(b.k * 2) % 3 == 2 { by += 0 }                  // a peck now and then
        case .flyAway:
            let k = CGFloat(b.k * b.k); bx = perch.0 + 90 * k; by = perch.1 + 14 * k
            flap = true
        }
        let up = flap && Int(t * 12) % 2 == 0
        p.px(bx, by, 4, 2.5, 0x6A5A4A); p.px(bx + 3, by + 1.5, 2, 2, 0x6A5A4A)            // body, head
        p.px(bx + 5, by + 2, 1, 0.8, 0xE8A23D)                                           // beak
        p.px(bx + 4, by + 2.5, 0.8, 0.8, 0x1A1410)                                       // eye
        p.px(bx - 1.5, by + 0.5, 2, 1, 0x5A4A3A)                                         // tail
        p.px(bx + 0.5, by + (up ? 2.5 : 0.5), 2.5, up ? 2 : 1.2, 0x8A7A68)               // wing
        if b.phase == .perched { p.px(bx + 1, by - 1, 0.6, 1, 0xE8A23D); p.px(bx + 2.5, by - 1, 0.6, 1, 0xE8A23D) }
    }

    /// The cat: walks in, curls up by the fire (breathing), walks out; a tap wags its tail.
    private static func cat(_ p: Pen, _ x: CGFloat, _ cat: Cat, _ t: Double) {
        let fur: UInt32 = 0x8A8278, dark: UInt32 = 0x5E5852
        if cat.phase == .sleep {
            let br = CGFloat(sin(t * 2.2)) * 0.3
            p.px(x - 6, 0, 12, 4 + br, fur); p.px(x - 5, 4 + br, 10, 1, fur)             // curled body
            p.px(x - 2, 1, 1.2, 3, dark); p.px(x + 1.5, 1, 1.2, 3, dark)                  // stripes
            p.px(x + 4, 0, 4, 4, fur); p.px(x + 4.5, 4, 1, 1, fur); p.px(x + 6.5, 4, 1, 1, fur)   // head, ears
            p.px(x + 5, 2, 2.5, 0.6, dark)                                                // closed eyes
            let wag = cat.wag.map { $0 < 1.2 ? CGFloat(sin($0 * 14)) * 2 : 0 } ?? 0
            p.px(x - 9, 0.5 + max(0, wag), 4, 1.2, fur); p.px(x - 10, 1 + max(0, wag) * 1.5, 1.5, 1.5, fur)   // tail
        } else {
            let step = Int(t * 8) % 2 == 0
            let dir: CGFloat = cat.phase == .walkIn ? -1 : 1                              // walks left in, right out
            p.px(x - 5, 3, 10, 3.5, fur)
            for (i, lx) in [x - 4, x - 1.5, x + 1.5, x + 4].enumerated() { p.px(lx - 0.5, (i % 2 == 0) == step ? 0.6 : 0, 1.2, 3, fur) }
            let hx = dir < 0 ? x - 8 : x + 4
            p.px(hx, 5, 4, 3.5, fur); p.px(hx + 0.5, 8.5, 1, 1, fur); p.px(hx + 2.5, 8.5, 1, 1, fur)
            p.px(hx + (dir < 0 ? 0.8 : 2.2), 6.5, 0.8, 0.8, 0x2A2420)
            let tx = dir < 0 ? x + 5 : x - 6
            p.px(tx, 6, 1.2, 4, fur)
        }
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
        if w.reading {                                                        // a flashlight glow in the doorway
            let f = 0.75 + 0.1 * CGFloat(sin(t * 7)) + 0.05 * CGFloat(sin(t * 17))
            p.poly([(apex - 7, 0), (apex, 14.5), (apex + 7, 0)], 0x6A4A22)
            p.px(apex - 4, 0, 8, 6, 0xF2C14E, 0.35 * f); p.px(apex - 2, 1, 4, 3, 0xF7D06B, 0.45 * f)
        }
        if w.season == .winter {
            p.c.setFillColor(rgb(snow).copy(alpha: snowA)!)
            p.c.addLines(between: [CGPoint(x: apex, y: p.groundY - h), CGPoint(x: back.0, y: p.groundY - back.1),
                                   CGPoint(x: back.0 + 3, y: p.groundY - back.1 + 2.5), CGPoint(x: apex + 3, y: p.groundY - h + 2.5)])
            p.c.closePath(); p.c.fillPath()
        }
        if w.inside == .tent && w.peek && !w.asleep && !w.reading { face(p, apex - 4, 3, w: 8, h: 4) }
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
        if w.season == .winter { p.px(x + 7 + dx, 21, 18, 1.5, snow, snowA); p.px(x + 3 + dx, 17, 4, 1, snow, snowA); p.px(x + 26 + dx, 17, 4, 1, snow, snowA) }
    }

    /// A black-and-white football, 7 x 6 pt: white with black patches that roll by as the ball spins.
    private static func ball(_ p: Pen, _ x: CGFloat, _ w: WorldState) {
        let bounce = min(4, abs(w.ballV) / 60) * CGFloat(abs(sin(Double(w.ballSpin) / 6))) + World.lift(w.ballX)
        p.px(x + 1.5, bounce, 4, 6, 0xF2F0EA); p.px(x, bounce + 1.5, 7, 3, 0xF2F0EA)
        let roll = (w.ballSpin / 4).truncatingRemainder(dividingBy: 6), r = roll < 0 ? roll + 6 : roll
        for (px, py) in [(0.5, 3), (3.5, 1.5), (2, 0), (5, 3.5)] as [(CGFloat, CGFloat)] {
            let cx = (px + r).truncatingRemainder(dividingBy: 6) + 0.5                 // 0.5...6.5 across the ball
            let edge = py < 1 || py > 4
            if edge && (cx < 1.5 || cx > 4.5) { continue }
            p.px(x + cx - 0.75, bounce + py, 1.5, 1.5, 0x1E1E1E)
        }
    }
}
