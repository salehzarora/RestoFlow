import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart'
    show SyncTransportException;

import '../data/online_order_inbox.dart';
import 'pos_session.dart';

/// Public negotiated protocol values. Secrets stay in method-local RPC inputs.
final _id = RegExp(r'^[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');
bool dutyId(Object? value) => value is String && _id.hasMatch(value);
bool dutyHash(Object? value) =>
    value is String && RegExp(r'^[a-f0-9]{64}$').hasMatch(value);
bool dutyFields(Map? value, Set<String> keys) =>
    value != null &&
    value.length == keys.length &&
    value.keys.every(keys.contains);

DateTime? dutyTime(Object? value) {
  if (value is! String) return null;
  final m = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d{1,6})?(?:Z|[+-](?:0\d|1\d|2[0-3]):[0-5]\d)$',
  ).firstMatch(value);
  if (m == null) return null;
  final parts = [for (var i = 1; i <= 6; i++) int.parse(m[i]!)];
  if (parts[1] < 1 ||
      parts[1] > 12 ||
      parts[2] < 1 ||
      parts[2] > DateTime.utc(parts[0], parts[1] + 1, 0).day ||
      parts[3] > 23 ||
      parts[4] > 59 ||
      parts[5] > 59)
    return null;
  return DateTime.tryParse(value)?.toUtc();
}

class ShiftAlertPreview {
  const ShiftAlertPreview._(
    this.consentId,
    this.deviceMode,
    this.scopeId,
    this.revision,
    this.endWire,
    this.end,
    this.serverTime,
  );
  final String consentId;
  final bool deviceMode;
  final String scopeId;
  final String revision;
  final String endWire;
  final DateTime end;
  final DateTime serverTime;

  static ShiftAlertPreview? parse(
    Map? raw, {
    required String consent,
    required bool issued,
    String? currentDeviceId,
  }) {
    final deviceMode = raw?['mode'] == 'device';
    final scope = deviceMode ? 'device_id' : 'shift_id';
    if (!dutyFields(raw, {
      'ok',
      'mode',
      'consent_id',
      scope,
      'policy_revision',
      'authority_expires_at',
      'server_time',
      if (issued) ...{'registration_id', 'generation'},
    }))
      return null;
    final r = raw!;
    final end = dutyTime(r['authority_expires_at']),
        time = dutyTime(r['server_time']);
    if (r['ok'] != true ||
        (!deviceMode && r['mode'] != 'shift') ||
        (deviceMode && r[scope] != currentDeviceId) ||
        !dutyId(consent) ||
        r['consent_id'] != consent ||
        !dutyId(r[scope]) ||
        !dutyId(r['policy_revision']) ||
        end == null ||
        (deviceMode && end != _deviceWireEnd) ||
        time == null ||
        !time.isBefore(end) ||
        issued && (!dutyId(r['registration_id']) || !dutyId(r['generation'])))
      return null;
    return ShiftAlertPreview._(
      consent,
      deviceMode,
      r[scope] as String,
      r['policy_revision'] as String,
      r['authority_expires_at'] as String,
      end,
      time,
    );
  }

  bool matches(ShiftAlertPreview other) =>
      consentId == other.consentId &&
      deviceMode == other.deviceMode &&
      scopeId == other.scopeId &&
      revision == other.revision &&
      end.isAtSameMomentAs(other.end) &&
      !other.serverTime.isBefore(serverTime);
}

enum ShiftAlertPhase { none, pending, active, revoking, expired }

// Device authority is checked against the live pairing on the server. This
// transport sentinel must never become a staff deadline or a date in the UI.
final _deviceWireEnd = DateTime.utc(2099);

class ShiftAlertStatus {
  const ShiftAlertStatus(
    this.phase,
    this.available,
    this.canStartConsent,
    this.end,
    this.remaining,
    this.deviceMode,
    this.lastVerifiedAt,
  );
  final ShiftAlertPhase phase;
  final bool available;
  final bool canStartConsent;
  final DateTime? end;
  final Duration? remaining;
  final bool deviceMode;
  final DateTime? lastVerifiedAt;

