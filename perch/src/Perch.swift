// ============================================================================
//  Perch — the Dock on every display
//  Version 1.0
//
//  WHAT IT DOES
//    macOS only ever draws ONE Dock, on ONE screen. Perch puts a copy of that
//    Dock — same apps, same order — along the bottom of every OTHER screen.
//    Your real Dock is left completely alone; this just fills the gaps.
//
//  HOW IT WORKS
//    * Reads your pinned apps straight out of the real Dock's own settings
//      (com.apple.dock -> persistent-apps), so the copy always matches it.
//      Add an app to your real Dock and Perch picks it up automatically.
//    * Adds Finder and the Trash itself, because macOS draws those two
//      whatever the pinned list says.
//    * Finds which screen currently owns the real Dock and skips that one.
//    * Draws a floating bar on every other screen, with hover magnification.
//    * Clicking an icon launches the app, or brings it to the front.
//    * Right-click the bar for a menu (size, rebuild, quit).
//    * Re-reads everything whenever displays change, and every 5 seconds.
//
//  Note: if "Displays have separate Spaces" is turned on, macOS already gives
//  every display its own Dock — turn that on instead, Perch is for the setup
//  where there is one shared Space and one Dock.
// ============================================================================
import AppKit
import CoreGraphics
import Foundation

// ---------------------------------------------------------------- preferences

/// Read a value straight out of another app's preferences (the real Dock's).
func dockPref(_ key: String) -> Any? {
    CFPreferencesCopyAppValue(key as CFString, "com.apple.dock" as CFString)
}

/// The apps pinned in the real Dock, in order.
func pinnedAppURLs() -> [URL] {
    guard let raw = dockPref("persistent-apps") as? [Any] else { return [] }
    var urls: [URL] = []
    for entry in raw {
        guard let dict = entry as? [String: Any],
              let tile = dict["tile-data"] as? [String: Any],
              let fileData = tile["file-data"] as? [String: Any],
              let str = fileData["_CFURLString"] as? String,
              let url = URL(string: str)
        else { continue }

        // Skip anything that has moved or been deleted. A pinned app whose file
        // is gone would otherwise draw as a blank or generic slot — and if it
        // is gone from the real Dock, it is gone here too, for the same reason.
        guard FileManager.default.fileExists(atPath: url.path) else { continue }

        urls.append(url)
    }
    return urls
}

/// The folders and stacks pinned on the right of the real Dock, in order
/// (com.apple.dock -> persistent-others). The real Dock draws these after a
/// divider, to the right of the apps, so the clone does the same.
func pinnedOtherURLs() -> [URL] {
    guard let raw = dockPref("persistent-others") as? [Any] else { return [] }
    var urls: [URL] = []
    for entry in raw {
        guard let dict = entry as? [String: Any],
              let type = dict["tile-type"] as? String, type == "directory-tile",
              let tile = dict["tile-data"] as? [String: Any],
              let fileData = tile["file-data"] as? [String: Any],
              let str = fileData["_CFURLString"] as? String,
              let url = URL(string: str)
        else { continue }

        // Same rule as the apps: a folder that has gone away is not drawn.
        guard FileManager.default.fileExists(atPath: url.path) else { continue }
        urls.append(url)
    }
    return urls
}

/// Finder is the one app macOS keeps in the Dock whatever the pinned list says,
/// so the copy puts it there itself instead of trusting the plist.
let finderBundleID = "com.apple.finder"
let finderURL = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")

/// The Trash is not a pinned app either — macOS draws it at the end of the real
/// Dock whatever the pinned list says, which is why it never appears in
/// `persistent-apps`. Same deal here: the clone always puts it last.
let trashURL = URL(fileURLWithPath: NSHomeDirectory() + "/.Trash")

/// Whether the Trash has anything in it. Straight from the real Dock's own
/// preference — that is what decides which of the two icons the Dock draws.
func trashIsFull() -> Bool {
    (dockPref("trash-full") as? NSNumber)?.boolValue ?? false
}

