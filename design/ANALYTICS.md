# Analytics — what is decided so far

Started with Panos on 29 December 2026. **First version drawn (A1 to A6 on the canvas), waiting for his comments. Nothing to build yet.** Purpose: people save money through insight into their own purchases. Every graph has to help with that.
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
| Your best savings this month | What should we do now? Tips with an amount | Maybe: he wants to see how it works |

**No:** where the money goes (categories), spending per supermarket, a graph of what is cheaper elsewhere (basket optimization does that work), big or small packs, cost in a year,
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

## First version (drawn 29 December 2026, **not confirmed**)

A1 Analytics: spending per month, best savings, price changes, what cost you most. A2 Why did it cost more. A3 A tip with its sum. A4 All price changes. A5 One product. A6 After the first receipt.
Signed out, no receipts and "See all" of the products come after he agrees on these. Rules behind the drawings, also not confirmed:
- **The bars choose the month**: a tap on November shows November on the whole page. No other filter, except Month / Year at "What cost you most".
- **The month that is still running** says "so far" and is compared with the same days of the month before. Otherwise it always looks cheap.
- **Why** has three reasons that add up exactly: prices (new price − old price) × how many now; more of the same (how many now − then) × old price; different products (new − not bought again).
- **Price changes** compare the price before discount with the last time they bought it. Otherwise the end of every offer looks like a price rise. Price history shows what they really paid, with offers marked.
- **Usual price** = the price they paid most often in the last 12 months.
- **Tips**: at most 3, each worth at least €0.50 a month, only the same product (see the rule above), prices not older than 30 days. Nothing to say = the card isn't there.
