# Analytics — what is decided so far

Started with Panos on 29 December 2026. **Fourth version drawn (A1 to A11 on the canvas), waiting for his choice for the product page. Nothing to build yet.** Purpose: people save money through insight into their own purchases. Every graph has to help with that.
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

## Fourth version (drawn 30 December 2026, waiting for his choice)

A1 Analytics. A2 The same after a tap on November. A3 Monthly comparison, all parts closed. A4 One part open. A5 A month that cost less. A6 All price changes. A7 One product.
The same product page three times, for him to choose: A8 as it is now, A9 calmer (no amounts in the chart; Last, Usual, Lowest and Highest in boxes with the colour of their dot), A10 calmer and only with normal prices. A11 After the first receipt.
Signed out and no receipts at all come after he agrees on these.

**Decided by Panos**
- A1 is the first thing people see: as clean and tidy as possible.
- **A tap on a bar chooses the month.** That bar gets the strong colour, and everything on all Analytics pages is about that month. No other filter.
- Total: compared with the average month ("€8.32 more than usual"). At its right a box: "AVG" and under it the average month. Chart: very light grid lines, a line under the bars, the average only as a dotted line: no amount, no legend.
- **Monthly comparison** (the link, and the title of its page) compares with the month before, not with the average. At the top: both months and the difference. Then three parts, the one that explains most first, all closed at the start; a tap opens one.
  A product says "+1", not "2 instead of 1". No text under the names of the parts. Seeming to disagree with "than usual" (more than usual, but less than last month) is fine: the two months are at the top.
  What went the other way is one row at the end: "From products bought less" / "bought more", "From products with lower prices" / "with higher prices".
- **Price changes** compare the usual price with the price the last time you bought it. Two groups without a count; 5 products in each, then "Show all (n)". Only the name and the %.
- **Cost by Product**: 5 products with Cost and Qty, lines between the columns, no bars and no average price (it made everything look squeezed), how much of the month they are, then "Show all (n)".
- **One product** (A7; he expects it to look messy with all four prices, see A8 to A10): the price chart has the same lines, with the usual price in bold on the left. The highest dot and its price are red, the lowest green. Last, Usual and Lowest share the whole width.
- **One word for everything below the original price: "(disc.)"**, whatever the reason (an offer, a card, a personal discount), in the chart and under it. "Discount" where there is room, as on the Receipts screens.
  Every supermarket is shown, also when yours is cheaper. "from you" / "from other user". Bought in the chosen month.

**Rules behind it, not confirmed one by one** (worked out in `calc.js` of the drawings; it comes into this folder after his OK)
- Average month = the average of the full months in the chart. The month that is still running isn't in it; while it runs and is below the average, the text says "so far".
- Monthly comparison of the month that is still running: the same days of both months.
- The three parts add up to the difference, to the cent. Prices: what today's quantity costs more or less than at last month's price paid. More or less: the rest, for products bought in both months.
  Different products: new ones, minus those that were only bought the month before.
- **Price = what you paid for one piece or kilo, after every discount.** "(disc.)" when that is less than the original price ("P" on the Receipts screens). So Last, Usual, Lowest, the chart, and the % in Price changes all mean the same.
- Usual price = the average paid before the chosen month, at most 12 months back. Changes under 2% aren't listed.
- A product isn't listed as more expensive when only its discount ended (its original price rose less than 2%). Otherwise everything that was once on offer looks more expensive afterwards.
- Highest and lowest are those of the six months in the chart, so "Lowest" is the green dot. Of equal prices the newest one. Always the same price: no red or green. The last price is also written in the chart, unless it would cover another one.
- The four test receipts of Sklavenitis have 7% off every line, so on such receipts every price says "(disc.)". Panos knows this.
- **In each supermarket: normal prices only, also your own** ("without disc." next to the title). Panos, 30 December: discounts come and go and don't show the real price. The newest price of each, the cheapest first, with its date.
- **Asked: also use normal prices in Price changes and on the whole product page (A10)?** The same reason counts there. Example: a yogurt went from €3.80 to €3.95, but with a discount it says "Cheaper 8%". If yes: costs are always what was paid,
  prices are always the normal price, the discount is a row under "Bought in December", "(disc.)" isn't needed in the chart, and the rule about a discount that ended goes away.
- Monthly comparison shows after two full months, Price changes when a product is bought again.
