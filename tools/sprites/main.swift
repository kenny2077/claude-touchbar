// Sprite sheets of the stage for the website, rendered offline with the real renderer.
// Usage: tools/sprites.sh <out-dir>
// Writes (as PNG; tools/sprites.sh converts them to WebP):
//   world.png          the scenery alone, a 4 s loop stacked vertically
//   <mood>.png         Claude alone on a transparent ground, frames in a grid (4x)
//   hi/<mood>.png      the same at 8x for the large "tap it" strip (idle and tap reactions)
//   act-<prop>.png     Claude doing its act at an object, scenery included, cropped around the object
//   sprites.json       frame counts, crops and stand positions
import Cocoa
import ImageIO
import UniformTypeIdentifiers

let outDir = CommandLine.arguments[1]
let H: CGFloat = 30, fps = 20.0, cols = 10, winW: CGFloat = 120

func png(_ img: CGImage, _ name: String) {
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(name)
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let d = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(d, img, nil); precondition(CGImageDestinationFinalize(d))
}
func context(_ w: Int, _ h: Int) -> CGContext {
    CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}
/// Renders `n` frames of a `w`-pt window starting at stage x `originX` into a grid sheet.
func sheet(_ n: Int, scale: CGFloat, w: CGFloat, originX: CGFloat, opaque: Bool, scenery: Bool, mascot: Bool = true,
           _ snap: (Int) -> Snapshot) -> CGImage {
    let fw = Int(w * scale), fh = Int(H * scale), rows = (n + cols - 1) / cols
    let ctx = context(fw * min(n, cols), fh * rows)
    for i in 0..<n {
        let (r, c) = (i / cols, i % cols)
        ctx.saveGState()
        ctx.translateBy(x: CGFloat(c * fw), y: CGFloat(ctx.height - r * fh))
        ctx.scaleBy(x: scale, y: -scale)
        ctx.clip(to: CGRect(x: 0, y: 0, width: w, height: H))
        if opaque { ctx.setFillColor(.black); ctx.fill(CGRect(x: 0, y: 0, width: w, height: H)) }
        ctx.translateBy(x: -originX, y: 0)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        Renderer.draw(ctx, bounds: CGRect(x: 0, y: 0, width: 1004, height: H), snap: snap(i), scenery: scenery, mascot: mascot)
        ctx.restoreGState()
    }
    return ctx.makeImage()!
}
var json: [String] = []

// World: 4 s of scenery at 5 fps, one column.
let worldFrames = 20
do {
    let s: CGFloat = 4, ctx = context(Int(1004 * s), Int(H * s) * worldFrames)
    for i in 0..<worldFrames {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: CGFloat(ctx.height) - CGFloat(i) * H * s)
        ctx.scaleBy(x: s, y: -s)
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        Renderer.draw(ctx, bounds: CGRect(x: 0, y: 0, width: 1004, height: H),
                      snap: Snapshot(mood: .idle, t: Double(i) / 5, x: 500, facing: 1, world: WorldState()), mascot: false)
        ctx.restoreGState()
    }
    png(ctx.makeImage()!, "world.png")
    // Every world, one frame each, for the website's gallery (Claude idle, the cat asleep, the bird on the tree).
    for th in WorldTheme.allCases {
        let s2: CGFloat = 2, wc = context(Int(1004 * s2), Int(H * s2))
        wc.translateBy(x: 0, y: CGFloat(wc.height)); wc.scaleBy(x: s2, y: -s2)
        wc.setFillColor(.black); wc.fill(CGRect(x: 0, y: 0, width: 1004, height: H))
        NSGraphicsContext.current = NSGraphicsContext(cgContext: wc, flipped: true)
        World.layout = th
        var w = WorldState(); w.theme = th; w.cat = World.hasPet ? Cat(x: World.catX, phase: .sleep) : nil; w.bird = th == .cyber ? nil : Bird(phase: .perched, k: 2); if th == .village { w.season = .spring }
        Renderer.draw(wc, bounds: CGRect(x: 0, y: 0, width: 1004, height: H), snap: Snapshot(mood: .idle, t: 1.3, x: 540, facing: 1, world: w))
        png(wc.makeImage()!, "worlds/\(th.rawValue).png")
    }
    World.layout = .riverside   // the rest of the sheets are of the riverside
}

// Claude alone: each mood for its loop (a tap reaction for its full length), centred in a 120-pt window.
let loops: [(Mood, Double)] = [(.idle, 5), (.roaming, 1.2), (.searching, 3.15), (.typing, 3), (.testing, 3), (.shipping, 4),
    (.thinking, 4), (.pacing, 5.2), (.stargazing, 6), (.waiting, 3), (.done, 4)] + tapReactions.map { ($0.mood, $0.length) }
let hiMoods: Set<Mood> = Set([.idle] + tapReactions.map(\.mood))
var moodMeta: [String] = []
for (m, len) in loops {
    let n = Int((len * fps).rounded())
    let snap = { (i: Int) in Snapshot(mood: m, t: Double(i) / fps, x: 500, facing: 1, world: WorldState()) }
    png(sheet(n, scale: 4, w: winW, originX: 500 - winW / 2, opaque: false, scenery: false, snap), "\(m.rawValue).png")
    if hiMoods.contains(m) { png(sheet(n, scale: 8, w: winW, originX: 500 - winW / 2, opaque: false, scenery: false, snap), "hi/\(m.rawValue).png") }
    // pacing carries Claude away from its spot inside the frame; the site needs that offset to avoid a snap back
    let dx = m == .pacing ? ",\"dx\":[" + (0..<n).map { String(format: "%.2f", paceOffset(Double($0) / fps) * 30 / 110) }.joined(separator: ",") + "]" : ""
    moodMeta.append("\"\(m.rawValue)\":{\"frames\":\(n),\"once\":\(tapReactions.contains { $0.mood == m })\(dx)}")
}

