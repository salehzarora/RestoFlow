'use client';

/** Resolve the visitor's cart only after hydration, against the active menu. */
import { useCallback, useLayoutEffect, useMemo, useRef, useState } from 'react';
import { addLine, newLineId, removeLine, summarise, updateLine, type CartSummary } from './cartModel';
import { clearPersistedCart, emptyCart, loadCart, saveCart } from './cartStorage';
import { LIVE_CART_TTL, isSubmittedLine, restoreLiveCart, writeLiveCartDraft, type DraftNotice } from './liveCartDraft';
import { useMemoryCart } from './CartMemoryProvider';
import type { CartState, MenuItem, ModifierGroup, ModifierSelections } from '@/source/types';

export interface CartDraft {
  readonly itemId: string;
  readonly qty: number;
  readonly selections: ModifierSelections;
  readonly note: string;
}

export interface CartApi {
  /** The resolved view: only lines whose item still exists in the menu. */
  readonly summary: CartSummary;
  /** False until the stored cart has been read, i.e. until after hydration. */
  readonly ready: boolean;
  readonly draftNotice: DraftNotice;
  readonly add: (draft: CartDraft) => void;
  readonly update: (lineId: string, draft: Omit<CartDraft, 'itemId'>) => void;
  readonly remove: (lineId: string) => void;
  /** Clear the draft after a confirmed live submission or when starting a new order. */
  readonly clear: () => void;
  readonly state: CartState;
}

export function useCart(
  slug: string,
  menuVersion: string,
  items: readonly MenuItem[],
  groups: readonly ModifierGroup[],
  persist = true,
): CartApi {
  const memory = useMemoryCart();
  const [state, setState] = useState<CartState>(() => emptyCart(slug, menuVersion));
  const [ready, setReady] = useState(false);
  const [draftNotice, setDraftNotice] = useState<DraftNotice>(null);

  const loaded = useRef(false);
  const stateRef = useRef(state);

  useLayoutEffect(() => {
    loaded.current = false;
    let next: CartState;
    if (!persist) {
      clearPersistedCart(slug);
      const draft = restoreLiveCart(slug, menuVersion, items, groups, memory?.get(slug) ?? null);
      next = draft.cart;
      memory?.set(draft);
      setDraftNotice(draft.notice);
    } else {
      const stored = loadCart(slug, menuVersion);
      const usable = summarise(stored, items, groups);
      next = usable.lines.length === stored.lines.length ? stored : { ...stored, lines: usable.lines.map(l => l.line) };
      if (next !== stored) saveCart(next);
      setDraftNotice(null);
    }
    stateRef.current = next;
    setState(next);
    loaded.current = true;
    setReady(true);
    if (!persist) {
      // A frozen history entry may predate a completed order or a serving-branch change.
      const refreshFrozenPage = (event: PageTransitionEvent) => {
        if (event.persisted) window.location.reload();
      };
      window.addEventListener('pageshow', refreshFrozenPage);
      const unsubscribe = memory?.onRetire(draft => {
        stateRef.current = draft.cart;
        setState(draft.cart);
        setDraftNotice(null);
      });
      return () => { window.removeEventListener('pageshow', refreshFrozenPage); unsubscribe?.(); };
    }
  }, [slug, menuVersion, items, groups, persist, memory]);

  const commit = useCallback((next: CartState) => {
    if (!loaded.current || next === stateRef.current) return;
    stateRef.current = next;
    if (persist) saveCart(next);
    else {
      const expiresAt = Date.now() + LIVE_CART_TTL;
      memory?.set({ cart: next, expiresAt, notice: null });
      writeLiveCartDraft(next, expiresAt);
    }
    setState(next);
    setDraftNotice(null);
  }, [persist, memory]);

  const add = useCallback((draft: CartDraft) => commit(addLine(stateRef.current, draft)), [commit]);

  const update = useCallback(
    (lineId: string, draft: Omit<CartDraft, 'itemId'>) => {
      const next = updateLine(stateRef.current, lineId, draft);
      if (next === stateRef.current || persist || !isSubmittedLine(slug, lineId)) return commit(next);
      // This edit belongs to the new draft, even if the earlier send is
      // confirmed a moment later with the same item and modifiers.
      const replacement = newLineId(next.lines);
      commit({ ...next, lines: next.lines.map(line => line.lineId === lineId ? { ...line, lineId: replacement } : line) });
    },
    [commit, persist, slug],
  );

  const remove = useCallback(
    (lineId: string) => commit(removeLine(stateRef.current, lineId)),
    [commit],
  );

  const clear = useCallback(() => {
    if (stateRef.current.lines.length === 0) return;
    commit(emptyCart(slug, menuVersion));
  }, [commit, menuVersion, slug]);

  const summary = useMemo(() => summarise(state, items, groups), [state, items, groups]);

  return { summary, ready, draftNotice, add, update, remove, clear, state };
}
