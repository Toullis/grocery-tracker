# Analytics — the agreed design

Started with Panos on 29 December 2026, **all screens (A1 to A19) confirmed by him on 30 December 2026. Designed, not built.** In the app, Analytics is still the "Coming soon" page. It's built after Receipts.
Purpose: people save money through insight into their own purchases. Products matter more than categories (Panos).

| No. | Screen | Mockup |
|---|---|---|
| A1 | Analytics. **The whole page is A14** (A1 plus Unplanned purchases) | `An-Main` |
| A2 | After a tap on November | `An-Less` |
| A3 | Monthly comparison, all closed | `An-Why` |
| A4 | Monthly comparison, one open | `An-WhyOpen` |
| A5 | A month that cost less | `An-WhyLess` |
| A6 | All price changes | `An-Prices` |
| A7 | One product | `An-Product` |
| A8 | After the first receipt | `An-First` |
| A9 | Basket with its expected cost | `An-Basket` |
| A10 | Expected cost | `An-Expected` |
| A11 | "Which item is this?" (on a receipt) | `An-Which` |
| A12 | "Choose an item" | `An-Pick` |
| A13 | Edit product with "Item in your list". **Replaces R8 of Receipts** | `An-Link` |
| A14 | Analytics with Unplanned purchases | `An-Planned` |
| A15 | After "Show all" and a tap on the "i" | `An-PlannedOpen` |
| A16 | One product that isn't in the list | `An-ProductItem` |
| A17 | Signed out | `An-SignedOut` |
| A18 | No receipts yet | `An-Empty` |
| A19 | Monthly comparison with an incomplete receipt | `An-WhyUnread` |

The household in the mockups is made up. How every number is worked out: `analytics-calc.js` (reference with comments, not part of the app).

**Taken out by Panos, don't build or suggest:** basket optimization (which supermarket is cheapest for the Basket; he saw it drawn), "best savings this month" (tips with an amount), where the money goes by category,
spending per supermarket, a graph of what is cheaper elsewhere, big or small packs, cost in a year, discounts, shopping trips. **Budget:** a later phase of the app.

## Is it the same product? (his main concern)

Names on receipts can't be used for this. Tested with the five test receipts (two supermarkets, 191 different products):
- 92% of the money went to products with a real barcode. The barcode is the same in both shops, while the printed text was different for all 13 products that were bought in both.
- The same text can be several products (9 times), such as two sizes of a yoghurt with very different prices. So never compare by text alone.
- On normal receipts the AI read 121 of 122 barcodes right, and the check digit shows a wrong one.

The rule, **agreed with Panos on 29 December 2026**:
1. **Same barcode = same product.** The maker prints it on the pack, so it's the same in every supermarket. No question to the person.
2. **Sold by weight** (fruit, vegetables, meat, cheese from the counter): every shop has its own code (starts with 2), so the app asks "Is this the same product?" (canvas R26). Only when the person
   bought something like it in another shop before, once for each product. Same rule as "Is this right?" (R11): behind a tap on the line, never by itself. The test receipts would give 4 questions.
   In the same shop nothing is asked: its code stays the same there. Compared by price for a kilo.
3. **Another brand, or a shop's own brand, is another product.** Not compared. "A similar one is cheaper" could be a later idea, shown as something else.
4. Not sure, or no answer: no comparison. Everything else keeps working.

## Known limits

- **Prices from other households' receipts: yes** (Panos, 29 December 2026: "the more the better"). Only product, shop, price and date; never who bought it. The line in the privacy text is in `privacy-with-receipts.html`.
  Prices belong to their receipt: when a receipt or household is deleted, its prices are gone too.
  The government's e-kalathi prices could be added later.
- Not known yet: do other supermarkets print barcodes? Only Sklavenitis and Alphamega were seen. Receipts from others: later (Panos).

## One rule in the whole app: cost and price (Panos, 30 December 2026)

- **A cost is what was paid**, after every discount.
- **A price is the normal price of one piece or kilo**, without any discount ("P" on the Receipts screens). Discounts come and go and don't show the real price.
- **Discount** is everything below the normal price, whatever the reason: an offer, a card, a personal discount. It only shows next to a cost, never in a price or a price chart.

Why: with discounts in the prices, a yogurt that went from €3.80 to €3.95 was shown as "Cheaper 8%", and a ham that got 8% more expensive wasn't shown at all. In the four test receipts of Sklavenitis every line has 7% off.

## The screens

