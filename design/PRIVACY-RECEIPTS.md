# Privacy policy for Receipts

The complete new text is `privacy-with-receipts.html`: the current `privacy/index.html` with everything about receipts in it. Approved by Panos on
28 December 2026. **Not live.** It's not legal advice.

Added on 29 December 2026, wording approved by Panos: "Prices from receipts" (shared between households, without who bought it; the line about the legal basis is new and follows the other sections).

**Not complete any more** (30 December 2026): the design of Analytics needs two more things, which the text doesn't mention yet. Panos approves the new lines.
- Linking products to the list. Proposed to Panos on 30 December 2026, **not approved yet**:
  - "How AI reads your receipts", a new paragraph after the photos: "When a receipt has a product that the app doesn’t know yet, we also send the names of the items in your list, without your notes. AI uses them to say which item the product belongs to. The same rules apply: they aren’t kept there, and they aren’t used to train AI."
  - The names the app remembers: "…and the name and category you gave it" becomes "…, the name and category you gave it, and which item in your list it belongs to".
  - The short version at the top: "AI reads your receipt photos and the item names in your list. It doesn’t keep them or learn from them."
  - OpenRouter and Mistral: "read your receipt photos and the item names in your list with AI, as described above".
  - No profile: "AI only reads your receipts" becomes "AI only reads your receipts and links the products to your list".
  - Sensitive details: "…in notes, photos or feedback" becomes "…in item names, notes, photos or feedback".
- Unplanned purchases: the app remembers when an item was in the Basket.

**When Receipts goes live, in the same version (not before):**
1. Look at `git log privacy/index.html`: if it changed after 28 December 2026, put that change in the new text too.
2. Copy `privacy-with-receipts.html` over `privacy/index.html` and fill in the date.
3. `delete-account/index.html`: "Your list and its photos" becomes "Your list, your receipts and their photos", and "A shared list and its photos" becomes "A shared list, its
   receipts and their photos".
4. The Delete account window in the app. Alone: "…your profile, and your list and receipts with their photos." Shared: "“Name”, its list and its receipts stay with the other members…".
   The windows of Join and Leave talk about the list too: check them.
5. **No message in the app about AI** (Panos, 28 December 2026): it's in the policy, and new people agree to that when they create an account. But the policy promises to tell people who already have an
   account "in the app or by email" before a new use of their data. So Panos sends them one short email before Receipts goes live.

**The app must do what the text promises:** signing out removes the receipts from the phone, and a receipt can be deleted by everyone in the household.

**At OpenRouter (Panos):** input and output logging off, temporary output storage off, only zero data retention. Their data agreement asks for this.

**Before anyone outside Panos's family uses it:** check that the route that keeps nothing (`zdr`) still exists for this model, and ask OpenRouter to confirm it by email.
Mistral's own terms (Commercial Terms, 4.3) allow training on what is sent to preview models.
