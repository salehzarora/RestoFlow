// BIZBOT-STOREFRONT-CINEMATIC-001B: bounded proof for this one migration.
// This is a PostgreSQL lexical statement scanner, not a SQL reformatter.
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';

export const historicalMigrationName = '20261102140930_bizbot_storefront_cinematic_001b_appearance.sql';
export const migrationName = '20261104131256_bizbot_storefront_cinematic_001b_appearance.sql';
export const migrationVersion = '20261104131256';
export const wrapperOnlyCommit = '84d73363c218735648ab1b778337fb6ffdebfcd0';
export const finalFingerprint = 'a276aef4fdd30b35272939e51d649bff3dfeb70b6c806ecb7c2edee94ceb263b';
export const originalCommit = 'e71ab13dc258b5bc036b29a054e3744cb824d63e';
export const originalFingerprint = 'b68c7d6a74dd91179042e65f038e2b1a85c58cc6efbc0e8713871f6d34669038';
export const sha256 = (value) => createHash('sha256').update(value).digest('hex');

// PostgreSQL's semicolons inside strings, quoted identifiers, nested comments
// and dollar-quoted bodies do not end top-level statements. In particular,
// PL/pgSQL BEGIN/END inside a dollar quote is never a transaction wrapper.
export function statements(sql) {
  const result = [];
  let index = 0, first = null;
  while (index < sql.length) {
    const char = sql[index];
    if (/\s/.test(char)) { index++; continue; }
    if (sql.startsWith('--', index)) {
      const end = sql.indexOf('\n', index + 2);
      index = end < 0 ? sql.length : end + 1;
      continue;
    }
    if (sql.startsWith('/*', index)) {
      index += 2;
      let depth = 1;
      while (index < sql.length && depth) {
        if (sql.startsWith('/*', index)) { depth++; index += 2; }
        else if (sql.startsWith('*/', index)) { depth--; index += 2; }
        else index++;
      }
      assert.equal(depth, 0, 'Unterminated SQL block comment');
      continue;
    }
    first ??= index;
    if (char === "'" || char === '"') {
      const quote = char;
      const escapedString = quote === "'" && index > 0 && /[eE]/.test(sql[index - 1]) &&
        (index === 1 || !/[\w$]/.test(sql[index - 2]));
      index++;
      let closed = false;
      while (index < sql.length) {
        if (escapedString && sql[index] === '\\') { index += 2; continue; }
        if (sql[index] === quote) {
          if (sql[index + 1] === quote) { index += 2; continue; }
          index++; closed = true; break;
        }
        index++;
      }
      assert.ok(closed, 'Unterminated SQL quote');
      continue;
    }
    if (char === '$' && (index === 0 || !/[\w$]/.test(sql[index - 1]))) {
      const tag = sql.slice(index).match(/^\$(?:[A-Za-z_][A-Za-z_0-9]*)?\$/)?.[0];
      if (tag) {
        const end = sql.indexOf(tag, index + tag.length);
        assert.ok(end >= 0, 'Unterminated SQL dollar quote');
        index = end + tag.length;
        continue;
      }
    }
    index++;
    if (char === ';') {
      result.push({ start: first, end: index, text: sql.slice(first, index) });
      first = null;
    }
  }
  assert.equal(first, null, 'Unexpected unterminated top-level SQL statement');
  return result;
}

export function withoutOuterTransaction(original) {
  const all = statements(original);
  assert.ok(all.length > 2, 'Expected transaction around substantive SQL');
  const first = all[0], last = all.at(-1);
  assert.match(first.text, /^begin\s*;$/i, 'First SQL statement must be BEGIN');
  assert.match(last.text, /^commit\s*;$/i, 'Final SQL statement must be COMMIT');
  // Remove the two statement lines including their newline; all other bytes
  // (including comments, blank lines and PL/pgSQL bodies) remain untouched.
  for (const statement of [first, last]) {
    assert.ok(statement.start === 0 || original[statement.start - 1] === '\n');
    assert.equal(original[statement.end], '\n');
  }
  return original.slice(0, first.start) + original.slice(first.end + 1, last.start) + original.slice(last.end + 1);
}

