// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PROVIDER-RECOVERY-SEMANTICS-001 (DECISION D-071; API_CONTRACT section 4.55.5):
// the provider's confirmed recovery semantics, on the synthetic wire profile.
//
// G1  The profile's exact not-found reply (two optional code entries of the closed schema) is the lookup outcome
//     not_found with its readable codes and NO dropped-field evidence: its currency token is a sentinel of that one
//     shape, never a currency. Every near miss is classified exactly as a profile without the entry classifies it.
// G2  A status of the profile's incomplete-on-error list (a subset of its pre-authorization list), read with the error
//     flag exactly true and nothing that reports an authorization or contradicts the error, is not_found (class error):
//     no anomaly, no decision. The open pre-authorization (flag false), a missing or unreadable flag, contradictory or
//     malformed evidence and every other listed status are classified exactly as before.
// G3  `status` holds a `released` attempt like a `sent` one until its start deadline (DECISION D-070's guard): the
//     stored envelope, no provider lookup, no finish; missing or malformed evidence fails closed; from the deadline on
//     the recovery lookup is unchanged. `release` itself is unchanged.
//
// The differential tests compare the engine with and without the two entries: the claim they prove is "unchanged".
// Literal expectations pin the absolute outcomes. The candidate's own vendor names are covered in
// test/zcredit_profile.test.mjs (the one test file that may import the candidate). What SQL then does with each
// outcome is proven by the unit's local reader-to-SQL run, not here. Synthetic data only: no reply below is a reply a
// provider sent.
import "./no_network.mjs";
import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { adapterRead, assertCleanProviderRequests, ATTEMPT, blocked, contextAttempt, contextOk, envelope, freshClaim,
  LIVE_ENV, never, numberToken, providerConfig, QUERY_KEY, releaseInput, ROW, settleAll, startTest, statusInput, stray,
  SYNTHETIC_PROFILE, TIMING, world } from "./fixtures.mjs";
import { classifyLookup, extractReply, isNotFoundReply, lookupOutcome, ProfileError, validateProfile }
  from "../lib/provider/engine.mjs";
import { parseJson, stringifyJson } from "../lib/json.mjs";

test.after(async () => { await settleAll(); assert.deepEqual(blocked, []); assert.deepEqual(stray, []); });

const clone = (value) => JSON.parse(JSON.stringify(value));
const NOT_FOUND_REPLY = Object.freeze({ error_flag: true, provider_return_code: "-80", provider_status_code: "0",
  provider_currency: "0" });
/** The synthetic profile plus the two D-071 entries (or the given codes). */
const withEntries = (codes = { lookup_not_found_reply: NOT_FOUND_REPLY, preauthorization_incomplete_on_error: ["S9"] }) => {
  const copy = clone(SYNTHETIC_PROFILE);
  copy.codes = { ...copy.codes, ...clone(codes) };
  return copy;
};
const BEFORE = validateProfile(SYNTHETIC_PROFILE);
const AFTER = validateProfile(withEntries());
const MODES = ["live", "test"];
const OOC = { anomaly_code: "out_of_contract", provider_return_class: "unclassified" };

/** One reply text through lookupOutcome, as the finish receives it (number tokens as JSON numbers). */
const outcomeOf = (profile, text, mode = "live") => {
  const out = lookupOutcome(profile, parseJson(text), { mode });
  return { outcome: out.outcome, fields: JSON.parse(stringifyJson(out.fields)) };
};
/** A reply text from raw member tokens; an undefined token leaves the member out. */
const textOf = (members) => `{${Object.entries(members).filter(([, token]) => token !== undefined)
  .map(([name, token]) => `"${name}":${token}`).join(",")}}`;
const SIGN = Object.freeze({ SynError: "true", SynReturn: "-80", SynStatus: "0", SynCurrency: "0" });
const SIGN_TEXT = textOf(SIGN);
const NOT_FOUND = Object.freeze({ outcome: "not_found", fields: { error_flag: true, provider_return_code: -80, provider_status_code: "0",
  provider_return_class: "not_found" } });

// ---------------------------------------------------------------------------------------------------------------------
// Schema

