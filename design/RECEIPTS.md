# Receipts — the agreed design

Agreed with Panos on 27 December 2026; the photo steps (R2, R3, R4, R18) changed, and the limits and messages (R22 to R25) were added, on 28 December 2026. **Designed, not built.** In the app, Receipts is still the "Coming soon" page.
His goal: as simple, clean and tidy as possible; adding a receipt must take no effort.

The screens are in `mockups/` (`R-….dc.html`). The receipts in them are made up. `DESIGN.md` still counts for everything else
(colours, sheets, questions, buttons): use the app's existing parts, such as `ask`, `openPicker`, `showToast` and the item sheet's look.

| No. | Screen | Mockup |
|---|---|---|
| R1 | No receipts yet | `R-Empty` |
| R2 | Add receipt: phone's camera, or gallery | `R-Source` |
| R3 | Your photos, after the first one | `R-FirstPhoto` |
| R4 | Your photos, long receipt | `R-Photos` |
| R5 | Reading, with a progress bar | `R-Reading` |
| R6 | List of receipts | `R-List` |
| R7 | One receipt | `R-Receipt` |
| R8 | Edit product. **Build A13 (`An-Link`) instead**: the same with "Item in your list" | `R-Item` |
| R9 | Edit receipt | `R-Edit` |
| R10 | Incomplete receipt | `R-Missing` |
| R11 | "Is this right?" for an unclear name | `R-Check` |
| R12 | Waiting for internet, couldn't read | `R-States` |
| R13 | The receipt may already exist | `R-Twice` |
| R14 | Signed out | `R-SignedOut` |
| R15 | Edit product, a box is empty | `R-ItemError` |
| R16 | Edit receipt, wrong date or amount | `R-EditError` |
| R17 | Receipt with unclear names | `R-Unclear` |
| R18 | Going back when there are photos | `R-Discard` |
| R19 | Delete receipt | `R-Delete` |
| R20 | Only the unclear names | `R-OnlyUnclear` |
| R21 | Incomplete, the other reasons (three cards on one mockup) | `R-Reasons` |
| R22 | The limits, behind the "i" of R2 | `R-Limits` |
| R23 | More than 10 receipts in a day | `R-TooMany` |
| R24 | More than 30 photos for one receipt | `R-TooManyPhotos` |
| R25 | Reading failed on our side | `R-NotRead` |
| R26 | "Is this the same product?", only for things sold by weight | `R-Same` |

## The rule behind everything

**The printed receipt is the truth.** The app adds up what it read and compares that with the total (and the number of items) printed on
the receipt. Month totals always count the printed total, also for an incomplete receipt.

## Adding a receipt

**The phone's own camera, not one inside the app** (Panos, 28 December 2026): the best quality the phone has, no permission to ask, the same on Android and iPhone.

1. "Add receipt" opens a sheet (R2): "Take a photo", "Choose from gallery", Cancel, with the text "Make sure you capture all items of the receipt and its totals."
   It's the sheet of `askPhotoSource`, plus that text. No small texts under the two options (Panos had them removed). The gallery lets people choose **several photos at once** (`multiple`; the item photos don't have that).
2. Every photo, taken or chosen, lands on the page "Your photos" (R3, R4: one page), numbered in the order in which the phone gives them. The order doesn't matter for the AI.
   With many photos the page scrolls; "Read receipt" stays at the bottom. At most 30 photos (also in the database).
3. "Take next part" opens the camera straight away, without the sheet. "Add from gallery" adds more photos. The × on a photo removes it; without photos the page closes.
   Text under the photos, always: "**Long receipt?** Take more photos to cover it all." and on the next line, in italics, "Hint: Each next photo should start from the last lines of the previous one."
4. "Read receipt" starts the reading (R5). "Add receipt photos" on an incomplete receipt opens the same page, with the photos that are already there.
5. Back from this page asks first (R18): "Discard your photos?".
6. While reading, the person can go on using the app. The bar is honest where it can be: uploading is real, reading is an estimate,
   because the AI doesn't report how far it is.
7. The receipt is saved by itself. Nothing to confirm, also when it's incomplete.

## Limits and messages (R22 to R25)

