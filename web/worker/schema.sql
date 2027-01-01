-- One row per Pro subscription bought on the web.
CREATE TABLE IF NOT EXISTS subs (
  order_id     TEXT PRIMARY KEY,   -- our own random id, sent to CHIP as "reference"
  pro_key      TEXT UNIQUE NOT NULL, -- secret the browser keeps to prove Pro
  email        TEXT NOT NULL,
  plan         TEXT NOT NULL,      -- 'monthly' or 'yearly'
  status       TEXT NOT NULL,      -- 'created', 'active', 'past_due', 'ended'
  paid_until   INTEGER,            -- Pro lasts until this time (ms since 1970)
  token_id     TEXT,               -- CHIP purchase id that holds the saved card
  client_id    TEXT,               -- CHIP client id (needed to delete the card)
  cancelled    INTEGER NOT NULL DEFAULT 0,
  claimed      INTEGER NOT NULL DEFAULT 0,
  last_charge  INTEGER,            -- when we last tried to renew
  first_purchase TEXT,             -- CHIP purchase id of the first payment (to double-check it)
  created_at   INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS subs_due ON subs (status, paid_until);

-- CHIP purchases we have already counted, so repeated callbacks do nothing.
CREATE TABLE IF NOT EXISTS payments (
  purchase_id TEXT PRIMARY KEY,
  order_id    TEXT NOT NULL,
  amount      INTEGER NOT NULL,
  paid_at     INTEGER NOT NULL
);

-- Stripe Billing is isolated from the legacy CHIP renewal worker.
CREATE TABLE IF NOT EXISTS stripe_orders (
  order_id TEXT PRIMARY KEY REFERENCES subs(order_id),
  origin TEXT NOT NULL,
  session_id TEXT UNIQUE,
  subscription_id TEXT UNIQUE,
  risk_hold INTEGER NOT NULL DEFAULT 0,
  last_event_at INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS pro_claims (
  order_id TEXT PRIMARY KEY REFERENCES subs(order_id),
  nonce TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS stripe_review_events (
  event_id TEXT PRIMARY KEY, order_id TEXT NOT NULL, kind TEXT NOT NULL, created_at INTEGER NOT NULL
);
