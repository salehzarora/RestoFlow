// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001E-TIMING-AND-POLL-GUARDS-001 review fix R1 (DECISION D-073 point 5): the atomic
// lookup reservation of `status`. Before any provider request the adapter calls the scope-bound
// card_attempt_lookup_reserve, which decides the hold, the automatic cap and the cadence again under the attempt row
// lock; a refused reservation never reaches the provider, the finish after a granted one never counts the poll again,
// and two concurrent requests can never pass the cap or the cadence together. The database's own behaviour is proven by
// supabase/tests/bizbot_zcredit_001e_lookup_reservation_test.sql and by scenario C42 of the 001D concurrency runner;
// here the reservation is scripted (synthetic answers only).
import "./no_network.mjs";
import test from "node:test";
import assert from "node:assert/strict";
import { adapterRead, ATTEMPT, blocked, contextAttempt, contextOk, DEVICE, envelope, id, LIVE_ENV, numberToken, ORG,
  reservation, ROW, settleAll, statusInput, stray, world } from "./fixtures.mjs";

test.after(async () => { await settleAll(); assert.deepEqual(blocked, []); assert.deepEqual(stray, []); });

const found = (fields = {}) => ({ SynError: false, SynReturn: 0, SynStatus: "S1", SynAmount: numberToken("12.34"), SynCurrency: 1,
  ...fields });
const lookupEcho = (body) => envelope({ approved: "approved", declined: "declined" }[body.p_outcome] ?? "unknown", { mode: body.p_mode });
const scripted = (mode = "test", readExtra = {}, extra = {}) => ({
  card_attempt_context: contextOk({ attempt: contextAttempt("unknown", mode) }),
  card_attempt_adapter_read: adapterRead("unknown", mode, readExtra),
  card_attempt_finish: lookupEcho,
  ...extra,
});
const envOf = (mode) => (mode === "live" ? { env: LIVE_ENV } : {});
const finishOf = (w) => w.calls.rpc.filter((call) => call.name === "card_attempt_finish");
const reserveOf = (w) => w.calls.rpc.filter((call) => call.name === "card_attempt_lookup_reserve");
const READ_ONLY = ["card_attempt_context", "card_attempt_adapter_read"];
const RESERVED_ONLY = [...READ_ONLY, "card_attempt_lookup_reserve"];

test("the reservation precedes every provider lookup and carries the scope and the poll source; the finish counts nothing again", async () => {
  for (const mode of ["test", "live"]) {
    for (const source of ["auto", "operator"]) {
      const label = `${mode} ${source}`;
      const order = [];
      const w = world({ ...envOf(mode), rpc: scripted(mode, {}, {
        card_attempt_lookup_reserve: () => { order.push("reserve"); return reservation("unknown", true, { mode }); },
      }), provider: { lookup: () => { order.push("lookup"); return found(); } } });
      const out = await w.run(statusInput({ source }));
      assert.equal(out.status, 200, label);
      assert.equal(out.body.state, "approved", label);
      assert.deepEqual(order, ["reserve", "lookup"], `${label}: the provider is contacted only after the reservation`);
      assert.deepEqual(w.rpcNames(), [...RESERVED_ONLY, "card_attempt_finish"], label);
      assert.deepEqual(reserveOf(w)[0].body, { p_attempt_row_id: ROW, p_organization_id: ORG, p_device_id: DEVICE,
        p_local_operation_id: ATTEMPT, p_mode: mode, p_amount_minor: 1234, p_currency_code: "ILS", p_poll_source: source },
      label);
      assert.ok(!("p_caller_auth_user_id" in reserveOf(w)[0].body), `${label}: scope-bound, no binding`);
      assert.deepEqual([finishOf(w)[0].body.p_source, finishOf(w)[0].body.p_poll_source], ["lookup", null], label);
    }
  }
  // A manager acting on another device's attempt: the reservation addresses that attempt's device, like the finish.
  const manager = world({ rpc: scripted("test", { device_id: id(5) }, {
    card_attempt_context: contextOk({ role: "manager", attempt: contextAttempt("unknown", "test", { own_device: false }) }) }),
  provider: { lookup: found() } });
  await manager.run(statusInput());
  assert.equal(reserveOf(manager)[0].body.p_device_id, id(5));
  assert.equal(finishOf(manager)[0].body.p_device_id, id(5));
});

test("a reservation refused at the cap answers poll_limit with the reserved row's position - no provider call, no finish", async () => {
  for (const mode of ["test", "live"]) {
    for (const state of ["sent", "unknown", "released"]) {
      const w = world({ ...envOf(mode), rpc: scripted(mode, {}, {
        card_attempt_lookup_reserve: reservation(state, false, { mode, lookup_refusal: "poll_limit" }) }),
      provider: { lookup: found() } });
      const out = await w.run(statusInput());
      assert.equal(out.status, 200);
      assert.deepEqual(out.body, { ok: false, error: "poll_limit", attempt_id: ATTEMPT, attempt_state: state }, `${mode} ${state}`);
      assert.deepEqual(w.calls.provider, [], `${mode} ${state}`);
      assert.deepEqual(w.rpcNames(), RESERVED_ONLY, `${mode} ${state}`);
    }
  }
});

