# Where to post — the channel rules

Each channel: who is there, what works, what gets you banned, the format to use. Read the current rules on the day you post; they change.

---

## Reddit — the highest-value free channel for apps like ours

**r/macapps** (~300k): the single best fit. Developer posts are allowed but must follow the sub's rules — read the sidebar the day you post, usually requires a [Dev] flair or tag and the post must not be a bare link. Format: the problem in one line, a GIF or a screenshot, the price, a trial link, and a plain line that you made it. Replies for the first 2 hours matter more than the post. Never post two weeks in a row.

**r/mac** (~2M): no self-promotion — only post when someone asks "what window manager do you use?" and answer honestly, disclose you are the maker, and only when the app genuinely fits.

**r/macsetups**: screenshot posts only. The screenshot has to be a real, nice desk with the product visible. The panel on a real screen with a keyboard in the frame. No link in the title; the link goes in a comment if asked.

**r/productivity**: the story of the problem, not the product. One post per month at most.

**r/selfhosted, r/webdev, r/macosbeta** — only if a thread asks exactly what we solve.

**Rules that get you banned:** posting the same link to several subs the same day, link-only posts, fake "just found this app" posts, deleting a post that went badly and reposting it.

---

## Hacker News — one honest shot per product

`Show HN: <name> – <plain description>`. Text post, what it does, what it does not do, tech in one line (native Swift, no dependencies, no account, no telemetry), the price, the trial link. Post 8–10am ET, Tuesday–Thursday. No exclamation marks. No marketing language. Be in the thread for 4 hours and answer everything, including the hostile comments. One Show HN per product, never again.

---

## Product Hunt

An "upcoming" page from the day the app is packaged. Launch Tuesday–Thursday at 00:01 PT. Assets: icon, 4–6 screenshots, a 30-second clip, a 1,200-character description, the maker's first comment (the problem, the honest limitations, the price, the trial). Never ask for votes; ask people who have used it to leave an honest comment. Reply to every comment.

---

## X / Mastodon / Threads / LinkedIn

- **X**: the 15-second clip, then the line. Three posts a week, one of them the demo, one a build-in-public note, one a plain link. No hashtags beyond one.
- **Mastodon** (tech-leaning, kind to indie makers): the same clips, a little more detail, links welcome.
- **LinkedIn**: the build story for Hendrik's network. First person, plain, no corporate speak. Works because his network is real people who know him.
- **Threads**: the shortest version.
Rule for all: a video is worth five sentences. Write like a person, not a brand.

---

## YouTube

Long-form walkthrough and the Shorts cuts. Title pattern: "I built a Mac app that ...", or "Snapfold — window snapping without the clutter (2 min)". Description: one paragraph, the store link, the price. No stock music, no intro animation, real screen, real voice.

**Outreach to indie Mac YouTubers and newsletter writers:** 4–6 sentences. Who you are, what the app does, one line on why it might fit their audience, a free licence key, no obligation. Send one and drop it. Never follow up more than once.

---

## Store listings (free, permanent, slow)

- **AlternativeTo** — submit each app, list competitors truthfully
- **MacUpdate** — submit, needs a download file
- **Product Hunt** — as above
- **awesome-mac**-type GitHub lists — a pull request that follows the list's own rules, disclosed
- **Setapp** — a paid marketplace with revenue share. Apply after the apps are notarized; it puts an app in front of people who already pay for Mac apps
- **Homebrew Cask** — once the DMG is signed and stable

---

## The blog on the store site

The long tail. Every post answers one question a real person typed into a search engine and ends with the product page. Titles and order in `01_CAMPAIGNS.md` C1. Each post: a date, an author line (Hendrik Schoeman), a screenshot, and a link to the app. No email pop-up before the reader has scrolled half the page.

---

## Feedback and post-sale (built into the site)

- `/feedback` page — one box, optional email, which app. The thank-you page after purchase links to it.
- The day-0, day-3, day-14, day-30 emails in `01_CAMPAIGNS.md` C4.
- Public changelog page, dated, "you asked for this".
- Never solicit a star rating; solicit a complaint.

---

## What we watch and where

Store visits and conversions in the analytics the site already reports (Vercel Analytics — free tier), the licence API log, and a plain spreadsheet: date, channel, post title, views, clicks, trials, sales, feedback responses. Claude and Muse fill it; it lives in `marketing/tracker.csv`.
