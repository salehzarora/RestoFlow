import type { Locale } from './locales';

const labels = {
  ar: {
    remaining: 'متبقي حوالي {minutes} د', pickupReached: 'حلّ موعد الاستلام التقديري',
    zones: 'مناطق التوصيل', choose: 'اختر منطقة التوصيل', minimum: 'الحد الأدنى', freeFrom: 'توصيل مجاني من',
    free: 'مجانًا', transit: 'دقيقة بعد التحضير', included: 'الأسعار تشمل الضريبة',
    address: 'الشارع ورقم البيت أو أقرب معلم', invalid: 'أدخل عنوانًا واضحًا من ٣ إلى ٢٤٠ حرفًا',
    instructions: 'حتى ١٤٠ حرفًا لتسهيل وصول المندوب', pay: 'الدفع نقدًا عند التوصيل',
    confirm: 'يراجع المطعم طلب التوصيل ويؤكده قبل التحضير.',
    unavailable: 'التوصيل غير متاح بهذه الشروط الآن. راجع المنطقة والحد الأدنى أو اختر الاستلام إذا كان متاحًا.',
    preparing: 'طلبك قيد التحضير', ready: 'جاهز للإرسال', out_for_delivery: 'طلبك في الطريق',
    delivered: 'تم التوصيل', failed: 'تعذّر التوصيل', contact: 'تواصل مع المطعم لمتابعة طلبك.',
    thanks: 'شكرًا لطلبك', arrival: 'الوصول المتوقع', reached: 'حلّ موعد الوصول التقديري',
  },
  he: {
    remaining: 'נותרו כ־{minutes} דקות', pickupReached: 'הגיע זמן האיסוף המשוער',
    zones: 'אזורי משלוח', choose: 'בחרו אזור משלוח', minimum: 'מינימום להזמנה', freeFrom: 'משלוח חינם החל מ־',
    free: 'חינם', transit: 'דקות לאחר ההכנה', included: 'המחירים כוללים מע״מ',
    address: 'רחוב ומספר בית או נקודת ציון', invalid: 'יש להזין כתובת ברורה באורך 3 עד 240 תווים',
    instructions: 'עד 140 תווים שיעזרו לשליח למצוא אתכם', pay: 'תשלום במזומן בקבלת המשלוח',
    confirm: 'המסעדה תבדוק ותאשר את בקשת המשלוח לפני ההכנה.',
    unavailable: 'המשלוח אינו זמין בתנאים אלו. בדקו את האזור ואת סכום המינימום או בחרו באיסוף אם אפשר.',
    preparing: 'ההזמנה בהכנה', ready: 'מוכן למשלוח', out_for_delivery: 'המשלוח בדרך',
    delivered: 'המשלוח נמסר', failed: 'המסירה לא הצליחה', contact: 'צרו קשר עם המסעדה לבירור.',
    thanks: 'תודה על ההזמנה', arrival: 'הגעה משוערת', reached: 'הגיע זמן ההגעה המשוער',
  },
  en: {
    remaining: 'About {minutes} min left', pickupReached: 'Estimated pickup time reached',
    zones: 'Delivery areas', choose: 'Choose a delivery area', minimum: 'Minimum order', freeFrom: 'Free delivery at',
    free: 'Free', transit: 'min after preparation', included: 'Prices include tax',
    address: 'Street and house number or nearest landmark', invalid: 'Enter a clear address of 3 to 240 characters',
    instructions: 'Up to 140 characters to help the courier find you', pay: 'Cash on delivery',
    confirm: 'The restaurant will review and accept your delivery request before preparing it.',
    unavailable: 'Delivery is unavailable on these terms. Check the area and minimum order or choose pickup if available.',
    preparing: 'Preparing your order', ready: 'Ready for dispatch', out_for_delivery: 'Out for delivery',
    delivered: 'Delivered', failed: 'Delivery unsuccessful', contact: 'Contact the restaurant about your order.',
    thanks: 'Thank you for your order', arrival: 'Estimated arrival', reached: 'Estimated arrival time reached',
  },
};
export const deliveryMessages = (locale: Locale) => labels[locale];