export function proveWrapperOnly(original, corrected, { pinOriginal = true } = {}) {
  if (pinOriginal) assert.equal(sha256(original), originalFingerprint, 'Unrecognized original migration');
  assert.equal(corrected, withoutOuterTransaction(original), 'Only the outer BEGIN/COMMIT lines may change');
  const before = statements(original), after = statements(corrected);
  assert.deepEqual(after.map((item) => item.text), before.slice(1, -1).map((item) => item.text));
  assert.ok(after.every((item) => !/^(?:begin|commit|rollback)\s*;$/i.test(item.text)), 'Unexpected top-level transaction control');
  return {
    original_sha256: sha256(original), corrected_sha256: sha256(corrected),
    original_statements: before.length, corrected_statements: after.length,
    statement_bodies_byte_identical: true, other_bytes_preserved: true,
    removed: ['outer begin; line', 'final commit; line'],
  };
}

// The owner subsequently authorized versioned compatibility projections in
// this still-unapplied migration. Keep the historical wrapper-only proof above,
// then independently pin the exact reviewed final SQL and transaction boundary.
export function proveFinalMigration(sql) {
  assert.equal(sha256(sql), finalFingerprint, 'Unreviewed final migration bytes');
  const all = statements(sql);
  assert.ok(all.every(item => !/^(?:begin|commit|rollback)\s*;$/i.test(item.text)), 'Unexpected top-level transaction control');
  for (const identity of ['app.storefront_content_read_v1', 'app.get_restaurant_storefront_content_v1',
    'public.get_restaurant_storefront_content_v1', 'app.list_storefront_content_media_v1',
    'public.list_storefront_content_media_v1', 'public.storefront_menu_v4']) {
    assert.ok(!all.some(item => item.text.toLowerCase().startsWith(`create or replace function ${identity}(`) ||
      item.text.toLowerCase().startsWith(`create function ${identity}(`)), `Legacy reader must remain unchanged: ${identity}`);
  }
  return { final_sha256: sha256(sql), final_statements: all.length, no_embedded_transaction: true, legacy_readers_unchanged: true };
}

export function requireEphemeralCi(env) {
  assert.equal(env.GITHUB_ACTIONS, 'true', 'Only a disposable GitHub Actions runner is authorized');
  assert.equal(env.CI, 'true');
  assert.equal(env.CINEMATIC_EPHEMERAL, 'BIZBOT-STOREFRONT-CINEMATIC-001B', 'Explicit isolated integration lane marker required');
  assert.ok(env.GITHUB_RUN_ID && /^\d+$/.test(env.GITHUB_RUN_ID));
  assert.ok(env.RUNNER_TEMP && env.GITHUB_WORKSPACE);
  for (const name of ['SUPABASE_ACCESS_TOKEN', 'SUPABASE_DB_PASSWORD', 'SUPABASE_DB_URL', 'SUPABASE_WORKDIR',
    'SUPABASE_SERVICES_HOSTNAME', 'DOCKER_HOST', 'DOCKER_CONTEXT', 'PGHOST', 'PGSERVICE', 'PGSERVICEFILE']) {
    assert.ok(!env[name], `Unexpected endpoint/credential override: ${name}`);
  }
}

// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-CINEMATIC-PROOF-001: the exact reviewed
// migration sequence. The #379 target must follow its exact predecessor and the
// exact 183-migration prefix of main 0df86dcb, then 001D, the reviewed PR380 product and scene migrations, the background
// clarity contract, and then exactly the reviewed successors pinned in `excludedSuccessors`
// (BIZBOT-STOREFRONT-CINEMATIC-P2-G1-PIN-001), in that order. Anything else is refused
// until a reviewed change extends this pin: it is not a generic mechanism.
export const predecessorName = '20261102015942_bizbot_storefront_seo_discovery_001.sql';
export const predecessorVersion = '20261102015942';
export const prefixNamesFingerprint = '6ee60a7fc86607ebbcd69492f551f673622336c4476823ee8a2c014106f15643';
export const followUpName = '20261104141959_bizbot_zcredit_001d_server_ledger.sql';
export const followUpVersion = '20261104141959';
export const followUpFingerprint = '468768f89029a0fb131869f754d5374127930b8bf05b48cd8de19d645546352e';
// Every function the reviewed #379 target creates or replaces.
export const followupMigrations = Object.freeze([
  Object.freeze({ name: '20261105025413_bizbot_storefront_visual_parity_product_media.sql',
    sha256: 'a901a709970b4629b22357743831aab687c2882fe066776dd7913b82c29c77d5' }),
  Object.freeze({ name: '20261105025604_bizbot_storefront_visual_parity_scene.sql',
    sha256: '7bfac52a707b20fdf9b67a466d84290a7565fe574850ce1e992c093d5f19b520' }),
  Object.freeze({ name: '20261105141815_bizbot_storefront_background_clarity_001_api.sql',
    sha256: 'e5cf4b2840837facc5699cecb154689a7439383ac4d6650f13746d5e68bd8504' }),
]);
// BIZBOT-STOREFRONT-CINEMATIC-P2-G1-PIN-001: the reviewed migrations after the visual
// follow-ups, pinned by name and raw-byte SHA-256 in this exact order: the #386 POS duty
// migration, the P2 G1 payment migration and the site-theme migration. The normal database suite applies all three; the
// historical #379 proofs (the atomicity / follow-up plan and the visual-release plan) stop
// before the first of them. Nothing is discovered from the directory: a later migration is
// refused until a reviewed change adds its own pin here.
// BIZBOT-STOREFRONT-MOBILE-ORDERING-UX-002: one exact acknowledged successor;
// its separate lifecycle plan below applies only this file after the visual release.
export const siteThemeSuccessor = Object.freeze({ label: 'site theme',
  name: '20261110150043_bizbot_storefront_site_theme_001.sql',
  sha256: '98195ffeece9ca1058409537b691db17ccde013a55c67964c18dcc95e86b3e72' });
export const menuBannerSuccessor = Object.freeze({ label: 'menu banner',
  name: '20261111170713_bizbot_storefront_menu_banner_001.sql',
  sha256: '6661d0b97a12bbcf181d0bf12d43a64995d2def1bf5b11348a7b55795d2446b3' });
export const detailOriginalSuccessor = Object.freeze({ label: 'product detail original',
  name: '20261112011934_bizbot_storefront_product_detail_original_001.sql',
  sha256: 'c92d70304045a171de8660b8eaefc27f8df2072e6f213e0a28bfda49a1af3c73' });
// PROPOSED PR397 responsive extension: requires the owner's reserved-file exception.
export const responsiveBannerSuccessor = Object.freeze({ label: 'responsive banner',
  name: '20261113134741_bizbot_storefront_responsive_banner_001.sql',
  sha256: '734c339d116a3ae4d64544676bda78cc17d543f1f7d2ce95c23f884a8d2dd75d' });
// WELCOME-EDITOR-001: one exact optional-media successor, local CI only.
export const welcomeVideoSuccessor = Object.freeze({ label: 'welcome video',
  name: '20261116160533_bizbot_storefront_welcome_video_001.sql',
  sha256: 'c937eddae6c310d8a1c42a42c260d2e0c8765cc3a2647ba54d010b640366cfd9' });
