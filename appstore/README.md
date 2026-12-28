# App Store plan — state of play, 28 Dec 2026

**Where we are.** The store sells direct: DMG download, Stripe payment, licence key, 14-day trial. No Apple Developer Program membership yet, so the builds are ad-hoc signed and not notarized (buyer has to right-click → Open once). **The App Store is a second, later route — not the first sale.**

**What must happen first (Hendrik only):**

1. **Enrol in the Apple Developer Program** — $99/yr, developer.apple.com/programs/enroll with his Apple ID (`navycec@gmail.com`), as an Individual. Nothing on either route moves without it.
2. Once approved: **Mac App Store** needs App Store Connect app records (one per app) plus the app's bundle ID registered.

---

## What the App Store changes about each product

| | Direct download (today) | Mac App Store |
|---|---|---|
| Payment | Stripe checkout, licence key pasted into the app | StoreKit in-app purchase, receipt validated by Apple. **No licence key** — a separate MAS build with StoreKit instead of `Licence.swift` |
| Trial | 14 days in the app | No trials on the Mac App Store. Free download with limited features + in-app purchase to unlock (Apple's own model), or paid up front |
| Signing | Developer ID + notarization (needs the $99) | App Store distribution certificate, sandbox required |
| Cut | Stripe 2.9% + $0.30 | Apple 15% under the Small Business Program (enrol), 30% otherwise |
| Updates | Download the DMG again, or Sparkle later | Automatic through the App Store |

---

## Sandbox fit — the honest read per app

**Above All Else — best fit.** Needs only Calendar and Reminders (EventKit), which have standard sandbox entitlements (`com.apple.security.personal-information.calendars`, `.reminders`). A floating `NSPanel` above all windows is allowed for a menu-bar (`LSUIElement`) app. No Accessibility permission. This is the one to take to the App Store first.

**Snapfold — possible, needs testing.** It moves other apps' windows with the Accessibility API. Mac App Store window managers do this (Magnet, Rectangle), so the sandbox allows the API after the user grants Accessibility. Risk: Sandboxed apps can still use AXUIElement on other processes once trusted. Must be built and tested under the sandbox before promising anything. Entitlement: `com.apple.security.app-sandbox` = true.

**Perch — the awkward one.** It draws a Dock on other displays and reads the Dock's pinned-app list, which comes from the Dock's preferences. The sandbox blocks reading another app's preferences. Two ways out: (a) keep Perch direct-download only for now; (b) rebuild the pinned list from `NSWorkspace` (running apps only — loses pinned-but-closed apps, so the product gets worse). Recommendation: **(a) — Perch stays direct.**

---

## The checklist for Above All Else on the Mac App Store

- [ ] Apple Developer Program enrolled (Hendrik)
- [ ] App Store Connect: new app record, bundle ID `com.hendrikexec.aboveallelse`
- [ ] Sandbox build: `appstore/entitlements/AboveAllElse.entitlements` applied, no licence file, no kernel-level hooks
- [ ] StoreKit 2 in-app purchase for the unlock if we go free-with-unlock; or a paid app at the $11.99 tier
- [ ] Privacy: **Data Not Collected** on every nutrition label (true — no account, no telemetry)
- [ ] Privacy policy URL on the store (`/privacy.html` — not written yet, must be)
- [ ] Support URL and marketing URL (the store page)
- [ ] Screenshots: 1280×800, 1440×900, 2560×1600, 2880×1800 — same five shots as the website
- [ ] Icon 1024×1024, no transparency, no rounded corners baked in (App Store style)
- [ ] Age rating 4+, category Productivity
- [ ] TestFlight build on Hendrik's Mac, then submit
- [ ] Enrol in the App Store Small Business Program (15% instead of 30%)

## What is already prepared here

- `appstore/entitlements/` — entitlement files for Above All Else and Snapfold
- `appstore/metadata.md` — ready-to-paste name, subtitle, description, keywords, what's new for all three apps
- `notarize.sh` (in the parent folder) — the direct-download notarization path, reads `APPLE_ID`, `TEAM_ID`, `APP_PASSWORD`

## What Hendrik has to do, in order

1. Enrol in the Developer Program ($99). Say the word and I will walk it with you, screen by screen.
2. Send me the Team ID when it arrives — I'll run `notarize.sh` for Snapfold and Perch so the direct downloads stop needing the right-click trick.
3. Then we pick: Above All Else on the App Store first (sandbox-friendly) while Snapfold stays direct until the sandbox test passes.
