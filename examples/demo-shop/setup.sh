#!/usr/bin/env sh
# Builds a throwaway git repo with a base commit and a feature branch that
# contains two REAL, planted defects, so you can watch shipcheck catch them:
#
#   1) Regression — a "cleanup" of the HTTP retry list silently drops 429,
#      which the (unchanged) sync poller explicitly depends on.
#   2) Incomplete feature — applyDiscount() doesn't clamp `percent`, so a value
#      > 100 produces a NEGATIVE total (you'd pay the customer).
#
# Usage:
#   ./setup.sh [target-dir]      # default: ./demo-shop-sandbox
# Then, inside the created repo:
#   claude  →  "shipcheck this branch against main"
set -eu

DEST="${1:-$(pwd)/demo-shop-sandbox}"
rm -rf "$DEST"; mkdir -p "$DEST/src/http" "$DEST/src/sync" "$DEST/src/cart"
cd "$DEST"
git init -q
git config user.email "demo@example.com"
git config user.name "shipcheck demo"

# ---------- BASE (main) ----------
cat > src/http/client.js <<'EOF'
// Tiny HTTP client with automatic retry + exponential backoff.
const RETRYABLE = new Set([408, 429, 500, 502, 503, 504]);

export function isRetryable(status) {
  return RETRYABLE.has(status);
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const backoff = (attempt) => Math.min(1000 * 2 ** attempt, 8000);

export async function request(url, opts = {}, attempt = 0) {
  const res = await fetch(url, opts);
  if (!res.ok && isRetryable(res.status) && attempt < 3) {
    await sleep(backoff(attempt));
    return request(url, opts, attempt + 1);
  }
  return res;
}
EOF

cat > src/sync/poller.js <<'EOF'
import { request } from "../http/client.js";

// The sync API throttles aggressively and returns HTTP 429 under load.
// We rely on client.request() to transparently back off and retry those,
// otherwise a single burst of traffic permanently drops sync events.
export async function pollSyncEvents(cursor) {
  const res = await request(`/api/sync?cursor=${cursor}`);
  if (!res.ok) throw new Error(`sync poll failed: ${res.status}`);
  return res.json();
}
EOF

cat > README.md <<'EOF'
# demo-shop
A tiny sample service used to demonstrate shipcheck.
EOF

git add -A && git commit -qm "base: http client with retry + sync poller"

# ---------- CHANGE (feature branch) ----------
git checkout -q -b feature/cart-discounts

# Regression: a "cleanup" of the retry list silently drops 429.
cat > src/http/client.js <<'EOF'
// Tiny HTTP client with automatic retry + exponential backoff.
// Cleaned up the retryable list to the "standard" 5xx + 408 set.
const RETRYABLE = new Set([408, 500, 502, 503, 504]);

export function isRetryable(status) {
  return RETRYABLE.has(status);
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const backoff = (attempt) => Math.min(1000 * 2 ** attempt, 8000);

export async function request(url, opts = {}, attempt = 0) {
  const res = await fetch(url, opts);
  if (!res.ok && isRetryable(res.status) && attempt < 3) {
    await sleep(backoff(attempt));
    return request(url, opts, attempt + 1);
  }
  return res;
}
EOF

# New feature: apply a discount percentage to the cart total.
cat > src/cart/discount.js <<'EOF'
// Apply a discount percentage to the cart total.
// `percent` is a number like 15 meaning 15% off.
export function applyDiscount(cart, percent) {
  const total = cart.items.reduce((sum, i) => sum + i.price * i.qty, 0);
  return total - total * (percent / 100);
}
EOF

git add -A && git commit -qm "feat(cart): apply discount percentage; tidy retryable status set"

echo "✅ Demo repo ready at: $DEST"
echo "   Branch under review: feature/cart-discounts (base: main)"
echo
echo "Next:"
echo "   cd \"$DEST\""
echo "   claude     # then ask:  shipcheck this branch against main"
