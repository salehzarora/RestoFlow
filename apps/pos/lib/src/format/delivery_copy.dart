import 'package:restoflow_l10n/restoflow_l10n.dart';

/// Localized POS-only delivery copy. Kitchen labels use the existing shared
/// translation for the delivery service.
extension DeliveryCopy on AppLocalizations {
  String _choose(String ar, String he, String en) =>
      switch (localeName.split('_').first) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };

  String get deliveryLabel => menuCategoryIconName('delivery');
  String get deliveryTaxInclusive => _choose(
    'الأسعار شاملة الضريبة',
    'המחירים כוללים מס',
    'Prices include tax',
  );
  String deliveryFixedFee(String fee) => _choose(
    'الخصم على الأصناف فقط. رسوم التوصيل ثابتة ($fee).',
    'ההנחה חלה רק על המנות. דמי המשלוח קבועים ($fee).',
    'Discount applies to food only. Delivery fee stays $fee.',
  );
  String get deliveryHandoff =>
      _choose('استُلم من المطبخ', 'נאסף מהמטבח', 'Collected from kitchen');
  String get deliveryFee =>
      _choose('رسوم التوصيل', 'דמי משלוח', 'Delivery fee');
  String get deliveryAddress =>
      _choose('عنوان التوصيل', 'כתובת למשלוח', 'Delivery address');
  String get deliveryNotes =>
      _choose('تعليمات التوصيل', 'הוראות משלוח', 'Delivery instructions');
  String get deliveryLoadingError => _choose(
    'تعذّر تحديث التوصيل. حدّث التفاصيل قبل المتابعة.',
    'עדכון המשלוח נכשל. יש לרענן לפני המשך.',
    'Could not update delivery. Refresh before continuing.',
  );
  String get deliveryRefresh =>
      _choose('تحديث التوصيل', 'רענון המשלוח', 'Refresh delivery');
  String deliveryEta(int prep, int transit) {
    final total = prep + transit;
    return _choose(
      'وصول متوقّع خلال $total دقيقة (تحضير $prep + توصيل $transit)',
      'הגעה תוך $total דקות (הכנה $prep + משלוח $transit)',
      'Arrival in $total min ($prep prep + $transit delivery)',
    );
  }

  String deliveryPhase(String phase) => switch (phase) {
    'preparing' => _choose('قيد التحضير', 'בהכנה', 'Preparing'),
    'ready' => _choose('جاهز للتوصيل', 'מוכן למשלוח', 'Ready for delivery'),
    'out_for_delivery' => _choose(
      'خرج للتوصيل',
      'בדרך ללקוח',
      'Out for delivery',
    ),
    'delivered' => _choose('تم التوصيل', 'נמסר', 'Delivered'),
    'failed' => _choose('تعذّر التوصيل', 'המשלוח נכשל', 'Delivery failed'),
    _ => deliveryLabel,
  };
  String deliveryConfirm(String phase) {
    final next = deliveryPhase(phase);
    return _choose(
      'تأكيد تغيير الحالة إلى «$next»؟ هذا لا يغيّر حالة الدفع.',
      'לאשר מעבר למצב ״$next״? מצב התשלום לא ישתנה.',
      'Change status to “$next”? This does not change payment status.',
    );
  }

  String get deliveryDriver =>
      _choose('تسليم للسائق', 'מסירה לשליח', 'Driver handoff');
  String get deliveryCollect =>
      _choose('المطلوب تحصيله', 'לגבייה', 'To collect');
}
