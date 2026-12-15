import Foundation

/// Steps the director at 30 Hz from `from` to `to` with a fixed activity; returns the last snapshot.
@discardableResult
private func run(_ d: Director, _ a: Activity, _ from: Double, _ to: Double, agents: Int = 0) -> Snapshot {
    var t = from, s = d.update(a, now: t, agents: agents)
    while t < to { t = min(to, t + 1.0 / 30); s = d.update(a, now: t, agents: agents) }
    return s
}
/// Steps idle until `cond` holds (max 30 min); returns the time and snapshot.
private func idleUntil(_ d: Director, from: Double, _ cond: (Snapshot) -> Bool) -> (Double, Snapshot)? {
    var t = from
    while t < from + 1800 {
        t += 1.0 / 30
        let s = d.update(.idle, now: t)
        if cond(s) { return (t, s) }
    }
    return nil
}

/// Runs idle with a range of seeds until `cond` holds; returns the director, time and snapshot.
private func idleWithSeeds(_ cond: (Snapshot) -> Bool) -> (Director, Double, Snapshot)? {
    for seed in UInt64(1)...60 {
        let d = Director(seed: seed)
        if let (t, s) = idleUntil(d, from: 0, cond) { return (d, t, s) }
    }
    return nil
}

func testWorkMapping() {
    let want: [(ToolKind, Mood)] = [(.read, .searching), (.search, .searching), (.web, .surfing), (.edit, .typing),
        (.test, .testing), (.install, .installing), (.ship, .shipping), (.plan, .planning), (.agent, .subagent),
        (.mcp, .plugging), (.bash, .working), (.build, .working), (.other, .working)]
    for (k, m) in want { check(mood(for: .working(k)) == m, "work mapping \(k)") }
    check(mood(for: .thinking) == .thinking && mood(for: .needsYou(question: true)) == .waiting
          && mood(for: .oops) == .oops && mood(for: .denied) == .denied && mood(for: .compacting) == .compacting
          && mood(for: .error) == .broken, "other activity mapping")
}
func testDoneByTurnLength() {
    // Owner: after a task only the flag waves (no stomp, thumbs-up or trophy), whatever the turn length.
    check(mood(for: .done(turn: 10)) == .done, "short turn waves the flag")
    check(mood(for: .done(turn: 60)) == .done, "normal turn waves the flag")
    check(mood(for: .done(turn: 700)) == .done, "long turn waves the flag")
}
func testNeedsYouTapJumps() {
    let d = Director(seed: 1)
    let s = run(d, .needsYou(question: false), 0, 1)
    check(d.tap(x: s.x + 10, now: 1) == .jump, "needsYou tap jumps")
}
func testTapPets() {
    let d = Director(seed: 1)
    let s = run(d, .working(.read), 0, 1)
    check(d.tap(x: s.x, now: 1) == .petted, "tap pets")
    let r = d.update(.working(.read), now: 1.05)
    let len = tapReactions.first { $0.mood == r.mood }?.length
    check(len != nil, "a tap plays one of the CLI reactions (got \(r.mood))")
    check((0.3...1.2).contains(len ?? 0), "a small reaction, 0.3 to 1.2 s")
    check(run(d, .working(.read), 1.05, 1 + (len ?? 1) - 0.05).mood == r.mood, "the reaction plays to its end")
    check(run(d, .working(.read), 1 + (len ?? 1) - 0.05, 1 + (len ?? 1) + 0.1).mood == .searching, "then back to work")
}
func testTapReactionsDoNotRepeat() {
    let d = Director(seed: 3)
    var t = 1.0, last: Mood?, seen = Set<Mood>(), ok = true
    var s = run(d, .working(.read), 0, t)
    for _ in 0..<30 {
        _ = d.tap(x: s.x, now: t)
        let m = d.update(.working(.read), now: t + 0.02).mood
        if m == last { ok = false }
        last = m; seen.insert(m)
        t += 1.3; s = run(d, .working(.read), t - 1.28, t)
    }
    check(ok, "never the same reaction twice in a row")
    check(seen.count >= 8, "taps go through most of the reactions (\(seen.count))")
}
func testFourQuickTapsSpin() {
    let d = Director(seed: 1)
    let s = run(d, .working(.read), 0, 1)
    for i in 0..<4 { _ = d.tap(x: s.x, now: 1 + Double(i) * 0.25) }
    let r = d.update(.working(.read), now: 1.8)
    check(r.mood == .spin && r.t < 0.1, "four quick taps: turn all the way round, from the start")
}

func testTapElsewhereWhileWorkingTurns() {
    let d = Director(seed: 1)
    let s = run(d, .working(.read), 0, 1)
    check(d.tap(x: s.x - 300, now: 1) == .attention, "tap elsewhere is attention")
    let s2 = run(d, .working(.read), 1, 1.1)
    check(s2.facing == -1 && s2.x == s.x, "turns toward the tap without walking")
}
func testIdleNeverRepeats() {
    let d = Director(seed: 7)
    var acts: [Mood] = [], t = 0.0
    while t < 590 {
        t += 1.0 / 30
        _ = d.update(.idle, now: t)
        if let a = d.act, a != acts.last { acts.append(a) }
    }
    check(acts.count >= 15, "idle scheduler keeps changing acts (\(acts.count))")
    check(Set(acts).count >= 6, "idle scheduler uses variety (\(Set(acts).count))")
    check(zip(acts, acts.dropFirst()).allSatisfy { $0 != $1 }, "no act twice in a row")
}
func testSleepAfterTenMinutes() {
    let d = Director(seed: 3)
    run(d, .idle, 0, 600)
    guard let (t, s) = idleUntil(d, from: 600, { $0.mood == .sleeping }) else { return check(false, "never slept") }
    check(t < 700, "goes to sleep soon after 10 min idle")
    _ = d.tap(x: World.doorX, now: t)
    check(run(d, .idle, t, t + 4).mood != .sleeping, "a tap on the cottage wakes it")
}
func testWorkCancelsHiding() {
    guard let (d, t, _) = idleWithSeeds({ $0.mood == .hiding && $0.world.inside != nil }) else { return check(false, "never hid") }
    let s = run(d, .working(.read), t + 0.1, t + 0.6)
    check(s.mood == .searching && s.world.inside == nil, "work cancels hiding (after the hop out)")
}
func testHideFoundAndWrongSpot() {
    guard let (d, t, s) = idleWithSeeds({ $0.mood == .hiding && $0.world.inside != nil }), let spot = s.world.inside else { return check(false, "never hid") }
    check(World.hidingPlaces.contains(spot), "hides in a hiding place")
    let wrong = World.hidingPlaces.first { $0 != spot }!
    check(d.tap(x: World.centre(wrong, s.world), now: t) == .wrongSpot(wrong), "wrong spot")
    check(d.update(.idle, now: t + 0.1).world.reactions[wrong] != nil, "wrong spot wobbles")
    check(d.tap(x: World.centre(spot, s.world), now: t + 1) == .found, "found")
    let after = d.update(.idle, now: t + 1.1)
    check(after.mood == .petted && after.world.inside == nil, "found Claude is happy and out")
}
func testDragFollows() {
    let d = Director(seed: 2)
    let s0 = run(d, .idle, 0, 1)
    d.drag(x: s0.x + 300 > 964 ? s0.x - 300 : s0.x + 300, now: 1)
    let dir: CGFloat = s0.x + 300 > 964 ? -1 : 1
    let s1 = run(d, .idle, 1, 2)
    let moved = (s1.x - s0.x) * dir
    check(moved > 90 && moved <= 121, "drag follows at <= 120 pt/s (\(moved))")
    check(s1.facing == dir && s1.mood == .roaming, "drag facing and walk")
}
func testClampX() {
    let d = Director(seed: 2)
    run(d, .idle, 0, 1); d.drag(x: 2000, now: 1)
    check(run(d, .idle, 1, 20).x == 984, "clamped right")
    d.drag(x: -50, now: 20)
    check(run(d, .idle, 20, 40).x == 20, "clamped left")
}
func testPreviewExpires() {
    let d = Director(seed: 1)
    run(d, .working(.read), 0, 1)
    d.preview(.fishing, now: 1)
    check(run(d, .working(.read), 1, 6).mood == .fishing, "preview shows")
    check(run(d, .working(.read), 6, 14).mood == .searching, "preview expires after 12 s")
}
func testNoPopping() {
    let d = Director(seed: 1)
    _ = d.update(.working(.read), now: 0)
    check(d.update(.working(.edit), now: 0.5).mood == .searching, "a work animation stays at least 1 s (0.5 s)")
    check(d.update(.working(.edit), now: 0.95).mood == .searching, "a work animation stays at least 1 s (0.95 s)")
    check(d.update(.working(.edit), now: 1.05).mood == .typing, "switches after 1 s")
}
func testWorkToDoneWaitsOneSecond() {
    let d = Director(seed: 1)
    _ = d.update(.working(.read), now: 0)
    check(d.update(.done(turn: 30), now: 0.5).mood == .searching, "done waits until the work animation had 1 s")
    check(d.update(.done(turn: 30), now: 1.05).mood == .done, "then the flag")
}
func testWorkToIdleWaitsOneSecond() {
    let d = Director(seed: 1)
    _ = d.update(.thinking, now: 0)
    let s = d.update(.idle, now: 0.4)
    check(Director.thinkVariants.contains(s.mood), "idle waits until the thinking animation had 1 s")
    check(!Director.thinkVariants.contains(run(d, .idle, 0.4, 1.2).mood), "then idle life")
}
func testNeedsYouIsImmediate() {
    let d = Director(seed: 1)
    _ = d.update(.working(.read), now: 0)
    check(d.update(.needsYou(question: false), now: 0.2).mood == .waiting, "needs you never waits")
}

