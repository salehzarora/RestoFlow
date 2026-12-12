/** Shared note bounds without loading checkout identity or transport contracts. */
export function validOrderNotes(value: unknown, maximum = 500): value is string {
  return typeof value === 'string' && [...value].length <= maximum && !/[\x00-\x09\x0b-\x1f\p{Cs}]/u.test(value);
}

/** Handoff information never becomes kitchen notes or a persisted cart field. */
export function validHandoffText(value: unknown, min: number, max: number): value is string {
  return typeof value === 'string' && [...value.trim()].length >= min && [...value].length <= max
    && !/[\p{Cc}\p{Cs}\u202a-\u202e\u2066-\u2069]/u.test(value);
}
