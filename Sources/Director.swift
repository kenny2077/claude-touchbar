import CoreGraphics

// MARK: - Director: decides what Claude does on the stage (pure logic, no drawing)

/// Everything the renderer needs for one frame.
struct Snapshot {
    var mood: Mood
    var t: Double              // seconds since `mood` began
    var x: CGFloat             // Claude's body centre in stage points (0...1004)
    var facing: CGFloat        // +1 right, -1 left
    var world = WorldState()
    var helpers: CGFloat = 0   // small Claudes helping while subagents run (0...2; the fraction fades the last one)
}

enum TapResult: Equatable { case jump, petted, attention, found, wrongSpot(Prop), prop(Prop) }

/// The work / event mood for an activity (`.idle` means: let the idle scheduler choose).
func mood(for a: Activity) -> Mood {
    switch a {
    case .idle: return .idle
    case .thinking: return .thinking
    case .needsYou: return .waiting
    case .oops: return .oops
    case .denied: return .denied
    case .compacting: return .compacting
    case .error: return .broken
    case .done: return .done   // only the waving flag, whatever the turn length
    case .working(let k):
        switch k {
        case .read: return .searching   // the book animation was removed (owner); reading files = magnifier
        case .search: return .searching
        case .web: return .surfing
        case .edit: return .typing
        case .test: return .testing
        case .install: return .installing
        case .ship: return .shipping
        case .plan: return .planning
        case .agent: return .subagent
        case .mcp: return .plugging
        case .bash, .build, .other: return .working
        }
    }
}

/// Small deterministic RNG so behaviour is reproducible in tests.
private struct SplitMix64 {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> Double { Double(next() >> 11) / Double(1 << 53) }
}

final class Director {
    static let idleWeights: [(Mood, Int)] = [
        (.roaming, 3), (.idle, 3), (.visiting, 2), (.climbing, 1), (.fishing, 2), (.warming, 2),
        (.kicking, 2), (.hiding, 1), (.stretching, 1), (.yawning, 1), (.dancing, 1), (.stargazing, 1),
        (.roasting, 2), (.juggling, 1), (.reading, 2)]   // reading: only at night
    static let walkSpeed: CGFloat = 60, dragSpeed: CGFloat = 120
    static let minX = World.minX, maxX = World.maxX
    static let sleepAfter = 600.0, petFor = 2.5, previewFor = 12.0, hideFor = 60.0, minShow = 1.0, wobbleFor = 0.5
    static let hopFor = 0.35
    static let roastFor = 8.5, juggleFor = 4.6, catchFor = 3.2
    static let thinkVariants: [Mood] = [.thinking, .pacing]
    static let variantEvery = 5.0, deepThinkingAfter = 20.0
    static let ballFriction: CGFloat = 300, maxFlick: CGFloat = 500, kickSpeed: CGFloat = 220, tapKick: CGFloat = 120

    /// The idle act currently chosen by the scheduler (nil while working).
    private(set) var act: Mood?

    /// Where an act happens and what it needs.
    private struct Plan {
        var mood: Mood
        var prop: Prop?              // container acts: Claude goes inside this object
        var stand: CGFloat?          // where Claude walks first (nil: right here)
        var facing: CGFloat?
        var duration: Double         // inside / on the spot; .infinity = until interrupted
    }
    private enum Phase: Equatable { case approach, enter, inside, exit, onSpot }

    private var rng: SplitMix64
    private var x: CGFloat, facing: CGFloat = 1
    private var shown: Mood = .idle, moodStart = 0.0
    private var lastNow: Double?
    private var activity: Activity = .idle
    private var idleSince: Double?
    private var plan: Plan?
    private var phase: Phase = .onSpot
    private var phaseStart = 0.0, actEnd = 0.0
    private var reactionStart: [Prop: Double] = [:]
    private var world = WorldState()
    private var dragTarget: CGFloat?
    private var reactUntil = -1.0, reactMood: Mood = .petted, lastReaction: Mood?, tapTimes: [Double] = []
    private var preview: (mood: Mood, until: Double, returnX: CGFloat)?
    private var flicking = false                 // the current drag started on the ball
    private var kicksLeft = 0, kickPoseUntil = 0.0
    private var knockPeekUntil = 0.0
    private var thinkSince: Double?, thinkVariant: Mood = .thinking, nextVariantAt = 0.0
    private var fromWork = false                 // the shown mood came from a work / thinking activity
    private var workExit: (prop: Prop, start: Double)?   // hopping out of an object because work arrived
    private var lastStretch: Double?             // the hook's start of the current thinking stretch
    private var appleVY: CGFloat = 0, appleSince = 0.0
    private var ambient: SplitMix64              // the cat and the bird: separate, so they never change Claude's acts
    private var catNext: Double?, catSleepUntil = 0.0, catWagStart: Double?
    private var birdNext: Double?
    private var catchAt: Double?, catchStart = 0.0
    private var helperLevel: CGFloat = 0
    /// Called when Claude lands a fish (not in menu previews): the app keeps the fish journal.
    var onCatch: ((Fish) -> Void)?

