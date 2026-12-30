# Analytics — what is decided so far

Started with Panos on 29 December 2026. **A1 to A15 are confirmed. A16 to A20 (changing the link on the product page, and basket optimization) are drawn and wait for his choice. Built after Receipts.** Purpose: people save money through insight into their own purchases. Every graph has to help with that.
Products matter more than categories (Panos).

## Which ideas (his answers, 29 December 2026)

| Idea | Question | Answer |
|---|---|---|
| Spending per month | More or less than usual? | Yes |
| Why did this month cost more? | Did prices go up, or did we buy more? | Yes |
| Products that cost you most | Which products take most of the money? | Yes |
| Price changes | What got more expensive, what cheaper? | Yes |
| Price history of a product | Is this a good price? | Yes |
| Expected cost of the Basket | What will this shopping cost? With the average price from earlier receipts | Yes |
| Bought, but not on your list | What did we buy without planning it? | Yes, how it works comes later |
| Basket optimization (his own idea) | For the products they buy regularly: what to buy in which supermarket, to pay least | Yes, his own idea |

**No:** your best savings this month (tips with an amount: he saw them drawn; the amounts are small, hard to interpret, and odd next to a month that cost more), where the money goes (categories), spending per supermarket, a graph of what is cheaper elsewhere (basket optimization does that work), big or small packs, cost in a year,
discounts, shopping trips. **Budget:** a later phase of the app.

## Is it the same product? (his main concern)

Names on receipts can't be used for this. Tested with the six test receipts (two supermarkets, 194 different products):
- 92% of the money went to products with a real barcode. The barcode is the same in both shops, while the printed text was different for all 14 products that were bought in both.
- The same text can be several products (9 times), such as two sizes of a yoghurt with very different prices. So never compare by text alone.
- On normal receipts the AI read 121 of 122 barcodes right, and the check digit shows a wrong one.

The rule, **agreed with Panos on 29 December 2026**:
1. **Same barcode = same product.** The maker prints it on the pack, so it's the same in every supermarket. No question to the person.
2. **Sold by weight** (fruit, vegetables, meat, cheese from the counter): every shop has its own code (starts with 2), so the app asks "Is this the same product?" (canvas R26). Only when the person
   bought something like it in another shop before, once for each product. Same rule as "Is this right?" (R11): behind a tap on the line, never by itself. Six receipts would give 4 questions.
   In the same shop nothing is asked: its code stays the same there. Compared by price for a kilo.
3. **Another brand, or a shop's own brand, is another product.** Not compared. "A similar one is cheaper" could be a later idea, shown as something else.
4. Not sure, or no answer: no comparison. Everything else keeps working.

## Known limits

- Average price or last price: no real difference. For one receipt the known products were guessed 2% too high with the average, 3% with the last price. But only 16 of its 26 products had been
  bought before, so the expected cost must say how many items it knows.
- Basket optimization needs prices from more than one shop. With only their own receipts, half of the regular products had a price in both shops, and the saving on those was about 3%.
- **Prices from other households' receipts: yes** (Panos, 29 December 2026: "the more the better"). Only product, shop, price and date; never who bought it. The line in the privacy text is in `privacy-with-receipts.html`.
  Prices belong to their receipt: when a receipt or household is deleted, its prices are gone too.
  The government's e-kalathi prices could be added later.
- Not known yet: do other supermarkets print barcodes? Only Sklavenitis and Alphamega were seen. Receipts from others: later (Panos).

## One rule in the whole app: cost and price (Panos, 30 December 2026)

- **A cost is what was paid**, after every discount.
- **A price is the normal price of one piece or kilo**, without any discount ("P" on the Receipts screens). Discounts come and go and don't show the real price.
- **Discount** is everything below the normal price, whatever the reason: an offer, a card, a personal discount. It only shows next to a cost, never in a price or a price chart.

Why: with discounts in the prices, a yogurt that went from €3.80 to €3.95 was shown as "Cheaper 8%", and a ham that got 8% more expensive wasn't shown at all. In the four test receipts of Sklavenitis every line has 7% off.

## The screens (confirmed by Panos on 30 December 2026)

In `mockups/`: A1 `An-Main` Analytics. A2 `An-Less` after a tap on November. A3 `An-Why` Monthly comparison, all closed. A4 `An-WhyOpen` one open. A5 `An-WhyLess` a month that cost less. A6 `An-Prices` Price changes.
A7 `An-Product` one product. A8 `An-First` after the first receipt. The household in them is made up. How every number is worked out: `analytics-calc.js` (reference with comments, not part of the app).
Still to draw: signed out, no receipts yet, no internet.

