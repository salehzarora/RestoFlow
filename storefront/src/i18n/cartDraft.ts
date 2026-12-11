import type { Locale } from './locales';

export function cartDraftCopy(locale: Locale) {
  switch (locale) {
    case 'ar': return { restored: 'استعدنا سلتك في هذا التبويب.', adjusted: 'تغيّرت القائمة. راجع الأصناف والتعديلات المتاحة في سلتك.', addMore: 'أضف وجبة أخرى' };
    case 'he': return { restored: 'הסל שלך שוחזר בלשונית הזו.', adjusted: 'התפריט השתנה. כדאי לבדוק את הפריטים והתוספות הזמינים בסל.', addMore: 'הוספת פריט נוסף' };
    case 'en': return { restored: 'Your cart was restored in this tab.', adjusted: 'The menu changed. Review the available items and options in your cart.', addMore: 'Add another item' };
  }
}
