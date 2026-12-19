# Grocery Tracker — project notes for Claude Code

Read this file before every change.

## What the app is

A mobile-first web app (PWA) for groceries. Built by Panos, who is not a full-time developer:
keep things simple and explain changes in plain English.

Side menu sections, built one at a time (finish one before starting the next):
1. **Grocery list** — replaces the paper shopping list. ▶ Building now.
2. **Receipts** — upload a receipt photo; AI reads it into data. Not designed yet.
3. **Analytics** — spending insights from receipts. Not designed yet.
4. **Settings** — "Reorder categories" and the version. Account and sharing comes with Supabase.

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
- `fonts/` — Plus Jakarta Sans (latin, woff2) and its licence.
- `design/` — the agreed design: `DESIGN.md` and `mockups/`. Reference only, not part of the app.
- `supabase/` — SQL and Edge Function code, kept for the record (run in the Supabase dashboard).

## Design

- `design/DESIGN.md` is the agreed look (colours, sizes, icons); `design/mockups/` are the approved screens.
  They are reference only: the app doesn't load them. Copy the look, not the mockup markup.
  Where this file says something else, this file wins (e.g. since v11: the List title, the × in the note,
  no "N items" in the Basket).
- Not built yet: `M-Edit` (the photo in the item sheet), `M-Photo`, `M-Login`, `M-Household`.
- Light theme only. Colours come from the `:root` variables. Text on saffron is always dark.
- Font: Plus Jakarta Sans from `fonts/`, one file for all weights. Greek letters use the phone's own font.
- Icons: one `<symbol id="i-…">` each at the top of the page body; category icons are `i-` + the category id.
  In code: `icon('name')`.
- "Coming soon" things look disabled and do nothing when tapped.
- Respect `prefers-reduced-motion`: no animations and no smooth scrolling.

## Grocery list — how it works

One reusable master list of everything the household buys (not a new list each week).
- Count > 0 = in the Basket. Count 0 = not needed. Counts are whole numbers, 0–99.

**Two tabs** in a bottom bar: **List** (everything) and **Basket** (what to buy now).
- The bar shows only on these two. The Basket badge is the number of items with count > 0
  (not the sum of the counts), hidden at 0.
- The last tab is remembered, and each tab comes back at the place where you left it. Tapping the open
  tab goes to its top.
- "Grocery list" in the menu and "Back to my list" always open the List tab.
- The header stays visible on scroll (List: search and chips; Basket: progress bar).

**List tab** (title "Grocery list"):
- All items, any count. One white card per category, all 16, in the household's order; A–Z inside.
  A category without items says "No items here yet".
- Count 0 → light **+**. Count > 0 → saffron **− n +**; the n can also be typed. No tick boxes here.
- Rows never move when a count changes.
- **Chips**: one per category, in the same order. A tap opens that category (never closes it) and scrolls
  to it. The active chip follows the scroll position; a tapped chip stays active until the user scrolls.
- "Collapse all" if any category is open, otherwise "Expand all".

**Basket tab**:
- Only items with count > 0, by category. Unticked A–Z first, then ticked A–Z (half faded, name struck through).
- Title "Basket" and a progress bar "ticked of total". No item count in the title row: the badge shows it.
- Each row: tick box, name, note, count. The count is changed in the List or in the item sheet.
- A ticked row waits 0.7 seconds before it moves, so a quick second tap can't hit the wrong item.
- Unticking keeps the count. Count 0 always unticks.
- Empty: "Your basket is empty" with "Go to List".

**Categories** collapse/expand on tap in both tabs. List categories start closed, Basket categories open.

**Search** (List tab only). While there is text in the box, "N matches" and one card replace the chips
and categories:
- Matches anywhere in the name, ignoring case, accents and extra spaces ("γαλα" finds "Γάλα").
  Names that start with the text come first, then the rest; both A–Z. Notes are not searched.
- Each result: name with the matching letters in bold, category (and note, if any) under it.
- **The search stays open** after adding, counting and Undo, so several items can be added from one search.
  Only × or emptying the box closes it. It's still there after a visit to the Basket or another page
  (not after a reload).
- Light **+** (count 0): the count becomes 1 in the same row, which now shows **− 1 +**. Nothing else moves.
  Toast "Added: Toilet paper (1)" with Undo.
- Saffron **− n +** changes the count in place, without a toast.
- Last row: **Add "xyz" as a new item**, unless that name exists (compared with `normaliseName`).
  It opens the category picker; picking one creates the item with a capital first letter and
  **count 0**, so it's in the List, not in the Basket. Then the same search shows it as the first result.
  Toast "Added to your list: Xyz"; Undo deletes it.

**Item sheet** ("Edit item"): opens by tapping a name in the List, the Basket or the search results.
- Name, Note, Photo (coming soon, disabled), Category ("Change" opens the picker), In basket, Save, Delete item.
- Nothing is stored until Save, which stores everything at once. ×, Esc and a tap on the dim area
  close it without saving.
