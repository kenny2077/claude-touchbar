import CoreGraphics
import Foundation

// MARK: - The world Claude lives in when there is no work: layout, state and drawing

enum Prop: Int, CaseIterable {
    case cottage, tree, river, campfire, ball, tent, hedge
    case dish, garage, rocket            // the moon
    case scanner, reef                   // under the sea
    case ship                            // the pirate island
    case temple, lab                     // the dino jungle
    case mine                            // the block world
    case orb, sword, dragon              // the dungeon
    case dais, dune, steles              // the desert ruins
    case cart, furnace, arm, assembler, dock   // the factory floor
    case vending, arcade                 // the neon city
}

enum World {
    // Each world has its own places. Most keep a hiding spot on the left, a tall thing (.tree) and the home (.cottage)
    // about a third along, open ground where Claude works, and bring only what suits them.
    // ponytail: one active layout (set by the director and the renderer each frame); pass the theme through if two
    // worlds ever need to be laid out at the same time.
    static var layout = WorldTheme.village
    private static let layouts: [WorldTheme: [Prop: CGFloat]] = [
        .pirate: [.hedge: 40, .tree: 165, .cottage: 300, .tent: 500, .campfire: 610, .ship: 722],
        .village: [.hedge: 40, .tree: 160, .cottage: 300, .river: 600, .tent: 790, .campfire: 915],
        .jungle: [.hedge: 40, .tree: 170, .cottage: 320, .lab: 590, .temple: 790, .campfire: 920],
        .moon: [.tree: 120, .cottage: 290, .dish: 610, .garage: 750, .rocket: 890],
        .ocean: [.hedge: 40, .tree: 150, .cottage: 300, .scanner: 640, .reef: 810],
        .dungeon: [.hedge: 40, .tree: 120, .cottage: 220, .orb: 480, .river: 610, .sword: 730, .dragon: 890],
        .blocks: [.tree: 70, .cottage: 190, .river: 580, .mine: 895],
        .desert: [.hedge: 40, .tree: 140, .cottage: 270, .dais: 370, .dune: 490, .river: 665, .steles: 845],
        .factory: [.hedge: 40, .tree: 130, .cottage: 250, .cart: 360, .furnace: 470, .arm: 595, .assembler: 672, .dock: 905],
        .cyber: [.hedge: 40, .tree: 150, .cottage: 300, .vending: 600, .arcade: 680, .tent: 800],
        .alpine: [.hedge: 40, .tree: 150, .cottage: 290, .dune: 455, .garage: 600, .tent: 840, .campfire: 945],
        .zone: [.hedge: 40, .tree: 150, .cottage: 270],
        .mythic: [.hedge: 40, .tree: 150, .cottage: 300],
    ]
    /// Centre x (stage points) of the fixed objects in the current world.
    static var fixedX: [Prop: CGFloat] { layouts[layout]! }
    static func has(_ p: Prop) -> Bool { p == .ball ? hasBall : fixedX[p] != nil }
    /// Worlds with a ball to play with.
    static var hasBall: Bool { layout == .pirate }
    /// Worlds with a pet friend that naps by the warm spot (the others looked out of place).
    static var hasPet: Bool { [.pirate, .alpine, .zone, .mythic].contains(layout) }
    /// Worlds where a tap on the tall thing drops something to eat.
    static var hasFruit: Bool { ![.ocean, .cyber, .desert, .factory, .alpine, .zone, .mythic].contains(layout) }
    /// Worlds with a real fire to roast a marshmallow on.
    static var hasFire: Bool { [.pirate, .jungle, .alpine].contains(layout) }   // the village brazier only holds a teapot
    static var width: [Prop: CGFloat] {
        var w: [Prop: CGFloat] = [.hedge: 32, .tree: 34, .cottage: 64, .river: 96, .tent: 50, .campfire: 48, .ball: 10,
                                  .dish: 44, .garage: 56, .rocket: 30, .scanner: 30, .reef: 60, .ship: 70, .temple: 50, .mine: 110, .orb: 18, .sword: 30, .dragon: 150, .dais: 40, .dune: 120, .steles: 80,
                                  .lab: 40, .cart: 30, .furnace: 36, .arm: 66, .assembler: 50, .dock: 90,
                                  .vending: 18, .arcade: 24]
        switch layout {
        case .moon: w[.tree] = 140
        case .ocean: w[.cottage] = 80; w[.tree] = 30
        case .cyber: w[.tree] = 40; w[.tent] = 56
        case .alpine: w[.tree] = 40; w[.hedge] = 40; w[.garage] = 30; w[.tent] = 44
        case .zone: w[.hedge] = 42; w[.tree] = 76
        case .mythic: w[.hedge] = 32; w[.tree] = 26
        default: break
        }
        return w
    }
    static var doorX: CGFloat { fixedX[.cottage]! - (layout == .ocean ? 0 : 15) }  // the home's door: on its left side; the sea station's hatch is in the middle
    static let snowmanX: CGFloat = 215                    // winter only, between the football field and the tree
    static var catX: CGFloat { layout == .mythic ? fixedX[.cottage]! - 60 : layout == .zone ? 645 : fixedX[.campfire].map { min(975, $0 + 45) } ?? 965 }   // where the cat sleeps (the lab mouse: by the empty cage)
    static var xmasX: CGFloat { fixedX[.cottage]! + 50 }  // Christmas tree, right of the home
    static var pumpkinX: CGFloat { fixedX[.cottage]! - 45 }   // Halloween, left of the home
    static var potX: CGFloat { fixedX[.cottage]! - 29 }   // the boot flower pot, left of the door
    /// The diamond ore's centre in the block world: low on the mine's left slope, where Claude can reach it.
    static var diamondX: CGFloat { fixedX[.mine]! - 55 + 15 }   // column 1 of the double-size hill
    static var fishX: CGFloat { layout == .pirate ? fixedX[.ship]! + 14 : fixedX[.river]! - 16 }   // the bridge's left third; on the island, the ship's bow
    static var hidingPlaces: [Prop] { [.cottage, .tree, .hedge, .tent].filter { fixedX[$0] != nil } }
    static let minX: CGFloat = 20
    /// The right end Claude may walk to: on the island, the end of the ship's deck (the rest is open sea).
    static var maxX: CGFloat { layout == .pirate ? fixedX[.ship]! + 22 : 984 }
    static let ballSlop: CGFloat = 10

