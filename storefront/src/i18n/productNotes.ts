import type { Locale } from './locales';

/** Product-sheet copy stays independent of checkout transport/status messages. */
export function productNoteMessages(locale: Locale) {
  if (locale === 'ar') return { itemNotesLimit: 'استخدم حتى 140 حرفًا لملاحظة هذا الصنف.', atLeast: 'اختر {n} على الأقل' };
  if (locale === 'he') return { itemNotesLimit: 'ניתן להזין עד 140 תווים בהערה לפריט זה.', atLeast: 'בחרו לפחות {n}' };
  return { itemNotesLimit: 'Use up to 140 characters for this item note.', atLeast: 'Choose at least {n}' };
}

const controls = {
  ar: { mealQuantity: 'عدد الوجبات', optionQuantity: 'كمية {name} لكل وجبة', done: 'إنهاء الكتابة', choices: 'خيارات الوجبة: {n} من {max}', atLimit: 'أزل خيارًا لإضافة نوع آخر.', overLimit: 'أزل الخيارات الزائدة للمتابعة' },
  he: { mealQuantity: 'מספר המנות', optionQuantity: 'כמות {name} למנה', done: 'סיום ההקלדה', choices: 'אפשרויות למנה: {n} מתוך {max}', atLimit: 'כדי להוסיף סוג נוסף, הסירו אפשרות.', overLimit: 'הסירו אפשרויות עודפות כדי להמשיך' },
  en: { mealQuantity: 'Item quantity', optionQuantity: '{name} per item', done: 'Done typing', choices: 'Item choices: {n} of {max}', atLimit: 'Remove a choice to add another type.', overLimit: 'Remove extra choices to continue' },
};

export function productControls(locale: Locale) { return controls[locale]; }
