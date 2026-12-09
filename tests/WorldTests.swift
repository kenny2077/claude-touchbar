import Foundation

func testPropAtFixed() {
    check(World.prop(at: 340, boxX: 172, ballX: 485) == .cottage, "x 340 -> cottage")
    check(World.prop(at: 640, boxX: 172, ballX: 485) == .river, "x 640 -> river")
    check(World.prop(at: 748, boxX: 172, ballX: 485) == .bush, "x 748 -> bush")
    check(World.prop(at: 540, boxX: 172, ballX: 485) == nil, "x 540 -> open ground")
}
func testPropAtMovable() {
    check(World.prop(at: 500, boxX: 500, ballX: 960) == .box, "box wherever it is")
    check(World.prop(at: 712, boxX: 880, ballX: 700) == .ball, "ball has 10 pt slop")
    check(World.prop(at: 716, boxX: 880, ballX: 700) == nil, "beyond the slop")
}
func testDoneHoldEight() {
    let now = 1000.0
    let rec = { (since: Double) in SessionRecord(id: "a", state: "done", since: since, workStart: since - 30, updated: since, tool: "-", agents: 0) }
    check(reduceActivity([rec(now - 9)], now: now, interrupted: { _ in false }).activity == .idle, "done gone after 8 s")
    check(reduceActivity([rec(now - 7)], now: now, interrupted: { _ in false }).activity == .done(turn: 30), "done shown before 8 s")
}

func testCampfireHitWidth() {
    let half = World.width[.campfire]! / 2
    check(World.width[.campfire]! >= 34, "campfire hit width matches the drawing (\(World.width[.campfire]!))")
    check(World.prop(at: 852 - 23.5, boxX: 172, ballX: 485) == .campfire && World.prop(at: 852 + 22.5, boxX: 172, ballX: 485) == .campfire,
          "outer stones count as the campfire (stones span cx-24 ... cx+23)")
    check(Scenery.dimFlameAlpha <= 0.5, "the dim fire's static base stays dim (burn-in)")
}

func testLayoutRiversideHome() {
    // Owner: yard -> home (about a third from the left) -> open middle -> river with a bridge -> camp.
    let x = World.fixedX
    check(x[.hedge]! < 172 && 172 < x[.tree]! && x[.tree]! < x[.cottage]! && x[.cottage]! < x[.barrel]!, "yard, tree, cottage, rain barrel")
    check(abs(x[.cottage]! / 1004 - 0.34) < 0.03, "home about a third from the left")
    check(x[.barrel]! - World.width[.barrel]! / 2 - (x[.cottage]! + World.width[.cottage]! / 2) < 4, "rain barrel against the wall")
    check(x[.river]! > 560 && x[.river]! < x[.bush]! && x[.bush]! < x[.campfire]! && x[.campfire]! < x[.tent]!, "river, bush, camp")
    let busy = World.fixedX.values.filter { $0 > 400 && $0 < 580 }
    check(busy.isEmpty, "the middle stays open ground for Claude")
    let left = World.fixedX.values.min()!, right = 1004 - World.fixedX.values.max()!
    check(abs(left - right) < 50, "balanced margins (\(left) / \(right))")
    for (a, b) in [(Prop.hedge, Prop.tree), (.tree, .cottage), (.river, .bush), (.bush, .campfire), (.campfire, .tent)] {
        check(x[b]! - World.width[b]! / 2 - (x[a]! + World.width[a]! / 2) >= 10, "breathing room between \(a) and \(b)")
    }
}
func testBridgeLift() {
    check(World.lift(540) == 0 && World.lift(World.fixedX[.river]!) > 3, "Claude stands on the bridge deck, not in the water")
    var last: CGFloat = 0, steep: CGFloat = 0
    for x in stride(from: CGFloat(540), through: 760, by: 1) { steep = max(steep, abs(World.lift(x) - last)); last = World.lift(x) }
    check(steep <= 0.6, "the bridge ramps are gentle (\(steep) pt per pt)")
}

func runWorldTests() { testLayoutRiversideHome(); testBridgeLift(); testCampfireHitWidth()
    testPropAtFixed(); testPropAtMovable(); testDoneHoldEight() }
