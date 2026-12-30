// Analytics: how every number is worked out. Amounts are whole cents. A month is a number: 0 = the first month we have.
//
// One rule in the whole app:
//   A cost is always what was paid, after every discount.
//   A price is always the normal price of one piece or kilo, without any discount. Discounts come and go; they don't show the real price.
//
// product = { name, kg, months: { [month]: { quantity, cost, discount, price } } }
//   cost + discount = the normal price of everything bought in that month
//   price           = the normal price the last time it was bought in that month ("P" on the Receipts screens)
// Only receipts with state "ready" count.

const sum = list => list.reduce((total, n) => total + n, 0);
const costOf = (products, month) => sum(products.map(p => p.months[month]?.cost ?? 0));

// The printed total is the truth, also when not every product could be read (R17 of Receipts).
// unread = { [month]: [{ receipt, cost }] }: the printed total minus the products that were read, for every incomplete receipt.
// The total of a month is always products + unread.
const totalOf = (products, month, unread = {}) => costOf(products, month) + sum((unread[month] ?? []).map(r => r.cost));

// The usual month: the average of the full months. The month that is still running isn't in it.
const averageMonth = (products, fullMonths) => Math.round(sum(fullMonths.map(m => costOf(products, m))) / fullMonths.length);

// The usual price: the average before this month, at most 12 months back
function usualPrice(product, month) {
  const before = Object.entries(product.months).filter(([m]) => m < month && m >= month - 12).map(([, x]) => x.price);
  return before.length ? Math.round(sum(before) / before.length) : null;
}

// The months in the price chart (six), with the highest and the lowest price. Of equal prices, the newest one.
// Always the same price: there is no highest or lowest.
function priceHistory(product, month) {
  const points = Object.entries(product.months).filter(([m]) => m <= month && m > month - 6).map(([m, x]) => ({ month: Number(m), price: x.price }));
  const find = better => points.reduce((best, x) => (better(x.price, best.price) ? x : best));
  const highest = find((a, b) => a >= b), lowest = find((a, b) => a <= b);
  return { points, lowest, highest, same: highest.price === lowest.price };
}

// Usual price against the last price in this month. Under 2% is left out.
function priceChanges(products, month) {
  return products.flatMap(product => {
    const usual = product.months[month] && usualPrice(product, month);
    if (!usual) return [];
    const change = (product.months[month].price - usual) / usual;
    return Math.abs(change) < 0.02 ? [] : [{ product, percent: Math.round(change * 100), size: Math.abs(change) }];
  }).sort((a, b) => b.size - a.size);
}

const costByProduct = (products, month) => products.filter(p => p.months[month])
  .map(product => ({ product, ...product.months[month] }))
  .sort((a, b) => b.cost - a.cost);

// Why a month cost more or less than the month before. The parts always add up to the difference, to the cent.
// Here every month is a whole month. For the month that is still running, the app compares the same days of both months.
function explain(products, month, unread = {}) {
  const parts = { price: [], quantity: [], discount: [], other: [], unread: [] };
  const normal = x => (x.cost + x.discount) / x.quantity;               // the normal price of one piece or kilo in that month
  for (const product of products) {
    const now = product.months[month];
    const before = product.months[month - 1];
    if (now && before) {
      const byPrice = Math.round((normal(now) - normal(before)) * now.quantity);   // the normal price changed
      const byDiscount = before.discount - now.discount;                           // more discount = a lower cost
      const byQuantity = now.cost - before.cost - byPrice - byDiscount;            // the rest: a bigger or smaller quantity
      if (byPrice) parts.price.push({ product, cost: byPrice, quantity: now.quantity, each: Math.round(normal(now) - normal(before)) });
      if (byDiscount) parts.discount.push({ product, cost: byDiscount });
      if (byQuantity) parts.quantity.push({ product, cost: byQuantity, quantity: Math.round((now.quantity - before.quantity) * 1000) / 1000 });
    } else if (now || before) parts.other.push({ product, cost: now ? now.cost : -before.cost, isNew: !!now });
  }
  // Receipts of the month before count the other way round
  parts.unread = [...(unread[month] ?? []), ...(unread[month - 1] ?? []).map(r => ({ ...r, cost: -r.cost }))];
  const difference = totalOf(products, month, unread) - totalOf(products, month - 1, unread);
  const way = difference < 0 ? -1 : 1;
  // First what explains most of the difference; last what went the other way. The products in a part follow the same order.
  const inOrder = (list, direction) => list.sort((a, b) => direction * (b.cost - a.cost));
  const blocks = Object.entries(parts).filter(([, rows]) => rows.length).map(([kind, rows]) => {
    const cost = sum(rows.map(r => r.cost));
    return { kind, cost, rows: inOrder(rows, cost < 0 ? -1 : 1) };
  });
  return { difference, blocks: inOrder(blocks, way) };
}

// Expected cost of the Basket. item = { name, count, product, usual }: product = the last one bought for this item (null = no price yet),
// usual = how many kilos they usually buy at once. For things sold by weight the count says nothing: "1 Tomatoes" isn't one kilo.
// Normal prices, so discounts never make it look cheaper than it will be.
function expectedCost(basket, month) {
  // The last time it was bought, also when that was months ago
  const lastPrice = product => product.months[Math.max(...Object.keys(product.months).filter(m => m <= month))].price;
  const known = basket.filter(i => i.product).map(i => {
    const quantity = i.product.kg ? i.usual : i.count, price = lastPrice(i.product);
    return { ...i, quantity, price, cost: Math.round(quantity * price) };
  }).sort((a, b) => b.cost - a.cost);
  return { known, unknown: basket.filter(i => !known.some(k => k.name === i.name)), cost: sum(known.map(i => i.cost)) };
}

// What was bought without being in the Basket that day. wasPlanned says that for a product in a month.
const notInBasket = (products, month, wasPlanned) => costByProduct(products, month).filter(r => !wasPlanned(r.product, month));
