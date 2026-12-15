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
        case .cyber: return 0x4FD8E8       // a can
        case .blocks: return 0xD8303A      // an apple
        case .dungeon: return 0x9A4FE8     // a potion
        case .desert: return 0x7A3E22      // a date
        case .factory: return 0x8A929C     // a bolt
        case .alpine: return 0xC83A3A      // a lingonberry
        case .zone: return 0x9AA0A6        // a tin
        case .biolab: return 0x6FF2A0      // a vial
        case .mythic: return 0xF2A86A      // a peach
        case .fallen: return 0xE8C25A      // a golden seed
        case .samurai: return 0xE8742A     // a persimmon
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
        case .jungle: jungle(p, x0, w, t)
        case .cyber: cyber(p, x0, w, t)
        case .blocks: blocks(p, x0, w, t)
        case .dungeon: dungeon(p, x0, w, t)
        case .desert: desert(p, x0, w, t)
        case .factory: factory(p, x0, w, t)
        case .alpine: alpine(p, x0, w, t)
        case .zone: zone(p, x0, w, t)
        case .biolab: biolab(p, x0, w, t)
        case .mythic: mythic(p, x0, w, t)
        case .fallen: fallen(p, x0, w, t)
        case .samurai: samurai(p, x0, w, t)
        }
    }

    /// The hiding spot, drawn again in front of Claude when it hides there.
    static func themedHide(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        switch w.theme {
        case .riverside: break
        case .moon, .blocks: break                                     // no hiding spot on the left
        case .dungeon: portcullis(p, cx, w, t)
        case .desert: stoneGate(p, cx, w, t)
        case .factory: crates(p, cx, w, t)
        case .ocean: kelpBed(p, cx, w, t)
        case .pirate: pirateChest(p, cx, w, t)
        case .village: teaGrove(p, cx, w, t)
        case .jungle: jungleFern(p, cx, w, t)
        case .cyber: crateStack(p, cx, w, t)
        case .alpine: iceCave(p, cx, w, t)
        case .zone: loafVan(p, cx, w, t)
        case .biolab: freezers(p, cx, w, t)
        case .mythic: stoneLion(p, cx, w, t)
        case .fallen: sarcophagus(p, cx, w, t)
        case .samurai: bamboo(p, cx, w, t)
        }
    }

    // MARK: Shared pieces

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
        case .cyber:                                                    // rain, slanting a little
            for i in 0..<40 {
                let u = (t * 1.1 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
                p.px((b.minX + (CGFloat(i) * 25.3 + CGFloat(u) * 4).truncatingRemainder(dividingBy: b.width)).rounded(), 30 * CGFloat(1 - u), 0.5, 3, 0x9AB4D8, 0.45)
            }
        case .moon:                                                     // drifting dust
            for i in 0..<6 {
                let u = (t * 0.03 + Double(i) * 0.31).truncatingRemainder(dividingBy: 1)
                p.px(b.minX + b.width * CGFloat(u), 3 + CGFloat(i % 3) * 2, 1, 1, 0xC9CED6, 0.3)
            }
        case .desert: desertWind(p, b, t)
        case .alpine: alpineSnow(p, b, t)
        case .zone: zoneDrizzle(p, b, t)
        case .biolab: labDust(p, b, t)
        case .mythic: mythLeaves(p, b, t)
        case .fallen: fallenMotes(p, b, t)
        case .samurai: samuraiLeaves(p, b, t)
        case .factory: factoryDust(p, b, t)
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
        case .ocean: octopus(p, x, t, moving: moving, wag: wag)
        case .pirate: crab(p, x, moving: moving, step: step, wag: wag)
        case .jungle: babyDino(p, x, 0, dir: moving ? cat.dir : 1, moving: moving, step: step, wag: wag, sleeping: !moving)
        case .blocks, .dungeon, .desert, .factory, .fallen: break       // no pet here
        case .biolab: labMouse(p, x, dir: moving ? cat.dir : 1, moving: moving, step: step, wag: wag, sleeping: !moving)
        case .mythic: fox(p, x, dir: moving ? cat.dir : 1, moving: moving, step: step, wag: wag, sleeping: !moving)
        case .samurai: shiba(p, x, dir: moving ? cat.dir : 1, moving: moving, step: step, wag: wag, sleeping: !moving)
        case .zone: strayDog(p, x, dir: moving ? cat.dir : 1, moving: moving, step: step, wag: wag, sleeping: !moving)
        case .alpine: snowHare(p, x, dir: moving ? cat.dir : 1, moving: moving, step: step, wag: wag, sleeping: !moving, t)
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
        let perch = w.theme == .moon ? (treeX + 104, CGFloat(14)) : w.theme == .dungeon ? (treeX + 77, CGFloat(26))
            : w.theme == .desert ? (treeX + 16, CGFloat(25)) : w.theme == .factory ? (treeX + 13, CGFloat(25))
            : w.theme == .pirate ? (treeX + 27, CGFloat(21)) : w.theme == .alpine ? (treeX + 16, CGFloat(25)) : w.theme == .zone ? (treeX + 16, CGFloat(27.5)) : w.theme == .biolab ? (treeX + 4, CGFloat(27)) : w.theme == .mythic ? (treeX - World.fixedX[.tree]! + Mythic.pineX - 5, CGFloat(25)) : w.theme == .fallen ? (treeX - World.fixedX[.tree]! + Fallen.deadTreeX + 8, CGFloat(21)) : w.theme == .samurai ? (treeX - World.fixedX[.tree]! + Samurai.gateX + 6, CGFloat(17.6))
            : (treeX + 31, CGFloat(19))   // desert: on the obelisk's tip; factory: on the boiler   // moon: beside the greenhouse; dungeon: hanging from the ceiling
        var bx = perch.0, by = perch.1
        switch b.phase {
        case .flyIn: let k = CGFloat(power2Out(b.k)); bx = perch.0 - 120 * (1 - k); by = perch.1 + 9 * (1 - k) * (1 - k)
        case .perched: break
        case .flyAway: let k = CGFloat(b.k * b.k); bx = perch.0 + 90 * k; by = perch.1 + 14 * k
        }
        let up = b.phase != .perched && Int(t * 12) % 2 == 0
        switch w.theme {
        case .dungeon: bat(p, bx, by, flying: b.phase != .perched, up: up)
        case .desert: falcon(p, bx, by, flying: b.phase != .perched, up: up)
        case .alpine: chough(p, bx, by, flying: b.phase != .perched, up: up)
        case .zone: crow(p, bx, by, flying: b.phase != .perched, up: up)
        case .biolab: moth(p, bx, by, flying: b.phase != .perched, up: up)
        case .mythic: crane(p, bx, by, flying: b.phase != .perched, up: up)
        case .fallen: raven(p, bx, by, flying: b.phase != .perched, up: up)
        case .samurai: goldenBird(p, bx, by, flying: b.phase != .perched, up: up)
        case .moon, .cyber, .blocks, .factory:                          // a drone with a blinking light
            p.px(bx - 1, by + 1, 5, 2, 0x8A929C); p.px(bx - 3, by + 3, 9, 0.6, 0x5E6670)
            p.px(bx - 3, by + 3.6, 2, 0.5, 0xC9CED6, up ? 1 : 0.4); p.px(bx + 4, by + 3.6, 2, 0.5, 0xC9CED6, up ? 0.4 : 1)
            p.px(bx + 1, by + 0.4, 1, 0.8, Int(t * 3) % 2 == 0 ? (w.theme == .cyber ? 0xE84FA8 : 0xE8463D) : 0x3A3A3A)
        case .ocean:                                                    // a small bright fish
            let wig = CGFloat(sin(t * 8)) * 0.5
            p.px(bx, by + 1, 4, 2, 0xF2C14E); p.px(bx - 1.5, by + 0.6 + wig, 1.5, 2.8, 0xE8A23D); p.px(bx + 3, by + 1.8, 0.7, 0.7, 0x1A1410)
        case .pirate: parrot(p, bx, by, flying: b.phase != .perched, up: up)
        case .jungle: pterosaur(p, bx, by, flying: b.phase != .perched, up: up)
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
        case .cyber: round(0x15161E); p.px(x + 1, b + 2.5, 5, 1, 0xE84FA8, 0.9); p.px(x + 3, b + 0.5, 1, 5, 0x4FD8E8, 0.6)
        case .riverside, .blocks, .dungeon, .desert, .factory, .alpine, .zone, .biolab, .mythic, .fallen, .samurai: break
        }
        func round(theme: WorldTheme) {
            round(theme == .pirate ? 0x6A4A2A : 0xC9B84A)
            p.px(x + 2 + CGFloat(spin) * 0.6, b + 3.5, 1, 1, 0x3A2414); p.px(x + 4 - CGFloat(spin) * 0.4, b + 3.5, 1, 1, 0x3A2414)
        }
    }
}
