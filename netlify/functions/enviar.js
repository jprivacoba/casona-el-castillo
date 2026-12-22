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

// Correo estricto: solo caracteres de dirección normales (sin ? & # % , ; etc.), para que no
// pueda inyectar parámetros en el enlace mailto: ni en el Reply-To.
const EMAIL_RE = /^[A-Za-z0-9._+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$/;
const safeEmail = (v) => {
  const e = oneLine(v || '');
  return e.length <= 120 && EMAIL_RE.test(e) ? e : '';
};


// ───────────── Plantilla del correo ─────────────
const C = { cream: '#FAF7F3', creamAlt: '#F3EBE0', gold: '#B8935A', goldLight: '#D4B483', dark: '#1E1710', text: '#2A2118', muted: '#8A8077', line: '#E8DDD0' };
const FONT = "Arial,Helvetica,sans-serif";
const SERIF = "Georgia,'Times New Roman',serif";

const LABELS = {
  nombre: 'Nombre',
  celular: 'Celular',
  correo: 'Correo',
  tipo_evento: 'Tipo de evento',
  fecha_aproximada: 'Fecha aproximada',
  numero_invitados: 'N° de invitados',
  mensaje: 'Mensaje',
};
const prettyKey = (k) => LABELS[k] || k.replace(/^\d+\s*·\s*/, '').replace(/_/g, ' ').replace(/^./, (c) => c.toUpperCase());

// Celular chileno → formato internacional para wa.me (solo dígitos).
function waNumber(raw) {
  const d = String(raw || '').replace(/\D/g, '');
  if (d.length === 8) return '569' + d;
  if (d.length === 9 && d.startsWith('9')) return '56' + d;
  if (d.length >= 9 && d.length <= 15) return d;
  return '';
}

const button = (href, label, primary) =>
  `<a href="${esc(href)}" style="display:inline-block;margin:0 8px 8px 0;padding:11px 20px;border-radius:4px;font:700 12px ${FONT};letter-spacing:1.2px;text-transform:uppercase;text-decoration:none;` +
  (primary ? `background:${C.gold};color:#ffffff;border:1px solid ${C.gold}` : `background:#ffffff;color:${C.dark};border:1px solid ${C.goldLight}`) +
  `">${esc(label)}</a>`;

const shell = (kicker, title, body, footer) =>
  `<!doctype html><html lang="es"><body style="margin:0;padding:0;background:${C.creamAlt}">` +
  `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:${C.creamAlt};padding:24px 12px"><tr><td align="center">` +
  `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:620px;background:#ffffff;border:1px solid ${C.line};border-radius:8px;overflow:hidden">` +
  `<tr><td style="background:${C.dark};padding:26px 32px">` +
  `<div style="font:700 11px ${FONT};letter-spacing:3px;color:${C.goldLight};text-transform:uppercase">${esc(kicker)}</div>` +
  `<div style="font:600 24px ${SERIF};color:#ffffff;margin-top:8px">${esc(title)}</div>` +
  `<div style="height:2px;width:48px;background:${C.gold};margin-top:14px"></div></td></tr>` +
  `<tr><td style="padding:28px 32px;font:14px/1.6 ${FONT};color:${C.text}">${body}</td></tr>` +
  `<tr><td style="background:${C.cream};border-top:1px solid ${C.line};padding:16px 32px;font:12px/1.5 ${FONT};color:${C.muted}">${footer}</td></tr>` +
  `</table></td></tr></table></body></html>`;

const cell = (label, value) =>
  `<td valign="top" style="padding:0 16px 16px 0"><div style="font:700 10px ${FONT};letter-spacing:1.5px;color:${C.muted};text-transform:uppercase">${esc(label)}</div>` +
  `<div style="font:15px/1.4 ${FONT};color:${C.dark};margin-top:3px">${value ? esc(value) : `<span style="color:${C.muted}">—</span>`}</div></td>`;

function renderContact(d, extras, when) {
  const nombre = d.nombre || 'Sin nombre';
  const correo = safeEmail(d.correo);
  const wa = waNumber(d.celular);
  const tel = wa ? '+' + wa : '';
  const subjectRe = encodeURIComponent('Tu consulta en Casona El Castillo');
  const saludo = encodeURIComponent(`Hola ${String(nombre).split(' ')[0]}, te escribimos de Casona El Castillo por tu consulta.`);

  const botones = [
    correo && button(`mailto:${encodeURIComponent(correo)}?subject=${subjectRe}`, 'Responder por correo', true),
    wa && button(`https://wa.me/${wa}?text=${saludo}`, 'WhatsApp', !correo),
    tel && button(`tel:${tel}`, 'Llamar', false),
  ].filter(Boolean).join('');

  const chip = d.tipo_evento
    ? `<span style="display:inline-block;margin-top:8px;padding:4px 12px;border-radius:20px;background:${C.creamAlt};color:${C.gold};font:700 11px ${FONT};letter-spacing:1px;text-transform:uppercase">${esc(d.tipo_evento)}</span>`
    : '';

  const mensaje = d.mensaje
    ? `<div style="margin-top:8px;padding:16px 18px;background:${C.cream};border-left:3px solid ${C.gold};white-space:pre-wrap;font:14px/1.7 ${FONT};color:${C.text}">${esc(d.mensaje)}</div>`
    : '';

  const extra = extras.length
    ? `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:20px;border-top:1px solid ${C.line}">` +
      extras.map(([k, v]) => `<tr><td style="padding:8px 12px 8px 0;border-bottom:1px solid ${C.line};font:700 10px ${FONT};letter-spacing:1.2px;color:${C.muted};text-transform:uppercase;white-space:nowrap">${esc(prettyKey(k))}</td><td style="padding:8px 0;border-bottom:1px solid ${C.line};white-space:pre-wrap">${esc(v)}</td></tr>`).join('') +
      `</table>`
    : '';

  const body =
    `<div style="font:600 22px ${SERIF};color:${C.dark}">${esc(nombre)}</div>${chip}` +
    `<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="margin-top:22px"><tr>` +
    cell('Celular', d.celular) + cell('Correo', d.correo) + `</tr><tr>` +
    cell('Fecha aproximada', d.fecha_aproximada) + cell('N° de invitados', d.numero_invitados) +
    `</tr></table>` +
    (d.mensaje ? `<div style="margin-top:4px;font:700 10px ${FONT};letter-spacing:1.5px;color:${C.muted};text-transform:uppercase">Mensaje</div>${mensaje}` : '') +
    `<div style="margin-top:24px">${botones}</div>` + extra;

  return shell('Casona El Castillo', 'Nueva solicitud de cotización', body,
    `Enviado desde casonafundoelcastillo.cl · ${esc(when)}.<br>Respondiendo este correo le escribes directamente al cliente.`);
}

function renderGeneric(entries, kicker, title, when) {
  const rows = entries
    .map(([k, v]) =>
      `<tr><td valign="top" style="padding:10px 14px 10px 0;border-bottom:1px solid ${C.line};font:700 10px ${FONT};letter-spacing:1.2px;color:${C.muted};text-transform:uppercase;width:38%">${esc(prettyKey(k))}</td>` +
      `<td valign="top" style="padding:10px 0;border-bottom:1px solid ${C.line};white-space:pre-wrap">${esc(String(v).slice(0, 5000))}</td></tr>`)
    .join('');
  return shell(kicker, title, `<table role="presentation" width="100%" cellpadding="0" cellspacing="0">${rows}</table>`,
    `Enviado desde casonafundoelcastillo.cl · ${esc(when)}.`);
}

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
  const validReplyTo = safeEmail(data._replyto) || undefined;

  const when = new Date().toLocaleString('es-CL', { timeZone: 'America/Santiago', dateStyle: 'long', timeStyle: 'short' });
  const clean = (v) => String(v).slice(0, 5000);
  let html;
  let text;
  if (data.formulario === 'encuesta_novios') {
    const rowsE = entries.filter(([k]) => k !== 'formulario');
    html = renderGeneric(rowsE, 'Casona El Castillo', 'Encuesta de satisfacción de novios', when);
    text = rowsE.map(([k, v]) => `${prettyKey(k)}: ${clean(v)}`).join('\n');
  } else {
    const known = ['nombre', 'celular', 'correo', 'tipo_evento', 'fecha_aproximada', 'numero_invitados', 'mensaje'];
    const d = Object.fromEntries(known.map((k) => [k, data[k] ? clean(data[k]).trim() : '']));
    const extras = entries.filter(([k]) => !known.includes(k) && k !== 'formulario').map(([k, v]) => [k, clean(v)]);
    html = renderContact(d, extras, when);
    text = [
      ...known.filter((k) => d[k]).map((k) => `${prettyKey(k)}: ${d[k]}`),
      ...extras.map(([k, v]) => `${prettyKey(k)}: ${v}`),
    ].join('\n');
  }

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
