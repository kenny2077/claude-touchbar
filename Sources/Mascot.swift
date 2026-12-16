import Cocoa
import QuartzCore

// The mascot is built only from rectangles (same idea as the Codrops article), in a
// 1-unit grid where the body spans x 6...100 and the feet touch the ground at y = 84.
// Everything is drawn procedurally every frame from the current mood + elapsed time.

enum Mood: String, CaseIterable {
    // The basics
    case idle, working, waiting, done
    // What Claude is doing right now (from the tool in use)
    case searching, surfing, typing, testing, installing, shipping, planning, plugging
    // How the turn is going
    case thinking, subagent, compacting
    // Feelings and events
    case sleeping, oops, denied, broken
    // Idle hobbies
    case dancing, fishing, stargazing
    // Companion acts (ported from PR #1 + new)
    case petted, stretching, yawning, roaming, hiding
    // World acts (environment objects)
    case visiting, climbing, warming, kicking, eating, roasting, juggling, reading
    // Seasons, holidays and surprises
    case leafPile, snowball, placeBoot, bootDown, wishing, reaching, watching, firecracker
    // World specials
    case listening, roverRide, moonJump, scanning, captain, meditate, mining, sneaking, swordPull, gazing, sandSlide, activating, loadingOre, repairing, armControl, teaTime, digging, sampling, feeding, eggCheck, building, smelting, noodles, vending, arcade, skiing, gondola, looting, tinkering, radio, offering, armory, airdrop, incense, staffPractice, cloudRide, chuteDrop, cellDeposit, forging, flaskFill, doorKick, scrollRead, cursedChest, spooked, guitar, workbench, medkit, palletCross, bottleThrow, jokeBook, giraffePet
    // Thinking variants
    case pacing
    // Tap reactions (read off the CLI welcome-screen Clawd)
    case giggle, hopHop, cheer, lookAround, dropIn, turnJump, spin, march, wink, peekaboo

    /// Title for the bar (the working mood shows spinner verbs instead).
    var title: String {
        switch self {
        case .idle: return "Ready"
        case .working: return "Building"
        case .waiting: return "Needs you"
        case .done: return "Done!"
        case .searching: return "Searching"
        case .surfing: return "Surfing"
        case .typing: return "Typing"
        case .testing: return "Testing"
        case .installing: return "Installing"
        case .shipping: return "Shipping"
        case .planning: return "Planning"
        case .plugging: return "Plugging in"
        case .thinking: return "Thinking"
        case .subagent: return "Delegating"
        case .compacting: return "Compacting"
        case .sleeping: return "Zzz"
        case .oops: return "Oops!"
        case .denied: return "Denied"
        case .broken: return "Hit a snag"
        case .dancing: return "Vibing"
        case .fishing: return "Fishing"
        case .stargazing: return "Stargazing"
        case .petted: return "Petted"
        case .stretching: return "Stretching"
        case .yawning: return "Yawning"
        case .roaming: return "Walking"
        case .hiding: return "Hiding"
        case .visiting: return "Cottage visit"
        case .climbing: return "Climbing the tree"
        case .warming: return "By the fire"
        case .kicking: return "Playing ball"
        case .eating: return "Eating an apple"
        case .roasting: return "Roasting a marshmallow"
        case .juggling: return "Keepy-uppy"
        case .reading: return "Reading in the tent"
        case .leafPile: return "Leaf pile"
        case .snowball: return "Rolling a snowball"
        case .placeBoot: return "Carrying the boot"
        case .bootDown: return "Boot flower pot"
        case .wishing: return "Making a wish"
        case .reaching: return "Jumping for a balloon"
        case .watching: return "Watching fireworks"
        case .firecracker: return "Firecrackers"
        case .listening: return "Radio dish (moon)"
        case .roverRide: return "Rover ride (moon)"
        case .moonJump: return "Moon jump (moon)"
        case .scanning: return "Scanning plants (sea)"
        case .captain: return "Spyglass on deck (pirate)"
        case .digging: return "Digging at the X (pirate)"
        case .sampling: return "Sampling moon rock (moon)"
        case .feeding: return "Feeding the fish (sea)"
        case .eggCheck: return "Checking the egg (jungle)"
        case .building: return "Building a little tower (blocks)"
        case .smelting: return "Smelting at the furnace (blocks)"
        case .meditate: return "Meditating (jungle, desert, mythic)"
        case .mining: return "Mining a diamond (blocks)"
        case .sneaking: return "Sneaking up on the dragon (dungeon)"
        case .swordPull: return "The sword in the stone (dungeon)"
        case .gazing: return "Crystal ball (dungeon)"
        case .sandSlide: return "Sliding down the dune (desert)"
        case .activating: return "Waking the steles (desert)"
        case .loadingOre: return "Ore on the belt (factory)"
        case .teaTime: return "Tea by the brazier (village)"
        case .repairing: return "Fixing the assembler (factory)"
        case .armControl: return "Driving the robot arm (factory)"
        case .noodles: return "Noodles (city)"
        case .vending: return "Vending machine (city)"
        case .arcade: return "Arcade (city)"
        case .skiing: return "Snowboarding (alpine)"
        case .gondola: return "Cable car (alpine)"
        case .looting: return "Searching the crates (zone)"
        case .tinkering: return "At the workbench (zone)"
        case .offering: return "An offering at the circle (zone)"
        case .radio: return "At the radio post (zone)"
        case .armory: return "Admiring the armory (zone)"
        case .airdrop: return "Opening the airdrop (zone)"
        case .incense: return "Offering incense (mythic)"
        case .staffPractice: return "Staff practice (mythic)"
        case .cloudRide: return "Riding a cloud (mythic)"
        case .guitar: return "Guitar on the porch (reclaimed)"
        case .workbench: return "At the workbench (reclaimed)"
        case .medkit: return "Making a med kit (reclaimed)"
        case .palletCross: return "Crossing on a pallet (reclaimed)"
        case .bottleThrow: return "Throwing a bottle (reclaimed)"
        case .jokeBook: return "The joke book (reclaimed)"
        case .giraffePet: return "The giraffe (reclaimed)"
        case .chuteDrop: return "Down the chute (cursed island)"
        case .cellDeposit: return "Cells into the tank (cursed island)"
        case .forging: return "At the anvil (cursed island)"
        case .doorKick: return "Kicking the door in (cursed island)"
        case .scrollRead: return "A scroll of power (cursed island)"
        case .spooked: return "The skull turns (cursed island)"
        case .flaskFill: return "Filling a flask (cursed island)"
        case .cursedChest: return "The cursed chest (cursed island)"
        case .pacing: return "Pacing"
        case .giggle: return "Giggle"
        case .hopHop: return "Hop hop"
        case .cheer: return "Cheer"
        case .lookAround: return "Look around"
        case .dropIn: return "Drop in"
        case .turnJump: return "Jump and turn"
        case .spin: return "Spin"
        case .march: return "March"
        case .wink: return "Wink"
        case .peekaboo: return "Peekaboo"
        }
    }
    var menuTitle: String {
        switch self {
        case .idle: return "Idle"
        case .working: return "Building (hammer)"
        case .waiting: return "Needs you"
        case .done: return "Done + flag"
        case .subagent: return "Subagents"
        default: return title
        }
    }
    /// Menu groups for the preview submenu.
    static let groups: [(String, [Mood])] = [
        ("Working", [.working, .searching, .surfing, .typing, .testing, .installing, .shipping, .planning, .plugging,
                     .subagent, .compacting]),
        ("Thinking", [.thinking, .pacing, .stargazing]),
        ("Status", [.waiting, .done, .oops, .denied, .broken]),
        ("Idle", [.idle, .roaming, .stretching, .yawning, .dancing, .sleeping, .petted]),
        ("World", [.visiting, .climbing, .fishing, .warming, .roasting, .kicking, .juggling, .hiding, .eating, .reading]),
        ("Seasons & surprises", [.leafPile, .snowball, .placeBoot, .wishing, .reaching, .watching, .firecracker]),
        ("World specials", [.listening, .roverRide, .moonJump, .scanning, .captain, .meditate, .mining, .sneaking, .swordPull, .gazing, .sandSlide, .activating, .loadingOre, .repairing, .armControl, .teaTime, .digging, .sampling, .feeding, .eggCheck, .building, .smelting, .noodles, .vending, .arcade, .skiing, .gondola, .looting, .tinkering, .radio, .offering, .armory, .airdrop, .incense, .staffPractice, .cloudRide, .chuteDrop, .cellDeposit, .forging, .flaskFill, .doorKick, .scrollRead, .cursedChest, .spooked, .guitar, .workbench, .medkit, .palletCross, .bottleThrow, .jokeBook, .giraffePet]),
        ("Touch", tapReactions.map(\.mood)),
    ]
}

struct ArmPose { var dx: CGFloat = 0; var dy: CGFloat = 0; var rot: CGFloat = 0 }
enum EyeStyle { case normal, focused, happy, cross, wide }

struct Pose {
    var gx: CGFloat = 0, gy: CGFloat = 0
    var bodyDX: CGFloat = 0, bodyDY: CGFloat = 0, bodyRot: CGFloat = 0, bodySY: CGFloat = 1
    var eyeDX: CGFloat = 0, eyeDY: CGFloat = 0, blink: CGFloat = 1, eyes: EyeStyle = .normal
    var lArm = ArmPose(), rArm = ArmPose()
    var legRot: [CGFloat] = [0, 0, 0, 0]
    var legSY: [CGFloat] = [1, 1, 1, 1]
    var legLift: [CGFloat] = [0, 0, 0, 0]
    var rArmHidden = false
    var rArmReach: CGFloat = 0    // extra arm length out to the right (the arm stays rooted in the body)
    var legUpperDX: CGFloat = 0
    var mouth: CGFloat = 0        // yawning: 0 = closed, 1 = wide open
    var bodySX: CGFloat = 1       // turning: the whole Claude squeezes sideways (1 = facing you)
    var back = false              // turning: seen from behind, no eyes
    var wink: CGFloat = 0         // 0...1 closes the right eye only
    var clipGround = false        // sinking into the ground: nothing shows below it
    var legHipPivot = false       // walking: legs swing from the hip (and get clipped by the ground)   // two-part legs: feet stay planted, the upper part sways with the body
}

struct Scene {
    var mood: Mood
    var t: Double          // seconds since this mood started
    var world = WorldState()
}

// MARK: - Geometry & palette

enum G {
    // Same proportions as the reference (Codrops article): one ~11-unit "pixel" grid.
    // Outer legs line up with the body's edges; arms are leg-width blocks on each side.
    static let body = CGRect(x: 11, y: 0, width: 85, height: 60)
    // Hands are 22x22 squares centred on the body edge: at rest half is tucked inside the
    // body (11 wide showing); when an arm moves, the whole square swings out.
    static let lArm = CGRect(x: 0, y: 22, width: 22, height: 22)
    static let rArm = CGRect(x: 85, y: 22, width: 22, height: 22)
    static let lPivot = CGPoint(x: 11, y: 33)
    static let rPivot = CGPoint(x: 96, y: 33)
    static let eyeX: [CGFloat] = [20, 76]
    static let eyeY: CGFloat = 12, eyeSize: CGFloat = 11
    static let legX: [CGFloat] = [11, 32, 64, 85]
    static let legW: CGFloat = 11, hip: CGFloat = 60, ground: CGFloat = 86
    static let bodyPivot = CGPoint(x: 53.5, y: 60)
    // vertical units visible in the bar: -21 ... 89
    static let viewTop: CGFloat = -21, viewUnits: CGFloat = 110
}

/// The colour space everything is drawn in: the Touch Bar's own (Display P3), so no colour is converted per frame.
let stageSpace = CGColorSpace(name: CGColorSpace.displayP3)!
private var rgbCache: [UInt32: CGColor] = [:]

/// An sRGB hex colour, converted once to the stage's colour space and kept.
func rgb(_ v: UInt32) -> CGColor {
    if let c = rgbCache[v] { return c }
    let s = CGColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255,
                    blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    let c = s.converted(to: stageSpace, intent: .defaultIntent, options: nil) ?? s
    rgbCache[v] = c
    return c
}

enum C {
    static let clay = rgb(0xD97757)
    static let eye = rgb(0x2A1B16)
    static let wood = rgb(0x8A5A3B)
    static let steel = rgb(0xA7AFB8)
    static let steelDark = rgb(0x7D858F)
    static let brick = rgb(0xC9B8A6)
    static let brickNew = rgb(0xF0DCC4)
    static let pole = rgb(0xD9D4CB)
    static let gold = rgb(0xF2C14E)
    static let ink = rgb(0x1E1E1E)
    static let flagDark = rgb(0x4A4A4A)   // visible on the black Touch Bar
    static let paper = rgb(0xF4F1EA)
    static let confetti: [CGColor] = [0xD97757, 0xF2C14E, 0x6FB7E8, 0x8BD17C, 0xE86FA8, 0xF4F1EA].map(rgb)
    static let blue = rgb(0x6FB7E8)
    static let green = rgb(0x8BD17C)
    static let red = rgb(0xE8665C)
    static let grey = rgb(0x6A6A6A)
    static let lens = CGColor(srgbRed: 0.44, green: 0.72, blue: 0.91, alpha: 0.35)
}

// MARK: - Easing / helpers (GSAP-style)

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func seg(_ t: Double, _ a: Double, _ b: Double) -> Double { clamp01((t - a) / (b - a)) }
func power2Out(_ x: Double) -> Double { 1 - (1 - x) * (1 - x) }
func power2InOut(_ x: Double) -> Double { x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2 }
func power3In(_ x: Double) -> Double { x * x * x }
func lerp(_ a: Double, _ b: Double, _ k: Double) -> Double { a + (b - a) * k }
func rad(_ deg: CGFloat) -> CGFloat { deg * .pi / 180 }
func fmod(_ a: Double, _ b: Double) -> Double { let r = a.truncatingRemainder(dividingBy: b); return r < 0 ? r + b : r }

/// Tiny deterministic RNG so particles look random but stay stable frame to frame.
struct LCG {
    var s: UInt64
    init(_ seed: Int) { s = UInt64(truncatingIfNeeded: seed &* 2654435761 &+ 1013904223) | 1 }
    mutating func next() -> Double {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return Double((s >> 33) & 0xFFFFFF) / Double(0xFFFFFF)
    }
}

// MARK: - Poses per mood

func breathe(_ p: inout Pose, _ t: Double) {
    let b = sin(t * 2 * .pi / 2.8)
    p.bodySY = 1 + 0.02 * CGFloat(b)
    p.lArm.dy -= 0.7 * CGFloat(b)
    p.rArm.dy -= 0.7 * CGFloat(b)
}

func blink(_ p: inout Pose, _ t: Double) {
    let bt = fmod(t, 3.7)
    if bt > 3.56 || (Int(t / 3.7) % 3 == 2 && bt > 3.30 && bt < 3.42) { p.blink = 0.15 }
}

/// Lean left (k < 0) or right (k > 0): eyes, body and legs move in one beat.
func lean(_ p: inout Pose, _ k: Double) {
    let a = CGFloat(abs(k)), s: CGFloat = k < 0 ? -1 : 1
    p.eyeDX += 3 * s * a
    p.bodyRot += 3 * s * a
    p.bodyDX += 3 * s * a
    p.bodyDY -= 5 * a
    let rot: [CGFloat] = k < 0 ? [-7, -8, -8, -9] : [9, 8, 8, 7]
    let sy: [CGFloat] = k < 0 ? [0.35, 0.3, 0.2, 0.15] : [0.15, 0.2, 0.3, 0.35]
    for i in 0..<4 { p.legRot[i] += rot[i] * a; p.legSY[i] += sy[i] * a }
}

// Idle, based on the "Walking Claude" clip: look around (lean left, lean right), look down,
// a small hop, then a crouched scuttle to the right where the lowered body pushes the legs
// into the ground clip so only stubs show. Then the same on the other side, walking back.
private let walkDistance: CGFloat = 70
private let lookDuration = 3.4     // lean L, lean R, settle, look down, hop
private let walkDuration = 1.5
private let restDuration = 0.6      // short pause before looking around (walk starts at 4 s)
private let restAfterWalk = 1.8    // breathe and blink after arriving
private let idleHalf = restDuration + lookDuration + walkDuration + restAfterWalk
private let idleLoop = idleHalf * 2

func power3InOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }
func sineOut(_ x: Double) -> Double { sin(x * .pi / 2) }
private func power1InOut(_ x: Double) -> Double { power2InOut(x) * 0.5 + x * 0.5 }

private func idlePose(_ t: Double) -> Pose {
    var p = Pose()
    let lt = fmod(t, idleLoop)
    let goingBack = lt >= idleHalf
    let u = goingBack ? lt - idleHalf : lt        // time within this half
    let dir: CGFloat = goingBack ? -1 : 1         // walking direction for this half
    let startX: CGFloat = goingBack ? walkDistance : 0
    p.gx = startX

    if u < restDuration {
        // Quiet moment: breathe and blink.
        breathe(&p, u)
        blink(&p, t)
        return p
    }
    let v = u - restDuration
    if v < lookDuration {
        // Lean left, hold; lean right, hold; settle with eyes down; hop.
        var k = 0.0
        if v < 1.0 { k = -power2Out(seg(v, 0, 0.35)) }
        else if v < 2.0 { k = lerp(-1, 1, power2InOut(seg(v, 1.0, 1.35))) }
        else { k = 1 - power2Out(seg(v, 2.0, 2.3)) }
        lean(&p, k)
        if v < 2.3 { blink(&p, t) }
        if v >= 2.3 { p.eyeDY = CGFloat(4 * power2Out(seg(v, 2.3, 2.45))) }  // look down
        if v >= 2.55 && v < 2.65 {                                           // crouch, gathering
            let c = power3In(seg(v, 2.55, 2.65))
            p.bodyDY = CGFloat(8 * c); p.lArm.dy = CGFloat(4 * c); p.rArm.dy = CGFloat(4 * c)
        } else if v >= 2.65 && v < 3.15 {                                    // the hop
            let h = v < 2.9 ? sineOut(seg(v, 2.65, 2.9)) : 1 - power3In(seg(v, 2.9, 3.15))
            p.gy = CGFloat(-14 * h)
            p.gx += dir * CGFloat(6 * seg(v, 2.65, 3.15))
        } else if v >= 3.15 {                                                // land low into the walk
            let c = power2Out(seg(v, 3.15, 3.4))
            p.gx += dir * 6
            p.bodyDY = CGFloat(9 * c); p.lArm.dy = CGFloat(-2 * c); p.rArm.dy = CGFloat(-2 * c)
            p.legHipPivot = true
            p.eyeDY = CGFloat(4 * (1 - c))
            p.eyeDX = 4 * dir * CGFloat(c)
        }
        return p
    }
    // Crouched scuttle: the body stays low, legs swing from the hip in alternating pairs.
    let w = v - lookDuration
    if w < walkDuration {
        let prog = power1InOut(seg(w, 0, walkDuration - 0.2))
        p.gx += dir * (6 + (walkDistance - 6) * CGFloat(prog))
        p.legHipPivot = true
        let phase = w / 0.26 * 2 * .pi
        let standUp = seg(w, walkDuration - 0.2, walkDuration)
        let low = 9 * (1 - power2Out(standUp))
        p.bodyDY = CGFloat(low + 1.5 * abs(sin(phase)) * (1 - standUp))
        p.eyeDX = 4 * dir
        for i in 0..<4 {
            let s = sin(phase + (i % 2 == 0 ? 0 : .pi)) * (1 - standUp)
            // Alternate pairs: one pair lifts clear of the ground while the other is planted.
            // (The legs reach below the ground while crouched, so lift from the crouch depth.)
            let up: CGFloat = s > 0.15 ? 7 : 0
            p.legLift[i] = CGFloat(low) + up
        }
        p.lArm.dy = CGFloat(-2 * (1 - standUp)); p.rArm.dy = p.lArm.dy
    } else {
        p.gx = startX + dir * walkDistance
        breathe(&p, w - walkDuration)
        blink(&p, t)
    }
    return p
}

// MARK: Companion poses (stage acts; the director moves Claude, so none of these travel)

/// Standing still: breathe, blink, lean left and right, look around (the idle look without its stroll).
private func standPose(_ t: Double) -> Pose {
    let lt = fmod(t, 5.0)
    if lt < restDuration + 2.3 { var p = idlePose(lt); p.gx = 0; return p }
    var p = Pose()
    breathe(&p, lt)
    blink(&p, t)
    return p
}

/// The crouched scuttle from the idle stroll, looping in place (the director supplies the travel).
private func walkPose(_ t: Double) -> Pose {
    var p = Pose()
    p.legHipPivot = true
    let phase = t / 0.26 * 2 * .pi
    let low: CGFloat = 9
    p.bodyDY = low + 1.5 * CGFloat(abs(sin(phase)))
    p.eyeDX = 4
    for i in 0..<4 {
        let s = sin(phase + (i % 2 == 0 ? 0 : .pi))
        p.legLift[i] = low + (s > 0.15 ? 7 : 0)
    }
    p.lArm.dy = -2; p.rArm.dy = -2
    return p
}

// From PR #1 (DaliaAbb): stretch, yawn and petted poses.
private let stretchDuration = 3.2
private let yawnDuration = 2.6

/// Stretch break: arms up, body tall, a little sway, then back down.
private func stretchPose(_ t: Double) -> Pose {
    var p = Pose()
    let k = CGFloat(power2Out(seg(t, 0, 0.9)) * (1 - power2InOut(seg(t, 2.3, 3.0))))
    p.blink = 1 - 0.85 * k                            // eyes close, relaxed, at the top of the stretch
    p.bodySY = 1 + 0.06 * k
    p.bodyDY = -4 * k
    p.bodyRot = 3 * k * CGFloat(sin(t * 6))
    p.lArm.rot = 80 * k
    p.rArm.rot = -80 * k
    return p
}

/// Yawn: eyes nearly shut, the mouth opens wide, the arms reach up and back down.
private func yawnPose(_ t: Double) -> Pose {
    var p = Pose()
    let mouthOpen = CGFloat(sin(.pi * seg(t, 0.2, 2.0)))
    let reach = CGFloat(sin(.pi * seg(t, 0.1, 2.2)))
    p.blink = 0.12
    p.eyeDY = 2
    p.mouth = mouthOpen
    p.bodyDY = -2 * reach
    p.bodyRot = -3 * reach
    p.lArm.rot = 35 * reach
    p.rArm.rot = -35 * reach
    return p
}

/// Being petted: arms in the air and little jumps for joy.
private func happyPose(_ t: Double) -> Pose {
    var p = Pose()
    let u = fmod(t, 0.55)
    if u < 0.12 {                                     // crouch
        p.bodySY = 0.92
        p.lArm.rot = 20; p.rArm.rot = -20
    } else {                                          // jump
        let h = CGFloat(sin(.pi * seg(u, 0.12, 0.55)))
        p.gy = -9 * h
        p.bodySY = 1 + 0.03 * h
        p.lArm.rot = 20 + 55 * h; p.rArm.rot = -20 - 55 * h
    }
    return p
}

/// Hiding behind a scenery object: crouched out of sight, every few seconds the eyes peek over the top.
private func hidePose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    blink(&p, t)
    let u = fmod(t, 4.5)
    let rise = u < 3.0 ? 0 : u < 3.25 ? sineOut(seg(u, 3.0, 3.25)) : u < 4.0 ? 1 : 1 - power3In(seg(u, 4.0, 4.3))
    // Crouch with the body only (the legs stay planted behind the object, so nothing pokes below the ground).
    let dy = CGFloat(26 - 38 * rise)                  // +26 fully behind the object, -12 eyes over the top
    p.bodyDY = dy; p.lArm.dy = dy; p.rArm.dy = dy
    p.eyeDX = (Int(t / 4.5) % 2 == 0 ? 3 : -3) * CGFloat(rise)
    return p
}

/// Pacing while thinking: walks a few steps each way around its spot (pose offset only, the stage x stays put),
/// pausing at each end to look down. 5.2 s loop that starts and ends at the centre.
/// How far (mascot units, before facing) pacing has carried Claude from its stage x at time t.
func paceOffset(_ t: Double) -> CGFloat { pacePose(t).gx }

private func pacePose(_ t: Double) -> Pose {
    var p = Pose()
    let u = fmod(t, 5.2), reach: CGFloat = 70
    // (start, end, from, to): walking legs; gaps between them are the pauses
    let legs: [(Double, Double, CGFloat, CGFloat)] = [(0, 0.9, 0, reach), (1.7, 3.5, reach, -reach), (4.3, 5.2, -reach, 0)]
    if let w = legs.first(where: { u >= $0.0 && u < $0.1 }) {
        let k = CGFloat(power1InOut(seg(u, w.0, w.1)))
        p.gx = w.2 + (w.3 - w.2) * k
        let dir: CGFloat = w.3 > w.2 ? 1 : -1
        let phase = u / 0.3 * 2 * .pi
        p.legHipPivot = true
        p.bodyDY = 2 + 1.2 * CGFloat(abs(sin(phase)))
        for i in 0..<4 { p.legLift[i] = 2 + (sin(phase + (i % 2 == 0 ? 0 : .pi)) > 0.2 ? 5 : 0) }
        p.eyeDX = 3 * dir; p.eyeDY = 1
    } else {
        p.gx = u < 1.7 ? reach : -reach
        breathe(&p, u)
        p.eyeDY = 3                                    // looking down, mulling it over
        blink(&p, t)
    }
    return p
}

/// Hop into an object (k 0 -> 1 = take-off -> landing inside); exits play it backwards.
private func hopPose(_ k: Double) -> Pose {
    var p = Pose()
    let h = CGFloat(sin(k * .pi))
    p.gy = -16 * h
    p.bodySY = k < 0.15 ? 0.9 : 1 + 0.04 * h
    p.lArm.rot = 50 * h; p.rArm.rot = -50 * h
    return p
}

// MARK: Tap reactions (key poses read off the CLI welcome-screen Clawd, eased in between)

/// What a tap on Claude can play, with each reaction's length in seconds.
let tapReactions: [(mood: Mood, length: Double)] = [
    (.giggle, 0.75), (.hopHop, 0.8), (.cheer, 0.65), (.lookAround, 0.9), (.dropIn, 0.85),
    (.turnJump, 0.9), (.spin, 1.1), (.march, 0.85), (.wink, 0.5), (.peekaboo, 1.1),
]

/// A keyframe track: eased (power2InOut) between keys, held before the first and after the last.
private func track(_ t: Double, _ k: [(Double, CGFloat)]) -> CGFloat {
    guard let first = k.first, t > first.0 else { return k.first?.1 ?? 0 }
    for (a, b) in zip(k, k.dropFirst()) where t < b.0 {
        return a.1 + (b.1 - a.1) * CGFloat(power2InOut(seg(t, a.0, b.0)))
    }
    return k.last!.1
}

