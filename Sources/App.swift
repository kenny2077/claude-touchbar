import Cocoa
import QuartzCore

/// `otty://pane/p_<id>` for the Otty pane running the session; nil when unknown (the caller activates Otty instead).
func ottyURL(paneId: String?) -> URL? {
    guard let id = paneId, id.range(of: "^[A-Za-z0-9_]+$", options: .regularExpression) != nil else { return nil }
    return URL(string: "otty://pane/p_\(id)")
}

/// Step aside only while the screenshot UI is the active app (⌘⇧4 / ⌘⇧5): on macOS 27 screencaptureui keeps a
/// full-screen window on screen permanently, so "a screenshot window exists" is not a usable signal.
func shouldStepAside(frontmost: String?) -> Bool {
    guard let id = frontmost else { return false }
    return ["com.apple.screencaptureui", "com.apple.screencapture", "com.apple.Screenshot"].contains(id)
}

/// OLED care: the whole stage drifts by a point every 3 minutes through 0, 1, 2, 1, 0, -1, -2, -1 pt, so the
/// scenery never sits on exactly the same pixels for long. Too small and too slow to notice.
func burnInShift(_ t: Double) -> CGFloat {
    let steps: [CGFloat] = [0, 1, 2, 1, 0, -1, -2, -1]
    return steps[Int(max(0, t) / 180) % steps.count]
}

/// How often to draw: not at all while the screens sleep or the stage is not shown; 30 fps when idle and
/// untouched (the idle world moves slowly); 60 fps for work and while a finger is on the bar.
func framesPerSecond(screensAsleep: Bool, visible: Bool, idle: Bool, touchedAgo: Double) -> Int {
    if screensAsleep || !visible { return 0 }
    return idle && touchedAgo > 2 ? 30 : 60
}

/// Fish journal lines for the menu: every kind, caught ones with their count, the rest as "???"; a trophy on top
/// once all seven are caught.
func journalLines(_ counts: [String: Int]) -> [String] {
    let lines = Fish.allCases.map { f in counts[f.name].map { "\(f.name)  ×\($0)" } ?? "???" }
    return Fish.allCases.allSatisfy({ counts[$0.name] != nil }) ? ["🏆 All seven caught!"] + lines : lines
}

/// The daily diary line in the menu (text lives in the menu, never on the bar).
func diaryLine(fish: Int, marshmallows: Int, workSeconds: Double) -> String {
    var parts: [String] = []
    if fish > 0 { parts.append("\(fish) fish") }
    if marshmallows > 0 { parts.append("\(marshmallows) marshmallow\(marshmallows == 1 ? "" : "s")") }
    let m = Int(workSeconds / 60)
    if m > 0 { parts.append(m >= 60 ? "\(m / 60) h \(m % 60) min at work" : "\(m) min at work") }
    return parts.isEmpty ? "Today: a quiet day so far" : "Today: " + parts.joined(separator: " · ")
}

// MARK: - The stage view (1004 x 30 pt, the whole Touch Bar)

final class StageView: NSView {
    static let size = NSSize(width: 1004, height: 30)
    var snap = Snapshot(mood: .idle, t: 0, x: 502, facing: 1)
    var shift: CGFloat = 0                 // burn-in drift; touches are reported in stage points without it
    var onTouch: (() -> Void)?             // any finger on the bar
    var onLongPress: ((CGFloat) -> Void)?  // held still for 0.5 s
    private var longPressed = false
    var onTap: ((CGFloat) -> Void)?
    var onDrag: ((CGFloat) -> Void)?
    var onDragBegan: ((CGFloat) -> Void)?
    var onDragEnd: ((CGFloat) -> Void)?   // finger velocity (pt/s) over the last ~0.1 s
    private var samples: [(x: CGFloat, t: Double)] = []
    private var start: (x: CGFloat, time: Double)?
    private var dragging = false

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        allowedTouchTypes = [.direct]
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { Self.size }

