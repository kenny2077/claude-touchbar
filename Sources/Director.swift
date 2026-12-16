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
    var helpersWaving = false  // the last ones high-five and wave goodbye before they fade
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
        (.roasting, 2), (.juggling, 1), (.reading, 2),   // reading: only at night
        (.leafPile, 2), (.snowball, 2), (.firecracker, 3), (.watching, 8),   // by season / holiday
        (.listening, 3), (.roverRide, 2), (.moonJump, 2),    // the moon
        (.sampling, 3),
        (.scanning, 3), (.feeding, 3),                       // under the sea
        (.captain, 3), (.digging, 3),                        // the pirate island
        (.eggCheck, 3),                                      // the dino jungle
        (.meditate, 3),                                      // the dino jungle, the desert
        (.sandSlide, 3), (.activating, 3),                   // the desert
        (.loadingOre, 3), (.repairing, 2), (.armControl, 2), // the factory floor
        (.teaTime, 3),                                       // the tea village
        (.mining, 3), (.building, 2), (.smelting, 2),        // the block world
        (.sneaking, 2), (.swordPull, 3), (.gazing, 3),       // the dungeon
        (.noodles, 3), (.vending, 2), (.arcade, 2),          // the neon city
        (.skiing, 3), (.gondola, 2),                         // the alpine summit
        (.looting, 3), (.tinkering, 2), (.radio, 2), (.armory, 2), (.offering, 2),   // the extraction zone
        (.incense, 2), (.staffPractice, 3), (.cloudRide, 2),   // mythic mountain (and the meditation above)
        (.chuteDrop, 2), (.cellDeposit, 2), (.forging, 3), (.flaskFill, 2), (.doorKick, 2), (.scrollRead, 2), (.cursedChest, 6),
        (.guitar, 3), (.workbench, 3), (.medkit, 2), (.palletCross, 2), (.bottleThrow, 2), (.jokeBook, 2)]   // reclaimed city   // cursed island (the chest only while it is there)
    static let walkSpeed: CGFloat = 60, dragSpeed: CGFloat = 120
    static let minX = World.minX
    static var maxX: CGFloat { World.maxX }
    static let sleepAfter = 600.0, petFor = 2.5, previewFor = 12.0, hideFor = 60.0, minShow = 1.0, wobbleFor = 0.5
    static let hopFor = 0.35
    static let roastFor = 8.5, juggleFor = 4.6, catchFor = 3.2, leafFor = 6.0, bootFor = 1.6, firecrackerFor = 5.0
    static let wishFor = 2.4, reachFor = 1.0, moonJumpFor = 3.2, vendFor = 5.5, mineFor = mineBreak + 1.8
    static let slideSpeed: CGFloat = 46, slideCrouch = 0.7, runeFor = 4.6, runeAwakeFor = 8.2
    static let incenseFor = 7.0, staffFor = 8.2
    static let lootFor = 5.2, lootRareFor = 7.2, radioFor = 7.0, armoryFor = 6.5, offerFor = 6.0, offerRareFor = 7.6
    static let climbFor = 3.2, auroraOdds: UInt64 = 20
    static let feedFor = 6.2, feedTurtleFor = 8.6
    static let buildFor = 3.8, smeltFor = 6.0
    static let eggFor = 6.0, eggHatchFor = 7.4, hatchedFor = 3 * 3600.0
    static let teaFor = 9.2, digFor = digFill + 1.0, digGoldFor = digFillGold + 1.0
    static let loadFor = 3.0, oreDrop = 1.8, repairFor = 5.2, repairFixed = 3.6, armFor = 5.4, botFollowFor = 45.0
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
    private var helperLevel: CGFloat = 0, helpersLeaving: Double?
    private var hatchedUntil = 0.0
    private var catFollowUntil = 0.0, catChaseUntil = 0.0, snackGiven = false, catWillFollow = false
    private var surpriseNext: [Surprise.Kind: Double] = [:], ufoReturnAt: Double?, surpriseSeen = false
    private var keepBoot = false
    private var rideTarget: CGFloat?, rideBack = false
    private var rocketNext: Double?, dropNext: Double?, chestNext: Double?, skullNext: Double?, giraffeNext: Double?, carouselNext: Double?
    private var cloudLeg = 0, cloudMark = 0.0
    /// Called when Claude lands a fish (not in menu previews): the app keeps the fish journal.
    var onCatch: ((Fish) -> Void)?
    /// Called when Claude finishes a marshmallow, and when the boot flower pot is put by the door (the app keeps both).
    var onMarshmallow: (() -> Void)?
    var onBootPot: (() -> Void)?
    /// Test seam: the 0..<100 roll that picks the fish (nil = random).
    var fishRoll: (() -> Int)?

    /// Today's special day and the spring nest stage (from the app's calendar), and whether the boot pot exists.
    func calendar(holiday: Holiday?, nest: Int?) { world.holiday = holiday; world.nest = nest }
    var bootPot: Bool {
        get { world.bootPot }
        set { world.bootPot = newValue }
    }

    init(width: CGFloat = 1004, seed: UInt64) {
        rng = SplitMix64(state: seed)
        ambient = SplitMix64(state: seed ^ 0xA5A5_5A5A_C3C3_3C3C)
        x = width / 2
    }

    /// The local hour drives the season (four per day) and the night.
    /// A season picked in the menu; nil = the seasons turn through the day.
    var fixedSeason: Season? { didSet { clock(hour: lastHour) } }
    func clock(hour: Int) {
        if hour < lastHour { world.towerBlocks = 0 }              // a new day: the little tower starts again
        lastHour = hour
        world.season = world.theme.hasSeasons ? (fixedSeason ?? season(hour: hour)) : .summer
        world.night = isNight(hour: hour)
    }
    private var lastHour = 12

    /// The world Claude lives in this week (see WorldTheme).
    var theme: WorldTheme {
        get { world.theme }
        set {
            guard newValue != world.theme else { return }
            world.theme = newValue; World.layout = newValue; clock(hour: lastHour)
            if !newValue.hasSeasons { world.snowball = nil }
            popOut(); plan = nil; act = nil; phase = .onSpot; world.cat = nil; world.bird = nil; world.surprise = nil
            world.ballTaken = false; ufoReturnAt = nil
        }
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
            let tent = World.has(.tent) && rng.next() % 4 == 0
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
        case .leafPile: return Plan(mood: m, prop: nil, stand: 420 + CGFloat(rng.unit()) * 140, facing: 1, duration: Self.leafFor)
        case .snowball: return Plan(mood: m, prop: nil, stand: 400 + CGFloat(rng.unit()) * 80, facing: 1, duration: .infinity)
        case .placeBoot: return Plan(mood: m, prop: nil, stand: World.potX - 14, facing: 1, duration: Self.bootFor)
        case .firecracker: return Plan(mood: m, prop: nil, stand: 420, facing: 1, duration: Self.firecrackerFor)
        case .watching: return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: randomDuration(15, 30))
        case .listening: return Plan(mood: m, prop: nil, stand: World.fixedX[.dish]! - 34, facing: 1, duration: randomDuration(10, 16))
        case .incense: return Plan(mood: m, prop: nil, stand: Mythic.shrineX - 35, facing: 1, duration: Self.incenseFor)
        case .staffPractice: return Plan(mood: m, prop: nil, stand: Mythic.trainX, facing: 1, duration: Self.staffFor)
        case .cloudRide: return Plan(mood: m, prop: nil, stand: Mythic.bridgeX, facing: -1, duration: .infinity)
        case .guitar: return Plan(mood: m, prop: nil, stand: World.doorX, facing: 1, duration: randomDuration(10, 18))
        case .workbench: return Plan(mood: m, prop: nil, stand: Reclaimed.workX - 26, facing: 1, duration: Reclaimed.workFor)
        case .medkit: return Plan(mood: m, prop: nil, stand: Reclaimed.logX - 6, facing: 1, duration: Reclaimed.medFor)
        case .palletCross: return Plan(mood: m, prop: nil, stand: world.palletRight ? Reclaimed.restR + 14 : Reclaimed.restL - 14, facing: world.palletRight ? -1 : 1, duration: .infinity)
        case .bottleThrow: return Plan(mood: m, prop: nil, stand: Reclaimed.fireX + 26, facing: 1, duration: Reclaimed.throwFor)
        case .jokeBook: return Plan(mood: m, prop: nil, stand: Reclaimed.logX + 4, facing: 1, duration: randomDuration(9, 14))
        case .giraffePet: return Plan(mood: m, prop: nil, stand: Reclaimed.petX, facing: 1, duration: .infinity)
        case .chuteDrop: return Plan(mood: m, prop: nil, stand: World.fixedX[.tree]!, facing: 1, duration: Cursed.chuteFor)
        case .cellDeposit: return Plan(mood: m, prop: nil, stand: Cursed.tankX - 22, facing: 1, duration: Cursed.depositFor)
        case .forging: return Plan(mood: m, prop: nil, stand: Cursed.anvilX - 24, facing: 1, duration: Cursed.forgeFor)
        case .doorKick: return Plan(mood: m, prop: nil, stand: Cursed.doorX - 18, facing: 1, duration: .infinity)
        case .scrollRead: return Plan(mood: m, prop: nil, stand: Cursed.pedestalX - 20, facing: 1, duration: Cursed.scrollFor)
        case .spooked: return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: Cursed.spookFor)
        case .flaskFill: return Plan(mood: m, prop: nil, stand: Cursed.fountainX - 20, facing: 1, duration: Cursed.flaskFor)
        case .cursedChest: return Plan(mood: m, prop: nil, stand: Cursed.chestX - 24, facing: 1, duration: Cursed.chestFor)
        case .radio: return Plan(mood: m, prop: nil, stand: Zone.radioX - 31, facing: 1, duration: Self.radioFor)
        case .armory: return Plan(mood: m, prop: nil, stand: Zone.armoryX - 44, facing: 1, duration: Self.armoryFor)
        case .airdrop: return Plan(mood: m, prop: nil, stand: Zone.dropX - 18, facing: 1, duration: Self.lootRareFor)
        case .looting: return Plan(mood: m, prop: nil, stand: Zone.crateX - 22, facing: 1, duration: Self.lootFor)
        case .tinkering: return Plan(mood: m, prop: nil, stand: Zone.benchX - 12, facing: 1, duration: randomDuration(8, 12))
        case .offering: return Plan(mood: m, prop: nil, stand: Zone.circleX - 20, facing: 1, duration: Self.offerFor)
        case .roverRide, .gondola: return Plan(mood: m, prop: .garage, stand: World.fixedX[.garage]!, facing: nil, duration: .infinity)
        case .moonJump: return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: Self.moonJumpFor)
        case .scanning: return Plan(mood: m, prop: nil, stand: World.fixedX[.scanner]! - 28, facing: 1, duration: randomDuration(6, 9))
        case .captain: return Plan(mood: m, prop: nil, stand: World.fixedX[.ship]! - 14, facing: 1, duration: randomDuration(15, 25))
        case .sneaking: return Plan(mood: m, prop: nil, stand: World.fixedX[.dragon]! - 90, facing: 1, duration: 4.8)
        case .swordPull: return Plan(mood: m, prop: nil, stand: World.fixedX[.sword]! - 22, facing: 1, duration: 5.6)
        case .gazing: return Plan(mood: m, prop: nil, stand: World.fixedX[.orb]! - 20, facing: 1, duration: 5.2)
        case .mining: return Plan(mood: m, prop: nil, stand: World.diamondX - 21, facing: 1, duration: Self.mineFor)
        case .meditate:                                      // before the jungle temple; on the desert dais
            return Plan(mood: m, prop: nil, stand: world.theme == .mythic ? Mythic.buddhaX - 40 : World.fixedX[.temple].map { $0 - 38 } ?? World.fixedX[.dais]!, facing: 1,
                        duration: randomDuration(10, 16))
        case .sandSlide, .skiing: return Plan(mood: m, prop: nil, stand: World.fixedX[.dune]! + World.duneCrest, facing: 1, duration: .infinity)
        case .activating: return Plan(mood: m, prop: nil, stand: World.fixedX[.steles]! - 50, facing: 1, duration: Self.runeFor)
        case .loadingOre: return Plan(mood: m, prop: nil, stand: Line.placeX - 16, facing: 1, duration: Self.loadFor)
        case .building: return Plan(mood: m, prop: nil, stand: Blockworld.towerX - 18, facing: 1, duration: Self.buildFor)
        case .smelting: return Plan(mood: m, prop: nil, stand: Blockworld.furnaceX - 20, facing: 1, duration: Self.smeltFor)
        case .eggCheck: return Plan(mood: m, prop: nil, stand: Jungle.vatX - 20, facing: 1, duration: Self.eggFor)
        case .feeding: return Plan(mood: m, prop: nil, stand: Ocean.feedX - 20, facing: 1, duration: Self.feedFor)
        case .sampling: return Plan(mood: m, prop: nil, stand: Moon.sampleX - 18, facing: 1, duration: Self.digFor)
        case .digging: return Plan(mood: m, prop: nil, stand: Pirate.digX - 18, facing: 1, duration: Self.digFor)
        case .teaTime: return Plan(mood: m, prop: nil, stand: World.fixedX[.campfire]! - 30, facing: 1, duration: Self.teaFor)
        case .repairing: return Plan(mood: m, prop: nil, stand: World.fixedX[.assembler]! - 44, facing: 1, duration: Self.repairFor)
        case .armControl: return Plan(mood: m, prop: nil, stand: Line.consoleX - 16, facing: 1, duration: Self.armFor)
        case .noodles: return Plan(mood: m, prop: nil, stand: World.fixedX[.cottage]! + 40, facing: -1, duration: randomDuration(8, 12))
        case .vending: return Plan(mood: m, prop: nil, stand: World.fixedX[.vending]! - 18, facing: 1, duration: Self.vendFor)
        case .arcade: return Plan(mood: m, prop: nil, stand: World.fixedX[.arcade]! - 20, facing: 1, duration: randomDuration(10, 16))
        case .dancing where world.holiday == .fridayNight:   // Friday evening: a long dance by the fire
            return Plan(mood: m, prop: nil, stand: World.fixedX[.campfire]! - 44, facing: 1, duration: randomDuration(20, 40))
        case .kicking:  return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: .infinity)
        case .roaming:  return Plan(mood: m, prop: nil, stand: clamp(Self.minX + CGFloat(rng.unit()) * (Self.maxX - Self.minX)),
                                    facing: nil, duration: 0)
        default:        return Plan(mood: m, prop: nil, stand: nil, facing: nil, duration: randomDuration())
        }
    }

    private func start(_ p: Plan, _ now: Double) {
        popOut()   // nothing from the previous act (bright fire, hop, open door...) carries over
        plan = p; act = p.mood
        if p.mood == .repairing { world.jammed = true }           // the assembler sticks; Claude goes to fix it
        phase = p.stand == nil ? .onSpot : .approach
        phaseStart = now
        if phase == .onSpot { beginOnSpot(p, now) }
        if p.mood == .kicking { kicksLeft = 2 + Int(rng.next() % 2) }
    }

    /// `leaving`: the object Claude just came out of; it does not walk straight back into it.
    private func pickIdleAct(_ now: Double, leaving: Prop? = nil) {
        if let since = idleSince, now - since >= Self.sleepAfter { return start(makePlan(.sleeping), now) }
        if world.theme == .zone, let d = world.dropT, d >= Zone.dropFall, !world.dropLooted { return start(makePlan(.airdrop), now) }   // a crate came down: go and open it
        let backIn: [Prop: Mood] = [.cottage: .visiting, .tree: .climbing]
        let options = Self.idleWeights
            .filter { $0.0 != act && $0.0 != leaving.flatMap { backIn[$0] } && allowed($0.0) }
            .map { ($0.0, $0.1 * ($0.0 == .dancing && world.holiday == .fridayNight ? 6 : 1)) }
        var r = rng.unit() * Double(options.reduce(0) { $0 + $1.1 })
        var choice = options[0].0
        for (m, w) in options { r -= Double(w); if r < 0 { choice = m; break } }
        start(makePlan(choice), now)
    }

    /// Acts that only happen at some times: reading at night, leaves in autumn, snowballs in winter, firecrackers
    /// in the first days of the Spring Festival, fireworks watching at New Year; no ball games while the ball is away.
    private func allowed(_ m: Mood) -> Bool {
        guard available(m) else { return false }
        switch m {
        case .reading: return world.night
        case .leafPile: return world.theme.hasSeasons && world.season == .autumn
        case .snowball: return world.theme.hasSeasons && world.season == .winter
        case .firecracker: return world.holiday == .springFestival(firecrackers: true)
        case .watching: return world.holiday == .newYear
        case .kicking, .juggling: return !world.ballTaken
        default: return true
        }
    }

    /// Whether this world has what the act needs (no fishing without water, no football without a ball...).
    func available(_ m: Mood) -> Bool {
        switch m {
        case .visiting: return World.has(.cottage)
        case .climbing: return World.has(.tree)
        case .eating: return World.has(.tree) && World.hasFruit
        case .fishing: return (World.has(.river) && world.theme != .desert) || World.has(.ship)   // the desert gully is dry
        case .warming: return World.has(.campfire)
        case .roasting: return World.has(.campfire) && World.hasFire
        case .kicking, .juggling: return World.hasBall
        case .reading: return World.has(.tent)
        case .dancing: return world.holiday != .fridayNight || World.has(.campfire)
        case .placeBoot: return World.has(.river)
        case .listening: return World.has(.dish)
        case .roverRide: return world.theme == .moon
        case .gondola, .skiing: return world.theme == .alpine
        case .looting, .tinkering, .radio, .armory, .airdrop, .offering: return world.theme == .zone
        case .incense, .staffPractice, .cloudRide: return world.theme == .mythic
        case .guitar, .workbench, .medkit, .palletCross, .bottleThrow, .jokeBook: return world.theme == .reclaimed
        case .giraffePet: return false                               // only when a giraffe comes
        case .chuteDrop, .cellDeposit, .forging, .flaskFill, .scrollRead: return world.theme == .cursed
        case .doorKick: return world.theme == .cursed && world.doorBreakT == nil
        case .spooked: return false                                  // only when the skull turns
        case .cursedChest: return world.theme == .cursed && world.chestT != nil && world.chestOpenT == nil
        case .moonJump: return world.theme == .moon
        case .scanning: return World.has(.scanner)
        case .captain: return World.has(.ship)
        case .meditate: return World.has(.temple) || World.has(.dais) || world.theme == .mythic
        case .sandSlide: return world.theme == .desert
        case .activating: return World.has(.steles)
        case .loadingOre: return World.has(.cart)
        case .teaTime: return world.theme == .village
        case .digging: return world.theme == .pirate
        case .sampling: return world.theme == .moon
        case .feeding: return world.theme == .ocean
        case .eggCheck: return world.theme == .jungle && !world.hatched
        case .building: return world.theme == .blocks && world.towerBlocks < 3
        case .smelting: return world.theme == .blocks
        case .repairing: return World.has(.assembler)
        case .armControl: return World.has(.arm)
        case .mining: return World.has(.mine) && world.oreBack == nil
        case .sneaking: return World.has(.dragon)
        case .swordPull: return World.has(.sword)
        case .gazing: return World.has(.orb)
        case .noodles: return world.theme == .cyber
        case .vending: return World.has(.vending)
        case .arcade: return World.has(.arcade)
        default: return true
        }
    }

    /// Arrived for an on-the-spot act: its timer starts, and what it holds comes out.
    private func beginOnSpot(_ p: Plan, _ now: Double) {
        actEnd = now + p.duration
        switch p.mood {
        case .eating: world.apple = nil                           // picked up: the apple is in Claude's hand now
        case .juggling: world.ballHeld = true; world.ballV = 0
        case .roasting: world.marshmallowBurns = rng.next() % 5 == 0; snackGiven = false   // about one in five catches fire
        case .listening: world.dishBusy = true
        case .scanning: world.scanT = 0
        case .meditate: world.templeGlow = true; if world.theme == .mythic { world.zenT = 0 }
        case .incense: world.incenseT = 0
        case .staffPractice:                                 // one time in twenty, a hair blown into clones
            world.staffT = 0; world.clones = preview == nil && rng.next() % 20 == 0
            if world.clones { actEnd = now + Mythic.clonesGone + 0.3 }
        case .cloudRide: world.cloudAlt = 0; cloudLeg = 0
        case .guitar: world.guitarT = 0
        case .workbench: world.workT = 0
        case .medkit: world.medT = 0
        case .bottleThrow: world.throwT = 0
        case .jokeBook: world.bookT = 0
        case .palletCross: cloudLeg = 0
        case .chuteDrop: world.chuteT = 0
        case .cellDeposit:                                   // a quarter more in the tank (a full tank starts again)
            world.depositT = 0; world.tankFrom = world.tankFill >= 1 ? 0 : world.tankFill; world.tankFill = min(1, world.tankFrom + 0.25)
        case .forging: world.forgeT = 0
        case .doorKick: cloudLeg = 0
        case .scrollRead: world.scrollT = 0; world.scrollKind = Int(rng.next() % 3)
        case .flaskFill: world.flaskT = 0
        case .cursedChest: world.chestOpenT = 0
        case .mining: world.mineT = 0
        case .sneaking: world.dragonT = 0
        case .swordPull: world.swordT = 0; world.swordFree = rng.next() % 20 == 0
        case .gazing: world.gazeT = 0
        case .looting:                                      // one time in twenty, something rare
            world.lootT = 0; world.lootRare = preview == nil && rng.next() % 20 == 0 ? 1 + Int(rng.next() % 2) : 0
            if world.lootRare > 0 { actEnd = now + Self.lootRareFor }
        case .tinkering: world.benchOn = true
        case .radio: world.radioT = 0
        case .offering:                                     // one time in twenty, something precious comes back
            world.offerT = 0; world.offerRare = preview == nil && rng.next() % 20 == 0
            if world.offerRare { actEnd = now + Self.offerRareFor }
        case .airdrop:                                      // open the crate that came down
            if (world.dropT ?? 0) < Zone.dropFall { world.dropT = Zone.dropFall }
            world.dropOpenT = 0; world.dropLooted = true; world.dropLoot = 1 + Int(rng.next() % 2)
        case .sandSlide, .skiing: world.slideT = 0; world.slideLand = nil; world.slideTumble = rng.next() % (p.mood == .skiing ? 20 : 4) == 0   // a roll; on skis, a big trick
        case .activating:                                   // one time in twenty the steles wake
            world.runeT = 0; world.runeAwake = rng.next() % 20 == 0
            if world.runeAwake { actEnd = now + Self.runeAwakeFor }
        case .loadingOre: world.loadT = 0
        case .teaTime: world.teaT = 0
        case .feeding:                                      // one time in twenty, a sea turtle
            world.feedT = 0; world.feedTurtle = preview == nil && rng.next() % 20 == 0
            if world.feedTurtle { actEnd = now + Self.feedTurtleFor }
        case .building: world.buildT = 0
        case .smelting: world.smeltT = 0
        case .eggCheck:                                     // one time in twenty, it hatches
            world.eggT = 0; world.eggHatch = preview == nil && rng.next() % 20 == 0
            if world.eggHatch { actEnd = now + Self.eggHatchFor }
        case .digging, .sampling:                           // one time in twenty, gold (a crystal on the moon)
            world.digT = 0; world.digFind = rng.next() % 20 == 0 ? 2 : p.mood == .sampling ? 0 : Int(rng.next() % 2)
            if world.digFind == 2 { actEnd = now + Self.digGoldFor }
        case .repairing: world.repairT = 0; world.jammed = true
        case .armControl: world.armT = 0
        case .vending: world.vendT = 0
        case .arcade: world.arcadeOn = true
        case .placeBoot:                                            // set down by the door: the flower starts to grow
            if !world.bootPot && preview == nil { onBootPot?() }
            world.bootPot = true; world.bootPotT = 0
        case .fishing:                                            // about every other fishing trip lands something
            catchAt = rng.next() % 2 == 0 && p.duration > 7 ? now + 2 + rng.unit() * (p.duration - 6) : nil
        default: break
        }
    }

    /// Leaves whatever object Claude is in, right where it is, and clears the world flags.
    private func popOut() {
        if world.chestOpenT != nil { world.chestT = nil; world.chestOpenT = nil; chestNext = nil }   // a chest, once opened, is gone
        world.inside = nil; world.hop = nil; world.peek = false; world.lit = false; world.asleep = false
        world.doorOpen = false; world.fireBright = false; world.reading = false
        world.dishBusy = false; world.roverX = nil; world.scanT = nil; world.vendT = nil; world.arcadeOn = false
        world.templeGlow = false; world.mineT = nil; world.dragonT = nil; world.swordT = nil; world.gazeT = nil; rideTarget = nil
        world.slideT = nil; world.slideLand = nil; world.runeT = nil
        world.loadT = nil; world.repairT = nil; world.jammed = false; world.armT = nil; world.teaT = nil; world.digT = nil; world.buildT = nil; world.smeltT = nil; world.feedT = nil; world.feedTurtle = false; world.lootT = nil; world.lootRare = 0; world.benchOn = false; world.radioT = nil; world.dropOpenT = nil; world.offerT = nil; world.offerRare = false; world.incenseT = nil; world.zenT = nil; world.staffT = nil; world.clones = false; world.cloudAlt = nil; world.guitarT = nil; world.workT = nil; world.medT = nil; world.throwT = nil; world.bookT = nil; world.palletAt = nil; world.palletRide = false; world.chuteT = nil; world.depositT = nil; world.forgeT = nil; world.scrollT = nil; world.flaskT = nil; world.eggT = nil; world.eggHatch = false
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
        World.layout = world.theme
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
        stepSurprise(now: now, dt: dt)
        if world.bootPotT < 99 { world.bootPotT += dt }
        if let c = world.scanT { world.scanT = c + dt }
        if let c = world.dragonT { world.dragonT = c + dt }
        if let c = world.swordT { world.swordT = c + dt }
        if let c = world.gazeT { world.gazeT = c + dt }
        if let c = world.slideT { world.slideT = c + dt }
        if let c = world.slideLand { world.slideLand = c + dt }
        if let c = world.runeT { world.runeT = c + dt }
        stepLine(dt)
        if let c = world.teaT { world.teaT = c + dt }
        if let c = world.digT { world.digT = c + dt }
        if let b = world.buildT {                                // the block goes on the tower
            world.buildT = b + dt
            if b < Blockworld.place && b + dt >= Blockworld.place { world.towerBlocks = min(3, world.towerBlocks + 1) }
        }
        if let c = world.smeltT { world.smeltT = c + dt }
        if let c = world.feedT { world.feedT = c + dt }
        if let c = world.lootT { world.lootT = c + dt }
        if let c = world.radioT { world.radioT = c + dt }
        if let c = world.dropOpenT { world.dropOpenT = c + dt }
        if let c = world.incenseT { world.incenseT = c + dt }
        if let c = world.zenT { world.zenT = c + dt }
        if let c = world.staffT { world.staffT = c + dt }
        for k in [\WorldState.guitarT, \.workT, \.medT, \.throwT, \.bookT] { if let c = world[keyPath: k] { world[keyPath: k] = c + dt } }
        if let c = world.chuteT { world.chuteT = c + dt }
        if let c = world.depositT { world.depositT = c + dt }
        if let c = world.forgeT { world.forgeT = c + dt }
        if let c = world.scrollT { world.scrollT = c + dt }
        if let c = world.doorBreakT { world.doorBreakT = c + dt > Cursed.doorWhole ? nil : c + dt }
        if let c = world.flaskT { world.flaskT = c + dt }
        if let c = world.offerT { world.offerT = c + dt }
        if let a = world.auroraT { world.auroraT = a + dt >= Alpine.auroraFor || world.theme != .alpine ? nil : a + dt }
        if let e = world.eggT {                                  // the baby hops out of the vat and comes along
            world.eggT = e + dt
            if world.eggHatch && e < Jungle.babyOut && e + dt >= Jungle.babyOut && world.cat == nil {
                world.hatched = true; hatchedUntil = now + Self.hatchedFor
                world.cat = Cat(x: Jungle.vatX - 10, phase: .follow); catFollowUntil = now + 40
            }
        }
        if world.hatched && world.cat == nil && now >= hatchedUntil { world.hatched = false }   // back to the jungle; a new egg
        if world.theme != .jungle { world.hatched = false }
        if let m = world.mineT {                                 // the diamond breaks on the last swing
            if m < mineBreak && m + dt >= mineBreak { world.oreBack = 240 }
            world.mineT = shown == .mining ? m + dt : nil
        } else if let o = world.oreBack { world.oreBack = o - dt > 0 ? o - dt : nil }   // grows back in four minutes
        if let v = world.vendT { world.vendT = v + dt }
        stepRocket(now: now, dt: dt)
        stepAirdrop(now: now, dt: dt)
        stepGiraffe(now: now, dt: dt)
        stepCarousel(now: now, dt: dt)
        stepChest(now: now, dt: dt)
        stepSkull(now: now, dt: dt)
        if var sn = world.snack { sn.t += dt; world.snack = sn.t > 0.8 ? nil : sn }
        // Helpers: one small Claude per running subagent (at most two), only while there is work. Arriving ones
        // fade in; leaving ones first high-five and wave for 1.2 s, then fade out.
        let wantHelpers: CGFloat = a == .idle ? 0 : CGFloat(min(2, a == .working(.agent) ? max(1, agents) : agents))
        if wantHelpers < helperLevel.rounded(.up) - 0.01 {
            if helpersLeaving == nil { helpersLeaving = now }
            if now - helpersLeaving! >= 1.2 { helperLevel = max(wantHelpers, helperLevel - CGFloat(dt) * 2) }
        } else {
            helpersLeaving = nil
            helperLevel = min(wantHelpers, helperLevel + CGFloat(dt) * 3)
        }
        if helperLevel <= wantHelpers { helpersLeaving = nil }

        if let p = preview, now < p.until {
            if plan?.prop != nil { updateInside(now: now, dt: dt) }
            if p.mood == .fishing { stepCatch(now) }
            if p.mood == .snowball { world.snowball = CGPoint(x: x + facing * 10, y: 7) }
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
        world.claudeX = x
        return Snapshot(mood: shown, t: now - moodStart, x: x, facing: facing, world: world, helpers: helperLevel,
                        helpersWaving: helpersLeaving.map { now - $0 < 1.2 } ?? false)
    }

    /// A fish on the line: out of the water, held up for a look, then let go (`catchFor` seconds).
    private func stepCatch(_ now: Double) {
        if let at = catchAt, now >= at {
            catchAt = nil; catchStart = now
            let f = Fish.pick(fishRoll?() ?? Int(rng.next() % 100))
            world.fish = f
            keepBoot = f == .boot && !world.bootPot && preview == nil
            if preview == nil { onCatch?(f) }
        }
        if world.fish != nil {
            world.fishT = now - catchStart
            if world.fishT >= Self.catchFor { world.fish = nil }
        }
    }

    /// The factory line: its clock runs unless the assembler is jammed or Claude drives the arm. Claude's ore goes
    /// on the belt partway through loading; one time in fifteen it comes out of the assembler as a little robot,
    /// which rides to the end of the line, follows Claude for a while, then climbs into a crate and is shipped off.
    private func stepLine(_ dt: Double) {
        guard world.theme == .factory else { world.bot = nil; world.botDue = nil; world.oreAt = nil; return }
        if !world.jammed && world.armT == nil { world.lineT += dt }
        if let c = world.armT { world.armT = c + dt }
        if let r = world.repairT {
            world.repairT = r + dt
            if r + dt >= Self.repairFixed { world.jammed = false }
        }
        if let l = world.loadT {
            world.loadT = l + dt
            if l < Self.oreDrop && l + dt >= Self.oreDrop {                  // the ore goes on the belt
                world.oreAt = world.lineT
                if preview == nil && world.bot == nil && world.botDue == nil && rng.next() % 15 == 0 {
                    world.botDue = world.lineT + Line.robotDelay
                }
            }
        }
        if let o = world.oreAt, world.lineT - o > Line.oreRide { world.oreAt = nil }
        if let due = world.botDue, world.lineT >= due { world.botDue = nil; world.bot = Bot(x: Line.assemblerOut, phase: .ride, from: world.lineT) }
        guard var b = world.bot else { return }
        b.t += dt
        func move(to target: CGFloat, speed: CGFloat) -> Bool {
            let d = target - b.x
            if abs(d) < 0.5 { b.x = target; return true }
            b.dir = d > 0 ? 1 : -1
            b.x += b.dir * min(abs(d), speed * CGFloat(dt))
            return false
        }
        switch b.phase {
        case .ride:
            b.dir = 1; b.x = min(Line.beltEnd - 4, Line.assemblerOut + CGFloat(world.lineT - b.from) * Line.speed)
            if b.x >= Line.beltEnd - 4 { b.phase = .hop; b.t = 0 }
        case .hop:
            b.x = Line.beltEnd - 4 - CGFloat(min(1, b.t / 0.5)) * 10
            if b.t >= 0.5 { b.phase = .follow; b.t = 0 }
        case .follow:                                                        // a few steps behind Claude
            let goal = min(World.maxX, max(World.minX, x - facing * 18))
            _ = move(to: goal, speed: abs(goal - b.x) > 30 ? 75 : 40)   // hurries to catch up
            if b.t >= Self.botFollowFor { b.phase = .toCart; b.t = 0 }
        case .toCart:                                                        // to the flatcar; in when the crate is home
            if move(to: Line.carHome - 16, speed: 30) && Line.carWaiting(world.lineT) { b.phase = .climb; b.t = 0 }
        case .climb:
            b.x = Line.carHome - 16 + CGFloat(min(1, b.t / 0.6)) * 16
            if b.t >= 0.6 { b.phase = .crated; b.t = 0 }
        case .crated:                                                        // off with the next crate
            if Line.carX(world.lineT) > 1010 { world.bot = nil; return }
        }
        world.bot = b
    }

    /// The cat: comes now and then (first after 5-15 min, then every 10-20 min) and sleeps by the fire 2-4 min.
    /// It is Claude's friend: sometimes it follows Claude around first, it chases a ball rolling past, and when
    /// Claude reads in the tent it goes in too.
    private func stepCat(now: Double, dt: Double) {
        if catNext == nil { catNext = now + 300 + ambient.unit() * 600 }
        guard World.hasPet || world.hatched else { world.cat = nil; return }
        guard var cat = world.cat else {
            if now >= catNext! { world.cat = Cat(x: World.maxX + 30, phase: .walkIn); catWillFollow = ambient.next() % 3 == 0 }
            return
        }
        func move(to target: CGFloat, speed: CGFloat) -> Bool {
            let d = target - cat.x
            if abs(d) < 0.5 { cat.x = target; return true }
            cat.dir = d > 0 ? 1 : -1
            cat.x += cat.dir * min(abs(d), speed * CGFloat(dt))
            return cat.x == target
        }
        let claudeFree = activity == .idle && world.inside == nil && world.hop == nil && preview == nil
        let tentDoor = (World.fixedX[.tent] ?? World.doorX + 11) - 11
        switch cat.phase {
        case .walkIn:
            if move(to: World.catX, speed: 14) {
                cat.phase = .sleep; catSleepUntil = now + 120 + ambient.unit() * 120
            } else if catWillFollow && cat.x < World.maxX && claudeFree {   // about one visit in three: say hello first
                catWillFollow = false
                cat.phase = .follow; catFollowUntil = now + 30 + ambient.unit() * 30
            }
        case .sleep:
            if world.reading { cat.phase = .toTent }
            else if abs(world.ballX - cat.x) < 25 && abs(world.ballV) > 30 && !world.ballTaken {
                cat.phase = .chase; catChaseUntil = now + 2.5
            } else if now >= catSleepUntil { cat.phase = .walkOut }
        case .follow:                                                     // a few steps behind Claude
            _ = move(to: min(World.maxX, max(World.minX, x - facing * 16)), speed: 70)
            if now >= catFollowUntil || !claudeFree { cat.phase = .walkIn }
        case .chase:
            _ = move(to: world.ballX, speed: 70)
            if now >= catChaseUntil { cat.phase = .walkIn }
        case .toTent:
            if !world.reading { cat.phase = .walkIn } else if move(to: tentDoor, speed: 30) { cat.phase = .inTent }
        case .inTent:
            if !world.reading { cat.x = tentDoor; cat.phase = .walkIn; catSleepUntil = now + 120 }
        case .walkOut:
            if move(to: World.maxX + 30, speed: 14) { world.cat = nil; catNext = now + 600 + ambient.unit() * 600; return }
        }
        cat.wag = catWagStart.flatMap { now >= $0 ? now - $0 : nil }
        world.cat = cat
    }

    /// Surprises: a shooting star at night (Claude makes a wish), a red balloon (Claude jumps for it), a paper plane
    /// (Claude runs after it), and very rarely a UFO that takes the ball and brings it back a minute or two later.
    private func stepSurprise(now: Double, dt: Double) {
        if surpriseNext.isEmpty {
            surpriseNext = [.star: now + 900 + ambient.unit() * 900, .balloon: now + 1800 + ambient.unit() * 1800,
                            .plane: now + 1800 + ambient.unit() * 1800, .ufoTake: now + 7200 + ambient.unit() * 7200,
                            .whale: now + 1200 + ambient.unit() * 1200]
        }
        let free = activity == .idle && world.inside == nil && world.hop == nil && preview == nil && shown != .hiding
            && shown != .sleeping && now >= reactUntil
        if var s = world.surprise {
            s.t += dt
            switch s.kind {
            case .star where !surpriseSeen && free:
                surpriseSeen = true; perform(.wishing, for: Self.wishFor, now: now)
            case .balloon where !surpriseSeen && free && abs(s.x - x) < 24:
                surpriseSeen = true; perform(.reaching, for: Self.reachFor, now: now)
            case .plane where !surpriseSeen && free && s.x < x + 30 && s.x > x - 10:
                surpriseSeen = true; popOut(); start(Plan(mood: .roaming, prop: nil, stand: clamp(x - 90), facing: nil, duration: 0), now)
            case .ufoTake where s.t >= 4 && !world.ballTaken:
                world.ballTaken = true; world.ballV = 0; ufoReturnAt = now + 60 + ambient.unit() * 60
            default: break
            }
            world.surprise = s.t >= s.length ? nil : s
            return
        }
        if let r = ufoReturnAt, now >= r {
            ufoReturnAt = nil; world.ballTaken = false
            world.surprise = Surprise(kind: .ufoReturn, at: world.ballX); return
        }
        for (kind, at) in surpriseNext where now >= at {
            let ok: Bool, th = world.theme
            switch kind {
            case _ where th == .dungeon || th == .desert || th == .factory || th == .zone: ok = false   // underground, the open desert, indoors, the zone
            case .star: ok = (world.night || th == .moon) && th != .ocean && th != .cyber
            case .ufoTake: ok = World.hasBall && !world.ballHeld && !world.ballTaken && act != .kicking && act != .juggling && activity == .idle
            case .balloon, .plane: ok = th != .moon && th != .ocean
            case .whale: ok = th == .ocean
            default: ok = true
            }
            let gap: Double = kind == .star ? 900 : kind == .ufoTake ? 7200 : kind == .whale ? 1200 : 1800
            surpriseNext[kind] = now + gap + ambient.unit() * gap
            if ok { world.surprise = Surprise(kind: kind, at: world.ballX); surpriseSeen = false; return }
        }
    }

    /// The moon's rocket: lifts off every 30-60 minutes, is away for half a minute, then lands again.
    private func stepRocket(now: Double, dt: Double) {
        guard world.theme == .moon else { world.rocketT = nil; return }
        if rocketNext == nil { rocketNext = now + 1800 + ambient.unit() * 1800 }
        if let r = world.rocketT {
            world.rocketT = r + dt
            if r + dt > 44 { world.rocketT = nil; rocketNext = now + 1800 + ambient.unit() * 1800 }
        } else if now >= rocketNext! { world.rocketT = 0 }
    }

    /// The zone's airdrop: every 30-60 minutes a crate comes down under a canopy; it lies there a while (Claude goes
    /// to open it when next idle), then is gone.
    private func stepAirdrop(now: Double, dt: Double) {
        guard world.theme == .zone else { world.dropT = nil; world.dropLooted = false; return }
        if dropNext == nil { dropNext = now + 1800 + ambient.unit() * 1800 }
        if let d = world.dropT {
            world.dropT = d + dt
            if d + dt > Zone.dropFall + 1200 && act != .airdrop { world.dropT = nil; world.dropLooted = false; dropNext = now + 1800 + ambient.unit() * 1800 }
        } else if now >= dropNext! { world.dropT = 0; world.dropLooted = false }
    }

    /// Cursed island: every 30-60 minutes a cursed chest turns up by the cliff; Claude, if idle and out, goes to open
    /// it (or does later). Unopened, it fades away after a while.
    private func stepChest(now: Double, dt: Double) {
        guard world.theme == .cursed else { world.chestT = nil; world.chestOpenT = nil; return }
        if chestNext == nil { chestNext = now + 1800 + ambient.unit() * 1800 }
        if let c = world.chestT {
            world.chestT = c + dt
            if let o = world.chestOpenT {
                world.chestOpenT = o + dt
                if o + dt > Cursed.chestFor { world.chestT = nil; world.chestOpenT = nil; chestNext = now + 1800 + ambient.unit() * 1800 }
            } else if c + dt > Cursed.chestWait { world.chestT = nil; chestNext = now + 1800 + ambient.unit() * 1800 }
        } else if now >= chestNext! {
            world.chestT = 0
            if preview == nil && activity == .idle && world.inside == nil && world.hop == nil && act != .sleeping { popOut(); start(makePlan(.cursedChest), now) }
        }
    }

    /// Cursed island: every 20-40 minutes the giant skeleton's skull slowly turns to look out, then sags back; Claude,
    /// if idle in the quarters, jumps.
    private func stepSkull(now: Double, dt: Double) {
        guard world.theme == .cursed else { world.skullT = nil; return }
        if skullNext == nil { skullNext = now + 1200 + ambient.unit() * 1200 }
        if let s = world.skullT {
            world.skullT = s + dt
            if s + dt > Cursed.skullFor { world.skullT = nil; skullNext = now + 1200 + ambient.unit() * 1200 }
        } else if now >= skullNext! {
            world.skullT = 0
            if preview == nil && activity == .idle && world.inside == nil && world.hop == nil && act != .sleeping && x < Cursed.wallEnd + 40 { start(makePlan(.spooked), now) }
        }
    }

    /// Reclaimed city: every 30-60 minutes a giraffe wanders into the park; Claude, if idle and out, goes over to meet it.
    private func stepGiraffe(now: Double, dt: Double) {
        guard world.theme == .reclaimed else { world.giraffeT = nil; return }
        if giraffeNext == nil { giraffeNext = now + 1800 + ambient.unit() * 1800 }
        if let g = world.giraffeT {
            world.giraffeT = g + dt
            if g + dt > Reclaimed.giraffeFor { world.giraffeT = nil; giraffeNext = now + 1800 + ambient.unit() * 1800 }
        } else if now >= giraffeNext! {
            world.giraffeT = 0
            if preview == nil && activity == .idle && world.inside == nil && world.hop == nil && act != .sleeping { popOut(); start(makePlan(.giraffePet), now) }
        }
    }

    /// Reclaimed city: every 20-40 minutes the old carousel in the mall lights up softly and turns for half a minute.
    private func stepCarousel(now: Double, dt: Double) {
        guard world.theme == .reclaimed else { world.carouselT = nil; return }
        if carouselNext == nil { carouselNext = now + 1200 + ambient.unit() * 1200 }
        if let c = world.carouselT {
            world.carouselT = c + dt
            if c + dt > Reclaimed.carouselFor { world.carouselT = nil; carouselNext = now + 1200 + ambient.unit() * 1200 }
        } else if now >= carouselNext! { world.carouselT = 0 }
    }

    /// Long-press the river: Claude goes fishing at once (when idle).
    func longPress(x tx: CGFloat, now: Double) {
        World.layout = world.theme
        touched(now)
        guard activity == .idle, preview == nil, World.has(.river), World.prop(at: tx, ballX: world.ballX) == .river,
              shown != .hiding || world.inside == nil else { return }
        popOut()
        start(makePlan(.fishing), now)
    }

    /// The bird: lands on the tree every 3-7 min, stays up to 2 min, flies off when Claude comes near the tree.
    private func stepBird(now: Double, dt: Double) {
        guard world.theme != .cyber && world.theme != .blocks else { world.bird = nil; return }   // no drones over the city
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
                setMood(p.mood == .placeBoot ? .placeBoot : .roaming, now)
                return
            }
        case .onSpot:
            if p.mood == .fishing {
                stepCatch(now)
                if keepBoot && world.fish == nil {                  // the old boot goes to the door, not back in
                    keepBoot = false
                    start(makePlan(.placeBoot), now)
                    return
                }
            }
            if p.mood == .snowball {                                 // push it 110 pt; it grows as it rolls
                let from = p.stand!, k = min(1, (x - from) / 110)
                world.snowball = CGPoint(x: x + facing * (6 + (3 + 6 * k) / 2), y: 3 + 6 * k)
                if walk(to: clamp(from + 110), speed: 22, dt: dt) { plan = nil; pickIdleAct(now) } else { setMood(.snowball, now) }
                return
            }
            if p.mood == .roasting, now - phaseStart >= 6.2, !snackGiven, let cat = world.cat,
               [.sleep, .follow].contains(cat.phase), abs(cat.x - x) < 200 {
                snackGiven = true                                    // a piece for the cat
                world.snack = Snack(from: x + facing * 10, to: cat.x, t: 0); catWagStart = now + 0.8
            }
            if p.mood == .sandSlide || p.mood == .skiing {           // crouch at the crest, slide down (on skis, over the kicker)
                let out: CGFloat = p.mood == .skiing ? 52 : 4
                if world.slideLand == nil && now - phaseStart >= Self.slideCrouch,
                   walk(to: clamp(World.fixedX[.dune]! + World.duneFoot + out), speed: Self.slideSpeed, dt: dt) { world.slideLand = 0 }
                if let l = world.slideLand, l >= (world.slideTumble ? 2.4 : 1.6) { plan = nil; pickIdleAct(now); return updateIdle(now: now, dt: 0) }
                setMood(p.mood, now)
                return
            }
            if p.mood == .doorKick {                                  // a kick, the door bursts, a roll out through it
                let e = now - phaseStart
                if e >= Cursed.kickAt && world.doorBreakT == nil { world.doorBreakT = 0 }
                if e >= Cursed.rollFrom, walk(to: Cursed.doorX + 24, speed: 42 / CGFloat(Cursed.rollFor), dt: dt) { plan = nil; pickIdleAct(now); return }
                setMood(.doorKick, now)
                return
            }
            if p.mood == .palletCross {                               // onto the pallet, slowly across the water, off the far side
                let right = world.palletRight, from = right ? Reclaimed.restR : Reclaimed.restL, to = right ? Reclaimed.restL : Reclaimed.restR
                switch cloudLeg {
                case 0: world.palletAt = from; world.palletRide = true; if walk(to: from, speed: 30, dt: dt) { cloudLeg = 1 }
                case 1: if walk(to: to, speed: 8, dt: dt) { cloudLeg = 2 }; world.palletAt = x
                default:
                    world.palletRide = false
                    if walk(to: to + (right ? -14 : 14), speed: 30, dt: dt) { world.palletRight = !right; world.palletAt = nil; plan = nil; pickIdleAct(now); return }
                }
                setMood(.palletCross, now)
                return
            }
            if p.mood == .giraffePet {                                // wait for the giraffe, stroke its nose, watch it go
                if world.giraffeT.map({ $0 > Reclaimed.giraffeFor - 4 }) ?? true { plan = nil; pickIdleAct(now); return }
                setMood(.giraffePet, now)
                return
            }
            if p.mood == .cloudRide {                                 // up on a cloud, over to the pagoda's top, round it, back
                let tower = World.fixedX[.tree]!
                switch cloudLeg {
                case 0: world.cloudAlt = min(1, (now - phaseStart) / Mythic.rise); if now - phaseStart >= Mythic.rise { cloudLeg = 1 }
                case 1: if walk(to: tower - 28, speed: 110, dt: dt) { cloudLeg = 2 }
                case 2: if walk(to: tower + 30, speed: 40, dt: dt) { cloudLeg = 3 }
                case 3: if walk(to: p.stand!, speed: 110, dt: dt) { cloudLeg = 4; cloudMark = now; facing = -1 }
                default:
                    world.cloudAlt = max(0, 1 - (now - cloudMark) / Mythic.rise)
                    if now - cloudMark >= Mythic.rise { world.cloudAlt = nil; plan = nil; pickIdleAct(now); return }
                }
                setMood(.cloudRide, now)
                return
            }
            if p.mood == .kicking {
                if updateKick(now: now, dt: dt) { plan = nil; pickIdleAct(now) }
                return
            }
            if now >= actEnd {
                if p.mood == .roasting && preview == nil { onMarshmallow?() }
                plan = nil; pickIdleAct(now); return updateIdle(now: now, dt: 0)
            }
        case .enter, .inside, .exit:
            break
        }
        if p.prop != nil { updateInside(now: now, dt: dt) } else { world.fireBright = p.mood == .warming || p.mood == .roasting }
        if plan != nil { setMood(p.mood == .placeBoot ? .bootDown : p.mood, now) }
    }

    /// How long the way in or out of a prop takes: a hop; on the alpine cliff, a climb up its face.
    private func hopDuration(_ prop: Prop) -> Double { prop == .tree && world.theme == .alpine ? Self.climbFor : Self.hopFor }

    /// The enter -> inside -> exit cycle of container acts (also drives previews of them).
    private func updateInside(now: Double, dt: Double) {
        guard let p = plan, let prop = p.prop else { return }
        let k = (now - phaseStart) / hopDuration(prop)
        switch phase {
        case .enter:
            if prop == .cottage { world.doorOpen = true }
            if k >= 1 {
                phase = .inside; phaseStart = now; actEnd = now + p.duration
                world.hop = nil; world.inside = prop; world.doorOpen = false
                world.lit = p.mood == .visiting; world.asleep = p.mood == .sleeping; world.reading = p.mood == .reading
                if prop == .tree && world.theme == .alpine && preview == nil && world.auroraT == nil && rng.next() % Self.auroraOdds == 0 {
                    world.auroraT = 0                                // topped out on the cliff: now and then, an aurora
                }
            } else {
                world.hop = Hop(prop: prop, k: k, entering: true)
            }
        case .inside:
            let inside = now - phaseStart
            world.lit = p.mood == .visiting
            world.asleep = p.mood == .sleeping
            world.reading = p.mood == .reading
            world.peek = (p.mood != .sleeping && inside.truncatingRemainder(dividingBy: 4) > 3) || now < knockPeekUntil
            if p.mood == .roverRide || p.mood == .gondola {    // drive out over the open ground and back; ride the cable up and down
                world.peek = false
                if rideTarget == nil { rideTarget = p.mood == .gondola ? Alpine.tower - 8 : 360 + CGFloat(rng.unit()) * 160; rideBack = false }
                if walk(to: rideBack ? World.fixedX[prop]! : rideTarget!, speed: p.mood == .gondola ? 22 : 40, dt: dt) {
                    if !rideBack { rideBack = true; world.roverX = x; world.roverDir = facing; return }
                    world.roverX = nil; rideTarget = nil; actEnd = now   // back in the garage: hop out below
                } else { world.roverX = x; world.roverDir = facing; return }
            }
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
        guard world.ballV != 0, !world.ballHeld, !world.ballTaken else { return }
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
        guard activity == .idle, preview == nil, world.inside == nil, world.hop == nil, !world.ballTaken,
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
        case .ball: if !world.ballHeld && !world.ballTaken { world.ballV = (tapX < world.ballX ? 1 : -1) * Self.tapKick; chaseBall(now) }
        case .tree:
            reactionStart[.tree] = now
            if world.apple == nil && world.season != .winter && World.hasFruit {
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
        World.layout = world.theme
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
        World.layout = world.theme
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
            if world.ballHeld || world.ballTaken { return }
            world.ballV = max(-Self.maxFlick, min(Self.maxFlick, velocity))
            chaseBall(now)
            return
        }
        if shown == .hiding && world.inside != nil { return }   // hide-and-seek ignores drags
        dragTarget = nil
        act = nil
    }

    func preview(_ m: Mood, now: Double) {
        World.layout = world.theme
        guard available(m) else { return }   // e.g. no fishing on the moon
        let returnX = preview?.returnX ?? x
        popOut()
        let p = makePlan(m)
        if let stand = p.stand, m != .roaming { x = stand }
        if let f = p.facing { facing = f }
        plan = p; act = m
        if p.prop != nil { phase = .enter; phaseStart = now - hopDuration(p.prop!); updateInside(now: now, dt: 0) }
        else {
            phase = .onSpot; beginOnSpot(p, now); actEnd = now + Self.previewFor
            if m == .fishing { catchAt = now + 3 }   // a preview always shows a catch
            world.fireBright = m == .warming || m == .roasting
        }
        preview = (m, now + Self.previewFor, returnX)
        setMood(m, now)
    }
}