test("schema: both entries are optional; without them nothing is recognized, with them they are normalized and frozen", () => {
  assert.equal(BEFORE.codes.notFoundReply, null);
  assert.deepEqual([...BEFORE.codes.incompleteOnError], []);
  assert.deepEqual({ ...AFTER.codes.notFoundReply }, { ...NOT_FOUND_REPLY });
  assert.ok(Object.isFrozen(AFTER.codes.notFoundReply));
  assert.deepEqual([...AFTER.codes.incompleteOnError], ["S9"]);
  // Either entry alone, and an empty incomplete-on-error list, validate.
  assert.deepEqual({ ...validateProfile(withEntries({ lookup_not_found_reply: NOT_FOUND_REPLY })).codes.notFoundReply }, { ...NOT_FOUND_REPLY });
  assert.deepEqual([...validateProfile(withEntries({ preauthorization_incomplete_on_error: ["S9"] })).codes.incompleteOnError], ["S9"]);
  assert.equal(validateProfile(withEntries({ preauthorization_incomplete_on_error: ["S9"] })).codes.notFoundReply, null);
  assert.deepEqual([...validateProfile(withEntries({ preauthorization_incomplete_on_error: [] })).codes.incompleteOnError], []);
  // An unknown optional key is still refused: the codes object stays closed.
  assert.throws(() => validateProfile(withEntries({ lookup_pending_reply: NOT_FOUND_REPLY })), ProfileError);
});

test("schema: the not-found reply is exactly four canonical tokens that can mean nothing else, in members that accept them", () => {
  const sign = (patch) => ({ lookup_not_found_reply: { ...NOT_FOUND_REPLY, ...patch } });
  const refused = [
    // Not a four-member object of the closed keys.
    { lookup_not_found_reply: null }, { lookup_not_found_reply: [] }, { lookup_not_found_reply: "-80" },
    { lookup_not_found_reply: { error_flag: true, provider_return_code: "-80", provider_status_code: "0" } },
    sign({ approval_type: "A1" }), sign({ provider_amount: "0" }),
    // The error flag is exactly true.
    sign({ error_flag: false }), sign({ error_flag: "true" }), sign({ error_flag: 1 }),
    // Each code is a canonical integer token written as a string.
    sign({ provider_return_code: -80 }), sign({ provider_status_code: 0 }), sign({ provider_currency: 0 }),
    ...["-080", "+80", "-80.0", "-8e1", " -80", "", "-0"].map((token) => sign({ provider_return_code: token })),
    ...["00", "0.0", "-0", "+0", "0e0", " 0", "zero"].map((token) => sign({ provider_status_code: token })),
    ...["00", "0.0", "-0", "ILS", "0 "].map((token) => sign({ provider_currency: token })),
    sign({ provider_return_code: "-1000000" }), // beyond the return-code shape (six digits)
    // It can mean nothing else: no return list, no status list and no currency mapping holds its tokens.
    sign({ provider_return_code: "0" }), sign({ provider_return_code: "-901" }), sign({ provider_return_code: "-404" }),
    sign({ provider_return_code: "-102" }),
  ];
  for (const [index, codes] of refused.entries()) {
    assert.throws(() => validateProfile(withEntries(codes)), ProfileError, `refused ${index}: ${JSON.stringify(codes)}`);
  }
  const listedStatus = withEntries();
  listedStatus.codes.status_voided = ["S3", "0"];
  assert.throws(() => validateProfile(listedStatus), ProfileError, "a status-list value");
  const mappedCurrency = withEntries();
  mappedCurrency.codes.currency_reply = { 0: "ILS", 1: "ILS" };
  assert.throws(() => validateProfile(mappedCurrency), ProfileError, "a mapped currency");
  // Each member it names accepts the documented JSON type of its token.
  for (const [key, accept] of [["error_flag", ["string"]], ["provider_return_code", ["string"]], ["provider_status_code", ["string"]],
    ["provider_currency", ["string"]]]) {
    const copy = withEntries();
    copy.reply[key].accept = accept;
    assert.throws(() => validateProfile(copy), ProfileError, `${key} accepting ${accept}`);
    const control = clone(SYNTHETIC_PROFILE);
    control.reply[key].accept = accept;
    assert.doesNotThrow(() => validateProfile(control), `${key}: the same reply map without the entry`);
  }
});

test("schema: the incomplete-on-error list is a duplicate-free list of the profile's own pre-authorization statuses", () => {
  for (const value of [null, "S9", {}, [9], ["S9", "S9"], ["S1"], ["S0"], ["S5"], ["S8"], [""]]) {
    assert.throws(() => validateProfile(withEntries({ preauthorization_incomplete_on_error: value })), ProfileError,
      JSON.stringify(value));
  }
  const two = withEntries({ preauthorization_incomplete_on_error: ["S9"] });
  two.codes.status_preauthorization = ["S9", "S8"];
  assert.deepEqual([...validateProfile(two).codes.incompleteOnError], ["S9"]);
});

