# Domain checklists

Read ONLY the sections named in your brief. Each item is a question to answer
with evidence or turn into a manual step — not a box to tick.

## UI
- Matches the design spec (Figma etc.): copy text exactly, element order, spacing, icons/images, single- vs multi-select, text that should fit one line.
- Navigation chrome per screen: back button present/absent, progress indicator shown/hidden as designed.
- Mobile vs desktop: same content/assets unless the design says otherwise; no unnecessary scroll when content fits; fixed/sticky elements positioned correctly on small screens.
- States: loading, empty, error (shown once, in the right place, cleared when fixed), disabled.
- Media/audio: no double playback on scroll/re-render; autoplay behaves.

## PAYMENTS
- Plan details match the plan: term length, price, "due today", discount text, renewal date (a 3-month plan must not show 1-month copy/renewal).
- Discount edges: 0%, 100%, invalid/expired promo; invalid price/plan ID falls back to a safe default.
- In-flight safety: close/back/double-submit disabled while payment processes; no duplicate charge on retry/refresh.
- Errors: card error shown once, at the field, cleared after correction and on refresh.
- Region matrix: several countries/currencies incl. tax and no-tax regions; payment-method availability per region (e.g. a wallet that should be hidden in one country).
- Test with sandbox accounts per provider; confirm the purchase event carries correct value/currency/items.

## AUTH
- Sign-up with existing valid credentials signs in; existing email + wrong password routes to sign-in with the right message.
- Social/OAuth providers each complete; disabled providers really hidden.
- Logout truly logs out (no silent re-login from cookie/token on another domain).
- Cross-domain / redirect handoff: tokens appended only where intended; conditions correct for the prod scheme/domain (not only localhost/http).
- Return-to / deep-link preserved through the auth round-trip; no redirect loops.

## I18N
- Every string translated, including shared components (buttons, errors, legal text).
- Interpolated values: spacing/order/plurals per locale ("de 64%", not "de64%"); number/currency/date formats.
- Locale-specific content exists (e.g. native-language options) rather than falling back to the default silently.
- Long translations don't break layout; RTL if supported.
- Walk at least one flow per affected locale — crashes are often locale-specific data.

## TRACKING
- Each event fires exactly once per trigger (no duplicates across multiple pixels/SDKs, re-renders, or client+server double sends).
- Fires on first visit/entry on every page type in scope, not just one funnel.
- Properties are correct and typed as the destination expects (page URL of the current page, not a stale one; arrays vs objects; value/currency/tax).
- Identity: user/device/anonymous IDs present and consistent so events join across client/server.
- Verify in the network tab/debugger AND in the destination (analytics dashboard, ad-platform event manager); browser extensions can misreport.
- Mobile and desktop both.

## API-CONTRACT
- Request/response shape, status codes, headers (incl. HEAD/OPTIONS/204 no-body semantics), content-type, caching headers.
- Every consumer enumerated: web, shipped app versions, other services, webhooks. Required fields never removed/renamed/re-typed for consumers you can't force-update; new fields optional.
- Error bodies stable; clients handle new status codes.
- Idempotency and retries; rate limits; timeouts.
- Deploy order: server before client? migration before code? backward-compatible window defined?

## DATA-EVIDENCE
When a metric or query result is evidence for/against shipping:
- Give absolute N alongside every rate/percentage.
- Account for the complementary bucket (what's the other X%?) and both tails of a distribution (p50/p90 for under AND over a threshold).
- Cross-validate from an independent direction (A→B and B→A; a second table/event) before concluding.
- Correct denominator (don't compare platforms/segments with different attribution mechanics as one rate).
- Compare against a pre-change baseline over a matching window; state the window.
