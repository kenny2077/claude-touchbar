import Foundation

func testPropAtFixed() {
    check(World.prop(at: 345, ballX: 140) == .cottage, "x 345 -> cottage")
    check(World.prop(at: 650, ballX: 140) == .river, "x 650 -> river")
    check(World.prop(at: 795, ballX: 140) == .tent, "x 795 -> tent")
    check(World.prop(at: 500, ballX: 140) == nil, "x 500 -> open ground")
}
func testPropAtMovable() {
    check(World.prop(at: 712, ballX: 700) == .ball, "ball has 10 pt slop")
    check(World.prop(at: 716, ballX: 700) == nil, "beyond the slop")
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
    check(World.prop(at: 915 - 23.5, ballX: 140) == .campfire && World.prop(at: 915 + 22.5, ballX: 140) == .campfire,
          "outer stones count as the campfire (stones span cx-24 ... cx+23)")
    check(Scenery.dimFlameAlpha <= 0.5, "the dim fire's static base stays dim (burn-in)")
}

func testLayoutRiversideHome() {
    // Owner: hedge, football field with the ball, home about a third along, open middle, river, tent, campfire.
    let x = World.fixedX
    check(Set(x.keys) == [.hedge, .tree, .cottage, .river, .tent, .campfire], "no box, barrel, bush, fence or bench")
    check(x[.hedge]! < WorldState().ballX && WorldState().ballX < x[.tree]! && x[.tree]! < x[.cottage]!, "hedge, ball field, tree, cottage")
    check(x[.tree]! - World.width[.tree]! / 2 - (x[.hedge]! + World.width[.hedge]! / 2) >= 150, "room to play football left of the tree")
    check(abs(x[.cottage]! / 1004 - 0.34) < 0.03, "home about a third from the left")
    check(x[.river]! > 600 && x[.river]! < x[.tent]! && x[.tent]! < x[.campfire]!, "river, then the tent, then the campfire")
    check(World.fixedX.values.filter { $0 > 400 && $0 < 580 }.isEmpty, "the middle stays open ground for Claude")
    let leftSpan = x[.cottage]! + World.width[.cottage]! / 2 - (x[.hedge]! - World.width[.hedge]! / 2)
    let rightSpan = x[.campfire]! + 24 - (x[.river]! - World.width[.river]! / 2 - 16)
    check(abs(leftSpan - rightSpan) < 40, "left and right groups about as wide (\(leftSpan) / \(rightSpan))")
    let left = x[.hedge]! - World.width[.hedge]! / 2, right = 1004 - (x[.campfire]! + 24)
    check(abs(left - right) < 50, "balanced margins (\(left) / \(right))")
    for (a, b) in [(Prop.tree, Prop.cottage), (.river, .tent), (.tent, .campfire)] {
        check(x[b]! - World.width[b]! / 2 - (x[a]! + World.width[a]! / 2) >= 10, "breathing room between \(a) and \(b)")
    }
}
func testBridgeLift() {
    check(World.lift(540) == 0 && World.lift(World.fixedX[.river]!) > 3, "Claude stands on the bridge deck, not in the water")
    var last: CGFloat = 0, steep: CGFloat = 0
    for x in stride(from: CGFloat(540), through: 760, by: 1) { steep = max(steep, abs(World.lift(x) - last)); last = World.lift(x) }
    check(steep <= 0.6, "the bridge ramps are gentle (\(steep) pt per pt)")
}

func testDesertGround() {
    World.layout = .desert
    defer { World.layout = .riverside }
    var last = World.lift(20), steep: CGFloat = 0, high: CGFloat = 0
    for x in stride(from: CGFloat(21), through: 984, by: 1) { let l = World.lift(x); steep = max(steep, abs(l - last)); high = max(high, l); last = l }
    check(steep <= 1, "desert: the dune, the dais and the bridge rise and fall gently (\(steep) pt per pt)")
    check(World.lift(World.fixedX[.dune]! + World.duneCrest) <= 4.5 && World.lift(World.fixedX[.dais]!) == World.daisTop,
          "desert: Claude crosses the dune low enough to stay in the bar, and sits up on the dais")
    check(World.lift(World.bridgeGap!) > World.deck + 2 && high <= World.deck + 3, "desert: a hop over the bridge's gap")
}

func testVillageArch() {
    World.layout = .village
    defer { World.layout = .riverside }
    let c = World.fixedX[.river]!
    var last = World.lift(c - 80), steep: CGFloat = 0, high: CGFloat = 0
    for x in stride(from: c - 79, through: c + 80, by: 1) { let l = World.lift(x); steep = max(steep, abs(l - last)); high = max(high, l); last = l }
    check(steep <= 0.3 && high <= 5.5 && World.lift(c) > 5 && World.lift(c - 60) == 0,
          "village: up and over the arched bridge, gently, low enough for the bar (\(steep), \(high))")
}