    static func centre(_ p: Prop, _ w: WorldState) -> CGFloat {
        p == .ball ? w.ballX : fixedX[p]!
    }

    /// The bridge deck (pt above the ground) under a Claude standing at `x`: flat over the river, gentle ramps at
    /// each end, so walking across lifts Claude onto the planks instead of through the water.
    static let deck: CGFloat = 4
    /// How high the ship's deck sits, and the gangplank up to it from the beach.
    static let shipDeck: CGFloat = 4
    /// The desert's big dune: a long gentle windward slope up from the left, a sharp crest, a steeper slip face down
    /// to the right (the one Claude slides down). `u` is x from the dune's centre.
    static let duneTop: CGFloat = 10, duneCrest: CGFloat = 15, duneFoot: CGFloat = 55
    /// Claude crosses the dune on its near face, lower than the crest, so it stays inside the bar.
    static let duneWalk: CGFloat = 0.4
    static func duneHeight(_ u: CGFloat) -> CGFloat {
        if u <= -70 || u >= duneFoot { return 0 }
        if u <= duneCrest { let k = (u + 70) / (duneCrest + 70); return duneTop * k * k * (3 - 2 * k) }
        let k = (u - duneCrest) / (duneFoot - duneCrest); return duneTop * (1 - k) * (1 - k)
    }
    /// The desert's stone dais (Claude meditates on it) and the gap in its broken bridge (Claude hops over it).
    static let daisTop: CGFloat = 2.5
    static var bridgeGap: CGFloat? { layout == .desert ? fixedX[.river].map { $0 + 9 } : nil }
    static func lift(_ x: CGFloat) -> CGFloat {
        var ground: CGFloat = 0
        if let d = fixedX[.dune] { ground = duneHeight(x - d) * duneWalk }
        if let d = fixedX[.dais] { ground = max(ground, daisTop * min(1, max(0, (18 - abs(x - d)) / 4))) }
        if layout == .alpine, let d = fixedX[.dune] {                     // the kicker past the slope's foot
            let k = x - d - duneFoot - Alpine.kickerFrom, kw = Alpine.kickerTo - Alpine.kickerFrom
            if k >= 0 && k < kw { ground = max(ground, Alpine.kickerTop * k / kw) }
        }
        if layout == .mythic { ground = max(ground, Mythic.deck(x)) }                // up and over the arch bridge
        if let g = bridgeGap, abs(x - g) < 7 { return deck + 3 * sin(.pi * (x - g + 7) / 14) }   // a hop over the gap
        return max(ground, waterLift(x))
    }
    private static func waterLift(_ x: CGFloat) -> CGFloat {
        if let s = fixedX[.ship] {
            let d = x - (s - 34)
            if d >= 0 { return shipDeck }
            return d <= -12 ? 0 : shipDeck * (1 + d / 12)
        }
        guard let c = fixedX[.river] else { return 0 }
        if layout == .village { return archLift(x, c) }                  // the arched bridge
        let flat = width[.river]! / 2 + 4, ramp: CGFloat = 12
        let d = abs(x - c)
        if d <= flat { return deck }
        if d >= flat + ramp { return 0 }
        return deck * (1 - (d - flat) / ramp)
    }

