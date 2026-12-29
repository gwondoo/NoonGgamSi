#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/smoke
sed -e '/^app.run()/d' -e 's/let prefs = UserDefaults.standard/let prefs = UserDefaults(suiteName:"NoonGgamSiSmoke")!/' Sources/main.swift > .build/smoke/main.swift
cat >> .build/smoke/main.swift <<'SWIFT'
DispatchQueue.main.asyncAfter(deadline:.now()+1) {
    delegate.menuNeedsUpdate(delegate.menu)
    precondition(delegate.menu.numberOfItems > 8)
    for (ratio,value) in [(1.0,1.0),(0.75,0.82),(0.5,0.66),(0.25,0.36),(0.05,0.14),(0.0,0.08)] {
        precondition(abs(MenuEyes.openness(ratio)-value) < 0.00001)
    }
    let frames = (0...80).map { MenuEyes.restOpenness(secondsLeft:20 - Double($0)/4, reduceMotion:false) }
    precondition(frames.prefix(69).allSatisfy { $0 == 0 })
    precondition(frames[74] == 0.5 && frames.last == 1)
    precondition(zip(frames,frames.dropFirst()).allSatisfy { $0 <= $1 })
    precondition(MenuEyes.restOpenness(secondsLeft:0.1,reduceMotion:true) == 0)
    for size in [16,18,22,16] {
        let selection = NSMenuItem()
        selection.representedObject = "menuSize:\(size)"
        delegate.action(selection)
        precondition(delegate.bar.button?.image?.size.width == CGFloat(size))
    }
    delegate.prefs.set(false,forKey:"idle")
    delegate.prefs.set(true,forKey:"iconOnly")
    delegate.clock.start(delegate.now)
    delegate.update()
    precondition(delegate.timer!.fireDate.timeIntervalSinceNow > 1)
    precondition(delegate.bar.button?.title == "")
    // A hidden clock must still wake for every eye frame and the warning.
    for work in [60,600,1200,3600] {
        delegate.clock.work = work
        for left in [11,30,work/2,work,work+300] {
            delegate.clock.start(delegate.now - Double(work-left))
            delegate.update()
            let next = (1...left).first { offset in
                let o = MenuEyes.openness(Double(left-offset)/Double(work))
                return Int((o*24).rounded()) != delegate.eyeFrame || left-offset == 10
            }!
            let delay = delegate.timer!.fireDate.timeIntervalSinceNow
            precondition(delay > 0 && delay <= Double(next)+0.1)
        }
    }
    delegate.clock.work = 1200
    delegate.clock.start(delegate.now)
    delegate.update()
    delegate.menuNeedsUpdate(delegate.menu)
    delegate.menuWillOpen(delegate.menu)
    precondition(delegate.timer!.timeInterval == 1 && delegate.menu.items.first?.title == delegate.status)
    delegate.menuDidClose(delegate.menu)
    delegate.clock.start(delegate.now,.paused)
    delegate.update()
    precondition(delegate.eyeFrame == -1 && delegate.timer!.fireDate.timeIntervalSinceNow > 3590)
    let pausedImage = delegate.bar.button?.image
    precondition(pausedImage != nil && pausedImage?.isTemplate == false)
    delegate.clock.start(delegate.now)
    delegate.update()
    delegate.clock.start(delegate.now,.paused)
    delegate.update()
    precondition(delegate.bar.button?.image === pausedImage)
    delegate.prefs.set(false,forKey:"iconOnly")
    delegate.update()
    precondition(delegate.timer?.timeInterval == 1 && delegate.bar.button?.title == delegate.timeLabel)
    delegate.clock.start(delegate.now)
    delegate.update()
    print("Icon-only scheduling, menu countdown and paused character passed")
    delegate.clock.rest = 2
    delegate.clock.start(delegate.now,.rest)
    delegate.update()
    precondition(delegate.covers.count == NSScreen.screens.count && !delegate.covers.isEmpty)
    precondition(delegate.timer?.timeInterval == 0.25)
    let deadline = delegate.clock.end
    let previous = delegate.covers
    for _ in 0..<3 {
        NotificationCenter.default.post(name:NSApplication.didChangeScreenParametersNotification,object:nil)
    }
    delegate.ws.notificationCenter.post(name:NSWorkspace.activeSpaceDidChangeNotification,object:nil)
    DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
        precondition(delegate.layoutRefresh == nil && delegate.clock.end == deadline)
        precondition(previous.allSatisfy { !$0.isVisible })
        precondition(delegate.covers.count == NSScreen.screens.count)
        print("Layout notifications preserved the deadline")
    }
    print("Displays:",delegate.covers.count)
}
DispatchQueue.main.asyncAfter(deadline:.now()+1.6) {
    if let path = ProcessInfo.processInfo.environment["PREVIEW"] {
        let root = delegate.covers[0].contentView!
        let rect = NSRect(x:root.bounds.midX-310,y:root.bounds.midY-228,width:620,height:456)
        let image = root.bitmapImageRepForCachingDisplay(in:rect)!
        root.cacheDisplay(in:rect,to:image)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:image)
        NSColor.black.setFill()
        NSRect(x:0,y:0,width:image.pixelsWide,height:image.pixelsHigh).fill(using:.destinationOver)
        NSGraphicsContext.restoreGraphicsState()
        try! image.representation(using:.png,properties:[:])!.write(to: URL(fileURLWithPath:path))
    }
    let reduced = delegate.ws.accessibilityDisplayShouldReduceMotion
    precondition(reduced ? delegate.eyeFrame == 0 : (1...23).contains(delegate.eyeFrame))
    precondition(delegate.coverImage != nil && delegate.covers.allSatisfy { $0.face.image === delegate.coverImage })
    print("Visible and key:",delegate.covers.map { ($0.isVisible,$0.isKeyWindow) })
    if !delegate.covers.allSatisfy({ $0.isVisible }) || delegate.covers.first?.isKeyWindow != true { exit(2) }
}
DispatchQueue.main.asyncAfter(deadline:.now()+4.9) {
    precondition(delegate.covers.isEmpty && delegate.clock.completed == 1)
    precondition(delegate.eyeTimer == nil && delegate.eyeFrame == 24)
    print("Menu sizes, gradual reopening and work transition passed")
    let center = NotificationCenter()
    let sleep = Notification.Name("testSleep")
    let wake = Notification.Name("testWake")
    delegate.observe(center,sleep,wake,"test")
    let lock = Notification.Name("testLock")
    let unlock = Notification.Name("testUnlock")
    delegate.observe(center,lock,unlock,"lock")
    delegate.clock.start(delegate.now,.rest)
    delegate.update()
    delegate.scheduleLayoutRefresh()
    center.post(name:lock,object:nil)
    center.post(name:sleep,object:nil)
    precondition(delegate.timer == nil && delegate.layoutRefresh == nil && delegate.eyeTimer == nil)
    center.post(name:unlock,object:nil)
    precondition(delegate.blockers == ["test"] && delegate.timer == nil)
    NotificationCenter.default.post(name:NSApplication.didChangeScreenParametersNotification,object:nil)
    delegate.update()
    precondition(delegate.covers.isEmpty)
    center.post(name:wake,object:nil)
    precondition(delegate.clock.phase == .work && delegate.blockers.isEmpty)
    precondition(delegate.timer?.timeInterval == 1 && delegate.covers.isEmpty)
    let resumed = delegate.clock.end
    center.post(name:wake,object:nil)
    precondition(delegate.clock.end == resumed)
    delegate.clock.start(delegate.now,.paused)
    let pauseEnd = delegate.clock.end
    center.post(name:lock,object:nil)
    center.post(name:unlock,object:nil)
    precondition(delegate.clock.phase == .paused && delegate.clock.end == pauseEnd)
    let item = NSMenuItem()
    item.representedObject = "reset"
    delegate.action(item)
    precondition(delegate.clock.work == 1200 && delegate.clock.idleLimit == 300)
    print("Wake and settings checks passed")
    delegate.prefs.set(false,forKey:"idle")
    delegate.clock.start(delegate.now,.rest)
    delegate.update()
    print("Testing local key events")
    func escape(_ type:NSEvent.EventType,_ flags:NSEvent.ModifierFlags,_ time:Double) {
        let panel = delegate.covers[0]
        let event = NSEvent.keyEvent(with:type,location:.zero,modifierFlags:flags,
            timestamp:time,windowNumber:panel.windowNumber,context:nil,
            characters:"\u{1b}",charactersIgnoringModifiers:"\u{1b}",isARepeat:false,keyCode:53)!
        app.sendEvent(event)
    }
    escape(.keyDown,[],delegate.now-2.01)
    escape(.keyUp,[],delegate.now)
    precondition(delegate.covers.isEmpty && delegate.clock.phase == .work)
    for flags:NSEvent.ModifierFlags in [.option,[.option,.capsLock],[.option,.function]] {
        delegate.clock.start(delegate.now,.rest)
        delegate.update()
        escape(.keyDown,flags,delegate.now)
        precondition(delegate.covers.isEmpty && delegate.clock.left(delegate.now) == 300)
    }
    delegate.clock.start(delegate.now,.rest)
    delegate.update()
    delegate.covers[0].snooze.performClick(nil)
    precondition(delegate.covers.isEmpty && delegate.clock.left(delegate.now) == 300)
    print("Esc, Option-Esc and snooze button passed")
    delegate.prefs.set(false,forKey:"iconOnly")
    delegate.prefs.set(true,forKey:"alert")
    delegate.clock.work = 60
    delegate.clock.start(delegate.now)
    delegate.update()
    delegate.bar.isVisible = false
    DispatchQueue.main.asyncAfter(deadline:.now()+0.25) {
        let fire = delegate.timer!.fireDate.timeIntervalSinceNow
        precondition(fire > 48 && fire <= 50)
        delegate.clock.start(delegate.now - 30.4)
        delegate.bar.isVisible = true
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25) {
            precondition(delegate.bar.button?.title == " 00:30")
            precondition(delegate.eyeFrame == Int((MenuEyes.openness(29.35/60)*24).rounded()))
            precondition(delegate.timer?.timeInterval == 1)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.65) {
                precondition(delegate.bar.button?.title == " 00:29")
                print("Hidden warning deadline and restored second boundary passed")
                app.terminate(nil)
            }
        }
    }
}
app.run()
SWIFT
source scripts/sparkle.sh
swiftc -F "$sparkle" -framework Sparkle -Xlinker -rpath -Xlinker "$sparkle" -import-objc-header Sources/Idle.h Sources/Clock.swift Sources/EyeArtwork.swift Sources/MenuEyes.swift .build/smoke/main.swift -o .build/smoke/check
.build/smoke/check &
pid=$!
sleep 0.8
ps -p "$pid" -o rss,%cpu
sleep 1
ps -p "$pid" -o rss,%cpu
wait "$pid"
