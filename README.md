# KineticStore — the Desk Suite

Small, one-job Mac apps. One-time payment, 14-day trial, no account, no subscription, no telemetry.

**Live store:** https://kineticstore-apps.vercel.app

| Product | What it does | Price | Status |
|---|---|---|---|
| Snapfold | Window snap zones on every display | $9 | On sale |
| Perch | The Dock on every display | $5 | On sale |
| Above All Else | Always-on-top sticky: clock, today's meetings, your big todos | $12 | In build — waitlist on the store |
| FocusGuard | Stops apps stealing focus mid-sentence | — | Planned |
| Big TV | One window across two screens | — | Planned |
| Prism | Multi-model AI round table | — | Planned |
| Pretzel | Offline-first local AI assistant | — | Planned |

## What is in this repo

- `site/` — the store: static pages + Vercel serverless functions (`api/licence.js` licence check, `api/feedback.js` feedback/waitlist collector), the FAQ (`faq.js`) and the chat widget (`chat.js`).
- `marketing/` — the marketing brief, the five campaigns, the budget and approval format, channel rules, the Claude and Muse prompts, the 90-day calendar, and the business answers (licensing, support, AI, App Store).
- `build.sh`, `notarize.sh`, `shared/`, `snapfold/`, `perch/` — how the two live apps are built and licence-gated (sources are not in this repo yet).

## Run the store locally

```
cd site
python3 -m http.server 8080     # static pages
```

The API functions only run under `vercel dev` or on Vercel.

## Deploy

```
cd site
vercel --prod --yes
```

## Environment variables (Vercel project `kineticstore-apps`)

| Name | What it does | Needed |
|---|---|---|
| `STRIPE_SECRET_KEY` | Restricted key with read on Checkout Sessions — makes `api/licence.js` check Stripe directly | Recommended |
| `RESEND_API_KEY` + `FEEDBACK_TO` | Emails feedback and waitlist signups | Optional |
| `FEEDBACK_WEBHOOK_URL` | POSTs the same records as JSON to any endpoint | Alternative to Resend |

With neither feedback variable set, `api/feedback.js` answers 501 and the pages fall back to a plain email link.