    /// The object under a touch at `x`: the ball first (with extra slop), then fixed ones.
    static func prop(at x: CGFloat, ballX: CGFloat) -> Prop? {
        if hasBall && abs(x - ballX) <= width[.ball]! / 2 + ballSlop { return .ball }
        return fixedX.first { abs(x - $0.value) <= width[$0.key]! / 2 }?.key
    }
}

/// The worlds Claude lives in, one a day in a random order (or picked in the menu). Every world has the same
/// places in the same spots (home, tall thing, water with a walkway, warm spot, sleeping spot, hiding spot, ball),
/// drawn its own way, so Claude's behaviour works the same everywhere.
enum WorldTheme: String, CaseIterable {
    case village, moon, ocean, pirate, jungle, cyber, blocks, dungeon, desert, factory, alpine, zone, mythic
    var title: String {
        switch self {
        case .moon: return "Moon outpost"
        case .ocean: return "Under the sea"
        case .pirate: return "Pirate island"
        case .village: return "Tea village"
        case .jungle: return "Dino jungle"
        case .cyber: return "Neon city"
        case .blocks: return "Block world"
        case .dungeon: return "Dungeon"
        case .desert: return "Desert ruins"
        case .factory: return "Factory floor"
        case .alpine: return "Alpine summit"
        case .zone: return "Extraction zone"
        case .mythic: return "Mythic mountain"
        }
    }
    /// Only the tea village turns through the four seasons; the others keep one look.
    var hasSeasons: Bool { self == .village }
}

/// The world for a day: each block of days (one per world) is a fresh shuffle of all worlds, and a new block never starts
/// with the world the last one ended on.
func dailyTheme(day: Int) -> WorldTheme {
    func order(_ cycle: Int) -> [WorldTheme] {
        var all = WorldTheme.allCases, state = UInt64(bitPattern: Int64(cycle)) &* 0x9E37_79B9_7F4A_7C15 &+ 0x2545_F491
        for i in stride(from: all.count - 1, to: 0, by: -1) {
            state ^= state >> 12; state ^= state << 25; state ^= state >> 27
            all.swapAt(i, Int((state &* 0x2545_F491_4F6C_DD1D) >> 33) % (i + 1))
        }
        return all
    }
    let n = WorldTheme.allCases.count, cycle = Int((Double(day) / Double(n)).rounded(.down)), i = ((day % n) + n) % n
    var o = order(cycle)
    if o.first == order(cycle - 1).last { o.swapAt(0, 1) }
    return o[i]
}

/// Owner: the four seasons cycle once per real day, six hours each (local clock).
enum Season: Int, CaseIterable { case winter, spring, summer, autumn }
func season(hour: Int) -> Season { Season(rawValue: ((hour % 24 + 24) % 24) / 6)! }
/// Night for the tent's reading light: 20:00 to 06:00 local.
func isNight(hour: Int) -> Bool { hour >= 20 || hour < 6 }

/// What Claude can pull out of the river, commonest first. Weights add up to 100.
enum Fish: Int, CaseIterable {
    case minnow, perch, trout, catfish, koi, boot, goldenCarp
    static let weights = [40, 25, 15, 10, 6, 3, 1]
    var name: String {
        switch self {
        case .minnow: return "Minnow"
        case .perch: return "Perch"
        case .trout: return "Trout"
        case .catfish: return "Catfish"
        case .koi: return "Koi"
        case .boot: return "Old boot"
        case .goldenCarp: return "Golden carp"
        }
    }
    /// Body and accent colours.
    var colors: (UInt32, UInt32) {
        switch self {
        case .minnow: return (0x9FB4C4, 0x6F8797)
        case .perch: return (0x8FA94A, 0x3F5A2A)
        case .trout: return (0x8FA39A, 0xD98C8C)
        case .catfish: return (0x6E5A48, 0x4A3C30)
        case .koi: return (0xF2EEE6, 0xE8663D)
        case .boot: return (0x5A3E2A, 0x3A281C)
        case .goldenCarp: return (0xF2C14E, 0xFFE89A)
        }
    }
    /// A weighted pick from a number in 0..<100.
    static func pick(_ roll: Int) -> Fish {
        var r = roll
        for (f, w) in zip(Fish.allCases, weights) { if r < w { return f }; r -= w }
        return .minnow
    }
}

