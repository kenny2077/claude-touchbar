// Animated GIFs of the stage for the README and the website, rendered offline with the real renderer.
// Usage:
//   tools/gif.sh out.gif story                       the director living through idle -> work -> done, camera on Claude
//   tools/gif.sh out.gif clips m1,m2,... [secs] [w]  each mood in turn, cropped to w pt around Claude
import Cocoa
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
let out = args[1], mode = args[2]
let fps = 25.0, scale: CGFloat = 4, H: CGFloat = 30

func frame(_ snap: Snapshot, width W: CGFloat, originX: CGFloat) -> CGImage {
    let ctx = CGContext(data: nil, width: Int(W * scale), height: Int(H * scale), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.setFillColor(.black); ctx.fill(CGRect(x: 0, y: 0, width: W * scale, height: H * scale))
    ctx.translateBy(x: 0, y: H * scale); ctx.scaleBy(x: scale, y: -scale)
    ctx.translateBy(x: -originX, y: 0)
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
    Renderer.draw(ctx, bounds: CGRect(x: 0, y: 0, width: 1004, height: H), snap: snap)
    return ctx.makeImage()!
}

var frames: [CGImage] = []
switch mode {
case "story":   // what a working session looks like from the Touch Bar
    // Pick a seed whose Claude is out in the open (not at an object) when the work starts at 9 s.
    let seed = (UInt64(1)...200).first { seed in
        let d = Director(seed: seed); d.clock(hour: 8); var t = 0.0, s = d.update(.idle, now: 0)
        while t < 9 { t += 1 / fps; s = d.update(.idle, now: t) }
        return s.world.inside == nil && World.fixedX.values.allSatisfy { abs($0 - s.x) > 60 } && abs(s.x - 500) < 300
    } ?? 7
    let d = Director(seed: seed); d.clock(hour: 8)   // a spring morning
    let timeline: [(Double, Activity)] = [(0, .idle), (9, .thinking), (13, .working(.read)), (16, .working(.edit)),
                                         (19, .working(.test)), (22, .done(turn: 60)), (27, .idle)]
    var t = 0.0, cam: CGFloat = -1
    while t < 30 {
        let a = timeline.last { $0.0 <= t }!.1
        let s = d.update(a, now: t)
        // a 320-pt camera that eases after Claude, so the README shows it big
        let want = min(max(0, s.x - 160), 1004 - 320)
        cam = cam < 0 ? want : cam + (want - cam) * 0.08
        if t >= 1 { frames.append(frame(s, width: 320, originX: cam)) }
        t += 1 / fps
    }
default:        // clips
    let moods = args[3].split(separator: ",").compactMap { Mood(rawValue: String($0)) }
    let secs = args.count > 4 ? Double(args[4])! : 3
    let W: CGFloat = args.count > 5 ? CGFloat(Double(args[5])!) : 160
    let x: CGFloat = 460
    var world = WorldState(); world.season = .spring
    for m in moods {
        let len = tapReactions.first { $0.mood == m }.map { $0.length + 0.35 } ?? secs
        var t = 0.0
        while t < len {
            frames.append(frame(Snapshot(mood: m, t: t, x: x, facing: 1, world: world), width: W, originX: x - W / 2))
            t += 1 / fps
        }
    }
}

let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.gif.identifier as CFString, frames.count, nil)!
CGImageDestinationSetProperties(dest, [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]] as CFDictionary)
let props = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / fps]] as CFDictionary
for f in frames { CGImageDestinationAddImage(dest, f, props) }
precondition(CGImageDestinationFinalize(dest), "could not write \(out)")
print("wrote \(out) frames=\(frames.count)")
