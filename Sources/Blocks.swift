import CoreGraphics

// MARK: Block world: an original blocky sandbox. Every block is 5 pt (10 x 10 device pixels) with its own
// hand-made 10 x 10 texture; one texel is one device pixel. Light comes from the top left: each block's top row
// is a touch lighter, its right column and bottom row a touch darker. Still things are drawn once into
// sprites and reused; only what moves (water, fire, torch, door, ores, the chicken) is drawn each frame.

extension Scenery {
    static let block: CGFloat = 5

    enum Mat: Int { case grass, dirt, stone, cobble, log, planks, spruce, leaves, glass, farmland, wheat, woolRed, woolWhite,
                    coal, iron, gold, gem, craftTop, craftSide, furnace, chest, door }

    /// Texel colour (and alpha) at (u, v) in a block of `m`; v counts down from the top. `s` varies each block.
    static func texel(_ m: Mat, _ u: Int, _ v: Int, _ s: Int) -> (UInt32, CGFloat) {
        let h = hash3(u, v, s), r = Int(h % 100)
        func pick(_ c: [UInt32]) -> UInt32 { c[Int(h / 7) % c.count] }
        let dirt: [UInt32] = [0x8B5E3C, 0x7A5032, 0x6E4A2C, 0x96694A]
        let stone: [UInt32] = [0x8C8C8E, 0x7E7E82, 0x74747A, 0x9A9A9C]
        switch m {
        case .grass:
            let edge = 2 + Int(hash3(u, 0, s) % 3)                     // the grass hangs down unevenly
            if v < edge { return (v == 0 ? (r < 40 ? 0x7CC04A : 0x6CB040) : pick([0x5FA03A, 0x548E32, 0x4A8A2E]), 1) }
            return (pick(dirt), 1)
        case .dirt: return (r < 6 ? 0x5A3C24 : pick(dirt), 1)
        case .stone: return (r < 5 ? 0x5E5E64 : pick(stone), 1)
        case .cobble:                                                    // rounded stones in grey mortar
            let cu = (u + (v / 3 % 2) * 2) % 5, cv = v % 3
            if cu == 4 || cv == 2 { return (0x5C5C62, 1) }
            return (cu == 0 && cv == 0 ? 0xB0B0B4 : pick([0x9A9A9E, 0x8A8A8E, 0x7C7C80]), 1)
        case .log:                                                       // bark in vertical ridges
            let ridge = (u + Int(hash3(0, v / 3, s) % 2)) % 3 == 0
            return (ridge ? 0x4A3420 : pick([0x6B4E2E, 0x5E4428, 0x76563A]), 1)
        case .planks, .spruce, .chest:
            let board = v < 3 ? 0 : v < 5 ? 1 : v < 8 ? 2 : 3, seamV = v == 2 || v == 4 || v == 7 || v == 9
            let seamU = u == (board * 3 + s) % 10
            let wood: [UInt32] = m == .spruce ? [0x7A5A3A, 0x6E5034, 0x664A30] : m == .chest ? [0xB07A3A, 0xA06E34, 0x96662E]
                                                                              : [0xB8945A, 0xAC8850, 0xA07E4A]
            if seamV || seamU { return (m == .spruce ? 0x4A3420 : 0x6E5030, 1) }
            return (pick(wood), 1)
        case .leaves:
            if r < 9 { return (0x1F4416, 1) }
            return (pick([0x3E7A2A, 0x356B24, 0x4A8A32, 0x2E6420]), 1)
        case .glass:
            if u == 0 || v == 0 || u == 9 || v == 9 { return (0xD8EEF2, 0.9) }
            if u + v == 6 || u + v == 7 || (u + v == 12 && u > 4) { return (0xFFFFFF, 0.55) }
            return (0x9FD8F0, 0.12)
        case .farmland:
            return (v % 3 == 0 ? 0x3E2814 : pick([0x5A3A22, 0x4E321C, 0x62402A]), 1)
        case .wheat:                                                     // ripe wheat: golden stalks, heavy heads
            let stalk = u % 2 == (s % 2)
            if !stalk { return (0, 0) }
            return (v < 4 ? pick([0xE8C85A, 0xD8B44A, 0xC9A23A]) : (r < 50 ? 0xB8A040 : 0x8A9A3A), 1)
        case .woolRed: return (pick([0xC83A32, 0xB0302A, 0xD04A40]), 1)
        case .woolWhite: return (pick([0xF0F0EC, 0xE4E4DE, 0xDADAD2]), 1)
        case .coal, .iron, .gold, .gem:
            let blob = hash3(u / 2, v / 2, s + m.rawValue) % (m == .gem ? 2 : 3) == 0 && u > 0 && v > 0 && u < 9 && v < 9
            if !blob { return (r < 5 ? 0x5E5E64 : pick(stone), 1) }
            switch m {
            case .coal: return ((u + v) % 3 == 0 ? 0x4A4A4E : 0x1E1E22, 1)
            case .iron: return ((u + v) % 3 == 0 ? 0xE8CCB4 : 0xC8987A, 1)
            case .gold: return ((u + v) % 3 == 0 ? 0xFFF0A0 : 0xE8C030, 1)
            default: return ((u + v) % 3 == 0 ? 0xE8FFFC : 0x4AF0E2, 1)
            }
        case .craftTop:                                                  // a work surface with a grid scored in
            if v < 2 { return (u % 3 == 0 ? 0x6E5030 : pick([0xA07E4A, 0x96764A]), 1) }
            return texel(.planks, u, v, s)
        case .craftSide:                                                 // planks with a saw and a hammer hung up
            if v >= 3 && v <= 5 && u >= 1 && u <= 4 { return (v == 3 ? 0xB8BCC4 : 0x8A8E96, 1) }
            if u == 7 && v >= 3 && v <= 8 { return (0x5A3E24, 1) }
            if v == 3 && u >= 6 && u <= 8 { return (0x6E747C, 1) }
            return texel(.planks, u, v, s)
        case .furnace:                                                   // cobble with a dark mouth
            if u >= 2 && u <= 7 && v >= 5 && v <= 8 { return (0x141416, 1) }
            if u >= 2 && u <= 7 && v == 2 { return (0x3A3A40, 1) }
            return texel(.cobble, u, v, s)
        case .door:
            if u == 0 || u == 9 || v == 0 { return (0x5A3E24, 1) }
            if v >= 2 && v <= 4 && u >= 2 && u <= 7 { return (0x3A2A1A, 1) }   // a small window
            if u == 7 && v == 6 { return (0x8A8E96, 1) }                       // the handle
            return (pick([0x9C7A46, 0x8E6E40]), 1)
        }
    }