/// Special days. Spring Festival is day 1-15 of the first Chinese month (firecrackers on days 1-3).
enum Holiday: Equatable { case christmas, newYear, springFestival(firecrackers: Bool), halloween, fridayNight }
func holiday(_ d: Date, _ cal: Calendar = .current) -> Holiday? {
    let c = cal.dateComponents([.month, .day, .hour, .minute, .weekday], from: d)
    let (m, day, h, min) = (c.month!, c.day!, c.hour!, c.minute!)
    if (m == 12 && day == 31 && h * 60 + min >= 23 * 60 + 30) || (m == 1 && day == 1 && h == 0 && min < 30) { return .newYear }
    if m == 12 && (day == 24 || day == 25) { return .christmas }
    if m == 10 && day == 31 { return .halloween }
    var chinese = Calendar(identifier: .chinese); chinese.timeZone = cal.timeZone
    let lunar = chinese.dateComponents([.month, .day], from: d)
    if lunar.month == 1 && !(lunar.isLeapMonth ?? false), let ld = lunar.day, ld <= 15 { return .springFestival(firecrackers: ld <= 3) }
    if c.weekday == 6 && h >= 17 { return .fridayNight }
    return nil
}

/// The spring nest over real days (a 7-day cycle from the first day the app ran): 0 building, 1 eggs, 2 chicks.
func nestStage(daysSinceStart d: Int) -> Int { [0, 0, 1, 1, 2, 2, 2][((d % 7) + 7) % 7] }

/// Rare surprises crossing the bar. Positions are a function of time, shared by the director and the renderer.
struct Surprise: Equatable {
    enum Kind: Equatable { case star, balloon, plane, ufoTake, ufoReturn, whale }
    var kind: Kind
    var t: Double = 0               // seconds since it began
    var at: CGFloat = 0             // UFO: the ball's spot
    var length: Double {
        switch kind {
        case .star: return 1.4
        case .balloon: return 26
        case .plane: return 9.5
        case .ufoTake, .ufoReturn: return 6
        case .whale: return 60
        }
    }
    /// Stage x of a balloon (drifting right) or a paper plane (flying left).
    var x: CGFloat {
        switch kind {
        case .balloon: return -20 + 40 * CGFloat(t)
        case .plane: return 1030 - 115 * CGFloat(t)
        case .star: return 760 - 260 * CGFloat(t / 1.4)
        case .ufoTake, .ufoReturn: return at
        case .whale: return 1200 - 23 * CGFloat(t)
        }
    }
}

/// A cat that now and then comes to sleep by the fire, and is Claude's friend.
struct Cat: Equatable {
    enum Phase: Equatable { case walkIn, sleep, walkOut, follow, chase, toTent, inTent }
    var x: CGFloat
    var phase: Phase
    var wag: Double? = nil        // seconds since a tap made it wag its tail
    var dir: CGFloat = -1         // which way it walks
}

/// A marshmallow piece tossed from Claude to the cat.
struct Snack: Equatable { var from: CGFloat; var to: CGFloat; var t: Double }

/// A small bird that lands on the tree and flies off when Claude comes near.
struct Bird: Equatable {
    enum Phase: Equatable { case flyIn, perched, flyAway }
    var phase: Phase
    var k: Double                 // 0...1 through flyIn / flyAway; seconds perched
}

