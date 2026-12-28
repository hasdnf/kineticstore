// Above All Else — a small always-on-top sticky for today's meetings and big todos.
//
// • height follows the content; width is yours to drag (bottom-right corner)
// • semi-transparent background, colour chosen from the right-click menu
// • live clock in bold, ticking every second
// • runs on its own: macOS Calendar (EventKit), Apple Reminders, optional Todoist token
// • draggable anywhere; position and width remembered
// • ✕ closes it; right-click = Refresh / Background / Reset position / Quit
// • never takes keyboard focus, sits on every Space and over full-screen apps

import AppKit
import EventKit
import ServiceManagement

let APP_SUPPORT = NSHomeDirectory() + "/Library/Application Support/AboveAllElse"
let CONFIG = APP_SUPPORT + "/config.json"

let ALPHA_DEFAULT: CGFloat = 0.85
let ALPHAS: [(String, CGFloat)] = [
    ("40% — see-through", 0.40),
    ("55%", 0.55),
    ("70%", 0.70),
    ("85% — default", 0.85),
    ("95%", 0.95),
    ("Solid", 1.00),
]
let MIN_W: CGFloat = 300
let MAX_W: CGFloat = 820
let HDR: CGFloat = 118          // clock + date block
let FOOT: CGFloat = 50          // footer strip (button + stamp)

let INK = NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.05, alpha: 1)
let DIM = NSColor(calibratedRed: 0.07, green: 0.07, blue: 0.04, alpha: 0.78)
let RED = NSColor(calibratedRed: 0.72, green: 0.10, blue: 0.06, alpha: 1)
let C_FLEET = NSColor(calibratedRed: 0.06, green: 0.26, blue: 0.72, alpha: 1)
let C_KALCON = NSColor(calibratedRed: 0.03, green: 0.40, blue: 0.34, alpha: 1)
let C_PERSONAL = NSColor(calibratedRed: 0.44, green: 0.30, blue: 0.02, alpha: 1)

let BGS: [(String, NSColor)] = [
    ("Yellow", NSColor(calibratedRed: 1.00, green: 0.88, blue: 0.36, alpha: 1)),
    ("Amber", NSColor(calibratedRed: 1.00, green: 0.74, blue: 0.36, alpha: 1)),
    ("Pink", NSColor(calibratedRed: 1.00, green: 0.70, blue: 0.78, alpha: 1)),
    ("Green", NSColor(calibratedRed: 0.70, green: 0.92, blue: 0.62, alpha: 1)),
    ("Blue", NSColor(calibratedRed: 0.66, green: 0.84, blue: 1.00, alpha: 1)),
    ("Grey", NSColor(calibratedRed: 0.85, green: 0.85, blue: 0.85, alpha: 1)),
    ("Purple", NSColor(calibratedRed: 0.80, green: 0.74, blue: 0.98, alpha: 1)),
]

func tagColor(_ t: String) -> NSColor {
    let pal: [NSColor] = [C_FLEET, C_KALCON, C_PERSONAL,
                          NSColor(calibratedRed: 0.42, green: 0.22, blue: 0.58, alpha: 1),
                          NSColor(calibratedRed: 0.62, green: 0.22, blue: 0.30, alpha: 1)]
    if t == "REMINDERS" || t == "TODOIST" { return C_KALCON }
    var h = 0
    for u in t.unicodeScalars { h = (h &* 31 &+ Int(u.value)) & 0x7fffffff }
    return pal[h % pal.count]
}

final class StickyPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class GripView: NSView {
    var onDrag: ((CGFloat) -> Void)?
    private var lastX: CGFloat = 0
    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .resizeLeftRight)
    }
    override func mouseDown(with event: NSEvent) { lastX = NSEvent.mouseLocation.x }
    override func mouseDragged(with event: NSEvent) {
        let x = NSEvent.mouseLocation.x
        onDrag?(x - lastX)
        lastX = x
    }
}