    static func hash3(_ a: Int, _ b: Int, _ c: Int) -> UInt32 {
        var x = UInt32(truncatingIfNeeded: a &* 73856093 ^ b &* 19349663 ^ c &* 83492791)
        x ^= x >> 13; x = x &* 0x5bd1e995; x ^= x >> 15
        return x
    }

    /// One block at (x, y) (bottom-left, y up from the ground), texel by texel, with its bevel.
    static func drawBlock(_ p: Pen, _ m: Mat, _ x: CGFloat, _ y: CGFloat, seed s: Int, bevel: Bool = true) {
        let t: CGFloat = 0.5
        for v in 0..<10 {
            for u in 0..<10 {
                var (c, a) = texel(m, u, v, s)
                guard a > 0 else { continue }
                if bevel && m != .glass && m != .wheat && m != .leaves {
                    if v == 0 { c = shade(c, 1.12) } else if u == 9 || v == 9 { c = shade(c, 0.78) }
                }
                p.px(x + CGFloat(u) * t, y + CGFloat(9 - v) * t, t, t, c, a)
            }
        }
    }

    static func shade(_ c: UInt32, _ k: CGFloat) -> UInt32 {
        func ch(_ s: UInt32) -> UInt32 { UInt32(min(255, max(0, (CGFloat((c >> s) & 0xFF) * k).rounded()))) }
        return ch(16) << 16 | ch(8) << 8 | ch(0)
    }

    // MARK: Sprites: still things drawn once

    private static var sprites: [String: CGImage] = [:]

