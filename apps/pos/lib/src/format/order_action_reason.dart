import 'package:restoflow_l10n/restoflow_l10n.dart';

/// The void and discount RPCs store non-empty audit text. An omitted cashier
/// note is recorded explicitly in the language of the POS that sent it.
String orderActionReason(String input, AppLocalizations l10n) {
  final note = input.trim();
  return note.isEmpty ? l10n.posReasonNotProvided : note;
}
