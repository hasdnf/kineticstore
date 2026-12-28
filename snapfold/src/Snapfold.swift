// ============================================================================
//  Snapfold — window snap zones for every display
//  Version 1.0
//
//  WHAT IT DOES
//    Splits every display into snap areas and fits the front window into the
//    one you pick:
//        halves          left/right, top/bottom
//        quarters        the four corners (2 x 2)
//        vertical rows   four full-width bands, top to bottom
//
//  HOW TO USE IT
//    Keyboard (control + option):
//        arrows          left / right / top / bottom half
//        7 9 1 3         quarters, on the number pad corners
//        1 2 3 4 (shift) vertical rows, top to bottom
//        space           the zone map — click a zone with the mouse
//        return          fill / restore the window on its display
//        B               span the window across all external displays
//    Mouse:
//        drag a window to a screen edge and drop it for a half;
//        drag it into a screen corner and drop it for a quarter.
//        A blue preview shows where it will land.
//
//  NOTES
//    * Needs Accessibility permission. The first launch asks for it; the menu
//      has a "Grant Accessibility Permission…" item too.
//    * Windows sit 12 px inside the screen edges and 12 px apart.
//      Change it with:
//          defaults write com.hendrikexec.snapfold inset -int 6
//          defaults write com.hendrikexec.snapfold gap -int 6
//    * Geometry is re-read on every snap, so displays can come and go; each
//      display gets its own zones from its own frame.
//    * Log: ~/Library/Logs/Snapfold.log
// ============================================================================

import AppKit
import ApplicationServices
import AVFoundation
import Carbon.HIToolbox

// ---------------------------------------------------------------- settings

func prefCGFloat(_ key: String, _ fallback: CGFloat) -> CGFloat {
    if let n = UserDefaults.standard.object(forKey: key) as? NSNumber { return CGFloat(truncating: n) }
    return fallback
}
var insetPx: CGFloat { prefCGFloat("inset", 12) }
var gapPx: CGFloat { prefCGFloat("gap", 12) }

// ---------------------------------------------------------------- logging

let snapLogPath = NSHomeDirectory() + "/Library/Logs/Snapfold.log"

func logLine(_ s: String) {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    let line = "[\(f.string(from: Date()))] \(s)\n"
    let url = URL(fileURLWithPath: snapLogPath)
    if let h = try? FileHandle(forWritingTo: url) {
        h.seekToEndOfFile()
        if let d = line.data(using: .utf8) { h.write(d) }
        try? h.close()
    } else {
        try? line.write(to: url, atomically: true, encoding: .utf8)
    }
}

// ---------------------------------------------------------------- zones

enum Zone: String, CaseIterable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case row1, row2, row3, row4

    /// Rect in Cocoa screen coordinates (origin bottom-left, as NSScreen gives
    /// visibleFrame).
    func rect(in work: CGRect, inset: CGFloat, gap: CGFloat) -> CGRect {
        let x0 = work.minX + inset
        let y0 = work.minY + inset
        let w  = work.width  - inset * 2
        let h  = work.height - inset * 2
        let colW = floor((w - gap) / 2)
        let rightW = w - colW - gap
        let rH = floor((h - gap) / 2)
        let botH = h - rH - gap
        let topY = y0 + botH + gap
        let rightX = x0 + colW + gap
        switch self {
        case .leftHalf:    return CGRect(x: x0, y: y0, width: colW, height: h)
        case .rightHalf:   return CGRect(x: rightX, y: y0, width: rightW, height: h)
        case .topHalf:     return CGRect(x: x0, y: topY, width: w, height: rH)
        case .bottomHalf:  return CGRect(x: x0, y: y0, width: w, height: botH)
        case .topLeft:     return CGRect(x: x0, y: topY, width: colW, height: rH)
        case .topRight:    return CGRect(x: rightX, y: topY, width: rightW, height: rH)
        case .bottomLeft:  return CGRect(x: x0, y: y0, width: colW, height: botH)
        case .bottomRight: return CGRect(x: rightX, y: y0, width: rightW, height: botH)
        case .row1, .row2, .row3, .row4:
            let idx: Int
            switch self {
            case .row1: idx = 0
            case .row2: idx = 1
            case .row3: idx = 2
            default:    idx = 3
            }
            let band = floor((h - gap * 3) / 4)
            let last = h - band * 3 - gap * 3
            let topEdge = y0 + h - CGFloat(idx) * (band + gap)
            let hh = idx == 3 ? last : band
            return CGRect(x: x0, y: topEdge - hh, width: w, height: hh)
        }
    }

    var title: String {
        switch self {
        case .leftHalf: "Left Half"
        case .rightHalf: "Right Half"
        case .topHalf: "Top Half"
        case .bottomHalf: "Bottom Half"
        case .topLeft: "Top-Left Quarter"
        case .topRight: "Top-Right Quarter"
        case .bottomLeft: "Bottom-Left Quarter"
        case .bottomRight: "Bottom-Right Quarter"
        case .row1: "Vertical Row 1 (top)"
        case .row2: "Vertical Row 2"
        case .row3: "Vertical Row 3"
        case .row4: "Vertical Row 4 (bottom)"
        }
    }
}

// ---------------------------------------------------------------- coordinates

func primaryScreen() -> NSScreen {
    NSScreen.screens.first { $0.frame.origin == .zero } ?? NSScreen.main ?? NSScreen.screens[0]
}

/// Cocoa (origin bottom-left) <-> CoreGraphics/Accessibility (origin top-left
/// of the primary display). The same flip does both directions.
func flipY(_ r: CGRect) -> CGRect {
    let H = primaryScreen().frame.maxY
    return CGRect(x: r.minX, y: H - r.maxY, width: r.width, height: r.height)
}

func screen(containing p: CGPoint) -> NSScreen? {
    NSScreen.screens.first { $0.frame.contains(p) }
}

func screen(forCGWindow r: CGRect) -> NSScreen? {
    let c = flipY(r)
    let centre = CGPoint(x: c.midX, y: c.midY)
    if let s = NSScreen.screens.first(where: { $0.frame.contains(centre) }) { return s }
    var best: (NSScreen, CGFloat)?
    for s in NSScreen.screens {
        let i = s.frame.intersection(c)
        let a = i.isNull ? 0 : i.width * i.height
        if best == nil || a > best!.1 { best = (s, a) }
    }
    return best?.0
}

func nearlyEqual(_ a: CGRect, _ b: CGRect, tol: CGFloat = 2) -> Bool {
    abs(a.minX - b.minX) <= tol && abs(a.minY - b.minY) <= tol &&
    abs(a.width - b.width) <= tol && abs(a.height - b.height) <= tol
}

// ---------------------------------------------------------------- AX plumbing

func axAttr(_ el: AXUIElement, _ name: String) -> CFTypeRef? {
    var v: CFTypeRef?
    let err = AXUIElementCopyAttributeValue(el, name as CFString, &v)
    return err == .success ? v : nil
}

func axPoint(_ el: AXUIElement, _ name: String) -> CGPoint? {
    guard let v = axAttr(el, name), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
    var p = CGPoint.zero
    return AXValueGetValue(v as! AXValue, .cgPoint, &p) ? p : nil
}

