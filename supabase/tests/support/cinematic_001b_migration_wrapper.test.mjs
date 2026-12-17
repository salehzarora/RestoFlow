import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';
import {
  migrationName, historicalMigrationName, originalCommit, wrapperOnlyCommit, proveWrapperOnly, proveFinalMigration, requireEphemeralCi,
  statements, withoutOuterTransaction, finalFingerprint, sha256, predecessorName, predecessorVersion, prefixNamesFingerprint,
  followUpName, followUpVersion, followUpFingerprint, targetFunctions, topLevelTransactionControl, proveFollowUpMigration,
  proveMigrationSequence, targetPrefixSources, followupMigrations, visualReleaseSources, excludedSuccessors,
  siteThemeSuccessor, siteThemeReleaseSources,
  menuBannerSuccessor, menuBannerReleaseSources, detailOriginalSuccessor, detailOriginalReleaseSources,
  responsiveBannerSuccessor, responsiveBannerReleaseSources,
  welcomeVideoSuccessor, welcomeVideoReleaseSources,
} from './cinematic_001b_migration_contract.mjs';

test('historical migration removed exactly two outer statement lines', () => {
  const original = execFileSync('git', ['show', `${originalCommit}:supabase/migrations/${historicalMigrationName}`], { encoding: 'utf8' });
  const corrected = execFileSync('git', ['show', `${wrapperOnlyCommit}:supabase/migrations/${historicalMigrationName}`], { encoding: 'utf8' });
  const proof = proveWrapperOnly(original, corrected);
  assert.equal(proof.corrected_statements, 11);
  assert.equal(proof.corrected_sha256, '478e950e8e3ac571e439b9dc8a4ae757db7e1e53c234d8f2fb30e9c3343b0462');
});

test('final authorized compatibility migration is pinned, atomic and preserves legacy readers', () => {
  const sql = readFileSync(new URL(`../../migrations/${migrationName}`, import.meta.url), 'utf8').replaceAll('\r\n', '\n');
  const proof = proveFinalMigration(sql);
  assert.equal(proof.legacy_readers_unchanged, true);
  assert.throws(() => proveFinalMigration(sql + '\ncommit;\n'));
  assert.throws(() => proveFinalMigration(sql.replace('storefront_menu_v5', 'storefront_menu_v4')));
});

const wrapped = `-- do not remove this begin;\nbegin;\n\n/* outer /* inner ; */ comment */\ncreate function f() returns void language plpgsql as $body$\nbegin perform ';'; /* commit; */ end;\n$body$;\nselect E'quote\\\';inside', 'doubled'';', "quoted;";\n\ncommit;\n-- keep the tail\n`;

test('scanner respects nested comments, quoted strings and PL/pgSQL bodies', () => {
  assert.equal(statements(wrapped).length, 4);
  const corrected = withoutOuterTransaction(wrapped);
  const proof = proveWrapperOnly(wrapped, corrected, { pinOriginal: false });
  assert.equal(proof.corrected_statements, 2);
  assert.match(corrected, /begin perform ';';/);
  assert.match(corrected, /^-- do not remove this begin;/);
  assert.match(corrected, /-- keep the tail\n$/);
});

test('comment-only or function-body changes fail the byte-preservation proof', () => {
  const corrected = withoutOuterTransaction(wrapped);
  assert.throws(() => proveWrapperOnly(wrapped, corrected.replace('keep the tail', 'changed'), { pinOriginal: false }));
  assert.throws(() => proveWrapperOnly(wrapped, corrected.replace("perform ';'", "perform 'x'"), { pinOriginal: false }));
});

test('unclosed lexical constructs and SQL after final COMMIT fail closed', () => {
  for (const sql of ["select 'broken;", 'select "broken;', '/* broken;', 'do $x$ begin; end;', 'select 1']) {
    assert.throws(() => statements(sql));
  }
  assert.throws(() => withoutOuterTransaction(`${wrapped}select 1;\n`));
  assert.throws(() => withoutOuterTransaction('select 1;\ncommit;\n'));
});

test('local host and unmarked CI are rejected before any command executes', () => {
  assert.throws(() => requireEphemeralCi({}));
  assert.throws(() => requireEphemeralCi({ GITHUB_ACTIONS: 'true', CI: 'true' }));
});

test('ephemeral lane rejects remote endpoint and credential overrides', () => {
  const env = { GITHUB_ACTIONS: 'true', CI: 'true', CINEMATIC_EPHEMERAL: 'BIZBOT-STOREFRONT-CINEMATIC-001B', GITHUB_RUN_ID: '123', RUNNER_TEMP: '/tmp/runner', GITHUB_WORKSPACE: '/tmp/repo' };
  assert.doesNotThrow(() => requireEphemeralCi(env));
  for (const name of ['SUPABASE_ACCESS_TOKEN', 'SUPABASE_DB_PASSWORD', 'SUPABASE_DB_URL', 'SUPABASE_WORKDIR', 'SUPABASE_SERVICES_HOSTNAME', 'DOCKER_HOST', 'DOCKER_CONTEXT', 'PGHOST', 'PGSERVICE', 'PGSERVICEFILE']) {
    assert.throws(() => requireEphemeralCi({ ...env, [name]: 'unexpected' }));
  }
});

// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001D-CINEMATIC-PROOF-001: the exact reviewed sequence.
const root = fileURLToPath(new URL('../../../', import.meta.url));
const migrationsDirectory = join(root, 'supabase/migrations');
// A Windows checkout with core.autocrlf writes the LF blobs as CRLF in the
// working tree. Only a file Git reports as `i/lf w/crlf` is converted back;
// every other byte, including a committed CRLF, reaches the contract as is.
const checkoutConverted = new Set(execFileSync('git', ['ls-files', '--eol', '--', 'supabase/migrations'], { cwd: root, encoding: 'utf8' })
  .split('\n').filter((line) => /^i\/lf\s+w\/crlf\s/.test(line)).map((line) => line.slice(line.indexOf('\t') + 1)));
const checkoutBytes = (name) => {
  const bytes = readFileSync(join(migrationsDirectory, name));
  return checkoutConverted.has(`supabase/migrations/${name}`) ? Buffer.from(bytes.toString('latin1').replaceAll('\r\n', '\n'), 'latin1') : bytes;
};
const sources = readdirSync(migrationsDirectory).sort().map((name) => [name, checkoutBytes(name)]);
const bytesOf = (name) => sources.find(([item]) => item === name)[1];
const byName = ([a], [b]) => (a < b ? -1 : a > b ? 1 : 0);
const adding = (...entries) => [...sources, ...entries].sort(byName);
const without = (list, name) => list.filter(([item]) => item !== name);
const replacing = (name, bytes) => sources.map(([item, value]) => [item, item === name ? bytes : value]);
const sql = (text) => Buffer.from(text);
const crlf = (bytes) => Buffer.from(bytes.toString('latin1').replaceAll('\n', '\r\n'), 'latin1');
// Strict assert appends its diff to a custom message; the runner's receipt keeps
// only the first line, so the refusal is identified by that line.
const failsWith = (message) => (error) => error.message.split('\n')[0] === message;
const refuses = (list, message) => assert.throws(() => proveMigrationSequence(list), failsWith(message));

const successorNames = excludedSuccessors.map(item => item.name);
const [posDutySuccessor, g1Successor] = excludedSuccessors;

