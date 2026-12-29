import Foundation

struct BreakClock {
    enum Phase { case work, rest, paused, away }
    var work = 1200
    var rest = 20
    var idleLimit = 300
    var strict = false
    private(set) var phase = Phase.work
    private(set) var end: Double = 0
    private(set) var held: Double?
    private(set) var completed = 0

    private static let pairs = (0..<100).map { $0 < 10 ? "0" + String($0) : String($0) }

    static func label(_ seconds: Int) -> String {
        let minutes = seconds / 60
        let prefix = minutes < pairs.count ? pairs[minutes] : String(minutes)
        return " " + prefix + ":" + pairs[seconds % 60]
    }

    func left(_ now: Double) -> Int { max(0, Int(ceil(end - now))) }
    mutating func start(_ now: Double, _ next: Phase = .work) {
        held = nil
        phase = next
        end = now + Double(next == .rest ? rest : next == .paused ? 3600 : work)
    }
    mutating func snooze(_ now: Double) {
        guard phase == .rest else { return }
        start(now)
        end = now + 300
    }
    mutating func delay() { if phase == .work { end += 300 } }
    mutating func escape(_ now: Double, down: Bool) {
        guard phase == .rest else { return }
        if down {
            held = held ?? now
        } else {
            // A key release can land between timer ticks.
            if held != nil && now < end { tick(now) }
            held = nil
        }
    }
    mutating func tick(_ now: Double, idle: Double = 0) {
        if phase == .rest {
            if now >= end {
                completed += 1
                start(now)
            } else if let held, now - held >= (strict ? 5 : 2) {
                start(now)
            }
        } else if phase == .paused {
            if now >= end { start(now) }
        } else if idle >= Double(idleLimit) {
            if phase != .away { start(now, .away) }
        } else if phase == .away {
            start(now)
        } else if now >= end {
            start(now, .rest)
        }
    }
}
