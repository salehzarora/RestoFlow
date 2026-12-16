import 'package:flutter/widgets.dart';

import '../data/menu_catalog.dart';

extension MenuWorkspaceLabels on BuildContext {
  String menuText(String ar, String he, String en) =>
      switch (Localizations.localeOf(this).languageCode) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };
  String get libraryTitle =>
      menuText('مكتبة الإضافات', 'ספריית תוספות', 'Add-on library');
  String get reviewTitle => menuText('تحتاج مراجعة', 'לבדיקה', 'Needs review');
  String get bulkTitle => menuText('تعديل جماعي', 'עריכה מרובה', 'Bulk edit');
  String get duplicateTitle =>
      menuText('نسخ كمسودة', 'שכפול כטיוטה', 'Duplicate as draft');
  String get allSections =>
      menuText('كل الأقسام', 'כל הקטגוריות', 'All categories');
  String get searchMenu => menuText(
    'ابحث عن وجبة، قسم أو إضافة',
    'חיפוש מנה, קטגוריה או תוספת',
    'Search dishes, categories or add-ons',
  );
  String findingLabel(MenuFinding issue) => switch (issue) {
    MenuFinding.missingPhoto => menuText(
      'بدون صورة أصلية',
      'חסרה תמונה מקורית',
      'Missing original image',
    ),
    MenuFinding.duplicate => menuText('اسم مكرر', 'שם כפול', 'Repeated name'),
    MenuFinding.hiddenCategory => menuText(
      'الصنف نشط والقسم مغلق',
      'מנה פעילה בקטגוריה לא פעילה',
      'Active item in inactive category',
    ),
    MenuFinding.insufficient => menuText(
      'الخيارات المتاحة لا تكفي للطلب',
      'אין מספיק אפשרויות להזמנה',
      'Not enough choices to order',
    ),
    MenuFinding.empty => menuText(
      'مجموعة فارغة قد تمنع البيع',
      'קבוצה ריקה עלולה למנוע הזמנה',
      'Empty group may prevent ordering',
    ),
    MenuFinding.contradictory => menuText(
      'راجع قاعدة الاختيار',
      'בדקו את כללי הבחירה',
      'Check selection rules',
    ),
    MenuFinding.negative => menuText(
      'خيار بسعر سالب لا يظهر بالموقع',
      'אפשרות במחיר שלילי מוסתרת באתר',
      'Negative price option hidden online',
    ),
    MenuFinding.webLimit => menuText(
      'يتجاوز حد الموقع البالغ ٢٠',
      'מעבר למגבלת האתר של 20',
      'Exceeds website limit of 20',
    ),
  };
}
