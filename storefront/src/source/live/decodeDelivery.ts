import { EnvelopeError, type StorefrontMenuFailure } from './decode';
import { decodeStorefrontMenuV12, type StorefrontMenuV12Ok } from './decodeWelcomeVideo';

interface WireDeliveryZone {
  readonly id: string;
  readonly name: string;
  readonly fee_minor: number;
  readonly minimum_minor: number;
  readonly free_from_minor: number | null;
  readonly transit_minutes: number;
}
export type StorefrontMenuV13Ok = StorefrontMenuV12Ok & { readonly delivery_zones: readonly WireDeliveryZone[] };
export type StorefrontMenuV13Envelope = StorefrontMenuV13Ok | StorefrontMenuFailure;

const reject = (): never => { throw new EnvelopeError('invalid delivery service'); };
function record(raw: unknown) {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return reject();
  return raw as Record<string, unknown>;
}
function money(value: unknown) {
  if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0 || value > 10_000_000) return reject();
  return value;
}
function zone(raw: unknown): WireDeliveryZone {
  const r = record(raw);
  const { id, name, transit_minutes } = r;
  if (Object.keys(r).length !== 6 || typeof id !== 'string' || !/^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/.test(id)
    || typeof name !== 'string' || !name.trim() || name.trim() !== name || [...name].length > 60 || /[\x00-\x1f\x7f-\x9f\p{Cs}]/u.test(name)
    || typeof transit_minutes !== 'number' || !Number.isInteger(transit_minutes) || transit_minutes < 1 || transit_minutes > 240) return reject();
  const minimum_minor = money(r.minimum_minor);
  const free_from_minor = r.free_from_minor === null ? null : money(r.free_from_minor);
  if (free_from_minor !== null && free_from_minor < minimum_minor) return reject();
  return { id, name, transit_minutes, fee_minor: money(r.fee_minor), minimum_minor, free_from_minor };
}

export function decodeStorefrontMenuV13(raw: unknown): StorefrontMenuV13Envelope {
  const { delivery_zones: zones, ...base } = record(raw);
  if (base.ok === false) return decodeStorefrontMenuV12(raw) as StorefrontMenuFailure;
  const service = record(base.service);
  const enabled = service.delivery_enabled;
  if (!Array.isArray(zones) || zones.length > 60 || enabled !== (zones.length > 0)) return reject();
  const delivery_zones = zones.map(zone);
  if (new Set(delivery_zones.map(z => z.id)).size !== zones.length) return reject();
  // v12 and earlier must continue rejecting delivery even during a phased deployment.
  const menu = decodeStorefrontMenuV12({ ...base, service: { ...service, delivery_enabled: false } });
  if (!menu.ok) return menu;
  if (enabled && (!menu.service.ordering_enabled || menu.service.state !== 'open')) return reject();
  return { ...menu, service: { ...menu.service, delivery_enabled: enabled }, delivery_zones };
}
