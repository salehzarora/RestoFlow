import 'package:restoflow_l10n/restoflow_l10n.dart';

extension PosContactCopy on AppLocalizations {
  String _text(String ar, String he, String en) =>
      switch (localeName.split('_').first) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };

  String get contactTitle =>
      _text('التواصل مع الزبون', 'יצירת קשר עם הלקוח', 'Contact customer');
  String get contactOrder =>
      _text('بخصوص الطلب', 'בקשר להזמנה', 'About the order');
  String get contactConfirm => _text(
    'تأكيد وفتح واتساب',
    'אישור ופתיחת WhatsApp',
    'Confirm & open WhatsApp',
  );
  String get contactChat =>
      _text('فتح واتساب', 'פתיחת WhatsApp', 'Open WhatsApp');
  String get contactRegular =>
      _text('واتساب العادي', 'WhatsApp רגיל', 'WhatsApp');
  String get contactBusiness =>
      _text('واتساب الأعمال', 'WhatsApp Business', 'WhatsApp Business');
  String get contactCall => _text('اتصال', 'חיוג', 'Dial');
  String get contactCopy => _text('نسخ الرقم', 'העתקת המספר', 'Copy number');
  String get contactCopied =>
      _text('تم نسخ الرقم', 'המספר הועתק', 'Number copied');
  String get contactConsent => _text(
    'افتح المحادثة بموافقة الزبون فقط. راجع حساب المطعم والرقم ثم اضغط إرسال داخل واتساب.',
    'יש לפתוח שיחה בהסכמת הלקוח בלבד. יש לבדוק את חשבון העסק והמספר וללחוץ על שליחה ב־WhatsApp.',
    'Only contact customers who agreed. Check the business account and number, then press Send in WhatsApp.',
  );
  String get contactNoPhone => _text(
    'لا يوجد رقم صالح للتواصل. راجع رقم الزبون ورمز الدولة.',
    'אין מספר תקין. יש לבדוק את מספר הלקוח וקידומת המדינה.',
    'Check the customer number and country code before contacting them.',
  );
  String get contactBlocked => _text(
    'تعذّر التحقق من الطلب أو إعدادات الفرع. حدّث البيانات وحاول مجددًا.',
    'לא ניתן לאמת את ההזמנה או את הגדרות הסניף. יש לרענן ולנסות שוב.',
    'Could not verify the order or branch settings. Refresh and retry.',
  );
  String get contactNewData => _text(
    'تغيّرت التفاصيل. راجعها قبل المتابعة.',
    'הפרטים השתנו. יש לבדוק אותם שוב.',
    'Details changed. Review them before continuing.',
  );
  String get contactOff => _text(
    'واتساب غير مفعّل لهذا الفرع.',
    'WhatsApp לא פעיל בסניף הזה.',
    'WhatsApp is disabled at this branch.',
  );
  String get contactNoApp => _text(
    'تعذّر فتح واتساب العادي. تأكد من تثبيته وربطه بحساب المطعم.',
    'פתיחת WhatsApp רגיל נכשלה. יש לבדוק שהיישומון מותקן ומקושר לחשבון העסק.',
    'Could not open WhatsApp. Check the app is installed and linked to the restaurant account.',
  );
  String get contactNoBusiness => _text(
    'تعذّر فتح واتساب الأعمال. تأكد من تثبيته وربطه بحساب المطعم.',
    'פתיחת WhatsApp Business נכשלה. יש לבדוק שהיישומון מותקן ומקושר לחשבון העסק.',
    'Could not open WhatsApp Business. Check the app is installed and linked to the restaurant account.',
  );
  String get contactNoDial => _text(
    'تعذّر فتح الاتصال على هذا الجهاز. يمكنك نسخ الرقم.',
    'לא ניתן לחייג במכשיר הזה. אפשר להעתיק את המספר.',
    'No dialer available. You can copy the number instead.',
  );
  String get contactManualReady =>
      _text('جاهز للاستلام', 'מוכנה לאיסוף', 'Ready for pickup');
  String get contactManualHint => _text(
    'اختر هذه الرسالة بعد التأكد من تجهيز الطلب. تبقى حالة الطلب كما هي.',
    'רק לאחר שההזמנה מוכנה. מצב ההזמנה לא ישתנה.',
    'Choose this only after checking the order is ready. The order status will stay unchanged.',
  );
  String get contactDispatch =>
      _text('خرج مع الموصّل', 'יצאה עם השליח', 'Out for delivery');
  String get contactManualDispatchHint => _text(
    'اخترها بعد تسليم الطلب للموصّل. تبقى حالة الطلب والدفع كما هي.',
    'לבחור רק לאחר מסירת ההזמנה לשליח. מצב ההזמנה והתשלום לא ישתנה.',
    'Choose this after handing the order to the courier. Order and payment status stay unchanged.',
  );
  String get contactRetry => _text('تحديث', 'רענון', 'Refresh');
}
