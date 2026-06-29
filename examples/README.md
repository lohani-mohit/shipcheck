# Try shipcheck in 60 seconds

This example builds a tiny repo with a feature branch that contains **two real,
planted defects**, so you can watch shipcheck catch them and return a genuine
`DO NOT SHIP`.

```sh
./examples/demo-shop/setup.sh
cd demo-shop-sandbox
claude            # then ask:  shipcheck this branch against main
```

## What's planted (no peeking before you run it)

<details>
<summary>Spoilers — the two bugs</summary>

1. **Regression (Critical).** `src/http/client.js` "tidies" the retryable status
   set and silently drops `429`. The **unchanged** `src/sync/poller.js` documents
   that it depends on 429 being retried — so under load, sync events are now
   permanently dropped. This is the kind of bug a diff-only glance misses, because
   the breakage is in code that *wasn't touched*.

2. **Incomplete feature (Medium).** `src/cart/discount.js` adds
   `applyDiscount(cart, percent)` but never validates/clamps `percent`. A value
   `> 100` yields a **negative total** (you pay the customer); a negative percent
   becomes a price *increase*; `undefined` yields `NaN`.

</details>

## What you should see

A consolidated verdict like:

```
🚦 Verdict: DO NOT SHIP — a "tidy" of the retry list drops 429 retries the sync
poller depends on, and applyDiscount accepts out-of-range input.

Blockers (Critical/High)
  • src/http/client.js:3 — 429 removed from RETRYABLE; src/sync/poller.js:8 throws
    and drops sync events under load.  Fix: restore 429.

Findings (Medium/Low)
  • src/cart/discount.js:5 — percent not clamped to [0,100]: 150 → -125 total.
  ...
```

## Recording the README GIF from this example

```sh
# 1. Build the sandbox
./examples/demo-shop/setup.sh && cd demo-shop-sandbox

# 2. Start a screen recording (macOS): Cmd+Shift+5 → record the terminal window
# 3. Run it:
claude            # ask: shipcheck this branch against main
# 4. Stop recording, then convert the clip to a small, looping gif:
#    (gifski gives the best quality; ffmpeg works too)
gifski --fps 12 --width 900 -o assets/demo.gif recording.mov
#    ffmpeg alt:
#    ffmpeg -i recording.mov -vf "fps=12,scale=900:-1" assets/demo.gif
```

Drop the result at `assets/demo.gif` and it will render at the top of the main README.