    /// Each frame is drawn into our own bitmap, in the bar's colour space, and handed to the layer as one image. Drawing
    /// straight into the view's layer instead made AppKit record every fill and replay it, and colour-matching sRGB
    /// colours and sprites to the bar's Display P3 every frame cost several times the drawing itself.
    private var canvas: CGContext?
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {
        guard let layer else { return }
        let scale = window?.backingScaleFactor ?? 2
        let w = Int(bounds.width * scale), h = Int(bounds.height * scale)
        guard w > 0, h > 0 else { return }
        let space = window?.colorSpace?.cgColorSpace ?? stageSpace   // the bar's own (Display P3), so nothing is converted
        if canvas?.width != w || canvas?.height != h || canvas?.colorSpace != space {
            canvas = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                               bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            canvas?.translateBy(x: 0, y: CGFloat(h)); canvas?.scaleBy(x: scale, y: -scale)   // flipped, like the view
        }
        guard let c = canvas else { return }
        c.clear(bounds)
        c.saveGState(); Renderer.draw(c, bounds: bounds.offsetBy(dx: shift, dy: 0), snap: snap); c.restoreGState()
        layer.contentsScale = scale
        layer.contents = c.makeImage()
    }

    /// Only the first finger counts; extra fingers neither restart nor end its tap / drag.
    private var tracked: (NSCopying & NSObjectProtocol)?
    private func trackedTouch(_ e: NSEvent, _ phase: NSTouch.Phase) -> NSTouch? {
        e.touches(matching: phase, in: self).first { tracked.map($0.identity.isEqual) ?? false }
    }
    // Tap = up within 0.3 s and < 8 pt of movement; anything that travels further is a drag.
    override func touchesBegan(with e: NSEvent) {
        guard tracked == nil, let t = e.touches(matching: .began, in: self).first else { return }
        tracked = t.identity
        start = (stageX(t), CACurrentMediaTime()); dragging = false; longPressed = false
        onTouch?()
        let id = t.identity, x = stageX(t)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self, let tr = self.tracked, tr.isEqual(id), !self.dragging else { return }
            self.longPressed = true
            self.onLongPress?(x)
        }
    }
    override func touchesMoved(with e: NSEvent) {
        guard let t = trackedTouch(e, .moved), let s = start else { return }
        let x = stageX(t), now = CACurrentMediaTime()
        onTouch?()
        samples.append((x, now)); samples.removeAll { now - $0.t > 0.1 }
        if !dragging && abs(x - s.x) >= 8 { dragging = true; onDragBegan?(s.x) }
        if dragging { onDrag?(x) }
    }
    override func touchesEnded(with e: NSEvent) {
        guard let t = trackedTouch(e, .ended), let s = start else { return }
        if dragging { onDragEnd?(velocity()) } else if !longPressed && CACurrentMediaTime() - s.time < 0.3 { onTap?(stageX(t)) }
        reset()
    }
    override func touchesCancelled(with e: NSEvent) {
        guard trackedTouch(e, .cancelled) != nil else { return }
        if dragging { onDragEnd?(0) }
        reset()
    }
    private func stageX(_ t: NSTouch) -> CGFloat { t.location(in: self).x - shift }
    private func reset() { tracked = nil; start = nil; dragging = false; samples.removeAll() }
    private func velocity() -> CGFloat {
        guard let a = samples.first, let b = samples.last, b.t - a.t > 0.01 else { return 0 }
        return (b.x - a.x) / CGFloat(b.t - a.t)
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSTouchBarDelegate, NSMenuDelegate {
    let trayId = NSTouchBarItem.Identifier("com.claudetouchbar.tray")
    let mainId = NSTouchBarItem.Identifier("com.claudetouchbar.stage")
    let store = SessionStore()
    let director = Director(seed: UInt64(Date().timeIntervalSince1970))
    let view = StageView(frame: NSRect(origin: .zero, size: StageView.size))
    var bar: NSTouchBar!
    var statusItem: NSStatusItem!
    var timer: Timer?

    private var activity: Activity = .idle
    private var paneId: String?
    private var stateSince: Double?
    private var agents = 0
    private let journalMenu = NSMenu()
    private static let journalKey = "fishJournal", bootKey = "bootPot", startKey = "firstDay", diaryKey = "diary"
    private let diaryItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let worldMenu = NSMenu()
    private static let worldKey = "world"            // "auto" or a WorldTheme raw value
    private static let seasonKey = "season"          // "auto" or a Season name
    private var workSeconds = 0.0, lastWorkSave = 0.0, lastFrame = 0.0, workDay = "", lastCalendar = -100.0
    private var lastPoll = 0.0
    private var hidden = false
    private var screensAsleep = false
    private var lastTouch = -100.0, lastDraw = 0.0

    /// While the screenshot UI is active the stage steps aside so the Touch Bar shows its controls.
    private var steppedAside = false
    private var lastScreenshotCheck = 0.0

    func applicationDidFinishLaunching(_ n: Notification) {
        view.widthAnchor.constraint(equalToConstant: StageView.size.width).isActive = true
        view.onTap = { [weak self] x in self?.tapped(x) }
        view.onDrag = { [weak self] x in self?.director.drag(x: x, now: CACurrentMediaTime()) }
        view.onDragBegan = { [weak self] x in self?.director.dragBegan(at: x, now: CACurrentMediaTime()) }
        view.onDragEnd = { [weak self] v in self?.director.dragEnded(now: CACurrentMediaTime(), velocity: v) }
        view.onTouch = { [weak self] in self?.lastTouch = CACurrentMediaTime() }
        let ws = NSWorkspace.shared.notificationCenter   // displays off (lid closed, display sleep): stop drawing
        ws.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screensAsleep = true
        }
        ws.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.screensAsleep = false
        }

        bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [mainId]
        let tray = NSCustomTouchBarItem(identifier: trayId)
        tray.view = NSView(frame: NSRect(x: 0, y: 0, width: 1, height: 30))   // required by the API, never seen
        PrivateTouchBar.addSystemTrayItem(tray)
        PrivateTouchBar.setControlStripPresence(trayId, true)

        director.onCatch = { [weak self] f in self?.record(f); self?.bumpDiary("fish") }
        director.onMarshmallow = { [weak self] in self?.bumpDiary("marshmallows") }
        director.onBootPot = { UserDefaults.standard.set(true, forKey: Self.bootKey) }
        director.bootPot = UserDefaults.standard.bool(forKey: Self.bootKey)
        view.onLongPress = { [weak self] x in self?.director.longPress(x: x, now: CACurrentMediaTime()) }
        workSeconds = diary()["work"] as? Double ?? 0; workDay = diary()["date"] as? String ?? ""
        setupMenuBar()
        poll(now: CACurrentMediaTime())
        showBar()
        timer = Timer(timeInterval: 1.0 / 60, repeats: true) { [weak self] _ in self?.frame() }
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func poll(now: Double) {
        lastPoll = now
        let r = store.poll(now: Date().timeIntervalSince1970)
        activity = r.activity
        paneId = r.paneId
        stateSince = r.since
        agents = r.agents
        if now - lastCalendar >= 30 {                // the clock, the special day and the nest: twice a minute is plenty
            lastCalendar = now
            let date = Date()
            director.clock(hour: Calendar.current.component(.hour, from: date))
            director.calendar(holiday: holiday(date), nest: nestStage(daysSinceStart: daysSinceStart(date)))
            director.theme = currentTheme(date)
        }
    }

    private func frame() {
        let now = CACurrentMediaTime()
        if screensAsleep { lastFrame = now; return }   // nothing is shown; the director catches up on wake
        if activity != .idle { workSeconds += min(1, now - lastFrame) }
        lastFrame = now
        if now - lastWorkSave > 30 { lastWorkSave = now; saveWork() }
        if now - lastPoll >= 0.4 { poll(now: now) }
        checkScreenshot(now)
        let fps = framesPerSecond(screensAsleep: screensAsleep, visible: !hidden && !steppedAside,
                                  idle: activity == .idle, touchedAgo: now - lastTouch)
        guard fps > 0, now - lastDraw >= 1.0 / Double(fps) - 0.004 else { return }
        lastDraw = now
        view.snap = director.update(activity, now: now, thinkingSince: stateSince, agents: agents)
        view.shift = burnInShift(now)
        view.needsDisplay = true
    }

    private func tapped(_ x: CGFloat) {
        guard director.tap(x: x, now: CACurrentMediaTime()) == .jump else { return }
        if let url = ottyURL(paneId: paneId) {
            NSWorkspace.shared.open(url)
        } else {
            NSRunningApplication.runningApplications(withBundleIdentifier: "io.appmakes.otty").first?
                .activate(options: [.activateAllWindows])
        }
    }

    @objc func showBar() { hidden = false; PrivateTouchBar.present(bar, trayId: trayId) }
    @objc func hideBar() { hidden = true; PrivateTouchBar.minimize(bar) }

    func touchBar(_ touchBar: NSTouchBar, makeItemForIdentifier id: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard id == mainId else { return nil }
        let item = NSCustomTouchBarItem(identifier: id)
        item.view = view
        return item
    }

    // MARK: Screenshot step-aside

    private func checkScreenshot(_ now: Double) {
        guard now - lastScreenshotCheck > 0.4 else { return }
        lastScreenshotCheck = now
        let on = shouldStepAside(frontmost: NSWorkspace.shared.frontmostApplication?.bundleIdentifier)
        if on, !steppedAside {
            steppedAside = true
            PrivateTouchBar.minimize(bar)
        } else if !on, steppedAside {
            steppedAside = false
            if !hidden { showBar() }
        }
    }

    // MARK: Menu bar

    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = Self.menuIcon()
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(diaryItem)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Show on Touch Bar", action: #selector(showBar), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Hide from Touch Bar", action: #selector(hideBar), keyEquivalent: "").target = self
        menu.addItem(.separator())
        let previewMenu = NSMenu()
        for (group, moods) in Mood.groups {
            previewMenu.addItem(NSMenuItem.sectionHeader(title: group))
            for m in moods {
                let it = previewMenu.addItem(withTitle: m.title, action: #selector(preview(_:)), keyEquivalent: "")
                it.target = self
                it.representedObject = m.rawValue
            }
        }
        menu.setSubmenu(previewMenu, for: menu.addItem(withTitle: "Preview", action: nil, keyEquivalent: ""))
        menu.setSubmenu(worldMenu, for: menu.addItem(withTitle: "World", action: nil, keyEquivalent: ""))
        refreshWorldMenu()
        menu.setSubmenu(journalMenu, for: menu.addItem(withTitle: "Fish journal", action: nil, keyEquivalent: ""))
        refreshJournal()
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Claude Touchbar", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
    }

    /// The diary for today (resets at local midnight): fish, marshmallows, seconds at work.
    private func diary() -> [String: Any] {
        let today = ISO8601DateFormatter.string(from: Date(), timeZone: .current, formatOptions: [.withFullDate])
        let d = UserDefaults.standard.dictionary(forKey: Self.diaryKey) ?? [:]
        return d["date"] as? String == today ? d : ["date": today]
    }
    private func bumpDiary(_ key: String) {
        var d = diary(); d[key] = (d[key] as? Int ?? 0) + 1
        UserDefaults.standard.set(d, forKey: Self.diaryKey)
    }
    private func saveWork() {
        var d = diary()
        let day = d["date"] as? String ?? ""
        if day != workDay { workDay = day; workSeconds = d["work"] as? Double ?? 0 }   // a new day began
        d["work"] = workSeconds
        UserDefaults.standard.set(d, forKey: Self.diaryKey)
    }
    func menuWillOpen(_ menu: NSMenu) {
        saveWork()
        let d = diary()
        diaryItem.title = diaryLine(fish: d["fish"] as? Int ?? 0, marshmallows: d["marshmallows"] as? Int ?? 0,
                                    workSeconds: d["work"] as? Double ?? 0)
    }
    /// Whole days since the app first ran on this Mac (drives the spring nest).
    private func daysSinceStart(_ date: Date) -> Int {
        let ud = UserDefaults.standard
        if ud.object(forKey: Self.startKey) == nil { ud.set(date, forKey: Self.startKey) }
        let first = ud.object(forKey: Self.startKey) as? Date ?? date
        return Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: first),
                                               to: Calendar.current.startOfDay(for: date)).day ?? 0
    }

    /// The world: picked in the menu, or "auto" = a new one every week in a random order.
    private func currentTheme(_ date: Date) -> WorldTheme {
        let choice = UserDefaults.standard.string(forKey: Self.worldKey) ?? "auto"
        if let t = WorldTheme(rawValue: choice) { return t }
        let c = Calendar(identifier: .iso8601).dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return weeklyTheme(week: (c.yearForWeekOfYear ?? 2026) * 53 + (c.weekOfYear ?? 1))
    }
    private func refreshWorldMenu() {
        let choice = UserDefaults.standard.string(forKey: Self.worldKey) ?? "auto"
        let seasonChoice = UserDefaults.standard.string(forKey: Self.seasonKey) ?? "auto"
        director.fixedSeason = Season.allCases.first { "\($0)" == seasonChoice }
        worldMenu.removeAllItems()
        func item(_ title: String, _ raw: String, _ on: Bool, _ action: Selector) {
            let it = worldMenu.addItem(withTitle: title, action: action, keyEquivalent: "")
            it.representedObject = raw; it.target = self; it.state = on ? .on : .off
        }
        item("A new world every week", "auto", choice == "auto", #selector(pickWorld(_:)))
        for (group, worlds) in [("Home and nearby", [WorldTheme.riverside, .village]),
                                ("Adventures", [WorldTheme.pirate, .jungle, .blocks, .dungeon, .desert, .factory, .alpine, .zone, .mythic, .cursed]),
                                ("Far away", [WorldTheme.moon, .ocean, .cyber])] {
            worldMenu.addItem(.separator()); worldMenu.addItem(.sectionHeader(title: group))
            for th in worlds { item(th.title, th.rawValue, choice == th.rawValue, #selector(pickWorld(_:))) }
        }
        worldMenu.addItem(.separator()); worldMenu.addItem(.sectionHeader(title: "Season (Riverside, Tea village)"))
        item("Through the day (6 hours each)", "auto", seasonChoice == "auto", #selector(pickSeason(_:)))
        for (se, title) in [(Season.spring, "Spring (cherry blossom)"), (.summer, "Summer"), (.autumn, "Autumn"), (.winter, "Winter")] {
            item(title, "\(se)", seasonChoice == "\(se)", #selector(pickSeason(_:)))
        }
    }
    @objc private func pickSeason(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String else { return }
        UserDefaults.standard.set(raw, forKey: Self.seasonKey)
        refreshWorldMenu()
        showBar()
    }
    @objc private func pickWorld(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String else { return }
        UserDefaults.standard.set(raw, forKey: Self.worldKey)
        director.theme = currentTheme(Date())
        refreshWorldMenu()
        showBar()
    }

    /// Fish journal: counts per kind, kept in this Mac's user defaults.
    private func record(_ f: Fish) {
        var counts = UserDefaults.standard.dictionary(forKey: Self.journalKey) as? [String: Int] ?? [:]
        counts[f.name, default: 0] += 1
        UserDefaults.standard.set(counts, forKey: Self.journalKey)
        refreshJournal()
    }
    private func refreshJournal() {
        let counts = UserDefaults.standard.dictionary(forKey: Self.journalKey) as? [String: Int] ?? [:]
        journalMenu.removeAllItems()
        for line in journalLines(counts) { journalMenu.addItem(withTitle: line, action: nil, keyEquivalent: "") }
    }

    @objc private func preview(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let m = Mood(rawValue: raw) else { return }
        showBar()
        director.preview(m, now: CACurrentMediaTime())
    }

    private static func menuIcon() -> NSImage {
        NSImage(size: NSSize(width: 26, height: 18), flipped: true) { r in
            guard let c = NSGraphicsContext.current?.cgContext else { return false }
            Renderer.draw(c, bounds: r, snap: Snapshot(mood: .idle, t: 0, x: r.midX, facing: 1),
                          scenery: false)
            return true
        }
    }
}