func testTapClearsStuckDrag() {
    // A second finger's tap can end the touch sequence without dragEnded; the tap must free Claude.
    let d = Director(seed: 2)
    run(d, .idle, 0, 1); d.drag(x: 900, now: 1)
    run(d, .idle, 1, 2)
    _ = d.tap(x: 100, now: 2)
    let s0 = run(d, .idle, 2, 2.1), s1 = run(d, .idle, 2.1, 3)
    check(s1.x < s0.x && s1.facing == -1, "tap after an unfinished drag walks toward the tap")
}

func testEachObjectActReachesItsProp() {
    let cases: [(Mood, Prop, CGFloat)] = [(.visiting, .cottage, World.doorX), (.sleeping, .cottage, World.doorX),
                                          (.climbing, .tree, World.fixedX[.tree]!)]
    for (m, p, stand) in cases {
        let d = Director(seed: 1)
        run(d, .idle, 0, 1)
        d.preview(m, now: 1)
        let s = d.update(.idle, now: 1.1)
        check(s.mood == m && s.world.inside == p && s.x == stand, "preview \(m) at \(p)")
    }
    let d = Director(seed: 1)
    d.preview(.fishing, now: 0)
    let f = d.update(.idle, now: 0.1)
    check(f.x == World.fishX && f.x < World.fixedX[.river]! - 10 && f.facing == 1 && f.world.inside == nil && World.lift(f.x) > 3, "fishing from the bridge")
    d.preview(.warming, now: 1)
    let w = d.update(.idle, now: 1.1)
    check(w.x == World.fixedX[.campfire]! - 36 && w.facing == 1 && w.world.fireBright, "warming beside the fire")
}
func testVisitLightsCottage() {
    guard let (_, _, s) = idleWithSeeds({ $0.mood == .visiting && $0.world.inside == .cottage }) else { return check(false, "never visited") }
    check(s.world.lit && !s.world.asleep, "visit lights the cottage")
}
func testSleepGoesIntoCottage() {
    let d = Director(seed: 3)
    run(d, .idle, 0, 600)
    guard let (_, s) = idleUntil(d, from: 600, { $0.mood == .sleeping && $0.world.inside == .cottage }) else { return check(false, "never slept") }
    check(s.world.asleep && !s.world.lit && s.x == World.doorX, "sleeps in the dark cottage")
}
func testWorkPopsOutOfEveryProp() {
    for p in [Prop.cottage, .tree, .hedge, .tent] {
        guard let (d, t, s) = idleWithSeeds({ $0.world.inside == p && $0.world.hop == nil }) else { check(false, "never inside \(p)"); continue }
        let h = d.update(.working(.read), now: t + 1.0 / 30)
        let w = run(d, .working(.read), t + 1.0 / 30, t + 0.5)
        check(h.world.hop?.prop == p && w.mood == .searching && w.world.inside == nil && w.world.hop == nil
              && w.x == s.x, "work hops out of \(p), then works on the spot")
    }
    let d = Director(seed: 3)
    run(d, .idle, 0, 600)
    if let (t, _) = idleUntil(d, from: 600, { $0.world.asleep }) {
        let w = run(d, .working(.edit), t + 1.0 / 30, t + 0.5)
        check(w.mood == .typing && w.world.inside == nil && !w.world.asleep, "work wakes the sleeper (after the hop out)")
    } else { check(false, "never slept (pop out)") }
}
func testHideTimesOut() {
    guard let (d, t, _) = idleWithSeeds({ $0.mood == .hiding && $0.world.inside != nil && $0.world.hop == nil }) else { return check(false, "never hid") }
    let s = run(d, .idle, t, t + 62)
    check(s.mood != .hiding, "gives up hiding after 60 s")
}
func testPreviewObjectActTeleportsAndReturns() {
    let d = Director(seed: 1)
    let s0 = run(d, .working(.read), 0, 1)
    d.preview(.climbing, now: 1)
    let s1 = d.update(.working(.read), now: 1.1)
    check(s1.mood == .climbing && s1.x == World.fixedX[.tree]! && s1.world.inside == .tree, "preview climbs the tree while working")
    let s2 = run(d, .working(.read), 1.1, 13.5)
    check(s2.mood == .searching && s2.x == s0.x && s2.world.inside == nil, "back to work where it was")
}

func testBallStaysInsideAndRests() {
    let d = Director(seed: 1)
    var t = 0.0, minX = CGFloat.infinity, s = d.update(.idle, now: 0)
    for _ in 0..<3 {
        d.dragBegan(at: s.world.ballX, now: t); d.dragEnded(now: t, velocity: -900)
        for _ in 0..<150 { t += 1.0 / 30; s = d.update(.working(.read), now: t); minX = min(minX, s.world.ballX) }
    }
    check(minX >= World.minX && minX <= World.minX + 5, "ball bounces off the left edge and stays inside (\(minX))")
    check(s.world.ballV == 0, "ball comes to rest")
}
func testFlickFromBall() {
    let d = Director(seed: 1)
    let s0 = run(d, .working(.read), 0, 1)
    d.dragBegan(at: s0.world.ballX + 8, now: 1)
    d.drag(x: s0.world.ballX - 40, now: 1.05)
    d.dragEnded(now: 1.1, velocity: -900)   // leftward: the ball starts near the right edge
    let s1 = d.update(.working(.read), now: 1.1)
    check(s1.world.ballV < -450 && s1.world.ballV >= -500 && s1.x == s0.x, "flick launches the ball (capped), Claude stays")
}
func testDragElsewhereStillFollows() {
    let d = Director(seed: 2)
    let s0 = run(d, .idle, 0, 1)
    let to: CGFloat = s0.x > 500 ? s0.x - 300 : s0.x + 300
    d.dragBegan(at: s0.x, now: 1); d.drag(x: to, now: 1)
    let s1 = run(d, .idle, 1, 2)
    check(abs(s1.x - s0.x) > 90 && s1.world.ballV == 0, "drag away from the ball moves Claude, not the ball")
}
func testKickingKicksBall() {
    let d = Director(seed: 1)
    let s0 = run(d, .idle, 0, 0.1)
    d.preview(.kicking, now: 0.1)
    var maxMove: CGFloat = 0, t = 0.1, s = s0
    while t < 12 { t += 1.0 / 30; s = d.update(.idle, now: t); maxMove = max(maxMove, abs(s.world.ballX - s0.world.ballX)) }
    check(maxMove >= 60, "Claude kicks the ball away (\(maxMove))")
    check(abs(s.x - s.world.ballX) < 120, "Claude stays near the ball")
}

