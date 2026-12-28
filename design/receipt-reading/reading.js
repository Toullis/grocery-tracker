// Works with the answer of the AI that reads receipts (see PROMPT.md). Reference for the Edge Function: the app doesn't load this file.
// One question for the whole receipt:  const receipt = fromRows(answer); receipt.lines = combine(receipt.lines);
// A long receipt, read in groups:      const receipt = joinPhotos(answers.map(fromRows));
// Then compare the sum of `paid` with printed_total, and the number of items with printed_items (a weighed line counts as 1).

const CATEGORIES = ['fruit_veg', 'bakery', 'dairy_coldcuts', 'meat_fish', 'frozen', 'pantry', 'breakfast', 'snacks', 'coffee_tea', 'drinks', 'alcohol', 'household', 'personal_care', 'baby', 'pets', 'other'];

// The last digit of a barcode follows from the others, so a misread barcode shows itself
const goodBarcode = code => {
  if (!/^(\d{8}|\d{13})$/.test(code)) return false;
  const digits = [...code].reverse().map(Number);
  return digits.reduce((sum, digit, i) => sum + digit * (i % 2 ? 3 : 1), 0) % 10 === 0;
};

const plain = text => String(text).toUpperCase().replace(/[^\p{L}\p{N}]/gu, '');

// How much two texts look alike, from 0 to 1: the share of letter pairs they have in common
function alike(a, b) {
  const pairs = text => Array.from({ length: Math.max(0, text.length - 1) }, (_, i) => text.slice(i, i + 2));
  const left = pairs(plain(a));
  const right = pairs(plain(b));
  const total = left.length + right.length;
  let same = 0;
  for (const pair of left) {
    const i = right.indexOf(pair);
    if (i >= 0) { same += 1; right.splice(i, 1); }
  }
  return total ? 2 * same / total : 0;
}

// Are these the same printed line, seen on two photos? 0 = no
function sameLine(a, b) {
  const amounts = Math.abs(a.paid - b.paid) < 0.005 && Math.abs(a.quantity - b.quantity) < 0.0005;
  const codes = goodBarcode(a.barcode) && goodBarcode(b.barcode);
  if (codes && a.barcode === b.barcode) return amounts ? 3 : 1;
  if (!amounts) return 0;
  const text = alike(a.printed, b.printed);
  // Two good but different barcodes are mostly two products. Or one is misread: then only the lines around it can tell.
  if (codes) return text >= 0.8 ? 0.5 : 0;
  return text >= 0.6 ? 2 : 0;
}

// Lay two parts over each other: the end of one over the start of the other, or one inside the other.
// A line that only one of them has, in the middle, costs a point.
function overlap(above, below) {
  const rows = above.length;
  const columns = below.length;
  const score = Array.from({ length: rows + 1 }, () => new Array(columns + 1).fill(0));
  for (let i = 1; i <= rows; i++) {
    for (let j = 1; j <= columns; j++) {
      const same = sameLine(above[i - 1], below[j - 1]);
      score[i][j] = Math.max(same ? score[i - 1][j - 1] + same : -Infinity, score[i - 1][j] - 1, score[i][j - 1] - 1);
    }
  }
  let best = { score: 0, i: rows, j: 0 };
  for (let i = 0; i <= rows; i++) if (score[i][columns] > best.score) best = { score: score[i][columns], i, j: columns };
  for (let j = 0; j <= columns; j++) if (score[rows][j] > best.score) best = { score: score[rows][j], i: rows, j };
  const pairs = [];
  let { i, j } = best;
  while (i > 0 && j > 0) {
    const same = sameLine(above[i - 1], below[j - 1]);
    if (same && score[i][j] === score[i - 1][j - 1] + same) pairs.unshift([--i, --j]);
    else if (score[i][j] === score[i - 1][j] - 1) i -= 1;
    else j -= 1;
  }
  return { score: best.score, pairs };
}

// The better reading of the same line: with a good barcode, and with amounts that add up
const quality = line => (goodBarcode(line.barcode) ? 2 : 0) + (Math.abs(line.quantity * line.price - line.discount - line.paid) < 0.015 ? 2 : 0) + (line.edge ? 0 : 1);

