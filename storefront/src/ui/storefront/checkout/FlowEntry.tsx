'use client';

import dynamic from 'next/dynamic';
import { useMemo } from 'react';
import { unpackStorefrontMessages, type StorefrontMessageValues } from '@/i18n/storefrontValues';
import type { FlowProps } from './FlowRuntime';
import { unpackFlowCatalog, type packFlowCatalog } from './flowCatalog';

// Literal, bounded entries keep the unused transport/UI out of first-load JS.
// SSR stays enabled so both variants retain their server-rendered frame.
const FixtureFlow = dynamic(() => import('./FlowRuntime').then((module) => module.FlowRuntime), { ssr: true });
const LiveFlow = dynamic(() => import('./LiveFlowRuntime').then((module) => module.LiveFlowRuntime), { ssr: true });

type EntryProps = Omit<FlowProps, 'm' | 'items' | 'groups'> & {
  copyValues: StorefrontMessageValues;
  catalog: ReturnType<typeof packFlowCatalog>;
};

export function FlowEntry({ copyValues, catalog, ...props }: EntryProps) {
  const m = useMemo(() => unpackStorefrontMessages(copyValues), [copyValues]);
  const menu = useMemo(() => unpackFlowCatalog(catalog), [catalog]);
  return props.source === 'live' ? <LiveFlow {...props} {...menu} m={m} /> : <FixtureFlow {...props} {...menu} m={m} />;
}
