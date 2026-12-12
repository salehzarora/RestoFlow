import 'package:restoflow_l10n/restoflow_l10n.dart';

String deliveryFeeLabel(AppLocalizations l10n) =>
    switch (l10n.localeName.split('_').first) {
      'ar' => 'أجرة التوصيل',
      'he' => 'דמי משלוח',
      _ => 'Delivery fee',
    };
String deliveryLabel(AppLocalizations l10n) =>
    l10n.menuCategoryIconName('delivery');
String separateFeeLabel(AppLocalizations l10n) =>
    switch (l10n.localeName.split('_').first) {
      'ar' => 'أجور التوصيل خارج المبيعات',
      'he' => 'דמי משלוח מחוץ למכירות',
      _ => 'Delivery fees excluded from sales',
    };
String deliveryInvoicesLabel(AppLocalizations l10n) =>
    switch (l10n.localeName.split('_').first) {
      'ar' => 'مجموع الفواتير مع التوصيل',
      'he' => 'סך החשבוניות כולל משלוח',
      _ => 'Order totals including delivery',
    };
