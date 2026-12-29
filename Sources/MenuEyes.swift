import AppKit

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
            let size = menuSize
            if cachedSize != size {
                cachedSize = size
                eyeImages.removeAll()
            }
            if eyeImages[frame] == nil {
                let image = MenuEyes.image(value,size:size,paused:frame < 0)
                if frame < 0 { image.accessibilityDescription = tr("눈깜시 일시정지","NoonGgamSi paused") }
                eyeImages[frame] = image
            }
            bar.button?.image = eyeImages[frame]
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
