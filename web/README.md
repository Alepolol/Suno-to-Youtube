# OptiRender for the web (prototype)

The browser version of OptiRender. Same idea as the Android app: pick a song
and a cover, tap Make video, get a 1080p MP4. The video is made on the
user's own computer or phone, so there is no server and no server bill.

## How it works

- Each frame is drawn on a canvas (cover, wave, title card), the same steps
  as the Android FFmpeg recipe.
- The browser's own video encoder (WebCodecs, usually the graphics chip)
  turns the frames into H.264. [Mediabunny](https://mediabunny.dev) (MPL-2.0)
  packs picture and sound into the MP4.
- MP3 and M4A sound is copied into the video unchanged, like the Android app.
  WAV needs the browser's sound encoder.
- We do NOT use ffmpeg.wasm: its standard build includes x264, which is GPL
  and would force the whole app's code to be published (same reason the
  Android app uses the LGPL FFmpeg).

## Code map

| File | What it does |
|---|---|
| `src/main.js` | Wires the page: pick files, preview, make, share |
| `src/ui/` | Drop-down lists, live preview, progress bar |
| `src/app/` | Building the job, daily free limit, share/download, screen-on, browser check |
| `src/render/shapes.js` | Video shapes and fit styles (same as the app) |
| `src/render/frame.js` | Places the cover once: blur fill, black bars or zoom, shade |
| `src/render/wave.js` | The sound wave (Bars, Classic) |
| `src/render/title.js` | Title card for the first 4 seconds |
| `src/render/draw-frame.js` | Draws one frame; used by preview and render |
| `src/render/make-video.js` | The render loop and MP4 packing |
| `src/render/song-track.js` | Copies MP3/M4A sound into the video unchanged (no sound encoder needed, so Safari works) |

## Run it on a computer

```
cd web
npm install
npm run dev      # opens a local test page
npm test         # quick checks that need no browser
npm run build    # makes the site in web/dist
```

## Free and Pro on the web

| | Free | Pro |
|---|---|---|
| Song + cover video, all shapes and fits | yes | yes |
| Videos per day | 3 (kept in this browser) | Unlimited |
| Sound wave | Bars, Classic, white | All 6 looks, 8 colours |
| Title card, slow zoom | yes | yes |
| Photo slideshow (up to 10) | | yes |

Rules live in `src/app/pro-rules.js`, prices in `worker/plans.js` (sen).
Not on the web yet: lyrics, styles, video backgrounds, albums, auto sync.

## How Pro is sold (CHIP)

No login. After paying, the buyer gets a **Pro key** that this browser keeps;
they can copy it to use Pro on another device.

1. `POST /api/checkout` makes a CHIP payment page (card saved for renewals).
2. CHIP calls `POST /api/chip/callback` when paid. Its RSA signature is checked;
   the same callback twice only counts once.
3. The buyer comes back to `/?paid=<order>` and the page swaps the order for the Pro key (`/api/claim`, once only).
4. Every day at 09:00 Malaysia time the Worker charges saved cards due within a day
   (CHIP does not renew by itself). A failed card is retried daily; Pro ends 3 days after the paid time.
5. `Stop renewing` deletes the saved card at CHIP. Pro stays until the paid date.
   FPX payments can't be saved, so they buy one period.

Server code: `worker/` (Cloudflare Worker, free plan, D1 database `worker/schema.sql`).

## Putting it online (Alif does these, all free)

1. CHIP dashboard: copy the **Brand ID** and **Secret key** (test keys first if offered).
2. Cloudflare (free account): Workers & Pages > D1 > create database `optirender`, open its console and paste `worker/schema.sql`.
3. Send Claude the database ID (not secret) so it goes in `wrangler.jsonc`.
4. Workers & Pages > Create > import this GitHub repo: root folder `web`, build command `npm run build`, deploy command `npx wrangler deploy`.
5. In the Worker's settings add secrets `CHIP_SECRET_KEY` and `CHIP_BRAND_ID`, and set `SITE_URL` to the site's address.

## Testing on a computer

`.dev.vars` (never committed) holds test secrets. `npx wrangler dev` runs the
site and server together. The flow was tested against a fake CHIP: checkout,
signed callback (fake signature refused, repeat ignored), claim once, status,
daily renewal, dead card, stop renewing.


## Stripe Billing repair (deployment runbook)

New web purchases use Stripe-hosted Checkout with recurring Billing. Prices are RM5.49 every 31 days and RM53.99 every 366 days, inclusive of applicable tax. Existing CHIP and one-time Stripe purchases remain as originally agreed. Do not convert one-time purchases to subscriptions without a fresh checkout and consent. Android Google Play billing is separate.

Before deploying:
1. Back up the production D1 database and confirm the deployment branch. Use a **separate sandbox Worker and D1 database** to test first. The additive tables in schema.sql are also created idempotently on demand; do not drop or replace existing tables. The existing first_purchase column is retained.
2. Set STRIPE_SECRET_KEY and STRIPE_WEBHOOK_SECRET as encrypted Cloudflare Worker secrets. Use a least-privilege Stripe key; don't commit secrets. Limit checkout creation and claim requests with Cloudflare rate limiting. Keep the sandbox keys out of the live Worker.
3. In the correct Stripe account, register the Worker endpoint /api/stripe/webhook using API version 2026-12-16.endive. Subscribe to checkout.session.completed, checkout.session.async_payment_succeeded, checkout.session.async_payment_failed, invoice.paid, invoice.payment_failed, customer.subscription.created, customer.subscription.updated, customer.subscription.deleted, charge.dispute.created, charge.refunded, and radar.early_fraud_warning.created. Confirm the signing secret belongs to this exact endpoint and mode.
4. Enable Stripe Customer Portal payment method updates and cancellation at period end. Disable plan switching and resuming canceled subscriptions until those flows are explicitly supported. The existing Stop renewing button directly cancels at period end.
5. Verify Checkout creates the exact 31/366-day recurring price, and test successful, canceled, delayed and failed payments, renewal, duplicate event delivery, lost browser response, and cancellation using Stripe test mode. Use Stripe test clocks for renewal testing. Never test forged events against production. The unit tests run with Node 22.13+ via node --test tests/stripe.test.js.
6. Verify tax settings and active registrations in the actual live account with your tax advisor. Prices are inclusive, but automatic Stripe Tax is **not enabled** until registration and the product tax code are confirmed. Review the updated privacy/terms before publishing.
7. Deploy the reviewed branch and verify the real endpoint delivers valid events and rejects invalid signatures. Reconcile existing one-time Stripe order records with successful Stripe Checkout sessions and payments before trusting old entitlements (the previous webhook did not authenticate requests). Do not delete customer data or revoke legitimate paid time without review.
8. Monitor Stripe webhook delivery errors, payment failures and the D1 stripe_review_events table; verified full refunds and disputes suspend access for manual review. Partial refunds and early fraud warnings are recorded for manual review. Decide whether to resume, cancel or refund through Stripe; review active billing for any held subscription. Set up notifications for these operational alerts.

Local tests use mocked Stripe responses and an in-memory database (no real charges); they are not a replacement for a deployed sandbox end-to-end test.