test('the sequence pins #379, payment 001D, product helpers, scene, background clarity and later successors', () => {
  assert.deepEqual(proveMigrationSequence(sources).summary, {
    migrations: 225, before_target: 183, predecessor: predecessorName, target: migrationName, later_than_target: [followUpName, ...followupMigrations.map(item => item.name), ...successorNames],
    prefix_names_sha256: prefixNamesFingerprint, follow_up_sha256: followUpFingerprint, follow_up_statements: 125,
    follow_up_no_embedded_transaction: true,
    visual_followups: followupMigrations.map(pin => ({ ...pin, version: pin.name.slice(0, 14), statements: statements(bytesOf(pin.name).toString('utf8')).length, no_embedded_transaction: true })),
    excluded_successors: [
      { label: 'POS duty', name: '20261108085442_bizbot_pos_long_shift_alerts_001.sql', sha256: '7bd3b8946cde2979519a4e302c6c5ecef25399725234072df617359168b4a865' },
      { label: 'G1', name: '20261109143313_bizbot_zcredit_001e_drop_evidence_001.sql', sha256: '1ac9a99048c0755a982d197099a7aed27d802a67ea02b38254b79453b92bad95' },
      { label: 'site theme', name: '20261110150043_bizbot_storefront_site_theme_001.sql', sha256: '98195ffeece9ca1058409537b691db17ccde013a55c67964c18dcc95e86b3e72' },
      { label: 'menu banner', name: '20261111170713_bizbot_storefront_menu_banner_001.sql', sha256: '6661d0b97a12bbcf181d0bf12d43a64995d2def1bf5b11348a7b55795d2446b3' },
      { label: 'product detail original', name: '20261112011934_bizbot_storefront_product_detail_original_001.sql', sha256: 'c92d70304045a171de8660b8eaefc27f8df2072e6f213e0a28bfda49a1af3c73' },
      { label: 'responsive banner', name: '20261113134741_bizbot_storefront_responsive_banner_001.sql', sha256: '734c339d116a3ae4d64544676bda78cc17d543f1f7d2ce95c23f884a8d2dd75d' },
      { label: 'welcome video', name: '20261116160533_bizbot_storefront_welcome_video_001.sql', sha256: 'c937eddae6c310d8a1c42a42c260d2e0c8765cc3a2647ba54d010b640366cfd9' },
      { label: 'POS customer suggestions', name: '20261126170723_bizbot_pos_branch_customer_suggestions_001.sql', sha256: '28745cf2f684b325a5991e372785cbe2b14687d00506719ccf9e6adb7491d6cf' },
      { label: 'storefront price consent', name: '20261203150900_storefront_price_consent_001.sql', sha256: 'f5c2ae6be41a65cf365b8ec2fe1442c13ffce830e4460ab3790a6537af358bac' },
      { label: 'card lookup reservation', name: '20261205120000_bizbot_zcredit_001e_lookup_reservation_001.sql', sha256: '2c58ef515056497226ebbd6d4d230d632947b9558ba7af9285f7f4c8fa3fdf92' },
      { label: 'ZC 001F no-charge free', name: '20261205130000_bizbot_zcredit_001f_live_flows_no_charge_001.sql', sha256: '999898f4722384b55e0a13589a047979cac158a37e7d998bdbdc1f68d1045bce' },
      { label: 'ZC 001F LIVE attempt cap', name: '20261205140000_bizbot_zcredit_001f_live_attempt_cap_001.sql', sha256: 'a5f05f345d95dc135f8e849913df73c23dc56ce4fe36c268d7ef63a1c2feaf57' },
      { label: 'POS customer directory', name: '20261207144230_pos_customer_directory_001.sql', sha256: '36399f00436cfde02a0eed97a8fc105ef92aa912f29c1e7b511f3371ab90a572' },
      { label: 'POS branch open order IDs', name: '20261208224844_bizbot_pos_open_sync_001_branch_open_order_ids.sql', sha256: '6f107d6bbd3492203e4681f1d3609cccac7a34a5aea4adfb981b4d35985d5404' },
      { label: 'POS order board page', name: '20261208232003_bizbot_pos_order_usability_002_board_page.sql', sha256: 'c4a7f2b599185e32f3dc5bf827391e5c99ebba39ff5748a5c70d707f99187fe5' },
      { label: 'Dashboard overview order and payment reads', name: '20261209120330_bizbot_dashboard_owner_overview_001_contributors.sql', sha256: '4876994f104c38e389010936640d8aeb417d669bbd974669abb796b3751e2e70' },
      { label: 'POS cashier shift alerts and intake status', name: '20261210180326_bizbot_pos_cashier_shift_ring_002.sql', sha256: '598c525e2361a189934dd98989d807975dc577c8a694bc5bde094fdfeb1ac6d9' },
      { label: 'POS continuous device ring', name: '20261212120000_bizbot_pos_device_ring_003.sql', sha256: '4e0b41f7cb2159accff37139ff557404cbd2956e317490d66494ed0de72b4fc6' },
      { label: 'POS device alert delivery acknowledgement', name: '20261212120100_bizbot_pos_device_ring_ack_003.sql', sha256: '576640a2470cb9fc28a0ca6521217f689eddc0b599bab33801f193ab8d247f2a' },
      { label: 'Dashboard owner ring settings', name: '20261212125225_bizbot_dashboard_ring_owner_004.sql', sha256: 'a02afb801ec65c5f9eecdc5c75f8bbda49d0b2f37016be9a921277a3414c8c87' },
      { label: 'Web delivery settings', name: '20261212142758_bizbot_web_delivery_settings_001.sql', sha256: 'cd6af5660cba2945b5e0181ece0bffe60237a48787e4d070cd1a840a6e7a3e22' },
      { label: 'Web delivery lifecycle', name: '20261212142814_bizbot_web_delivery_lifecycle_001.sql', sha256: 'dadf8407bc2bb4f6a408ad7f3e33eaff27b191c8b589d9a62859cc78695b4478' },
      { label: 'Web delivery reporting', name: '20261212143612_bizbot_web_delivery_reporting_001.sql', sha256: 'd854b2493a2c9b2e9476aeaca6f76f73079e8365c4ab574d8be9d999f525cda1' },
      { label: 'Web order fulfillment', name: '20261212210500_bizbot_web_fulfillment_002.sql', sha256: '72167a8e662b76474ad5a3aeb80ce65d002c5e29571ff94ce9af4e1c43dabac3' },
      { label: 'POS general order note', name: '20261212210525_bizbot_pos_order_note.sql', sha256: '3aae75c31bb131f6d0d2331443fa0b49238f623b8d6759f23eb71476a60add14' },
      { label: 'Kitchen delivery print', name: '20261212210630_bizbot_web_fulfillment_print_002.sql', sha256: '622de08141e6165acf04696d64d6921b085098e37bdd5c71e56a529cad70f36f' },
      { label: 'Floor studio section plans', name: '20261214004417_bizbot_floor_studio_contract_001.sql', sha256: '80cc10f57e4e5bd75dd5f0c6f1508d8b4e173ad00a70192f78efc377735b64b7' },
      { label: 'POS branch contact settings', name: '20261214175532_bizbot_pos_contact_settings_001.sql', sha256: '0c90233505880e8911538659fd01b5e85106fb14bf1b26f26463384469033c64' },
      { label: 'Device build reports', name: '20261216170100_bizbot_admin_device_build_001.sql', sha256: '35e6073be077e7558ecc4b0fead668f5c526fc048ab4d264528b3a5e90935e5e' },
      { label: 'Platform operations read', name: '20261216172500_bizbot_admin_operations_001.sql', sha256: 'e59428584fb862e9bf1c86b80b99dd44244a62e627528a212ef8c7b4a374c156' },
      { label: 'Admin restaurant operations safe read', name: '20261216192041_bizbot_admin_ops_db_002.sql', sha256: '406b8104c4184af271e4ca405ded0e2e39e9fdfea180f8792a54ca849ccf04d4' },
      { label: 'Platform owner scoped settings', name: '20261216233000_bizbot_platform_owner_001.sql', sha256: '531ec93d8749a3b53f0cb27b11305aab6702a600f35e6659d436ee53138acad4' },
      { label: 'Platform owner restaurant management', name: '20261217001000_bizbot_platform_owner_management_002.sql', sha256: '5382e896adf71a81615948e35cf409b656aa096b3ebe4c5916b6db89cb95a445' },
      { label: 'Platform owner invoker boundary', name: '20261217003600_bizbot_platform_owner_rpc_boundary_003.sql', sha256: 'd0524c182e5336245fe6a4bf6838198162354fb78302c6a0ce5eca424b7da3ee' },
      { label: 'Admin branch roster and revoked devices', name: '20261217121120_bizbot_admin_roster_001.sql', sha256: '06c0dbc5cba1d3afa1e4929aa8ac40a3cf976c61ea6e1afd493b26d4e1aa73e5' },
      { label: 'Roster with automatic and retired terminal shifts', name: '20261217161043_bizbot_admin_roster_002.sql', sha256: 'f23525d2f34d739c6d545c4a48e6b10291025e33def369b67bf7583c28bc1d16' },
      { label: 'Temporary staff exclusion on paired devices', name: '20261217162912_bizbot_admin_roster_003.sql', sha256: 'b14bb267c1a6e116ce76f24cf907b57a99c76ddc3d3ab9529fa4136842fe4b29' },
    ],
  });
});

