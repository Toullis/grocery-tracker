# Grocery Tracker — design spec

The agreed look for the whole app. The files in `design/mockups/` are the approved screens
(open them in a text editor: every colour, size and icon is written inline). They use a mockup
format (`<sc-for>`, `{{…}}`, `<x-dc>`): copy the look, NOT that markup. The app stays plain HTML/CSS/JS.

The Receipts and Analytics sections (designed December 2026, not built yet) have their own files: `RECEIPTS.md` and `ANALYTICS.md`.

| Screen | Mockup file |
|---|---|
| List tab | `M-List.dc.html` |
| Basket tab | `M-Basket.dc.html` |
| Search + quick add | `M-Search.dc.html` |
| Item sheet, with photo (step 7) | `M-Edit.dc.html` |
| Category picker sheet | `M-Picker.dc.html` |
| Finish shopping sheet | `M-Finish.dc.html` |
| Side menu | `M-Menu.dc.html` |
| Settings | `M-Settings.dc.html` |
| Reorder categories | `M-Reorder.dc.html` |
| Empty basket | `M-EmptyBasket.dc.html` |
| Delete confirm | `M-Delete.dc.html` |
| Reset order confirm | `M-Reset.dc.html` |
| Name already in the list | `M-NameError.dc.html` |
| Receipts / Analytics coming soon | `M-Soon.dc.html` |
| App updated message | `M-Updated.dc.html` |
| Sign in (step 6) | `M-Login.dc.html` |
| Sign in, wrong password (step 6) | `M-LoginError.dc.html` |
| Create account (step 6) | `M-Signup.dc.html` |
| Account, signed in (step 6) | `M-Account.dc.html` |
| Sign out confirm (step 6) | `M-SignOut.dc.html` |
| Which list to keep (step 6) | `M-KeepWhich.dc.html` |
| Sync status line, 4 states (step 6) | `M-Sync.dc.html` |
| Household (step 6; Rename, invite and join Coming soon until step 8) | `M-Household.dc.html` |
| Item sheet, add photo (step 7) | `M-PhotoAdd.dc.html` |
| Item sheet, signed out: sign in to add photos (step 7) | `M-PhotoSignedOut.dc.html` |
| Item sheet, uploading (step 7) | `M-PhotoUploading.dc.html` |
| Item sheet, offline message (step 7) | `M-PhotoOffline.dc.html` |
| Item sheet, photo not downloaded yet (step 7) | `M-PhotoNotYet.dc.html` |
| Photo viewer (step 7) | `M-Photo.dc.html` |
| Add photo: camera or gallery (v14) | `M-PhotoSource.dc.html` |
| Replace photo: camera or gallery (v14) | `M-PhotoSourceReplace.dc.html` |
| Create account (v15, replaces `M-Signup`) | `M-Signup2.dc.html` |
| Create account, password shown (v15) | `M-SignupShow.dc.html` |
| Create account, errors (v15) | `M-SignupError.dc.html` |
| About you (v15) | `M-AboutYou.dc.html` |
| About you, answered (v15) | `M-AboutYouFilled.dc.html` |
| Sign in, password shown (v15; the eye is also on `M-Login` and `M-LoginError`) | `M-LoginEye.dc.html` |
| Existing account: your name (v15) | `M-NamePrompt.dc.html` |
| Side menu, signed in (v15, replaces `M-Menu`) | `M-MenuName.dc.html` |
| Side menu, signed out (v15) | `M-MenuSignedOut.dc.html` |
| Profile (v15; v16: Save faded until something changes) | `M-Profile.dc.html` |
| Profile, name missing (v15; v16: adds "Please fill required fields") | `M-ProfileError.dc.html` |
| Profile, offline (v16 wording) | `M-ProfileOffline.dc.html` |
| Profile saved (v15) | `M-ProfileSaved.dc.html` |
| Account with your name (v15, replaces `M-Account`) | `M-Account2.dc.html` |
| Household, owner view (v17, replaces `M-Household`) | `M-HouseholdOwner.dc.html` |
| Household, member view (v17) | `M-HouseholdMember.dc.html` |
| Edit household: name + owner (v17, owner only) | `M-EditHousehold.dc.html` |
| Edit household: new owner picked (v17) | `M-EditHouseholdChanged.dc.html` |
| Change owner: confirm (v17) | `M-ChangeOwner.dc.html` |
| Copy code: "Code copied" (v17) | `M-CodeCopied.dc.html` |
| Make a new code: confirm (v17) | `M-NewCode.dc.html` |
| Join: warning (v17) | `M-JoinConfirm.dc.html` |
| Join: wrong code (v17) | `M-JoinWrongCode.dc.html` |
| Join: household full (v17) | `M-JoinFull.dc.html` |
| Owner leaves or joins: change owner first (v17) | `M-OwnerFirst.dc.html` |
| Invite link opened while signed out (v17) | `M-JoinSignedOut.dc.html` |
| After joining (v17) | `M-Joined.dc.html` |
| Remove member: confirm (v17, owner only) | `M-RemoveMember.dc.html` |
| Removed: choose a list (v17, on the removed person's phone) | `M-Removed.dc.html` |
| Leave: choose a list (v17) | `M-LeaveConfirm.dc.html` |
| After leaving (v17) | `M-Left.dc.html` |
| Side menu: Send feedback (v18, under Settings) | `M-MenuFeedback.dc.html` |
| Send feedback, empty: Send faded (v18) | `M-Feedback.dc.html` |
| Add photo: camera or gallery (v18) | `M-FeedbackAttach.dc.html` |
| Send feedback, filled in (v18) | `M-FeedbackFilled.dc.html` |
| Sent: "Thanks for your feedback!" (v18) | `M-FeedbackThanks.dc.html` |
| Sent while offline (v18) | `M-FeedbackOffline.dc.html` |
| Back online: "Your feedback was sent" (v18) | `M-FeedbackSentLater.dc.html` |
| Send feedback, signed out (v18) | `M-FeedbackSignedOut.dc.html` |
| The email you receive (v18, made by the feedback-email function, not by the app) | `M-FeedbackEmail.dc.html` |
| Account: Delete account under Sign out (v19) | `M-AccountDelete.dc.html` |
| Delete: confirm, alone in the household (v19) | `M-DeleteAccount.dc.html` |
| Delete: confirm, shared household, DELETE typed (v19) | `M-DeleteAccountMember.dc.html` |
| Delete: Deleting… (v19) | `M-DeleteAccountBusy.dc.html` |
| Delete as owner with members: change owner first (v19) | `M-DeleteOwnerFirst.dc.html` |
| Delete: offline (v19) | `M-DeleteOffline.dc.html` |
| Delete: failed (v19) | `M-DeleteFailed.dc.html` |
| After deleting: new starter list (v19) | `M-AccountDeleted.dc.html` |
| Sign in: Continue with Google at the top (v20) | `M-LoginGoogle.dc.html` |
| Create account: Continue with Google at the top (v20) | `M-SignupGoogle.dc.html` |
| Google sign-in failed (v20) | `M-GoogleError.dc.html` |
| New Google account without a last name: name screen, first name filled (v20) | `M-GoogleNoLastName.dc.html` |
| Confirm email: code screen after Create account (v21) | `M-Code.dc.html` |
| Code screen: 6th digit in, it checks by itself (v21) | `M-CodeTyped.dc.html` |
| Code screen: wrong or old code (v21) | `M-CodeWrong.dc.html` |
| Code screen: new code sent (v21) | `M-CodeNew.dc.html` |
| Code screen: no internet (v21) | `M-CodeOffline.dc.html` |
| Code screen: too many tries (v21) | `M-CodeTooMany.dc.html` |
| Code screen: Paste without a copied code (v21) | `M-CodeNoPaste.dc.html` |
| Back from the code screen: Create account, still filled in except the passwords (v21) | `M-SignupBack.dc.html` |
| Sign in before confirming: code screen (v21) | `M-CodeSignIn.dc.html` |
| Sign in: Forgot password? is a link (v21) | `M-LoginForgot.dc.html` |
| Forgot password: email (v21) | `M-Forgot.dc.html` |
| Forgot password: code screen (v21) | `M-ForgotCode.dc.html` |
| New password (v21) | `M-NewPassword.dc.html` |
| New password: errors (v21) | `M-NewPasswordError.dc.html` |
| New password: same as the current one (v21) | `M-NewPasswordSame.dc.html` |
| After saving the new password: Sign in (v21) | `M-PasswordChanged.dc.html` |
| The account's other phones: signed out (message as today) (v21) | `M-SignedOutElsewhere.dc.html` |
| The email: confirm your email (sent by Supabase, not by the app) (v21) | `M-EmailConfirm.dc.html` |
| The email: reset your password (sent by Supabase, not by the app) (v21) | `M-EmailReset.dc.html` |
| Sign in opened from the side menu: the back arrow opens Grocery list (v22) | `M-BackSignIn.dc.html` |
| Edit item, nothing changed: Save is faded (v22.1) | `M-EditUnchanged.dc.html` |
| Account after that sign-in: the back arrow opens Grocery list (v22) | `M-BackAccount.dc.html` |
| × in Email: Sign in (v22) | `M-ClearSignIn.dc.html` |
| × on Create account: Email always, First and Last name only while in the box (v22) | `M-ClearSignup.dc.html` |
| × in Email: Forgot password (v22) | `M-ClearForgot.dc.html` |
| × in the 6-digit code, in the place of Paste (v22) | `M-ClearCode.dc.html` |
| × on Your name: only while in the box (v22) | `M-ClearYourName.dc.html` |
| × on Profile: only while in the box (v22) | `M-ClearProfile.dc.html` |
| × in the item's Name (v22) | `M-ClearEdit.dc.html` |
| × in Household name (v22) | `M-ClearHousehold.dc.html` |
| × in the invite code (v22) | `M-ClearJoin.dc.html` |
| Settings: Privacy policy, with the version last (v22) | `M-SettingsPrivacy.dc.html` |
| Create account: the line with the privacy policy (v22.1) | `M-SignupPrivacy.dc.html` |
| Sign in: the same line (v22.1) | `M-LoginPrivacy.dc.html` |
| App icon (v23), drawing in `icon.svg` | `M-IconD2.dc.html`, `M-IconHome.dc.html` |
| Start animation (v23.2) | `M-StartAnimation.dc.html` |
| After signing in for a photo: the account doesn't have that item (v23.2) | `M-ItemNotThere.dc.html` |
| New logo in the side menu, Sign in, the emails and the about page (v23) | `M-LogoMenu.dc.html`, `M-LogoSignIn.dc.html`, `M-LogoEmail.dc.html`, `M-LogoAbout.dc.html` |
| Remove photo confirm (step 7) | `M-PhotoRemove.dc.html` |

Sample texts in mockups ("panos@example.com", "Maria", member dates, item counts) are
examples only: show the real data.

## Tokens

| Token | Value | Use |
|---|---|---|
| `--bg` | `#FFF6EA` | page background (warm cream) |
| `--card` | `#FFFFFF` | cards, sheets, bottom bar |
| `--ink` | `#3A2E25` | main text, icons, dark buttons, toasts |
| `--muted` | `#7A6555` | secondary text, labels, inactive tab |
| `--muted-2` | `#5E4D40` | body text on cream |
| `--accent` | `#F2A93B` | saffron: primary buttons, counters, active tab pill, ticks, progress |
| `--tint` | `#FDEBC8` | light saffron: + buttons, icon tiles, qty chips |
| `--icon` | `#9A5B00` | category icon colour on tint |
| `--line` | `#F0E0CA` | borders, dashed row dividers |
| `--track` | `#F3E2C9` | progress bar track |
| `--soon` | `#F6EBDC` | "Coming soon" pill background |
| `--danger` | `#B42318` | delete, errors, sign out |
| `--ok` | dot `#6A8F35`, text `#4E6B26` | "Synced" status |
| `--busy` | dot `#F2A93B`, text `#7A5200` | "Syncing…" status |
| `--offline` | dot `#C2410C`, text `#9A330A` | "Offline" status |
| `--idle` | dot `#B9A895`, text `#5E4D40` | "Saved on this phone" status |
| `--scrim` | `rgba(58,46,37,.45)` | behind sheets and dialogs |

Text on `--accent` is always `--ink` (never white). Light theme only.

**Font:** Plus Jakarta Sans 400/500/600/700/800, self-hosted (woff2 in `fonts/`, cached by the
service worker so it works offline), fallback `system-ui, sans-serif`. It has no Greek letters:
Greek item names fall back to the system font, which is expected.

**Type sizes:** page title 26px/800 · sheet title 22px/800 · category name 17px/700 ·
item name 16px/600 · note and small text 13px · field label 14px/700 `--muted` · buttons 16–17px/800.

**Shapes:** cards radius 20px, soft shadow `0 2px 10px rgba(120,80,30,.07)` · buttons and inputs 14–16px ·
icon tiles 36px / radius 12px · sheets radius 26px top · dialogs radius 24px · pills 999px.
Every tap target ≥ 44×44px. Inputs 16px font (stops phone zoom).

## Components

- **Bottom bar** (List, Basket): white, top border `--line`, 80px. Active tab: icon inside a
  60×32 saffron pill, label `--ink` 800. Inactive: `--muted`. Basket badge = number of items in the
  Basket (not the sum of counts), `--ink` background, white text; hidden at 0.
- **Category card:** white card; header row 56px = icon tile + name + chevron (up when open, down when
  closed); item rows separated by 1px dashed `--line`.
- **Item row:** name (+ photo marker icon if `photo_path` is set, moved 1.5px down so it lines up with the
  middle of the lowercase letters), note below in 13px `--muted`.
  Right side: count 0 → light + (36px `--tint` tile, `--ink` +); count > 0 → saffron stepper
  `− n +` (radius 12px, height 40px).
- **Basket row:** square tick box 26px radius 8px (empty: 2.5px `#E3CBA8` border; ticked: saffron with
  `--ink` check), name, note, qty chip (`--tint`, 800). Ticked row: opacity .5, name struck through.
- **Chips row** (List tab): horizontal scroll, no scrollbar; active chip `--ink` bg white text;
  others white with 1.5px `--line` border.
- **Bottom sheet:** white, radius 26px top, grabber 40×5 `#E9D9C3`, title + close ×, over `--scrim`.
- **Dialog** (confirms): centred white card radius 24px, title 21px/800, two equal buttons:
  Cancel (outlined) and the action (Delete and Remove = `--danger` white text; Reset = `--accent`).
  A sub-line under the title is optional (Remove photo has none).
- **Toast:** `--ink` bar radius 16px above the bottom bar (bottom: 96px), white text, optional action
  in `--accent` (Undo). Auto-hides after 5s. Without Undo, the icon (if any) and text are centred;
  with Undo, text on the left and Undo on the right.
- **Coming soon pill:** 12px/700 `--muted-2` on `--soon`, radius 999px. Anything marked Coming soon is
  visibly disabled and does nothing when tapped. Never a dead button that looks active.

## Category icons (inline SVG, viewBox 0 0 24 24, stroke currentColor, width 2, round caps/joins, no fill)

| id | Name | Hint (shown in the category picker) | SVG inner markup |
|---|---|---|---|
| `fruit_veg` | Fruit & vegetables | Fresh fruit, vegetables, salads, herbs | `<path d="M12 7c-1.5-1.2-4.5-1.5-6 .5S4.5 14 7 18c1.3 2 3 2.5 5 1.5 2 1 3.7.5 5-1.5 2.5-4 2.5-8.5 1-10.5S13.5 5.8 12 7Z"/><path d="M12 7c0-2 1-3.5 3-4"/>` |
| `bakery` | Bakery | Bread, pitta, tortillas, croissants | `<path d="M5 11a4 4 0 0 1 2-7h10a4 4 0 0 1 2 7v8a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1Z"/>` |
| `dairy_coldcuts` | Dairy & cold cuts | Milk, yoghurt, eggs, all cheese, butter, ham, salami | `<path d="M9 3h6v3l2 3v11a1 1 0 0 1-1 1H8a1 1 0 0 1-1-1V9l2-3Z"/><path d="M7 13h10"/>` |
| `meat_fish` | Meat & fish | Fresh chicken, meat, mince, fish | `<path d="M3 12c3-4 8-5 12-3l4-3v12l-4-3c-4 2-9 1-12-3Z"/>` |
| `frozen` | Frozen | Frozen food, pizza, ice cream | `<path d="M12 3v18M4.5 7.5l15 9M19.5 7.5l-15 9"/>` |
| `pantry` | Pantry | Pasta, rice, flour, tins, oils, sauces, spices, stock | `<path d="M7 8h10v11a2 2 0 0 1-2 2H9a2 2 0 0 1-2-2Z"/><path d="M8 4h8v4H8z"/><path d="M7 13h10"/>` |
| `breakfast` | Breakfast & spreads | Cereal, muesli, honey, jam, peanut butter | `<path d="M3 11h18a9 9 0 0 1-18 0Z"/><path d="M8 7c0-1.5 1-2 1-3M12 7c0-1.5 1-2 1-3M16 7c0-1.5 1-2 1-3"/>` |
| `snacks` | Snacks & sweets | Crisps, chocolate, biscuits, nuts, all bars, gum | `<circle cx="12" cy="12" r="9"/><circle cx="9" cy="10" r=".8"/><circle cx="14" cy="9" r=".8"/><circle cx="10" cy="15" r=".8"/><circle cx="15" cy="14" r=".8"/>` |
| `coffee_tea` | Coffee & tea | Coffee, tea, hot chocolate | `<path d="M5 9h11v5a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5Z"/><path d="M16 10h2a2 2 0 0 1 0 4h-2"/><path d="M9 3v3M12 3v3"/>` |
| `drinks` | Drinks | Water, soft drinks, juice, iced tea | `<path d="M6 7h12l-1.5 13a1 1 0 0 1-1 1h-7a1 1 0 0 1-1-1Z"/><path d="M13 7l2-5h3"/>` |
| `alcohol` | Alcohol | Wine, beer, spirits | `<path d="M8 3h8v5a4 4 0 0 1-8 0Z"/><path d="M12 12v9M8 21h8"/>` |
| `household` | Cleaning & household | Cleaners, laundry, toilet paper, bags, foil | `<path d="M8 9h6v11a1 1 0 0 1-1 1H9a1 1 0 0 1-1-1Z"/><path d="M9 9V6h4v3"/><path d="M13 6h4l-1 2"/>` |
| `personal_care` | Personal care | Shampoo, soap, toothpaste, deodorant | `<path d="M12 3s6 6.5 6 11a6 6 0 0 1-12 0c0-4.5 6-11 6-11Z"/>` |
| `baby` | Baby | Nappies, baby wipes, baby food | `<path d="M9 8h6v11a2 2 0 0 1-2 2h-2a2 2 0 0 1-2-2Z"/><path d="M10 8V6a2 2 0 0 1 4 0v2"/><path d="M9 12h6"/>` |
| `pets` | Pets | Pet food, litter | `<circle cx="7" cy="10" r="1.6"/><circle cx="12" cy="7" r="1.6"/><circle cx="17" cy="10" r="1.6"/><path d="M8 17c0-3 2-5 4-5s4 2 4 5a2 2 0 0 1-2 2h-4a2 2 0 0 1-2-2Z"/>` |
| `other` | Other | Anything else | `<path d="M4 8l8-4 8 4v8l-8 4-8-4Z"/><path d="M4 8l8 4 8-4M12 12v8"/>` |

UI icons (menu, search, close, back, chevrons, check, basket, list, gear, receipt, chart, camera,
photo marker, trash): copy the inline SVGs from the mockup files.

## Numbers

Counts in small text (e.g. "1 member") use `font-variant-numeric: tabular-nums`: the font draws "1" narrow,
which makes the space after it look missing.

## Account profile parts (v15)

- **Choice chips** (About you, Profile): 40px tall, radius 999px, 15px/700, white with a 1.5px `--line` border.
  Chosen: `--ink` background, white text. One choice per question; tapping the chosen chip again clears it.
  "People in your household" chips are at least 48px wide, text centred.
- **First / Last name:** side by side, two equal columns, 12px gap, max 20 characters each.
- **Password eye:** a 44px button inside the right end of each password field (field padding-right 52px),
  `--muted` colour. Eye icon = show password; crossed eye = hide it. Copy both SVGs from `M-Signup2` / `M-SignupShow`.
- **Field error:** 2px `--danger` border, message under the field in 14px/700 `--danger`.
- **Side menu:** a line under the app name and a line under the name row. The name row is 60px, radius 16px,
  `--bg` background, 40px saffron circle with the first letter, first name only (17px/800), chevron.
- **Profile Save (v16):** faded (opacity .45) and not tappable until a name or an answer differs from what is
  saved. Empty name on Save: the red field and its message, plus the centred message "Please fill required fields",
  and the screen scrolls to the first empty field.

## Household parts (v17)

- **Member row:** 36px avatar circle (yours saffron, others `--tint`), first name 16px/600, sub-line 13px `--muted`
  ("You · Owner", "Owner", "Joined 12 Jan"). Owner view: a small outlined "Remove" (`--danger` text) on other members.
  Rows are split by a 1px dashed `--line`. Under the rows: "3 of 6 members" 13px/700 `--muted`.
- **Edit** (owner only) sits where "Rename" was: 15px/800 ink, saffron underline.
- **Invite code box:** 64px tall, radius 16px, `--tint` background, 30px/800, letter-spacing 4px, shown "4KQ 7PX".
- **Join box:** code field (letter-spacing 2px, `--bg` background) + a dark Join button (ink background, white text).
- **Leave household:** full-width outlined button, `--danger` text.
- **Edit household sheet:** "Household name" label with a live counter at the right ("8/30", 13px/700, tabular
  numbers); "Owner" with one radio row per member. Save faded until something changes.
- **Radio rows** (Edit household, Leave, Removed): 16px radius, 1.5px `--line` border; chosen = 2px ink border and a
  filled ink dot. Name 16px/700, sub-line 13px `--muted`.
- **Leave / Removed window:** centred dialog. Title, "Choose which list you would like to continue with.", two radio
  rows ("<household name>" · "Keep a copy of this list" chosen by default; "New list" · "Start with the starter list").

## Feedback parts (v18)

- **Page:** back arrow to the list, title "Send feedback". Label "What would you like to tell us?" (14px/700 `--muted`),
  textarea 180px tall, radius 14px, white, 1.5px `--line`, placeholder "A problem, an idea, anything…", maxlength 1000.
- **Photos (optional):** 88×88 tiles, radius 14px, with a 28px dark round × at the top right; a dashed "+ Add" tile
  (2px dashed #E3C9A4, `--icon` colour) while fewer than 3. No caption under them.
- **Send:** 56px main button, faded (opacity .45) until something is typed.
- **Signed out:** 72px tint tile with the message icon, "Sign in to send feedback", a main "Sign in" button.

## Delete account parts (v19)

- **Account:** under Sign out, a "Delete account" text button: 48px tall, full width, no border or background,
  `--danger` colour, 15px/700, 6px above it.
- **Confirm window:** same look as the ask window (radius 24px, 21px/800 title). Title "Delete your account?",
  then the text (15px `--muted-2`), the label "Type DELETE to confirm" (14px/700 `--muted`), a 52px field
  (radius 14px, 1.5px `--line`, 16px/700, letter-spacing 1px, no placeholder), then Cancel (outline) and
  "Delete account" (danger, opacity .45 until DELETE is typed, any case). No hint line under the buttons.
- **Texts:** alone: "This permanently deletes your account, your profile, and your list with its photos. This phone
  gets a new starter list. This can’t be undone." Shared: "This permanently deletes your account and your profile.
  “Our home” and its list stay with the other members, and this phone gets a new starter list. This can’t be undone."

## Google sign-in parts (v20)

- **Button:** first thing under the page's intro text on Sign in and Create account, 22px above it. Follows Google's
  branding rules: white, 1px #747775 border, text #1F1F1F "Continue with Google" (16px, Roboto 500 with Arial as
  fallback; no new font is loaded), Google's official G logo (icons/google-g.svg) 20px, 12px gap, 56px tall,
  radius 16px, full width. Replaces the old "Continue with Google · Coming soon" button under Sign in.
- **"or" line:** under the button, 18px above it: two 1px `--line` rules with "or" (14px/600 `--muted`) between them,
  then the email form as before.
- **Error:** under the button, 8px gap, 14px/600 `--danger`: "Couldn’t sign in with Google. Try again." or, offline,
  "Can’t reach the server. Check your connection." No message when the person cancels on Google's screen.

## Email code and password reset parts (v21)

- **Pages** code, forgot and new password look like Sign in: arrow-only bar, 56px accent tile (icon i-mail on code,
  i-lock on forgot and new password), 30px title, then the text. New icons (24 grid, same stroke as the others):
  i-mail `<rect x="3" y="5" width="18" height="14" rx="3"/><path d="m4 7.5 8 6 8-6"/>`,
  i-lock `<rect x="5" y="11" width="14" height="9" rx="2.5"/><path d="M8 11V8a4 4 0 0 1 8 0v3"/>`.
- **Code screen text:** one block, 8px under the title, 16px, line-height 1.5, `--muted-2`, text-wrap balance: the
  sentence, and on its own line under it the email in bold `--ink` (it may break anywhere).
- **Code field:** label "6-digit code", 24px above it. 64px tall, radius 14px, white, 1.5px `--line`, centred 28px/800
  tabular digits with 10px letter-spacing. **Paste** button inside on the right while the field is empty: 44px tall,
  10px from the edges, radius 12px, `--tint`, 15px/800.
- **Continue:** the usual large main button, 20px under it. Then, centred, "Send a new code in 0:45" (15px `--muted`,
  tabular digits), which becomes the underlined 15px/800 link "Send a new code"; and under it "Can’t find it? Check your
  Spam folder." (13px `--muted-2`).
- **Errors** under the field as everywhere: 14px/700 `--danger`. The red border only for a wrong or old code.
- **Forgot password?** on Sign in: right-aligned 14px/800 underlined link, 44px tall. No "Coming soon" pill any more.

## × in the text boxes, and the privacy policy (v22)

- **×:** the same i-close icon (20px, `--muted`) and 44px tap area as in Search, inside the box at the right, vertically
  centred. On pages it lines up with the eye of the password fields (4px from the edge), in sheets with the × of the
  Note (6px). The text keeps 52px free on the right, so it never runs under the ×.
- **When it shows:** as soon as there is text. First and Last name are half as wide, so there only while the person is in
  that box; the rest of the time the name has the whole box. Older mockups don't show the × yet.
- **6-digit code:** the × takes the place of Paste as soon as there is a digit, 10px from the edges. Not while checking.
- **No ×** in passwords (the eye is there), Send feedback, "Type DELETE" and the quantity.
- **Settings → About:** "Privacy policy" with an i-next arrow, a dashed line, then the version. Both rows 60px.
- **Line on Create account and Sign in** (v22.1): the last thing on the page, centred, 13px `--muted-2`, 2px under the line above it:
  "By creating an account you agree to the" and the underlined 800 link "Privacy policy" (`--ink`; its padding makes it easier to hit).
- **Privacy policy in the app:** covers the whole screen, `--bg`, with the back arrow always in view at the top. The text
  and its look come from `privacy/index.html` and `pages.css`.
- **Web pages** `privacy/`, `delete-account/` and `about/`: finished pages, not mockups. All three share `pages.css`.

## Icon, logo and start animation (v23)

- **Icon:** the saffron basket with bread, milk and an apple on `--ink`. For Android's home screen the drawing is 72% of that size (v23.1), because phones can show only the middle two thirds.
  The food has its own colours: bread `#E9BE84`, milk white with `#5B9BD0`, apple `#D9481C`.
- **Logo:** the same drawing in a tile with a dark background: 46px in the side menu, 56px on the sign-in pages, 72px on the about page,
  48px in the emails. Older mockups still show the saffron tile with the outlined basket.
- **Start animation:** the basket on `--ink`, 62% of the width (at most 250px), in the middle. It starts at 44% of that size, full, like the
  screen that Android shows first (v23.2). It grows, milk, bread and apple jump up and fall back in, 0.06 seconds after each other, with a
  small bounce, and the basket gives a little each time. Then "Grocery Tracker" (28px, 800, `--bg`). Total 1.3 seconds.
