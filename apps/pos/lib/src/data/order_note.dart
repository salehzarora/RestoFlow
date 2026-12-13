/// The kitchen ticket and per-order read cap the order note at 500 Unicode
/// code points. Never silently truncate a cashier's instructions.
const posOrderNoteLimit = 500;

final _receiptControls = RegExp(
  r'[\u0000-\u001f\u007f-\u009f\u2028-\u202e\u2066-\u2069]+',
);

/// Keep the text printable on one logical line. The receipt renderer wraps
/// long text. Unlike a line note, this belongs to the entire draft.
String? normalizeOrderNote(String? value) {
  final text = value?.replaceAll(_receiptControls, ' ').trim();
  if (text == null || text.isEmpty) return null;
  if (text.runes.length > posOrderNoteLimit) {
    throw const FormatException('Order note too long');
  }
  return text;
}
