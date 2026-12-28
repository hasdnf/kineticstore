// KineticStore feedback / waitlist / unanswered-question collector.
//
// POST { kind: "feedback" | "waitlist" | "chat_unknown", app, email, message }
//
// Delivers to whichever of these is configured on the Vercel project — no database:
//   RESEND_API_KEY + FEEDBACK_TO (+ optional FEEDBACK_FROM)  → emailed with Resend
//   FEEDBACK_WEBHOOK_URL                                     → POSTed as JSON (Zapier, Make, Google Apps Script, anything)
// With neither set it answers 501 and the feedback page falls back to a plain email link.

function send(res, status, body) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json; charset=utf-8');
  res.setHeader('Cache-Control', 'no-store');
  res.end(JSON.stringify(body));
}

module.exports = async function handler(req, res) {
  if (req.method !== 'POST') return send(res, 405, { ok: false, error: 'Method not allowed.' });

  let body = {};
  try {
    let raw = '';
    for await (const chunk of req) raw += chunk;
    body = JSON.parse(raw || '{}');
  } catch { return send(res, 400, { ok: false, error: 'Bad request.' }); }

  const kind = String(body.kind || 'feedback').slice(0, 20);
  const app = String(body.app || '').slice(0, 60);
  const email = String(body.email || '').slice(0, 200);
  const message = String(body.message || '').slice(0, 4000).trim();

  if (kind !== 'waitlist' && message.length < 3) return send(res, 400, { ok: false, error: 'Nothing to send.' });
  if (kind === 'waitlist' && !email) return send(res, 400, { ok: false, error: 'Email needed for the list.' });
  if (email && !/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(email)) return send(res, 400, { ok: false, error: 'That email does not look right.' });

  const record = { kind, app, email, message, at: new Date().toISOString() };

  const resend = process.env.RESEND_API_KEY;
  const to = process.env.FEEDBACK_TO;
  const from = process.env.FEEDBACK_FROM || 'KineticStore <onboarding@resend.dev>';
  const hook = process.env.FEEDBACK_WEBHOOK_URL;

  if (resend && to) {
    try {
      const r = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: { Authorization: 'Bearer ' + resend, 'Content-Type': 'application/json' },
        body: JSON.stringify({
          from, to: [to],
          subject: kind === 'waitlist' ? 'Waitlist signup — ' + (app || 'store')
                 : kind === 'chat_unknown' ? 'Chat question we could not answer'
                 : 'Store feedback — ' + (app || 'store'),
          text: (kind === 'waitlist' ? 'Email: ' + email : 'From: ' + (email || '(no email)') + '\nApp: ' + app + '\n\n' + message) +
                '\n\n—\nWhat we do next: reply and fix if it is a bug; anything asked twice becomes an FAQ line; anything broken becomes an issue.'
        })
      });
      if (!r.ok) return send(res, 502, { ok: false, error: 'Could not send the message right now. Email hendrik@hendrikexec.com instead.' });
      return send(res, 200, { ok: true });
    } catch {
      return send(res, 502, { ok: false, error: 'Could not send the message right now. Email hendrik@hendrikexec.com instead.' });
    }
  }

  if (hook) {
    try {
      const r = await fetch(hook, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(record) });
      if (!r.ok) return send(res, 502, { ok: false, error: 'Could not store the message right now.' });
      return send(res, 200, { ok: true });
    } catch {
      return send(res, 502, { ok: false, error: 'Could not store the message right now.' });
    }
  }

  return send(res, 501, { ok: false, error: 'The form is not wired up yet. Email hendrik@hendrikexec.com.' });
};
