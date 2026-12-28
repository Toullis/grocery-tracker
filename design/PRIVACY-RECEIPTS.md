# Privacy policy: the new text for Receipts (draft)

**Not approved yet, and not in the app.** `privacy/index.html` changes only after Panos says yes, in the same version that puts Receipts live, with a new
date. It's not legal advice.

**In short** (one line more)
> Receipt photos are read by AI. It doesn't keep them or learn from them.

**What we store and why** (two new parts, after "Your grocery list")
> **Your receipts (optional)**
> The photos you add and what is read from them: shop, date, time, products, barcodes, quantities, prices, discounts and total. Also who added the receipt.
> **Why:** to show your household its receipts and what it spends.
> **Legal basis:** our agreement with you (contract).
>
> **Product names you confirm or correct**
> A product's barcode or printed text, with the name and category you gave it.
> **Why:** so the app gets it right next time. When at least two households give a product the same name, other households get that name too. They never see who gave it or who buys the product.
> **Legal basis:** our legitimate interest in an app that reads receipts well.

**How AI reads your receipts** (a new part, before "Who can see it")
> We send the photos, without your name or email, to an AI model of Mistral through OpenRouter. They are used only to read that receipt. They aren't kept there or used to train AI. AI makes mistakes, so check what matters to you.
> A photo shows everything on the paper, sometimes also the last digits of your card or a loyalty number. We don't read those out. Please keep other private things out of the photo.

**Technical records** (one sentence more)
> For each receipt we also note when it was read, how many photos it had and what that cost us, not what you bought.

**Do you have to give us this?**: "About you and feedback are always optional" becomes "About you, receipts and feedback are always optional".

**Who can see it**: "the shared list and its photos" becomes "the shared list, the receipts and their photos, who added a receipt". In the list of companies:
> **OpenRouter** (United States) and **Mistral** (France): read your receipt photos with AI. They don't keep them.

and with Supabase: "accounts, lists, receipts, photos and feedback".

**How long we keep it** (one line more)
> **Receipts:** until someone in your household deletes them, or the household is deleted. When a receipt is complete, we keep only a smaller copy of each photo.

**Deleting your account**: "so are your list and its photos" becomes "so are your list, your receipts and their photos", and "the list stays" becomes "the list and the receipts
stay with the others".

**Also when it goes live**
- `delete-account/index.html` and the window in the app say what is deleted: add the receipts.
- "We'll tell you before an important change": one message in the app when Receipts opens for the first time.
- Before anyone outside Panos's family uses it: check again that OpenRouter still has a route for this model where nothing is kept (`zdr`), and ask them to
  confirm it. Mistral's own terms (Commercial Terms, 4.3) allow training on data that is sent to preview models.