- **A1 is the first thing people see: as clean and tidy as possible.**
- **A tap on a bar chooses the month.** That bar gets the strong colour, and everything on all Analytics pages is about that month. No other filter.
- **Total**: compared with the average month ("€8.32 more than usual"). At its right a box: "AVG" and under it the average month.
- **Chart**: six months, very light grid lines (`#F8F2E8`), pale bars (`#F3DDB8`) with the chosen one in `--accent`, a line under the bars (`#C9B8A4`), the average only as a dotted line, without amount or legend.
- **A list that opens on the same page** (Cost by Product, the two groups of A6, Unplanned purchases): "Show all (n)" with an arrow down, then "Show less" with an arrow up, which goes back to the title of the list. An arrow to the right always means another page.
- **Price changes** on A1: 4 products, only the name and the %, then "Show all (n)". A6: "More expensive" and "Cheaper", 5 products in each, then "Show all (n)".
- **Cost by Product**: 5 products with Cost and Qty, lines between the columns, both in normal weight and centred under their title. Under it how much of the month they are (not when the list is open), then "Show all (n)". No average price, no bars: it looked squeezed.
- **Monthly comparison** compares with the month before, not with the average. At the top: both months and the difference. Then the parts, the one that explains most first, all closed at the start; a tap opens one.
  - You bought more / less · Higher / Lower prices · More / Fewer discounts · Different products. A part without products isn't shown.
  - A product says "+1", not "2 instead of 1". No text under the names of the parts. 5 products; with more, 4 and "Other products".
  - What went the other way is one row at the end: "From products bought less" / "bought more", "From products with lower prices" / "with higher prices", "From products with more discount" / "with less discount".
  - A month can be more than usual, but less than the month before. That's fine: the two months are at the top.
- **One product**: the price chart has no amounts in it. The highest dot is red, the lowest green, the usual price a dotted line. The boxes under it (Last, Usual, Lowest, Highest) have the colour of their dot and the amount.
  "prices without disc." under the name. In each supermarket: the newest price of each, the cheapest first, also when yours is cheaper; "from you" / "from other user". "Bought in December": Quantity, Cost, Discount (only when there is one). At the bottom "Item in your list" with "Change" (see "Linking").
  "You" is the whole household. A month without a purchase has no dot.
- **After the first receipt** (A8): the total, Cost by Product, and a card "Unlock with more receipts": Price changes "When you buy a product again.", Monthly comparison "After two full months." At the bottom "Add receipt".

**Rules behind it**
- Average month = the average of the full months in the chart. The month that is still running isn't in it; while it runs and is below the average, the text says "so far".
- Monthly comparison of the month that is still running: the same days of both months.
- The parts add up to the difference, to the cent. Prices: today's quantity at today's normal price, against last month's. Discounts: last month's minus this month's. More or less: the rest. These three only for products bought in both months.
  Different products: what the new ones cost, minus what those that were only bought the month before cost.
- Usual price = the average before the chosen month, at most 12 months back. Changes under 2% aren't listed.
- Highest and lowest are those of the six months in the chart. Of equal prices the newest one gets the colour. Always the same price: no red or green.
- Monthly comparison shows after two full months, Price changes when a product is bought again. A card with nothing in it isn't shown.
- Everything is worked out on the phone, from the receipts that are saved there and are `ready`. A receipt that is being read, failed or may exist twice doesn't count. Only prices from other users come from the server.
- A receipt belongs to the month of its date; without a date, to the day it was added (see `RECEIPTS.md`).
- Shared prices are normal prices, like everything else.

## Linking a product to an item in the list (confirmed: A11 `An-Which`, A12 `An-Pick`, A13 `An-Link`)

The list says "Milk", the receipt says "Fresh milk 2 L". Expected cost and Unplanned purchases only work when the app knows that these belong together.
- The app links each product to an item in the household's list when it reads a receipt. One item can have several products.
- **How** (Panos chose this on 30 December 2026, after testing two ideas with the real AI): the AI sees the names in the household's list and chooses the item.
  1. The receipt is read, saved and on the screen. Linking comes after that, as a second question with only text, so nobody waits for it (about 10 seconds; the phone hears about it through live updates).
  2. The AI gets only the products that have no item yet, with the names in the list: no notes, no counts, no deleted items. When the app knows all products, the AI isn't asked and the list goes nowhere.
  3. Sure → linked. Not sure → the app asks, with one or two items. Nothing fits → no link and no question ("–"); the AI looks again the next time the product is bought, because the list may have changed.
  4. The app remembers the link for the household. What a person chose always wins and is never changed by the AI.
  - When the name of the product is unclear itself, the AI's item is always a question, never a link.
  - All items of a link or a question are deleted from the list → "–", without a question. The AI looks again the next time the product is bought.
  - Linking fails → the receipt is fine, only without links; people can link by hand.
- **In the database** (`supabase/009_receipts.sql`): the table `product_items`, one row for a product (`product_key`) in a household. The phone reads it (RLS) and listens to it (live updates), and changes it only with
  `set_product_item(p_household, p_key, p_item)`; without an item it means "Not in my list". A new item must be sent to Supabase first. `unclear` in `receipt_overview` counts these questions too.