function merge(above, below, pairs) {
  const [firstA, firstB] = pairs[0];
  const [lastA, lastB] = pairs[pairs.length - 1];
  // Before and after the overlap one part goes on; the other can only have a cut-off line there
  const outside = (a, b) => a.length && b.length ? (a.filter(line => !line.edge).length >= b.filter(line => !line.edge).length ? a : b) : a.length ? a : b;
  const joined = [...outside(above.slice(0, firstA), below.slice(0, firstB))];
  pairs.forEach(([a, b], n) => {
    if (n) {
      const [beforeA, beforeB] = pairs[n - 1];
      joined.push(...above.slice(beforeA + 1, a).filter(line => !line.edge), ...below.slice(beforeB + 1, b).filter(line => !line.edge));
    }
    const line = quality(below[b]) > quality(above[a]) ? below[b] : above[a];
    joined.push({ ...line, edge: above[a].edge && below[b].edge });
  });
  return [...joined, ...outside(above.slice(lastA + 1), below.slice(lastB + 1))];
}

const mostSeen = values => {
  const seen = values.filter(Boolean);
  return seen.sort((a, b) => seen.filter(value => value === b).length - seen.filter(value => value === a).length)[0];
};

// "barcode|printed|name|category|unit|quantity|price|amount|discount|sure" -> a line. What is paid is worked out here, not by the AI.
function fromRows({ rows, ...receipt }) {
  const amount = value => Math.abs(parseFloat(String(value).replace(',', '.').replace(/[^\d.-]/g, ''))) || 0;
  const lines = [];
  let broken = 0;
  for (const row of rows) {
    const parts = String(row).split('|').map(part => part.trim());
    if (parts.length !== 10) { broken += 1; continue; }
    const [barcode, printed, name, category, unit, quantity, price, total, discount, sure] = parts;
    const line = { barcode, printed, name, category: CATEGORIES.includes(category) ? category : 'other', unit: unit === 'kg' ? 'kg' : 'pcs', quantity: amount(quantity) || 1, price: amount(price), discount: amount(discount), sure: sure.toLowerCase() !== 'no' };
    line.paid = Math.round((amount(total) - line.discount) * 100) / 100;
    if (Math.abs(line.quantity * line.price - amount(total)) > 0.02) line.differs = true; // quantity, price and amount don't agree: one of them is misread
    lines.push(line);
  }
  return { ...receipt, broken, lines };
}

// Add up the lines of the same product. Every weighing stays its own line: the store counts it as an item.
function combine(all) {
  const lines = [];
  for (const { edge, ...line } of all) {
    const same = line.unit === 'pcs' && lines.find(other => other.unit === 'pcs' && Math.abs(other.price - line.price) < 0.005
      && (goodBarcode(line.barcode) && goodBarcode(other.barcode) ? other.barcode === line.barcode : plain(other.printed) === plain(line.printed)));
    if (!same) { lines.push({ ...line }); continue; }
    for (const amount of ['quantity', 'discount', 'paid']) same[amount] = Math.round((same[amount] + line[amount]) * 100) / 100;
    if (!goodBarcode(same.barcode)) same.barcode = line.barcode;
  }
  return lines;
}

function joinPhotos(photos) {
  let parts = photos.map(photo => photo.lines.map((line, i, all) => ({ ...line, barcode: String(line.barcode).replace(/\D/g, ''), edge: i === 0 || (i === all.length - 1 && !photo.printed_total) }))).filter(lines => lines.length);
  // Join the two parts that share most, again and again. So it doesn't matter in which order the photos were taken.
  for (;;) {
    let best = null;
    for (let a = 0; a < parts.length; a++) {
      for (let b = a + 1; b < parts.length; b++) {
        const found = overlap(parts[a], parts[b]);
        if (found.score >= 2 && (!best || found.score > best.score)) best = { ...found, a, b };
      }
    }
    if (!best) break;
    const joined = merge(parts[best.a], parts[best.b], best.pairs);
    parts = parts.filter((_, i) => i !== best.a && i !== best.b);
    parts.push(joined);
  }
  return {
    store: mostSeen(photos.map(photo => photo.store)) || '', date: mostSeen(photos.map(photo => photo.date)) || '', time: mostSeen(photos.map(photo => photo.time)) || '',
    printed_total: mostSeen(photos.map(photo => photo.printed_total)) || 0, printed_items: mostSeen(photos.map(photo => photo.printed_items)) || 0,
    separate_parts: parts.length, // more than 1: photos that don't overlap, so something can be missing between them
    lines: combine(parts.flat())
  };
}

export { fromRows, combine, joinPhotos, goodBarcode };