// ---------------------------------------------------------------------------------------------------------------------
// G1: the not-found reply

test("G1: the exact reply is not_found - codes kept, no anomaly, no dropped field; without the entry it stays the gap", () => {
  for (const mode of MODES) {
    assert.deepEqual(outcomeOf(AFTER, SIGN_TEXT, mode), NOT_FOUND, mode);
    assert.ok(isNotFoundReply(AFTER, parseJson(SIGN_TEXT), { mode }), mode);
    // The same reply through a profile without the entry: the status is in no list and the currency is dropped (the
    // behaviour this unit corrects, gap G1 of the provider-response assessment).
    assert.deepEqual(outcomeOf(BEFORE, SIGN_TEXT, mode), { outcome: "anomaly", fields: { error_flag: true, provider_return_code: -80,
      provider_status_code: "0", ...OOC, dropped_fields: [{ field: "provider_currency", rule: "format" }] } }, mode);
    assert.equal(isNotFoundReply(BEFORE, parseJson(SIGN_TEXT), { mode }), false, mode);
  }
  // A member outside the allowlist is never read; a mapped member the reader's absent rule calls absent is absent.
  for (const mode of MODES) {
    for (const extra of [{ SynMessage: '"SYNTHETIC MESSAGE"' }, { SynCardNumber: '"SYNTHETIC-CARD-FIELD"' }, { SynApproval: "null" },
      { SynApproval: '""' }, { SynApproval: '" "' }, { SynPhone: "null" }, { SynAmount: "null" }, { SynTip: "null" },
      { SynSavedAt: '""' }]) {
      assert.deepEqual(outcomeOf(AFTER, textOf({ ...SIGN, ...extra }), mode), NOT_FOUND, `${mode} ${JSON.stringify(extra)}`);
    }
  }
});

test("G1: a TEST reply's discarded reference and card members are not read for the shape either; a LIVE one's are", () => {
  for (const extra of [{ SynReference: '"SYN-REF-9"' }, { SynApprovalNumber: '"APPR9"' }, { SynVoucher: '"VCH9"' },
    { SynDeposit: '"DEP9"' }, { SynLast4: '"4242"' }, { SynBrand: '"BR9"' }, { SynEntry: '"CHIP"' }, { SynMethod: '"CARD"' }]) {
    const text = textOf({ ...SIGN, ...extra });
    assert.deepEqual(outcomeOf(AFTER, text, "test"), NOT_FOUND, `test ${JSON.stringify(extra)}: discarded unread (D-057 point 8)`);
    assert.deepEqual(outcomeOf(AFTER, text, "live"), outcomeOf(BEFORE, text, "live"), `live ${JSON.stringify(extra)}: as before`);
    assert.equal(outcomeOf(AFTER, text, "live").outcome, "anomaly", `live ${JSON.stringify(extra)}`);
  }
});

test("G1: every near miss - another token, spelling or type, an absent member, one more member - is classified as before", () => {
  const alternatives = {
    SynError: ["false", '"true"', "1", "null", undefined],
    SynReturn: ["-81", "-8", "-800", "80", "0", '"-80"', "-80.0", "-8e1", "null", undefined],
    SynStatus: ["1", "-0", "0.0", "0e0", '"0"', "null", '""', "true", undefined],
    SynCurrency: ["1", "2", "-0", "0.0", "0e0", '"0"', "null", '""', "false", undefined],
  };
  const variants = [];
  for (const [name, tokens] of Object.entries(alternatives)) {
    for (const token of tokens) variants.push(textOf({ ...SIGN, [name]: token }));
  }
  for (const extra of [{ SynApproval: '"A1"' }, { SynApproval: '"D1"' }, { SynApproval: '"X9"' }, { SynPhone: "false" }, { SynPhone: "true" },
    { SynAmount: "0" }, { SynAmount: "12.34" }, { SynTip: "0" }, { SynTip: "5" }, { SynSavedAt: '"2026-10-27T10:00:05Z"' }]) {
    variants.push(textOf({ ...SIGN, ...extra }));
  }
  // Two members changed together, and the members alone.
  variants.push(textOf({ ...SIGN, SynStatus: "1", SynCurrency: "1" }), textOf({ SynError: "true", SynReturn: "-80" }),
    textOf({ SynStatus: "0", SynCurrency: "0" }), "{}");
  assert.ok(variants.length > 45, `${variants.length} near misses`);
  for (const mode of MODES) {
    for (const text of variants) {
      const after = outcomeOf(AFTER, text, mode);
      assert.deepEqual(after, outcomeOf(BEFORE, text, mode), `${mode} ${text}: as before`);
      assert.notEqual(after.outcome, "not_found", `${mode} ${text}: never not_found`);
      assert.equal(isNotFoundReply(AFTER, parseJson(text), { mode }), false, `${mode} ${text}`);
    }
  }
});

