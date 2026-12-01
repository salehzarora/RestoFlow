// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-COMPLETE-NOT-FOUND-REPLY-001 (DECISION D-072; API_CONTRACT section 4.55.5): the
// provider's COMPLETE not-found reply, on the synthetic wire profile.
//
// D-072 lets the profile's exact not-found reply (D-071 G1) also name the zero tokens of the amount member - a
// non-empty, duplicate-free list drawn from exactly 0, 0.0 and 0.00. Within that one shape the amount is then absent
// (the absent rule of D-058 point 10) or exactly one of the named JSON number tokens; it is a sentinel like the zero
// currency: never an amount, never forwarded to SQL, never a dropped field. A string, a negative zero, an exponent,
// another spelling, a non-zero amount and every contradicting allowlisted member keep their earlier outcome, and a
// profile without the amount entry reads every reply exactly as D-071 does.
//
// The differential tests compare the engine with the D-071 entry and with the D-071 entry plus the D-072 amount: the
// claim they prove is "unchanged except the named tokens". Literal expectations pin the absolute outcomes. The real
// candidate's cases stand in test/zcredit_profile.test.mjs. Synthetic data only: no reply below is a reply a provider sent.
import "./no_network.mjs";
import test from "node:test";
import assert from "node:assert/strict";
import { settleAll, blocked, stray, SYNTHETIC_PROFILE } from "./fixtures.mjs";
import { isNotFoundReply, lookupOutcome, ProfileError, validateProfile } from "../lib/provider/engine.mjs";
import { parseJson, stringifyJson } from "../lib/json.mjs";

test.after(async () => { await settleAll(); assert.deepEqual(blocked, []); assert.deepEqual(stray, []); });

const clone = (value) => JSON.parse(JSON.stringify(value));
const FOUR = Object.freeze({ error_flag: true, provider_return_code: "-80", provider_status_code: "0", provider_currency: "0" });
const ZEROS = Object.freeze(["0", "0.0", "0.00"]);
/** The synthetic profile with the D-071 not-found reply, plus (or not) the D-072 amount tokens. */
const withReply = (sign) => {
  const copy = clone(SYNTHETIC_PROFILE);
  copy.codes = { ...copy.codes, lookup_not_found_reply: clone(sign) };
  return copy;
};
const D071 = validateProfile(withReply(FOUR));
const D072 = validateProfile(withReply({ ...FOUR, provider_amount: [...ZEROS] }));
const MODES = ["live", "test"];
const OOC = { anomaly_code: "out_of_contract", provider_return_class: "unclassified" };
const NOT_FOUND = Object.freeze({ outcome: "not_found", fields: { error_flag: true, provider_return_code: -80, provider_status_code: "0",
  provider_return_class: "not_found" } });

/** One reply text through lookupOutcome, as the finish receives it (number tokens as JSON numbers). */
const outcomeOf = (profile, text, mode = "live") => {
  const out = lookupOutcome(profile, parseJson(text), { mode });
  return { outcome: out.outcome, fields: JSON.parse(stringifyJson(out.fields)) };
};
/** A reply text from raw member tokens; an undefined token leaves the member out. */
const textOf = (members) => `{${Object.entries(members).filter(([, token]) => token !== undefined)
  .map(([name, token]) => `"${name}":${token}`).join(",")}}`;
const SIGN = Object.freeze({ SynError: "true", SynReturn: "-80", SynStatus: "0", SynCurrency: "0" });

// ---------------------------------------------------------------------------------------------------------------------
// Schema

test("schema: the amount entry is optional; named, it is normalized to a frozen list of the given zero tokens", () => {
  assert.deepEqual({ ...D071.codes.notFoundReply }, { ...FOUR }, "without the entry: exactly D-071's four tokens");
  assert.equal(Object.hasOwn(D071.codes.notFoundReply, "provider_amount"), false);
  assert.deepEqual({ ...D072.codes.notFoundReply }, { ...FOUR, provider_amount: ["0", "0.0", "0.00"] });
  assert.ok(Object.isFrozen(D072.codes.notFoundReply) && Object.isFrozen(D072.codes.notFoundReply.provider_amount));
  for (const tokens of [["0"], ["0.0"], ["0.00"], ["0.0", "0"], ["0.00", "0", "0.0"]]) {
    assert.deepEqual([...validateProfile(withReply({ ...FOUR, provider_amount: tokens })).codes.notFoundReply.provider_amount], tokens,
      JSON.stringify(tokens));
  }
});

