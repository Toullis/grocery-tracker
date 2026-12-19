# Grocery Tracker — project notes for Claude Code

Read this file before every change.

## What the app is

A mobile-first web app (PWA) for groceries. Built by Panos, who is not a full-time developer:
keep things simple and explain changes in plain English.

Side menu sections, built one at a time (finish one before starting the next):
1. **Grocery list** — replaces the paper shopping list. ▶ Building now.
2. **Receipts** — upload a receipt photo; AI reads it into data. Not designed yet.
3. **Analytics** — spending insights from receipts. Not designed yet.
4. **Settings** — one row for now: "Reorder categories".

## Current phase

**Front end first, data on the phone.** While we test and change the design, all data lives in
the browser (localStorage). No Supabase calls yet. Supabase (login, households, sync, photos)
comes after the Grocery list front end is frozen.
So: shape the local data exactly like the future tables (see "Data rules") so moving it to
Supabase later is a copy, not a redesign.

## Stack and how it deploys

- **Code:** plain HTML, CSS and JavaScript. No build step, no frameworks, no npm.
- **GitHub repo:** `Toullis/grocery-tracker` (public — so never commit secrets).
- **Hosting:** Netlify project `toullis-grocery-tracker` → https://toullis-grocery-tracker.netlify.app
  Netlify publishes `main` automatically. Other branches get a Deploy Preview.
- **Backend (later):** Supabase project `grocery-tracker` (Frankfurt, free plan)
  - Project URL: https://vkkvnduazcxcnuxytqya.supabase.co
  - Publishable key (`sb_publishable_…`): safe in the app; kept in `config.js`.
  - Storage: private bucket `receipts` exists; `item-photos` will be added later.
- **Workflow:** Panos asks Claude Code → Claude Code edits and commits locally on the `dev` branch →
  Panos tests on `localhost:8000` → Panos pushes `dev` with GitHub Desktop → Netlify branch deploy
  at https://dev--toullis-grocery-tracker.netlify.app (free) → when a step is finished, Panos merges
  `dev` into `main` (production deploy).
- **Netlify free plan:** 300 credits a month for both of Panos's projects; each production deploy
  costs 15 credits, branch deploys and Deploy Previews are free. So: never commit to `main`
  directly, and production deploys only when a step is finished.

## Files

- `index.html` — the app (HTML, CSS, JS in one file unless it grows too big).
- `config.js` — Supabase URL and publishable key only (not used yet).
- `sw.js` — service worker (offline cache). Has a `CACHE` version string. See "App updates".
- `manifest.json` — PWA install settings.
- `icons/` — app icons.
- `supabase/` — SQL and Edge Function code, kept for the record (run in the Supabase dashboard).

## Grocery list — how it works

One reusable master list of everything the household buys (not a new list each week).

**Screen (one screen, no modes):**
- **Search box** in the header, so it stays visible on scroll. It has a clear (×) button.
  While there is text in it, one flat results list replaces the Basket and Items list:
  - Matches anywhere in the name, ignoring case, accents and extra spaces ("γαλα" finds "Γάλα").
    Names that start with the text come first, then the rest; both A–Z.
  - Each result: name, note, small category label, count, big **+**. Ticked items are greyed with a
    strike-through. Tapping the name opens the edit sheet.
  - **Quick +**: count 0 → 1 (into the Basket), otherwise +1 (max 99; a ticked item stays ticked).
    Then the box is cleared, the keyboard stays open, and a toast shows for 5 seconds:
    "Added: Toilet paper (1)" with **Undo** (puts the previous count back).
  - Last row: **Add "xyz"**, unless that name already exists (compared with `normaliseName`).
    It opens a bottom sheet with the categories and their hints; picking one creates the item with
    count 1 and a capital first letter, then shows the same toast. Undo here deletes the new item.
  - After an add, or when the category sheet opens, taps are ignored for 0.7 seconds, so a double
    tap can't change whatever appears under the finger.
