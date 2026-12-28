// ============================================================================
//  Licence gate — shared by Snapfold and Perch
//
//  14-day free trial from first launch. A licence key is the Stripe Checkout
//  session id (cs_live_… / cs_test_…) from a paid purchase, checked against
//  the licence endpoint. After a successful check the key is kept in the app's
//  preferences and re-checked every 7 days; if the Mac is offline the app
//  keeps working.
// ============================================================================

import AppKit
import Foundation

final class LicenceGate {
    static let trialDays = 14
    static let verifyURL = URL(string: "https://kineticstore-apps.vercel.app/api/licence")!
    static let buyURLFallback = URL(string: "https://kineticstore-apps.vercel.app/")!

    private static var d: UserDefaults { UserDefaults.standard }

    static var productName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "App"
    }
    static var buyURL: URL {
        (Bundle.main.object(forInfoDictionaryKey: "BuyURL") as? String).flatMap(URL.init(string:)) ?? buyURLFallback
    }

    static var firstRun: Date {
        if let t = d.object(forKey: "firstRun") as? Date { return t }
        let now = Date()
        d.set(now, forKey: "firstRun")
        return now
    }

    static var trialDaysLeft: Int {
        let elapsed = Calendar.current.dateComponents([.day], from: firstRun, to: Date()).day ?? 0
        return max(0, trialDays - elapsed)
    }

    static var key: String? {
        guard let k = d.string(forKey: "licenceKey"), !k.isEmpty else { return nil }
        return k
    }

    static var licensed: Bool { key != nil && d.bool(forKey: "licenceVerified") }
    static var trialOver: Bool { !licensed && trialDaysLeft <= 0 }

    /// Re-check a stored key in the background. Only a definite rejection
    /// (Stripe says the session is not paid / does not exist) clears it.
    static func recheckIfDue() {
        guard let k = key else { return }
        let last = d.object(forKey: "licenceVerifiedAt") as? Date ?? .distantPast
        guard Date().timeIntervalSince(last) > 7 * 86400 else { return }
        var comps = URLComponents(url: verifyURL, resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "key", value: k)]
        var req = URLRequest(url: comps.url!)
        req.timeoutInterval = 10
        URLSession.shared.dataTask(with: req) { data, response, err in
            guard let data = data,
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let http = response as? HTTPURLResponse else { return }
            DispatchQueue.main.async {
                if (obj["ok"] as? Bool) == true {
                    d.set(true, forKey: "licenceVerified")
                    d.set(Date(), forKey: "licenceVerifiedAt")
                } else if http.statusCode == 402 || http.statusCode == 404 || http.statusCode == 400 {
                    d.set(false, forKey: "licenceVerified")
                }
            }
        }.resume()
    }

    static func verify(_ k: String, done: @escaping (Bool, String) -> Void) {
        var comps = URLComponents(url: verifyURL, resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "key", value: k.trimmingCharacters(in: .whitespacesAndNewlines))]
        var req = URLRequest(url: comps.url!)
        req.timeoutInterval = 12
        URLSession.shared.dataTask(with: req) { data, _, _ in
            DispatchQueue.main.async {
                guard let data = data,
                      let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                    done(false, "Could not reach the licence server. Check your internet connection and try again.")
                    return
                }
                if (obj["ok"] as? Bool) == true {
                    let clean = k.trimmingCharacters(in: .whitespacesAndNewlines)
                    d.set(clean, forKey: "licenceKey")
                    d.set(true, forKey: "licenceVerified")
                    d.set(Date(), forKey: "licenceVerifiedAt")
                    done(true, "")
                } else {
                    done(false, obj["error"] as? String ?? "That key was not accepted.")
                }
            }
        }.resume()
    }

    static func activate() {
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Ask for a key in a small dialog. Returns once verification finishes.
    static func enterKey(completion: @escaping (Bool) -> Void) {
        activate()
        let alert = NSAlert()
        alert.messageText = "Enter your \(productName) licence key"
        alert.informativeText = "Your licence key is the code on your purchase confirmation (it starts with cs_live_)."
        alert.addButton(withTitle: "Verify")
        alert.addButton(withTitle: "Cancel")
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 380, height: 24))
        field.placeholderString = "cs_live_…"
        if let k = key { field.stringValue = k }
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        if alert.runModal() != .alertFirstButtonReturn { completion(false); return }
        let k = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if k.isEmpty { completion(false); return }
        verify(k) { ok, message in
            if ok {
                let done = NSAlert()
                done.messageText = "Thank you — \(productName) is licensed."
                done.informativeText = "This Mac is now activated."
                done.runModal()
                completion(true)
            } else {
                activate()
                let bad = NSAlert()
                bad.messageText = "That key was not accepted."
                bad.informativeText = message
                bad.addButton(withTitle: "Try again")
                bad.addButton(withTitle: "Cancel")
                if bad.runModal() == .alertFirstButtonReturn { enterKey(completion: completion) } else { completion(false) }
            }
        }
    }

    /// Called once at launch from the app delegate.
    static func startup() {
        _ = firstRun
        recheckIfDue()
        guard trialOver else { return }
        activate()
        let a = NSAlert()
        a.messageText = "Your \(trialDays)-day \(productName) trial has ended."
        a.informativeText = "Buy a licence to keep using \(productName) on this Mac, or enter a key you already have."
        a.addButton(withTitle: "Buy \(productName)…")
        a.addButton(withTitle: "Enter Licence Key…")
        a.addButton(withTitle: "Quit")
        switch a.runModal() {
        case .alertFirstButtonReturn:
            NSWorkspace.shared.open(buyURL)
            enterKey { ok in if !ok { NSApp.terminate(nil) } }
        case .alertSecondButtonReturn:
            enterKey { ok in if !ok { NSApp.terminate(nil) } }
        default:
            NSApp.terminate(nil)
        }
    }

    /// Menu item: shows status, lets the user buy or enter a key.
    static func showStatus() {
        activate()
        if licensed {
            let a = NSAlert()
            a.messageText = "\(productName) is licensed."
            a.informativeText = "Licence key: \(key ?? "")"
            a.addButton(withTitle: "OK")
            a.runModal()
            return
        }
        let left = trialDaysLeft
        let a = NSAlert()
        a.messageText = left > 0 ? "\(productName) — \(left) day\(left == 1 ? "" : "s") left in your trial"
                                       : "\(productName) — trial ended"
        a.informativeText = "A licence is a one-time purchase that covers this person on up to two Macs."
        a.addButton(withTitle: "Buy \(productName)…")
        a.addButton(withTitle: "Enter Licence Key…")
        a.addButton(withTitle: "Cancel")
        let r = a.runModal()
        if r == .alertFirstButtonReturn { NSWorkspace.shared.open(buyURL) }
        if r == .alertSecondButtonReturn { enterKey { _ in } }
    }
}