test("G1: the reply is never enumerated - only the allowlisted names are touched, as by the reader", () => {
  const names = Object.values(SYNTHETIC_PROFILE.reply).map((spec) => spec.name);
  for (const mode of MODES) {
    for (const text of [SIGN_TEXT, textOf({ ...SIGN, SynMessage: '"SYNTHETIC MESSAGE"', SynAmount: "1" })]) {
      const touched = new Set();
      const proxy = new Proxy(parseJson(text), {
        get(target, key) { touched.add(String(key)); return target[key]; },
        getOwnPropertyDescriptor(target, key) { touched.add(String(key)); return Reflect.getOwnPropertyDescriptor(target, key); },
        has(target, key) { touched.add(String(key)); return key in target; },
        ownKeys() { throw new Error("the reply is never enumerated"); },
      });
      lookupOutcome(AFTER, proxy, { mode });
      assert.ok([...touched].every((name) => names.includes(name)), `${mode}: ${[...touched]}`);
      assert.ok(!touched.has("SynMessage"), mode);
    }
  }
});

test("G1: the shape never moves a reply that already concluded or anomalous under the other rules", () => {
  // The listed not-found / pending codes and statuses of the synthetic profile keep their own outcomes (D-063 point 2).
  for (const mode of MODES) {
    for (const [text, outcome] of [['{"SynError":true,"SynReturn":-404}', "not_found"], ['{"SynError":false,"SynReturn":-102}', "pending"],
      ['{"SynStatus":"S0"}', "not_found"], ['{"SynStatus":"S5"}', "pending"],
      ['{"SynError":false,"SynReturn":0,"SynStatus":"S1","SynAmount":12.34,"SynCurrency":1}', "approved"],
      ['{"SynError":true,"SynReturn":-7,"SynApproval":"D2"}', "declined"]]) {
      assert.equal(outcomeOf(AFTER, text, mode).outcome, outcome, `${mode} ${text}`);
      assert.deepEqual(outcomeOf(AFTER, text, mode), outcomeOf(BEFORE, text, mode), `${mode} ${text}`);
    }
  }
});

// ---------------------------------------------------------------------------------------------------------------------
// G2: the incomplete PIN-pad attempt

const INCOMPLETE = Object.freeze({ SynError: "true", SynReturn: "-50008", SynStatus: '"S9"' });
const incomplete = (fields) => ({ outcome: "not_found", fields: { error_flag: true, provider_status_code: "S9", ...fields,
  provider_return_class: "error" } });
const preauthorization = (fields) => ({ outcome: "anomaly", fields: { ...fields, anomaly_code: "preauthorization",
  provider_return_class: "unclassified" } });

test("G2: a listed status with the error flag true and nothing contradicting is not_found (class error); without the entry it is the pre-authorization anomaly", () => {
  const cases = [
    [INCOMPLETE, { provider_return_code: -50008 }],
    [{ ...INCOMPLETE, SynReturn: undefined }, {}],
    [{ ...INCOMPLETE, SynReturn: "-80" }, { provider_return_code: -80 }],
    [{ ...INCOMPLETE, SynReturn: "4" }, { provider_return_code: 4 }],
    // A readable amount and a mapped currency may stand beside it; so may a phone flag false, a zero tip, a blank type.
    [{ ...INCOMPLETE, SynAmount: "12.34", SynCurrency: "1" }, { provider_return_code: -50008, provider_amount: "12.34",
      provider_currency: "ILS" }],
    [{ ...INCOMPLETE, SynPhone: "false", SynTip: "0", SynApproval: '""' }, { provider_return_code: -50008, phone_authorization: false,
      tip_amount: "0.00" }],
    // A member outside the allowlist is never read.
    [{ ...INCOMPLETE, SynMessage: '"SYNTHETIC MESSAGE"' }, { provider_return_code: -50008 }],
  ];
  for (const mode of MODES) {
    for (const [members, fields] of cases) {
      const text = textOf(members);
      assert.deepEqual(outcomeOf(AFTER, text, mode), incomplete(fields), `${mode} ${text}`);
      assert.deepEqual(outcomeOf(BEFORE, text, mode), preauthorization({ error_flag: true, provider_status_code: "S9", ...fields }),
        `${mode} ${text}: the pre-authorization anomaly without the entry (gap G2)`);
    }
  }
});

