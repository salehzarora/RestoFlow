# BIZBOT Storefront - server-rendered, fixture or live source

## Current platform ordering

Every restaurant uses the same Pickup checkout. Complete the restaurant's
published menu, storefront branch, opening hours and Pickup setup in Dashboard;
no restaurant slug allowlist, device UUID list or developer rollout is needed.
The current server response decides whether checkout is available. Managers can
pause intake with the existing Pickup and temporary-pause controls. Closed,
paused, unpublished or otherwise unavailable restaurants cannot admit requests.

Pair an eligible POS with that branch and authenticate the employee to join its
shared Inbox. Background alerts additionally require the device's opt-in and
Android notification permission. Configure the restaurant's kitchen workflow
and printer separately; a missing printer does not authorize a fallback resend.
Checkout uses authoritative server prices and preserves its original request
identity across reconciliation. Customer contact fields remain memory-only.
Online card payments are a separate feature.

### Live cart review (BIZBOT-SF-CART-KEEP-001)

Live carts are scoped to a restaurant slug and one browser tab. Each cart edit
renews a two-hour expiry. The tab stores line IDs, quantities, choices, item
notes and a bounded copy of public item labels and prices for comparison.
A browser that refuses storage can retain the draft in memory during soft
navigation. Contact and delivery details and the general order note stay in
memory. Recovery of a previous order uses its own request identity.

Cart, checkout and review refresh the public catalog through a read-only
server action with the slug as its sole input. A final uncached read checks
the complete displayed quote before submission. The server still validates
the order atomically. Menu changes can occur without a new version number.
Unavailable items and invalid selections stay visible and do not contribute
to totals. The customer must resolve those lines, approve changed prices or
labels and reconfirm the current restaurant location if the profile changed.
A failed menu check retains the draft and offers a retry without sending.

## Historical implementation notes

The historical implementation notes below describe the original browse-only
read slice; they do not override the current platform ordering contract.

STOREFRONT-INFRA-001B established this project as an infrastructure shell,
STOREFRONT-UI-001 turned it into the approved Storefront experience over typed
fixtures, and STOREFRONT-READ-001 gave it a **real read source**: the published
restaurant profile and menu, served by `public.storefront_menu(p_slug)` through
the anonymous (publishable) key, **on the server only**. It writes nothing:
ordering, payment, WhatsApp and status are not connected (live mode is
browse-only). The hosted apply of its migration, the provider settings and any
deployment are separately approved steps; nothing in this directory performs
them.

What it is:

- A Next.js App Router project built as a **server build** (`next build`, no
  `output: 'export'`). Tenant routes are dynamic and ISR-cached per URL:
  `revalidate = 60` and `expireTime = 360` (served
  `Cache-Control: s-maxage=60, stale-while-revalidate=300`).
- Four locale roots - `/` (Arabic), `/ar`, `/en`, `/he` - each emitting the
  correct `<html lang>` and `<html dir>` in the served HTML, before hydration.
  Crossing between them is a full document load: they are separate root
  layouts, and that is the accepted choice.
