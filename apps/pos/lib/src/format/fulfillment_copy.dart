import 'package:restoflow_l10n/restoflow_l10n.dart';

extension FulfillmentCopy on AppLocalizations {
  String _tr(String ar, String he, String en) =>
      switch (localeName.split('_').first) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };
  String get sitePending => _tr('بانتظار القبول', 'ממתינות לאישור', 'Pending');
  String get siteAccepted => _tr('المقبولة', 'הזמנות שאושרו', 'Accepted');
  String get noAccepted => _tr(
    'لا توجد طلبات موقع بانتظار التجهيز أو التسليم',
    'אין הזמנות מהאתר שממתינות להכנה או למסירה',
    'No website orders awaiting preparation or handoff',
  );
  String get acceptedError => _tr(
    'تعذّر تحميل الطلبات المقبولة. اضغط تحديث للمحاولة مجددًا.',
    'טעינת ההזמנות נכשלה. רעננו כדי לנסות שוב.',
    'Could not load accepted orders. Refresh to try again.',
  );
  String get recheckPhase => _tr(
    'تعذّر تأكيد التغيير. راجع الحالة الحالية قبل المحاولة مجددًا.',
    'לא ניתן לאשר את השינוי. בדקו את המצב לפני ניסיון נוסף.',
    'Could not confirm the change. Check the current status before trying again.',
  );
  String get storePickup => _tr('استلام من المحل', 'איסוף עצמי', 'Pickup');
  String get readyForPickup =>
      _tr('جاهز للاستلام', 'מוכן לאיסוף', 'Ready for pickup');
  String get pickedUp =>
      _tr('استلمه الزبون', 'נאסף על ידי הלקוח', 'Collected by customer');
  String get dispatched =>
      _tr('خرج مع الموصّل', 'יצא עם השליח', 'Sent with courier');
  String get departureNotice => _tr(
    'يظهر للتذكير خمس دقائق بعد الخروج',
    'מוצג כתזכורת לחמש דקות לאחר היציאה',
    'Shown for five minutes after dispatch',
  );
  String fulfillmentConfirmation(String action) =>
      '$action · $independentPayment';

  String get independentPayment => _tr(
    'تحديث الحالة لا يسجّل دفعة.',
    'שינוי המצב אינו רושם תשלום.',
    'Changing status does not record payment.',
  );
  String get confirmStatus => _tr('تأكيد', 'אישור', 'Confirm');
}