    /// A sprite `w` x `h` pt drawn by `draw` with a ground-based Pen (y up from the bottom), at 2 px per pt.
    static func sprite(_ key: String, _ w: CGFloat, _ h: CGFloat, _ draw: (Pen) -> Void) -> CGImage? {
        if let s = sprites[key] { return s }
        guard let ctx = CGContext(data: nil, width: Int(w * 2), height: Int(h * 2), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.setShouldAntialias(false)
        ctx.translateBy(x: 0, y: h * 2); ctx.scaleBy(x: 2, y: -2)       // y down, like the stage
        draw(Pen(c: ctx, groundY: h))
        let img = ctx.makeImage()
        sprites[key] = img
        return img
    }

    /// Puts a sprite with its bottom-left at (x, y above the ground), on whole device pixels.
    static func put(_ p: Pen, _ img: CGImage?, _ x: CGFloat, _ y: CGFloat = 0) {
        guard let img else { return }
        let w = CGFloat(img.width) / 2, h = CGFloat(img.height) / 2
        let gx = (x * 2).rounded() / 2, gy = ((p.groundY - y) * 2).rounded() / 2
        p.c.saveGState(); p.c.interpolationQuality = .none
        p.c.translateBy(x: gx, y: gy); p.c.scaleBy(x: 1, y: -1)
        p.c.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
        p.c.restoreGState()
    }

    /// A sprite of single blocks laid out on a grid: `rows` from the bottom, each a string, one char per block.
    static func blockSprite(_ key: String, _ rows: [String], _ legend: [Character: Mat]) -> CGImage? {
        let cols = rows.map(\.count).max() ?? 0
        return sprite(key, CGFloat(cols) * block, CGFloat(rows.count) * block) { p in
            for (j, row) in rows.enumerated() {
                for (i, ch) in row.enumerated() {
                    guard let m = legend[ch] else { continue }
                    drawBlock(p, m, CGFloat(i) * block, CGFloat(j) * block, seed: i * 31 + j * 7 + key.count)
                }
            }
        }
    }

    // MARK: The world

    static func blocks(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX, B = block
        // Far hills of blocks, dim, for depth.
        put(p, sprite("b.hills", 1004, 15) { q in
            let tops = [1, 1, 2, 2, 2, 1, 1, 2, 3, 3, 2, 2, 1, 1, 1, 2, 2, 3, 3, 3, 2, 1, 1, 2, 2, 1, 1, 1, 2, 3, 2, 2, 1]
            for i in 0..<201 {
                let hgt = tops[(i / 6) % tops.count]
                for j in 0..<hgt { drawBlock(q, j == hgt - 1 ? .grass : .dirt, CGFloat(i) * B, CGFloat(j) * B, seed: i * 5 + j, bevel: false) }
            }
            q.c.setFillColor(rgb(0x000000).copy(alpha: 0.7)!); q.c.fill(CGRect(x: 0, y: 0, width: 1004, height: 16))
            q.c.setFillColor(rgb(0x1A2A4A).copy(alpha: 0.25)!); q.c.fill(CGRect(x: 0, y: 0, width: 1004, height: 16))   // a blue haze for distance
        }, x0, 0)
        // The grass along the ground.
        put(p, sprite("b.ground", 1004, 1.5) { q in
            for i in 0..<1004 * 2 {
                let x = CGFloat(i) * 0.5, hh = hash3(i, 1, 9) % 4
                q.px(x, 0, 0.5, 1, [0x5FA03A, 0x548E32, 0x6CB040, 0x4A8A2E][Int(hh)])
                if hh == 0 { q.px(x, 1, 0.5, 0.5, 0x7CC04A) }
            }
        }, x0, -1)
        // Tall: an oak of logs and leaves.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        put(p, blockSprite("b.tree", ["  L  ", "  L  ", "#####", "#####", " ### "], ["L": .log, "#": .leaves]), tx - 2.5 * B + dx)
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 16) }
        // Home: a plank house on a cobble footing, log corners, a glass window, a spruce roof, a torch by the door.
        let hx = x0 + X[.cottage]! - 32.5, hd = shake(w, .cottage)
        put(p, blockSprite("b.house", [" CCC CCCCCCCCC ", " LPP PPLPGGGPL ", " LPPPPPLPGGGPL ", " LPPPPPLPPPPPL ", "SSSSSSSSSSSSSSS", "  SSSSSSSSSSS  "],
                           ["C": .cobble, "L": .log, "P": .planks, "G": .glass, "S": .spruce]), hx - B + hd)
        put(p, blockSprite("b.door", ["D", "D"], ["D": .door]), hx + 3 * B + hd)
        if w.doorOpen { p.px(hx + 3 * B + hd, 0, B, 2 * B, 0x120C08) }
        homeState(p, hx, w, t, windows: [40.5, 45.5], wy: 4, chimney: (52, 29))
        torch(p, hx + 4.6 * B + hd, 7.5, t)
        // Everything below is drawn at double size (one texel = one point) so it reads at a glance; the house and
        // the oak keep the fine texture. `big` hands back a Pen in local half-size units anchored on the ground.
        // A wheat farm: farmland, ripe wheat swaying a little, a water block in the middle.
        let fx = x0 + 295
        big(p, fx) { q in
            put(q, sprite("b.farm", 25, 2.5) { r in for i in 0..<5 where i != 2 { drawBlock(r, .farmland, CGFloat(i) * B, -2.5, seed: i) } }, 0)
            water(q, 2 * B, B, 0, 2.5, t)
            for i in 0..<5 where i != 2 {
                for k in 0..<5 {
                    let sx = CGFloat(i) * B + CGFloat(k), hh = 6 + CGFloat(hash3(i, k, 7) % 3) * 0.5
                    let sway = CGFloat(sin(t * 0.9 + Double(i) * 0.6 + Double(k))) > 0.6 ? 0.5 : 0 as CGFloat
                    q.px(sx, 2.5, 0.5, hh - 4.5, k % 2 == 0 ? 0x9A9A3A : 0x8A8A32)
                    q.px(sx + sway, hh - 2, 0.5, 2, [0xE8C85A, 0xD8B44A, 0xC9A23A][(i + k) % 3])
                    q.px(sx + sway, hh, 0.5, 0.5, 0xF2DC7A)
                }
            }
        }
        // Water: a stream with a plank bridge on log posts, steps at each end.
        let rc = x0 + X[.river]!, half = World.width[.river]! / 2
        water(p, rc - half, half * 2, 0, 2.5, t, texel: 1)
        put(p, sprite("b.bridge", 132, 4.5) { q in
            for i in 0..<104 {                                           // a plank slab deck from x 14 to 118, 1 pt texels
                let x = 14 + CGFloat(i), c = [0xB8945A, 0xAC8850, 0xA07E4A][Int(hash3(i, 3, 3) % 3)] as UInt32
                q.px(x, 2, 1, 1, i % 6 == 0 ? 0x6E5030 : shade(c, 0.8)); q.px(x, 3, 1, 1, i % 6 == 0 ? 0x6E5030 : c)
            }
            for k in 0..<3 {                                             // steps up at each end
                let hgt = CGFloat(k + 1) * 4 / 3
                for sx in [2 + CGFloat(k) * 4, 126 - CGFloat(k) * 4] {
                    q.px(sx, 0, 4, hgt, 0xA88450); q.px(sx, hgt - 1, 4, 1, 0xC8A46A); q.px(sx + 3, 0, 1, hgt, 0x7A5A36)
                }
            }
            for px in [14.0, 64, 114] { q.px(CGFloat(px), 0, 3, 2, 0x5E4428); q.px(CGFloat(px), 0, 1, 2, 0x4A3420) }
        }, rc - 66, 0)
        if let r = w.reactions[.river], r < 1 { p.px(rc + 10 - CGFloat(r) * 14, 2.5, 2 + CGFloat(r) * 28, 1, 0xBFE6FF, 0.8 * (1 - CGFloat(r))) }
        // Warm spot: a ring of cobble, crossed logs, a pixel fire, sparks.
        let cf = x0 + X[.campfire]!, bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1, flick = Int(t * 10)
        big(p, cf - 24) { q in
            put(q, sprite("b.fire", 24, 5) { r in
                for i in 0..<48 { let (c, _) = texel(.cobble, i % 10, 9 - (i / 10) % 2, i); r.px(CGFloat(i) * 0.5, 0, 0.5, 1.5, c) }
                for i in 0..<36 { r.px(3 + CGFloat(i) * 0.5, 1.5, 0.5, 1.5, [0x6B4E2E, 0x5E4428, 0x76563A][i % 3]) }
                for i in 0..<28 { r.px(5 + CGFloat(i) * 0.5, 3, 0.5, 1.5, [0x5E4428, 0x4A3420][i % 2]) }
                for i in 0..<20 { r.px(7 + CGFloat(i) * 0.5, 2.5, 0.5, 0.5, 0xF2A33C) }                  // embers
            }, 0)
            for k in 0..<16 {
                let fh = (CGFloat(4 + (hash3(k, flick, 1) % 4)) * (bright ? 1.2 : 0.95) * (1 - abs(CGFloat(k) - 7.5) / 11) * 2).rounded() / 2
                let fx2 = 8 + CGFloat(k) * 0.5
                q.px(fx2, 4, 0.5, fh, 0xD8502A); q.px(fx2, 4, 0.5, (fh * 1.4).rounded() / 2, 0xF2862A); q.px(fx2, 4, 0.5, (fh * 0.8).rounded() / 2, 0xF7C04A)
            }
            for j in 0..<3 {                                             // sparks
                let u = (t * 0.7 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
                q.px(10 + CGFloat(j) * 1.5, 10 + (CGFloat(u) * 8).rounded() / 2, 0.5, 0.5, 0xFFD06A, 1 - CGFloat(u))
            }
        }
        // A workshop: a big chest, a furnace with a crafting table on top.
        let ws = x0 + 742
        big(p, ws) { q in
            put(q, blockSprite("b.shop", ["CCF", "  T"], ["C": .chest, "F": .furnace, "T": .craftSide]), 0)
            q.px(4.5, 2, 1, 1.5, 0xE8C23D); q.px(0, 4.5, 10, 0.5, 0x5A3A1A)
            let glow = 0.55 + 0.25 * CGFloat(sin(t * 3)) + 0.1 * CGFloat(hash3(flick, 2, 3) % 2)
            q.px(11, 0.5, 3, 2, 0xF2A33C, glow); q.px(11.5, 0.5, 2, 1, 0xFFE08A, glow)
        }
        // The mine: a hill of stone with grass on its shoulders, a cave, ores, and the diamond Claude digs out.
        big(p, x0 + X[.mine]! - 55) { q in
            put(q, blockSprite("b.hill", ["GSSSSSSSSSG", " GGSSSSSGG ", "   GScSG   "], ["S": .stone, "G": .grass, "c": .cobble]), 0)
            q.px(5 * B, 0, B, 2 * B, 0x0C0C0E)                                                                       // the cave
            for (k, (i, j, m)) in [(3, 0, Mat.coal), (4, 1, .iron), (6, 1, .gold), (8, 0, .iron), (7, 0, .coal)].enumerated() {
                put(q, blockSprite("b.ore\(k)", ["O"], ["O": m]), CGFloat(i) * B, CGFloat(j) * B)
            }
            let dx2 = B, dy: CGFloat = 0                                 // the diamond: column 1, on the ground
            if w.oreBack == nil { put(q, blockSprite("b.diamond", ["O"], ["O": .gem]), dx2, dy) }
            else { q.px(dx2, dy, B, B, 0x1A1A1E); q.px(dx2, dy + B - 0.5, B, 0.5, 0x2A2A30) }
            if let m = w.mineT {
                if m < mineBreak {                                       // cracks spread in four stages
                    let stage = Int(m / mineBreak * 4)
                    for (n, (cu, cv)) in [(4, 5), (5, 4), (3, 6), (6, 3), (2, 6), (6, 7), (7, 2), (2, 3), (4, 8), (8, 5), (1, 4), (5, 1)].enumerated() where n < (stage + 1) * 3 {
                        q.px(dx2 + CGFloat(cu) * 0.5, dy + CGFloat(9 - cv) * 0.5, 0.5, 0.5, 0x0E0E12)
                    }
                    if fmod(m, 0.72) > 0.58 { for k in 0..<3 { q.px(dx2 - 0.5 - CGFloat(k) * 0.5, dy + 2 + CGFloat(k) * 0.5, 0.5, 0.5, k == 0 ? 0x9FFFF4 : 0x9A9A9E) } }
                } else if m < mineBreak + 0.6 {                          // it bursts into bits
                    let u = CGFloat((m - mineBreak) / 0.6)
                    for k in 0..<8 {
                        let a = Double(k) / 8 * 2 * .pi
                        q.px(dx2 + 2.5 + (CGFloat(cos(a)) * 5 * u).rounded() / 2, dy + 2.5 + (CGFloat(sin(a)) * 4 * u - 3 * u * u).rounded() / 2, 0.5, 0.5,
                             k % 2 == 0 ? 0x3ED8CC : 0x8A8A8E, 1 - u)
                    }
                }
            }
        }
    }

