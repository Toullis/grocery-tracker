// deno-lint-ignore-file no-explicit-any
// @ts-nocheck: the part that joins photos is plain JavaScript, the same as on the test page it was tested with
// Grocery Tracker · read-receipt
// The app calls this when the photos of a receipt are uploaded: { receipt: id }. It answers straight away (202) and goes on
// reading, so the person can close the app. The result goes into the database (supabase/009_receipts.sql), and the phone
// hears about it through live updates.
//   Up to 8 photos: one question to the AI with all photos.
//   More: first "in which order?", then groups of 5 photos at the same time. Every group is a call of this function to itself,
//   because Supabase stops everything after 150 seconds. The last group that is ready joins them.
//   Then, when there are products the app doesn't know yet: a question with only text, which item of the household's list each
//   one is ("Fresh milk 2 L" is "Milk"). Also a call of its own, so the receipt is on the screen already.
//
// Deploy with "Verify JWT" OFF: this function checks the sign-in itself, like delete-account.
// Secret to add: OPENROUTER_API_KEY. (SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are built in.)

import { createClient } from 'npm:@supabase/supabase-js@2';
import { Buffer } from 'node:buffer';

// Limit the key's credit at OpenRouter, so a mistake can never cost more than that.

// The AI. Through OpenRouter and not directly at Mistral: this model is still a preview, and Mistral may train its AI with
// everything a preview gets (its Commercial Terms, 4.3). OpenRouter has a route where nothing is kept: zdr = zero data retention.
// When the model is final: look at the terms again. Another model = another name here, then run the test receipts again.
const AI_URL = Deno.env.get('AI_URL') || 'https://openrouter.ai/api/v1/chat/completions';
const MODEL = 'mistralai/mistral-5-flash';
const PRIVATE = { data_collection: 'deny', zdr: true };

const LONG = 8;                // more photos than this: in groups
const GROUP = 5;               // photos in a group; the last one of a group is also the first one of the next
const MAX_A_DAY = 10;          // receipts in a day for one household or person: every reading costs money. The app shows this number
const STOP_AFTER = 140_000;    // Supabase stops at 150 seconds; ours comes first, so the app gets an answer
const RETRY_BEFORE = 50_000;   // a second try only if there is time for it

const URL_SELF = `${Deno.env.get('SUPABASE_URL')}/functions/v1/read-receipt`;
const SERVICE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS'
};

const reply = (status: number, body: Record<string, unknown>) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, 'Content-Type': 'application/json' } });

const admin = createClient(Deno.env.get('SUPABASE_URL')!, SERVICE_KEY, { auth: { persistSession: false, autoRefreshToken: false } });

// Every database function throws when it fails, so no step can go wrong without being noticed
async function db(name: string, values: Record<string, unknown>) {
  const { data, error } = await admin.rpc(name, values);
  if (error) throw new Error(error.message);
  return data;
}

Deno.serve(async request => {
  if (request.method === 'OPTIONS') return new Response('ok', { headers: CORS });
  if (request.method !== 'POST') return reply(405, { error: 'POST only' });
  const started = Date.now();
  const token = (request.headers.get('Authorization') || '').replace(/^Bearer\s+/i, '');
  const body = await request.json().catch(() => ({}));

  // A group of a long receipt, or the links: only this function itself knows the service key
  if (token && token === SERVICE_KEY && body.group) {
    goOn(readGroup(body, started), body);
    return reply(202, { reading: true });
  }

  // Links that go wrong do no harm: the receipt is saved already, and the app looks again the next time
  if (token && token === SERVICE_KEY && body.link) {
    const work = linkProducts(body, started).catch(problem => console.error('Links', body.receipt, problem.message));
    (globalThis as any).EdgeRuntime?.waitUntil(work);
    return reply(202, { linking: true });
  }

  const { data: { user }, error } = token ? await admin.auth.getUser(token) : { data: { user: null }, error: null };
  if (error || !user) return reply(401, { error: 'Not signed in' });
  if (!/^[0-9a-f-]{36}$/i.test(String(body.receipt))) return reply(400, { error: 'Which receipt?' });

  let job;
  try {
    job = await db('start_reading', { p_receipt: body.receipt, p_user: user.id, p_limit: MAX_A_DAY });
  } catch (problem) {
    const status = { 'Not found': 404, 'Already reading': 409, 'Too many today': 429 }[problem.message] || 500;
    if (status === 500) console.error('Not started:', problem.message);
    return reply(status, { error: status === 500 ? 'Not started' : problem.message });
  }
  const task = { receipt: body.receipt, reading: job.reading, photos: job.photos };
  goOn(task.photos.length > LONG ? startGroups(task, started) : readAll(task, started), task);
  return reply(202, { reading: true });
});

