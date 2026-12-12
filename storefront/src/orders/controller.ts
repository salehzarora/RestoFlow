import { DELIVERY_PHASES, PICKUP_PHASES } from './contract';
import type { OrderController, OrderIdentity, OrderOutcome, OrderSnapshot, OrderTransport, RecoveryRecord, RecoveryStorage, ReviewedQuote, WebOrder, WebOrderErrorCode } from './contract';
import { createOrderIdentity, OrderIdentityError } from './identity';
import { browserRecoveryStorage, clearRecovery, readRecovery, saveRecovery } from './recovery';
import { reviewedQuote } from './priceConsent';
import { createOrderTransport } from './transport';
import { isCanonicalSlug, normalizeWebOrder, invalid } from './validation';

export interface OrderControllerOptions {
  readonly slug: string;
  readonly origin: string;
  readonly storage?: RecoveryStorage | null;
  readonly fetchImpl?: typeof fetch;
  readonly cryptoImpl?: Crypto;
  readonly now?: () => number;
  readonly timeoutMs?: number;
  readonly settleCart?: (requestId: string, retire: boolean) => void;
  /** Offline unit tests can inject this boundary. Production uses the strict transport. */
  readonly transport?: OrderTransport;
}

/**
 * One private controller per tenant/tab flow. Its frozen submission lives only here.
 * After reload the saved identity authorizes status reads, never a reconstructed write.
 */
