# The four things only Hendrik can do — with links

Written 28 Dec 2026. Each one has the link, the exact steps, and what to send back to me. In order of what unblocks the most.

---

## 1. Apple Developer Program — $99/year

**Link:** https://developer.apple.com/programs/enroll/

1. Sign in with the Apple ID `navycec@gmail.com`.
2. Choose **Individual** (a company enrolment needs a D-U-N-S number and takes longer). Enter the legal name and address.
3. Pay $99 — card. Then Apple takes a day or two to approve.
4. When you are in: https://developer.apple.com/account → **Membership details** → copy the **Team ID** (10 characters) and send it to me.
5. Still there: **Certificates, Identifiers & Profiles → Identifiers → +** to register bundle IDs when we do the App Store, and **Certificates → + → Developer ID Application** for the direct-download signing. That part needs a CSR from Keychain Access (Certificate Assistant → Request a Certificate From a Certificate Authority, save to disk) — I can walk you through it live, or you send me the CSR file.
6. Make an app-specific password at https://account.apple.com → **Sign-In and Security → App-Specific Passwords** — the notarization script needs it.

**What it buys:** the Gatekeeper warning goes away (no more right-click → Open), and the door to the Mac App Store opens. Full plan: `appstore/README.md`.

---

## 2. The two Stripe payment links

**Link:** https://dashboard.stripe.com/payment-links → **+ New**

Make two links:

| Product | Price | After payment |
|---|---|---|
| Snapfold | $9.00 one-time | Redirect to `https://kineticstore-apps.vercel.app/thanks.html?session_id={CHECKOUT_SESSION_ID}` |
| DockEcho (the app file is still called Perch — same product) | $5.00 one-time | Same redirect |

- On each link: **After payment → Confirm page → Redirect to your website**, paste the URL above exactly (keep `{CHECKOUT_SESSION_ID}` with the braces — Stripe fills it in, and that id is the licence key the app checks).
- **Send me the two link URLs** (they look like `https://buy.stripe.com/xxxxxxxx`) and I will put them in `site/config.js` and redeploy; or paste them into `site/config.js` yourself and run `cd site && vercel --prod --yes`.

**While you are in Stripe:** https://dashboard.stripe.com/apikeys → produce a **restricted key** with read-only access to Checkout Sessions → `https://vercel.com/navycec-2738/kineticstore-apps/settings/environment-variables` → add `STRIPE_SECRET_KEY`. That makes our licence check ask Stripe directly instead of what it does today (relaying through the Prism store endpoint).

---

## 3. The feedback / waitlist key on Vercel — one env variable

**Link:** https://vercel.com/navycec-2738/kineticstore-apps/settings/environment-variables

Pick one road:

**Road A — Resend (email, free tier 3,000 emails a month)**
1. Sign up at https://resend.com (free).
2. Create an API key at https://resend.com/api-keys → copy it.
3. In Vercel add: `RESEND_API_KEY` = the key, `FEEDBACK_TO` = the address that should receive feedback (e.g. `hendrik@hendrikexec.com`). Optional `FEEDBACK_FROM` once a sending domain is verified (otherwise Resend's test sender works).
4. Redeploy: Vercel dashboard → Deployments → … → Redeploy (or I run it).

**Road B — webhook (no email account)**
Add `FEEDBACK_WEBHOOK_URL` = any URL that accepts a JSON POST (Zapier, Make, a Google Apps Script). Same form and waitlist posts land there.

Until one of these is set, the forms answer "not wired up yet" and offer a plain email link instead.

---

## 4. Read the two prompts, then hand them over

- **Claude:** `marketing/04_PROMPT_CLAUDE.md` — copy everything between the lines and paste it into Claude. Long-form: blog posts, launch posts, product pages, post-sale emails, budget recommendation.
- **Muse:** `marketing/05_PROMPT_MUSE.md` — the same for Muse. Weekly social calendar, clips, community replies (drafted, never posted), Friday report.
- Both start by reading `marketing/00_MASTER_BRIEF.md`, `01_CAMPAIGNS.md`, `02_BUDGET.md`, `03_CHANNELS.md`.
- Neither of them can spend money or post anywhere. They write to `marketing/drafts/`; you approve.

---

## Optional 5 — irksolutions.com

**Checked today: `irksolutions.com` is unregistered** (whois: no match). It matches the name — **Irk Solutions, tech fixes for everyday irks**.

- Register at Cloudflare Registrar (https://dash.cloudflare.com → Domain Registration → Register) or Namecheap (~$10–$15/yr). Checked price, tell me the figure you actually see.
- Then add it to the site: https://vercel.com/navycec-2738/kineticstore-apps/settings/domains → add `irksolutions.com` → Vercel gives you the DNS records to paste at the registrar.
- The site copy already says Irk Solutions; the Vercel URL keeps working afterwards.