func axSize(_ el: AXUIElement, _ name: String) -> CGSize? {
    guard let v = axAttr(el, name), CFGetTypeID(v) == AXValueGetTypeID() else { return nil }
    var s = CGSize.zero
    return AXValueGetValue(v as! AXValue, .cgSize, &s) ? s : nil
}

func axBool(_ el: AXUIElement, _ name: String) -> Bool? {
    guard let v = axAttr(el, name) else { return nil }
    return v as? Bool
}

func axFrame(_ win: AXUIElement) -> CGRect? {
    guard let p = axPoint(win, kAXPositionAttribute as String),
          let s = axSize(win, kAXSizeAttribute as String) else { return nil }
    return CGRect(origin: p, size: s)
}

func setAXPoint(_ win: AXUIElement, _ p: CGPoint) -> Bool {
    var pt = p
    guard let v = AXValueCreate(.cgPoint, &pt) else { return false }
    return AXUIElementSetAttributeValue(win, kAXPositionAttribute as CFString, v) == .success
}

func setAXSize(_ win: AXUIElement, _ s: CGSize) -> Bool {
    var sz = s
    guard let v = AXValueCreate(.cgSize, &sz) else { return false }
    return AXUIElementSetAttributeValue(win, kAXSizeAttribute as CFString, v) == .success
}

func isFullScreen(_ win: AXUIElement) -> Bool {
    axBool(win, "AXFullScreen") ?? false
}

struct SnapTarget {
    let app: pid_t
    let window: AXUIElement
    let appName: String
}

func focusedWindow(pid: pid_t) -> AXUIElement? {
    let app = AXUIElementCreateApplication(pid)
    for attr in [kAXFocusedWindowAttribute as String, kAXMainWindowAttribute as String] {
        if let v = axAttr(app, attr), CFGetTypeID(v) == AXUIElementGetTypeID() {
            return (v as! AXUIElement)
        }
    }
    if let v = axAttr(app, kAXWindowsAttribute as String), let arr = v as? [AXUIElement], let first = arr.first {
        return first
    }
    return nil
}

var lastFrontPid: pid_t?

func targetFor(pid: pid_t) -> SnapTarget? {
    guard pid != getpid() else { return nil }
    guard let win = focusedWindow(pid: pid) else { return nil }
    let name = NSRunningApplication(processIdentifier: pid)?.localizedName ?? "pid \(pid)"
    return SnapTarget(app: pid, window: win, appName: name)
}

func frontTarget() -> SnapTarget? {
    if let a = NSWorkspace.shared.frontmostApplication, a.processIdentifier != getpid() {
        return targetFor(pid: a.processIdentifier)
    }
    if let p = lastFrontPid { return targetFor(pid: p) }
    return nil
}

@discardableResult
func ensureAccess(prompt: Bool) -> Bool {
    let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
    return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
}

func openAccessibilityPane() {
    if let u = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
        NSWorkspace.shared.open(u)
    }
}

// ---------------------------------------------------------------- moving a window

func moveWindow(_ win: AXUIElement, to target: CGRect) {
    _ = setAXPoint(win, target.origin)
    _ = setAXSize(win, target.size)
    if let f = axFrame(win), nearlyEqual(f, target) { return }

    _ = setAXSize(win, target.size)
    _ = setAXPoint(win, target.origin)
    if let f = axFrame(win), nearlyEqual(f, target) { return }

    // Some apps clamp a resize while the window hangs off the target; nudge.
    _ = setAXSize(win, CGSize(width: target.width + 1, height: target.height + 1))
    _ = setAXPoint(win, target.origin)
    _ = setAXSize(win, target.size)
}

/// Chrome clamps an AX resize to its own minimum window width (626 pt, and
/// about 958 pt while the Gemini side panel is open), so AX can leave the
/// window the right height but too wide. Chrome's AppleScript `set bounds`
/// is not clamped, so try that when AX comes back the wrong size.
func chromeBoundsFallback(_ win: AXUIElement, want r: CGRect) -> Bool {
    guard let app = NSWorkspace.shared.frontmostApplication,
          app.bundleIdentifier == "com.google.Chrome" || app.localizedName == "Google Chrome",
          let f = axFrame(win), !nearlyEqual(f, r, tol: 2) else { return false }
    let px = Int(f.minX.rounded()), py = Int(f.minY.rounded())
    let x1 = Int(r.minX.rounded()), y1 = Int(r.minY.rounded())
    let x2 = Int(r.maxX.rounded()), y2 = Int(r.maxY.rounded())
    let src = """
    tell application "Google Chrome"
        repeat with w in windows
            set b to bounds of w
            if ((item 1 of b) as integer) = \(px) and ((item 2 of b) as integer) = \(py) then
                set bounds of w to {\(x1), \(y1), \(x2), \(y2)}
                return "ok"
            end if
        end repeat
        return "no-window"
    end tell
    """
    var err: NSDictionary?
    guard let script = NSAppleScript(source: src) else { return false }
    let out = script.executeAndReturnError(&err)
    if let e = err {
        logLine("chrome bounds fallback: AppleScript error \(e)")
        return false
    }
    let ok = out.stringValue == "ok"
    logLine("chrome bounds fallback: \(out.stringValue ?? "?") -> \(String(describing: axFrame(win)))")
    return ok
}

func snap(_ zone: Zone, target: SnapTarget?, onScreen forced: NSScreen? = nil) {
    guard AXIsProcessTrusted() else {
        _ = ensureAccess(prompt: true)
        logLine("snap \(zone.rawValue) refused: Accessibility not granted")
        return
    }
    guard let t = target else {
        NSSound.beep()
        logLine("snap \(zone.rawValue): no front window")
        return
    }
    let win = t.window
    let scr = forced
        ?? axFrame(win).flatMap { screen(forCGWindow: $0) }
        ?? screen(containing: NSEvent.mouseLocation)
        ?? primaryScreen()
    let cocoa = zone.rect(in: scr.visibleFrame, inset: insetPx, gap: gapPx)
    let r = flipY(cocoa)

    if isFullScreen(win) {
        AXUIElementSetAttributeValue(win, "AXFullScreen" as CFString, kCFBooleanFalse)
        logLine("un-fullscreening \(t.appName) before snap \(zone.rawValue)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            if let fresh = focusedWindow(pid: t.app) {
                moveWindow(fresh, to: r)
                logLine("snap \(zone.rawValue) \(t.appName) on \(scr.localizedName): want \(r) got \(String(describing: axFrame(fresh)))")
                if chromeBoundsFallback(fresh, want: r) { return }
                repinSnap(fresh, to: r, appName: t.appName, zone: zone, attempt: 1)
            }
        }
        return
    }
    moveWindow(win, to: r)
    logLine("snap \(zone.rawValue) \(t.appName) on \(scr.localizedName): want \(r) got \(String(describing: axFrame(win)))")
    if chromeBoundsFallback(win, want: r) { return }
    repinSnap(win, to: r, appName: t.appName, zone: zone, attempt: 1)
}

