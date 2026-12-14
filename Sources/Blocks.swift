import CoreGraphics

// MARK: Block world: an original blocky sandbox. Every block has its own hand-made 10 x 10 texture and is drawn at
// 10 pt, one texel to a point (sprites are made at 5 pt and drawn double size); the far hills stay at 5 pt. Light comes from the top left: each block's top row
// is a touch lighter, its right column and bottom row a touch darker. Still things are drawn once into
// sprites and reused; only what moves (water, the torch, the door, the furnace glow, the ores) is drawn each frame.

/// Where things stand in the block world (stage points), and the timing of Claude's builds and smelts.
enum Blockworld {
    static let houseX: CGFloat = 160, towerX: CGFloat = 250, furnaceX: CGFloat = 705
    static let place = 1.6, oreIn = 1.0, ingotOut = 3.6
}

extension Scenery {
    static let block: CGFloat = 5

    enum Mat: Int { case grass, dirt, stone, cobble, log, planks, spruce, leaves, glass,
                    coal, iron, gold, gem, craftSide, furnace, chest, door }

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
        case .coal, .iron, .gold, .gem:
            let blob = hash3(u / 2, v / 2, s + m.rawValue) % (m == .gem ? 2 : 3) == 0 && u > 0 && v > 0 && u < 9 && v < 9
            if !blob { return (r < 5 ? 0x5E5E64 : pick(stone), 1) }
            switch m {
            case .coal: return ((u + v) % 3 == 0 ? 0x4A4A4E : 0x1E1E22, 1)
            case .iron: return ((u + v) % 3 == 0 ? 0xE8CCB4 : 0xC8987A, 1)
            case .gold: return ((u + v) % 3 == 0 ? 0xFFF0A0 : 0xE8C030, 1)
            default: return ((u + v) % 3 == 0 ? 0xE8FFFC : 0x4AF0E2, 1)
            }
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
                if bevel && m != .glass && m != .leaves {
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
        let X = World.fixedX, B = block, light = Pirate.light, now = Pirate.clock
        blockSky(p, x0, light, now)
        // Far hills of small blocks in the haze of the hour, for depth.
        let haze: UInt32 = light == .day ? 0x9AC4E8 : light == .dawn ? 0xC8A8B8 : light == .dusk ? 0xA8687A : 0x0A1430
        put(p, sprite("b.hills.\(light.rawValue)", 1004, 15) { q in
            let tops = [1, 1, 2, 2, 2, 1, 1, 2, 3, 3, 2, 2, 1, 1, 1, 2, 2, 3, 3, 3, 2, 1, 1, 2, 2, 1, 1, 1, 2, 3, 2, 2, 1]
            for i in 0..<201 {
                let hgt = tops[(i / 6) % tops.count]
                for j in 0..<hgt { drawBlock(q, j == hgt - 1 ? .grass : .dirt, CGFloat(i) * B, CGFloat(j) * B, seed: i * 5 + j, bevel: false) }
            }
            q.c.setFillColor(rgb(haze).copy(alpha: light == .night ? 0.75 : 0.45)!); q.c.fill(CGRect(x: 0, y: 0, width: 1004, height: 16))
        }, x0, 0)
        put(p, sprite("b.ground", 1004, 1.5) { q in                                                               // the grass
            for i in 0..<1004 {
                let hh = hash3(i, 1, 9) % 4
                q.px(CGFloat(i), 0, 1, 1, [0x5FA03A, 0x548E32, 0x6CB040, 0x4A8A2E][Int(hh)])
                if hh == 0 { q.px(CGFloat(i), 1, 1, 0.5, 0x7CC04A) }
            }
        }, x0, -1)
        // Everything is drawn at double size: blocks of 10 pt, one texel to a point. `big` hands back a Pen in
        // local half-size units anchored on the ground.
        // Tall: an oak, a trunk and a crown of leaves; now and then a leaf drifts down.
        let tx = x0 + X[.tree]!, dx = shake(w, .tree, dur: 0.6)
        big(p, tx - 5 * B + dx) { q in put(q, blockSprite("b.oak", ["  L  ", "##L##", " ### "], ["L": .log, "#": .leaves]), 0) }
        let lf = (now / 7).truncatingRemainder(dividingBy: 1)
        if lf < 0.6 { let u = CGFloat(lf / 0.6); p.px(tx + 12 + u * 10 + CGFloat(sin(Double(u) * 9)) * 1.5, 12 - u * 12, 1, 1, 0x3E7A2A) }
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 16) }
        // Home: a plank house with log corners, a glass window, a spruce roof, a door two blocks high, a torch.
        let hx = x0 + Blockworld.houseX, hd = shake(w, .cottage)
        big(p, hx + hd) { q in
            put(q, blockSprite("b.house2", ["L PPPPL", "L PPGPL", "SSSSSSS"], ["L": .log, "P": .planks, "G": .glass, "S": .spruce]), 0)
            put(q, blockSprite("b.door2", ["D", "D"], ["D": .door]), B)
        }
        if w.doorOpen { p.px(hx + 2 * B + hd, 0, 2 * B, 4 * B, 0x120C08) }
        homeState(p, hx + hd, w, t, windows: [40], wy: 11, chimney: (60, 26))
        torch(p, hx + 4.4 * B + hd, 12, t)
        // The little tower Claude builds next to the house, a block at a time; one in place during the build.
        let placing = (w.buildT ?? -1) >= Blockworld.place, tb = w.towerBlocks
        big(p, x0 + Blockworld.towerX - B) { q in
            for k in 0..<tb {
                let drop: CGFloat = placing && k == tb - 1 ? CGFloat(max(0, 1 - ((w.buildT ?? 9) - Blockworld.place) / 0.2)) * 3 : 0
                put(q, blockSprite("b.tower\(k)", ["O"], ["O": k % 2 == 0 ? .cobble : .planks]), 0, CGFloat(k) * B + drop)
            }
        }
        if placing, let b = w.buildT, b < Blockworld.place + 0.5 {                                               // a puff of dust
            let u = CGFloat((b - Blockworld.place) / 0.5), y = CGFloat(max(0, tb - 1)) * 10
            for k in 0..<4 { p.px(x0 + Blockworld.towerX - 6 + CGFloat(k) * 4 + (k < 2 ? -u * 3 : u * 3), y + u * 2, 1, 1, 0xC8C0B0, 0.8 * (1 - u)) }
        }
        // Water: a stream flowing right, glints riding it, now and then a fish leaping; a plank bridge.
        let rc = x0 + X[.river]!, half = World.width[.river]! / 2
        p.px(rc - half, 0, half * 2, 2.5, 0x2A5AC8); p.px(rc - half, 2, half * 2, 0.5, 0x5A8AE8)
        for k in 0..<8 {
            let gx = (CGFloat(k) * 13 + CGFloat(t * 8)).truncatingRemainder(dividingBy: half * 2 - 4)
            p.px(rc - half + gx, 1 + CGFloat(k % 2), 3, 0.5, 0xBFE0FF, 0.8)
        }
        let fph = now.truncatingRemainder(dividingBy: 19)
        if fph < 1 {
            let u = CGFloat(fph), fx = rc - 30 + CGFloat(hash3(Int(now / 19), 3, 3) % 50)
            p.px(fx + u * 10, 2 + CGFloat(sin(Double(u) * .pi)) * 7, 3, 1.5, 0xE8A040); p.px(fx + u * 10 - 1, 2.5 + CGFloat(sin(Double(u) * .pi)) * 7, 1, 1, 0xC87A2A)
        }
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
        // The workshop: a double chest, a furnace with a crafting table on top. The furnace burns bright and smokes
        // while Claude smelts; at night its mouth glows.
        let ws = x0 + Blockworld.furnaceX - 25, s = w.smeltT ?? -1, burning = s >= Blockworld.oreIn && s < Blockworld.ingotOut
        big(p, ws) { q in
            put(q, blockSprite("b.shop", ["CCF", "  T"], ["C": .chest, "F": .furnace, "T": .craftSide]), 0)
            q.px(4.5, 2, 1, 1.5, 0xE8C23D); q.px(0, 4.5, 10, 0.5, 0x5A3A1A)
            let fl = Int(t * 10), glow = (burning ? 0.9 : light == .night ? 0.7 : 0.45) + 0.1 * CGFloat(hash3(fl, 2, 3) % 2)
            q.px(11, 0.5, 3, 2, 0xF2A33C, glow); q.px(11.5, 0.5, 2, 1, 0xFFE08A, glow)
            if burning { for k in 0..<3 { q.px(11 + CGFloat(k), 2.5, 1, 0.5 + CGFloat(hash3(k, fl, 1) % 2) * 0.5, 0xF2A33C) } }
        }
        if burning || light == .night { p.px(ws + 21, 0, 12, 8, 0xF2A33C, burning ? 0.12 : 0.06) }
        if burning {                                                                                             // smoke
            for k in 0..<4 {
                let u = CGFloat((t * 0.4 + Double(k) / 4).truncatingRemainder(dividingBy: 1))
                p.px(ws + 25 + u * 6, 20 + u * 8, 2 + u * 2, 2, 0x9A9A9A, 0.55 * (1 - u))
            }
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
        // Little birds cross by day; fireflies by night.
        if light == .night {
            for i in 0..<10 {
                let fx = x0 + CGFloat(hash3(i, 1, 3) % 1000) + CGFloat(sin(now * 0.5 + Double(i) * 2)) * 10
                let fy = 4 + CGFloat(hash3(i, 3, 5) % 12) + CGFloat(sin(now * 0.9 + Double(i))) * 2
                let a = CGFloat(max(0, sin(now * 1.9 + Double(i) * 1.7)))
                p.px(fx, fy, 0.6, 0.6, 0xE8F27A, 0.9 * a); p.px(fx - 0.7, fy - 0.7, 2, 2, 0xE8F27A, 0.15 * a)
            }
        } else {
            let bph = now.truncatingRemainder(dividingBy: 70)
            if bph < 24 {
                for k in 0..<3 {
                    let bx = x0 - 20 + CGFloat(bph / 24) * 1044 - CGFloat(k) * 9, by = 22 + CGFloat(k % 2) * 2 + CGFloat(sin(now * 2 + Double(k))) * 0.8
                    let up = Int(now * 6 + Double(k)) % 2 == 0
                    p.px(bx, by, 1, 1, 0x2A2A34); p.px(bx - 1.5, by + (up ? 1 : 0), 1.5, 0.6, 0x2A2A34); p.px(bx + 1, by + (up ? 1 : 0), 1.5, 0.6, 0x2A2A34)
                }
            }
        }
    }

    /// The sky for the hour: a pixel sun or a moon with stars, soft clouds drifting.
    private static func blockSky(_ p: Pen, _ x0: CGFloat, _ light: Pirate.Light, _ now: Double) {
        let stops: [UInt32]
        switch light {
        case .dawn: stops = [0x4A5A9A, 0x8A9AC8, 0xE8B0A8, 0xF8D4B0]
        case .day: stops = [0x3A7CD8, 0x5A9AE4, 0x8EC4F0, 0xC4E2F6]
        case .dusk: stops = [0x2A2A5A, 0x6A4A7A, 0xD87A5A, 0xF8B060]
        case .night: stops = [0x04081A, 0x0A1430, 0x12204A, 0x1A2C5A]
        }
        put(p, sprite("b.sky.\(light.rawValue)", 1004, 30) { q in
            func ch(_ v: UInt32, _ sh: UInt32) -> Double { Double((v >> sh) & 0xFF) }
            for y in 0..<60 {
                let f = Double(59 - y) / 59 * 3, i = min(2, Int(f)), k = f - Double(i), a = stops[i], b = stops[i + 1]
                let c = [16, 8, 0].reduce(UInt32(0)) { $0 | UInt32(ch(a, UInt32($1)) + (ch(b, UInt32($1)) - ch(a, UInt32($1))) * k) << UInt32($1) }
                q.px(0, CGFloat(y) / 2, 1004, 0.5, c)
            }
        }, x0, 0)
        func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ c: UInt32, _ halo: UInt32, _ ha: CGFloat) {
            for (rr, a) in [(r * 2.6, ha * 0.5), (r * 1.8, ha)] as [(CGFloat, CGFloat)] {
                p.c.setFillColor(rgb(halo).copy(alpha: a)!); p.c.fillEllipse(in: CGRect(x: x - rr, y: p.groundY - y - rr, width: rr * 2, height: rr * 2))
            }
            var dy = -r
            while dy <= r { let half = (sqrt(max(0, r * r - dy * dy)) * 2).rounded() / 2; p.px(x - half, y + dy, half * 2, 1, c); dy += 1 }
        }
        switch light {
        case .dawn: disc(x0 + 130, 13, 3, 0xFFD8A8, 0xFFC0A0, 0.3)
        case .day: disc(x0 + 470, 25, 2.5, 0xFFFCEC, 0xFFF6D0, 0.25)
        case .dusk: disc(x0 + 760, 12, 4, 0xFFA848, 0xFF8A3A, 0.35)
        case .night:
            for i in 0..<24 {
                let tw = Int(now * 1.3 + Double(i) * 2.7) % 6 != 0
                p.px(x0 + CGFloat(hash3(i, 6, 6) % 1000), 13 + CGFloat(hash3(i, 7, 7) % 16), 0.5, 0.5, 0xE8ECF4, tw ? 0.75 : 0.25)
            }
            disc(x0 + 640, 24, 2.5, 0xF2F0E4, 0xC8D4F0, 0.18)
        }
        if light != .night {
            let (c1, c2): (UInt32, UInt32) = light == .day ? (0xFFFFFF, 0xD8E6F2) : light == .dawn ? (0xFCE0E0, 0xD8A8B8) : (0xFFC8A0, 0xC87A7A)
            for k in 0..<4 {
                let len = CGFloat([24, 18, 30, 20][k]), y = CGFloat([24, 27, 21, 25][k])
                let cx = x0 + CGFloat((now * [1.1, 0.7, 1.4, 0.9][k] + Double(k) * 263).truncatingRemainder(dividingBy: 1100)) - 50
                p.px(cx, y, len, 1.5, c2); p.px(cx + 2, y + 1, len - 4, 1.5, c1); p.px(cx + len * 0.25, y + 2.5, len * 0.4, 1.5, c1)
            }
        }
    }

    /// Draws `k` times bigger: `draw` gets a Pen in local units whose origin sits on the ground at `x`.
    private static func big(_ p: Pen, _ x: CGFloat, scale k: CGFloat = 2, _ draw: (Pen) -> Void) {
        p.c.saveGState()
        p.c.translateBy(x: (x * 2).rounded() / 2, y: (p.groundY * 2).rounded() / 2); p.c.scaleBy(x: k, y: k)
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

}
