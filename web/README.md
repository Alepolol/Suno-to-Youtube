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

## Payments (Stripe)

- Monthly and yearly: card subscriptions, every 31 or 366 days. Stripe charges the card.
- Lifetime: one payment. FPX shows there only if it is switched on in Stripe.
- Buyers keep the price they signed up for when `worker/plans.js` changes.
- CHIP was removed on 2 January 2027. Nobody had a saved CHIP card.
- Orders bought before renewals existed are single payments and are never charged again.
- `worker/renew.js` runs daily and only asks Stripe about renewals whose message got lost.
- Full refunds and disputes switch Pro off and are listed in the `stripe_review_events` table.

Webhook address: `https://optirender.app/api/stripe/webhook`. Events it understands:
checkout.session.completed, checkout.session.async_payment_succeeded, invoice.paid,
invoice.payment_failed, customer.subscription.updated, customer.subscription.deleted,
charge.refunded, charge.dispute.created.