    /// Draws at double size: `draw` gets a Pen in half-size units whose origin sits on the ground at `x`.
    private static func big(_ p: Pen, _ x: CGFloat, _ draw: (Pen) -> Void) {
        p.c.saveGState()
        p.c.translateBy(x: (x * 2).rounded() / 2, y: (p.groundY * 2).rounded() / 2); p.c.scaleBy(x: 2, y: 2)
        draw(Pen(c: p.c, groundY: 0))
        p.c.restoreGState()
    }

    /// Water blocks: blue with moving glints and a lighter surface line.
    private static func water(_ p: Pen, _ x: CGFloat, _ w: CGFloat, _ y: CGFloat, _ h: CGFloat, _ t: Double, texel s: CGFloat = 0.5) {
        p.px(x, y, w, h, 0x2A5AC8); p.px(x, y + h - s, w, s, 0x5A8AE8)
        let n = Int(w / 4)
        for k in 0..<n where (Int(t * 2) + k * 3) % 5 == 0 { p.px(x + CGFloat(k) * 4 + 1, y + h - 2 * s, 3 * s, s, 0xBFE0FF, 0.8) }
    }

    /// A wall torch: a stick and a flickering flame.
    private static func torch(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ t: Double) {
        p.px(x, y, 1, 3, 0x6E5030)
        let f = hash3(Int(t * 8), 4, 4) % 2
        p.px(x - 0.5 + CGFloat(f) * 0.5, y + 3, 1.5, 1.5, 0xF2A33C); p.px(x, y + 3.5, 1, 1, 0xFFE08A)
        p.px(x - 1.5, y + 2, 4, 4, 0xF2C14E, 0.12)
    }

