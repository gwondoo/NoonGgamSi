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

    static func image(_ value: Double, size: CGFloat) -> NSImage {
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
                let y: CGFloat = 43.5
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
            return true
        }
        image.isTemplate = false
        image.accessibilityDescription = "NoonGgamSwi"
        return image
    }
}

extension App {
    func updateEyes() {
        let phase = clock.phase
        let left = max(0, clock.end - now)
        let reduced = ws.accessibilityDisplayShouldReduceMotion
        let target: Double
        switch phase {
        case .work: target = MenuEyes.openness(left / Double(clock.work))
        case .rest: target = MenuEyes.restOpenness(secondsLeft:left, reduceMotion:reduced)
        default: target = 0
        }
        if phase != lastPhase || reduced {
            lastPhase = phase
            eyeTimer?.invalidate()
            eyeTimer = nil
            if !reduced && phase == .rest && left > 3 {
                animateEyes([(0.35,0)])
            }
        }
        if eyeTimer == nil { drawEyes(target) }
        else if let image = coverImage {
            for cover in covers where cover.face.image == nil { cover.face.image = image }
        }
    }

    private func drawEyes(_ value: Double) {
        let frame = clock.phase == .paused ? -1 : Int((value * 24).rounded())
        if frame != eyeFrame {
            eyeFrame = frame
            bar.button?.image = frame < 0
                ? NSImage(systemSymbolName:"pause.circle",accessibilityDescription:tr("일시정지","Paused"))
                : MenuEyes.image(value,size:menuSize)
            coverImage = nil
        }
        if !covers.isEmpty {
            if coverImage == nil { coverImage = MenuEyes.image(value,size:128) }
            for cover in covers where cover.face.image !== coverImage { cover.face.image = coverImage }
        }
    }

    private func animateEyes(_ steps: [(Double,Double)]) {
        let start = now
        let initial = Double(max(0,eyeFrame)) / 24
        drawEyes(initial)
        let timer = Timer(timeInterval:1/30.0,repeats:true) { [weak self] timer in
            guard let self else { timer.invalidate(); return }
            var elapsed = self.now - start
            var from = initial
            for (duration,to) in steps {
                if elapsed < duration {
                    self.drawEyes(from + (to-from) * (1-pow(1-elapsed/duration,3)))
                    return
                }
                elapsed -= duration
                from = to
            }
            timer.invalidate()
            self.eyeTimer = nil
            self.drawEyes(from)
        }
        eyeTimer = timer
        RunLoop.main.add(timer,forMode:.common)
    }
}
