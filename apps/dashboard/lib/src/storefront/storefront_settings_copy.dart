import 'package:restoflow_l10n/restoflow_l10n.dart';

/// Local organization/help copy; no server or shared localization changes.
String storefrontSettingsCopy(AppLocalizations l10n, String key) {
  const labels = <String, List<String>>{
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
  return values[switch (l10n.localeName.split('_').first) {
    'ar' => 1,
    'he' => 2,
    _ => 0,
  }];
}