/// Right after a window leaves full screen, Chrome ignores a resize for a
/// moment (it snaps back to its old width). Keep asking for the target frame
/// for a few seconds until the window actually takes it.
func repinSnap(_ win: AXUIElement, to r: CGRect, appName: String, zone: Zone, attempt: Int) {
    if let f = axFrame(win), nearlyEqual(f, r, tol: 2) { return }
    if attempt > 20 {
        logLine("snap \(zone.rawValue) \(appName): gave up re-pinning after \(attempt - 1) tries, window at \(String(describing: axFrame(win)))")
        return
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
        if (NSEvent.pressedMouseButtons & 1) != 0 { return }
        guard let f = axFrame(win) else { return }
        if nearlyEqual(f, r, tol: 2) { return }
        moveWindow(win, to: r)
        if let g = axFrame(win), nearlyEqual(g, r, tol: 2) {
            logLine("snap \(zone.rawValue) \(appName): re-pinned on retry \(attempt) -> \(g)")
            return
        }
        repinSnap(win, to: r, appName: appName, zone: zone, attempt: attempt + 1)
    }
}

// ---------------------------------------------------------------- hot keys

let snapHotKeySignature: OSType = 0x534E4150   // 'SNAP'

final class HotKeyCenter {
    private var handlers: [UInt32: () -> Void] = [:]
    private var refs: [EventHotKeyRef?] = []
    private var nextID: UInt32 = 1

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { (_, ev, ptr) -> OSStatus in
            guard let ptr = ptr else { return noErr }
            var hkid = EventHotKeyID()
            GetEventParameter(ev, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hkid)
            let me = Unmanaged<HotKeyCenter>.fromOpaque(ptr).takeUnretainedValue()
            me.fire(hkid.id)
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    func fire(_ id: UInt32) { handlers[id]?() }

    func add(keyCode: Int, modifiers: Int, handler: @escaping () -> Void) {
        let id = nextID
        nextID += 1
        handlers[id] = handler
        var ref: EventHotKeyRef?
        let hkID = EventHotKeyID(signature: snapHotKeySignature, id: id)
        let st = RegisterEventHotKey(UInt32(keyCode), UInt32(modifiers), hkID,
                                     GetApplicationEventTarget(), 0, &ref)
        if st != noErr { logLine("hotkey \(keyCode) register failed (\(st))") }
        refs.append(ref)
    }
}

// ---------------------------------------------------------------- the zone map (clickable overlay)

struct PickerCard {
    let title: String
    let zones: [(zone: Zone, unit: CGRect)]
}

struct CardLayout {
    let card: PickerCard
    let frame: CGRect
    let mini: CGRect
    let zones: [(zone: Zone, rect: CGRect)]
}

func cardsForScreen(_ screen: NSScreen) -> [PickerCard] {
    func u(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
        CGRect(x: x, y: y, width: w, height: h)
    }
    return [
        PickerCard(title: "Half · side by side", zones: [
            (.leftHalf, u(0, 0, 0.5, 1)),
            (.rightHalf, u(0.5, 0, 0.5, 1)),
        ]),
        PickerCard(title: "Half · stacked", zones: [
            (.topHalf, u(0, 0.5, 1, 0.5)),
            (.bottomHalf, u(0, 0, 1, 0.5)),
        ]),
        PickerCard(title: "2 up · 1 down", zones: [
            (.topLeft, u(0, 0.5, 0.5, 0.5)),
            (.topRight, u(0.5, 0.5, 0.5, 0.5)),
            (.bottomHalf, u(0, 0, 1, 0.5)),
        ]),
        PickerCard(title: "Quarters", zones: [
            (.topLeft, u(0, 0.5, 0.5, 0.5)),
            (.topRight, u(0.5, 0.5, 0.5, 0.5)),
            (.bottomLeft, u(0, 0, 0.5, 0.5)),
            (.bottomRight, u(0.5, 0, 0.5, 0.5)),
        ]),
        PickerCard(title: "4 down the vertical", zones: [
            (.row1, u(0, 0.75, 1, 0.25)),
            (.row2, u(0, 0.50, 1, 0.25)),
            (.row3, u(0, 0.25, 1, 0.25)),
            (.row4, u(0, 0, 1, 0.25)),
        ]),
    ]
}

final class PickerWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class PickerView: NSView {
    let cards: [PickerCard]
    let screenSize: CGSize
    let onPick: (Zone?) -> Void
    var layouts: [CardLayout] = []
    var hoverCard: Int? = nil
    var hoverZone: Int? = nil

    init(frame: CGRect, screenSize: CGSize, cards: [PickerCard], onPick: @escaping (Zone?) -> Void) {
        self.screenSize = screenSize
        self.cards = cards
        self.onPick = onPick
        super.init(frame: frame)
    }
    required init?(coder: NSCoder) { fatalError("not used") }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for t in trackingAreas { removeTrackingArea(t) }
        addTrackingArea(NSTrackingArea(rect: bounds,
                                       options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }

    func computeLayouts() -> [CardLayout] {
        let b = bounds
        guard !cards.isEmpty, b.width > 10 else { return [] }
        let n = cards.count
        let gap: CGFloat = 22
        let sidePad = max(30, b.width * 0.035)
        let availW = b.width - sidePad * 2
        let cardW = min(320, (availW - gap * CGFloat(n - 1)) / CGFloat(n))
        let aspect = screenSize.height / screenSize.width
        let pad: CGFloat = 14
        let titleH: CGFloat = 26
        let miniW = cardW - pad * 2
        let miniH = miniW * aspect
        let cardH = pad + titleH + miniH + pad
        let totalW = cardW * CGFloat(n) + gap * CGFloat(n - 1)
        let startX = (b.width - totalW) / 2
        let topLimit = b.height - 130
        let cardY = max(20, (topLimit - cardH) / 2)
        var out: [CardLayout] = []
        for (i, c) in cards.enumerated() {
            let cf = CGRect(x: startX + CGFloat(i) * (cardW + gap), y: cardY, width: cardW, height: cardH)
            let mini = CGRect(x: cf.minX + pad, y: cf.minY + pad, width: miniW, height: miniH)
            let zs: [(Zone, CGRect)] = c.zones.map { (zone, unit) in
                let r = CGRect(x: mini.minX + unit.minX * mini.width,
                               y: mini.minY + unit.minY * mini.height,
                               width: unit.width * mini.width,
                               height: unit.height * mini.height)
                return (zone, r.insetBy(dx: 3, dy: 3))
            }
            out.append(CardLayout(card: c, frame: cf, mini: mini, zones: zs))
        }
        return out
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(calibratedWhite: 0, alpha: 0.58).setFill()
        bounds.fill()

        let para = NSMutableParagraphStyle()
        para.alignment = .center
        let hAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 26, weight: .semibold),
            .foregroundColor: NSColor.white,
            .paragraphStyle: para,
        ]
        ("Snap to…" as NSString).draw(in: CGRect(x: 0, y: bounds.height - 92, width: bounds.width, height: 34),
                                      withAttributes: hAttrs)
        let sAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .regular),
            .foregroundColor: NSColor(calibratedWhite: 1, alpha: 0.65),
            .paragraphStyle: para,
        ]
        ("Click a zone · Esc cancels" as NSString).draw(in: CGRect(x: 0, y: bounds.height - 114, width: bounds.width, height: 20),
                                                        withAttributes: sAttrs)

        if layouts.isEmpty { layouts = computeLayouts() }
        for (ci, cl) in layouts.enumerated() {
            let cp = NSBezierPath(roundedRect: cl.frame, xRadius: 16, yRadius: 16)
            NSColor(calibratedWhite: 1, alpha: 0.08).setFill()
            cp.fill()
            NSColor(calibratedWhite: 1, alpha: 0.22).setStroke()
            cp.lineWidth = 1.2
            cp.stroke()

            let tAttrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 13, weight: .medium),
                .foregroundColor: NSColor(calibratedWhite: 1, alpha: 0.82),
            ]
            let ts = cl.card.title as NSString
            let tsize = ts.size(withAttributes: tAttrs)
            ts.draw(at: CGPoint(x: cl.frame.midX - tsize.width / 2, y: cl.mini.maxY + 5), withAttributes: tAttrs)

            let mp = NSBezierPath(roundedRect: cl.mini, xRadius: 8, yRadius: 8)
            NSColor(calibratedWhite: 0.06, alpha: 0.88).setFill()
            mp.fill()
            NSColor(calibratedWhite: 1, alpha: 0.25).setStroke()
            mp.lineWidth = 1
            mp.stroke()

            for (zi, z) in cl.zones.enumerated() {
                let isHover = (hoverCard == ci && hoverZone == zi)
                let zp = NSBezierPath(roundedRect: z.rect, xRadius: 6, yRadius: 6)
                if isHover {
                    NSColor(calibratedRed: 0.20, green: 0.50, blue: 1.0, alpha: 0.92).setFill()
                } else {
                    NSColor(calibratedWhite: 1, alpha: 0.14).setFill()
                }
                zp.fill()
                if isHover {
                    NSColor.white.setStroke()
                } else {
                    NSColor(calibratedWhite: 1, alpha: 0.45).setStroke()
                }
                zp.lineWidth = isHover ? 2 : 1
                zp.stroke()
            }
        }
    }

    private func zoneHit(at p: CGPoint) -> (Int, Int)? {
        if layouts.isEmpty { layouts = computeLayouts() }
        for (ci, cl) in layouts.enumerated() {
            for (zi, z) in cl.zones.enumerated() where z.rect.contains(p) {
                return (ci, zi)
            }
        }
        return nil
    }

    override func mouseMoved(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let hit = zoneHit(at: p)
        let hc = hit?.0
        let hz = hit?.1
        if hc != hoverCard || hz != hoverZone {
            hoverCard = hc
            hoverZone = hz
            needsDisplay = true
        }
        if hc != nil { NSCursor.pointingHand.set() } else { NSCursor.arrow.set() }
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        if let (ci, zi) = zoneHit(at: p) {
            onPick(layouts[ci].zones[zi].zone)
        }
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 {            // escape
            onPick(nil)
        } else if event.keyCode == 36 || event.keyCode == 76 {   // return / enter
            onPick(nil)
        } else {
            super.keyDown(with: event)
        }
    }
}