- Not sure: it asks once, behind the same yellow "Unclear" label as the other questions, and remembers the answer for the household. A11: one or two items the app thinks of, "Another item" and "Not in my list".
  - "Another item" opens the list (A12): search, first the category of the product, and "Add “Bread rolls” to my list", which makes the item (count 0) and links it.
  - "Not in my list": the app never asks again for this product. It counts in all costs, but not in Expected cost.
  - **People can always link or change it themselves** (Panos asked for this): "Item in your list" in Edit product (A13), also after "Not in my list". One change counts for the product on every receipt, old and new.
    The same row is at the bottom of every product page (A7, and A16 `An-ProductItem`), because after weeks nobody looks for the receipt. Not in the list: "–", on both pages.
    "Change" opens the list (A12), which then also has "Not in my list" at the top.
- Tested by hand on three real receipts: with linking the app knew a price for 16 of 18, 22 of 24 and 18 of 22 items; looking only for the exact same product 8, 12 and 13.
- Tested with the real AI on one receipt (26 products) and three lists: right by itself 22 (starter list), 25 (own names) and 23 (Greek); it asked 2, 0 and 2 times. **Test it with more receipts when it is built.**

## Expected cost of the Basket (confirmed: A9 `An-Basket`, A10 `An-Expected`)

- **Normal prices, never discounts**: a discount can be there only once. So with a personal discount the bill is a bit lower than expected.
- The price of the product that was bought last for that item, in any supermarket. Tested on the same receipts: 7% too high, 1% too low, 1% too high. Averages and "bought most often" were worse.
- Things sold by weight: the count says nothing ("1 Tomatoes" isn't one kilo), so the weight they usually buy at once. Use only the times it was weighed for that average.
- **In the Basket: a small box at the right of the title** ("Expected cost", "€59"), not above the items: there people would tap it by accident while ticking. In whole euros, because it's a guess. A tap opens the details (A10).
- A10 has the exact amount and **"for 11 of 13 items"**: on one receipt the 4 items without a price cost €17.76. Panos doesn't want that text in the box.
- Why the last price and not the usual one: the last one is what's on the shelf now; the usual one is an average of up to a year and runs behind when prices go up. On the test receipts the difference was cents.
- All items in the Basket count, ticked or not, so the amount doesn't change while shopping. Not shown when no item has a price, or signed out.

## Unplanned purchases (confirmed: A14 `An-Planned`, A15 `An-PlannedOpen`)

- The goal: see what was bought without planning it. That is the one cost people can change themselves; prices they can't.
- A card at the end of A1: 4 products with their cost, "Show all (n)", and at the bottom "Total cost: €22.28 (15%)", of the month. An "i" at the right of the title opens a bubble like the one of the limits (R22):
  "Items on your receipts that weren’t in your Basket when you bought them." A tap anywhere closes it.
- Compared with the Basket, not with the list: the list holds everything the household ever buys, and everything in the Basket comes from the list.
- Rules, not confirmed one by one: planned = in the Basket at any time on the day of the receipt, ticked or not. A product that isn't linked to an item counts as not planned; one that is still unclear doesn't count yet.
  A receipt with nothing from the Basket is skipped: they shopped without the app.
- Needs something new in the data, see "What is missing before building".

## When there is nothing to show (A17 and A18)

- Signed out: "Sign in to see your analytics" with "Sign in". No receipts yet: "Add your first receipt" with "Add receipt". Both look like the same pages of Receipts.
- **No internet: no page of its own.** Receipts are saved on the phone, so Analytics works offline. Prices from other users are the ones that were fetched last.

## Small gaps, found in the check of 30 December 2026

Confirmed by Panos on the same day:
- **Fewer than six months**: the chart shows from the second month with receipts, with bars from the first month on. "AVG" and "than usual" show after two full months, like Monthly comparison.
- **Older months**: only the last six can be tapped. Older receipts stay in Receipts, and still count in the usual price.
- **An item that is deleted from the list**: its products go back to "–", without a question.
- **More than one question about a product**: first the name (R11), then the item (A11), then the same product (R26). A line counts once in "(2 unclear)".
- **An incomplete receipt** (R17, screen A19): the month counts the printed total, but the products that were read add up to less. So Monthly comparison gets one more part, "Not read from receipts", only when there is such a receipt.
  Opened, it shows each of these receipts with its date, "10 of 12 items" and the missing amount; a tap opens the receipt, where a photo can be added. A product that wasn't read looks as if it wasn't bought: the app can't know better.

## What is missing before building

1 is done, except its privacy lines. The others don't exist yet, in the database (`supabase/009_receipts.sql`) or the privacy text:
1. ~~The link between a product and an item~~: in the database and the server code since 30 December 2026.
2. **The answers to "Is this the same product?"** (R26), for each household.
3. **Prices from other households**: a function that gives the newest normal price of a product in each supermarket, with its date and without who.
4. **What was in the Basket on a day** (Unplanned purchases): Finish shopping sets the counts to 0. It needs a new field or table: ask Panos first (data rules).
5. **Privacy text**: when names from the list go to the AI, or when the app keeps what was in the Basket, the text in `privacy-with-receipts.html` must say so. Panos approves it.
