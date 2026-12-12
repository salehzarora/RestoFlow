// Synthetic published menus for the loopback visual review. This module is never imported by the app.
import { createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { syntheticEnvelope } from '../../tests/support/envelope.mjs';
import { defaultContentV1 } from '../../tests/support/content-envelope.mjs';

export const media = new Map();

const brands = [
  {
    code: 'maps', slug: 'maps-preview', title: 'Maps Burger', tagline: 'نكهة تستاهل المغامرة',
    theme: 'dark', primary: '#2b1a12', accent: '#ffbb32', ink: '#fff5e6', button: '#29180c',
    categories: [['البرجر', 'burger'], ['المقبلات', 'fast_food']],
    items: [
      ['كلاسيك برجر', 'لحم مشوي، جبنة ذائبة وخضار طازجة', 4000, 'maps-item', 0],
      ['بطاطا مقلية', 'بطاطا ذهبية مقرمشة', 1400, 'maps-fries', 1],
      ['برجر دجاج مقرمش', 'دجاج مقرمش مع سلطة الملفوف البنفسجي', 4200, 'maps-chicken', 0],
      ['برجر المشروم', 'لحم مشوي مع فطر سوتيه وجبنة سويسرية', 4800, 'maps-mushroom', 0],
    ],
    groups: [
      ['اختر الحجم', [['120 غرام', 0], ['240 غرام', 1500], ['360 غرام', 2500], ['480 غرام', 3500]]],
      ['إضافات البرجر', [['جبنة', 0], ['خس', 0], ['بندورة', 0], ['بصل', 0], ['مخلل', 0]]],
    ],
  },
  {
    code: 'petal', slug: 'petal-preview', title: 'بتلة', tagline: 'حلاوة التفاصيل',
    theme: 'light', primary: '#fff5f7', accent: '#b53e68', ink: '#472436', button: '#ffffff',
    categories: [['التارت', 'bakery'], ['الكيك', 'cake']],
    items: [
      ['تارت الفراولة', 'كريمة فانيلا وفراولة طازجة على قاعدة هشة', 2800, 'petal-item', 0],
      ['كيكة الفستق', 'طبقات من كيك الفستق والكريمة', 2500, 'petal-cake', 1],
      ['تارت الليمون', 'كريمة ليمون وميرينغ محمّر', 3000, 'petal-lemon', 0],
      ['تارت الشوكولاتة', 'غاناش وشظايا شوكولاتة داكنة', 3200, 'petal-chocolate', 0],
    ],
    groups: [
      ['اختر الكمية', [['قطعة واحدة', 0], ['علبة قطعتين', 2400]]],
      ['خيارات إضافية', [['تغليف هدية', 400]]],
    ],
  },
];

function publishedMenu(brand, index) {
  const tenantKey = (index + 1).toString(16).padStart(32, '0');
  const id = n => `00000000-0000-4000-800${index}-${String(n).padStart(12, '0')}`;
  function photo(name) {
    const source = new URL(`./assets/${name}.webp`, import.meta.url);
    const bytes = readFileSync(source);
    const hash = createHash('sha256').update(bytes).digest('hex');
    const url = `/storage/v1/object/public/storefront-media/${tenantKey}/${hash}.webp`;
    media.set(url, bytes);
    return url;
  }

  const categories = brand.categories.map(([name, icon_key], i) => ({ id: id(10 + i), name, icon_key, display_order: i }));
  const items = brand.items.map(([name, description, base_price_minor, image, category], i) => ({
    id: id(100 + i), category_id: categories[category].id, name, description, base_price_minor,
    image_url: photo(image), availability: 'available', display_order: i, tags: [],
  }));
  const modifiers = brand.groups.map(([name], i) => ({
    id: id(200 + i), item_id: items[0].id, name, display_order: i, selection_type: i === 0 ? 'single' : 'multiple',
    min_select: i === 0 ? 1 : 0, max_select: i === 0 ? 1 : null, is_required: i === 0, allow_quantity: false, max_quantity: null,
  }));
  const modifier_options = brand.groups.flatMap(([, options], g) => options.map(([name, price_delta_minor], i) => ({
    id: id(300 + g * 10 + i), modifier_id: modifiers[g].id, name, price_delta_minor, display_order: i,
  })));
  return syntheticEnvelope({
    menu_version: `${index + 4}.1800000001`,
    restaurant: { slug: brand.slug, display_name: brand.title, tagline: brand.tagline, city: null, phone: null, address: null,
      welcome_media_type: 'image', welcome_video: null, primary_color: brand.primary, accent_color: brand.accent,
      visual_preset: brand.theme, logo_url: photo(brand.code + '-logo'), hero_url: items[0].image_url },
    home_content: { hero_headline: brand.tagline, hero_subline: null, announcement_text: null },
    featured_item_ids: [items[0].id], content_v1: {
      ...defaultContentV1(),
      item_presentation: items.map(item => ({ item_id: item.id, image_fit: 'whole-image', card_layout: 'cutout' })),
      appearance: {
        text_color: brand.ink, button_text_color: brand.button, font_family: 'rubik', site_theme: brand.theme,
        ...(brand.code === 'maps' ? { menu_background_url: photo('maps-wood'), menu_background_dim: 58 } : {}),
        menu_banner_enabled: true, menu_banner_layout: 'responsive',
        menu_banner_url: photo(brand.code + '-banner-mobile'), menu_banner_width: 780, menu_banner_height: 640,
        menu_banner_desktop_url: photo(brand.code + '-banner'), menu_banner_desktop_width: 1104, menu_banner_desktop_height: 318,
        menu_banner_mobile_height_px: 320, menu_banner_desktop_height_px: 270,
        menu_intro_visible: false, menu_banner_focal_x: 50, menu_banner_focal_y: 50,
      },
    },
    delivery_zones: [],
    service: { state: 'open', ordering_enabled: true, pickup_enabled: true, delivery_enabled: false },
    tax: { enabled: false, rate_bp: 0, mode: 'exclusive' },
    categories, items, modifiers, modifier_options,
  });
}

export const menus = new Map(brands.map((brand, i) => [brand.slug, publishedMenu(brand, i)]));

// Give each manual checkout scenario its own browser cart and receipt.
const maps = menus.get('maps-preview');
for (const slug of ['maps-rejected', 'maps-lost-reply']) {
  menus.set(slug, { ...maps, restaurant: { ...maps.restaurant, slug } });
}
