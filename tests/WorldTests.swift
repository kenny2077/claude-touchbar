import Foundation

func testPropAtFixed() {
    check(World.prop(at: 52, boxX: 880, ballX: 960) == .cottage, "x 52 -> cottage")
    check(World.prop(at: 330, boxX: 880, ballX: 960) == .pond, "x 330 -> pond")
    check(World.prop(at: 776, boxX: 880, ballX: 960) == .bush, "x 776 -> bush")
    check(World.prop(at: 560, boxX: 880, ballX: 960) == nil, "x 560 -> nothing")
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
    check(World.prop(at: 482 - 23.5, boxX: 880, ballX: 960) == .campfire && World.prop(at: 482 + 22.5, boxX: 880, ballX: 960) == .campfire,
          "outer stones count as the campfire (stones span cx-24 ... cx+23)")
    check(Scenery.dimFlameAlpha <= 0.5, "the dim fire's static base stays dim (burn-in)")
}

func runWorldTests() { testCampfireHitWidth()
    testPropAtFixed(); testPropAtMovable(); testDoneHoldEight() }
