import CoreGraphics
import Foundation

// MARK: Factory floor: an original side-view workshop in big pixels (one texel = 1 pt), lit by hanging lamps in a
// dark hall. One production line runs the width of the bar and never stops on its own: ore drops from a hopper onto
// the belt, goes through the furnace and comes out a glowing ingot that cools as it rides; a robot arm lifts it into
// the assembler, which stamps it into a gear; the gear rides on, up a short incline into a crate on a flatcar, which
// rolls off full and comes back empty. Claude loads ore, fixes the assembler when it jams, and drives the arm.

/// The production line: where things are (stage points) and when (seconds of line time). Item k drops from the
/// hopper at line time k * period; everything after that follows from its age, so the drawing needs no state.
enum Line {
    static let speed: CGFloat = 12, period = 4.0
    static let beltStart: CGFloat = 385, beltEnd: CGFloat = 862, beltTop: CGFloat = 4
    static let placeX: CGFloat = 398, hopperX: CGFloat = 412
    static let furnaceIn: CGFloat = 452, furnaceOut: CGFloat = 488
    static let consoleX: CGFloat = 560, pickX: CGFloat = 590
    static let shoulder = CGPoint(x: 620, y: 10), armLink: CGFloat = 18
    static let pickGrip = CGPoint(x: 590, y: 8.5), dropGrip = CGPoint(x: 652, y: 24)
    static let assemblerOut: CGFloat = 697
    static let liftTop = CGPoint(x: 882, y: 13)
    static let furnaceDwell = 2.0, armTime = 1.6, assembleTime = 2.4, inclineTime = 1.8
    static let toFurnace = Double((furnaceIn - hopperX) / speed)
    static let grabAge = toFurnace + furnaceDwell + Double((pickX - furnaceOut) / speed)
    static let outAge = grabAge + armTime + assembleTime
    static let endAge = outAge + Double((beltEnd - assemblerOut) / speed)
    static let crateAge = endAge + inclineTime + 0.3
    /// Claude's ore rides from where it is set down to the furnace; a robot comes out of the assembler this long after.
    static let oreRide = Double((furnaceIn - placeX) / speed)
    static let robotDelay = oreRide + furnaceDwell + Double((pickX - furnaceOut) / speed) + armTime + assembleTime
    /// The flatcar: home under the incline while its crate fills, then off to the right with the full crate and
    /// back with an empty one.
    static let carCycle = 24.0, carHome: CGFloat = 889
    static func wrap(_ v: Double, _ m: Double) -> Double { let r = v.truncatingRemainder(dividingBy: m); return r < 0 ? r + m : r }
    static func carPhase(_ lt: Double) -> Double { wrap(lt, carCycle) }
    static func carX(_ lt: Double) -> CGFloat {
        let ph = carPhase(lt)
        if ph < 19.5 || ph >= 23.5 { return carHome }
        let k = CGFloat(ph < 21.5 ? (ph - 19.5) / 2 : (23.5 - ph) / 2)
        return carHome + 150 * k * k
    }
    /// Home with an open crate, with time to climb in before it leaves.
    static func carWaiting(_ lt: Double) -> Bool { carPhase(lt) < 17 }
}

/// The little robot from the rare run of the line.
struct Bot: Equatable {
    enum Phase { case ride, hop, follow, toCart, climb, crated }
    var x: CGFloat
    var phase: Phase
    var from = 0.0     // line time it came out of the assembler
    var t = 0.0        // seconds in this phase
    var dir: CGFloat = 1
}

private enum Fz {
    static let steelHi: UInt32 = 0x8A96A6, steel: UInt32 = 0x5E6A7A, steelLo: UInt32 = 0x3E4652, steelDark: UInt32 = 0x2A3038
    static let hazard: UInt32 = 0xC89A20, ink: UInt32 = 0x1E2024
    static let wood: UInt32 = 0x9A6A3A, woodLo: UInt32 = 0x7A522A, woodEdge: UInt32 = 0x5A3A1E
    static let lamp: UInt32 = 0xFFE2A0
    static let lamps: [CGFloat] = [190, 420, 640, 830]
}

extension Scenery {
    // MARK: The world

