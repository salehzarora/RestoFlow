import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Closed local lifecycle classifications. Never includes credentials or scope.
enum BackgroundAlertRevocationReason {
  inactivityUiLock,
  explicitSignOut,
  userNotificationOff,
  userNotificationStop,
  staffSessionChanged,
  identityOrPairingChanged,
  serverAuthRevoked,
  authorityExpired,
  securityFailure;

  String get wireName => switch (this) {
    inactivityUiLock => 'INACTIVITY_UI_LOCK',
    explicitSignOut => 'EXPLICIT_SIGN_OUT',
    userNotificationOff => 'USER_NOTIFICATION_OFF',
    userNotificationStop => 'USER_NOTIFICATION_STOP',
    staffSessionChanged => 'STAFF_SESSION_CHANGED',
    identityOrPairingChanged => 'IDENTITY_OR_PAIRING_CHANGED',
    serverAuthRevoked => 'SERVER_AUTH_REVOKED',
    authorityExpired => 'AUTHORITY_EXPIRED',
    securityFailure => 'SECURITY_FAILURE',
  };
}

/// Retains only a previously confirmed native grant; cannot create authority.
abstract interface class BackgroundOrderAlertInactivityRetention {
  Future<bool> retainForInactivity(String identity);
}

abstract interface class BackgroundOrderAlertReasonedRevocation {
  Future<bool> revokeForReason(
    BackgroundAlertRevocationReason reason, {
    bool suspend = false,
    bool retainOptIn = false,
  });
}

Future<bool> revokeBackgroundAlertBridge(
  BackgroundOrderAlertBridge bridge,
  BackgroundAlertRevocationReason reason, {
  bool suspend = false,
  bool retainOptIn = false,
}) async {
  try {
    if (bridge is BackgroundOrderAlertReasonedRevocation) {
      return (bridge as BackgroundOrderAlertReasonedRevocation).revokeForReason(
        reason,
        suspend: suspend,
        retainOptIn: retainOptIn,
      );
    }
    if (bridge is BackgroundOrderAlertRevocation) {
      return (bridge as BackgroundOrderAlertRevocation).revoke(
        suspend: suspend,
        retainOptIn: retainOptIn,
      );
    }
    if (suspend) {
      await bridge.suspend(retainOptIn: retainOptIn);
    } else {
      await bridge.disable();
    }
    return true;
  } catch (_) {
    return false;
  }
}

/// Notification-only delegation. Never contains a POS pairing/PIN credential,
/// customer data, a customer status capability or a printing operation.
abstract class BackgroundOrderAlertBridge {
  Future<Map<String, dynamic>> prepare({bool requestPermission = false});
  Future<bool> bind(Map<String, dynamic> binding);
  Future<void> pending(Map<String, dynamic> snapshot);
  Future<void> suspend({bool retainOptIn = false});
  Future<void> disable();
  Future<bool> consumeInboxTap();
  void setHints({
    required VoidCallback tokenChanged,
    required VoidCallback pendingHint,
  });
  Future<void> dispose();
}

/// Optional observable cleanup for the controller. Legacy logout/unpair callers
/// retain their nonthrowing void methods; no native method or payload changes.
abstract interface class BackgroundOrderAlertRevocation {
  Future<bool> revoke({bool suspend = false, bool retainOptIn = false});
}

/// Negotiated shift notifications. All write methods require explicit foreground
/// consent; reading the native phase never prepares or registers a grant.
abstract interface class BackgroundAlertDutyBridge {
  Future<Map?> dutyState(String identity);
  Future<bool> suspendDutyEffects(String identity);
  Future<bool> revalidateDuty(String identity);
  Future<Map?> prepareDutyPreview(Map<String, dynamic> args);
  Future<bool> requestDutyPermission(Map<String, dynamic> args);
  Future<Map?> prepareDuty(Map<String, dynamic> args);
  Future<bool> bindDuty(Map<String, dynamic> args);
  Future<bool> cancelDuty(Map<String, dynamic> args);
}

/// Current effective audio and grant for this exact cashier session. The
/// foreground indicator never prompts for permission or refreshes a grant.
/// Null means the platform could not confirm the current state.
abstract interface class BackgroundOrderAlertRingReadiness {
  Future<bool?> ringReady(String identity);
}

/// Read-only readiness and own-app Android settings. Neither grants authority.
abstract interface class BackgroundOrderAlertActivationSupport {
  Future<Map<String, dynamic>> activationStatus();
  Future<bool> openNotificationSettings({required bool channel});
}

final backgroundOrderAlertsBuildEnabledProvider = Provider<bool>(
  (ref) =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      const bool.fromEnvironment('BIZBOT_BACKGROUND_ORDER_ALERTS'),
);

final backgroundOrderAlertBridgeProvider = Provider<BackgroundOrderAlertBridge>(
  (ref) {
    final bridge = MethodChannelBackgroundOrderAlertBridge();
    ref.onDispose(() => unawaited(bridge.dispose()));
    return bridge;
  },
);

