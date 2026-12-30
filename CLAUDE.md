# Grocery Tracker — project notes for Claude Code

Read this file before every change.

## What the app is

A mobile-first web app (PWA) for groceries. Built by Panos, who is not a full-time developer:
keep things simple and explain changes in plain English.

Side menu sections, built one at a time (finish one before starting the next):
1. **Grocery list** — replaces the paper shopping list. ▶ Building now.
2. **Receipts** — upload a receipt photo; AI reads it into data. Designed, not built: `design/RECEIPTS.md`.
3. **Analytics** — spending insights from receipts. The first screens are designed, not built: `design/ANALYTICS.md`.
4. **Settings** — "Reorder categories", "Account and sharing" (sign-in, account, household) and the version.

## Current phase

**Step 6: sign-in and sync (since v12). Step 7: item photos (since v13). Account profile (since v15).
Step 8: households (since v17). Send feedback (since v18). Delete account (since v19). Google sign-in (since v20).
Email code and Forgot password (since v21). Privacy policy (since v22). New icon and start animation (since v23).** Signing in is optional. Signed out, all data lives in the browser
(localStorage) and the app makes no Supabase calls at all. Signed in, the same local data is also kept in
Supabase and on the household's other phones. The screens always read from the local data, never from the network.

## Stack and how it deploys

- **Code:** plain HTML, CSS and JavaScript. No build step, no frameworks, no npm.
- **GitHub repo:** `Toullis/grocery-tracker` (public — so never commit secrets).
- **Hosting:** Cloudflare serves the files as they are (`wrangler.jsonc`; `.assetsignore` lists what stays off the website).
  It publishes by itself: `main` → https://mygrocerytracker.app, `dev` → https://dev-mygrocerytracker.panagiotis-neofy.workers.dev
  - Netlify (project `toullis-grocery-tracker`) is only a backup: https://toullis-grocery-tracker.netlify.app
- **App email:** admin@mygrocerytracker.app. Cloudflare forwards what it receives; Resend sends.
- **Backend:** Supabase project `grocery-tracker` (Frankfurt, free plan)
  - Project URL: https://vkkvnduazcxcnuxytqya.supabase.co
  - Publishable key (`sb_publishable_…`): safe in the app; kept in `config.js`.
  - "Confirm email" is a switch in Supabase; the app works with it on and off. See "Email code and Forgot password".
  - Google sign-in is set up in Google Cloud (the app's name and keys at Google) and in Supabase (Google switched on, and the app's
    addresses allowed as redirect URLs). Panos does that; Claude Code doesn't change it. See "Google sign-in".
  - Storage: private buckets `item-photos` (see "Item photos"), `feedback-photos` (see "Send feedback") and `receipts` (not used yet; see `design/RECEIPTS.md`).
  - Edge Functions: `feedback-email`, called by a Database Webhook (see "Send feedback"), and `delete-account`, called by the app
    (see "Delete account"). `read-receipt` is written but not in Supabase yet.
- **Workflow:** Panos asks Claude Code → Claude Code edits and commits locally on the `dev` branch →
  Panos tests on `localhost:8000` → Panos pushes `dev` with GitHub Desktop → Cloudflare updates the `dev` address → when a
  step is finished, Panos merges `dev` into `main` (the real app). Never commit to `main` directly.
  - v22.1 to v23.3 were made from the Claude chat while Panos was travelling (December 2026): see `CHANGES-FROM-CHAT.md`.

## Files

- `index.html` — the app (HTML, CSS, JS in one file unless it grows too big).
- `config.js` — Supabase URL and publishable key only.
- `vendor/supabase.js` — the Supabase JS library 2.121.0, UMD build, unmodified (with its licence). No CDN, so the app
  opens offline. To update it: replace the file, change the number here, and release a new version.
- `sw.js` — service worker (offline cache). Has a `CACHE` version string. See "App updates".
- `manifest.json` — PWA install settings.
- `icons/` — app icons, made from `design/icon.svg` (since v23). `maskable-…` (since v23.1) are for Android's home screen: the same drawing at 72%,
  because phones can show only the middle two thirds. Also `google-g.svg`: Google's own file, unchanged. Its G sits in a grey circle; the page shows only the G.
  `email-logo.png` is used only by the emails, so it isn't in `sw.js`.
- `privacy/`, `delete-account/`, `about/` (one `index.html` each) and their look, `pages.css` — web pages next to the app (since v22),
  also on the website. **The policy's text is only in `privacy/index.html`**; the app shows it from there. It is approved legal text:
  only change it when Panos asks. A change needs a new date in it and a new app version, or phones keep the old text.
  Everything in `pages.css` starts with `.web` or `.text`, so it can't change the app, which loads it too.