/// Everything about the world that changes over time; carried in `Snapshot` for the renderer.
struct WorldState: Equatable {
    var theme = WorldTheme.village
    var ballX: CGFloat = 140            // on the beach left of the hut
    var ballV: CGFloat = 0
    var ballSpin: CGFloat = 0
    var inside: Prop?              // Claude is in / behind this object (its body is not drawn normally)
    var peek = false               // Claude's face shows (window, canopy, lid, box flap)
    var lit = false                // cottage windows
    var asleep = false             // Claude asleep in `inside` (cottage: lights off, "z" from the chimney; tent: "z" over it)
    var doorOpen = false
    var fireBright = false
    var apple: CGPoint?            // x, height above the ground
    var hop: Hop?                  // Claude hopping into / out of `Hop.prop`
    var reactions: [Prop: Double] = [:]   // seconds since a tap reaction began
    var season = Season.summer
    var night = false
    var reading = false            // Claude reads in the tent with a flashlight (night): the tent glows
    var ballHeld = false           // keepy-uppy: the ball is drawn by Claude's animation, not on the ground
    var marshmallowBurns = false   // this roast catches fire
    var fish: Fish?                // the catch Claude is holding up
    var fishT = 0.0                // seconds since the catch came out of the water
    var cat: Cat?
    var bird: Bird?
    var holiday: Holiday?
    var nest: Int?                 // spring nest stage (0 building, 1 eggs, 2 chicks); drawn in spring only
    var bootPot = false            // the old boot by the door, with a flower in it
    var bootPotT = 99.0            // seconds since it was put there (the flower grows in)
    var snowball: CGPoint?         // winter: x and size (pt) of the snowball Claude rolled
    var surprise: Surprise?
    var ballTaken = false          // the UFO has the ball
    var snack: Snack?
    var claudeX: CGFloat = 500     // where Claude is (the clownfish hides, the scenery reacts)
    var dishBusy = false           // moon: Claude works the radio dish
    var roverX: CGFloat?           // moon rover / sea submarine: out driving, with Claude in it
    var roverDir: CGFloat = 1
    var rocketT: Double?           // moon: seconds into a launch (0-8 up, 8-38 away, 38-44 landing)
    var scanT: Double?             // sea: seconds into a scan of the glowing plants
    var templeGlow = false         // jungle: Claude meditates and the shrine brightens
    var mineT: Double?             // blocks: seconds into digging out the diamond
    var oreBack: Double?           // blocks: seconds until the diamond ore grows back
    var dragonT: Double?           // dungeon: seconds into sneaking up on the dragon
    var swordT: Double?            // dungeon: seconds into pulling at the sword in the stone
    var swordFree = false          // dungeon: this time the sword comes out
    var gazeT: Double?             // dungeon: seconds into gazing into the crystal ball
    var vendT: Double?             // city: seconds since Claude put a coin in the machine
    var arcadeOn = false           // city: Claude is playing
    var slideT: Double?            // desert: seconds into a slide down the dune (crouch at the crest, then down)
    var slideLand: Double?         // desert: seconds since Claude reached the foot of the dune
    var slideTumble = false        // desert: this slide ends in a roll
    var runeT: Double?             // desert: seconds since Claude laid a hand on the first stele
    var runeAwake = false          // desert: this time the steles wake, and every ruin's runes light in turn
    var teaT: Double?              // village: seconds into Claude's tea by the brazier
    var digT: Double?              // pirate: seconds into digging at the X
    var buildT: Double?            // blocks: seconds into adding a block to the little tower
    var towerBlocks = 0            // blocks: how high the little tower stands today (0...3)
    var smeltT: Double?            // blocks: seconds into smelting ore at the furnace
    var incenseT: Double?          // mythic: seconds into Claude offering incense at the shrine
    var zenT: Double?              // mythic: seconds into Claude meditating before the cliff Buddha
    var staffT: Double?            // mythic: seconds into Claude's staff practice
    var clones = false             // mythic: this practice, the hair-clones join in
    var cloudAlt: Double?          // mythic: riding the cloud, 0 on the ground ... 1 up high
    var lootT: Double?             // zone: seconds into searching the supply crates
    var lootRare = 0               // zone: this search turns up something rare (1 a gold chain, 2 a graphics card)
    var benchOn = false            // zone: Claude is at the workbench
    var radioT: Double?            // zone: seconds into Claude at the radio post
    var dropT: Double?             // zone: seconds since an airdrop's canopy opened (it lands at Zone.dropFall)
    var dropOpenT: Double?         // zone: seconds into Claude opening the airdrop
    var dropLooted = false         // zone: this airdrop has been opened
    var dropLoot = 1               // zone: what is in it (1 a gold chain, 2 a graphics card)
    var offerT: Double?            // zone: seconds into Claude leaving an offering at the cultist circle
    var offerRare = false          // zone: this time the circle gives back something precious
    var auroraT: Double?           // alpine: seconds into the aurora that comes after a climb, now and then
    var feedT: Double?             // sea: seconds into Claude feeding the fish
    var feedTurtle = false         // sea: this time a sea turtle comes for its share
    var eggT: Double?              // jungle: seconds into Claude checking the egg in the vat
    var eggHatch = false           // jungle: this time the egg hatches
    var hatched = false            // jungle: the baby dinosaur is about (the vat stands empty)
    var digFind = 0                // pirate: what the dig turns up (0 a shell, 1 a bottle, 2 a chest of gold)
    var lineT = 0.0                // factory: the production line's own clock (it stops while jammed or driven by hand)
    var jammed = false             // factory: the assembler is stuck; the line waits
    var repairT: Double?           // factory: seconds into Claude's repair
    var armT: Double?              // factory: seconds into Claude driving the robot arm
    var loadT: Double?             // factory: seconds into Claude putting ore on the belt
    var oreAt: Double?             // factory: line time when Claude's ore went on the belt
    var botDue: Double?            // factory: line time when the assembler turns out a little robot
    var bot: Bot?                  // factory: the little robot, riding out, following Claude, shipped off in a crate
}

