/// The Dashboard preview and POS must agree, including when the owner resets
/// an override. Message language is a branch choice, independent of staff UI.
enum PosContactMessage { contact, ready, dispatched }

String defaultPosContactTemplate(
  PosContactMessage kind,
  String language,
) => switch ((language, kind)) {
  ('he', PosContactMessage.ready) =>
    'שלום {customer}, ההזמנה שלך {order} מוכנה לאיסוף ב{restaurant}. בתיאבון!',
  ('he', PosContactMessage.dispatched) =>
    'שלום {customer}, ההזמנה שלך {order} מ{restaurant} יצאה עם השליח ובדרך אליך.',
  ('he', _) =>
    'שלום {customer}, כאן {restaurant}. רצינו לדבר איתך בקשר להזמנה {order}.',
  ('en', PosContactMessage.ready) =>
    'Hi {customer}, your order {order} is ready for pickup at {restaurant}. Enjoy!',
  ('en', PosContactMessage.dispatched) =>
    'Hi {customer}, your order {order} from {restaurant} is on its way with the driver.',
  ('en', _) =>
    'Hi {customer}, this is {restaurant}. We’re getting in touch about your order {order}.',
  (_, PosContactMessage.ready) =>
    'أهلًا {customer}، طلبك رقم {order} جاهز للاستلام من {restaurant}. صحتين وعافية!',
  (_, PosContactMessage.dispatched) =>
    'أهلًا {customer}، طلبك رقم {order} من {restaurant} طلع مع الموصّل وهو بالطريق إليك.',
  (_, _) =>
    'أهلًا {customer}، معك {restaurant}. بنتواصل معك بخصوص طلبك رقم {order}.',
};

final _variable = RegExp(r'\{(customer|restaurant|order)\}');
final _unsupported = RegExp(
  r'[{}\x00-\x09\x0b-\x1f\x7f\u202a-\u202e\u2066-\u2069]',
);

bool validPosContactTemplate(String value) =>
    value.runes.length <= 500 &&
    !_unsupported.hasMatch(value.replaceAll(_variable, ''));

/// Replace only the owner's tokens, once. Text in a name never becomes
/// another token, a second line, or a direction override.
String renderPosContactTemplate(
  String template, {
  required String customer,
  required String restaurant,
  required String order,
}) {
  if (!validPosContactTemplate(template)) return '';
  String name(String s) =>
      s.replaceAll(_unsupported, '').replaceAll(RegExp(r'\s+'), ' ').trim();
  final values = {
    'customer': name(customer),
    'restaurant': name(restaurant),
    'order': name(order),
  };
  return template
      .replaceAllMapped(_variable, (m) => values[m.group(1)]!)
      .replaceAllMapped(RegExp(r' +([،,.!?])'), (m) => m[1]!)
      .trim();
}