    static func factory(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let X = World.fixedX
        // The hall: dark ribbed walls, a pipe along them, a steel truss overhead, lamps throwing warm cones.
        put(p, sprite("f.wall", 1004, 30) { q in
            for x in 0..<1004 {
                q.px(CGFloat(x), 0, 1, 30, x % 24 == 0 ? 0x0B0D0F : x % 3 == 0 ? 0x16191D : 0x121418)
            }
            q.px(0, 16, 1004, 1.5, 0x262B32); q.px(0, 17, 1004, 0.5, 0x323840)                                       // a pipe
            for k in 0..<26 { q.px(CGFloat(k) * 40 + 12, 15.5, 2, 2.5, 0x343A42) }                                    // flanges
        }, x0, 0)
        put(p, sprite("f.truss", 1004, 5) { q in
            q.px(0, 0, 1004, 0.8, 0x30363E); q.px(0, 4.2, 1004, 0.8, 0x30363E)
            for x in 0..<1004 {
                let u = Double(x % 12), y = abs(u - 6) / 6 * 3.4
                q.px(CGFloat(x), 0.8 + CGFloat(y), 1, 0.8, 0x2A3038)
            }
        }, x0, 25)
        for lx in Fz.lamps {
            let cx = x0 + lx
            p.poly([(cx - 3, 22), (cx + 3, 22), (cx + 24, 0), (cx - 24, 0)], Fz.lamp, 0.05)
            p.c.setFillColor(rgb(Fz.lamp).copy(alpha: 0.08)!); p.c.fillEllipse(in: CGRect(x: cx - 26, y: p.groundY - 2, width: 52, height: 3))
            p.px(cx - 0.5, 25, 1, 5, 0x2A3038)                                                                       // cable
            p.px(cx - 2, 23.5, 4, 1.5, 0x3A424C); p.px(cx - 3, 22.5, 6, 1, 0x4A5462); p.px(cx - 2, 22, 4, 0.5, 0xFFF4D0)
        }
        put(p, sprite("f.floor", 1004, 1.5) { q in
            for i in 0..<1004 {
                q.px(CGFloat(i), 0, 1, 1.5, hash3(i, 2, 7) % 4 == 0 ? 0x34383E : 0x3A3E44)
                if (i / 4) % 2 == 0 { q.px(CGFloat(i), 1, 1, 0.5, 0x8A7A2E) }                                         // the walkway line
            }
        }, x0, -1)
        if w.inside != .hedge { themedHide(p, x0 + X[.hedge]!, w, t) }
        boiler(p, x0 + X[.tree]!, w, t)
        controlRoom(p, x0 + X[.cottage]!, w, t)
        oreCart(p, x0 + X[.cart]! - 15)
        belt(p, x0, w.lineT)
        hopper(p, x0)
        furnace(p, x0 + X[.furnace]!, w, t)
        assembler(p, x0, w, t)
        dock(p, x0, w, t)
        items(p, x0, w)
        robotArm(p, x0, w, t)
        console(p, x0, w, t)
        if let b = w.bot { robot(p, x0, b, w, t) }
    }

    /// The hiding spot: crates on a pallet, a gear stencilled on each.
    static func crates(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        put(p, pixelArt("f.crates", 30, 21) { x, y in
            if y == 20 { return x % 4 == 3 ? nil : Fz.woodEdge }                                                    // pallet
            func box(_ x0: Int, _ y0: Int) -> UInt32? {
                let u = x - x0, v = y - y0
                guard u >= 0 && u < 14 && v >= 0 && v < 9 else { return nil }
                if u == 0 || u == 13 || v == 0 || v == 8 || u == v + 2 { return Fz.woodEdge }                       // frame and brace
                let g = hypot(Double(u) - 6.5, Double(v) - 4)
                if g < 2.2 && g > 1 || (g >= 2.2 && g < 3 && (u + v) % 2 == 0) { return 0x3A2614 }                 // a gear stencil
                return v % 3 == 0 ? Fz.woodLo : Fz.wood
            }
            return box(0, 11) ?? box(15, 11) ?? box(7, 2)
        }, cx - 15 + shake(w, .hedge))
    }

    /// The tall thing: a riveted boiler on legs, a pressure gauge whose needle wavers, a valve that lets off steam, a
    /// ladder up its side and a pipe up into the roof.
    private static func boiler(_ p: Pen, _ tx: CGFloat, _ w: WorldState, _ t: Double) {
        let dx = shake(w, .tree, dur: 0.6), bx = tx - 9 + dx
        p.px(bx + 6, 25, 3, 5, Fz.steelLo); p.px(bx + 6, 25, 1, 5, Fz.steel); p.px(bx + 5, 27, 5, 1, Fz.steelDark)   // the pipe
        put(p, pixelArt("f.boiler", 18, 26) { x, y in
            if x >= 15 { return x == 16 ? (y % 2 == 0 && y >= 2 ? 0x7A8492 : nil) : (y >= 2 ? Fz.steelLo : nil) }   // ladder
            if y >= 22 { return x == 2 || x == 3 || x == 11 || x == 12 ? Fz.steelDark : nil }                      // legs
            let cap = y < 3 ? inEllipse(x, y, 7.5, 3, 7, 3) : y > 18 ? inEllipse(x, y, 7.5, 18.5, 7, 3.5) : x >= 1 && x <= 14
            guard cap else { return nil }
            if hypot(Double(x) - 5.5, Double(y) - 10.5) < 2.8 { return hypot(Double(x) - 5.5, Double(y) - 10.5) < 2 ? 0xE8ECEF : Fz.steelDark }   // gauge
            if y == 6 || y == 15 { return x % 2 == 0 ? 0x9AA6B6 : 0x4A5462 }                                        // riveted bands
            return x <= 3 ? Fz.steelHi : x >= 12 ? Fz.steelLo : Fz.steel
        }, bx)
        let a = -0.6 + 0.35 * sin(t * 0.7) + 0.05 * sin(t * 9)                                                     // the needle
        p.px(bx + 5.5 + CGFloat(cos(a + .pi / 2)) * 1.2, 15 + CGFloat(sin(a + .pi / 2)) * 1.2, 1, 1, 0xC83A2A)
        p.px(bx + 5.5, 15, 0.5, 0.5, 0x2A3038)
        let ph = t.truncatingRemainder(dividingBy: 7)                                                             // steam
        p.px(bx - 1, 20, 2, 1, 0x8A94A2)
        if ph < 1.6 {
            for k in 0..<4 {
                let u = CGFloat(min(1, max(0, (ph - Double(k) * 0.2) / 1.2)))
                if u > 0 && u < 1 { p.px(bx - 3 - u * 6, 20.5 + u * 5, 2 + u * 3, 1.5 + u, 0xE8ECEF, 0.6 * (1 - u)) }
            }
        }
        if w.inside == .tree && w.peek { face(p, tx - 4 + dx, 25.5, w: 8, h: 4) }                                  // on top
    }

