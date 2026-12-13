import type { Locale } from './locales';

export function cartDraftCopy(locale: Locale) {
  switch (locale) {
    case 'ar': return {
      restored: 'استعدنا سلتك في هذا التبويب.',
      adjusted: 'تغيّرت القائمة. راجع الأصناف والتعديلات المتاحة في سلتك.',
      addMore: 'أضف وجبة أخرى',
      reviewCart: 'راجع التغييرات في سلتك',
      profile: 'ربما تغيّر الفرع الذي سيحضّر طلبك. تأكّد من الفرع والأسعار قبل المتابعة.',
      branch: 'الفرع الحالي',
      review: 'راجع الأصناف وأسعارها الحالية قبل المتابعة.',
      renamed: 'تغيّر اسم إحدى الإضافات. راجع اختياراتك قبل المتابعة.',
      price: 'تغيّر سعر القطعة',
      previous: 'السابق',
      current: 'الآن',
      unavailable: 'هذا الصنف غير متاح الآن. أزله للمتابعة.',
      options: 'تغيّرت الخيارات المتاحة. عدّل اختياراتك أو أزل الصنف.',
      excluded: 'الأصناف التي تحتاج إلى تعديل أو إزالة غير محسوبة في المجموع.',
      unnamed: 'صنف من سلتك',
      accept: 'أوافق على الأصناف والأسعار الحالية',
      acceptBranch: 'أؤكد الفرع والأسعار الحالية',
    };
    case 'he': return {
      restored: 'הסל שלך שוחזר בלשונית הזו.',
      adjusted: 'התפריט השתנה. כדאי לבדוק את הפריטים והתוספות הזמינים בסל.',
      addMore: 'הוספת פריט נוסף',
      reviewCart: 'בדיקת השינויים בסל',
      profile: 'ייתכן שהסניף שיכין את ההזמנה השתנה. יש לבדוק את הסניף ואת המחירים לפני ההמשך.',
      branch: 'הסניף הנוכחי',
      review: 'יש לבדוק את הפריטים ואת המחירים העדכניים לפני ההמשך.',
      renamed: 'שם אחת התוספות השתנה. בדקו את הבחירה לפני ההמשך.',
      price: 'המחיר ליחידה השתנה',
      previous: 'קודם',
      current: 'עכשיו',
      unavailable: 'הפריט אינו זמין כרגע. יש להסיר אותו כדי להמשיך.',
      options: 'האפשרויות השתנו. יש לעדכן את הבחירה או להסיר את הפריט.',
      excluded: 'פריטים שדורשים עדכון או הסרה אינם נכללים בסכום הכולל.',
      unnamed: 'פריט מהסל',
      accept: 'אישור הפריטים והמחירים העדכניים',
      acceptBranch: 'אישור הסניף והמחירים העדכניים',
    };
    case 'en': return {
      restored: 'Your cart was restored in this tab.',
      adjusted: 'The menu changed. Review the available items and options in your cart.',
      addMore: 'Add another item',
      reviewCart: 'Review changes to your cart',
      profile: 'A different branch may prepare your order. Check the branch and prices before continuing.',
      branch: 'Current branch',
      review: 'Check the items and their current prices before continuing.',
      renamed: 'An option was renamed. Check your selection before continuing.',
      price: 'The unit price changed',
      previous: 'Before',
      current: 'Now',
      unavailable: 'This item is unavailable. Remove it to continue.',
      options: 'The options changed. Edit your selection or remove the item.',
      excluded: 'The total excludes items that need editing or removal.',
      unnamed: 'An item in your cart',
      accept: 'Accept current items and prices',
      acceptBranch: 'Confirm branch and current prices',
    };
  }
}
