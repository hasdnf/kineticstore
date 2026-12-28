# The five campaigns

Ordered by what we do first. Campaign 1 and 2 cost nothing. Everything paid sits in `02_BUDGET.md` and waits for Hendrik's yes.

Every campaign follows the same shape: **goal → who it reaches → where → what we publish → what it costs → how we know it worked.**

---

## C1 — The free always-on engine (start today, never stops)

**Goal:** make the store findable and credible without spending a dollar. Everything else feeds off this.

**Who:** people already searching for the problem — "mac window manager one time purchase", "dock on second monitor", "sticky note app mac always on top", "stop apps stealing focus mac".

**Where and what:**

1. **Blog posts on the store site** (one page each, written for a real search, not for a keyword). Seed list, write in this order:
   - "The Dock is only on one screen. Here is the fix." (leads to Perch)
   - "Why I built Snapfold when I already owned Rectangle" — honest comparison, includes where the free tools win (leads to Snapfold)
   - "Five Mac window managers that do not ask for a subscription" — the honest round-up, we are one of the five, disclosure at the top
   - "The sticky note that shows your calendar and your todos without an account" (leads to Above All Else at launch)
   - "How to stop macOS apps stealing focus while you type" (leads to FocusGuard when it ships)
   - "One-time purchase Mac apps worth owning under $15" — running list, updated as we ship
   Each post: 700–1,200 words, one screenshot or a 15-second clip, a plain link to the product page, no pop-ups.
2. **Product demo videos** — the highest-leverage free asset we have:
   - three 15-second clips per product (the hook, the action, the result), vertical and horizontal cuts
   - one 45–90 second walkthrough per product, voice-over by Hendrik, no music library needed (no copyright risk)
   - one 90-second "Desk Suite in 90 seconds" for the bundle
   Post the vertical cuts to X, Mastodon, YouTube Shorts, LinkedIn and Threads; upload the long ones to YouTube with a plain title and the store link in the description.
3. **Free listings** — AlternativeTo, MacUpdate, Product Hunt (upcoming page now, launch at Above All Else), Softpedia, the r/macapps weekly app list, awesome-mac lists on GitHub (pull request, disclose), Homebrew Cask later.
4. **Newsletter and YouTube outreach** — short personal email to indie Mac newsletters and YouTubers, a free licence key for them to try, no ask beyond a look. (Draft in `drafts/`; Hendrik sends.)

**Cost:** $0. Time only.

**How we know:** posts published per week, YouTube views, referrals in the store's analytics (add a free, cookieless counter — see budget), and which post produced a trial download.

---

## C2 — Above All Else launch (the flagship), 2–3 weeks

**Goal:** the flagship's launch. Everything else exists to make this land. Do not start the public launch until the app is packaged, signed, notarized and downloadable — a launch with a broken download is worse than no launch.

**Where, in this order:**

1. **Product Hunt** — listing set up now (draft), launch on a Tuesday–Thursday, 00:01 PT. Maker comment written: the problem in 2 sentences, what it does, what it does not do, the price, the trial. Ask 5–10 people who actually know the product for honest comments — never ask for a vote.
2. **Hacker News — Show HN** — title format `Show HN: Above All Else – an always-on-top sticky that shows your calendar and todos`. Text post, honest, no marketing language, maker answers every comment for the first 4 hours. Post Tuesday–Thursday, 8–10am ET.
3. **Reddit** — r/macapps first (read the rules, disclose), then r/mac, r/productivity, r/macsetups (screenshot post with the panel on a real desk), r/datacenter? no. One post per community, never the same day.
4. **X and Mastodon** — a 20-second clip of the clock ticking with the day's meetings beside it, and the line "no account, no subscription, $12 once".
5. **LinkedIn** — the build story for Hendrik's network: why a project manager built a sticky note app.
6. **Blog post** — the launch post, linking the Product Hunt page only if he wants the vote.

**Assets needed before launch (production list):**
- 5 screenshots (panel on a clean desktop, at each of the 7 background colors, with a real-looking week)
- 3 vertical clips: clock + meetings, todo tick-off, tomorrow flip
- icon at 1024, 512, 256
- 1,200-character product description, 160-character tagline
- 8 FAQ answers (especially: does it need an AI? no — see `02_BUDGET.md` §Product answers)

**Cost:** $0. Optional boost after: see budget line "Launch boost".

**How we know:** launch-day sessions, HN points/comments, PH ranking, and the honest answer to "did anyone try it".

---

## C3 — The suite story (bundle), always on

**Goal:** turn three small purchases into one bigger one and give people a reason to keep looking.

**Where:**
- A "The Desk Suite" block on the store home page + a `/suite` page: every app, what it fixes, the bundle price, what is included now and what is coming.
- A "coming soon" list with an email field (no account, one email when ready) — the list is the launch asset for Above All Else, FocusGuard, Big TV, Prism, Pretzel.
- A repeated line in every post and post-sale email: "bought one? the bundle upgrade is the difference in price."

**Cost:** $0.

**How we know:** bundle share of sales, waitlist signups.

---

## C4 — Post-sale: feedback, reviews, word of mouth (runs from the first sale)

**Goal:** this is the one we actually need. We want to know what to change, from people who paid. This is the customer post-sales solicitation tool.

**What it is, built into the site:**
- `/feedback` page on the store: "Bought an app? Tell us what is broken, what is missing, what you would cut." One box for the message, one for an email (optional), one for which app. Answers go to Hendrik.
- The thank-you page after purchase offers the feedback form immediately: "You bought it. Now tell us what is wrong with it."
- Email sequence, drafted and ready to send (Hendrik sends; no automated sending from an agent):
  - **Day 0** — the licence key and a 3-line install note, ending with the feedback link.
  - **Day 3** — "Did it do the job? If not, what did it miss?" (one question).
  - **Day 14** — trial ending/end of refund window: the feedback link plus "if it earned it, an honest review on the listing helps" with the AlternativeTo / MacUpdate / Product Hunt links. Never ask for a five-star rating.
  - **Day 30** — "What did you stop using it for?" — the churn question.
- A public **changelog** page, dated, with "you asked for this" against shipped items. It is the cheapest proof that feedback changes the product.

**Where else:** when the first real reviews exist, ask permission to quote them on the store page — with a name or initials and the app. Never invent one.

**Cost:** $0.

**How we know:** feedback responses per 10 buyers (target: 3), refund rate, reviews posted, changelog items shipped from feedback.

---

## C5 — Paid, only after C1–C4 have run for 30 days

**Goal:** amplify what already works. Nothing gets paid until there is a free version of it working and a measured conversion rate to judge it against.

**In order of what we would try first (all estimates — verify before asking):**
1. **Reddit ads** targeted at r/macapps / r/mac / r/macsetups — small daily budget, one static image or the 15-second clip, 7-day run, stop if the cost per trial is above the price of the app.
2. **Apple Search Ads** for "window manager mac", "dock second monitor", "sticky notes mac" — low bid, exact match only.
3. **Newsletter sponsorship** in a mid-size Mac or productivity newsletter.
4. **YouTube sponsorship** with an indie Mac channel that has already reviewed an app positively on its own.

**Rules for every paid test:** a written stop rule before it starts, a fixed cap, a 7-day window, and a final report with the real numbers. If it does not beat its own cost, it stops. No auto-renewing ad accounts.

---

## What we deliberately do not do

- No paid reviews, no review swaps, no fake accounts, no vote rings.
- No cold email blasts to scraped addresses.
- No spammy "check out my app" replies in threads where nobody asked.
- No giveaway for a positive review.
- No claim that we have customers we do not have.
