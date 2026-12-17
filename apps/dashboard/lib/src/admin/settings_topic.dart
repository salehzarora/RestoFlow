import 'package:flutter/material.dart';

typedef _Label = (String, String, String);

extension _Translate on _Label {
  String inLanguage(String code) => switch (code) {
    'ar' => $1,
    'he' => $2,
    _ => $3,
  };
}

enum SettingsGroup {
  orders(
    Icons.shopping_bag_outlined,
    ('طلبات الموقع', 'הזמנות מהאתר', 'Online orders'),
    (
      'الاستلام والتوصيل والساعات',
      'איסוף, משלוחים ושעות פעילות',
      'Pickup, delivery and hours',
    ),
  ),
  site(
    Icons.web_outlined,
    ('الموقع والمنيو', 'האתר והתפריט', 'Website and menu'),
    (
      'الرابط والتصميم والمحتوى',
      'קישור, עיצוב ותוכן',
      'Link, appearance and content',
    ),
  ),
  alerts(
    Icons.notifications_none_outlined,
    ('التنبيهات وواتساب', 'התראות ו־WhatsApp', 'Alerts and WhatsApp'),
    (
      'الرنّة ورسائل الزبائن',
      'צלצול והודעות ללקוחות',
      'Ringing and customer messages',
    ),
  ),
  pos(
    Icons.point_of_sale_outlined,
    ('الكاشير والمطبخ', 'קופה ומטבח', 'POS and kitchen'),
    (
      'تعديل الطلبات والوردية',
      'עריכת הזמנות ומשמרות',
      'Order editing and shifts',
    ),
  ),
  printing(
    Icons.print_outlined,
    ('الطباعة والإيصالات', 'הדפסה וקבלות', 'Printing and receipts'),
    ('الطباعة وشعار الإيصال', 'הדפסה ולוגו הקבלה', 'Order printing and logo'),
  ),
  business(
    Icons.store_outlined,
    ('المطعم والفرع', 'מסעדה וסניף', 'Restaurant and branch'),
    (
      'الأسماء والتوقيت والعملة',
      'שמות, אזור זמן ומטבע',
      'Names, timezone and currency',
    ),
  );

  const SettingsGroup(this.icon, this.title, this.hint);
  final IconData icon;
  final _Label title;
  final _Label hint;
}

enum SettingsScope { branch, restaurant, site, account }