export const excludedSuccessors = Object.freeze([
  Object.freeze({ label: 'POS duty', name: '20261108085442_bizbot_pos_long_shift_alerts_001.sql',
    sha256: '7bd3b8946cde2979519a4e302c6c5ecef25399725234072df617359168b4a865' }),
  Object.freeze({ label: 'G1', name: '20261109143313_bizbot_zcredit_001e_drop_evidence_001.sql',
    sha256: '1ac9a99048c0755a982d197099a7aed27d802a67ea02b38254b79453b92bad95' }),
  siteThemeSuccessor,
  menuBannerSuccessor,
  detailOriginalSuccessor,
  responsiveBannerSuccessor,
  welcomeVideoSuccessor,
  Object.freeze({ label: 'POS customer suggestions', name: '20261126170723_bizbot_pos_branch_customer_suggestions_001.sql', sha256: '28745cf2f684b325a5991e372785cbe2b14687d00506719ccf9e6adb7491d6cf' }),
  Object.freeze({ label: 'storefront price consent', name: '20261203150900_storefront_price_consent_001.sql',
    sha256: 'f5c2ae6be41a65cf365b8ec2fe1442c13ffce830e4460ab3790a6537af358bac' }),
  // BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 (D-073 point 5): the card lookup reservation.
  Object.freeze({ label: 'card lookup reservation', name: '20261205120000_bizbot_zcredit_001e_lookup_reservation_001.sql',
    sha256: '2c58ef515056497226ebbd6d4d230d632947b9558ba7af9285f7f4c8fa3fdf92' }),
  // BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 (D-074, PROPOSED): pinned for the local and CI proof
  // only; applying it to a hosted project needs its own review and approval.
  Object.freeze({ label: 'ZC 001F no-charge free', name: '20261205130000_bizbot_zcredit_001f_live_flows_no_charge_001.sql',
    sha256: '999898f4722384b55e0a13589a047979cac158a37e7d998bdbdc1f68d1045bce' }),
  // BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-ATTEMPT-CAP-001 (D-075): one newly created LIVE attempt per bounded
  // pilot revision; pinned for the local and CI proof only; applying it to a hosted project needs its own approval.
  Object.freeze({ label: 'ZC 001F LIVE attempt cap', name: '20261205140000_bizbot_zcredit_001f_live_attempt_cap_001.sql',
    sha256: 'a5f05f345d95dc135f8e849913df73c23dc56ce4fe36c268d7ef63a1c2feaf57' }),
  Object.freeze({ label: 'POS customer directory', name: '20261207144230_pos_customer_directory_001.sql', sha256: '36399f00436cfde02a0eed97a8fc105ef92aa912f29c1e7b511f3371ab90a572' }),
  Object.freeze({ label: 'POS branch open order IDs', name: '20261208224844_bizbot_pos_open_sync_001_branch_open_order_ids.sql', sha256: '6f107d6bbd3492203e4681f1d3609cccac7a34a5aea4adfb981b4d35985d5404' }),
  Object.freeze({ label: 'POS order board page', name: '20261208232003_bizbot_pos_order_usability_002_board_page.sql', sha256: 'c4a7f2b599185e32f3dc5bf827391e5c99ebba39ff5748a5c70d707f99187fe5' }),
  Object.freeze({ label: 'Dashboard overview order and payment reads', name: '20261209120330_bizbot_dashboard_owner_overview_001_contributors.sql', sha256: '4876994f104c38e389010936640d8aeb417d669bbd974669abb796b3751e2e70' }),
  Object.freeze({ label: 'POS cashier shift alerts and intake status', name: '20261210180326_bizbot_pos_cashier_shift_ring_002.sql', sha256: '598c525e2361a189934dd98989d807975dc577c8a694bc5bde094fdfeb1ac6d9' }),
  Object.freeze({ label: 'POS continuous device ring', name: '20261212120000_bizbot_pos_device_ring_003.sql', sha256: '4e0b41f7cb2159accff37139ff557404cbd2956e317490d66494ed0de72b4fc6' }),
  Object.freeze({ label: 'POS device alert delivery acknowledgement', name: '20261212120100_bizbot_pos_device_ring_ack_003.sql', sha256: '576640a2470cb9fc28a0ca6521217f689eddc0b599bab33801f193ab8d247f2a' }),
  Object.freeze({ label: 'Dashboard owner ring settings', name: '20261212125225_bizbot_dashboard_ring_owner_004.sql', sha256: 'a02afb801ec65c5f9eecdc5c75f8bbda49d0b2f37016be9a921277a3414c8c87' }),
  Object.freeze({ label: 'Web delivery settings', name: '20261212142758_bizbot_web_delivery_settings_001.sql', sha256: 'cd6af5660cba2945b5e0181ece0bffe60237a48787e4d070cd1a840a6e7a3e22' }),
  Object.freeze({ label: 'Web delivery lifecycle', name: '20261212142814_bizbot_web_delivery_lifecycle_001.sql', sha256: 'dadf8407bc2bb4f6a408ad7f3e33eaff27b191c8b589d9a62859cc78695b4478' }),
  Object.freeze({ label: 'Web delivery reporting', name: '20261212143612_bizbot_web_delivery_reporting_001.sql', sha256: 'd854b2493a2c9b2e9476aeaca6f76f73079e8365c4ab574d8be9d999f525cda1' }),
  Object.freeze({ label: 'Web order fulfillment', name: '20261212210500_bizbot_web_fulfillment_002.sql', sha256: '72167a8e662b76474ad5a3aeb80ce65d002c5e29571ff94ce9af4e1c43dabac3' }),
  Object.freeze({ label: 'POS general order note', name: '20261212210525_bizbot_pos_order_note.sql', sha256: '3aae75c31bb131f6d0d2331443fa0b49238f623b8d6759f23eb71476a60add14' }),
  Object.freeze({ label: 'Kitchen delivery print', name: '20261212210630_bizbot_web_fulfillment_print_002.sql', sha256: '622de08141e6165acf04696d64d6921b085098e37bdd5c71e56a529cad70f36f' }),
  Object.freeze({ label: 'Floor studio section plans', name: '20261214004417_bizbot_floor_studio_contract_001.sql', sha256: '80cc10f57e4e5bd75dd5f0c6f1508d8b4e173ad00a70192f78efc377735b64b7' }),
  Object.freeze({ label: 'POS branch contact settings', name: '20261214175532_bizbot_pos_contact_settings_001.sql', sha256: '0c90233505880e8911538659fd01b5e85106fb14bf1b26f26463384469033c64' }),
  Object.freeze({ label: 'Device build reports', name: '20261216170100_bizbot_admin_device_build_001.sql', sha256: '35e6073be077e7558ecc4b0fead668f5c526fc048ab4d264528b3a5e90935e5e' }),
  Object.freeze({ label: 'Platform operations read', name: '20261216172500_bizbot_admin_operations_001.sql', sha256: 'e59428584fb862e9bf1c86b80b99dd44244a62e627528a212ef8c7b4a374c156' }),
  Object.freeze({ label: 'Admin restaurant operations safe read', name: '20261216192041_bizbot_admin_ops_db_002.sql', sha256: '406b8104c4184af271e4ca405ded0e2e39e9fdfea180f8792a54ca849ccf04d4' }),
  Object.freeze({ label: 'Platform owner scoped settings', name: '20261216233000_bizbot_platform_owner_001.sql', sha256: '531ec93d8749a3b53f0cb27b11305aab6702a600f35e6659d436ee53138acad4' }),
  Object.freeze({ label: 'Platform owner restaurant management', name: '20261217001000_bizbot_platform_owner_management_002.sql', sha256: '5382e896adf71a81615948e35cf409b656aa096b3ebe4c5916b6db89cb95a445' }),
  Object.freeze({ label: 'Platform owner invoker boundary', name: '20261217003600_bizbot_platform_owner_rpc_boundary_003.sql', sha256: 'd0524c182e5336245fe6a4bf6838198162354fb78302c6a0ce5eca424b7da3ee' }),
  Object.freeze({ label: 'Admin branch roster and revoked devices', name: '20261217121120_bizbot_admin_roster_001.sql', sha256: '06c0dbc5cba1d3afa1e4929aa8ac40a3cf976c61ea6e1afd493b26d4e1aa73e5' }),
  Object.freeze({ label: 'Roster with automatic and retired terminal shifts', name: '20261217161043_bizbot_admin_roster_002.sql', sha256: 'f23525d2f34d739c6d545c4a48e6b10291025e33def369b67bf7583c28bc1d16' }),
  Object.freeze({ label: 'Temporary staff exclusion on paired devices', name: '20261217162912_bizbot_admin_roster_003.sql', sha256: 'b14bb267c1a6e116ce76f24cf907b57a99c76ddc3d3ab9529fa4136842fe4b29' }),
]);