At most **10 receipts a day** for the whole household and **30 photos for one receipt**. A small "i" next to "Add receipt" on the sheet (R2) shows both (R22); a tap anywhere closes it.
Messages show only when somebody goes over a limit.

- **Receipts** (R23): "Add receipt" doesn't open the sheet, only the message shows: "Limit of 10 receipts per day was reached. You can add more tomorrow."
  The phone counts the household's receipts with `read_started_at` today (the day in Cyprus), without the failed ones. The server has the last word (429), for example when two
  phones add number 10 and 11 at the same moment. Then the photos stay, with the same text on the card of R25.
- **Photos** (R24): the first 30 stay, the rest isn't added: "Max 30 photos per receipt. 4 photos were not added." With 30 photos already there, "Take next part" and "Add from gallery" only
  show "Max 30 photos per receipt."
- **Reading failed on our side** (R25): a card at the top of the list, for `too_slow`, `failed`, and a reading that was stopped halfway. The app first tries again once by itself.
  R12 ("too dark or blurry") is only for `no_receipt`. If the receipt was read before (new photos on an incomplete one), it keeps what it had, and there is no "Delete" on the card.
- No message in the app about AI: see `PRIVACY-RECEIPTS.md`, step 5.

## Statuses

A **saved** receipt has one of two statuses. In the list: "Sklavenitis • Complete". On the receipt: "Status: Complete".
A long store name is cut with "…", never the status.

| Status | Reason (only on the receipt, under Status) | When | What helps |
|---|---|---|---|
| Complete (`#4E6B26`) | – | The amounts match | – |
| Incomplete (`--danger`) | Items are missing | Fewer items read than printed | Add receipt photos (R10) |
| Incomplete | Too many items | More items read than printed, for example a line that is on two photos | Delete the double one |
| Incomplete | Amounts don’t match | Same number of items, or no number is printed | Correct the item, or new photos |
| Incomplete | Total is missing | The total is not in the photos | A photo of the end of the receipt |

- Under the reason stands the full explanation with both amounts, then "Add receipt photos" (not for "Too many items").
- There is no "Keep it like this". The person can leave it; it stays Incomplete until the amounts match, by new photos or by editing.
- While the total is missing, the amount shown and counted is what was read.

**Unclear names are not a status.** The amounts are right, so the receipt stays Complete. The number of items gets "(2 unclear)" in
`#7A4B00`, in the list and on the receipt.

A receipt that is **not saved yet** has no status. It's a card at the top of the list: "Reading your receipt" with %, "Waiting for
internet" (the photos wait on the phone), or "Couldn’t read this receipt" (Delete, Take new photos).

## One receipt (R7)

- Card: date as "Thu, 17 December 2026, 17:40", the total, Items, Discount, Status, and the photos on the right.
- Products by category, in the household's category order. Each line: name, "Q: 2 • P: €3.95 • D: €1.00", and what was paid.
  Always two decimals. D only when there is a discount. P is always the normal price. D is everything below it, whatever the reason (the rule for the whole app: `ANALYTICS.md`). Weighed items: "Q: 1.120 kg".
- "Edit" at the top right looks like the one on the Household page and opens R9. A tap on a line opens R8.

**"Unclear" is any question about a line**: its name (R11), its item in the list (A11) or the same product in another shop (R26), asked in that order. A line counts once. `unclear` in `receipt_overview` counts the same way.

**Show all / Show unclear (2)**: only on a receipt that has unclear lines (R17, R20). They look like the chips of the List tab.
"Show unclear" keeps only those lines and hides the category amounts. When the last one is answered, the buttons are gone and
all lines show.

## Unclear names (R11)

- Opens with a tap on an unclear line, never by itself. It shows what is printed and what the app thinks it is, with "Yes, it’s right", "Change" (opens R8) and "Later".
- After an answer the next one follows ("1 of 2"). × and Later close the window; the line keeps its yellow "Unclear" label, and a tap on it asks again.
  Nothing is remembered then, so the next receipt with that product asks too.
- Since 30 December 2026 there is a second question of the same kind: "Which item is this?" (A11 and A12, see `ANALYTICS.md`, "Linking").
- The biggest text is the name (22px/800), then quantity and price (16px/600), then the category (13px).

