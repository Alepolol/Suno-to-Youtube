import { findByOrder,upgradeDb } from '../db.js';
import { isPro,publicView,applyPayment } from '../pro.js';
import { getPurchase } from '../chip.js';
import { json,readJson } from '../http.js';
import { ensureStripeDb,stripeByOrder } from '../stripe-db.js';
import { recoverStripe } from '../stripe-billing.js';

export async function claim(request,env) {
  const {order,nonce}=await readJson(request);
  if (typeof nonce !== 'string'||!/^[a-f0-9-]{36}$/.test(nonce)) return json({error:'Reload to recover your purchase.'},400);
  await ensureStripeDb(env); await upgradeDb(env);
  let sub=typeof order==='string'?await findByOrder(env,order):null;
  if (!sub) return json({error:'Order not found.'},404);
  let mapping=await stripeByOrder(env,order);
  if (!isPro(sub)) {
    try {
      if (mapping||sub.first_purchase?.startsWith('cs_')) await recoverStripe(env,sub,mapping);
      else if (sub.first_purchase) {
        const purchase=await getPurchase(env,sub.first_purchase);
        if (purchase.reference===sub.order_id) await applyPayment(env,sub,purchase);
      }
      sub=await findByOrder(env,order); mapping=await stripeByOrder(env,order);
    } catch { return json({waiting:true}); }
  }
  if (!isPro(sub)) return json({waiting:true});
  await env.DB.batch([
    env.DB.prepare('INSERT OR IGNORE INTO pro_claims (order_id,nonce) SELECT order_id,? FROM subs WHERE order_id=? AND claimed=0').bind(nonce,order),
    env.DB.prepare('UPDATE subs SET claimed=1 WHERE order_id=? AND EXISTS (SELECT 1 FROM pro_claims WHERE order_id=? AND nonce=?)').bind(order,order,nonce),
  ]);
  const claim=await env.DB.prepare('SELECT nonce FROM pro_claims WHERE order_id=?').bind(order).first();
  if (claim?.nonce!==nonce) return json({error:'This Pro key was already given out. Use your saved key or contact us.'},409);
  return json({key:sub.pro_key,...publicView(sub,mapping)});
}