export function createOrderController(options: OrderControllerOptions): OrderController {
  const { slug, now = Date.now } = options;
  if (!isCanonicalSlug(slug)) invalid();
  // Always validate the configured origin, including when tests inject a transport.
  const strictTransport = createOrderTransport(options);
  const transport = options.transport ?? strictTransport;
  const storage = () => options.storage === undefined ? browserRecoveryStorage() : options.storage;
  let record: RecoveryRecord | null = null;
  let original: WebOrder | null = null;
  let originalQuote: ReviewedQuote | undefined;
  let displayed: ReviewedQuote | undefined;
  let change: { order: WebOrder; displayed: ReviewedQuote; previous: ReviewedQuote; current: ReviewedQuote } | null = null;
  const same = (a: unknown, b: unknown) => JSON.stringify(a) === JSON.stringify(b);
  let inFlight: Promise<OrderSnapshot> | null = null;
  let snapshot: OrderSnapshot = Object.freeze({ phase: 'idle', result: null, error: null, canRetry: false, recovered: false });
  const listeners = new Set<() => void>();
  const update = (changes: Partial<OrderSnapshot>): OrderSnapshot => {
    snapshot = Object.freeze({ ...snapshot, ...changes });
    for (const listener of listeners) { try { listener(); } catch { /* A view observer cannot interrupt a request. */ } }
    return snapshot;
  };
  const fail = (error: WebOrderErrorCode): OrderSnapshot => update({ phase: 'failure', error, canRetry: false });
  const release = (): OrderSnapshot => {
    record = null; original = null; originalQuote = undefined; displayed = undefined; change = null;
    return update({ phase: 'idle', result: null, lastConfirmedAt: undefined, priceQuote: undefined, error: null, canRetry: false, recovered: false });
  };
  const identity = (): OrderIdentity => {
    if (!record) return invalid();
    return { slug: record.slug, request_id: record.request_id, status_token: record.status_token };
  };
  const selectStored = (saved: RecoveryRecord): boolean => {
    if (record?.request_id === saved.request_id && record.status_token === saved.status_token) return false;
    record = saved; original = null; originalQuote = undefined; displayed = undefined; change = null;
    update({ phase: 'unknown', recovered: true, result: null, lastConfirmedAt: undefined, priceQuote: undefined, error: null, canRetry: false });
    return true;
  };
  const clearCurrent = (): boolean => {
    // A document restored by Back may still hold the previous receipt. Never
    // erase a different order that another document in this tab has started.
    const saved = readRecovery(storage(), slug, now());
    if (saved.kind === 'record' && selectStored(saved.record)) return false;
    if (saved.kind === 'blocked' || !clearRecovery(storage(), slug)) { fail('storage_unavailable'); return false; }
    return true;
  };
  const liveRecord = (): boolean => {
    if (!record) return false;
    if (record.expires_at > now() && record.created_at <= now()) return true;
    if (!clearCurrent()) return false;
    options.settleCart?.(record.request_id, false);
    record = null; original = null; originalQuote = undefined; displayed = undefined; change = null;
    update({ phase: 'failure', error: 'recovery_expired', result: null, lastConfirmedAt: undefined, priceQuote: undefined, canRetry: false, recovered: false });
    return false;
  };
  const load = (): boolean => {
    const recovered = readRecovery(storage(), slug, now());
    if (recovered.kind === 'record') {
      selectStored(recovered.record);
      return true;
    }
    // Another document can explicitly release a terminal receipt while this one is frozen.
    if (recovered.kind === 'missing' && snapshot.result && snapshot.result.status !== 'pending') {
      release();
      return false;
    }
    if (record) return liveRecord();
    if (recovered.kind === 'blocked') fail('storage_unavailable');
    else if (recovered.kind === 'invalid') fail('recovery_invalid');
    else if (recovered.kind === 'expired') fail('recovery_expired');
    return false;
  };
  const receive = (outcome: OrderOutcome, checking: boolean): OrderSnapshot => {
    if (outcome.kind === 'price_changed') {
      if (checking) return update({ phase: 'unknown', error: 'status_unavailable', canRetry: false });
      if (record) options.settleCart?.(record.request_id, false);
      if (!clearCurrent()) return snapshot;
      if (!original || !originalQuote || !displayed) return fail('invalid_request');
      change = { order: original, displayed, previous: originalQuote, current: outcome.quote };
      record = null; original = null; originalQuote = undefined; displayed = undefined;
      return update({ phase: 'price_changed', priceQuote: outcome.quote, error: null, result: null, recovered: false, canRetry: false });
    }
    if (outcome.kind === 'known') {
      if (original && !!original.delivery !== (outcome.result.totals.delivery_fee_minor !== undefined)) {
        return update({ phase: 'unknown', error: 'status_unavailable', canRetry: false });
      }
      // Once the server confirms a saved request there is no write left to recover.
      original = null;
      if (snapshot.result && snapshot.result.status !== 'pending' && outcome.result.status !== snapshot.result.status) {
        return update({ phase: 'unavailable', error: 'status_unavailable', canRetry: false });
      }
      // A confirmed immutable estimate cannot disappear or change on a later
      // read. Keep accepted truth instead of replacing it with inconsistent data.
      const lastPickup = snapshot.result?.pickup?.phase;
      const pickup = outcome.result.pickup?.phase;
      if (lastPickup && (!pickup || PICKUP_PHASES.indexOf(pickup) < PICKUP_PHASES.indexOf(lastPickup))) {
        return update({ phase: 'unavailable', error: 'status_unavailable', canRetry: false });
      }
      const previous = snapshot.result?.delivery;
      const next = outcome.result.delivery;
      if ((snapshot.result && snapshot.result.totals.delivery_fee_minor !== outcome.result.totals.delivery_fee_minor)
        || (previous && next && (previous.transit_minutes !== next.transit_minutes
          || DELIVERY_PHASES.indexOf(next.phase) < DELIVERY_PHASES.indexOf(previous.phase)
          || previous.phase === 'delivered' && next.phase !== 'delivered'))) {
        return update({ phase: 'unavailable', error: 'status_unavailable', canRetry: false });
      }
      if (snapshot.result?.acceptance_eta && JSON.stringify(snapshot.result.acceptance_eta) !== JSON.stringify(outcome.result.acceptance_eta)) {
        return update({ phase: 'unavailable', error: 'status_unavailable', canRetry: false });
      }
      // Server expires_at is the pending request deadline, not the capability's
      // retention deadline. Terminal results remain recoverable for this tab's 24h TTL.
      if (record) options.settleCart?.(record.request_id, true);
      return update({ phase: 'status', result: outcome.result, lastConfirmedAt: now(), error: null, canRetry: false });
    }
    if (checking && outcome.kind === 'failure' && outcome.error === 'not_found') {
      if (!liveRecord()) return snapshot;
      if (snapshot.result) return update({ phase: 'unavailable', error: 'status_unavailable', canRetry: false });
      return update({ phase: 'not_found', error: 'not_found', canRetry: original !== null });
    }
    if (outcome.kind === 'unknown') return update({ phase: 'unknown', error: outcome.error, canRetry: false });
    if (outcome.kind === 'unavailable') return update({ phase: snapshot.result ? 'unavailable' : 'unknown', error: outcome.error, canRetry: false });
    if (checking) return update({ phase: snapshot.result ? 'unavailable' : 'unknown', error: outcome.error, canRetry: false });
    if (!checking && outcome.kind === 'failure') {
      // A definitive admission/business failure permits a later, explicit new attempt.
      if (record) options.settleCart?.(record.request_id, false);
      if (!clearCurrent()) return snapshot;
      record = null; original = null;
    }
    return fail(outcome.error);
  };
  const check = async (): Promise<OrderSnapshot> => {
    if (!load()) return snapshot;
    update({ phase: 'reconciling', error: null, canRetry: false });
    let outcome: OrderOutcome;
    try { outcome = await transport.status(identity()); }
    catch { outcome = { kind: 'unavailable', error: 'status_unavailable' }; }
    const saved = readRecovery(storage(), slug, now());
    if (saved.kind === 'record' && selectStored(saved.record)) return check();
    if (saved.kind === 'missing' && outcome.kind === 'known' && outcome.result.status !== 'pending') return release();
    return receive(outcome, true);
  };
  const write = async (): Promise<OrderSnapshot> => {
    if (!liveRecord() || !original) return snapshot;
    const persisted = readRecovery(storage(), slug, now());
    if (persisted.kind !== 'record') return fail(persisted.kind === 'blocked' ? 'storage_unavailable' : 'recovery_invalid');
    if (persisted.record.request_id !== record?.request_id || persisted.record.status_token !== record?.status_token) return fail('recovery_invalid');
    update({ phase: 'submitting', error: null, canRetry: false });
    let outcome: OrderOutcome;
    try { outcome = await transport.submit(identity(), original, originalQuote); }
    catch { outcome = { kind: 'unknown', error: 'submission_outcome_unknown' }; }
    receive(outcome, false);
    // Reads are safe to repeat. An uncertain write is never automatically repeated.
    // Submit replay deliberately retains the old representation. One bounded
    // status read may enrich accepted truth without another submission.
    return outcome.kind === 'unknown' || (outcome.kind === 'known' && outcome.result.status === 'accepted' && outcome.result.replayed) ? check() : snapshot;
  };
  const run = (operation: () => Promise<OrderSnapshot>): Promise<OrderSnapshot> => {
    if (inFlight) return inFlight;
    // Defer operation until the promise is assigned so synchronous observers cannot re-enter.
    inFlight = Promise.resolve().then(operation).catch(() => fail('invalid_request')).finally(() => { inFlight = null; });
    return inFlight;
  };
  return Object.freeze({
    getSnapshot: () => snapshot,
    priceChangeFor: (order: WebOrder, shown: ReviewedQuote) => snapshot.phase === 'price_changed' && change
      && same(change.order, order) && same(change.displayed, shown) ? { previous: change.previous, current: change.current } : null,
    subscribe(listener: () => void) { listeners.add(listener); return () => { listeners.delete(listener); }; },
    recover: () => inFlight ? inFlight.then(() => run(check)) : run(check),
    refresh: () => run(check),
    submit: (order: WebOrder, reviewed?: ReviewedQuote, markCart?: (requestId: string) => boolean) => run(async () => {
      // A saved or active identity takes precedence over any newly supplied cart.
      if (record) return check();
      const stored = readRecovery(storage(), slug, now());
      if (stored.kind === 'record') {
        selectStored(stored.record);
        return check();
      }
      if (stored.kind !== 'missing') return fail(stored.kind === 'blocked' ? 'storage_unavailable' : stored.kind === 'expired' ? 'recovery_expired' : 'recovery_invalid');
      const frozen = normalizeWebOrder(order);
      if (frozen.delivery && reviewed === undefined) invalid();
      const guard = reviewed === undefined ? undefined : reviewedQuote(reviewed, frozen);
      let created: RecoveryRecord;
      try { created = createOrderIdentity(slug, now(), options.cryptoImpl); }
      catch (error) { return fail(error instanceof OrderIdentityError ? 'crypto_unavailable' : 'invalid_request'); }
      if (!saveRecovery(storage(), created, now())) return fail('storage_unavailable');
      if (markCart && !markCart(created.request_id)) {
        clearRecovery(storage(), slug);
        return fail('storage_unavailable');
      }
      displayed = change && same(change.order, frozen) && same(change.current, guard) ? change.displayed : guard;
      change = null;
      record = created; original = frozen; originalQuote = guard;
      update({ recovered: false, result: null, priceQuote: undefined });
      return write();
    }),
    retry: () => run(async () => {
      if (!snapshot.canRetry || !original || !liveRecord()) return snapshot;
      // Reconcile again immediately before the owner's explicit retry, using the same capability.
      await check();
      return snapshot.phase === 'not_found' && snapshot.canRetry ? write() : snapshot;
    }),
    startNewOrder: () => {
      if (inFlight || !snapshot.result || snapshot.result.status === 'pending') return snapshot;
      if (!clearCurrent()) {
        if (snapshot.phase === 'unknown' && snapshot.recovered) void run(check);
        return snapshot;
      }
      return release();
    },
  });
}