- **Note**: one line, max 50 characters. A × in the field (only when there's text) empties it and keeps
  the focus there; like the rest, that's stored on Save. Older notes can be longer or have line breaks:
  they stay whole, and are only replaced if the user edits the note itself. Lists show one line, cut with "…".
- **Names** must be unique in the household, ignoring case, accents and spaces. A duplicate shows a red
  border and 'Already in your list: "Feta"', and Save is off. An unchanged name is always allowed.
- **Delete item** asks first, then sets `deleted_at`. Cancel returns to the sheet with the typed text.
- Photo marker: a small icon after the name when `item.photo_path` is set. Nothing sets it yet
  (it comes with the photo step).

**Finish shopping**: button below the last Basket card (not floating). Its sheet says how many are ticked and has:
- **Clear bought (N)**: the N ticked items → count 0, untick. Unticked items stay. Disabled when N = 0.
- **Clear all (M)**: all M Basket items → count 0, untick.
- **Cancel**.
Both include items in collapsed categories, set `updated_at` on the changed items, and show
"Cleared N items" with Undo (restores each count and tick). Notes are not touched.

**Parts shared by all screens** (always reuse these):
- `showToast(text, undo)`: every message. 5 seconds. With an undo function it shows "Undo", without one a check icon.
- `ask({ title, text, action, danger, yes, no })`: every "are you sure?". Never use `confirm()` or `alert()`.
- `openPicker({ title, help, pick, closed })`: the category picker (icon, name, hint).
- `orderedCategories()`: whenever categories are listed.
- `ignoreDoubleTap()`: ignores taps for 0.7 seconds. Call it whenever a tap swaps what's on the screen.
- Names and notes are always shown as plain text (`textContent`, never `innerHTML`).

**Remembered on this phone only**, in `groceryTracker:ui` (separate from the data):
`{ tab: 'list' | 'basket', open: { 'list:bakery': true, 'basket:frozen': false, … } }`.
Until v9 the List keys started with `items:`; they are converted when the app opens.

New households start with the starter set of items (all at count 0).

## Other screens

- **Side menu**: Grocery list, Receipts, Analytics, Settings, and the version at the bottom. The line under
  the name says "Saved on this phone" (later: the sync status).
- **Receipts, Analytics**: a "Coming soon" page each.
- **Settings**: Reorder categories; Account and sharing (coming soon, disabled); Version.
- **Reorder categories** (`#reorder`, so the phone's back button works): the 16 categories with ↑ and ↓.
  Users can't add categories.
  - Each tap moves the row and saves `category_order` straight away. The page scrolls along and the
    row is highlighted, so tapping the same spot again keeps moving the same category.
  - "Reset to default order" asks first. "Done" and the back arrow return to Settings.
  - The order is used in the List, the chips, the Basket and the picker. Search results stay A–Z.

## Categories (fixed; use these ids — they will be database ids later)

| id | Name | Hint shown in the picker |
|---|---|---|
| fruit_veg | Fruit & vegetables | Fresh fruit, vegetables, salads, herbs |
| bakery | Bakery | Bread, pitta, tortillas, croissants |
| dairy_coldcuts | Dairy & cold cuts | Milk, yoghurt, eggs, all cheese, butter, ham, salami |
| meat_fish | Meat & fish | Fresh chicken, meat, mince, fish |
| frozen | Frozen | Frozen food, pizza, ice cream |
| pantry | Pantry | Pasta, rice, flour, tins, oils, sauces, spices, stock |
| breakfast | Breakfast & spreads | Cereal, muesli, honey, jam, peanut butter |
| snacks | Snacks & sweets | Crisps, chocolate, biscuits, nuts, all bars, gum |
| coffee_tea | Coffee & tea | Coffee, tea, hot chocolate |
| drinks | Drinks | Water, soft drinks, juice, iced tea |
| alcohol | Alcohol | Wine, beer, spirits |
| household | Cleaning & household | Cleaners, laundry, toilet paper, bags, foil |
| personal_care | Personal care | Shampoo, soap, toothpaste, deodorant |
| baby | Baby | Nappies, baby wipes, baby food |
| pets | Pets | Pet food, litter |
| other | Other | Anything else |

## Data rules (most important)

- Local storage key: `groceryTracker:v1`. One object:
  `{ household_id, category_order: [ids], items: [...] }`.
- Each item: `{ id (uuid), household_id, category_id, name, qty, is_done, note, updated_at, deleted_at }`.
  `note` is trimmed text, or null when empty (items made before v7 may still have `''`).
  The photo step will add `photo_path`.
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
  The saved copy is used when offline, on a server error, or when the whole page hasn't arrived after
  3 seconds (weak signal in the supermarket).
- **Other files** (`config.js`, font, icons, manifest): saved copy first, from the versioned `CACHE`.
- A new service worker takes over straight away and deletes the old caches. The page then reloads
  once and shows the toast "Updated to vNN". It waits while a sheet, dialog or search is open or a field is in use.
- It can't loop: a page that was loaded by such a reload never reloads itself again
  (`groceryTracker:updated` in sessionStorage). The first visit doesn't reload either.
- This only works if `APP_VERSION` and `CACHE` are bumped together on every release.

## Secrets (never break these)

- **Never** put the Supabase secret key (`sb_secret_…`) or any AI API key in the app code,
  in `config.js`, or anywhere in the repo. AI keys will live only as Supabase Edge Function secrets.

## Rules for every change

1. Small, focused changes. Don't rewrite working code.
2. On every release, bump `APP_VERSION` in `index.html` and `CACHE` in `sw.js` together
   (v11 → `'v11'` and `'grocery-v11'`). The side menu shows the version at the bottom.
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
- Testing on `localhost:8000` with Python: use `python -m http.server 8000 --protocol HTTP/1.1`. Without
  the last part, Python on Windows sometimes stops halfway through a page over 64 KB, like ours.
- Netlify publishes everything in the repo, so this file is publicly readable. It holds no secrets.