// Goes on after the answer was sent. Whatever goes wrong, the receipt never stays on "reading".
function goOn(work: Promise<unknown>, task: any) {
  const safe = work.catch(async problem => {
    console.error('Receipt', task.receipt, problem.message);
    const reason = problem.reason || 'failed';
    await db('note_reading', { p_reading: task.reading, p_cost: 0, p_result: reason }).catch(() => {});
    await db('fail_reading', { p_receipt: task.receipt, p_reading: task.reading, p_reason: reason }).catch(e => console.error(e.message));
  });
  (globalThis as any).EdgeRuntime?.waitUntil(safe);
}

// reason: what the app can say about it. too_slow | no_receipt (nothing to read in the photos) | failed
const stop = (reason: string, message = reason) => Object.assign(new Error(message), { reason });

/* ---------- Reading ---------- */

async function readAll(task: any, started: number) {
  const receipt = fromRows(await askAI(task, await question(task.photos), ROWS, started));
  receipt.lines = combine(receipt.lines);
  await save(task, receipt);
}

async function startGroups(task: any, started: number) {
  const photos = await inOrder(task, started);
  const groups: string[][] = [];
  for (let i = 0; i < photos.length - 1; i += GROUP - 1) groups.push(photos.slice(i, i + GROUP));
  const answers = await Promise.all(groups.map((group, i) => fetch(URL_SELF, {
    method: 'POST',
    headers: { Authorization: `Bearer ${SERVICE_KEY}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ receipt: task.receipt, reading: task.reading, photos: group, all: photos, group: i + 1, groups: groups.length })
  })));
  if (answers.some(answer => answer.status !== 202)) throw stop('failed', 'A group was not started');
}

async function readGroup(task: any, started: number) {
  const answer = await askAI(task, await question(task.photos, true), ROWS, started);
  const answers = await db('finish_part', {
    p_receipt: task.receipt, p_reading: task.reading, p_part: task.group, p_parts: task.groups, p_answer: answer
  });
  if (answers) await save({ ...task, photos: task.all }, joinPhotos(answers.map(fromRows)));
}

// Which photo comes first? Photos from the gallery can be in any order. The small copies are enough for this.
// Without a good answer the order stays as it is: then the lines won't add up, and the app says so.
async function inOrder(task: any, started: number) {
  const count = task.photos.length;
  const content: any[] = [{ type: 'text', text: `These ${count} photos show parts of one receipt, and the parts overlap. In which order do they come, from the top of the receipt to the bottom? Look at the first and the last product of every photo. Answer with JSON only: {"order": [the numbers of the photos]}` }];
  const pictures = await Promise.all(task.photos.map((path: string) => picture(path, true)));
  pictures.forEach((photo, i) => content.push({ type: 'text', text: `Photo ${i + 1}` }, photo));
  const { order } = await askAI(task, content, ORDER, started);
  const found = order.map((n: number) => task.photos[n - 1]).filter(Boolean);
  return new Set(found).size === count && found.length === count ? found : task.photos;
}

async function question(photos: string[], part = false) {
  const text = [PROMPT, part ? PART : '', FORMAT].filter(Boolean).join('\n\n');
  return [{ type: 'text', text }, ...await Promise.all(photos.map(path => picture(path)))];
}

const smallCopy = (path: string) => path.replace(/\.jpg$/, '-small.jpg');

// After a receipt is complete only the small copy is left, so the other one is the second choice
async function picture(path: string, small = false) {
  const names = small ? [smallCopy(path), path] : [path, smallCopy(path)];
  for (const name of names) {
    const { data } = await admin.storage.from('receipts').download(name);
    if (data) return { type: 'image_url', image_url: { url: `data:image/jpeg;base64,${Buffer.from(await data.arrayBuffer()).toString('base64')}` } };
  }
  throw stop('failed', `Photo not found: ${path}`);
}

async function askAI(task: any, content: any[], form: any, started: number, again = true): Promise<any> {
  const left = STOP_AFTER - (Date.now() - started);
  try {
    const response = await fetch(AI_URL, {
      method: 'POST',
      headers: { Authorization: `Bearer ${Deno.env.get('OPENROUTER_API_KEY')}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({
        model: MODEL,
        messages: [{ role: 'user', content }],
        max_tokens: 64000,              // its thinking counts too; half of this was once not enough
        reasoning: { effort: 'low' },   // the least it can do
        provider: PRIVATE,
        response_format: { type: 'json_schema', json_schema: { name: 'receipt', strict: true, schema: form } }
      }),
      signal: AbortSignal.timeout(Math.max(1000, left))
    });
    const answer = await response.json();
    await db('note_reading', { p_reading: task.reading, p_cost: answer.usage?.cost ?? 0, p_result: null });
    const problem = answer.error || answer.choices?.[0]?.error;
    if (problem || !response.ok) throw new Error(`AI: ${response.status} ${problem?.message || ''}`);
    const text = answer.choices[0].message.content || '';
    return JSON.parse(text.slice(text.indexOf('{'), text.lastIndexOf('}') + 1));
  } catch (problem) {
    if (problem.name === 'TimeoutError') throw stop('too_slow');
    if (!again || Date.now() - started > RETRY_BEFORE) throw problem;
    console.error('Second try:', problem.message);
    await new Promise(done => setTimeout(done, 3000));
    return askAI(task, content, form, started, false);
  }
}

/* ---------- Saving ---------- */

async function save(task: any, receipt: any) {
  if (!receipt.lines.length) throw stop('no_receipt');
  const lines = receipt.lines.map((line: any) => ({
    barcode: line.barcode, printed: line.printed, name: (line.name || line.printed || 'Unknown product').slice(0, 100), category: line.category,
    unit: line.unit, quantity: line.quantity, price: line.price, discount: line.discount, paid: line.paid, sure: line.sure && !!line.name
  }));
  const head = {
    store: shopName(receipt.store),
    date: goodDate(receipt.date),
    time: /^([01]\d|2[0-3]):[0-5]\d/.exec(receipt.time || '')?.[0] || null,
    total: receipt.printed_total > 0 ? Math.round(receipt.printed_total * 100) / 100 : null,
    items: receipt.printed_items > 0 ? Math.round(receipt.printed_items) : null
  };
  const result = await db('save_receipt', { p_receipt: task.receipt, p_reading: task.reading, p_head: head, p_lines: lines });
  if (!result) return; // deleted, or read again meanwhile
  await db('note_reading', { p_reading: task.reading, p_cost: 0, p_result: result.complete ? 'complete' : 'incomplete' });
  // Complete: the large photos aren't needed for a second reading any more. The small copies stay, and they are easy to read.
  if (result.complete) await removeLarge(task.photos);
  await fetch(URL_SELF, {
    method: 'POST',
    headers: { Authorization: `Bearer ${SERVICE_KEY}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ link: true, receipt: task.receipt, reading: task.reading })
  }).catch(problem => console.error('Links not started:', problem.message));
}

/* ---------- Which item of the list is it? ---------- */

async function linkProducts(task: any, started: number) {
  const job = await db('products_to_link', { p_receipt: task.receipt });
  if (!job) return; // the app knows all products already, or the list is empty
  const { rows } = await askAI(task, [{ type: 'text', text: LINK(job.items, job.products) }], LINKS, started);
  const links = new Map(); // by product, because an answer can hold the same one twice
  for (const row of rows) {
    const [product, first, second, sure, ...more] = String(row).split('|').map(part => part.trim());
    const key = job.products[Number(product) - 1]?.key;
    const items = [...new Set([first, second].map(n => job.items[Number(n) - 1]?.id).filter(Boolean))];
    if (key && items.length && sure && !more.length) links.set(key, { key, items, sure: sure.toLowerCase() === 'yes' });
  }
  if (links.size) await db('save_links', { p_receipt: task.receipt, p_links: [...links.values()] });
}

// Only when the small copy is really there: a receipt must never lose its photo
async function removeLarge(photos: string[]) {
  const folder = photos[0].split('/').slice(0, 2).join('/');
  const { data } = await admin.storage.from('receipts').list(folder, { limit: 100 });
  const names = new Set((data || []).map(file => `${folder}/${file.name}`));
  const large = photos.filter(path => names.has(path) && names.has(smallCopy(path)));
  if (!large.length) return;
  const { error } = await admin.storage.from('receipts').remove(large);
  if (error) console.error('Large photos not deleted:', error.message); // no harm: they only take space
}

// One name for each shop, or the month overview would count "Sklavenitis" and "Sklavenitis Cyprus" as two shops
// The same list is in the database (known_shop), for the prices that households share.
const SHOPS = ['Sklavenitis', 'Alphamega', 'Lidl', 'Metro', 'Papantoniou', 'Poplife', 'Athienitis'];
function shopName(value: string) {
  const name = String(value || '').trim().slice(0, 60);
  const letters = name.toLowerCase().replace(/[^a-z]/g, '');
  return SHOPS.find(shop => letters.startsWith(shop.toLowerCase())) || name || null;
}

// A misread date is worse than none: the app then asks for it. One day ahead is fine, because the server's clock is on UTC.
function goodDate(value: string) {
  const date = new Date(`${value}T12:00:00Z`);
  if (!/^\d{4}-\d\d-\d\d$/.test(value || '') || isNaN(+date) || date.toISOString().slice(0, 10) !== value) return null;
  const days = (Date.now() - +date) / 86_400_000;
  return days > -1.5 && days < 3650 ? value : null;
}

/* ---------- What the AI is asked ---------- */

const object = (properties: any) => ({ type: 'object', properties, required: Object.keys(properties), additionalProperties: false });
const text = { type: 'string' };
const ROWS = object({ store: text, date: text, time: text, printed_total: { type: 'number' }, printed_items: { type: 'integer' }, rows: { type: 'array', items: text } });
const ORDER = object({ order: { type: 'array', items: { type: 'integer' } } });

// Tested on 28 December 2026 with five real receipts, everything twice (CHANGES-FROM-CHAT.md, "AI test page"). Changed after that:
// ΟΔ/ΤΣΑ is a toothbrush, not toothpaste (30 December, not tested yet).
// Test it with real receipts again after every change: a small change can make other things worse.
const PROMPT = `You read photos of one supermarket receipt from Cyprus and list what was bought.

HOW TO READ
The photos show the receipt in parts. They can be in any order and they overlap: the end of one part is often the start of the next. Follow the receipt from top to bottom. Where two photos overlap, go on after the last product you already have, so that every printed product is in your list exactly once. A product that is printed twice on the receipt stays two rows.
Copy what is printed. Don't calculate and don't check totals: the app does that.
Read only the receipt. Ignore a table, a keyboard, a screen, a hand or another paper.
Leave empty what you can't see. Never guess a total, a number or a barcode.

NAMES
Give every product a short English name, the way a shopper would say it: brand, product, and the size only when it is clear. Examples: "Charalambides Christis yoghurt", "Johnson's bath foam", "Barilla linguine 500 g".
The printed text is often cut off or shortened. Work out the real product. Leave out letters and numbers you can't explain, such as "29X" or "16s".
Greek on receipts: ΑΦΡΟΝ = bath foam, ΜΑΛΑΚΤ = fabric softener, ΣΕΡΒ or ΣΕΡΒΙΕΤ = sanitary pads, ΧΑΡΤΟΜ = tissues, ΜΩΡΟΜΑΝ = baby wipes, ΡΟΦ.ΣΟ = hot chocolate, ΟΔ/ΤΣΑ = toothbrush, ΡΥΖΟΓΚ = rice cakes, ΕΛΑΙΟΛ = olive oil, ΣΑΚΟΥΛ = bags, ΕΝΤΑΜ = Edam cheese, ΕΙΣ. = imported, H/PRO = high protein, Χ/ΖΑΧ = no sugar, ΞΥ = vinegar. In Latin letters: AYGA = eggs, AMYGDALO = almonds, KANELLA = cinnamon, TYROPITAK = small cheese pies, LOUKANIKOP = sausage pies.
Brands: ΧΑΡ-ΚΡΙΣΤ or CHARAL/CHRISTIS = Charalambides Christis, LVQR = La Vache Qui Rit, ΧΡΥΣΟΔΑΛΙΑ or XRYSODALIA = Chrysodalia, SN/JACKS = Snack a Jacks, JS = Johnson's, NR = Neutro Roberts, ΜΠΑΡΜΠΑ ΣΤΑΘΗΣ or MPARMPA STATHIS = Barba Stathis (frozen vegetables), ΧΡΥΣΗ ΖΥΜΗ or XRYSH ZYMH = Chrysi Zymi (frozen pastry), OROS MAXAIRA = Oros Machairas (honey).
The VAT next to the price helps. 19% or C: never ordinary food, but cleaning, paper, cosmetics, soft drinks or alcohol. 0%, 5%, A or D: mostly food, also sanitary pads.

CATEGORIES
fruit_veg: fresh fruit, vegetables, salads, herbs
bakery: bread, pitta, tortillas, croissants
dairy_coldcuts: milk, yoghurt, eggs, all cheese, butter, ham, salami
meat_fish: fresh chicken, meat, mince, fish
frozen: frozen food, pizza, ice cream
pantry: pasta, rice, flour, tins, oils, sauces, spices, stock
breakfast: cereal, muesli, honey, jam, peanut butter
snacks: crisps, chocolate, biscuits, nuts, all bars, gum
coffee_tea: coffee, tea, hot chocolate
drinks: water, soft drinks, juice, iced tea
alcohol: wine, beer, spirits
household: cleaners, laundry, toilet paper, tissues, bags, foil
personal_care: shampoo, soap, toothpaste, deodorant, sanitary pads
baby: nappies, baby wipes, baby food
pets: pet food, litter
other: anything else

SURE
Say "no" when you aren't certain what the product is. An honest "no" is better than a wrong name.`;

const PART = 'These photos show only a part of the receipt; other photos show the rest. Leave out a product at the very top or bottom when its name or its amount is cut off.';

const FORMAT = `ANSWER
JSON only: {"store","date","time","printed_total","printed_items","rows"}
store: the supermarket's name in English letters. date: YYYY-MM-DD (printed as day/month/year). time: HH:MM. printed_total: the amount to pay (ΣΥΝΟΛΟ, Total). printed_items: the number of items sold (ΠΩΛΗΘΕΝΤΑ ΕΙΔΗ, Number of Items). Use "" or 0 for what isn't visible.
rows: one text for each printed product, with exactly these 10 parts and | between them:
barcode|printed|name|category|unit|quantity|price|amount|discount|sure
barcode: the number on the line above the product's name, or nothing. printed: the product text as printed. unit: pcs, or kg for weighed products. quantity: pieces or kilos. price: for one piece or one kilo. amount: the amount printed at the right, before discount. discount: what is taken off this product (a line such as ΕΚΠΤ. under it, or the negative amount under FROM ... TO ...), as a positive number, or 0. sure: yes or no.
Use a point in numbers. Example: 5292530008471|ΓΑΛΑ H/PRO.1L|High-protein milk 1 L|dairy_coldcuts|pcs|1|2.00|2.00|0.14|yes`;

// Tested on 30 December 2026 with one real receipt and three lists: English names, made-up names and Greek (CHANGES-FROM-CHAT.md,
// "Linking test page"). Test it again after every change, like the other one.
const LINKS = object({ rows: { type: 'array', items: text } });
const oneRow = (value: string) => String(value).replace(/[|\s]+/g, ' ').trim(); // | and new lines would break the rows
const LINK = (items: any[], products: any[]) => `A household keeps a grocery list. Link the products on their supermarket receipt from Cyprus to the items in that list.
An item is what they call something, whatever the brand, the size or the kind: "Milk" is every milk, also lactose-free milk. Items can be in English, in Greek or in the household's own words.
Choose the item that says it best: Philadelphia belongs to "Cream cheese" and not to "Cheese slices".
The English name is a translation and can be wrong. The printed text is what counts.
Say "no" for sure when you don't know what the product is, when two items fit equally well, or when no item is right but one or two are close enough that the household could mean them. Then give the best item, and the second one or 0.
Nothing is even close: write 0 and 0. Don't force it: a box of chocolates is not "Chocolate spread".

ITEMS (number|item)
${items.map((item, i) => `${i + 1}|${oneRow(item.name)}`).join('\n')}

PRODUCTS (number|name|as printed|category)
${products.map((product, i) => `${i + 1}|${[product.name, product.printed, product.category].map(oneRow).join('|')}`).join('\n')}

ANSWER
JSON only: {"rows"}: one text for each product, with exactly these 4 parts: product number|item number|second item number|sure
Example: 1|14|0|yes`;

/* ---------- From the AI's answer to the lines of the receipt ---------- */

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