test("G2: the open pre-authorization, a missing or unreadable flag, contradictory or malformed evidence are classified as before", () => {
  const variants = [
    // The flag false (the open pre-authorization), absent, null, or in another JSON type.
    { ...INCOMPLETE, SynError: "false" }, { ...INCOMPLETE, SynError: undefined }, { ...INCOMPLETE, SynError: "null" },
    { ...INCOMPLETE, SynError: '"true"' }, { ...INCOMPLETE, SynError: "1" },
    // Contradictory: an approval type of any kind, a phone-authorization request, a tip above zero, a success or duplicate code.
    { ...INCOMPLETE, SynApproval: '"A1"' }, { ...INCOMPLETE, SynApproval: '"D1"' }, { ...INCOMPLETE, SynApproval: '"X9"' },
    { ...INCOMPLETE, SynPhone: "true" }, { ...INCOMPLETE, SynTip: "5" }, { ...INCOMPLETE, SynTip: "0.01" },
    { ...INCOMPLETE, SynReturn: "0" }, { ...INCOMPLETE, SynReturn: "-901" },
    // Malformed: an unreadable essential field, the zero currency among them (a sentinel of the not-found shape only).
    { ...INCOMPLETE, SynCurrency: "0" }, { ...INCOMPLETE, SynCurrency: '"ILSX"' }, { ...INCOMPLETE, SynAmount: '"12.34"' },
    { ...INCOMPLETE, SynAmount: "1e3" }, { ...INCOMPLETE, SynTip: '"0"' }, { ...INCOMPLETE, SynReturn: '"-50008"' },
    { ...INCOMPLETE, SynPhone: '"no"' }, { ...INCOMPLETE, SynApproval: "7" },
  ];
  for (const mode of MODES) {
    for (const members of variants) {
      const text = textOf(members);
      const after = outcomeOf(AFTER, text, mode);
      assert.deepEqual(after, outcomeOf(BEFORE, text, mode), `${mode} ${text}: as before`);
      assert.equal(after.outcome, "anomaly", `${mode} ${text}`);
    }
  }
  // Literal pins of the three kinds: the open pre-authorization, a contradiction and the zero currency.
  assert.deepEqual(outcomeOf(AFTER, textOf({ ...INCOMPLETE, SynError: "false" })), preauthorization({ error_flag: false,
    provider_return_code: -50008, provider_status_code: "S9" }));
  assert.deepEqual(outcomeOf(AFTER, textOf({ ...INCOMPLETE, SynApproval: '"D1"' })), preauthorization({ error_flag: true,
    provider_return_code: -50008, provider_status_code: "S9", approval_type: "D1" }), "a declined type never declines here");
  assert.deepEqual(outcomeOf(AFTER, textOf({ ...INCOMPLETE, SynCurrency: "0" })), { outcome: "anomaly", fields: { error_flag: true,
    provider_return_code: -50008, provider_status_code: "S9", ...OOC, dropped_fields: [{ field: "provider_currency", rule: "format" }] } });
});

test("G2: only the listed statuses - another pre-authorization status, and every other status, are classified as before", () => {
  const twoProfile = withEntries({ preauthorization_incomplete_on_error: ["S9"] });
  twoProfile.codes.status_preauthorization = ["S9", "S8"];
  const two = validateProfile(twoProfile);
  const twoBefore = clone(SYNTHETIC_PROFILE);
  twoBefore.codes.status_preauthorization = ["S9", "S8"];
  const before = validateProfile(twoBefore);
  for (const mode of MODES) {
    const s8 = textOf({ ...INCOMPLETE, SynStatus: '"S8"' });
    assert.deepEqual(outcomeOf(two, s8, mode), preauthorization({ error_flag: true, provider_return_code: -50008,
      provider_status_code: "S8" }), `${mode}: a listed pre-authorization status outside the incomplete-on-error list`);
    assert.deepEqual(outcomeOf(two, textOf(INCOMPLETE), mode), incomplete({ provider_return_code: -50008 }), mode);
    for (const status of ['"S1"', '"S3"', '"S4"', '"S6"', '"S0"', '"S5"', '"S7"', "0"]) {
      const text = textOf({ ...INCOMPLETE, SynStatus: status });
      assert.deepEqual(outcomeOf(two, text, mode), outcomeOf(before, text, mode), `${mode} ${status}`);
    }
  }
});

