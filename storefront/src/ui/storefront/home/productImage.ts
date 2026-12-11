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
  if (single && item.carouselCrop) {
    return {srcSet, sizes: `(max-width:365px) max(calc(100vw - 36px), ${px(215)}), (max-width:650px) max(calc(100vw - 36px), ${px(225)}), (max-width:900px) max(min(820px, calc(100vw - 80px)), ${px(340)}), max(492px, ${px(340)})`};
  }
  // At desktop widths the image stage uses 60% of the 820px card.
  const mobileWidth = `calc(${number(74 * scale)}vw - ${number(26.64 * scale)}px)`;
  const desktopWidth = `calc(${number(69 * scale)}vw - ${number(55.2 * scale)}px)`;
  // A cover crop still draws the full slot width (or the wider natural
  // image scaled to its height). Whole images and cutouts keep the small source.
  const fit = item.carouselCrop ? 'max' : 'min';
  return {
    srcSet,
    sizes: `(max-width:365px) ${fit}(${mobileWidth}, ${px(185)}), (max-width:650px) ${fit}(${mobileWidth}, ${px(195)}), (max-width:900px) ${fit}(min(${desktopWidth}, ${number(565.8 * scale)}px), ${px(306)}), ${fit}(${number(339.48 * scale)}px, ${px(306)})`,
  };
}