test('the target prefix ends at #379 and excludes 001D, which is applied only as the reviewed follow-up', () => {
  const { target_prefix: prefix } = proveMigrationSequence(sources);
  assert.equal(prefix.length, 184);
  assert.deepEqual(prefix.slice(-2), [predecessorName, migrationName]);
  assert.ok(!prefix.includes(followUpName));
  assert.ok(successorNames.every(name => !prefix.includes(name)));
  assert.deepEqual(sources.map(([name]) => name), [...prefix, followUpName, ...followupMigrations.map(item => item.name), ...successorNames]);
  const broken = sql('select 1;\n');
  const plan = targetPrefixSources(sources, broken);
  assert.deepEqual(plan.map(([name]) => name), prefix);
  assert.ok(plan.at(-1)[1] === broken, 'The plan must carry the given target bytes');
  assert.ok(plan.slice(0, -1).every(([name, bytes]) => bytes === bytesOf(name)));
  assert.equal(sha256(targetPrefixSources(sources, bytesOf(migrationName)).at(-1)[1]), finalFingerprint);
  assert.throws(() => targetPrefixSources(without(sources, followUpName), broken), failsWith('Missing the reviewed 001D follow-up migration'));
  assert.throws(() => targetPrefixSources(sources, 'select 1;\n'), failsWith('Migration sources must be raw bytes'));
});

test('unknown later and interleaved migrations fail', () => {
  const extra = sql('select 1;\n');
  refuses([...without(sources, followUpName), ['20261104150000_unknown_later.sql', extra]].sort(byName), 'Missing the reviewed 001D follow-up migration');
  refuses(adding(['20261104140000_interleaved.sql', extra]), 'Interleaved migration between the #379 target and the 001D follow-up');
  refuses(adding(['20261103000000_interleaved.sql', extra]), 'The #379 target must directly follow its exact predecessor');
  refuses(adding(['20261020000000_interleaved.sql', extra]), 'Unreviewed migration sequence before the #379 target');
  refuses(adding(['20250101000000_older_than_every_migration.sql', extra]), 'Unreviewed migration sequence before the #379 target');
  const [firstName, firstBytes] = sources[0];
  refuses(without(sources, firstName), 'Unreviewed migration sequence before the #379 target');
  refuses([[`${firstName.slice(0, 15)}renamed.sql`, firstBytes], ...sources.slice(1)], 'Unreviewed migration sequence before the #379 target');
});

test('a missing target, predecessor or 001D follow-up fails', () => {
  refuses(without(sources, migrationName), 'Missing the exact #379 target migration');
  refuses(without(sources, predecessorName), 'The #379 target must directly follow its exact predecessor');
  refuses(without(sources, followUpName), 'Missing the reviewed 001D follow-up migration');
});

test('reordered and duplicate versions fail', () => {
  const swapped = [...sources];
  assert.deepEqual([sources[183][0], sources[184][0]], [migrationName, followUpName]);
  [swapped[183], swapped[184]] = [swapped[184], swapped[183]];
  refuses(swapped, 'Migration versions must be strictly ascending');
  refuses([...sources].reverse(), 'Migration versions must be strictly ascending');
  refuses(adding([`${followUpVersion}_duplicate_version.sql`, sql('select 1;\n')]), 'Duplicate migration version');
  refuses(adding([`${predecessorVersion}_duplicate_version.sql`, sql('select 1;\n')]), 'Duplicate migration version');
  // 001D moved before the #379 target by version, with its name suffix and bytes.
  refuses([...without(sources, followUpName), ['20261104120000_bizbot_zcredit_001d_server_ledger.sql', bytesOf(followUpName)]].sort(byName),
    'The #379 target must directly follow its exact predecessor');
});

test('changed, CRLF-converted or renamed 001D bytes fail', () => {
  const original = bytesOf(followUpName);
  refuses(replacing(followUpName, Buffer.concat([original, sql('-- changed\n')])), 'Unreviewed 001D follow-up bytes');
  refuses(replacing(followUpName, crlf(original)), 'Unreviewed 001D follow-up bytes');
  refuses(replacing(followUpName, Buffer.concat([Buffer.from([0xef, 0xbb, 0xbf]), original])), 'Unreviewed 001D follow-up bytes');
  // Changes at the end of the file only: no end-of-file normalization may precede the hash.
  assert.equal(original.at(-1), 0x0a);
  for (const tail of ['\n', '\r\n', '   \n', '\n\n']) {
    refuses(replacing(followUpName, Buffer.concat([original, sql(tail)])), 'Unreviewed 001D follow-up bytes');
  }
  refuses(replacing(followUpName, original.subarray(0, -1)), 'Unreviewed 001D follow-up bytes');
  refuses(replacing(followUpName, Buffer.concat([original.subarray(0, -1), sql('\r\n')])), 'Unreviewed 001D follow-up bytes');
  // Renamed with the same contents: another name, or another version.
  refuses([...without(sources, followUpName), ['20261104141959_bizbot_zcredit_001d_renamed.sql', original]].sort(byName), 'Missing the reviewed 001D follow-up migration');
  refuses([...without(sources, followUpName), ['20261104142000_bizbot_zcredit_001d_server_ledger.sql', original]].sort(byName), 'Missing the reviewed 001D follow-up migration');
  // The reviewed bytes copied under another name.
  refuses(replacing(sources[0][0], original), 'The reviewed 001D bytes may appear only under their pinned name');
  refuses(replacing(sources[0][0], bytesOf(migrationName)), 'The reviewed #379 target bytes may appear only under its pinned name');
  // The #379 target stays pinned by #379's own final-migration proof.
  refuses(replacing(migrationName, crlf(bytesOf(migrationName))), 'Unreviewed final migration bytes');
});

test('top-level transaction control in the 001D follow-up fails; dollar-quoted PL/pgSQL does not', () => {
  const original = bytesOf(followUpName);
  const message = 'Unexpected top-level transaction control in the 001D follow-up';
  for (const control of ['begin;', 'BEGIN WORK;', 'begin isolation level serializable;', 'start transaction;', 'commit;',
    "commit prepared 'x';", 'end;', 'rollback;', 'rollback to savepoint s;', 'abort;', 'savepoint s;', 'release savepoint s;',
    "prepare transaction 'x';", 'start\ntransaction;', 'START\tTRANSACTION;', 'start  transaction;', "prepare\ntransaction 'x';"]) {
    refuses(replacing(followUpName, Buffer.concat([original, sql(`${control}\n`)])), message);
    refuses(replacing(followUpName, Buffer.concat([sql(`-- leading\n${control}\n`), original])), message);
  }
  // Between two top-level statements as well. Offsets are positions in the decoded text (the 001D holds non-ASCII
  // characters), so the control is inserted there and the text re-encoded.
  const text = original.toString('utf8');
  const all = statements(text);
  for (const index of [1, Math.floor(all.length / 2), all.length - 2]) {
    for (const control of ['commit;', 'begin;', 'start\ntransaction;', "prepare  transaction 'x';"]) {
      const at = all[index].end;
      refuses(replacing(followUpName, Buffer.from(`${text.slice(0, at)}\n${control}${text.slice(at)}`)), message);
    }
  }
  assert.deepEqual(topLevelTransactionControl(original.toString('utf8')), []);
  assert.deepEqual(topLevelTransactionControl(
    "do $$ begin perform 1; end $$;\ncreate function f() returns void language plpgsql as $f$ begin return; end; $f$;\n" +
    "prepare q as select 1;\nselect 'commit;';\nbegin_audit();\nending();\n"), []);
  assert.throws(() => proveFollowUpMigration(original.toString('utf8')), failsWith('Migration sources must be raw bytes'));
});