  static ShiftAlertStatus? parse(Map? raw) {
    if (raw == null || raw['phase'] is! String) return null;
    final phase = ShiftAlertPhase.values
        .where((v) => v.name == raw['phase'])
        .firstOrNull;
    final active = phase == ShiftAlertPhase.active;
    final deviceMode = raw['device_mode'] == true;
    final verifiedAt = dutyTime(raw['last_verified_at']);
    if (phase == null ||
        deviceMode &&
            (!active && phase != ShiftAlertPhase.pending ||
                raw['opt_in'] != true) ||
        !dutyFields(raw, {
          'phase',
          'available',
          'ready',
          'opt_in',
          'can_start_consent',
          if (deviceMode) 'device_mode',
          if (deviceMode && verifiedAt != null) 'last_verified_at',
          if (active) ...{
            'consent_id',
            'registration_generation',
            'authority_expires_at',
            'remaining_ms',
          },
        }) ||
        raw['available'] is! bool ||
        raw['ready'] is! bool ||
        raw['opt_in'] is! bool ||
        raw['can_start_consent'] is! bool ||
        (raw['can_start_consent'] == true &&
            (raw['available'] != true ||
                active ||
                phase == ShiftAlertPhase.pending)) ||
        raw['ready'] != active ||
        (phase != ShiftAlertPhase.none && raw['available'] != true))
      return null;
    if (!active)
      return ShiftAlertStatus(
        phase,
        raw['available'] as bool,
        raw['can_start_consent'] as bool,
        null,
        null,
        deviceMode,
        verifiedAt,
      );
    final end = dutyTime(raw['authority_expires_at']), ms = raw['remaining_ms'];
    if (raw['opt_in'] != true ||
        !dutyId(raw['consent_id']) ||
        !dutyId(raw['registration_generation']) ||
        end == null ||
        (deviceMode && end != _deviceWireEnd) ||
        ms is! int ||
        ms <= 0 ||
        ms > (deviceMode ? _deviceWireEnd.millisecondsSinceEpoch : 0x7fffffff))
      return null;
    return ShiftAlertStatus(
      phase,
      true,
      false,
      end,
      Duration(milliseconds: ms),
      deviceMode,
      verifiedAt,
    );
  }
}

enum ShiftAlertCall { preview, enroll, enrollDevice }

typedef ShiftAlertRpc =
    Future<Map?> Function(
      ShiftAlertCall call,
      Map<String, dynamic> input,
      bool Function() current,
    );

final shiftAlertRpcProvider = Provider<ShiftAlertRpc>((ref) {
  final transport = ref.watch(posAuthTransportProvider),
      session = ref.watch(posSyncSessionProvider);
  final secrets = ref.watch(onlineOrderInboxSecretStoreProvider);
  var live = true;
  ref.onDispose(() => live = false);
  return (call, input, current) async {
    if (!live ||
        !current() ||
        session == null ||
        transport == null ||
        secrets == null)
      return null;
    final device = await secrets.read();
    if (!live ||
        !current() ||
        device == null ||
        device.deviceId != session.deviceId ||
        device.sessionToken.isEmpty)
      return null;
    final params = <String, dynamic>{
      ...input,
      'p_device_id': session.deviceId,
      'p_pin_session_id': session.pinSessionId,
      'p_device_session_token': device.sessionToken,
    };
    Object? response;
    try {
      response = await transport.invoke(switch (call) {
        ShiftAlertCall.preview => 'pos_preview_cashier_order_alert',
        ShiftAlertCall.enroll => 'pos_register_shift_order_alert',
        ShiftAlertCall.enrollDevice => 'pos_register_device_order_alert',
      }, params);
    } on SyncTransportException catch (error) {
      // Before the migration only a missing preview route can fall back to
      // the old shift-only route. Never retry a write or a lost response.
      if (call != ShiftAlertCall.preview ||
          error.code != 'PGRST202' ||
          !live ||
          !current()) {
        rethrow;
      }
      response = await transport.invoke(
        'pos_preview_shift_order_alert',
        params,
      );
    }
    return live && current() && response is Map ? response : null;
  };
});