test("schema: the amount entry is a non-empty, duplicate-free list of exactly the three canonical zero tokens", () => {
  const refused = [
    // Not a list of strings.
    "0", "0.0", 0, null, true, {}, [0], [0.0], [null], [["0"]],
    // Empty, or a duplicate.
    [], ["0", "0"], ["0.0", "0", "0.0"],
    // Any other token: a sign, an exponent, a third fraction digit, a leading zero, a non-zero amount, a blank, a space.
    ["-0"], ["+0"], ["-0.0"], ["0e0"], ["0E0"], ["0.000"], ["00"], ["00.0"], [".0"], ["0."], ["0.01"], ["1"], ["0.10"],
    [""], [" 0"], ["0 "], ["0", "0.000"],
  ];
  for (const [index, tokens] of refused.entries()) {
    assert.throws(() => validateProfile(withReply({ ...FOUR, provider_amount: tokens })), ProfileError,
      `refused ${index}: ${JSON.stringify(tokens)}`);
  }
  // The entry names only the amount: no other optional member is accepted in the not-found reply.
  for (const extra of [{ tip_amount: ["0"] }, { approval_type: null }, { provider_amount_tokens: ["0"] }]) {
    assert.throws(() => validateProfile(withReply({ ...FOUR, ...extra })), ProfileError, JSON.stringify(extra));
  }
  // Without the four members the amount alone is no not-found reply.
  assert.throws(() => validateProfile(withReply({ provider_amount: [...ZEROS] })), ProfileError);
});

// ---------------------------------------------------------------------------------------------------------------------
// The reply

test("D-072: with the amount entry, the four-member reply plus an absent or named zero amount is not_found - nothing more forwarded", () => {
  for (const mode of MODES) {
    for (const token of [undefined, "null", '""', '" "', "0", "0.0", "0.00"]) {
      const text = textOf({ ...SIGN, SynAmount: token });
      assert.deepEqual(outcomeOf(D072, text, mode), NOT_FOUND, `${mode} ${text}`);
      assert.equal(isNotFoundReply(D072, parseJson(text), { mode }), true, `${mode} ${text}`);
    }
    // Members outside the allowlist are never read, with or without the amount.
    const complete = textOf({ ...SIGN, SynAmount: "0.0", SynMessage: '"SYNTHETIC MESSAGE"', SynSavedAt: "null" });
    assert.deepEqual(outcomeOf(D072, complete, mode), NOT_FOUND, `${mode} ${complete}`);
  }
});

test("D-072: a profile naming only some zeros accepts only those; the others stay near misses", () => {
  const only = validateProfile(withReply({ ...FOUR, provider_amount: ["0.0"] }));
  for (const mode of MODES) {
    assert.deepEqual(outcomeOf(only, textOf({ ...SIGN, SynAmount: "0.0" }), mode), NOT_FOUND, mode);
    for (const token of ["0", "0.00"]) {
      const text = textOf({ ...SIGN, SynAmount: token });
      assert.deepEqual(outcomeOf(only, text, mode), { outcome: "anomaly", fields: { error_flag: true, provider_return_code: -80,
        provider_status_code: "0", provider_amount: "0.00", ...OOC, dropped_fields: [{ field: "provider_currency", rule: "format" }] } },
      `${mode} ${text}`);
    }
  }
});

