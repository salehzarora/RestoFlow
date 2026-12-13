import 'package:restoflow_l10n/restoflow_l10n.dart';

extension OrderNoteCopy on AppLocalizations {
  String get orderNoteButton => switch (localeName.split('_').first) {
    'ar' => 'ملاحظة الطلب',
    'he' => 'הערה להזמנה',
    _ => 'Order note',
  };

  String get orderNoteTitle => switch (localeName.split('_').first) {
    'ar' => 'ملاحظة للطلب كاملًا',
    'he' => 'הערה לכל ההזמנה',
    _ => 'Note for the whole order',
  };

  String receiptOrderNote(String note) => '$kdsNoteLabel: $note';

  String get orderNotePrintHint => switch (localeName.split('_').first) {
    'ar' => 'تُطبع على تذكرة المطبخ وإيصال الزبون.',
    'he' => 'ההערה תודפס בכרטיס המטבח ובקבלה של הלקוח.',
    _ => 'Printed on the kitchen ticket and customer receipt.',
  };

  String orderNoteLimitError(int limit) =>
      switch (localeName.split('_').first) {
        'ar' => 'الحد الأقصى $limit حرف',
        'he' => 'עד $limit תווים',
        _ => 'Up to $limit characters',
      };
}