final class PickerController {
    private var window: PickerWindow?

    func show(on screen: NSScreen, target: SnapTarget?) {
        close()
        let cards = cardsForScreen(screen)
        let w = PickerWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        w.isOpaque = false
        w.backgroundColor = .clear
        w.hasShadow = false
        w.level = .popUpMenu
        w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        w.isReleasedWhenClosed = false
        let v = PickerView(frame: CGRect(origin: .zero, size: screen.frame.size),
                           screenSize: screen.frame.size,
                           cards: cards) { [weak self] zone in
            self?.close()
            if let z = zone, let t = target {
                snap(z, target: t, onScreen: screen)
            }
        }
        w.contentView = v
        window = w
        NSApp.activate(ignoringOtherApps: true)
        w.makeKeyAndOrderFront(nil)
        w.makeFirstResponder(v)
        logLine("zone map shown on \(screen.localizedName)")
    }

    func close() {
        window?.orderOut(nil)
        window = nil
    }
}

// ---------------------------------------------------------------- snap layouts flyout (drag to the top edge)

final class LayoutBarView: NSView {
    var cards: [PickerCard] = []
    var hoverCard: Int? = nil
    var thumbs: [CGRect] = []
    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let bg = NSBezierPath(roundedRect: bounds, xRadius: 16, yRadius: 16)
        NSColor(calibratedWhite: 0.07, alpha: 0.97).setFill()
        bg.fill()
        NSColor(calibratedWhite: 1, alpha: 0.25).setStroke()
        bg.lineWidth = 1
        bg.stroke()

        for (i, c) in cards.enumerated() where i < thumbs.count {
            let r = thumbs[i]
            let on = (hoverCard == i)
            let card = NSBezierPath(roundedRect: r, xRadius: 7, yRadius: 7)
            if on {
                NSColor(calibratedRed: 0.20, green: 0.50, blue: 1.0, alpha: 0.30).setFill()
            } else {
                NSColor(calibratedWhite: 1, alpha: 0.06).setFill()
            }
            card.fill()
            (on ? NSColor.white : NSColor(calibratedWhite: 1, alpha: 0.30)).setStroke()
            card.lineWidth = on ? 2 : 1
            card.stroke()

            for (_, unit) in c.zones {
                let zr = CGRect(x: r.minX + unit.minX * r.width,
                                y: r.minY + unit.minY * r.height,
                                width: unit.width * r.width,
                                height: unit.height * r.height).insetBy(dx: 2, dy: 2)
                let zp = NSBezierPath(roundedRect: zr, xRadius: 3, yRadius: 3)
                NSColor(calibratedWhite: 1, alpha: on ? 0.60 : 0.28).setFill()
                zp.fill()
            }
        }
    }
}

final class ZoneOverlayView: NSView {
    var zones: [(Zone, CGRect)] = []
    var highlight: Zone? = nil
    override var isOpaque: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        for (z, r) in zones {
            let on = (z == highlight)
            let p = NSBezierPath(roundedRect: r.insetBy(dx: 2, dy: 2), xRadius: 14, yRadius: 14)
            if on {
                NSColor(calibratedRed: 0.20, green: 0.50, blue: 1.0, alpha: 0.42).setFill()
            } else {
                NSColor(calibratedRed: 0.20, green: 0.50, blue: 1.0, alpha: 0.12).setFill()
            }
            p.fill()
            (on ? NSColor.white : NSColor(calibratedWhite: 1, alpha: 0.45)).setStroke()
            p.lineWidth = on ? 4 : 2
            p.stroke()
        }
    }
}

/// The bar of layout thumbnails that appears when you drag a window to the top
/// of a screen, plus the ghost zone outlines over the real screen. Neither
/// window takes mouse events — the drag watcher tracks the pointer and reports
/// which zone is under it.
final class SnapLayoutsFlyout {
    let screen: NSScreen
    let cards: [PickerCard]
    private(set) var hoverCard: Int? = nil
    private(set) var hoverZone: Zone? = nil

    private let barFrame: CGRect
    private let thumbRects: [CGRect]
    private var barWindow: NSWindow?
    private var barView: LayoutBarView?
    private var overlayWindow: NSWindow?
    private var overlayView: ZoneOverlayView?

