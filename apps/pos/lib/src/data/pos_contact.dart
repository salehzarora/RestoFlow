import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'customer_phone.dart';

enum ContactNotice { general, ready, dispatched }

/// A storable customer number is not necessarily routable. Only convert
/// unambiguous local numbers understood by checkout. Preserve explicit country
/// codes. Never derive a number from a name or use the phone's contact book.
String? posContactPhone(String? raw) {
  final number = normalizeCustomerPhone(raw)?.replaceAll(RegExp(r'[ ()-]'), '');
  if (number == null) return null;
  final local = RegExp(r'^0(?:5\d{8}|[23489][2-9]\d{6}|7[2-9][2-9]\d{6})$');
  if (local.hasMatch(number)) return '+972${number.substring(1)}';
  final digits = number.startsWith('+')
      ? number.substring(1)
      : number.startsWith('00')
      ? number.substring(2)
      : number.startsWith('972')
      ? number
      : '';
  if (!RegExp(r'^[1-9][0-9]{7,14}$').hasMatch(digits)) return null;
  if (digits.startsWith('972') && !local.hasMatch('0${digits.substring(3)}'))
    return null;
  return '+$digits';
}

class PosContactSettings {
  const PosContactSettings({
    required this.enabled,
    required this.language,
    required this.general,
    required this.ready,
    required this.dispatched,
    required this.manualPickup,
    this.preMigration = false,
  });
  final bool enabled, manualPickup, preMigration;
  final String language, general, ready, dispatched;

  static PosContactSettings? decode(Object? raw, String branchId) {
    if (raw is! Map ||
        raw['branch_id'] != branchId ||
        branchId.isEmpty ||
        raw['enabled'] is! bool ||
        raw['manual_pickup'] is! bool ||
        !const {'ar', 'en', 'he'}.contains(raw['language']))
      return null;
    for (final key in [
      'contact_template',
      'ready_template',
      'dispatched_template',
    ]) {
      final field = raw[key];
      if (field is! String || !validPosContactTemplate(field)) return null;
    }
    return PosContactSettings(
      enabled: raw['enabled'] as bool,
      language: raw['language'] as String,
      general: raw['contact_template'] as String,
      ready: raw['ready_template'] as String,
      dispatched: raw['dispatched_template'] as String,
      manualPickup: raw['manual_pickup'] as bool,
    );
  }

  String message(
    ContactNotice notice, {
    required String customer,
    required String restaurant,
    required String order,
  }) {
    final (override, kind) = switch (notice) {
      ContactNotice.general => (general, PosContactMessage.contact),
      ContactNotice.ready => (ready, PosContactMessage.ready),
      ContactNotice.dispatched => (dispatched, PosContactMessage.dispatched),
    };
    final template = override.trim().isEmpty
        ? defaultPosContactTemplate(kind, language)
        : override.trim();
    return renderPosContactTemplate(
      template,
      customer: customer,
      restaurant: restaurant.trim().isEmpty
          ? switch (language) {
              'en' => 'the restaurant',
              'he' => 'מסעדה',
              _ => 'المطعم',
            }
          : restaurant,
      order: order,
    );
  }
}

/// No storage, analytics, automatic sending or retry queue.
class ContactPreview {
  const ContactPreview({
    required this.phone,
    required this.customer,
    required this.enabled,
    required this.message,
    this.orderCode,
    this.manualReady,
    this.manualDispatch,
    this.language = 'ar',
  });
  final String? phone, orderCode, manualReady, manualDispatch;
  final String customer, message, language;
  final bool enabled;
  bool sameAs(ContactPreview other) =>
      phone == other.phone &&
      customer == other.customer &&
      enabled == other.enabled &&
      message == other.message &&
      orderCode == other.orderCode &&
      manualReady == other.manualReady &&
      manualDispatch == other.manualDispatch &&
      language == other.language;
}