/// The moves every reaction is made of: crouch (body sinks over the legs), stretch (arms up, body raised on long
/// legs), flap (little arm wiggles) and lift (the whole Claude off the ground).
private func reactPose(_ t: Double, crouch: CGFloat = 0, stretch: CGFloat = 0, flap: CGFloat = 0, lift: CGFloat = 0) -> Pose {
    var p = Pose()
    p.gy = -lift
    p.bodyDY = 20 * crouch - 9 * stretch
    if stretch > 0 { p.legSY = Array(repeating: 1 + 9 * stretch / 32, count: 4) }
    let wiggle = flap * (10 + 22 * CGFloat(sin(t * 2 * .pi * 9)))
    p.lArm.rot = 80 * stretch + wiggle
    p.rArm.rot = -80 * stretch - wiggle
    return p
}

/// Turning round (angle 0 ... 2 pi): Claude narrows to its side, shows its back, and comes round again.
private func turn(_ p: inout Pose, _ th: Double) {
    let c = CGFloat(cos(th))
    p.bodySX = max(0.3, abs(c))
    p.back = c < 0
    p.eyeDX += 8 * CGFloat(sin(th))
}

private func reactionPose(_ m: Mood, _ t: Double) -> Pose {
    switch m {
    case .giggle:     // crouch with wiggling arms, a look up, a blink
        var p = reactPose(t, crouch: track(t, [(0, 0), (0.06, 1), (0.16, 1), (0.3, 0)]),
                          flap: track(t, [(0.03, 0), (0.06, 1), (0.16, 1), (0.22, 0)]))
        p.eyeDY = track(t, [(0.16, 0), (0.22, -4), (0.4, -4), (0.48, 0)])
        p.blink = track(t, [(0.52, 1), (0.57, 0.1), (0.64, 1)])
        return p
    case .hopHop:     // two little hops, arms up at the top
        let u = t < 0.4 ? t : t - 0.4
        return reactPose(u, crouch: track(u, [(0, 0), (0.05, 1), (0.12, 1), (0.18, 0)]),
                         stretch: track(u, [(0.12, 0), (0.2, 1), (0.3, 0.4), (0.38, 0)]),
                         flap: track(u, [(0, 0), (0.04, 1), (0.12, 1), (0.16, 0)]),
                         lift: track(u, [(0.12, 0), (0.22, 12), (0.36, 0)]))
    case .cheer:      // arms up in sunglasses, then a happy crouch
        var p = reactPose(t, crouch: track(t, [(0.26, 0), (0.33, 1), (0.42, 1), (0.52, 0)]),
                          stretch: track(t, [(0, 0), (0.1, 1), (0.26, 1), (0.34, 0)]),
                          flap: track(t, [(0.28, 0), (0.32, 1), (0.42, 1), (0.48, 0)]))
        p.eyes = .happy
        p.blink = track(t, [(0.44, 1), (0.48, 0.1), (0.55, 1)])
        return p
    case .lookAround: // eyes up, to one side, to the other, then arms up
        var p = reactPose(t, stretch: track(t, [(0.5, 0), (0.6, 1), (0.72, 1), (0.85, 0)]))
        p.eyeDY = track(t, [(0, 0), (0.08, -4), (0.5, -4), (0.58, 0)])
        p.eyeDX = track(t, [(0.15, 0), (0.22, 5), (0.33, 5), (0.4, -4), (0.48, -4), (0.55, 0)])
        return p
    case .dropIn:     // gone, then falls in from above the bar and lands in a crouch
        let fall = t < 0.28 ? 130 * (1 - CGFloat(t / 0.28) * CGFloat(t / 0.28)) : 0
        var p = reactPose(t, crouch: track(t, [(0.28, 0), (0.32, 1), (0.42, 1), (0.56, 0)]),
                          stretch: track(t, [(0.24, 1), (0.28, 1), (0.32, 0)]),
                          flap: track(t, [(0.3, 0), (0.33, 1), (0.42, 1), (0.48, 0)]), lift: fall)
        p.blink = track(t, [(0.65, 1), (0.7, 0.1), (0.76, 1)])
        return p
    case .turnJump:   // crouch, jump with arms up, turn all the way round in the air, land
        var p = reactPose(t, crouch: track(t, [(0, 0), (0.08, 1), (0.14, 0), (0.62, 0), (0.68, 1), (0.76, 1), (0.86, 0)]),
                          stretch: track(t, [(0.1, 0), (0.18, 1), (0.55, 1), (0.64, 0)]),
                          lift: track(t, [(0.14, 0), (0.3, 14), (0.5, 14), (0.64, 0)]))
        turn(&p, 2 * .pi * power2InOut(seg(t, 0.16, 0.6)))
        return p
    case .spin:       // turns round on the spot, little steps
        var p = reactPose(t)
        p.eyeDX = track(t, [(0, 0), (0.08, 4), (1.0, 4), (1.06, 0)])
        let stepping = t > 0.08 && t < 1.0
        if stepping {
            let pair = Int(t / 0.12) % 2
            for i in 0..<4 where i / 2 == pair { p.legLift[i] = 6 }
            p.bodyDY = 2
        }
        turn(&p, 2 * .pi * power2InOut(seg(t, 0.08, 1.0)))
        return p
    case .march:      // marches on the spot, then arms up
        var p = reactPose(t, stretch: track(t, [(0.58, 0), (0.65, 1), (0.72, 1), (0.82, 0)]))
        if t < 0.58 {
            let pair = Int(t / 0.1) % 2
            for i in 0..<4 where i / 2 == pair { p.legLift[i] = 8 }
            p.bodyDY = 2
        }
        return p
    case .wink:       // closes one eye, a small tilt
        var p = reactPose(t)
        p.wink = track(t, [(0.03, 0), (0.08, 1), (0.32, 1), (0.4, 0)])
        p.bodyRot = track(t, [(0, 0), (0.08, -4), (0.32, -4), (0.42, 0)])
        return p
    case .peekaboo:   // ducks into the ground, peeks out left and right, pops back up
        var p = reactPose(t, stretch: track(t, [(0.74, 0), (0.82, 1), (0.92, 1), (1.02, 0)]))
        p.gy = track(t, [(0, 0), (0.06, 96), (0.12, 96), (0.24, 54), (0.62, 54), (0.74, 0)])
        p.clipGround = true
        p.eyeDY = track(t, [(0.24, 0), (0.28, -3), (0.6, -3), (0.66, 0)])
        p.eyeDX = track(t, [(0.28, 0), (0.34, 5), (0.44, 5), (0.5, -5), (0.58, -5), (0.64, 0)])
        return p
    default:
        return Pose()
    }
}

/// Warming up by the fire: hands held out toward the flames.
private func warmPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    blink(&p, t)
    p.eyeDX = 3
    p.rArm.rot = -22 + CGFloat(sin(t * 3)) * 3
    p.rArmReach = 4
    return p
}

/// Roasting a marshmallow (8.5 s): reach the stick out over the flames and turn it; if it catches fire, a startle
/// at 3.3 s and a pull back to blow it out; from 5.5 s bring it in and eat it, then a content blink.
private func roastPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    p.eyeDX = 4; p.eyeDY = 1
    let out = CGFloat(power2Out(seg(t, 0, 0.5)) * (1 - power2InOut(seg(t, 5.5, 6.2))))
    p.rArmReach = 10 * out
    p.rArm.rot = -10 * out + CGFloat(sin(t * 2.5)) * 2 * out
    if t > 6.2 && t < 7.4 { p.bodyDY = CGFloat(1.5 * abs(sin(t * 7))) }   // chewing
    if t > 7.4 { blink(&p, t) }
    return p
}

/// Keepy-uppy (4.6 s): foot, foot, head, foot, then the ball drops. Contacts at 0.5, 1.3, 2.1 (head), 2.9, 3.7 s.
let juggleContacts: [(Double, Bool)] = [(0.5, false), (1.3, false), (2.1, true), (2.9, false), (3.7, false)]
private func jugglePose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    p.eyeDX = 3; p.eyeDY = -2
    for (ct, head) in juggleContacts {
        let k = CGFloat(max(0, 1 - abs(t - ct) / 0.18))
        if head { p.bodyDY += 6 * k; p.eyeDY -= 2 * k } else { p.legRot[3] -= 35 * k; p.legRot[2] -= 8 * k }
    }
    return p
}

/// Autumn leaf pile (6 s): sweep side to side, crouch, jump in, sit in the leaves.
private func leafPose(_ t: Double) -> Pose {
    var p = Pose()
    if t < 3 {
        let sw = CGFloat(sin(t * 5))
        p.bodyRot = 3 * sw; p.lArm.rot = 30 + 25 * sw; p.rArm.rot = -30 + 25 * sw; p.eyeDX = 2 * sw; p.eyeDY = 3
    } else if t < 3.5 {
        let k = CGFloat(seg(t, 3, 3.5)); p.bodyDY = 6 * k; p.legSY = [1 - 0.15 * k, 1 - 0.15 * k, 1 - 0.15 * k, 1 - 0.15 * k]
    } else if t < 4.1 {
        let k = seg(t, 3.5, 4.1); p.gx = CGFloat(34 * k); p.gy = -CGFloat(sin(k * .pi) * 18) + CGFloat(k) * 12
        p.lArm.rot = 80; p.rArm.rot = -80
    } else {
        p.gx = 34; p.gy = 12; p.clipGround = true; blink(&p, t); p.lArm.rot = 50; p.rArm.rot = -50
    }
    return p
}

/// Winter: pushing the snowball along (walking with both arms forward).
private func pushPose(_ t: Double) -> Pose {
    var p = walkPose(t)
    p.rArmReach = 6; p.rArm.rot = -6; p.eyeDX = 3; p.eyeDY = 2; p.bodyRot = 3
    return p
}

/// Setting the old boot down by the door: crouch, hand down, stand up pleased.
private func bootDownPose(_ t: Double) -> Pose {
    var p = Pose()
    let k = CGFloat(sin(min(1, t / 0.9) * .pi))
    p.bodyDY = 8 * k; p.rArm.rot = 40 * k; p.eyeDX = 3; p.eyeDY = 3 * k
    if t > 1 { blink(&p, t) }
    return p
}

/// A shooting star: look up, hands together, eyes closed for a wish.
private func wishPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    let k = CGFloat(power2Out(seg(t, 0, 0.4)) * (1 - seg(t, 2.0, 2.4)))
    p.lArm.rot = 70 * k; p.rArm.rot = -70 * k; p.lArm.dx = 14 * k; p.rArm.dx = -14 * k
    p.eyeDY = -3 * k
    p.blink = t > 0.6 && t < 2.0 ? 0.12 : 1
    return p
}

/// A balloon floats by: a jump with one arm up, just missing it.
private func reachPose(_ t: Double) -> Pose {
    var p = Pose()
    let k = CGFloat(sin(min(1, t / 0.7) * .pi))
    p.gy = -16 * k; p.rArm.rot = -110 * CGFloat(min(1, t / 0.2)) * (1 - CGFloat(seg(t, 0.75, 1))); p.eyeDY = -4; p.eyeDX = 2
    p.legRot = [6 * k, -6 * k, 6 * k, -6 * k]
    return p
}

/// New Year: looking up at the fireworks, swaying, a little hop now and then.
private func watchPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    p.eyeDY = -4; p.eyeDX = CGFloat(sin(t * 0.8)) * 3; p.bodyRot = CGFloat(sin(t * 1.6)) * 2
    let u = fmod(t, 4.4)
    if u > 3.9 { p.gy = -CGFloat(sin((u - 3.9) / 0.5 * .pi)) * 8; p.lArm.rot = 60; p.rArm.rot = -60 }
    return p
}

/// Spring Festival firecrackers (5 s): crouch to light the fuse, step back and cover the ears while they pop, cheer.
private func firecrackerPose(_ t: Double) -> Pose {
    var p = Pose()
    if t < 1 { let k = CGFloat(sin(t * .pi)); p.bodyDY = 8 * k; p.rArm.rot = 35 * k; p.eyeDY = 3 }
    else if t < 4.3 {
        let k = CGFloat(power2Out(seg(t, 1, 1.3))); p.gx = -14 * k
        p.lArm.rot = 120 * k; p.rArm.rot = -120 * k; p.lArm.dy = -6 * k; p.rArm.dy = -6 * k
        p.blink = t > 1.4 && Int(t * 6) % 3 == 0 ? 0.2 : 1; p.bodyDY = CGFloat(abs(sin(t * 9))) * 1.5
    } else { p.gx = -14; p.gy = -CGFloat(sin(seg(t, 4.3, 4.8) * .pi)) * 10; p.lArm.rot = 70; p.rArm.rot = -70 }
    return p
}

/// Moon: working the radio dish, eyes on the sky, a hand on the controls.
private func listenPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t); blink(&p, t)
    p.eyeDY = -4; p.eyeDX = 3; p.rArmReach = 4; p.rArm.rot = -20 + CGFloat(sin(t * 1.3)) * 6
    return p
}

/// Moon: a big, slow jump in low gravity.
private func moonJumpPose(_ t: Double) -> Pose {
    var p = Pose()
    let u = seg(t, 0.3, 2.9), crouch = CGFloat(max(0, 1 - abs(t - 0.2) / 0.2)) + CGFloat(max(0, 1 - abs(t - 3.0) / 0.2))
    p.bodyDY = 6 * crouch
    p.gy = -CGFloat(sin(u * .pi)) * 44
    p.lArm.rot = 70 * CGFloat(sin(u * .pi)); p.rArm.rot = -70 * CGFloat(sin(u * .pi))
    p.legRot = [8, -8, 8, -8].map { $0 * CGFloat(sin(u * .pi)) }
    p.eyeDY = -2 * CGFloat(sin(u * .pi))
    return p
}

/// Sea: scanning a glowing plant: the scanner held out, eyes on the read-out.
private func scanPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    p.rArmReach = 8; p.rArm.rot = 8 + CGFloat(sin(t * 1.5)) * 4; p.eyeDX = 4; p.eyeDY = 2
    if fmod(t, 3.3) > 3.15 { p.blink = 0.15 }
    return p
}

/// Blocks: six swings break the diamond ore (the hammer swing), then Claude holds the diamond out with a hop.
let mineBreak = 6 * 0.72
private func gemPose(_ t: Double) -> Pose {
    var p = Pose()
    let k = CGFloat(sin(min(1, t / 0.5) * .pi))
    p.gy = -6 * k; p.rArm.rot = -30 * CGFloat(min(1, t / 0.2)); p.eyeDY = 1; p.eyeDX = 4
    return p
}

/// Dungeon: tiptoeing up to the hoard and reaching for a coin; the dragon opens an eye; a fright, then trembling.
private func sneakPose(_ t: Double) -> Pose {
    var p = Pose()
    if t < 2.4 {
        let step = CGFloat(sin(t * 4))
        p.bodySY = 0.94; p.bodyDY = 3; p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 1
        p.legLift = [max(0, step) * 3, max(0, -step) * 3, max(0, step) * 3, max(0, -step) * 3]
        p.rArmReach = 8 * CGFloat(min(1, t / 2)); p.rArm.rot = 15; p.lArm.rot = 30
    } else if t < 2.6 {
        p.bodySY = 0.94; p.bodyDY = 3; p.eyes = .wide; p.rArmReach = 8; p.rArm.rot = 15
    } else if t < 3.4 {
        let k = CGFloat(sin((t - 2.6) / 0.8 * .pi))
        p = reactPose(t, stretch: k, flap: k); p.gy = -12 * k; p.eyes = .wide; p.eyeDX = 3
    } else {
        p.eyes = .wide; p.bodyDX = CGFloat(sin(t * 40)) * 0.8; p.lArm.rot = 20; p.rArm.rot = -20
    }
    return p
}

/// Dungeon: gripping the sword with both hands and heaving, leaning back, straining; then either a tired slump or,
/// when it comes free, a happy dance.
private func swordPose(_ t: Double, free: Bool) -> Pose {
    var p = Pose()
    if t < 3 {
        let heave = CGFloat(abs(sin(t * 3.2)))
        p.rArmReach = 6; p.rArm.rot = -10; p.lArm.rot = -25; p.lArm.dx = 14
        p.bodyRot = -3 - 4 * heave; p.bodyDX = -2 * heave; p.eyes = .focused; p.eyeDX = 4; p.bodyDX += CGFloat(sin(t * 45)) * 0.5
        for i in 0..<4 { p.legRot[i] = -4 * heave }
        return p
    }
    if free { return happyPose(t - 3) }
    let k = CGFloat(min(1, (t - 3) / 0.4))
    p.bodyDY = 5 * k; p.lArm.rot = 50 * k; p.rArm.rot = -50 * k; p.eyeDY = 3; blink(&p, t)
    return p
}

/// Dungeon: hands held over the crystal ball, eyes on it, swaying a little as the mist swirls; wide eyes at the vision.
private func gazePose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    p.rArmReach = 4; p.rArm.rot = 25 + CGFloat(sin(t * 2)) * 6; p.lArm.rot = 20; p.eyeDX = 4; p.eyeDY = 2
    p.bodyRot = CGFloat(sin(t * 1.3)) * 1.5
    p.eyes = t > 2.8 && t < 4 ? .wide : .focused
    return p
}

/// Desert: crouch at the crest, then slide down the dune sitting, hands up; at the foot, up again with a cheer, or
/// one time in four a roll and a dizzy wobble.
private func slidePose(_ t: Double, _ w: WorldState) -> Pose {
    var p = Pose()
    func sit(_ k: CGFloat) { p.bodyDY = 18 * k; p.legSY = Array(repeating: 1 - 0.68 * k, count: 4) }
    if t < Director.slideCrouch {
        let k = CGFloat(power2Out(seg(t, 0, 0.5))); sit(k); p.lArm.rot = 25 * k; p.rArm.rot = -25 * k; p.eyes = .focused; p.eyeDX = 4
        return p
    }
    guard let l = w.slideLand else {                                  // whee
        sit(1); p.bodyRot = -5; p.lArm.rot = 120; p.rArm.rot = -120; p.eyeDY = -2; p.eyeDX = 3
        p.bodyDY += CGFloat(sin(t * 31)) * 0.9
        return p
    }
    if w.slideTumble && l < 0.7 {                                     // a roll at the foot
        let k = l / 0.7
        sit(1); p.bodyRot = CGFloat(360 * k); p.gy = -10 * CGFloat(sin(k * .pi)); p.eyes = .cross
        return p
    }
    let u = w.slideTumble ? l - 0.7 : l
    if u < 0.35 { sit(1 - CGFloat(seg(u, 0, 0.35))); if w.slideTumble { p.eyes = .cross }; return p }
    if w.slideTumble { p = Pose(); p.eyes = .cross; p.bodyRot = CGFloat(sin(u * 9)) * 4; p.bodyDX = CGFloat(sin(u * 9)) * 2; return p }
    return happyPose(u - 0.35)
}

/// Cursed island: the flask held under the fountain's stream as it fills red; a drink, eyes closed; a little glow; the
/// flask corked and hung back on the belt.
private func flaskPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let C = Cursed.self
    p.eyeDX = 4
    if t > C.fillFrom - 0.4 && t < C.fillTo + 0.2 {
        let k = CGFloat(power2Out(seg(t, C.fillFrom - 0.4, C.fillFrom)))
        p.bodyRot = 3 * k; p.bodyDY = 3 * k; p.rArm.rot = 30 * k; p.rArmReach = 6 * k; p.eyes = .focused; p.eyeDY = 2
        return p
    }
    if t > C.drinkFrom - 0.3 && t < C.drinkTo {
        let k = CGFloat(power2Out(seg(t, C.drinkFrom - 0.3, C.drinkFrom)))
        p.rArm.rot = -110 * k; p.rArm.dx = -14 * k; p.rArm.dy = -6 * k; p.blink = 0.15; p.bodyRot = -3 * k
        return p
    }
    if t > C.drinkTo && t < C.drinkTo + 0.45 { p.bodyDY = -2 * CGFloat(sin((t - C.drinkTo) / 0.45 * .pi)); p.eyes = .wide }
    blink(&p, t)
    return p
}

/// Cursed island: down the chute: a jump up into its mouth, gone while sliding down inside, a drop out of the bottom,
/// a squash and a roll on the floor, a dazed shake of the head.
private func chutePose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let C = Cursed.self, mouth = 8.6 / Director.unitPt
    if t < C.jumpTo { let k = CGFloat(power3In(t / C.jumpTo)); p.gy = -150 * k; p.legSY = Array(repeating: 1 + 0.2 * k, count: 4); p.lArm.rot = 150 * k; p.rArm.rot = -150 * k; return p }
    if t < C.slideTo { p.gy = -600; return p }
    if t < C.fallTo { let u = CGFloat(power3In(seg(t, C.slideTo, C.fallTo))); p.gy = -mouth * (1 - u); p.eyes = .wide; p.lArm.rot = 60; p.rArm.rot = -60; return p }
    if t < C.fallTo + 0.15 { p.bodyDY = 8 * CGFloat(sin((t - C.fallTo) / 0.15 * .pi)); p.legSY = Array(repeating: 0.8, count: 4); p.eyes = .focused; return p }
    if t < C.rollTo {                                                                           // a roll on the spot, round its middle
        let u = CGFloat(seg(t, C.fallTo + 0.15, C.rollTo)), th = -2 * Double.pi * Double(u), tuck = CGFloat(sin(Double(u) * .pi))
        p.bodyRot = -360 * u; p.bodyDX = -30 * CGFloat(sin(th)); p.bodyDY = -30 + 30 * CGFloat(cos(th)) + 18 * tuck
        p.legSY = Array(repeating: 1 - 0.6 * tuck, count: 4); p.eyes = .focused
        return p
    }
    if t < C.shakeTo { let d = CGFloat(1 - seg(t, C.rollTo, C.shakeTo)); p.bodyRot = 6 * CGFloat(sin(t * 28)) * d; p.eyes = t < C.rollTo + 0.4 ? .cross : .normal; return p }
    p.eyeDX = 3; blink(&p, t)
    return p
}

/// Cursed island: cells into the tank: a hand held out to it as the cells stream across, eyes following; a little
/// bounce when it is done.
private func depositPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let C = Cursed.self
    p.eyeDX = 5; p.eyeDY = -2
    if t > C.streamFrom - 0.3 && t < C.streamTo + 0.3 {
        let k = CGFloat(power2Out(seg(t, C.streamFrom - 0.3, C.streamFrom)))
        p.rArm.rot = -20 * k; p.rArmReach = 5 * k; p.eyes = .focused; p.bodyDX = 1 * k
        return p
    }
    if t > C.streamTo + 0.4 && t < C.streamTo + 0.8 { p.bodyDY = -2 * CGFloat(sin((t - C.streamTo - 0.4) / 0.4 * .pi)) }
    blink(&p, t)
    return p
}

/// Cursed island: at the anvil: three blows of the hammer; the hot blade dipped into the trough; held up to the light.
private func forgePose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let C = Cursed.self
    p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 2
    if t < C.quenchFrom - 0.2 {
        p.rArm.rot = 20 * CGFloat(power2Out(seg(t, 0, 0.5)))
        for s in C.strikes {
            if t > s - 0.35 && t < s { let k = CGFloat(power2Out(seg(t, s - 0.35, s - 0.05))); p.rArm.rot = 20 - 90 * k; p.bodyDX = -1 * k }
            if t >= s && t < s + 0.25 { let k = CGFloat(power2Out(seg(t, s, s + 0.08))); p.rArm.rot = -70 + 110 * k; p.bodyDX = 2 * k; p.bodyDY = 1.5 * k }
        }
        return p
    }
    if t < C.quenchTo { let k = CGFloat(power2Out(seg(t, C.quenchFrom - 0.2, C.quenchFrom + 0.2))); p.rArm.rot = 55 * k; p.rArmReach = 3 * k; p.bodyDY = 2 * k; p.bodyRot = 4 * k; return p }
    if t < C.raiseTo { let k = CGFloat(power2Out(seg(t, C.quenchTo, C.quenchTo + 0.5))); p.rArm.rot = -80 * k; p.eyes = .normal; p.eyeDY = -3; p.eyeDX = 5; blink(&p, t); return p }
    p.eyes = .normal; blink(&p, t)
    return p
}

/// Cursed island: the door: a lean back, a kick, a roll out through the doorway (the director carries Claude on).
private func doorKickPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let C = Cursed.self
    p.eyes = .focused; p.eyeDX = 4
    if t < C.kickAt - 0.2 { p.bodyDX = -2 * CGFloat(power2Out(seg(t, 0, C.kickAt - 0.2))); p.lArm.rot = 30; return p }
    if t < C.kickAt + 0.25 { let k = CGFloat(power2Out(seg(t, C.kickAt - 0.2, C.kickAt))); p.legLift[3] = 9 * k; p.legLift[2] = 4 * k; p.bodyDX = -2 + 5 * k; p.bodyRot = -4 * k; return p }
    if t < C.rollFrom { p.legLift[3] = 9 * CGFloat(1 - seg(t, C.kickAt + 0.25, C.rollFrom)); return p }
    let u = CGFloat(min(1, seg(t, C.rollFrom, C.rollFrom + C.rollFor)))
    if u < 1 {
        let th = -2 * Double.pi * Double(u), tuck = CGFloat(sin(Double(u) * .pi))
        p.bodyRot = 360 * u; p.bodyDX = 30 * CGFloat(sin(-th)) * -1; p.bodyDY = -30 + 30 * CGFloat(cos(th)) + 18 * tuck
        p.legSY = Array(repeating: 1 - 0.6 * tuck, count: 4)
    }
    return p
}

/// Cursed island: the scroll: reached for, held and read, then it melts into a ring of its colour; Claude stands a
/// little taller.
private func scrollPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let C = Cursed.self
    p.eyeDX = 4
    if t < C.take { let k = CGFloat(power2Out(seg(t, 0.3, C.take))); p.rArm.rot = 25 * k; p.rArmReach = 6 * k; p.eyeDY = -2; return p }
    if t < C.ringFrom { p.rArm.rot = -25; p.eyeDY = 2; p.eyeDX = 5; p.eyes = .focused; return p }
    if t < C.ringTo { let k = CGFloat(power2Out(seg(t, C.ringFrom, C.ringFrom + 0.3))); p.lArm.rot = 60 * k; p.rArm.rot = -60 * k; p.eyes = .wide; p.bodyDY = -2 * k; return p }
    if t < C.ringTo + 0.8 { let k = CGFloat(sin(seg(t, C.ringTo, C.ringTo + 0.8) * .pi)); p.bodySY = 1 + 0.06 * k; p.bodyDY = -1 * k; p.lArm.rot = -20 * k; p.rArm.rot = 20 * k }
    blink(&p, t)
    return p
}

/// Cursed island: the skull turns: a look across at it, a jump back with wide eyes, a shiver, a relieved blink.
private func spookPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    p.eyeDX = -4
    if t < 1.1 { p.eyes = .focused; return p }
    if t < 1.4 { let k = CGFloat(sin(seg(t, 1.1, 1.4) * .pi)); p.gy = -10 * k; p.bodyDX = 4 * CGFloat(seg(t, 1.1, 1.3)); p.eyes = .wide; p.lArm.rot = 70; p.rArm.rot = -70; return p }
    if t < 2.3 { p.bodyDX = 4 + CGFloat(sin(t * 40)) * 0.8; p.eyes = .wide; p.lArm.rot = 40; p.rArm.rot = -40; return p }
    p.bodyDX = 4 * CGFloat(1 - seg(t, 2.3, 3.0)); p.blink = t < 2.6 ? 0.15 : 1
    return p
}