    init(screen: NSScreen) {
        self.screen = screen
        self.cards = cardsForScreen(screen)
        let n = cards.count
        let pad: CGFloat = 12
        let gap: CGFloat = 10
        let portrait = screen.frame.height > screen.frame.width
        let thumbW: CGFloat = portrait ? 84 : 110
        let aspect = screen.frame.height / screen.frame.width
        let thumbH = round(thumbW * aspect)
        let barW = pad * 2 + CGFloat(n) * thumbW + CGFloat(n - 1) * gap
        let barH = pad * 2 + thumbH
        barFrame = CGRect(x: round(screen.frame.midX - barW / 2),
                          y: screen.frame.maxY - 18 - barH,
                          width: barW, height: barH)
        thumbRects = (0..<n).map { i in
            CGRect(x: pad + CGFloat(i) * (thumbW + gap), y: pad, width: thumbW, height: thumbH)
        }
    }

    func show() {
        // ghost zone outlines, under the bar
        let ow = NSWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        ow.isOpaque = false
        ow.backgroundColor = .clear
        ow.hasShadow = false
        ow.ignoresMouseEvents = true
        ow.level = NSWindow.Level(rawValue: NSWindow.Level.popUpMenu.rawValue - 1)
        ow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        ow.isReleasedWhenClosed = false
        let ov = ZoneOverlayView(frame: CGRect(origin: .zero, size: screen.frame.size))
        ow.contentView = ov
        ow.orderFrontRegardless()
        overlayWindow = ow
        overlayView = ov

        // the bar of thumbnails
        let bw = NSWindow(contentRect: barFrame, styleMask: [.borderless], backing: .buffered, defer: false)
        bw.isOpaque = false
        bw.backgroundColor = .clear
        bw.hasShadow = false
        bw.ignoresMouseEvents = true
        bw.level = .popUpMenu
        bw.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        bw.isReleasedWhenClosed = false
        let bv = LayoutBarView(frame: CGRect(origin: .zero, size: barFrame.size))
        bv.cards = cards
        bv.thumbs = thumbRects
        bw.contentView = bv
        bw.orderFrontRegardless()
        barWindow = bw
        barView = bv
        logLine("flyout opened on \(screen.localizedName) bar=\(barFrame) thumbs=\(thumbRects)")
    }

    /// Feed the pointer position (Cocoa screen coordinates). Returns false when
    /// the pointer has walked away without picking a layout, meaning the flyout
    /// should close.
    func pointerMoved(to p: CGPoint) -> Bool {
        if barFrame.contains(p) {
            let q = CGPoint(x: p.x - barFrame.minX, y: p.y - barFrame.minY)
            if let i = thumbRects.firstIndex(where: { $0.contains(q) }) {
                setHoverCard(i)
            }
            notePointer(p)
            return true
        }
        guard let hc = hoverCard else {
            // still near the bar / top edge: stay open; walked away: close
            notePointer(p)
            if p.y >= barFrame.minY - 16 { return true }
            logLine("flyout: pointer left at \(p), closing")
            return false
        }
        // Zone hit test with a 24 px forgiveness margin, so drifting down the
        // seam between two columns still picks the nearer one.
        let hit = cards[hc].zones.first { (zone, _) in
            zone.rect(in: screen.visibleFrame, inset: insetPx, gap: gapPx)
                .insetBy(dx: -24, dy: -24)
                .contains(p)
        }?.zone
        setHoverZone(hit)
        notePointer(p)
        return true
    }

    private var lastNote = Date.distantPast
    private var lastNotePos = CGPoint.zero
    private func notePointer(_ p: CGPoint) {
        let now = Date()
        guard now.timeIntervalSince(lastNote) > 0.35,
              hypot(p.x - lastNotePos.x, p.y - lastNotePos.y) > 12 else { return }
        lastNote = now
        lastNotePos = p
        logLine("flyout: p=\(Int(p.x)),\(Int(p.y)) card=\(hoverCard.map(String.init) ?? "-") zone=\(hoverZone?.rawValue ?? "-")")
    }

    private func setHoverCard(_ i: Int) {
        guard hoverCard != i else { return }
        hoverCard = i
        hoverZone = nil
        logLine("flyout: hover card \(i) (\(cards[i].title))")
        barView?.hoverCard = i
        barView?.needsDisplay = true
        let origin = screen.frame.origin
        overlayView?.zones = cards[i].zones.map { (zone, _) in
            let r = zone.rect(in: screen.visibleFrame, inset: insetPx, gap: gapPx)
            return (zone, CGRect(x: r.minX - origin.x, y: r.minY - origin.y, width: r.width, height: r.height))
        }
        overlayView?.highlight = nil
        overlayView?.needsDisplay = true
    }

    private func setHoverZone(_ z: Zone?) {
        guard hoverZone != z else { return }
        hoverZone = z
        logLine("flyout: hover zone \(z?.rawValue ?? "nil")")
        overlayView?.highlight = z
        overlayView?.needsDisplay = true
    }

    func close() {
        barWindow?.orderOut(nil)
        overlayWindow?.orderOut(nil)
        barWindow = nil
        overlayWindow = nil
    }
}

// ---------------------------------------------------------------- fill / restore

var fillSavedFrames: [pid_t: CGRect] = [:]

/// Toggle the front window between filling its display and its previous size.
/// This is the way back from a maximized / zoomed window on a display that has
/// no visible traffic-light buttons.
func toggleFill(_ target: SnapTarget?) {
    guard let t = target else { NSSound.beep(); return }
    let win = t.window
    guard let f = axFrame(win) else { return }
    // Full screen (a separate Space on macOS 26) has its own way back.
    if isFullScreen(win) {
        AXUIElementSetAttributeValue(win, "AXFullScreen" as CFString, kCFBooleanFalse)
        logLine("fill/restore \(t.appName): leaving full screen")
        return
    }
    let scr = screen(forCGWindow: f) ?? screen(containing: NSEvent.mouseLocation) ?? primaryScreen()
    let fill = flipY(scr.visibleFrame).insetBy(dx: insetPx, dy: insetPx)
    if nearlyEqual(f, fill, tol: 6) {
        if let prev = fillSavedFrames[t.app] {
            moveWindow(win, to: prev)
            logLine("fill/restore \(t.appName): restored \(prev)")
        } else {
            // no remembered frame: fall back to the left half
            let half = Zone.leftHalf.rect(in: scr.visibleFrame, inset: insetPx, gap: gapPx)
            moveWindow(win, to: flipY(half))
            logLine("fill/restore \(t.appName): no saved frame, left half")
        }
    } else {
        fillSavedFrames[t.app] = f
        moveWindow(win, to: fill)
        logLine("fill/restore \(t.appName): filled \(fill)") 
    }
}

// ---------------------------------------------------------------- Big TV
//
// "Big TV" is a window stretched across every external display (what
// ~/.local/bin/bigtv does from the terminal). Control-option-B does the same
// for the front window and again to put it back. While any window really does
// span the externals, a thin blue border is drawn around their outline so you
// can see Big TV is on at a glance — the border follows the window, so
// maximising the window on one display turns it off by itself.

func isBuiltinDisplay(_ s: NSScreen) -> Bool {
    let num = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID ?? 0
    return CGDisplayIsBuiltin(num) != 0
}

func externalUnionCocoa() -> CGRect? {
    let ext = NSScreen.screens.filter { !isBuiltinDisplay($0) }
    guard !ext.isEmpty else { return nil }
    var r = ext[0].frame
    for s in ext.dropFirst() { r = r.union(s.frame) }
    return r
}

var bigtvSavedFrames: [pid_t: CGRect] = [:]