/// An idle director with Claude parked at x 560 (clear of every object).
private func parkedIdle() -> (Director, Double) {
    let d = Director(seed: 4)
    run(d, .idle, 0, 0.5)
    d.dragBegan(at: 300, now: 0.5); d.drag(x: 560, now: 0.5)
    run(d, .idle, 0.5, 8)
    return (d, 8)
}
private let propTaps: [(Prop, CGFloat)] = [(.hedge, 40), (.ball, 140), (.tree, 270), (.cottage, 345), (.river, 650),
                                           (.tent, 795), (.campfire, 915)]

func testTapReactionsIdle() {
    for (p, x) in propTaps {
        let (d, t) = parkedIdle()
        let r = d.tap(x: x, now: t)
        let s = d.update(.idle, now: t + 0.05)
        let reacted = p == .ball ? s.world.ballV != 0 : s.world.reactions[p] != nil
        check(r == .prop(p) && reacted, "idle tap on \(p) reacts")
    }
}
func testTapReactionsWorkingKeepWorkMood() {
    for (p, x) in propTaps {
        let d = Director(seed: 1)
        run(d, .working(.read), 0, 1)
        let r = d.tap(x: x, now: 1)
        check(r == .prop(p) && d.update(.working(.read), now: 1.05).mood == .searching, "working tap on \(p) keeps the work mood")
    }
}
func testShakeTreeAppleEaten() {
    let (d, t0) = parkedIdle()
    _ = d.tap(x: World.fixedX[.tree]!, now: t0)
    var t = t0, ate = false, s = d.update(.idle, now: t)
    check(s.world.apple != nil, "an apple falls")
    while t < t0 + 25 { t += 1.0 / 30; s = d.update(.idle, now: t); if s.mood == .eating { ate = true } }
    check(ate && s.world.apple == nil, "Claude walks over and eats the apple")
}
func testKnockWakesSleeper() {
    let d = Director(seed: 3)
    run(d, .idle, 0, 600)
    guard let (t, s0) = idleUntil(d, from: 600, { $0.world.asleep }), let bed = s0.world.inside else { return check(false, "never slept (knock)") }
    check(d.tap(x: World.fixedX[bed]!, now: t) == .prop(bed), "knock on the \(bed)")
    let s = run(d, .idle, t, t + 2)
    check(s.mood != .sleeping && s.world.inside == nil, "knock wakes Claude and it comes out")
}
func testKnockMakesVisitorPeek() {
    guard let (d, t, _) = idleWithSeeds({ $0.mood == .visiting && $0.world.inside == .cottage && !$0.world.peek }) else { return check(false, "never visited (knock)") }
    _ = d.tap(x: 340, now: t)
    let s = d.update(.idle, now: t + 0.1)
    check(s.world.inside == .cottage && s.world.peek, "knock: the visitor looks out of the window")
}
func testTapEmptyPopsOutOfTree() {
    guard let (d, t, s0) = idleWithSeeds({ $0.mood == .climbing && $0.world.inside == .tree }) else { return check(false, "never in the tree") }
    let empty = [560, 500, 450].map { CGFloat($0) }.first { World.prop(at: $0, ballX: s0.world.ballX) == nil }!   // the ball may lie anywhere
    _ = d.tap(x: empty, now: t)
    let s = run(d, .idle, t, t + 1)
    check(s.world.inside == nil && s.x > World.fixedX[.tree]!, "tap on the empty bar: Claude leaves the tree and walks over")
}
func testHideAndSeekIgnoresStrayTouches() {
    guard let (d, t, s0) = idleWithSeeds({ $0.mood == .hiding && $0.world.inside != nil }),
          let spot = s0.world.inside else { return check(false, "never hid (stray)") }
    _ = d.tap(x: 560, now: t)
    d.dragBegan(at: 540, now: t + 0.1); d.drag(x: 600, now: t + 0.1); d.dragEnded(now: t + 0.2)
    check(d.tap(x: 640, now: t + 0.3) == .prop(.river), "river still reacts during the game")
    let s = d.update(.idle, now: t + 0.4)
    check(s.world.inside == spot && s.mood == .hiding && s.world.reactions[.river] != nil, "stray touches leave Claude hidden")
}
func testTouchesKeepClaudeAwake() {
    let d = Director(seed: 3)
    var t = 0.0, slept = false
    while t < 900 {
        _ = d.tap(x: 640, now: t)
        let s = run(d, .idle, t, t + 60); t += 60
        if s.mood == .sleeping { slept = true }
    }
    check(!slept, "regular touches keep Claude awake")
}

func testFireOnlyBrightWhileWarming() {
    var leaked = 0
    for seed in UInt64(1)...20 {
        let d = Director(seed: seed)
        var t = 0.0
        while t < 900 { t += 1.0 / 30; let s = d.update(.idle, now: t); if s.world.fireBright && s.mood != .warming && s.mood != .roasting { leaked += 1 } }
    }
    check(leaked == 0, "the fire is bright only while Claude warms up (\(leaked) leaked frames)")
}
func testTapDuringHopClearsHop() {
    guard let (d, t, s) = idleWithSeeds({ $0.world.hop?.entering == true && $0.world.hop!.k > 0.5 }) else { return check(false, "never hopped") }
    _ = d.tap(x: s.x, now: t)
    let a = d.update(.idle, now: t + 0.05)
    check(a.world.hop == nil && !a.world.doorOpen && tapReactions.contains { $0.mood == a.mood }, "a tap mid-hop plays a tap reaction, no frozen hop")
}
func testTouchDuringSleepWalkKeepsAwake() {
    let d = Director(seed: 3)
    run(d, .idle, 0, 600)
    guard let (t0, _) = idleUntil(d, from: 600, { _ in d.act == .sleeping }) else { return check(false, "never headed to bed") }
    var t = t0, slept = false
    while t < t0 + 20 { _ = d.tap(x: 640, now: t); let s = run(d, .idle, t, t + 2); t += 2; if s.world.asleep { slept = true } }
    check(!slept, "touches during the walk to bed keep Claude awake")
}
func testNeedsYouJumpZoneWide() {
    let d = Director(seed: 1)
    let s = run(d, .needsYou(question: true), 0, 1)
    check(d.tap(x: s.x + 25, now: 1) == .jump, "needs-you jump accepts a near miss (±30 pt)")
}

func testThinkingRotatesEveryFiveSeconds() {
    let d = Director(seed: 9)
    var t = 0.0, last: Mood?, changes: [Double] = [], moods: [Mood] = [], ok = true
    while t < 19.9 {
        let s = d.update(.thinking, now: t)
        if !Director.thinkVariants.contains(s.mood) { ok = false }
        if s.mood != last { if last != nil { changes.append(t) }; moods.append(s.mood); last = s.mood }
        t += 1.0 / 30
    }
    check(ok, "only thinking variants in the first 20 s")
    check(changes.count >= 3, "variant changes every 5 s (\(changes.count))")
    check(zip(moods, moods.dropFirst()).allSatisfy { $0 != $1 }, "never the same variant twice in a row")
    check(changes.allSatisfy { abs($0 / 5 - ($0 / 5).rounded()) < 0.03 }, "changes land on 5 s marks \(changes)")
}
func testDeepThinkingAfterTwenty() {
    let d = Director(seed: 9)
    check(run(d, .thinking, 0, 20.1).mood == .stargazing, "deep thinking after 20 s")
    check(run(d, .thinking, 20.1, 60).mood == .stargazing, "still deep thinking at 60 s")
}
func testThinkingTimerRestartsAfterTool() {
    let d = Director(seed: 9)
    run(d, .thinking, 0, 15); run(d, .working(.read), 15, 16)
    check(run(d, .thinking, 16, 30).mood != .stargazing, "a tool call restarts the 20 s")
    check(run(d, .thinking, 30, 36.2).mood == .stargazing, "deep thinking 20 s into the new stretch")
}
func testThinkingVariantSettles() {
    let d = Director(seed: 9)
    let s5 = run(d, .thinking, 0, 5.05)
    let a = d.update(.working(.read), now: 5.35)
    check(a.mood == s5.mood, "no popping right after a variant change")
    check(run(d, .working(.read), 5.35, 6.1).mood == .searching, "then the work mood")
}