final class StickyView: NSView {
    var onRefresh: (() -> Void)?
    var onResetPosition: (() -> Void)?
    var onPickBg: ((Int) -> Void)?
    var onPickAlpha: ((Int) -> Void)?
    override func menu(for event: NSEvent) -> NSMenu? {
        let m = NSMenu()
        m.addItem(withTitle: "Refresh now", action: #selector(doRefresh), keyEquivalent: "")
        let bgItem = NSMenuItem(title: "Background", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (i, b) in BGS.enumerated() {
            let it = NSMenuItem(title: b.0, action: #selector(doBg(_:)), keyEquivalent: "")
            it.tag = i
            it.target = self
            sub.addItem(it)
        }
        bgItem.submenu = sub
        m.addItem(bgItem)
        let trItem = NSMenuItem(title: "Transparency", action: nil, keyEquivalent: "")
        let trSub = NSMenu()
        for (i, a) in ALPHAS.enumerated() {
            let it = NSMenuItem(title: a.0, action: #selector(doAlpha(_:)), keyEquivalent: "")
            it.tag = i
            it.target = self
            trSub.addItem(it)
        }
        trItem.submenu = trSub
        m.addItem(trItem)
        m.addItem(withTitle: "Reset position", action: #selector(doReset), keyEquivalent: "")
        m.addItem(.separator())
        m.addItem(withTitle: "Quit Above All Else", action: #selector(doQuit), keyEquivalent: "")
        for it in m.items where it.action != nil { it.target = self }
        return m
    }
    @objc func doRefresh() { onRefresh?() }
    @objc func doReset() { onResetPosition?() }
    @objc func doBg(_ sender: NSMenuItem) { onPickBg?(sender.tag) }
    @objc func doAlpha(_ sender: NSMenuItem) { onPickAlpha?(sender.tag) }
    @objc func doQuit() { NSApp.terminate(nil) }

    override var acceptsFirstResponder: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSTextViewDelegate {
    var panel: StickyPanel!
    var content: StickyView!
    var clock: NSTextField!
    var secs: NSTextField!
    var dayLabel: NSTextField!
    var scroll: NSScrollView!
    var text: NSTextView!
    var stamp: NSTextField!
    var closeBtn: NSButton!
    var grip: GripView!
    var timers: [Timer] = []

    var w: CGFloat = 384
    var h: CGFloat = 480
    var lastMtime: Date?
    var lastGen: Date = .distantPast
    var bgIndex: Int = 0
    var alpha: CGFloat = ALPHA_DEFAULT
    let ekStore = EKEventStore()
    var ekMeetings: [[String: Any]]? = nil
    var ekGranted = false
    var lastEkLoad = Date.distantPast
    var lastPayload: [String: Any] = [:]
    var statusItem: NSStatusItem!
    var settingsWin: NSWindow?
    var chkReminders: NSButton?
    var chkLogin: NSButton?
    var chkTodoist: NSButton?
    var todoistField: NSTextField?
    var ekReminders: [[String: Any]] = []
    var todoistToday: [[String: Any]] = []
    var todoistTomorrow: [[String: Any]] = []
    var ekRemindersTomorrow: [[String: Any]] = []
    var ekTomorrow: [[String: Any]] = []
    var btnFlip: NSButton!
    var showTomorrow = false
    var flipTimer: Timer?
    var settings: [String: Any] = [:]

    // MARK: build
    func applicationDidFinishLaunching(_ n: Notification) {
        NSApp.setActivationPolicy(.accessory)
        LicenceGate.startup()
        try? FileManager.default.createDirectory(atPath: APP_SUPPORT, withIntermediateDirectories: true)
        let d = UserDefaults.standard
        if let sw = d.object(forKey: "aae.w") as? Double { w = max(MIN_W, min(MAX_W, CGFloat(sw))) }
        bgIndex = d.integer(forKey: "aae.bg")
        if let sa = d.object(forKey: "aae.alpha") as? Double { alpha = max(0.30, min(1.0, CGFloat(sa))) }

        panel = StickyPanel(contentRect: NSRect(x: 0, y: 0, width: w, height: h),
                            styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = true

        content = StickyView(frame: NSRect(x: 0, y: 0, width: w, height: h))
        content.wantsLayer = true
        content.layer?.cornerRadius = 16
        content.layer?.borderWidth = 1
        content.layer?.borderColor = NSColor(calibratedWhite: 0.0, alpha: 0.12).cgColor
        panel.contentView = content

        clock = NSTextField(labelWithString: "00:00")
        clock.font = NSFont.monospacedDigitSystemFont(ofSize: 72, weight: .heavy)
        clock.textColor = INK
        clock.alignment = .center
        content.addSubview(clock)

        secs = NSTextField(labelWithString: ":00")
        secs.font = NSFont.monospacedDigitSystemFont(ofSize: 24, weight: .bold)
        secs.textColor = DIM
        content.addSubview(secs)

        dayLabel = NSTextField(labelWithString: "")
        dayLabel.font = NSFont.systemFont(ofSize: 16, weight: .semibold)
        dayLabel.textColor = DIM
        dayLabel.alignment = .center
        content.addSubview(dayLabel)

        scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay

        text = NSTextView()
        text.drawsBackground = false
        text.isEditable = false
        text.isSelectable = true
        text.delegate = self
        text.isAutomaticLinkDetectionEnabled = false
        text.linkTextAttributes = [.foregroundColor: INK, .underlineStyle: 0]
        text.textContainerInset = NSSize(width: 4, height: 4)
        text.isVerticallyResizable = true
        text.isHorizontallyResizable = false
        text.autoresizingMask = [.width]
        text.layoutManager?.usesFontLeading = true
        scroll.documentView = text
        content.addSubview(scroll)

        stamp = NSTextField(labelWithString: "")
        stamp.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        stamp.textColor = DIM
        stamp.alignment = .right
        content.addSubview(stamp)

        closeBtn = NSButton(frame: .zero)
        closeBtn.title = "✕"
        closeBtn.font = NSFont.systemFont(ofSize: 17, weight: .heavy)
        closeBtn.isBordered = false
        closeBtn.contentTintColor = NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.05, alpha: 0.55)
        closeBtn.target = self
        closeBtn.action = #selector(doQuit)
        closeBtn.toolTip = "Close Above All Else"
        content.addSubview(closeBtn)

        btnFlip = NSButton(title: "TOMORROW ▸", target: self, action: #selector(toggleTomorrow))
        btnFlip.isBordered = false
        btnFlip.font = NSFont.systemFont(ofSize: 12, weight: .heavy)
        btnFlip.contentTintColor = NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.05, alpha: 0.80)
        btnFlip.setButtonType(.momentaryChange)
        content.addSubview(btnFlip)

        grip = GripView(frame: .zero)
        grip.wantsLayer = true
        content.addSubview(grip)
        grip.onDrag = { [weak self] dx in self?.changeWidth(dx) }

        content.onRefresh = { [weak self] in self?.generate(force: true) }
        content.onResetPosition = { [weak self] in self?.placeDefault() }
        content.onPickBg = { [weak self] i in self?.setBg(i) }
        content.onPickAlpha = { [weak self] i in self?.setAlpha(i) }

        applyBg()
        placeInitial()
        NotificationCenter.default.addObserver(self, selector: #selector(savePosition),
                                              name: NSWindow.didMoveNotification, object: panel)

        tick()
        let t1 = Timer(timeInterval: 1.0, repeats: true) { _ in self.tick() }
        let t2 = Timer(timeInterval: 10.0, repeats: true) { _ in self.reloadIfChanged() }
        let t3 = Timer(timeInterval: 300.0, repeats: true) { _ in self.generate(force: false) }
        let t4 = Timer(timeInterval: 300.0, repeats: true) { _ in
            if !self.lastPayload.isEmpty { self.render(self.lastPayload) }
        }
        for t in [t1, t2, t3, t4] { RunLoop.main.add(t, forMode: .common); timers.append(t) }

        loadConfig()
        setupMenuBar()
        askCalendar()
        generate(force: true)
        reloadIfChanged()
    }

    // MARK: settings
    func loadConfig() {
        if let d = FileManager.default.contents(atPath: CONFIG),
           let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] {
            settings = o
        } else {
            settings = ["reminders": true, "todoist": false, "todoist_token": ""]
            saveConfig()
        }
    }

    func saveConfig() {
        if let d = try? JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted]) {
            try? d.write(to: URL(fileURLWithPath: CONFIG))
        }
    }

    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let b = statusItem.button { b.title = "▲ All Else" ; b.font = NSFont.systemFont(ofSize: 12, weight: .semibold) }
        let m = NSMenu()
        m.addItem(withTitle: "Show / hide the sticky", action: #selector(togglePanel), keyEquivalent: "")
        m.addItem(withTitle: "Refresh now", action: #selector(menuRefresh), keyEquivalent: "")
        let bg = NSMenuItem(title: "Background", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for (i, b) in BGS.enumerated() {
            let it = NSMenuItem(title: b.0, action: #selector(menuBg(_:)), keyEquivalent: "")
            it.tag = i; it.target = self; sub.addItem(it)
        }
        bg.submenu = sub
        m.addItem(bg)
        let tr = NSMenuItem(title: "Transparency", action: nil, keyEquivalent: "")
        let trSub = NSMenu()
        for (i, a) in ALPHAS.enumerated() {
            let it = NSMenuItem(title: a.0, action: #selector(menuAlpha(_:)), keyEquivalent: "")
            it.tag = i; it.target = self; trSub.addItem(it)
        }
        tr.submenu = trSub
        m.addItem(tr)
        m.addItem(.separator())
        m.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        m.addItem(withTitle: "Licence…", action: #selector(openLicence), keyEquivalent: "")
        m.addItem(withTitle: "Quit Above All Else", action: #selector(doQuit), keyEquivalent: "q")
        for it in m.items where it.action != nil { it.target = self }
        statusItem.menu = m
    }

    @objc func togglePanel() {
        if panel.isVisible { panel.orderOut(nil) } else { panel.orderFrontRegardless() }
    }
    @objc func menuRefresh() { generate(force: true) }
    @objc func menuBg(_ sender: NSMenuItem) { setBg(sender.tag) }
    @objc func menuAlpha(_ sender: NSMenuItem) { setAlpha(sender.tag) }
    @objc func openLicence() { LicenceGate.showStatus() }

    @objc func openSettings() {
        if settingsWin == nil { buildSettings() }
        settingsWin?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func buildSettings() {
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 460, height: 330),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "Above All Else — Settings"
        w.isReleasedWhenClosed = false
        let v = NSView(frame: NSRect(x: 0, y: 0, width: 460, height: 330))
        w.contentView = v

        func label(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ bold: Bool) -> NSTextField {
            let l = NSTextField(labelWithString: s)
            l.frame = NSRect(x: x, y: y, width: 420, height: 18)
            l.font = NSFont.systemFont(ofSize: size, weight: bold ? .bold : .regular)
            v.addSubview(l); return l
        }

        _ = label("Sources", 20, 290, 15, true)
        _ = label("Calendar — every calendar already added to macOS Calendar (iCloud, Google, Outlook / Exchange). Nothing to set up.", 20, 264, 11, false)

        let r = NSButton(checkboxWithTitle: "Apple Reminders — incomplete items due today or overdue", target: nil, action: nil)
        r.frame = NSRect(x: 20, y: 230, width: 420, height: 20)
        r.state = ((settings["reminders"] as? Bool) ?? true) ? .on : .off
        v.addSubview(r); chkReminders = r

        let lg = NSButton(checkboxWithTitle: "Open at login", target: nil, action: nil)
        lg.frame = NSRect(x: 20, y: 204, width: 420, height: 20)
        lg.state = SMAppService.mainApp.status == .enabled ? .on : .off
        v.addSubview(lg); chkLogin = lg

        let t = NSButton(checkboxWithTitle: "Todoist — tasks due today or overdue", target: nil, action: nil)
        t.frame = NSRect(x: 20, y: 178, width: 420, height: 20)
        t.state = ((settings["todoist"] as? Bool) ?? false) ? .on : .off
        v.addSubview(t); chkTodoist = t

        let tf = NSTextField(frame: NSRect(x: 40, y: 150, width: 400, height: 22))
        tf.placeholderString = "Todoist API token (Settings → Integrations → API token)"
        tf.stringValue = (settings["todoist_token"] as? String) ?? ""
        v.addSubview(tf); todoistField = tf

        _ = label("Your data stays on this Mac. The only network call is to Todoist, and only if you turn it on.", 20, 118, 11, false)
        _ = label("The sticky reads: ticks every minute, todos every 5 minutes.", 20, 96, 11, false)

        let save = NSButton(title: "Save & refresh", target: self, action: #selector(saveSettings))
        save.frame = NSRect(x: 320, y: 24, width: 120, height: 30)
        save.bezelStyle = .rounded
        save.keyEquivalent = "\r"
        v.addSubview(save)

        settingsWin = w
    }

    @objc func saveSettings() {
        settings["reminders"] = (chkReminders?.state == .on)
        settings["todoist"] = (chkTodoist?.state == .on)
        settings["todoist_token"] = todoistField?.stringValue ?? ""
        saveConfig()
        if let lg = chkLogin {
            do {
                if lg.state == .on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            } catch { }
        }
        settingsWin?.orderOut(nil)
        generate(force: true)
    }

    // MARK: calendar (EventKit — asks once, no Full Disk Access needed)
    func askCalendar() {
        if #available(macOS 14.0, *) {
            ekStore.requestFullAccessToEvents { granted, _ in
                DispatchQueue.main.async { self.ekGranted = granted; self.loadToday() }
            }
        } else {
            ekStore.requestAccess(to: .event) { granted, _ in
                DispatchQueue.main.async { self.ekGranted = granted; self.loadToday() }
            }
        }
    }

    func loadToday() {
        loadDay(0)
        loadDay(1)
    }

    func loadDay(_ offset: Int) {
        lastEkLoad = Date()
        guard ekGranted else { return }
        let cal = Calendar.current
        let start = cal.startOfDay(for: Date().addingTimeInterval(Double(offset) * 86400.0))
        guard let end = cal.date(byAdding: .day, value: 1, to: start) else { return }
        let pred = ekStore.predicateForEvents(withStart: start, end: end, calendars: nil)
        let evs = ekStore.events(matching: pred)
        var out: [[String: Any]] = []
        var seen = Set<String>()
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        let iso = ISO8601DateFormatter()
        let now = Date()
        for e in evs {
            if e.isAllDay { continue }
            let title = (e.title ?? "").trimmingCharacters(in: .whitespaces)
            let low = title.lowercased()
            if low.hasPrefix("private appointment") || low == "test" { continue }
            let key = title + "|" + iso.string(from: e.startDate)
            if seen.contains(key) { continue }
            seen.insert(key)
            let calTitle = (e.calendar?.title ?? "").trimmingCharacters(in: .whitespaces)
            let tag = String(calTitle.prefix(14))
            out.append(["time": f.string(from: e.startDate), "end": f.string(from: e.endDate),
                        "title": title, "cal": tag, "live": offset == 0 && e.startDate <= now && now <= e.endDate,
                        "past": offset == 0 && e.endDate < now, "conflict": false,
                        "s": iso.string(from: e.startDate), "e": iso.string(from: e.endDate),
                        "link": "calshow:\(Int(e.startDate.timeIntervalSinceReferenceDate))"])
        }
        out.sort { ($0["s"] as! String) < ($1["s"] as! String) }
        for i in 0..<out.count {
            for j in (i + 1)..<out.count {
                let a = out[i], b = out[j]
                if (b["s"] as! String) < (a["e"] as! String) && (a["s"] as! String) < (b["e"] as! String) {
                    out[i]["conflict"] = true
                    out[j]["conflict"] = true
                }
            }
        }
        if offset == 0 { ekMeetings = out } else { ekTomorrow = out }
        if !lastPayload.isEmpty { render(lastPayload) }
        if offset == 0 { loadReminders() }
    }

    func loadReminders() {
        guard ekGranted else { return }
        let store = ekStore
        store.fetchReminders(matching: store.predicateForReminders(in: nil)) { rems in
            var out: [[String: Any]] = []
            var outT: [[String: Any]] = []
            let cal = Calendar.current
            let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
            let now = Date()
            for r in (rems ?? []) {
                if r.isCompleted { continue }
                var due: Date? = nil
                if let dc = r.dueDateComponents { due = cal.date(from: dc) }
                guard let d = due else { continue }
                let startToday = cal.startOfDay(for: now)
                let startTmr = cal.date(byAdding: .day, value: 1, to: startToday)!
                let startAfter = cal.date(byAdding: .day, value: 2, to: startToday)!
                let title = (r.title ?? "").trimmingCharacters(in: .whitespaces)
                if title.isEmpty { continue }
                let row: [String: Any] = ["src": "REMINDERS", "text": title, "due": df.string(from: d),
                                          "due_pretty": self.prettyDue(d)]
                if d < startTmr { out.append(row) }
                else if d < startAfter { outT.append(row) }
            }
            out.sort { ($0["due"] as! String) < ($1["due"] as! String) }
            outT.sort { ($0["due"] as! String) < ($1["due"] as! String) }
            DispatchQueue.main.async {
                self.ekReminders = Array(out.prefix(4))
                self.ekRemindersTomorrow = Array(outT.prefix(4))
                if !self.lastPayload.isEmpty { self.render(self.lastPayload) }
            }
        }
    }

    func prettyDue(_ d: Date) -> String {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let days = cal.dateComponents([.day], from: today, to: cal.startOfDay(for: d)).day ?? 0
        if days == 0 { return "today" }
        if days == 1 { return "tomorrow" }
        if days < 0 { return "\(-days)d late" }
        let f = DateFormatter(); f.dateFormat = "EEE d MMM"
        return f.string(from: d)
    }

    @objc func doQuit() { NSApp.terminate(nil) }

    @objc func toggleTomorrow() {
        showTomorrow.toggle()
        flipTimer?.invalidate()
        flipTimer = nil
        if showTomorrow {
            let t = Timer(timeInterval: 120.0, repeats: false) { _ in
                self.showTomorrow = false
                self.syncFlipButton()
                self.render(self.lastPayload)
            }
            RunLoop.main.add(t, forMode: .common)
            flipTimer = t
        }
        syncFlipButton()
        render(lastPayload)
    }

    func syncFlipButton() {
        btnFlip.title = showTomorrow ? "◂ BACK TO TODAY" : "TOMORROW ▸"
    }

    // MARK: background
    func applyBg() {
        let c = BGS[max(0, min(BGS.count - 1, bgIndex))].1
        content.layer?.backgroundColor = c.withAlphaComponent(alpha).cgColor
    }
    func setAlpha(_ i: Int) {
        guard i >= 0 && i < ALPHAS.count else { return }
        alpha = ALPHAS[i].1
        UserDefaults.standard.set(Double(alpha), forKey: "aae.alpha")
        applyBg()
    }
    func setBg(_ i: Int) {
        bgIndex = i
        UserDefaults.standard.set(i, forKey: "aae.bg")
        applyBg()
    }

    // MARK: geometry
    func layout() {
        // panel frame keeps the top edge fixed
        let top = panel.frame.maxY
        let rect = NSRect(x: panel.frame.minX, y: top - h, width: w, height: h)
        panel.setFrame(rect, display: true)
        content.frame = NSRect(x: 0, y: 0, width: w, height: h)

        clock.frame = NSRect(x: 14, y: h - 84, width: w - 60, height: 78)
        secs.frame = NSRect(x: w - 62, y: h - 84, width: 52, height: 34)
        dayLabel.frame = NSRect(x: 12, y: h - 110, width: w - 24, height: 20)
        closeBtn.frame = NSRect(x: w - 40, y: h - 38, width: 30, height: 30)

        let listH = max(40, h - HDR - FOOT)
        scroll.frame = NSRect(x: 10, y: FOOT, width: w - 20, height: listH)
        stamp.frame = NSRect(x: 12, y: 5, width: w - 24, height: 14)
        btnFlip.frame = NSRect(x: 8, y: 20, width: 150, height: 24)
        grip.frame = NSRect(x: w - 18, y: 0, width: 18, height: 18)

        // keep the whole panel on screen after a height change
        if let vf = (panel.screen ?? NSScreen.main)?.visibleFrame {
            var o = panel.frame.origin
            if o.y < vf.minY { o.y = vf.minY }
            if o.y + h > vf.maxY { o.y = vf.maxY - h }
            if o.x < vf.minX { o.x = vf.minX }
            if o.x + w > vf.maxX { o.x = vf.maxX - w }
            panel.setFrameOrigin(o)
            savePosition()
        }
    }

    func changeWidth(_ dx: CGFloat) {
        let nw = max(MIN_W, min(MAX_W, w + dx))
        if nw == w { return }
        w = nw
        UserDefaults.standard.set(Double(w), forKey: "aae.w")
        rewrap()
        layout()
        content.needsDisplay = true
    }

    /// re-measure the text at the new width and re-fit the height
    func rewrap() {
        let textW = w - 20
        text.textContainer?.containerSize = NSSize(width: textW - 8, height: CGFloat.greatestFiniteMagnitude)
        text.frame = NSRect(x: 0, y: 0, width: textW, height: text.frame.height)
        text.layoutManager?.ensureLayout(for: text.textContainer!)
        let used = text.layoutManager?.usedRect(for: text.textContainer!) ?? .zero
        let contentH = ceil(used.height) + 12
        text.frame = NSRect(x: 0, y: 0, width: textW, height: max(contentH, 10))
        scroll.documentView = text
        h = HDR + FOOT + contentH
    }

    // MARK: position
    func placeInitial() {
        let d = UserDefaults.standard
        if let x = d.object(forKey: "aae.x") as? Double, let y = d.object(forKey: "aae.y") as? Double {
            panel.setFrameOrigin(NSPoint(x: x, y: y))
        } else {
            placeDefault()
        }
        panel.orderFrontRegardless()
    }

    func placeDefault() {
        guard let scr = NSScreen.main else { return }
        let f = scr.visibleFrame
        panel.setFrameOrigin(NSPoint(x: f.maxX - w - 16, y: f.minY + 16))
        savePosition()
    }

    @objc func savePosition() {
        let o = panel.frame.origin
        UserDefaults.standard.set(Double(o.x), forKey: "aae.x")
        UserDefaults.standard.set(Double(o.y), forKey: "aae.y")
    }

    // MARK: clock
    func tick() {
        if ekGranted && Date().timeIntervalSince(lastEkLoad) > 60 { loadToday() }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_GB")
        f.dateFormat = "HH:mm"
        let now = Date()
        clock.stringValue = f.string(from: now)
        f.dateFormat = "ss"
        secs.stringValue = ":" + f.string(from: now)
        f.dateFormat = "EEEE d MMMM yyyy"
        dayLabel.stringValue = f.string(from: now)
    }

    // MARK: data
    func generate(force: Bool) {
        if !force && Date().timeIntervalSince(lastGen) < 240 { return }
        lastGen = Date()
        loadReminders()
        fetchTodoist()
        render(lastPayload)
    }

    func reloadIfChanged() {
        render(lastPayload)
    }

    // MARK: Todoist (optional — an API token in Settings)
    func fetchTodoist() {
        guard (settings["todoist"] as? Bool) ?? false,
              let tok = (settings["todoist_token"] as? String)?.trimmingCharacters(in: .whitespaces),
              !tok.isEmpty else { todoistToday = []; todoistTomorrow = []; return }
        guard let url = URL(string: "https://api.todoist.com/rest/v2/tasks?filter=today%7Coverdue") else { return }
        var req = URLRequest(url: url)
        req.setValue("Bearer " + tok, forHTTPHeaderField: "Authorization")
        req.timeoutInterval = 15
        URLSession.shared.dataTask(with: req) { data, _, _ in
            guard let data = data,
                  let arr = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else { return }
            var out: [[String: Any]] = []
            var outT: [[String: Any]] = []
            let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"
            let cal = Calendar.current
            let tmrDate = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: Date()))!
            let tmr = df.string(from: tmrDate)
            let todayISO = df.string(from: Date())
            for t in arr {
                let content = (t["content"] as? String) ?? ""
                if content.isEmpty { continue }
                let due = String((((t["due"] as? [String: Any])?["date"] as? String) ?? "").prefix(10))
                var row: [String: Any] = ["src": "TODOIST", "text": content, "due": due]
                if let dd = df.date(from: due) { row["due_pretty"] = self.prettyDue(dd) }
                if due == tmr { outT.append(row) } else if due.isEmpty || due <= todayISO { out.append(row) }
            }
            let capToday = Array(out.prefix(4))
            let capTmr = Array(outT.prefix(4))
            DispatchQueue.main.async {
                self.todoistToday = capToday
                self.todoistTomorrow = capTmr
                self.render(self.lastPayload)
            }
        }.resume()
    }

    func textView(_ textView: NSTextView, clickedOnLink link: Any, at charIndex: Int) -> Bool {
        if let s = link as? String, let u = URL(string: s) { NSWorkspace.shared.open(u); return true }
        if let u = link as? URL { NSWorkspace.shared.open(u); return true }
        return false
    }

    func minutes(_ hhmm: String) -> Int {
        let p = hhmm.split(separator: ":")
        guard p.count == 2, let h = Int(p[0]), let m = Int(p[1]) else { return 0 }
        return h * 60 + m
    }

    func render(_ d: [String: Any]) {
        let out = NSMutableAttributedString()
        let meetings: [[String: Any]] = showTomorrow ? ekTomorrow : (ekMeetings ?? (d["meetings"] as? [[String: Any]]) ?? [])
        let todos = showTomorrow ? ((d["todos_tomorrow"] as? [[String: Any]]) ?? [])
                                 : ((d["todos"] as? [[String: Any]]) ?? [])

        func header(_ s: String) {
            let p = NSMutableParagraphStyle()
            p.paragraphSpacingBefore = out.length == 0 ? 0 : 12
            p.paragraphSpacing = 4
            out.append(NSAttributedString(string: s + "\n", attributes: [
                .font: NSFont.systemFont(ofSize: 13, weight: .heavy),
                .foregroundColor: NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.05, alpha: 0.8),
                .kern: 1.4,
                .paragraphStyle: p]))
        }

        func line(_ parts: [(String, [NSAttributedString.Key: Any])]) {
            let p = NSMutableParagraphStyle()
            p.paragraphSpacing = 3
            p.lineBreakMode = .byWordWrapping
            for (s, a) in parts {
                var attrs = a
                attrs[.paragraphStyle] = p
                out.append(NSAttributedString(string: s, attributes: attrs))
            }
            out.append(NSAttributedString(string: "\n", attributes: [.paragraphStyle: p]))
        }

        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 16, weight: .semibold), .foregroundColor: INK]
        let conflictFont = NSFont.systemFont(ofSize: 16, weight: .heavy)

        // meetings
        header("\(showTomorrow ? "TOMORROW" : "TODAY") — \(meetings.count) MEETING\(meetings.count == 1 ? "" : "S")")
        if meetings.isEmpty {
            line([("Nothing on the calendar.", [.font: NSFont.systemFont(ofSize: 16, weight: .regular), .foregroundColor: DIM])])
        }
        // where the current time falls in today's list
        var insertAt = -1
        if !showTomorrow {
            let nf = DateFormatter(); nf.dateFormat = "HH:mm"
            let nowStr = nf.string(from: Date())
            let nowMin = minutes(nowStr)
            insertAt = meetings.count
            for (i, m) in meetings.enumerated() {
                if minutes((m["time"] as? String) ?? "00:00") > nowMin { insertAt = i; break }
            }
        }
        for (i, m) in meetings.enumerated() {
            if i == insertAt {
                let nf = DateFormatter(); nf.dateFormat = "HH:mm"
                let dashes = String(repeating: "─", count: max(6, Int((w - 150) / 7)))
                line([("▶ NOW " + nf.string(from: Date()) + " ", [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .heavy), .foregroundColor: RED]),
                      (dashes, [.font: NSFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: RED])])
            }
            let title = (m["title"] as? String) ?? ""
            let time = (m["time"] as? String) ?? ""
            let tag = (m["cal"] as? String) ?? ""
            let live = (m["live"] as? Bool) ?? false
            let past = (m["past"] as? Bool) ?? false
            let conflict = (m["conflict"] as? Bool) ?? false
            let link = (m["link"] as? String) ?? ""
            var tt: [NSAttributedString.Key: Any] = base
            var tb: [NSAttributedString.Key: Any] = base
            if past {
                tt[.foregroundColor] = NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.05, alpha: 0.42)
                tb[.foregroundColor] = NSColor(calibratedRed: 0.09, green: 0.09, blue: 0.05, alpha: 0.42)
            }
            if live { tt[.foregroundColor] = RED }
            if conflict {
                tt[.foregroundColor] = RED; tb[.foregroundColor] = RED
                tt[.font] = conflictFont; tb[.font] = conflictFont
            }
            tt[.font] = NSFont.monospacedDigitSystemFont(ofSize: 16, weight: conflict ? .heavy : .bold)
            if !link.isEmpty { tt[.link] = link; tb[.link] = link }
            line([(time + " ", tt),
                  (live ? "● " : "  ", [.font: NSFont.systemFont(ofSize: 13, weight: .bold), .foregroundColor: RED]),
                  (title + " ", tb),
                  (tag, [.font: NSFont.systemFont(ofSize: 12, weight: .heavy), .foregroundColor: tagColor(tag)])])
        }
        if !showTomorrow && insertAt == meetings.count && !meetings.isEmpty {
            let nf = DateFormatter(); nf.dateFormat = "HH:mm"
            let dashes = String(repeating: "─", count: max(6, Int((w - 150) / 7)))
            line([("▶ NOW " + nf.string(from: Date()) + " ", [.font: NSFont.monospacedDigitSystemFont(ofSize: 13, weight: .heavy), .foregroundColor: RED]),
                  (dashes, [.font: NSFont.systemFont(ofSize: 11, weight: .bold), .foregroundColor: RED])])
        }

        // todos
        var allTodos: [[String: Any]] = []
        if (settings["reminders"] as? Bool) ?? true {
            allTodos.append(contentsOf: showTomorrow ? ekRemindersTomorrow : ekReminders)
        }
        allTodos.append(contentsOf: showTomorrow ? todoistTomorrow : todoistToday)
        allTodos.append(contentsOf: todos)
        let todosShown = allTodos
        header("BIG TODOS — \(todosShown.count)")
        if todosShown.isEmpty {
            line([("Nothing pinned.", [.font: NSFont.systemFont(ofSize: 16, weight: .regular), .foregroundColor: DIM])])
        }
        for t in todosShown {
            let src = (t["src"] as? String) ?? ""
            let txt = (t["text"] as? String) ?? ""
            let due = (t["due_pretty"] as? String) ?? ""
            let link = (t["link"] as? String) ?? ""
            var parts: [(String, [NSAttributedString.Key: Any])] = []
            parts.append(("• ", [.font: NSFont.systemFont(ofSize: 18, weight: .heavy), .foregroundColor: INK]))
            parts.append(("[\(src)] ", [.font: NSFont.systemFont(ofSize: 12, weight: .heavy), .foregroundColor: tagColor(src)]))
            var ta: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 16, weight: .semibold), .foregroundColor: INK]
            if !link.isEmpty { ta[.link] = link }
            parts.append((txt, ta))
            if !due.isEmpty {
                let late = due.contains("late") || due == "today"
                parts.append(("  · " + due, [.font: NSFont.systemFont(ofSize: 14, weight: .bold),
                                             .foregroundColor: late ? RED : DIM]))
            }
            line(parts)
        }

        text.textStorage?.setAttributedString(out)
        rewrap()
        layout()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            guard let self = self else { return }
            self.rewrap()
            self.layout()
        }
        stamp.stringValue = "Above All Else · data \((d["generated"] as? String) ?? "") · right-click for background"
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
