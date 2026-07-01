🚦 shipcheck verdict — demo-shop example  (real output from a run on feature/cart-discounts)

Verdict: DO NOT SHIP — a "tidy" of the retry list drops 429 retries the sync
poller depends on, and applyDiscount accepts out-of-range input.

Blockers (Critical/High)
  • src/http/client.js:3 — 429 removed from RETRYABLE. isRetryable(429) is now
    false, so the unchanged src/sync/poller.js:8 throws instead of backing off —
    sync events are dropped under load. Found independently by both reviewers.
    Fix: restore 429 to the set.

Findings (Medium/Low)
  • src/cart/discount.js:5 — percent not clamped to [0,100]: 150 → total -125
    (you pay the customer); -10 → a price increase; undefined → NaN.
  • src/cart/discount.js:4 — unguarded cart.items throws a raw TypeError on a
    malformed cart.

Verified safe
  • Rest of client.js byte-identical to base — 408/500/502/503/504 still retry.
  • Discount happy paths correct: 15%→212.5, 0%→250, 100%→0, empty cart→0.

Residual risks / recommended manual tests
  • Couldn't exercise the live retry loop — simulate a 429 from /api/sync under
    burst load and confirm request() retries and pollSyncEvents doesn't throw.