test('a second later migration fails, including any future follow-up not yet pinned', () => {
  refuses(adding(['20261104150000_second_later.sql', sql('select 1;\n')]), 'Unexpected migration sequence after the #379 target');
  const future = ['20261106122400_future_follow_up.sql', '20261106122500_future_follow_up.sql'];
  assert.ok(future.every(name => name.slice(0, 14) > followupMigrations.at(-1).name.slice(0, 14) && name.slice(0, 14) < posDutySuccessor.name.slice(0, 14)));
  refuses(adding([future[0], sql('select 1;\n')], [future[1], sql('select 2;\n')]),
    'Unexpected migration sequence after the #379 target');
  // Between the two pinned successors, and after the last one: nothing is discovered or accepted.
  const between = '20261109000000_between_pos_duty_and_g1.sql';
  assert.ok(posDutySuccessor.name.slice(0, 14) < between.slice(0, 14) && between.slice(0, 14) < g1Successor.name.slice(0, 14));
  refuses(adding([between, sql('select 1;\n')]), 'Unexpected migration sequence after the #379 target');
  for (const after of ['20261109143314_right_after_g1.sql', '20261110000000_unknown_after_g1.sql', '20270101000000_far_future.sql']) {
    assert.ok(after.slice(0, 14) > g1Successor.name.slice(0, 14));
    refuses(adding([after, sql('select 1;\n')]), 'Unexpected migration sequence after the #379 target');
  }
  refuses(adding([between, sql('select 1;\n')], ['20261110000000_unknown_after_g1.sql', sql('select 2;\n')]),
    'Unexpected migration sequence after the #379 target');
});

test('non-conforming migration names and sources fail', () => {
  for (const name of ['2026110415001_short_version.sql', '202611041500001_long_version.sql', '20261104150000_Upper.sql',
    '20261104150000-dash.sql', '20261104150000_x.SQL', '20261104150000_x.sql.bak', '20261104150000_.sql', 'README.md']) {
    refuses(adding([name, sql('select 1;\n')]), 'Migration file names must be a 14-digit version, a lower-case name and .sql');
  }
  refuses([], 'Expected the migration directory listing');
  refuses(replacing(followUpName, bytesOf(followUpName).toString('utf8')), 'Migration sources must be raw bytes');
  refuses(replacing(sources[0][0], bytesOf(sources[0][0]).toString('latin1')), 'Migration sources must be raw bytes');
});

