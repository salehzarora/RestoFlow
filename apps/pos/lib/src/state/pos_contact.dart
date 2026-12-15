import 'dart:async';
import 'package:flutter/services.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart'
    show SyncTransportException;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/online_order_inbox.dart';
import '../data/order_detail_repository.dart';
import '../data/pos_contact.dart';
import 'pos_customer_suggestions.dart';
import 'pos_device_context.dart';
import 'pos_printer_assignments.dart';
import 'pos_session.dart';

typedef ContactRequest = ({
  String? orderId,
  String? phone,
  String? customer,
  ContactNotice notice,
  bool manualPickup,
  bool knownLocal,
});
typedef ContactLoader = Future<ContactPreview?> Function(ContactRequest);

/// Hot-upgrade path for the owner’s pre-migration field APK only. No fallback
/// on permission, network, malformed or disabled responses. A missing RPC
/// never qualifies a web order as manual.
PosContactSettings? contactPreviewDefaults(
  Object error, {
  bool trial = const bool.fromEnvironment('BIZBOT_CONTACT_PREVIEW_DEFAULTS'),
}) {
  if (!trial || error is! SyncTransportException || error.code != 'PGRST202')
    return null;
  return const PosContactSettings(
    enabled: true,
    language: 'ar',
    general: '',
    ready: '',
    dispatched: '',
    manualPickup: false,
    preMigration: true,
  );
}

/// Read on demand and again on a handoff. A previous owner, device or PIN must
/// never supply the recipient, eligibility or text to a new session.
final contactSettingsReaderProvider =
    Provider<Future<PosContactSettings?> Function(String?)>((ref) {
      final scope = ref.watch(posCustomerSuggestionsScopeProvider);
      final session = ref.watch(posSyncSessionProvider);
      final device = ref.watch(posDeviceContextProvider);
      final api = ref.watch(posAuthTransportProvider);
      return (String? orderId) async {
        if (scope == null || api == null || session == null || device == null)
          return null;
        try {
          final raw = await api
              .invoke('pos_contact_settings', {
                'p_pin_session_id': session.pinSessionId,
                'p_device_id': session.deviceId,
                if (orderId != null) 'p_order_id': orderId,
              })
              .timeout(const Duration(seconds: 8));
          return PosContactSettings.decode(raw, device.branchId);
        } on SyncTransportException catch (error) {
          return contactPreviewDefaults(error);
        }
      };
    });

/// The quick action need not fetch settings for every row. Only this affordance
/// is cached; a tap always checks the current branch again.
final _contactAvailable = FutureProvider.autoDispose<bool>((ref) async {
  final load = ref.watch(contactSettingsReaderProvider);
  if (ref.watch(posCustomerSuggestionsScopeProvider) == null) return false;
  final timer = Timer(const Duration(minutes: 2), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  try {
    return (await load(null))?.enabled == true;
  } catch (_) {
    return false;
  }
});
final posWhatsAppEnabledProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(_contactAvailable).asData?.value ?? false,
);

bool contactPhaseMatches(ContactNotice notice, FulfillmentOrder row) =>
    switch (notice) {
      ContactNotice.ready => !row.delivery && row.phase == 'ready',
      ContactNotice.dispatched =>
        row.delivery &&
            row.phase == 'out_for_delivery' &&
            (row.reminderRemaining?.inMilliseconds ?? 0) > 0,
      ContactNotice.general => true,
    };

final posContactLoaderProvider = Provider.autoDispose<ContactLoader>((ref) {
  final scope = ref.watch(posCustomerSuggestionsScopeProvider);
  final settings = ref.watch(contactSettingsReaderProvider);
  final details = ref.watch(orderDetailRepositoryProvider);
  final restaurant = ref.watch(posRestaurantNameProvider);
  final inbox = ref.watch(onlineOrderInboxRepositoryProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  return (request) async {
    if (scope == null || disposed) return null;
    final id = request.orderId;
    final config = await settings(id);
    if (disposed || config == null) return null;
    if (id == null) {
      if (request.notice != ContactNotice.general) return null;
      return ContactPreview(
        phone: posContactPhone(request.phone),
        customer: request.customer?.trim() ?? '',
        enabled: config.enabled,
        message: '',
        language: config.language,
      );
    }
    final order = await details.fetch(id).timeout(const Duration(seconds: 8));
    if (disposed ||
        order.orderId != id ||
        const {'voided', 'cancelled', 'rejected'}.contains(order.status))
      return null;
    final customer = order.customerName?.trim() ?? '';
    final phone = posContactPhone(order.customerPhone);
    final code = order.orderCode.trim();
    if (code.isEmpty ||
        code.length > 24 ||
        code == id ||
        code.contains(RegExp(r'[\r\n]')))
      return null;
    final manual =
        request.manualPickup &&
        (config.manualPickup || (config.preMigration && request.knownLocal)) &&
        order.orderType == 'takeaway' &&
        order.deliveryFeeMinor == null &&
        const {
          'submitted',
          'accepted',
          'preparing',
          'ready',
          'served',
        }.contains(order.status);
    if (request.notice != ContactNotice.general &&
        !(manual && request.notice == ContactNotice.ready)) {
      if (inbox is! FulfillmentRepository) return null;
      final queue = await (inbox as FulfillmentRepository)
          .acceptedOrders()
          .timeout(const Duration(seconds: 8));
      final live = queue.where((o) => o.orderId == id).firstOrNull;
      if (disposed ||
          live == null ||
          !contactPhaseMatches(request.notice, live))
        return null;
    }
    String text(ContactNotice notice) => config.message(
      notice,
      customer: customer,
      restaurant: restaurant ?? '',
      order: code,
    );
    // Manual takeaway choices only change the draft. The web dispatch
    // request above still requires a confirmed, unexpired courier handoff.
    final manualDraft = manual && request.notice == ContactNotice.general;
    return ContactPreview(
      phone: phone,
      customer: customer,
      orderCode: code,
      enabled: config.enabled,
      message: text(request.notice),
      language: config.language,
      manualReady: manualDraft ? text(ContactNotice.ready) : null,
      manualDispatch: manualDraft && config.manualPickup
          ? text(ContactNotice.dispatched)
          : null,
    );
  };
});

enum ContactAction {
  whatsApp,
  whatsAppBusiness,
  dial;

  bool get isChat => switch (this) {
    whatsApp || whatsAppBusiness => true,
    dial => false,
  };
}

typedef ContactLauncher =
    Future<bool> Function(ContactAction action, String phone, String message);
final posContactLauncherProvider = Provider<ContactLauncher>((ref) {
  const channel = MethodChannel('restoflow.pos/customer_contact');
  return (action, phone, message) async {
    if (posContactPhone(phone) != phone) return false;
    try {
      return await channel.invokeMethod<bool>(action.name, {
            'phone': phone,
            if (action.isChat) 'message': message,
          }) ==
          true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  };
});