func toggleBigTV(_ target: SnapTarget?) {
    guard let t = target else { NSSound.beep(); return }
    guard let union = externalUnionCocoa() else { NSSound.beep(); return }
    let span = flipY(union)
    guard let f = axFrame(t.window) else { return }
    if let saved = bigtvSavedFrames[t.app], nearlyEqual(f, span, tol: 16) {
        moveWindow(t.window, to: saved)
        logLine("bigtv \(t.appName): off -> restored \(saved)")
    } else {
        bigtvSavedFrames[t.app] = f
        moveWindow(t.window, to: span)
        logLine("bigtv \(t.appName): on -> \(span)")
    }
}

final class BigTVBorderView: NSView {
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 3, dy: 3), xRadius: 10, yRadius: 10)
        NSColor(calibratedRed: 0.20, green: 0.55, blue: 1.0, alpha: 1.0).setStroke()
        path.lineWidth = 6
        path.stroke()
    }
}

final class BigTVIndicator {
    private var window: NSWindow?
    private var timer: Timer?
    private var on = false

    func start() {
        let t = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard let union = externalUnionCocoa() else { setOn(false); return }
        let span = flipY(union)
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
        var spanning = false
        for w in list {
            guard (w[kCGWindowLayer as String] as? Int) == 0,
                  let b = w[kCGWindowBounds as String] as? [String: Any],
                  let x = b["X"] as? CGFloat, let y = b["Y"] as? CGFloat,
                  let ww = b["Width"] as? CGFloat, let hh = b["Height"] as? CGFloat else { continue }
            if abs(x - span.minX) < 24 && abs(y - span.minY) < 24 &&
               abs(ww - span.width) < 24 && abs(hh - span.height) < 24 {
                spanning = true
                break
            }
        }
        setOn(spanning, cocoa: union)
    }

    private func setOn(_ want: Bool, cocoa: CGRect = .zero) {
        if want {
            if window == nil {
                let w = NSWindow(contentRect: cocoa, styleMask: [.borderless], backing: .buffered, defer: false)
                w.isOpaque = false
                w.backgroundColor = .clear
                w.hasShadow = false
                w.ignoresMouseEvents = true
                w.level = .floating
                w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
                w.isReleasedWhenClosed = false
                w.contentView = BigTVBorderView(frame: CGRect(origin: .zero, size: cocoa.size))
                window = w
            }
            if let w = window {
                if w.frame != cocoa {
                    w.setFrame(cocoa, display: true)
                    w.contentView?.frame = CGRect(origin: .zero, size: cocoa.size)
                }
                w.orderFrontRegardless()
            }
        } else {
            window?.orderOut(nil)
        }
        if want != on {
            on = want
            logLine("bigtv border: \(want ? "on" : "off")")
        }
    }
}

// ---------------------------------------------------------------- drag to edge

final class PreviewView: NSView {
    override var isOpaque: Bool { false }
    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 2, dy: 2), xRadius: 12, yRadius: 12)
        NSColor(calibratedRed: 0.20, green: 0.50, blue: 1.0, alpha: 0.26).setFill()
        path.fill()
        NSColor(calibratedRed: 0.45, green: 0.72, blue: 1.0, alpha: 0.90).setStroke()
        path.lineWidth = 3
        path.stroke()
    }
}

func zoneAtEdge(_ p: CGPoint) -> (Zone, NSScreen)? {
    guard let s = screen(containing: p) else { return nil }
    let f = s.frame
    let band: CGFloat = 10
    let atLeft = p.x <= f.minX + band
    let atRight = p.x >= f.maxX - band
    let atTop = p.y >= f.maxY - band
    let atBottom = p.y <= f.minY + band
    if atLeft && atTop { return (.topLeft, s) }
    if atLeft && atBottom { return (.bottomLeft, s) }
    if atRight && atTop { return (.topRight, s) }
    if atRight && atBottom { return (.bottomRight, s) }
    if atLeft { return (.leftHalf, s) }
    if atRight { return (.rightHalf, s) }
    if atTop { return (.topHalf, s) }
    if atBottom { return (.bottomHalf, s) }
    return nil
}

final class DragWatcher {
    // Pointer sampled on a timer instead of an event monitor: during a window
    // drag macOS stops handing drag events to global monitors for stretches,
    // which made the flyout track the pointer only some of the time.
    private var timer: Timer?
    private var wasDown = false
    private var pressPoint: CGPoint = .zero
    private var detected = false
    private var startFrame: CGRect?
    private var target: SnapTarget?
    private var activeZone: (zone: Zone, screen: NSScreen)?
    private var flyout: SnapLayoutsFlyout?
    private var flyoutPreview: Zone? = nil
    private var preview: NSWindow?
    private var exitedFullScreen = false
    private var fullScreenExitAt: Date?
    private var fsExitLogged = false

    private let edgeBand: CGFloat = 10