## Is it the same product? (R26)

To compare prices between supermarkets (Analytics needs it). Same barcode = same product, without a question. Things sold by weight have a code of the shop itself, so the app asks once:
when a receipt has something like what the household bought by weight in another shop. The line gets the same "Unclear" label and opens with a tap, never by itself; one count for all questions (name, item in the list, same product).
"Yes, the same" is remembered for the household, "No" too. "Later" or no answer: not compared, and nothing else changes. The rule and the tests: `ANALYTICS.md`.

## Editing

- **Edit product** (R8): "On the receipt" shows the printed Greek text; names are in English. Quantity, Price and Discount are typed, Paid is
  calculated and can't be typed. None may be empty (no discount = €0.00), or Save is faded and the box is red (R15).
- The app remembers a corrected name and category for the next receipts. No text on the screen about it (Panos had it removed).
- **Edit receipt** (R9): Store, Date, Time, Printed total, Printed items. Errors under the box (R16): not a date, in the future, not an amount.
- After every change the status is worked out again.
- **Delete receipt** asks first (R19): "Its items and photos will be deleted for all members of the household."

## The same receipt twice (R13)

Same store, date, time and total. "Open receipt" and "Close" don't add the new one; "Proceed anyway" does. The text says who added the first one, and when.

## Household

Receipts belong to the household: everyone sees the same ones, and they stay there when somebody leaves. Signed out there is only R14.
Like the list, they are also saved on the phone, so they show offline. Signing out removes them (the privacy text promises both).

## What real receipts taught us (for the reading)

- Up to about 150 lines and 200 items, so several photos that overlap. The same line on two photos must count once.
- "Items" is the number of units the store prints (a weighed item counts as 1), not the number of lines.
- Discounts are a separate line under the product, or an offer such as "from 3.95 to 2.95".
- Product names are Greek abbreviations. The same product must always get the same English name. Ask when unsure, never guess silently.
- **Sklavenitis and Alphamega both print the barcode, on the line above the product.** It's the most reliable way to recognise a product: the two
  stores print other names for the same product (Greek and English), but the barcode is the same. And one printed name can be two products
  (two sizes of a yoghurt). So keep the barcode with every line, and remember confirmed names and categories by barcode first, by text second.
  - The last digit is a check digit, so the app can see when a barcode was misread. In the test it caught every one.
  - The AI doesn't always give the same product the same name. So a name that the household already has for a barcode always goes first.
  - Codes that start with 2 belong to the store itself (weighed products), and for some of them the weight is part of the code. Remember those by text.
- The VAT rate next to the price tells food from the rest (19% is never ordinary food). It helps to work out a cut-off name.
- Photos show more than the receipt: a keyboard with a clock, a hand, a card slip. In the test an AI took the date from the keyboard's screen.
- The top or the end can be missing from the photos. Not every store prints the number of items.
- Online orders look different from paper receipts.
- Each weighing of a product stays its own line, also with the same price: the store counts each one as an item.
- An AI can make up a total that isn't in the photos. So always compare it with the lines.
- A long receipt takes 1 to 2 minutes to read, and phones drop the connection when the screen goes dark. So the reading must go on
  on the server, and the phone fetches the result later. Supabase's free plan stops a function after 150 seconds; that's why long receipts are read in groups.
- "Χ/Λ" on Charalambides milk = low-fat. The AI had it right; Panos confirmed it.

## How it's built on the server

Written and tested on 28 December 2026, **not in Supabase yet** (Panos runs it): `supabase/009_receipts.sql` and `supabase/functions/read-receipt/`.
The prompt and the code that joins photos are in that function, word for word as tested, except one word: ΟΔ/ΤΣΑ is a toothbrush, not toothpaste (corrected on 30 December). The app part isn't built.

1. The phone makes two JPEG copies of every photo: 2000 px for the AI (quality 0.85) and 1000 px to look at (quality 0.75, about 80 KB, easy to read). It uploads
   both (paths: see `set_receipt_photos` in the SQL) and then calls `set_receipt_photos(receipt, household, photos)` with the paths of the large ones. The same function adds photos later.