/// Cursed island: the chest: a wary lean back, a reach for the lid, wide eyes following the curse as it circles, a
/// big shiver shaking it off, then looking up at the scroll with a little hop.
private func chestPose(_ o: Double?) -> Pose {
    var p = Pose()
    let C = Cursed.self, t = o ?? 0
    breathe(&p, t); p.eyeDX = 4; p.eyeDY = 2
    if t < C.hesitate { p.bodyDX = -2 * CGFloat(power2Out(seg(t, 0, 0.5))); p.eyes = .wide; return p }
    if t < C.lidOpen { let k = CGFloat(power2Out(seg(t, C.hesitate, C.lidOpen))); p.rArm.rot = 40 * k; p.rArmReach = 6 * k; p.bodyRot = 5 * k; p.eyes = .focused; return p }
    if t < C.curseTo { let u = (t - C.lidOpen) / (C.curseTo - C.lidOpen); p.eyes = .wide; p.eyeDX = 5 * CGFloat(cos(u * 7)); p.eyeDY = CGFloat(sin(u * 7)) * 2; p.lArm.rot = 20; p.rArm.rot = -20; return p }
    if t < C.shrug { p.bodyDX = CGFloat(sin(t * 45)) * 1.6; p.blink = 0.15; p.lArm.rot = 30; p.rArm.rot = -30; return p }
    p.eyeDY = -3; p.eyeDX = 3
    if t > C.scrollTo - 0.4 && t < C.scrollTo { p.bodyDY = -3 * CGFloat(sin((t - C.scrollTo + 0.4) / 0.4 * .pi)) }
    blink(&p, t)
    return p
}

/// Reclaimed city: sitting (on steps or a log): the body sunk, the legs folded under.
private func sitDown(_ p: inout Pose, _ t: Double) -> CGFloat {
    let k = CGFloat(power2Out(seg(t, 0, 0.6)))
    p.bodyDY += 18 * k; p.legSY = Array(repeating: 1 - 0.68 * k, count: 4)
    return k
}

/// Reclaimed city: the guitar across the knees on the porch steps: strumming, a foot tapping, eyes shut now and then,
/// swaying with the tune.
private func guitarPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let k = sitDown(&p, t)
    p.bodyRot = 2 * CGFloat(sin(t * 2.2)) * k; p.eyeDX = 2; p.eyeDY = 1
    p.lArm.rot = 25 * k; p.rArm.rot = (-10 + 14 * CGFloat(abs(sin(t * 4.4)))) * k
    p.legLift[3] = k * 2 * CGFloat(max(0, sin(t * 4.4)))
    if fmod(t, 6) < 3.5 { p.blink = 0.2 } else { blink(&p, t) }
    return p
}

/// Reclaimed city: at the workbench: a slingshot set in the vise, the handle turned, tape wound round the grip; then
/// held up, the band drawn back to try it; a nod.
private func workPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let R = Reclaimed.self
    p.eyes = .focused; p.eyeDX = 5; p.eyeDY = 2
    if t < R.crank { let k = CGFloat(power2Out(seg(t, 0.2, R.vise))); p.rArm.rot = 35 * k; p.rArmReach = 6 * k; return p }
    if t < R.tape - 0.3 { p.rArm.rot = 30 + 20 * CGFloat(sin(t * 8)); p.rArmReach = 6; p.bodyDX = 1; return p }
    if t < R.test - 0.3 { p.rArm.rot = 30 + 16 * CGFloat(sin(t * 10)); p.lArm.rot = -10 - 12 * CGFloat(sin(t * 10 + 1)); p.rArmReach = 5; p.bodyDX = 1; return p }
    if t < R.test + 1.4 { let k = CGFloat(power2Out(seg(t, R.test, R.test + 0.6))); p.rArm.rot = -45; p.lArm.rot = 20 + 50 * k; p.eyes = .focused; p.eyeDY = -1; return p }
    p.eyes = .normal; blink(&p, t)
    if t > R.test + 1.6 && t < R.test + 2.0 { p.bodyDY = 2 * CGFloat(sin((t - R.test - 1.6) / 0.4 * .pi)) }
    return p
}

/// Reclaimed city: a med kit made on the log: a little bottle shaken, a rag wound round, the kit held up and stowed.
private func medPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let R = Reclaimed.self, k = sitDown(&p, t)
    p.eyes = .focused; p.eyeDY = 3; p.eyeDX = 3
    if t > R.shake && t < R.wrap { p.rArm.rot = -30 + 25 * CGFloat(sin(t * 22)); return p }
    if t >= R.wrap && t < R.holdUp { p.lArm.rot = 40 + 15 * CGFloat(sin(t * 9)); p.rArm.rot = -40 + 15 * CGFloat(sin(t * 9 + 1)); return p }
    if t >= R.holdUp && t < R.stow { p.rArm.rot = -55; p.eyes = .wide; p.eyeDY = -2; return p }
    if t >= R.stow && t < R.stow + 0.5 { p.rArm.rot = 70 * k; p.eyes = .normal; return p }
    p.eyes = .normal; blink(&p, t)
    return p
}

/// Reclaimed city: a bottle thrown: a crouch, a few sneaking steps, a bottle picked up, a wind-up and a throw; still and
/// listening as it breaks; then up again, relieved.
private func throwPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let R = Reclaimed.self
    let crouch = CGFloat(power2Out(seg(t, 0, R.crouchTo))) * (1 - CGFloat(power2InOut(seg(t, R.listenTo, R.listenTo + 0.5))))
    p.bodyDY = 10 * crouch; p.legSY = Array(repeating: 1 - 0.3 * crouch, count: 4); p.eyes = .focused; p.eyeDX = 4
    if t > R.crouchTo && t < R.pick { let s = Int(t * 3) % 2; p.legLift[s == 0 ? 0 : 3] = 2; p.legLift[s == 0 ? 2 : 1] = 1.5; p.bodyDX = CGFloat(sin(t * 6)) * 1.2; p.lArm.rot = 20; return p }
    if t >= R.pick && t < R.pick + 0.4 { p.rArm.rot = 60; p.rArmReach = 3; p.bodyRot = 6; return p }
    if t >= R.pick + 0.4 && t < R.throwAt { let k = CGFloat(power2Out(seg(t, R.pick + 0.4, R.throwAt))); p.rArm.rot = -110 * k; p.bodyDX = -2 * k; return p }
    if t >= R.throwAt && t < R.throwAt + 0.3 { let k = CGFloat(power2Out(seg(t, R.throwAt, R.throwAt + 0.12))); p.rArm.rot = -110 + 170 * k; p.bodyDX = 3 * k; return p }
    if t >= R.land - 0.2 && t < R.listenTo { p.eyes = .wide; p.eyeDX = 5; p.lArm.rot = 40; return p }
    if t > R.listenTo + 0.5 && t < R.listenTo + 0.9 { p.bodyDY = -2 * CGFloat(sin((t - R.listenTo - 0.5) / 0.4 * .pi)); p.blink = 0.15 }
    if t > R.listenTo + 0.9 { p.eyes = .normal; blink(&p, t) }
    return p
}

/// Reclaimed city: the joke book on the log: reading, eyes down; a page turned now and then; a giggle that will not
/// stay in, shoulders shaking, eyes squeezed shut.
private func bookPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    _ = sitDown(&p, t)
    p.eyeDY = 3; p.eyeDX = 2; p.lArm.rot = 20; p.rArm.rot = -20
    let u = fmod(t, 5)
    if t > 1 && u > 2.2 && u < 3.3 { p.bodyDY += CGFloat(sin(t * 32)) * 1.2; p.blink = 0.15; p.bodyRot = 3; return p }   // a giggle
    if t > 1 && u > 4.2 && u < 4.5 { p.lArm.rot = 60 }                                                                   // a page turns
    blink(&p, t)
    return p
}

/// Reclaimed city: standing on the pallet, arms out for balance, a little sway as it drifts.
private func palletPose(_ t: Double, riding: Bool) -> Pose {
    var p = Pose(); breathe(&p, t)
    guard riding else { blink(&p, t); return p }
    p.gy = -7.5 + CGFloat(sin(t * 1.1)) * 0.7
    p.lArm.rot = 70 + 8 * CGFloat(sin(t * 1.6)); p.rArm.rot = -70 + 8 * CGFloat(sin(t * 1.6))
    p.bodyRot = 3 * CGFloat(sin(t * 1.6)); p.eyes = .focused; p.eyeDY = 3; p.eyeDX = 2
    return p
}

/// Reclaimed city: the giraffe: watching it come with wide eyes, reaching up to stroke its nose with eyes closed, then
/// waving it goodbye.
private func giraffePetPose(_ t: Double, giraffe g: Double?) -> Pose {
    var p = Pose(); breathe(&p, t)
    let R = Reclaimed.self
    guard let g else { blink(&p, t); return p }
    let s = R.giraffe(g)
    p.eyeDX = max(-5, min(5, (s.x - R.petX) * 0.12)); p.eyeDY = -3
    if g < R.stroll { p.eyes = .wide; return p }
    if g > R.stroll + 1 && g < R.raiseFrom + 0.5 {
        let k = CGFloat(power2Out(seg(g, R.stroll + 1, R.lowered)))
        p.rArm.rot = -70 * k + 6 * CGFloat(sin(g * 5)) * k; p.rArmReach = 5 * k; p.bodyDY = -1 * k
        if g > R.lowered { p.blink = 0.15 }
        return p
    }
    if g > R.leave { p.lArm.rot = 120 + 25 * CGFloat(sin(g * 6)) }
    blink(&p, t)
    return p
}

/// Mythic: three bows to the shrine, palms together; three sticks of incense set in the burner; a step back, eyes
/// closed, as the smoke curls round; a nod.
private func incensePose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let k = CGFloat(power2Out(seg(t, 0, 0.5)))
    if t < 2.4 {
        let u = CGFloat(sin(min(1, t.truncatingRemainder(dividingBy: 0.8) / 0.8) * .pi))
        p.lArm.rot = 60 * k; p.rArm.rot = -60 * k; p.lArm.dx = 12 * k; p.rArm.dx = -12 * k
        p.bodyRot = 14 * u; p.bodyDY = 3 * u; p.blink = 0.12; p.eyeDY = 2
        return p
    }
    if t < Mythic.light { let kk = CGFloat(power2Out(seg(t, 2.4, 2.9))); p.rArm.rot = 45 * kk; p.rArmReach = 6 * kk; p.bodyRot = 6 * kk; p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 3; return p }
    p.lArm.rot = 60; p.rArm.rot = -60; p.lArm.dx = 12; p.rArm.dx = -12
    if t < 5.5 { p.bodyDX = -2; p.blink = 0.12; return p }
    blink(&p, t); p.eyeDX = 3
    if t > 5.7 && t < 6.1 { p.bodyDY = 2 * CGFloat(sin((t - 5.7) / 0.4 * .pi)) }
    return p
}

/// Mythic: the staff practice, one beat at a time: what the body does, and where the staff is (its angle, its
/// length, how far along it the hand grips), or the gourd raised for a drink.
private struct StaffBeat { var pose = Pose(); var angle: CGFloat = 0; var len: CGFloat = 64; var grip: CGFloat = 0.5; var staff = true; var gourd = false; var hair: CGFloat = -1 }

private func staffBeat(_ t: Double) -> StaffBeat {
    var b = StaffBeat(); breathe(&b.pose, t)
    b.pose.eyes = .focused; b.pose.eyeDX = 4
    if t < 0.4 { b.pose.rArm.rot = 30 * CGFloat(t / 0.4); b.angle = 0; return b }
    if t < Mythic.spinTo {                                                                      // spinning it
        b.pose.rArm.rot = 25 + 8 * CGFloat(sin(t * 6)); b.angle = CGFloat((t - 0.4) * 14); b.pose.bodyDY = CGFloat(abs(sin(t * 7))) * 1.5
        return b
    }
    if t < Mythic.sweepTo {                                                                     // a low sweep
        let k = CGFloat(power2InOut(seg(t, Mythic.spinTo, Mythic.sweepTo)))
        b.pose.rArm.rot = -50 + 110 * k; b.pose.bodyRot = 8 * k; b.pose.bodyDY = 4; b.angle = 0.3; b.grip = 0.2
        return b
    }
    if t < Mythic.thrustTo {                                                                    // a thrust
        let k = CGFloat(sin(seg(t, Mythic.sweepTo, Mythic.thrustTo) * .pi))
        b.pose.rArm.rot = 70; b.pose.rArmReach = 10 * k; b.pose.bodyDX = 4 * k; b.angle = -.pi / 2 + 0.1; b.grip = 0.15
        return b
    }
    if t < Mythic.growTo {                                                                      // it grows, and shrinks back
        let k = CGFloat(sin(seg(t, Mythic.thrustTo, Mythic.growTo) * .pi))
        b.pose.rArm.rot = 70; b.pose.rArmReach = 6; b.angle = -.pi / 2 + 0.1; b.grip = 0.08; b.len = 64 + 150 * k
        b.pose.eyes = k > 0.5 ? .wide : .focused
        return b
    }
    if t < Mythic.plantTo {                                                                     // planted upright, a nod
        b.pose.rArm.rot = 10; b.angle = .pi / 2 * 0.98; b.grip = 0.45; b.pose.eyes = .normal; b.pose.eyeDX = 2
        let u = t - Mythic.growTo
        if u > 0.2 && u < 0.6 { b.pose.bodyDY = 2 * CGFloat(sin((u - 0.2) / 0.4 * .pi)) }
        return b
    }
    if t < Mythic.drinkTo {                                                                     // a drink from the gourd
        b.staff = false; b.gourd = true
        let k = CGFloat(power2Out(seg(t, Mythic.plantTo, Mythic.plantTo + 0.4)))
        b.pose.rArm.rot = -80 * k; b.pose.eyes = .normal; b.pose.blink = t > Mythic.plantTo + 0.5 && t < Mythic.drinkTo - 0.3 ? 0.12 : 1
        b.pose.bodyRot = -6 * k; b.pose.eyeDY = -2
        return b
    }
    if t < Mythic.blow {                                                                        // a hair plucked from the head
        b.staff = false; let k = CGFloat(power2Out(seg(t, Mythic.pluck, Mythic.pluck + 0.3)))
        b.pose.rArm.rot = -150 * k; b.pose.eyes = .normal; b.pose.eyeDY = -3; b.hair = 0
        return b
    }
    if t < Mythic.clonesIn {                                                                    // blown away
        b.staff = false; b.pose.rArm.rot = -60; b.pose.eyes = .normal; b.pose.eyeDX = 5; b.hair = CGFloat((t - Mythic.blow) / (Mythic.clonesIn - Mythic.blow))
        return b
    }
    let loop = 0.4 + (t - Mythic.clonesIn).truncatingRemainder(dividingBy: Mythic.growTo - 0.4)  // practising together
    return staffBeat(min(loop, Mythic.thrustTo - 0.01))
}

private func drawStaff(_ c: CGContext, _ b: StaffBeat, _ t: Double) {
    if b.staff {
        c.saveGState(); c.translateBy(x: 106, y: 30); c.rotate(by: b.angle)
        let x0 = -b.len * b.grip
        c.setFillColor(rgb(0xB8302A)); c.fill(CGRect(x: x0, y: -2.5, width: b.len, height: 5))
        c.setFillColor(rgb(0xE8584A)); c.fill(CGRect(x: x0, y: -2.5, width: b.len, height: 1.5))
        c.setFillColor(rgb(0xE8C23D)); c.fill(CGRect(x: x0, y: -3, width: 8, height: 6)); c.fill(CGRect(x: x0 + b.len - 8, y: -3, width: 8, height: 6))
        c.setFillColor(rgb(0xB8902A)); c.fill(CGRect(x: x0 + 8, y: -3, width: 1.5, height: 6)); c.fill(CGRect(x: x0 + b.len - 9.5, y: -3, width: 1.5, height: 6))
        c.restoreGState()
    }
    if b.gourd {
        c.setFillColor(rgb(0xC89A4A)); c.fillEllipse(in: CGRect(x: 99, y: 22, width: 14, height: 14)); c.fillEllipse(in: CGRect(x: 101.5, y: 13, width: 9, height: 10))
        c.setFillColor(rgb(0xC8302A)); c.fill(CGRect(x: 101, y: 21, width: 10, height: 2.5))
        c.setFillColor(rgb(0xE8C27A)); c.fill(CGRect(x: 102, y: 25, width: 3, height: 4))
    }
    if b.hair >= 0 {                                                                            // a single hair, then blown off
        let u = b.hair
        c.setFillColor(rgb(0xE8C23D)); c.fill(CGRect(x: 104 + u * 40, y: 20 - u * 16, width: 7, height: 1.5))
    }
}

/// Mythic: standing on the cloud, leaning into the flight, the scarf streaming.
private func cloudPose(_ t: Double, _ k: CGFloat) -> Pose {
    var p = Pose(); breathe(&p, t)
    p.lArm.rot = 40 * k; p.rArm.rot = -20 * k; p.bodyRot = 6 * k; p.eyeDX = 4; p.eyes = k > 0.5 ? .wide : .normal
    p.legSY = Array(repeating: 0.85, count: 4)
    return p
}

/// The cloud Claude rides: soft round puffs, a trail of wisps behind.
private func drawCloud(_ c: CGContext, _ t: Double, _ a: CGFloat) {
    let mid = G.body.midX, g = G.ground
    for k in 0..<4 {                                                                              // wisps behind
        let u = CGFloat(k), wob = CGFloat(sin(t * 4 + Double(k))) * 2
        c.setFillColor(rgb(0xF4F4F0).copy(alpha: a * (0.5 - u * 0.1))!); c.fillEllipse(in: CGRect(x: mid - 70 - u * 26, y: g - 6 + wob, width: 30 - u * 4, height: 12 - u * 2))
    }
    c.setFillColor(rgb(0xF4F4F0).copy(alpha: a)!)
    c.fillEllipse(in: CGRect(x: mid - 56, y: g - 10, width: 112, height: 22)); c.fillEllipse(in: CGRect(x: mid - 34, y: g - 20, width: 40, height: 26))
    c.fillEllipse(in: CGRect(x: mid + 2, y: g - 16, width: 36, height: 22))
    c.setFillColor(rgb(0xC8D4E0).copy(alpha: a)!); c.fill(CGRect(x: mid - 46, y: g + 7, width: 92, height: 4))
}

/// Zone: a hand to the lid, then bent over the open crate rummaging; out comes a find: a look, a nod, into the
/// pack. The rare find (a gold chain or a graphics card): wide eyes, held high, jumps of joy.
private func lootPose(_ t: Double, rare: Bool) -> Pose {
    var p = Pose(); breathe(&p, t)
    if t < Zone.lid { let k = CGFloat(power2Out(seg(t, 0, Zone.lid))); p.rArm.rot = 40 * k; p.bodyRot = 6 * k; p.eyeDX = 4; p.eyeDY = 3; return p }
    if t < Zone.find {
        p.bodyDY = 8; p.bodyRot = 10; p.rArm.rot = 60 + 20 * CGFloat(sin(t * 9)); p.lArm.rot = 20 + 10 * CGFloat(sin(t * 7))
        p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 4
        return p
    }
    let k = CGFloat(power2Out(seg(t, Zone.find, Zone.find + 0.4)))
    if rare {
        if t < Zone.find + 0.4 { p.rArm.rot = -115 * k; p.eyes = .wide; p.eyeDY = -3; return p }
        var h = happyPose(t - Zone.find - 0.4); h.rArm.rot = -115; h.eyeDY = -3; return h
    }
    if t < Zone.find + 1.0 { p.rArm.rot = -50 * k; p.eyeDX = 4; p.eyeDY = -1; blink(&p, t); return p }
    let s = CGFloat(power2InOut(seg(t, Zone.find + 1.0, Zone.find + 1.4)))
    p.rArm.rot = -50 + 110 * s                                                                               // into the pack
    if t > Zone.find + 1.3 && t < Zone.find + 1.7 { p.bodyDY = 2 * CGFloat(sin((t - Zone.find - 1.3) / 0.4 * .pi)) }   // a nod
    return p
}

/// Zone: headphones on at the radio post: a hand turning a dial, the other at an ear, a nod when a voice comes in.
private func radioPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    p.rArm.rot = 28 + 5 * CGFloat(sin(t * 3)); p.rArmReach = 4; p.lArm.rot = -55
    p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 1
    if fmod(t, 3.5) > 2.8 { p.eyes = .normal; p.eyeDY = -1; p.bodyDY = 2 * CGFloat(sin((fmod(t, 3.5) - 2.8) / 0.7 * .pi)); blink(&p, t) }
    return p
}

/// Zone: in front of the armory: the eyes go from rifle to rifle, row by row; a wipe of the glass; a nod.
private func armoryPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    if t < 4 {
        let i = Int(t / 0.65) % 6
        p.eyeDX = i % 2 == 0 ? 2 : 5; p.eyeDY = [-3, -3, 0, 0, 3, 3][i]
        if i == 5 { p.eyes = .wide }
        return p
    }
    if t < 5.4 { p.rArm.rot = -40 + 16 * CGFloat(sin(t * 10)); p.rArmReach = 4; p.eyeDX = 4; p.eyes = .focused; return p }
    p.eyeDX = 3; blink(&p, t)
    if t > 5.6 && t < 6.0 { p.bodyDY = 2 * CGFloat(sin((t - 5.6) / 0.4 * .pi)) }
    return p
}

/// Zone: the offering set on the altar, a step back to watch the circle flare, then a lean in for what lies there
/// now: looked at; or, the precious thing, held high with jumps of joy.
private func offerPose(_ t: Double, rare: Bool) -> Pose {
    var p = Pose(); breathe(&p, t)
    if t < Zone.place { let k = CGFloat(power2Out(seg(t, 0.2, Zone.place))); p.rArm.rot = 45 * k; p.rArmReach = 4 * k; p.bodyRot = 8 * k; p.eyeDX = 4; p.eyeDY = 3; return p }
    if t < Zone.reward {
        let k = CGFloat(power2Out(seg(t, Zone.place, Zone.place + 0.4))); p.bodyDX = -4 * k; p.eyeDX = 4; p.eyeDY = 1
        if t > Zone.place + 0.6 { p.eyes = .wide }
        return p
    }
    if t < Zone.take { let k = CGFloat(power2Out(seg(t, Zone.reward, Zone.take))); p.bodyDX = -4 * (1 - k); p.rArm.rot = 45 * k; p.bodyRot = 8 * k; p.eyeDX = 4; p.eyeDY = 3; return p }
    let k = CGFloat(power2Out(seg(t, Zone.take, Zone.take + 0.4)))
    if rare { if t < Zone.take + 0.4 { p.rArm.rot = -115 * k; p.eyes = .wide; return p }; var h = happyPose(t - Zone.take - 0.4); h.rArm.rot = -115; return h }
    p.rArm.rot = -60 * k; p.eyeDX = 3; p.eyeDY = -2; blink(&p, t)
    return p
}

/// Zone: sitting on the stool at the workbench: wiping and fixing, now and then a look up and a blink.
private func benchPose(_ t: Double) -> Pose {
    var p = Pose()
    p.bodyDY = 14; p.legSY = Array(repeating: 0.55, count: 4)
    p.rArm.rot = 20 + 12 * CGFloat(sin(t * 7)); p.rArmReach = 4; p.lArm.rot = 30
    if fmod(t, 4) > 3.3 { p.eyeDX = 3; blink(&p, t); return p }
    p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 3
    return p
}

/// Alpine: climbing the ice cliff's face, seen from behind: the axes swing up in turn, the legs push.
private func climbPose(_ k: Double) -> Pose {
    var p = Pose(); p.back = true
    let ph = k * 7 * 2 * .pi, s = CGFloat(sin(ph))
    p.lArm.rot = 120 + 25 * s; p.rArm.rot = -(120 - 25 * s)
    p.legSY = [1 - 0.12 * max(0, s), 1 - 0.12 * max(0, -s), 1 - 0.12 * max(0, s), 1 - 0.12 * max(0, -s)]
    p.gy = -2 * abs(s)
    return p
}

/// Alpine: goggles down and a crouch at the start; down the run in a rider's stance, arms out; over the kicker in a
/// tuck (the big trick: a flat spin with a grab, seen from behind halfway round); land, absorb, and a cheer.
private func skiPose(_ t: Double, _ w: WorldState) -> Pose {
    var p = Pose()
    if t < Director.slideCrouch {
        let k = CGFloat(power2Out(seg(t, 0, 0.5))); p.bodyDY = 8 * k; p.legSY = Array(repeating: 1 - 0.3 * k, count: 4)
        p.lArm.rot = 25 * k; p.rArm.rot = -25 * k; p.eyes = .focused; p.eyeDX = 4
        return p
    }
    guard let l = w.slideLand else {
        let u = World.fixedX[.dune].map { (w.claudeX - $0 - World.duneFoot - Alpine.kickerTo) / 26 } ?? -1
        if u >= 0 && u <= 1 {                                         // in the air off the kicker
            let air = Alpine.kickerTop * (1 - u) + 5.5 * CGFloat(sin(Double(u) * .pi))
            p.gy = -air * G.viewUnits / 30; p.bodyDY = 10; p.legSY = Array(repeating: 0.75, count: 4)
            p.lArm.rot = 70; p.rArm.rot = -70; p.eyeDX = 3; p.eyeDY = 1
            if w.slideTumble && u > 0.25 && u < 0.75 { p.back = true; p.rArm.rot = 35; p.lArm.rot = 90 }
            return p
        }
        p.bodyDY = 8 + CGFloat(sin(t * 31)) * 0.6; p.legSY = Array(repeating: 0.8, count: 4)
        p.lArm.rot = 60; p.rArm.rot = -30; p.bodyRot = -3; p.eyes = .focused; p.eyeDX = 4
        return p
    }
    if l < 0.3 { let k = CGFloat(1 - l / 0.3); p.bodyDY = 12 * k; p.legSY = Array(repeating: 1 - 0.35 * k, count: 4); p.lArm.rot = 50 * k; p.rArm.rot = -50 * k; return p }
    if w.slideTumble { return happyPose(l - 0.3) }
    if l < 1.1 { let k = CGFloat(sin(seg(l, 0.3, 1.1) * .pi)); p.rArm.rot = -130 * k; p.eyeDY = -2 * k; return p }   // a fist up
    return p
}

