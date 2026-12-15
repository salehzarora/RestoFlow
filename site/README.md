# BIZBOT | بِزبط — public marketing website

The public, customer-facing site for **bizbot.systems**. It is deliberately
separate from the product web apps (Dashboard / POS / KDS / Kiosk live on
`app.bizbot.systems`, built by `tools/vercel_build_web.sh` from the repo root):
its own Vercel project, its own root directory (`site/`), no Flutter, no
Supabase, no shared runtime.

## What is in here

| Path | Role |
|---|---|
| `src/locales/{ar,en,he}.json` | All copy, one file per language. Arabic is the default (`/`), English at `/en`, Hebrew at `/he`. Edit copy here only. |
| `src/site.config.json` | Public contact values and links (sales/support mailboxes, app URL, the confirmed Instagram account; phone / WhatsApp / other socials stay empty until confirmed — empty values are simply not rendered, and `tests/build.test.mjs` fails on any empty placeholder). |
| `src/render.mjs` | HTML renderer (sections, device mockups, SEO tags, JSON-LD). Pure function of locale + config. |
| `src/styles.css` / `src/main.js` | RTL and LTR layouts, local order walkthrough, screen viewer, navigation and lead submission. |
| `src/icons.mjs` | Inline SVG icon set. |
| `public/assets/brand/` | Official BIZBOT symbol + Arabic / English wordmarks (derived from the owner masters in `tools/brand/masters/bizbot`, same pipeline as the apps) plus reverse (white-ink) wordmarks for dark surfaces. |
| `public/assets/tour/` | Current POS, dashboard, kiosk, kitchen and restaurant website captures, sample dishes and the hardware photograph. |
| `review/legacy/` | Retired captures and backgrounds for reference. Only the contents of `public/` ship as static assets. |
| `public/assets/fonts/` | Self-hosted OFL fonts: Rubik (Latin/Arabic/Hebrew, body), Alexandria (Arabic display), Inter (English display) — the same families the product apps ship. |
| `public/assets/og/` | Open Graph images per locale. |
| `api/lead.js` → `lib/lead.mjs` | The demo-request endpoint (Vercel Node function). |
| `scripts/build.mjs` | Zero-dependency static build → `dist/`. |
| `scripts/dev.mjs` | Local preview with the API mounted in-process. |
| `tests/` | `node --test`: build output invariants + endpoint behaviour. |

## Run locally

```sh
cd site
node scripts/build.mjs        # → dist/
node scripts/dev.mjs 8787     # http://localhost:8787  (/en, /he)
node --test tests/*.test.mjs
```

No `npm install` is needed (there are no dependencies). Node ≥ 20.

## Deployment (Vercel)

Project **`bizbot-site`** (separate from `resto-flow`), **Root Directory = `site`**.
`vercel.json` in this folder carries everything: build command, output directory,
`ignoreCommand` (skip builds when nothing under `site/` changed), security headers
(CSP without inline scripts/styles), immutable caching for `/assets`, the
`www → apex` redirect, and redirects that keep the product routes alive on the
brand root (`/pos`, `/kds`, `/kiosk`, `/dashboard`, `/app`, `/login`, `/auth/*`
→ `https://app.bizbot.systems/...`).

### Environment variables (names only — never commit values)

| Name | Required | Purpose |
|---|---|---|
| `RESEND_API_KEY` | to send | Resend API key with **sending** access for `bizbot.systems` (domain already verified in Resend). Without it the endpoint answers `503 not_configured` and the page shows the direct e-mail fallback. |
| `LEAD_TO` | no | Recipient of demo requests (default `sales@bizbot.systems`). |
| `LEAD_FROM` | no | Verified sender (default `BIZBOT <leads@bizbot.systems>`). Never user-controlled. |
| `LEAD_ALLOWED_ORIGINS` | no | Comma-separated extra origins (`host[:port]`) allowed to POST besides the serving host, the brand hosts and this project's `bizbot-site*.vercel.app` previews. |

### The lead form

`POST /api/lead` (JSON) → validates (name, business, phone, e-mail, business
type, branches, notes ≤ 1500 chars), then e-mails the lead through Resend with
the lead's address as `Reply-To` and the configured sender as `From`. Nothing is
stored server-side; no cookies, no third-party scripts; the lead itself is never
written to logs (only provider status codes are).

