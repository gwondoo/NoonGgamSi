import Foundation

var clock = BreakClock()
let start = ProcessInfo.processInfo.systemUptime
clock.start(start)
let expected: [BreakClock.Phase] = [.rest,.work,.rest,.work]
var transitions = 0
while transitions < expected.count {
    let previous = clock.phase
    let deadline = clock.end
    Thread.sleep(forTimeInterval: previous == .rest ? 0.25 : 1)
    let now = ProcessInfo.processInfo.systemUptime
    clock.tick(now)
    if previous != clock.phase {
        print(now - start, clock.phase, "lag", now - deadline)
        fflush(stdout)
        precondition(clock.phase == expected[transitions] && now >= deadline)
        transitions += 1
    }
}
precondition(clock.completed == 2)
print("Two real-time cycles passed")