/// Desert: a palm on the first stele while its rune lights; most times it fades and Claude shrugs; when the steles
/// wake, wide eyes following the light along the ruins, then a happy dance.
private func runePose(_ t: Double, awake: Bool) -> Pose {
    var p = Pose(); breathe(&p, t)
    let reach = CGFloat(power2Out(seg(t, 0, 0.5))) * CGFloat(1 - seg(t, awake ? 3.0 : 1.8, awake ? 3.3 : 2.1))
    p.rArmReach = 7 * reach; p.rArm.rot = 4 * reach; p.eyeDX = 4; p.eyeDY = 1
    if t < 1.6 { p.eyes = .focused; return p }
    if !awake {
        let k = CGFloat(seg(t, 2.2, 2.6)) * CGFloat(1 - seg(t, 3.8, 4.2))
        p.bodyRot = 4 * k; p.lArm.rot = 40 * k; p.rArm.rot = -40 * k; p.eyeDY = 2; blink(&p, t)
        return p
    }
    if t < 5.6 { p.eyes = .wide; p.eyeDX = t < 3.0 ? 4 : -4; p.bodyRot = t < 3.0 ? 0 : -2; return p }
    return happyPose(t - 5.6)
}

/// Village: kneel by the brazier, lift the kettle and pour, set it back; then the cup in both hands: a blow on it,
/// two slow sips with the eyes closed, and the cup set down.
let teaPour = (1.2, 3.0), teaCup = (3.2, 8.6)
private func teaPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let k = CGFloat(power2Out(seg(t, 0, 0.8)))
    p.bodyDY = 18 * k; p.legSY = Array(repeating: 1 - 0.68 * k, count: 4); p.eyeDX = 3; p.eyeDY = 2
    if t < teaPour.0 { p.rArmReach = 6 * CGFloat(seg(t, 0.8, 1.2)); return p }
    if t < teaPour.1 {                                                     // lift, tip, pour, level
        let tip = CGFloat(seg(t, 1.5, 1.8)) * CGFloat(1 - seg(t, 2.6, 2.9))
        p.rArmReach = 6; p.rArm.rot = -20 + 18 * tip; p.lArm.rot = 10; p.eyes = .focused
        return p
    }
    if t < teaCup.0 { p.rArmReach = 6 * CGFloat(1 - seg(t, 3.0, 3.2)); return p }
    if t < teaCup.1 {
        let sip = CGFloat(max(seg(t, 4.4, 4.8) * (1 - seg(t, 5.6, 6.0)), seg(t, 6.6, 7.0) * (1 - seg(t, 7.8, 8.2))))
        p.rArm.rot = -40 - 40 * sip; p.lArm.rot = 40 + 40 * sip; p.lArm.dx = 10; p.rArm.dx = -8
        p.eyeDX = 0; p.eyeDY = 3
        if sip > 0.5 { p.blink = 0.12 } else { blink(&p, t) }
        return p
    }
    p.rArmReach = 4 * CGFloat(1 - seg(t, 8.6, 9.0)); blink(&p, t)
    return p
}

/// Sea: a hand into the pouch, a toss of food, then watching the fish circle; a hop of joy if a turtle comes.
private func feedPose(_ t: Double, turtle: Bool) -> Pose {
    var p = Pose(); breathe(&p, t)
    if t < Ocean.toss {
        let k = CGFloat(power2Out(seg(t, 0.1, 0.7))), toss = CGFloat(power2Out(seg(t, 0.9, Ocean.toss)))
        p.rArm.rot = 30 * k - 90 * toss; p.rArmReach = 4 * toss; p.eyeDX = 4; p.eyeDY = 2 - 4 * toss
        return p
    }
    if turtle && t > Ocean.turtleEat {
        var h = happyPose(t - Ocean.turtleEat); h.eyeDX = 4; return h
    }
    let a = (t - Ocean.toss) * 1.5
    p.rArm.rot = -20 * CGFloat(1 - seg(t, Ocean.toss, Ocean.toss + 0.6)); p.eyeDX = 3 + 2 * CGFloat(cos(a)); p.eyeDY = -1 + CGFloat(sin(a))
    if turtle && t > Ocean.turtleIn { p.eyes = .wide; p.eyeDX = 5 }
    blink(&p, t)
    return p
}

/// Blocks: a block carried in both hands, set on the little tower (higher each time), a pat, a step back to admire.
private func buildPose(_ t: Double, level: Int) -> Pose {
    var p = Pose(); breathe(&p, t)
    let up = CGFloat(level) * 30, k = CGFloat(power2InOut(seg(t, 0.6, Blockworld.place)))
    if t < Blockworld.place { p.rArm.rot = -10 - up * k; p.lArm.rot = 10; p.rArmReach = 6 * k; p.eyeDX = 4; p.eyeDY = -CGFloat(level) * k; return p }
    if t < 2.6 {
        let pat = CGFloat(abs(sin((t - Blockworld.place) * 9)))
        p.rArm.rot = -10 - up + 8 * pat; p.rArmReach = 6; p.eyeDX = 4; p.eyeDY = -CGFloat(level); p.eyes = .focused
        return p
    }
    p.bodyDX = -2; p.eyeDX = 4; p.eyeDY = -CGFloat(level) - 1; p.lArm.rot = 30; p.rArm.rot = -30
    if t > 3 { return happyPose(t - 3) }
    return p
}

/// Blocks: ore into the furnace's mouth, a wait while it burns (a tap of the foot), the ingot out and held up.
private func smeltPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    if t < Blockworld.oreIn + 0.3 { let k = CGFloat(power2Out(seg(t, 0.2, Blockworld.oreIn))); p.rArmReach = 9 * k; p.rArm.rot = 48 * k; p.bodyRot = 4 * k; p.eyeDX = 4; p.eyeDY = 3; return p }
    if t < Blockworld.ingotOut {
        p.eyeDX = 4; p.eyeDY = 2; p.legRot[3] = CGFloat(abs(sin(t * 6))) * -8; blink(&p, t)
        return p
    }
    if t < Blockworld.ingotOut + 0.5 { p.rArmReach = 9; p.rArm.rot = 48; p.bodyRot = 4; p.eyeDX = 4; p.eyeDY = 3; return p }
    let k = CGFloat(power2Out(seg(t, Blockworld.ingotOut + 0.5, Blockworld.ingotOut + 0.9)))
    p.rArm.rot = 48 - 150 * k; p.eyeDX = 3; p.eyeDY = -2 * k; p.eyes = k > 0.9 ? .wide : .normal
    return p
}

/// Jungle: a hand on the vat's glass, leaning in to watch the egg; when it hatches, wide eyes, then a happy hop.
private func eggPose(_ t: Double, hatch: Bool) -> Pose {
    var p = Pose(); breathe(&p, t)
    let k = CGFloat(power2Out(seg(t, 0, 0.5))) * CGFloat(1 - seg(t, hatch ? 3.6 : 5.2, hatch ? 3.9 : 5.6))
    p.rArmReach = 5 * k; p.rArm.rot = 6 * k; p.bodyRot = 3 * k; p.eyeDX = 4; p.eyeDY = 1
    if hatch && t >= Jungle.crack {
        if t < Jungle.babyOut { p.eyes = .wide; p.bodyDX = -2; return p }
        var h = happyPose(t - Jungle.babyOut); h.eyeDX = -3; return h
    }
    if t > 1.5 && t < 4.5 { p.eyes = .focused }
    blink(&p, t)
    return p
}

/// Pirate: the spyglass up to the eye for a while, sweeping slowly; now and then lowered for a look with the
/// naked eye.
func spyglassUp(_ t: Double) -> Double { let u = t.truncatingRemainder(dividingBy: 7); return u < 0.4 ? u / 0.4 : u < 5.6 ? 1 : u < 6 ? (6 - u) / 0.4 : 0 }
private func spyglassPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let up = CGFloat(spyglassUp(t))
    p.rArm.rot = -55 * up; p.rArm.dx = -10 * up; p.rArm.dy = -8 * up
    p.bodyRot = CGFloat(sin(t * 0.5)) * 1.5 * up
    p.eyeDX = 4; p.eyeDY = -2
    if up > 0.5 { p.eyes = .focused } else { blink(&p, t) }
    return p
}

/// Pirate: four strokes of the shovel, a look into the hole, the find held up (a shrug for a shell or a bottle,
/// a jump for joy for gold), then two strokes to fill it in.
private func digPose(_ t: Double, gold: Bool, high: Bool = false) -> Pose {
    var p = Pose()
    let fill = gold ? digFillGold : digFill
    if t < digStrokes || t >= fill {
        let u = (t < digStrokes ? t : t - fill).truncatingRemainder(dividingBy: 0.8) / 0.8
        let dig = CGFloat(u < 0.5 ? power2InOut(u / 0.5) : 1 - power2InOut((u - 0.5) / 0.5))
        p.rArm.rot = 30 * dig - 10; p.rArmReach = 3; p.lArm.rot = 20 * dig; p.bodyRot = 5 * dig; p.bodyDY = 3 * dig
        p.eyes = .focused; p.eyeDX = 4; p.eyeDY = 3
        return p
    }
    if t < digStrokes + 0.4 { p.bodyRot = 8; p.bodyDY = 4; p.eyeDX = 4; p.eyeDY = 4; p.eyes = .wide; return p }   // a look in
    let k = CGFloat(power2Out(seg(t, digStrokes + 0.4, digStrokes + 0.8)))
    if gold {                                                             // gold: up it goes, and a jump for joy
        if t < digStrokes + 0.8 { p.rArm.rot = -115 * k; p.eyes = .wide; p.eyeDY = -3; return p }
        var h = happyPose(t - digStrokes - 0.8); h.rArm.rot = -115; h.eyeDY = -3; if high { h.gy *= 2.4 }; return h
    }
    p.rArm.rot = -105 * k; p.eyeDX = 2; p.eyeDY = -3
    if t > digStrokes + 1.4 { p.lArm.rot = 35; p.bodyRot = 3; blink(&p, t) }                              // a shrug
    return p
}

/// Factory: crouch to the ore cart, lift a lump of ore, set it on the belt, dust off the hands and watch it go.
private func orePose(_ t: Double) -> Pose {
    var p = Pose()
    if t < 0.6 {
        let k = CGFloat(power2Out(seg(t, 0, 0.45)))
        p.bodyDY = 9 * k; p.legSY = Array(repeating: 1 - 0.3 * k, count: 4); p.lArm.rot = -30 * k; p.rArm.rot = 40 * k
        p.eyeDX = -3; p.eyeDY = 3
        return p
    }
    if t < Director.oreDrop {
        let up = CGFloat(power2Out(seg(t, 0.6, 1.0))), down = CGFloat(power2InOut(seg(t, 1.15, Director.oreDrop)))
        p.bodyDY = 9 * (1 - up); p.legSY = Array(repeating: 1 - 0.3 * (1 - up), count: 4)
        p.rArm.rot = 40 - 140 * up + 125 * down; p.lArm.rot = 60 * up * (1 - down); p.rArmReach = 6 * down
        p.eyeDX = 4; p.eyeDY = 2 * down
        return p
    }
    breathe(&p, t)
    let clap = CGFloat(abs(sin((t - Director.oreDrop) * 14))) * CGFloat(1 - seg(t, 2.3, 2.5))
    p.lArm.rot = 20 + 15 * clap; p.rArm.rot = -20 - 15 * clap; p.eyeDX = 4
    return p
}

/// Factory: goggles down, then the wrench: a strike every 0.45 s against the jammed assembler; when it starts up
/// again, a step back and a happy hop.
private func repairPose(_ t: Double) -> Pose {
    var p = Pose()
    if t < 0.4 { p.lArm.rot = 70 * CGFloat(sin(t / 0.4 * .pi)); p.eyeDX = 3; return p }   // goggles down
    if t < Director.repairFixed {
        let u = (t - 0.4).truncatingRemainder(dividingBy: 0.45) / 0.45
        let swing = CGFloat(u < 0.7 ? power2InOut(u / 0.7) : 1 - (u - 0.7) / 0.3)
        p.rArm.rot = -70 + 80 * swing; p.rArmReach = 4; p.lArm.rot = 15; p.eyes = .focused; p.eyeDX = 4
        p.bodyRot = 2 * swing; p.bodyDX = 1.5 * swing
        return p
    }
    if t < 4.1 { p.eyes = .wide; p.eyeDX = 4; p.bodyDX = -2; return p }
    return happyPose(t - 4.1)
}

/// Factory: a hand on the console's joystick, eyes up on the arm as it waves back; a laugh.
private func armPose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    let k = CGFloat(power2Out(seg(t, 0, 0.5))) * CGFloat(1 - seg(t, 4.8, 5.3))
    p.rArmReach = 5 * k; p.rArm.rot = (8 + CGFloat(sin(t * 5)) * 10 * CGFloat(seg(t, 0.8, 1.2))) * k
    p.eyeDX = 4; p.eyeDY = -3 * k
    if t > 2.2 && t < 4.2 { p.bodyDY = CGFloat(abs(sin(t * 9))) * 2 }
    if fmod(t, 3.1) > 2.95 { p.blink = 0.15 }
    return p
}

/// Jungle: standing still before the temple, eyes closed, hands together; a slow breath. Desert: the same, sitting.
private func meditatePose(_ t: Double, seated: Bool = false) -> Pose {
    var p = Pose(); breathe(&p, t)
    let k = CGFloat(power2Out(seg(t, 0, 0.8)))
    p.lArm.rot = 60 * k; p.rArm.rot = -60 * k; p.lArm.dx = 12 * k; p.rArm.dx = -12 * k
    p.blink = t > 0.8 ? 0.12 : 1; p.eyeDY = 2 * k
    p.bodyDY = CGFloat(sin(t * 0.9)) * 0.8
    if seated { p.bodyDY += 18; p.legSY = Array(repeating: 0.32, count: 4) }
    return p
}

/// City: eating noodles at the stall: bowl in hand, chopsticks up and down.
private func noodlePose(_ t: Double) -> Pose {
    var p = Pose(); breathe(&p, t)
    p.rArm.rot = -30; p.rArmReach = 2; p.eyeDX = 3; p.eyeDY = 2
    p.bodyDY = CGFloat(abs(sin(t * 4))) * 1.2
    if fmod(t, 3.1) > 2.9 { p.blink = 0.15 }
    return p
}

/// City: coin in, a can drops, pick it up, drink.
private func vendPose(_ t: Double) -> Pose {
    var p = Pose()
    if t < 1 { p.rArmReach = 8 * CGFloat(sin(t * .pi)); p.eyeDX = 3 }
    else if t < 1.9 { let k = CGFloat(sin(seg(t, 1.2, 1.9) * .pi)); p.bodyDY = 8 * k; p.rArm.rot = 40 * k; p.eyeDY = 3 }
    else { p.rArm.rot = -60; p.bodyRot = -3; p.eyeDY = -1; blink(&p, t) }
    return p
}

/// City: playing an arcade cabinet: hands on the buttons, a little hop on a win every 5 s.
private func arcadePose(_ t: Double) -> Pose {
    var p = Pose()
    p.rArmReach = 4; p.rArm.rot = -6 + CGFloat(sin(t * 11)) * 5; p.lArm.rot = 10 + CGFloat(sin(t * 13 + 1)) * 5
    p.eyeDX = 4; p.eyeDY = 1
    let u = fmod(t, 5)
    if u > 4.4 { p.gy = -CGFloat(sin((u - 4.4) / 0.6 * .pi)) * 10; p.lArm.rot = 70; p.rArm.rot = -70 }
    return p
}

/// Eating an apple: little chewing bobs, eyes on the apple, a blink now and then.
private func eatPose(_ t: Double) -> Pose {
    var p = Pose()
    let chew = abs(sin(t * 7))
    p.bodyDY = CGFloat(1.5 * chew)
    p.rArm.rot = -35
    p.eyeDX = 3; p.eyeDY = 2
    blink(&p, t)
    return p
}

/// Kicking the ball: a quick lean and the front leg swings forward, then back to the scuttle.
private func kickPose(_ t: Double) -> Pose {
    guard t < 0.4 else { return walkPose(t) }
    var p = Pose()
    let k = CGFloat(sin(min(1, t / 0.25) * .pi))
    p.legRot[3] = -45 * k
    p.legRot[2] = -10 * k
    p.bodyRot = 4 * k
    p.eyeDX = 4
    return p
}

private let hammerPeriod = 0.72
private let hammerImpact = 0.58

private func hammerAngle(_ u: Double) -> Double {
    if u < 0.34 { return lerp(95, -35, power2Out(u / 0.34)) }               // wind up
    if u < 0.48 { return -35 - 5 * sin(.pi * (u - 0.34) / 0.14) }           // anticipation
    if u < hammerImpact { return lerp(-35, 95, power3In((u - 0.48) / 0.10)) } // strike
    return 95 - 10 * sin(.pi * (u - hammerImpact) / (hammerPeriod - hammerImpact)) // rebound
}

private func workingPose(_ t: Double) -> Pose {
    var p = Pose()
    let u = fmod(t, hammerPeriod)
    let ang = hammerAngle(u)
    p.rArm.rot = CGFloat(ang)
    p.bodyRot = CGFloat((ang - 30) / 65 * 2.5)
    p.bodyDX = CGFloat((ang - 30) / 65 * 1.5)
    if u >= hammerImpact {
        let k = 1 - (u - hammerImpact) / (hammerPeriod - hammerImpact)
        p.bodySY = 1 - 0.05 * CGFloat(k)
        p.lArm.dy = 2 * CGFloat(k)
    }
    p.eyes = .normal                 // eyes fully open while working
    p.eyeDX = 3
    p.rArmReach = 11                 // hammer arm is longer: reaches a full square out of the body
    for i in 0..<4 { p.legRot[i] = p.bodyRot * 0.8 }
    return p
}

private func waitingPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    blink(&p, t)
    p.eyeDY = -2
    // Shrug: both hands fully out (whole 22x22 squares, touching the body). They pop up with
    // the shoulders, hang there a beat, then drop with a little overshoot bounce and rest.
    let u = fmod(t, 1.6)
    var lift = 0.0                                   // + = up
    if u < 0.14 { lift = power2Out(u / 0.14) }                                    // quick pop up
    else if u < 0.55 { lift = 1 }                                                 // hold the shrug
    else if u < 0.68 { lift = lerp(1, -0.45, power3In(seg(u, 0.55, 0.68))) }      // drop
    else if u < 0.84 { lift = lerp(-0.45, 0.15, power2Out(seg(u, 0.68, 0.84))) }  // bounce back up
    else if u < 0.96 { lift = lerp(0.15, 0, power2InOut(seg(u, 0.84, 0.96))) }    // settle
    p.lArm.dx = -11
    p.rArm.dx = 11
    let handsLower: CGFloat = 9                      // whole shrug sits lower on the body
    p.lArm.dy += handsLower - CGFloat(8 * lift)
    p.rArm.dy += handsLower - CGFloat(8 * lift)
    p.bodyDY -= CGFloat(3 * max(0, lift))            // shoulders come up with the hands
    p.eyeDY -= CGFloat(1 * max(0, lift))
    return p
}



// Flag waver, matched to the reference clip: the pole always stays vertical and the flag is
// a sequence of drawn poses (edge-on, streaming right, streaming left, up-left), one per
// 80 ms. The hand pulls against the flag, the body sways opposite to it (feet planted), and
// the low left hand drops when the body shifts left. The first three poses (the flag rising)
// play once, then the loop repeats.
private let flagFrame = 0.08
private enum FlagShape { case limp, half, edge, right, left, leftHigh }
private struct FlagKey { let shape: FlagShape; let sway: CGFloat; let hand: CGFloat; let lhand: CGFloat }
private let flagRise: [FlagKey] = [
    FlagKey(shape: .limp, sway: 0, hand: 0, lhand: 0),
    FlagKey(shape: .half, sway: 0, hand: 0, lhand: 0),
    FlagKey(shape: .edge, sway: -2, hand: -1, lhand: 0),
]
private let flagLoop: [FlagKey] = [
    FlagKey(shape: .right, sway: -5, hand: -3, lhand: 4),
    FlagKey(shape: .right, sway: -5, hand: -4, lhand: 4),
    FlagKey(shape: .edge, sway: 0, hand: 0, lhand: 0),
    FlagKey(shape: .edge, sway: 0, hand: 0, lhand: 0),
    FlagKey(shape: .left, sway: 4, hand: 3, lhand: 0),
    FlagKey(shape: .left, sway: 4, hand: 4, lhand: 0),
    FlagKey(shape: .leftHigh, sway: 4, hand: 5, lhand: 0),
    FlagKey(shape: .leftHigh, sway: 0, hand: 5, lhand: 0),
    FlagKey(shape: .edge, sway: 0, hand: 0, lhand: 0),
]

private func flagKey(_ tf: Double) -> FlagKey {
    let step = Int(tf / flagFrame)
    return step < flagRise.count ? flagRise[step] : flagLoop[(step - flagRise.count) % flagLoop.count]
}

private func flagPose(_ tf: Double) -> Pose {
    var p = Pose()
    let k = flagKey(tf)
    p.eyes = .happy
    p.rArmHidden = true
    p.bodyDX = k.sway
    p.legUpperDX = k.sway
    p.bodyDY = 1.5 * CGFloat(abs(sin(tf * 2 * .pi / 0.9)))   // vibing to the beat
    p.lArm.dx = -11                            // left hand fully out: the whole 22x22 square
    p.lArm.dy = 10 + k.lhand
    return p
}

/// Flag cells for a pose as (column, row): column 0 is the pole, negative is left;
/// row 0 is level with the top of the pole and rows grow downwards. Outlines traced from
/// the reference clip (cells are ~0.4 of a leg wide, the flag ~11 cells across).
private func flagCells(_ shape: FlagShape) -> [(Int, Int)] {
    var cells: [(Int, Int)] = []
    func column(_ c: Int, _ top: Int, _ bottom: Int, ragged: Bool = false) {
        guard bottom >= top else { return }
        for r in top...bottom where !(ragged && (r - top) % 2 == 1) { cells.append((c, r)) }
    }
    switch shape {
    case .limp:                                    // hanging down the pole
        column(1, 0, 4)
        column(2, 1, 5, ragged: true)
    case .half:                                    // lifting out to the right, still drooping
        for c in 1...5 { column(c, c / 2, c / 2 + 3, ragged: c == 5) }
    case .edge:                                    // turning through: a stub left, bulk right
        column(-1, 0, 3)
        for c in 1...4 { column(c, c / 3, 5 - c / 2, ragged: c == 4) }
    case .right:                                   // streaming right, sloping down to the tip
        for c in 1...7 { let top = max(0, (c - 2) / 2); column(c, top, top + 3, ragged: c == 7) }
    case .left:                                    // streaming left, the far end curling down
        for c in 1...6 {
            let top = c <= 4 ? 0 : c - 4
            let bottom = c <= 3 ? 3 : c
            column(-c, top, bottom, ragged: c == 6)
        }
    case .leftHigh:                                // whipped up-left, far end flicked up a row
        for c in 1...7 {
            let top = c >= 4 ? -1 : 0
            let bottom = c <= 3 ? 4 : 3
            column(-c, top, bottom, ragged: c == 7)
        }
    }
    return cells
}

/// How far up the view reaches: zooms out for the flag so the pole fits in the 30 pt bar.
private func viewTop(_ sc: Scene) -> CGFloat {
    G.viewTop   // the done flag fits at normal size; Claude never shrinks
}


// MARK: - Poses for the extra moods

private func thinkingPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    let sway = sin(t * 2 * .pi / 3.2)
    p.eyeDX = CGFloat(3 + 2 * sway)          // eyes drift up and to the side, mulling it over
    p.eyeDY = -3
    p.bodyRot = CGFloat(1.2 * sway)
    p.rArm.rot = CGFloat(-38 + 5 * sin(t * 2 * .pi / 1.6))   // hand up at the chin
    if fmod(t, 4.1) > 3.95 { p.blink = 0.15 }
    return p
}

private func readingPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    let s = sin(t * 2 * .pi / 2.4)
    p.rArmReach = 11
    p.rArm.rot = CGFloat(-8 + 16 * s)         // sweep the magnifier across the page
    p.eyeDX = CGFloat(3 + 2.5 * s)
    p.eyeDY = 1
    if fmod(t, 3.3) > 3.18 { p.blink = 0.15 }
    return p
}

private func subagentPose(_ t: Double) -> Pose {
    var p = Pose()
    breathe(&p, t)
    p.rArm.rot = CGFloat(-68 + 14 * sin(t * 2 * .pi / 0.7))  // waving them off to work
    p.eyeDX = 3
    p.bodyRot = CGFloat(1.5 * sin(t * 2 * .pi / 0.7))
    blink(&p, t)
    return p
}

private func compactPose(_ t: Double) -> Pose {
    var p = Pose()
    let k = abs(sin(t * .pi / 1.1))           // squeeze, release, squeeze...
    p.bodySY = 1 - 0.17 * CGFloat(k)
    p.lArm.dx = 8 * CGFloat(k)                // hands press in on the body
    p.rArm.dx = -8 * CGFloat(k)
    p.lArm.dy = 3 * CGFloat(k); p.rArm.dy = 3 * CGFloat(k)
    for i in 0..<4 { p.legSY[i] = 1 + 0.08 * CGFloat(k) }
    p.eyes = .focused
    return p
}

private func sleepingPose(_ t: Double) -> Pose {
    var p = Pose()
    let b = sin(t * 2 * .pi / 4.5)
    p.bodySY = 1 + 0.035 * CGFloat(b)
    p.bodyDY = 3
    p.bodyRot = 3
    p.lArm.dy = 3 - 1.2 * CGFloat(b); p.rArm.dy = 3 - 1.2 * CGFloat(b)
    p.blink = 0.12                            // eyes shut
    p.eyeDY = 2
    return p
}

// MARK: - Renderer

enum Costume { case santaHat, ghost, spaceHelmet, bubbleHelmet, downJacket, tactical, monkeyKing, flannel, islandCloak, bandana, pithHelmet, visor, minerHat, wizardHat, desertHood, safetyHat }

enum Renderer {
    /// What Claude wears today (set per frame from the special day): a red hat at Christmas, a sheet at Halloween.
    static var costume: Costume?
    static var costumeT = 0.0          // seconds, for what moves on a costume (the desert scarf's tail)
    static var gogglesDown = false     // factory: goggles over the eyes while Claude repairs
    static var fruit: UInt32 = 0xC8463D
    static var suit = false             // the moon: Claude in a white spacesuit
    /// Sleeves, trousers and boots for worlds whose outfit covers the arms and legs (the alpine jacket, the zone's kit).
    static var outfit: (sleeve: UInt32, pants: UInt32, boot: UInt32)?
    private static let suitWhite = rgb(0xE8E8EC)
    /// What Claude wears in each world.
    static func themeCostume(_ t: WorldTheme) -> Costume? {
        switch t {
        case .riverside: return nil
        case .moon: return .spaceHelmet
        case .ocean: return .bubbleHelmet
        case .pirate: return .bandana
        case .village: return nil
        case .jungle: return .pithHelmet
        case .cyber: return .visor
        case .blocks: return nil
        case .dungeon: return .wizardHat
        case .desert: return .desertHood
        case .factory: return .safetyHat
        case .alpine: return .downJacket
        case .zone: return .tactical
        case .mythic: return .monkeyKing
        case .reclaimed: return .flannel
        case .cursed: return .islandCloak
        }
    }
    private static let playMoods: Set<Mood> = Set(Mood.groups.filter { ["Idle", "World", "Seasons & surprises", "World specials", "Touch"].contains($0.0) }
                                                    .flatMap(\.1))