// Acts at the objects, scripted from the same world state the app uses (hop in, inside, peek, hop out).
struct Act { let prop: String; let stand: CGFloat; let facing: CGFloat; let len: Double; let cx: CGFloat; let w: CGFloat
             let at: (Double) -> Snapshot }
func hopped(_ m: Mood, _ prop: Prop, x: CGFloat, len: Double, peek: ClosedRange<Double>,
            extra: @escaping (inout WorldState, Double, Bool) -> Void = { _, _, _ in }) -> (Double) -> Snapshot {
    { t in
        var w = WorldState(), hop = Self_hop
        let inside = t >= hop && t <= len - hop
        if t < hop { w.hop = Hop(prop: prop, k: t / hop, entering: true) }
        else if !inside { w.hop = Hop(prop: prop, k: (t - (len - hop)) / hop, entering: false) }
        else { w.inside = prop; w.peek = peek.contains(t) }
        extra(&w, t, inside)
        _ = hop
        return Snapshot(mood: m, t: t, x: x, facing: 1, world: w)
    }
}
let Self_hop = 0.35
let X = World.fixedX
let acts: [Act] = [
    Act(prop: "hedge", stand: X[.hedge]!, facing: 1, len: 5, cx: 48, w: 96,
        at: hopped(.hiding, .hedge, x: X[.hedge]!, len: 5, peek: 0...0)),
    Act(prop: "ball", stand: 124, facing: 1, len: 1.6, cx: 150, w: 120,
        at: { t in
            var w = WorldState()
            let u = min(1, max(0, (t - 0.18) / 1.2))
            w.ballX = 140 + 32 * CGFloat(sin(.pi * u)); w.ballSpin = u > 0 && u < 1 ? 9 : 0
            return Snapshot(mood: .kicking, t: t, x: 124, facing: 1, world: w)
        }),
    Act(prop: "tree", stand: X[.tree]!, facing: 1, len: 4.2, cx: X[.tree]!, w: 96,
        at: hopped(.climbing, .tree, x: X[.tree]!, len: 4.2, peek: 1.2...3.2)),
    Act(prop: "cottage", stand: World.doorX, facing: 1, len: 4.4, cx: X[.cottage]!, w: 112,
        at: hopped(.visiting, .cottage, x: World.doorX, len: 4.4, peek: 1.4...3.4) { w, t, inside in
            w.doorOpen = t < 0.55 || t > 3.85; w.lit = inside }),
    Act(prop: "river", stand: World.fishX, facing: 1, len: 6.4, cx: X[.river]!, w: 152,
        at: { t in Snapshot(mood: .fishing, t: t, x: World.fishX, facing: 1, world: WorldState()) }),
    Act(prop: "tent", stand: X[.tent]!, facing: 1, len: 4.4, cx: X[.tent]!, w: 96,
        at: hopped(.hiding, .tent, x: X[.tent]!, len: 4.4, peek: 1.2...3.4)),
    Act(prop: "campfire", stand: X[.campfire]! - 36, facing: 1, len: Director.roastFor, cx: X[.campfire]! - 16, w: 112,
        at: { t in var w = WorldState(); w.fireBright = true
              return Snapshot(mood: .roasting, t: t, x: X[.campfire]! - 36, facing: 1, world: w) }),
]
var actMeta: [String] = []
for a in acts {
    let n = Int((a.len * fps).rounded())
    png(sheet(n, scale: 4, w: a.w, originX: a.cx - a.w / 2, opaque: true, scenery: true) { a.at(Double($0) / fps) }, "act-\(a.prop).png")
    actMeta.append("\"\(a.prop)\":{\"frames\":\(n),\"stand\":\(a.stand),\"facing\":\(a.facing),\"x\":\(a.cx - a.w / 2),\"w\":\(a.w)}")
}

json.append("\"ext\":\"webp\",\"scale\":4,\"hiScale\":8,\"fps\":\(Int(fps)),\"cols\":\(cols),\"frameW\":\(Int(winW)),\"frameH\":\(Int(H))")
json.append("\"worldFrames\":\(worldFrames),\"worldFps\":5")
json.append("\"moods\":{\(moodMeta.joined(separator: ","))}")
json.append("\"acts\":{\(actMeta.joined(separator: ","))}")
json.append("\"props\":{" + (Prop.allCases.filter { $0 != .ball && World.fixedX[$0] != nil }.map { "\"\($0)\":[\(World.fixedX[$0]!),\(World.width[$0]!)]" } + ["\"ball\":[140,30]"]).joined(separator: ",") + "}")
json.append("\"bridge\":[\(World.fixedX[.river]!),\(World.width[.river]! / 2 + 4),12,\(World.deck)]")
try! ("{" + json.joined(separator: ",") + "}").write(toFile: outDir + "/sprites.json", atomically: true, encoding: .utf8)
print("wrote \(loops.count) moods, \(acts.count) acts and the world to \(outDir)")
