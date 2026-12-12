import type { MenuItem } from '@/source/types';

/** c4 responsive copies of one selected input, never encoded from each other. */
export function carouselImageSources(item: MenuItem, selected: boolean, single = false) {
  const variants = item.imageVariants;
  if (!variants?.length) return {};
  const image = variants[0];
  const ratio = image.width / image.height;
  const scale = selected ? 1 : .57;
  // object-fit:contain is height-limited for portraits. Requesting the full
  // button width would unnecessarily download the large copy on mobile.
  const number = (value: number) => Math.ceil(value * 100) / 100;
  const px = (height: number) => `${number(height * ratio * scale)}px`;
  const srcSet = variants.map(v => `${v.url} ${v.width}w`).join(', ');
  const full = single && item.carouselCrop;
  const mobileWidth = full ? 'calc(100vw - 36px)' : `calc(${number(74 * scale)}vw - ${number(26.64 * scale)}px)`;
  const tabletWidth = full ? 'min(820px, calc(100vw - 80px))'
    : `min(calc(${number(69 * scale)}vw - ${number(55.2 * scale)}px), ${number(565.8 * scale)}px)`;
  const desktopWidth = full ? '492px' : `${number(339.48 * scale)}px`;
  const fit = item.carouselCrop ? 'max' : 'min';
  // Match the carousel's stage heights minus the vertical insets of the slide.
  // An authored single fill-photo occupies the full stage, including those insets.
  const slot = (width: string, stage: number, inset: number) => `${fit}(${width}, ${px(stage - (full ? 0 : inset))})`;
  const sizes = [
    `(max-width:650px) and (max-height:760px) ${slot(mobileWidth, 146, 26)}`,
    `(max-width:650px) ${slot(mobileWidth, 202, 26)}`,
    `(max-width:900px) ${slot(tabletWidth, 262, 34)}`,
    slot(desktopWidth, 260, 34),
  ].join(', ');
  return { srcSet, sizes };
}