    /// Home: a container office: ribbed green walls, a steel door, two windows, a hazard sign, an antenna, and an
    /// amber beacon that turns while Claude is in or while the line is jammed.
    private static func controlRoom(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let hx = cx - 32 + shake(w, .cottage)
        put(p, pixelArt("f.office", 64, 18) { x, y in
            if x <= 1 || x >= 62 { return x == 0 || x == 62 ? 0x3A4A48 : 0x24302E }                               // corner posts
            if y == 0 { return 0x5A8A7E }
            if y == 17 { return 0x24463F }
            if ((x >= 30 && x <= 40) || (x >= 44 && x <= 54)) && y >= 3 && y <= 11 {                              // windows
                return x == 30 || x == 40 || x == 44 || x == 54 || y == 3 || y == 11 ? 0x8A9AA6 : 0x0E1418
            }
            let dx = Double(x) - 6.5, dy = Double(y) - 8.5
            if abs(dx) + abs(dy) <= 3 { return abs(dx) + abs(dy) <= 0.6 ? Fz.ink : 0xE8B830 }                  // hazard sign
            return x % 3 == 0 ? 0x2E5A52 : 0x3E6E64
        }, hx)
        p.px(hx + 12, 0, 10, 13, w.doorOpen ? 0x0A0C0E : 0x5A6470)                                                 // the door
        if !w.doorOpen { p.px(hx + 12, 0, 1, 13, 0x7A8492); p.px(hx + 14, 8, 6, 3, 0x14181C); p.px(hx + 19.5, 5, 1.5, 1, 0xC8D0DA) }
        homeState(p, hx, w, t, windows: [30, 44], wy: 6, chimney: (58, 21))
        p.px(hx + 6, 18, 0.6, 6, 0x6A7480); p.px(hx + 4.5, 22, 3.5, 0.6, 0x6A7480)                                // antenna
        p.px(hx + 55, 18, 4, 1, Fz.steelDark); p.px(hx + 56, 19, 2, 1.5, 0x6A4A1A)                                // beacon
        if w.lit || w.jammed {
            let on = Int(t * 4) % 2 == 0
            p.px(hx + 56, 19, 2, 1.5, 0xFFB020, on ? 1 : 0.5)
            p.px(hx + (on ? 50 : 58), 19.25, 6, 1, 0xFFC860, 0.35)
        }
    }

    /// The ore cart on a stub of rail, heaped with ore flecked with copper and iron.
    private static func oreCart(_ p: Pen, _ x: CGFloat) {
        put(p, pixelArt("f.cart", 30, 12) { x, y in
            if y == 11 { return x % 5 == 0 ? 0x3A2E22 : 0x4A4E54 }                                                 // rail
            for wx in [7.0, 22] where hypot(Double(x) + 0.5 - wx, Double(y) + 0.5 - 9.5) < 1.8 {
                return hypot(Double(x) + 0.5 - wx, Double(y) + 0.5 - 9.5) < 0.8 ? 0x8A929C : 0x2A2E34          // wheels
            }
            if y >= 3 && y <= 8 {
                let l = 3 + (y - 3) / 2, r = 26 - (y - 3) / 2
                guard x >= l && x <= r else { return nil }
                if y == 3 { return 0x8A94A2 }
                if y == 6 && x % 3 == 0 { return 0x9AA6B6 }                                                         // rivets
                return x <= l + 1 ? 0x7A8494 : x >= r - 1 ? 0x3E4652 : 0x5A6270
            }
            if y < 3 {                                                                                             // the heap
                let h = 3.2 - abs(Double(x) - 14.5) / 3.6
                guard Double(3 - y) <= h else { return nil }
                let r = hash3(x, y, 71) % 9
                return r == 0 ? 0xC87A3A : r == 1 ? 0xA8B4C0 : r < 5 ? 0x7A6A5E : 0x5A5048
            }
            return nil
        }, x)
    }

    /// The belt: a dark rubber band with cleats sliding along, on a rail with legs, a roller at each end.
    private static func belt(_ p: Pen, _ x0: CGFloat, _ lt: Double) {
        let a = x0 + Line.beltStart, b = x0 + Line.beltEnd
        var lx = a + 6
        while lx < b - 2 { p.px(lx, 0, 1.5, 1.5, 0x4A5462); p.px(lx, 0, 0.5, 1.5, 0x6E7A8A); lx += 24 }            // legs
        p.px(a, 1.5, b - a, 1, 0x4A5462); p.px(a, 2.3, b - a, 0.2, 0x6E7A8A)                                       // side rail
        var bx = a + 2
        while bx < b { p.px(bx, 1.75, 0.5, 0.5, 0x8A94A2); bx += 8 }                                                // bolts
        p.px(a, 2.5, b - a, 1.5, 0x262A30); p.px(a, 3.5, b - a, 0.5, 0x3A4048)                                     // the band
        let shift = CGFloat(Line.wrap(lt * Double(Line.speed), 4))
        var cx = a + shift
        while cx < b { p.px(cx, 3.5, 1, 0.5, 0x1A1D22); cx += 4 }                                                   // cleats
        for (rx, k) in [(a, 0.0), (b, 1)] as [(CGFloat, Double)] {                                                // rollers
            p.c.setFillColor(rgb(0x4A5462)); p.c.fillEllipse(in: CGRect(x: rx - 1.6, y: p.groundY - 4.2, width: 3.2, height: 3.2))
            let s = lt * 6 + k
            p.px(rx - 0.25 + CGFloat(cos(s)) * 0.9, 2.35 + CGFloat(sin(s)) * 0.9, 0.5, 0.5, 0xC8D0DA)
        }
    }

