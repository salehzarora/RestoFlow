#!/usr/bin/env bash
# ============================================================================
# RestoFlow — Vercel build step for the INTERNAL PLATFORM CONSOLE (ADMIN-126B).
#
# This builds `apps/admin` ALONE, for its OWN Vercel project. It is deliberately
# NOT part of `tools/vercel_build_web.sh`: the public project serves the four
# tenant-facing apps (/, /pos, /kds, /kiosk) and the platform console must not
# share an origin with them. Putting it at /admin on the public project would
# hand every restaurant device the console's bundle and give the two surfaces
# one browser storage scope — `admin_web_target_125a_test.dart` fails if it ever
# drifts into the public build, and that guard should stay true.
#
# SECURITY (DECISION D-011): built in REAL mode with ONLY the PUBLIC anon key +
# project URL, passed by env-var NAME from the Vercel project settings — NEVER a
# service-role/secret key, and never a literal secret in source. Console access
# is not granted by this bundle: entry requires an active `platform_admin_grants`
# row plus a verified `aal2` (MFA) session. Ordinary support enters a reason.
# The single bound platform owner has an automatic, server-recorded reason.
#
# RESTOFLOW_DASHBOARD_URL is the public link on the non-admin explainer.
# Support sessions stay inside the authenticated console on this origin.
#
# Vercel project settings for this project:
#   Root directory ........ apps/admin   (NOT blank — see below)
#   Install / Build / Output / Rewrites ... come from apps/admin/vercel.json
#   Environment ........... RESTOFLOW_SUPABASE_URL
#                           RESTOFLOW_SUPABASE_ANON_KEY   (publishable/anon ONLY)
#                           RESTOFLOW_DASHBOARD_URL
#   Deployment protection . ON (this is an internal plane, not a public site)
#
# WHY Root directory = apps/admin (ADMIN-126B2 fix). A Vercel project reads a
# vercel.json ONLY from its Root Directory. With a BLANK root it would read the
# REPO-ROOT vercel.json — the PUBLIC tenant project's config — which builds the
# dashboard bundle and never runs this script, and apps/admin/vercel.json (incl.
# its SPA rewrite) would be dead. Pointing the root at apps/admin makes
# apps/admin/vercel.json authoritative: its install/build commands `cd ../..`
# back to the repo root (Vercel still checks out the whole monorepo) so this
# script and the pinned Flutter clone resolve exactly as before, and
# outputDirectory `build/web` is apps/admin/build/web. The public project's
# repo-root vercel.json + tools/vercel_build_web.sh are untouched, so
# admin_web_target_125a_test.dart still proves the console never enters the
# public build.
# ============================================================================
set -eo pipefail

FLUTTER="$(pwd)/flutter/bin/flutter"

if [ -z "$RESTOFLOW_DASHBOARD_URL" ]; then
  # Fail loudly rather than shipping a console whose non-admin link opens a
  # localhost URL nobody can reach.
  echo "RESTOFLOW_DASHBOARD_URL is not set — the non-admin link would point at the local fallback." >&2
  exit 1
fi

# The signed-in console embeds the restaurant's editor. Prepare the pinned
# local image processor once and serve it on the console's protected origin.
(cd apps/dashboard/cutout && npm ci --ignore-scripts && npm run prepare)
(cd apps/admin && "$FLUTTER" build web --release --base-href=/ \
  --dart-define=SF_PRODUCT_CUTOUT_REVIEW=true \
  --dart-define=RESTOFLOW_DEMO_MODE=false \
  --dart-define=BIZBOT_POS_TARGET="${BIZBOT_POS_TARGET:-0}" \
  --dart-define=BIZBOT_KDS_TARGET="${BIZBOT_KDS_TARGET:-0}" \
  --dart-define=BIZBOT_KIOSK_TARGET="${BIZBOT_KIOSK_TARGET:-0}" \
  --dart-define=RESTOFLOW_SUPABASE_URL="$RESTOFLOW_SUPABASE_URL" \
  --dart-define=RESTOFLOW_SUPABASE_ANON_KEY="$RESTOFLOW_SUPABASE_ANON_KEY" \
  --dart-define=RESTOFLOW_DASHBOARD_URL="$RESTOFLOW_DASHBOARD_URL")

node tools/prepare_admin_cutout.mjs
echo "platform console built: apps/admin/build/web (dashboard explainer -> $RESTOFLOW_DASHBOARD_URL)"