test('the exact #379 and 001D hashes and the reviewed sequence are pinned', () => {
  assert.equal(migrationName, '20261104131256_bizbot_storefront_cinematic_001b_appearance.sql');
  assert.equal(finalFingerprint, 'a276aef4fdd30b35272939e51d649bff3dfeb70b6c806ecb7c2edee94ceb263b');
  assert.equal(followUpName, '20261104141959_bizbot_zcredit_001d_server_ledger.sql');
  assert.equal(followUpFingerprint, '468768f89029a0fb131869f754d5374127930b8bf05b48cd8de19d645546352e');
  assert.equal(predecessorName, '20261102015942_bizbot_storefront_seo_discovery_001.sql');
  assert.equal(prefixNamesFingerprint, '6ee60a7fc86607ebbcd69492f551f673622336c4476823ee8a2c014106f15643');
  assert.equal(predecessorVersion, predecessorName.slice(0, 14));
  assert.equal(followUpVersion, followUpName.slice(0, 14));
  assert.equal(sha256(bytesOf(migrationName)), finalFingerprint);
  assert.equal(sha256(bytesOf(followUpName)), followUpFingerprint);
  const created = statements(bytesOf(migrationName).toString('utf8'))
    .map((item) => item.text.match(/^create\s+(?:or\s+replace\s+)?function\s+([a-z_]+\.[a-z0-9_]+)\s*\(/i)?.[1])
    .filter(Boolean);
  assert.deepEqual(created.sort(), [...targetFunctions].sort());
});

test('all visual migrations fail closed on missing, swapped, changed, CRLF or copied bytes', () => {
  for (const pin of followupMigrations) {
    refuses(without(sources, pin.name), 'Unexpected migration sequence after the #379 target');
    const original = bytesOf(pin.name);
    for (const changed of [Buffer.concat([original, sql('-- changed\n')]), crlf(original), original.subarray(0, -1)]) {
      refuses(replacing(pin.name, changed), 'Unreviewed visual follow-up bytes');
    }
    refuses(replacing(pin.name, Buffer.concat([original, sql('commit;\n')])), 'Unexpected transaction control in a visual follow-up');
    refuses(replacing(sources[0][0], original), 'Reviewed visual bytes may appear only under their pinned name');
    refuses(adding([pin.name.slice(0, 15) + 'duplicate.sql', sql('select 1;\n')]), 'Duplicate migration version');
  }
  const [product, scene] = followupMigrations.map(pin => pin.name);
  refuses(sources.map(([name, bytes]) => [name, name === product ? bytesOf(scene) : name === scene ? bytesOf(product) : bytes]),
    'Unreviewed visual follow-up bytes');
  const between = '20261105025500_between_product_and_scene.sql';
  assert.ok(product.slice(0, 14) < between.slice(0, 14) && between.slice(0, 14) < scene.slice(0, 14));
  refuses(adding([between, sql('select 1;\n')]),
    'Unexpected migration sequence after the #379 target');
});

test('the historical #379 / PR380 fixture plan omits 001D and the pinned successors after exact source validation', () => {
  const plan = visualReleaseSources(sources);
  assert.equal(plan.length, 187);
  assert.deepEqual(plan.map(([name]) => name), [
    ...proveMigrationSequence(sources).target_prefix, ...followupMigrations.map(item => item.name),
  ]);
  assert.ok(plan.every(([name, bytes]) => bytes === bytesOf(name)), 'Exact bytes are retained');
  assert.ok(!plan.some(([name]) => name === followUpName || successorNames.includes(name)));
  const missingMessage = (pin) => (pin === followUpName ? 'Missing the reviewed 001D follow-up migration' : 'Unexpected migration sequence after the #379 target');
  const changedMessage = (pin) => (pin === followUpName ? 'Unreviewed 001D follow-up bytes'
    : followupMigrations.some(item => item.name === pin) ? 'Unreviewed visual follow-up bytes'
      : `Unreviewed ${excludedSuccessors.find(item => item.name === pin).label} successor bytes`);
  for (const pin of [followUpName, ...followupMigrations.map(item => item.name), ...successorNames]) {
    assert.throws(() => visualReleaseSources(without(sources, pin)), failsWith(missingMessage(pin)));
    assert.throws(() => visualReleaseSources(replacing(pin, Buffer.concat([bytesOf(pin), sql('-- changed\n')]))), failsWith(changedMessage(pin)));
  }
  assert.throws(() => visualReleaseSources(adding(['20261104160000_unreviewed.sql', sql('select 1;\n')])), failsWith('Unexpected migration sequence after the #379 target'));
  assert.throws(() => visualReleaseSources(adding(['20261110000000_unreviewed_after_g1.sql', sql('select 1;\n')])), failsWith('Unexpected migration sequence after the #379 target'));
});

test('pinned successors carry their exact identities and are excluded from both historical plans', () => {
  assert.deepEqual(excludedSuccessors.map(pin => [pin.label, pin.name, pin.sha256]), [
    ['POS duty', '20261108085442_bizbot_pos_long_shift_alerts_001.sql', '7bd3b8946cde2979519a4e302c6c5ecef25399725234072df617359168b4a865'],
    ['G1', '20261109143313_bizbot_zcredit_001e_drop_evidence_001.sql', '1ac9a99048c0755a982d197099a7aed27d802a67ea02b38254b79453b92bad95'],
    ['site theme', '20261110150043_bizbot_storefront_site_theme_001.sql', '98195ffeece9ca1058409537b691db17ccde013a55c67964c18dcc95e86b3e72'],
    ['menu banner', '20261111170713_bizbot_storefront_menu_banner_001.sql', '6661d0b97a12bbcf181d0bf12d43a64995d2def1bf5b11348a7b55795d2446b3'],
    ['product detail original', '20261112011934_bizbot_storefront_product_detail_original_001.sql', 'c92d70304045a171de8660b8eaefc27f8df2072e6f213e0a28bfda49a1af3c73'],
    ['responsive banner', '20261113134741_bizbot_storefront_responsive_banner_001.sql', '734c339d116a3ae4d64544676bda78cc17d543f1f7d2ce95c23f884a8d2dd75d'],
    ['welcome video', '20261116160533_bizbot_storefront_welcome_video_001.sql', 'c937eddae6c310d8a1c42a42c260d2e0c8765cc3a2647ba54d010b640366cfd9'],
    ['POS customer suggestions', '20261126170723_bizbot_pos_branch_customer_suggestions_001.sql', '28745cf2f684b325a5991e372785cbe2b14687d00506719ccf9e6adb7491d6cf'],
    ['storefront price consent', '20261203150900_storefront_price_consent_001.sql', 'f5c2ae6be41a65cf365b8ec2fe1442c13ffce830e4460ab3790a6537af358bac'],
    ['card lookup reservation', '20261205120000_bizbot_zcredit_001e_lookup_reservation_001.sql', '2c58ef515056497226ebbd6d4d230d632947b9558ba7af9285f7f4c8fa3fdf92'],
    ['ZC 001F no-charge free', '20261205130000_bizbot_zcredit_001f_live_flows_no_charge_001.sql', '999898f4722384b55e0a13589a047979cac158a37e7d998bdbdc1f68d1045bce'],
    ['ZC 001F LIVE attempt cap', '20261205140000_bizbot_zcredit_001f_live_attempt_cap_001.sql', 'a5f05f345d95dc135f8e849913df73c23dc56ce4fe36c268d7ef63a1c2feaf57'],
    ['POS customer directory', '20261207144230_pos_customer_directory_001.sql', '36399f00436cfde02a0eed97a8fc105ef92aa912f29c1e7b511f3371ab90a572'],
    ['POS branch open order IDs', '20261208224844_bizbot_pos_open_sync_001_branch_open_order_ids.sql', '6f107d6bbd3492203e4681f1d3609cccac7a34a5aea4adfb981b4d35985d5404'],
    ['POS order board page', '20261208232003_bizbot_pos_order_usability_002_board_page.sql', 'c4a7f2b599185e32f3dc5bf827391e5c99ebba39ff5748a5c70d707f99187fe5'],
    ['Dashboard overview order and payment reads', '20261209120330_bizbot_dashboard_owner_overview_001_contributors.sql', '4876994f104c38e389010936640d8aeb417d669bbd974669abb796b3751e2e70'],
    ['POS cashier shift alerts and intake status', '20261210180326_bizbot_pos_cashier_shift_ring_002.sql', '598c525e2361a189934dd98989d807975dc577c8a694bc5bde094fdfeb1ac6d9'],
    ['POS continuous device ring', '20261212120000_bizbot_pos_device_ring_003.sql', '4e0b41f7cb2159accff37139ff557404cbd2956e317490d66494ed0de72b4fc6'],
    ['POS device alert delivery acknowledgement', '20261212120100_bizbot_pos_device_ring_ack_003.sql', '576640a2470cb9fc28a0ca6521217f689eddc0b599bab33801f193ab8d247f2a'],
    ['Dashboard owner ring settings', '20261212125225_bizbot_dashboard_ring_owner_004.sql', 'a02afb801ec65c5f9eecdc5c75f8bbda49d0b2f37016be9a921277a3414c8c87'],
    ['Web delivery settings', '20261212142758_bizbot_web_delivery_settings_001.sql', 'cd6af5660cba2945b5e0181ece0bffe60237a48787e4d070cd1a840a6e7a3e22'],
    ['Web delivery lifecycle', '20261212142814_bizbot_web_delivery_lifecycle_001.sql', 'dadf8407bc2bb4f6a408ad7f3e33eaff27b191c8b589d9a62859cc78695b4478'],
    ['Web delivery reporting', '20261212143612_bizbot_web_delivery_reporting_001.sql', 'd854b2493a2c9b2e9476aeaca6f76f73079e8365c4ab574d8be9d999f525cda1'],
    ['Web order fulfillment', '20261212210500_bizbot_web_fulfillment_002.sql', '72167a8e662b76474ad5a3aeb80ce65d002c5e29571ff94ce9af4e1c43dabac3'],
    ['POS general order note', '20261212210525_bizbot_pos_order_note.sql', '3aae75c31bb131f6d0d2331443fa0b49238f623b8d6759f23eb71476a60add14'],
    ['Kitchen delivery print', '20261212210630_bizbot_web_fulfillment_print_002.sql', '622de08141e6165acf04696d64d6921b085098e37bdd5c71e56a529cad70f36f'],
    ['Floor studio section plans', '20261214004417_bizbot_floor_studio_contract_001.sql', '80cc10f57e4e5bd75dd5f0c6f1508d8b4e173ad00a70192f78efc377735b64b7'],
    ['POS branch contact settings', '20261214175532_bizbot_pos_contact_settings_001.sql', '0c90233505880e8911538659fd01b5e85106fb14bf1b26f26463384469033c64'],
    ['Device build reports', '20261216170100_bizbot_admin_device_build_001.sql', '35e6073be077e7558ecc4b0fead668f5c526fc048ab4d264528b3a5e90935e5e'],
    ['Platform operations read', '20261216172500_bizbot_admin_operations_001.sql', 'e59428584fb862e9bf1c86b80b99dd44244a62e627528a212ef8c7b4a374c156'],
    ['Admin restaurant operations safe read', '20261216192041_bizbot_admin_ops_db_002.sql', '406b8104c4184af271e4ca405ded0e2e39e9fdfea180f8792a54ca849ccf04d4'],
    ['Platform owner scoped settings', '20261216233000_bizbot_platform_owner_001.sql', '531ec93d8749a3b53f0cb27b11305aab6702a600f35e6659d436ee53138acad4'],
    ['Platform owner restaurant management', '20261217001000_bizbot_platform_owner_management_002.sql', '5382e896adf71a81615948e35cf409b656aa096b3ebe4c5916b6db89cb95a445'],
    ['Platform owner invoker boundary', '20261217003600_bizbot_platform_owner_rpc_boundary_003.sql', 'd0524c182e5336245fe6a4bf6838198162354fb78302c6a0ce5eca424b7da3ee'],
    ['Admin branch roster and revoked devices', '20261217121120_bizbot_admin_roster_001.sql', '06c0dbc5cba1d3afa1e4929aa8ac40a3cf976c61ea6e1afd493b26d4e1aa73e5'],
    ['Roster with automatic and retired terminal shifts', '20261217161043_bizbot_admin_roster_002.sql', 'f23525d2f34d739c6d545c4a48e6b10291025e33def369b67bf7583c28bc1d16'],
    ['Temporary staff exclusion on paired devices', '20261217162912_bizbot_admin_roster_003.sql', 'b14bb267c1a6e116ce76f24cf907b57a99c76ddc3d3ab9529fa4136842fe4b29'],
  ]);
  assert.ok(Object.isFrozen(excludedSuccessors) && excludedSuccessors.every(pin => Object.isFrozen(pin)));
  for (const pin of excludedSuccessors) assert.equal(sha256(bytesOf(pin.name)), pin.sha256);
  const { historical_names: historical, target_prefix: prefix } = proveMigrationSequence(sources);
  assert.equal(prefix.length, 184);
  assert.equal(historical.length, 188);
  assert.deepEqual(historical, [...prefix, followUpName, ...followupMigrations.map(item => item.name)]);
  assert.deepEqual([...historical, ...successorNames], sources.map(([entry]) => entry));
  assert.deepEqual(sources.slice(-successorNames.length).map(([entry]) => entry), successorNames);
  assert.ok(successorNames.every(name => !historical.includes(name) && !prefix.includes(name)));
  const visual = visualReleaseSources(sources).map(([entry]) => entry);
  assert.equal(visual.length, 187);
  assert.deepEqual(visual, historical.filter(entry => entry !== followUpName));
  assert.ok(successorNames.every(name => !visual.includes(name)));
  assert.ok(targetPrefixSources(sources, bytesOf(migrationName)).every(([name]) => !successorNames.includes(name)));
});

test('each pinned successor fails closed when missing, modified, CRLF-converted, changed at EOF, renamed or copied', () => {
  for (const pin of excludedSuccessors) {
    const { name, label } = pin;
    const original = bytesOf(name);
    assert.equal(original.at(-1), 0x0a);
    refuses(without(sources, name), 'Unexpected migration sequence after the #379 target');
    refuses(replacing(name, Buffer.concat([original, sql('-- changed\n')])), `Unreviewed ${label} successor bytes`);
    refuses(replacing(name, crlf(original)), `Unreviewed ${label} successor bytes`);
    refuses(replacing(name, Buffer.concat([Buffer.from([0xef, 0xbb, 0xbf]), original])), `Unreviewed ${label} successor bytes`);
    // Changes at the end of the file only: no end-of-file normalization may precede the hash.
    for (const tail of ['\n', '\r\n', '   \n', '\n\n']) {
      refuses(replacing(name, Buffer.concat([original, sql(tail)])), `Unreviewed ${label} successor bytes`);
    }
    refuses(replacing(name, original.subarray(0, -1)), `Unreviewed ${label} successor bytes`);
    refuses(replacing(name, Buffer.concat([original.subarray(0, -1), sql('\r\n')])), `Unreviewed ${label} successor bytes`);
    // Renamed with the same contents: another name under the same version, or the next version.
    refuses([...without(sources, name), [`${name.slice(0, 15)}renamed.sql`, original]].sort(byName), 'Unexpected migration sequence after the #379 target');
    refuses([...without(sources, name), [`${String(Number(name.slice(0, 14)) + 1)}${name.slice(14)}`, original]].sort(byName),
      'Unexpected migration sequence after the #379 target');
    // The reviewed bytes copied under another name: in the prefix, or as an extra later file.
    refuses(replacing(sources[0][0], original), `Reviewed ${label} bytes may appear only under their pinned name`);
    refuses(adding(['20261110000000_copied_successor.sql', original]), 'Unexpected migration sequence after the #379 target');
    refuses(adding(['20261106190000_unknown.sql', original]), 'Unexpected migration sequence after the #379 target');
    refuses(adding([`${name.slice(0, 15)}duplicate.sql`, sql('select 1;\n')]), 'Duplicate migration version');
  }
});

test('swapped successor order, swapped successor bytes and reordered input fail', () => {
  const [posDuty, g1] = successorNames;
  assert.deepEqual([sources[188][0], sources[189][0]], [posDuty, g1]);
  const swappedOrder = [...sources];
  [swappedOrder[188], swappedOrder[189]] = [swappedOrder[189], swappedOrder[188]];
  refuses(swappedOrder, 'Migration versions must be strictly ascending');
  refuses([...sources].reverse(), 'Migration versions must be strictly ascending');
  refuses(sources.map(([name, bytes]) => [name, name === posDuty ? bytesOf(g1) : name === g1 ? bytesOf(posDuty) : bytes]),
    'Unreviewed POS duty successor bytes');
  refuses(replacing(g1, bytesOf(posDuty)), 'Unreviewed G1 successor bytes');
  refuses(replacing(posDuty, bytesOf(g1)), 'Unreviewed POS duty successor bytes');
});

test('historical plan builders reject invalid complete inputs before producing any subset', () => {
  const broken = sql('select 1;\n');
  for (const pin of excludedSuccessors) {
    const { name, label } = pin;
    assert.throws(() => targetPrefixSources(without(sources, name), broken), failsWith('Unexpected migration sequence after the #379 target'));
    assert.throws(() => visualReleaseSources(without(sources, name)), failsWith('Unexpected migration sequence after the #379 target'));
    const changed = Buffer.concat([bytesOf(name), sql('-- changed\n')]);
    assert.throws(() => targetPrefixSources(replacing(name, changed), broken), failsWith(`Unreviewed ${label} successor bytes`));
    assert.throws(() => visualReleaseSources(replacing(name, changed)), failsWith(`Unreviewed ${label} successor bytes`));
    assert.throws(() => visualReleaseSources(replacing(sources[0][0], bytesOf(name))), failsWith(`Reviewed ${label} bytes may appear only under their pinned name`));
    assert.throws(() => targetPrefixSources(replacing(sources[0][0], bytesOf(name)), broken), failsWith(`Reviewed ${label} bytes may appear only under their pinned name`));
  }
  assert.throws(() => targetPrefixSources(adding(['20261110000000_unknown_after_g1.sql', broken]), broken), failsWith('Unexpected migration sequence after the #379 target'));
  assert.throws(() => visualReleaseSources(adding(['20261109000000_between_successors.sql', broken])), failsWith('Unexpected migration sequence after the #379 target'));
  assert.throws(() => targetPrefixSources(adding(['20261109000000_between_successors.sql', broken]), broken), failsWith('Unexpected migration sequence after the #379 target'));
  assert.throws(() => visualReleaseSources(adding(['20261110000000_unknown_after_g1.sql', broken])), failsWith('Unexpected migration sequence after the #379 target'));
});

test('the exact site-theme bytes contain fourteen statements and no top-level transaction control', () => {
  assert.deepEqual(siteThemeSuccessor, {
    label: 'site theme', name: '20261110150043_bizbot_storefront_site_theme_001.sql',
    sha256: '98195ffeece9ca1058409537b691db17ccde013a55c67964c18dcc95e86b3e72',
  });
  assert.ok(Object.isFrozen(siteThemeSuccessor));
  assert.equal(excludedSuccessors[2], siteThemeSuccessor);
  const bytes = bytesOf(siteThemeSuccessor.name);
  assert.equal(bytes.length, 41358);
  assert.equal(sha256(bytes), siteThemeSuccessor.sha256);
  assert.equal(statements(bytes.toString('utf8')).length, 14);
  assert.deepEqual(topLevelTransactionControl(bytes.toString('utf8')), []);
});

test('the current lifecycle plan is exactly the visual release plus site theme, never a payment or POS plan', () => {
  const visual = visualReleaseSources(sources);
  const plan = siteThemeReleaseSources(sources);
  assert.equal(visual.length, 187);
  assert.equal(plan.length, 188);
  assert.deepEqual(plan.map(([name]) => name), [...visual.map(([name]) => name), siteThemeSuccessor.name]);
  assert.ok(plan.every(([name, bytes]) => bytes === bytesOf(name)), 'Every lifecycle byte must be the exact reviewed source');
  assert.ok(!plan.some(([name]) => [followUpName, posDutySuccessor.name, g1Successor.name].includes(name)));
  assert.equal(plan.filter(([name]) => name === siteThemeSuccessor.name).length, 1);
  assert.equal(plan.at(-1)[1], bytesOf(siteThemeSuccessor.name));
  assert.notDeepEqual(plan.map(([name]) => name), proveMigrationSequence(sources).historical_names);
});

test('site-theme bytes swapped with either G1 or POS duty are refused', () => {
  const theme = siteThemeSuccessor;
  for (const other of [posDutySuccessor, g1Successor]) {
    const swapped = sources.map(([name, bytes]) => [name,
      name === theme.name ? bytesOf(other.name) : name === other.name ? bytesOf(theme.name) : bytes]);
    refuses(swapped, `Unreviewed ${other.label} successor bytes`);
    refuses(replacing(theme.name, bytesOf(other.name)), 'Unreviewed site theme successor bytes');
    assert.throws(() => siteThemeReleaseSources(swapped), failsWith(`Unreviewed ${other.label} successor bytes`));
    assert.throws(() => siteThemeReleaseSources(replacing(theme.name, bytesOf(other.name))), failsWith('Unreviewed site theme successor bytes'));
  }
});

test('unknown successors after the theme are refused by the sequence and every plan builder', () => {
  const nextVersion = String(Number(siteThemeSuccessor.name.slice(0, 14)) + 1);
  for (const name of [`${nextVersion}_unknown_after_site_theme.sql`, '99991231235959_far_future_after_site_theme.sql']) {
    assert.ok(name.slice(0, 14) > siteThemeSuccessor.name.slice(0, 14));
    const invalid = adding([name, sql('select 1;\n')]);
    refuses(invalid, 'Unexpected migration sequence after the #379 target');
    assert.throws(() => targetPrefixSources(invalid, bytesOf(migrationName)), failsWith('Unexpected migration sequence after the #379 target'));
    assert.throws(() => visualReleaseSources(invalid), failsWith('Unexpected migration sequence after the #379 target'));
    assert.throws(() => siteThemeReleaseSources(invalid), failsWith('Unexpected migration sequence after the #379 target'));
  }
});

test('the current lifecycle builder validates the entire directory before producing its restricted subset', () => {
  for (const pin of [followUpName, ...followupMigrations.map(item => item.name), ...successorNames]) {
    assert.throws(() => siteThemeReleaseSources(without(sources, pin)));
    assert.throws(() => siteThemeReleaseSources(replacing(pin, Buffer.concat([bytesOf(pin), sql('-- changed\n')]))));
  }
  assert.throws(() => siteThemeReleaseSources([]), failsWith('Expected the migration directory listing'));
  assert.throws(() => siteThemeReleaseSources(replacing(sources[0][0], bytesOf(sources[0][0]).toString('utf8'))), failsWith('Migration sources must be raw bytes'));
  assert.throws(() => siteThemeReleaseSources([...sources].reverse()), failsWith('Migration versions must be strictly ascending'));
  assert.throws(() => siteThemeReleaseSources(replacing(sources[0][0], bytesOf(siteThemeSuccessor.name))),
    failsWith('Reviewed site theme bytes may appear only under their pinned name'));
});

// PROPOSED UX003-only exact successors; old historical tests stay in place.
test('UX003 successor bytes and their transaction boundaries are exact', () => {
  assert.deepEqual([menuBannerSuccessor, detailOriginalSuccessor], [
    { label: 'menu banner', name: '20261111170713_bizbot_storefront_menu_banner_001.sql', sha256: '6661d0b97a12bbcf181d0bf12d43a64995d2def1bf5b11348a7b55795d2446b3' },
    { label: 'product detail original', name: '20261112011934_bizbot_storefront_product_detail_original_001.sql', sha256: 'c92d70304045a171de8660b8eaefc27f8df2072e6f213e0a28bfda49a1af3c73' },
  ]);
  assert.deepEqual(excludedSuccessors.slice(3, 5), [menuBannerSuccessor, detailOriginalSuccessor]);
  for (const [pin, size] of [[menuBannerSuccessor, 58504], [detailOriginalSuccessor, 4004]]) {
    assert.ok(Object.isFrozen(pin));
    assert.equal(bytesOf(pin.name).length, size);
    assert.equal(sha256(bytesOf(pin.name)), pin.sha256);
    assert.deepEqual(topLevelTransactionControl(bytesOf(pin.name).toString('utf8')), []);
  }
});
test('UX003 plans append banner then detail only, leaving historical and theme plans unchanged', () => {
  const theme = siteThemeReleaseSources(sources), banner = menuBannerReleaseSources(sources), detail = detailOriginalReleaseSources(sources);
  assert.equal(theme.length, 188); assert.equal(banner.length, 189); assert.equal(detail.length, 190);
  assert.deepEqual(banner.map(([name]) => name), [...theme.map(([name]) => name), menuBannerSuccessor.name]);
  assert.deepEqual(detail.map(([name]) => name), [...banner.map(([name]) => name), detailOriginalSuccessor.name]);
  for (const plan of [banner, detail]) {
    assert.ok(plan.every(([name, bytes]) => bytes === bytesOf(name)));
    assert.ok(!plan.some(([name]) => [followUpName, posDutySuccessor.name, g1Successor.name].includes(name)));
    assert.equal(plan.filter(([name]) => name === menuBannerSuccessor.name).length, 1);
  }
  assert.equal(detail.filter(([name]) => name === detailOriginalSuccessor.name).length, 1);
  assert.ok(!theme.some(([name]) => [menuBannerSuccessor.name, detailOriginalSuccessor.name].includes(name)));
});
test('every new plan validates complete exact source identity before selecting a subset', () => {
  for (const builder of [menuBannerReleaseSources, detailOriginalReleaseSources, responsiveBannerReleaseSources]) {
    for (const pin of [followUpName, ...followupMigrations.map(item => item.name), ...successorNames]) {
      const missing = pin === followUpName ? 'Missing the reviewed 001D follow-up migration' : 'Unexpected migration sequence after the #379 target';
      assert.throws(() => builder(without(sources, pin)), failsWith(missing));
      const changed = pin === followUpName ? 'Unreviewed 001D follow-up bytes' : followupMigrations.some(item => item.name === pin)
        ? 'Unreviewed visual follow-up bytes' : `Unreviewed ${excludedSuccessors.find(item => item.name === pin).label} successor bytes`;
      assert.throws(() => builder(replacing(pin, Buffer.concat([bytesOf(pin), sql('-- changed\n')]))), failsWith(changed));
    }
    assert.throws(() => builder([]), failsWith('Expected the migration directory listing'));
    assert.throws(() => builder([...sources].reverse()), failsWith('Migration versions must be strictly ascending'));
    assert.throws(() => builder(replacing(sources[0][0], 'not bytes')), failsWith('Migration sources must be raw bytes'));
  }
});
test('UX003 swaps and unknown future successors are refused by every plan', () => {
  const builders = [list => targetPrefixSources(list, bytesOf(migrationName)), visualReleaseSources,
    siteThemeReleaseSources, menuBannerReleaseSources, detailOriginalReleaseSources, responsiveBannerReleaseSources];
  for (const pin of [menuBannerSuccessor, detailOriginalSuccessor]) for (const other of excludedSuccessors.filter(item => item !== pin)) {
    const changed = replacing(pin.name, bytesOf(other.name));
    const message = `Unreviewed ${pin.label} successor bytes`;
    refuses(changed, message);
    for (const builder of builders) assert.throws(() => builder(changed), failsWith(message));
  }
  const next = String(Number(detailOriginalSuccessor.name.slice(0, 14)) + 1);
  for (const name of [`${next}_unknown_after_detail.sql`, '99991231235959_far_future_after_detail.sql']) {
    const invalid = adding([name, sql('select 1;\n')]);
    refuses(invalid, 'Unexpected migration sequence after the #379 target');
    for (const builder of builders) assert.throws(() => builder(invalid), failsWith('Unexpected migration sequence after the #379 target'));
  }
});

// PROPOSED PR397-only pin and plan. No historical proof or negative is removed.
test('responsive banner has exactly one raw-byte pin and no embedded transaction control', () => {
  assert.deepEqual(responsiveBannerSuccessor, { label: 'responsive banner',
    name: '20261113134741_bizbot_storefront_responsive_banner_001.sql', sha256: '734c339d116a3ae4d64544676bda78cc17d543f1f7d2ce95c23f884a8d2dd75d' });
  assert.equal(excludedSuccessors[5], responsiveBannerSuccessor);
  assert.ok(Object.isFrozen(responsiveBannerSuccessor));
  assert.equal(bytesOf(responsiveBannerSuccessor.name).length, 58437);
  assert.equal(sha256(bytesOf(responsiveBannerSuccessor.name)), responsiveBannerSuccessor.sha256);
  assert.deepEqual(topLevelTransactionControl(bytesOf(responsiveBannerSuccessor.name).toString('utf8')), []);
});
test('responsive lifecycle appends only the reviewed successor and preserves every older plan', () => {
  const detail = detailOriginalReleaseSources(sources), plan = responsiveBannerReleaseSources(sources);
  assert.equal(sources.length, 225); assert.equal(detail.length, 190); assert.equal(plan.length, 191);
  assert.deepEqual(plan.map(([name]) => name), [...detail.map(([name]) => name), responsiveBannerSuccessor.name]);
  assert.ok(plan.every(([name, bytes]) => bytes === bytesOf(name)));
  assert.equal(plan.filter(([name]) => name === responsiveBannerSuccessor.name).length, 1);
  assert.ok(!plan.some(([name]) => [followUpName, posDutySuccessor.name, g1Successor.name].includes(name)));
  for (const [builder, size] of [[list => targetPrefixSources(list, bytesOf(migrationName)), 184],
    [visualReleaseSources, 187], [siteThemeReleaseSources, 188], [menuBannerReleaseSources, 189], [detailOriginalReleaseSources, 190]]) {
    const historical = builder(sources);
    assert.equal(historical.length, size);
    assert.ok(!historical.some(([name]) => name === responsiveBannerSuccessor.name));
  }
});
test('responsive plan rejects swaps, copied bytes and unknown successors after its exact endpoint', () => {
  const builders = [list => targetPrefixSources(list, bytesOf(migrationName)), visualReleaseSources,
    siteThemeReleaseSources, menuBannerReleaseSources, detailOriginalReleaseSources, responsiveBannerReleaseSources];
  for (const other of excludedSuccessors.filter(pin => pin !== responsiveBannerSuccessor)) {
    const changed = replacing(responsiveBannerSuccessor.name, bytesOf(other.name));
    for (const builder of builders) assert.throws(() => builder(changed), failsWith('Unreviewed responsive banner successor bytes'));
  }
  const copied = replacing(sources[0][0], bytesOf(responsiveBannerSuccessor.name));
  for (const builder of builders) assert.throws(() => builder(copied), failsWith('Reviewed responsive banner bytes may appear only under their pinned name'));
  const next = String(Number(responsiveBannerSuccessor.name.slice(0, 14)) + 1);
  for (const name of [`${next}_unknown_after_responsive.sql`, '99991231235959_unknown_after_responsive.sql']) {
    const invalid = adding([name, sql('select 1;\n')]);
    for (const builder of builders) assert.throws(() => builder(invalid), failsWith('Unexpected migration sequence after the #379 target'));
  }
});


// WELCOME-EDITOR-001: exact additive pin/plan. Never discover successors.
test('welcome video has one exact raw-byte identity and no transaction wrapper', () => {
  assert.deepEqual(welcomeVideoSuccessor, { label: 'welcome video',
    name: '20261116160533_bizbot_storefront_welcome_video_001.sql',
    sha256: 'c937eddae6c310d8a1c42a42c260d2e0c8765cc3a2647ba54d010b640366cfd9' });
  assert.equal(excludedSuccessors[6], welcomeVideoSuccessor);
  assert.ok(Object.isFrozen(welcomeVideoSuccessor));
  assert.equal(bytesOf(welcomeVideoSuccessor.name).length, 73441);
  assert.equal(sha256(bytesOf(welcomeVideoSuccessor.name)), welcomeVideoSuccessor.sha256);
  assert.deepEqual(topLevelTransactionControl(bytesOf(welcomeVideoSuccessor.name).toString('utf8')), []);
});
test('welcome lifecycle appends only welcome video after responsive and preserves every prior plan', () => {
  const before = responsiveBannerReleaseSources(sources), plan = welcomeVideoReleaseSources(sources);
  assert.equal(sources.length, 225); assert.equal(before.length, 191); assert.equal(plan.length, 192);
  assert.deepEqual(plan.map(([name]) => name), [...before.map(([name]) => name), welcomeVideoSuccessor.name]);
  assert.ok(!plan.some(([name]) => name === '20261126170723_bizbot_pos_branch_customer_suggestions_001.sql'));
  assert.ok(!plan.some(([name]) => name === '20261205120000_bizbot_zcredit_001e_lookup_reservation_001.sql'));
  assert.ok(!plan.some(([name]) => name === '20261205130000_bizbot_zcredit_001f_live_flows_no_charge_001.sql'));
  assert.ok(!plan.some(([name]) => name === '20261205140000_bizbot_zcredit_001f_live_attempt_cap_001.sql'));
  assert.ok(plan.every(([name, bytes]) => bytes === bytesOf(name)));
  assert.equal(plan.filter(([name]) => name === welcomeVideoSuccessor.name).length, 1);
  assert.ok(!plan.some(([name]) => [followUpName, posDutySuccessor.name, g1Successor.name].includes(name)));
  for (const [builder, size] of [[list => targetPrefixSources(list, bytesOf(migrationName)),184],
    [visualReleaseSources,187], [siteThemeReleaseSources,188], [menuBannerReleaseSources,189],
    [detailOriginalReleaseSources,190], [responsiveBannerReleaseSources,191]]) {
    const historical = builder(sources);
    assert.equal(historical.length, size);
    assert.ok(!historical.some(([name]) => name === welcomeVideoSuccessor.name));
  }
});
test('every welcome plan rejects altered, swapped, copied, renamed and unknown successor bytes', () => {
  const builders = [list => targetPrefixSources(list, bytesOf(migrationName)), visualReleaseSources,
    siteThemeReleaseSources, menuBannerReleaseSources, detailOriginalReleaseSources,
    responsiveBannerReleaseSources, welcomeVideoReleaseSources];
  const name = welcomeVideoSuccessor.name, original = bytesOf(name);
  for (const other of excludedSuccessors.filter(pin => pin !== welcomeVideoSuccessor)) {
    for (const builder of builders) assert.throws(() => builder(replacing(name, bytesOf(other.name))),
      failsWith('Unreviewed welcome video successor bytes'));
  }
  for (const changed of [crlf(original), Buffer.concat([original, sql('\n')]),
    Buffer.concat([Buffer.from([0xef,0xbb,0xbf]),original])]) {
    for (const builder of builders) assert.throws(() => builder(replacing(name,changed)),
      failsWith('Unreviewed welcome video successor bytes'));
  }
  for (const builder of builders) {
    assert.throws(() => builder(without(sources,name)), failsWith('Unexpected migration sequence after the #379 target'));
    assert.throws(() => builder(replacing(sources[0][0],original)), failsWith('Reviewed welcome video bytes may appear only under their pinned name'));
    assert.throws(() => builder(adding(['20261116160534_unknown_after_welcome.sql',sql('select 1;\n')])),
      failsWith('Unexpected migration sequence after the #379 target'));
    assert.throws(() => builder([...without(sources,name), ['20261116160534_renamed_welcome.sql',original]].sort(byName)),
      failsWith('Unexpected migration sequence after the #379 target'));
  }
});
