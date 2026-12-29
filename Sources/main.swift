import AppKit
import ServiceManagement
import Sparkle

func tr(_ ko: String, _ en: String) -> String {
    Locale.preferredLanguages.first?.hasPrefix("ko") == true ? ko : en
}

class Cover: NSPanel {
    override var canBecomeKey: Bool { true }
    let face = NSImageView()
    let snooze = NSButton()
    let count = NSTextField(labelWithString: "")
    override func keyDown(with event: NSEvent) {}
}

class App: NSObject, NSApplicationDelegate, NSMenuDelegate, SPUStandardUserDriverDelegate {
    var updates: SPUStandardUpdaterController?
    var pendingUpdate = false
    var supportsGentleScheduledUpdateReminders: Bool { true }

    func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem,
                                                             andInImmediateFocus immediateFocus: Bool) -> Bool {
        pendingUpdate = clock.phase == .rest || !blockers.isEmpty
        return !pendingUpdate
    }

    let bar = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let menu = NSMenu()
    let prefs = UserDefaults.standard
    let ws = NSWorkspace.shared
    var clock = BreakClock()
    var covers = [Cover]()
    var blockers = Set<String>()
    var layoutRefresh: DispatchWorkItem?
    var displayedSeconds: Int?
    var timer: Timer?
    private var repeatingDeadline: Double?
    var eyeTimer: Timer?
    var eyeFrame = -2
    var cachedSize: CGFloat = 0
    var eyeImages = [Int:NSImage]()
    private var eventMonitor: Any?
    private var menuOpen = false
    private var visibilityObservation: NSKeyValueObservation?
    private var itemHidden = false
    private var nextIdleCheck: Double = 0
    var lastPhase: BreakClock.Phase?
    var coverImage: NSImage?
    var menuSize: CGFloat {
        let size = prefs.integer(forKey:"menuSize")
        return [16,18,22].contains(size) ? CGFloat(size) : 16
    }
    var dayBoundary = Date.distantPast
    var timeLabel = ""
    let version = Bundle.main.object(forInfoDictionaryKey: "NGSVersion") as? String ?? "dev"
    let project = "https://github.com/gwondoo/NoonGgamSi"
    let prompts = [tr("잠시 먼 곳을 바라보세요.","Look into the distance."),
                   tr("잠깐 눈을 감아 보세요.","Close your eyes for a moment."),
                   tr("화면에서 잠시 눈을 떼세요.","Look away from the screen for a moment.")]
    var promptIndex = 0
    var now: Double { ProcessInfo.processInfo.systemUptime }
    var warning = NSPanel(contentRect: NSRect(x: 0,y: 0,width: 310,height: 56),
                          styleMask: [.borderless,.nonactivatingPanel], backing: .buffered, defer: false)

    func applicationDidFinishLaunching(_ notification: Notification) {
        prefs.register(defaults: ["work":1200,"rest":20,"alert":true,"idle":true,"idleLimit":300])
        clock.idleLimit = max(60,prefs.integer(forKey:"idleLimit"))
        clock.work = max(60,prefs.integer(forKey:"work"))
        clock.rest = max(5,prefs.integer(forKey:"rest"))
        clock.strict = prefs.bool(forKey:"strict")
        clock.start(now)
        if Bundle.main.object(forInfoDictionaryKey:"SUFeedURL") != nil {
            let controller = SPUStandardUpdaterController(startingUpdater:true, updaterDelegate:nil, userDriverDelegate:self)
            updates = controller
            if controller.updater.automaticallyChecksForUpdates {
                controller.updater.checkForUpdatesInBackground()
            }
        }
        bar.menu = menu
        // A single window's occlusion state cannot describe all menu bar replicas.
        itemHidden = !bar.isVisible
        visibilityObservation = bar.observe(\.isVisible, options: [.new]) { [weak self] _, _ in
            guard let self else { return }
            let hidden = !self.bar.isVisible
            guard hidden != self.itemHidden else { return }
            self.itemHidden = hidden
            if !hidden { self.eyeFrame = -2 }
            self.timer?.invalidate()
            self.update()
        }
        menu.delegate = self
        for (a,b,key) in [(NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,"sleep"),
                          (NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,"screen"),
                          (NSWorkspace.sessionDidResignActiveNotification, NSWorkspace.sessionDidBecomeActiveNotification,"session")] {
            observe(ws.notificationCenter,a,b,key)
        }
        observe(DistributedNotificationCenter.default(), Notification.Name("com.apple.screenIsLocked"),
                Notification.Name("com.apple.screenIsUnlocked"),"lock")
        NotificationCenter.default.addObserver(forName:NSApplication.didChangeScreenParametersNotification,
                                                object:nil,queue:.main) { _ in
            self.scheduleLayoutRefresh()
        }
        ws.notificationCenter.addObserver(forName:NSWorkspace.activeSpaceDidChangeNotification,
                                          object:nil,queue:.main) { _ in
            self.scheduleLayoutRefresh()
        }
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching:[.keyDown,.keyUp,.leftMouseDown,.rightMouseDown,.otherMouseDown]) { [weak self] e in
            guard let self, !self.covers.isEmpty else { return e }

            if e.type == .leftMouseDown, let panel = e.window as? Cover {
                let button = panel.snooze
                if button.bounds.contains(button.convert(e.locationInWindow,from:nil)) {
                    return e
                }
            }
            guard e.type == .keyDown || e.type == .keyUp, e.keyCode == 53 else { return nil }
            let modifiers = e.modifierFlags.intersection([.option,.shift,.control,.command])
            if e.type == .keyUp {
                self.clock.escape(e.timestamp,down:false)
                self.update()
            } else if !e.isARepeat {
                if modifiers == .option { self.snoozeBreak() }
                else if modifiers.isEmpty { self.clock.escape(e.timestamp,down:true) }
            }
            return nil
        }
        let text = NSTextField(labelWithString:tr("곧 화면이 어두워져요","Your screen will dim soon"))
        text.frame = NSRect(x:0,y:18,width:310,height:20)
        text.alignment = .center
        warning.contentView?.addSubview(text)
        warning.level = .floating
        warning.ignoresMouseEvents = true
        warning.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        update()
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
        eventMonitor = nil
        timer?.invalidate()
        eyeTimer?.invalidate()
    }

    func scheduleLayoutRefresh() {
        guard blockers.isEmpty, clock.phase == .rest else { return }
        layoutRefresh?.cancel()
        let task = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.layoutRefresh = nil
            guard self.blockers.isEmpty, self.clock.phase == .rest else { return }
            self.hide()
            self.update()
        }
        layoutRefresh = task
        DispatchQueue.main.asyncAfter(deadline:.now()+0.15,execute:task)
    }

    private func scheduleTicks() {
        // With no visible clock, sleep until the next observable change.
        if !menuOpen && (itemHidden || prefs.bool(forKey:"iconOnly")) && (clock.phase == .paused || clock.phase == .work) {
            let time = now
            var delay = clock.end - time
            if clock.phase == .work {
                if prefs.bool(forKey:"idle") { delay = min(delay,nextIdleCheck - time) }
                let left = clock.left(time)
                if left > 10 && prefs.bool(forKey:"alert") { delay = min(delay,clock.end - time - 10) }
                if !itemHidden {
                    // Frames are monotonic. Find the next whole-second change without polling.
                    var low = 1, high = max(1,left)
                    let frame = Int((MenuEyes.openness((clock.end-time)/Double(clock.work))*24).rounded())
                    while low < high {
                        let mid = (low + high) / 2
                        let value = MenuEyes.openness(Double(left-mid)/Double(clock.work))
                        if Int((value*24).rounded()) == frame { low = mid + 1 } else { high = mid }
                    }
                    delay = min(delay,clock.end - time - Double(left-low))
                }
            }
            timer?.invalidate()
            repeatingDeadline = nil
            let tick = Timer(timeInterval:max(0.05,delay),repeats:false) { [weak self] _ in
                self?.timer = nil
                self?.update()
            }
            tick.fireDate = Date(timeIntervalSinceNow:max(0.05,delay))
            timer = tick
            RunLoop.main.add(tick,forMode:.common)
            return
        }
        let interval = clock.phase == .rest ? 0.25 : 1.0
        if timer?.isValid == true, timer?.timeInterval == interval, repeatingDeadline == clock.end { return }
        repeatingDeadline = clock.end
        timer?.invalidate()
        let tick = Timer(timeInterval:interval,repeats:true) { [weak self] _ in
            self?.refreshTick()
        }
        // Resuming between seconds must not shift the countdown or the warning.
        let remaining = clock.end - now
        let align = clock.phase == .work || clock.phase == .paused
        let first = align ? max(0.001,remaining - ceil(remaining) + 1) : interval
        tick.fireDate = Date(timeIntervalSinceNow:first)
        tick.tolerance = 0.04
        timer = tick
        RunLoop.main.add(tick,forMode:.common)
    }

    func observe(_ center: NotificationCenter,_ a: Notification.Name,_ b: Notification.Name,_ key:String) {
        center.addObserver(forName:a,object:nil,queue:.main) { _ in
            self.nextIdleCheck = 0
            self.blockers.insert(key)
            self.timer?.invalidate()
            self.timer = nil
            self.eyeTimer?.invalidate()
            self.eyeTimer = nil
            self.lastPhase = nil
            self.hide()
            self.warning.orderOut(nil)
        }
        center.addObserver(forName:b,object:nil,queue:.main) { _ in
            guard self.blockers.remove(key) != nil, self.blockers.isEmpty else { return }
            if self.clock.phase != .paused { self.clock.start(self.now) }
            self.update()
        }
    }

    @objc func snoozeBreak() {
        guard clock.phase == .rest else { return }
        clock.snooze(now)
        update()
    }

    func show() {
        clock.escape(now,down:false)
        covers.forEach { $0.orderOut(nil) }
        covers.removeAll()
        menu.cancelTracking()
        for screen in NSScreen.screens {
            let w = Cover(contentRect:screen.frame,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
            w.setFrame(screen.frame,display:false)
            w.hidesOnDeactivate = false
            w.level = .screenSaver
            w.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
            w.backgroundColor = NSColor.black.withAlphaComponent(0.96)
            w.isOpaque = false
            let hold = clock.strict ? 5 : 2
            let prompt = NSTextField(labelWithString:prompts[promptIndex])
            let hint = NSTextField(labelWithString:tr("Esc를 \(hold)초 눌러 건너뛰기","Hold Esc for \(hold)s to skip"))
            w.snooze.title = tr("5분 미루기  ⌥ Esc","Snooze 5 min  ⌥ Esc")
            w.snooze.bezelStyle = .rounded
            w.snooze.target = self
            w.snooze.action = #selector(snoozeBreak)
            let side = min(128, max(32, screen.frame.height - 340))
            w.face.widthAnchor.constraint(equalToConstant:side).isActive = true
            w.face.heightAnchor.constraint(equalToConstant:side).isActive = true
            w.face.imageScaling = .scaleProportionallyUpOrDown
            w.face.image = coverImage
            let stack = NSStackView(views:[w.face,w.count,prompt,hint,w.snooze])
            stack.orientation = .vertical
            stack.alignment = .centerX
            stack.spacing = 20
            for (label,size) in [(w.count,100.0),(prompt,24.0),(hint,15.0)] {
                label.textColor = .white
                label.font = .monospacedDigitSystemFont(ofSize:size,weight:.medium)
            }
            stack.translatesAutoresizingMaskIntoConstraints = false
            let root = w.contentView!
            root.addSubview(stack)
            NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo:root.centerXAnchor),
                                         stack.centerYAnchor.constraint(equalTo:root.centerYAnchor)])
            covers.append(w)
            w.orderFrontRegardless()
            if !ws.accessibilityDisplayShouldReduceMotion {
                w.alphaValue = 0.65
                w.animator().alphaValue = 1
            }
        }
        covers.first?.makeKeyAndOrderFront(nil)

    }

    func hide() {
        layoutRefresh?.cancel()
        layoutRefresh = nil
        coverImage = nil
        guard !covers.isEmpty else { return }
        covers.forEach { $0.orderOut(nil) }
        covers.removeAll()
    }

    // Only the repeating countdown uses this path. Transitions always run the full update.
    func refreshTick() {
        let time = now
        let left = clock.left(time)
        guard (clock.phase == .work || clock.phase == .paused), left > 10,
              blockers.isEmpty, !menuOpen, !itemHidden, !pendingUpdate,
              clock.phase == .paused || time < nextIdleCheck,
              Date() < dayBoundary, !prefs.bool(forKey:"iconOnly") else {
            update()
            return
        }
        if clock.phase == .work { updateEyes() }
        if displayedSeconds != left {
            displayedSeconds = left
            timeLabel = BreakClock.label(left)
            bar.button?.title = timeLabel
        }
    }

    func update() {
        guard blockers.isEmpty else { return }
        let time = now
        let canIdle = clock.phase == .work || clock.phase == .away
        // New input can only postpone the earliest possible idle transition.
        let check = canIdle && (time >= nextIdleCheck || clock.phase == .away)
        let idle = check && prefs.bool(forKey:"idle") ? idleSeconds() : 0
        if check { nextIdleCheck = time + max(0,Double(clock.idleLimit) - idle) }
        // Never keep an obscuring panel up if keyboard focus was lost.
        if layoutRefresh == nil && !covers.isEmpty && !covers.contains(where: { $0.isKeyWindow }) {
            clock.start(time)
        }
        let old = clock.completed
        clock.tick(time,idle:idle)
        if Date() >= dayBoundary || old != clock.completed {
            refreshDay()
        }
        let left = clock.left(time)
        if old != clock.completed {
            promptIndex = (promptIndex + 1) % prompts.count
            if prefs.bool(forKey:"sound") { NSSound(named:"Glass")?.play() }
            prefs.set(prefs.integer(forKey:"count")+1,forKey:"count")
            prefs.set(prefs.integer(forKey:"seconds")+clock.rest,forKey:"seconds")
        }
        scheduleTicks()
        render(left)
        if pendingUpdate && clock.phase != .rest && blockers.isEmpty {
            pendingUpdate = false
            updates?.checkForUpdates(nil)
        }
    }

    func refreshDay() {
        let today = Calendar.current.startOfDay(for:Date())
        dayBoundary = Calendar.current.date(byAdding:.day,value:1,to:today) ?? Date.distantPast
        if prefs.object(forKey:"day") as? Date != today {
            prefs.set(today,forKey:"day")
            prefs.set(0,forKey:"count")
            prefs.set(0,forKey:"seconds")
        }
    }

    func render(_ left: Int) {
        let warn = clock.phase == .work && left <= 10 && prefs.bool(forKey:"alert")
        if warn && !warning.isVisible, let s = NSScreen.main {
            warning.setFrameTopLeftPoint(NSPoint(x:s.visibleFrame.midX-155,y:s.visibleFrame.maxY-16))
            warning.orderFrontRegardless()
        } else if !warn && warning.isVisible { warning.orderOut(nil) }
        if clock.phase == .rest {
            if covers.isEmpty { show() }
            for w in covers where w.count.stringValue != String(left) {
                w.count.stringValue = String(left)
            }
        } else if !covers.isEmpty { hide() }
        if itemHidden && !menuOpen && covers.isEmpty { return }
        updateEyes()
        let showTime = clock.phase != .away && !prefs.bool(forKey:"iconOnly")
        if (showTime || menuOpen) && displayedSeconds != left {
            displayedSeconds = left
            timeLabel = BreakClock.label(left)
        }
        let title = showTime ? timeLabel : ""
        if bar.button?.title != title { bar.button?.title = title }
        if menuOpen, let item = menu.items.first, item.title != status { item.title = status }
    }

    var status: String {
        switch clock.phase {
        case .away: return tr("자리 비움","Away")
        case .paused: return tr("재개까지","Resuming in") + timeLabel
        default: return tr("다음 휴식까지","Next break in") + timeLabel
        }
    }

    func menuWillOpen(_ menu: NSMenu) {
        menuOpen = true
        timer?.invalidate()
        update()
    }

    func menuDidClose(_ menu: NSMenu) {
        menuOpen = false
        if blockers.isEmpty { scheduleTicks() }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let left = clock.left(now)
        displayedSeconds = left
        timeLabel = BreakClock.label(left)
        refreshDay()
        menu.removeAllItems()
        func add(_ title:String,_ key:String = "",_ checked:Bool = false,_ parent:NSMenu? = nil) -> NSMenuItem {
            let item = NSMenuItem(title:title,action:key.isEmpty ? nil : #selector(action(_:)),keyEquivalent:"")
            item.target = self
            item.representedObject = key
            item.state = checked ? .on : .off
            (parent ?? menu).addItem(item)
            return item
        }
        _ = add(status)
        let count = prefs.integer(forKey:"count"), seconds = prefs.integer(forKey:"seconds")
        _ = add(tr("오늘 \(count)회 · \(seconds)초","Today · \(count) breaks · \(seconds)s"))
        menu.addItem(.separator())
        if clock.phase == .paused {
            _ = add(tr("재개","Resume"),"resume")
        } else {
            _ = add(tr("지금 휴식하기","Take a break now"),"now")
            if clock.phase == .work { _ = add(tr("5분 미루기","Delay 5 minutes"),"delay") }
            _ = add(tr("1시간 일시정지","Pause for 1 hour"),"pause")
        }
        menu.addItem(.separator())
        for (title,key,values,unit) in [(tr("자리 비움 기준","Idle threshold"),"idleLimit",[1,3,5,10,15],tr("분"," min")),
                                       (tr("작업 간격","Work interval"),"work",[1,10,15,20,25,30,45,60],tr("분"," min")),
                                       (tr("휴식 시간","Break duration"),"rest",[10,20,30,45,60,90],tr("초"," sec"))] {
            let sub = NSMenu()
            add(title).submenu = sub
            for value in values {
                let n = key == "rest" ? value : value*60
                _ = add("\(value)"+unit,"\(key):\(n)",prefs.integer(forKey:key)==n,sub)
            }
        }
        _ = add(tr("10초 전 알림","10-second warning"),"alert",prefs.bool(forKey:"alert"))
        _ = add(tr("자리 비움 감지","Detect inactivity"),"idle",prefs.bool(forKey:"idle"))
        _ = add(tr("Esc 5초 길게 누르기","Require 5-second Esc hold"),"strict",clock.strict)
        _ = add(tr("휴식 종료 효과음","Play sound after break"),"sound",prefs.bool(forKey:"sound"))
        let sizes = NSMenu()
        add(tr("메뉴 막대 아이콘 크기","Menu bar icon size")).submenu = sizes
        for side in [16,18,22] {
            _ = add("\(side) pt","menuSize:\(side)",menuSize == CGFloat(side),sizes)
        }
        _ = add(tr("메뉴 막대에 아이콘만 표시","Show icon only"),"iconOnly",prefs.bool(forKey:"iconOnly"))
        _ = add(tr("로그인 시 실행","Launch at login"),"login",SMAppService.mainApp.status == .enabled)
        menu.addItem(.separator())
        _ = add(tr("타이머 및 표시 설정 초기화","Reset timer and display settings"),"reset")
        if let updater = updates?.updater {
            _ = add(tr("자동 업데이트 확인","Automatically check for updates"),"automatic",updater.automaticallyChecksForUpdates)
        }
        _ = add(tr("업데이트 확인…","Check for updates…"),"updates")
        _ = add(tr("눈깜시 정보","About NoonGgamSi") + " · " + version,"about")
        _ = add(tr("눈깜시 종료","Quit NoonGgamSi"),"quit")
    }

    @objc func action(_ sender:NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        nextIdleCheck = 0
        switch key {
        case "quit": NSApp.terminate(nil)
        case "now": clock.start(now,.rest)
        case "pause": clock.start(now,.paused)
        case "resume": clock.start(now)
        case "delay": clock.delay()
        case "about":
            ws.open(URL(string:project)!)
        case "updates":
            updates?.checkForUpdates(nil)
        case "automatic":
            updates?.updater.automaticallyChecksForUpdates.toggle()
        case "reset":
            for key in ["work","rest","idle","idleLimit","alert","strict","sound","iconOnly","menuSize"] {
                prefs.removeObject(forKey:key)
            }
            eyeFrame = -2
            clock = BreakClock()
            clock.start(now)
        case "login":
            let service = SMAppService.mainApp
            do {
                if service.status == .enabled { try service.unregister() }
                else if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
                else {
                    try service.register()
                    if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
                }
            } catch { NSAlert(error:error).runModal() }
        case "alert","idle","strict","sound","iconOnly":
            prefs.set(!prefs.bool(forKey:key),forKey:key)
            clock.strict = prefs.bool(forKey:"strict")
        default:
            let parts = key.split(separator:":")
            guard parts.count == 2, let n = Int(parts[1]) else { return }
            prefs.set(n,forKey:String(parts[0]))
            if parts[0] == "menuSize" { eyeFrame = -2 }
            else if parts[0] == "work" {
                clock.work = n
                if clock.phase == .work { clock.start(now) }
            } else if parts[0] == "idleLimit" { clock.idleLimit = n }
            else { clock.rest = n }
        }
        update()
    }
}

let app = NSApplication.shared
let delegate = App()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