func testThinkingStretchFromHookRestartsTimer() {
    // The app polls every 0.4 s and can miss a short tool call; the hook's stretch start still changes.
    let d = Director(seed: 9)
    var t = 0.0, deep = false
    while t < 40 {
        let stretch = 1000 + (t / 4).rounded(.down) * 4      // a new thinking stretch every 4 s
        if d.update(.thinking, now: t, thinkingSince: stretch).mood == .stargazing { deep = true }
        t += 1.0 / 30
    }
    check(!deep, "short tool calls the app never saw still restart the 20 s")
    check(run(d, .thinking, 40, 61).mood == .stargazing, "an unbroken stretch still reaches deep thinking")
}

func testPacingToWorkDoesNotJump() {
    // Claude paces with a pose offset; when work arrives mid-stride it must start work where it stands.
    let d = Director(seed: 9)
    var t = 0.0, s = d.update(.thinking, now: 0)
    while t < 19 { t += 1.0 / 30; s = d.update(.thinking, now: t); if s.mood == .pacing && abs(paceOffset(s.t)) > 40 { break } }
    guard s.mood == .pacing else { return check(false, "never paced far from its spot") }
    var seen = s.x + s.facing * paceOffset(s.t) * 30 / 110, w = s
    while w.mood == .pacing && t < 40 {   // the 1 s minimum keeps pacing a little longer; track where it is drawn
        seen = w.x + w.facing * paceOffset(w.t) * 30 / 110
        t += 1.0 / 30; w = d.update(.working(.bash), now: t)
    }
    check(w.mood == .working, "work takes over (got \(w.mood))")
    check(abs(w.x - seen) < 3, "starts hammering where it was pacing (\(seen) -> \(w.x))")
}
func testWorkWhileInsideHopsOut() {
    guard let (d, t, _) = idleWithSeeds({ $0.world.inside != nil && $0.world.inside != .hedge && $0.world.hop == nil }) else { return check(false, "never went inside") }
    let a = d.update(.working(.bash), now: t + 0.05)
    check(a.world.hop?.entering == false && a.mood != .working, "work first hops Claude out of the object")
    let b = run(d, .working(.bash), t + 0.05, t + 0.6)
    check(b.world.hop == nil && b.world.inside == nil && b.mood == .working, "then it works, outside")
}

func testNoTeleportAcrossTransitions() {
    // Drawn position must move continuously whatever the activity does (walk speed is at most ~5 pt a frame).
    let acts: [Activity] = [.idle, .thinking, .working(.bash), .working(.read), .done(turn: 30), .needsYou(question: false),
                            .idle, .thinking, .idle, .working(.edit), .oops, .idle]
    var worst: (CGFloat, String) = (0, "")
    for seed in UInt64(1)...25 {
        let d = Director(seed: seed)
        var t = 0.0, last: CGFloat?, lastMood = Mood.idle
        for (i, a) in acts.enumerated() {
            let until = t + 3 + Double((Int(seed) * 7 + i * 13) % 23)
            while t < until {
                t += 1.0 / 30
                let s = d.update(a, now: t)
                let drawn = s.x + (s.mood == .pacing ? s.facing * paceOffset(s.t) * 30 / 110 : 0)
                if let l = last, abs(drawn - l) > worst.0 { worst = (abs(drawn - l), "seed \(seed) \(lastMood) -> \(s.mood) at \(Int(t)) s") }
                last = drawn; lastMood = s.mood
            }
        }
    }
    check(worst.0 <= 5, "no teleports between moods (worst jump \(worst.0) pt: \(worst.1))")
}

func testSometimesNapsInTheTent() {
    var tent = 0, cottage = 0
    for seed in UInt64(1)...40 {
        let d = Director(seed: seed)
        run(d, .idle, 0, 600)
        if let (_, s) = idleUntil(d, from: 600, { $0.world.asleep }) { if s.world.inside == .tent { tent += 1 } else if s.world.inside == .cottage { cottage += 1 } }
    }
    check(tent >= 3 && cottage > tent, "naps mostly in the cottage, sometimes in the tent (\(cottage) / \(tent))")
}

func testThrownBallIsChased() {
    // Owner: like the falling apple, a thrown ball calls idle Claude over to play at once.
    let (d, t0) = parkedIdle()
    d.dragBegan(at: 140, now: t0); d.dragEnded(now: t0 + 0.1, velocity: 300)
    var t = t0 + 0.1, kicked = false, s = d.update(.idle, now: t)
    let start = s.x
    while t < t0 + 10 { t += 1.0 / 30; s = d.update(.idle, now: t); if s.mood == .kicking { kicked = true; break } }
    check(kicked && s.x != start, "a thrown ball: Claude runs after it and kicks it")
}
func testEatenAppleLeavesTheGround() {
    let (d, t0) = parkedIdle()
    _ = d.tap(x: World.fixedX[.tree]!, now: t0)
    var t = t0, s = d.update(.idle, now: t)
    while t < t0 + 25 && s.mood != .eating { t += 1.0 / 30; s = d.update(.idle, now: t) }
    check(s.mood == .eating && s.world.apple == nil, "Claude picks the apple up: none left on the ground while it eats")
}

func testReadingOnlyAtNight() {
    func reads(night: Bool) -> Bool {
        for seed in UInt64(1)...12 {
            let d = Director(seed: seed); d.clock(hour: night ? 22 : 14)
            var t = 0.0
            while t < 400 { t += 1.0 / 30; let s = d.update(.idle, now: t); if s.world.reading { return true } }
        }
        return false
    }
    check(!reads(night: false) && reads(night: true), "reading in the tent (with its glow) only at night")
}
func testTapFireWhileWarmingRoasts() {
    guard let (d2, t, _) = idleWithSeeds({ $0.mood == .warming }) else { return check(false, "never warmed up") }
    check(d2.tap(x: World.fixedX[.campfire]!, now: t) == .prop(.campfire), "tap on the fire")
    let s = run(d2, .idle, t, t + 0.5)
    check(s.mood == .roasting && s.world.fireBright, "Claude roasts a marshmallow")
    var burns = 0
    for seed in UInt64(1)...60 { let e = Director(seed: seed); e.preview(.roasting, now: 0); if e.update(.idle, now: 0.1).world.marshmallowBurns { burns += 1 } }
    check(burns >= 5 && burns <= 22, "about one roast in five catches fire (\(burns) / 60)")
}
func testFishingCatchesAndJournals() {
    var caught: [Fish] = []
    for seed in UInt64(1)...20 {
        let d = Director(seed: seed); d.onCatch = { caught.append($0) }
        var t = 0.0, seen = false
        while t < 900 { t += 1.0 / 30; let s = d.update(.idle, now: t); if s.mood == .fishing && s.world.fish != nil { seen = true } }
        _ = seen
    }
    check(caught.count >= 5, "Claude lands fish now and then (\(caught.count))")
    let d = Director(seed: 1); var got = 0; d.onCatch = { _ in got += 1 }
    d.preview(.fishing, now: 0)
    let s = run(d, .idle, 0, 4)
    check(s.world.fish != nil && got == 0, "a preview shows a catch but does not fill the journal")
    check(run(d, .idle, 4, 8).world.fish == nil, "the fish goes back")
}
func testKeepyUppyHoldsThenDropsBall() {
    guard let (d, t, s) = idleWithSeeds({ $0.mood == .juggling }) else { return check(false, "never juggled") }
    check(s.world.ballHeld, "the ball is in the air while juggling")
    let after = run(d, .idle, t, t + 6)
    check(!after.world.ballHeld && abs(after.world.ballX - after.x) < 80, "then it drops near Claude")
    guard let (d2, t2, _) = idleWithSeeds({ $0.mood == .juggling }) else { return }
    let w = run(d2, .working(.edit), t2, t2 + 1.5)
    check(!w.world.ballHeld, "work drops the ball too")
}
func testCatVisitsAndWags() {
    let d = Director(seed: 5)
    var t = 0.0, s = d.update(.idle, now: 0), slept: Snapshot?
    while t < 1800 { t += 0.1; s = d.update(.idle, now: t); if s.world.cat?.phase == .sleep { slept = s; break } }
    guard let sl = slept, let cat = sl.world.cat else { return check(false, "no cat came") }
    check(cat.x == World.catX && cat.x > World.fixedX[.campfire]! + 24, "the cat sleeps right of the fire")
    _ = d.tap(x: cat.x, now: t)
    check(d.update(.idle, now: t + 0.2).world.cat?.wag != nil, "a tap makes it wag")
    while t < 3000 && s.world.cat != nil { t += 0.1; s = d.update(.idle, now: t) }
    check(s.world.cat == nil, "and later it leaves")
}
func testBirdFliesOffWhenClaudeComes() {
    let d = Director(seed: 6)
    var t = 0.0, s = d.update(.idle, now: 0)
    while t < 1200 { t += 0.1; s = d.update(.idle, now: t); if s.world.bird?.phase == .perched { break } }
    guard s.world.bird?.phase == .perched else { return check(false, "no bird landed") }
    d.dragBegan(at: s.x, now: t); d.drag(x: World.fixedX[.tree]!, now: t)
    var left = false
    for _ in 0..<200 { t += 0.05; s = d.update(.idle, now: t); if s.world.bird?.phase == .flyAway || s.world.bird == nil { left = true; break } }
    check(left, "the bird flies off when Claude comes near the tree")
}
func testHelpersFollowSubagents() {
    let d = Director(seed: 1)
    check(run(d, .working(.edit), 0, 2, agents: 2).helpers == 2, "two subagents: two helpers")
    check(run(d, .working(.edit), 2, 4, agents: 5).helpers == 2, "at most two")
    check(run(d, .working(.edit), 4, 7.5, agents: 0).helpers == 0, "they leave when the subagents finish")
    check(run(d, .idle, 7.5, 11, agents: 3).helpers == 0, "no helpers when idle")
}
func testWinterTreeDropsSnowNotApples() {
    let (d, t0) = parkedIdle()
    d.clock(hour: 2)
    _ = d.tap(x: World.fixedX[.tree]!, now: t0)
    check(d.update(.idle, now: t0 + 0.1).world.apple == nil, "no apple in winter")
}