/// The Dock's own Trash artwork, so the clone's trash can is the same picture
/// the real Dock would draw. The "s-" files are the current ones on this macOS;
/// the plain names are the older artwork, kept as a fallback. The "@2x" files
/// are 256 px for a 128 pt tile, so the size is halved — otherwise the icon is
/// treated as a giant 256 pt image and comes out soft.
func trashIcon(full: Bool) -> NSImage {
    let base = "/System/Library/CoreServices/Dock.app/Contents/Resources/"
    let stem = full ? "trashfull2" : "trashempty2"
    for name in ["s-" + stem + "@2x.png", stem + "@2x.png",
                 "s-" + stem + ".png", stem + ".png"] {
        if let img = NSImage(contentsOfFile: base + name) {
            if name.hasSuffix("@2x.png") { img.size = NSSize(width: 128, height: 128) }
            return img
        }
    }
    return NSWorkspace.shared.icon(forFile: trashURL.path)
}

/// Whether Finder has a window open right now. Finder is always running, so
/// "is it running" would light the dot under it permanently; the real Dock only
/// shows the dot while a Finder window is actually open.
var finderHasWindows = false

func finderWindowCount() -> Int {
    guard let list = CGWindowListCopyWindowInfo(
        [.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
    else { return 0 }

    var n = 0
    for w in list {
        guard (w[kCGWindowOwnerName as String] as? String) == "Finder",
              (w[kCGWindowLayer as String] as? Int) == 0,
              let b = w[kCGWindowBounds as String] as? [String: Any],
              let h = b["Height"] as? CGFloat, h > 60
        else { continue }
        n += 1
    }
    return n
}

/// What clicking Finder in the real Dock does: bring Finder forward, and open a
/// window if there isn't one already.
func activateFinder() {
    if finderWindowCount() == 0 {
        NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser)
    }
    NSRunningApplication
        .runningApplications(withBundleIdentifier: finderBundleID)
        .first?
        .activate(options: [.activateAllWindows])
}

/// The icon size the real Dock is set to.
func realDockTileSize() -> CGFloat {
    let n = (dockPref("tilesize") as? NSNumber)?.doubleValue ?? 64
    return CGFloat(n)
}

// ------------------------------------------------------------------- geometry

/// Which screen is currently showing the real Dock?
func screenOwningRealDock() -> CGDirectDisplayID? {
    guard let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID)
            as? [[String: Any]] else { return nil }

    for w in list {
        guard (w[kCGWindowOwnerName as String] as? String) == "Dock",
              (w[kCGWindowLayer as String] as? Int) == 20,
              let b = w[kCGWindowBounds as String] as? [String: Any],
              let x = b["X"] as? CGFloat, let y = b["Y"] as? CGFloat,
              let wd = b["Width"] as? CGFloat, let ht = b["Height"] as? CGFloat
        else { continue }

        let dockWindow = CGRect(x: x, y: y, width: wd, height: ht)

        // The Dock's window is sized to exactly one whole screen. Find it.
        for id in activeDisplayIDs() {
            let bounds = CGDisplayBounds(id)
            if bounds.equalTo(dockWindow) { return id }
        }
        // Fallback: whichever screen contains the middle of that window.
        let centre = CGPoint(x: dockWindow.midX, y: dockWindow.midY)
        for id in activeDisplayIDs() where CGDisplayBounds(id).contains(centre) {
            return id
        }
    }
    return nil
}

func activeDisplayIDs() -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetActiveDisplayList(count, &ids, &count)
    return ids
}

func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
    screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
}

// ------------------------------------------------------------------ the bar

struct BarItem {
    let url: URL
    let icon: NSImage
    let bundleID: String?
    var isTrash: Bool = false
    var isFolder: Bool = false
}

final class BarView: NSView {
    var items: [BarItem] = []
    var iconSize: CGFloat = 52
    var spacing: CGFloat = 12
    var padding: CGFloat = 12
    var magnification: CGFloat = 1.30
    private var hovered: Int?

    /// Bundle identifiers and file paths of the apps that are open right now,
    /// so we can put a dot under them the way the real Dock does. Paths are
    /// needed as well as identifiers because iOS apps running on Apple silicon
    /// have no readable Contents/Info.plist, so they report no bundle id.
    var runningBundleIDs: Set<String> = []
    var runningPaths: Set<String> = []

    private func isRunning(_ item: BarItem) -> Bool {
        if item.bundleID == finderBundleID { return finderHasWindows }
        if let b = item.bundleID, runningBundleIDs.contains(b) { return true }
        return runningPaths.contains(item.url.standardizedFileURL.path)
    }

