// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-PREMATURE-LOOKUP-GUARD-001 (DECISION D-070; API_CONTRACT section 4.55.5):
// `status` makes no provider lookup for an attempt that is still `sent` before its start deadline. Until that
// deadline the one commit of section 4.55.4 may be in flight, and only its own reply concludes the attempt (SQL lets
// a commit reply finish only a still-sent row), so the verified stored envelope is the answer: no provider request,
// no `card_attempt_finish`, no stamp, no poll count. A `sent` attempt whose adapter read carries no boolean
// `start_deadline_passed` fails closed before any provider request. From the deadline on, and for `unknown`, the
// recovery lookup is unchanged; final and resolved attempts are unchanged; `start`, `release` and `free_order` are
// unchanged, and no flag gates `status`. DECISION D-071 (G3) extends the same hold to a `released` attempt before its
// start deadline (test/provider_recovery_semantics.test.mjs); the cases below that touch `released` say so.
//
// Synthetic data only. The provider replies below are made for these tests; none is a reply a provider sent.
import "./no_network.mjs";
import test from "node:test";
import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { adapterRead, assertCleanProviderRequests, ATTEMPT, blocked, contextAttempt, contextOk, envelope, freeInput,
  freshClaim, id, LIVE_ENV, never, numberToken, OTHER_DEVICE, providerConfig, QUERY_KEY, releaseInput, ROW,
  settleAll, startTest, statusInput, stray, TIMING, world } from "./fixtures.mjs";

test.after(async () => { await settleAll(); assert.deepEqual(blocked, []); assert.deepEqual(stray, []); });

const SENT_BEFORE = { start_deadline_passed: false };
const SENT_AFTER = { start_deadline_passed: true };
const SOURCES = ["auto", "operator"];
const ROLES = ["cashier", "manager", "restaurant_owner", "org_owner"];
const UNAVAILABLE = { ok: false, error: "unavailable" };
// A lookup reply that WOULD move a sent row if it were ever asked for: a charge-bearing status with a refused currency.
const WOULD_BE_ANOMALY = { SynError: true, SynReturn: -77, SynStatus: "S9", SynCurrency: 0 };
const found = (fields = {}) => ({ SynError: false, SynReturn: 0, SynStatus: "S1", SynAmount: numberToken("12.34"), SynCurrency: 1,
  ...fields });
const finishOf = (w) => w.calls.rpc.filter((call) => call.name === "card_attempt_finish");
const reserveOf = (w) => w.calls.rpc.filter((call) => call.name === "card_attempt_lookup_reserve");
const lookupEcho = (body) => envelope({ approved: "approved", declined: "declined" }[body.p_outcome] ?? "unknown", { mode: body.p_mode });
const scripted = (state, mode, readExtra = {}, extra = {}) => ({
  card_attempt_context: contextOk({ attempt: contextAttempt(state, mode) }),
  card_attempt_adapter_read: adapterRead(state, mode, readExtra),
  card_attempt_finish: lookupEcho,
  ...extra,
});
const envOf = (mode) => (mode === "live" ? { env: LIVE_ENV } : {});
/** Nothing reached the provider and nothing was written: the two reads are the only calls. */
const assertUntouched = (w, label) => {
  assert.deepEqual(w.calls.provider, [], `${label}: no provider request`);
  assert.equal(finishOf(w).length, 0, `${label}: no finish, so no stamp and no poll count`);
  assert.deepEqual(w.rpcNames(), ["card_attempt_context", "card_attempt_adapter_read"], label);
};

