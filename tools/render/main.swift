// Offline contact sheet of the stage: every Mood, then world states (inside, peek, lit, reactions...).
// Usage: tools/render.sh <out.png> <t1,t2,...>
import Cocoa

let args = CommandLine.arguments
let out = args[1]
let times = args[2].split(separator: ",").compactMap { Double($0) }
let W: CGFloat = 1004, H: CGFloat = 30, gap: CGFloat = 4, scale: CGFloat = 2

func snap(_ m: Mood, _ t: Double, x: CGFloat = 540, facing: CGFloat = 1, _ edit: (inout WorldState) -> Void = { _ in }) -> Snapshot {
    var w = WorldState(); edit(&w)
    return Snapshot(mood: m, t: t, x: x, facing: facing, world: w)
}
var rows: [Snapshot] = []
for m in Mood.allCases { for t in times { rows.append(snap(m, t)) } }
rows.append(snap(.searching, 2, facing: -1))
rows.append(snap(.roaming, 0.3, x: 900, facing: -1))
// World states
rows.append(snap(.visiting, 1, x: World.doorX) { $0.inside = .cottage; $0.lit = true; $0.peek = true })
rows.append(snap(.sleeping, 1, x: World.doorX) { $0.inside = .cottage; $0.asleep = true })
rows.append(snap(.sleeping, 1, x: World.fixedX[.tent]!) { $0.inside = .tent; $0.asleep = true })
rows.append(snap(.hiding, 1, x: World.fixedX[.tent]!) { $0.inside = .tent; $0.peek = true; $0.reactions[.river] = 0.4 })
rows.append(snap(.idle, 1, x: 200) { $0.doorOpen = true; $0.reactions[.tree] = 0.2; $0.apple = CGPoint(x: World.fixedX[.tree]! + 15, y: 8) })
rows.append(snap(.hiding, 1, x: World.fixedX[.tree]!) { $0.inside = .tree; $0.peek = true; $0.reactions[.river] = 0.4 })
rows.append(snap(.idle, 1, x: 600) { $0.ballX = 700; $0.ballV = 200; $0.ballSpin = 9; $0.reactions[.tent] = 0.2; $0.reactions[.campfire] = 0.3 })
rows.append(snap(.hiding, 3.6, x: World.fixedX[.hedge]!) { $0.inside = .hedge })
rows.append(snap(.roaming, 0.3, x: World.fixedX[.river]! - 50))
rows.append(snap(.roaming, 0.3, x: World.fixedX[.river]!))