    private static func drawCostume(_ c: CGContext, _ p: Pose) {
        switch costume {
        case .santaHat:
            c.setFillColor(rgb(0xC8302A))
            c.beginPath(); c.move(to: CGPoint(x: 34, y: -1)); c.addLine(to: CGPoint(x: 80, y: -1))
            c.addLine(to: CGPoint(x: 70, y: -17)); c.closePath(); c.fillPath()
            c.setFillColor(rgb(0xF4F1EA))
            c.fill(CGRect(x: 30, y: -3, width: 54, height: 6)); c.fill(CGRect(x: 69, y: -21, width: 7, height: 7))
        case .ghost:
            c.setFillColor(rgb(0xEDEAE4))
            c.fill(CGRect(x: 4, y: -8, width: 99, height: 66))
            c.fill(CGRect(x: 10, y: -14, width: 87, height: 8))
            for i in 0..<4 { c.fill(CGRect(x: 4 + CGFloat(i) * 26, y: 58, width: 20, height: 8)) }   // ragged hem
            if !p.back {
                c.setFillColor(C.eye)
                c.fill(CGRect(x: G.eyeX[0] + p.eyeDX, y: G.eyeY + p.eyeDY, width: G.eyeSize, height: G.eyeSize * max(0.15, p.blink)))
                c.fill(CGRect(x: G.eyeX[1] + p.eyeDX, y: G.eyeY + p.eyeDY, width: G.eyeSize, height: G.eyeSize * max(0.15, p.blink)))
            }
        case .spaceHelmet:                                  // the suit's helmet: a white dome, a gold-rimmed visor
            let white = rgb(0xE8E8EC), rim = rgb(0xC9A24A)
            c.setFillColor(white); c.fill(CGRect(x: 6, y: -16, width: 95, height: 14)); c.fill(CGRect(x: 14, y: -20, width: 79, height: 6))
            c.fill(CGRect(x: 6, y: -2, width: 10, height: 34)); c.fill(CGRect(x: 91, y: -2, width: 10, height: 34))
            c.setFillColor(rim); c.fill(CGRect(x: 14, y: 2, width: 79, height: 2)); c.fill(CGRect(x: 14, y: 30, width: 79, height: 2))
            c.setFillColor(rgb(0xF4F1EA).copy(alpha: 0.7)!); c.fill(CGRect(x: 20, y: 6, width: 10, height: 3))   // a shine on the glass
            c.setFillColor(rgb(0xA7AFB8)); c.fill(CGRect(x: 76, y: -24, width: 3, height: 6))                       // antenna
            c.setFillColor(rgb(0xE8463D)); c.fill(CGRect(x: 75, y: -26, width: 5, height: 3))
            c.setFillColor(rgb(0xA7AFB8)); c.fill(CGRect(x: 6, y: 38, width: 95, height: 4))                        // belt
            c.setFillColor(rgb(0x4FD8E8)); c.fill(CGRect(x: 44, y: 44, width: 5, height: 4))                        // chest panel
            c.setFillColor(rgb(0xE8C23D)); c.fill(CGRect(x: 52, y: 44, width: 5, height: 4))
            c.setFillColor(rgb(0xE8463D)); c.fill(CGRect(x: 60, y: 44, width: 5, height: 4))
        case .bubbleHelmet:                                 // a clear bubble over the head, a collar, an air tank; bubbles rise
            c.setFillColor(rgb(0xBFE8F8).copy(alpha: 0.16)!); c.fill(CGRect(x: 2, y: -12, width: 103, height: 44)); c.fill(CGRect(x: 10, y: -17, width: 87, height: 5))
            c.setFillColor(rgb(0xE8F8FF).copy(alpha: 0.55)!)
            c.fill(CGRect(x: 10, y: -19, width: 87, height: 2)); c.fill(CGRect(x: 2, y: -12, width: 8, height: 2)); c.fill(CGRect(x: 97, y: -12, width: 8, height: 2))
            c.fill(CGRect(x: 0, y: -10, width: 2, height: 40)); c.fill(CGRect(x: 105, y: -10, width: 2, height: 40))
            c.setFillColor(rgb(0xFFFFFF).copy(alpha: 0.75)!); c.fill(CGRect(x: 12, y: -13, width: 14, height: 3)); c.fill(CGRect(x: 6, y: -8, width: 3, height: 10))   // a shine
            c.setFillColor(rgb(0xC9A24A)); c.fill(CGRect(x: 0, y: 30, width: 107, height: 5))                          // the collar
            c.setFillColor(rgb(0xE8C86A)); c.fill(CGRect(x: 0, y: 30, width: 107, height: 1.5))
            if !p.back {
                c.setFillColor(rgb(0xE8C23D)); c.fill(CGRect(x: -7, y: 34, width: 8, height: 18))                     // the tank, on the back
                c.setFillColor(rgb(0xF2D86A)); c.fill(CGRect(x: -7, y: 34, width: 3, height: 18))
            }
            let u = CGFloat((costumeT * 0.8).truncatingRemainder(dividingBy: 1))
            c.setFillColor(rgb(0xE8F8FF).copy(alpha: 0.8 * (1 - u))!)
            c.fill(CGRect(x: 72 + u * 4, y: -20 - u * 1, width: 3, height: 3)); c.fill(CGRect(x: 80 - u * 3, y: -19 + (1 - u) * 2, width: 2, height: 2))
        case .downJacket:                                   // a red quilted down jacket with a collar; ski goggles
            c.setFillColor(rgb(0xD8342C)); c.fill(CGRect(x: 11, y: 30, width: 85, height: 30))
            c.setFillColor(rgb(0xA82420)); for y in [39.0, 48, 57] as [CGFloat] { c.fill(CGRect(x: 11, y: y, width: 85, height: 2)) }   // quilting
            c.setFillColor(rgb(0xE8564A)); c.fill(CGRect(x: 11, y: 30, width: 85, height: 3)); c.fill(CGRect(x: 11, y: 30, width: 6, height: 30))
            c.setFillColor(rgb(0xC02C26)); c.fill(CGRect(x: 11, y: 27, width: 85, height: 4))                    // the collar
            if !p.back { c.setFillColor(rgb(0xF4F1EA)); c.fill(CGRect(x: 52, y: 31, width: 3, height: 29)) }      // the zip
            if gogglesDown {                                                                              // one wide lens over the eyes
                c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 6, y: 13, width: 95, height: 6))
                if !p.back {
                    c.fill(CGRect(x: 13, y: 7, width: 81, height: 20))
                    c.setFillColor(rgb(0xF29A4A)); c.fill(CGRect(x: 16, y: 10, width: 75, height: 14))
                    c.setFillColor(rgb(0xE8648A)); c.fill(CGRect(x: 16, y: 18, width: 75, height: 6))
                    c.setFillColor(rgb(0xFFF0D8).copy(alpha: 0.85)!); c.fill(CGRect(x: 20, y: 11, width: 12, height: 3))
                }
            } else {                                                                                      // pushed up on the forehead
                c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 6, y: -2, width: 95, height: 4))
                if !p.back {
                    c.fill(CGRect(x: 22, y: -7, width: 63, height: 10))
                    c.setFillColor(rgb(0xF29A4A)); c.fill(CGRect(x: 25, y: -5, width: 57, height: 6))
                    c.setFillColor(rgb(0xFFF0D8).copy(alpha: 0.85)!); c.fill(CGRect(x: 28, y: -4.5, width: 9, height: 2))
                }
            }
        case .tactical:                                     // a pack on the back, a plate carrier with pouches, a helmet with goggles up
            let pack = rgb(0xA08A5A), packLo = rgb(0x7E6A42), packHi = rgb(0xB8A270)
            if p.back {
                let r = CGRect(x: 26, y: 8, width: 56, height: 48)
                c.setFillColor(pack); c.fill(r); c.setFillColor(packHi); c.fill(CGRect(x: r.minX, y: r.minY, width: r.width, height: 4))
                c.setFillColor(packLo); c.fill(CGRect(x: r.minX + 6, y: r.minY + 14, width: r.width - 12, height: 12)); c.fill(CGRect(x: r.midX - 2, y: r.minY, width: 4, height: r.height))
            } else {
                let r = CGRect(x: -10, y: 8, width: 22, height: 48)
                c.setFillColor(pack); c.fill(r); c.setFillColor(packHi); c.fill(CGRect(x: r.minX, y: r.minY, width: 4, height: r.height))
                c.setFillColor(packLo); c.fill(CGRect(x: r.minX, y: r.minY + r.height * 0.45, width: r.width, height: 4)); c.fill(CGRect(x: r.minX + 2, y: r.minY + r.height * 0.6, width: r.width - 8, height: r.height * 0.3))
            }
            c.setFillColor(rgb(0x56603C)); c.fill(CGRect(x: 13, y: 28, width: 81, height: 30))                    // the plate carrier
            c.fill(CGRect(x: 13, y: 25, width: 10, height: 4)); c.fill(CGRect(x: 84, y: 25, width: 10, height: 4))   // its shoulder straps
            c.setFillColor(rgb(0x6E7A52)); c.fill(CGRect(x: 13, y: 28, width: 81, height: 2.5)); c.fill(CGRect(x: 13, y: 28, width: 4, height: 30))
            if !p.back {
                for px in [18.0, 44, 70] as [CGFloat] {
                    c.setFillColor(rgb(0x434A30)); c.fill(CGRect(x: px, y: 44, width: 18, height: 13))
                    c.setFillColor(rgb(0x6E7A52)); c.fill(CGRect(x: px, y: 44, width: 18, height: 3))
                }
                c.setFillColor(rgb(0x8A8E84)); c.fill(CGRect(x: 60, y: 33, width: 12, height: 7))                  // a blank patch
            }
            c.setFillColor(rgb(0x5A6440))                                                                         // the helmet
            c.beginPath(); c.move(to: CGPoint(x: 10, y: 3)); c.addLine(to: CGPoint(x: 15, y: -7)); c.addLine(to: CGPoint(x: 26, y: -13))
            c.addLine(to: CGPoint(x: 81, y: -13)); c.addLine(to: CGPoint(x: 92, y: -7)); c.addLine(to: CGPoint(x: 97, y: 3)); c.closePath(); c.fillPath()
            c.setFillColor(rgb(0x707A52)); c.fill(CGRect(x: 26, y: -13, width: 26, height: 3)); c.fill(CGRect(x: 15, y: -7, width: 8, height: 8))
            c.setFillColor(rgb(0x434A30)); c.fill(CGRect(x: 8, y: 1, width: 91, height: 3)); c.fill(CGRect(x: 86, y: -5, width: 9, height: 3))   // rim, a rail
            if !p.back {
                c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 15, y: -6, width: 77, height: 3)); c.fill(CGRect(x: 30, y: -11, width: 47, height: 9))   // goggles, up
                c.setFillColor(rgb(0x8AA0A0)); c.fill(CGRect(x: 32, y: -10, width: 43, height: 6))
                c.setFillColor(rgb(0xD8E8E8).copy(alpha: 0.8)!); c.fill(CGRect(x: 35, y: -9.5, width: 8, height: 2))
            }
        case .bandana:                                      // a red bandana knotted at the back
            c.setFillColor(rgb(0xC8302A)); c.fill(CGRect(x: 9, y: -6, width: 89, height: 10))
            c.setFillColor(rgb(0xF4F1EA)); for k in 0..<5 { c.fill(CGRect(x: 18 + CGFloat(k) * 16, y: -3, width: 4, height: 3)) }
            c.setFillColor(rgb(0xC8302A)); c.fill(CGRect(x: 0, y: -4, width: 10, height: 6)); c.fill(CGRect(x: -6, y: 0, width: 8, height: 8))
            if !p.back {                                    // a big black eye patch, its strap slanting up across the brow
                let ex = G.eyeX[1] + p.eyeDX, ey = G.eyeY + p.eyeDY
                c.setStrokeColor(rgb(0x1A1410)); c.setLineWidth(3.5)
                c.move(to: CGPoint(x: ex - 2, y: ey)); c.addLine(to: CGPoint(x: 11, y: -3)); c.strokePath()
                c.move(to: CGPoint(x: ex + G.eyeSize + 3, y: ey + 6)); c.addLine(to: CGPoint(x: 96, y: ey + 8)); c.strokePath()
                c.setFillColor(rgb(0x1A1410))
                c.addPath(CGPath(roundedRect: CGRect(x: ex - 5, y: ey - 4, width: G.eyeSize + 10, height: G.eyeSize + 9), cornerWidth: 6, cornerHeight: 6, transform: nil)); c.fillPath()
                c.setFillColor(rgb(0x4A3A30)); c.fill(CGRect(x: ex - 1, y: ey - 1, width: 5, height: 2))   // a little shine
            }
        case .wizardHat:                                    // a blue wizard's hat, its tip flopped over, gold stars
            c.setFillColor(rgb(0x2A3A9A))
            c.fill(CGRect(x: -6, y: 5, width: 119, height: 5))
            c.beginPath(); c.move(to: CGPoint(x: 18, y: 5)); c.addLine(to: CGPoint(x: 90, y: 5)); c.addLine(to: CGPoint(x: 72, y: -10))
            c.addLine(to: CGPoint(x: 100, y: -8)); c.addLine(to: CGPoint(x: 104, y: -14)); c.addLine(to: CGPoint(x: 60, y: -17)); c.closePath(); c.fillPath()
            c.setFillColor(rgb(0x3A4CB8)); c.fill(CGRect(x: 30, y: -6, width: 14, height: 5))
            c.setFillColor(rgb(0xE8C25A)); c.fill(CGRect(x: 18, y: 1, width: 72, height: 4))
            c.fill(CGRect(x: 52, y: -9, width: 5, height: 5)); c.fill(CGRect(x: 70, y: -3, width: 4, height: 4)); c.fill(CGRect(x: 100, y: -10, width: 6, height: 6))
        case .islandCloak:                                  // a teal hooded cloak with a ragged hem, a long scarf trailing, a belt with a flask, a sword on the back
            let u: CGFloat = 30 / 11
            func snap(_ v: CGFloat) -> CGFloat { (v / u).rounded() * u }
            for k in 0..<8 {                                                                              // the scarf's tail
                let kk = CGFloat(k), wave = CGFloat(sin(costumeT * 4.5 - Double(k) * 0.8)) * (1 + kk * 0.6)
                c.setFillColor(rgb(k % 2 == 0 ? 0xC86A2A : 0xA8521E)); c.fill(CGRect(x: 6 - 7 * (kk + 1), y: 26 + snap(wave + kk * 0.9), width: 7.5, height: max(u * 1.5, 7 - kk * 0.5)))
            }
            if !p.back {                                                                                  // the sword's hilt over the shoulder
                c.setFillColor(rgb(0x5A3A22)); c.fill(CGRect(x: 4, y: -4, width: 5, height: 16))
                c.setFillColor(rgb(0xB8B0A0)); c.fill(CGRect(x: 0, y: 10, width: 13, height: 3)); c.fill(CGRect(x: 4, y: -7, width: 5, height: 3))
            }
            c.setFillColor(rgb(0x2A6A6A)); c.fill(CGRect(x: 11, y: 28, width: 85, height: 27))           // the cloak
            for k in 0..<12 { c.fill(CGRect(x: 11 + CGFloat(k) * 7.1, y: 55, width: 4, height: k % 2 == 0 ? 4 : 2)) }   // its ragged hem
            c.setFillColor(rgb(0x3A8A84)); c.fill(CGRect(x: 11, y: 28, width: 85, height: 2.5)); c.fill(CGRect(x: 11, y: 28, width: 5, height: 27))
            c.setFillColor(rgb(0x1E4E50)); for k in 0..<3 { c.fill(CGRect(x: 30 + CGFloat(k) * 22, y: 34, width: 3, height: 20)) }   // folds
            c.setFillColor(rgb(0xC86A2A)); c.fill(CGRect(x: 9, y: 24, width: 89, height: 6))             // the scarf round the neck
            c.setFillColor(rgb(0xE88A3A)); c.fill(CGRect(x: 9, y: 24, width: 89, height: 2))
            c.setFillColor(rgb(0x2A6A6A)); c.fill(CGRect(x: 7, y: -4, width: 93, height: 7))              // the hood
            c.fill(CGRect(x: 7, y: 3, width: 6, height: 20)); c.fill(CGRect(x: 94, y: 3, width: 6, height: 20))
            c.setFillColor(rgb(0x3A8A84)); c.fill(CGRect(x: 7, y: -4, width: 93, height: 2)); c.setFillColor(rgb(0x1E4E50)); c.fill(CGRect(x: 13, y: 3, width: 81, height: 1.5))
            c.setFillColor(rgb(0x5A3A22)); c.fill(CGRect(x: 11, y: 45, width: 85, height: 4))           // the belt
            if !p.back {
                c.setFillColor(rgb(0xB8A070)); c.fill(CGRect(x: 50, y: 44.5, width: 6, height: 5))
                c.setFillColor(rgb(0xB8C8D8)); c.fill(CGRect(x: 74, y: 46, width: 8, height: 9)); c.setFillColor(rgb(0xD8283A)); c.fill(CGRect(x: 75, y: 49, width: 6, height: 5))   // the flask
                c.setFillColor(rgb(0x8A6A3A)); c.fill(CGRect(x: 76, y: 43, width: 4, height: 3))
                c.setFillColor(rgb(0x5A5A6A)); c.fill(CGRect(x: 86, y: 44, width: 8, height: 6))            // a broken shackle and its chain
                c.setFillColor(rgb(0x8A8A9A)); c.fill(CGRect(x: 86, y: 44, width: 8, height: 1.5))
                c.setFillColor(rgb(0x6A6A7A)); for k in 0..<3 { c.fill(CGRect(x: 88 + CGFloat(k % 2) * 1.5, y: 51 + CGFloat(k) * 3.4, width: 3.5, height: 2.5)) }
            }
        case .flannel:                                      // a red-brown plaid flannel shirt, sleeves rolled; a worn pack with a bow, a canteen
            if p.back {
                c.setFillColor(rgb(0x6A6A4A)); c.fill(CGRect(x: 28, y: 12, width: 52, height: 42))
                c.setFillColor(rgb(0x7E7E5A)); c.fill(CGRect(x: 28, y: 12, width: 52, height: 4)); c.setFillColor(rgb(0x52523A)); c.fill(CGRect(x: 34, y: 30, width: 40, height: 12))
            } else {
                c.setStrokeColor(rgb(0x6A4A2A)); c.setLineWidth(3)                                      // the bow, strapped to the pack
                c.addArc(center: CGPoint(x: 14, y: 30), radius: 30, startAngle: 2.35, endAngle: 3.93, clockwise: false); c.strokePath()
                c.setStrokeColor(rgb(0xD8D0C0)); c.setLineWidth(0.8); c.move(to: CGPoint(x: -7.2, y: 8.8)); c.addLine(to: CGPoint(x: -7.2, y: 51.2)); c.strokePath()
                c.setFillColor(rgb(0x6A6A4A)); c.fill(CGRect(x: -6, y: 14, width: 18, height: 40))
                c.setFillColor(rgb(0x7E7E5A)); c.fill(CGRect(x: -6, y: 14, width: 4, height: 40)); c.setFillColor(rgb(0x52523A)); c.fill(CGRect(x: -6, y: 34, width: 18, height: 3))
            }
            c.setFillColor(rgb(0x8A3A2A)); c.fill(CGRect(x: 11, y: 26, width: 85, height: 31))
            c.setFillColor(rgb(0x5E2620))
            for k in 0..<5 { c.fill(CGRect(x: 15 + CGFloat(k) * 17, y: 26, width: 5, height: 31)) }        // the plaid
            for k in 0..<3 { c.fill(CGRect(x: 11, y: 30 + CGFloat(k) * 10, width: 85, height: 4)) }
            c.setFillColor(rgb(0xB86A4A)); for k in 0..<5 { c.fill(CGRect(x: 22 + CGFloat(k) * 17, y: 26, width: 1.2, height: 31)) }
            c.setFillColor(rgb(0x6A2A20)); c.fill(CGRect(x: 11, y: 23, width: 85, height: 5))                // the collar
            if !p.back {
                c.setFillColor(rgb(0xD8C8A8)); for k in 0..<3 { c.fill(CGRect(x: 52, y: 32 + CGFloat(k) * 8, width: 2.5, height: 2.5)) }   // buttons
                c.setFillColor(rgb(0x52523A)); c.fill(CGRect(x: 14, y: 26, width: 6, height: 31))            // the pack's strap
                c.setFillColor(rgb(0x5A6A5A)); c.fill(CGRect(x: 80, y: 44, width: 11, height: 13)); c.setFillColor(rgb(0x7A8A7A)); c.fill(CGRect(x: 80, y: 44, width: 11, height: 2.5))   // the canteen
                c.setFillColor(rgb(0x3A3A2A)); c.fill(CGRect(x: 83, y: 41, width: 5, height: 3))
            }
        case .monkeyKing:                                   // a gold circlet, a red scarf streaming behind, a tiger-skin skirt
            let u: CGFloat = 30 / 11
            func snap(_ v: CGFloat) -> CGFloat { (v / u).rounded() * u }
            for k in 0..<6 {                                                                              // the scarf's tail
                let kk = CGFloat(k), wave = CGFloat(sin(costumeT * 6 - Double(k) * 0.9)) * (1 + kk * 0.7)
                let h = max(u * 1.5, 7 - kk * 0.6)
                c.setFillColor(rgb(k % 2 == 0 ? 0xC8302A : 0xB0281F)); c.fill(CGRect(x: 6 - 7 * (kk + 1), y: 27 + snap(wave + kk * 0.8), width: 7.5, height: h))
            }
            c.setFillColor(rgb(0xC8302A)); c.fill(CGRect(x: 9, y: 25, width: 89, height: 7))                // round the neck
            c.setFillColor(rgb(0xE8463D)); c.fill(CGRect(x: 9, y: 25, width: 89, height: 2))
            c.setFillColor(rgb(0x8A1E18)); c.fill(CGRect(x: 9, y: 30, width: 89, height: 2))
            if !p.back { c.setFillColor(rgb(0xB0281F)); c.fill(CGRect(x: 14, y: 30, width: 8, height: 9)) }  // the knot's end
            c.setFillColor(rgb(0xE8962A)); c.fill(CGRect(x: 8, y: 46, width: 91, height: 12))               // the tiger skin
            c.setFillColor(rgb(0xF2B04A)); c.fill(CGRect(x: 8, y: 46, width: 91, height: 2))
            c.setFillColor(rgb(0x2A1A12))
            for sx in stride(from: 14.0, to: 96, by: 13) as StrideTo<CGFloat> { c.fill(CGRect(x: sx, y: 48, width: 3, height: 5)); c.fill(CGRect(x: sx + 4, y: 51, width: 3, height: 5)) }
            for sx in stride(from: 8.0, to: 99, by: 7) as StrideTo<CGFloat> { c.setFillColor(rgb(0xE8962A)); c.fill(CGRect(x: sx, y: 58, width: 4, height: 3)) }   // a ragged hem
            c.setFillColor(rgb(0x5A3220)); c.fill(CGRect(x: 8, y: 44, width: 91, height: 3))               // the belt
            c.setFillColor(rgb(0xE8C23D)); c.fill(CGRect(x: 9, y: 2, width: 89, height: 4))                // the circlet
            c.setFillColor(rgb(0xB8902A)); c.fill(CGRect(x: 9, y: 5, width: 89, height: 1.5))
            if !p.back {
                c.setFillColor(rgb(0xE8C23D))                                                              // its two curls at the front
                c.fillEllipse(in: CGRect(x: 44, y: -4, width: 8, height: 8)); c.fillEllipse(in: CGRect(x: 55, y: -4, width: 8, height: 8))
                c.setFillColor(rgb(0xB8902A)); c.fill(CGRect(x: 47, y: -1, width: 2.5, height: 2.5)); c.fill(CGRect(x: 58, y: -1, width: 2.5, height: 2.5))
            }
        case .desertHood:                                   // a linen hood, an indigo scarf over the mouth, its tail streaming behind
            let u: CGFloat = 30 / 11                        // about one stage point, so the cloth moves in whole pixels
            func snap(_ v: CGFloat) -> CGFloat { (v / u).rounded() * u }
            let tails: [(Int, Int, CGFloat, Double, UInt32)] = [(1, 5, 8, 1.7, 0x24327A), (0, 8, 0, 0, 0x2E3E8E)]   // the lower one behind
            for (row, len, dy, phase, col) in tails {
                for k in 0..<len {                          // the scarf's tails, waving more toward the end
                    let kk = CGFloat(k), wave = CGFloat(sin(costumeT * 6.5 - Double(k) * 0.85 + phase)) * (1 + kk * 0.8)
                    let y = 30 + dy + snap(wave + kk * 0.9), h = max(u * 1.5, 8 - kk * 0.4 - CGFloat(row) * 2)
                    c.setFillColor(rgb(row == 0 && k % 2 == 1 ? 0x3A4CA8 : col)); c.fill(CGRect(x: 4 - 7 * (kk + 1), y: y, width: 7.5, height: h))
                    c.setFillColor(rgb(0x1F2B6A)); c.fill(CGRect(x: 4 - 7 * (kk + 1), y: y + h - 1.6, width: 7.5, height: 1.6))
                    if k == len - 1 { c.fill(CGRect(x: -3 - 7 * kk - 2, y: y + 1, width: 2, height: 1.4)); c.fill(CGRect(x: -3 - 7 * kk - 2, y: y + h - 3, width: 2, height: 1.4)) }
                }
            }
            c.setFillColor(rgb(0xE8D6B2))                                                               // the hood, low on the head
            c.beginPath(); c.move(to: CGPoint(x: 4, y: 14)); c.addLine(to: CGPoint(x: 4, y: 0)); c.addLine(to: CGPoint(x: -9, y: 3))
            c.addLine(to: CGPoint(x: -4, y: -3)); c.addLine(to: CGPoint(x: 10, y: -6)); c.addLine(to: CGPoint(x: 97, y: -6))
            c.addLine(to: CGPoint(x: 103, y: -1)); c.addLine(to: CGPoint(x: 103, y: 14)); c.addLine(to: CGPoint(x: 96, y: 14))
            c.addLine(to: CGPoint(x: 96, y: 7)); c.addLine(to: CGPoint(x: 11, y: 7)); c.addLine(to: CGPoint(x: 11, y: 14)); c.closePath(); c.fillPath()
            c.fill(CGRect(x: 3, y: 7, width: 12, height: 23)); c.fill(CGRect(x: 92, y: 7, width: 12, height: 23))   // drapes framing the face
            c.setFillColor(rgb(0xC8AC80)); c.fill(CGRect(x: 13, y: 7, width: 2, height: 22)); c.fill(CGRect(x: 92, y: 7, width: 2, height: 22))
            c.fill(CGRect(x: 100, y: 7, width: 4, height: 23))
            c.setFillColor(rgb(0xF6EAD0)); c.fill(CGRect(x: 12, y: -6, width: 78, height: 2.5))          // sun on the crown
            c.setFillColor(rgb(0xC8AC80)); c.fill(CGRect(x: 11, y: 3.5, width: 85, height: 3.5))         // the brim's fold
            c.fill(CGRect(x: 96, y: -1, width: 7, height: 15)); c.fill(CGRect(x: -9, y: 1.5, width: 13, height: 1.5))
            c.setFillColor(rgb(0xA88A60)); c.fill(CGRect(x: 52.5, y: -6, width: 1.6, height: 9.5))       // a seam
            c.setFillColor(rgb(0x2E3E8E)); c.fill(CGRect(x: 8, y: 29, width: 91, height: 10))          // the wrap
            c.setFillColor(rgb(0x4C60C4)); c.fill(CGRect(x: 8, y: 29, width: 91, height: 2))
            c.setFillColor(rgb(0x1F2B6A)); c.fill(CGRect(x: 8, y: 35, width: 91, height: 1.5))
            c.setFillColor(rgb(0x3A4CA8)); c.fill(CGRect(x: 0, y: 27, width: 12, height: 14))          // the knot
            c.setFillColor(rgb(0x1F2B6A)); c.fill(CGRect(x: 0, y: 39, width: 12, height: 2))
        case .safetyHat:                                    // a yellow safety helmet with a ridge, goggles on its band
            c.setFillColor(rgb(0xF2C230))
            c.beginPath(); c.move(to: CGPoint(x: 14, y: 0)); c.addLine(to: CGPoint(x: 18, y: -8)); c.addLine(to: CGPoint(x: 28, y: -12))
            c.addLine(to: CGPoint(x: 79, y: -12)); c.addLine(to: CGPoint(x: 89, y: -8)); c.addLine(to: CGPoint(x: 93, y: 0)); c.closePath(); c.fillPath()
            c.fill(CGRect(x: 4, y: -1, width: 99, height: 4))                                            // the brim
            c.setFillColor(rgb(0xFFE27A)); c.fill(CGRect(x: 28, y: -12, width: 22, height: 2.5))         // light on the dome
            c.setFillColor(rgb(0xC89A20)); c.fill(CGRect(x: 80, y: -9, width: 11, height: 9)); c.fill(CGRect(x: 4, y: 2, width: 99, height: 1.5))
            c.setFillColor(rgb(0xE0B028)); c.fill(CGRect(x: 50, y: -12, width: 7, height: 12))           // the ridge
            if gogglesDown {                                                                              // goggles over the eyes
                c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 8, y: 14, width: 91, height: 5))
                for gx in [16.0, 68] as [CGFloat] {
                    c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: gx - 2, y: 8, width: 27, height: 18))
                    c.setFillColor(rgb(0x6FB8D8).copy(alpha: 0.7)!); c.fill(CGRect(x: gx + 1, y: 11, width: 21, height: 12))
                    c.setFillColor(rgb(0xE8F6FF).copy(alpha: 0.8)!); c.fill(CGRect(x: gx + 3, y: 12, width: 5, height: 3))
                }
            } else {                                                                                      // pushed up on the helmet
                c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 16, y: -6, width: 75, height: 3.5))
                for gx in [24.0, 63] as [CGFloat] {
                    c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: gx - 1.5, y: -9, width: 23, height: 9))
                    c.setFillColor(rgb(0x6FB8D8)); c.fill(CGRect(x: gx + 1, y: -7, width: 18, height: 5))
                    c.setFillColor(rgb(0xE8F6FF)); c.fill(CGRect(x: gx + 2.5, y: -6.5, width: 4, height: 2))
                }
            }
        case .minerHat:                                     // a yellow hard hat with a lamp
            c.setFillColor(rgb(0xE8B82A)); c.fill(CGRect(x: 12, y: -14, width: 83, height: 14)); c.fill(CGRect(x: 4, y: -3, width: 99, height: 4))
            c.setFillColor(rgb(0xC89820)); c.fill(CGRect(x: 50, y: -14, width: 7, height: 11))
            c.setFillColor(rgb(0x4A4E56)); c.fill(CGRect(x: 84, y: -11, width: 12, height: 8))
            c.setFillColor(rgb(0xFFF2B0)); c.fill(CGRect(x: 90, y: -9, width: 5, height: 4))
        case .pithHelmet:                                   // an explorer's helmet
            c.setFillColor(rgb(0xC9B48A)); c.fill(CGRect(x: 0, y: -3, width: 107, height: 4)); c.fill(CGRect(x: 18, y: -18, width: 71, height: 16))
            c.fill(CGRect(x: 30, y: -21, width: 47, height: 4)); c.setFillColor(rgb(0x8A7A5A)); c.fill(CGRect(x: 18, y: -6, width: 71, height: 3))
            c.setFillColor(rgb(0xE0CCA2)); c.fill(CGRect(x: 30, y: -21, width: 20, height: 2)); c.fill(CGRect(x: 18, y: -18, width: 10, height: 10))   // sunlit side
            c.setFillColor(rgb(0xA8946A)); c.fill(CGRect(x: 76, y: -18, width: 13, height: 12)); c.fill(CGRect(x: 0, y: 0, width: 107, height: 1))     // shade
        case .visor:                                        // a cyan visor across the eyes
            c.setFillColor(rgb(0x15161E)); c.fill(CGRect(x: 8, y: 9, width: 91, height: 17))
            c.setFillColor(rgb(0x4FD8E8).copy(alpha: 0.85)!); c.fill(CGRect(x: 12, y: 13, width: 83, height: 5))
        case nil: break
        }
    }

    /// Draws the scene into `bounds` of a flipped view.
    /// Draws the stage into `bounds` of a flipped view: scenery, then Claude at `snap.x` facing `snap.facing`.
    static func draw(_ c: CGContext, bounds: CGRect, snap: Snapshot, scenery: Bool = true, mascot: Bool = true) {
        let sc = Scene(mood: snap.mood, t: snap.t, world: snap.world)
        costume = snap.world.holiday == .christmas ? .santaHat
            : snap.world.holiday == .halloween && playMoods.contains(snap.mood) ? .ghost : themeCostume(snap.world.theme)
        fruit = Scenery.fruitColor(snap.world.theme)
        costumeT = snap.t
        gogglesDown = snap.mood == .repairing && snap.t > 0.4 && snap.t < 4.0 || snap.mood == .skiing && snap.t > 0.35
        if snap.mood == .mining && costume != .santaHat { costume = .minerHat }
        outfit = costume == .downJacket ? (0xD8342C, 0x2A3A5A, 0x3A2A2A) : costume == .tactical ? (0x5A6440, 0x4A4A3A, 0x2A2620) : costume == .islandCloak ? (0x2A6A6A, 0x3A3448, 0x4A3222) : costume == .flannel ? (0x8A3A2A, 0x3A4A6A, 0x5A3A24) : nil
        defer { costume = nil; suit = false; outfit = nil }
        let top = viewTop(sc)
        let s = bounds.height / (G.ground + 3 - top)
        let s0 = bounds.height / G.viewUnits
        let groundY = bounds.minY + (G.ground - G.viewTop) * s0

        c.saveGState()
        c.clip(to: bounds)
        if scenery { Scenery.drawBack(c, bounds: bounds, groundY: groundY, world: snap.world, t: snap.t) }

        // Inside an object Claude's body is not drawn (the object shows its face); behind the bush it is.
        let visible = mascot && (snap.world.inside == nil || snap.world.inside == .hedge)
        c.saveGState()
        let cx = bounds.minX + snap.x
        c.translateBy(x: 0, y: -World.lift(snap.x))   // up onto a deck or a bridge when Claude stands on one
        if snap.mood == .roaming && (snap.world.theme == .moon || snap.world.theme == .ocean) {   // floaty steps
            let hop = snap.world.theme == .moon ? 3.5 : 1.2
            c.translateBy(x: 0, y: -CGFloat(abs(sin(snap.t * (snap.world.theme == .moon ? 3 : 4)))) * CGFloat(hop))
        }
        suit = snap.world.theme == .moon && snap.world.holiday != .halloween
        if snap.facing < 0 { c.translateBy(x: cx, y: 0); c.scaleBy(x: -1, y: 1); c.translateBy(x: -cx, y: 0) }
        c.translateBy(x: cx - G.body.midX * s, y: bounds.minY - top * s)
        c.scaleBy(x: s, y: s)
        if !mascot {
        } else if let a = snap.world.cloudAlt, snap.mood == .cloudRide, visible {   // up on the cloud, smaller as it climbs
            let k = CGFloat(a), rise = 15 * k * G.viewUnits / 30, sc = 1 - 0.5 * k
            c.translateBy(x: G.body.midX, y: G.ground - rise); c.scaleBy(x: sc, y: sc); c.translateBy(x: -G.body.midX, y: -G.ground)
            drawCloud(c, snap.t, min(1, k * 3 + 0.2))
            drawMascot(c, cloudPose(snap.t, k))
        } else if let h = snap.world.hop, h.prop == .tree, snap.world.theme == .alpine {   // up the ice cliff with two axes, away to the top
            let k = CGFloat(h.entering ? h.k : 1 - h.k), rise = Alpine.climbRise * k * G.viewUnits / 30, sc = 1 - 0.55 * k
            c.translateBy(x: G.body.midX, y: G.ground - rise); c.scaleBy(x: sc, y: sc); c.translateBy(x: -G.body.midX, y: -G.ground)
            c.setAlpha(k > 0.85 ? max(0, (1 - k) / 0.15) : 1)
            let pose = climbPose(Double(k))
            drawMascot(c, pose, prop: { c in drawAxe(c, left: false) }, bodyProp: { c in
                c.saveGState(); applyArm(c, pose.lArm, pivot: G.lPivot); drawAxe(c, left: true); c.restoreGState()
            })
            c.setAlpha(1)
        } else if let h = snap.world.hop {   // hopping into / out of an object: an arc that fades at the far end
            let k = h.entering ? h.k : 1 - h.k
            c.setAlpha(CGFloat(k < 0.5 ? 1 : max(0, 1 - (k - 0.5) * 2)))
            drawMascot(c, hopPose(k))
            c.setAlpha(1)
        } else if visible {
            drawStage(c, sc)
        }
        c.restoreGState()
        if mascot && snap.helpers > 0.01 && snap.world.inside == nil && snap.world.hop == nil {
            drawHelpers(c, bounds: bounds, snap: snap, sc: sc, s: s, top: top)
        }

        if scenery { Scenery.drawFront(c, bounds: bounds, groundY: groundY, world: snap.world, t: snap.t) }
        c.restoreGState()
    }

    private static func drawStage(_ c: CGContext, _ sc: Scene) {
        if drawExtraMood(c, sc) { return }
        let t = sc.t
        switch sc.mood {
        case .idle:
            drawMascot(c, standPose(t))

        case .roaming:
            drawMascot(c, walkPose(t))

        case .petted:
            drawMascot(c, happyPose(t))

        case .giggle, .hopHop, .cheer, .lookAround, .dropIn, .turnJump, .spin, .march, .wink, .peekaboo:
            drawMascot(c, reactionPose(sc.mood, t))

        case .stretching:
            drawMascot(c, stretchPose(fmod(t, stretchDuration + 1.5)))

        case .yawning:
            drawMascot(c, yawnPose(fmod(t, yawnDuration + 2.0)))

        case .hiding:
            drawMascot(c, hidePose(t))

        case .warming:
            drawMascot(c, warmPose(t))

        case .eating:
            drawMascot(c, eatPose(t), prop: { c in drawApple(c, t) })

        case .kicking:
            drawMascot(c, kickPose(t))

        case .pacing:
            drawMascot(c, pacePose(t))

        case .roasting:
            drawMascot(c, roastPose(t), prop: { c in drawMarshmallow(c, t, burns: sc.world.marshmallowBurns) })
            if sc.world.marshmallowBurns { drawBlow(c, t) }

        case .juggling:
            drawMascot(c, jugglePose(t))
            drawJuggledBall(c, t)

        case .leafPile:
            drawLeaves(c, t)
            drawMascot(c, leafPose(t))

        case .snowball:
            drawMascot(c, pushPose(t))

        case .placeBoot:
            drawMascot(c, walkPose(t), prop: drawBoot)

        case .bootDown:
            drawMascot(c, bootDownPose(t), prop: t < 0.5 ? drawBoot : nil)

        case .wishing:
            drawMascot(c, wishPose(t))

        case .reaching:
            drawMascot(c, reachPose(t))

        case .watching:
            drawMascot(c, watchPose(t))

        case .firecracker:
            drawFirecrackers(c, t)
            drawMascot(c, firecrackerPose(t))

        case .listening:
            drawMascot(c, listenPose(t))

        case .moonJump:
            drawMascot(c, moonJumpPose(t))

        case .scanning:
            drawMascot(c, scanPose(t), prop: { c in drawScanner(c, t) })

        case .meditate:
            drawMascot(c, meditatePose(t, seated: sc.world.theme == .desert || sc.world.theme == .mythic))

        case .sandSlide:
            drawMascot(c, slidePose(t, sc.world))

        case .looting:                                      // a find in the hand, then into the pack; the rare one held high
            let rare = sc.world.lootRare
            let prop: ((CGContext) -> Void)? = rare > 0 && t > Zone.find + 0.1 ? { c in drawFind(c, rare + 5, t) }
                : rare == 0 && t > Zone.find && t < Zone.find + 1.3 ? { c in c.setFillColor(rgb(0x9AA0A6)); c.fill(CGRect(x: 102, y: 24, width: 9, height: 12)); c.setFillColor(rgb(0xC8CCD0)); c.fill(CGRect(x: 102, y: 24, width: 9, height: 2)) } : nil
            drawMascot(c, lootPose(t, rare: rare > 0), prop: prop)

        case .tinkering:
            drawMascot(c, benchPose(t))

        case .offering:                                     // a tin to give; what comes back
            let rare = sc.world.offerRare
            let prop: ((CGContext) -> Void)? = t < Zone.place - 0.1 ? { c in c.setFillColor(rgb(0x9AA0A6)); c.fill(CGRect(x: 102, y: 24, width: 9, height: 12)); c.setFillColor(rgb(0xC8CCD0)); c.fill(CGRect(x: 102, y: 24, width: 9, height: 2)) }
                : t > Zone.take ? (rare ? { c in drawFind(c, 6, t) } : { c in
                    c.setFillColor(rgb(0xC8C0A8)); c.fill(CGRect(x: 106, y: 14, width: 2, height: 12))
                    c.setFillColor(rgb(0x6A8A7A)); c.fill(CGRect(x: 102, y: 24, width: 10, height: 10)); c.setFillColor(rgb(0x8AF2C8)); c.fill(CGRect(x: 105, y: 27, width: 4, height: 4)) }) : nil
            drawMascot(c, offerPose(t, rare: rare), prop: prop)

        case .radio:                                        // headphones over the helmet
            drawMascot(c, radioPose(t), bodyProp: { c in
                c.setFillColor(rgb(0x2A2A2A)); c.fill(CGRect(x: 12, y: -17, width: 83, height: 3))
                c.fill(CGRect(x: 3, y: 2, width: 11, height: 15)); c.fill(CGRect(x: 93, y: 2, width: 11, height: 15))
                c.setFillColor(rgb(0x5A5E62)); c.fill(CGRect(x: 5, y: 4, width: 4, height: 11)); c.fill(CGRect(x: 98, y: 4, width: 4, height: 11))
            })

        case .armory:
            drawMascot(c, armoryPose(t), prop: t > 4 && t < 5.4 ? { c in c.setFillColor(rgb(0xC8C0A8)); c.fill(CGRect(x: 102, y: 24, width: 12, height: 10)) } : nil)

        case .airdrop:                                      // whatever was in the crate, held high
            let loot = sc.world.dropLoot
            drawMascot(c, lootPose(t, rare: true), prop: t > Zone.find + 0.1 ? { c in drawFind(c, loot + 5, t) } : nil)

        case .incense:                                      // three sticks of incense until they are set in the burner
            drawMascot(c, incensePose(t), prop: t > 2.4 && t < Mythic.light ? { c in
                c.setFillColor(rgb(0xA8302A)); for k in 0..<3 { c.fill(CGRect(x: 103 + CGFloat(k) * 3, y: 8, width: 1.5, height: 24)) }
                c.setFillColor(rgb(0xFF8A3A)); for k in 0..<3 { c.fill(CGRect(x: 102.5 + CGFloat(k) * 3, y: 6, width: 2.5, height: 2.5)) }
            } : nil)

        case .staffPractice:                                // the staff; one time in twenty, three little clones join in
            let b = staffBeat(t)
            drawMascot(c, b.pose, prop: { c in drawStaff(c, b, t) })
            if sc.world.clones && t >= Mythic.clonesIn - 0.1 && t < Mythic.clonesGone {
                let fadeIn = CGFloat(min(1, (t - Mythic.clonesIn + 0.1) / 0.3)), fadeOut = CGFloat(min(1, max(0, (Mythic.clonesGone - t) / 0.5)))
                for (k, off) in Mythic.cloneOffsets.enumerated() {
                    let ox = off * G.viewUnits / 30, cb = staffBeat(t + Double(k) * 0.05)
                    c.saveGState(); c.translateBy(x: ox, y: G.ground); c.scaleBy(x: 0.5, y: 0.5); c.translateBy(x: 0, y: -G.ground)
                    c.setAlpha(fadeIn * fadeOut)
                    drawMascot(c, cb.pose, prop: { c in drawStaff(c, cb, t) })
                    c.restoreGState()
                    for (edge, at) in [(Mythic.clonesIn, true), (Mythic.clonesOut, false)] where t > edge - 0.1 && t < edge + 0.6 {   // puffs of smoke
                        let u = CGFloat((t - edge + 0.1) / 0.7), cx = ox + G.body.midX * 0.5
                        c.setFillColor(rgb(0xF4F4F0).copy(alpha: (at ? 0.9 : 0.8) * (1 - u))!)
                        c.fillEllipse(in: CGRect(x: cx - 26 - u * 14, y: G.ground - 40 - u * 14, width: 52 + u * 28, height: 40 + u * 20))
                    }
                }
            }

        case .cloudRide:                                    // on the ground (the flight itself is drawn above)
            drawMascot(c, standPose(t))

        case .guitar:                                       // the guitar across the knees
            drawMascot(c, guitarPose(t), bodyProp: { c in
                c.setFillColor(rgb(0x4A2E1A)); c.fill(CGRect(x: 6, y: 41, width: 56, height: 4)); c.fill(CGRect(x: 0, y: 38.5, width: 9, height: 9))
                c.setFillColor(rgb(0xD8C8A8)); for k in 0..<3 { c.fill(CGRect(x: 1, y: 39.5 + CGFloat(k) * 3, width: 2, height: 1.5)) }
                c.setFillColor(rgb(0xB8783A)); c.fillEllipse(in: CGRect(x: 56, y: 32, width: 34, height: 24)); c.fillEllipse(in: CGRect(x: 48, y: 35, width: 20, height: 18))
                c.setFillColor(rgb(0xD8985A)); c.fillEllipse(in: CGRect(x: 60, y: 34, width: 24, height: 6))
                c.setFillColor(rgb(0x2A1A10)); c.fillEllipse(in: CGRect(x: 62, y: 39, width: 10, height: 10)); c.fill(CGRect(x: 80, y: 41, width: 3, height: 6))
                c.setFillColor(rgb(0xE8E0D0).copy(alpha: 0.7)!); c.fill(CGRect(x: 6, y: 42.2, width: 76, height: 0.6)); c.fill(CGRect(x: 6, y: 43.6, width: 76, height: 0.6))
            })

        case .workbench:                                    // the finished slingshot, tried out
            let R = Reclaimed.self, pull = CGFloat(power2Out(seg(t, R.test, R.test + 0.6))) * (t < R.test + 1.4 ? 1 : 0)
            drawMascot(c, workPose(t), prop: t > R.test - 0.3 && t < R.workFor - 0.4 ? { c in
                c.setFillColor(rgb(0x6A4A2A)); c.fill(CGRect(x: 100, y: 27, width: 4, height: 10)); c.fill(CGRect(x: 96, y: 18, width: 3, height: 10)); c.fill(CGRect(x: 105, y: 18, width: 3, height: 10))
                c.setFillColor(rgb(0xC8C4B8)); c.fill(CGRect(x: 99.6, y: 30, width: 4.8, height: 4))
                c.setStrokeColor(rgb(0x3A3A3A)); c.setLineWidth(1)
                c.move(to: CGPoint(x: 97.5, y: 18)); c.addLine(to: CGPoint(x: 102 - 14 * pull, y: 22)); c.addLine(to: CGPoint(x: 106.5, y: 18)); c.strokePath()
            } : nil)

        case .medkit:                                       // the bottle shaken; the kit wound and held up
            let R = Reclaimed.self
            drawMascot(c, medPose(t), prop: t > R.shake - 0.1 && t < R.wrap ? { c in
                c.setFillColor(rgb(0x8A6A3A).copy(alpha: 0.9)!); c.fill(CGRect(x: 99, y: 23, width: 7, height: 11)); c.fill(CGRect(x: 101, y: 19, width: 3, height: 4))
                c.setFillColor(rgb(0xE8D8B8)); c.fill(CGRect(x: 100, y: 27, width: 5, height: 4))
            } : t >= R.holdUp && t < R.stow ? { c in
                c.setFillColor(rgb(0xE8E4DA)); c.fill(CGRect(x: 96, y: 20, width: 14, height: 10)); c.setFillColor(rgb(0x5A8A5A)); c.fill(CGRect(x: 96, y: 24, width: 14, height: 2.5))
            } : nil, bodyProp: t >= R.wrap && t < R.holdUp ? { c in
                c.setFillColor(rgb(0xE8E4DA)); c.fill(CGRect(x: 46, y: 38, width: 16, height: 10)); c.setFillColor(rgb(0xC8C0B0)); c.fill(CGRect(x: 46, y: 41 + CGFloat(sin(t * 9)) * 2, width: 16, height: 2))
            } : nil)

        case .palletCross:
            drawMascot(c, palletPose(t, riding: sc.world.palletRide))

        case .bottleThrow:                                  // the bottle in hand till it flies
            let R = Reclaimed.self
            drawMascot(c, throwPose(t), prop: t > R.pick + 0.2 && t < R.throwAt + 0.05 ? { c in
                c.setFillColor(rgb(0x4A8A5A)); c.fill(CGRect(x: 100, y: 24, width: 5, height: 10)); c.fill(CGRect(x: 101.3, y: 20, width: 2.4, height: 4))
                c.setFillColor(rgb(0xC8F0D0)); c.fill(CGRect(x: 101, y: 26, width: 1, height: 6))
            } : nil)

        case .jokeBook:                                     // a small paperback, open in both hands
            drawMascot(c, bookPose(t), bodyProp: { c in
                c.setFillColor(rgb(0xF0ECE0)); c.fill(CGRect(x: 36, y: 34, width: 17, height: 14)); c.fill(CGRect(x: 55, y: 34, width: 17, height: 14))
                c.setFillColor(rgb(0xE8B83A)); c.fill(CGRect(x: 52, y: 33, width: 4, height: 16))
                c.setFillColor(rgb(0xB8B0A0)); for k in 0..<4 { c.fill(CGRect(x: 38, y: 37 + CGFloat(k) * 2.6, width: 13, height: 0.8)); c.fill(CGRect(x: 57, y: 37 + CGFloat(k) * 2.6, width: 13, height: 0.8)) }
            })

        case .giraffePet:
            drawMascot(c, giraffePetPose(t, giraffe: sc.world.giraffeT))

        case .chuteDrop:
            drawMascot(c, chutePose(t))

        case .cellDeposit:
            drawMascot(c, depositPose(t))

        case .forging:                                      // the hammer; then the blade, red-hot, quenched, held up
            let C = Cursed.self
            if t < C.quenchFrom - 0.2 {
                drawMascot(c, forgePose(t), prop: { c in
                    c.setFillColor(rgb(0x6A4A2A)); c.fill(CGRect(x: 96, y: 28, width: 24, height: 3.5))
                    c.setFillColor(rgb(0x3A3A48)); c.fill(CGRect(x: 117, y: 21, width: 8, height: 17)); c.setFillColor(rgb(0x6A6A7A)); c.fill(CGRect(x: 117, y: 21, width: 8, height: 2))
                })
            } else {
                let cool = CGFloat(seg(t, C.quenchFrom + 0.2, C.quenchTo))
                drawMascot(c, forgePose(t), prop: { c in
                    c.setFillColor(rgb(0x5A3A22)); c.fill(CGRect(x: 96, y: 27.5, width: 8, height: 4))
                    c.setFillColor(rgb(0xB8A070)); c.fill(CGRect(x: 103, y: 23, width: 3, height: 13))
                    c.setFillColor(rgb(cool < 0.5 ? 0xF0A03A : 0xC8CCD8)); c.beginPath(); c.move(to: CGPoint(x: 106, y: 27.8)); c.addLine(to: CGPoint(x: 140, y: 27.8)); c.addLine(to: CGPoint(x: 146, y: 29.5)); c.addLine(to: CGPoint(x: 140, y: 31.2)); c.addLine(to: CGPoint(x: 106, y: 31.2)); c.closePath(); c.fillPath()
                    if cool >= 0.5 { c.setFillColor(rgb(0xF0F2F8)); c.fill(CGRect(x: 108, y: 28.4, width: 30, height: 0.9)) }
                })
            }

        case .doorKick:
            drawMascot(c, doorKickPose(t))

        case .scrollRead:                                   // the scroll held open, glowing in its colour
            let C = Cursed.self, col = C.scrollColours[sc.world.scrollKind % 3]
            drawMascot(c, scrollPose(t), prop: t > C.take && t < C.ringFrom ? { c in
                c.setFillColor(rgb(col).copy(alpha: 0.3)!); c.fillEllipse(in: CGRect(x: 92, y: 14, width: 26, height: 24))
                c.setFillColor(rgb(0xF0E4C0)); c.fill(CGRect(x: 98, y: 20, width: 14, height: 12))
                c.setFillColor(rgb(0xC8A86A)); c.fill(CGRect(x: 96, y: 18, width: 18, height: 3)); c.fill(CGRect(x: 96, y: 31, width: 18, height: 3))
                c.setFillColor(rgb(col)); c.fill(CGRect(x: 102, y: 23, width: 6, height: 6))
            } : nil)

        case .spooked:
            drawMascot(c, spookPose(t))

        case .flaskFill:                                    // the flask in hand, filling red
            let C = Cursed.self, fill = CGFloat(seg(t, C.fillFrom, C.fillTo)) * (1 - CGFloat(seg(t, C.drinkFrom, C.drinkTo)) * 0.6)
            drawMascot(c, flaskPose(t), prop: t > C.fillFrom - 0.4 && t < C.drinkTo + 1.0 ? { c in
                c.setFillColor(rgb(0xB8C8D8).copy(alpha: 0.85)!); c.fillEllipse(in: CGRect(x: 98, y: 26, width: 12, height: 12)); c.fill(CGRect(x: 102, y: 21, width: 4, height: 6))
                c.setFillColor(rgb(0xD8283A)); c.fillEllipse(in: CGRect(x: 99, y: 37 - 10 * fill, width: 10, height: 10 * fill))
                c.setFillColor(rgb(0xFF8A8A).copy(alpha: 0.8)!); c.fill(CGRect(x: 101, y: 28, width: 2, height: 4))
                if t > C.fillTo { c.setFillColor(rgb(0x8A6A3A)); c.fill(CGRect(x: 101.5, y: 19, width: 5, height: 3)) }
            } : nil)

        case .cursedChest:
            drawMascot(c, chestPose(sc.world.chestOpenT))

        case .skiing:                                       // on the board the whole way
            let pose = skiPose(t, sc.world)
            drawMascot(c, pose)
            drawBoard(c, pose)

        case .activating:
            drawMascot(c, runePose(t, awake: sc.world.runeAwake))

        case .teaTime:                                      // the kettle, then the cup
            let prop: ((CGContext) -> Void)? = t >= teaPour.0 && t < teaPour.1 ? { c in drawKettle(c, pouring: t > 1.8 && t < 2.6, t) }
                : t >= teaCup.0 && t < teaCup.1 ? { c in drawCup(c, t) } : nil
            drawMascot(c, teaPose(t), prop: prop)

        case .loadingOre:                                   // the ore in hand until it goes on the belt
            drawMascot(c, orePose(t), prop: t > 0.45 && t < Director.oreDrop ? { c in drawOre(c) } : nil)

        case .repairing:
            drawMascot(c, repairPose(t), prop: t > 0.3 && t < Director.repairFixed + 0.5 ? { c in drawWrench(c) } : nil)

        case .armControl:
            drawMascot(c, armPose(t))

        case .sneaking:
            drawMascot(c, sneakPose(t))

        case .swordPull:
            drawMascot(c, swordPose(t, free: sc.world.swordFree))

        case .gazing:
            drawMascot(c, gazePose(t))

        case .mining:                                       // six swings of the pick, then the diamond held up
            if t < mineBreak { drawMascot(c, workingPose(t), prop: { c in drawPickaxe(c) }) }
            else { drawMascot(c, gemPose(t - mineBreak), prop: { c in drawDiamond(c, t - mineBreak) }) }


        case .captain:                                      // on deck, the spyglass to the eye, sweeping the horizon
            let up = spyglassUp(t)
            drawMascot(c, spyglassPose(t), bodyProp: up > 0.5 ? { c in drawSpyglass(c) } : nil)

        case .eggCheck:
            drawMascot(c, eggPose(t, hatch: sc.world.eggHatch))

        case .feeding:                                      // a pinch of food until it is tossed
            drawMascot(c, feedPose(t, turtle: sc.world.feedTurtle), prop: t < Ocean.toss - 0.1 ? { c in
                c.setFillColor(rgb(0xC8945A)); c.fill(CGRect(x: 104, y: 22, width: 4, height: 4)); c.fill(CGRect(x: 110, y: 26, width: 3, height: 3))
            } : nil)

        case .building:                                     // the block in hand until it is on the tower
            let level = max(0, sc.world.towerBlocks - (t >= Blockworld.place ? 1 : 0))
            drawMascot(c, buildPose(t, level: level), prop: t < Blockworld.place ? { c in drawBlockInHand(c, level) } : nil)

        case .smelting:                                     // ore in, then the ingot out
            let prop: ((CGContext) -> Void)? = t < Blockworld.oreIn ? { c in drawOre(c) } : t > Blockworld.ingotOut + 0.3 ? { c in drawIngot(c, t) } : nil
            drawMascot(c, smeltPose(t), prop: prop)

        case .digging, .sampling:                           // the shovel, then what turned up
            let find = sc.world.digFind, fill = find == 2 ? digFillGold : digFill, moon = sc.mood == .sampling
            let holding = t > digStrokes + 0.4 && t < fill
            drawMascot(c, digPose(t, gold: find == 2, high: moon), prop: holding ? { c in drawFind(c, moon ? find + 3 : find, t) } : { c in drawShovel(c) })

        case .noodles:
            drawMascot(c, noodlePose(t), prop: { c in drawNoodles(c, t) })

        case .vending:
            drawMascot(c, vendPose(t), prop: t > 1.9 && t < 5.2 ? drawCan : nil)

        case .arcade:
            drawMascot(c, arcadePose(t))


        case .visiting, .climbing, .reading, .roverRide, .gondola:   // only seen on the way in / out
            drawMascot(c, standPose(t))

        case .waiting:
            let p = waitingPose(t)
            drawMascot(c, p)
            drawBubble(c, t)

        case .working:
            drawWall(c, t)
            drawMascot(c, workingPose(t), prop: drawHammer)
            drawSparks(c, t)

        case .searching:
            drawPage(c, t)
            drawMascot(c, readingPose(t), prop: drawMagnifier)

        case .thinking:
            drawMascot(c, thinkingPose(t))
            drawThought(c, t)

        case .subagent:   // the helpers themselves are drawn beside Claude (Snapshot.helpers)
            drawMascot(c, subagentPose(t))

        case .compacting:
            drawPapers(c, t)
            drawMascot(c, compactPose(t))

        case .sleeping:
            drawMascot(c, sleepingPose(t))
            drawZzz(c, t)

        case .done:   // sunglasses on (happy eyes), the orange flag goes straight up and waves
            drawMascot(c, flagPose(t), bodyProp: { c in drawFlag(c, t) })

        default: break              // handled by drawExtraMood
        }
    }

    // MARK: Mascot

    private static func applyArm(_ c: CGContext, _ a: ArmPose, pivot: CGPoint) {
        c.translateBy(x: a.dx, y: a.dy)
        c.translateBy(x: pivot.x, y: pivot.y)
        c.rotate(by: rad(a.rot))
        c.translateBy(x: -pivot.x, y: -pivot.y)
    }

    private static func applyBody(_ c: CGContext, _ p: Pose) {
        c.translateBy(x: p.bodyDX, y: p.bodyDY)
        c.translateBy(x: G.bodyPivot.x, y: G.bodyPivot.y)
        c.rotate(by: rad(p.bodyRot))
        c.scaleBy(x: 1, y: p.bodySY)
        c.translateBy(x: -G.bodyPivot.x, y: -G.bodyPivot.y)
    }

    static func drawMascot(_ c: CGContext, _ p: Pose, prop: ((CGContext) -> Void)? = nil,
                           bodyProp: ((CGContext) -> Void)? = nil) {
        c.saveGState()
        c.translateBy(x: p.gx, y: p.gy)
        if p.clipGround { c.clip(to: CGRect(x: -200, y: -400, width: 600, height: 400 + G.ground - p.gy)) }
        if p.bodySX != 1 {
            c.translateBy(x: G.body.midX, y: 0); c.scaleBy(x: p.bodySX, y: 1); c.translateBy(x: -G.body.midX, y: 0)
        }

        // Legs pivot at the feet and are clipped at the ground so stretching never pokes through.
        c.saveGState()
        c.clip(to: CGRect(x: -60, y: -80, width: 300, height: 80 + G.ground))
        let skin = suit ? suitWhite : C.clay, boot = outfit.map { rgb($0.boot) } ?? rgb(0x8A929C)
        let legColour = outfit.map { rgb($0.pants) } ?? skin
        c.setFillColor(legColour)
        let booted = suit || outfit != nil
        for i in 0..<4 {
            c.saveGState()
            if p.legHipPivot {
                c.translateBy(x: G.legX[i] + G.legW / 2, y: G.hip + p.bodyDY)
                c.rotate(by: rad(p.legRot[i]))
                let len = G.ground - G.hip - p.legLift[i]
                c.fill(CGRect(x: -G.legW / 2, y: -6, width: G.legW, height: len + 6))
                if booted { c.setFillColor(boot); c.fill(CGRect(x: -G.legW / 2, y: len - 7, width: G.legW, height: 7)); c.setFillColor(legColour) }
                c.restoreGState()
                continue
            }
            c.translateBy(x: G.legX[i] + G.legW / 2, y: G.ground)
            c.rotate(by: rad(p.legRot[i]))
            c.scaleBy(x: 1, y: p.legSY[i])
            let full = G.ground - G.hip + 6
            if p.legUpperDX != 0 {
                let foot: CGFloat = 9
                c.fill(CGRect(x: -G.legW / 2, y: -foot, width: G.legW, height: foot))
                c.fill(CGRect(x: -G.legW / 2 + p.legUpperDX, y: -full, width: G.legW, height: full - foot + 0.5))
            } else {
                c.fill(CGRect(x: -G.legW / 2, y: -full, width: G.legW, height: full - p.legLift[i]))
            }
            if booted { c.setFillColor(boot); c.fill(CGRect(x: -G.legW / 2, y: -7, width: G.legW, height: 7)); c.setFillColor(legColour) }
            c.restoreGState()
        }
        c.restoreGState()

        c.saveGState()
        applyBody(c, p)
        c.setFillColor(skin)
        var arms = [(p.lArm, G.lArm, G.lPivot)]
        if !p.rArmHidden {
            var r = G.rArm; r.size.width += p.rArmReach
            arms.append((p.rArm, r, G.rPivot))
        }
        if let o = outfit { c.setFillColor(rgb(o.sleeve)) }
        for (arm, rect, pivot) in arms {
            c.saveGState(); applyArm(c, arm, pivot: pivot); c.fill(rect)
            if let o = outfit { c.setFillColor(rgb(Scenery.shade(o.sleeve, 0.78))); c.fill(CGRect(x: rect.minX, y: rect.maxY - 5, width: rect.width, height: 5)); c.setFillColor(rgb(o.sleeve)) }   // a cuff
            c.restoreGState()
        }
        c.setFillColor(skin)
        c.fill(G.body)
        if suit && !p.back {                                // the visor: Claude's own face behind the glass
            c.setFillColor(C.clay); c.fill(CGRect(x: 14, y: 4, width: 79, height: 26))
        }
        drawEyes(c, p)
        drawCostume(c, p)
        bodyProp?(c)
        if let prop {
            c.saveGState(); applyArm(c, p.rArm, pivot: G.rPivot); prop(c); c.restoreGState()
        }
        c.restoreGState()
        c.restoreGState()
    }

    private static func drawEyes(_ c: CGContext, _ p: Pose) {
        if p.back { return }
        if p.eyes == .happy {   // every happy face wears sunglasses (owner's call: cooler than ^ ^)
            c.saveGState(); c.translateBy(x: p.eyeDX, y: p.eyeDY); drawSunglasses(c); c.restoreGState()
        }
        c.setFillColor(C.eye)
        c.setStrokeColor(C.eye)
        for ex in G.eyeX {
            let x = ex + p.eyeDX, y = G.eyeY + p.eyeDY
            switch p.eyes {
            case .normal:
                let h = G.eyeSize * (ex == G.eyeX[1] ? min(p.blink, 1 - 0.85 * p.wink) : p.blink)
                c.fill(CGRect(x: x, y: y + (G.eyeSize - h) / 2, width: G.eyeSize, height: h))
            case .focused:
                c.fill(CGRect(x: x, y: y + 3, width: G.eyeSize, height: 6))
            case .cross:    // dizzy / knocked out: a pixel X per eye
                for (dx, dy) in [(0, 0), (8, 0), (4, 4), (0, 8), (8, 8)] as [(CGFloat, CGFloat)] {
                    c.fill(CGRect(x: x + dx - 1, y: y + dy, width: 4, height: 4))
                }
            case .wide:     // startled: eyes taller than normal
                c.fill(CGRect(x: x - 1, y: y - 3, width: G.eyeSize + 2, height: G.eyeSize + 6))
            case .happy:
                break   // drawn once above, as sunglasses
            }
        }
        if p.mouth > 0 {
            // Yawning: a dark mouth under the eyes that opens wide and shuts again.
            let w: CGFloat = 6 + 4 * p.mouth, h = 1 + 9 * p.mouth
            c.fill(CGRect(x: G.body.midX - w / 2, y: 27, width: w, height: h))
        }
    }

    // MARK: Props (drawn in right-arm space; hand is around x 98...116, y 26...42)

    /// The iron kettle held by its handle; pouring, a thin stream of tea from the spout.
    private static func drawKettle(_ c: CGContext, pouring: Bool, _ t: Double) {
        c.setFillColor(rgb(0x2A2A2E)); c.fill(CGRect(x: 104, y: 18, width: 30, height: 4))                    // handle
        c.fill(CGRect(x: 104, y: 18, width: 4, height: 12)); c.fill(CGRect(x: 130, y: 18, width: 4, height: 12))
        c.setFillColor(rgb(0x3A3A3E)); c.fill(CGRect(x: 102, y: 28, width: 34, height: 22))                   // body
        c.setFillColor(rgb(0x5A5A60)); c.fill(CGRect(x: 102, y: 28, width: 10, height: 22))
        c.setFillColor(rgb(0x2E2E32)); for k in 0..<4 { c.fill(CGRect(x: 114 + CGFloat(k) * 5, y: 34, width: 3, height: 3)) }
        c.setFillColor(rgb(0x3A3A3E)); c.fill(CGRect(x: 136, y: 34, width: 10, height: 5)); c.fill(CGRect(x: 144, y: 30, width: 5, height: 5))   // spout
        if pouring {
            c.setFillColor(rgb(0xC8A85A).copy(alpha: 0.85)!)
            c.fill(CGRect(x: 147, y: 34 + CGFloat(sin(t * 20)) * 0.5, width: 2.5, height: 40))
        }
    }

    /// A celadon tea cup, steam curling off it.
    private static func drawCup(_ c: CGContext, _ t: Double) {
        c.setFillColor(rgb(0x9AC8B0)); c.fill(CGRect(x: 98, y: 22, width: 18, height: 14))
        c.setFillColor(rgb(0xC8E8D8)); c.fill(CGRect(x: 98, y: 22, width: 18, height: 3))
        c.setFillColor(rgb(0x6E9A84)); c.fill(CGRect(x: 110, y: 25, width: 6, height: 11))
        for j in 0..<3 {
            let u = CGFloat((t * 0.6 + Double(j) / 3).truncatingRemainder(dividingBy: 1))
            c.setFillColor(rgb(0xF0F2F4).copy(alpha: 0.6 * (1 - u))!)
            c.fill(CGRect(x: 104 + CGFloat(sin(Double(u) * 6 + Double(j))) * 3, y: 18 - u * 22, width: 4, height: 3))
        }
    }

    /// A block in the hand: cobble or planks, as the tower alternates.
    private static func drawBlockInHand(_ c: CGContext, _ level: Int) {
        let (a, b, d): (UInt32, UInt32, UInt32) = level % 2 == 0 ? (0x9A9A9E, 0x7C7C80, 0x5C5C62) : (0xB8945A, 0xA07E4A, 0x6E5030)
        c.setFillColor(rgb(a)); c.fill(CGRect(x: 100, y: 10, width: 22, height: 22))
        c.setFillColor(rgb(b)); c.fill(CGRect(x: 111, y: 10, width: 11, height: 11)); c.fill(CGRect(x: 100, y: 21, width: 11, height: 11))
        c.setFillColor(rgb(d)); c.fill(CGRect(x: 100, y: 30, width: 22, height: 2)); c.fill(CGRect(x: 120, y: 10, width: 2, height: 22))
    }

    /// A fresh iron ingot, held up; it glints.
    private static func drawIngot(_ c: CGContext, _ t: Double) {
        c.setFillColor(rgb(0xC8D0D8)); c.fill(CGRect(x: 100, y: 16, width: 22, height: 9))
        c.setFillColor(rgb(0xE8EEF4)); c.fill(CGRect(x: 102, y: 16, width: 18, height: 3))
        c.setFillColor(rgb(0x8A929C)); c.fill(CGRect(x: 100, y: 23, width: 22, height: 2))
        if Int(t * 5) % 3 == 0 { c.setFillColor(rgb(0xFFFFFF)); c.fill(CGRect(x: 104, y: 15, width: 3, height: 3)) }
    }

    /// An ice axe in the hand: a wooden shaft out along the arm, a steel pick at its end.
    private static func drawAxe(_ c: CGContext, left: Bool) {
        let s: CGFloat = left ? -1 : 1, base: CGFloat = left ? 7 : 100
        c.setFillColor(rgb(0x6E4628)); c.fill(CGRect(x: min(base, base + s * 26), y: 31, width: 26, height: 4))
        let hx = base + s * 24
        c.setFillColor(rgb(0x9AA2AC)); c.fill(CGRect(x: min(hx, hx + s * 5), y: 22, width: 5, height: 20))
        c.setFillColor(rgb(0xC9CED6)); c.fill(CGRect(x: min(hx, hx + s * 5), y: 22, width: 2, height: 20))
        c.setFillColor(rgb(0x6E747A)); c.fill(CGRect(x: min(hx + s * 1, hx + s * 3), y: 42, width: 2, height: 5))   // the pick's point
    }

    /// A snowboard under the feet: red with a white stripe, turned-up tips, two bindings.
    private static func drawBoard(_ c: CGContext, _ p: Pose) {
        c.saveGState(); c.translateBy(x: p.gx, y: p.gy)
        c.setFillColor(rgb(0xD8342C)); c.fill(CGRect(x: 2, y: 86, width: 103, height: 4))
        c.fill(CGRect(x: -2, y: 83, width: 5, height: 4)); c.fill(CGRect(x: 104, y: 83, width: 5, height: 4))
        c.setFillColor(rgb(0xF4F1EA)); c.fill(CGRect(x: 8, y: 87, width: 91, height: 1.2))
        c.setFillColor(rgb(0x3A2A2A)); c.fill(CGRect(x: 2, y: 89.5, width: 103, height: 1))
        c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 14, y: 83, width: 12, height: 4)); c.fill(CGRect(x: 80, y: 83, width: 12, height: 4))
        c.restoreGState()
    }

    /// A brass spyglass held to the eye, out to the right.
    private static func drawSpyglass(_ c: CGContext) {
        c.setFillColor(rgb(0x8A6A2A)); c.fill(CGRect(x: 84, y: 11, width: 40, height: 9))
        c.setFillColor(rgb(0xD8B04A)); c.fill(CGRect(x: 84, y: 11, width: 40, height: 3)); c.fill(CGRect(x: 120, y: 9, width: 9, height: 13))
        c.setFillColor(rgb(0x6A4A1A)); c.fill(CGRect(x: 100, y: 11, width: 3, height: 9)); c.fill(CGRect(x: 112, y: 11, width: 3, height: 9))
        c.setFillColor(rgb(0xBFE0EA)); c.fill(CGRect(x: 127, y: 12, width: 2, height: 7))
    }

    /// A shovel: a wooden handle and an iron blade.
    private static func drawShovel(_ c: CGContext) {
        c.setStrokeColor(rgb(0x8A6A44)); c.setLineWidth(4)
        c.move(to: CGPoint(x: 100, y: 20)); c.addLine(to: CGPoint(x: 120, y: 62)); c.strokePath()
        c.setFillColor(rgb(0x9AA4B0)); c.fill(CGRect(x: 114, y: 60, width: 12, height: 14))
        c.setFillColor(rgb(0x6E7884)); c.fill(CGRect(x: 114, y: 70, width: 12, height: 4))
    }

    /// What the dig turned up, held high: a shell, an old bottle, or gold coins that glint.
    private static func drawFind(_ c: CGContext, _ find: Int, _ t: Double) {
        if find >= 3 { c.translateBy(x: 14, y: 0) }                     // past the space helmet
        c.translateBy(x: 124, y: 33); c.rotate(by: rad(108)); c.translateBy(x: -109, y: -13)   // at the hand's end, upright
        switch find {
        case 6:                                                       // a gold chain with a pendant, glowing
            c.setFillColor(rgb(0xFFE07A).copy(alpha: 0.3)!); c.fill(CGRect(x: 96, y: -2, width: 26, height: 30))
            for k in 0..<12 {
                let a = Double(k) / 12 * 2 * .pi
                c.setFillColor(rgb(k % 2 == 0 ? 0xFFD84A : 0xC8962A)); c.fill(CGRect(x: 107.5 + CGFloat(cos(a)) * 8, y: 8 + CGFloat(sin(a)) * 7, width: 3, height: 3))
            }
            c.setFillColor(rgb(0xFFE07A)); c.fill(CGRect(x: 106, y: 17, width: 6, height: 7)); c.setFillColor(rgb(0xC8962A)); c.fill(CGRect(x: 110, y: 19, width: 2, height: 5))
            if Int(t * 6) % 2 == 0 { c.setFillColor(rgb(0xFFFFFF)); c.fill(CGRect(x: 107, y: 18, width: 2, height: 2)) }
        case 7:                                                       // a graphics card: two fans, a green board, gold contacts
            c.setFillColor(rgb(0x8AF27A).copy(alpha: 0.25)!); c.fill(CGRect(x: 94, y: -2, width: 32, height: 28))
            c.setFillColor(rgb(0x2A2E34)); c.fill(CGRect(x: 97, y: 2, width: 26, height: 14))
            for fx in [100.0, 111] as [CGFloat] { c.setFillColor(rgb(0x5A606A)); c.fill(CGRect(x: fx, y: 4, width: 9, height: 10)); c.setFillColor(rgb(0x1A1C20)); c.fill(CGRect(x: fx + 3, y: 7, width: 3, height: 4)) }
            c.setFillColor(rgb(0x3A8A4A)); c.fill(CGRect(x: 97, y: 16, width: 26, height: 3))
            c.setFillColor(rgb(0xE8C23D)); c.fill(CGRect(x: 100, y: 19, width: 16, height: 2))
            c.setFillColor(rgb(Int(t * 3) % 2 == 0 ? 0x8AF27A : 0x4FD8E8)); c.fill(CGRect(x: 97, y: 1, width: 26, height: 1.5))
        case 5:                                                       // a blue crystal, glowing
            c.setFillColor(rgb(0x6FE8FF).copy(alpha: 0.3)!); c.fill(CGRect(x: 96, y: -2, width: 26, height: 30))
            c.setFillColor(rgb(0x3AA8E8)); c.fill(CGRect(x: 104, y: 0, width: 10, height: 24)); c.fill(CGRect(x: 100, y: 8, width: 18, height: 12))
            c.setFillColor(rgb(0x9FF0FF)); c.fill(CGRect(x: 104, y: 2, width: 4, height: 18))
            c.setFillColor(rgb(0x1E6AA8)); c.fill(CGRect(x: 112, y: 6, width: 2, height: 16))
            if Int(t * 6) % 2 == 0 { c.setFillColor(rgb(0xFFFFFF)); c.fill(CGRect(x: 105, y: 4, width: 3, height: 3)) }
        case 3:                                                       // a grey moon rock
            c.setFillColor(rgb(0x6E727A)); c.fill(CGRect(x: 100, y: 6, width: 18, height: 14)); c.fill(CGRect(x: 103, y: 3, width: 11, height: 3))
            c.setFillColor(rgb(0xA8ACB4)); c.fill(CGRect(x: 102, y: 6, width: 8, height: 5))
            c.setFillColor(rgb(0x4A4E56)); c.fill(CGRect(x: 110, y: 13, width: 4, height: 3)); c.fill(CGRect(x: 104, y: 15, width: 3, height: 2))
        case 2:
            c.setFillColor(rgb(0xE8B030)); c.fill(CGRect(x: 100, y: 4, width: 18, height: 18))
            c.setFillColor(rgb(0xFFE07A)); c.fill(CGRect(x: 103, y: 7, width: 12, height: 12))
            c.setFillColor(rgb(0xC8902A)); c.fill(CGRect(x: 107, y: 9, width: 4, height: 8))
            if Int(t * 6) % 2 == 0 { c.setFillColor(rgb(0xFFFFFF)); c.fill(CGRect(x: 104, y: 6, width: 4, height: 4)) }
        case 1:
            c.setFillColor(rgb(0x3A8A5A).copy(alpha: 0.9)!); c.fill(CGRect(x: 104, y: 2, width: 10, height: 22))
            c.setFillColor(rgb(0x8A6A4A)); c.fill(CGRect(x: 106, y: -2, width: 6, height: 5))
            c.setFillColor(rgb(0xF4E8C8)); c.fill(CGRect(x: 106, y: 10, width: 6, height: 9))
        default:
            c.setFillColor(rgb(0xF2C8C0)); c.fill(CGRect(x: 100, y: 8, width: 18, height: 12))
            c.setFillColor(rgb(0xE8A0A0)); for k in 0..<4 { c.fill(CGRect(x: 102 + CGFloat(k) * 4, y: 8, width: 1.5, height: 12)) }
            c.setFillColor(rgb(0xF2C8C0)); c.fill(CGRect(x: 105, y: 18, width: 8, height: 5))
        }
    }

    /// A lump of ore with copper and iron flecks, held in the hand.
    private static func drawOre(_ c: CGContext) {
        c.setFillColor(rgb(0x5A5048)); c.fill(CGRect(x: 96, y: 12, width: 20, height: 14)); c.fill(CGRect(x: 100, y: 8, width: 12, height: 4))
        c.setFillColor(rgb(0x7A6A5E)); c.fill(CGRect(x: 98, y: 10, width: 9, height: 6))
        c.setFillColor(rgb(0xC87A3A)); c.fill(CGRect(x: 108, y: 14, width: 4, height: 4))
        c.setFillColor(rgb(0xA8B4C0)); c.fill(CGRect(x: 101, y: 19, width: 4, height: 3))
    }

    /// A big spanner: a steel handle and an open jaw.
    private static func drawWrench(_ c: CGContext) {
        c.setStrokeColor(rgb(0x9AA4B0)); c.setLineWidth(5)
        c.move(to: CGPoint(x: 104, y: 34)); c.addLine(to: CGPoint(x: 126, y: 16)); c.strokePath()
        c.setFillColor(rgb(0xB8C2CC)); c.fill(CGRect(x: 121, y: 4, width: 5, height: 14)); c.fill(CGRect(x: 130, y: 4, width: 5, height: 14))   // the jaw
        c.fill(CGRect(x: 121, y: 12, width: 14, height: 6))
        c.setFillColor(rgb(0x6E7884)); c.fill(CGRect(x: 121, y: 16, width: 14, height: 2))
    }

    /// The roasting stick and marshmallow: white -> golden over the flames; on fire and blown out if `burns`;
    /// eaten from 6.2 s (bites shrink it).
    private static func drawMarshmallow(_ c: CGContext, _ t: Double, burns: Bool) {
        // Over the flames until 5.5 s, pulled in by 6.2 s, then eaten from the hand (bites shrink it).
        let inK = CGFloat(power2InOut(seg(t, 5.5, 6.2)))
        let tip = CGPoint(x: 190 - 72 * inK, y: 34 - 12 * inK)
        c.setStrokeColor(rgb(0x7A5A3C)); c.setLineWidth(2.4)
        c.move(to: CGPoint(x: 112, y: 32)); c.addLine(to: tip); c.strokePath()
        let size = CGFloat(13 * (t < 6.2 ? 1 : max(0, 1 - (t - 6.2) / 1.2)))
        guard size > 0.5 else { return }
        let cook = seg(t, 0.8, 5.0)
        func mix(_ a: UInt32, _ b: UInt32, _ k: Double) -> CGColor {   // paper white -> golden brown
            let ch = { (v: UInt32, sh: UInt32) in Double((v >> sh) & 0xFF) / 255 }
            return CGColor(srgbRed: CGFloat(lerp(ch(a, 16), ch(b, 16), k)), green: CGFloat(lerp(ch(a, 8), ch(b, 8), k)),
                           blue: CGFloat(lerp(ch(a, 0), ch(b, 0), k)), alpha: 1)
        }
        let m = CGPoint(x: tip.x + 4, y: tip.y - 4)
        c.setFillColor(burns && t > 3.2 ? rgb(0x2A2220) : mix(0xF4F1EA, 0xD9A35A, burns ? min(cook, 0.6) : cook))
        c.fill(CGRect(x: m.x - size / 2, y: m.y - size / 2, width: size, height: size))
        if burns && t > 3.2 && t < 5.0 {                       // a little flame on the marshmallow
            let f = CGFloat(abs(sin(t * 13))) * 3
            c.setFillColor(rgb(0xF2A33C)); c.fill(CGRect(x: m.x - 5, y: m.y - 14 - f, width: 10, height: 10 + f))
            c.setFillColor(rgb(0xF7D06B)); c.fill(CGRect(x: m.x - 2, y: m.y - 10 - f / 2, width: 4, height: 5))
        }
    }

    /// A bowl of noodles with steam, chopsticks dipping in.
    private static func drawNoodles(_ c: CGContext, _ t: Double) {
        c.setFillColor(rgb(0xE8DCC0)); c.fill(CGRect(x: 100, y: 30, width: 22, height: 9))
        c.setFillColor(rgb(0xC8302A)); c.fill(CGRect(x: 100, y: 33, width: 22, height: 2))
        c.setFillColor(rgb(0x3A2414))
        let dip = CGFloat(abs(sin(t * 4))) * 6
        c.fill(CGRect(x: 114, y: 8 + dip, width: 2, height: 24)); c.fill(CGRect(x: 118, y: 10 + dip, width: 2, height: 22))
        for j in 0..<3 {
            let u = (t * 0.6 + Double(j) / 3).truncatingRemainder(dividingBy: 1)
            c.setFillColor(C.paper.copy(alpha: 0.5 * (1 - u)) ?? C.paper)
            c.fill(CGRect(x: 104 + CGFloat(j) * 6 + CGFloat(sin(t * 3 + Double(j))) * 2, y: 24 - CGFloat(u) * 30, width: 4, height: 4))
        }
    }

    /// A hand scanner with a beam sweeping out to the plant.
    private static func drawScanner(_ c: CGContext, _ t: Double) {
        c.setFillColor(rgb(0xC9CED6)); c.fill(CGRect(x: 106, y: 28, width: 12, height: 8))
        c.setFillColor(rgb(0x4FD8E8)); c.fill(CGRect(x: 108, y: 30, width: 6, height: 3))
        let u = CGFloat(fmod(t, 1.6) / 1.6)
        c.setFillColor(rgb(0x4FD8E8).copy(alpha: 0.25)!)
        c.beginPath(); c.move(to: CGPoint(x: 118, y: 31)); c.addLine(to: CGPoint(x: 170, y: 10 + 70 * u))
        c.addLine(to: CGPoint(x: 170, y: 22 + 70 * u)); c.closePath(); c.fillPath()
    }

    /// A can of something fizzy.
    private static func drawCan(_ c: CGContext) {
        c.setFillColor(rgb(0x4FD8E8)); c.fill(CGRect(x: 104, y: 24, width: 10, height: 16))
        c.setFillColor(rgb(0xA7AFB8)); c.fill(CGRect(x: 104, y: 24, width: 10, height: 2))
        c.setFillColor(rgb(0xE84FA8)); c.fill(CGRect(x: 104, y: 31, width: 10, height: 3))
    }

    /// The old boot, held in the hand.
    private static func drawBoot(_ c: CGContext) {
        c.setFillColor(rgb(0x5A3E2A)); c.fill(CGRect(x: 104, y: 30, width: 12, height: 18)); c.fill(CGRect(x: 104, y: 42, width: 22, height: 6))
        c.setFillColor(rgb(0x3A281C)); c.fill(CGRect(x: 104, y: 46, width: 22, height: 2))
    }

    /// Leaves swept into a pile in front of Claude (growing), bursting up when Claude jumps in.
    private static func drawLeaves(_ c: CGContext, _ t: Double) {
        let cols: [UInt32] = [0xD9862E, 0xB8562A, 0xE8A23D, 0x9A4A22]
        let grow = CGFloat(min(1, t / 3)), burst = seg(t, 4.0, 4.9)
        for i in 0..<22 {
            var lx = 136 + CGFloat((i * 37) % 60) - 30, ly = G.ground - 6 - CGFloat((i * 13) % 14) * grow
            if t < 3 { lx += CGFloat(1 - grow) * CGFloat(i % 2 == 0 ? -40 : 40) }            // swept in from both sides
            if burst > 0 && burst < 1 {
                let a = Double(i) / 16 * .pi
                lx += CGFloat(cos(a) * 50 * burst); ly -= CGFloat(sin(a) * 60 * burst - 70 * burst * burst)
            }
            c.setFillColor(rgb(cols[i % 4])); c.fill(CGRect(x: lx, y: ly, width: 10, height: 7))
        }
    }

    /// A string of firecrackers on the ground in front: the fuse sparks, then the crackers pop one by one.
    private static func drawFirecrackers(_ c: CGContext, _ t: Double) {
        for i in 0..<6 {
            let cx: CGFloat = 130 + CGFloat(i) * 8, popAt = 1.3 + Double(i) * 0.5
            if t < popAt {
                c.setFillColor(rgb(0xC8302A)); c.fill(CGRect(x: cx, y: G.ground - 10, width: 5, height: 10))
                c.setFillColor(rgb(0xF2C14E)); c.fill(CGRect(x: cx, y: G.ground - 11, width: 5, height: 1.5))
            } else if t < popAt + 0.35 {
                let k = CGFloat((t - popAt) / 0.35)
                for j in 0..<6 {
                    let a = Double(j) / 6 * 2 * .pi
                    c.setFillColor((j % 2 == 0 ? C.gold : C.red).copy(alpha: 1 - k) ?? C.gold)
                    c.fill(CGRect(x: cx + 2 + CGFloat(cos(a)) * 14 * k, y: G.ground - 8 + CGFloat(sin(a)) * 12 * k, width: 4, height: 4))
                }
            }
        }
        if t > 0.6 && t < 1.3 {                                       // the fuse burning toward the first cracker
            c.setFillColor(C.gold); c.fill(CGRect(x: 120 + CGFloat(t - 0.6) * 12, y: G.ground - 5, width: 3, height: 3))
        }
    }

    /// Blowing the burning marshmallow out: three puff lines from Claude's face toward it (4.2...5.0 s).
    private static func drawBlow(_ c: CGContext, _ t: Double) {
        guard t > 4.2 && t < 5.0 else { return }
        let u = CGFloat((t - 4.2) / 0.8)
        c.setFillColor(C.paper.copy(alpha: 0.7 * (1 - u)) ?? C.paper)
        for i in 0..<3 { c.fill(CGRect(x: 100 + u * 30 + CGFloat(i) * 4, y: 14 + CGFloat(i) * 5, width: 7, height: 2)) }
    }

    /// The football in the air during keepy-uppy: up from the foot or head at each contact, down onto the next.
    private static func drawJuggledBall(_ c: CGContext, _ t: Double) {
        let foot = CGPoint(x: 120, y: 64), head = CGPoint(x: 62, y: -8)
        var pos = foot
        if t < juggleContacts[0].0 {
            pos = CGPoint(x: 120, y: 64 + 22 * (1 - CGFloat(t / juggleContacts[0].0)))       // flicked up off the ground
        } else if let i = juggleContacts.lastIndex(where: { $0.0 <= t }) {
            let a = juggleContacts[i].1 ? head : foot
            if i + 1 < juggleContacts.count {
                let b = juggleContacts[i + 1].1 ? head : foot
                let k = CGFloat((t - juggleContacts[i].0) / (juggleContacts[i + 1].0 - juggleContacts[i].0))
                if juggleContacts[i + 1].1 {            // foot -> head: straight up in front, then over onto the head
                    pos = CGPoint(x: a.x + (b.x - a.x) * pow(k, 4), y: a.y + (b.y - a.y) * (1 - (1 - k) * (1 - k)))
                } else if juggleContacts[i].1 {         // head -> foot: forward off the head, then down to the foot
                    pos = CGPoint(x: a.x + (b.x - a.x) * (1 - pow(1 - k, 4)), y: a.y + (b.y - a.y) * k * k)
                } else {                                // foot -> foot: a little pop straight up and down
                    pos = CGPoint(x: a.x, y: a.y - 4 * k * (1 - k) * 50)
                }
            } else {                                                                       // the last one drops
                let k = CGFloat(min(1, (t - juggleContacts[i].0) / 0.5))
                pos = CGPoint(x: a.x + 14 * k, y: a.y + 22 * k * k - 18 * k * (1 - k))
            }
        }
        let w: CGFloat = 26, h: CGFloat = 22
        c.setFillColor(rgb(0xF2F0EA))
        c.fill(CGRect(x: pos.x - w / 2 + 5, y: pos.y - h / 2, width: w - 10, height: h))
        c.fill(CGRect(x: pos.x - w / 2, y: pos.y - h / 2 + 5, width: w, height: h - 10))
        c.setFillColor(rgb(0x1E1E1E))
        let r = CGFloat(Int(t * 10) % 3) * 4
        for (dx, dy) in [(-7 + r, -2), (3, -9), (5 - r, 4)] as [(CGFloat, CGFloat)] {
            c.fill(CGRect(x: pos.x + dx, y: pos.y + dy, width: 6, height: 6))
        }
    }

    /// Small Claudes helping while subagents run: behind Claude, a bit smaller, doing the same work a beat later.
    /// They fade in and out with `snap.helpers`.
    private static func drawHelpers(_ c: CGContext, bounds: CGRect, snap: Snapshot, sc: Scene, s: CGFloat, top: CGFloat) {
        let k: CGFloat = 0.55, groundScreen = bounds.minY + (G.ground - top) * s
        for i in 0..<Int(snap.helpers.rounded(.up)) {
            let alpha = min(1, snap.helpers - CGFloat(i))
            let hx = min(bounds.maxX - 8, max(bounds.minX + 8, bounds.minX + snap.x - snap.facing * (34 + 24 * CGFloat(i))))
            c.saveGState()
            c.setAlpha(alpha)
            c.translateBy(x: 0, y: -World.lift(hx - bounds.minX))
            if snap.facing < 0 { c.translateBy(x: hx, y: 0); c.scaleBy(x: -1, y: 1); c.translateBy(x: -hx, y: 0) }
            c.translateBy(x: hx - G.body.midX * s * k, y: groundScreen - G.ground * s * k)
            c.scaleBy(x: s * k, y: s * k)
            if snap.helpersWaving { drawMascot(c, reactionPose(.cheer, 0.3 + 0.1 * sin(sc.t * 9))) }   // high-five and wave
            else { drawStage(c, Scene(mood: sc.mood, t: sc.t + 0.37 * Double(i + 1))) }
            c.restoreGState()
        }
    }

    /// The apple in Claude's hand, getting smaller with every bite (3 s).
    private static func drawApple(_ c: CGContext, _ t: Double) {
        let s = CGFloat(14 * max(0.2, 1 - t / 3))
        c.setFillColor(rgb(fruit))
        c.fill(CGRect(x: 104 - s / 2, y: 30 - s / 2, width: s, height: s))
        c.setFillColor(rgb(0x5A3E2A))
        c.fill(CGRect(x: 103, y: 30 - s / 2 - 4, width: 2, height: 4))
    }

    /// A pickaxe for the reaching arm: a wooden handle and a curved iron head with two points.
    private static func drawPickaxe(_ c: CGContext) {
        c.setFillColor(C.wood); c.fill(CGRect(x: 110, y: 2, width: 5, height: 32))
        c.setFillColor(C.steel)
        c.beginPath(); c.move(to: CGPoint(x: 92, y: 4)); c.addQuadCurve(to: CGPoint(x: 133, y: 4), control: CGPoint(x: 112.5, y: -10))
        c.addLine(to: CGPoint(x: 112.5, y: 2)); c.closePath(); c.fillPath()
        c.setFillColor(C.steelDark); c.fill(CGRect(x: 109, y: -3, width: 7, height: 6))
        c.setFillColor(C.clay)
        c.fill(CGRect(x: G.rArm.minX, y: G.rArm.minY, width: G.rArm.width + 11, height: G.rArm.height))
    }

    /// A cut diamond held in the hand, glinting.
    private static func drawDiamond(_ c: CGContext, _ t: Double) {
        let x = G.rArm.maxX - 2, y = G.rArm.midY - 7
        c.setFillColor(rgb(0x3ED8CC))
        c.beginPath(); c.move(to: CGPoint(x: x + 7, y: y)); c.addLine(to: CGPoint(x: x + 14, y: y + 6)); c.addLine(to: CGPoint(x: x + 7, y: y + 14))
        c.addLine(to: CGPoint(x: x, y: y + 6)); c.closePath(); c.fillPath()
        c.setFillColor(rgb(0xB8FFF8)); c.fill(CGRect(x: x + 4, y: y + 4, width: 4, height: 3))
        c.setFillColor(rgb(0x1E9A90)); c.fill(CGRect(x: x + 8, y: y + 7, width: 4, height: 3))
        if Int(t * 6) % 2 == 0 { c.setFillColor(rgb(0xFFFFFF)); c.fill(CGRect(x: x + 13, y: y - 3, width: 3, height: 3)); c.fill(CGRect(x: x - 3, y: y + 10, width: 2, height: 2)) }
    }

    private static func drawHammer(_ c: CGContext) {
        // Drawn for the long (reaching) arm: the hand end is at x 107...118.
        c.setFillColor(C.wood)
        c.fill(CGRect(x: 110, y: 4, width: 5, height: 30))
        c.setFillColor(C.steel)
        c.fill(CGRect(x: 101, y: -4, width: 23, height: 11))
        c.setFillColor(C.steelDark)
        c.fill(CGRect(x: 119, y: -4, width: 5, height: 11))
        // The whole arm is drawn again on top, from inside the body to the hand, so it stays
        // joined to the body however far it swings (no gap at the shoulder).
        c.setFillColor(C.clay)
        c.fill(CGRect(x: G.rArm.minX, y: G.rArm.minY, width: G.rArm.width + 11, height: G.rArm.height))
    }

    /// Drawn in body space: raised hand on the body's top-right corner, a vertical pole, and
    /// the flag as 5-unit checker cells (white and grey, since the Touch Bar is black).
    private static func drawFlag(_ c: CGContext, _ tf: Double) {
        let k = flagKey(tf)
        let g: CGFloat = 5.2                     // flag cells sized so the pole fits above the head at normal scale
        // Hand sticks out of the body's right side at arm height, gripping the pole.
        let handTop: CGFloat = G.rArm.minY
        let hx = G.rArm.minX + k.hand
        c.setFillColor(C.clay)
        c.fill(CGRect(x: hx, y: handTop, width: G.rArm.width, height: G.rArm.height))

        // When the flag whips up-left, the top of the pole kicks one cell out to the right of
        // the part in the hand, leaving a step in the pole (as in the reference).
        let poleX = hx + 15
        let topShift: CGFloat = k.shape == .leftHigh ? g : 0
        let poleTopY: CGFloat = handTop - 7 * g
        for (col, row) in flagCells(k.shape) {
            c.setFillColor((row + col) % 2 == 0 ? rgb(0xEE8A45) : rgb(0xD06A30))   // orange flag, two shades for the folds
            c.fill(CGRect(x: poleX + topShift + CGFloat(col) * g, y: poleTopY + CGFloat(row) * g,
                          width: g, height: g))
        }
        c.setFillColor(rgb(0xFFFFFF))   // white pole
        var y = poleTopY
        while y < handTop {
            let lower = y >= handTop - 3 * g
            c.fill(CGRect(x: lower ? poleX : poleX + topShift, y: y, width: g, height: g + 0.3))
            y += g
        }
    }

    // MARK: World effects

    private static func drawWall(_ c: CGContext, _ t: Double) {
        // A brick lands every second hammer strike; the wall resets after 16 bricks.
        let strikes = t < hammerImpact ? 0 : Int((t - hammerImpact) / hammerPeriod) + 1
        let n = (strikes / 2) % 17
        for i in 0..<n {
            let row = i / 4, col = i % 4
            var y = G.ground - CGFloat(row + 1) * 8 + 1
            let x = 135 + CGFloat(col) * 13 + (row % 2 == 1 ? 6 : 0)
            var color = C.brick
            if i == n - 1 {
                let landed = hammerImpact + Double(2 * n - 1) * hammerPeriod
                let k = clamp01((t - landed) / 0.16)
                y -= CGFloat(14 * (1 - k) * (1 - k))
                if t - landed < 0.5 { color = C.brickNew }
            }
            c.setFillColor(color)
            c.fill(CGRect(x: x, y: y, width: 12, height: 7))
        }
    }

    private static func drawSparks(_ c: CGContext, _ t: Double) {
        guard t >= hammerImpact else { return }
        let k = Int((t - hammerImpact) / hammerPeriod)
        let age = t - (hammerImpact + Double(k) * hammerPeriod)
        guard age < 0.26 else { return }
        var rng = LCG(k)
        for i in 0..<6 {
            let ang = -Double.pi * (0.15 + 0.7 * rng.next())
            let v = 90 + 80 * rng.next()
            let x = 133 + cos(ang) * v * age
            let y = 52 + sin(ang) * v * age + 260 * age * age
            c.setFillColor(i % 2 == 0 ? C.gold : C.paper)
            let sz: CGFloat = age < 0.15 ? 4 : 3
            c.fill(CGRect(x: (x / 2).rounded() * 2, y: (y / 2).rounded() * 2, width: sz, height: sz))
        }
    }

    // MARK: Celebration (sprite frames measured from the reference clip)


    /// Confetti burst sprite, transcribed from the reference's 8 frames. Each frame is a fixed
    /// scatter of 12 px squares (pairs make the bars and diagonals) in a 235 px cell: a tight
    /// cluster that spreads, drifts down and thins out to one dot. The whole cell moves through
    /// the air with the article's particleYOffsets. 0 = orange, 1 = pink, 2 = blue.
    private static let burstY: [CGFloat] = [-65, -72, -76, -70, -58, -42, -22, 0]
    private static let burstFrames: [[(CGFloat, CGFloat, Int)]] = [
        [(43, 39, 0), (55, 39, 0), (103, 44, 1), (91, 56, 1), (18, 72, 2), (18, 84, 2),
         (56, 72, 1), (56, 84, 1), (103, 86, 0), (91, 98, 0), (30, 109, 2), (42, 121, 2),
         (113, 119, 2), (101, 131, 2)],
        [(67, 20, 0), (79, 20, 0), (135, 20, 1), (147, 20, 1), (67, 46, 1), (79, 58, 1),
         (19, 51, 2), (31, 63, 2), (114, 85, 0), (126, 85, 0), (54, 109, 2), (66, 109, 2),
         (149, 121, 2), (161, 133, 2)],
        [(81, 21, 0), (69, 33, 0), (149, 32, 1), (161, 44, 1), (69, 65, 1), (81, 65, 1),
         (12, 78, 2), (24, 78, 2), (116, 86, 0), (128, 98, 0), (55, 109, 2), (43, 121, 2),
         (163, 127, 2), (163, 139, 2)],
        [(73, 26, 0), (73, 38, 0), (204, 34, 1), (204, 46, 1), (67, 66, 1), (55, 78, 1),
         (17, 92, 2), (140, 92, 0), (152, 92, 0), (37, 119, 2), (37, 131, 2),
         (198, 136, 2), (186, 148, 2)],
        [(70, 56, 0), (82, 68, 0), (204, 88, 1), (70, 109, 1), (17, 120, 2), (157, 127, 0),
         (32, 154, 2), (198, 172, 2), (186, 184, 2)],
        [(59, 99, 0), (189, 127, 1), (17, 193, 2), (177, 222, 2)],
        [(17, 149, 0), (147, 176, 1)],
        [(17, 203, 1)],
    ]
    private static let confettiColors: [CGColor] = [rgb(0xD97757), rgb(0xC46686), rgb(0x6A9BCC)]


    /// Pixel "?" in the mascot's orange, synced to the shrug: it pops up and tips over as the
    /// hands go up, wobbles while the shrug is held, and lands with a little bounce.
    private static let questionGlyph = [
        ".###.",
        "#...#",
        "....#",
        "..##.",
        "..#..",
        ".....",
        "..#..",
    ]
    private static func drawBubble(_ c: CGContext, _ t: Double) {
        let u = fmod(t, 1.6)
        var hop = 0.0, tilt = 0.0
        if u < 0.16 { hop = sin(u / 0.16 * .pi / 2) }                                  // pop up
        else if u < 0.55 { hop = 1; tilt = 12 * sin((u - 0.16) / 0.39 * 2 * .pi) }    // wobble
        else if u < 0.7 { hop = 1 - power3In(seg(u, 0.55, 0.7)) * 1.25 }               // drop
        else if u < 0.86 { hop = lerp(-0.25, 0, power2Out(seg(u, 0.7, 0.86))) }       // bounce
        let px: CGFloat = 4
        let w = px * 5, h = px * 7
        let origin = CGPoint(x: 114, y: -12 - CGFloat(hop) * 5)
        c.saveGState()
        c.translateBy(x: origin.x + w / 2, y: origin.y + h)          // tip from the bottom dot
        c.rotate(by: rad(CGFloat(tilt)))
        c.translateBy(x: -w / 2, y: -h)
        c.setFillColor(C.clay)
        var rects: [CGRect] = []
        for (r, row) in questionGlyph.enumerated() {
            for (col, ch) in row.enumerated() where ch == "#" {
                rects.append(CGRect(x: CGFloat(col) * px, y: CGFloat(r) * px, width: px, height: px))
            }
        }
        c.beginPath(); c.addRects(rects); c.fillPath()
        c.restoreGState()
    }


    // MARK: Props and effects for the extra moods

    /// Magnifying glass, in right-arm space (hand end around x 107...118, y 22...44).
    private static func drawMagnifier(_ c: CGContext) {
        c.setFillColor(C.wood)
        c.fill(CGRect(x: 111, y: 14, width: 6, height: 26))
        // Round lens drawn as pixel rows (2.5-unit steps) so it stays crisp like the rest of the art.
        let cx: CGFloat = 114.5, cy: CGFloat = 5.5, r: CGFloat = 13.5, inner: CGFloat = 9, step: CGFloat = 2.5
        var y = cy - r
        while y < cy + r {
            let dy = abs(y + step / 2 - cy)
            let outW = (r * r - dy * dy).squareRoot().rounded(), inW = dy < inner ? (inner * inner - dy * dy).squareRoot().rounded() : 0
            c.setFillColor(C.steel)                                   // the rim: only the parts outside the glass
            c.fill(CGRect(x: cx - outW, y: y, width: outW - inW, height: step))
            c.fill(CGRect(x: cx + inW, y: y, width: outW - inW, height: step))
            if inW > 0 { c.setFillColor(C.lens); c.fill(CGRect(x: cx - inW, y: y, width: 2 * inW, height: step)) }
            y += step
        }
        c.setFillColor(C.clay)   // arm drawn over the handle so it stays joined to the body
        c.fill(CGRect(x: G.rArm.minX, y: G.rArm.minY, width: G.rArm.width + 11, height: G.rArm.height))
    }

    /// A page of text lines the glass is reading; the line being read lights up.
    private static func drawPage(_ c: CGContext, _ t: Double) {
        c.setFillColor(C.flagDark)
        c.fill(CGRect(x: 138, y: 8, width: 46, height: 78))
        let widths: [CGFloat] = [34, 28, 34, 22, 34, 30, 18]
        let active = Int(t / 0.45) % widths.count
        for (i, w) in widths.enumerated() {
            c.setFillColor(i == active ? C.paper : C.grey)
            c.fill(CGRect(x: 144, y: 16 + CGFloat(i) * 10, width: w, height: 4))
        }
    }

    /// Thought bubble with three dots that light up one after another.
    private static func drawThought(_ c: CGContext, _ t: Double) {
        let bob = CGFloat(1.5 * sin(t * 2 * .pi / 2))
        c.setFillColor(C.flagDark)
        c.fill(CGRect(x: 103, y: -3 + bob, width: 5, height: 5))
        c.fill(CGRect(x: 110, y: -10 + bob, width: 8, height: 8))
        c.fill(CGRect(x: 120, y: -21 + bob, width: 52, height: 22))
        let lit = Int(t * 2.4) % 4          // 0...3 dots on
        for i in 0..<3 {
            c.setFillColor(i < lit ? C.paper : C.grey)
            c.fill(CGRect(x: 127 + CGFloat(i) * 14, y: -13 + bob, width: 7, height: 7))
        }
    }

    /// Little clones hopping on the spot, one per running subagent.

    /// Paper squares flying into the body and shrinking: the conversation being squeezed down.
    private static func drawPapers(_ c: CGContext, _ t: Double) {
        for j in 0..<4 {
            let ph = fmod(t / 1.1 + Double(j) / 4, 1)
            let size = CGFloat(16 - 11 * ph)
            let x = 150 - CGFloat(42 * ph) - size / 2
            let y = 28 + CGFloat(j % 2 == 0 ? 10 : -14) + CGFloat(8 * ph) - size / 2
            c.setFillColor(C.paper.copy(alpha: CGFloat(1 - 0.4 * ph)) ?? C.paper)
            c.fill(CGRect(x: x, y: y, width: size, height: size))
        }
    }

    private static let zGlyph = ["#####", "...#.", "..#..", ".#...", "#####"]
    private static func drawZzz(_ c: CGContext, _ t: Double) {
        for k in 0..<3 {
            let ph = fmod(t / 3.6 + Double(k) / 3, 1)
            let px = CGFloat(2.4 + 2.0 * ph)
            let x = 104 + CGFloat(20 * ph) + CGFloat(k) * 2
            let y = 8 - CGFloat(28 * ph)
            c.setFillColor(C.paper.copy(alpha: CGFloat(sin(ph * .pi))) ?? C.paper)
            var rects: [CGRect] = []
            for (r, row) in zGlyph.enumerated() {
                for (col, ch) in row.enumerated() where ch == "#" {
                    rects.append(CGRect(x: x + CGFloat(col) * px, y: y + CGFloat(r) * px, width: px, height: px))
                }
            }
            c.beginPath(); c.addRects(rects); c.fillPath()
        }
    }

}