test("a still-sent attempt before its start deadline answers its stored envelope: no provider lookup, no finish - every source, role and mode", async () => {
  for (const mode of ["test", "live"]) {
    for (const source of SOURCES) {
      for (const role of ROLES) {
        const label = `${mode} ${source} ${role}`;
        const w = world({ ...envOf(mode), rpc: scripted("sent", mode, SENT_BEFORE, {
          card_attempt_context: contextOk({ role, attempt: contextAttempt("sent", mode) }) }), provider: { lookup: WOULD_BE_ANOMALY } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 200, label);
        assert.deepEqual(out.body, envelope("sent", { mode }), `${label}: exactly the stored envelope`);
        assertUntouched(w, label);
      }
    }
  }
});

test("inside the window nothing of the lookup path decides: not the poll count, the stamps, the wire profile or the configuration", async () => {
  // The poll cap and the cadence bound provider lookups, and none is made here. (SQL's own re-validation of the
  // attempt's configuration records inside card_attempt_adapter_read is unchanged: it answers before this point.)
  const cases = [
    ["a cashier's automatic poll at the cap", { auto_poll_count: 90 }, {}],
    ["a cashier's automatic poll far above the cap", { auto_poll_count: 400 }, {}],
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
      const read = adapterRead("sent", "test", { ...SENT_BEFORE, ...readExtra });
      if (label === "an unreadable lookup stamp" && source === "operator") delete read.last_lookup_at; // an absent stamp too
      const w = world({ ...options, rpc: scripted("sent", "test", {}, { card_attempt_adapter_read: read }), provider: { lookup: WOULD_BE_ANOMALY } });
      const out = await w.run(statusInput({ source }));
      assert.equal(out.status, 200, `${label} ${source}`);
      assert.deepEqual(out.body, envelope("sent", readExtra.server_ts ? { server_ts: readExtra.server_ts } : {}), `${label} ${source}`);
      assertUntouched(w, `${label} ${source}`);
    }
  }
});