test("D-072: every other amount, and every contradiction beside a zero amount, reads exactly as without the amount entry", () => {
  const variants = [];
  // Another amount: a string, a negative zero, an exponent, a third fraction digit, a non-zero amount, another type.
  for (const token of ['"0"', '"0.0"', '"0.00"', "-0", "-0.0", "0e0", "0E0", "0.0e0", "0.000", "0.01", "0.1", "1", "12.34", "true", "false",
    "[]", "{}"]) {
    variants.push(textOf({ ...SIGN, SynAmount: token }));
  }
  // A zero amount beside a contradicting allowlisted member, or with a code of the shape changed.
  for (const zero of ZEROS) {
    for (const extra of [{ SynApproval: '"A1"' }, { SynApproval: '"D1"' }, { SynPhone: "false" }, { SynPhone: "true" }, { SynTip: "0" },
      { SynTip: "5" }, { SynReturn: "-81" }, { SynStatus: "1" }, { SynStatus: '"S1"' }, { SynError: "false" }, { SynError: undefined },
      { SynCurrency: "1" }, { SynCurrency: undefined }, { SynStatus: undefined }]) {
      variants.push(textOf({ ...SIGN, SynAmount: zero, ...extra }));
    }
  }
  assert.ok(variants.length > 50, `${variants.length} variants`);
  for (const mode of MODES) {
    for (const text of variants) {
      const after = outcomeOf(D072, text, mode);
      assert.deepEqual(after, outcomeOf(D071, text, mode), `${mode} ${text}: as without the amount entry`);
      assert.notEqual(after.outcome, "not_found", `${mode} ${text}: never not_found`);
      assert.equal(isNotFoundReply(D072, parseJson(text), { mode }), false, `${mode} ${text}`);
    }
  }
  // Literal anchors of the same rule (the differential above proves "as before"; these pin what "before" is).
  assert.deepEqual(outcomeOf(D072, textOf({ ...SIGN, SynAmount: '"0.0"' })), { outcome: "anomaly", fields: { error_flag: true,
    provider_return_code: -80, provider_status_code: "0", ...OOC,
    dropped_fields: [{ field: "provider_amount", rule: "format" }, { field: "provider_currency", rule: "format" }] } });
  assert.deepEqual(outcomeOf(D072, textOf({ ...SIGN, SynAmount: "8.5" })), { outcome: "anomaly", fields: { error_flag: true,
    provider_return_code: -80, provider_status_code: "0", provider_amount: "8.50", ...OOC,
    dropped_fields: [{ field: "provider_currency", rule: "format" }] } });
});

test("D-072: the amount entry changes nothing for a reply outside the shape - every other outcome is as with D-071 alone", () => {
  for (const mode of MODES) {
    for (const text of ['{"SynError":false,"SynReturn":0,"SynStatus":"S1","SynAmount":12.34,"SynCurrency":1}',
      '{"SynError":true,"SynReturn":-7,"SynApproval":"D2"}', '{"SynError":true,"SynReturn":-80,"SynAmount":0.0}',
      '{"SynError":false,"SynReturn":0,"SynStatus":"S1","SynAmount":0.0,"SynCurrency":1}', '{"SynStatus":"S0"}', "{}"]) {
      assert.deepEqual(outcomeOf(D072, text, mode), outcomeOf(D071, text, mode), `${mode} ${text}`);
    }
  }
});

test("D-072: the reply is never enumerated - only the allowlisted names are touched, as by the reader", () => {
  const names = Object.values(SYNTHETIC_PROFILE.reply).map((spec) => spec.name);
  for (const mode of MODES) {
    for (const text of [textOf({ ...SIGN, SynAmount: "0.0" }), textOf({ ...SIGN, SynAmount: "0.0", SynMessage: '"SYNTHETIC MESSAGE"' })]) {
      const touched = new Set();
      const proxy = new Proxy(parseJson(text), {
        get(target, key) { touched.add(String(key)); return target[key]; },
        getOwnPropertyDescriptor(target, key) { touched.add(String(key)); return Reflect.getOwnPropertyDescriptor(target, key); },
        has(target, key) { touched.add(String(key)); return key in target; },
        ownKeys() { throw new Error("the reply is never enumerated"); },
      });
      lookupOutcome(D072, proxy, { mode });
      assert.ok([...touched].every((name) => names.includes(name)), `${mode}: ${[...touched]}`);
      assert.ok(!touched.has("SynMessage"), mode);
    }
  }
});