export const targetFunctions = [
  'app.get_restaurant_storefront_content_v2', 'app.list_storefront_content_media_v2', 'app.set_restaurant_storefront_content_v1',
  'app.storefront_content_document_shape_v1', 'app.storefront_content_media_in_use_v1', 'app.storefront_content_read_v2',
  'app.storefront_content_repoint_media_v1', 'public.get_restaurant_storefront_content_v2',
  'public.list_storefront_content_media_v2', 'public.storefront_menu_v5',
];
const migrationFileName = /^\d{14}_[a-z0-9][a-z0-9_]*\.sql$/;
// The supported runner applies each file atomically; top-level transaction
// control would split that apply. Dollar-quoted PL/pgSQL BEGIN/END never matches.
const transactionControl = /^(?:begin|start\s+transaction|commit|end|rollback|abort|savepoint|release|prepare\s+transaction)\b/i;

export function topLevelTransactionControl(sql) {
  return statements(sql).filter((item) => transactionControl.test(item.text)).map((item) => item.text);
}

export function proveFollowUpMigration(bytes) {
  assert.ok(Buffer.isBuffer(bytes), 'Migration sources must be raw bytes');
  // Structure first, then the reviewed bytes, so that each refusal names its cause.
  const sql = bytes.toString('utf8');
  assert.ok(topLevelTransactionControl(sql).length === 0, 'Unexpected top-level transaction control in the 001D follow-up');
  assert.equal(sha256(bytes), followUpFingerprint, 'Unreviewed 001D follow-up bytes');
  return { follow_up_sha256: sha256(bytes), follow_up_statements: statements(sql).length, follow_up_no_embedded_transaction: true };
}

