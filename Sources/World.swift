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
    // Each world has its own places. The riverside, read left to right: a hedge, the football field with the ball,
    // home about a third along (apple tree, cottage), open ground where Claude works, the river with a plank
    // bridge, then the camp (tent, campfire). The other worlds keep the hiding spot, the tall thing (.tree) and the
    // home (.cottage), and bring only what suits them.
    // ponytail: one active layout (set by the director and the renderer each frame); pass the theme through if two
    // worlds ever need to be laid out at the same time.
    static var layout = WorldTheme.riverside
    private static let layouts: [WorldTheme: [Prop: CGFloat]] = [
        .riverside: [.hedge: 40, .tree: 270, .cottage: 345, .river: 650, .tent: 795, .campfire: 915],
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
        .reclaimed: [.hedge: 40, .tree: 150, .cottage: 290],
        .cursed: [.hedge: 40, .tree: 160, .cottage: 235],
    ]
    /// Centre x (stage points) of the fixed objects in the current world.
    static var fixedX: [Prop: CGFloat] { layouts[layout]! }
    static func has(_ p: Prop) -> Bool { p == .ball ? hasBall : fixedX[p] != nil }
    /// Worlds with a ball to play with.
    static var hasBall: Bool { [.riverside, .pirate].contains(layout) }
    /// Worlds with a pet friend that naps by the warm spot (the others looked out of place).
    static var hasPet: Bool { [.riverside, .pirate, .alpine, .zone, .mythic, .reclaimed].contains(layout) }
    /// Worlds where a tap on the tall thing drops something to eat.
    static var hasFruit: Bool { ![.ocean, .cyber, .desert, .factory, .alpine, .zone, .mythic, .cursed, .reclaimed].contains(layout) }
    /// Worlds with a real fire to roast a marshmallow on.
    static var hasFire: Bool { [.riverside, .pirate, .jungle, .alpine].contains(layout) }   // the village brazier only holds a teapot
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
        case .reclaimed: w[.hedge] = 50; w[.tree] = 34
        case .cursed: w[.hedge] = 40; w[.tree] = 14
        default: break
        }
        return w
    }
    static var doorX: CGFloat { fixedX[.cottage]! - (layout == .ocean ? 0 : 15) }  // the home's door: on its left side; the sea station's hatch is in the middle
    static let snowmanX: CGFloat = 215                    // winter only, between the football field and the tree
    static var catX: CGFloat { layout == .reclaimed ? 862 : layout == .mythic ? fixedX[.cottage]! - 60 : layout == .zone ? 645 : fixedX[.campfire].map { min(975, $0 + 45) } ?? 965 }   // where the cat sleeps (the lab mouse: by the empty cage)
    static var xmasX: CGFloat { fixedX[.cottage]! + 50 }  // Christmas tree, right of the home
    static var pumpkinX: CGFloat { fixedX[.cottage]! - 45 }   // Halloween, left of the home
    static var potX: CGFloat { fixedX[.cottage]! - 29 }   // the boot flower pot, left of the door
    /// The diamond ore's centre in the block world: low on the mine's left slope, where Claude can reach it.
    static var diamondX: CGFloat { fixedX[.mine]! - 55 + 15 }   // column 1 of the double-size hill
    static var fishX: CGFloat { layout == .pirate ? fixedX[.ship]! + 14 : fixedX[.river]! - 16 }   // the bridge's left third; on the island, the ship's bow
    static var hidingPlaces: [Prop] { [.cottage, .tree, .hedge, .tent].filter { fixedX[$0] != nil } }
    static let minX: CGFloat = 20
    /// The right end Claude may walk to: on the island, the end of the ship's deck (the rest is open sea).
    static var maxX: CGFloat { layout == .pirate ? fixedX[.ship]! + 22 : layout == .cursed ? Cursed.cliffX - 12 : 984 }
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
    case riverside, moon, ocean, pirate, village, jungle, cyber, blocks, dungeon, desert, factory, alpine, zone, mythic, cursed, reclaimed
    var title: String {
        switch self {
        case .riverside: return "Riverside home"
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
        case .reclaimed: return "Reclaimed city"
        case .cursed: return "Cursed island"
        }
    }
    /// Only these worlds turn through the four seasons; the others keep one look.
    var hasSeasons: Bool { self == .riverside || self == .village }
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
    var theme = WorldTheme.riverside
    var ballX: CGFloat = 140            // on the football field left of the tree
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
    var guitarT: Double?           // reclaimed city: seconds into Claude playing the guitar on the porch
    var workT: Double?             // reclaimed city: seconds into Claude at the workbench
    var medT: Double?              // reclaimed city: seconds into Claude making a med kit
    var throwT: Double?            // reclaimed city: seconds into Claude sneaking and throwing a bottle
    var bookT: Double?             // reclaimed city: seconds into Claude reading the joke book
    var palletAt: CGFloat?         // reclaimed city: where the pallet is while Claude rides it across the water
    var palletRide = false         // reclaimed city: Claude is standing on the pallet
    var palletRight = false        // reclaimed city: the pallet was left on the right-hand side of the water
    var giraffeT: Double?          // reclaimed city: seconds since a giraffe came into the park
    var carouselT: Double?         // reclaimed city: seconds since the carousel's lights came on
    var chuteT: Double?            // cursed island: seconds into Claude's ride down the glass chute
    var depositT: Double?          // cursed island: seconds into Claude pouring cells into the tank
    var tankFill = 0.5             // cursed island: how full the tank of cells is, 0 ... 1
    var tankFrom = 0.5             // cursed island: how full it was before this deposit
    var forgeT: Double?            // cursed island: seconds into Claude at the anvil
    var doorBreakT: Double?        // cursed island: seconds since Claude kicked the door in
    var scrollT: Double?           // cursed island: seconds into Claude taking the scroll
    var scrollKind = 0             // cursed island: its colour (red, violet, green)
    var skullT: Double?            // cursed island: seconds since the skeleton's skull began to turn
    var flaskT: Double?            // cursed island: seconds into Claude filling a flask at the fountain
    var chestT: Double?            // cursed island: seconds since the cursed chest turned up
    var chestOpenT: Double?        // cursed island: seconds since Claude began opening it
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
        if w.theme == .riverside { riversideBack(p, x0, w, t) } else { themedBack(p, x0, w, t) }
        if w.bootPot { bootPot(p, x0 + World.potX, w.bootPotT) }
        switch w.holiday {
        case .christmas: xmasTree(p, x0 + World.xmasX, t)
        case .halloween: pumpkin(p, x0 + World.pumpkinX, t)
        case .springFestival: lanterns(p, x0 + World.fixedX[.cottage]! - 32, t)
        default: break
        }
        if w.theme == .riverside {
            bird(p, x0 + World.fixedX[.tree]! - 17, w, t)
            if let cat = w.cat { self.cat(p, x0 + cat.x, cat, t, tentX: x0 + World.fixedX[.tent]!) }
        } else {
            themedFlyer(p, x0 + World.fixedX[.tree]! - 17, w, t)
            if let cat = w.cat, World.hasPet || w.hatched { themedCritter(p, x0 + cat.x, cat, w.theme, t, doorX: x0 + (World.fixedX[.tent] ?? World.doorX + 11) - 11) }
        }
        if !w.ballHeld && !w.ballTaken && World.hasBall {
            if w.theme == .riverside { ball(p, x0 + w.ballX - 3.5, w, lift: ufoLift(w)) } else { themedBall(p, x0 + w.ballX - 3.5, w, lift: ufoLift(w)) }
        }
        if let sn = w.snack {                                                  // a marshmallow piece arcs to the cat
            let k = CGFloat(min(1, sn.t / 0.8))
            p.px(x0 + sn.from + (sn.to - sn.from) * k, 14 * 4 * k * (1 - k) + 4, 2, 2, 0xF4F1EA)
        }
        if let a = w.apple { p.px(x0 + a.x - 1.5, a.y, 3, 3, fruitColor(w.theme)) }
    }

    /// The riverside world (the first one): hedge, apple tree, cottage, river and bridge, tent, campfire.
    static func riversideBack(_ p: Pen, _ x0: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x0, -1, 1004, 1, 0x788C5D, 0.35)                              // ground line
        if w.inside != .hedge { bush(p, x0 + World.fixedX[.hedge]! - 16, w, .hedge) }
        if w.season == .winter { snowman(p, x0 + World.snowmanX) }
        if let sb = w.snowball, w.season == .winter { p.px(x0 + sb.x - sb.y / 2, 0, sb.y, sb.y, snow, 0.6); p.px(x0 + sb.x - sb.y / 2 - 0.5, sb.y * 0.2, sb.y + 1, sb.y * 0.6, snow, 0.6) }
        tree(p, x0 + World.fixedX[.tree]! - 17, w, t)
        if w.season == .spring, let n = w.nest { nest(p, x0 + World.fixedX[.tree]! - 17, n, t) }
        cottage(p, x0 + World.fixedX[.cottage]! - 32, w, t)
        river(p, x0 + World.fixedX[.river]!, w, t)
        tent(p, x0 + World.fixedX[.tent]!, w, t)
        campfire(p, x0 + World.fixedX[.campfire]!, w, t)
    }

    /// Layers in front of Claude (Claude hiding behind the bush).
    static func drawFront(_ c: CGContext, bounds: CGRect, groundY: CGFloat, world w: WorldState, t: Double) {
        let p = Pen(c: c, groundY: groundY)
        if w.inside == .hedge && World.has(.hedge) {
            if w.theme == .riverside { bush(p, bounds.minX + World.fixedX[.hedge]! - 16, w, .hedge) }
            else { themedHide(p, bounds.minX + World.fixedX[.hedge]!, w, t) }
        }
        if w.theme == .pirate { shipHull(p, bounds.minX + World.fixedX[.ship]!, w, t) }   // hides Claude's feet on deck
        if w.theme == .cursed { curseWisp(p, bounds.minX + Cursed.chestX, w.chestOpenT, front: true) }   // the curse, passing in front of Claude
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

    static func cottage(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        if w.inside == .cottage && (w.lit || w.asleep) {
            for i in 0..<3 {   // puffs drift up and to the right, staying under the top edge
                let u = (t * 0.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let sx = x + 45 + CGFloat(u * 10), sy = 24.5 + CGFloat(u * 3.5), a = CGFloat(1 - u) * 0.8
                if w.asleep {   // a pixel "z"
                    p.px(sx, sy + 2, 3, 0.8, 0xC9C4BD, a); p.px(sx + 1, sy + 1, 1, 1, 0xC9C4BD, a); p.px(sx, sy, 3, 0.8, 0xC9C4BD, a)
                } else {
                    p.px(sx, sy, 4, 2, 0x8E8A86, a)
                }
            }
        }
        let roof: [(CGFloat, CGFloat)] = [(0, 64), (4, 56), (8, 48), (12, 40), (16, 32), (20, 24)]
        for (i, r) in roof.enumerated() { p.px(x + r.0, 16 + CGFloat(i) * 2, r.1, 2, i % 2 == 0 ? 0x7A3B2E : 0x8C4636) }
        p.px(x + 44, 18, 6, 6, 0x5A4A42); p.px(x + 43, 23, 8, 1.5, 0x4A3C35)   // chimney over the roof, top at 24.5 pt
        if w.season == .winter {                                                 // snow on the roof (dim: burn-in)
            for (i, r) in roof.enumerated() where i % 2 == 1 { p.px(x + r.0 + 1, 17 + CGFloat(i) * 2, r.1 - 2, 1, snow, snowA) }
            p.px(x + 20, 27, 24, 1, snow, snowA); p.px(x + 43, 24.5, 8, 1, snow, snowA)
        }
        for row in 0..<4 {                                                   // block walls, running bond, straight sides
            for col in 0..<8 {
                let bx = x + 4 + CGFloat(col) * 8 - (row % 2 == 0 ? 0 : 4)    // odd rows start with a half block
                let l = max(bx, x + 4), r = min(bx + 8, x + 60)
                if r <= l { continue }
                p.px(l, CGFloat(row) * 4, r - l, 4, (row + col) % 2 == 0 ? 0x6B5A48 : 0x5E4F40)
            }
        }
        let dx = shake(w, .cottage)
        p.px(x + 12 + dx, 0, 10, 13, w.doorOpen ? 0x1A1210 : 0x4A3020)
        if !w.doorOpen { p.px(x + 19 + dx, 6, 2, 2, 0xC9A25A) }
        for wx in [x + 30, x + 44] {
            p.px(wx, 6, 10, 8, 0x2B2622)
            p.px(wx + 1, 7, 8, 6, w.lit ? 0xF2C14E : 0x1C2430, w.lit ? 0.85 : 1)
            p.px(wx + 4.5, 7, 1, 6, 0x2B2622); p.px(wx + 1, 9.5, 8, 1, 0x2B2622)
        }
        if w.inside == .cottage && w.peek { face(p, x + 31, 7, w: 8, h: 5) }
    }

    static func tree(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ t: Double) {
        p.px(x + 14, 0, 6, 13, 0x5A3E2A); p.px(x + 15, 0, 2, 13, 0x6B4B33)
        let dx = shake(w, .tree, dur: 0.6)
        let canopy: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(0, 11, 34, 8), (3, 19, 28, 5), (8, 24, 18, 4),
                                                              (4, 15, 8, 4), (20, 20, 8, 3), (12, 25, 6, 2)]
        let palette: [UInt32]
        switch w.season {
        case .spring: palette = [0x3A6A36, 0x427A3C, 0x4A8642, 0x5A9650, 0x5A9650, 0x64A058]
        case .summer: palette = [0x2F5A2E, 0x356634, 0x3C7038, 0x45803F, 0x45803F, 0x4E8E46]
        case .autumn: palette = [0x8A4A22, 0xA35A26, 0xB8702E, 0xC98A34, 0xC98A34, 0xD9A040]
        case .winter: palette = []
        }
        if w.season == .winter {                                  // bare branches forking up from the trunk, snow on top
            p.px(x + 15.5 + dx, 13, 3, 11, 0x5A3E2A)
            let limbs: [(CGFloat, CGFloat, CGFloat, CGFloat, Int)] = [   // start x, start y, step x, step y, steps
                (14, 13, -2.6, 1.8, 5), (19, 14, 2.6, 1.6, 5), (15.5, 19, -2, 1.8, 4), (18, 20, 2, 1.6, 4), (17, 23, 0.6, 1.6, 2)]
            for (sx, sy, stx, sty, n) in limbs {
                for k in 0..<n { p.px(x + sx + stx * CGFloat(k) + dx, sy + sty * CGFloat(k), 2.4, 1.5, 0x5A3E2A) }
                let ex = x + sx + stx * CGFloat(n - 1) + dx, ey = sy + sty * CGFloat(n - 1)
                p.px(ex - 0.5, ey + 1.5, 3.4, 1, snow, snowA)
            }
        } else {
            for (i, cp) in canopy.enumerated() { p.px(x + cp.0 + dx, cp.1, cp.2, cp.3, palette[i]) }
        }
        switch w.season {
        case .spring:                                             // blossom, and a petal drifting down now and then
            for (bx, by) in [(5, 17), (13, 21), (24, 18), (18, 26), (9, 13), (28, 14)] as [(CGFloat, CGFloat)] {
                p.px(x + bx + dx, by, 2, 2, 0xF2B8C8)
            }
            drift(p, x + 10, t, 0xF2B8C8)
        case .summer:
            p.px(x + 26 + dx, 13, 3, 3, 0xC8463D); p.px(x + 7 + dx, 21, 3, 3, 0xC8463D)
        case .autumn:
            p.px(x + 26 + dx, 13, 3, 3, 0xC8463D)
            drift(p, x + 8, t, 0xD9862E)
        case .winter:
            if let r = w.reactions[.tree], r < 0.8 {               // a shake knocks a little snow off
                for i in 0..<5 { p.px(x + 6 + CGFloat(i) * 5, 18 - CGFloat(r) * 22 + CGFloat(i % 2) * 2, 1.5, 1.5, snow, 0.7 * (1 - CGFloat(r / 0.8))) }
            }
        }
        if w.inside == .tree && w.peek { face(p, x + 12 + dx, 16) }
    }

    /// One leaf or petal at a time drifting from the canopy down to the ground (6 s cycle, 3 s falling).
    static func drift(_ p: Pen, _ x: CGFloat, _ t: Double, _ col: UInt32) {
        let u = t.truncatingRemainder(dividingBy: 6) / 3
        guard u < 1 else { return }
        p.px(x + CGFloat(u * 18 + sin(u * 9) * 3), 14 * CGFloat(1 - u), 2, 1.5, col, 0.9)
    }

    static let snow: UInt32 = 0xD8DEE6, snowA: CGFloat = 0.55     // dim, so static snow is safe for the OLED

    static func snowman(_ p: Pen, _ x: CGFloat) {
        p.px(x - 5, 0, 10, 7, snow, 0.6); p.px(x - 4, 7, 8, 1, snow, 0.6)
        p.px(x - 3.5, 8, 7, 6, snow, 0.6)
        p.px(x - 1.5, 10.5, 1, 1, 0x2A2420); p.px(x + 0.5, 10.5, 1, 1, 0x2A2420); p.px(x + 1, 9.5, 2, 0.8, 0xE8863D)
        p.px(x - 4, 14, 8, 1, 0x3A3A3A); p.px(x - 2.5, 15, 5, 3, 0x3A3A3A)              // hat
        p.px(x - 9, 9, 5, 0.8, 0x5A3E2A); p.px(x + 4, 10, 5, 0.8, 0x5A3E2A)             // twig arms
    }

    /// Falling snow (winter): a few slow flakes over the whole bar, dim.
    static func weather(_ p: Pen, _ b: CGRect, _ w: WorldState, _ t: Double) {
        if w.holiday == .newYear { fireworks(p, b, t) }
        if w.season == .summer && w.theme != .village {                // fireflies over the river and the camp (the village has dragonflies)
            for i in 0..<6 {
                let fx = 600 + CGFloat(i) * 52 + CGFloat(sin(t * 0.7 + Double(i) * 2)) * 14
                let fy = 6 + CGFloat(i % 3) * 5 + CGFloat(sin(t * 1.3 + Double(i))) * 3
                let a = CGFloat(max(0, sin(t * 2.1 + Double(i) * 1.7)))
                p.px(b.minX + fx, fy, 1.2, 1.2, 0xE8F27A, 0.85 * a); p.px(b.minX + fx - 0.6, fy - 0.6, 2.4, 2.4, 0xE8F27A, 0.18 * a)
            }
        }
        guard w.season == .winter else { return }
        for i in 0..<14 {
            let fx = (CGFloat(i) * 71.3 + CGFloat(t * (6 + Double(i % 3)))).truncatingRemainder(dividingBy: b.width)
            let u = (t * 0.07 + Double(i) * 0.137).truncatingRemainder(dividingBy: 1)
            p.px(b.minX + fx + CGFloat(sin(t + Double(i)) * 2), 29 * CGFloat(1 - u), 1, 1, snow, 0.5)
        }
    }

    /// The bird on the tree: flies in from the left, perches on the canopy's right shoulder, flies off up and right.
    static func bird(_ p: Pen, _ treeX: CGFloat, _ w: WorldState, _ t: Double) {
        guard let b = w.bird else { return }
        let perch = (treeX + 31, CGFloat(19))
        var bx = perch.0, by = perch.1, flap = false
        switch b.phase {
        case .flyIn:
            let k = CGFloat(power2Out(b.k)); bx = perch.0 - 120 * (1 - k); by = perch.1 + 9 * (1 - k) * (1 - k) + 2 * sin(k * .pi)
            flap = true
        case .perched:
            if Int(b.k * 2) % 3 == 2 { by += 0 }                  // a peck now and then
        case .flyAway:
            let k = CGFloat(b.k * b.k); bx = perch.0 + 90 * k; by = perch.1 + 14 * k
            flap = true
        }
        let up = flap && Int(t * 12) % 2 == 0
        p.px(bx, by, 4, 2.5, 0x6A5A4A); p.px(bx + 3, by + 1.5, 2, 2, 0x6A5A4A)            // body, head
        p.px(bx + 5, by + 2, 1, 0.8, 0xE8A23D)                                           // beak
        if w.season == .spring && w.nest == 0 && b.phase != .flyAway { p.px(bx + 5.5, by + 1.6, 4, 0.6, 0x7A5A3C) }   // a twig
        p.px(bx + 4, by + 2.5, 0.8, 0.8, 0x1A1410)                                       // eye
        p.px(bx - 1.5, by + 0.5, 2, 1, 0x5A4A3A)                                         // tail
        p.px(bx + 0.5, by + (up ? 2.5 : 0.5), 2.5, up ? 2 : 1.2, 0x8A7A68)               // wing
        if b.phase == .perched { p.px(bx + 1, by - 1, 0.6, 1, 0xE8A23D); p.px(bx + 2.5, by - 1, 0.6, 1, 0xE8A23D) }
    }

    /// The cat: walks, curls up by the fire (breathing), wags its tail when tapped; in the tent only its tail shows.
    static func cat(_ p: Pen, _ x: CGFloat, _ cat: Cat, _ t: Double, tentX: CGFloat) {
        let fur: UInt32 = 0x8A8278, dark: UInt32 = 0x5E5852
        let wag = cat.wag.map { $0 < 1.2 ? CGFloat(sin($0 * 14)) * 2 : 0 } ?? 0
        switch cat.phase {
        case .inTent:                                                       // a tail out of the doorway
            p.px(tentX - 6, 0.5 + max(0, wag), 4, 1.2, fur); p.px(tentX - 7, 1, 1.5, 2 + max(0, wag), fur)
        case .sleep:
            let br = CGFloat(sin(t * 2.2)) * 0.3
            p.px(x - 6, 0, 12, 4 + br, fur); p.px(x - 5, 4 + br, 10, 1, fur)             // curled body
            p.px(x - 2, 1, 1.2, 3, dark); p.px(x + 1.5, 1, 1.2, 3, dark)                  // stripes
            p.px(x + 4, 0, 4, 4, fur); p.px(x + 4.5, 4, 1, 1, fur); p.px(x + 6.5, 4, 1, 1, fur)   // head, ears
            p.px(x + 5, 2, 2.5, 0.6, dark)                                                // closed eyes
            p.px(x - 9, 0.5 + max(0, wag), 4, 1.2, fur); p.px(x - 10, 1 + max(0, wag) * 1.5, 1.5, 1.5, fur)   // tail
        default:
            let step = Int(t * 8) % 2 == 0, dir = cat.dir
            p.px(x - 5, 3, 10, 3.5, fur)
            for (i, lx) in [x - 4, x - 1.5, x + 1.5, x + 4].enumerated() { p.px(lx - 0.5, (i % 2 == 0) == step ? 0.6 : 0, 1.2, 3, fur) }
            let hx = dir < 0 ? x - 8 : x + 4
            p.px(hx, 5, 4, 3.5, fur); p.px(hx + 0.5, 8.5, 1, 1, fur); p.px(hx + 2.5, 8.5, 1, 1, fur)
            p.px(hx + (dir < 0 ? 0.8 : 2.2), 6.5, 0.8, 0.8, 0x2A2420)
            p.px(dir < 0 ? x + 5 : x - 6, 6 + max(0, wag) * 0.5, 1.2, 4, fur)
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

    /// Flame silhouettes, bottom row first (2 pt rows): (width, x offset). The two base rows are the same in every
    /// frame so the fire sits still and only the tip licks around.
    private static let flameFrames: [[(CGFloat, CGFloat)]] = [   // calm: small tip sway, same base and height
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, 0.5), (4, 0.5), (2, 0.5)],
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, 0), (4, 0), (2, 0)],
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, -0.5), (4, -0.5), (2, -0.5)],
        [(12, 0), (12, 0), (11, 0), (9, 0), (8, 0), (6, 0), (4, 0), (2, 0)],
    ]
    static let flameFPS = 3.0

    /// Campfire: stones, two logs crossed in an X with their ends sticking out, a tapering flame with a hot golden
    /// base (4 silhouette frames at 3 fps, only the tip sways a little) and a spark now and then.
    static func campfire(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let bright = w.fireBright || (w.reactions[.campfire] ?? 9) < 1.0
        let a: CGFloat = bright ? 1 : dimFlameAlpha
        p.px(cx - 16, -1, 32, 1.5, 0xE8663D, bright ? 0.35 : 0.2)                    // ember glow on the ground
        // crossed logs (stepped diagonals) whose outer ends show either side of the flame
        for i in 0..<8 {
            let k = CGFloat(i)
            p.px(cx - 15 + k * 3, k * 0.9, 4, 2.4, i % 2 == 0 ? 0x5A3E2A : 0x6B4B33)
            p.px(cx + 11 - k * 3, k * 0.9, 4, 2.4, i % 2 == 0 ? 0x6B4B33 : 0x5A3E2A)
        }
        p.px(cx - 16, 0.6, 2, 1.6, 0x8A6A4A); p.px(cx + 14, 0.6, 2, 1.6, 0x8A6A4A)     // cut log ends
        let f = Int(t * flameFPS) % flameFrames.count
        for (i, row) in flameFrames[f].enumerated() {                                  // outer -> mid -> core
            let y = 3 + CGFloat(i) * 2
            p.px(cx - row.0 / 2 + row.1, y, row.0, 2, 0xD9532B, a)
            if row.0 >= 6 { p.px(cx - (row.0 - 3) / 2 + row.1, y, row.0 - 3, 2, 0xF2A33C, a) }
            if i < 3 { p.px(cx - (row.0 - 7) / 2 + row.1, y, row.0 - 7, 2, 0xF7D06B, a) }
        }
        p.px(cx - 3, 1.2, 2, 1.2, 0xF7D06B, a); p.px(cx + 2, 1.2, 2, 1.2, 0xF2A33C, a)    // glowing coals
        for (sx, sw, sh, col) in [(-19, 5, 3, 0x55524D), (-24, 4, 2, 0x68645E), (14, 5, 3, 0x68645E), (19, 4, 2, 0x55524D)] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
            p.px(cx + sx, 0, sw, sh, col)                                              // stones around the fire
        }
        let period = bright ? 1.2 : 4.0                                                // a spark now and then
        let u = (t.truncatingRemainder(dividingBy: period)) / period
        if bright || u < 0.5 {
            let k = CGFloat(bright ? u : u * 2)
            p.px(cx + CGFloat(sin(t * 5)) * 3, 21 + k * 6, 1.2, 1.2, 0xF7D06B, 1 - k)
        }
    }

    /// The river, with a plank bridge on posts across it (the deck height matches World.lift).
    static func river(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let half = World.width[.river]! / 2, x = cx - half, wd = half * 2
        p.px(x - 4, 0, wd + 8, 3, 0x24476A); p.px(x, 0.3, wd, 2.7, 0x2E6A9E)              // water, banks slope in
        for i in 0..<5 {                                                                 // drifting glints
            let gx = (CGFloat(i) * 21 + CGFloat(t * 6)).truncatingRemainder(dividingBy: wd)
            p.px(x + gx, 1.6, 5, 0.8, 0x8FC1E8, 0.8)
        }
        if let r = w.reactions[.river], r < 1.2 {                                       // ripple + a leaping fish
            let k = CGFloat(r / 1.2), rw = 8 + 30 * k
            p.px(cx + 20 - rw / 2, 3, rw, 0.8, 0x9CC6E8, 0.8 * (1 - k))
            let jump = CGFloat(sin(Double(k) * .pi) * 9)
            p.px(cx + 30 - CGFloat(r) * 10, 3 + jump, 5, 3, 0x6FB7E8); p.px(cx + 35 - CGFloat(r) * 10, 3 + jump, 2, 4, 0x6FB7E8)
        }
        for bx in [x - 18, x + wd + 14] { p.px(bx, 0, 4, 1, 0x4F6B3A); p.px(bx + 1, 1, 2, 2, 0x5E7D45) }   // reeds
        let deck = World.deck, l = x - 4, r = x + wd + 4
        for px in [x + wd * 0.25, x + wd * 0.75] { p.px(px - 1, 0, 2.5, deck - 1, 0x3A2A1C) }   // piles in the water
        p.px(l, deck - 1, r - l, 1, 0x8A6A4A)                                             // planks
        for i in stride(from: l + 3, to: r, by: 5) { p.px(i, deck - 1, 0.6, 1, 0x5A4030) }
        for (sx, dir) in [(l, -1), (r, 1)] as [(CGFloat, CGFloat)] {                      // steps down to the banks
            for k in 0..<4 { p.px(sx + dir * CGFloat(k) * 3 - (dir < 0 ? 3 : 0), deck - 1 - CGFloat(k + 1), 3, 1, 0x7A5A3C) }
            p.px(sx - (dir < 0 ? 0 : 2), deck, 2, 5, 0x6B4B33)                            // entrance posts
        }
    }

    /// A ridge tent in three-quarter view: the front triangle with its door flaps tied back around a dark doorway,
    /// the long side of the roof running back to the right, the ridge pole poking out and a guy rope at each end.
    static func tent(_ p: Pen, _ cx: CGFloat, _ w: WorldState, _ t: Double) {
        let x = cx + shake(w, .tent), h: CGFloat = 19
        let fl = x - 25, fr = x + 3, apex = (fl + fr) / 2                   // front triangle
        let back = (apex + 20, h - 1), br = x + 25                          // ridge runs back and to the right
        p.poly([(apex, h), back, (br, 0), (fr, 0)], 0x2F5F69)                // side of the roof, in shade
        p.poly([(apex, h), back, (back.0 + 1, back.1 - 1.5), (apex + 1.5, h - 1.5)], 0x4D8E99)   // light along the ridge
        p.poly([(fl, 0), (apex, h), (fr, 0)], 0x3E7A86)                      // front canvas
        p.poly([(apex - 8, 0), (apex, 16), (apex + 8, 0)], 0x1E1A18)        // doorway
        p.poly([(apex - 8, 0), (apex - 1.5, 13), (apex - 11, 0)], 0x5B9AA5)  // flaps rolled back
        p.poly([(apex + 8, 0), (apex + 1.5, 13), (apex + 11, 0)], 0x5B9AA5)
        p.px(apex - 10, 5, 2.5, 1.2, 0xC9B48A); p.px(apex + 7.5, 5, 2.5, 1.2, 0xC9B48A)   // ties
        p.px(apex - 0.75, h - 0.5, 1.5, 3, 0x5A4030); p.px(back.0 - 0.75, back.1 - 0.5, 1.5, 3, 0x5A4030)   // pole tips
        p.c.setStrokeColor(rgb(0xB8AE9C).copy(alpha: 0.8)!); p.c.setLineWidth(0.6)                       // guy ropes
        p.c.move(to: CGPoint(x: apex - 0.5, y: p.groundY - h + 1)); p.c.addLine(to: CGPoint(x: fl - 6, y: p.groundY - 0.5))
        p.c.move(to: CGPoint(x: back.0 + 0.5, y: p.groundY - back.1 + 1)); p.c.addLine(to: CGPoint(x: br + 6, y: p.groundY - 0.5))
        p.c.strokePath()
        p.px(fl - 7, 0, 2, 1.5, 0x5A4030); p.px(br + 5, 0, 2, 1.5, 0x5A4030)                              // pegs
        if w.reading {                                                        // a flashlight glow in the doorway
            let f = 0.75 + 0.1 * CGFloat(sin(t * 7)) + 0.05 * CGFloat(sin(t * 17))
            p.poly([(apex - 7, 0), (apex, 14.5), (apex + 7, 0)], 0x6A4A22)
            p.px(apex - 4, 0, 8, 6, 0xF2C14E, 0.35 * f); p.px(apex - 2, 1, 4, 3, 0xF7D06B, 0.45 * f)
        }
        if w.season == .winter {
            p.c.setFillColor(rgb(snow).copy(alpha: snowA)!)
            p.c.addLines(between: [CGPoint(x: apex, y: p.groundY - h), CGPoint(x: back.0, y: p.groundY - back.1),
                                   CGPoint(x: back.0 + 3, y: p.groundY - back.1 + 2.5), CGPoint(x: apex + 3, y: p.groundY - h + 2.5)])
            p.c.closePath(); p.c.fillPath()
        }
        if w.inside == .tent && w.peek && !w.asleep && !w.reading { face(p, apex - 4, 3, w: 8, h: 4) }
        if w.inside == .tent && w.asleep {
            for i in 0..<3 {
                let u = (t * 0.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                let sx = apex + 4 + CGFloat(u * 8), sy = 21 + CGFloat(u * 5), a = CGFloat(1 - u) * 0.8
                p.px(sx, sy + 2, 3, 0.8, 0xC9C4BD, a); p.px(sx + 1, sy + 1, 1, 1, 0xC9C4BD, a); p.px(sx, sy, 3, 0.8, 0xC9C4BD, a)
            }
        }
    }

    static func bush(_ p: Pen, _ x: CGFloat, _ w: WorldState, _ which: Prop) {
        let dx = shake(w, which)
        p.px(x + dx, 0, 32, 12, 0x2F4A2C); p.px(x + 2 + dx, 12, 28, 5, 0x2F4A2C); p.px(x + 6 + dx, 17, 20, 4, 0x2F4A2C)
        p.px(x + 4 + dx, 10, 8, 4, 0x3F5F38); p.px(x + 18 + dx, 14, 8, 4, 0x3F5F38); p.px(x + 10 + dx, 6, 6, 3, 0x3F5F38)
        if w.season == .winter { p.px(x + 7 + dx, 21, 18, 1.5, snow, snowA); p.px(x + 3 + dx, 17, 4, 1, snow, snowA); p.px(x + 26 + dx, 17, 4, 1, snow, snowA) }
    }

    /// A black-and-white football, 7 x 6 pt: white with black patches that roll by as the ball spins.
    static func ball(_ p: Pen, _ x: CGFloat, _ w: WorldState, lift: CGFloat = 0) {
        let bounce = min(4, abs(w.ballV) / 60) * CGFloat(abs(sin(Double(w.ballSpin) / 6))) + World.lift(w.ballX) + lift
        p.px(x + 1.5, bounce, 4, 6, 0xF2F0EA); p.px(x, bounce + 1.5, 7, 3, 0xF2F0EA)
        let roll = (w.ballSpin / 4).truncatingRemainder(dividingBy: 6), r = roll < 0 ? roll + 6 : roll
        for (px, py) in [(0.5, 3), (3.5, 1.5), (2, 0), (5, 3.5)] as [(CGFloat, CGFloat)] {
            let cx = (px + r).truncatingRemainder(dividingBy: 6) + 0.5                 // 0.5...6.5 across the ball
            let edge = py < 1 || py > 4
            if edge && (cx < 1.5 || cx > 4.5) { continue }
            p.px(x + cx - 0.75, bounce + py, 1.5, 1.5, 0x1E1E1E)
        }
    }
}
