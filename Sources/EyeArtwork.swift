import AppKit

enum MenuEyes {
    private static let keys: [(Double, Double)] = [
        (0, 0.08), (0.05, 0.14), (0.25, 0.36), (0.5, 0.66), (0.75, 0.82), (1, 1)
    ]

    static func openness(_ remaining: Double) -> Double {
        let r = max(0, remaining)
        for ((a,b),(c,d)) in zip(keys, keys.dropFirst()) where r <= c {
            return b + (d-b) * (r-a) / (c-a)
        }
        return 1
    }

    static func restOpenness(secondsLeft: Double, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        let t = min(1, max(0, 1 - secondsLeft / 3))
        return t * t * (3 - 2 * t)
    }

    static func image(_ value: Double, size: CGFloat, paused: Bool = false) -> NSImage {
        let o = (value * 24).rounded() / 24
        let image = NSImage(size: NSSize(width:size, height:size), flipped:false) { _ in
            let t = NSAffineTransform()
            t.scale(by:size / 90)
            t.concat()
            let tile = NSBezierPath(roundedRect:NSMakeRect(0,0,90,90), xRadius:22, yRadius:22)
            let top = NSColor(srgbRed:5/255, green:120/255, blue:110/255, alpha:1)
            let bottom = NSColor(srgbRed:15/255, green:54/255, blue:64/255, alpha:1)
            NSGradient(starting:top, ending:bottom)!.draw(in:tile,angle:-90)
            NSColor(srgbRed:199/255, green:247/255, blue:227/255, alpha:1).setStroke()
            for x: CGFloat in [27,63] {
                let path = NSBezierPath()
                path.lineCapStyle = .round
                let y: CGFloat = paused ? 32 : 43.5
                if o > 0.35 {
                    let h = 6.48 * (o - 0.35) / 0.65
                    path.move(to:NSPoint(x:x,y:y-h))
                    path.line(to:NSPoint(x:x,y:y+h+0.01))
                    path.lineWidth = 10.8
                } else {
                    let k = pow(o / 0.35, 2)
                    let half = 8 - 7.99*k
                    path.move(to:NSPoint(x:x-half,y:y))
                    path.line(to:NSPoint(x:x+half,y:y))
                    path.lineWidth = 6 + 4.8*k
                }
                path.stroke()
            }
            if paused {
                NSColor(srgbRed:1, green:0.86, blue:0.52, alpha:1).setFill()
                for x: CGFloat in [32,49] {
                    NSBezierPath(roundedRect:NSMakeRect(x,52,9,21),xRadius:3,yRadius:3).fill()
                }
            }
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = "NoonGgamSi"
        return image
    }
}
