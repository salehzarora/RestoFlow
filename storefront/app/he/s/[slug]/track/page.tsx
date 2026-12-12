import { notFound } from 'next/navigation';
import { getStorefront } from '@/source/storefront';
import { LiveRequestRuntime } from '@/ui/storefront/request/LiveRequestRuntime';
import { FlowScreen } from '@/ui/storefront/checkout/FlowScreen';

export const dynamicParams = true;
export const revalidate = 60;
export function generateStaticParams(): { slug: string }[] { return []; }

export default async function Page({ params }: { params: Promise<{ slug: string }> }) {
  const { slug } = await params;
  const resolution = await getStorefront(slug);
  if (resolution?.source !== 'live') notFound();
  return <FlowScreen resolution={resolution} locale="he" slug={slug} StatusView={LiveRequestRuntime} screen="track" />;
}