func testSeasonsAndNight() {
    check(season(hour: 0) == .winter && season(hour: 5) == .winter && season(hour: 6) == .spring && season(hour: 13) == .summer
          && season(hour: 18) == .autumn && season(hour: 23) == .autumn, "four seasons per day, six hours each")
    check(isNight(hour: 22) && isNight(hour: 3) && !isNight(hour: 6) && !isNight(hour: 19), "night is 20:00-06:00")
    var counts = [Fish: Int]()
    for r in 0..<100 { counts[Fish.pick(r), default: 0] += 1 }
    check(counts[.minnow] == 40 && counts[.goldenCarp] == 1 && Fish.weights.reduce(0, +) == 100, "fish weights")
}

func testHolidays() {
    var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ mi: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: mi))!
    }
    check(holiday(at(2026, 12, 24, 10), cal) == .christmas && holiday(at(2026, 12, 25, 22), cal) == .christmas, "Christmas")
    check(holiday(at(2026, 12, 31, 23, 45), cal) == .newYear && holiday(at(2027, 1, 1, 0, 10), cal) == .newYear
          && holiday(at(2026, 12, 31, 22), cal) == nil, "New Year's midnight only")
    check(holiday(at(2026, 10, 31, 12), cal) == .halloween, "Halloween")
    check(holiday(at(2027, 2, 6, 12), cal) == .springFestival(firecrackers: true)
          && holiday(at(2027, 2, 15, 12), cal) == .springFestival(firecrackers: false), "Spring Festival 2027 (Feb 6)")
    check(holiday(at(2026, 12, 11, 18), cal) == .fridayNight && holiday(at(2026, 12, 11, 10), cal) == nil, "Friday evening")
    check(nestStage(daysSinceStart: 0) == 0 && nestStage(daysSinceStart: 2) == 1 && nestStage(daysSinceStart: 5) == 2
          && nestStage(daysSinceStart: 7) == 0, "the nest's 7-day cycle")
}

func testWeeklyWorlds() {
    var repeats = 0
    for block in 0..<30 {
        let n = WorldTheme.allCases.count, ws = (0..<n).map { weeklyTheme(week: block * n + $0) }
        check(Set(ws).count == n, "every block of weeks shows every world once (block \(block))")
    }
    for w in 0..<400 where weeklyTheme(week: w) == weeklyTheme(week: w + 1) { repeats += 1 }
    check(repeats == 0, "never the same world two weeks in a row")
    check((0..<16).map { weeklyTheme(week: $0) } != (0..<16).map { weeklyTheme(week: $0 + 8) }, "the order changes from block to block")
}

func testOwnPlacesPerWorld() {
    World.layout = .moon
    check(!World.has(.river) && !World.has(.campfire) && !World.hasBall && World.has(.dish) && World.has(.garage) && World.has(.rocket),
          "moon: no water, fire or ball; a dish, a rover garage and a rocket")
    World.layout = .ocean
    check(!World.has(.river) && !World.hasBall && !World.hasPet && World.has(.scanner) && World.has(.reef) && !World.has(.campfire),
          "sea: no fishing water, ball, pet or vent; a scanning site and a coral reef")
    World.layout = .moon
    check(!World.hasPet && !World.has(.hedge), "moon: no pet, no lander")
    World.layout = .pirate
    check(World.has(.ship) && !World.has(.river), "pirate: a ship on the sea, no pier")
    World.layout = .jungle
    check(World.has(.temple) && !World.has(.tent) && !World.hasBall && !World.has(.river), "jungle: a temple, sleeps at home, no ball, no bridge")
    World.layout = .village
    check(!World.hasFire, "village: the brazier holds a teapot, no roasting")
    World.layout = .cyber
    check(!World.has(.river) && !World.has(.campfire) && !World.hasBall && !World.hasPet && World.has(.vending) && World.has(.arcade)
          && World.hidingPlaces.contains(.cottage), "city: no water, fire, ball or pet; a vending machine, an arcade, a home to hide in")
    World.layout = .village; check(!World.hasBall, "village: no football")
    for th in [WorldTheme.jungle, .village] { World.layout = th; check(!World.hasPet, "\(th): no pet") }
    for th in WorldTheme.allCases {
        World.layout = th
        let xs = World.fixedX.map { ($0.value - World.width[$0.key]! / 2, $0.value + World.width[$0.key]! / 2, $0.key) }.sorted { $0.0 < $1.0 }
        let overlaps = zip(xs, xs.dropFirst()).filter { $0.1 > $1.0 - 4 }.map { "\($0.2)/\($1.2)" }
        check(overlaps.isEmpty, "\(th): places do not overlap (\(overlaps))")
    }
    World.layout = .riverside
}

func runWorldTests() { World.layout = .riverside; testOwnPlacesPerWorld(); testWeeklyWorlds(); testHolidays(); testSeasonsAndNight(); testLayoutRiversideHome(); testBridgeLift(); testDesertGround(); testVillageArch(); testCampfireHitWidth()
    testPropAtFixed(); testPropAtMovable(); testDoneHoldEight() }
