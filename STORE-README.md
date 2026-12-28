# Snapfold + Perch — the Mac utility store, 28 Dec 2026

Two small Mac apps from the apps already on this Mac, cleaned up, renamed and packaged
for sale as two separate products.

| Product  | What it is | Price | Bundle id | Source |
|---|---|---|---|---|
| **Snapfold** | Window snap zones for every display (the old `Snap`) | $9 one-time | `com.hendrikexec.snapfold` | `snapfold/src/Snapfold.swift` (from `~/snap/main.swift`) |
| **Perch** | The Dock on every display (the old `Dock Clone`) | $5 one-time | `com.hendrikexec.perch` | `perch/src/Perch.swift` (from `~/dock-guard/dock-clone/main.swift`) |

His own installed copies (`~/Applications/Snap.app`, the dock-guard setup) are untouched.

## What is done

- **Product source** — stripped the personal hooks (Copilot pin / ScreenCaptureKit, `~/snap` log path, "Hendrik" strings, old bundle ids). Log is now `~/Library/Logs/Snapfold.log`. Snapfold's "Big TV" is renamed "Span All External Displays"; Perch's settings live in `~/Library/Application Support/Perch/`.
- **Licence gate** — `shared/Licence.swift`, compiled into both apps: 14-day free trial from first launch; `Licence…` item in both menus; a licence key is the Stripe Checkout Session id (`cs_live_…`) and is verified against `https://kineticstore-apps.vercel.app/api/licence`. Verified key is stored in the app's defaults and re-checked every 7 days; offline is tolerated.
- **Icons** — `site/img/*.png` originals, `.icns` in each app (`icon.iconset` kept).
- **Builds** — `./build.sh` makes universal (arm64 + x86_64) ad-hoc signed `.app`s and DMGs in `dist/`. Tested: `Snapfold --print-zones`, `Perch --list`, `plutil`, `codesign -dv`, DMG mount shows app + Applications symlink + Read me.
- **Site + licence API** — live at **https://kineticstore-apps.vercel.app** (Vercel project `kineticstore-apps`, org navycec-2738), source in `site/`: `index.html`, `snapfold.html`, `perch.html`, `terms.html`, `thanks.html`, `style.css`, `config.js`, `buy.js`, `api/licence.js`, `downloads/*.dmg`. API returns "No such licence key." for a bogus key (tested).
- **API fallback note** — the site's `api/licence.js` uses `STRIPE_SECRET_KEY` on that project if present; until then it relays to the Prism store endpoint which checks the same Stripe account. Add a restricted Stripe key to the project later to remove that dependency.

## What is NOT done — needs you

1. **Apple Developer Program** (the direct-download route you picked). $99/yr, in your name:
   - enrol at https://developer.apple.com/programs/enroll/ with your Apple ID (`navycec@gmail.com`), as an Individual unless you want to enrol a company (that needs a D-U-N-S number).
   - once approved: developer.apple.com → Certificates, Identifiers & Profiles → Certificates → **+** → **Developer ID Application** → upload a CSR (Keychain Access → Certificate Assistant → Request a Certificate From a Certificate Authority…, saved to disk) → download the `.cer` and double-click to add it to the login keychain.
   - copy your **Team ID** from Membership.
   - create an **app-specific password** at https://account.apple.com → Sign-In and Security → App-Specific Passwords.
   - then run:
     ```
     cd ~/cola/outputs/mac-utilities-store-2026-12-28
     APPLE_ID=navycec@gmail.com TEAM_ID=XXXXXXXXXX APP_PASSWORD=xxxx-xxxx-xxxx-xxxx ./notarize.sh
     ```
     It re-signs both apps with the Developer ID, notarizes with Apple, staples, rebuilds the DMGs, notarizes the DMGs, and checks them with `spctl`. Then copy the new `dist/*.dmg` to `site/downloads/` and redeploy (`cd site && vercel --prod --yes`).
2. **Stripe Payment Links** (two, on the KineticStore Engine account):
   - Stripe dashboard → Payment Links → New. Product **Snapfold**, $9 one-time; and **Perch**, $5 one-time.
   - Both: after payment → **Redirect to your website** → `https://kineticstore-apps.vercel.app/thanks.html?session_id={CHECKOUT_SESSION_ID}` (Stripe fills in the session id; the page shows it as the licence key).
   - paste the two link URLs into `site/config.js` (`snapfold`, `perch`) and redeploy. Until then the Buy buttons read "Checkout opening soon".
3. Optional: a support email — the site currently uses `hendrik@hendrikexec.com`; change it in `site/*.html` if you'd rather use another address.

## Files

```
build.sh                     build both apps (ad-hoc) + DMGs  → dist/
notarize.sh                  Developer ID sign + notarize + staple + DMGs (needs Apple credentials)
shared/Licence.swift         trial + licence check, in both apps
snapfold/{src,icon.iconset,icon.png,AppIcon.icns,READ ME.txt}
perch/{src,icon.iconset,icon.png,AppIcon.icns,READ ME.txt}
site/                        static landing site + api + downloads (deployed to Vercel)
dist/                        Snapfold.app, Perch.app, Snapfold-1.0.dmg, Perch-1.0.dmg
```

## Market note (worth a look)

Both categories are crowded: free/new window managers (Rectangle, MacsyZones, BetterStage) and
several dock-on-every-display apps (ExtraDock, Better Dock, DockTwin, MultiScreenDock). The
$9 / $5 prices are set to sit under them. The honest edge is that both are small, one-job,
no-account apps; the docks/perch one has the clearer gap for people still running one shared
Space.
