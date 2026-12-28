# Budget — free first, and every paid line comes to Hendrik

**Rule:** nothing is spent without Hendrik's written approval. Claude and Muse recommend, he approves the budget, the money is his call. Everything in tier 0 costs nothing and is running from day one.

All figures are estimates in USD to be checked before anything is bought.

---

## Tier 0 — what we run now, at $0

| Item | Cost | Notes |
|---|---|---|
| Cloudflare / Vercel hosting for the store | $0 | Store already live at https://kineticstore-apps.vercel.app (Vercel hobby); Cloudflare for the domain |
| Store on a proper domain | $0 for now | `desk-suite.hendrikexec.com` or similar subdomain of a domain Hendrik owns — free. A standalone domain is a tier-1 decision |
| Blog and product pages | $0 | Static pages on the store site |
| Demo videos | $0 | Built-in screen recording, Hendrik's voice, YouTube free |
| Product Hunt, Hacker News, Reddit, X, Mastodon, LinkedIn, Threads | $0 | Organic only |
| AlternativeTo, MacUpdate, awesome-mac lists, free listings | $0 | |
| Newsletter / YouTube outreach | $0 | A free licence key is the only cost |
| Feedback form and post-sale emails | $0 | Built into the site and sent by hand |
| Analytics | $0 | Cookieless page counter (Cloudflare Web Analytics free); no cookies banner needed if no tracking cookies |
| Chatbot on the site | $0 | Free FAQ assistant, no API key needed. Optional AI upgrade inside Cloudflare Workers AI free allowance |

**Tier 0 total: $0.00.** This is enough to get the first sales and the first real feedback.

---

## Tier 1 — the costs that are not marketing, but the store can't sell properly without them

| Item | Cost | Why | Status |
|---|---|---|---|
| Apple Developer Program | **$99 / year** | Needed to sign and notarize the Mac apps so a buyer can open them without a Gatekeeper warning. Without it every buyer sees "app is damaged" or has to right-click → Open | Requires Hendrik to enroll (his Apple ID, his card) |
| Stripe fees | **2.9% + $0.30** per sale | Payment processing. On a $9 sale that is $0.56; on a $49 bundle $1.72 | Automatic, no approval needed |
| Standalone domain (optional) | ~$10–$15 / year | `kineticstore.com` or similar, only if Hendrik wants the name on its own | Recommend: wait until the first $200 comes in |

**Tier 1 total to launch properly: $99 once a year, plus Stripe's cut on each sale.**

---

## Tier 2 — paid marketing, only after 30 days of tier 0 with numbers to judge

| # | Test | Budget cap | Length | Stop rule |
|---|---|---|---|---|
| 1 | Reddit ads — r/macapps, r/mac, r/macsetups, image or 15-second clip | $60 | 7 days | Stop if cost per trial download > $3 |
| 2 | Apple Search Ads — exact match on 5–8 problem phrases | $50 | 7 days | Stop if cost per trial > $2.50 |
| 3 | Newsletter sponsorship — one mid-size Mac or productivity newsletter | $150 | one slot | Only if it has a readership that has heard of one of the apps |
| 4 | YouTube sponsorship — one indie Mac channel | $200 | one video | Only after an unpaid review has happened |
| 5 | Launch boost — one week of X or LinkedIn promotion of the launch post | $30 | 7 days | Stop if cost per visit > $0.50 |

**Tier 2 full ladder: $490 over 90 days, released one test at a time.** We recommend a $100 cap for the first 30 days after the free campaigns have run.

---

## The one-page budget request — Claude and Muse use this exact format

Copy this into `marketing/drafts/budget_requests.md`, one block per ask. No block, no money.

```
BUDGET REQUEST — <short name>
Campaign:  C5 / <which campaign>
What we buy: <channel, exact placement>
Cost:        $<amount> (one-time / per day / per month)
Why now:     <the one sentence that makes this worth it>
Free alternative we already tried: <what we did for free and what it got us>
Expected:    <visits, trials or sales — a number, with what it is based on>
Stop rule:   <when we kill it>
Approved by Hendrik: [ ] yes  [ ] no  [ ] not yet — date:
```

Rules for the request:
- one ask at a time per channel, never a bundle of five
- every paid test needs a free version already done
- report the real result 7 days after it ends, win or lose, in the same file
- recurring charges (ad accounts on auto-renew) are never requested

---

## Money in, first 90 days — the honest version

The store sells $9 and $5 apps with a 14-day free trial. There is no audience yet, no traffic and no email list. Reasonable target for the first 90 days is **tens of sales, not hundreds**: somewhere between $100 and $500 gross, which pays the Apple Developer fee and little more.

The point of the first 90 days is not revenue. It is: our first real customers, our first feedback, a signing certificate, a set of blog posts that keep bringing visits, and one channel that works well enough to justify spending more on it.