    func start() {
        let t = Timer(timeInterval: 0.03, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        logLine("drag watcher timer started")
    }

    private func tick() {
        let tickStart = Date()
        tickInner()
        let dt = Date().timeIntervalSince(tickStart)
        if dt > 0.25 { logLine("slow tick \(String(format: "%.2f", dt))s") }
    }

    private var lastStateLog = Date.distantPast

    private func tickInner() {
        let down = (NSEvent.pressedMouseButtons & 1) != 0
        let p = NSEvent.mouseLocation

        if down && !wasDown {
            wasDown = true
            pressPoint = p
            detected = false
            target = nil
            startFrame = nil
            activeZone = nil
            flyout?.close()
            flyout = nil
            flyoutPreview = nil
            exitedFullScreen = false
            fullScreenExitAt = nil
            hidePreview()
            return
        }

        if down {
            if !detected {
                guard hypot(p.x - pressPoint.x, p.y - pressPoint.y) >= 4 else { return }
                // Resolve the window now rather than at mouse-down: clicking a
                // background window activates it a moment after the click.
                guard AXIsProcessTrusted(), let t = frontTarget(), let f = axFrame(t.window) else { return }
                target = t
                startFrame = f
                detected = true
                logLine("drag detected on \(t.appName) at \(p), window \(f)")
            }
            guard let t = target, let sf = startFrame else { return }
            if isFullScreen(t.window) {
                // A full-screen window cannot move, so the "has the window moved
                // yet" test below never passes. Only an edge gesture counts:
                // pull the window out of full screen and carry on from there.
                if exitedFullScreen { return }
                if let s = screen(containing: p) {
                    let f = s.frame
                    let atEdge = p.y >= f.maxY - edgeBand || p.y <= f.minY + edgeBand
                        || p.x <= f.minX + edgeBand || p.x >= f.maxX - edgeBand
                    if atEdge {
                        AXUIElementSetAttributeValue(t.window, "AXFullScreen" as CFString, kCFBooleanFalse)
                        exitedFullScreen = true
                        fullScreenExitAt = Date()
                        fsExitLogged = false
                        logLine("drag: pulling \(t.appName) out of full screen at \(p)")
                    }
                }
                return
            }
            if let ts = fullScreenExitAt {
                // Wait out the full-screen exit animation, following the window
                // as it settles back to its old frame.
                if !fsExitLogged { fsExitLogged = true; logLine("full screen exit took \(String(format: "%.2f", Date().timeIntervalSince(ts)))s") }
                if flyout == nil && activeZone == nil, let f = axFrame(t.window) { startFrame = f }
                if Date().timeIntervalSince(ts) < 0.9 { return }
                fullScreenExitAt = nil
            } else if flyout == nil && activeZone == nil && !exitedFullScreen {
                guard let f = axFrame(t.window), !nearlyEqual(f, sf, tol: 2) else { return }
            }
            if flyout == nil && Date().timeIntervalSince(lastStateLog) > 1.0 {
                lastStateLog = Date()
                let sc = screen(containing: p)
                logLine("drag state p=\(p) screen=\(sc?.localizedName ?? "nil") fs=\(isFullScreen(t.window)) exitAt=\(fullScreenExitAt != nil) sf=\(startFrame.map { "\($0.origin.x),\($0.origin.y) \($0.width)x\($0.height)" } ?? "nil")")
            }
            // flyout already up: let it track the pointer
            if let fl = flyout {
                if fl.pointerMoved(to: p) {
                    let hz = fl.hoverZone
                    if hz != flyoutPreview {
                        flyoutPreview = hz
                        if let z = hz {
                            moveWindow(t.window, to: flipY(z.rect(in: fl.screen.visibleFrame, inset: insetPx, gap: gapPx)))
                            logLine("flyout preview \(z.rawValue) on \(fl.screen.localizedName)")
                        } else if let sf = startFrame {
                            moveWindow(t.window, to: sf)
                            logLine("flyout preview cleared")
                        }
                    }
                    // Hold the window in the previewed zone while the pointer
                    // is still down and the drag would otherwise move it.
                    if let z = hz {
                        let want = flipY(z.rect(in: fl.screen.visibleFrame, inset: insetPx, gap: gapPx))
                        if let f = axFrame(t.window), !nearlyEqual(f, want, tol: 2) {
                            moveWindow(t.window, to: want)
                        }
                    }
                    return
                }
                // Pointer walked away from the flyout entirely: put the window
                // back where the drag started before closing.
                if flyoutPreview != nil, let sf = startFrame {
                    moveWindow(t.window, to: sf)
                }
                flyoutPreview = nil
                fl.close()
                flyout = nil
            }
            // top edge (away from the corners) → the snap-layouts flyout
            if let s = screen(containing: p) {
                let f = s.frame
                let atTop = p.y >= f.maxY - edgeBand
                let atLeft = p.x <= f.minX + edgeBand
                let atRight = p.x >= f.maxX - edgeBand
                if atTop && !atLeft && !atRight {
                    if activeZone != nil {
                        activeZone = nil
                        hidePreview()
                    }
                    let fl = SnapLayoutsFlyout(screen: s)
                    fl.show()
                    flyout = fl
                    return
                }
            }
            if let (zone, scr) = zoneAtEdge(p) {
                if activeZone?.zone != zone || activeZone?.screen !== scr {
                    activeZone = (zone, scr)
                    showPreview(zone: zone, on: scr)
                }
            } else if activeZone != nil {
                activeZone = nil
                hidePreview()
            }
            return
        }

        if wasDown {
            // released
            wasDown = false
            let act = activeZone
            let t = target
            let sf = startFrame
            let fl = flyout
            let exFS = exitedFullScreen
            target = nil
            startFrame = nil
            detected = false
            activeZone = nil
            flyout = nil
            flyoutPreview = nil
            exitedFullScreen = false
            fullScreenExitAt = nil
            hidePreview()
            if let fl = fl {
                let z = fl.hoverZone
                let fs = fl.screen
                fl.close()
                logLine("flyout drop: zone=\(z?.rawValue ?? "nil") on \(fs.localizedName)")
                guard let zz = z, let tt = t else {
                    if let tt = t, let sf = sf { moveWindow(tt.window, to: sf) }
                    return
                }
                snap(zz, target: tt, onScreen: fs)
                return
            }
            if fl != nil || act != nil || exFS {
                logLine("drag released: flyout=\(fl != nil) zone=\(act?.zone.rawValue ?? "-") exitedFullScreen=\(exFS)")
            }
            guard let t = t, let sf = sf else { return }
            if let f = axFrame(t.window), nearlyEqual(f, sf, tol: 2) { return }
            if let act = act {
                snap(act.zone, target: t, onScreen: act.screen)
                return
            }
            fitToDestinationScreen(t, from: sf)
        }
    }

    /// A window dropped on a different display than the one it started on, and
    /// wider (or taller) than that display, is shrunk to fit it.
    private func fitToDestinationScreen(_ t: SnapTarget, from startFrame: CGRect) {
        guard let f = axFrame(t.window) else { return }
        guard let startScreen = screen(forCGWindow: startFrame),
              let dest = screen(forCGWindow: f), dest !== startScreen else { return }
        let usable = flipY(dest.visibleFrame)
        let maxW = usable.width - insetPx * 2
        let maxH = usable.height - insetPx * 2
        let w = min(f.width, maxW)
        let h = min(f.height, maxH)
        if w >= f.width - 1 && h >= f.height - 1 { return }
        let x = min(max(f.minX, usable.minX + insetPx), usable.maxX - insetPx - w)
        let y = min(max(f.minY, usable.minY + insetPx), usable.maxY - insetPx - h)
        let target = CGRect(x: x, y: y, width: w, height: h)
        moveWindow(t.window, to: target)
        logLine("drag-fit \(t.appName) -> \(dest.localizedName): \(f) becomes \(target)")
    }

    private func showPreview(zone: Zone, on screen: NSScreen) {
        let r = zone.rect(in: screen.visibleFrame, inset: insetPx, gap: gapPx)
        if preview == nil {
            let w = NSWindow(contentRect: r, styleMask: [.borderless], backing: .buffered, defer: false)
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hasShadow = false
            w.ignoresMouseEvents = true
            w.level = .floating
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            w.isReleasedWhenClosed = false
            let v = PreviewView(frame: CGRect(origin: .zero, size: r.size))
            v.autoresizingMask = [.width, .height]
            w.contentView = v
            preview = w
        }
        preview?.setFrame(r, display: true)
        preview?.orderFrontRegardless()
    }

    private func hidePreview() { preview?.orderOut(nil) }
}

// ---------------------------------------------------------------- menu bar app

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    var statusItem: NSStatusItem!
    var hotKeys: HotKeyCenter!
    let picker = PickerController()
    let drag = DragWatcher()
    let bigtv = BigTVIndicator()

    func applicationDidFinishLaunching(_ notification: Notification) {
        try? FileManager.default.createDirectory(atPath: NSHomeDirectory() + "/Library/Logs", withIntermediateDirectories: true)
        logLine("Snapfold launched — trusted=\(AXIsProcessTrusted())")
        LicenceGate.startup()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let b = statusItem.button {
            let img = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: "Snapfold")
            img?.isTemplate = true
            b.image = img
            b.toolTip = "Snapfold — window zones"
        }
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NSWorkspace.shared.notificationCenter.addObserver(self,
            selector: #selector(appActivated(_:)),
            name: NSWorkspace.didActivateApplicationNotification, object: nil)
        if let a = NSWorkspace.shared.frontmostApplication, a.processIdentifier != getpid() {
            lastFrontPid = a.processIdentifier
        }

        hotKeys = HotKeyCenter()
        installHotKeys()
        drag.start()
        bigtv.start()

