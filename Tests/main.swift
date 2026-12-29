import Foundation

var c = BreakClock()
c.start(0)
c.tick(1199.9)
precondition(c.left(1199.9) == 1)
c.tick(1200)
c.tick(1200)
precondition(c.phase == .rest && c.end == 1220)
c.escape(1201, down: true)
c.escape(1202, down: false)
c.tick(1204)
precondition(c.phase == .rest)
c.escape(1205, down: true)
c.tick(1207)
precondition(c.phase == .work && c.completed == 0)
c.delay()
precondition(c.end == 2707)
c.tick(2697, idle: 20)
precondition(c.left(2697) == 10 && c.phase == .work)
c.tick(2707, idle: 300)
precondition(c.phase == .away)
c.tick(2800)
precondition(c.end == 4000)
c.start(3000, .paused)
c.tick(6599)
precondition(c.phase == .paused)
c.tick(6600)
for i in 1...2 {
    c.tick(c.end)
    precondition(c.phase == .rest)
    c.tick(c.end)
    precondition(c.phase == .work && c.completed == i)
}
c.start(10000, .rest)
c.start(10001)
precondition(c.left(10001) == 1200 && c.held == nil)
c.strict = true
c.start(11000,.rest)
c.escape(11000,down:true)
c.tick(11004)
precondition(c.phase == .rest)
c.tick(11005)
precondition(c.phase == .work && c.completed == 2)
var continuous = BreakClock()
continuous.start(0)
for t in 0...691200 {
    continuous.tick(Double(t)/4, idle: Double(t % 120))
}
precondition(continuous.completed == 141)
continuous.idleLimit = 60
continuous.tick(172801,idle:60)
precondition(continuous.phase == .away)
print("Clock checks passed")
var snoozed = BreakClock()
snoozed.start(100,.rest)
snoozed.escape(101,down:true)
snoozed.snooze(102)
precondition(snoozed.left(102) == 300 && snoozed.held == nil)
snoozed.tick(402)
precondition(snoozed.phase == .rest && snoozed.completed == 0)

for strict in [false,true] {
    var keys = BreakClock()
    keys.strict = strict
    let threshold = strict ? 5.0 : 2.0
    keys.start(0,.rest)
    keys.escape(0.01,down:true)
    keys.escape(threshold,down:false)
    precondition(keys.phase == .rest && keys.held == nil)
    keys.escape(6.01,down:true)
    keys.tick(6 + threshold)
    keys.escape(6.02 + threshold,down:false)
    precondition(keys.phase == .work && keys.completed == 0)
}
print("Esc timing checks passed")

for seconds in 0...7200 {
    precondition(BreakClock.label(seconds) == String(format:" %02d:%02d",seconds/60,seconds%60))
}
print("Countdown formatting passed")