func testSeasonalActs() {
    func does(_ m: Mood, hour: Int, holiday h: Holiday? = nil) -> Bool {
        for seed in UInt64(1)...10 {
            let d = Director(seed: seed); d.clock(hour: hour); d.calendar(holiday: h, nest: nil)
            var t = 0.0
            while t < 500 { t += 0.1; if d.update(.idle, now: t).mood == m { return true } }
        }
        return false
    }
    check(does(.leafPile, hour: 20) && !does(.leafPile, hour: 14), "leaf piles only in autumn")
    check(does(.snowball, hour: 2) && !does(.snowball, hour: 8), "snowballs only in winter")
    check(does(.firecracker, hour: 12, holiday: .springFestival(firecrackers: true)) && !does(.firecracker, hour: 12), "firecrackers at the Spring Festival")
    check(does(.watching, hour: 23, holiday: .newYear), "fireworks watching at New Year")
}
func testSnowballGrowsAndStays() {
    let d = Director(seed: 3); d.clock(hour: 2)
    var t = 0.0, s = d.update(.idle, now: 0), rolled = false
    while t < 900 { t += 0.1; s = d.update(.idle, now: t); if s.mood == .snowball { rolled = true }; if rolled && s.mood != .snowball && s.mood != .roaming { break } }
    check(rolled && (s.world.snowball?.y ?? 0) >= 8, "Claude rolls a snowball that grows (\(s.world.snowball?.y ?? 0) pt)")
}
func testBootBecomesFlowerPot() {
    let d = Director(seed: 1); var placed = false
    d.fishRoll = { 97 }; d.onBootPot = { placed = true }
    var t = 0.0, s = d.update(.idle, now: 0), sawCarry = false
    while t < 1800 && !placed { t += 0.1; s = d.update(.idle, now: t); if s.mood == .placeBoot { sawCarry = true } }
    check(placed && sawCarry && s.world.bootPot, "the first old boot is carried to the door and becomes a flower pot")
    var again = 0; d.onBootPot = { again += 1 }
    while t < 3600 { t += 0.1; _ = d.update(.idle, now: t) }
    check(again == 0, "only once")
}
func testCatJoinsTheTentAndFollows() {
    let d = Director(seed: 5); d.clock(hour: 22)
    var t = 0.0, s = d.update(.idle, now: 0)
    while t < 1800 && s.world.cat?.phase != .sleep { t += 0.1; s = d.update(.idle, now: t) }
    guard s.world.cat?.phase == .sleep else { return check(false, "no cat") }
    d.preview(.reading, now: t)
    for _ in 0..<100 { t += 0.1; s = d.update(.idle, now: t) }
    check(s.world.cat?.phase == .inTent, "when Claude reads in the tent, the cat goes in too")
    var followed = false
    for seed in UInt64(1)...30 {
        let e = Director(seed: seed); var u = 0.0
        while u < 2400 { u += 0.1; if e.update(.idle, now: u).world.cat?.phase == .follow { followed = true; break } }
        if followed { break }
    }
    check(followed, "sometimes the cat follows Claude around")
}
func testSurprises() {
    let d = Director(seed: 7); d.clock(hour: 23)
    var t = 0.0, kinds = Set<String>(), wished = false, reached = false, took = false, back = false
    while t < 5 * 3600 {
        t += 0.1
        if Int(t * 10) % 3000 == 0 { d.longPress(x: 500, now: t) }   // someone is around: Claude does not go to bed
        let s = d.update(.idle, now: t)
        if let k = s.world.surprise?.kind { kinds.insert("\(k)") }
        if s.mood == .wishing { wished = true }
        if s.mood == .reaching { reached = true }
        if s.world.ballTaken { took = true }
        if took && !s.world.ballTaken { back = true }
    }
    check(kinds.contains("star") && kinds.contains("balloon") && kinds.contains("plane"), "stars, balloons and planes go by (\(kinds))")
    check(wished || reached, "Claude reacts to a surprise")
    check(!took || back, "a UFO always brings the ball back")
}
func testHelpersWaveGoodbye() {
    let d = Director(seed: 1)
    _ = run(d, .working(.edit), 0, 2, agents: 2)
    let w = run(d, .working(.edit), 2, 2.6, agents: 0)
    check(w.helpersWaving && w.helpers == 2, "leaving helpers wave first")
    check(run(d, .working(.edit), 2.6, 5, agents: 0).helpers == 0, "then fade away")
}
func testLongPressRiverFishes() {
    let (d, t0) = parkedIdle()
    d.dragEnded(now: t0)
    d.longPress(x: World.fixedX[.river]!, now: t0)
    var t = t0, s = d.update(.idle, now: t)
    while t < t0 + 20 && s.mood != .fishing { t += 0.1; s = d.update(.idle, now: t) }
    check(s.mood == .fishing, "a long press on the river sends Claude fishing")
}

func testWorldsKeepBehaviour() {
    // Every world has the same places, so Claude's acts and the no-teleport rule hold everywhere.
    for th in WorldTheme.allCases {
        let d = Director(seed: 4); d.theme = th; d.clock(hour: 3)
        var t = 0.0, last: CGFloat?, worst: CGFloat = 0, s = d.update(.idle, now: 0), acts = Set<Mood>()
        while t < 600 {
            t += 1.0 / 30; s = d.update(.idle, now: t); acts.insert(s.mood)
            let drawn = s.x + (s.mood == .pacing ? s.facing * paceOffset(s.t) * 30 / 110 : 0)
            if let l = last { worst = max(worst, abs(drawn - l)) }; last = drawn
        }
        check(worst <= 5 && acts.count >= 5, "\(th): acts play and nothing jumps (\(acts.count) moods, worst \(worst))")
        if !th.hasSeasons { check(s.world.season == .summer && !acts.contains(.snowball), "\(th): no seasons") }
    }
}