    /// The hopper over the start of the belt.
    private static func hopper(_ p: Pen, _ x0: CGFloat) {
        let hx = x0 + Line.hopperX - 7
        p.px(hx + 1, 0, 1, 8, 0x3A424C); p.px(hx + 12, 0, 1, 8, 0x3A424C)
        put(p, pixelArt("f.hopper", 14, 8) { x, y in
            let half = 7 - Double(y) * 0.62
            guard abs(Double(x) - 6.5) <= half else { return nil }
            if y == 0 { return 0x8A94A2 }
            if y == 1 && abs(Double(x) - 6.5) < half - 1 { return hash3(x, 1, 3) % 3 == 0 ? 0x7A6A5E : 0x5A5048 }   // ore inside
            return x <= 4 ? Fz.steel : Fz.steelLo
        }, hx, 7)
    }

    /// The furnace: a firebrick body banded with steel, an arched mouth full of flickering fire, the belt running in
    /// and out through low openings, a flue up into the roof. It burns brighter while ore is inside.
    private static func furnace(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let fx = cx - 18, busy = Line.wrap(w.lineT - Line.toFurnace, Line.period) < Line.furnaceDwell
        let f = (busy ? 1 : 0.7) * (0.85 + 0.15 * CGFloat(sin(t * 9) * sin(t * 5.3)))
        p.px(fx + 14, 20, 7, 10, Fz.steelLo); p.px(fx + 14, 20, 2, 10, Fz.steel); p.px(fx + 13, 24, 9, 1, Fz.steelDark)   // flue
        p.px(fx + 10, 6, 16, 8, 0x3A0E06)                                                                           // the fire
        let fr = Int(t * 10)
        for k in 0..<14 {
            let h = CGFloat(2 + hash3(k, fr, 5) % 4) * f
            p.px(fx + 11 + CGFloat(k), 6, 1, h, 0xE8642A); p.px(fx + 11 + CGFloat(k), 6, 1, max(1, h - 1.5), 0xF2A33C)
            if k > 3 && k < 10 { p.px(fx + 11 + CGFloat(k), 6, 1, max(0.5, h - 3), 0xFFE08A) }
        }
        put(p, pixelArt("f.furnace", 36, 20) { x, y in
            if y <= 1 { return y == 0 ? Fz.steelHi : Fz.steel }                                                    // steel cap
            if x <= 1 || x >= 34 { return x == 0 ? Fz.steel : x == 35 ? Fz.steelDark : Fz.steelLo }               // straps
            if y >= 15 && y <= 18 && (x <= 4 || x >= 31) { return nil }                                            // belt openings
            let r = Double(x) + 0.5 - 18
            if y >= 6 && y <= 13 && abs(r) <= 7.5 && (y >= 9 || r * r + Double((9 - y) * (9 - y)) * 2.2 <= 56) { return nil }   // the mouth
            if y == 14 && abs(r) <= 8.5 { return Fz.steelLo }                                                       // its sill
            let row = y - 2, off = (row / 3) % 2 == 0 ? 0 : 3
            if row % 3 == 2 || (x + off) % 6 == 0 { return 0x3A1A14 }                                               // mortar
            return hash3((x + off) / 6, row / 3, 8) % 3 == 0 ? 0x8E3E2C : 0x7A3426
        }, fx)
        p.px(fx, 1, 5, 3, 0x2A0E08); p.px(fx + 31, 1, 5, 3, 0x2A0E08)                                              // the tunnels
        p.px(fx + 1, 1, 3, 2, 0xE8642A, 0.25 * f); p.px(fx + 32, 1, 3, 2, 0xE8642A, 0.35 * f)
        p.px(fx - 6, 0, 48, 1, 0xFF8A3A, 0.12 * f)                                                                // glow on the floor
        p.c.setFillColor(rgb(0xFF8A3A).copy(alpha: 0.1 * f)!); p.c.fillEllipse(in: CGRect(x: fx + 4, y: p.groundY - 17, width: 28, height: 14))
        let s = t.truncatingRemainder(dividingBy: 1.3)                                                             // a spark
        if s < 0.6 { p.px(fx + 15 + CGFloat(hash3(Int(t / 1.3), 1, 1) % 6), 13 + CGFloat(s) * 9, 0.5, 0.5, 0xFFD06A, 1 - CGFloat(s / 0.6)) }
    }

