# Analytics — what is decided so far

Started with Panos on 29 December 2026. **Second version drawn (A1 to A8 on the canvas), waiting for his OK. Nothing to build yet.** Purpose: people save money through insight into their own purchases. Every graph has to help with that.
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

## Second version (drawn 29 December 2026, waiting for his OK)

A1 Analytics. A2 The same after a tap on November. A3 Cost explanation, all parts closed. A4 One part open. A5 A month that cost less. A6 All price changes. A7 One product. A8 After the first receipt.
Signed out and no receipts at all come after he agrees on these.

**Decided by Panos**
- A1 is the first thing people see: as clean and tidy as possible.
- **A tap on a bar chooses the month.** That bar gets the strong colour, and everything on all Analytics pages is about that month. No other filter.
- Total: compared with the average month ("€8.32 more than usual"). Chart: grid lines, a line under the bars, the average as a dotted line with its amount at the right end, and "Average" under the chart.
- **Cost explanation** compares with the month before, not with the average. At the top: both months and the difference. Then three parts, the one that explains most first, all closed at the start; a tap opens one.
  A product says "+1", not "2 instead of 1".
- **Price changes** compare the usual price with the price the last time you bought it. Two groups without a count; 5 products in each, then "Show all (n)". Only the name and the %.
- **Cost by Product**: 5 products with Cost, Quantity and AVG (cost / quantity), how much of the month they are, then "Show all (n)".
- **One product**: the price chart has the same lines, with the usual price at the right end. Last, Usual and Lowest share the whole width. An offer says "(offer)", in the chart and under it.
  Every supermarket is shown, also when yours is cheaper. "from you" / "from other user". Bought in the chosen month.

**Rules behind it, not confirmed one by one**
- Average month = the average of the full months in the chart. The month that is still running isn't in it; while it runs and is below the average, the text says "so far".
- Cost explanation of the month that is still running: the same days of both months.
- The three parts add up to the difference, to the cent. Prices: what today's quantity costs more or less than at last month's price paid. More or less: the rest, for products bought in both months.
  Different products: new ones, minus those that were only bought the month before. In a part, what went the other way is one row: "But less of other products".
- Usual price = the average before the chosen month, at most 12 months back, without offers. Changes under 2% and products whose last price is an offer aren't listed.
- **An offer is a discount that only some products have.** The same % on (nearly) every line of a receipt is a personal discount, not an offer: in the test receipts of Sklavenitis every line had 7% off.
  Otherwise everything would say "(offer)". It counts in Cost and AVG. Prices (also the ones shared with others) are without it.
- In each supermarket: the newest price of each, the cheapest first, with its date.
- Cost explanation shows after two full months, Price changes when a product is bought again.