- One read seam, `src/source/storefront.ts`, with two sources selected by the
  **server-only** env `STOREFRONT_SOURCE`:
  - `fixture`: the UI-001 fixture tenant `maps-burger`, no network; the
    `/r/:ref` received / status document and the fixture gateway exist. It is
    the default **only on a developer machine** (no `VERCEL` variable).
  - **Fail closed in a provider context** (`src/source/mode.ts`): in a Vercel
    build or runtime (`VERCEL=1` / `VERCEL_ENV`) the value must be exactly
    `fixture` or `live`; absent, empty, whitespace-only or misspelled stops the
    build (`generateStaticParams`) and every request with the misconfiguration
    error, so a public deployment can never silently serve the demo. CI proves
    both halves: a provider-shaped build with `STOREFRONT_SOURCE=live` passes
    and a provider-shaped build without the variable fails. The historical
    HOST-001 demo deployment is immutable evidence; before any future rebuild
    of that demo project a separately authorized provider action would have to
    set `STOREFRONT_SOURCE=fixture` on it.
  - `live`: `src/source/live/` calls the RPC with global `fetch` from server
    code only (`STOREFRONT_SUPABASE_URL`, `STOREFRONT_SUPABASE_ANON_KEY`,
    read inside functions at request time; see `.env.example`), decodes the
    exact envelope key set (`decode.ts`, fail-closed), maps it to the UI
    model (`adapter.ts`), and serves any published slug. `not_found` renders
    the Unknown document (404); a transport failure or the 5 s timeout throws
    (ISR keeps the last good document; never the fixture). `/r/*` is a 404,
    `/checkout`, `/payment` and `/review` bounce to `/cart`, and the send CTA
    never exists (`service.ordering_enabled` is the literal `false`).
  - A live deployment must be **built** with `STOREFRONT_SOURCE=live`: in
    fixture mode `generateStaticParams` prerenders the fixture slug and the
    demo request ref at build time.
- The eleven approved screens: intro, home, search, product sheet, cart,
  checkout, payment, review, received, status, unknown. Routes: `/s/:slug`,
  `/s/:slug/{menu,search,cart,checkout,payment,review}` and (fixture mode only)
  `/r/:ref`.
- A per-slug, per-`menu_version` cart in `localStorage` (`sf:v1:cart:<slug>`)
  and two session flags; everything typed at checkout lives in application
  memory only.
- Money in integer minor units and tax in basis points from one quote
  authority (`src/money/quote.ts`); a self-hosted Rubik in three script
  subsets (`src/fonts/README.md`); a per-tenant theme derived on the server
  from the served brand colours and applied through the CSSOM under
  `style-src 'self'`; tenant text rendered as React text (a hostile display
  name is data, never markup); category icons from a registry only
  (`src/source/live/icons.ts`), never from tenant data.
- Ordering that is exactly `open` **and** enabled: a closed, paused or
  browse-only restaurant refuses every step and the send in place, states why,
  and keeps the cart and the typed draft
  (`src/ui/storefront/checkout/eligibility.ts`).

What it deliberately is not:

- No BFF, server action, request-time API of its own, middleware or proxy: the
  server component reads the database directly over the same-origin server
  boundary; the browser never talks to the database (`connect-src 'self'`).
- No Supabase client library, no credential in any document or client chunk
  (`tests/output/output.test.mjs` scans every emitted chunk for the env
  names, `apikey`, `/rest/v1/` and JWT shapes), no service-role key anywhere.
- No real order, payment or message: live mode is browse-only; fixture mode
  keeps the simulated gateway and says so on every received / status screen.
- No customer-field persistence of any kind: names, phones and addresses are
  never stored, logged, sent, copied or serialised into a document.

Every document is byte-identical for every visitor of the same URL, so no
document carries a cart, a draft, a request or a price that belongs to someone.
Images are immutable public derivatives (`storefront-media` bucket) on exactly
one extra `img-src` origin (`vercel.json`).

## Commands

```
npm run typecheck                          tsc --noEmit
npm test                                   node --test tests/*.test.mjs
npm run build                              the server build (fixture source; SF_EVIDENCE_ROUTES unset)
SF_EVIDENCE_ROUTES=1 npm run build         the local EVIDENCE build (adds the demo-* scenario slugs)
STOREFRONT_SOURCE=live npm run build       a LIVE build (no tenant or request route prerendered)
npm run start                              next start (serves .next; PORT / -p)
node scripts/snapshot-server.mjs           real `next start` -> fetch every route into out/ (+ SNAPSHOT.json)
node --test tests/output/output.test.mjs   assertions over the snapshot in out/
node scripts/audit-output.mjs              budgets, file types, off-origin references
node scripts/audit-inputs.mjs              build-input hygiene
node scripts/measure-firstload.mjs         per-route first-load JS, CSS and font preloads against the written limits
node scripts/isolated-build.mjs            rebuild in a scratch copy and compare the client output
node scripts/filter-proof.mjs              three-project deployment-filter proof in isolated git fixtures
node scripts/serve-out.mjs                 loopback static server for out/ (PORT=...)
npx playwright test -c tests/browser/playwright.config.ts <spec>          Chromium
npx playwright test -c tests/browser/playwright.cross.config.ts           Firefox + WebKit smoke
```