        if !AXIsProcessTrusted() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                _ = ensureAccess(prompt: true)
            }
            // Watch for the permission being switched on, and say so in the log.
            var wasTrusted = false
            Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] timer in
                let now = AXIsProcessTrusted()
                if now != wasTrusted {
                    wasTrusted = now
                    logLine("Accessibility now: \(now)")
                    self?.statusItem.menu?.update()
                }
                if now { timer.invalidate() }
            }
        }
    }

    @objc func appActivated(_ n: Notification) {
        if let app = n.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
           app.processIdentifier != getpid() {
            lastFrontPid = app.processIdentifier
        }
    }

    func installHotKeys() {
        let co = Int(controlKey) | Int(optionKey)
        let cos = co | Int(shiftKey)
        let doZone: (Zone) -> Void = { z in snap(z, target: frontTarget()) }

        hotKeys.add(keyCode: kVK_LeftArrow, modifiers: co)  { snap(.leftHalf, target: frontTarget()) }
        hotKeys.add(keyCode: kVK_RightArrow, modifiers: co) { snap(.rightHalf, target: frontTarget()) }
        hotKeys.add(keyCode: kVK_UpArrow, modifiers: co)    { snap(.topHalf, target: frontTarget()) }
        hotKeys.add(keyCode: kVK_DownArrow, modifiers: co)  { snap(.bottomHalf, target: frontTarget()) }
        hotKeys.add(keyCode: kVK_ANSI_7, modifiers: co) { doZone(.topLeft) }
        hotKeys.add(keyCode: kVK_ANSI_9, modifiers: co) { doZone(.topRight) }
        hotKeys.add(keyCode: kVK_ANSI_1, modifiers: co) { doZone(.bottomLeft) }
        hotKeys.add(keyCode: kVK_ANSI_3, modifiers: co) { doZone(.bottomRight) }
        hotKeys.add(keyCode: kVK_ANSI_1, modifiers: cos) { doZone(.row1) }
        hotKeys.add(keyCode: kVK_ANSI_2, modifiers: cos) { doZone(.row2) }
        hotKeys.add(keyCode: kVK_ANSI_3, modifiers: cos) { doZone(.row3) }
        hotKeys.add(keyCode: kVK_ANSI_4, modifiers: cos) { doZone(.row4) }
        hotKeys.add(keyCode: kVK_Space, modifiers: co) { [weak self] in self?.openPicker(nil) }
        hotKeys.add(keyCode: kVK_Return, modifiers: co) { toggleFill(frontTarget()) }
        hotKeys.add(keyCode: kVK_ANSI_B, modifiers: co) { toggleBigTV(frontTarget()) }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let trusted = AXIsProcessTrusted()
        if !trusted {
            let it = NSMenuItem(title: "Grant Accessibility Permission…", action: #selector(grantAccess(_:)), keyEquivalent: "")
            it.target = self
            menu.addItem(it)
            menu.addItem(.separator())
        }

        func add(_ zone: Zone, _ key: String, _ mods: NSEvent.ModifierFlags) {
            let it = NSMenuItem(title: zone.title, action: #selector(doZone(_:)), keyEquivalent: key)
            it.keyEquivalentModifierMask = mods
            it.target = self
            it.representedObject = zone.rawValue
            menu.addItem(it)
        }
        let left = String(UnicodeScalar(NSLeftArrowFunctionKey)!)
        let right = String(UnicodeScalar(NSRightArrowFunctionKey)!)
        let up = String(UnicodeScalar(NSUpArrowFunctionKey)!)
        let down = String(UnicodeScalar(NSDownArrowFunctionKey)!)

        add(.leftHalf, left, [.control, .option])
        add(.rightHalf, right, [.control, .option])
        add(.topHalf, up, [.control, .option])
        add(.bottomHalf, down, [.control, .option])
        menu.addItem(.separator())
        add(.topLeft, "7", [.control, .option])
        add(.topRight, "9", [.control, .option])
        add(.bottomLeft, "1", [.control, .option])
        add(.bottomRight, "3", [.control, .option])
        menu.addItem(.separator())
        add(.row1, "1", [.control, .option, .shift])
        add(.row2, "2", [.control, .option, .shift])
        add(.row3, "3", [.control, .option, .shift])
        add(.row4, "4", [.control, .option, .shift])
        menu.addItem(.separator())

        let pick = NSMenuItem(title: "Snap Zones…", action: #selector(openPicker(_:)), keyEquivalent: " ")
        pick.keyEquivalentModifierMask = [.control, .option]
        pick.target = self
        menu.addItem(pick)
        menu.addItem(.separator())

        let fillItem = NSMenuItem(title: "Fill / Restore Window", action: #selector(doFillToggle(_:)), keyEquivalent: "\r")
        fillItem.keyEquivalentModifierMask = [.control, .option]
        fillItem.target = self
        menu.addItem(fillItem)

        let btv = NSMenuItem(title: "Span All External Displays", action: #selector(doBigTV(_:)), keyEquivalent: "b")
        btv.keyEquivalentModifierMask = [.control, .option]
        btv.target = self
        menu.addItem(btv)
        menu.addItem(.separator())

        let status = NSMenuItem(title: trusted ? "Accessibility: granted" : "Accessibility: NOT granted", action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        let lic = NSMenuItem(title: "Licence…", action: #selector(openLicence(_:)), keyEquivalent: "")
        lic.target = self
        menu.addItem(lic)
        menu.addItem(.separator())

        let q = NSMenuItem(title: "Quit Snapfold", action: #selector(quit(_:)), keyEquivalent: "")
        q.target = self
        menu.addItem(q)
    }

    @objc func doZone(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let z = Zone(rawValue: raw) else { return }
        snap(z, target: frontTarget())
    }

    @objc func doFillToggle(_ sender: Any?) {
        toggleFill(frontTarget())
    }

    @objc func doBigTV(_ sender: Any?) {
        toggleBigTV(frontTarget())
    }

    @objc func openPicker(_ sender: Any?) {
        let t = frontTarget()
        let scr = t.flatMap { axFrame($0.window) }.flatMap { screen(forCGWindow: $0) }
            ?? screen(containing: NSEvent.mouseLocation)
            ?? primaryScreen()
        picker.show(on: scr, target: t)
    }

    @objc func grantAccess(_ sender: Any?) {
        _ = ensureAccess(prompt: true)
        openAccessibilityPane()
    }

    @objc func openLicence(_ sender: Any?) {
        LicenceGate.showStatus()
    }

    @objc func quit(_ sender: Any?) {
        NSApp.terminate(nil)
    }
}

// ---------------------------------------------------------------- --print-zones (for checking the maths)

func printZones() {
    for s in NSScreen.screens {
        let portrait = s.frame.height > s.frame.width
        print("== \(s.localizedName) frame=\(s.frame) visible=\(s.visibleFrame) portrait=\(portrait) workInset=\(insetPx) gap=\(gapPx)")
        for z in Zone.allCases {
            let r = flipY(z.rect(in: s.visibleFrame, inset: insetPx, gap: gapPx))
            print(String(format: "   %-12@  x=%.0f y=%.0f w=%.0f h=%.0f", z.rawValue as NSString, r.minX, r.minY, r.width, r.height))
        }
    }
}

if CommandLine.arguments.contains("--print-zones") {
    printZones()
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