2. It calls the function `read-receipt` with `{ receipt }`. Answers: 202 reading, 409 already reading, 429 more than 10 receipts today (or more than 20 readings), 404, 401.
3. The result arrives through Realtime on `receipts`. Then fetch `receipt_overview` (list) and `receipt_lines` (one receipt).
   `state`: new, reading, failed (`failed_reason`: too_slow, no_receipt, failed), twice (R13; `twin_id` = the first one), ready.
   `status` in the view: complete, items_missing, too_many_items, amounts_differ, total_missing. `total` is what is shown and counted.
4. A few seconds later new products are linked to items in the list (`product_items`, see `ANALYTICS.md`, "Linking"). The receipt's `updated_at` changes again then.
5. Editing: `save_receipt_line` (also for "Yes, it's right"), `delete_receipt_line`, `keep_receipt` ("Proceed anyway"), and a normal update of
   `store, bought_on, bought_at, printed_total, printed_items`.

**The app's memory** (`product_names`): an AI doesn't learn from the receipts it reads, so the app remembers. Order: the name this household confirmed; then a name
that at least two other households confirmed; then the first name this household saw. By barcode, or by the printed text when the barcode is missing or misread (only when that
text can be one product: two sizes of a yoghurt can have the same text).
Nothing extra for the person: it happens when they save Edit product or tap "Yes, it's right". The AI only asks when it isn't sure, so a wrong name that it is sure of
stays until somebody corrects it.

**Improving the prompt** (by hand, a few times a year): the view `ai_mistakes` shows what the AI said and what people made of it, without who. Panos gives that list to Claude.

**What the app must take care of**
- Links to the list can arrive a few seconds after the receipt, so "(2 unclear)" can appear or change while somebody looks at it. Never move the page or close a window for that.
- The phone may close the app while its camera is open. So every photo is kept on the phone at once (Cache Storage, a name that doesn't start with `grocery-`), and the app opens on "Your photos" again.
- `reading` for more than 160 seconds: it was stopped halfway. Start it again once by itself, then show "Couldn’t read this receipt".
- `bought_on` can be empty (not in the photos, or impossible). Then count the receipt on the day it was added, and let Edit receipt ask for it.
- Adding photos reads the whole receipt again: amounts that somebody corrected are replaced, confirmed names stay.
- Before Join (a person who was alone): delete the files in the `receipts` bucket too, like the item photos.
- Large photos of a receipt that became complete by editing are still there. Delete them after that (keep the small ones).

## Still to decide or do, before building

- **AI:** Mistral 5 Flash, chosen by Panos on 28 December 2026 (see `CHANGES-FROM-CHAT.md`, "AI test page"). Through OpenRouter for now, not directly at Mistral: the
  model is a preview, and Mistral's terms (4.3) allow training on everything sent to a preview, without a way to say no. When it's final: read the terms
  again, and consider going directly. Other resellers were compared on 28 December 2026 (see `CHANGES-FROM-CHAT.md`): none is really cheaper. The key is only an Edge Function secret (`OPENROUTER_API_KEY`), with a credit limit at OpenRouter.
- **Long receipts:** more than 8 photos are read in groups. Up to 4 US cents; Panos agreed on 28 December 2026.
- **Small additions to the prompt, not tested yet.** Try them with the first real receipts, and leave out what doesn't help:
  - "A barcode has 13 digits, sometimes 8. Copy every digit, also when the same digit is printed twice in a row." (In groups it often left one out.)
  - ΦΑΡΙΝ ΛΑΚΤΕ = baby cereal (it said flour), ΠΕΡΛΕΣ = scent beads for the laundry (it said fabric softener).
- **Old photos:** 1 GB in the free plan is about 10 households for a year. Later choice for Panos: delete old photos and keep the data, or the paid plan.
- **Link each product to an item in the Grocery list** (decided on 30 December 2026): see `ANALYTICS.md`. It adds a question and a field in "Edit product" to these screens (A11 to A13 there). The AI's instructions, the database and the privacy text have it since that day, and the database also has the answers of R26.
- **Privacy policy:** the new text is approved, with the linking since 30 December 2026, see `PRIVACY-RECEIPTS.md`.