// `sources` is the migration directory as [name, raw bytes] pairs in the order
// the supported CLI applies them (byte-wise file-name order). Nothing is sorted
// or filtered here: the caller's exact listing and exact bytes are proved.
export function proveMigrationSequence(sources) {
  assert.ok(Array.isArray(sources) && sources.length > 0, 'Expected the migration directory listing');
  assert.ok(sources.every((entry) => Array.isArray(entry) && entry.length === 2 && Buffer.isBuffer(entry[1])),
    'Migration sources must be raw bytes');
  const names = sources.map(([name]) => name);
  for (const name of names) {
    assert.match(String(name), migrationFileName, 'Migration file names must be a 14-digit version, a lower-case name and .sql');
  }
  const versions = names.map((name) => name.slice(0, 14));
  assert.equal(new Set(versions).size, versions.length, 'Duplicate migration version');
  assert.ok(versions.every((version, index) => index === 0 || version > versions[index - 1]),
    'Migration versions must be strictly ascending');
  const index = names.indexOf(migrationName);
  assert.ok(index >= 0, 'Missing the exact #379 target migration');
  assert.equal(names[index - 1], predecessorName, 'The #379 target must directly follow its exact predecessor');
  const prefixNames = sha256(names.slice(0, index).join('\n'));
  assert.equal(prefixNames, prefixNamesFingerprint, 'Unreviewed migration sequence before the #379 target');
  const later = names.slice(index + 1);
  assert.ok(later.includes(followUpName), 'Missing the reviewed 001D follow-up migration');
  if (later[0] !== followUpName) {
    assert.ok(!later.includes(followUpName), 'Interleaved migration between the #379 target and the 001D follow-up');
    assert.fail('Unknown migration after the #379 target');
  }
  assert.deepEqual(later, [followUpName, ...followupMigrations.map(item => item.name), ...excludedSuccessors.map(item => item.name)],
    'Unexpected migration sequence after the #379 target');
  const bytes = new Map(sources);
  for (const pin of excludedSuccessors) {
    assert.equal(sha256(bytes.get(pin.name)), pin.sha256, `Unreviewed ${pin.label} successor bytes`);
  }
  proveFinalMigration(bytes.get(migrationName).toString('utf8'));
  const followUp = proveFollowUpMigration(bytes.get(followUpName));
  const visualFollowups = followupMigrations.map(pin => {
    const bytes = new Map(sources).get(pin.name);
    assert.ok(Buffer.isBuffer(bytes), 'Visual follow-up migration sources must be raw bytes');
    assert.equal(topLevelTransactionControl(bytes.toString('utf8')).length, 0, 'Unexpected transaction control in a visual follow-up');
    assert.equal(sha256(bytes), pin.sha256, 'Unreviewed visual follow-up bytes');
    return { name: pin.name, version: pin.name.slice(0, 14), sha256: pin.sha256,
      statements: statements(bytes.toString('utf8')).length, no_embedded_transaction: true };
  });
  // A renamed or copied migration cannot carry the reviewed bytes elsewhere.
  for (const [name, value] of sources) {
    const digest = sha256(value);
    for (const pin of excludedSuccessors) assert.ok(name === pin.name || digest !== pin.sha256, `Reviewed ${pin.label} bytes may appear only under their pinned name`);
    for (const pin of followupMigrations) assert.ok(name === pin.name || digest !== pin.sha256, 'Reviewed visual bytes may appear only under their pinned name');
    assert.ok(name === migrationName || digest !== finalFingerprint, 'The reviewed #379 target bytes may appear only under its pinned name');
    assert.ok(name === followUpName || digest !== followUpFingerprint, 'The reviewed 001D bytes may appear only under their pinned name');
  }
  // The historical plans end before the first pinned successor. The exact sequence proved above puts that
  // boundary right after the last visual follow-up: the complete listing minus the three pinned successors.
  const historicalEnd = names.indexOf(excludedSuccessors[0].name);
  assert.equal(historicalEnd, names.length - excludedSuccessors.length, 'The pinned successors must be the final migrations');
  return {
    historical_names: names.slice(0, historicalEnd),
    target_prefix: names.slice(0, index + 1),
    visual_followups: visualFollowups,
    summary: { migrations: names.length, before_target: index, predecessor: predecessorName, target: migrationName,
      later_than_target: later, prefix_names_sha256: prefixNames, ...followUp, visual_followups: visualFollowups,
      excluded_successors: excludedSuccessors },
  };
}