test("from the start deadline on the recovery lookup is unchanged: one lookup by the stored key, one finish with the poll source", async () => {
  for (const mode of ["test", "live"]) {
    for (const source of SOURCES) {
      for (const [reply, outcome] of [[found(), "approved"], [{ SynError: true, SynReturn: -404 }, "not_found"],
        [{ SynError: false, SynReturn: -102 }, "pending"], [WOULD_BE_ANOMALY, "anomaly"]]) {
        const label = `${mode} ${source} ${outcome}`;
        const w = world({ ...envOf(mode), rpc: scripted("sent", mode, SENT_AFTER), provider: { lookup: reply } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 200, label);
        assert.deepEqual(w.calls.provider.map((call) => call.op), ["lookup"], label);
        assert.equal(w.calls.provider[0].body.syn_query, QUERY_KEY, label);
        assertCleanProviderRequests(assert, w);
        const finishes = finishOf(w);
        assert.equal(finishes.length, 1, label);
        assert.equal(finishes[0].body.p_source, "lookup", label);
        assert.equal(finishes[0].body.p_outcome, outcome, label);
        // DECISION D-073 point 5: the reservation carries the poll source; the finish never counts it again.
        assert.equal(finishes[0].body.p_poll_source, null, label);
        assert.deepEqual(reserveOf(w).map((call) => call.body.p_poll_source), [source], label);
        assert.equal(finishes[0].body.p_attempt_row_id, ROW, label);
      }
    }
  }
  // The poll cap and the cadence still bound the recovery lookups of a sent attempt past its deadline.
  const capped = world({ rpc: scripted("sent", "test", { ...SENT_AFTER, auto_poll_count: 90 }), provider: { lookup: found() } });
  assert.deepEqual((await capped.run(statusInput())).body, { ok: false, error: "poll_limit", attempt_id: ATTEMPT, attempt_state: "sent" });
  assert.deepEqual(capped.calls.provider, []);
  const recent = world({ rpc: scripted("sent", "test", { ...SENT_AFTER, last_lookup_at: "2026-10-27T10:00:08.500000+00:00",
    server_ts: "2026-10-27T10:00:10.000000+00:00" }), provider: { lookup: found() } });
  assert.equal((await recent.run(statusInput({ source: "operator" }))).body.state, "sent");
  assert.deepEqual(recent.calls.provider, []);
  assert.equal(finishOf(recent).length, 0);
});

test("missing or malformed deadline evidence of a sent attempt fails closed before any provider request", async () => {
  const absent = adapterRead("sent", "test");
  delete absent.start_deadline_passed;
  const malformed = [["absent", absent], ...[null, "false", "true", "", 0, 1, {}, [], [false]].map((value) =>
    [`${JSON.stringify(value)}`, adapterRead("sent", "test", { start_deadline_passed: value })])];
  for (const [label, read] of malformed) {
    for (const source of SOURCES) {
      for (const role of ["cashier", "manager"]) {
        const w = world({ rpc: scripted("sent", "test", {}, { card_attempt_adapter_read: read,
          card_attempt_context: contextOk({ role, attempt: contextAttempt("sent") }) }), provider: { lookup: found() } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 503, `${label} ${source} ${role}`);
        assert.deepEqual(out.body, UNAVAILABLE, `${label} ${source} ${role}`);
        assertUntouched(w, `${label} ${source} ${role}`);
      }
    }
  }
});

test("O1: unknown attempts are held until their start deadline like sent ones, fail closed without the evidence, and are looked up from it on; approved, declined and resolved ones never", async () => {
  const withoutEvidence = (state) => { const read = adapterRead(state, "test"); delete read.start_deadline_passed; return read; };
  // DECISION D-071 (G3) holds a released attempt; O1 (DECISION D-073) holds an unknown one the same way: before
  // its start deadline its own commit may have ended on our side while the terminal still waits for the PIN.
  for (const state of ["unknown"]) {
    for (const source of SOURCES) {
      for (const role of ROLES) {
        const label = `${state} ${source} ${role}`;
        const held = world({ rpc: scripted(state, "test", {}, { card_attempt_adapter_read: adapterRead(state, "test", SENT_BEFORE),
          card_attempt_context: contextOk({ role, attempt: contextAttempt(state) }) }), provider: { lookup: WOULD_BE_ANOMALY } });
        const out = await held.run(statusInput({ source }));
        assert.equal(out.status, 200, label);
        assert.deepEqual(out.body, envelope(state), `${label}: exactly the stored envelope`);
        assertUntouched(held, `${label}: held`);
      }
      for (const read of [withoutEvidence(state), adapterRead(state, "test", { start_deadline_passed: "false" })]) {
        const w = world({ rpc: scripted(state, "test", {}, { card_attempt_adapter_read: read }), provider: { lookup: found() } });
        const out = await w.run(statusInput({ source }));
        assert.equal(out.status, 503, `${state} ${source}`);
        assert.deepEqual(out.body, UNAVAILABLE, `${state} ${source}`);
        assertUntouched(w, `${state} ${source}: fails closed`);
      }
      const w = world({ rpc: scripted(state, "test", {}, { card_attempt_adapter_read: adapterRead(state, "test", SENT_AFTER) }),
        provider: { lookup: { SynError: true, SynReturn: -102 } } });
      await w.run(statusInput({ source }));
      assert.deepEqual(w.calls.provider.map((call) => call.op), ["lookup"], `${state} ${source}: looked up from the deadline on`);
      assert.equal(finishOf(w)[0].body.p_outcome, "pending", `${state} ${source}`);
    }
  }
  // Final and resolved attempts answer their envelope before the guard: they need no deadline evidence at all.
  for (const [state, extra] of [["approved", {}], ["declined", {}], ["sent", { resolution: "test_closed" }],
    ["unknown", { resolution: "test_closed" }], ["released", { resolution: "test_closed" }]]) {
    for (const read of [{ ...adapterRead(state, "test", SENT_BEFORE), ...extra }, { ...withoutEvidence(state), ...extra },
      { ...adapterRead(state, "test", { start_deadline_passed: 7 }), ...extra }]) {
      const w = world({ rpc: scripted(state, "test", {}, { card_attempt_adapter_read: read }), provider: { lookup: found() } });
      const out = await w.run(statusInput({ source: "operator" }));
      assert.equal(out.status, 200, `${state} ${JSON.stringify(extra)}`);
      assert.equal(out.body.state, state);
      if (extra.resolution) assert.equal(out.body.resolution, extra.resolution);
      assertUntouched(w, `${state} ${JSON.stringify(extra)}`);
    }
  }
});

test("the proof, the scope and the envelope come first: a still-sent attempt is never answered past a refusal", async () => {
  // An invalid session: the context proof refuses, no service call follows.
  const invalid = world({ rpc: scripted("sent", "test", SENT_BEFORE, { card_attempt_context: { ok: false, error: "invalid_session" } }),
    provider: { lookup: found() } });
  const refused = await invalid.run(statusInput());
  assert.equal(refused.status, 401);
  assert.deepEqual(refused.body, { ok: false, error: "invalid_session" });
  assert.deepEqual(invalid.rpcNames(), ["card_attempt_context"]);
  // An attempt the proof cannot see.
  const unseen = world({ rpc: scripted("sent", "test", SENT_BEFORE, { card_attempt_context: contextOk({ attempt: null }) }) });
  assert.deepEqual((await unseen.run(statusInput())).body, { ok: false, error: "attempt_not_found" });
  assert.deepEqual(unseen.rpcNames(), ["card_attempt_context"]);
  // The adapter read's own refusals (SQL's re-validation of the attempt's configuration records included) are returned unchanged.
  const position = { attempt_id: ATTEMPT, attempt_state: "sent" };
  for (const [answer, status] of [[{ ok: false, error: "provider_unavailable", ...position, server_ts: "2026-10-27T10:00:00+00:00" }, 503],
    [{ ok: false, error: "invalid_session" }, 401], [{ ok: false, error: "permission_denied" }, 200], [{ ok: false, error: "conflict" }, 200],
    [{ ok: false, error: "attempt_not_found" }, 200]]) {
    const w = world({ rpc: scripted("sent", "test", {}, { card_attempt_adapter_read: answer }), provider: { lookup: found() } });
    const out = await w.run(statusInput());
    assert.equal(out.status, status, answer.error);
    assert.deepEqual(out.body, answer);
    assertUntouched(w, answer.error);
  }
  // A service read outside the proof's scope is never acted on, whatever its deadline evidence says.
  for (const [patch, role] of [[{ organization_id: id(90) }, "cashier"], [{ restaurant_id: id(91) }, "cashier"],
    [{ device_id: OTHER_DEVICE }, "cashier"], [{ organization_id: id(90) }, "manager"], [{ restaurant_id: id(91) }, "org_owner"]]) {
    const w = world({ rpc: scripted("sent", "test", { ...SENT_BEFORE, ...patch }, {
      card_attempt_context: contextOk({ role, attempt: contextAttempt("sent") }) }), provider: { lookup: found() } });
    const out = await w.run(statusInput());
    assert.equal(out.status, 503, JSON.stringify(patch));
    assert.deepEqual(out.body, UNAVAILABLE);
    assertUntouched(w, JSON.stringify(patch));
  }
  // An answer that is not the closed envelope shape fails closed, never a partial envelope.
  for (const patch of [{ server_ts: "yesterday" }, { classification: "made_up" }, { amount_minor: 0 }, { attempt_id: "not-an-id" },
    { recorded: "no" }]) {
    const w = world({ rpc: scripted("sent", "test", { ...SENT_BEFORE, ...patch }), provider: { lookup: found() } });
    const out = await w.run(statusInput({ source: "operator" }));
    assert.equal(out.status, 503, JSON.stringify(patch));
    assert.deepEqual(out.body, UNAVAILABLE);
    assertUntouched(w, JSON.stringify(patch));
  }
  // A manager acting on another device's still-sent attempt stays inside the scope SQL resolved: the stored envelope.
  const manager = world({ rpc: scripted("sent", "test", { ...SENT_BEFORE, device_id: OTHER_DEVICE }, {
    card_attempt_context: contextOk({ role: "manager", attempt: contextAttempt("sent", "test", { own_device: false }) }) }),
  provider: { lookup: found() } });
  assert.deepEqual((await manager.run(statusInput())).body, envelope("sent"));
  assertUntouched(manager, "manager, other device");
});

/**
 * One attempt over its life, as a SCRIPT of the three pinned rules of app.card_attempt_finish this unit rests on (it is
 * not a PostgreSQL run; the database's own behaviour is proven by its pgTAP suites and by the unit's local end-to-end
 * run): a commit reply finishes only a still-sent row; a lookup anomaly moves a sent row to unknown; an exact approved
 * or declined result is final. A lookup finish stamps the lookup and, for an automatic poll source, counts (the adapter
 * sends none since DECISION D-073 point 5); the reservation of D-073 point 5 refuses a final row, a row before its
 * start deadline and an automatic poll at the cap, and otherwise counts an automatic poll.
 */
function attemptLife({ provider, deadlinePassed = () => false, timing = TIMING, mode = "test", profile, env } = {}) {
  const row = { state: "sent", anomaly: null, lastLookupAt: null, autoPolls: 0, discardedCommitReplies: 0 };
  const rpc = {
    card_attempt_lookup_reserve: (body) => {
      const refuse = (extra = {}) => ({ ...envelope(row.state, { mode }), lookup_reserved: false, ...extra });
      if (!["sent", "unknown", "released"].includes(row.state) || !deadlinePassed()) return refuse();
      if (body.p_poll_source === "auto" && row.autoPolls >= 90) return refuse({ lookup_refusal: "poll_limit" });
      if (body.p_poll_source === "auto") row.autoPolls += 1;
      return { ...envelope(row.state, { mode }), lookup_reserved: true };
    },
    card_attempt_context: (body) => contextOk({ attempt: body.p_attempt_id === null ? null : contextAttempt(row.state, mode) }),
    card_attempt_claim: freshClaim(mode),
    card_attempt_adapter_read: () => adapterRead(row.state, mode, { start_deadline_passed: deadlinePassed(),
      auto_poll_count: row.autoPolls, last_lookup_at: row.lastLookupAt }),
    card_attempt_finish: (body) => {
      if (body.p_source === "commit") {
        if (row.state !== "sent") row.discardedCommitReplies += 1; // a commit reply finishes only a still-sent row
        else row.state = { approved: "approved", declined: "declined" }[body.p_outcome] ?? "unknown";
      } else if (body.p_source === "lookup") {
        row.lastLookupAt = "2026-10-27T09:59:00.000000+00:00";
        if (body.p_poll_source === "auto") row.autoPolls += 1;
        if (["approved", "declined"].includes(body.p_outcome)) row.state = body.p_outcome;
        else if (body.p_outcome === "anomaly") { row.anomaly = body.p_provider_fields.anomaly_code; if (row.state === "sent") row.state = "unknown"; }
        else if (row.state === "sent" && deadlinePassed()) row.state = "unknown";
      }
      return envelope(row.state, { mode });
    },
  };
  const w = world({ ...(env ? { env } : {}), ...(profile ? { profile } : {}), timing, rpc, provider });
  return { w, row };
}
const json = (value) => new Response(JSON.stringify(value), { status: 200, headers: { "content-type": "application/json" } });
/** A provider answer that the test itself lets through (abortable, like a real fetch), so no test rests on a timer race. */
function gated(make) {
  let open;
  const gate = new Promise((resolve) => { open = resolve; });
  const answer = (init) => new Promise((resolve, reject) => {
    gate.then(() => { try { resolve(make()); } catch (error) { reject(error); } });
    init.signal?.addEventListener("abort", () => reject(new DOMException("aborted", "AbortError")), { once: true });
  });
  return { answer, open };
}

test("a delayed approval survives the status requests made while its commit is in flight: the commit's own reply concludes the attempt", async () => {
  const commit = gated(() => json({ SynError: false, SynReturn: 0, SynApproval: "A1", SynPhone: false }));
  const { w, row } = attemptLife({ timing: { ...TIMING, startWindowMs: 40, commitBudgetMs: 5_000 },
    provider: { commit: commit.answer, lookup: WOULD_BE_ANOMALY } });
  const started = await w.run(startTest());
  assert.deepEqual(started.body, envelope("sent"), "start answers sent inside its window while the terminal interaction continues");
  const interim = [];
  for (const source of ["auto", "operator", "auto", "operator", "auto"]) interim.push((await w.run(statusInput({ source }))).body);
  assert.deepEqual(interim, Array(5).fill(envelope("sent")), "every interim status answers the stored envelope");
  assert.deepEqual(w.calls.provider.map((call) => call.op), ["commit"], "no lookup was made while the commit was in flight");
  assert.equal(finishOf(w).length, 0, "nothing was written before the commit's reply");
  commit.open();
  await w.settle();
  const finishes = finishOf(w);
  assert.equal(finishes.length, 1);
  assert.equal(finishes[0].body.p_source, "commit");
  assert.equal(finishes[0].body.p_outcome, "approved");
  assert.equal(finishes[0].body.p_poll_source, null);
  assert.deepEqual(row, { state: "approved", anomaly: null, lastLookupAt: null, autoPolls: 0, discardedCommitReplies: 0 });
  const after = await w.run(statusInput());
  assert.deepEqual(after.body, envelope("approved"));
  assert.deepEqual(w.calls.provider.map((call) => call.op), ["commit"], "an approved attempt is final: still no lookup");
  assertCleanProviderRequests(assert, w);
});

test("a delayed decline and a commit that times out are concluded by the commit's own finish; lookups begin only after it", async () => {
  // A decline that arrives late.
  const decline = gated(() => json({ SynError: true, SynReturn: -7, SynApproval: "D1" }));
  const declined = attemptLife({ timing: { ...TIMING, startWindowMs: 40, commitBudgetMs: 5_000 },
    provider: { commit: decline.answer, lookup: WOULD_BE_ANOMALY } });
  assert.equal((await declined.w.run(startTest())).body.state, "sent");
  for (const source of SOURCES) assert.deepEqual((await declined.w.run(statusInput({ source }))).body, envelope("sent"));
  assert.equal(finishOf(declined.w).length, 0);
  decline.open();
  await declined.w.settle();
  assert.equal(finishOf(declined.w).length, 1);
  assert.equal(finishOf(declined.w)[0].body.p_outcome, "declined");
  assert.equal(declined.row.state, "declined");
  assert.deepEqual((await declined.w.run(statusInput())).body, envelope("declined"));
  assert.deepEqual(declined.w.calls.provider.map((call) => call.op), ["commit"]);
  // A commit that never answers inside its budget: the commit's own finish writes unknown, and only then a lookup is made.
  let lostPassed = false;
  const lost = attemptLife({ deadlinePassed: () => lostPassed, timing: { ...TIMING, startWindowMs: 40, commitBudgetMs: 800 },
    provider: { commit: never, lookup: { SynError: false, SynReturn: -102 } } });
  assert.equal((await lost.w.run(startTest())).body.state, "sent");
  for (const source of [...SOURCES, ...SOURCES]) assert.deepEqual((await lost.w.run(statusInput({ source }))).body, envelope("sent"));
  assert.deepEqual(lost.w.calls.provider.map((call) => call.op), ["commit"], "no lookup while the commit could still answer");
  await lost.w.settle();
  assert.equal(finishOf(lost.w).length, 1);
  assert.equal(finishOf(lost.w)[0].body.p_source, "commit");
  assert.equal(finishOf(lost.w)[0].body.p_outcome, "unknown");
  assert.equal(lost.row.state, "unknown");
  // O1: the row is unknown before its start deadline - held, as the terminal may still wait for the PIN.
  for (const source of [...SOURCES, ...SOURCES]) assert.deepEqual((await lost.w.run(statusInput({ source }))).body, envelope("unknown"));
  assert.deepEqual(lost.w.calls.provider.map((call) => call.op), ["commit"], "O1: no lookup before the start deadline");
  assert.equal(finishOf(lost.w).length, 1);
  lostPassed = true;
  const recovered = await lost.w.run(statusInput());
  assert.equal(recovered.body.state, "unknown");
  assert.deepEqual(lost.w.calls.provider.map((call) => call.op), ["commit", "lookup"], "an unknown attempt is recovered by lookups from the deadline on");
  assert.equal(finishOf(lost.w)[1].body.p_source, "lookup");
  assert.equal(lost.row.autoPolls, 1);
  assert.equal(lost.row.discardedCommitReplies, 0);
});

test("a worker that ends before its commit answers: no lookup until the start deadline, the recovery lookup from it on", async () => {
  // No start runs in this world: the scripted row is sent and nothing ever finishes it, as after a worker that ended.
  let passed = false;
  const { w, row } = attemptLife({ deadlinePassed: () => passed, provider: { lookup: found() } });
  for (const source of [...SOURCES, ...SOURCES, ...SOURCES]) {
    assert.deepEqual((await w.run(statusInput({ source }))).body, envelope("sent"), source);
  }
  assert.deepEqual(w.calls.provider, []);
  assert.equal(finishOf(w).length, 0);
  passed = true;
  const out = await w.run(statusInput());
  assert.equal(out.body.state, "approved");
  assert.deepEqual(w.calls.provider.map((call) => call.op), ["lookup"]);
  assert.deepEqual([finishOf(w).length, finishOf(w)[0].body.p_source, finishOf(w)[0].body.p_outcome], [1, "lookup", "approved"]);
  assert.equal(row.state, "approved");
});

test("overlapping status requests of a still-sent attempt make no provider request; past the deadline they behave as before", async () => {
  const before = world({ rpc: scripted("sent", "test", SENT_BEFORE), provider: { lookup: WOULD_BE_ANOMALY } });
  const answers = await Promise.all(Array.from({ length: 12 }, (_, i) => before.run(statusInput({ source: SOURCES[i % 2] }))));
  for (const out of answers) assert.deepEqual(out.body, envelope("sent"));
  assert.deepEqual(before.calls.provider, []);
  assert.equal(finishOf(before).length, 0);
  assert.equal(before.rpcNames().filter((name) => name === "card_attempt_adapter_read").length, 12);
  // Past the deadline the cap and the cadence stay best effort (CONTRACT.md): overlapping requests can each look up once.
  const after = world({ rpc: scripted("sent", "test", SENT_AFTER), provider: { lookup: { SynError: false, SynReturn: -102 } } });
  await Promise.all(Array.from({ length: 3 }, () => after.run(statusInput())));
  assert.deepEqual(after.calls.provider.map((call) => call.op), ["lookup", "lookup", "lookup"]);
  assert.equal(finishOf(after).length, 3);
});

test("the master flag gates new starts only: with it off no start is made, a still-sent attempt answers its envelope and recovery goes on", async () => {
  for (const flag of [undefined, "false", "TRUE", "1"]) {
    const env = { POS_CARD_PAYMENTS_ENABLED: flag };
    const start = world({ env, rpc: { card_attempt_context: contextOk(), card_attempt_claim: freshClaim(), card_attempt_finish: lookupEcho },
      provider: { commit: {} } });
    assert.deepEqual((await start.run(startTest())).body, { ok: false, error: "card_payments_disabled" }, String(flag));
    assert.deepEqual(start.calls.rpc, []);
    assert.deepEqual(start.calls.provider, []);
    const inFlight = world({ env, rpc: scripted("sent", "test", SENT_BEFORE), provider: { lookup: WOULD_BE_ANOMALY } });
    assert.deepEqual((await inFlight.run(statusInput())).body, envelope("sent"), String(flag));
    assertUntouched(inFlight, `flag ${flag}`);
    for (const [state, readExtra] of [["sent", SENT_AFTER], ["unknown", {}], ["released", SENT_AFTER]]) { // released: D-071 G3
      const recovery = world({ env, rpc: scripted(state, "test", readExtra), provider: { lookup: found() } });
      const out = await recovery.run(statusInput());
      assert.equal(out.status, 200, `${flag} ${state}`);
      assert.deepEqual(recovery.calls.provider.map((call) => call.op), ["lookup"], `${flag} ${state}`);
      assert.equal(finishOf(recovery)[0].body.p_outcome, "approved", `${flag} ${state}`);
    }
  }
});

test("release and free_order are unchanged: a release of a still-sent attempt before its deadline still goes to the provider", async () => {
  for (const flag of ["true", undefined]) {
    const w = world({ env: { POS_CARD_PAYMENTS_ENABLED: flag }, rpc: { card_attempt_context: contextOk({ attempt: contextAttempt("sent") }),
      card_attempt_adapter_read: adapterRead("sent", "test", SENT_BEFORE), card_attempt_mark_release_requested: envelope("sent"),
      card_attempt_finish: envelope("released") }, provider: { release: { SynError: false, SynReturn: 0 } } });
    const out = await w.run(releaseInput());
    assert.equal(out.body.state, "released", String(flag));
    assert.deepEqual(w.calls.provider.map((call) => call.op), ["release"]);
    assert.deepEqual(w.rpcNames(), ["card_attempt_context", "card_attempt_adapter_read", "card_attempt_mark_release_requested", "card_attempt_finish"]);
    assert.equal(finishOf(w)[0].body.p_source, "release");
    // A release needs no deadline evidence either.
    const read = adapterRead("sent", "test");
    delete read.start_deadline_passed;
    const bare = world({ rpc: { card_attempt_context: contextOk({ attempt: contextAttempt("sent") }), card_attempt_adapter_read: read,
      card_attempt_mark_release_requested: envelope("sent"), card_attempt_finish: envelope("released") },
    provider: { release: { SynError: false, SynReturn: 0 } } });
    assert.equal((await bare.run(releaseInput())).body.state, "released");
    assert.deepEqual(bare.calls.provider.map((call) => call.op), ["release"]);
  }
  const free = world({ rpc: { card_attempt_context: contextOk({ role: "manager" }),
    card_attempt_free_order: envelope("unknown", { mode: "live", classification: "freed" }) } });
  assert.equal((await free.run(freeInput())).body.classification, "freed");
  assert.deepEqual(free.rpcNames(), ["card_attempt_context", "card_attempt_free_order"]);
});

test("the essential-field validation of a recovery lookup is unchanged; inside the window the same reply is never asked for", async () => {
  // (The same cases with the wired candidate's vendor names stand in test/zcredit_profile.test.mjs, the one test file
  // that may import the candidate.) A charge-bearing status beside a refused currency:
  for (const source of SOURCES) {
    const inside = world({ rpc: scripted("sent", "test", SENT_BEFORE), provider: { lookup: WOULD_BE_ANOMALY } });
    assert.deepEqual((await inside.run(statusInput({ source }))).body, envelope("sent"), source);
    assertUntouched(inside, source);
  }
  const outside = world({ rpc: scripted("sent", "test", SENT_AFTER), provider: { lookup: WOULD_BE_ANOMALY } });
  await outside.run(statusInput());
  const refused = finishOf(outside)[0].body;
  assert.deepEqual([refused.p_outcome, refused.p_provider_fields.anomaly_code], ["anomaly", "out_of_contract"]);
  assert.deepEqual(refused.p_provider_fields.dropped_fields, [{ field: "provider_currency", rule: "format" }]);
  assert.ok(!("provider_currency" in refused.p_provider_fields), "a refused value is never forwarded");
  // Every essential field still fails a found lookup closed (the G1 vectors of status.test.mjs, on a sent attempt past its deadline).
  for (const [field, value] of [["SynError", "false"], ["SynReturn", "0"], ["SynApproval", "A1\u200b"], ["SynPhone", "no"],
    ["SynAmount", "1e3"], ["SynCurrency", "ILSX"], ["SynTip", "0.0"]]) {
    const w = world({ rpc: scripted("sent", "test", SENT_AFTER), provider: { lookup: found({ [field]: value }) } });
    await w.run(statusInput());
    const body = finishOf(w)[0].body;
    assert.deepEqual([body.p_outcome, body.p_provider_fields.anomaly_code], ["anomaly", "out_of_contract"], field);
  }
  // An exact approved status is approved only with its essentials.
  const approved = world({ rpc: scripted("sent", "test", SENT_AFTER), provider: { lookup: found() } });
  await approved.run(statusInput());
  assert.deepEqual(finishOf(approved)[0].body.p_provider_fields, { error_flag: false, provider_return_code: 0, provider_status_code: "S1",
    provider_amount: "12.34", provider_currency: "ILS", provider_return_class: "approved" });
});

test("source: the guard stands after the scope and resolution checks and before every lookup step; no flag reaches status, release or free_order", async () => {
  const text = (await readFile(new URL("../handler.mjs", import.meta.url), "utf8")).replace(/\r\n/g, "\n");
  const body = (name, next) => text.slice(text.indexOf(`  async function ${name}(`), text.indexOf(`  async function ${next}(`));
  const status = body("status", "release");
  const order = ["sameScope(scope, proof.proven, input)", "read.resolution !== undefined", "LOOKUP_STATES.includes(read.state)",
    'typeof read.start_deadline_passed !== "boolean"', "read.start_deadline_passed === false", "AUTO_POLL_CAP",
    "withinInterval(read.last_lookup_at", "servable(config, scope, provider.profile)", "provider.transport.lookup("];
  const at = order.map((needle) => status.indexOf(needle));
  assert.ok(at.every((index) => index >= 0), `every step is present: ${JSON.stringify(at)}`);
  assert.deepEqual(at, [...at].sort((a, b) => a - b), "the steps stand in this order");
  assert.equal(status.split("provider.transport.lookup(").length - 1, 1, "status holds exactly one provider lookup");
  assert.equal(status.split("start_deadline_passed").length - 1, 2, "the evidence is read in the guard only");
  // The deadline evidence concerns status alone, and the master flag concerns start alone.
  const release = body("release", "freeOrder");
  const freeOrder = text.slice(text.indexOf("  async function freeOrder("), text.indexOf("  const ACTIONS ="));
  for (const [name, source] of [["release", release], ["free_order", freeOrder]]) {
    assert.ok(!source.includes("start_deadline_passed"), `${name} reads no deadline evidence`);
    assert.ok(!source.includes("masterFlagOn"), `${name} reads no flag`);
  }
  assert.ok(!status.includes("masterFlagOn"), "status reads no flag");
  assert.equal(text.split("masterFlagOn(env)").length - 1, 1, "the master flag is read once, in start");
  assert.ok(body("start", "status").includes("if (!masterFlagOn(env)) return refusal(\"card_payments_disabled\");"));
});