    /// The assembler: a steel press with a hopper on top, a window on its stamping head, vents, hazard stripes, a
    /// status lamp (green, amber blinking when jammed, every colour while it builds the robot), and a gearbox beside
    /// it whose gears turn with the line.
    private static func assembler(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let ax = x0 + World.fixedX[.assembler]! - 25, lt = w.lineT
        put(p, pixelArt("f.assembler", 50, 22) { x, y in
            if y <= 3 {                                                                                            // hopper
                let half = 5.5 - Double(y) * 0.9
                if abs(Double(x) - 6) <= half { return y == 0 ? 0x8A94A2 : y == 1 && abs(Double(x) - 6) < half - 1 ? 0x1A1E22 : Fz.steelLo }
                if x >= 41 && x <= 46 && y >= 2 { return Fz.steelDark }                                            // lamp housing
                return nil
            }
            if x >= 18 && x <= 32 && y >= 7 && y <= 15 { return x == 18 || x == 32 || y == 7 || y == 15 ? 0x8A94A2 : 0x14181C }   // window
            if x >= 44 && y >= 16 && y <= 18 { return 0x0E1012 }                                                    // output port
            if y >= 19 { return (x + y) % 4 < 2 ? Fz.hazard : Fz.ink }                                              // hazard stripes
            if x >= 36 && x <= 45 && y >= 8 && y <= 12 { return y % 2 == 0 ? Fz.steelDark : Fz.steel }            // vents
            if y == 4 || x == 0 { return 0x6E7A8A }
            if x == 49 { return 0x2E3640 }
            if x == 16 || x == 34 { return 0x3A424C }                                                               // panel seams
            return 0x4A5462
        }, ax)
        // The stamping head in the window: three strokes per part; stuck halfway when jammed.
        let q = Line.wrap(lt - Line.grabAge - Line.armTime, Line.period)
        let stroke: CGFloat = w.jammed ? 0.5 : q < Line.assembleTime ? CGFloat(abs(sin(q / Line.assembleTime * 3 * .pi))) : 0
        let wx = ax + 19
        p.px(wx + 1, 7, 11, 1, 0x6E7A8A)                                                                          // the die
        p.px(wx + 5.5, 10 + 4 * (1 - stroke), 2, 5 - 4 * (1 - stroke) + 0.5, 0x9AA4B0)                             // ram
        p.px(wx + 2, 9 + 4 * (1 - stroke), 9, 1.5, 0xB8C2CC)                                                        // head
        if stroke > 0.95 && !w.jammed { p.px(wx + 3, 8, 7, 1, 0xFFF4C0, 0.9) }                                      // the hit
        let building = w.botDue.map { $0 - lt < Line.assembleTime + 0.6 } ?? false
        if building { p.px(wx + 4, 8, 4, 3, 0xC8D0DA, 0.8); p.px(wx + 6, 9.5, 1.2, 0.8, 0x4FE0F0) }               // a little robot inside
        // The status lamp.
        let lamp: UInt32, on: Bool
        if w.jammed { lamp = 0xFFB020; on = Int(t * 4) % 2 == 0 }
        else if building { lamp = [0xE8463D, 0xFFB020, 0xF2E04A, 0x3AE88A, 0x4FB8F8, 0xB86AF8][Int(t * 8) % 6]; on = true }
        else { lamp = 0x3AE88A; on = true }
        p.px(ax + 42, 19, 4, 1.5, lamp, on ? 1 : 0.25)
        if on { p.px(ax + 41, 18.5, 6, 2.5, lamp, 0.2) }
        if building {                                                                                           // chase lights
            for k in 0..<12 { p.px(ax + 2 + CGFloat(k) * 4, 18, 1, 0.6, [0xE8463D, 0xF2E04A, 0x3AE88A, 0x4FB8F8][(k + Int(t * 10)) % 4]) }
        }
        if w.jammed {                                                                                            // smoke from the vents
            for k in 0..<3 {
                let u = CGFloat((t * 0.6 + Double(k) / 3).truncatingRemainder(dividingBy: 1))
                p.px(ax + 38 + u * 4, 13 + u * 9, 3 + u * 3, 2 + u, 0x8A8E96, 0.5 * (1 - u))
            }
        }
        if let r = w.repairT, r > 0.4 && r < Director.repairFixed {                                              // sparks off the wrench
            let u = (r - 0.4).truncatingRemainder(dividingBy: 0.45) / 0.45
            if u > 0.62 && u < 0.85 {
                for k in 0..<6 {
                    let a = Double(k) / 5 * .pi * 0.9 + 0.1, d = CGFloat((u - 0.62) / 0.23) * 5
                    p.px(ax + 1 + CGFloat(cos(a + .pi / 2)) * d, 10 + CGFloat(sin(a)) * d, 0.5, 0.5, k % 2 == 0 ? 0xFFF4C0 : 0xFFB020)
                }
            }
        }
        // The gearbox, and its chain down to the belt.
        let gx = x0 + Line.assemblerOut + 2
        put(p, pixelArt("f.gearbox", 16, 13) { x, y in
            if (x <= 1 || x >= 14) && (y <= 1 || y >= 11) { return 0x9AA6B6 }                                       // bolts
            if x >= 2 && x <= 13 && y >= 2 && y <= 10 { return 0x14181C }
            return x == 0 ? Fz.steel : x == 15 ? Fz.steelDark : Fz.steelLo
        }, gx, 8)
        func gear(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ n: Int, _ a: Double, _ c: UInt32) {
            p.c.setFillColor(rgb(c)); p.c.fillEllipse(in: CGRect(x: cx - r, y: p.groundY - cy - r, width: r * 2, height: r * 2))
            for i in 0..<n {
                let b = a + Double(i) / Double(n) * 2 * .pi
                p.px(cx - 0.5 + CGFloat(cos(b)) * (r + 0.3), cy - 0.5 + CGFloat(sin(b)) * (r + 0.3), 1, 1, c)
            }
            p.px(cx - 0.5, cy - 0.5, 1, 1, 0x2A3038)
        }
        let spin = lt * 1.6
        gear(gx + 6, 13.5, 2.6, 8, spin, 0xC89A3A)
        gear(gx + 11, 15.5, 1.6, 6, -spin * 1.6 + 0.3, 0x9AA4B0)
        for k in 0..<4 {                                                                                           // the chain
            let u = CGFloat(Line.wrap(lt * 3 + Double(k) / 4, 1))
            p.px(gx + 5, 4 + u * 4, 0.6, 0.6, 0x8A94A2); p.px(gx + 7, 8 - u * 4, 0.6, 0.6, 0x8A94A2)
        }
    }

