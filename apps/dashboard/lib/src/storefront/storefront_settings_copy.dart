import 'package:restoflow_l10n/restoflow_l10n.dart';

/// Local organization/help copy; no server or shared localization changes.
String storefrontSettingsCopy(AppLocalizations l10n, String key) {
  const labels = <String, List<String>>{
    'copyHours': [
      'Copy hours to other days',
      'نسخ ساعات لأيام أخرى',
      'העתקת שעות לימים אחרים',
    ],
    'copyHoursFrom': ['Copy hours from', 'نسخ ساعات يوم', 'העתקת שעות מיום'],
    'copyHoursHelp': [
      'Choose which days to replace. Special dates stay unchanged.',
      'اختر الأيام التي تريد استبدال ساعاتها. تبقى التواريخ الخاصة كما هي.',
      'בחרו באילו ימים להחליף את השעות. תאריכים מיוחדים לא ישתנו.',
    ],
    'applyHours': [
      'Apply to selected days',
      'تطبيق على الأيام المحددة',
      'החלה על הימים שנבחרו',
    ],
    'changeBranch': [
      'Change the menu branch?',
      'تغيير الفرع المرتبط بالمنيو؟',
      'להחליף את סניף התפריט?',
    ],
    'changeBranchWarning': [
      'From {old} to {new}. The new branch will receive website orders. Existing content and category or item customizations may be removed. Switching back may not restore them.',
      'من {old} إلى {new}. سيستقبل الفرع الجديد طلبات الموقع. قد تُزال تخصيصات المحتوى والأقسام والأصناف للفرع السابق، وقد لا تعود عند الرجوع إليه.',
      'מעבר מהסניף {old} לסניף {new}. הזמנות האתר יגיעו לסניף החדש. תוכן והתאמות של קטגוריות ופריטים עלולים להימחק ולא לחזור גם אם חוזרים לסניף הקודם.',
    ],
    'welcomeLink': ['Welcome page', 'صفحة الترحيب', 'עמוד פתיחה'],
    'menuLink': ['Direct to menu', 'المنيو مباشرة', 'ישירות לתפריט'],
    'colorHelp': [
      'Save the background and button colors before editing the text, font and site theme. Each group has its own Save action.',
      'احفظ لون الخلفية ولون الأزرار قبل تعديل النصوص والخط ومظهر الموقع. لكل مجموعة زر حفظ خاص بها.',
      'לפני עריכת צבעי הטקסט, הגופן ומראה האתר יש לשמור את צבעי הרקע והכפתורים. לכל קבוצה כפתור שמירה נפרד.',
    ],
    'featuredHelp': [
      'Available items selected here appear in Kitchen picks on the menu.',
      'تظهر الأصناف المتاحة التي تختارها هنا ضمن «اختيارات المطبخ» في المنيو.',
      'פריטים זמינים שייבחרו כאן יוצגו בהמלצות המטבח בתפריט.',
    ],
    'searchResults': [
      'Search results layout',
      'عرض نتائج صفحة البحث',
      'פריסת תוצאות החיפוש',
    ],
    'branchScope': ['Menu branch', 'فرع الموقع', 'סניף האתר'],
    'legacyAppearance': [
      'Search and order appearance',
      'مظهر صفحات البحث والطلب',
      'מראה עמודי החיפוש וההזמנה',
    ],
    'logoSource': [
      'The site logo is a public copy. Changing the receipt logo will not automatically replace it.',
      'شعار الموقع نسخة عامة مستقلة. تغيير شعار الإيصال لا يستبدلها تلقائيًا.',
      'סמל האתר הוא עותק ציבורי נפרד. שינוי סמל הקבלה אינו מחליף אותו אוטומטית.',
    ],
    'unavailableToShare': [
      'This menu is currently unavailable to customers. Check the publishing settings before sharing it.',
      'هذا المنيو غير متاح للزبائن حاليًا. راجع إعدادات النشر قبل مشاركة الرابط.',
      'התפריט אינו זמין כעת ללקוחות. יש לבדוק את הגדרות הפרסום לפני שיתוף הקישור.',
    ],
    'publishToShare': [
      'Publish the menu to share this link.',
      'انشر المنيو لتتمكن من مشاركة الرابط.',
      'יש לפרסם את התפריט כדי לשתף את הקישור.',
    ],
    'shareLink': [
      'Customer menu link',
      'رابط المنيو للزبائن',
      'קישור לתפריט ללקוחות',
    ],
    'linkLanguage': ['Link language', 'لغة الرابط', 'שפת הקישור'],
    'copyLink': ['Copy link', 'نسخ الرابط', 'העתקת קישור'],
    'openLink': ['Open menu', 'فتح المنيو', 'פתיחת התפריט'],
    'linkCopied': ['Link copied', 'تم نسخ الرابط', 'הקישור הועתק'],
    'copyLinkFailed': [
      'Select and copy the link below.',
      'حدّد الرابط وانسخه يدويًا.',
      'אפשר לסמן את הקישור ולהעתיק אותו ידנית.',
    ],
    'details': ['Store details', 'تفاصيل المتجر', 'פרטי החנות'],
    'legacyText': [
      'Legacy welcome text',
      'نص الترحيب للتوافق',
      'טקסט פתיחה לתאימות',
    ],
    'legacyTextHelp': [
      'For older clients. Prefer Storefront content when available. Each editor keeps its own Save action; folding a section does not save.',
      'للعملاء الأقدم. استخدم محتوى واجهة المتجر عند توفره. لكل محرر زر حفظ مستقل؛ طي القسم لا يحفظ.',
      'ללקוחות ישנים. מומלץ להשתמש בתוכן חלון הראווה כשהוא זמין. לכל עורך שמירה נפרדת; קיפול אינו שומר.',
    ],
    'appearanceHelp': [
      'Colors affect the current design. Theme affects search and order pages; card layout affects search results. Motion respects the visitor’s reduced-motion preference.',
      'الألوان تؤثر على التصميم الحالي. السمة تُستخدم في البحث وصفحات الطلب؛ تخطيط البطاقات يؤثر على نتائج البحث. الحركة تراعي تفضيل الزائر لتقليلها.',
      'הצבעים משפיעים על העיצוב הנוכחי. ערכת הנושא משמשת בחיפוש ובדפי הזמנה; פריסת הכרטיסים משפיעה על תוצאות החיפוש. התנועה מכבדת העדפה לתנועה מופחתת.',
    ],
    'availability': [
      'Availability and opening hours',
      'التوفر وساعات العمل',
      'זמינות ושעות פתיחה',
    ],
  };
  final values = labels[key]!;
  return values[switch (l10n.localeName.split(RegExp('[-_]')).first) {
    'ar' => 1,
    'he' => 2,
    _ => 0,
  }];
}