test("a reservation refused without a token (cadence, hold or a final row, decided under the lock) answers its envelope", async () => {
  for (const [state, extra] of [["unknown", {}], ["sent", {}], ["released", {}], ["approved", {}], ["declined", {}],
    ["unknown", { classification: "provider_anomaly", anomaly_code: "out_of_contract" }]]) {
    for (const source of ["auto", "operator"]) {
      const label = `${state} ${source} ${JSON.stringify(extra)}`;
      const w = world({ rpc: scripted("test", {}, { card_attempt_lookup_reserve: reservation(state, false, extra) }),
        provider: { lookup: found() } });
      const out = await w.run(statusInput({ source }));
      assert.equal(out.status, 200, label);
      assert.deepEqual(out.body, envelope(state, extra), label);
      assert.deepEqual(w.calls.provider, [], label);
      assert.deepEqual(w.rpcNames(), RESERVED_ONLY, label);
    }
  }
});

test("the reservation answer is fail-closed: anything but the attempt's own envelope with a boolean lookup_reserved is unavailable", async () => {
  const cases = [
    ["a refusal (scope mismatch)", { ok: false, error: "conflict", detail: "attempt_scope_mismatch", server_ts: "2026-10-27T10:00:00.123456+00:00" }],
    ["attempt_not_found", { ok: false, error: "attempt_not_found", server_ts: "2026-10-27T10:00:00.123456+00:00" }],
    ["invalid_request", { ok: false, error: "invalid_request", server_ts: "2026-10-27T10:00:00.123456+00:00" }],
    ["no lookup_reserved", envelope("unknown")],
    ["a string lookup_reserved", { ...envelope("unknown"), lookup_reserved: "true" }],
    ["a null lookup_reserved", { ...envelope("unknown"), lookup_reserved: null }],
    ["another attempt's envelope", reservation("unknown", true, { attempt_id: id(99) })],
    ["a refusal token beside a granted reservation", reservation("unknown", true, { lookup_refusal: "poll_limit" })],
    ["an unknown refusal token", reservation("unknown", false, { lookup_refusal: "interval" })],
    ["a malformed envelope", { ...reservation("unknown", true), state: "pending" }],
    ["an HTTP 500", () => new Response("{}", { status: 500 })],
    ["a non-JSON answer", () => new Response("not json", { status: 200 })],
    ["a transport failure", () => { throw new TypeError("synthetic transport failure"); }],
  ];
  for (const [label, answer] of cases) {
    for (const source of ["auto", "operator"]) {
      const w = world({ rpc: scripted("test", {}, { card_attempt_lookup_reserve: answer }), provider: { lookup: found() } });
      const out = await w.run(statusInput({ source }));
      assert.equal(out.status, 503, `${label} ${source}`);
      assert.deepEqual(out.body, { ok: false, error: "unavailable" }, `${label} ${source}`);
      assert.deepEqual(w.calls.provider, [], `${label} ${source}: no provider request`);
      assert.equal(finishOf(w).length, 0, `${label} ${source}: no finish`);
    }
  }
});

test("no reservation is taken when the adapter read already answers: hold, cap, cadence, no profile, unreadable keys", async () => {
  const cases = [
    ["the start-deadline hold", scripted("test", { start_deadline_passed: false }), {}, 200],
    ["the cap on the read", scripted("test", { auto_poll_count: 90 }), {}, 200],
    ["the cadence on the read", scripted("test", { last_lookup_at: "2026-10-27T10:00:08.500000+00:00",
      server_ts: "2026-10-27T10:00:10.000000+00:00" }), {}, 200],
    ["an unreadable count", scripted("test", { auto_poll_count: "many" }), {}, 503],
    ["no deadline evidence", scripted("test", { start_deadline_passed: null }), {}, 503],
    ["unreadable stored keys", scripted("test", { provider_query_key: "NOT-A-KEY" }), {}, 503],
    ["no wire profile", scripted(), { profile: null }, 503],
  ];
  for (const [label, rpc, options, status] of cases) {
    const w = world({ ...options, rpc: { ...rpc, card_attempt_lookup_reserve: () => assert.fail(`${label}: reserved`) },
      provider: { lookup: found() } });
    const out = await w.run(statusInput());
    assert.equal(out.status, status, label);
    assert.deepEqual(w.calls.provider, [], label);
    assert.deepEqual(w.rpcNames(), READ_ONLY, label);
  }
});

/**
 * The attempt row as a SCRIPT of the reservation's rule under its row lock (it is not a PostgreSQL run): calls are
 * serialized; at the cap an automatic poll is refused with poll_limit; inside 3 s of the last recorded lookup or
 * reservation (the database clock is fixed here) any source is refused; otherwise the reservation is stamped and an
 * automatic poll counted. Every adapter read returns the same snapshot, taken before either request reserves.
 */
