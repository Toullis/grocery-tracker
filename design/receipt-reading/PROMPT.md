# The prompt that reads receipts

"Prompt 2" of the AI test page, chosen on 28 December 2026 with **Mistral 5 Flash** (`mistralai/mistral-5-flash` at OpenRouter). Why, and the
results: `CHANGES-FROM-CHAT.md`, "AI test page". The code that works with the answer is `reading.js`, next to this file.

**How it was sent**: one user message with the text below, then all the photos of the receipt (JPEG, longest side 2000 px). Settings: `max_tokens` 64000
(thinking counts too), `reasoning.effort` `low` (it can't be switched off), a strict JSON form with `store, date, time, printed_total,
printed_items, rows` (`rows` is a list of texts), and `provider: { data_collection: 'deny', zdr: true }`.

## The text

```text
You read photos of one supermarket receipt from Cyprus and list what was bought.

HOW TO READ
The photos show the receipt in parts. They can be in any order and they overlap: the end of one part is often the start of the next. Follow the receipt from top to bottom. Where two photos overlap, go on after the last product you already have, so that every printed product is in your list exactly once. A product that is printed twice on the receipt stays two rows.
Copy what is printed. Don't calculate and don't check totals: the app does that.
Read only the receipt. Ignore a table, a keyboard, a screen, a hand or another paper.
Leave empty what you can't see. Never guess a total, a number or a barcode.

NAMES
Give every product a short English name, the way a shopper would say it: brand, product, and the size only when it is clear. Examples: "Charalambides Christis yoghurt", "Johnson's bath foam", "Barilla linguine 500 g".
The printed text is often cut off or shortened. Work out the real product. Leave out letters and numbers you can't explain, such as "29X" or "16s".
Greek on receipts: ΑΦΡΟΝ = bath foam, ΜΑΛΑΚΤ = fabric softener, ΣΕΡΒ or ΣΕΡΒΙΕΤ = sanitary pads, ΧΑΡΤΟΜ = tissues, ΜΩΡΟΜΑΝ = baby wipes, ΡΟΦ.ΣΟ = hot chocolate, ΟΔ/ΤΣΑ = toothpaste, ΡΥΖΟΓΚ = rice cakes, ΕΛΑΙΟΛ = olive oil, ΣΑΚΟΥΛ = bags, ΕΝΤΑΜ = Edam cheese, ΕΙΣ. = imported, H/PRO = high protein, Χ/ΖΑΧ = no sugar, ΞΥ = vinegar. In Latin letters: AYGA = eggs, AMYGDALO = almonds, KANELLA = cinnamon, TYROPITAK = small cheese pies, LOUKANIKOP = sausage pies.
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
Say "no" when you aren't certain what the product is. An honest "no" is better than a wrong name.

ANSWER
JSON only: {"store","date","time","printed_total","printed_items","rows"}
store: the supermarket's name in English letters. date: YYYY-MM-DD (printed as day/month/year). time: HH:MM. printed_total: the amount to pay (ΣΥΝΟΛΟ, Total). printed_items: the number of items sold (ΠΩΛΗΘΕΝΤΑ ΕΙΔΗ, Number of Items). Use "" or 0 for what isn't visible.
rows: one text for each printed product, with exactly these 10 parts and | between them:
barcode|printed|name|category|unit|quantity|price|amount|discount|sure
barcode: the number on the line above the product's name, or nothing. printed: the product text as printed. unit: pcs, or kg for weighed products. quantity: pieces or kilos. price: for one piece or one kilo. amount: the amount printed at the right, before discount. discount: what is taken off this product (a line such as ΕΚΠΤ. under it, or the negative amount under FROM ... TO ...), as a positive number, or 0. sure: yes or no.
Use a point in numbers. Example: 5292530008471|ΓΑΛΑ H/PRO.1L|High-protein milk 1 L|dairy_coldcuts|pcs|1|2.00|2.00|0.14|yes
```

## Receipts with more than 8 photos

1. One question with small copies of the photos (1000 px) for the order: "These N photos show parts of one receipt, and the parts overlap. In which order do they come, from the top of the receipt to the bottom? Look at the first and the last product of every photo. Answer with JSON only: {"order": [the numbers of the photos]}"
2. Groups of 5 photos in that order, all at the same time. The last photo of a group is also the first of the next. Between the two parts of the text above
   comes: "These photos show only a part of the receipt; other photos show the rest. Leave out a product at the very top or bottom when its name or its amount is cut off."
3. `joinPhotos` in `reading.js` joins the groups.

Every group must be its own call of the Edge Function: a group took up to 117 seconds, and the limit is 150.

## Small additions, NOT tested yet

Try them with the first real receipts in the app. Leave out what doesn't help.
- Barcodes: "A barcode has 13 digits, sometimes 8. Copy every digit, also when the same digit is printed twice in a row." (In groups the AI often left out
  one of two equal digits. The check digit catches it, but the app can't recognise the product then.)
- Words: ΦΑΡΙΝ ΛΑΚΤΕ = baby cereal (it said flour or custard powder), ΠΕΡΛΕΣ = scent beads for the laundry (it said fabric softener).