- `fonts/` — Plus Jakarta Sans (latin, woff2) and its licence.
- `ai-test/` — a temporary test page, only on `dev`. Delete it before `dev` goes to `main` (see `CHANGES-FROM-CHAT.md`).
- `design/` — the agreed design: `DESIGN.md`, `RECEIPTS.md` (Receipts: the app part isn't built yet), `PRIVACY-RECEIPTS.md` with `privacy-with-receipts.html` (its privacy text, not live), `ANALYTICS.md` with `analytics-calc.js` (Analytics: first screens agreed, not built yet) and `mockups/`. Reference only, not part of the app.
- `supabase/` — SQL and Edge Function code, kept for the record (run in the Supabase dashboard).
  Not run or deployed yet: `009_receipts.sql`, `read-receipt`, and the newest `delete-account` (they belong to Receipts).
  Panos runs the SQL and deploys the functions; Claude Code doesn't.
  `supabase/emails/`: the texts of the emails with a code. Panos pastes them into the Supabase dashboard by hand.
- The sync code stays in `index.html` on purpose: the page always comes fresh from the internet and other files from the
  saved copy, so a separate file could be an older version than the page.

## Design

- `design/DESIGN.md` is the agreed look (colours, sizes, icons); `design/mockups/` are the approved screens.
  They are reference only: the app doesn't load them. Copy the look, not the mockup markup.
  Where this file says something else, this file wins (e.g. since v11: the List title, the × in the note,
  no "N items" in the Basket).
- Light theme only. Colours come from the `:root` variables. Text on saffron is always dark.
- Font: Plus Jakarta Sans from `fonts/`, one file for all weights. Greek letters use the phone's own font.
- Icons: one `<symbol id="i-…">` each at the top of the page body; category icons are `i-` + the category id.
  In code: `icon('name')`.
- **Logo** (since v23): `<span class="tile logo"><svg aria-hidden="true"><use href="#logo"/></svg></span>`, in the side menu, Sign in, Create account
  and Your name. It's drawn from the pieces `logo-milk`, `logo-bread`, `logo-apple` and `logo-basket`, which the start animation also uses.
  `i-basket` is only the icon of the Basket. A change to the logo also needs new files in `icons/`.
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
- Name, Note, Photo (see "Item photos"), Category ("Change" opens the picker), In basket, Save, Delete item.
- Nothing is stored until Save, which stores everything at once (except the photo, which saves straight away). ×, Esc and a tap on the dim area
  close it without saving.
- Save is faded until the name, note, category or count really differs from before, and again after changing it back (since v22.1,
  `editedParts`). Spaces at the ends don't count.
- **Note**: one line, max 50 characters. A × in the field (only when there's text) empties it and keeps
  the focus there; like the rest, that's stored on Save. Older notes can be longer or have line breaks:
  they stay whole, and are only replaced if the user edits the note itself. Lists show one line, cut with "…".
- **Names** must be unique in the household, ignoring case, accents and spaces. A duplicate shows a red
  border and 'Already in your list: "Feta"', and Save is off. An unchanged name is always allowed.
- **Delete item** asks first, then sets `deleted_at`. Cancel returns to the sheet with the typed text.
- Photo marker: a small icon after the name when `item.photo_path` is set.

**Finish shopping**: button below the last Basket card (not floating). Its sheet says how many are ticked and has:
- **Clear bought (N)**: the N ticked items → count 0, untick. Unticked items stay. Disabled when N = 0.
- **Clear all (M)**: all M Basket items → count 0, untick.
- **Cancel**.
Both include items in collapsed categories, set `updated_at` on the changed items, and show
"Cleared N items" with Undo (restores each count and tick). Notes are not touched.

**Parts shared by all screens** (always reuse these):
- **× in a text box** (since v22): `<div class="clear-box">` with the input and then the × button; one loop adds what the × does (empty
  the box, send it an `input` event, keep the focus). The CSS decides when it shows: as soon as there is text, and in First and Last
  name only while the person is in that box. That needs a placeholder, so boxes without one have `placeholder=" "`.
  No × in passwords, Send feedback, "Type DELETE" and the quantity. Search, the Note and the 6-digit code have their own.
- `showToast(text, undo, check)`: every message. 5 seconds. With an undo function it shows "Undo", without one a check icon;
  `check = false` leaves that out (when something didn't work). Over an open sheet or viewer it is drawn on top.
  Without Undo the check icon and the text are centred together (class `centred`); with Undo: text left, Undo right.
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

- **Side menu**: Grocery list, Receipts, Analytics, Settings, Send feedback, and the version at the bottom. The sync status
  is under the app's name. Between two lines: signed in, the person's first name (→ Profile; hidden until a first name is
  known); signed out, "Sign in".
- **Start animation** (`#intro`, since v23): the food jumps out of the basket and falls back in, 1.3 seconds. It only covers the app, which starts up
  behind it. It starts with a small, full basket (since v23.2), because Android first shows its own screen with that picture in an installed app. A tap skips it, and it's removed after 4 seconds whatever happens.
  - Only when the app really starts: `groceryTracker:started` in sessionStorage is empty then. So not after a refresh or an update, and not
    when Google's answer opens the app. Phones with "reduce motion" don't show it.
  - Its colours in the phone's bars: dark while it plays (`theme-color`), and in `manifest.json` for the moment before the page is there.
- **Receipts, Analytics**: a "Coming soon" page each.
- **Settings**: Reorder categories; Account and sharing (signed out: "Sign in to back up and sync your list" → Sign in;
  signed in: the email → Account); Privacy policy; Version.
- **Where "back" goes from Sign in and Account** (`setSignInParent`, since v22): to the Grocery list if Sign in was opened from the side
  menu or from "Sign in to add photos", otherwise to Settings. It's back to Settings as soon as another page is shown. It survives
  leaving the app: see `rememberPage`.
- **"Sign in to add photos" leads back to the item** (`itemWaits`, `returnToItem`, since v22.1): "back" opens the item again with the typed
  text, and so does signing in, instead of Account. A new account gets About you first. If the account has its own list, the item with
  the same name opens, or the List if there is none, with a message that says so (since v23.2). The typed text waits in `typed` for when the app is loaded again meanwhile
  (since v22.3). Forgotten as soon as another page is shown.
- **Privacy policy** (`openPrivacy`, since v22): from Settings, and from the last line of Sign in and Create account. It opens over the page
  (`#privacy`, a dialog), so nothing typed is lost. Any `<a href="privacy/">` opens it. Works offline after the first visit.
- **Sign in** (`#signin`) and **Create account** (`#signup`): "Continue with Google" (see "Google sign-in"), or email and password. Errors show under the password field;
  the texts are in `ACCOUNT_ERRORS`. Passwords need 8 characters (checked before anything is sent).
  - The last line, on both: "By creating an account you agree to the Privacy policy" (Google can create an account on Sign in too).
  - Create account also asks first name, last name and the password again; these three and the email show their error under
    their own field (the email since v21).
    Everything is checked at once (`showProblems`). Afterwards "About you" opens; after Sign in, Account.
  - The eye in a password field shows or hides that field. Emptying the form or leaving the page hides it again.
- **Email code, Forgot password, New password** (`#code`, `#forgot`, `#newpassword`): see "Email code and Forgot password".
- **Your name, About you, Profile** (`#yourname`, `#aboutyou`, `#profile`): see "Account profile".
- **Account** (`#account`): full name, email (alone and in bold until the name is known), sync status, household (name and number of members), Sign out,
  Delete account (see "Delete account"). Messages on this page sit higher (class `on-account`), clear of the two buttons.
  The number of members uses `tabular-nums`: the font's normal "1" is narrow, so "1 member" looked like it had no space.
- **Household** (`#household`): see "Household".
- **Send feedback** (`#feedback`): see "Send feedback".
- Signed out, `#account` and `#household` open Sign in; signed in, all of `SIGNED_OUT_PAGES` open Account.
  The three profile pages also need a sign-in. While an invite link is waiting, Sign in shows a yellow note.
- **Sync status** (`showSyncStatus`, side menu and Account): "Saved on this phone" · "Syncing…" · "Synced just now" /
  "Synced N min ago" · "Offline · will sync when back online".
- **Reorder categories** (`#reorder`, so the phone's back button works): the 16 categories with ↑ and ↓.
  Users can't add categories.
  - Each tap moves the row and saves `category_order` straight away. The page scrolls along and the
    row is highlighted, so tapping the same spot again keeps moving the same category.
  - "Reset to default order" asks first. "Done" and the back arrow return to Settings.
  - The order is used in the List, the chips, the Basket and the picker. Search results stay A–Z.

## Sign-in and sync

**The rule: the newest `updated_at` wins**, on the phone and in the database. Nothing else decides who is right.
So every change must set `updated_at` (`dateAfter()` makes it later than the old one, even if the phone's clock is slow)
and go through `changeItems`, `addNewItem` or `saveOrder`, which also call `markChanged()`.

**In Supabase** (`supabase/001_grocery_list.sql`; all tables have RLS, so you only see households you belong to):
- Tables: `households` (name, `category_order`, `category_order_updated_at`), `household_members`, `items`
  (same columns as the local items, plus `server_updated_at`, set by the database at every write).
- Functions: `create_household(p_id, p_name, p_category_order)`, `sync_items(p_items)` (adds or updates; an older
  `updated_at` is ignored), `set_category_order(p_household, p_order, p_updated_at)`.
- Limits there: name 100 characters, note 120, count 0–99.

**On the phone**
- `groceryTracker:sync` (only while signed in): `{ householdId, changed: [item ids], categoryOrderChanged, lastPulledAt,
  lastSyncedAt, email, householdName, members, signedOut }`, and since v17 `userId, membersInfo, inviteCode, newHome, photoCopies`
  (see "Household").
- `groceryTracker:auth`: the sign-in, written and renewed by the Supabase library.

**Sending** (`sendChanges`): the items in `changed`, 200 at a time, 1 second after the last change, on opening, when the
app comes back to the screen or leaves it, and when the connection returns. An id leaves the list only after the server
accepted it, and stays if the item changed again meanwhile. After a failure: again after 5 s, 30 s, then every 2 min.

**Fetching** (`fetchChanges`): items with `server_updated_at` after `lastPulledAt`, in pages of 1000, and the household row.
It starts 10 seconds earlier than `lastPulledAt`, because two phones can save at the same moment; seeing an item twice is harmless.

**Live updates** (`listen`): Supabase Realtime on `items`, `households` and `household_members`; on every (re)connect it also fetches.
Changes from others never show a message, and never move the scroll place, close a sheet or search, or overwrite
what is being typed. Saving the item sheet only stores the fields that were edited there.

**First sign-in** (`joinHousehold`; email and Google both come here, through `signInWith`):
- No household yet → `create_household` with the local `household_id`, send all items, toast "Your list is backed up".
- The household is already the phone's → merge (newest wins), so unsent changes are kept.
- The phone is **untouched** (`isUntouched`: exactly the starter items, all counts 0, no notes, ticks or deleted items,
  default category order) → take the account's list without asking.
- Otherwise "Which list do you want to keep?"; the longer list is the saffron one. Keeping the phone's list marks the
  account's items as deleted; Cancel signs out again and leaves the phone's list as it was.
- Never merge two different lists: the same item would appear twice.

**Sign out** (`signOut`): first one last sync; without a connection it stops with "Connect to the internet to sign out safely".
Then the local list, photos and profile are removed, a new starter list is made, and the List tab opens (since v22.3). It signs out this phone only.
If Supabase ends the sign-in by itself (e.g. the password changed), the list and the unsent changes stay on the phone.

**Known and accepted:** if two phones add the same name while offline, both items appear; delete one.

**Testing without the real Supabase:** use a fake server with made-up data. Claude Code never creates accounts in Supabase.

## Google sign-in

"Continue with Google" on Sign in and Create account, above the email form. Needs the internet. After the first step it's the same
sign-in as with email: same `joinHousehold`, same questions, same sign-out.

1. **Tap** → Google's page takes the place of the app (`signInWithOAuth`, always asks which account).
2. **Back**: the app opens with `?code=…` or `?error=…` in its address. `takeGoogleReturn` (in `start`) removes that straight away and
   jumps back in the history to the page where it started, with "Signing in…" on the button (since v22.1). So Google's pages are ahead, and
   the phone's back button never opens them. Then `finishGoogle` exchanges the code for a sign-in.
   - Adding our own pages on top of Google's isn't enough: Chrome skips pages that were added without a tap.
   - To know how far to jump: just before leaving, `leaveForGoogle` adds one page, which Google's then replaces, and saves how long the
     history is (`length`) and in which window (`window`; the id is in sessionStorage `groceryTracker:window`).
   - The answer waits in localStorage `groceryTracker:googleAnswer` (max 1 minute). **Not in sessionStorage**: when Chrome kept the page in
     memory, it sometimes doesn't see what the other page saved there. `lookForAnswer` looks for 2 seconds.
   - Another window, or a history of 50 pages: no jump. Then the pages under it are put there again (`useGoogleAnswer`), as before v22.1.
   - It runs after the start-up step that removes an unfinished sign-in (`SIGN_IN_KEY`), or that would remove the new one.
   - Already signed in → the code or error is ignored.
- `flowType: 'pkce'` in `connect()`: a code only works on the phone that asked for it, because the library keeps a secret in localStorage
  (`groceryTracker:auth-…code-verifier`). `detectSessionInUrl` stays off: the app reads the address itself.
- `groceryTracker:google` in localStorage: `{ page: 'signin' | 'signup', feedback, item, back, at, length, window }`, where it started, whether Send
  feedback or an item waits, where "back" goes from Sign in, when, and the two for the jump. Removed as soon as Google's answer arrives (also Cancel or an error), and ignored after 10 minutes.
  Not in sessionStorage (v20): Chrome can open the answer in another window than the one that asked, which can't see that, so Google
  sign-in from Send feedback ended on Account.
- **Which page opens**: an account without a household is new → About you. Any other → Account. After "Which list do you want to
  keep?" → the List. Send feedback and invite links go first, as with email. It doesn't matter which of the two buttons was used.
- **Errors**, under the Google button: "Couldn’t sign in with Google. Try again.", or `NO_CONNECTION` when Supabase can't be reached.
  Cancel on Google's page (`access_denied`): no message.
- **Names** (`supabase/007_google_names.sql`): the trigger that makes the profile takes them from Google. No last name → it stays empty, and
  Your name opens with the first name filled in.
- The same email with a password and with Google is one account; Supabase links them.
- The button follows Google's rules (white, their font and logo). Don't restyle it to our own look.
- `sw.js` ignores what comes after `?` when it looks for the saved page, so the app also opens offline with a code in the address.

## Email code and Forgot password

A 6-digit code by email: after Create account, at Sign in when the email isn't confirmed yet, and to set a new password.

**How Supabase behaves** (checked in its source code)
- `signUp`: a session comes back → "Confirm email" is off: sign in straight away. No session and `user.identities` empty → the email
  already has an account. No session otherwise → a code was sent.
- `signInWithPassword` before confirming, with the right password: `email_not_confirmed`.
- `verifyOtp({ email, token, type: 'signup' | 'recovery' })` gives a session. A wrong and an old code both give `otp_expired`. A code
  works once, for 1 hour.
- New code: `auth.resend({ type: 'signup', email })`, or `resetPasswordForEmail(email)` again. The old one stops working. An unknown
  email gives no error on a reset, so the app can't say so either.
- One email per account per 60 seconds. Sooner: `over_email_send_rate_limit` with "…after 37 seconds": the last code still works, so
  the code page opens as usual with the countdown at 37 (`readCodeSent`). Without a number it's the hourly limit: "Too many tries…".
- Create account again before confirming silently keeps the first password and names.
- `updateUser({ password })`: `same_password` or `weak_password`. It signs out the account's other devices, which then show today's
  "You were signed out…".

**Code page** (`#code`, one page for all three; texts in `CODE_TEXTS`)
- `emailCode` says what it's about, in memory, with the typed password and names. In localStorage `groceryTracker:code` only
  `{ type, from, email, sentAt, back, item }` (`back`: see "Where back goes"; missing = Settings): **never a password or a person's name**. People leave the app to read the email and the phone may close it, so
  within 1 hour the app opens on this page again (`openSavedCode`); an invite link or Google's answer goes first. Removed after
  success, any sign-in, the back arrow, or 1 hour.
- Only digits count, and the 6th one checks the code by itself (`typeCode` → `checkCode`). Paste shows only while the field is empty and
  the browser can read the clipboard.
- After the right code (`confirmEmail`): save the typed password and names if they are still in memory (`keepWhatWasTyped`, see "keeps the
  first" above), then the same `joinHousehold` as always, and About you.
- A code works only once. If something after it fails, `emailCode.reply` keeps the sign-in and Continue goes on from there. If only
  Supabase's answer got lost, the second try says `otp_expired`; then the app tries the typed password before showing the error.

**New password** (`#newpassword`): the reset code gives a sign-in that is only for this page. `signedIn()` stays false, so nothing
syncs. Leaving the page throws it away. After saving, every phone is signed out (`scope: 'global'`) and Sign in opens with the email
filled in.

**History**: when the code page is done, it first steps back once (`leaveCodePage`) and the next page takes the place of the one below, so
the phone's back button never shows it again.

**When the app is loaded again on a signed-out page** (`rememberPage`, `takeRememberedPage`, since v22.3): the phone does that when they come
back from Google's page without signing in, after reading the email, or on a refresh. Memory is gone then, so every signed-out page keeps in
its own `history.state`: `opened` (`openedFromParent`), `item` (`itemWaits`), `feedback` and `back`. Anything new that leads to Sign in
must be kept there too.

On these pages and Sign in, messages sit lower (class `low`): there are no tabs.

## Account profile

Name (required) and four optional answers. Only when signed in. Looking works offline, saving needs the internet.

**In Supabase** (`supabase/003_profiles.sql`)
- Table `profiles`, one row per account; RLS: you can only read and change your own. Unanswered = null.
  - `first_name`, `last_name`: 1-20 characters.
  - `gender`: male, female, other, prefer_not
  - `age_group`: under_25, 25_34, 35_44, 45_54, 55_64, 65_plus, prefer_not
  - `marital_status`: single, married, living_together, widowed, prefer_not
  - `household_size`: 1-6 (6 is shown as "6+")
- The codes and the words we show are in `QUESTIONS`. A new code must also be allowed in the database.
- A trigger makes the row when an account is created, with the names that Create account sends along (`options.data`) or those from Google.
- `household_first_names(p_household)` → `user_id, first_name`: not used; the Household page uses `household_members_info`.
  Members only see each other's first name, never the answers.

**On the phone**: `groceryTracker:profile`, a copy with the `user_id`, so the name also shows offline. Removed on sign-out, or when
another account signs in. The profile isn't part of the sync: `loadProfile` gets it after signing in, on opening and when back online
(after a failure also when the app comes back to the screen). `saveProfile` sends only the fields on that page.
An answer that was asked for before a save is ignored, and a page where something was typed or chosen isn't filled again.

**Your name** (`#yourname`): signed in, loaded from Supabase (`profileLoaded`, not just the copy) and a name is missing
(`nameMissing`) → `showPage` sends every page there, until both names are saved. Then About you opens.
**About you** (`#aboutyou`): after Create account and after Your name. Continue saves the four answers, Skip saves nothing.
**Profile** (`#profile`): the names and the four questions; Save opens the List tab with "Profile saved".
- Save is faded until a name (trimmed) or an answer differs from what is saved, and again after changing it back (`showSaveProfile`).
- An empty name on Save: the field turns red with its text under it, the toast "Please fill required fields" shows, and the page
  scrolls to the first empty one. It isn't focused, so the keyboard stays closed.

## Household

Everyone who is signed in is in **exactly one** household, with at most 6 members. They all share one list.

**In Supabase** (`supabase/004_households.sql`): every change goes through these functions, which also check who may do what.
- `household_members_info(p_household)` → `user_id, first_name, role, joined_at`, oldest first.
- `get_invite_code(p_household)` (makes it the first time), `new_invite_code(p_household)` (the old one stops working).
- `household_preview(p_code)` → `household_id, name, member_count, is_full, already_member`; no row = wrong code.
- `join_household(p_code)`: leaves the old household first; one where the person was alone is deleted.
  Errors: 'Code not found', 'Household full', 'Owner must hand over'.
- `leave_household(p_household)`, and for the owner only: `remove_member(p_household, p_user)`,
  `transfer_ownership(p_household, p_new_owner)`, `rename_household(p_household, p_name)` (1-30 characters).

**Owner rules**: only the owner renames, removes members and chooses another owner. An owner with other members must hand over
before leaving, joining elsewhere or deleting the account ("Choose a new owner first", `askNewOwner(before)`). Everyone can invite and make a new code.

**The page** shows what was known last (`sync.membersInfo`, `sync.inviteCode`), so it works offline; `refreshHousehold` renews it on
opening and on live changes. Changing anything needs the internet. Copy and Share also work offline.
- The code is shown as "4KQ 7PX". Typed codes may have spaces and small letters (`cleanCode`).
- Share text: `Join my grocery list on Grocery Tracker app: <address>#join=4KQ7PX. Or enter the code 4KQ 7PX in Household`.
  Phones without a share menu copy the code instead.

**Invite link** (`#join=CODE`): the code waits in `groceryTracker:join` until the person is signed in and past Your name and
About you (`joinFromLink`). It is removed after Join, Cancel or an error.

**Join** (`startJoin`, `join`): check the code → ask → send what isn't sent yet → if alone: delete the old photo files (only a member
can; put back if joining fails) → `join_household` → take the new list (`switchTo`).

**Leave, or removed by the owner** (`showLeave`, `leave`): choose a copy of the list or the starter list, and get an own household.
- A copy has new item ids. Its photos come from this phone's photo store; `sync.photoCopies` lists the ones still to upload
  (`sendPhotoCopies`), so this goes on after a restart.
- Being removed shows as an empty household or refused changes. `checkMembership` then decides: a person who is in another household
  by now (joined or left on another phone) simply gets that list; if the account itself is gone, the phone is cleared (see
  "Delete account"); otherwise the window opens, which can't be closed.
- `sync.newHome` is saved before leaving. If the connection drops halfway, `checkMembership` finishes it, so nobody stays without
  a household.
- While the list is being replaced, the whole page is `inert`, so no edit gets lost.

## Item photos

One photo per item, only when signed in. Adding, replacing and removing need the internet; looking at them doesn't.

**In Supabase** (`supabase/002_item_photos.sql`)
- Private bucket `item-photos` (max 2 MB, JPEG or WebP); only members of the household can view, add and delete files.
- Path: `{household_id}/{item_id}/{6-40 characters A-Z a-z 0-9 _ -}.jpg`. Files are never overwritten: every photo gets a new name.
- `set_item_photo(p_item, p_path)` is the **only** way `photo_path` changes. It returns the path it replaced, and doesn't
  change `updated_at`. `sync_items` ignores `photo_path`.

**So on the phone** a photo change never touches `updated_at` and never goes into `sync.changed`. "The newest wins" can't
see it, so `takeItems` copies `photo_path` from **every** fetched row, also when the item isn't newer (`takePhotoPaths`).

**Photo part of the item sheet** (`showPhoto` shows exactly one): signed out → "Sign in to add photos" · no photo → "Add photo" ·
"Uploading photo…" · the photo (tap → viewer) · not on this phone yet: a spinner, or offline "Photo will load when you're back online".
**Viewer**: opens on top of the sheet, so typed text stays. Replace, and Remove (asks first).

**Camera or gallery** (`askPhotoSource(title, take)`; `take` gets the chosen file; feedback photos use it too): Add photo and Replace first open a small sheet, on top of the item sheet or the viewer:
"Take a photo" (`cameraInput`, with `capture`) · "Choose from gallery" (`photoInput`, without) · Cancel. The app asks itself, because
many phones offer only one of the two. Cancel, the dim area and Back close only this sheet. Offline it doesn't open: only the message.

**Add or replace** (`uploadPhoto`): sync the item first → shrink to 1280 px JPEG on the phone (also removes the location) →
upload → `set_item_photo` → keep a copy on this phone → delete the old file. It finishes when the sheet is closed;
sign-out and the update reload wait for it.
- If the answer of `set_item_photo` got lost, it asks the database whether the photo was linked. Only if not, the new file is
  deleted. No answer at all → the file stays (at worst one unused file).

**On this phone**: Cache Storage `photos-grocery-tracker`, key `/__photo/` + path. The name must **not** start with `grocery-`:
`sw.js` deletes every old `grocery-*` cache on each release. Sign-out deletes it.

**In the background** (`updatePhotos`: after every sync and live update, so also on opening and when back online): downloads
missing photos, 2 at a time; removes copies no item uses; and clears the photo of items deleted more than 1 minute ago.

## Send feedback

Only when signed in; signed out, the page only offers Sign in. Text (max 1000 characters) and up to 3 photos, made smaller on the
phone like item photos. What was typed stays when the page is left, until Send, sign-out or a reload.
Since v18.1, Sign in opened from this page leads back to it (`feedbackWaits`; see `rememberPage` for when the app is loaded again), also after Create account, the name
screen and About you; from there, back always goes to the List. A waiting invite link still wins.

**In Supabase** (`supabase/005_feedback.sql`)
- Table `feedback`: `id` (made on the phone), `user_id` (filled in by the database), `description`, `attachments` (paths), `details`.
  The app can **only insert**, never read, so never add `.select()`. The same id twice gives error 23505 = already sent.
- Private bucket `feedback-photos`, upload only: `{user_id}/{feedback_id}/{1-3}.jpg`. "Already exists" = already sent.
- `supabase/functions/feedback-email/index.ts`: a webhook calls it for every new row, and it emails the feedback with its photos to
  Panos. It runs on the server with its own secrets. The app has nothing to do with it.

**The outbox**: Send first puts the feedback on this phone, then goes to the List and sends it (`sendOutbox`).
- `groceryTracker:feedback`: `[{ id, userId, description, photos (how many), details }]`. Photos: Cache Storage
  `feedback-outbox-grocery-tracker`, key `/__feedback/{id}/{n}.jpg`. The name must **not** start with `grocery-`: `sw.js` deletes
  every old `grocery-*` cache on each release.
- Tried again after every sync (so also on opening and when back online). A feedback leaves the outbox only when Supabase has it.
  Only the feedback of the signed-in account is sent.
- Messages: "Thanks for your feedback!" right after Send; offline or failed: it will be sent later; sent later: "Your feedback was
  sent" (waits while an Undo is showing).
- Sign-out tries the outbox once more, then clears it, also if that try failed.

**Details** (`feedbackDetails`, sent along as text; the email shows them): `name, email, version, account, user_id, household, app,
screen, device, language, connection, list, errors, sent`. The function reads these keys, so don't rename them. About the list only
numbers, never names or notes. `screen` is where the person was when they opened the menu.

**Error log**: `groceryTracker:errors`, the last 10 errors nobody caught, newest first: `09:38 Basket: TypeError: …` (max 160
characters). It stays on the phone, and is only sent as part of a feedback.

## Delete account

"Delete account" under Sign out on the Account page. Needs the internet. It can't be undone.
- **An owner with other members** first gets "Choose a new owner first"; Change owner opens Edit household on the Household page.
- **The window** (`#delete-window`): the button works once DELETE is typed (any case). It can't be closed while busy.
- **Alone** in the household: the account, profile, list and photos go. **Shared**: only the account and profile go; the household and
  its list stay with the others. The text in the window says which.
- **Feedback stays**, but without `name`, `email`, `account`, `user_id` and (since `008_feedback_household.sql`) `household`.

**On the server** (Panos runs and deploys these; Claude Code doesn't)
- Edge Function `supabase/functions/delete-account/index.ts`: "Verify JWT" is off, because it checks the sign-in itself. Answers:
  200 `{ deleted: true }`, 409 "Owner must hand over", 401 not signed in, 500 failed. Calling it again after a failure is safe.
- `supabase/006_delete_account.sql`: `delete_account_data(p_user)`, which only that function may call (service role), never the app.
  `supabase/008_feedback_household.sql` replaces it (one line more: a household's name can be a surname).

**On the phone** (`deleteInCloud`): send what is waiting (`sendAllWaiting`, as Sign out does, but it goes on if that fails) → stop the
sync → call the function, all inside `whileSwitching`, so it isn't taken for "you were removed".
- Deleted (`accountDeleted`): clear this phone like Sign out (`clearPhone`), also a waiting invite code, then the List with the starter list.
- 409 (someone joined, and this phone didn't know yet): the owner window. Any other error: everything stays, "Couldn’t delete your account. Try again."
- After an error it first asks Supabase whether the account still exists (`accountGone`), because perhaps only the answer got lost.
- **Another phone with the same account** is cleared too, as soon as it syncs (`checkMembership`). Only while its sign-in still works
  (up to about an hour); after that, Supabase can't say why the sign-in ended, so it shows "You were signed out" and keeps its list.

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
  `{ household_id, category_order: [ids], category_order_updated_at, items: [...] }`.
  `category_order_updated_at` (since v12) is missing until the order is changed or the phone signs in.
- Each item: `{ id (uuid), household_id, category_id, name, qty, is_done, note, updated_at, deleted_at }`.
  `note` is trimmed text, or null when empty (items made before v7 may still have `''`).
  Items that came from Supabase also have `photo_path` (null = no photo; missing on items made on this phone).
  These names match the future Supabase columns — don't rename them.
- `category_order` always holds every category id exactly once. On load, `readData` removes repeats
  and appends missing ids in default order.
- Deleting sets `deleted_at` (hidden from the UI); don't remove the object. This lets deletes sync later.
- Set `updated_at` on every change to an item.
- Never change the storage key or the item shape without asking first. Add new fields instead.
- In Supabase every table has RLS; users only see rows of households they belong to. Money will be `numeric(10,2)`.

## App updates

- **The page** (`index.html`): from the internet first, so a new release shows on the next opening.
  The saved copy is used when offline, on a server error, or when the whole page hasn't arrived after
  3 seconds (weak signal in the supermarket).
- **Other files** (`config.js`, `vendor/`, `pages.css`, font, icons, manifest): saved copy first, from the versioned `CACHE`.
  `config.js` is also renewed in the background, so a new key works from the next opening.
- **The web pages** (`privacy/`, `delete-account/`, `about/`) are saved too, with the slash at the end: without it Cloudflare answers with
  a redirect. Inside the app the policy comes from the saved copy.
- **Supabase** requests are never saved by the service worker.
- A new service worker takes over straight away and deletes the old caches. The page then reloads
  once and shows the toast "Updated to vNN". It waits while the start animation plays, a sheet, dialog or search is open, a field is in use,
  a sign-in page (`SIGNED_OUT_PAGES`), the Your name, About you, Profile or Send feedback page is open, feedback is started or being sent, a photo is uploading, or the phone is moving to another household.
- It can't loop: a page that was loaded by such a reload never reloads itself again
  (`groceryTracker:updated` in sessionStorage). The first visit doesn't reload either.
- This only works if `APP_VERSION` and `CACHE` are bumped together on every release.

## Secrets (never break these)

- **Never** put the Supabase secret key (`sb_secret_…`) or any AI API key in the app code,
  in `config.js`, or anywhere in the repo. AI keys will live only as Supabase Edge Function secrets.

## Rules for every change

**Golden rule: everything that already works must keep working exactly as before, signed in or signed out.**
Before committing, re-test the existing features as well as the new ones, and fix anything that broke.

1. Small, focused changes. Don't rewrite working code.
2. On every release, bump `APP_VERSION` in `index.html` and `CACHE` in `sw.js` together
   (v23.3 → `'v23.3'` and `'grocery-v23.3'`). The side menu shows the version at the bottom.
3. Same look everywhere: colours from `:root` CSS variables, mobile first, large tap targets.
4. Comments: short, plain English, explain *why*.
5. Commit message: `vNN: short description`. No co-author lines.
6. **Don't push.** Panos pushes himself.
7. No zip files. Git is the archive.
8. Test before handing over: app opens, works offline, data survives a reload, no console errors; signed out it makes
   no Supabase calls.

## What to hand back after a change

- The version number (vNN) and a one-line summary.
- Whether the change touches stored data. If yes, say how existing data is kept.
- Anything Panos should test by hand.

## Known limits

- Supabase free projects pause after 1 week with no activity. Restore in the dashboard.
- Testing on `localhost:8000` with Python: use `python -m http.server 8000 --protocol HTTP/1.1`. Without
  the last part, Python on Windows sometimes stops halfway through a page over 64 KB, like ours.
- The GitHub repo is public (and Netlify publishes everything in it), so this file is publicly readable. It holds no secrets.
