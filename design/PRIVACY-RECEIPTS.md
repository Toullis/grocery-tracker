# Privacy policy for Receipts

The complete new text is `privacy-with-receipts.html`: the current `privacy/index.html` with everything about receipts in it. Approved by Panos on
28 December 2026. **Not live.** It's not legal advice.

Added on 29 December 2026, wording approved by Panos: "Prices from receipts" (shared between households, without who bought it; the line about the legal basis is new and follows the other sections).

Added on 30 December 2026, wording approved by Panos: linking products to the list. A new paragraph in "How AI reads your receipts" (the names of the items go to the AI, without notes), and five sentences that say the same elsewhere.

**One small thing is still missing:** the app remembers the answers to "Is this the same product?" (R26). Proposed to Panos on 30 December 2026, **not approved yet**: in "Product names you confirm or correct",
"…and which item in your list it belongs to" becomes "…, which item in your list it belongs to, and your answer when the app asks if two products are the same".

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