// The disposable workdir of the late-failure and target-only phases: the exact
// sources before the #379 target, then the given target bytes (the broken copy,
// or the tracked bytes). The 001D follow-up is never part of it.
export function targetPrefixSources(sources, targetBytes) {
  assert.ok(Buffer.isBuffer(targetBytes), 'Migration sources must be raw bytes');
  const { target_prefix: prefix } = proveMigrationSequence(sources);
  const bytes = new Map(sources);
  return prefix.map((name) => [name, name === migrationName ? targetBytes : bytes.get(name)]);
}

// The historical #379 / PR380 regression fixture: #379 and its visual follow-ups applied, the payment
// migration 001D not yet applied. It reproduces that historical shape only (001D has since been applied
// on hosted); the three pinned successors lie outside the historical interval as well.
// Validate the complete checkout first, then omit 001D from the historical proof's own interval.
// This never edits a tracked file or authorizes a hosted history repair.
export function visualReleaseSources(sources) {
  const { historical_names } = proveMigrationSequence(sources);
  const bytes = new Map(sources);
  return historical_names.filter(name => name !== followUpName).map(name => [name, bytes.get(name)]);
}

// A separate, current lifecycle stack: the exact 187-file visual release followed
// by only the acknowledged site-theme migration. The historical plans above are
// unchanged. Validate the complete directory before producing this 188-file plan;
// 001D, POS duty and G1 are never included or applied by this phase.
export function siteThemeReleaseSources(sources) {
  const visual = visualReleaseSources(sources);
  const bytes = new Map(sources);
  return [...visual, [siteThemeSuccessor.name, bytes.get(siteThemeSuccessor.name)]];
}

// PROPOSED UX003 extension — subject to a NEW scoped coordination ACK.
// Each builder validates the whole exact directory, then adds one named file.
// Existing historical and site-theme plans retain their exact contents/sizes.
export function menuBannerReleaseSources(sources) {
  const theme = siteThemeReleaseSources(sources);
  const bytes = new Map(sources);
  return [...theme, [menuBannerSuccessor.name, bytes.get(menuBannerSuccessor.name)]];
}
export function detailOriginalReleaseSources(sources) {
  const banner = menuBannerReleaseSources(sources);
  const bytes = new Map(sources);
  return [...banner, [detailOriginalSuccessor.name, bytes.get(detailOriginalSuccessor.name)]];
}

// A distinct 191-file lifecycle plan; every prior plan keeps its exact sources.
export function responsiveBannerReleaseSources(sources) {
  const detail = detailOriginalReleaseSources(sources);
  const bytes = new Map(sources);
  return [...detail, [responsiveBannerSuccessor.name, bytes.get(responsiveBannerSuccessor.name)]];
}

// A separate current 192-file lifecycle. All historical plans stay exact.
export function welcomeVideoReleaseSources(sources) {
  const responsive = responsiveBannerReleaseSources(sources);
  const bytes = new Map(sources);
  return [...responsive, [welcomeVideoSuccessor.name, bytes.get(welcomeVideoSuccessor.name)]];
}