- **Basket** — items with count > 0, grouped by category (in the household's category order).
  Ticked items stay in their category, greyed with a strike-through, at the end of that category.
- **Items list** — items with count 0, grouped by category. No item count in its header.
  Its header has one button: "Collapse all" if any of its categories is open, otherwise "Expand all".
- Every category header (Basket and Items list) collapses/expands on tap.
  Basket categories start open; Items list categories start closed.
  Open/closed state is remembered in a separate key `groceryTracker:ui` (not in the data).
- Sorting inside each category: alphabetical (`localeCompare`, works for Greek and English);
  in the Basket, unticked A–Z first, then ticked A–Z.
- Each item: name, −/+ buttons with the count also typeable (whole numbers only, 0–99),
  tick box, optional note, photo (later, with Supabase).
- **Notes** — free text per item (e.g. "1.5 kg", "the blue one"), edited in the edit sheet under
  the name. Max 120 characters (a counter shows from 100), line breaks allowed, × empties it, and
  it's saved with the sheet's Save button.
  - Shown under the item's name in the Basket, Items list and search results: small grey text, one
    line, cut with "…". On ticked items only the name is struck through, not the note.
  - Only editing changes a note: ticking, count changes and Finish shopping leave it alone.
  - Search matches names only, not notes.
- Names and notes are always shown as plain text (`textContent`, never `innerHTML`).

**Rules:**
- Count > 0 = in the Basket. Count 0 = not needed.
- Ticking an item that's not in the Basket sets its count to 1 and ticks it.
- Unticking keeps the count.
- **Finish shopping** — full-width button directly below the last Basket category, above the
  Items list. Shown only when the Basket has items. Not floating or sticky, so it covers nothing.
  It opens a bottom sheet with:
  - **Clear bought (N)** — the N ticked Basket items: count → 0, untick. Unticked items stay as
    they are. Greyed out when N = 0.
  - **Clear all (M)** — all M Basket items: count → 0, untick.
  - **Cancel**.
  Both clears include items in collapsed categories, set `updated_at` on the changed items, and show
  the toast "Cleared N items" for 5 seconds with **Undo** (restores each item's count and tick).
  Notes and the open/closed state of categories are not touched.
  The same 0.7-second double-tap guard as in search applies when the sheet opens and after a clear.
- Items can be renamed, moved to another category, or deleted (with "Are you sure?").
- No duplicate names in a household: case-, accent- and space-insensitive (via `normaliseName`).
  Refused adds and renames show: Already in your list: "<existing name>".
- Users can't add categories, but can reorder them.
- **Reorder categories** — opened from Settings; "Done" returns to Settings.
  A full-screen page (`#reorder`, so the phone's back button works) with all 16 categories: name,
  hint, ↑ and ↓. ↑ is disabled on the first row, ↓ on the last.
  - Each tap moves the row and saves `category_order` straight away. The page scrolls along and the
    row is highlighted, so tapping the same spot again keeps moving the same category.
  - The bar at the bottom stays visible: "Reset to default order" (asks first) and "Done".
  - The order is used in the Basket, the Items list and both category pickers (Add "xyz" and the
    edit sheet). Always list categories with `orderedCategories()`. Search results stay A–Z.
- New households start with the starter set of items (all at count 0).

## Categories (fixed; use these ids — they will be database ids later)

| id | Name | Hint shown in the picker |
|---|---|---|
| fruit_veg | Fruit & vegetables | Fresh fruit, vegetables, salads, herbs |
| bakery | Bakery | Bread, pitta, tortillas, croissants |
| dairy_coldcuts | Dairy & cold cuts | Milk, yoghurt, eggs, all cheese, butter, ham, salami |
| meat_fish | Meat & fish | Fresh chicken, meat, mince, fish |
| frozen | Frozen | Frozen food, pizza, ice cream |
| pantry | Pantry | Pasta, rice, flour, tins, oils, sauces, spices, stock |
| breakfast | Breakfast & spreads | Cereal, muesli, honey, jam, peanut butter, chocolate spread |
| snacks | Snacks & sweets | Crisps, chocolate, biscuits, nuts, all bars, gum |
| coffee_tea | Coffee & tea | Coffee, tea, hot chocolate |
| drinks | Drinks | Water, soft drinks, juice, iced tea |
| alcohol | Alcohol | Wine, beer, spirits |
| household | Cleaning & household | Cleaners, laundry, toilet paper, kitchen roll, bags, foil, homeware |
| personal_care | Personal care | Shampoo, soap, toothpaste, deodorant, razors, sanitary items |
| baby | Baby | Nappies, baby wipes, baby food |
| pets | Pets | Pet food, litter |
| other | Other | Anything else |

## Data rules (most important)

- Local storage key: `groceryTracker:v1`. One object:
  `{ household_id, category_order: [ids], items: [...] }`.
- Each item: `{ id (uuid), household_id, category_id, name, qty, is_done, note, updated_at, deleted_at }`.
  `note` is trimmed text, or null when empty (items made before v7 may still have `''`).
  These names match the future Supabase columns — don't rename them.
- `category_order` always holds every category id exactly once. On load, `readData` removes repeats
  and appends missing ids in default order.
- Deleting sets `deleted_at` (hidden from the UI); don't remove the object. This lets deletes sync later.
- Set `updated_at` on every change to an item.
- Never change the storage key or the item shape without asking first. Add new fields instead.
- Later in Supabase: every table has RLS; users only see rows of households they belong to.
  Money will be `numeric(10,2)`.

## App updates

- **The page** (`index.html`): from the internet first, so a new release shows on the next opening.
  The saved copy is used when offline, on a server error, or after 3 seconds without an answer
  (weak signal in the supermarket).
- **Other files** (`config.js`, icons, manifest): saved copy first, from the versioned `CACHE`.
- A new service worker takes over straight away and deletes the old caches. The page then reloads
  once and shows the toast "Updated to vNN". It waits while a sheet is open or a field is in use.
- It can't loop: a page that was loaded by such a reload never reloads itself again
  (`groceryTracker:updated` in sessionStorage). The first visit doesn't reload either.
- This only works if `APP_VERSION` and `CACHE` are bumped together on every release.

## Secrets (never break these)

- **Never** put the Supabase secret key (`sb_secret_…`) or any AI API key in the app code,
  in `config.js`, or anywhere in the repo. AI keys will live only as Supabase Edge Function secrets.

## Rules for every change

1. Small, focused changes. Don't rewrite working code.
2. On every release, bump `APP_VERSION` in `index.html` and `CACHE` in `sw.js` together
   (v9 → `'v9'` and `'grocery-v9'`). The side menu shows the version at the bottom.
3. Same look everywhere: colours from `:root` CSS variables, mobile first, large tap targets.
4. Comments: short, plain English, explain *why*.
5. Commit message: `vNN: short description`. No co-author lines.
6. **Don't push.** Panos pushes himself.
7. No zip files. Git is the archive.
8. Test before handing over: app opens, works offline, data survives a reload, no console errors.

## What to hand back after a change

- The version number (vNN) and a one-line summary.
- Whether the change touches stored data. If yes, say how existing data is kept.
- Anything Panos should test by hand.

## Known limits

- Supabase free projects pause after 1 week with no activity. Restore in the dashboard.
- Netlify publishes everything in the repo, so this file is publicly readable. It holds no secrets.
