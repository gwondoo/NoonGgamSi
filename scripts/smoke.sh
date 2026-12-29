#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/smoke
sed -e '/^app.run()/d' -e 's/let prefs = UserDefaults.standard/let prefs = UserDefaults(suiteName:"NoonGgamSwiSmoke")!/' Sources/main.swift > .build/smoke/main.swift
cat >> .build/smoke/main.swift <<'SWIFT'
DispatchQueue.main.asyncAfter(deadline:.now()+1) {
    delegate.menuNeedsUpdate(delegate.menu)
    precondition(delegate.menu.numberOfItems > 8)
    delegate.clock.rest = 2
    delegate.clock.start(delegate.now,.rest)
    delegate.update()
    precondition(delegate.covers.count == NSScreen.screens.count && !delegate.covers.isEmpty)
    print("Displays:",delegate.covers.count)
}
DispatchQueue.main.asyncAfter(deadline:.now()+1.6) {
    if let path = ProcessInfo.processInfo.environment["PREVIEW"] {
        let root = delegate.covers[0].contentView!
        let rect = NSRect(x:root.bounds.midX-310,y:root.bounds.midY-150,width:620,height:300)
        let image = root.bitmapImageRepForCachingDisplay(in:rect)!
        root.cacheDisplay(in:rect,to:image)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:image)
        NSColor.black.setFill()
        NSRect(x:0,y:0,width:image.pixelsWide,height:image.pixelsHigh).fill(using:.destinationOver)
        NSGraphicsContext.restoreGraphicsState()
        try! image.representation(using:.png,properties:[:])!.write(to: URL(fileURLWithPath:path))
    }
    print("Visible and key:",delegate.covers.map { ($0.isVisible,$0.isKeyWindow) })
    if !delegate.covers.allSatisfy({ $0.isVisible }) || delegate.covers.first?.isKeyWindow != true { exit(2) }
}
DispatchQueue.main.asyncAfter(deadline:.now()+3.6) {
    precondition(delegate.covers.isEmpty && delegate.clock.completed == 1)
    print("Automatic return passed")
    let center = NotificationCenter()
    let sleep = Notification.Name("testSleep")
    let wake = Notification.Name("testWake")
    delegate.observe(center,sleep,wake,"test")
    delegate.clock.start(delegate.now,.rest)
    center.post(name:sleep,object:nil)
    NotificationCenter.default.post(name:NSApplication.didChangeScreenParametersNotification,object:nil)
    delegate.update()
    precondition(delegate.covers.isEmpty)
    center.post(name:wake,object:nil)
    precondition(delegate.clock.phase == .work && delegate.blockers.isEmpty)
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
    app.terminate(nil)
}
app.run()
SWIFT
source scripts/sparkle.sh
swiftc -F "$sparkle" -framework Sparkle -Xlinker -rpath -Xlinker "$sparkle" -import-objc-header Sources/Idle.h Sources/Clock.swift .build/smoke/main.swift -o .build/smoke/check
.build/smoke/check &
pid=$!
sleep 0.8
ps -p "$pid" -o rss,%cpu
sleep 1
ps -p "$pid" -o rss,%cpu
wait "$pid"
