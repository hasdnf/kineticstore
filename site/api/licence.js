// Verifies a Snapfold / Perch licence key.
//
// A key is the Stripe Checkout Session id from a paid purchase (cs_live_… or
// cs_test_…). Nothing is stored here.
//
// If this project has STRIPE_SECRET_KEY set (a restricted key with read access
// to Checkout Sessions) the check goes straight to Stripe. Until then it is
// relayed to the store endpoint that already checks the same Stripe account.

const KEY_RE = /^cs_(live|test)_[A-Za-z0-9]{10,}$/;
const FALLBACK = 'https://prism-navycec-2738.vercel.app/api/licence';

function send(res, status, body) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(body));
}

module.exports = async function handler(req, res) {
  if (req.method !== 'GET' && req.method !== 'POST') {
    return send(res, 405, { ok: false, error: 'Method not allowed.' });
  }

  let key = '';
  if (req.method === 'GET') {
    key = new URL(req.url, 'http://x').searchParams.get('key') || '';
  } else {
    let raw = '';
    try { for await (const chunk of req) raw += chunk; } catch { /* ignore */ }
    try { key = (JSON.parse(raw || '{}').key) || ''; } catch { key = ''; }
  }
  key = String(key).trim();

  if (!KEY_RE.test(key)) {
    return send(res, 400, { ok: false, error: 'That does not look like a licence key. It starts with cs_live_' });
  }

  const secret = process.env.STRIPE_SECRET_KEY;
  if (!secret) {
    try {
      const r = await fetch(FALLBACK + '?key=' + encodeURIComponent(key));
      const j = await r.json();
      return send(res, r.status, { ok: !!j.ok, error: j.error });
    } catch {
      return send(res, 502, { ok: false, error: 'Could not reach the licence server.' });
    }
  }

  let r, j;
  try {
    r = await fetch('https://api.stripe.com/v1/checkout/sessions/' + encodeURIComponent(key), {
      headers: { Authorization: 'Bearer ' + secret },
    });
    j = await r.json();
  } catch {
    return send(res, 502, { ok: false, error: 'Could not reach Stripe to check the licence.' });
  }

  if (r.status === 404) return send(res, 404, { ok: false, error: 'No such licence key.' });
  if (!r.ok) {
    const msg = (j && j.error && j.error.message) || ('Stripe returned ' + r.status);
    return send(res, 502, { ok: false, error: msg });
  }

  const paid = j.payment_status === 'paid' || j.payment_status === 'no_payment_required';
  if (!paid || j.status !== 'complete') {
    return send(res, 402, { ok: false, error: 'That checkout was not paid.' });
  }
  return send(res, 200, { ok: true });
};