/// A 0.35 s hop into or out of an object (k runs 0...1).
struct Hop: Equatable { var prop: Prop; var k: Double; var entering: Bool }

// MARK: - Drawing (stage points; a 2-pt pixel grid measured up from the ground)

enum Scenery {
    struct Pen {
        let c: CGContext
        let groundY: CGFloat
        func px(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, _ a: CGFloat = 1) {
            c.setFillColor(a < 1 ? rgb(hex).copy(alpha: a)! : rgb(hex))
            c.fill(CGRect(x: x, y: groundY - y - h, width: w, height: h + (y == 0 ? 1 : 0)))   // base reaches below the line
        }
        /// A filled polygon; points are (x, height above the ground).
        func poly(_ pts: [(CGFloat, CGFloat)], _ hex: UInt32, _ a: CGFloat = 1) {
            c.setFillColor(a < 1 ? rgb(hex).copy(alpha: a)! : rgb(hex))
            c.addLines(between: pts.map { CGPoint(x: $0.0, y: groundY - $0.1 + ($0.1 == 0 ? 1 : 0)) })
            c.closePath(); c.fillPath()
        }
    }
    static let claude: UInt32 = 0xD97757, eye: UInt32 = 0x2A1B16
    /// The calm fire's flame and coals: its base never moves, so it stays dim (burn-in).
    static let dimFlameAlpha: CGFloat = 0.5

    /// Objects behind Claude, plus the parts of Claude that show while it is inside something.
    static func drawBack(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        let x0 = bounds.minX
        World.layout = w.theme
        themedBack(p, x0, w, t)
        if let sb = w.snowball, w.season == .winter { p.px(x0 + sb.x - sb.y / 2, 0, sb.y, sb.y, snow, 0.6); p.px(x0 + sb.x - sb.y / 2 - 0.5, sb.y * 0.2, sb.y + 1, sb.y * 0.6, snow, 0.6) }
        if w.bootPot { bootPot(p, x0 + World.potX, w.bootPotT) }
        switch w.holiday {
        case .christmas: xmasTree(p, x0 + World.xmasX, t)
        case .halloween: pumpkin(p, x0 + World.pumpkinX, t)
        case .springFestival: lanterns(p, x0 + World.fixedX[.cottage]! - 32, t)
        default: break
        }
        themedFlyer(p, x0 + World.fixedX[.tree]! - 17, w, t)
        if let cat = w.cat, World.hasPet || w.hatched { themedCritter(p, x0 + cat.x, cat, w.theme, t, doorX: x0 + (World.fixedX[.tent] ?? World.doorX + 11) - 11) }
        if !w.ballHeld && !w.ballTaken && World.hasBall {
            themedBall(p, x0 + w.ballX - 3.5, w, lift: ufoLift(w))
        }
        if let sn = w.snack {                                                  // a marshmallow piece arcs to the cat
            let k = CGFloat(min(1, sn.t / 0.8))
            p.px(x0 + sn.from + (sn.to - sn.from) * k, 14 * 4 * k * (1 - k) + 4, 2, 2, 0xF4F1EA)
        }
        if let a = w.apple { p.px(x0 + a.x - 1.5, a.y, 3, 3, fruitColor(w.theme)) }
    }

    /// Layers in front of Claude (Claude hiding behind the bush).
    static func drawFront(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        if w.inside == .hedge && World.has(.hedge) {
            themedHide(p, bounds.minX + World.fixedX[.hedge]!, w, t)
        }
        if w.theme == .pirate { shipHull(p, bounds.minX + World.fixedX[.ship]!, w, t) }   // hides Claude's feet on deck
        if let s = w.surprise { surprise(p, bounds.minX, s, w, t) }   // in the sky, in front of Claude
        if w.theme.hasSeasons { weather(p, bounds, w, t) } else { themedWeather(p, bounds, w, t) }
    }

    /// A little shake that dies down over `dur` seconds after a tap.
    static func shake(_ w: WorldState, _ prop: Prop, dur: Double = 0.5) -> CGFloat {
        guard let r = w.reactions[prop], r < dur else { return 0 }
        return CGFloat(sin(r * 40) * 1.5 * (1 - r / dur))
    }

    static func face(_ p: Pen, _ x: CGFloat, _ y: CGFloat, w: CGFloat = 10, h: CGFloat = 5) {
        p.px(x, y, w, h, claude)
        p.px(x + w * 0.15, y + h * 0.3, 1.8, 2, eye); p.px(x + w * 0.62, y + h * 0.3, 1.8, 2, eye)
    }