// ---------------------------------------------------------------------------------------------------------------------
// G3: the released attempt before its start deadline

const BEFORE_DEADLINE = { start_deadline_passed: false };
const AFTER_DEADLINE = { start_deadline_passed: true };
const SOURCES = ["auto", "operator"];
const ROLES = ["cashier", "manager", "restaurant_owner", "org_owner"];
const UNAVAILABLE = { ok: false, error: "unavailable" };
const WOULD_BE_ANOMALY = { SynError: true, SynReturn: -77, SynStatus: "S9", SynCurrency: 0 };
const found = (fields = {}) => ({ SynError: false, SynReturn: 0, SynStatus: "S1", SynAmount: numberToken("12.34"), SynCurrency: 1,
  ...fields });
const finishOf = (w) => w.calls.rpc.filter((call) => call.name === "card_attempt_finish");
const lookupEcho = (body) => envelope({ approved: "approved", declined: "declined" }[body.p_outcome] ?? "released", { mode: body.p_mode });
const scripted = (mode, readExtra = {}, extra = {}) => ({
  card_attempt_context: contextOk({ attempt: contextAttempt("released", mode) }),
  card_attempt_adapter_read: adapterRead("released", mode, readExtra),
  card_attempt_finish: lookupEcho,
  ...extra,
});
const envOf = (mode) => (mode === "live" ? { env: LIVE_ENV } : {});
const assertUntouched = (w, label) => {
  assert.deepEqual(w.calls.provider, [], `${label}: no provider request`);
  assert.equal(finishOf(w).length, 0, `${label}: no finish, so no stamp and no poll count`);
  assert.deepEqual(w.rpcNames(), ["card_attempt_context", "card_attempt_adapter_read"], label);
};