func testWorldSpecials() {
    func seen(_ th: WorldTheme, _ seconds: Double = 1800) -> (Set<Mood>, Bool, Bool) {
        var moods = Set<Mood>(), rover = false, rocket = false
        for seed in UInt64(1)...4 {
            let d = Director(seed: seed); d.theme = th
            var t = 0.0
            while t < seconds {
                t += 0.1
                if Int(t * 10) % 3000 == 0 { d.longPress(x: 500, now: t) }   // keep Claude out of bed
                let s = d.update(.idle, now: t); moods.insert(s.mood)
                if s.world.roverX != nil { rover = true }
                if s.world.rocketT != nil { rocket = true }
            }
        }
        return (moods, rover, rocket)
    }
    let (m, rover, _) = seen(.moon)
    check(m.contains(.listening) && rover && m.contains(.moonJump) && m.contains(.sampling), "moon: radio dish, rover rides, moon jumps, rock samples")
    var rocks = 0, crystals = 0
    for seed in UInt64(1)...60 {
        let sd = Director(seed: seed); sd.theme = .moon; sd.preview(.sampling, now: 0)
        let f = sd.update(.idle, now: 0.1).world.digFind
        if f == 2 { crystals += 1 } else if f == 0 { rocks += 1 }
    }
    check(rocks > 40 && crystals + rocks == 60, "moon: samples are rocks, now and then a crystal (\(rocks) rocks, \(crystals) crystals)")
    check(!m.contains(.fishing) && !m.contains(.kicking) && !m.contains(.warming), "moon: no fishing, football or fire")
    let (o, _, _) = seen(.ocean)
    check(o.contains(.scanning) && !o.contains(.fishing) && !o.contains(.roasting) && !o.contains(.kicking),
          "sea: scanning; no fishing, roasting or football")
    check(o.contains(.feeding), "sea: feeding the fish")
    var turtles = 0
    for seed in UInt64(1)...60 {
        let fd = Director(seed: seed); fd.theme = .ocean
        var ft = 0.0
        while ft < 900 { ft += 0.1; let s = fd.update(.idle, now: ft); if s.mood == .feeding, s.world.feedTurtle { turtles += 1; break } }
    }
    check(turtles > 0 && turtles < 30, "sea: now and then a sea turtle comes to the feeding (\(turtles) of 60)")
    let (v, _, _) = seen(.village)
    check(!v.contains(.roasting) && v.contains(.fishing) && v.contains(.teaTime), "village: fishing from the arched bridge, tea by the brazier; no marshmallows")
    let (pi, _, _) = seen(.pirate)
    check(pi.contains(.captain) && pi.contains(.fishing) && pi.contains(.digging), "pirate: the spyglass on deck, fishing from the bow, digging at the X")
    var finds = Set<Int>()
    for seed in UInt64(1)...40 {                                          // one dig in twenty turns up gold
        let dd = Director(seed: seed); dd.theme = .pirate; dd.preview(.digging, now: 0)
        finds.insert(dd.update(.idle, now: 0.1).world.digFind)
    }
    check(finds.contains(0) || finds.contains(1), "pirate: most digs turn up a shell or a bottle (\(finds))")
    let (j, _, _) = seen(.jungle)
    check(j.contains(.meditate) && j.contains(.eggCheck) && !j.contains(.kicking), "jungle: meditating at the temple, checking the egg; no football")
    var babies = false, followed = false, slept = false
    for seed in UInt64(1)...12 where !slept {                                 // one check in twenty, the egg hatches
        let jd = Director(seed: seed); jd.theme = .jungle
        var jt = 0.0
        while jt < 7200 && !slept {
            jt += 0.1
            let s = jd.update(.idle, now: jt)
            if s.world.hatched, let c = s.world.cat { babies = true; if c.phase == .follow { followed = true }; if c.phase == .sleep { slept = true } }
        }
    }
    check(babies && followed && slept, "jungle: now and then the egg hatches; the baby follows Claude, then naps by the fire")
    let (c, _, _) = seen(.cyber)
    check(c.contains(.noodles) && c.contains(.vending) && c.contains(.arcade) && c.contains(.visiting) && !c.contains(.fishing),
          "city: noodles, vending machine, arcade, a home to visit; no fishing")
    let fs = Director(seed: 1); fs.theme = .village; fs.fixedSeason = .spring; fs.clock(hour: 14)
    check(fs.update(.idle, now: 0.1).world.season == .spring, "a season picked in the menu holds all day")
    fs.fixedSeason = nil
    check(fs.update(.idle, now: 0.2).world.season == season(hour: 14), "back to seasons through the day")
    let (bw, _, _) = seen(.blocks)
    check(bw.contains(.mining) && bw.contains(.fishing) && bw.contains(.building) && bw.contains(.smelting),
          "blocks: digging the diamond, fishing from the bridge, building the little tower, smelting")
    let td = Director(seed: 2); td.theme = .blocks; td.clock(hour: 10)
    var tt = 0.0, high = 0
    while tt < 7200 && high < 3 {
        tt += 0.1
        if Int(tt * 10) % 3000 == 0 { td.longPress(x: 500, now: tt) }   // keep Claude out of bed
        high = max(high, td.update(.idle, now: tt).world.towerBlocks)
    }
    while td.update(.idle, now: tt).world.buildT != nil { tt += 0.1 }
    check(high == 3, "blocks: the tower grows a block at a time, to three (\(high))")
    td.preview(.building, now: tt)
    check(td.update(.idle, now: tt + 0.1).mood != .building, "blocks: no building once the tower stands three high")
    td.clock(hour: 2)
    check(td.update(.idle, now: tt + 0.2).world.towerBlocks == 0, "blocks: a new day, the tower starts again")
    let (dg, _, _) = seen(.dungeon)
    check(dg.contains(.sneaking) && dg.contains(.swordPull) && dg.contains(.gazing) && dg.contains(.fishing),
          "dungeon: sneaking up on the dragon, the sword in the stone, the crystal ball, fishing")
    for th in [WorldTheme.dungeon, .desert, .factory] {
        let nd = Director(seed: 5); nd.theme = th
        var sky = false, nt = 0.0
        while nt < 7200 { nt += 1; if nd.update(.idle, now: nt).world.surprise != nil { sky = true } }
        check(!sky, "\(th): nothing flies by from the sky")
    }
    let (ds, _, _) = seen(.desert)
    check(ds.contains(.sandSlide) && ds.contains(.activating) && ds.contains(.meditate) && !ds.contains(.fishing) && !ds.contains(.eating),
          "desert: sliding down the dune, waking the steles, meditating on the dais; no fishing in the dry gully, no fruit")
    // A slide: up to the crest, a crouch, then down the slip face without a jump, ending at the dune's foot.
    let sd = Director(seed: 2); sd.theme = .desert
    var st = 0.0, slid = false, landed: CGFloat?, worst: CGFloat = 0, lastX: CGFloat?
    while st < 3600 && landed == nil {
        st += 0.1
        let s = sd.update(.idle, now: st)
        if let l = lastX { worst = max(worst, abs(s.x - l)) }; lastX = s.x
        if s.mood == .sandSlide && s.world.slideLand == nil && s.t > Director.slideCrouch + 0.2 { slid = true }
        if s.mood == .sandSlide && s.world.slideLand != nil { landed = s.x }
    }
    check(slid && landed.map { abs($0 - (World.fixedX[.dune]! + World.duneFoot + 4)) < 1 } == true && worst <= 6,
          "desert: Claude slides down the dune to its foot, no jumps (worst \(worst))")
    // The alpine summit: snowboarding over the kicker, the cable car up to the tower and back, climbing the ice cliff.
    let (al, rode, _) = seen(.alpine)
    check(al.contains(.skiing) && al.contains(.gondola) && rode && al.contains(.warming) && !al.contains(.fishing) && !al.contains(.roverRide) && !al.contains(.sandSlide),
          "alpine: snowboarding, the cable car, the fire; no fishing, no rover, no dune slide")
    let ad = Director(seed: 2); ad.theme = .alpine
    var at = 0.0, aLanded: CGFloat?, aWorst: CGFloat = 0, aLast: CGFloat?
    while at < 7200 && aLanded == nil {
        at += 0.1
        if Int(at * 10) % 3000 == 0 { ad.longPress(x: 500, now: at) }   // keep Claude out of bed
        let s = ad.update(.idle, now: at)
        if s.mood == .skiing, let l = aLast { aWorst = max(aWorst, abs(s.x - l)) }
        aLast = s.mood == .skiing ? s.x : nil
        if s.mood == .skiing && s.world.slideLand != nil { aLanded = s.x }
    }
    check(aLanded.map { $0 > World.fixedX[.dune]! + World.duneFoot + Alpine.kickerTo + 26 } == true && aWorst <= 6,
          "alpine: down the run and over the kicker, landing past it, no jumps (worst \(aWorst))")
    let gd = Director(seed: 5); gd.theme = .alpine; gd.preview(.gondola, now: 0)
    var gt = 0.0, top: CGFloat = 0, back = false
    while gt < 60 && !back {
        gt += 0.1
        let s = gd.update(.idle, now: gt)
        if let r = s.world.roverX { top = max(top, r) } else if top > 0 { back = true }
    }
    check(top >= Alpine.tower - 9 && back, "alpine: the cable car rides up to the tower and back (\(top))")
    var auroras = 0
    for seed in UInt64(1)...80 {
        let cd2 = Director(seed: seed); cd2.theme = .alpine
        var ct2 = 0.0
        while ct2 < 600 { ct2 += 0.1; let s = cd2.update(.idle, now: ct2); if s.world.auroraT != nil { auroras += 1; break }; if Int(ct2 * 10) % 3000 == 0 { cd2.longPress(x: 500, now: ct2) } }
    }
    check(auroras < 40, "alpine: the aurora is rare (\(auroras) of 80 runs)")
    // The extraction zone: searching crates (now and then a rare find), the base: workbench, radio, armory, circle.
    let (zm, _, _) = seen(.zone)
    check(zm.contains(.looting) && zm.contains(.tinkering) && zm.contains(.offering) && zm.contains(.radio) && zm.contains(.armory) && !zm.contains(.warming) && !zm.contains(.fishing) && !zm.contains(.eating),
          "zone: searching, the workbench, the radio, the armory, the cultist circle; no fire, no fishing, no fruit")
    let ad2 = Director(seed: 6); ad2.theme = .zone
    var at2 = 0.0, fell = false, opened = false
    while at2 < 7200 && !opened {
        at2 += 0.1
        if Int(at2 * 10) % 3000 == 0 { ad2.longPress(x: 500, now: at2) }
        let s = ad2.update(.idle, now: at2)
        if let d = s.world.dropT, d < Zone.dropFall { fell = true }
        if s.mood == .airdrop && s.world.dropOpenT != nil { opened = true }
    }
    check(fell && opened, "zone: an airdrop comes down, and Claude goes to open it")
    var rares = Set<Int>(), plain = 0
    for seed in UInt64(1)...80 {
        let zd = Director(seed: seed); zd.theme = .zone
        var zt = 0.0
        while zt < 900 {
            zt += 0.1
            if Int(zt * 10) % 3000 == 0 { zd.longPress(x: 500, now: zt) }
            let s = zd.update(.idle, now: zt)
            if s.mood == .looting, s.world.lootT != nil { if s.world.lootRare > 0 { rares.insert(s.world.lootRare) } else { plain += 1 }; break }
        }
    }
    check(plain > 40 && rares.isSubset(of: [1, 2]), "zone: most searches turn up odds and ends, now and then a gold chain or a graphics card (\(plain) plain, \(rares))")
    // The bio lab: the tanks (now and then the thing inside opens its eye), the microscope, the terminal; no hiding.
    let (lm, _, _) = seen(.biolab)
    check(lm.contains(.tankCheck) && lm.contains(.microscope) && lm.contains(.terminal) && !lm.contains(.hiding) && !lm.contains(.fishing) && !lm.contains(.warming) && !lm.contains(.eating),
          "lab: the tanks, the microscope, the terminal; no hiding, no fishing, no fire, no fruit")
    var eyes = 0, calm = 0
    for seed in UInt64(1)...80 {
        let ld = Director(seed: seed); ld.theme = .biolab
        var lt = 0.0
        while lt < 900 {
            lt += 0.1
            if Int(lt * 10) % 3000 == 0 { ld.longPress(x: 500, now: lt) }
            let s = ld.update(.idle, now: lt)
            if s.mood == .tankCheck, s.world.tankT != nil { if s.world.tankEye { eyes += 1 } else { calm += 1 }; break }
        }
    }
    check(calm > 40 && eyes < 15, "lab: the thing in the tank only now and then opens its eye (\(eyes) of \(eyes + calm))")
    let termD = Director(seed: 4); termD.theme = .biolab; termD.preview(.terminal, now: 0)
    var tt2 = 0.0, unlocked = false
    while tt2 < 5 { tt2 += 0.1; if let e = termD.update(.idle, now: tt2).world.termT, e >= Biolab.unlock { unlocked = true } }
    check(unlocked, "lab: the terminal unlocks the containment door")
    // Mythic mountain: incense at the shrine, meditation before the cliff Buddha, staff practice, a ride on a cloud.
    let (mm, _, _) = seen(.mythic)
    check(mm.contains(.incense) && mm.contains(.meditate) && mm.contains(.staffPractice) && mm.contains(.cloudRide) && !mm.contains(.fishing) && !mm.contains(.warming) && !mm.contains(.eating),
          "mythic: incense, meditation, the staff, the cloud; no fishing, no fire, no fruit")
    var clones = 0, plainStaff = 0
    for seed in UInt64(1)...80 {
        let sd = Director(seed: seed); sd.theme = .mythic
        var st = 0.0
        while st < 1200 {
            st += 0.1
            if Int(st * 10) % 3000 == 0 { sd.longPress(x: 500, now: st) }
            let s = sd.update(.idle, now: st)
            if s.mood == .staffPractice, s.world.staffT != nil { if s.world.clones { clones += 1 } else { plainStaff += 1 }; break }
        }
    }
    check(plainStaff > 40 && clones < 15, "mythic: the hair-clones only now and then join the practice (\(clones) of \(clones + plainStaff))")
    let cr = Director(seed: 9); cr.theme = .mythic
    var ct2 = 0.0, cLastX: CGFloat? = nil, cJump: CGFloat = 0, cReached = false, cFlew = false, cLanded = false
    while ct2 < 7200 && !cLanded {
        ct2 += 0.05
        if Int(ct2 * 20) % 6000 == 0 { cr.longPress(x: 500, now: ct2) }
        let s = cr.update(.idle, now: ct2)
        if s.mood == .cloudRide, let a = s.world.cloudAlt {
            if let l = cLastX { cJump = max(cJump, abs(s.x - l)) }
            cLastX = s.x; if a >= 1 { cFlew = true }
            if s.x < World.fixedX[.tree]! + 40 { cReached = true }
        } else if cFlew { cLanded = true }
    }
    check(cFlew && cReached && cLanded && cJump < 8, "mythic: the cloud flies to the pagoda and back without a jump (worst step \(cJump))")
    // The fallen kingdom: rest at the bonfire, duel the stone knight, ride the spirit steed; no fishing, no fruit.
    let (fm, _, _) = seen(.fallen)
    check(fm.contains(.bonfireRest) && fm.contains(.duel) && fm.contains(.steedRide) && !fm.contains(.fishing) && !fm.contains(.eating) && !fm.contains(.roasting),
          "fallen: the bonfire, the duel, the steed; no fishing, no fruit, no marshmallows")
    var swords = 0, plainDuels = 0
    for seed in UInt64(1)...80 {
        let fd = Director(seed: seed); fd.theme = .fallen
        var ft = 0.0
        while ft < 1200 {
            ft += 0.1
            if Int(ft * 10) % 3000 == 0 { fd.longPress(x: 500, now: ft) }
            let s = fd.update(.idle, now: ft)
            if s.mood == .duel, s.world.duelT != nil { if s.world.duelRare { swords += 1 } else { plainDuels += 1 }; break }
        }
    }
    check(plainDuels > 40 && swords < 15, "fallen: the legendary greatsword only now and then (\(swords) of \(swords + plainDuels))")
    let sr = Director(seed: 11); sr.theme = .fallen
    var srT = 0.0, srLast: CGFloat? = nil, srJump: CGFloat = 0, srFar = false, srRode = false, srDone = false
    while srT < 7200 && !srDone {
        srT += 0.05
        if Int(srT * 20) % 6000 == 0 { sr.longPress(x: 500, now: srT) }
        let s = sr.update(.idle, now: srT)
        if s.mood == .steedRide, s.world.steedA != nil {
            if let l = srLast { srJump = max(srJump, abs(s.x - l)) }
            srLast = s.x; if s.world.steedRide >= 1 { srRode = true }
            if s.x > Fallen.fieldTo - 5 { srFar = true }
        } else if srRode { srDone = true }
    }
    check(srRode && srFar && srDone && srJump < 6, "fallen: the steed gallops across the field and back without a jump (worst step \(srJump))")
    // The samurai kingdom: the draw-cut, the log, the hot spring, meditation, the grappling rope over the rooftops.
    let (sm, _, _) = seen(.samurai)
    check(sm.contains(.iaido) && sm.contains(.parry) && sm.contains(.onsen) && sm.contains(.meditate) && sm.contains(.grapple) && !sm.contains(.fishing) && !sm.contains(.eating) && !sm.contains(.warming),
          "samurai: the cut, the parry, the spring, meditation, the rope; no fishing, no fruit, no fire")
    var perfects = 0, plainParries = 0
    for seed in UInt64(1)...80 {
        let pd = Director(seed: seed); pd.theme = .samurai
        var pt = 0.0
        while pt < 1200 {
            pt += 0.1
            if Int(pt * 10) % 3000 == 0 { pd.longPress(x: 500, now: pt) }
            let s = pd.update(.idle, now: pt)
            if s.mood == .parry, s.world.parryT != nil { if s.world.perfectParry { perfects += 1 } else { plainParries += 1 }; break }
        }
    }
    check(plainParries > 40 && perfects < 15, "samurai: the perfect parry only now and then (\(perfects) of \(perfects + plainParries))")
    let gr = Director(seed: 13); gr.theme = .samurai
    var grT = 0.0, grLast: CGFloat? = nil, grJump: CGFloat = 0, grRoof = false, grDone = false, grHigh = 0.0
    while grT < 7200 && !grDone {
        grT += 0.05
        if Int(grT * 20) % 6000 == 0 { gr.longPress(x: 500, now: grT) }
        let s = gr.update(.idle, now: grT)
        if s.mood == .grapple, let y = s.world.grappleY {
            if let l = grLast { grJump = max(grJump, abs(s.x - l)) }
            grLast = s.x; grHigh = max(grHigh, y)
            if y >= 17 && s.x > World.fixedX[.cottage]! - 20 { grRoof = true }
        } else if grRoof { grDone = true }
    }
    check(grRoof && grDone && grJump < 7 && grHigh < 20, "samurai: up the rope, along the hall's ridge and down, no jumps (worst step \(grJump), highest \(grHigh))")
    // The factory floor: its acts, an indoor sky, a line that waits while jammed, and the rare little robot.
    let (fs2, _, _) = seen(.factory)
    check(fs2.contains(.loadingOre) && fs2.contains(.repairing) && fs2.contains(.armControl) && !fs2.contains(.fishing) && !fs2.contains(.eating),
          "factory: loading ore, fixing the assembler, driving the arm; no fishing, no fruit")
    let fd = Director(seed: 3); fd.theme = .factory; fd.preview(.repairing, now: 0)
    var ft = 0.0, held = true, restarted = false, lt0 = fd.update(.idle, now: 0).world.lineT
    while ft < 5 {
        ft += 0.1
        let s = fd.update(.idle, now: ft)
        if ft < Director.repairFixed - 0.1 && (s.world.lineT != lt0 || !s.world.jammed) { held = false }
        if ft > Director.repairFixed + 0.3 && s.world.lineT > lt0 && !s.world.jammed { restarted = true }
    }
    check(held && restarted, "factory: the line waits while the assembler is jammed, and runs again once fixed")
    var phases = Set<String>(), near = true, gone = false, botSeen = false
    for seed in UInt64(1)...8 where !gone {
        let bd = Director(seed: seed); bd.theme = .factory
        var bt = 0.0, had = false
        while bt < 7200 && !gone {
            bt += 0.1
            let s = bd.update(.idle, now: bt)
            if let b = s.world.bot {
                had = true; botSeen = true; phases.insert("\(b.phase)")
                if b.phase == .follow && b.t > 4 && s.world.inside == nil && abs(b.x - s.x) > 60 { near = false }
            } else if had { gone = true }
        }
    }
    check(botSeen && gone && near && phases.isSuperset(of: ["ride", "hop", "follow", "toCart", "climb", "crated"]),
          "factory: now and then a little robot rides out, follows Claude, and is shipped off in a crate (\(phases))")
    // The steles: a preview lights the first rune and ends; when they wake, the act runs longer.
    let rd = Director(seed: 3); rd.theme = .desert; rd.preview(.activating, now: 0)
    var rt = 0.0, lit = false
    while rt < 3 { rt += 0.1; if (rd.update(.idle, now: rt).world.runeT ?? 0) > 1 { lit = true } }
    check(lit, "desert: a palm on the stele starts its rune")
    let md = Director(seed: 3); md.theme = .blocks; md.preview(.mining, now: 0)
    var mt = 0.0, broke = false
    while mt < 12 { mt += 0.1; let s = md.update(.idle, now: mt); if s.world.oreBack != nil { broke = true } }
    check(broke, "the diamond ore breaks at the end of the dig")
    md.preview(.mining, now: mt)
    check(md.update(.idle, now: mt + 0.1).mood != .mining, "no digging while the ore is gone")
    var regrew = false
    while mt < 300 && !regrew { mt += 0.1; regrew = md.update(.idle, now: mt).world.oreBack == nil }
    check(regrew && mt > 240, "the diamond ore grows back after about four minutes")
    let d = Director(seed: 1); d.theme = .moon; d.preview(.fishing, now: 0)
    check(d.update(.idle, now: 0.1).mood != .fishing, "a preview of something the world does not have is ignored")
}

