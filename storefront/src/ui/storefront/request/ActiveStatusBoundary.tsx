'use client';
import { createContext, useContext } from 'react';
import type { ComponentProps } from 'react';
import type { ActiveOrderDock } from './ActiveOrderDock';

/** Server-rendered browse pages receive a small slot. The live tenant layout supplies its view. */
export const ActiveStatusBoundary = createContext<typeof ActiveOrderDock | null>(null);

export function OrderDockSlot(props: ComponentProps<typeof ActiveOrderDock>) {
  const Renderer = useContext(ActiveStatusBoundary);
  return Renderer ? <Renderer {...props} /> : props.children;
}