- **A1 is the first thing people see: as clean and tidy as possible.**
- **A tap on a bar chooses the month.** That bar gets the strong colour, and everything on all Analytics pages is about that month. No other filter.
- **Total**: compared with the average month ("€8.32 more than usual"). At its right a box: "AVG" and under it the average month.
- **Chart**: six months, very light grid lines, a line under the bars, the average only as a dotted line, without amount or legend.
- **A list that opens on the same page** (Cost by Product, the two groups of A6, Unplanned purchases): "Show all (n)" with an arrow down, then "Show less" with an arrow up, which goes back to the title of the list. An arrow to the right always means another page.
- **Price changes** on A1: 4 products, only the name and the %, then "Show all (n)". A6: "More expensive" and "Cheaper", 5 products in each, then "Show all (n)".
- **Cost by Product**: 5 products with Cost and Qty, lines between the columns, both in normal weight and centred under their title. Under it how much of the month they are (not when the list is open), then "Show all (n)". No average price, no bars: it looked squeezed.
- **Monthly comparison** compares with the month before, not with the average. At the top: both months and the difference. Then the parts, the one that explains most first, all closed at the start; a tap opens one.
  - You bought more / less · Higher / Lower prices · More / Fewer discounts · Different products. A part without products isn't shown.
  - A product says "+1", not "2 instead of 1". No text under the names of the parts. 5 products; with more, 4 and "Other products".
  - What went the other way is one row at the end: "From products bought less" / "bought more", "From products with lower prices" / "with higher prices", "From products with more discount" / "with less discount".
  - A month can be more than usual, but less than the month before. That's fine: the two months are at the top.
- **One product**: the price chart has no amounts in it. The highest dot is red, the lowest green, the usual price a dotted line. The boxes under it (Last, Usual, Lowest, Highest) have the colour of their dot and the amount.
  "prices without disc." under the name. In each supermarket: the newest price of each, the cheapest first, also when yours is cheaper; "from you" / "from other user". "Bought in December": Quantity, Cost, Discount (only when there is one).

**Rules behind it**
- Average month = the average of the full months in the chart. The month that is still running isn't in it; while it runs and is below the average, the text says "so far".
- Monthly comparison of the month that is still running: the same days of both months.
- The parts add up to the difference, to the cent. Prices: today's quantity at today's normal price, against last month's. Discounts: last month's minus this month's. More or less: the rest. These three only for products bought in both months.
  Different products: what the new ones cost, minus what those that were only bought the month before cost.
- Usual price = the average before the chosen month, at most 12 months back. Changes under 2% aren't listed.
- Highest and lowest are those of the six months in the chart. Of equal prices the newest one gets the colour. Always the same price: no red or green.
- Monthly comparison shows after two full months, Price changes when a product is bought again.
- Shared prices are normal prices, like everything else.

## Linking a product to an item in the list (confirmed: A11 `An-Which`, A12 `An-Pick`, A13 `An-Link`)

The list says "Milk", the receipt says "Fresh milk 2 L". Expected cost and Unplanned purchases only work when the app knows that these belong together.
- The app links each product to an item in the household's list when it reads a receipt. One item can have several products.
- Not sure: it asks once, behind the same yellow "Unclear" label as the other questions, and remembers the answer for the household. A11: one or two items the app thinks of, "Another item" and "Not in my list".
  - "Another item" opens the list (A12): search, first the category of the product, and "Add “Bread rolls” to my list", which makes the item (count 0) and links it.
  - "Not in my list": the app never asks again for this product. It counts in all costs, but not in Expected cost. 
  - **People can always link or change it themselves** (Panos asked for this): "Item in your list" in Edit product (A13), also after "Not in my list". One change counts for the product on every receipt, old and new.
    Proposed, waits for his OK: the same row at the bottom of the product page (A16), because after weeks nobody looks for the receipt.
- Tested by hand on three real receipts: with linking the app knew a price for 16 of 18, 22 of 24 and 18 of 22 items; looking only for the exact same product 8, 12 and 13. How often the AI is unsure isn't known yet.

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
- Needs something new in the data: when an item left the Basket, because Finish shopping sets the counts to 0. To decide when building; ask Panos first (data rules).

## Basket optimization (A17 to A20, wait for his choice)

- Panos chose option a: which **one** supermarket is cheapest for the whole Basket. Not: how to split it between two.
- A card on the Expected cost page: the supermarkets, cheapest first, how much more the others are, and "for 9 of 13 items". "Compare items" opens a table with every item, the cheapest in green.
- **Only items with a price in every supermarket shown count**, or the totals can't be compared. The same product only (see the rule above): each shop's own bread isn't compared.
- Rules, not confirmed one by one: a price is at most 3 months old; at least 5 items, or the card isn't shown; at most 3 supermarkets, the ones with the most prices, always with the person's own.
- **The question: normal prices only (A17, A18), or with a discount the person always gets (A19, A20)?** It changes the answer. 13 products bought in both shops: Sklavenitis €44.68, Alphamega €44.43, but €41.55 at Sklavenitis with the
  7% that is on every line of all four receipts. A discount on every line isn't an offer that comes and goes. If yes: the app sees it on the receipts, asks once, and uses it only here. Everywhere else prices stay normal prices.
- Known limit: with only their own receipts few products can be compared (on four receipts 9 of 23, 6 of 26, 6 of 20 and 3 of 11). It gets useful when more people add receipts.

## Not designed yet

The screens for signed out, no receipts yet and no internet.
