// Envío de formularios (contacto y encuesta de novios) por correo vía Resend.
// Requiere la variable de entorno RESEND_API_KEY (configurada en Netlify, nunca en el repo).
// Opcionales: CONTACT_TO_EMAIL (destino), CONTACT_FROM (remitente).
//
// Contrato: POST JSON { campo: valor, ... }. Los campos que empiezan con "_" son
// metadatos: _subject (asunto), _replyto (correo para responder), _gotcha (honeypot).
// Responde 200 {ok:true} solo si Resend aceptó el correo; si no, 4xx/5xx (el cliente
// usa Formspree como respaldo).

const TO = process.env.CONTACT_TO_EMAIL || 'casonaelcastillo1933@gmail.com';
const FROM = process.env.CONTACT_FROM || 'Casona El Castillo <onboarding@resend.dev>';

const MAX_BYTES = 50 * 1024;
const MAX_FIELDS = 80;

const esc = (s) =>
  String(s)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');

// Evita inyección de saltos de línea en cabeceras (asunto / reply-to).
const oneLine = (s) => String(s).replace(/[\r\n]+/g, ' ').trim().slice(0, 200);

const json = (statusCode, body) => ({
  statusCode,
  headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store' },
  body: JSON.stringify(body),
});

exports.handler = async (event) => {
  if (event.httpMethod !== 'POST') return json(405, { ok: false, error: 'method' });

  const apiKey = process.env.RESEND_API_KEY;
  if (!apiKey) return json(500, { ok: false, error: 'not_configured' });

  if ((event.body || '').length > MAX_BYTES) return json(413, { ok: false, error: 'too_large' });

  let data;
  try {
    data = JSON.parse(event.body || '{}');
  } catch {
    return json(400, { ok: false, error: 'bad_json' });
  }
  if (!data || typeof data !== 'object' || Array.isArray(data)) {
    return json(400, { ok: false, error: 'bad_body' });
  }

  // Honeypot: a los bots se les responde OK sin enviar nada.
  if (data._gotcha) return json(200, { ok: true });

  const entries = Object.entries(data).filter(
    ([k, v]) => !k.startsWith('_') && v !== null && v !== undefined && String(v).trim() !== '',
  );
  if (entries.length === 0) return json(400, { ok: false, error: 'empty' });
  if (entries.length > MAX_FIELDS) return json(400, { ok: false, error: 'too_many_fields' });

  const subject = oneLine(data._subject || 'Nueva solicitud de cotización · casonafundoelcastillo.cl');
  const replyTo = oneLine(data._replyto || '');
  const validReplyTo = /^[^\s@<>]+@[^\s@<>]+\.[^\s@<>]+$/.test(replyTo) ? replyTo : undefined;

  const rows = entries
    .map(
      ([k, v]) =>
        `<tr><td style="padding:8px 12px;border:1px solid #e8ddd0;background:#faf6ef;font-weight:600;vertical-align:top;white-space:nowrap">${esc(k)}</td>` +
        `<td style="padding:8px 12px;border:1px solid #e8ddd0;white-space:pre-wrap">${esc(String(v).slice(0, 5000))}</td></tr>`,
    )
    .join('');
  const html =
    `<div style="font-family:Arial,Helvetica,sans-serif;font-size:14px;color:#2b2b2b">` +
    `<table style="border-collapse:collapse;max-width:640px">${rows}</table></div>`;
  const text = entries.map(([k, v]) => `${k}: ${String(v).slice(0, 5000)}`).join('\n');

  try {
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        from: FROM,
        to: [TO],
        subject,
        html,
        text,
        ...(validReplyTo ? { reply_to: validReplyTo } : {}),
      }),
      signal: AbortSignal.timeout(15000),
    });
    if (!res.ok) {
      // Se registra el motivo en los logs de Netlify (no se devuelve al cliente).
      console.error('Resend error', res.status, await res.text());
      return json(502, { ok: false, error: 'provider' });
    }
    return json(200, { ok: true });
  } catch (err) {
    console.error('Resend fetch failed', err && err.message);
    return json(502, { ok: false, error: 'provider' });
  }
};