    static let snow: UInt32 = 0xD8DEE6

    /// Falling snow (winter): a few slow flakes over the whole bar, dim.
    static func weather(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        if w.holiday == .newYear { fireworks(p, b, t) }
        guard w.season == .winter else { return }
        for i in 0..<14 {
            let fx = (CGFloat(i) * 71.3 + CGFloat(t * (6 + Double(i % 3)))).truncatingRemainder(dividingBy: b.width)
            let u = (t * 0.07 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + fx + CGFloat(sin(t + Double(i)) * 2), 29 * CGFloat(1 - u), 1, 1, snow, 0.5)
        }
    }

    /// The spring nest on the left of the canopy: twigs, then two eggs, then two chicks begging.
    static func nest(_ p: Pen, _ x: CGFloat, _ stage: Int, _ t: Double) {
        if stage >= 1 {
            for (i, ex) in [x + 6, x + 9].enumerated() {
                if stage == 1 { p.px(ex, 20.5, 2, 2, 0xBFE0EA) }
                else {                                                      // chicks: heads up, beaks open in turn
                    let up = CGFloat(Int(t * 3 + Double(i)) % 2) * 0.8
                    p.px(ex, 20.5 + up, 2.2, 2.2, 0x9A8A70); p.px(ex + 0.6, 22.7 + up, 1, 0.8, 0xE8A23D)
                }
            }
        }
        p.px(x + 4, 19, 9, 2, 0x6B4B33); p.px(x + 5, 18.5, 7, 0.8, 0x5A3E2A)   // the cup of twigs
        if stage == 0 { p.px(x + 12, 20.5, 3, 0.6, 0x7A5A3C) }                  // still a stray twig
    }

    /// The old boot from the river, by the door, with a flower growing in (over 8 s after it is put down).
    static func bootPot(_ p: Pen, _ x: CGFloat, _ age: Double) {
        p.px(x - 3, 0, 4, 6, 0x5A3E2A); p.px(x - 3, 0, 7, 2.5, 0x5A3E2A); p.px(x - 3, 5, 4, 1, 0x3A281C)
        let g = CGFloat(min(1, age / 8))
        p.px(x - 1.5, 6, 0.8, 5 * g, 0x4E7D3A)
        if g > 0.6 { p.px(x - 2.5, 6 + 5 * g, 3, 2, 0xE88FA6); p.px(x - 1.5, 6.5 + 5 * g, 1, 1, 0xF2C14E) }
        if g > 0.3 { p.px(x - 0.5, 8, 2, 1, 0x5E9A45) }
    }

