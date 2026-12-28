# KineticStore — marketing master brief

**Owner:** Hendrik Schoeman. **Written:** 28 Dec 2026. **Who this is for:** Claude and Muse (our marketing agents) and anyone else who touches the store's copy.

Read this file first, then the campaign file, the budget file and the channel rules. Everything you write must fit what is actually true about the products. Nothing here is aspirational.

---

## 1. What we sell

**KineticStore** — small, one-job Mac utilities that fix one annoyance and stay out of the way. Live at **https://kineticstore-apps.vercel.app**.

| Product | What it does | Price | Status |
|---|---|---|---|
| **Snapfold** | Window snap zones on every display — halves, quarters, four rows, drag-to-edge, span all externals | **$9** one-time | On sale now |
| **Perch** | The Dock on every display — mirrors your real Dock's pinned apps, folders, Trash | **$5** one-time | On sale now |
| **Above All Else** | Always-on-top sticky panel: bold clock, today's meetings, big todos, auto-generated from your own calendar and reminders | **$12** one-time (planned) | In build — flagship |
| **FocusGuard** | Stops apps stealing focus mid-sentence | TBD | Planned |
| **Big TV** | One window across two screens | TBD | Planned |
| **Prism** | Multi-model AI round table | TBD | Planned |
| **Pretzel** | Offline-first local AI assistant | TBD | Planned |

**The Desk Suite bundle:** every app, one price (draft **$49**), one licence. The suite is the story, not any single app.

**What every product shares:** one-time payment. 14-day free trial, full features, no card. No subscription, no account, no telemetry. One person, up to two Macs. All 1.x updates included. 14-day refund, no questions asked. macOS 13 Ventura or later, Apple silicon and Intel. Sold through Stripe; the licence key arrives on the confirmation page and by email.

## 2. Who buys it

- **The two-display worker.** Someone whose laptop is plugged into a monitor (or two) all day, juggling Slack, a browser, a terminal and a calendar. Not a developer only — designers, recruiters, project managers, students, founders.
- **The tinkerer.** Reads Hacker News and r/macapps, hates subscriptions, already owns Rectangle or Raycast, buys a $5–$12 app on a whim if the demo shows it doing a real thing in three seconds.
- Where they are: Reddit (r/macapps, r/mac, r/macsetups, r/productivity), Hacker News, Product Hunt, X/Mastodon, MacRumors forums, YouTube indie Mac channels, MacStories, 9to5Mac, Setapp's community, AlternativeTo, MacUpdate.

## 3. Positioning, in one line

**"Small Mac apps that each fix one annoyance, for one price, with no account."**

The edge is honesty and size: no bloat, no login, no telemetry, no subscription, trial without a card. That is what the ads, the blog posts and the videos must repeat.

## 4. Brand voice — non-negotiable

- **Plain English, US spelling** (program, color, license for the noun in US copy — but our site uses "licence" in UK style; **change nothing in existing live pages without Hendrik's say-so**; new copy uses US English).
- **Short sentences.** Show what it does, not how clever we are.
- **Honest.** Say what the app does not do. No "revolutionary", no "game-changing", "effortless", "seamless", "supercharge".
- **No made-up social proof, ever.** No invented reviews, no fake customer counts, no "trusted by 10,000 teams". Testimonials come only from real customers, later, with their permission.
- **No fake scarcity** ("only 3 licences left"). No countdown timers.
- **Disclose who we are.** In every post where promotion is allowed: say you are the maker.
- **Never claim anything the product doesn't do.** If you have not seen it work, do not write it.
- **No AI-sounding filler.** No "in today's fast-paced world", no "elevate your workflow".

## 5. The rules of engagement

1. **Free first.** Blog posts, demo videos, Reddit/HN/PH posts, list submissions, newsletter pitches, YouTube outreach — all free. Every campaign starts here.
2. **Nothing paid without Hendrik's approval.** Not an ad, not a boosted post, not a sponsorship, not a domain, not a tool. Ask through the budget request format in `02_BUDGET.md`, one item at a time, with the cost, the expected result and the stop rule. He approves the budget in writing. Silence is not approval.
3. **No spamming.** Each community gets one well-made post that helps people, not a link drop. Read the rules of each subreddit/forum and follow them; if self-promotion is banned, do not post — write the blog post instead and let it be found.
4. **One factual claim per sentence, and it must be checkable** on the site or in the product.
5. **Every asset ends with a plain next step**: the store link, or the free trial.
6. **Post-sale asks are for feedback, not praise.** We want to know what to change. See campaign C4.
7. **Report honestly.** If a post gets 3 upvotes, write 3 upvotes.

## 6. What we need from Claude and Muse

For each campaign, produce:

1. **Recommendations** — where to post, in what order, what each channel does for us, and what it costs (free, or a budget request).
2. **Ready-to-publish copy** — the actual post, the blog post, the video script, the email, not a description of it.
3. **A budget request list** — only where paid spend would genuinely beat free. He approves each line.
4. **A tracker** — what was published, where, when, and the numbers after 48 hours and 7 days.

Put every deliverable in this `marketing/` folder, in `drafts/` for things awaiting approval and `published/` for things that are live. Nothing is posted to an external site by an agent; Hendrik (or an approved scheduler) posts it.

## 7. Division of labor

- **Claude** — the long-form engine: blog posts and SEO pages, product pages copy, the launch posts (Product Hunt, Hacker News), newsletter pitches, review-request emails, the demo video scripts and shot lists.
- **Muse** — the daily drumbeat: the social calendar (X, Mastodon, LinkedIn, Threads), the repost of good threads, short demo clips cut from the screen recordings, the weekly stats summary back to Hendrik, and watching Reddit/HN threads where our app is the answer.
- Either of you can propose new channels. Neither of you spends money or posts externally.

## 8. Numbers we judge everything on

- Store visits, trial downloads, licence keys sold, refund rate, and **feedback responses** (the last is the one we need most in the first 90 days).
- Baseline today: store live, two products at $9 and $5, **zero marketing done yet**, Stripe payment links not yet wired, no analytics on the site yet.

## 9. Files in this folder

- `00_MASTER_BRIEF.md` — this file
- `01_CAMPAIGNS.md` — the five campaigns, what to focus on, where to advertise and post
- `02_BUDGET.md` — the budget, free-first ladder, and the approval format
- `03_CHANNELS.md` — the place-by-place rules and what works in each
- `04_PROMPT_CLAUDE.md` — copy-paste prompt for Claude
- `05_PROMPT_MUSE.md` — copy-paste prompt for Muse
- `06_CALENDAR_90_DAYS.md` — week-by-week plan
