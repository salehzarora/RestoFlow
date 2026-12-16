import 'package:flutter/widgets.dart';

/// Labels shared by the item editor and its local order simulator.
class MenuEditorLabels {
  MenuEditorLabels(BuildContext context)
    : _locale = Localizations.localeOf(context).languageCode;

  final String _locale;

  String _t(String ar, String he, String en) => switch (_locale) {
    'ar' => ar,
    'he' => he,
    _ => en,
  };

  String get general => _t('التفاصيل', 'פרטים', 'Details');
  String get price => _t('السعر', 'מחיר', 'Price');
  String get images => _t('الصور', 'תמונות', 'Photos');
  String get extras => _t('الخيارات', 'אפשרויות', 'Options');
  String get copy => _t('النسخ', 'העתקה', 'Copy');
  String get kitchen => _t('المطبخ', 'מטבח', 'Kitchen');
  String get sections => _t('أقسام الصنف', 'חלקי הפריט', 'Item sections');
  String get preview => _t('معاينة الزبون', 'תצוגת הלקוח', 'Customer preview');
  String get websiteLimit => _t(
    'الموقع يسمح بـ20 خيارًا مختلفًا لكل صنف.',
    'באתר ניתן לבחור עד 20 אפשרויות שונות למנה.',
    'The website allows 20 distinct choices per item.',
  );
  String get previewNote => _t(
    'جرّب تسعير الموقع دون إرسال طلب. الصورة المعروضة هي الأصلية.',
    'הדמיית מחירי האתר ללא שליחת הזמנה. מוצגת תמונת המקור.',
    'Test website prices without placing an order. The photo is the original.',
  );
  String get newName => _t('اسم الصنف', 'שם הפריט', 'Item name');
  String get amount => _t('سعر الوحدة', 'מחיר ליחידה', 'Price per item');
  String get reset => _t('إعادة الاختيار', 'איפוס הבחירה', 'Clear choices');
  String get invalidPrice =>
      _t('تحقق من السعر', 'בדקו את המחיר', 'Check the price');
  String get unavailable =>
      _t('غير متاح للطلب', 'לא זמין להזמנה', 'Unavailable for ordering');
  String get requiredOne =>
      _t('اختيار واحد إلزامي', 'חובה לבחור אפשרות אחת', 'Choose exactly one');
  String get optional => _t('اختياري', 'רשות', 'Optional');
  String minimum(int n) =>
      _t('اختر $n على الأقل', 'בחרו לפחות $n', 'Choose at least $n');
  String maximum(int n) =>
      _t('حتى $n أنواع', 'עד $n סוגים', 'Up to $n choices');
  String perChoice(int n) =>
      _t('حتى $n من كل نوع', 'עד $n מכל סוג', 'Up to $n each');
  String get noChoices =>
      _t('لا توجد خيارات متاحة', 'אין אפשרויות זמינות', 'No available options');
  String cannotOrder(int min, int available) => _t(
    'لن يتمكن الزبون من الطلب. الحد الأدنى $min والمتاح $available.',
    'אי אפשר להזמין. נדרשות לפחות $min בחירות וזמינות $available.',
    'Ordering is blocked. Minimum $min, available $available.',
  );
  String get invalidGroups => _t(
    'راجع الخيارات المطلوبة قبل التفعيل أو احفظ الصنف غير نشط.',
    'בדקו את אפשרויות החובה לפני ההפעלה או שמרו כלא פעיל.',
    'Check required options before activation or save as inactive.',
  );
  String get saveContinue =>
      _t('حفظ ومتابعة', 'שמירה והמשך', 'Save & continue');
  String get saveInactive =>
      _t('حفظ كمسودة غير نشطة', 'שמירה כטיוטה לא פעילה', 'Save inactive draft');
  String get moreSave => _t('خيارات الحفظ', 'אפשרויות שמירה', 'Save options');
  String get newHelp => _t(
    'احفظ كمسودة لإضافة الصور والخيارات قبل إتاحة الصنف للزبائن.',
    'שמרו כטיוטה כדי להוסיף תמונות ואפשרויות לפני הפעלת הפריט.',
    'Save a draft to add photos and options before making the item available.',
  );
  String get liveHelp => _t(
    'تُحفظ تغييرات الصور والإضافات من داخل كل قسم مباشرة.',
    'התמונות והאפשרויות נשמרות ישירות בכל חלק.',
    'Photos and options are saved directly in their sections.',
  );
  String get unsaved =>
      _t('تغييرات غير محفوظة', 'שינויים שלא נשמרו', 'Unsaved changes');
  String get leavePrompt => _t(
    'ستفقد التعديلات التي لم تحفظها. الصور والخيارات المحفوظة سابقًا ستبقى كما هي.',
    'שינויים שלא נשמרו יאבדו. תמונות ואפשרויות שכבר נשמרו יישארו.',
    'Unsaved edits will be lost. Photos and options already saved will stay in place.',
  );
  String get stay => _t('متابعة التعديل', 'המשך עריכה', 'Keep editing');
  String get leave => _t('مغادرة المحرر', 'יציאה מהעריכה', 'Leave editor');
  String get retry => _t('متابعة الحفظ', 'המשך שמירה', 'Resume save');
  String get partial => _t(
    'لم يكتمل النسخ. اضغط «متابعة الحفظ» لاستكمال الخطوات المتبقية. المغادرة تُبقي ما حُفظ وتُلغي إمكانية المتابعة من هنا.',
    'ההעתקה לא הושלמה. לחצו על המשך שמירה כדי לסיים. ביציאה מהמסך יישמר מה שכבר הועתק אך לא ניתן יהיה להמשיך מכאן.',
    'Copy interrupted. Resume to finish the remaining steps. Leaving keeps the saved rows and ends this recovery session.',
  );
  String get busyImage => _t(
    'احفظ الصورة المختارة أو ألغها أولًا.',
    'שמרו את התמונה שנבחרה או בטלו אותה תחילה.',
    'Save or cancel the selected image first.',
  );
  String get copiedItem => _t(
    'نسخة جديدة غير نشطة، دون صورة. يمكنك تعديل الاسم والسعر والخيارات قبل الحفظ.',
    'עותק חדש ולא פעיל ללא תמונה. ניתן לערוך את השם, המחיר והאפשרויות לפני השמירה.',
    'New inactive copy without photos. Review the name, price and options before saving.',
  );
  String copyName(String name) =>
      _t('$name (نسخة)', '$name (עותק)', '$name (copy)');
  String get activateHint => _t(
    'بعد إضافة الخيارات، فعّل المجموعة من «تعديل».',
    'לאחר הוספת אפשרויות, הפעילו את הקבוצה דרך עריכה.',
    'After adding choices, activate this group under Edit.',
  );
  String get addSize => _t('إضافة أحجام', 'הוספת גדלים', 'Add sizes');
  String get size => _t('الحجم', 'גודל', 'Size');
  String get emptyOptions => _t(
    'أضف مجموعة مثل الحجم أو الصوص ثم أضف خياراتها وأسعارها.',
    'הוסיפו קבוצה כגון גודל או רוטב ואז את האפשרויות והמחירים שלה.',
    'Add a group like Size or Sauce, then add choices and their prices.',
  );
}
