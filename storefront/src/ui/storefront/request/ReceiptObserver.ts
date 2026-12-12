'use client';
import { createContext, type ComponentType } from 'react';
import type { OrderSnapshot } from '@/orders/contract';

export type ObserverProps = { origin: string; onSnapshot: (snapshot: OrderSnapshot) => void };
/** The live layout supplies a lazy component so a fresh visitor never downloads the order transport. */
export const ReceiptObserver = createContext<ComponentType<ObserverProps> | null>(null);