    /// The dock: a short incline lifts each part over a crate on a flatcar; when the crate is full its lid shuts and
    /// the flatcar rolls off to the right, coming back with an empty one. Shipped crates are stacked behind.
    private static func dock(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let lt = w.lineT
        put(p, pixelArt("f.stack", 40, 18) { x, y in                                                                // shipped crates
            func box(_ bx: Int, _ by: Int) -> UInt32? {
                let u = x - bx, v = y - by
                guard u >= 0 && u < 18 && v >= 0 && v < 9 else { return nil }
                return u == 0 || u == 17 || v == 0 || v == 8 ? 0x4A3218 : v % 3 == 0 ? 0x6A4A26 : 0x7E5A30
            }
            return box(2, 9) ?? box(21, 9) ?? box(12, 0)
        }, x0 + 944)
        p.px(x0 + 866, 0, 138, 0.6, 0x4A4E54)                                                                      // rails
        let a = CGPoint(x: x0 + Line.beltEnd, y: Line.beltTop), b = CGPoint(x: x0 + Line.liftTop.x, y: Line.liftTop.y)
        for k in 0..<Int(b.x - a.x) {                                                                              // the incline
            let u = CGFloat(k) / (b.x - a.x), y = a.y + (b.y - a.y) * u
            p.px(a.x + CGFloat(k), y - 1, 1, 1, 0x23272D); p.px(a.x + CGFloat(k), y - 2, 1, 1, 0x4A5462)
            if Line.wrap(Double(k) - lt * Double(Line.speed), 4) < 1 { p.px(a.x + CGFloat(k), y - 0.5, 1, 0.5, 0x3E444C) }
        }
        p.px(b.x - 2, 0, 1, b.y - 2, 0x3A424C)
        let cx = x0 + Line.carX(lt), ph = Line.carPhase(lt)
        let fill = ph < 19 ? CGFloat(ph / 19) : ph < 21.5 ? 1 : 0, shut = ph >= 19 && ph < 21.5
        p.px(cx - 11, 1, 22, 1, 0x4A5462); p.px(cx - 11, 1.6, 22, 0.4, 0x6E7A8A)                                   // the flatcar
        for wx in [-7.0, 7] as [CGFloat] {
            p.c.setFillColor(rgb(0x2A2E34)); p.c.fillEllipse(in: CGRect(x: cx + wx - 1.2, y: p.groundY - 2.2, width: 2.4, height: 2.4))
        }
        put(p, pixelArt("f.crateOpen", 18, 9) { x, y in
            if x == 0 || x == 17 || y == 8 { return Fz.woodEdge }
            if y == 0 { return nil }
            return y % 3 == 0 ? Fz.woodLo : Fz.wood
        }, cx - 9, 2)
        if fill > 0 && !shut {                                                                                   // parts inside
            for k in 0..<Int(fill * 7) { p.px(cx - 7 + CGFloat(k) * 2, 9.5, 1.5, 1, k % 2 == 0 ? 0xD8A848 : 0xB8902A) }
        }
        if shut { p.px(cx - 9, 10, 18, 1, Fz.woodEdge); p.px(cx - 8, 10.5, 16, 0.5, Fz.wood) }                     // the lid, shut
        else { p.px(cx - 10, 10, 1, 6, Fz.woodEdge) }                                                            // standing open
        if let bot = w.bot, bot.phase == .crated {                                                               // an antenna peeks out
            p.px(cx + 3, 10.5, 0.5, 2, 0x8A94A2); p.px(cx + 2.75, 12.5, 1, 1, 0xE8463D, Int(t * 2) % 2 == 0 ? 1 : 0.4)
        }
        if ph >= 19.5 && ph < 23.5 { p.px(b.x - 3, b.y, 2, 1, 0xFFB020, Int(t * 4) % 2 == 0 ? 1 : 0.3) }          // moving: a light blinks
    }

    /// Every part on the line, from its age.
    private static func items(_ p: Pen, _ x0: CGFloat, _ w: WorldState) {
        let lt = w.lineT, P = Line.period, v = Line.speed, y = Line.beltTop
        let mine = w.oreAt.map { Line.placeX + CGFloat(lt - $0) * v }
        if let m = mine { ore(p, x0 + m, y, 0) }
        let robotSlot = w.bot.map { $0.from } ?? w.botDue
        for k in Int(((lt - Line.crateAge) / P).rounded(.down))...Int(((lt + 0.3) / P).rounded(.down)) {
            let a = lt - Double(k) * P
            if a < -0.3 { continue }
            if a < 0 { ore(p, x0 + Line.hopperX, 7 - CGFloat((a + 0.3) / 0.3) * 3, k); continue }                  // dropping from the hopper
            if a < Line.toFurnace {
                let x = Line.hopperX + CGFloat(a) * v
                if let m = mine, abs(x - m) < 6 { continue }
                ore(p, x0 + x, y, k)
            } else if a >= Line.toFurnace + Line.furnaceDwell && a < Line.grabAge {
                let r = a - Line.toFurnace - Line.furnaceDwell
                ingot(p, x0 + Line.furnaceOut + CGFloat(r) * v, y, heat: CGFloat(max(0, 1 - r / 5)))
            } else if a >= Line.outAge && a < Line.crateAge {
                if let s = robotSlot, abs(Double(k) * P + Line.outAge - s) < 2 { continue }                        // the robot took its place
                var gx = Line.beltEnd, gy = y
                if a < Line.endAge { gx = Line.assemblerOut + CGFloat(a - Line.outAge) * v }
                else if a < Line.endAge + Line.inclineTime {
                    let u = CGFloat((a - Line.endAge) / Line.inclineTime)
                    gx = Line.beltEnd + (Line.liftTop.x - Line.beltEnd) * u; gy = y + (Line.liftTop.y - y) * u
                } else {
                    guard Line.carPhase(lt) < 19 else { continue }
                    gx = Line.liftTop.x; gy = Line.liftTop.y - CGFloat((a - Line.endAge - Line.inclineTime) / 0.3) * 3.5
                }
                part(p, x0 + gx, gy)
            }
        }
    }

