// Grocery Tracker · feedback-email
// A Database Webhook calls this for every new row in public.feedback. It emails the feedback,
// with its photos attached, to admin@mygrocerytracker.app (which forwards to your inbox), then notes
// the time in emailed_at. Emails are sent through Resend, from the app's own domain.
//
// Secrets (Supabase → Edge Functions → Secrets):
//   RESEND_API_KEY   the Resend API key (it is the SMTP password; the SMTP user is the word "resend")
//   WEBHOOK_SECRET   the same text as the webhook's x-webhook-secret header
//   FEEDBACK_TO      optional: send to another address instead of admin@mygrocerytracker.app
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided by Supabase.
// Deploy with "Verify JWT" switched OFF: the webhook proves itself with WEBHOOK_SECRET instead.

import nodemailer from 'npm:nodemailer@6.9.16';
import { createClient } from 'npm:@supabase/supabase-js@2';

const env = (name: string) => Deno.env.get(name) ?? '';
const APP_EMAIL = 'admin@mygrocerytracker.app';

// Text from the phone goes into HTML, so it must never be read as HTML
const escape = (text: unknown) => String(text ?? '')
  .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

// The details the app collects, in the order they are most useful for finding a problem
const LABELS: [string, string][] = [
  ['account', 'From'], ['user_id', 'Account ID'], ['household', 'Household'], ['app', 'App version'],
  ['screen', 'Screen'], ['device', 'Phone'], ['language', 'Language'], ['connection', 'Connection'],
  ['list', 'List'], ['errors', 'Recent errors'], ['sent', 'Sent']
];

Deno.serve(async request => {
  if (request.method !== 'POST') return new Response('Method not allowed', { status: 405 });
  if (!env('WEBHOOK_SECRET') || request.headers.get('x-webhook-secret') !== env('WEBHOOK_SECRET')) {
    return new Response('Unauthorized', { status: 401 });
  }

  const payload = await request.json().catch(() => null);
  const row = payload?.record;
  if (payload?.type !== 'INSERT' || payload?.table !== 'feedback' || !row?.id) {
    return new Response('Nothing to do', { status: 200 });
  }

  const admin = createClient(env('SUPABASE_URL'), env('SUPABASE_SERVICE_ROLE_KEY'), { auth: { persistSession: false } });
  const details = row.details ?? {};

  // Photos: attached to the email. A missing one is mentioned instead of stopping the email.
  const attachments = [];
  const missing: string[] = [];
  for (const [index, path] of (row.attachments ?? []).entries()) {
    const { data, error } = await admin.storage.from('feedback-photos').download(path);
    if (error || !data) { missing.push(path); continue; }
    attachments.push({
      filename: `photo-${index + 1}.jpg`,
      content: new Uint8Array(await data.arrayBuffer()),
      contentType: data.type || 'image/jpeg'
    });
  }

  const rows = LABELS
    .filter(([key]) => details[key] !== undefined && details[key] !== '')
    .map(([key, label]) => [label, Array.isArray(details[key]) ? details[key].join('\n') : details[key]]);
  if (missing.length) rows.push(['Photos not found', missing.join('\n')]);

  const name = details.name || details.account || 'someone';
  const subject = `Feedback from ${name} (${details.version ?? '?'})`;
  const text = `${row.description}\n\n${rows.map(([label, value]) => `${label}: ${value}`).join('\n')}`;
  const html = `<p style="font-size:15px;line-height:1.5;white-space:pre-wrap">${escape(row.description)}</p>
<table style="border-collapse:collapse;font-size:13px;line-height:1.5;color:#3C4043">
${rows.map(([label, value]) => `<tr><td style="padding:3px 14px 3px 0;color:#5F6368;vertical-align:top">${escape(label)}</td>`
    + `<td style="padding:3px 0;white-space:pre-wrap">${escape(value)}</td></tr>`).join('\n')}
</table>
<p style="font-size:12px;color:#7A6555">Feedback id: ${escape(row.id)}</p>`;

  // Port 465 (SSL): Supabase blocks the other mail ports
  const mailer = nodemailer.createTransport({
    host: 'smtp.resend.com', port: 465, secure: true,
    auth: { user: 'resend', pass: env('RESEND_API_KEY') }
  });

  try {
    await mailer.sendMail({
      from: `"Grocery Tracker" <${APP_EMAIL}>`,
      to: env('FEEDBACK_TO') || APP_EMAIL,
      replyTo: details.email || undefined,
      subject, text, html, attachments
    });
  } catch (err) {
    console.error('Email not sent:', err);
    return new Response('Email not sent', { status: 500 });
  }

  await admin.from('feedback').update({ emailed_at: new Date().toISOString() }).eq('id', row.id);
  return new Response('Sent', { status: 200 });
});