function contendedRow({ autoPolls, readers = 2, mode = "test" }) {
  const row = { autoPolls, reservedAt: null, granted: 0, refused: [] };
  const events = [];
  let arrived = 0;
  let release;
  const allRead = new Promise((resolve) => { release = resolve; });
  let lock = Promise.resolve();
  const rpc = {
    card_attempt_context: contextOk({ attempt: contextAttempt("unknown", mode) }),
    card_attempt_adapter_read: async () => {
      arrived += 1;
      if (arrived === readers) release();
      await allRead; // both requests hold the same stale snapshot before either reaches the reservation
      return adapterRead("unknown", mode, { auto_poll_count: autoPolls });
    },
    card_attempt_lookup_reserve: (body) => {
      const decided = lock.then(() => {
        const refuse = (extra = {}) => { row.refused.push(extra.lookup_refusal ?? "interval"); return reservation("unknown", false, { mode, ...extra }); };
        if (body.p_poll_source === "auto" && row.autoPolls >= 90) return refuse({ lookup_refusal: "poll_limit" });
        if (row.reservedAt !== null) return refuse(); // the same database instant: inside the 3 s cadence
        row.reservedAt = "2026-10-27T10:00:10.000000+00:00";
        if (body.p_poll_source === "auto") row.autoPolls += 1;
        row.granted += 1;
        events.push("reserved");
        return reservation("unknown", true, { mode });
      });
      lock = decided.catch(() => {});
      return decided;
    },
    card_attempt_finish: (body) => { events.push(`finish:${body.p_poll_source}`); return lookupEcho(body); },
  };
  const provider = { lookup: () => { events.push("lookup"); return found(); } };
  return { row, events, rpc, provider };
}

test("two concurrent automatic polls at count 89 on one stale read: exactly one provider lookup, the other poll_limit, count 90", async () => {
  for (const mode of ["test", "live"]) {
    const c = contendedRow({ autoPolls: 89, mode });
    const w = world({ ...envOf(mode), rpc: c.rpc, provider: c.provider });
    const answers = await Promise.all([w.run(statusInput()), w.run(statusInput())]);
    assert.equal(w.calls.provider.length, 1, `${mode}: one provider lookup, never two`);
    assert.equal(c.row.autoPolls, 90, `${mode}: the cap is never exceeded`);
    assert.deepEqual([c.row.granted, c.row.refused], [1, ["poll_limit"]], mode);
    assert.deepEqual(answers.map((out) => out.body.ok === false ? out.body.error : out.body.state).sort(), ["approved", "poll_limit"], mode);
    assert.deepEqual(answers.find((out) => out.body.ok === false).body,
      { ok: false, error: "poll_limit", attempt_id: ATTEMPT, attempt_state: "unknown" }, mode);
    assert.deepEqual(c.events, ["reserved", "lookup", "finish:null"], `${mode}: reservation, then the one lookup, then its uncounted finish`);
    assert.deepEqual(reserveOf(w).map((call) => call.body.p_poll_source), ["auto", "auto"], mode);
  }
  // Four concurrent polls at 87: three slots exist, three lookups, the fourth refused at the cap.
  const four = contendedRow({ autoPolls: 87, readers: 4 });
  four.rpc.card_attempt_lookup_reserve = ((reserve) => (body) => {
    // The cadence is not what this case tests: each granted reservation here is a later database instant.
    const answer = reserve(body);
    return answer.then((value) => { four.row.reservedAt = null; return value; });
  })(four.rpc.card_attempt_lookup_reserve);
  const w4 = world({ rpc: four.rpc, provider: four.provider });
  const answers = await Promise.all([1, 2, 3, 4].map(() => w4.run(statusInput())));
  assert.equal(w4.calls.provider.length, 3);
  assert.equal(four.row.autoPolls, 90);
  assert.deepEqual(answers.filter((out) => out.body.error === "poll_limit").length, 1);
});

test("two concurrent operator checks on one stale read: one provider lookup, the other answers the envelope (cadence), no count", async () => {
  const c = contendedRow({ autoPolls: 400 });
  const w = world({ rpc: c.rpc, provider: c.provider });
  const answers = await Promise.all([w.run(statusInput({ source: "operator" })), w.run(statusInput({ source: "operator" }))]);
  assert.equal(w.calls.provider.length, 1, "one provider lookup inside the cadence, never two");
  assert.equal(c.row.autoPolls, 400, "an operator check is never counted, and never capped");
  assert.deepEqual([c.row.granted, c.row.refused], [1, ["interval"]]);
  assert.deepEqual(answers.map((out) => out.body.state).sort(), ["approved", "unknown"]);
  assert.ok(answers.every((out) => out.status === 200 && out.body.ok === true));
  // An automatic poll and an operator check together: one lookup either way.
  const mixed = contendedRow({ autoPolls: 10 });
  const wm = world({ rpc: mixed.rpc, provider: mixed.provider });
  await Promise.all([wm.run(statusInput()), wm.run(statusInput({ source: "operator" }))]);
  assert.equal(wm.calls.provider.length, 1);
  assert.ok([10, 11].includes(mixed.row.autoPolls));
});