    /// The chicken: a white block body, a red comb, a yellow beak, pecking now and then.
    static func chicken(_ p: Pen, _ x: CGFloat, _ cat: Cat, _ t: Double) {
        let moving = cat.phase != .sleep && cat.phase != .inTent, d: CGFloat = moving ? cat.dir : 1
        let peck = !moving && fmod(t, 3) < 0.4, step = Int(t * 8) % 2 == 0
        for (i, lx) in [x - 1.5, x + 0.5].enumerated() { p.px(lx, (moving && (i == 0) == step) ? 0.5 : 0, 0.5, 1.5, 0xE8A02A) }
        p.px(x - 3, 1.5, 6, 4, 0xF4F4F0); p.px(x - 3, 1.5, 6, 0.5, 0xD8D8D0); p.px(x - 3 - d * 0.5 * (d < 0 ? -1 : 1), 3, 1, 2, 0xE4E4DC)
        let hx = d > 0 ? x + 1.5 : x - 4, hy: CGFloat = peck ? 2.5 : 5
        p.px(hx, hy, 2.5, 2.5, 0xF4F4F0); p.px(d > 0 ? hx + 2.5 : hx - 1, hy + 0.5, 1, 1, 0xE8A02A)
        p.px(hx + 0.5, hy + 2.5, 1.5, 0.5, 0xD8302A); p.px(d > 0 ? hx + 1.5 : hx + 0.5, hy - 0.5, 0.5, 1, 0xD8302A)
        p.px(d > 0 ? hx + 1.5 : hx + 0.5, hy + 1.5, 0.5, 0.5, 0x1A1410)
    }
}
