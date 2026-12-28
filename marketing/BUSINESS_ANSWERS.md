# The business answers — licensing, support, AI, and how it auto-generates

Written 28 Dec 2026 for the store we already have (KineticStore). Each section: what is true today, then the recommendation.

---

## 1. Post-sale licensing — how a buyer is licensed

**What exists today (in the app and the site):**

- A licence key is the Stripe Checkout Session id from that buyer's paid purchase (`cs_live_…`).
- The buyer gets it twice: on the confirmation page (`/thanks.html?session_id=…`) and in Stripe's receipt email.
- In the app: `Licence…` in the menu → paste the key → the app asks `https://kineticstore-apps.vercel.app/api/licence?key=…` → the API asks Stripe whether that session is paid and complete → yes/no.
- The key is stored in the app's own preferences and re-checked every 7 days. If the Mac is offline it keeps working.
- No server database. Nothing about the buyer is stored by us.

**What the licence grants (already on the site):** one person, up to two Macs, all 1.x updates, 14-day refund.

**Honest limits today:**
- There is no device counting — one key can technically be pasted on five Macs. For $9 that is an acceptable leak; chasing it costs more than it saves.
- A buyer who loses the key finds it in their Stripe receipt. If they lost the email too, they write to support with the email they paid with, and the key is found in the Stripe dashboard by that email.
- The licence API currently relays to the Prism store endpoint when its own project has no Stripe key — set `STRIPE_SECRET_KEY` (a restricted, read-only Checkout Sessions key) on the `kineticstore-apps` project to make it stand alone.

**Recommendation — do this, not more:**
1. Keep the Stripe-key method. It costs 0% extra on top of Stripe's fee and needs no licence server.
2. Add to the app: "Buy" and "Restore licence" links in the Licence window, and a plain "licence is for one person, two Macs" line.
3. If refund abuse or sharing becomes real (it is measurable from Stripe), move to **Lemon Squeezy** (merchant of record, licence keys with device limits built in, 5% + 50c). That is a later decision, not now — it adds a second fee on every sale.
4. Stripe fees are 2.9% + $0.30. On $9 that is $0.56 (6.2%); on the $49 bundle $1.72 (3.5%). That is why the bundle is worth pushing.

---

## 2. Tech support — how a buyer gets help

**What exists today:** a support address on the site (`hendrik@hendrikexec.com`) and the checkout pages. No help desk, no ticket system.

**Recommendation — keep it small and honest:**
- One address, `support@` (forwarding to Hendrik's inbox), and a promise stated on the site: **reply within 2 business days**. One person can hold that promise at the volumes we expect (tens of sales a month).
- **The FAQ does most of the work.** Ten answers per app, on the store: install, "app can't be opened" (Gatekeeper), permissions (Accessibility for Snapfold; none for Perch), how to find your licence key, how to move it to a second Mac, refunds, updates, requirements. The chatbot serves this same FAQ.
- **In-app**: a "Email support" menu item that opens the mail app with the app name, version and macOS version already in the body. Fewer round trips.
- **A support log**: `support/log.csv` — date, app, buyer email, what broke, what fixed it. Every recurring issue becomes a FAQ line or a bug fix.
- **Refunds: 14 days, no questions.** Processed in Stripe. Never argue about a $9 refund; the review damage costs more.
- If volume grows past roughly 30 tickets a month, move to a free help desk (Freshdesk free tier or a shared mailbox with labels). Not before.

---

## 3. The chatbot on the site — sales and tech support

**What it is:** a small chat bubble in the bottom-right corner of every store page, with two jobs:

1. **Sales** — what each app does, which one fits ("do you have a Dock on my second screen?" → Perch), price, trial, refunds, licensing ("can I use it on two Macs?" yes), how buying works.
2. **Tech support** — install steps, Gatekeeper "unidentified developer" warning, accessibility permission, how to enter a licence key, how to get a refund.

**How it works:** grounded on our own FAQ file (`faq.md`, the same answers as the help page). It answers only from that. If it does not know, it says so and offers to pass the question to support.
**Cost:** free. Two layers:
- first, a local matcher in the browser (keyword/intent match over the FAQ) — no API keys, no cost, works offline, answers the top ~40 questions instantly;
- optional upgrade: the same widget calls `/api/chat` on the store, which uses an LLM if a key is configured (or Cloudflare Workers AI's free allowance), still restricted to the FAQ text. Turn it on when it is worth the pennies.
**What the chatbot must never do:** give legal advice, promise a feature, invent a delivery date, or talk about anything that is not our products. Every unanswered question is logged to the feedback table so we learn what people really ask.

---

## 4. How things auto-generate for a buyer — and does the buyer need AI?

**Short answer: no. The buyer needs nothing but their Mac.**

- **Above All Else** and the weekly panel read the buyer's own **macOS Calendar and Reminders directly on device** through Apple's EventKit. No account, no cloud, no API key, no AI, no internet connection. The panel shows today's meetings and the top items they have already put in their list, ranked by due date and priority.
- Optional extra sources that also need no AI: Todoist (the buyer pastes their own Todoist API token in Settings).
- **The AI part is a separate, offline-by-default feature.** If a buyer wants the panel to *write* their priority list — "what should I do today" rather than "show me my list" — they bring their own key (OpenAI / Anthropic) or point at a local model (Ollama), and the app asks it directly. We never proxy or store their data; no key means no AI, and the app is complete without it.

**For us as the seller the same is true:** the blog posts, the chatbot's FAQ, the ranking rules and the demo content are all generated locally or from our own copy. Nothing about a buyer's Mac leaves their machine. That is also our privacy claim on the store: **no account, no telemetry**.

**How a buyer integrates with "their AI":** Settings → AI (optional) → paste an API key or a local endpoint (e.g. `http://localhost:11434`). Then a button on the panel: "Ask my AI for today's top three". That is the tailored input; the list itself works without it.

---

## 5. Feedback and post-sale solicitation — the tool

Built into the site (see `site/feedback.html`, `site/api/feedback.js`):

- **`/feedback`** — which app, what is broken or missing, what you would cut, optional email. Submissions go to Hendrik (and are stored in `marketing/feedback-log.csv` by hand or automatically when a key is present).
- **The thank-you page** after purchase links straight to `/feedback` — "You bought it. Now tell us what is wrong with it."
- **Four post-sale emails** (drafted in `drafts/post-sale-emails.md` by Claude): day 0, day 3, day 14, day 30 — each one asks one question.
- **The changelog page** with "you asked for this" against shipped items — the proof that feedback changes the product.
- **The measure:** feedback responses per 10 buyers (target 3), refund rate, and how many changelog entries came from feedback.

---

## 6. App Store — where it stands

See `APP_STORE_PLAN.md`. In short: the Mac App Store is a later step. The blocker is the sandbox — Snapfold and Perch need Accessibility and window control that the App Store sandbox restricts, and Above All Else needs calendar/reminders which are allowed. Direct sale first (signed, notarized DMG); App Store for the apps that fit; App Store Connect needs Hendrik's Apple ID and the $99 membership to go any further.