    init(width: CGFloat = 1004, seed: UInt64) {
        rng = SplitMix64(state: seed)
        ambient = SplitMix64(state: seed ^ 0xA5A5_5A5A_C3C3_3C3C)
        x = width / 2
    }

    /// The local hour drives the season (four per day) and the night.
    func clock(hour: Int) {
        world.season = season(hour: hour)
        world.night = isNight(hour: hour)
    }

    /// Plays a reaction now, from its start (a new tap restarts it even mid-reaction).
    private func perform(_ m: Mood, for length: Double, now: Double) {
        reactMood = m; reactUntil = now + length
        settlePacing(now)
        shown = m; moodStart = now
        fromWork = false
    }

    private func setMood(_ m: Mood, _ now: Double) {
        if m != shown { settlePacing(now); shown = m; moodStart = now }
    }

    /// Pacing moves Claude with a pose offset; when it ends, keep Claude where it was drawn instead of snapping back.
    /// Call before anything changes x or facing (walking turns Claude round, which would flip the offset).
    private func settlePacing(_ now: Double) {
        guard shown == .pacing else { return }
        x = clamp(x + facing * paceOffset(now - moodStart) * Self.unitPt)
        shown = .idle; moodStart = now   // settled once; the caller picks the next mood
    }
    static let unitPt: CGFloat = 30 / 110   // stage points per mascot unit (the renderer's scale)

    private static let workMoods: Set<Mood> = [.thinking, .searching, .surfing, .typing, .testing, .installing,
                                               .shipping, .planning, .subagent, .plugging, .working, .compacting,
                                               .pacing, .stargazing]

    private func clamp(_ v: CGFloat) -> CGFloat { min(Self.maxX, max(Self.minX, v)) }

    /// Moves toward `to` at `speed`; returns true once there.
    private func walk(to: CGFloat, speed: CGFloat, dt: Double) -> Bool {
        let d = to - x
        if abs(d) < 0.5 { x = to; return true }
        facing = d > 0 ? 1 : -1
        let step = speed * CGFloat(dt)
        x = abs(d) <= step ? to : x + facing * step
        return x == to
    }

    private func randomDuration(_ lo: Double = 8, _ hi: Double = 20) -> Double { lo + rng.unit() * (hi - lo) }