// Acts at their objects (enter hop, inside, peek), plus warming / eating / kicking / fishing.
rows.append(snap(.visiting, 0.1, x: World.doorX) { $0.doorOpen = true; $0.hop = Hop(prop: .cottage, k: 0.35, entering: true) })
rows.append(snap(.climbing, 0.1, x: World.fixedX[.tree]!) { $0.hop = Hop(prop: .tree, k: 0.5, entering: true) })
rows.append(snap(.fishing, 2, x: World.fishX))
rows.append(snap(.fishing, 5.8, x: World.fishX))
rows.append(snap(.warming, 4.5, x: World.fixedX[.campfire]! - 36) { $0.fireBright = true })
rows.append(snap(.eating, 1.2, x: 273) { $0.apple = CGPoint(x: 285, y: 0) })
rows.append(snap(.kicking, 0.15, x: 124) { $0.ballX = 141; $0.ballV = 200 })
// New life: seasons, roast, keepy-uppy, catch, tent glow, cat, bird, helpers (rows appended for review)
var extra: [Snapshot] = []
for se in Season.allCases { extra.append(snap(.idle, 1.5, x: 540) { $0.season = se; $0.bird = Bird(phase: .perched, k: 3) }) }
for t in [1.0, 3.0, 3.6, 4.6, 6.6, 7.8] { extra.append(snap(.roasting, t, x: World.fixedX[.campfire]! - 36) { $0.fireBright = true; $0.marshmallowBurns = t > 3 && t < 7 }) }
for t in [0.3, 0.9, 1.7, 2.1, 2.5, 4.0] { extra.append(snap(.juggling, t, x: 128) { $0.ballHeld = true }) }
for (f, u) in [(Fish.trout, 0.3), (.koi, 1.2), (.boot, 1.6), (.goldenCarp, 1.0), (.minnow, 2.5), (.minnow, 2.9)] {
    extra.append(snap(.fishing, 2, x: World.fishX) { $0.fish = f; $0.fishT = u })
}
extra.append(snap(.reading, 1, x: World.fixedX[.tent]!) { $0.inside = .tent; $0.reading = true; $0.night = true; $0.cat = Cat(x: World.catX, phase: .sleep) })
extra.append(snap(.idle, 1, x: 540) { $0.cat = Cat(x: 985, phase: .walkIn); $0.bird = Bird(phase: .flyIn, k: 0.5) })
var h1 = snap(.typing, 1.2, x: 540); h1.helpers = 2; extra.append(h1)
var h2 = snap(.searching, 1.2, x: 700, facing: -1); h2.helpers = 1.5; extra.append(h2)
rows.insert(contentsOf: extra, at: 0)
var more: [Snapshot] = []
more.append(snap(.typing, 1, x: 540) { $0.holiday = .christmas })
more.append(snap(.idle, 1, x: 540) { $0.holiday = .halloween })
for t in [0.8, 2.0, 2.6, 4.6] { more.append(snap(.firecracker, t, x: 420) { $0.holiday = .springFestival(firecrackers: true) }) }
more.append(snap(.watching, 1.1, x: 540) { $0.holiday = .newYear })
for n in 0...2 { more.append(snap(.idle, 1, x: 540) { $0.season = .spring; $0.nest = n; $0.bird = Bird(phase: .perched, k: 1) }) }
more.append(snap(.bootDown, 0.3, x: World.potX - 14) { $0.bootPot = true; $0.bootPotT = 1 })
more.append(snap(.placeBoot, 0.3, x: 400) { $0.bootPot = false })
more.append(snap(.idle, 1, x: 540) { $0.bootPot = true; $0.bootPotT = 20 })
for t in [1.5, 3.3, 3.8, 4.4, 5.2] { more.append(snap(.leafPile, t, x: 480) { $0.season = .autumn }) }
more.append(snap(.snowball, 0.4, x: 440) { $0.season = .winter; $0.snowball = CGPoint(x: 452, y: 6) })
more.append(snap(.wishing, 1.2, x: 540) { $0.surprise = Surprise(kind: .star, t: 0.5) })
more.append(snap(.reaching, 0.35, x: 540) { $0.surprise = Surprise(kind: .balloon, t: 14) })
more.append(snap(.roaming, 0.3, x: 540, facing: -1) { $0.surprise = Surprise(kind: .plane, t: 4.5) })
for (k, u) in [(Surprise.Kind.ufoTake, 1.0), (.ufoTake, 3.0), (.ufoTake, 5.0), (.ufoReturn, 2.8)] {
    more.append(snap(.idle, 1, x: 700) { $0.surprise = Surprise(kind: k, t: u, at: 140); $0.ballTaken = k == .ufoTake && u > 4 })
}
more.append(snap(.roasting, 6.4, x: World.fixedX[.campfire]! - 36) { $0.fireBright = true; $0.cat = Cat(x: World.catX, phase: .sleep); $0.snack = Snack(from: 890, to: 960, t: 0.4) })
more.append(snap(.roaming, 0.3, x: 500) { $0.cat = Cat(x: 484, phase: .follow, dir: 1) })
more.append(snap(.reading, 1, x: World.fixedX[.tent]!) { $0.inside = .tent; $0.reading = true; $0.cat = Cat(x: 784, phase: .inTent) })
var hw = snap(.typing, 1.2, x: 540); hw.helpers = 2; hw.helpersWaving = true; more.append(hw)
more.append(snap(.fishing, 2, x: World.fishX) { $0.fish = .goldenCarp; $0.fishT = 1.2 })
rows.insert(contentsOf: more, at: 0)
var worlds: [Snapshot] = []
for th in WorldTheme.allCases {
    worlds.append(snap(.idle, 1.3, x: 540) { $0.theme = th; $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2); $0.ballX = 140 })
    worlds.append(snap(.fishing, 2, x: World.fishX) { $0.theme = th; $0.inside = .cottage; $0.lit = true; $0.peek = true; $0.reading = false })
    worlds.append(snap(.warming, 1, x: World.fixedX[.campfire]! - 36) { $0.theme = th; $0.fireBright = true; $0.inside = nil })
    worlds.append(snap(.reading, 1, x: World.fixedX[.tent]!) { $0.theme = th; $0.inside = .tent; $0.reading = true })
}
rows.insert(contentsOf: worlds, at: 0)
var special: [Snapshot] = []
func th(_ t: WorldTheme, _ m: Mood, _ time: Double, x: CGFloat, facing: CGFloat = 1, _ e: (inout WorldState) -> Void = { _ in }) -> Snapshot {
    var w = WorldState(); w.theme = t; w.claudeX = x; e(&w)
    World.layout = t
    return Snapshot(mood: m, t: time, x: x, facing: facing, world: w)
}
World.layout = .moon
special.append(th(.moon, .roaming, 0.3, x: 450) { $0.cat = Cat(x: 965, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.moon, .listening, 8.0, x: World.fixedX[.dish]! - 34) { $0.dishBusy = true })
special.append(th(.moon, .roverRide, 1, x: 470) { $0.inside = .garage; $0.roverX = 470; $0.roverDir = -1; $0.rocketT = 5 })
special.append(th(.moon, .moonJump, 1.6, x: 470) { $0.inside = .tree; $0.peek = true; $0.rocketT = 41 })
special.append(th(.moon, .sampling, 2.0, x: Moon.sampleX - 18) { $0.digT = 2.0; $0.digFind = 0; $0.rocketT = 2.5 })
special.append(th(.moon, .sampling, 4.4, x: Moon.sampleX - 18) { $0.digT = 4.4; $0.digFind = 0; $0.lit = true })
special.append(th(.moon, .sampling, 4.6, x: Moon.sampleX - 18) { $0.digT = 4.6; $0.digFind = 2 })
special.append(th(.moon, .idle, 1, x: 470) { $0.rocketT = 20 })
World.layout = .ocean
special.append(th(.ocean, .roaming, 0.3, x: 450) { $0.cat = Cat(x: 965, phase: .sleep); $0.surprise = Surprise(kind: .whale, t: 22) })
special.append(th(.ocean, .scanning, 2.2, x: 612) { $0.scanT = 2.2; $0.surprise = Surprise(kind: .whale, t: 30) })
special.append(th(.ocean, .feeding, 0.6, x: Ocean.feedX - 20) { $0.feedT = 0.6 })
special.append(th(.ocean, .feeding, 3.4, x: Ocean.feedX - 20) { $0.feedT = 3.4 })
special.append(th(.ocean, .feeding, 4.2, x: Ocean.feedX - 20) { $0.feedT = 4.2; $0.feedTurtle = true })
special.append(th(.ocean, .feeding, 5.6, x: Ocean.feedX - 20) { $0.feedT = 5.6; $0.feedTurtle = true })
special.append(th(.ocean, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.ocean, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true; $0.cat = Cat(x: 520, phase: .walkIn, dir: 1) })
World.layout = .village
for se in [Season.spring, .summer, .autumn, .winter] { special.append(th(.village, .idle, 1, x: 470) { $0.season = se; $0.bird = Bird(phase: .perched, k: 2) }) }
special.append(th(.village, .fishing, 2, x: World.fishX) { $0.season = .summer })
special.append(th(.village, .roaming, 0.3, x: World.fixedX[.river]!) { $0.season = .autumn })
special.append(th(.village, .teaTime, 0.9, x: World.fixedX[.campfire]! - 30) { $0.season = .spring; $0.teaT = 0.9 })
special.append(th(.village, .teaTime, 2.2, x: World.fixedX[.campfire]! - 30) { $0.season = .spring; $0.teaT = 2.2 })
special.append(th(.village, .teaTime, 5.2, x: World.fixedX[.campfire]! - 30) { $0.season = .winter; $0.teaT = 5.2 })
special.append(th(.village, .sleeping, 1, x: World.fixedX[.tent]!) { $0.season = .winter; $0.inside = .tent; $0.asleep = true })
special.append(th(.village, .idle, 1, x: 470) { $0.season = .autumn; $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.village, .hiding, 3.6, x: 40) { $0.season = .spring; $0.inside = .hedge })
special.append(th(.dungeon, .roaming, 0.3, x: 560) { $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.dungeon, .fishing, 2, x: 594) { $0.bird = Bird(phase: .flyIn, k: 0.5) })
special.append(th(.dungeon, .sneaking, 1.5, x: 800) { $0.dragonT = 1.5 })
special.append(th(.dungeon, .sneaking, 2.9, x: 800) { $0.dragonT = 2.9 })
special.append(th(.dungeon, .swordPull, 1.5, x: 708) { $0.swordT = 1.5 })
special.append(th(.dungeon, .swordPull, 3.8, x: 708) { $0.swordT = 3.8; $0.swordFree = true })
special.append(th(.dungeon, .gazing, 1.5, x: 460) { $0.gazeT = 1.5 })
special.append(th(.dungeon, .gazing, 3.1, x: 460) { $0.gazeT = 3.1 })
special.append(th(.dungeon, .idle, 1, x: 400) { $0.inside = .cottage; $0.lit = true; $0.apple = CGPoint(x: 150, y: 0) })
World.layout = .factory
special.append(th(.factory, .roaming, 0.3, x: 470) { $0.bird = Bird(phase: .perched, k: 2); $0.lineT = 10 })
special.append(th(.factory, .loadingOre, 1.2, x: 382) { $0.loadT = 1.2; $0.lineT = 5 })
special.append(th(.factory, .loadingOre, 2.3, x: 382) { $0.loadT = 2.3; $0.lineT = 5.5; $0.oreAt = 5 })
special.append(th(.factory, .repairing, 1.5, x: 628) { $0.repairT = 1.5; $0.jammed = true; $0.lineT = 13.3 })
special.append(th(.factory, .repairing, 4.4, x: 628) { $0.repairT = 4.4; $0.lineT = 14 })
special.append(th(.factory, .armControl, 2.5, x: 544) { $0.armT = 2.5; $0.lineT = 16.2 })
special.append(th(.factory, .idle, 1, x: 540) { $0.lineT = 30; $0.botDue = 31 })
special.append(th(.factory, .roaming, 0.3, x: 540) { $0.lineT = 40; $0.bot = Bot(x: 760, phase: .ride, from: 34.75) })
special.append(th(.factory, .roaming, 0.3, x: 600, facing: -1) { $0.lineT = 50; $0.bot = Bot(x: 618, phase: .follow, from: 0, t: 3, dir: -1) })
special.append(th(.factory, .idle, 1, x: 540) { $0.lineT = 8; $0.bot = Bot(x: 889, phase: .crated) })
special.append(th(.factory, .idle, 1, x: 540) { $0.lineT = 20.5 })
special.append(th(.factory, .idle, 1, x: 600) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true; $0.lineT = 2 })
special.append(th(.factory, .roaming, 0.3, x: 600) { $0.inside = .tree; $0.peek = true; $0.lineT = 3 })
special.append(th(.factory, .hiding, 3.6, x: 40) { $0.inside = .hedge; $0.lineT = 4 })
World.layout = .desert
special.append(th(.desert, .roaming, 0.3, x: 470) { $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.desert, .sandSlide, 0.5, x: 505) { $0.slideT = 0.5 })
special.append(th(.desert, .sandSlide, 1.2, x: 528) { $0.slideT = 1.2 })
special.append(th(.desert, .sandSlide, 1.9, x: 549) { $0.slideT = 1.9; $0.slideLand = 0.25 })
special.append(th(.desert, .sandSlide, 2.0, x: 549) { $0.slideT = 2.0; $0.slideLand = 0.35; $0.slideTumble = true })
special.append(th(.desert, .activating, 1.2, x: 795) { $0.runeT = 1.2 })
special.append(th(.desert, .activating, 2.6, x: 795) { $0.runeT = 2.6; $0.runeAwake = true })
special.append(th(.desert, .activating, 4.6, x: 795) { $0.runeT = 4.6; $0.runeAwake = true })
special.append(th(.desert, .activating, 6.0, x: 795) { $0.runeT = 6.0; $0.runeAwake = true })
special.append(th(.desert, .meditate, 3, x: 370) { $0.templeGlow = true })
special.append(th(.desert, .roaming, 0.3, x: 674))
special.append(th(.desert, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.desert, .idle, 1, x: 600) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.desert, .roaming, 0.3, x: 600, facing: -1) { $0.inside = .tree; $0.peek = true })
World.layout = .blocks
special.append(th(.blocks, .roaming, 0.3, x: 470) { $0.towerBlocks = 2 })
special.append(th(.blocks, .building, 1.0, x: Blockworld.towerX - 18) { $0.buildT = 1.0; $0.towerBlocks = 1 })
special.append(th(.blocks, .building, 1.7, x: Blockworld.towerX - 18) { $0.buildT = 1.7; $0.towerBlocks = 2 })
special.append(th(.blocks, .building, 3.4, x: Blockworld.towerX - 18) { $0.buildT = 3.4; $0.towerBlocks = 3 })
special.append(th(.blocks, .smelting, 0.7, x: Blockworld.furnaceX - 20) { $0.smeltT = 0.7 })
special.append(th(.blocks, .smelting, 2.4, x: Blockworld.furnaceX - 20) { $0.smeltT = 2.4 })
special.append(th(.blocks, .smelting, 4.8, x: Blockworld.furnaceX - 20) { $0.smeltT = 4.8 })
special.append(th(.blocks, .fishing, 2, x: 564))
special.append(th(.blocks, .mining, 2.3, x: 834) { $0.mineT = 2.3 })
special.append(th(.blocks, .mining, 4.5, x: 834) { $0.mineT = 4.5; $0.oreBack = 240 })
special.append(th(.blocks, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true; $0.apple = CGPoint(x: 120, y: 0) })
World.layout = .pirate
special.append(th(.pirate, .captain, 1, x: 708))
special.append(th(.pirate, .fishing, 2, x: 736))
special.append(th(.pirate, .idle, 1, x: 560) { $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.pirate, .digging, 1.9, x: Pirate.digX - 18) { $0.digT = 1.9 })
special.append(th(.pirate, .digging, 4.6, x: Pirate.digX - 18) { $0.digT = 4.6; $0.digFind = 1 })
special.append(th(.pirate, .digging, 4.6, x: Pirate.digX - 18) { $0.digT = 4.6; $0.digFind = 2 })
special.append(th(.pirate, .sleeping, 1, x: World.fixedX[.tent]!) { $0.inside = .tent; $0.asleep = true })
special.append(th(.pirate, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.pirate, .roasting, 4, x: World.fixedX[.campfire]! - 36) { $0.fireBright = true })
World.layout = .jungle
special.append(th(.jungle, .roaming, 0.3, x: 470) { $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.jungle, .meditate, 3, x: 752) { $0.templeGlow = true })
special.append(th(.jungle, .eggCheck, 2.0, x: Jungle.vatX - 20) { $0.eggT = 2.0 })
special.append(th(.jungle, .eggCheck, 3.3, x: Jungle.vatX - 20) { $0.eggT = 3.3; $0.eggHatch = true })
special.append(th(.jungle, .eggCheck, 3.9, x: Jungle.vatX - 20) { $0.eggT = 3.9; $0.eggHatch = true })
special.append(th(.jungle, .roaming, 0.3, x: 500) { $0.hatched = true; $0.cat = Cat(x: 484, phase: .follow, dir: 1) })
special.append(th(.jungle, .idle, 1, x: 700) { $0.hatched = true; $0.cat = Cat(x: World.catX, phase: .sleep); $0.fireBright = true })
special.append(th(.jungle, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.jungle, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.jungle, .roaming, 0.3, x: 470) { $0.inside = .tree; $0.peek = true })
special.append(th(.ocean, .roaming, 0.4, x: 470) { $0.inside = .cottage; $0.lit = true; $0.peek = true })
World.layout = .cyber
special.append(th(.cyber, .roaming, 0.3, x: 450) { $0.cat = Cat(x: 965, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.cyber, .noodles, 2.0, x: 330, facing: -1))
special.append(th(.cyber, .vending, 1.4, x: World.fixedX[.vending]! - 18) { $0.vendT = 1.4 })
special.append(th(.cyber, .vending, 3.0, x: World.fixedX[.vending]! - 18) { $0.vendT = 3 })
special.append(th(.cyber, .arcade, 2.0, x: World.fixedX[.arcade]! - 20) { $0.arcadeOn = true })
special.append(th(.cyber, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.cyber, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true; $0.cat = Cat(x: 760, phase: .walkIn, dir: 1) })
special.append(th(.cyber, .idle, 1, x: 470) { $0.inside = .tree; $0.peek = true })
World.layout = .alpine
let akick = World.fixedX[.dune]! + World.duneFoot + Alpine.kickerTo
special.append(th(.alpine, .roaming, 0.3, x: 400) { $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2); $0.fireBright = true })
special.append(th(.alpine, .skiing, 0.5, x: World.fixedX[.dune]! + World.duneCrest) { $0.slideT = 0.5 })
special.append(th(.alpine, .skiing, 1.2, x: World.fixedX[.dune]! + 35) { $0.slideT = 1.2 })
special.append(th(.alpine, .skiing, 1.7, x: akick + 12) { $0.slideT = 1.7 })
special.append(th(.alpine, .skiing, 1.7, x: akick + 13) { $0.slideT = 1.7; $0.slideTumble = true })
special.append(th(.alpine, .skiing, 2.3, x: akick + 30) { $0.slideT = 2.3; $0.slideLand = 0.5; $0.slideTumble = true })
special.append(th(.alpine, .climbing, 1, x: World.fixedX[.tree]!) { $0.hop = Hop(prop: .tree, k: 0.3, entering: true) })
special.append(th(.alpine, .climbing, 1, x: World.fixedX[.tree]!) { $0.hop = Hop(prop: .tree, k: 0.75, entering: true) })
special.append(th(.alpine, .climbing, 1, x: World.fixedX[.tree]!) { $0.inside = .tree; $0.peek = true; $0.auroraT = 20 })
special.append(th(.alpine, .gondola, 1, x: Alpine.station + 90) { $0.inside = .garage; $0.roverX = Alpine.station + 90 })
special.append(th(.alpine, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.alpine, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.alpine, .sleeping, 1, x: World.fixedX[.tent]!) { $0.inside = .tent; $0.asleep = true })
World.layout = .zone
special.append(th(.zone, .roaming, 0.3, x: 360) { $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2); $0.fireBright = true })
special.append(th(.zone, .looting, 2.0, x: Zone.crateX - 22) { $0.lootT = 2.0 })
special.append(th(.zone, .looting, 4.2, x: Zone.crateX - 22) { $0.lootT = 4.2 })
special.append(th(.zone, .looting, 4.6, x: Zone.crateX - 22) { $0.lootT = 4.6; $0.lootRare = 1 })
special.append(th(.zone, .looting, 4.6, x: Zone.crateX - 22) { $0.lootT = 4.6; $0.lootRare = 2 })
special.append(th(.zone, .tinkering, 2.0, x: Zone.benchX - 12) { $0.benchOn = true })
special.append(th(.zone, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.zone, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.zone, .idle, 1, x: 470) { $0.inside = .tree; $0.peek = true })
special.append(th(.zone, .offering, 2.2, x: Zone.circleX - 20) { $0.offerT = 2.2 })
special.append(th(.zone, .offering, 3.8, x: Zone.circleX - 20) { $0.offerT = 3.8 })
special.append(th(.zone, .offering, 5.0, x: Zone.circleX - 20) { $0.offerT = 5.0; $0.offerRare = true })
special.append(th(.zone, .radio, 1.5, x: Zone.radioX - 31) { $0.radioT = 1.5; $0.dropT = 9 })
special.append(th(.zone, .armory, 2.0, x: Zone.armoryX - 44))
special.append(th(.zone, .armory, 4.6, x: Zone.armoryX - 44))
special.append(th(.zone, .airdrop, 2.0, x: Zone.dropX - 18) { $0.dropT = Zone.dropFall + 20; $0.dropOpenT = 2.0; $0.dropLooted = true })
special.append(th(.zone, .airdrop, 4.6, x: Zone.dropX - 18) { $0.dropT = Zone.dropFall + 23; $0.dropOpenT = 4.6; $0.dropLooted = true; $0.dropLoot = 2 })
World.layout = .biolab
special.append(th(.biolab, .roaming, 0.3, x: 380) { $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.biolab, .tankCheck, 1.6, x: Biolab.tankX - 46) { $0.tankT = 1.6 })
special.append(th(.biolab, .tankCheck, 3.6, x: Biolab.tankX - 46) { $0.tankT = 3.6 })
special.append(th(.biolab, .tankCheck, 2.6, x: Biolab.tankX - 46) { $0.tankT = 2.6; $0.tankEye = true })
special.append(th(.biolab, .tankCheck, 3.6, x: Biolab.tankX - 46) { $0.tankT = 3.6; $0.tankEye = true })
special.append(th(.biolab, .microscope, 1.4, x: Biolab.microX - 24) { $0.microT = 1.4 })
special.append(th(.biolab, .microscope, 3.2, x: Biolab.microX - 24) { $0.microT = 3.2 })
special.append(th(.biolab, .terminal, 1.5, x: Biolab.termX - 22) { $0.termT = 1.5 })
special.append(th(.biolab, .terminal, 4.2, x: Biolab.termX - 22) { $0.termT = 4.2 })
special.append(th(.biolab, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.biolab, .idle, 1, x: 470) { $0.inside = .tree; $0.peek = true })
World.layout = .mythic
special.append(th(.mythic, .roaming, 0.3, x: 560) { $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.mythic, .incense, 1.2, x: Mythic.shrineX - 35) { $0.incenseT = 1.2 })
special.append(th(.mythic, .incense, 2.8, x: Mythic.shrineX - 35) { $0.incenseT = 2.8 })
special.append(th(.mythic, .incense, 4.5, x: Mythic.shrineX - 35) { $0.incenseT = 4.5 })
special.append(th(.mythic, .meditate, 3.0, x: Mythic.buddhaX - 40) { $0.zenT = 3.0; $0.templeGlow = true })
special.append(th(.mythic, .meditate, 6.8, x: Mythic.buddhaX - 40) { $0.zenT = 6.8; $0.templeGlow = true })
special.append(th(.mythic, .staffPractice, 1.5, x: Mythic.trainX) { $0.staffT = 1.5 })
special.append(th(.mythic, .staffPractice, 3.9, x: Mythic.trainX) { $0.staffT = 3.9 })
special.append(th(.mythic, .staffPractice, 5.1, x: Mythic.trainX) { $0.staffT = 5.1 })
special.append(th(.mythic, .staffPractice, 7.2, x: Mythic.trainX) { $0.staffT = 7.2 })
special.append(th(.mythic, .staffPractice, 8.8, x: Mythic.trainX) { $0.staffT = 8.8; $0.clones = true })
special.append(th(.mythic, .staffPractice, 10.4, x: Mythic.trainX) { $0.staffT = 10.4; $0.clones = true })
special.append(th(.mythic, .cloudRide, 0.6, x: Mythic.bridgeX, facing: -1) { $0.cloudAlt = 0.5 })
special.append(th(.mythic, .cloudRide, 3.0, x: 420, facing: -1) { $0.cloudAlt = 1 })
special.append(th(.mythic, .cloudRide, 5.0, x: 165, facing: 1) { $0.cloudAlt = 1 })
special.append(th(.mythic, .roaming, 0.5, x: Mythic.bridgeX - 12))
special.append(th(.mythic, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.mythic, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.mythic, .idle, 1, x: 470) { $0.inside = .tree; $0.peek = true })
World.layout = .fallen
special.append(th(.fallen, .roaming, 0.3, x: 480) { $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.fallen, .bonfireRest, 3.0, x: Fallen.fireX - 26) { $0.restT = 3.0 })
special.append(th(.fallen, .bonfireRest, 8.5, x: Fallen.fireX - 26) { $0.restT = 8.5 })
special.append(th(.fallen, .duel, 0.8, x: Fallen.duelStand) { $0.duelT = 0.8 })
special.append(th(.fallen, .duel, 2.0, x: Fallen.duelStand) { $0.duelT = 2.0 })
special.append(th(.fallen, .duel, 3.1, x: Fallen.duelStand) { $0.duelT = 3.1 })
special.append(th(.fallen, .duel, 4.05, x: Fallen.duelStand) { $0.duelT = 4.05 })
special.append(th(.fallen, .duel, 5.85, x: Fallen.duelStand) { $0.duelT = 5.85 })
special.append(th(.fallen, .duel, 6.6, x: Fallen.duelStand) { $0.duelT = 6.6 })
special.append(th(.fallen, .duel, 7.5, x: Fallen.duelStand) { $0.duelT = 7.5 })
special.append(th(.fallen, .duel, 8.8, x: Fallen.duelStand) { $0.duelT = 8.8 })
special.append(th(.fallen, .duel, 7.6, x: Fallen.duelStand) { $0.duelT = 7.6; $0.duelRare = true })
special.append(th(.fallen, .duel, 9.6, x: Fallen.duelStand) { $0.duelT = 9.6; $0.duelRare = true })
special.append(th(.fallen, .steedRide, 0.7, x: Fallen.fieldFrom) { $0.steedA = 0.6 })
special.append(th(.fallen, .steedRide, 3.0, x: 800) { $0.steedA = 1; $0.steedRide = 1 })
special.append(th(.fallen, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.fallen, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.fallen, .idle, 1, x: 470) { $0.inside = .tree; $0.peek = true })
World.layout = .samurai
special.append(th(.samurai, .roaming, 0.3, x: 480) { $0.cat = Cat(x: World.catX, phase: .sleep); $0.bird = Bird(phase: .perched, k: 2) })
special.append(th(.samurai, .iaido, 0.8, x: Samurai.strawX - 20) { $0.cutT = 0.8 })
special.append(th(.samurai, .iaido, 1.3, x: Samurai.strawX - 20) { $0.cutT = 1.3 })
special.append(th(.samurai, .iaido, 2.0, x: Samurai.strawX - 20) { $0.cutT = 2.0 })
special.append(th(.samurai, .parry, 1.0, x: Samurai.logX - 22) { $0.parryT = 1.0 })
special.append(th(.samurai, .parry, 1.8, x: Samurai.logX - 22) { $0.parryT = 1.8 })
special.append(th(.samurai, .parry, 5.9, x: Samurai.logX - 22) { $0.parryT = 5.9; $0.perfectParry = true })
special.append(th(.samurai, .parry, 7.2, x: Samurai.logX - 22) { $0.parryT = 7.2; $0.perfectParry = true })
special.append(th(.samurai, .onsen, 4.0, x: Samurai.onsenX) { $0.onsenT = 4.0 })
special.append(th(.samurai, .meditate, 4.0, x: Samurai.zenX) { $0.templeGlow = true })
special.append(th(.samurai, .grapple, 0.3, x: World.fixedX[.tree]! + 34, facing: -1) { $0.grappleY = 0; $0.ropeTo = CGPoint(x: World.fixedX[.tree]! + 16, y: 14); $0.claudeX = World.fixedX[.tree]! + 34 })
special.append(th(.samurai, .grapple, 1.0, x: World.fixedX[.tree]! + 22, facing: -1) { $0.grappleY = 9; $0.grappleK = 0.6; $0.ropeTo = CGPoint(x: World.fixedX[.tree]! + 16, y: 14); $0.claudeX = World.fixedX[.tree]! + 22 })
special.append(th(.samurai, .grapple, 2.0, x: 220) { $0.grappleY = 9; $0.grappleK = 1; $0.ropeTo = CGPoint(x: 290, y: 18); $0.claudeX = 220 })
special.append(th(.samurai, .grapple, 3.0, x: 300) { $0.grappleY = 17.5; $0.grappleK = 1; $0.claudeX = 300 })
special.append(th(.samurai, .hiding, 3.6, x: 40) { $0.inside = .hedge })
special.append(th(.samurai, .idle, 1, x: 470) { $0.inside = .cottage; $0.lit = true; $0.doorOpen = true })
special.append(th(.samurai, .idle, 1, x: 470) { $0.inside = .tree; $0.peek = true })
World.layout = .riverside
rows.insert(contentsOf: special, at: 0)

// Thinking variants and the campfire's flame frames
for t in [0.5, 2.0, 3.0] { rows.append(snap(.pacing, t, x: 700)) }
for t in [0.0, 0.125, 0.25, 0.375] { rows.append(snap(.idle, t, x: 540)) }
// Tap reactions at a few points along each
for (m, len) in tapReactions { for k in [0.15, 0.35, 0.6] { rows.append(snap(m, len * k, x: 700)) } }
let pxW = Int(W * scale), pxH = Int(CGFloat(rows.count) * (H + gap) * scale)
let ctx = CGContext(data: nil, width: pxW, height: pxH, bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.setFillColor(CGColor(gray: 0.3, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: pxW, height: pxH))
ctx.translateBy(x: 0, y: CGFloat(pxH)); ctx.scaleBy(x: scale, y: -scale)    // flipped, like the Touch Bar view
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
for (i, s) in rows.enumerated() {
    let r = CGRect(x: 0, y: CGFloat(i) * (H + gap), width: W, height: H)
    ctx.setFillColor(.black); ctx.fill(r)
    Renderer.draw(ctx, bounds: r, snap: s)
}
let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("wrote \(out) \(pxW)x\(pxH) rows=\(rows.count)")