test("G3: a released attempt before its start deadline answers its stored envelope - every source, role and mode; no lookup, no finish", async () => {
  for (const mode of MODES) {
    for (const source of SOURCES) {
      for (const role of ROLES) {
        const label = `${mode} ${source} ${role}`;
        const w = world({ ...envOf(mode), rpc: scripted(mode, BEFORE_DEADLINE, {
          card_attempt_context: contextOk({ role, attempt: contextAttempt("released", mode) }) }), provider: { lookup: WOULD_BE_ANOMALY } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 200, label);
        assert.deepEqual(out.body, envelope("released", { mode }), `${label}: exactly the stored envelope`);
        assertUntouched(w, label);
      }
    }
  }
});

test("G3: missing or malformed deadline evidence of a released attempt fails closed before any provider request", async () => {
  const absent = adapterRead("released", "test");
  delete absent.start_deadline_passed;
  const malformed = [["absent", absent], ...[null, "false", "true", "", 0, 1, {}, [], [false]].map((value) =>
    [JSON.stringify(value), adapterRead("released", "test", { start_deadline_passed: value })])];
  for (const [label, read] of malformed) {
    for (const source of SOURCES) {
      for (const role of ["cashier", "manager"]) {
        const w = world({ rpc: scripted("test", {}, { card_attempt_adapter_read: read,
          card_attempt_context: contextOk({ role, attempt: contextAttempt("released") }) }), provider: { lookup: found() } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 503, `${label} ${source} ${role}`);
        assert.deepEqual(out.body, UNAVAILABLE, `${label} ${source} ${role}`);
        assertUntouched(w, `${label} ${source} ${role}`);
      }
    }
  }
});

test("G3: inside the window nothing of the lookup path decides for a released attempt: not the poll count, the stamps, the profile or the configuration", async () => {
  const cases = [
    ["a cashier's automatic poll at the cap", { auto_poll_count: 90 }, {}],
    ["an unreadable poll count", { auto_poll_count: "many" }, {}],
    ["a lookup stamp inside the minimum interval", { last_lookup_at: "2026-10-27T10:00:08.500000+00:00", server_ts: "2026-10-27T10:00:10.000000+00:00" }, {}],
    ["an unreadable lookup stamp", { last_lookup_at: "yesterday" }, {}],
    ["no wire profile", {}, { profile: null }],
    ["a configuration that cannot feed the profile", {}, { env: { POS_CARD_PROVIDER_CONFIG: JSON.stringify(providerConfig({
      credentials: { ...providerConfig().credentials, "cred-test": { mode: "test", scope: "development", secret: { terminal: "SYNTERM" } } } })) } }],
    ["no configuration at all", {}, { env: { POS_CARD_PROVIDER_CONFIG: undefined } }],
  ];
  for (const [label, readExtra, options] of cases) {
    for (const source of SOURCES) {
      const w = world({ ...options, rpc: scripted("test", { ...BEFORE_DEADLINE, ...readExtra }), provider: { lookup: WOULD_BE_ANOMALY } });
      const out = await w.run(statusInput({ source }));
      assert.equal(out.status, 200, `${label} ${source}`);
      assert.deepEqual(out.body, envelope("released", readExtra.server_ts ? { server_ts: readExtra.server_ts } : {}), `${label} ${source}`);
      assertUntouched(w, `${label} ${source}`);
    }
  }
});

test("G3: from the start deadline on a released attempt is recovered as before - one lookup by the stored key, one finish; cap and cadence", async () => {
  for (const mode of MODES) {
    for (const source of SOURCES) {
      for (const [reply, outcome] of [[found(), "approved"], [{ SynError: true, SynReturn: -404 }, "not_found"],
        [{ SynError: false, SynReturn: -102 }, "pending"], [WOULD_BE_ANOMALY, "anomaly"]]) {
        const label = `${mode} ${source} ${outcome}`;
        const w = world({ ...envOf(mode), rpc: scripted(mode, AFTER_DEADLINE), provider: { lookup: reply } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 200, label);
        assert.deepEqual(w.calls.provider.map((call) => call.op), ["lookup"], label);
        assert.equal(w.calls.provider[0].body.syn_query, QUERY_KEY, label);
        assertCleanProviderRequests(assert, w);
        const finishes = finishOf(w);
        assert.equal(finishes.length, 1, label);
        // DECISION D-073 point 5: the reservation carries the poll source; the finish never counts it again.
        assert.deepEqual([finishes[0].body.p_source, finishes[0].body.p_outcome, finishes[0].body.p_poll_source,
          finishes[0].body.p_attempt_row_id], ["lookup", outcome, null, ROW], label);
        assert.deepEqual(w.calls.rpc.filter((call) => call.name === "card_attempt_lookup_reserve")
          .map((call) => call.body.p_poll_source), [source], label);
      }
    }
  }
  const capped = world({ rpc: scripted("test", { ...AFTER_DEADLINE, auto_poll_count: 90 }), provider: { lookup: found() } });
  assert.deepEqual((await capped.run(statusInput())).body, { ok: false, error: "poll_limit", attempt_id: ATTEMPT, attempt_state: "released" });
  assert.deepEqual(capped.calls.provider, []);
  const recent = world({ rpc: scripted("test", { ...AFTER_DEADLINE, last_lookup_at: "2026-10-27T10:00:08.500000+00:00",
    server_ts: "2026-10-27T10:00:10.000000+00:00" }), provider: { lookup: found() } });
  assert.equal((await recent.run(statusInput({ source: "operator" }))).body.state, "released");
  assert.deepEqual(recent.calls.provider, []);
  assert.equal(finishOf(recent).length, 0);
});

test("G3: resolved released attempts answer before the guard; O1: unknown ones are held like them until the deadline", async () => {
  for (const read of [{ ...adapterRead("released", "test", BEFORE_DEADLINE), resolution: "test_closed" },
    { ...adapterRead("released", "test", { start_deadline_passed: "no" }), resolution: "test_closed" }]) {
    const w = world({ rpc: scripted("test", {}, { card_attempt_adapter_read: read }), provider: { lookup: found() } });
    const out = await w.run(statusInput({ source: "operator" }));
    assert.equal(out.status, 200);
    assert.deepEqual([out.body.state, out.body.resolution], ["released", "test_closed"]);
    assertUntouched(w, "resolved released");
  }
  for (const [evidence, ops, status] of [[BEFORE_DEADLINE, [], 200], [AFTER_DEADLINE, ["lookup"], 200],
    [{ start_deadline_passed: "false" }, [], 503]]) {
    const w = world({ rpc: { card_attempt_context: contextOk({ attempt: contextAttempt("unknown") }),
      card_attempt_adapter_read: adapterRead("unknown", "test", evidence), card_attempt_finish: envelope("unknown") },
    provider: { lookup: { SynError: false, SynReturn: -102 } } });
    const out = await w.run(statusInput());
    assert.equal(out.status, status, JSON.stringify(evidence));
    assert.deepEqual(w.calls.provider.map((call) => call.op), ops, JSON.stringify(evidence));
  }
});

test("G3: one attempt's life - released while its commit is open: the release goes out as before, no status query until the deadline", async () => {
  // A SCRIPT of the pinned SQL rules this unit rests on (not a PostgreSQL run; the unit's local end-to-end run is the
  // database evidence): a release moves a sent row before its deadline to released; a commit reply finishes only a
  // still-sent row; a lookup finish stamps, and a past-deadline sent row with no conclusion becomes unknown.
  let passed = false;
  const row = { state: "sent", discardedCommitReplies: 0, lookups: 0 };
  const w = world({ timing: { ...TIMING, startWindowMs: 40, commitBudgetMs: 2_000 }, rpc: {
    card_attempt_context: (body) => contextOk({ attempt: body.p_attempt_id === null ? null : contextAttempt(row.state) }),
    card_attempt_claim: freshClaim(),
    card_attempt_adapter_read: () => adapterRead(row.state, "test", { start_deadline_passed: passed }),
    card_attempt_mark_release_requested: () => envelope(row.state),
    card_attempt_finish: (body) => {
      if (body.p_source === "commit") {
        if (row.state !== "sent") row.discardedCommitReplies += 1;
        else row.state = { approved: "approved", declined: "declined" }[body.p_outcome] ?? "unknown";
      } else if (body.p_source === "release") {
        if (body.p_outcome === "released" && row.state === "sent" && !passed) row.state = "released";
      } else if (body.p_source === "lookup") {
        row.lookups += 1;
      }
      return envelope(row.state);
    },
  }, provider: { commit: never, release: { SynError: false, SynReturn: 0 }, lookup: { SynError: true, SynReturn: -404 } } });
  assert.equal((await w.run(startTest())).body.state, "sent", "start answers sent inside its window");
  assert.equal((await w.run(releaseInput())).body.state, "released", "the release itself is unchanged");
  assert.deepEqual(w.calls.provider.map((call) => call.op), ["commit", "release"]);
  for (const source of [...SOURCES, ...SOURCES, ...SOURCES]) {
    assert.deepEqual((await w.run(statusInput({ source }))).body, envelope("released"), `${source}: held`);
  }
  assert.deepEqual(w.calls.provider.map((call) => call.op), ["commit", "release"], "no status query while the commit may be open");
  assert.equal(row.lookups, 0);
  passed = true;
  assert.equal((await w.run(statusInput())).body.state, "released");
  assert.deepEqual(w.calls.provider.map((call) => call.op), ["commit", "release", "lookup"], "recovery from the deadline on");
  assert.equal(row.lookups, 1);
  await w.settle();
  assert.equal(row.discardedCommitReplies, 1, "the commit's own late answer still meets the released row");
  assert.equal(row.state, "released");
  assertCleanProviderRequests(assert, w);
});

test("source: the guard names exactly the three held states (O1), once, after the scope and resolution checks and before every lookup step", async () => {
  const text = (await readFile(new URL("../handler.mjs", import.meta.url), "utf8")).replace(/\r\n/g, "\n");
  const status = text.slice(text.indexOf("  async function status("), text.indexOf("  async function release("));
  const guard = 'if (read.state === "sent" || read.state === "released" || read.state === "unknown") {';
  assert.equal(status.split(guard).length - 1, 1, "one guard over the three states");
  assert.equal(text.split(guard).length - 1, 1, "and nowhere else");
  const order = ["read.resolution !== undefined", "LOOKUP_STATES.includes(read.state)", guard,
    'typeof read.start_deadline_passed !== "boolean"', "read.start_deadline_passed === false", "AUTO_POLL_CAP",
    "provider.transport.lookup("];
  const at = order.map((needle) => status.indexOf(needle));
  assert.ok(at.every((index) => index >= 0), JSON.stringify(at));
  assert.deepEqual(at, [...at].sort((a, b) => a - b));
  assert.match(text, /^const LOOKUP_STATES = \["sent", "unknown", "released"\];$/m, "the provider-bound states are unchanged");
  // The engine's lookup goes through lookupOutcome; the classifier and reader are the same functions as before.
  const engine = (await readFile(new URL("../lib/provider/engine.mjs", import.meta.url), "utf8")).replace(/\r\n/g, "\n");
  assert.equal(engine.split("return lookupOutcome(profile, answer.value, ctx);").length - 1, 1);
  assert.equal(engine.split("classifyLookup(profile, read)").length - 1, 1, "classified in one place");
  assert.ok(typeof classifyLookup === "function" && typeof extractReply === "function");
});
