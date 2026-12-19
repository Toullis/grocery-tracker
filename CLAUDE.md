# Grocery Tracker — project notes for Claude Code

Read this file before every change.

## What the app is

A mobile-first web app (PWA) to track grocery spending.
The user photographs a supermarket receipt, the photo is stored in the cloud,
AI reads it into structured data (store, date, items, prices, total), and the
app shows analytics (spend per month, per store, per category).

Built by Panos, who is not a full-time developer: keep things simple and explain changes in plain English.

## Stack and how it deploys

- **Code:** plain HTML, CSS and JavaScript. No build step, no frameworks, no npm.
- **GitHub repo:** `Toullis/grocery-tracker` (public — so never commit secrets).
- **Hosting:** Netlify project `toullis-grocery-tracker` → https://toullis-grocery-tracker.netlify.app
  Netlify publishes `main` automatically. Other branches get a Deploy Preview.
- **Backend:** Supabase project `grocery-tracker` (Frankfurt, free plan)
  - Project URL: https://vkkvnduazcxcnuxytqya.supabase.co
  - Publishable key (`sb_publishable_…`): safe in the app; kept in `config.js`.
  - Auth: email + password (Google sign-in later).
  - Storage: private bucket `receipts` (5 MB max; jpeg, png, webp).
  - Database: Postgres tables with Row Level Security (RLS) on.
  - Edge Functions: server-side code (AI receipt reading).
- **Workflow:** Panos asks Claude Code → Claude Code edits and commits locally →
  Panos tests on `localhost:8000` → Panos pushes with GitHub Desktop → Netlify publishes.

## Files

- `index.html` — the app (HTML, CSS, JS in one file unless it grows too big).
- `config.js` — Supabase URL and publishable key only.
- `sw.js` — service worker (offline cache). Has a `CACHE` version string.
- `manifest.json` — PWA install settings (name, colours, icons).
- `icons/` — app icons.
- `supabase/` — SQL scripts and Edge Function code, kept for the record.
  Netlify doesn't run these; Panos runs them in the Supabase dashboard.

## Data rules (most important)

- Every table has a `user_id` column = `auth.uid()`, and RLS so a user can only
  see and change their own rows.
- Receipt photos go to the `receipts` bucket at `{user_id}/{receipt_id}.jpg`.
  Storage policies only allow a user to read and write their own folder.
- Shrink photos in the browser before uploading (long edge about 1600 px, JPEG, under 1 MB).
- Never delete or rename existing tables or columns without asking first. Add new ones instead.
- Money is stored as `numeric(10,2)`, never as floating point.

## Secrets (never break these)

- **Never** put the Supabase secret key (`sb_secret_…`) or any AI API key in the app code,
  in `config.js`, or anywhere in the repo.
- AI keys live only as Supabase Edge Function secrets.
- The app calls the Edge Function; the Edge Function calls the AI.

## AI receipt reading

- The Edge Function reads the photo, asks the AI for JSON (store, date, items with
  quantity, price, discount, category, and the receipt total), then saves the rows.
- **Total check:** the sum of item lines (after discounts) must equal the receipt total.
  If it doesn't, save the receipt with status `needs_review` so the user can fix it.
- Receipts can be in Greek or English. Keep product names as printed on the receipt.

## Rules for every change

1. Small, focused changes. Don't rewrite working code.
2. Bump `CACHE` in `sw.js` on every release.
3. Same look everywhere: colours from `:root` CSS variables, mobile first.
4. Comments: short, plain English, explain *why*.
5. Commit message: `vNN: short description`. No co-author lines.
6. **Don't push.** Panos pushes himself.
7. No zip files. Git is the archive.
8. Test before handing over: app opens, login works, upload works, no console errors.

## What to hand back after a change

- The version number (vNN) and a one-line summary.
- Whether the change touches data, storage or the Edge Function.
  If yes, recommend a branch + Deploy Preview before merging to `main`.
- Any SQL to run in Supabase, separately and clearly marked.
- Any Edge Function to deploy, with the exact steps.

## Known limits

- Supabase free projects pause after 1 week with no activity. Restore in the dashboard.
- Free plan: 500 MB database, 1 GB file storage.
- Default Supabase email sending is rate-limited until a custom SMTP sender is set up.
- Netlify publishes everything in the repo, so this file is publicly readable. It holds no secrets.