/// A destination is offered only when its actual editor is available.
/// Search uses these local labels, never a restaurant's data or drafts.
enum SettingsTopic {
  orders(
    SettingsGroup.orders,
    Icons.shopping_basket_outlined,
    SettingsScope.branch,
    ('استقبال طلبات الموقع', 'קבלת הזמנות מהאתר', 'Accept online orders'),
    (
      'السماح للزبائن بإرسال طلبات جديدة',
      'לאפשר ללקוחות לשלוח הזמנות חדשות',
      'Allow customers to place new orders',
    ),
  ),
  hours(
    SettingsGroup.orders,
    Icons.calendar_month_outlined,
    SettingsScope.site,
    ('أيام وساعات العمل', 'ימי ושעות פעילות', 'Opening hours'),
    (
      'الجدول الأسبوعي والعطل والتواريخ الخاصة',
      'לוח שבועי, חגים ותאריכים מיוחדים',
      'Weekdays, holidays and special dates',
    ),
    'ساعات العمل التوفر ايام دوام فتح اغلاق وقت schedule availability',
  ),
  pickup(
    SettingsGroup.orders,
    Icons.storefront_outlined,
    SettingsScope.site,
    ('الاستلام من المطعم', 'איסוף מהמסעדה', 'Pickup'),
    (
      'استلام الطلب من فرع الموقع',
      'איסוף מהסניף המקושר לאתר',
      'Collection at the linked branch',
    ),
    'تيك اواي استلام ذاتي takeout',
  ),
  delivery(
    SettingsGroup.orders,
    Icons.delivery_dining_outlined,
    SettingsScope.branch,
    ('التوصيل', 'משלוחים', 'Delivery'),
    (
      'المناطق والأجرة والحد الأدنى والساعات',
      'אזורים, מחיר, מינימום ושעות',
      'Zones, fees, minimum order and hours',
    ),
    'دليفري سعر التوصيل شحن رسوم مجاني',
  ),
  pause(
    SettingsGroup.orders,
    Icons.pause_circle_outline,
    SettingsScope.site,
    ('إيقاف مؤقت', 'השהיה זמנית', 'Pause orders'),
    (
      'تعليق الاستلام والتوصيل ووقت الاستئناف',
      'השהיית איסוף ומשלוחים ומועד החידוש',
      'Pause pickup and delivery until a chosen time',
    ),
    'استراحة اغلاق مؤقت',
  ),
  link(
    SettingsGroup.site,
    Icons.link,
    SettingsScope.site,
    ('رابط الموقع والنشر', 'קישור ופרסום', 'Site link and publishing'),
    (
      'مشاركة المنيو والفرع المرتبط بالموقع',
      'שיתוף התפריט וקישור הסניף',
      'Share the menu and link the serving branch',
    ),
    'رابط الزبائن نشر slug url',
  ),
  identity(
    SettingsGroup.site,
    Icons.contact_page_outlined,
    SettingsScope.site,
    ('بيانات الموقع', 'פרטי האתר', 'Public details'),
    (
      'الاسم والعنوان ورقم الهاتف للزبائن',
      'שם, כתובת וטלפון ללקוחות',
      'Public name, address and phone number',
    ),
    'بيانات المتجر المدينة الشعار النصي',
  ),
  welcome(
    SettingsGroup.site,
    Icons.waving_hand_outlined,
    SettingsScope.site,
    ('صفحة الترحيب', 'עמוד פתיחה', 'Welcome page'),
    (
      'العنوان والنص والصورة أو الفيديو',
      'כותרת, טקסט, תמונה או סרטון',
      'Heading, text, image or video',
    ),
    'واجهة المتجر',
  ),
  colors(
    SettingsGroup.site,
    Icons.palette_outlined,
    SettingsScope.site,
    ('ألوان الموقع', 'צבעי האתר', 'Website colors'),
    (
      'الخلفية والأزرار والنصوص والخط والحركة',
      'רקע, כפתורים, טקסט, גופן ותנועה',
      'Background, buttons, text, font and motion',
    ),
    'لون الالوان مظهر الموقع مظهر النصوص تخطيط البحث سمة داكن فاتح theme colours appearance search',
  ),
  banner(
    SettingsGroup.site,
    Icons.panorama_outlined,
    SettingsScope.site,
    ('بانر المنيو والخلفية', 'באנר ורקע התפריט', 'Banner and menu background'),
    (
      'الهاتف والكمبيوتر ومشهد المنيو',
      'טלפון, מחשב ורקע התפריט',
      'Phone, desktop and menu scene',
    ),
    'غلاف مقدمة التعتيم',
  ),
  content(
    SettingsGroup.site,
    Icons.campaign_outlined,
    SettingsScope.site,
    ('الإعلانات والعروض', 'פרסומים ומבצעים', 'Announcements and offers'),
    (
      'قصة المطعم والمحتوى والوجبة البارزة',
      'סיפור המסעדה, תוכן ומנה מובילה',
      'Restaurant story, content and featured dish',
    ),
    'مقاطع عروض',
  ),
  featured(
    SettingsGroup.site,
    Icons.star_outline,
    SettingsScope.site,
    ('اختيارات المطبخ', 'בחירות המטבח', 'Kitchen picks'),
    (
      'المنتجات المميزة وعرض الأقسام والأصناف',
      'מנות נבחרות ותצוגת קטגוריות ופריטים',
      'Featured items, categories and product display',
    ),
  ),
  media(
    SettingsGroup.site,
    Icons.add_photo_alternate_outlined,
    SettingsScope.site,
    ('رفع صور الموقع', 'העלאת תמונות לאתר', 'Website images'),
    (
      'الشعار والترحيب والبانر وخلفية المنيو',
      'לוגו, פתיחה, באנר ורקע התפריט',
      'Logo, welcome, banner and background',
    ),
    'مكتبة الصور الوسائط صورة لوجو فيديو شعار الموقع media upload',
  ),
  privacy(
    SettingsGroup.site,
    Icons.policy_outlined,
    SettingsScope.restaurant,
    ('خصوصية المنيو', 'פרטיות התפריט', 'Menu privacy'),
    (
      'موافقة الظهور في محركات البحث مستقبلًا',
      'הסכמה להצגה עתידית במנועי חיפוש',
      'Consent to future search engine indexing',
    ),
    'جوجل فهرسة متقدم מתקדם advanced seo google',
  ),
  alerts(
    SettingsGroup.alerts,
    Icons.notifications_active_outlined,
    SettingsScope.branch,
    ('إشعارات الكاشير', 'התראות בקופה', 'POS notifications'),
    (
      'السماح بتنبيهات طلبات الموقع لهذا الفرع',
      'מתן הרשאה להתראות הזמנה בסניף',
      'Allow online order alerts for this branch',
    ),
    'تنبيهات خلفية جرس',
  ),
  ring(
    SettingsGroup.alerts,
    Icons.alarm_outlined,
    SettingsScope.branch,
    ('مدة الرنّة', 'משך הצלצול', 'Alert duration'),
    (
      'مؤقتة أو طوال المناوبة أو مستمرة على الجهاز',
      'זמני, לכל המשמרת או קבוע במכשיר',
      'Temporary, shift or continuous device ringing',
    ),
    'رنة رنين تنبيهات المناوبة',
  ),
  whatsapp(
    SettingsGroup.alerts,
    Icons.chat_bubble_outline,
    SettingsScope.branch,
    ('رسائل واتساب', 'הודעות WhatsApp', 'WhatsApp messages'),
    (
      'لغة الرسائل ونصوص حالات الطلب',
      'שפה ותבניות לפי מצב ההזמנה',
      'Language and order status templates',
    ),
    'واتس اب الواتساب رسالة الزبون جاهز خرج مع الموصل',
  ),
  workflow(
    SettingsGroup.pos,
    Icons.soup_kitchen_outlined,
    SettingsScope.branch,
    ('سير عمل المطبخ', 'תהליך עבודה במטבח', 'Kitchen workflow'),
    (
      'شاشة مطبخ أو طابعة فقط',
      'מסך מטבח או מדפסת בלבד',
      'Kitchen display or printer only',
    ),
    'kds',
  ),
  editing(
    SettingsGroup.pos,
    Icons.edit_note,
    SettingsScope.branch,
    ('تعديل الطلبات', 'עריכת הזמנות', 'Order editing'),
    (
      'الطلبات المُرسلة للمطبخ وصلاحية الحذف',
      'הזמנות שנשלחו למטבח והרשאות הסרה',
      'Sent orders and removal permissions',
    ),
    'جاهز مدير',
  ),
  shift(
    SettingsGroup.pos,
    Icons.payments_outlined,
    SettingsScope.branch,
    ('إغلاق الوردية', 'סגירת משמרת', 'Shift close'),
    (
      'عدّ النقد وتسوية الصندوق',
      'ספירת מזומן והתאמת קופה',
      'Cash count and till reconciliation',
    ),
    'مناوبة كاش',
  ),
  notes(
    SettingsGroup.pos,
    Icons.note_alt_outlined,
    SettingsScope.restaurant,
    ('ملاحظات سريعة', 'הערות מהירות', 'Quick notes'),
    (
      'اختصارات لملاحظات الأصناف في الكاشير',
      'קיצורי דרך להערות פריט בקופה',
      'Shortcuts for item notes on the POS',
    ),
  ),
  printing(
    SettingsGroup.printing,
    Icons.print_outlined,
    SettingsScope.branch,
    ('طباعة طلبات الموقع', 'הדפסת הזמנות מהאתר', 'Print online orders'),
    (
      'السماح بالطباعة عند قبول طلب جديد',
      'הדפסה עם אישור הזמנה חדשה',
      'Allow printing on acceptance',
    ),
  ),
  logo(
    SettingsGroup.printing,
    Icons.receipt_long_outlined,
    SettingsScope.restaurant,
    ('رفع شعار الإيصال', 'העלאת לוגו לקבלה', 'Receipt logo'),
    (
      'معاينة الشعار المطبوع على إيصال الزبون',
      'תצוגה מקדימה של הלוגו על הקבלה',
      'Preview the printed logo on customer receipts',
    ),
    'لوجو فاتورة صورة شعار الايصال',
  ),
  restaurant(
    SettingsGroup.business,
    Icons.store_mall_directory_outlined,
    SettingsScope.restaurant,
    ('اسم المطعم الداخلي', 'שם המסעדה הפנימי', 'Restaurant name'),
    (
      'الاسم في الإدارة وأجهزة المطعم',
      'שם בניהול ובמכשירי המסעדה',
      'Name used in the dashboard and on devices',
    ),
  ),
  branch(
    SettingsGroup.business,
    Icons.place_outlined,
    SettingsScope.branch,
    ('بيانات الفرع', 'פרטי הסניף', 'Branch details'),
    ('الاسم والمنطقة الزمنية', 'שם ואזור זמן', 'Name and timezone'),
    'توقيت اسم الفرع',
  ),
  currency(
    SettingsGroup.business,
    Icons.currency_exchange,
    SettingsScope.restaurant,
    ('عملة المطعم', 'מטבע המסעדה', 'Operating currency'),
    (
      'عملة المنيو والطلبات الجديدة',
      'המטבע לתפריט ולהזמנות חדשות',
      'Currency for the menu and new orders',
    ),
    'شيكل ILS',
  ),
  workspace(
    SettingsGroup.business,
    Icons.badge_outlined,
    SettingsScope.account,
    ('مساحة العمل', 'סביבת עבודה', 'Workspace'),
    (
      'المؤسسة والمطعم والفرع والصلاحية',
      'ארגון, מסעדה, סניף ותפקיד',
      'Organization, restaurant, branch and role',
    ),
  );

