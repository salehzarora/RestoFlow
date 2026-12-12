import type { OrderSnapshot } from './contract';

export function hasRequest(snapshot: OrderSnapshot): boolean {
  return snapshot.result !== null || snapshot.recovered
    || ['submitting', 'reconciling', 'unknown', 'not_found', 'unavailable'].includes(snapshot.phase);
}

/** A refusal or expiry releases the checkout. An acceptance requires "add another order". */
export function holdsOrder(snapshot: OrderSnapshot): boolean {
  const status = snapshot.result?.status;
  const phase = snapshot.result?.pickup?.phase ?? snapshot.result?.delivery?.phase;
  if (phase === 'picked_up' || phase === 'cancelled' || phase === 'failed' || phase === 'delivered') return false;
  if (status === 'rejected' || status === 'expired') return false;
  return hasRequest(snapshot);
}
