'use client';

import { createContext, useContext, useMemo, type ComponentProps } from 'react';
import type { StorefrontMessages } from '@/i18n/storefront';
import { unpackStorefrontMessages, type StorefrontMessageValues } from '@/i18n/storefrontValues';
import { unpackFlowCatalog, type packFlowCatalog } from './checkout/flowCatalog';
import { StorefrontRuntime } from './StorefrontRuntime';
import { observeCutout } from './home/cutoutBounds';
import { MenuPhotoFit } from './product/DetailImage';

const MenuMessages = createContext<StorefrontMessages | null>(null);

/** Send one locale's values across the menu/search boundary and share them with its slots. */
export function MenuRuntime({ copyValues, catalog, ...props }: Omit<ComponentProps<typeof StorefrontRuntime>, 'm' | 'items' | 'groups'> & {
  catalog: ReturnType<typeof packFlowCatalog>;
  copyValues: StorefrontMessageValues;
}) {
  const messages = useMemo(() => unpackStorefrontMessages(copyValues), [copyValues]);
  const menu = useMemo(() => unpackFlowCatalog(catalog), [catalog]);
  return <MenuMessages.Provider value={messages}>
    <MenuPhotoFit.Provider value={observeCutout}>
      <StorefrontRuntime {...props} {...menu} m={messages} />
    </MenuPhotoFit.Provider>
  </MenuMessages.Provider>;
}

export function useMenuMessages(): StorefrontMessages {
  const messages = useContext(MenuMessages);
  if (!messages) throw new Error('Menu messages require a MenuRuntime');
  return messages;
}
