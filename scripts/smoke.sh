#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .build/smoke
sed '/^app.run()/d' Sources/main.swift > .build/smoke/main.swift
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
    print("Visible and key:",delegate.covers.map { ($0.isVisible,$0.isKeyWindow) })
    if !delegate.covers.allSatisfy({ $0.isVisible }) || delegate.covers.first?.isKeyWindow != true { exit(2) }
}
DispatchQueue.main.asyncAfter(deadline:.now()+3.6) {
    precondition(delegate.covers.isEmpty && delegate.clock.completed == 1)
    print("Automatic return passed")
    app.terminate(nil)
}
app.run()
SWIFT
swiftc -import-objc-header Sources/Idle.h Sources/Clock.swift .build/smoke/main.swift -o .build/smoke/check
.build/smoke/check &
pid=$!
sleep 0.8
ps -p "$pid" -o rss,%cpu
sleep 1
ps -p "$pid" -o rss,%cpu
wait "$pid"
