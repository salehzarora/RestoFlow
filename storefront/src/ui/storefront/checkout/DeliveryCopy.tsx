'use client';

import { createContext, useContext } from 'react';
import type { deliveryMessages } from '@/i18n/delivery';

export type DeliveryMessages = ReturnType<typeof deliveryMessages>;
export const DeliveryCopy = createContext<DeliveryMessages | null>(null);
export function useDeliveryCopy(): DeliveryMessages {
  const messages = useContext(DeliveryCopy);
  if (!messages) throw new Error('Missing live delivery messages');
  return messages;
}