Abuse controls, all no-cost and in-process:

| Gate | Response |
|---|---|
| Browser `Origin` must match the serving host (or a brand host / this project's preview host / `LEAD_ALLOWED_ORIGINS`; `localhost` only outside Vercel) | `403 bad_origin` |
| `Content-Type: application/json` required | `415 json_required` |
| Body larger than 16 KiB | `413 too_large` |
| Honeypot filled or submitted < 2.5 s after render | silent `200`, nothing sent |
| More than 6 submissions / 10 min from one IP | `429 rate_limited` |

The rate limiter is a `Map` inside one function instance — **per-instance, not
distributed**: it caps bursts against a warm instance but is not a global
quota. A platform rule (Vercel WAF rate limiting on `/api/lead`) is the right
place for a hard cap if abuse ever shows up; nothing paid is required for the
current volume.

## Product-truth contract

Copy may only market what the product does today. `tests/claims.test.mjs`
fails the build if any locale reintroduces advanced inventory, delivery or
third-party channel integrations, weight-based selling, pre-orders, a same-day
setup guarantee, "no hidden fees" or "no training" claims, or fake scale / SLA
numbers. Shipping such a capability means updating that contract in the same PR.

## Brand rules honoured

Official BIZBOT symbol (`c2355a92-43d1-42a2-8dbf-aa13e0121514`), the owner's
Arabic and English wordmarks, the identity-board palette (Charcoal `#1F2937`,
Emerald `#059669`, Mint `#A7F3D0`, Light Neutral `#F4F6F5`). No VEYRO anywhere;
`tests/build.test.mjs` fails the build if it ever reappears.

## Animated product tour [BIZBOT-SITE-006]

- `#top` composites separate POS, KDS, kiosk and phone captures onto a 1536 × 1024 illustrative equipment plate. The thermal printer and kiosk slot each have a clipped receipt. The chart, contactless pulse and order indicator are decorative. The sample ₪40 payment matches the printed receipt. The animation never initiates a payment or accesses real customer data. A perspective transform angles the dashboard behind the equipment. The polygon on `.behind-devices` follows the silhouettes of the kiosk, till and kitchen display. Recalibrate it alongside the glass transforms in `src/styles.css` when the plate changes.
- The five hero screens share the tour's captured frames and use separate, staggered playback cycles. The phone follows the ₪40 pickup shown on the till. The kiosk and kitchen illustrate order 039, and the dashboard switches between weekly reporting, today's sales and the chart. These are independent demos with sample data. Only the next frame is requested ahead of playback for each screen.
- Each of the five screens expands in place. Its magnifier sits inside the screen button, so the icon, its clear touch margin and the image open the same preview. When changing a device transform, check `--zoom-scale` against the projected screen size. The magnifiers pulse in sequence, stop with the scene and stay still with reduced motion. They hide during expansion and when JavaScript is unavailable. The till and kitchen display open in landscape orientation, the kiosk and phone in portrait. The dashboard straightens as it moves forward. The active screen keeps its current step and timing while the others pause. The equipment playback button moves beside the step caption and keeps its state after closing. Reduced motion starts the demo paused. Select the screen again, press Escape, use the close button or click the dimmed equipment to return the screen to its original position. Focus moves to the close button and returns to the selected screen. The scroll position, URL and gallery selection stay unchanged. The header, shortcuts and footer links still open their respective `#showcase` tabs.
- The eight dashboard captures each have an explanation that follows the active image. The existing `#dashboard` bookmark opens the same tab. The weekly overview and the daily view are localized. The remaining six details use the Arabic app across languages. Values, branch names and staff are illustrative. For the source of the reports and permission controls, see `../apps/dashboard/lib/src/overview`, `analytics` and `staff/staff_models.dart` in the same package.
- `#online` pairs a white and pink Louza storefront with its cashier terminal. Both follow one sample ₪34 pistachio waffle with a 15-minute prep estimate. The second menu preview shows cheesecake before returning to the waffle. The link to the interactive menu selects the same waffle by its capture key. The five phases show browsing, waiting, prep time selection, confirmation and pickup. One timer updates both screens and their captions. Opening either preview keeps that timer running and brings the same play control into the dialog, alongside the current step and its number. Closing returns the control to its reserved space. The enlarged till follows the relevant area until the visitor pans manually. Choosing a phase pauses both screens. Background tabs, unrelated dialogs and scrolling away suspend playback. Reduced motion starts the journey paused.
- `#showcase` introduces the cashier, owner, guest ordering at a kiosk, kitchen team and guest ordering on a phone. The device tabs, neighbor cards, dots, arrows, horizontal swipe and arrow keys share one selection. On narrow screens the photo and projected glass keep their crop as the card slides. A horizontal drag moves the track with the pointer. The returning card wraps behind the deck without sliding through the middle. The story button opens the detailed panel. Returning to a story keeps the selected capture and any order in progress.
- Each 880 × 1100 role photo contains a screen projected by `.role-surface`. Its four corners in `styles.css` run clockwise from the top left of the display. When changing the underlying photograph, recalibrate the perspective matrix and foreground finger mask together.
- The five walkthroughs use localized app captures with synthetic data. The kiosk starts with an empty cart, adds the double burger and fries and sends #039 from table T4. The kitchen receives that same example and prepares it. The POS shows a separate online pickup, the phone tracks a pastry order and the dashboard compares weekly and daily sales. Each walkthrough restarts independently when selected. No live orders, notifications or payments occur.
- Keep the ordered `walkthrough` entries in `src/render.mjs` aligned with `story.actions` in each locale. Tap coordinates are percentages of the original screen before its perspective transform. The page mirrors them for the English layouts. The active screen loads the following capture ahead of the next press. The `role-press` CSS cycle advances the frames. The play control, tab visibility and intersection observer govern the same cycle. Reduced motion starts paused and an explicit play advances stills.
- Opening a role photo keeps that cycle running and moves its existing play control into the dialog. The original surface supplies each frame change to a full-size copy. Closing returns the control and retains the same frame and playback state. Other viewers still pause the role walkthrough. On a portrait phone the reading view follows the current action until a pointer gesture or an arrow key gives the visitor control of the pan. The fit and original-size modes stay selected across frame changes.
- The orange till shows four open tickets and a burger meal with sides and drinks. The pink dessert shop has one ticket for a pistachio waffle. Both are sample states rendered by the POS app.
- The journey, gallery shots and kiosk side previews use the same local viewer. The screen expands from its original bounds and returns to them. Wide captures on portrait phones open with horizontal scrolling and a small overview indicating the visible area. Fit and actual-size controls remain available. Both movement and the zoom cues respect reduced motion.
- `#showcase` covers the current till, dashboard, kiosk, kitchen and website. Maps Burger and Louza use separate kiosk themes, menus, dining room maps and KDS tickets. The Maps receipt and kitchen ticket show demo order 039. Louza shows a cart followed by the corresponding kitchen ticket, omitting a receipt with a burger-specific subtitle. `#story`, `#product-*` and `#showcase-*` bookmarks select the corresponding views.
- In the website panel each menu supports swiping, clickable arrows and keyboard navigation. The six sample dishes are shown in identical order for the menu, pending, accepted and ready phases. The price and dish remain fixed after submission, including in the enlarged viewer. Accept and mark ready only affect the local simulation. The same till moves into the viewer for a larger interactive version. Its slot reserves the original height while it is open. For production behavior see `../storefront/src/orders/contract.ts`.
- Outside screenshots the examples are labelled Restaurant A, B and C in each language. Internal asset names are unchanged. Maps Burger and the Louza demo branch use their public brand media. Petal is fictional. Guest captures were locally rendered from the actual ProductCarousel, HomeChrome and LiveRequestRuntime with synthetic data, including a 15 minute estimate. The claim that the real branch is accepting orders is never required for the tour to work. Native captures use Flutter fixtures. The initial wide shot of the till uses the Arabic interface across languages. Hardware and six business scenes are original generated illustrations. Replaced media in `review/legacy` is excluded from the site build.
- The form alone calls `/api/lead`. It suppresses duplicate submission while pending and after a success on the same page. Without scripts, direct email is available. See `review/README.md` for the isolated browser checks.
