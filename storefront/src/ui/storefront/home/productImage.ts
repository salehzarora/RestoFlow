import type { MenuItem } from '@/source/types';

/** c4 responsive copies of one selected input, never encoded from each other. */
export function carouselImageSources(item: MenuItem, selected: boolean) {
  const variants = item.imageVariants;
  if (!variants?.length) return {};
  const image = variants[0];
  const ratio = image.width / image.height;
  const scale = selected ? 1 : .57;
  // object-fit:contain is height-limited for portraits. Requesting the full
  // button width would unnecessarily download the large copy on mobile.
  const number = (value: number) => Math.ceil(value * 100) / 100;
  const px = (height: number) => `${number(height * ratio * scale)}px`;
  // At desktop widths the image stage uses 60% of the 820px card.
  const mobileWidth = `calc(${number(74 * scale)}vw - ${number(26.64 * scale)}px)`;
  const desktopWidth = `calc(${number(69 * scale)}vw - ${number(55.2 * scale)}px)`;
  // A cover crop still draws the full slot width (or the wider natural
  // image scaled to its height). Whole images and cutouts keep the small source.
  const crop = item.imageFit === 'fill' && item.cardLayout !== 'cutout';
  const fit = crop ? 'max' : 'min';
  return {
    srcSet: variants.map(v => `${v.url} ${v.width}w`).join(', '),
    sizes: `(max-width:365px) ${fit}(${mobileWidth}, ${px(185)}), (max-width:650px) ${fit}(${mobileWidth}, ${px(195)}), (max-width:900px) ${fit}(min(${desktopWidth}, ${number(565.8 * scale)}px), ${px(306)}), ${fit}(${number(339.48 * scale)}px, ${px(306)})`,
  };
}