    /// The icons rest centred in the bar, and grow upwards from there until a
    /// magnified one just fills the bar. Resting state looks balanced, hovered
    /// state fills the space — and the window is still exactly the bar.
    private var bottomInset: CGFloat { (bounds.height - iconSize) / 2 }

    override var isFlipped: Bool { false }

    /// How much each icon grows. The one under the mouse grows most, its
    /// immediate neighbours less, and one further out a little — the fan.
    private func scaleFactors() -> [CGFloat] {
        var s = [CGFloat](repeating: 1, count: items.count)
        guard let h = hovered else { return s }
        let extra = magnification - 1
        for i in items.indices {
            switch abs(i - h) {
            case 0:  s[i] = 1 + extra
            case 1:  s[i] = 1 + extra * 0.46
            case 2:  s[i] = 1 + extra * 0.15
            default: s[i] = 1
            }
        }
        return s
    }

    /// Where every icon goes. The row is sized to fit the bar exactly: as the
    /// icons grow the gaps between them shrink, so the bar itself never has to
    /// widen and nothing spills off the edge of the window.
    private func layoutFrames() -> [NSRect] {
        guard !items.isEmpty else { return [] }
        let sizes = scaleFactors().map { iconSize * $0 }
        let n = items.count
        let inner = max(1, bounds.width - padding * 2)
        let total = sizes.reduce(0, +)

        var gap = spacing
        if n > 1 {
            gap = (inner - total) / CGFloat(n - 1)
            if gap < 2 { gap = 2 }
        }

        let bottom = bounds.minY + bottomInset
        var x = bounds.minX + padding
        var frames: [NSRect] = []
        for i in 0..<n {
            frames.append(NSRect(x: x, y: bottom, width: sizes[i], height: sizes[i]))
            x += sizes[i] + gap
        }

        // keep the row centred in the bar
        if let first = frames.first, let last = frames.last, first.minX < last.maxX {
            let shift = bounds.midX - (first.minX + last.maxX) / 2
            frames = frames.map { $0.offsetBy(dx: shift, dy: 0) }
        }
        return frames
    }

    /// Which icon the mouse is over. Deliberately uses equal-width slots rather
    /// than the drawn frames, so the target under the cursor never moves while
    /// the icons are magnifying — otherwise it flickers between neighbours.
    func indexAt(_ point: NSPoint) -> Int? {
        let n = items.count
        guard n > 0 else { return nil }
        guard point.y >= bounds.minY - 4, point.y <= bounds.maxY + 8 else { return nil }

        let inner = bounds.width - padding * 2
        let rel = point.x - (bounds.minX + padding)
        guard rel >= 0, rel < inner else { return nil }

        return min(n - 1, max(0, Int(rel / (inner / CGFloat(n)))))
    }