    /// Christmas: a little tree with lights that take turns (no pixel stays lit for long) and a star.
    static func xmasTree(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x - 1, 0, 2, 3, 0x5A3E2A)
        for (i, hw) in [7, 5.5, 4, 2.5].enumerated() { p.px(x - hw, 3 + CGFloat(i) * 3.5, hw * 2, 4, i % 2 == 0 ? 0x2F5A2E : 0x356634) }
        p.px(x - 1, 17, 2, 2, 0xF2C14E, 0.8)
        let lights: [(CGFloat, CGFloat)] = [(-5, 4), (3, 5), (-2, 8), (4, 9), (-3, 12), (1, 14), (5, 4.5), (-1, 6)]
        let cols: [UInt32] = [0xE8665C, 0xF2C14E, 0x6FB7E8, 0x8FD18F]
        let step = Int(t * 2.5)
        for (i, l) in lights.enumerated() where (i + step) % 3 != 0 { p.px(x + l.0, l.1, 1.2, 1.2, cols[(i + step) % cols.count], 0.9) }
    }

    /// Halloween: a carved pumpkin with a flickering face.
    static func pumpkin(_ p: Pen, _ x: CGFloat, _ t: Double) {
        p.px(x - 4, 0, 8, 6, 0xD9742B); p.px(x - 5, 1, 10, 4, 0xD9742B); p.px(x - 0.5, 6, 1.5, 1.5, 0x4E7D3A)
        let f = 0.6 + 0.3 * CGFloat(abs(sin(t * 9)))
        p.px(x - 3, 3.5, 1.5, 1.2, 0xF7D06B, f); p.px(x + 1.5, 3.5, 1.5, 1.2, 0xF7D06B, f); p.px(x - 2, 1.5, 4, 1, 0xF7D06B, f)
    }

    /// Spring Festival: two red lanterns under the eaves, swaying a little.
    static func lanterns(_ p: Pen, _ x: CGFloat, _ t: Double) {
        for (i, lx) in [x + 2, x + 60].enumerated() {
            let sw = CGFloat(sin(t * 1.5 + Double(i))) * 0.6
            p.px(lx + sw, 14, 0.6, 2, 0x5A3E2A)
            p.px(lx - 2 + sw, 10, 5, 4, 0xC8302A); p.px(lx - 1.5 + sw, 10.5, 4, 3, 0xE8463D, 0.8)
            p.px(lx - 0.5 + sw, 8, 1, 2, 0xF2C14E)
        }
    }

    /// New Year: fireworks over the river, one burst every 2.2 s at changing spots and colours.
    static func fireworks(_ p: Pen, _ b: CGRect, _ t: Double) {
        let n = Int(t / 2.2), u = t / 2.2 - Double(n)
        let cx = b.minX + 560 + CGFloat((n * 97) % 200), cy: CGFloat = 18 + CGFloat((n * 31) % 7)
        let col: UInt32 = [0xE8665C, 0xF2C14E, 0x6FB7E8, 0xB28BE0, 0x8FD18F][n % 5]
        if u < 0.3 { p.px(cx, cy * CGFloat(u / 0.3), 1, 2, 0xF7D06B, 0.8) }
        else {
            let k = CGFloat((u - 0.3) / 0.7), r = 2 + 9 * k
            for j in 0..<10 {
                let a = Double(j) / 10 * 2 * .pi
                p.px(cx + r * CGFloat(cos(a)), cy + r * CGFloat(sin(a)) * 0.7 - 2 * k * k, 1.2, 1.2, col, 1 - k)
            }
        }
    }

    /// How high the UFO's beam has lifted the ball (0 when no UFO).
    static func ufoLift(_ w: WorldState) -> CGFloat {
        guard let s = w.surprise else { return 0 }
        switch s.kind {
        case .ufoTake: return CGFloat(seg(s.t, 2, 4)) * 20
        case .ufoReturn: return 20 * CGFloat(1 - seg(s.t, 2, 3.5))
        default: return 0
        }
    }

    static func surprise(_ p: Pen, _ x0: CGFloat, _ s: Surprise, _ w: WorldState, _ t: Double) {
        let x = x0 + s.x
        switch s.kind {
        case .star:                                                         // a shooting star with a fading tail
            let k = CGFloat(s.t / s.length), y = 28 - 8 * k
            for j in 0..<6 { p.px(x + CGFloat(j) * 4, y + CGFloat(j) * 0.9, 2, 1, 0xF4F1EA, (1 - k) * (1 - CGFloat(j) / 6)) }
        case .balloon:
            let y = 23 + CGFloat(sin(s.t * 1.3))   // floats just above Claude
            p.px(x - 2.5, y, 5, 6, 0xD8403A); p.px(x - 2, y + 0.5, 4, 5, 0xE8564C); p.px(x - 1, y + 4, 1.2, 1.2, 0xF4A8A0)
            for j in 0..<5 { p.px(x + CGFloat(sin(s.t * 3 + Double(j))) * 0.6, y - 1 - CGFloat(j) * 1.3, 0.6, 1.3, 0xC9C4BD, 0.8) }
        case .plane:
            let y = 19 + CGFloat(sin(s.t * 2.2)) * 3
            p.poly([(x, y), (x + 8, y + 2.5), (x + 8, y - 0.5)], 0xF4F1EA)
            p.poly([(x + 2, y + 0.3), (x + 8, y - 0.5), (x + 6, y - 2)], 0xC9C4BD)
        case .whale: break                                                  // drawn behind Claude, by its world
        case .ufoTake, .ufoReturn:
            let down = s.kind == .ufoTake ? CGFloat(seg(s.t, 0, 2) - seg(s.t, 4, 6)) : CGFloat(seg(s.t, 0, 2) - seg(s.t, 3.5, 5.5))
            let y = 40 - 14 * down, beamOn = (s.kind == .ufoTake && s.t > 1.8 && s.t < 4.2) || (s.kind == .ufoReturn && s.t > 1.8 && s.t < 3.7)
            if beamOn { p.poly([(x - 2, y - 1), (x + 2, y - 1), (x + 6, 0), (x - 6, 0)], 0x9FE89A, 0.3) }
            p.px(x - 7, y, 14, 2, 0x8A9096); p.px(x - 4, y + 2, 8, 2, 0x6FB7E8, 0.8); p.px(x - 9, y + 0.5, 18, 1, 0x6E747A)
            for j in 0..<3 { p.px(x - 6 + CGFloat(j) * 5, y - 0.5, 1.5, 1, [0xF2C14E, 0xE8665C, 0x8FD18F][(j + Int(t * 4)) % 3]) }
        }
    }
}
