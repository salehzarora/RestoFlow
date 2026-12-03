'use client';

import { createContext, useContext, useMemo, useRef, type ReactNode } from 'react';
import type { LiveCartDraft } from './liveCartDraft';

interface MemoryCart {
  get: (slug: string) => LiveCartDraft | null;
  set: (draft: LiveCartDraft) => void;
}
const CartMemory = createContext<MemoryCart | null>(null);

/** A live in-tab fallback also keeps soft navigation usable when storage is refused. */
export function CartMemoryProvider({ slug, children }: { slug: string; children: ReactNode }) {
  const held = useRef<LiveCartDraft | null>(null);
  if (held.current?.cart.slug !== slug) held.current = null;
  const api = useMemo<MemoryCart>(() => ({
    get: owner => held.current?.cart.slug === owner ? held.current : null,
    set: draft => { if (draft.cart.slug === slug) held.current = draft; },
  }), [slug]);
  return <CartMemory.Provider value={api}>{children}</CartMemory.Provider>;
}

export function useMemoryCart() { return useContext(CartMemory); }