  const SettingsTopic(
    this.group,
    this.icon,
    this.scope,
    this.title,
    this.hint, [
    this.aliases = '',
  ]);
  final SettingsGroup group;
  final IconData icon;
  final SettingsScope scope;
  final _Label title;
  final _Label hint;
  final String aliases;

  /// These shortcuts select different starting tabs in the same site editor.
  bool get opensSiteMedia =>
      this == SettingsTopic.media ||
      this == SettingsTopic.welcome ||
      this == SettingsTopic.banner;

  bool matches(String query) {
    String normalize(String value) => value
        .toLowerCase()
        .replaceAll(RegExp('[ً-ْـ]'), '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ال', '');
    String words(_Label label) => [label.$1, label.$2, label.$3].join(' ');
    final haystack = normalize(
      [words(group.title), words(title), words(hint), aliases].join(' '),
    );
    return normalize(query).split(RegExp(r'\s+')).every(haystack.contains);
  }
}

class SettingsCopy {
  SettingsCopy(BuildContext context)
    : code = Localizations.localeOf(context).languageCode;
  final String code;
  String label(_Label words) => words.inLanguage(code);
  String scope(SettingsScope value) => label(switch (value) {
    SettingsScope.site => ('الموقع العام', 'האתר הציבורי', 'Website'),
    SettingsScope.branch => ('الفرع', 'סניף', 'Branch'),
    SettingsScope.restaurant => ('كل المطعم', 'כל המסעדה', 'Restaurant'),
    SettingsScope.account => ('الحساب', 'חשבון', 'Account'),
  });
  String get platformOwner =>
      label(('مالك المنصة', 'בעל הפלטפורמה', 'Platform owner'));
  String get ownerSession => label((
    'تتجدد الجلسة أثناء الاستخدام',
    'ההפעלה מתחדשת בזמן פעילות',
    'Renews while active',
  ));
  String get viewingSettings =>
      label(('للعرض فقط', 'לצפייה בלבד', 'View only'));
  String get editSettings =>
      label(('تفعيل التعديل', 'הפעלת עריכה', 'Enable editing'));
  String get lockSettings =>
      label(('إنهاء التعديل', 'סיום עריכה', 'Finish editing'));
  String get editingSettings =>
      label(('التعديل مفعّل', 'עריכה פעילה', 'Editing enabled'));
  String get staffProtection => label((
    'يمكنك إضافة كاشير أو موظف مطبخ. تبقى الصلاحيات المالية وإنشاء المدير وتغيير رمز المدير أو الكاشير بصلاحيات مالية بيد المطعم.',
    'אפשר להוסיף קופאים ועובדי מטבח. רק המסעדה יכולה להעניק הרשאות כספיות, ליצור מנהלים או לשנות קוד של מנהל או קופאי בעל הרשאות כספיות.',
    'You can add cashiers and kitchen staff. Only the restaurant can grant financial permissions, add managers, or change PINs for managers and cashiers with financial permissions.',
  ));
  String get checkEditFailed => label((
    'تعذّر تأكيد الصلاحية. التعديل مقفل هنا.',
    'אימות ההרשאה נכשל. העריכה נעולה כאן.',
    'Could not verify permission. Editing is locked here.',
  ));
  String get mediaTabsHint => label((
    'عدّل الصور والترحيب من التبويبات.',
    'ערכו תמונות ופתיח בכרטיסיות.',
    'Edit images and the welcome page in the tabs.',
  ));
  String get search => label((
    'ابحث عن إعداد أو خدمة',
    'חיפוש הגדרה או שירות',
    'Find a setting or service',
  ));
  String get noResults => label((
    'لم نجد إعدادًا بهذا الاسم',
    'לא נמצאה הגדרה בשם זה',
    'No matching settings',
  ));
  String get results =>
      label(('نتائج البحث', 'תוצאות חיפוש', 'Search results'));
  String get groups => label(('كل الأقسام', 'כל הקטגוריות', 'All sections'));
  String get leave => label((
    'عندك تعديلات غير محفوظة',
    'יש שינויים שלא נשמרו',
    'Unsaved changes',
  ));
  String get discard =>
      label(('تجاهل التعديلات', 'ויתור על השינויים', 'Discard changes'));
  String get stay => label(('متابعة التعديل', 'המשך עריכה', 'Keep editing'));
  String get busy => label((
    'انتظر انتهاء الحفظ',
    'יש להמתין לסיום השמירה',
    'Please wait for the save to finish',
  ));
  String get uncertain => label((
    'نتيجة الحفظ غير مؤكدة. تحقق منها قبل المغادرة.',
    'השמירה טרם אושרה. כדאי לבדוק אותה לפני היציאה.',
    'Save not confirmed. Check its status before leaving.',
  ));
  String get failed => label((
    'تعذّر تحميل بيانات الإعدادات الحالية',
    'טעינת ההגדרות נכשלה',
    'Could not load current settings',
  ));
}