### Local live evidence (Docker Supabase only)

```
node scripts/seed-local.mjs                apply scripts/local-storefront-seed.sql to the LOCAL database
                                           (STOREFRONT_LOCAL_DB_URL, loopback only; refuses any other host)
node scripts/local-api-shim.mjs            loopback /rest/v1/* -> local PostgREST (when kong is not running)
STOREFRONT_LOCAL_API_URL=http://127.0.0.1:4700 STOREFRONT_LOCAL_ANON_KEY=<local anon key> \
  npx playwright test -c tests/browser/playwright.config.ts tests/browser/storefront-read-001.spec.ts
```

The READ-001 spec always runs its STUB block (an in-process envelope server)
and runs its REAL block only when those two variables are set; it refuses a
fixture build (a live build is required in `.next`). Every `next start` on one
`.next` directory shares its on-disk ISR cache, so the spec uses disjoint slugs
per block and purges the cached tenant documents before each server starts.
The seed goes through the Supabase CLI, which connects without TLS only to the
database port named in `supabase/config.toml`; on a stack that runs on other
ports, use that port in `STOREFRONT_LOCAL_DB_URL` (or shift `config.toml`
locally for the run and revert it before committing).

Demo scenarios are selected with `?fx=<token>` and exist for the fixture source
only: the server-side scenario slugs live in `src/source/fixtures.ts`, and the
client runtimes read the token only when the resolution's `source` is
`fixture`, so no URL token can induce a demo notice, a readiness scenario or a
send outcome on a live tenant's pages. Opening hours are rendered by one
helper, `src/ui/storefront/home/hoursCopy.ts`, from the live model (today's
window, or the next opening day and time on the restaurant's own clock, or a
bounded "closed for now"); paused never invents a next-open time.

`storefront/scripts/` and `storefront/tests/` are support code. The deployment
filter never scans them, which is why they may use Node built-ins while the
application source may not (server-only modules under `src/source/live/` and
`src/source/storefront.ts` may read `process.env`; nothing else may). The
decision records for UI-001 are under `docs/UI-001/`, the READ-001
implementation record is `docs/READ-001/IMPLEMENTATION.md`, and the
owner-approved, scoped acceptance exceptions the output validators apply
(CSS-UI001-01, PERF-UI001-01) are the frozen table in
`scripts/acceptance-exceptions.mjs`, recorded in
`docs/UI-001/PHASE_EF_COMPLETION.md` §7.


## WEB-ORDERS-CHECKOUT-001 (D-047): disabled real pickup checkout

The owner-approved implementation adds a real customer submit/status adapter,
separate from fixture/demo outcomes. Live ordering remains OFF behind the explicit
release gate and backend admission controls; this source change performs no hosted
activation. No Next API routes/BFF or dependencies were added. CSP permits customer
POST only to the exact Supabase project origin already used for published media.

The narrow new sessionStorage exception stores only tenant slug, request UUIDv4,
256-bit capability and bounded creation/expiry metadata for at most 24 hours.
Live cart, customer fields, notes, modifiers and frozen retry payload are memory
only. Recovery after reload can read status but cannot reconstruct a submission.
No capability enters URLs/logs/analytics. Existing fixture-only cart/UI storage
rules remain otherwise unchanged. HTTP/SQL note validation and trusted acceptance
preserve per-line notes; canonical order creation and kitchen dispatch still occur
only after the authenticated POS accepts. See the owning
[execution/verification packet](../docs/WEB_ORDERS_CHECKOUT_001.md).