class MethodChannelBackgroundOrderAlertBridge
    implements
        BackgroundOrderAlertBridge,
        BackgroundOrderAlertRevocation,
        BackgroundOrderAlertInactivityRetention,
        BackgroundOrderAlertReasonedRevocation,
        BackgroundOrderAlertActivationSupport,
        BackgroundOrderAlertRingReadiness,
        BackgroundAlertDutyBridge {
  MethodChannelBackgroundOrderAlertBridge({MethodChannel? channel})
    : _channel =
          channel ??
          const MethodChannel('restoflow.pos/background_order_alert');
  final MethodChannel _channel;
  bool _disposed = false;

  @override
  Future<Map?> dutyState(String identity) async {
    if (_disposed || kIsWeb || defaultTargetPlatform != TargetPlatform.android)
      return null;
    try {
      return await _channel.invokeMapMethod('dutyState', {
        'identity': identity,
      });
    } on MissingPluginException {
      return const {
        'available': false,
        'can_start_consent': false,
        'ready': false,
        'opt_in': false,
        'phase': 'none',
      };
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> suspendDutyEffects(String identity) async =>
      await _call<bool>('suspendDutyEffects', {'identity': identity}) ?? false;
  @override
  Future<bool> revalidateDuty(String identity) async =>
      await _call<bool>('revalidateDuty', {'identity': identity}) ?? false;

  @override
  Future<Map?> prepareDutyPreview(Map<String, dynamic> args) =>
      _call<Map>('prepareDutyPreview', args);

  @override
  Future<bool> requestDutyPermission(Map<String, dynamic> args) async =>
      await _call<bool>('requestDutyPermission', args) ?? false;

  @override
  Future<Map?> prepareDuty(Map<String, dynamic> args) =>
      _call<Map>('prepareDuty', args);

  @override
  Future<bool> bindDuty(Map<String, dynamic> args) async =>
      await _call<bool>('bindDuty', args) ?? false;

  @override
  Future<bool> cancelDuty(Map<String, dynamic> args) async =>
      await _call<bool>('cancelDuty', args) ?? false;

  @override
  Future<Map<String, dynamic>> activationStatus() async {
    final value = await _call<Map>('activationStatus');
    return value == null
        ? const {}
        : {
            for (final entry in value.entries)
              if (entry.key is String) entry.key as String: entry.value,
          };
  }

  @override
  Future<bool?> ringReady(String identity) =>
      _call<bool>('ringReady', {'identity': identity});

  @override
  Future<bool> openNotificationSettings({required bool channel}) async =>
      await _call<bool>('openNotificationSettings', {'channel': channel}) ??
      false;

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    if (_disposed || kIsWeb || defaultTargetPlatform != TargetPlatform.android)
      return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } catch (_) {
      // Notification failure cannot interrupt existing Inbox discovery/orders.
      // Never log native diagnostics or registration secrets.
      return null;
    }
  }

  @override
  Future<Map<String, dynamic>> prepare({bool requestPermission = false}) async {
    final value = await _call<Map>('prepare', {
      'request_permission': requestPermission,
    });
    return value == null
        ? const {
            'available': false,
            'enabled': false,
            'failure_reason': 'native_unavailable',
          }
        : Map<String, dynamic>.from(value);
  }

  @override
  Future<bool> bind(Map<String, dynamic> binding) async =>
      await _call<bool>('bind', binding) ?? false;
  @override
  Future<void> pending(Map<String, dynamic> snapshot) async =>
      _call<void>('pending', snapshot);
  @override
  Future<void> suspend({bool retainOptIn = false}) async =>
      revoke(suspend: true, retainOptIn: retainOptIn);
  @override
  Future<void> disable() async => revoke();
  @override
  Future<bool> revoke({bool suspend = false, bool retainOptIn = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      // Revocation remains possible after disposal, under controller ownership.
      await _channel.invokeMethod<void>(
        suspend ? 'suspend' : 'disable',
        suspend ? {'retain_opt_in': retainOptIn} : null,
      );
      return true; // native void success returns null, not a boolean
    } catch (_) {
      return false; // no raw platform diagnostics or credentials escape
    }
  }

  @override
  Future<bool> retainForInactivity(String identity) async {
    if (_disposed || identity.isEmpty || identity.length > 512) return false;
    return await _call<bool>('retainInactivity', {
          'identity': identity,
          'reason': BackgroundAlertRevocationReason.inactivityUiLock.wireName,
        }).timeout(const Duration(seconds: 2), onTimeout: () => false) ??
        false;
  }

  @override
  Future<bool> revokeForReason(
    BackgroundAlertRevocationReason reason, {
    bool suspend = false,
    bool retainOptIn = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    // Retention has a separate, validated handshake. A revoke cannot grant it.
    final effective = reason == BackgroundAlertRevocationReason.inactivityUiLock
        ? BackgroundAlertRevocationReason.securityFailure
        : reason;
    try {
      await _channel.invokeMethod<void>(suspend ? 'suspend' : 'disable', {
        'reason': effective.wireName,
        if (suspend) 'retain_opt_in': retainOptIn,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> consumeInboxTap() async =>
      await _call<bool>('consumeInboxTap') ?? false;
  @override
  void setHints({
    required VoidCallback tokenChanged,
    required VoidCallback pendingHint,
  }) {
    _channel.setMethodCallHandler((call) async {
      if (_disposed) return;
      if (call.method == 'tokenChanged') tokenChanged();
      if (call.method == 'pendingHint') pendingHint();
    });
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    // Flutter engine teardown after normal Activity closure is not logout.
    // Its native delegation remains bounded and independently re-verified;
    // explicit security/session writers revoke before teardown.
    _disposed = true;
    _channel.setMethodCallHandler(null);
  }
}
