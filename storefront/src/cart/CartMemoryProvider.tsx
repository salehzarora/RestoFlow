'use client';

import { createContext, useContext, useMemo, useRef, type ReactNode } from 'react';
import { settleSubmittedLines } from './liveCartStorage';
import type { LiveCartDraft } from './liveCartDraft';

interface MemoryCart {
  get: (slug: string) => LiveCartDraft | null;
  set: (draft: LiveCartDraft) => void;
  settleSubmission: (requestId: string, retire: boolean) => void;
  onRetire: (listener: (draft: LiveCartDraft) => void) => () => void;
}
const CartMemory = createContext<MemoryCart | null>(null);

/** A live in-tab fallback also keeps soft navigation usable when storage is refused. */
export function CartMemoryProvider({ slug, children }: { slug: string; children: ReactNode }) {
  const held = useRef<LiveCartDraft | null>(null);
  const listeners = useRef(new Set<(draft: LiveCartDraft) => void>());
  if (held.current?.cart.slug !== slug) held.current = null;
  const api = useMemo<MemoryCart>(() => ({
    get: owner => held.current?.cart.slug === owner ? held.current : null,
    set: draft => { if (draft.cart.slug === slug) held.current = draft; },
    settleSubmission: (requestId, retire) => {
      const ids = settleSubmittedLines(slug, requestId, retire);
      const draft = held.current;
      if (!ids.length || !draft || draft.cart.slug !== slug) return;
      const lines = draft.cart.lines.filter(line => !ids.includes(line.lineId));
      if (lines.length === draft.cart.lines.length) return;
      held.current = { ...draft, cart: { ...draft.cart, lines }, notice: null };
      for (const listener of listeners.current) listener(held.current);
    },
    onRetire: listener => {
      listeners.current.add(listener);
      return () => { listeners.current.delete(listener); };
    },
  }), [slug]);
  return <CartMemory.Provider value={api}>{children}</CartMemory.Provider>;
}

export function useMemoryCart() { return useContext(CartMemory); }