func runDirectorTests() {
    testWorldSpecials()
    testWorldsKeepBehaviour()
    testSeasonalActs(); testSnowballGrowsAndStays(); testBootBecomesFlowerPot(); testCatJoinsTheTentAndFollows()
    testSurprises(); testHelpersWaveGoodbye(); testLongPressRiverFishes()
    testReadingOnlyAtNight(); testTapFireWhileWarmingRoasts(); testFishingCatchesAndJournals(); testKeepyUppyHoldsThenDropsBall()
    testCatVisitsAndWags(); testBirdFliesOffWhenClaudeComes(); testHelpersFollowSubagents(); testWinterTreeDropsSnowNotApples()
    testThrownBallIsChased(); testEatenAppleLeavesTheGround()
    testSometimesNapsInTheTent()
    testNoTeleportAcrossTransitions()
    testPacingToWorkDoesNotJump(); testWorkWhileInsideHopsOut()
    testTapReactionsDoNotRepeat(); testFourQuickTapsSpin()
    testWorkToDoneWaitsOneSecond(); testWorkToIdleWaitsOneSecond(); testNeedsYouIsImmediate()
    testThinkingStretchFromHookRestartsTimer()
    testThinkingRotatesEveryFiveSeconds(); testDeepThinkingAfterTwenty(); testThinkingTimerRestartsAfterTool(); testThinkingVariantSettles()
    testFireOnlyBrightWhileWarming(); testTapDuringHopClearsHop(); testTouchDuringSleepWalkKeepsAwake(); testNeedsYouJumpZoneWide()
    testTapReactionsIdle(); testTapReactionsWorkingKeepWorkMood(); testShakeTreeAppleEaten(); testKnockWakesSleeper()
    testKnockMakesVisitorPeek(); testTapEmptyPopsOutOfTree(); testHideAndSeekIgnoresStrayTouches(); testTouchesKeepClaudeAwake()
    testBallStaysInsideAndRests(); testFlickFromBall(); testDragElsewhereStillFollows(); testKickingKicksBall()
    testEachObjectActReachesItsProp(); testVisitLightsCottage(); testSleepGoesIntoCottage(); testWorkPopsOutOfEveryProp()
    testHideTimesOut(); testPreviewObjectActTeleportsAndReturns()
    testTapClearsStuckDrag()
    testWorkMapping(); testDoneByTurnLength(); testNeedsYouTapJumps(); testTapPets(); testTapElsewhereWhileWorkingTurns()
    testIdleNeverRepeats(); testSleepAfterTenMinutes(); testWorkCancelsHiding(); testHideFoundAndWrongSpot()
    testDragFollows(); testClampX(); testPreviewExpires(); testNoPopping()
}