    private static func ore(_ p: Pen, _ x: CGFloat, _ y: CGFloat, _ k: Int) {
        p.px(x - 1.5, y, 3, 1.5, 0x5A5048); p.px(x - 1, y + 1.5, 2, 0.5, 0x7A6A5E)
        p.px(x + (k % 2 == 0 ? 0 : -1), y + 0.5, 0.5, 0.5, k % 2 == 0 ? 0xC87A3A : 0xA8B4C0)
    }

    private static func ingot(_ p: Pen, _ x: CGFloat, _ y: CGFloat, heat: CGFloat) {
        func mix(_ a: UInt32, _ b: UInt32, _ k: CGFloat) -> UInt32 {
            func ch(_ v: UInt32, _ s: UInt32) -> CGFloat { CGFloat((v >> s) & 0xFF) }
            return [16, 8, 0].reduce(0) { $0 | UInt32(ch(a, $1) + (ch(b, $1) - ch(a, $1)) * k) << $1 }
        }
        if heat > 0.2 { p.px(x - 3, y - 0.5, 6, 2.5, 0xFF8A3A, 0.3 * heat) }
        let c = heat > 0.5 ? mix(0xE0A060, 0xFF7A2A, (heat - 0.5) * 2) : mix(0xA8B0B8, 0xE0A060, heat * 2)
        p.px(x - 2, y, 4, 1.5, c); p.px(x - 2, y + 1, 4, 0.5, shade(c, 1.15))
    }

    private static func part(_ p: Pen, _ x: CGFloat, _ y: CGFloat) {
        p.px(x - 1.5, y + 0.5, 3, 2, 0xD8A848); p.px(x - 1, y, 2, 3, 0xD8A848)                                    // a brass gear
        p.px(x - 2, y + 1, 4, 1, 0xC89A3A); p.px(x - 0.5, y - 0.5, 1, 4, 0xC89A3A)                                    // its teeth
        p.px(x - 0.5, y + 1, 1, 1, 0x4A3A1A); p.px(x - 1, y + 2, 1, 0.5, 0xF2D07A)
    }

    /// Where the arm's gripper is (and whether it is shut and holds an ingot): on its own it fetches each ingot
    /// from the belt and drops it in the assembler's hopper; while Claude drives it, it waves.
    private static func gripper(_ w: WorldState) -> (CGPoint, closed: Bool, holding: Bool) {
        let u = Line.wrap(w.lineT - Line.grabAge, Line.period)
        let pick = Line.pickGrip, drop = Line.dropGrip
        func path(_ a: CGPoint, _ b: CGPoint, _ k: Double) -> CGPoint {
            let s = CGFloat(power2InOut(k))
            return CGPoint(x: a.x + (b.x - a.x) * s, y: a.y + (b.y - a.y) * s + 7 * CGFloat(sin(k * .pi)))
        }
        var g: CGPoint
        if u < 0.25 { g = pick }
        else if u < 1.4 { g = path(pick, drop, (u - 0.25) / 1.15) }
        else if u < 1.6 { g = drop }
        else if u < 3.2 { g = path(drop, CGPoint(x: pick.x, y: pick.y + 3), (u - 1.6) / 1.6) }
        else { g = CGPoint(x: pick.x, y: pick.y + 3 * CGFloat(1 - seg(u, 3.7, 4.0))) }
        var closed = u >= 0.2 && u < 1.45
        let holding = u >= 0.25 && u < 1.5
        if let r = w.armT {                                                                                      // Claude at the joystick
            let k = CGFloat(power2InOut(seg(r, 0, 0.8))) * CGFloat(1 - power2InOut(seg(r, 4.4, 5.2)))
            let wave = CGPoint(x: 600 + 4 * CGFloat(sin(r * 5)), y: 25 + 1.5 * CGFloat(sin(r * 10)))
            g = CGPoint(x: g.x + (wave.x - g.x) * k, y: g.y + (wave.y - g.y) * k)
            if r > 1 && r < 4.4 { closed = Int(r * 4) % 2 == 0 }
        }
        return (g, closed, holding)
    }

