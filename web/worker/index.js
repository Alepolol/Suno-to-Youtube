import { checkout } from './routes/checkout.js';
import { callback } from './routes/callback.js';
import { claim } from './routes/claim.js';
import { status, cancel } from './routes/status.js';
import { stripeCheckout } from './routes/stripe-checkout.js';
import { stripeWebhook } from './routes/stripe-webhook.js';
import { count } from './routes/count.js';
import { renewAll } from './renew.js';
import { json } from './http.js';

// The whole server: a Cloudflare Worker (free plan). It serves the web app's
// files, and the few /api/ routes that sell and check Pro through CHIP or Stripe.
// Videos are never sent here: they are made in the user's browser.

const ROUTES = {
  'POST /api/checkout': checkout,
  'POST /api/chip/callback': callback,
  'POST /api/claim': claim,
  'POST /api/status': status,
  'POST /api/cancel': cancel,
  'POST /api/stripe/checkout': stripeCheckout,
  'POST /api/stripe/webhook': stripeWebhook,
  'POST /api/count': count,
};

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const route = ROUTES[`${request.method} ${url.pathname}`];
    if (route) {
      try {
        return await route(request, env);
      } catch (e) {
        console.error(e.message, JSON.stringify(e.data ?? null));
        return json({ error: 'Something went wrong. Please try again.' }, 500);
      }
    }
    if (url.pathname.startsWith('/api/')) return json({ error: 'Not found' }, 404);
    return env.ASSETS.fetch(request);
  },

  async scheduled(_event, env, ctx) {
    ctx.waitUntil(renewAll(env));
  },
};