    /// The plan for an act (stand points from the world layout).
    private func makePlan(_ m: Mood) -> Plan {
        switch m {
        case .visiting: return Plan(mood: m, prop: .cottage, stand: World.doorX, facing: nil, duration: randomDuration(10, 20))
        case .sleeping:   // mostly in the cottage, about one nap in four in the tent
            let tent = rng.next() % 4 == 0
            return Plan(mood: m, prop: tent ? .tent : .cottage, stand: tent ? World.fixedX[.tent]! : World.doorX, facing: nil,
                        duration: .infinity)
        case .climbing: return Plan(mood: m, prop: .tree, stand: World.fixedX[.tree]!, facing: nil, duration: randomDuration())
        case .hiding:
            let spot = World.hidingPlaces[Int(rng.next() % UInt64(World.hidingPlaces.count))]
            return Plan(mood: m, prop: spot, stand: World.centre(spot, world), facing: nil, duration: Self.hideFor)
        case .fishing:  return Plan(mood: m, prop: nil, stand: World.fishX, facing: 1, duration: randomDuration())   // on the bridge
        case .warming:  return Plan(mood: m, prop: nil, stand: World.fixedX[.campfire]! - 36, facing: 1, duration: randomDuration())
        case .eating:   return Plan(mood: m, prop: nil, stand: world.apple.map { clamp($0.x - 12) }, facing: 1, duration: 3)
        case .roasting: return Plan(mood: m, prop: nil, stand: World.fixedX[.campfire]! - 36, facing: 1, duration: Self.roastFor)
        case .juggling: return Plan(mood: m, prop: nil, stand: clamp(world.ballX - 12), facing: 1, duration: Self.juggleFor)
        case .reading:  return Plan(mood: m, prop: .tent, stand: World.fixedX[.tent]!, facing: nil, duration: randomDuration(20, 40))
        case .kicking:  return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: .infinity)
        case .roaming:  return Plan(mood: m, prop: nil, stand: clamp(Self.minX + CGFloat(rng.unit()) * (Self.maxX - Self.minX)),
                                    facing: nil, duration: 0)
        default:        return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: randomDuration())
        }
    }

    private func start(_ p: Plan, _ now: Double) {
        popOut()   // nothing from the previous act (bright fire, hop, open door...) carries over
        plan = p; act = p.mood
        phase = p.stand == nil ? .onSpot : .approach
        phaseStart = now
        if phase == .onSpot { beginOnSpot(p, now) }
        if p.mood == .kicking { kicksLeft = 2 + Int(rng.next() % 2) }
    }

    /// `leaving`: the object Claude just came out of; it does not walk straight back into it.
    private func pickIdleAct(_ now: Double, leaving: Prop? = nil) {
        if let since = idleSince, now - since >= Self.sleepAfter { return start(makePlan(.sleeping), now) }
        let backIn: [Prop: Mood] = [.cottage: .visiting, .tree: .climbing]
        let options = Self.idleWeights.filter { $0.0 != act && $0.0 != leaving.flatMap { backIn[$0] } && (world.night || $0.0 != .reading) }
        var r = rng.unit() * Double(options.reduce(0) { $0 + $1.1 })
        var choice = options[0].0
        for (m, w) in options { r -= Double(w); if r < 0 { choice = m; break } }
        start(makePlan(choice), now)
    }

    /// Arrived for an on-the-spot act: its timer starts, and what it holds comes out.
    private func beginOnSpot(_ p: Plan, _ now: Double) {
        actEnd = now + p.duration
        switch p.mood {
        case .eating: world.apple = nil                           // picked up: the apple is in Claude's hand now
        case .juggling: world.ballHeld = true; world.ballV = 0
        case .roasting: world.marshmallowBurns = rng.next() % 5 == 0   // about one roast in five catches fire
        case .fishing:                                            // about every other fishing trip lands something
            catchAt = rng.next() % 2 == 0 && p.duration > 7 ? now + 2 + rng.unit() * (p.duration - 6) : nil
        default: break
        }
    }

    /// Leaves whatever object Claude is in, right where it is, and clears the world flags.
    private func popOut() {
        world.inside = nil; world.hop = nil; world.peek = false; world.lit = false; world.asleep = false
        world.doorOpen = false; world.fireBright = false; world.reading = false
        world.fish = nil; catchAt = nil
        if world.ballHeld {                                       // keepy-uppy ends: the ball drops in front
            world.ballHeld = false
            world.ballX = clamp(x + facing * 14); world.ballV = facing * 40
        }
    }

    private func stopIdle() {
        popOut()
        act = nil; plan = nil; phase = .onSpot; dragTarget = nil; idleSince = nil
    }

    /// `thinkingSince` is the hook's start time of the current thinking stretch (any clock): when it changes, a tool
    /// call happened in between, even if the 0.4 s poll never saw it.
    func update(_ a: Activity, now: Double, thinkingSince: Double? = nil, agents: Int = 0) -> Snapshot {
        let dt = min(0.1, max(0, now - (lastNow ?? now)))
        lastNow = now
        activity = a
        if a != .thinking { thinkSince = nil; lastStretch = nil }
        else if let st = thinkingSince, st != lastStretch {
            if lastStretch != nil { thinkSince = nil }
            lastStretch = st
        }
        reactionStart = reactionStart.filter { now - $0.value < 2 }
        stepBall(dt)
        stepApple(now: now, dt: dt)
        stepCat(now: now, dt: dt)
        stepBird(now: now, dt: dt)
        // Helpers: one small Claude per running subagent (at most two), only while there is work; they fade in / out.
        let wantHelpers: CGFloat = a == .idle ? 0 : CGFloat(min(2, a == .working(.agent) ? max(1, agents) : agents))
        helperLevel += max(-CGFloat(dt) * 3, min(CGFloat(dt) * 3, wantHelpers - helperLevel))

        if let p = preview, now < p.until {
            if plan?.prop != nil { updateInside(now: now, dt: dt) }
            if p.mood == .fishing { stepCatch(now) }
            if p.mood == .kicking { _ = updateKick(now: now, dt: dt) } else { setMood(p.mood, now) }
        } else {
            if let p = preview {   // a preview just ended: back to where Claude was
                preview = nil
                stopIdle(); x = p.returnX
            }
            // Every work / thinking animation stays at least `minShow` (1 s), whatever comes next, except "needs you".
            let urgent: Bool = { if case .needsYou = a { return true }; return false }()
            let holding = fromWork && now - moodStart < Self.minShow && !urgent
            let want = a == .thinking ? thinkingMood(now) : mood(for: a)   // keeps the thinking clock running while held
            if now < reactUntil {
                fromWork = false
                setMood(reactMood, now)
            } else if holding {
                // keep the current work animation a little longer
            } else if a != .idle && hopOutForWork(now) {
                // still hopping out of the object; the work animation starts when Claude is outside
            } else if a != .idle {
                stopIdle()
                setMood(want, now)
                fromWork = true
            } else {
                fromWork = false
                updateIdle(now: now, dt: dt)
            }
        }
        world.reactions = reactionStart.mapValues { now - $0 }
        return Snapshot(mood: shown, t: now - moodStart, x: x, facing: facing, world: world, helpers: helperLevel)
    }

    /// A fish on the line: out of the water, held up for a look, then let go (`catchFor` seconds).
    private func stepCatch(_ now: Double) {
        if let at = catchAt, now >= at {
            catchAt = nil; catchStart = now
            let f = Fish.pick(Int(rng.next() % 100))
            world.fish = f
            if preview == nil { onCatch?(f) }
        }
        if world.fish != nil {
            world.fishT = now - catchStart
            if world.fishT >= Self.catchFor { world.fish = nil }
        }
    }

    /// The cat: comes now and then (first after 5-15 min, then every 10-20 min), sleeps by the fire 2-4 min, leaves.
    private func stepCat(now: Double, dt: Double) {
        if catNext == nil { catNext = now + 300 + ambient.unit() * 600 }
        guard var cat = world.cat else {
            if now >= catNext! { world.cat = Cat(x: World.maxX + 30, phase: .walkIn) }
            return
        }
        switch cat.phase {
        case .walkIn:
            cat.x -= 14 * CGFloat(dt)
            if cat.x <= World.catX { cat.x = World.catX; cat.phase = .sleep; catSleepUntil = now + 120 + ambient.unit() * 120 }
        case .sleep:
            if now >= catSleepUntil { cat.phase = .walkOut }
        case .walkOut:
            cat.x += 14 * CGFloat(dt)
            if cat.x > World.maxX + 30 { world.cat = nil; catNext = now + 600 + ambient.unit() * 600; return }
        }
        cat.wag = catWagStart.map { now - $0 }
        world.cat = cat
    }

    /// The bird: lands on the tree every 3-7 min, stays up to 2 min, flies off when Claude comes near the tree.
    private func stepBird(now: Double, dt: Double) {
        if birdNext == nil { birdNext = now + 180 + ambient.unit() * 240 }
        guard var b = world.bird else {
            if now >= birdNext! && abs(x - World.fixedX[.tree]!) > 60 { world.bird = Bird(phase: .flyIn, k: 0) }
            return
        }
        let near = abs(x - World.fixedX[.tree]!) < 50 || world.inside == .tree || (reactionStart[.tree].map { now - $0 < 0.5 } ?? false)
        switch b.phase {
        case .flyIn:
            b.k += dt / 1.5
            if b.k >= 1 { b = Bird(phase: .perched, k: 0) }
        case .perched:
            b.k += dt
            if near || b.k > 120 { b = Bird(phase: .flyAway, k: 0) }
        case .flyAway:
            b.k += dt / 1.2
            if b.k >= 1 { world.bird = nil; birdNext = now + 180 + ambient.unit() * 240; return }
        }
        world.bird = b
    }

    private func updateIdle(now: Double, dt: Double) {
        settlePacing(now)
        if idleSince == nil { idleSince = now; act = nil; plan = nil }
        if let d = dragTarget {
            setMood(walk(to: d, speed: Self.dragSpeed, dt: dt) ? .idle : .roaming, now)
            return
        }
        if plan == nil { pickIdleAct(now) }
        guard let p = plan else { return }
        switch phase {
        case .approach:
            if walk(to: p.stand!, speed: Self.walkSpeed, dt: dt) {
                if let f = p.facing { facing = f }
                if p.mood == .roaming { plan = nil; pickIdleAct(now); return updateIdle(now: now, dt: 0) }
                phaseStart = now
                if p.prop != nil { phase = .enter } else { phase = .onSpot; beginOnSpot(p, now) }
            } else {
                setMood(.roaming, now)
                return
            }
        case .onSpot:
            if p.mood == .fishing { stepCatch(now) }
            if p.mood == .kicking {
                if updateKick(now: now, dt: dt) { plan = nil; pickIdleAct(now) }
                return
            }
            if now >= actEnd { plan = nil; pickIdleAct(now); return updateIdle(now: now, dt: 0) }
        case .enter, .inside, .exit:
            break
        }
        if p.prop != nil { updateInside(now: now, dt: dt) } else { world.fireBright = p.mood == .warming || p.mood == .roasting }
        if plan != nil { setMood(p.mood, now) }
    }

    /// The enter -> inside -> exit cycle of container acts (also drives previews of them).
    private func updateInside(now: Double, dt: Double) {
        guard let p = plan, let prop = p.prop else { return }
        let k = (now - phaseStart) / Self.hopFor
        switch phase {
        case .enter:
            if prop == .cottage { world.doorOpen = true }
            if k >= 1 {
                phase = .inside; phaseStart = now; actEnd = now + p.duration
                world.hop = nil; world.inside = prop; world.doorOpen = false
                world.lit = p.mood == .visiting; world.asleep = p.mood == .sleeping; world.reading = p.mood == .reading
            } else {
                world.hop = Hop(prop: prop, k: k, entering: true)
            }
        case .inside:
            let inside = now - phaseStart
            world.lit = p.mood == .visiting
            world.asleep = p.mood == .sleeping
            world.reading = p.mood == .reading
            world.peek = (p.mood != .sleeping && inside.truncatingRemainder(dividingBy: 4) > 3) || now < knockPeekUntil
            if now >= actEnd && preview == nil {
                phase = .exit; phaseStart = now
                world.inside = nil; world.peek = false; world.lit = false; world.reading = false
                if prop == .cottage { world.doorOpen = true }
            }
        case .exit:
            if k >= 1 {
                world.hop = nil; world.doorOpen = false
                plan = nil; pickIdleAct(now, leaving: prop)
            } else {
                world.hop = Hop(prop: prop, k: k, entering: false)
            }
        default:
            break
        }
    }

    /// Work arrived while Claude is in an object: play the hop out first instead of popping out. True while hopping.
    private func hopOutForWork(_ now: Double) -> Bool {
        if workExit == nil, let prop = world.inside ?? (world.hop?.entering == true ? world.hop?.prop : nil) {
            popOut(); act = nil; plan = nil; phase = .onSpot; dragTarget = nil; idleSince = nil
            workExit = (prop, now)
        }
        guard let e = workExit else { return false }
        let k = (now - e.start) / Self.hopFor
        if k < 1 {
            world.hop = Hop(prop: e.prop, k: k, entering: false)
            world.doorOpen = e.prop == .cottage
            return true
        }
        workExit = nil; world.hop = nil; world.doorOpen = false
        return false
    }

    /// Thinking: a random variant every 5 s (never the same twice running), deep thinking from 20 s on.
    private func thinkingMood(_ now: Double) -> Mood {
        let pick = { (avoid: Mood?) -> Mood in
            let options = Self.thinkVariants.filter { $0 != avoid }
            return options[Int(self.rng.next() % UInt64(options.count))]
        }
        guard let since = thinkSince else {
            thinkSince = now; thinkVariant = pick(nil); nextVariantAt = now + Self.variantEvery
            return thinkVariant
        }
        if now - since >= Self.deepThinkingAfter { return .stargazing }
        if now >= nextVariantAt { thinkVariant = pick(thinkVariant); nextVariantAt += Self.variantEvery }
        return thinkVariant
    }

    /// Rolling ball: friction, bounces off the stage edges, spin for the renderer.
    private func stepBall(_ dt: Double) {
        guard world.ballV != 0, !world.ballHeld else { return }
        let d = world.ballV * CGFloat(dt)
        world.ballX += d; world.ballSpin += d
        if world.ballX < Self.minX { world.ballX = Self.minX; world.ballV = -world.ballV * 0.7 }
        if world.ballX > Self.maxX { world.ballX = Self.maxX; world.ballV = -world.ballV * 0.7 }
        let slow = Self.ballFriction * CGFloat(dt)
        world.ballV = abs(world.ballV) <= max(slow, 5) ? 0 : world.ballV - (world.ballV > 0 ? slow : -slow)
    }

    /// Ball play: walk behind the ball, kick it toward the wider side, chase, repeat. True when finished.
    private func updateKick(now: Double, dt: Double) -> Bool {
        let speed = Self.walkSpeed * 1.5
        if world.ballV != 0 {   // chase
            _ = walk(to: clamp(world.ballX - (world.ballV > 0 ? 1 : -1) * 16), speed: speed, dt: dt)
            setMood(now < kickPoseUntil ? .kicking : .roaming, now)
            return false
        }
        if kicksLeft <= 0 && preview == nil { return true }
        let dir: CGFloat = world.ballX < (Self.minX + Self.maxX) / 2 ? 1 : -1
        if walk(to: clamp(world.ballX - dir * 16), speed: speed, dt: dt) {
            facing = dir
            world.ballV = dir * Self.kickSpeed
            kicksLeft -= 1
            kickPoseUntil = now + 0.4
            setMood(.kicking, now)
        } else {
            setMood(.roaming, now)
        }
        return false
    }

    /// Falling apple: gravity, then it waits on the ground; idle Claude walks over and eats it.
    private func stepApple(now: Double, dt: Double) {
        guard var a = world.apple else { return }
        if a.y > 0 {
            appleVY -= 300 * CGFloat(dt)
            a.y = max(0, a.y + appleVY * CGFloat(dt))
            world.apple = a
            if a.y == 0 && activity == .idle && preview == nil {   // landed: go eat it
                popOut(); start(makePlan(.eating), now)
            }
        } else if now - appleSince > 20 && act != .eating {
            world.apple = nil                                       // nobody ate it
        }
    }

    /// A thrown or tapped ball calls idle Claude over to play at once (as the falling apple does), unless it is
    /// tucked inside something, playing already, or eating.
    private func chaseBall(_ now: Double) {
        guard activity == .idle, preview == nil, world.inside == nil, world.hop == nil,
              act != .kicking, act != .eating, shown != .hiding else { return }
        dragTarget = nil   // a new touch sequence: any earlier drag is over
        start(makePlan(.kicking), now)
    }

    /// Leaves the current container through its exit hop (the act then ends and a new one is picked).
    private func leave(_ now: Double) {
        guard let p = plan, let prop = p.prop, phase == .inside else { return }
        phase = .exit; phaseStart = now
        world.inside = nil; world.peek = false; world.lit = false; world.asleep = false; world.reading = false
        if prop == .cottage { world.doorOpen = true }
    }

    /// The object's own reaction to a tap (never changes the work mood).
    private func react(_ p: Prop, tapX: CGFloat, now: Double) {
        switch p {
        case .ball: if !world.ballHeld { world.ballV = (tapX < world.ballX ? 1 : -1) * Self.tapKick; chaseBall(now) }
        case .tree:
            reactionStart[.tree] = now
            if world.apple == nil && world.season != .winter {
                world.apple = CGPoint(x: World.fixedX[.tree]! + 15, y: 22); appleVY = 0; appleSince = now
            }
        default: reactionStart[p] = now
        }
    }

    /// Any touch is activity: it restarts the sleep timer and calls off a walk to bed already under way.
    private func touched(_ now: Double) {
        guard activity == .idle else { return }
        idleSince = now
        if act == .sleeping && phase == .approach { plan = nil }
    }

    func tap(x tx: CGFloat, now: Double) -> TapResult {
        dragTarget = nil   // a tap can end a touch sequence whose drag never got its dragEnded
        touched(now)
        settlePacing(now)
        let hit = World.prop(at: tx, ballX: world.ballX)

        // Hide-and-seek: only the hiding places count; other objects still react; the empty bar is ignored.
        if shown == .hiding, let spot = world.inside {
            guard let p = hit else { return .attention }
            if p == spot {
                popOut(); plan = nil; act = nil
                perform(.petted, for: Self.petFor, now: now)
                return .found
            }
            if World.hidingPlaces.contains(p) { reactionStart[p] = now; return .wrongSpot(p) }
            react(p, tapX: tx, now: now)
            return .prop(p)
        }

        // The sleeping cat wags its tail.
        if let cat = world.cat, cat.phase == .sleep, abs(tx - cat.x) <= 10 { catWagStart = now; return .attention }

        // Tapping the fire while Claude warms up: out comes a marshmallow.
        if hit == .campfire, act == .warming, world.inside == nil, preview == nil {
            react(.campfire, tapX: tx, now: now)
            start(makePlan(.roasting), now)
            return .prop(.campfire)
        }

        // Claude is inside an object.
        if let inside = world.inside {
            if hit == inside {
                if inside == .cottage || world.asleep {   // knock; a sleeper (cottage or tent) hops out
                    reactionStart[inside] = now
                    if world.asleep { leave(now) } else { knockPeekUntil = now + 1.5 }
                    return .prop(inside)
                }
                react(inside, tapX: tx, now: now)
                popOut(); plan = nil; act = nil
                perform(.petted, for: Self.petFor, now: now)
                return .prop(inside)
            }
            if let p = hit { react(p, tapX: tx, now: now); return .prop(p) }
            popOut()   // the empty bar: come out and walk there
            start(Plan(mood: .roaming, prop: nil, stand: clamp(tx), facing: nil, duration: 0), now)
            return .attention
        }

        // Claude itself (visible): jump to the session that needs you, or a pet.
        if case .needsYou = activity, abs(tx - x) <= 30 { return .jump }   // the key tap: generous zone
        if abs(tx - x) <= 16 {
            if activity == .idle { popOut(); plan = nil; act = nil }
            tapTimes = tapTimes.filter { now - $0 < 1.2 } + [now]
            var pick = tapReactions.filter { $0.mood != lastReaction }
            pick = [pick[Int(rng.next() % UInt64(pick.count))]]
            if tapTimes.count >= 4 { tapTimes = []; pick = tapReactions.filter { $0.mood == .spin } }   // the CLI's easter egg
            lastReaction = pick[0].mood
            perform(pick[0].mood, for: pick[0].length, now: now)
            return .petted
        }
        if let p = hit { react(p, tapX: tx, now: now); return .prop(p) }
        if activity == .idle {
            start(Plan(mood: .roaming, prop: nil, stand: clamp(tx), facing: nil, duration: 0), now)
        } else {
            facing = tx > x ? 1 : -1
        }
        return .attention
    }

    /// A drag crossed the movement threshold; `startX` is where the finger first touched.
    func dragBegan(at startX: CGFloat, now: Double) {
        touched(now)
        flicking = World.prop(at: startX, ballX: world.ballX) == .ball
    }

    func drag(x dx: CGFloat, now: Double) {
        guard activity == .idle, !flicking, !(shown == .hiding && world.inside != nil) else { return }
        popOut(); plan = nil
        dragTarget = clamp(dx)
        idleSince = now
    }

    func dragEnded(now: Double, velocity: CGFloat = 0) {
        if flicking {
            flicking = false
            if world.ballHeld { return }
            world.ballV = max(-Self.maxFlick, min(Self.maxFlick, velocity))
            chaseBall(now)
            return
        }
        if shown == .hiding && world.inside != nil { return }   // hide-and-seek ignores drags
        dragTarget = nil
        act = nil
    }

    func preview(_ m: Mood, now: Double) {
        let returnX = preview?.returnX ?? x
        popOut()
        let p = makePlan(m)
        if let stand = p.stand, m != .roaming { x = stand }
        if let f = p.facing { facing = f }
        plan = p; act = m
        if p.prop != nil { phase = .enter; phaseStart = now - Self.hopFor; updateInside(now: now, dt: 0) }
        else {
            phase = .onSpot; beginOnSpot(p, now); actEnd = now + Self.previewFor
            if m == .fishing { catchAt = now + 3 }   // a preview always shows a catch
            world.fireBright = m == .warming || m == .roasting
        }
        preview = (m, now + Self.previewFor, returnX)
        setMood(m, now)
    }
}