    /// The robot arm: a striped turret, two links and a two-fingered gripper, reaching by its elbow (always up).
    private static func robotArm(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let s = Line.shoulder, l = Line.armLink
        let (g, closed, holding) = gripper(w)
        let dx = g.x - s.x, dy = g.y - s.y, d = min(hypot(dx, dy), 2 * l - 0.05)
        let a = atan2(dy, dx), b = acos(d / (2 * l))
        let e1 = CGPoint(x: s.x + l * cos(a + b), y: s.y + l * sin(a + b)), e2 = CGPoint(x: s.x + l * cos(a - b), y: s.y + l * sin(a - b))
        let e = e1.y > e2.y ? e1 : e2
        put(p, pixelArt("f.armbase", 16, 10) { x, y in
            if y <= 2 { return x >= 3 && x <= 12 ? (y == 0 ? Fz.steelHi : Fz.steelLo) : nil }                       // turret
            if y == 9 { return Fz.steelDark }
            return x >= 1 && x <= 14 ? ((x + y) % 4 < 2 ? Fz.hazard : Fz.ink) : nil
        }, x0 + s.x - 8)
        func link(_ from: CGPoint, _ to: CGPoint) {
            let n = Int(hypot(to.x - from.x, to.y - from.y) * 2) + 1
            for i in 0...n {
                let k = CGFloat(i) / CGFloat(n), x = from.x + (to.x - from.x) * k, y = from.y + (to.y - from.y) * k
                let px = (x * 2).rounded() / 2, py = (y * 2).rounded() / 2
                p.px(x0 + px - 1, py - 1, 2, 2, 0x5E6E82); p.px(x0 + px - 1, py + 0.5, 2, 0.5, 0x8A9AB0)
            }
        }
        link(s, e); link(e, g)
        for j in [s, e] { p.px(x0 + j.x - 1.5, j.y - 1.5, 3, 3, 0x2E3440); p.px(x0 + j.x - 0.5, j.y - 0.5, 1, 1, 0xC8D0DA) }   // joints
        let gx = (g.x * 2).rounded() / 2 + x0, gy = (g.y * 2).rounded() / 2
        p.px(gx - 1.5, gy - 1, 3, 1.5, 0x3E4652)                                                                  // wrist
        let open: CGFloat = closed ? 0.6 : 1.6
        p.px(gx - open - 0.5, gy - 3.5, 0.8, 2.5, 0x9AA4B0); p.px(gx + open - 0.3, gy - 3.5, 0.8, 2.5, 0x9AA4B0)   // fingers
        if holding { ingot(p, gx, gy - 4, heat: 0) }                                                             // the ingot it carries
    }

    /// The console that drives the arm: a slanted panel with a little screen and a joystick.
    private static func console(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        let cx = x0 + Line.consoleX
        put(p, pixelArt("f.console", 8, 10) { x, y in
            if y <= 2 { return Double(y) >= 2 - Double(x) * 0.3 ? (x >= 2 && x <= 5 && y >= 1 ? 0x0E2A1A : 0x6E7A8A) : nil }
            if y == 9 { return Fz.steelDark }
            return x == 0 ? Fz.steel : x == 7 ? Fz.steelDark : Fz.steelLo
        }, cx - 4)
        p.px(cx - 1.5 + CGFloat(Int(t * 3) % 3), 8.5, 0.5, 0.5, 0x3AE88A)                                         // blips
        let tilt = w.armT.map { CGFloat(sin($0 * 5)) * 1.2 } ?? 0
        p.px(cx + 2 + tilt * 0.5, 10, 0.6, 2, 0x2A3038); p.px(cx + 1.6 + tilt, 12, 1.4, 1, 0xE8463D)             // joystick
        p.px(cx - 3, 6, 1, 0.6, Int(t * 2) % 2 == 0 ? 0xFFB020 : 0x5A4A1A)
    }

    /// The little robot: a boxy body, one round eye, an antenna with a red tip, treads.
    private static func robot(_ p: Pen, _ x0: CGFloat, _ b: Bot, _ w: WorldState, _ t: Double) {
        var x = b.x, y: CGFloat = 0
        switch b.phase {
        case .ride: y = Line.beltTop
        case .hop: let k = CGFloat(min(1, b.t / 0.5)); y = Line.beltTop * (1 - k) + 3 * CGFloat(sin(Double(k) * .pi))
        case .climb: let k = CGFloat(min(1, b.t / 0.6)); y = 11 * k + 4 * CGFloat(sin(Double(k) * .pi)); x = b.x
        case .crated: return
        default: break
        }
        let moving = b.phase == .follow || b.phase == .toCart, d = b.dir
        if moving && Int(t * 8) % 2 == 0 { y += 0.5 }
        let bx = x0 + x
        p.px(bx - 3, y + 1, 6, 4, 0xC8D0DA); p.px(bx + 2, y + 1, 1, 4, 0x8A94A0); p.px(bx - 3, y + 1, 6, 0.5, 0x8A94A0)
        p.px(bx - 3, y + 4.5, 6, 0.5, 0xE8ECEF)
        p.px(bx - 3, y, 6, 1, 0x2A2E34)                                                                           // treads
        if moving { p.px(bx - 3 + CGFloat(Line.wrap(t * 8, 6)), y + 0.25, 0.5, 0.5, 0x6A7480) }
        p.px(bx + d * 1 - 1, y + 2.5, 2, 1.5, 0x4FE0F0); p.px(bx + d * 1 - 0.5, y + 3.5, 0.5, 0.5, 0xFFFFFF)        // the eye
        p.px(bx - d * 1.5, y + 5, 0.5, 1.5, 0x8A94A0)                                                             // antenna
        p.px(bx - d * 1.5 - 0.25, y + 6.5, 1, 1, 0xE8463D, Int(t * 2) % 2 == 0 ? 1 : 0.4)
    }

    /// Dust drifting in the lamps' light.
    static func factoryDust(_ p: Pen, _ b: CGRect, _ t: Double) {
        for i in 0..<12 {
            let lx = Fz.lamps[i % 4], u = (t * 0.05 + Double(i) * 0.17).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + lx - 14 + CGFloat(hash3(i, 3, 3) % 28) + CGFloat(sin(t * 0.4 + Double(i))) * 2, 21 * CGFloat(1 - u), 0.5, 0.5, Fz.lamp, 0.35 * CGFloat(sin(u * .pi)))
        }
    }
}