    override func draw(_ dirtyRect: NSRect) {
        // soft dark rounded background, like a dock
        let radius = bounds.height * 0.28
        let bg = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        NSColor(calibratedWhite: 0.08, alpha: 0.34).setFill()
        bg.fill()

        let stroke = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5),
                                  xRadius: radius, yRadius: radius)
        NSColor(calibratedWhite: 1.0, alpha: 0.12).setStroke()
        stroke.lineWidth = 1
        stroke.stroke()

        NSGraphicsContext.current?.imageInterpolation = .high
        let frames = layoutFrames()
        for (i, item) in items.enumerated() where i < frames.count {
            // The real Dock puts a thin vertical line between the apps and the
            // folders. Draw one just left of the first folder tile.
            if item.isFolder && (i == 0 || !items[i - 1].isFolder) {
                let dx = max(7, spacing * 0.75)
                let line = NSBezierPath()
                line.move(to: NSPoint(x: frames[i].minX - dx, y: bounds.minY + bottomInset * 0.55))
                line.line(to: NSPoint(x: frames[i].minX - dx, y: bounds.maxY - bottomInset * 0.55))
                NSColor(calibratedWhite: 1.0, alpha: 0.28).setStroke()
                line.lineWidth = 1
                line.stroke()
            }
            if hovered == i {
                NSColor(calibratedWhite: 1.0, alpha: 0.22).setFill()
                NSBezierPath(roundedRect: frames[i].insetBy(dx: -4, dy: -4),
                             xRadius: 14, yRadius: 14).fill()
            }
            item.icon.draw(in: frames[i], from: .zero, operation: .sourceOver, fraction: 1.0)

            // A dot underneath, so you can see at a glance what is already open.
            if isRunning(item) {
                let r: CGFloat = 2.4
                let cy = bounds.minY + max(5, bottomInset * 0.45)
                NSColor(calibratedWhite: 1.0, alpha: 0.85).setFill()
                NSBezierPath(ovalIn: NSRect(x: frames[i].midX - r, y: cy - r,
                                            width: r * 2, height: r * 2)).fill()
            }
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self, userInfo: nil))
    }

    override func mouseMoved(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let h = indexAt(p)
        if h != hovered { hovered = h; needsDisplay = true }
    }

    override func mouseExited(with event: NSEvent) {
        if hovered != nil { hovered = nil; needsDisplay = true }
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        guard let i = indexAt(p) else { return }
        let item = items[i]
        if item.isTrash {
            // Same as clicking the real Trash: open it in Finder.
            NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: trashURL.path)
            return
        }
        if item.bundleID == finderBundleID { activateFinder(); return }
        if item.isFolder {
            // Same as clicking a folder tile in the real Dock: show it in Finder.
            NSWorkspace.shared.open(item.url)
            return
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: item.url, configuration: config) { _, _ in }
    }

    override func rightMouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let menu = NSMenu()
        let delegate = NSApp.delegate as? AppDelegate

        if let i = indexAt(p), i < items.count {
            // ---- right-clicked an app: same things the real Dock offers ----
            let item = items[i]
            let name = item.url.deletingPathExtension().lastPathComponent
            let isRunning = item.bundleID.map { runningBundleIDs.contains($0) } ?? false
            delegate?.pendingURL = item.url
            delegate?.pendingBundleID = item.bundleID

            let label = menu.addItem(withTitle: name, action: nil, keyEquivalent: "")
            label.isEnabled = false
            menu.addItem(.separator())
            menu.addItem(withTitle: "Open", action: #selector(AppDelegate.openPendingApp),
                         keyEquivalent: "").target = delegate
            menu.addItem(withTitle: "Show in Finder", action: #selector(AppDelegate.revealPendingApp),
                         keyEquivalent: "").target = delegate
            // No quitting Finder — the real Dock doesn't offer it either.
            if isRunning && item.bundleID != finderBundleID {
                menu.addItem(.separator())
                menu.addItem(withTitle: "Quit \(name)", action: #selector(AppDelegate.quitPendingApp),
                             keyEquivalent: "").target = delegate
            }
        } else {
            // ---- right-clicked the bar itself: settings ----
            menu.addItem(withTitle: "Bigger icons", action: #selector(AppDelegate.iconsBigger),
                         keyEquivalent: "").target = delegate
            menu.addItem(withTitle: "Smaller icons", action: #selector(AppDelegate.iconsSmaller),
                         keyEquivalent: "").target = delegate
            menu.addItem(withTitle: "Default size", action: #selector(AppDelegate.iconsDefaultSize),
                         keyEquivalent: "").target = delegate
            menu.addItem(.separator())
            menu.addItem(withTitle: "Rebuild now", action: #selector(AppDelegate.rebuildNow),
                         keyEquivalent: "").target = delegate
            menu.addItem(.separator())
            menu.addItem(withTitle: "Licence…", action: #selector(AppDelegate.showLicence),
                         keyEquivalent: "").target = delegate
            menu.addItem(.separator())
            menu.addItem(withTitle: "Quit Perch",
                         action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
        }

        NSMenu.popUpContextMenu(menu, with: event, for: self)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class BarPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

// ------------------------------------------------------------------ the app

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panels: [BarPanel] = []
    private var lastSignature = ""
    private var timer: Timer?
    private var runningBundleIDs: Set<String> = []
    private var runningPaths: Set<String> = []
    private var lastFinderWindows = -1

    /// Set by the bar just before it opens an app's right-click menu.
    var pendingURL: URL?
    var pendingBundleID: String?

    /// How much bigger or smaller he wants the icons than the default fit.
    /// Kept in a tiny settings file so it survives restarts.
    private var userScale: CGFloat = 1.0

    private var settingsDir: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Perch", isDirectory: true)
    }
    private var settingsFile: URL { settingsDir.appendingPathComponent("settings.json") }

    private func loadSettings() {
        guard let data = try? Data(contentsOf: settingsFile),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let s = obj["iconScale"] as? Double
        else { return }
        userScale = CGFloat(min(max(s, 0.5), 2.5))
    }

    private func saveSettings() {
        try? FileManager.default.createDirectory(at: settingsDir, withIntermediateDirectories: true)
        let obj: [String: Any] = ["iconScale": Double(userScale)]
        if let data = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted]) {
            try? data.write(to: settingsFile)
        }
    }

    @objc func showLicence() { LicenceGate.showStatus() }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        LicenceGate.startup()
        loadSettings()
        refreshRunningApps()

        NotificationCenter.default.addObserver(
            self, selector: #selector(rebuildNow),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)

        // The dots under open apps should appear the moment something launches
        // or quits, not on the next poll.
        let workspaceCentre = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification,
                     NSWorkspace.didTerminateApplicationNotification] {
            workspaceCentre.addObserver(self, selector: #selector(appStateChanged(_:)),
                                        name: name, object: nil)
        }

        rebuild()

        // Re-check regularly: catches the real Dock moving, new apps pinned,
        // a monitor being plugged in, the lid opening, etc.
        timer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            self?.rebuild()
            self?.refreshRunningApps()
        }
    }

    @objc func rebuildNow() { rebuild(force: true) }

    @objc private func appStateChanged(_ note: Notification) { refreshRunningApps() }

    /// Which apps are open right now. Cheap, and only repaints when it changes.
    private func refreshRunningApps() {
        var ids = Set<String>()
        var paths = Set<String>()
        for running in NSWorkspace.shared.runningApplications {
            if let b = running.bundleIdentifier { ids.insert(b) }
            if let u = running.bundleURL { paths.insert(u.standardizedFileURL.path) }
        }
        let windows = finderWindowCount()
        guard ids != runningBundleIDs || paths != runningPaths || windows != lastFinderWindows
        else { return }
        lastFinderWindows = windows
        finderHasWindows = windows > 0
        runningBundleIDs = ids
        runningPaths = paths
        for panel in panels {
            if let view = panel.contentView as? BarView {
                view.runningBundleIDs = ids
                view.runningPaths = paths
                view.needsDisplay = true
            }
        }
    }

    // ----------------------------------------------------------- bar menu

    @objc func iconsBigger()      { setScale(userScale * 1.15) }
    @objc func iconsSmaller()     { setScale(userScale / 1.15) }
    @objc func iconsDefaultSize() { setScale(1.0) }

    private func setScale(_ s: CGFloat) {
        userScale = min(max(s, 0.6), 2.5)
        saveSettings()
        rebuild(force: true)
    }

    // ---------------------------------------------------------- icon menu

    @objc func openPendingApp() {
        guard let url = pendingURL else { return }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        NSWorkspace.shared.openApplication(at: url, configuration: config) { _, _ in }
    }

    @objc func revealPendingApp() {
        guard let url = pendingURL else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc func quitPendingApp() {
        guard let target = pendingBundleID else { return }
        for running in NSWorkspace.shared.runningApplications
        where running.bundleIdentifier == target {
            running.terminate()
        }
    }

    private func rebuild(force: Bool = false) {
        var urls = pinnedAppURLs()
        // macOS draws Finder as the first tile regardless of the pinned list, so
        // the clone leads with it too — unless it is ever pinned for real, in
        // which case the pinned entry wins and we do not double it up.
        if !urls.contains(where: { $0.standardizedFileURL.path == finderURL.path }) {
            urls.insert(finderURL, at: 0)
        }
        // The folders and stacks on the right of the real Dock go here, after
        // the apps — the real Dock always draws them in that order.
        let others = pinnedOtherURLs()
        urls.append(contentsOf: others)
        // Which tiles are folders to open, rather than apps to launch. Decided
        // by where the tile came from, not by "is it a directory" — an app is
        // a directory too.
        let folderPaths = Set(others.map { $0.standardizedFileURL.path })
        // The Trash goes on the end, where the real Dock keeps it.
        if !urls.contains(where: { $0.standardizedFileURL.path == trashURL.path }) {
            urls.append(trashURL)
        }
        let owner = screenOwningRealDock()

        // trashIsFull() is in the signature so the can changes from empty to
        // full the moment the real Dock's does, instead of on the next restart.
        let signature = urls.map(\.path).joined(separator: "|")
            + "#trash" + (trashIsFull() ? "1" : "0")
            + "#" + String(describing: owner)
            + "#" + String(describing: realDockTileSize())
            + "#" + String(describing: userScale)
            + "#" + NSScreen.screens.map { NSStringFromRect($0.frame) }.joined(separator: ",")

        if !force && signature == lastSignature { return }
        lastSignature = signature

        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()

        guard !urls.isEmpty else { return }

        let padding: CGFloat = 12
        let count = CGFloat(urls.count)
        let magnification: CGFloat = 1.30

        // Start from a size matching his real Dock, then shrink until the whole
        // set fits on his narrowest screen — exactly what the real Dock does
        // when you pin more apps than will fit.
        let narrowest = (NSScreen.screens.map { $0.frame.width }.min() ?? 1920) - 20
        func barWidth(for icon: CGFloat) -> CGFloat {
            let sp = max(4, icon * 0.18)
            return count * (icon + sp) - sp + padding * 2
        }
        var iconSize = max(36, min(realDockTileSize() * 0.52, 72)) * userScale
        while iconSize > 16 && barWidth(for: iconSize) > narrowest { iconSize -= 1 }
        let spacing = max(4, iconSize * 0.18)

        // The bar is taller than the resting icons so there is room for them to
        // grow upwards on hover without the window needing to be any bigger.
        // That matters: anywhere the window covers is somewhere you cannot
        // click, so the window is exactly the bar and nothing more.
        let barHeight = iconSize * magnification + 18

        let items: [BarItem] = urls.compactMap { url in
            let isTrash = url.standardizedFileURL.path == trashURL.standardizedFileURL.path
            let isFolder = folderPaths.contains(url.standardizedFileURL.path)
            let icon = isTrash
                ? trashIcon(full: trashIsFull())
                : NSWorkspace.shared.icon(forFile: url.path)
            icon.size = NSSize(width: iconSize, height: iconSize)
            return BarItem(url: url, icon: icon,
                           bundleID: Bundle(url: url)?.bundleIdentifier,
                           isTrash: isTrash, isFolder: isFolder)
        }
        guard !items.isEmpty else { return }

        for screen in NSScreen.screens {
            if let id = displayID(of: screen), let owner, id == owner { continue }

            let width = min(barWidth(for: iconSize), screen.frame.width - 20)
            let height = barHeight

            let frame = NSRect(
                x: screen.frame.minX + (screen.frame.width - width) / 2,
                y: screen.frame.minY + 10,
                width: width, height: height)

            let panel = BarPanel(contentRect: frame,
                                 styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
            panel.isFloatingPanel = true
            panel.becomesKeyOnlyIfNeeded = true
            panel.hidesOnDeactivate = false
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            panel.ignoresMouseEvents = false

            let view = BarView(frame: NSRect(origin: .zero, size: frame.size))
            view.items = items
            view.iconSize = iconSize
            view.spacing = spacing
            view.padding = padding
            view.magnification = magnification
            view.runningBundleIDs = runningBundleIDs
            view.runningPaths = runningPaths
            panel.contentView = view
            panel.orderFrontRegardless()

            panels.append(panel)
        }
    }
}

// ---- diagnostics -----------------------------------------------------------
// `Perch --list` prints exactly what the Perch bar is about to draw, in order,
// and exits. Handy for checking the bar matches the real Dock without having to
// squint at a screen.
if CommandLine.arguments.contains("--list") {
    var urls = pinnedAppURLs()
    if !urls.contains(where: { $0.standardizedFileURL.path == finderURL.path }) {
        urls.insert(finderURL, at: 0)
    }
    urls.append(contentsOf: pinnedOtherURLs())
    let folderPaths = Set(pinnedOtherURLs().map { $0.standardizedFileURL.path })
    if !urls.contains(where: { $0.standardizedFileURL.path == trashURL.path }) {
        urls.append(trashURL)
    }
    print("\(urls.count) items")
    for (i, u) in urls.enumerated() {
        var tag = ""
        if u.standardizedFileURL.path == trashURL.path {
            tag = "   (Trash, \(trashIsFull() ? "full" : "empty"))"
        } else if folderPaths.contains(u.standardizedFileURL.path) {
            tag = "   (Folder)"
        }
        print(String(format: "  %2d. %@%@", i, u.path, tag))
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
