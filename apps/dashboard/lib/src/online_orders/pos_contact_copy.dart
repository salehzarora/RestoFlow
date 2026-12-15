import 'package:flutter/widgets.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart' show PosContactMessage;

/// Editor language follows Dashboard. Draft language follows this branch.
class PosContactCopy {
  PosContactCopy(BuildContext context)
    : _language = Localizations.localeOf(context).languageCode;

  final String _language;
  String _t(String ar, String he, String en) => switch (_language) {
    'ar' => ar,
    'he' => he,
    _ => en,
  };

  String get title => _t(
    'رسائل واتساب من الكاشير',
    'הודעות WhatsApp מהקופה',
    'WhatsApp messages from the POS',
  );
  String get enable => _t(
    'السماح بالتواصل عبر واتساب في هذا الفرع',
    'לאפשר פנייה ב־WhatsApp מהסניף הזה',
    'Allow WhatsApp contact at this branch',
  );
  String get language => _t(
    'لغة الرسائل الافتراضية',
    'שפת ברירת המחדל להודעות',
    'Default message language',
  );
  String get languageHelp => _t(
    'تغيير اللغة يحدّث النصوص الافتراضية. تبقى رسائلك المعدّلة كما كتبتها.',
    'שינוי השפה מעדכן את נוסחי ברירת המחדל. הודעות שערכת נשארות כפי שכתבת.',
    'Changing language updates the defaults. Custom messages stay as written.',
  );
  String kind(PosContactMessage kind) => switch (kind) {
    PosContactMessage.contact => _t(
      'بخصوص الطلب',
      'בנוגע להזמנה',
      'Order enquiry',
    ),
    PosContactMessage.ready => _t(
      'جاهز للاستلام',
      'מוכן לאיסוף',
      'Ready for pickup',
    ),
    PosContactMessage.dispatched => _t(
      'خرج مع الموصّل',
      'יצא עם השליח',
      'Out for delivery',
    ),
  };

  String get message => _t('نص الرسالة', 'נוסח ההודעה', 'Message text');
  String count(int length) => _t(
    '$length من 500 حرف',
    '$length מתוך 500 תווים',
    '$length of 500 characters',
  );
  String get customer => _t('اسم الزبون', 'שם הלקוח', 'Customer name');
  String get order => _t('رقم الطلب', 'מספר הזמנה', 'Order number');
  String get restaurant => _t('اسم المطعم', 'שם המסעדה', 'Restaurant name');
  String get insert =>
      _t('أضف إلى الرسالة', 'הוספה להודעה', 'Insert into message');
  String get reset => _t(
    'استعادة النص الافتراضي',
    'שחזור נוסח ברירת המחדל',
    'Restore default text',
  );
  String get example => _t(
    'معاينة بطلب تجريبي',
    'תצוגה עם הזמנה לדוגמה',
    'Preview with a sample order',
  );
  String get setup => _t(
    'على كل تابلت أندرويد، اربط واتساب بحساب المطعم من «الأجهزة المرتبطة» على الهاتف.',
    'בכל טאבלט Android יש לקשר את WhatsApp לחשבון המסעדה דרך ״מכשירים מקושרים״ בטלפון.',
    'On each Android tablet, link WhatsApp to the restaurant account using Linked devices on the phone.',
  );
  String get consent => _t(
    'تواصل مع الزبون بموافقته فقط. يراجع الموظف الرسالة ويضغط «إرسال» داخل واتساب.',
    'יש לפנות רק ללקוחות שהסכימו לכך. הצוות בודק את ההודעה ולוחץ על ״שליחה״ ב־WhatsApp.',
    'Contact customers only with their consent. Staff review the draft and tap Send in WhatsApp.',
  );
  String get invalid => _t(
    'استخدم نصًا عاديًا حتى 500 حرف وأدرج المتغيّرات من الأزرار أدناه.',
    'יש להשתמש בטקסט רגיל עד 500 תווים ולהוסיף משתנים מהכפתורים למטה.',
    'Use up to 500 plain text characters and insert variables with the buttons below.',
  );
  String get retry => _t('إعادة المحاولة', 'ניסיון חוזר', 'Try again');
  String get loadFailed => _t(
    'تعذّر تحميل إعدادات واتساب.',
    'לא ניתן לטעון את הגדרות WhatsApp.',
    'Could not load WhatsApp settings.',
  );
  String get checkSave => _t('تحقّق من الحفظ', 'בדיקת השמירה', 'Check save');
  String get uncertain => _t(
    'تعذّر تأكيد الحفظ. تحقّق عند عودة الاتصال.',
    'לא התקבל אישור שמירה. יש לבדוק כשהחיבור חוזר.',
    'Save not confirmed. Check again when connected.',
  );
  String get stale => _t(
    'تغيّرت إعدادات الفرع على جهاز آخر. انسخ أي نص تريد الاحتفاظ به قبل إعادة التحميل.',
    'הגדרות הסניף השתנו במכשיר אחר. לפני הטעינה מחדש אפשר להעתיק טקסט שברצונך לשמור.',
    'Branch settings changed on another device. Copy any text you want to keep before reloading.',
  );
  String get reload => _t(
    'تحميل المحفوظ وإلغاء تعديلاتي',
    'טעינת ההגדרות השמורות וביטול השינויים שלי',
    'Reload and discard my edits',
  );
  String get access => _t(
    'يلزم تسجيل الدخول بحساب مالك الفرع.',
    'יש להתחבר בחשבון הבעלים של הסניף.',
    'Sign in as the branch owner.',
  );
  String get notSaved => _t(
    'لم تُحفظ التعديلات. راجعها ثم احفظ مرة أخرى.',
    'השינויים לא נשמרו. יש לבדוק ולשמור שוב.',
    'Changes not saved. Review and save again.',
  );
  String get save => _t(
    'حفظ إعدادات واتساب',
    'שמירת הגדרות WhatsApp',
    'Save WhatsApp settings',
  );
  String get saved =>
      _t('حُفظت إعدادات الفرع', 'הגדרות הסניף נשמרו', 'Branch settings saved');
}
