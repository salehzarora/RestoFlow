import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';

import '../data/online_order_inbox.dart';
import '../media/background_order_alert_bridge.dart';
import 'background_alert_attempt_report.dart';
import 'background_alert_duty.dart';
import 'background_alert_delegation.dart';
import 'online_order_inbox_controller.dart';
import 'pos_offline_state.dart';
import 'pos_session.dart';
import 'pos_device_context.dart';

/// Finite, non-sensitive outcomes only. Never retain native exception text,
/// registration payloads, notification tokens or authority credentials here.
enum BackgroundOrderAlertFailure {
  unavailable,
  permissionDenied,
  notificationsDisabled,
  channelUnavailable,
  channelImportanceTooLow,
  channelSoundMissing,
  firebaseUnavailable,
  tokenUnavailable,
  registrationDisabled,
  registrationInvalidSession,
  registrationRejected,
  registrationUncertain,
  bindingFailed,
  cleanupFailed,
}

enum BackgroundOrderAlertRegistrationResult {
  notAttempted,
  confirmed,
  disabled,
  invalidSession,
  rejected,
  unavailable,
  uncertain,
}

/// Feedback for an explicit tap, independent of the native grant. A read after
/// cancelling a reservation must not erase the error that led to the cleanup.
enum DutyActivationIssue {
  unauthorized,
  disabled,
  busy,
  stale,
  unavailable,
  permission,
  channel,
  firebase,
  token,
  unconfirmed,
  binding;

  static DutyActivationIssue fromReply(
    Object? reply, {
    required bool enrolling,
  }) {
    final fallback = enrolling ? unconfirmed : unavailable;
    if (reply is! Map || reply['ok'] != false) return fallback;
    return switch (reply['error']) {
      'unauthorized' || 'invalid_session' => unauthorized,
      'disabled' => disabled,
      'busy' => busy,
      'stale_consent' => stale,
      'unavailable' => unavailable,
      _ => fallback,
    };
  }
}

// Never persist an identifier, platform exception or a server response.
final dutyActivationIssueProvider = StateProvider<DutyActivationIssue?>((ref) {
  ref.watch(onlineOrderInboxIdentityProvider);
  return null;
});

/// A redacted activation snapshot. It contains classifications and booleans,
/// never IDs, tokens, secrets, raw responses or platform exception details.
class BackgroundOrderAlertDiagnostics {
  const BackgroundOrderAlertDiagnostics({
    this.permissionAllowed,
    this.notificationsEnabled,
    this.channelPresent,
    this.channelImportanceAllowed,
    this.channelSoundPresent,
    this.firebaseInitialized,
    this.tokenAcquired,
    this.registration = BackgroundOrderAlertRegistrationResult.notAttempted,
    this.bound,
    this.registrationQuarantined = false,
    this.cleanupQuarantined = false,
  });

  factory BackgroundOrderAlertDiagnostics.fromPreparation(Map prepared) {
    final raw = prepared['diagnostics'];
    final values = raw is Map ? raw : const {};
    bool? flag(String key) => values[key] is bool ? values[key] as bool : null;
    return BackgroundOrderAlertDiagnostics(
      permissionAllowed: flag('permission_allowed'),
      notificationsEnabled: flag('notifications_enabled'),
      channelPresent: flag('channel_present'),
      channelImportanceAllowed: flag('channel_importance_allowed'),
      channelSoundPresent: flag('channel_sound_present'),
      firebaseInitialized: flag('firebase_initialized'),
      tokenAcquired: flag('token_acquired'),
    );
  }

  final bool? permissionAllowed;
  final bool? notificationsEnabled;
  final bool? channelPresent;
  final bool? channelImportanceAllowed;
  final bool? channelSoundPresent;
  final bool? firebaseInitialized;
  final bool? tokenAcquired;
  final BackgroundOrderAlertRegistrationResult registration;
  final bool? bound;
  final bool registrationQuarantined;
  final bool cleanupQuarantined;

  BackgroundOrderAlertDiagnostics withResult({
    BackgroundOrderAlertRegistrationResult? registration,
    bool? bound,
    bool? registrationQuarantined,
    bool? cleanupQuarantined,
  }) => BackgroundOrderAlertDiagnostics(
    permissionAllowed: permissionAllowed,
    notificationsEnabled: notificationsEnabled,
    channelPresent: channelPresent,
    channelImportanceAllowed: channelImportanceAllowed,
    channelSoundPresent: channelSoundPresent,
    firebaseInitialized: firebaseInitialized,
    tokenAcquired: tokenAcquired,
    registration: registration ?? this.registration,
    bound: bound ?? this.bound,
    registrationQuarantined:
        registrationQuarantined ?? this.registrationQuarantined,
    cleanupQuarantined: cleanupQuarantined ?? this.cleanupQuarantined,
  );
}

class BackgroundOrderAlertState {
  const BackgroundOrderAlertState({
    this.available = false,
    this.enabled = false,
    this.busy = false,
    this.failed = false,
    this.authorizationExpired = false,
    this.authorizedUntil,
    this.shiftPhase,
    this.deviceMode = false,
    this.lastVerifiedAt,
    this.checking = false,
    this.failureReason,
    this.diagnostics = const BackgroundOrderAlertDiagnostics(),
  });
  final bool available;
  final bool enabled;
  final bool busy;
  final bool failed;
  final bool authorizationExpired;
  final DateTime? authorizedUntil;
  final ShiftAlertPhase? shiftPhase;
  final bool deviceMode;
  final DateTime? lastVerifiedAt;
  final bool checking;
  final BackgroundOrderAlertFailure? failureReason;
  final BackgroundOrderAlertDiagnostics diagnostics;
}

final backgroundOrderAlertClockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

/// Registration adapter uses the very same authenticated transport/secret store
/// as Inbox. It cannot submit, accept, reject or print an order.
typedef BackgroundOrderAlertRegistration =
    Future<Map> Function(
      Map<String, dynamic> params, {
      Future<bool> Function()? authorize,
      bool Function()? isCurrent,
    });

class _RegistrationUncertain implements Exception {
  const _RegistrationUncertain();
}

class _AlertFailure implements Exception {
  const _AlertFailure(this.reason);
  final BackgroundOrderAlertFailure reason;
}

BackgroundOrderAlertFailure _preparationFailure(
  Object? reason,
) => switch (reason) {
  'permission_denied' => BackgroundOrderAlertFailure.permissionDenied,
  'notifications_disabled' => BackgroundOrderAlertFailure.notificationsDisabled,
  'channel_missing' => BackgroundOrderAlertFailure.channelUnavailable,
  'channel_importance_low' =>
    BackgroundOrderAlertFailure.channelImportanceTooLow,
  'channel_sound_missing' => BackgroundOrderAlertFailure.channelSoundMissing,
  'firebase_unavailable' => BackgroundOrderAlertFailure.firebaseUnavailable,
  'token_unavailable' => BackgroundOrderAlertFailure.tokenUnavailable,
  _ => BackgroundOrderAlertFailure.unavailable,
};

final backgroundOrderAlertRegisterProvider =
    Provider<BackgroundOrderAlertRegistration>((ref) {
      final transport = ref.watch(posAuthTransportProvider);
      final session = ref.watch(posSyncSessionProvider);
      final store = ref.watch(onlineOrderInboxSecretStoreProvider);
      var current = true;
      ref.onDispose(() => current = false);
      return (params, {authorize, isCurrent}) async {
        final credential = await store?.read();
        if (!current ||
            transport == null ||
            session == null ||
            credential == null ||
            credential.deviceId != session.deviceId ||
            credential.sessionToken.isEmpty) {
          throw StateError('alert_authority_unavailable');
        }
        // Credential reads can outlive OFF, pause or identity replacement.
        // Recheck before handing off to the existing authenticated transport.
        if (authorize != null && !await authorize()) {
          throw StateError('alert_authority_unavailable');
        }
        if (!current || (isCurrent != null && !isCurrent()))
          throw StateError('alert_authority_unavailable');
        Object? result;
        try {
          result = await transport.invoke('pos_register_order_alert', {
            ...params,
            'p_device_id': session.deviceId,
            'p_pin_session_id': session.pinSessionId,
            'p_device_session_token': credential.sessionToken,
          });
        } catch (_) {
          // The SDK timeout does not cancel HTTP. A later upsert for this same
          // installation could overwrite a newer registration. Generic server
          // classifications also include ambiguous gateway failures, so none
          // of these exceptions prove rollback. Never replay automatically.
          throw const _RegistrationUncertain();
        }
        if (!current || result is! Map) {
          throw StateError('alert_registration_unavailable');
        }
        if (result['ok'] != true) {
          // Only documented business classifications escape this boundary.
          // invalid_request is not proof of an installation ownership conflict.
          throw _AlertFailure(switch (result['error']) {
            'disabled' => BackgroundOrderAlertFailure.registrationDisabled,
            'invalid_session' =>
              BackgroundOrderAlertFailure.registrationInvalidSession,
            'invalid_request' =>
              BackgroundOrderAlertFailure.registrationRejected,
            _ => BackgroundOrderAlertFailure.unavailable,
          });
        }
        return result;
      };
    });

final backgroundOrderAlertEndpointProvider = Provider<String?>((ref) {
  const url = String.fromEnvironment('RESTOFLOW_SUPABASE_URL');
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/'))
    return null;
  return uri.resolve('/functions/v1/pos-order-alert-status').toString();
});

// Confirmed consent is memory-only and bounded. It is not a timeout/cancellation
// of the underlying native or HTTP operation, which keeps its serialized lane.
class _EnableIntent {
  _EnableIntent(this.generation, this.identity);
  final int generation;
  final String identity;
  final done = Completer<void>();
  Timer? expiry;
}

class _RegistrationAttempt {
  _RegistrationAttempt(this.generation, this.identity, this.bridge);
  final int generation;
  final String identity;
  final BackgroundOrderAlertBridge bridge;
  final done = Completer<void>();
  bool retainOptInOnExit = false;
}

class _DutyAttempt {
  _DutyAttempt(
    this.identity,
    this.installation,
    this.consent,
    this.generation,
    this.bridge,
    this.endpoint,
  );
  final String identity, installation, consent, endpoint;
  final int generation;
  final BackgroundAlertDutyBridge bridge;
  ShiftAlertPreview? preview;
  DateTime? confirmBy;
  DateTime? previewStarted;

  Map<String, dynamic> get fence => {
    'identity': identity,
    'consent_id': consent,
    'generation': generation,
  };
}

class BackgroundOrderAlerts extends Notifier<BackgroundOrderAlertState> {
  int _generation = 0;
  String? _identity;
  BackgroundOrderAlertBridge? _bridge;
  bool _foreground = true;
  bool _disposed = false;
  bool _off = false;
  bool _explicitFailure = false;
  bool _buildEnabled = false;
  bool _waitingForNative = false;
  bool _tokenRefreshPending = false;
  // The MethodChannel is process-wide, including across provider replacement.
  // A disposed owner's late cleanup must finish before a new owner prepares.
  static _RegistrationAttempt? _nativeOwner;
  static Future<void>? _revocation;
  static bool _cleanupFailed = false;
  static bool _registrationUncertain = false;
  _RegistrationAttempt? _active;
  _EnableIntent? _intent;
  Completer<void>? _resume;
  Completer<void>? _dutyReadBarrier;
  bool _dutyBlocked = false;
  String? _boundDutyIdentity;
  bool _dutyAvailable = false;
  bool _canStartConsent = false;
  bool _dutyNeedsValidation = false;
  Future<bool>? _dutySuspension;

  bool _dutyWriting = false;
  int _dutyEpoch = 0;
  _DutyAttempt? _dutyAttempt;
  _DutyAttempt? _permissionOverlay;
  DateTime? _authorityExpiresAt;
  DateTime? _lastRegistrationAttempt;
  Timer? _authorityRenewal;
  Timer? _authorityExpiry;
  BackgroundAlertInactivityLock? _lastInactivityProof;
  DeviceContext? _lastDeviceContext;
  DateTime Function() _proofClock = DateTime.now;

  @override
  BackgroundOrderAlertState build() {
    final enabledBuild = ref.watch(backgroundOrderAlertsBuildEnabledProvider);
    _buildEnabled = enabledBuild;
    final previousIdentity = _identity;
    _identity = ref.watch(onlineOrderInboxIdentityProvider);
    _lastInactivityProof = ref.read(backgroundAlertInactivityLockProvider);
    // Capture the explicit handoff BEFORE the identity dependency invalidates
    // this provider. Watching it would run old cleanup while its ref is already
    // invalid, before the new proof could be read.
    ref.listen(backgroundAlertInactivityLockProvider, (_, next) {
      _lastInactivityProof = next;
    });
    final previousDevice = _lastDeviceContext;
    _lastDeviceContext = ref.watch(posDeviceContextProvider);
    _proofClock = ref.read(backgroundOrderAlertClockProvider);
    final retainingInactivity = _retainingInactivity();
    if (previousIdentity != _identity &&
        _bridge != null &&
        !retainingInactivity) {
      unawaited(
        _revoke(
          _bridge!,
          reason: sameAlertPairing(previousDevice, _lastDeviceContext)
              ? BackgroundAlertRevocationReason.staffSessionChanged
              : BackgroundAlertRevocationReason.identityOrPairingChanged,
        ),
      );
    }
    _dutyEpoch++;
    _dutyWriting = false;
    _dutyAttempt = null;
    _dutyAvailable = false;
    _canStartConsent = false;
    _dutyNeedsValidation = false;
    _dutySuspension = null;
    _disposed = false;
    final gen = ++_generation;
    // Never release an unfinished native lane on rebuild/identity replacement.
    _finishIntent();
    _wake();
    _off = false;
    _explicitFailure = false;
    _clearDeadline();
    _lastRegistrationAttempt = null;
    _authorityRenewal?.cancel();
    _authorityRenewal = null;
    if (!enabledBuild) return const BackgroundOrderAlertState();
    final bridge = ref.watch(backgroundOrderAlertBridgeProvider);
    _bridge = bridge;
    _dutyBlocked = bridge is BackgroundAlertDutyBridge;
    ref.listen(posOfflineModeProvider.select((s) => s.phase), (_, next) {
      if (next != PosOfflinePhase.online) {
        if (_dutyBlocked && bridge is BackgroundAlertDutyBridge) {
          unawaited(_unverifiedDuty());
          return;
        }
        unawaited(
          _cancel(
            retainOptIn: _intent == null,
            reason: BackgroundAlertRevocationReason.securityFailure,
          ),
        );
      } else if (_foreground) {
        if (_dutyBlocked && bridge is BackgroundAlertDutyBridge) {
          unawaited(_readDuty());
        } else {
          _kick();
        }
      }
    });
    ref.listen(onlineOrderInboxControllerProvider, (previous, next) {
      if (next.failure == OnlineInboxFailure.invalidSession ||
          next.failure == OnlineInboxFailure.permissionDenied) {
        if (_dutyBlocked && bridge is BackgroundAlertDutyBridge) {
          if (previous?.failure != next.failure)
            unawaited(_unverifiedDuty(staffRefused: true));
          return;
        }
        unawaited(
          _cancel(reason: BackgroundAlertRevocationReason.serverAuthRevoked),
        );
      } else {
        final newSample =
            next.branchStatusReadAt != null &&
            next.branchStatusReadAt != previous?.branchStatusReadAt;
        if (!state.deviceMode || newSample) _publish(next);
        if (_foreground && next.failure == null) {
          if (_dutyBlocked &&
              !_dutyWriting &&
              !_off &&
              _dutyReadBarrier == null &&
              (_dutyNeedsValidation ||
                  state.deviceMode && newSample ||
                  state.failureReason ==
                      BackgroundOrderAlertFailure.unavailable)) {
            // Discovery recovered after a temporary status failure. Re-read
            // only the existing native grant, never create or extend one here.
            unawaited(_readDuty());
          } else {
            _kick();
          }
        }
      }
    });
    bridge.setHints(
      tokenChanged: () {
        if (!_current(_generation)) return;
        _tokenRefreshPending = true;
        if (_foreground) {
          if (_dutyBlocked) {
            unawaited(_readDuty());
          } else {
            _kick(force: true);
          }
        }
      },
      pendingHint: () {
        if (_current(_generation) &&
            _foreground &&
            (!_dutyBlocked || state.deviceMode))
          unawaited(
            ref.read(onlineOrderInboxControllerProvider.notifier).refresh(),
          );
      },
    );
    ref.onDispose(() {
      // Only the session controller's explicit, scope-matched inactivity
      // handoff can protect existing native authority during PIN removal.
      // A null identity, disposal or background transition alone cannot.
      final retainExisting = _retainingInactivity();
      // A UI container can disappear while the notification-only native owner is
      // still on duty. Identity/logout writers revoke separately; disposal cannot
      // create or restore authority. An unconfirmed attempt never takes this path.
      final retainBoundDuty =
          _boundDutyIdentity != null &&
          _boundDutyIdentity == _identity &&
          !_off &&
          !_dutyWriting &&
          _active == null &&
          (_authorityExpiresAt?.isAfter(_proofClock()) ?? false);
      _disposed = true;
      final staged = _dutyAttempt;
      if (staged != null) unawaited(staged.bridge.cancelDuty(staged.fence));
      _active?.retainOptInOnExit = false;
      _generation++;
      _clearDeadline();
      _authorityRenewal?.cancel();
      _authorityRenewal = null;
      _finishIntent();
      _wake();
      // Paused, already-bound delegation remains bounded in native code.
      // An unfinished enable must instead be revoked, including late completion.
      if (retainExisting || retainBoundDuty || staged != null) return;
      if (_active != null) {
        unawaited(_revoke(bridge));
      } else if (_foreground) {
        // Losing the Flutter UI during a PIN change cannot opt out a till.
        // Android still clears every unbound attempt and staff-scoped grant.
        unawaited(
          _revoke(
            bridge,
            suspend: true,
            reason: BackgroundAlertRevocationReason.staffSessionChanged,
          ),
        );
      }
    });
    Future.microtask(() {
      if (_current(gen)) {
        if (bridge is BackgroundAlertDutyBridge) {
          unawaited(_readDuty(verifyDevice: true));
        } else {
          _kick();
        }
      }
    });
    return BackgroundOrderAlertState(
      available: true,
      checking: _dutyBlocked && _identity != null,
    );
  }

  bool _retainingInactivity() {
    var proof = _lastInactivityProof;
    var context = _lastDeviceContext;
    try {
      proof = ref.read(backgroundAlertInactivityLockProvider);
      context = ref.read(posDeviceContextProvider);
    } catch (_) {
      // Container teardown cannot manufacture proof. Only the exact explicit
      // handoff last observed while live may survive engine disposal; native
      // still independently enforces its original grant and deadline.
    }
    return proof != null &&
        _active == null &&
        !_off &&
        (_identity == null || _identity == proof.identity) &&
        proof.matchesContext(context) &&
        proof.validAt(_proofClock());
  }

  bool _current(int gen) =>
      !_disposed &&
      _buildEnabled &&
      gen == _generation &&
      _identity != null &&
      ref.read(onlineOrderInboxIdentityProvider) == _identity;

  bool get _online =>
      ref.read(posOfflineModeProvider).phase == PosOfflinePhase.online;

  bool _authorized(int gen) {
    if (!_current(gen) || !_online) return false;
    final failure = ref.read(onlineOrderInboxControllerProvider).failure;
    return failure != OnlineInboxFailure.invalidSession &&
        failure != OnlineInboxFailure.permissionDenied;
  }

  bool _owns(_RegistrationAttempt attempt) =>
      identical(_active, attempt) &&
      _authorized(attempt.generation) &&
      _identity == attempt.identity;

  bool _confirmed(_RegistrationAttempt attempt) =>
      _intent?.generation == attempt.generation &&
      _intent?.identity == attempt.identity;

  void _finishIntent() {
    final intent = _intent;
    _intent = null;
    intent?.expiry?.cancel();
    if (intent != null && !intent.done.isCompleted) intent.done.complete();
  }

  void _wake() {
    final resume = _resume;
    _resume = null;
    if (resume != null && !resume.isCompleted) resume.complete();
  }

  // Revocation is serialized too: a newer prepare/bind cannot race old cleanup.
  Future<void> _revoke(
    BackgroundOrderAlertBridge bridge, {
    bool suspend = false,
    bool retainOptIn = false,
    BackgroundAlertRevocationReason reason =
        BackgroundAlertRevocationReason.securityFailure,
  }) {
    final previous = _revocation;
    final work = () async {
      if (previous != null) await previous;
      try {
        if (!await revokeBackgroundAlertBridge(
          bridge,
          reason,
          suspend: suspend,
          retainOptIn: retainOptIn,
        )) {
          throw StateError('alert_cleanup_unavailable');
        }
        _cleanupFailed = false;
      } catch (_) {
        // Do not start newer native work if cleanup itself is uncertain.
        _cleanupFailed = true;
        _finishIntent();
        if (!_disposed) {
          state = const BackgroundOrderAlertState(
            available: true,
            failed: true,
            failureReason: BackgroundOrderAlertFailure.cleanupFailed,
            diagnostics: BackgroundOrderAlertDiagnostics(
              cleanupQuarantined: true,
            ),
          );
        }
      }
    }();
    _revocation = work;
    unawaited(
      work.whenComplete(() {
        if (identical(_revocation, work)) {
          _revocation = null;
          if (!_disposed && _intent != null) _kick();
        }
      }),
    );
    return work;
  }

  Future<void> _cancel({
    bool failed = false,
    bool retainOptIn = false,
    bool authorizationExpired = false,
    BackgroundAlertRevocationReason reason =
        BackgroundAlertRevocationReason.securityFailure,
  }) {
    ref.read(backgroundAlertInactivityLockProvider.notifier).clear();
    ref.read(boundShiftAlertProvider.notifier).state = null;
    _dutyEpoch++;
    _dutyWriting = false;
    _dutyNeedsValidation = false;
    _dutyAttempt = null;
    _generation++;
    _active?.retainOptInOnExit = retainOptIn;
    _off = !retainOptIn;
    _explicitFailure = failed;
    _clearDeadline();
    _authorityRenewal?.cancel();
    _authorityRenewal = null;
    _finishIntent();
    _wake();
    if (!_disposed)
      state = BackgroundOrderAlertState(
        available: _buildEnabled,
        failed: failed,
        authorizationExpired: authorizationExpired,
      );
    final bridge = _bridge;
    final cleanup = bridge == null
        ? Future<void>.value()
        : _revoke(
            bridge,
            suspend: retainOptIn,
            retainOptIn: retainOptIn,
            reason: reason,
          );
    final gen = _generation;
    return cleanup.then((_) async {
      if (_current(gen) && _foreground && bridge is BackgroundAlertDutyBridge)
        await _readDuty();
    });
  }

  int get authorityGeneration => _generation;

  void _clearDeadline() {
    _boundDutyIdentity = null;
    _authorityExpiry?.cancel();
    _authorityExpiry = null;
    _authorityExpiresAt = null;
  }

  void _expireAuthority() {
    unawaited(
      _cancel(
        failed: true,
        retainOptIn: true,
        authorizationExpired: true,
        reason: BackgroundAlertRevocationReason.authorityExpired,
      ),
    );
  }

  bool _expireIfDue() {
    final deadline = _authorityExpiresAt;
    if (deadline == null || deadline.isAfter(_proofClock())) return false;
    _expireAuthority();
    return true;
  }

  Future<void> setEnabled(bool value) {
    ref.read(dutyActivationIssueProvider.notifier).state = null;
    if (!value)
      return _cancel(
        reason: BackgroundAlertRevocationReason.userNotificationOff,
      );
    if (!_buildEnabled || _dutyBlocked) return Future.value();
    if (_bridge == null ||
        !_authorized(_generation) ||
        _cleanupFailed ||
        _registrationUncertain) {
      if (!_disposed && _bridge != null) {
        state = BackgroundOrderAlertState(
          available: true,
          failed: true,
          failureReason: _registrationUncertain
              ? BackgroundOrderAlertFailure.registrationUncertain
              : _cleanupFailed
              ? BackgroundOrderAlertFailure.cleanupFailed
              : BackgroundOrderAlertFailure.unavailable,
          diagnostics: BackgroundOrderAlertDiagnostics(
            registrationQuarantined: _registrationUncertain,
            cleanupQuarantined: _cleanupFailed,
          ),
        );
        unawaited(saveBackgroundAlertAttempt(state));
      }
      return Future.value();
    }
    if (_expireIfDue() || state.enabled) return Future.value();
    final existing = _intent;
    if (existing != null) return existing.done.future;
    _off = false;
    _explicitFailure = false;
    final intent = _EnableIntent(_generation, _identity!);
    _intent = intent;
    intent.expiry = Timer(const Duration(minutes: 2), () {
      if (identical(_intent, intent)) unawaited(_cancel(failed: true));
    });
    state = const BackgroundOrderAlertState(available: true, busy: true);
    _kick();
    return intent.done.future;
  }

  void _kick({bool force = false}) {
    // Resume may happen before a suspended Dart timer or in-flight prepare
    // continues. Invalidate the old grant before either can claim readiness.
    if (_expireIfDue()) return;
    if (_dutyBlocked ||
        !_authorized(_generation) ||
        !_foreground ||
        _active != null ||
        _cleanupFailed ||
        _registrationUncertain ||
        _off ||
        _explicitFailure)
      return;
    final wait = _nativeOwner?.done.future ?? _revocation;
    if (wait != null) {
      if (!_waitingForNative) {
        _waitingForNative = true;
        unawaited(
          wait.then((_) {
            _waitingForNative = false;
            if (!_disposed) _kick();
          }),
        );
      }
      return;
    }
    final now = ref.read(backgroundOrderAlertClockProvider)();
    if (_intent == null && !force) {
      if (_authorityExpiresAt?.isAfter(now.add(const Duration(minutes: 2))) ??
          false)
        return;
      if (_lastRegistrationAttempt != null &&
          now.difference(_lastRegistrationAttempt!) <
              const Duration(minutes: 1))
        return;
    }
    final attempt = _RegistrationAttempt(_generation, _identity!, _bridge!);
    _tokenRefreshPending = false;
    _authorityRenewal?.cancel();
    _authorityRenewal = null;
    _active = attempt;
    _nativeOwner = attempt;
    _lastRegistrationAttempt = now;
    unawaited(_register(attempt));
  }

  Future<bool> _foregroundFor(_RegistrationAttempt attempt) async {
    while (_owns(attempt)) {
      if (!_foreground) {
        _resume ??= Completer<void>();
        await _resume!.future;
      } else if (_dutyReadBarrier case final barrier?) {
        await barrier.future;
      } else {
        return !_dutyBlocked;
      }
    }
    return false;
  }

  Future<void> _register(_RegistrationAttempt attempt) async {
    final bridge = attempt.bridge;
    var diagnostics = const BackgroundOrderAlertDiagnostics();
    try {
      var explicit = _confirmed(attempt);
      var prepared = await bridge.prepare(requestPermission: explicit);
      if (!await _foregroundFor(attempt)) return;
      // Confirmed Enable may have arrived during passive preparation. Reuse an
      // already-enabled result; otherwise ask once, in the SAME native lane.
      if (!explicit && _confirmed(attempt) && prepared['enabled'] != true) {
        explicit = true;
        // This new SDK lookup starts after any hint already observed during
        // passive preparation, so only later hints need another reconciliation.
        _tokenRefreshPending = false;
        prepared = await bridge.prepare(requestPermission: true);
        if (!await _foregroundFor(attempt)) return;
      }
      if (_tokenRefreshPending) {
        // A token lookup can complete with an older token after onNewToken.
        // Re-read once in this SAME lane before issuing the RPC. A later hint
        // remains queued behind the issued registration; uncertainty still
        // quarantines that lane rather than replaying it.
        _tokenRefreshPending = false;
        prepared = await bridge.prepare();
        if (!await _foregroundFor(attempt)) return;
      }
      diagnostics = BackgroundOrderAlertDiagnostics.fromPreparation(prepared);
      if (prepared['available'] != true || prepared['enabled'] != true) {
        if (_confirmed(attempt)) {
          throw _AlertFailure(_preparationFailure(prepared['failure_reason']));
        }
        _clearDeadline();
        state = BackgroundOrderAlertState(
          // Build support controls visibility. A native/Firebase preparation
          // failure must not hide the switch and its recovery feedback.
          available: true,
          failed: prepared['available'] != true,
          failureReason: prepared['available'] != true
              ? _preparationFailure(prepared['failure_reason'])
              : null,
          diagnostics: diagnostics,
        );
        return;
      }
      final endpoint = ref.read(backgroundOrderAlertEndpointProvider);
      if (endpoint == null) throw StateError('alert_endpoint_unavailable');
      diagnostics = diagnostics.withResult(
        registration: BackgroundOrderAlertRegistrationResult.unavailable,
      );
      final result = await ref.read(backgroundOrderAlertRegisterProvider)(
        {
          'p_installation_id': prepared['installation_id'],
          'p_fcm_token': prepared['fcm_token'],
          'p_status_secret': prepared['status_secret'],
        },
        authorize: () => _foregroundFor(attempt),
        isCurrent: () => _owns(attempt) && _foreground,
      );
      // Keep the actual result over pause/resume: never replay an issued RPC.
      if (!await _foregroundFor(attempt)) return;
      final rawExpiry = result['authority_expires_at'];
      final deadline = rawExpiry is String
          ? DateTime.tryParse(rawExpiry)?.toUtc()
          : null;
      final registration = result['registration_id'];
      final registrationGeneration = result['generation'];
      if (result['ok'] != true ||
          registration is! String ||
          !RegExp(
            r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
          ).hasMatch(registration) ||
          registrationGeneration is! String ||
          !RegExp(
            r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
          ).hasMatch(registrationGeneration) ||
          deadline == null ||
          !deadline.isAfter(ref.read(backgroundOrderAlertClockProvider)()))
        throw StateError('alert_registration_unavailable');
      diagnostics = diagnostics.withResult(
        registration: BackgroundOrderAlertRegistrationResult.confirmed,
      );
      // Android caps even a valid server timestamp at eight elapsed hours.
      // Start this UI bound before awaiting bind so its latency cannot extend it.
      final nativeLimit = _proofClock().add(const Duration(hours: 8));
      final boundDeadline = deadline.isBefore(nativeLimit)
          ? deadline
          : nativeLimit;
      final bound = await bridge.bind({
        'identity': attempt.identity,
        'generation': prepared['generation'],
        'registration_id': registration,
        'registration_generation': registrationGeneration,
        'endpoint': endpoint,
        'authority_expires_at': deadline.toIso8601String(),
      });
      diagnostics = diagnostics.withResult(bound: bound);
      if (!await _foregroundFor(attempt)) return;
      if (!bound || !boundDeadline.isAfter(_proofClock()))
        throw const _AlertFailure(BackgroundOrderAlertFailure.bindingFailed);
      _clearDeadline();
      _authorityExpiresAt = boundDeadline;
      // One local expiry, including while paused. This timer never registers
      // or extends a grant; native code enforces its own monotonic deadline.
      _authorityExpiry = Timer(boundDeadline.difference(_proofClock()), () {
        if (_current(attempt.generation)) _expireAuthority();
      });
      state = BackgroundOrderAlertState(
        available: true,
        enabled: true,
        authorizedUntil: boundDeadline,
        diagnostics: diagnostics,
      );
      if (_confirmed(attempt)) unawaited(saveBackgroundAlertAttempt(state));
      _finishIntent();
      _publish(ref.read(onlineOrderInboxControllerProvider));
      _armAuthorityRenewal();
    } catch (error) {
      if (error is _RegistrationUncertain) _registrationUncertain = true;
      final failure = error is _RegistrationUncertain
          ? BackgroundOrderAlertFailure.registrationUncertain
          : error is _AlertFailure
          ? error.reason
          : BackgroundOrderAlertFailure.unavailable;
      diagnostics = diagnostics.withResult(
        registration: switch (failure) {
          BackgroundOrderAlertFailure.registrationUncertain =>
            BackgroundOrderAlertRegistrationResult.uncertain,
          BackgroundOrderAlertFailure.registrationDisabled =>
            BackgroundOrderAlertRegistrationResult.disabled,
          BackgroundOrderAlertFailure.registrationInvalidSession =>
            BackgroundOrderAlertRegistrationResult.invalidSession,
          BackgroundOrderAlertFailure.registrationRejected =>
            BackgroundOrderAlertRegistrationResult.rejected,
          _ => diagnostics.registration,
        },
        registrationQuarantined: _registrationUncertain,
      );
      if (_owns(attempt)) {
        _clearDeadline();
        final explicitFailure = _confirmed(attempt);
        _explicitFailure = explicitFailure;
        await _revoke(
          bridge,
          suspend: true,
          // An ambiguous transport reply cannot grant authority. It also does
          // not withdraw the employee's previously saved notification choice.
          retainOptIn: !explicitFailure && error is _RegistrationUncertain,
        );
        if (_owns(attempt)) {
          state = BackgroundOrderAlertState(
            available: true,
            failed: true,
            failureReason: _cleanupFailed
                ? BackgroundOrderAlertFailure.cleanupFailed
                : failure,
            diagnostics: diagnostics.withResult(
              cleanupQuarantined: _cleanupFailed,
            ),
          );
          if (explicitFailure) unawaited(saveBackgroundAlertAttempt(state));
          _finishIntent();
        }
      }
    } finally {
      if (!_owns(attempt)) {
        // Android permission/token/bind may finish AFTER OFF. Do not release
        // ownership until late native authority is revoked; no new lane yet.
        final retain =
            attempt.retainOptInOnExit &&
            !_disposed &&
            !_off &&
            _identity == attempt.identity;
        await _revoke(bridge, suspend: retain, retainOptIn: retain);
      }
      if (identical(_active, attempt)) {
        _active = null;
        if (identical(_nativeOwner, attempt)) _nativeOwner = null;
        if (!attempt.done.isCompleted) attempt.done.complete();
        if (!_disposed && _tokenRefreshPending) {
          _kick(force: true);
        } else if (!_disposed && _intent != null) {
          _kick();
        }
      }
    }
  }

  void _armAuthorityRenewal() {
    _authorityRenewal?.cancel();
    _authorityRenewal = null;
    final deadline = _authorityExpiresAt;
    if (_dutyBlocked ||
        !_foreground ||
        !state.enabled ||
        deadline == null ||
        !_authorized(_generation) ||
        _off ||
        _explicitFailure)
      return;
    final now = ref.read(backgroundOrderAlertClockProvider)();
    var renewalAt = deadline.subtract(const Duration(minutes: 2));
    final throttled = _lastRegistrationAttempt?.add(const Duration(minutes: 1));
    if (throttled != null && renewalAt.isBefore(throttled))
      renewalAt = throttled;
    if (renewalAt.isAfter(deadline)) renewalAt = deadline;
    final generation = _generation;
    _authorityRenewal = Timer(
      renewalAt.isAfter(now) ? renewalAt.difference(now) : Duration.zero,
      () {
        _authorityRenewal = null;
        if (_current(generation) && _foreground) _kick();
      },
    );
  }

  void _publish(OnlineOrderInboxState inbox) {
    if (_expireIfDue() ||
        (_dutyBlocked && !state.deviceMode) ||
        !state.enabled ||
        _identity == null ||
        !_online ||
        _authorityExpiresAt == null ||
        !_foreground)
      return;
    final now = ref.read(onlineOrderInboxControllerProvider.notifier).now();
    if (state.deviceMode) {
      final sample = inbox.branchStatusReadAt;
      if (!_authorized(_generation) ||
          state.checking ||
          inbox.loading ||
          inbox.failure != null ||
          sample == null ||
          now.isBefore(sample) ||
          now.difference(sample) >
              OnlineOrderInboxController.defaultPollInterval * 2)
        return;
    }
    unawaited(
      _bridge!.pending({
        'identity': _identity,
        if (state.deviceMode) 'device_mode': true,
        'server_time': now.toIso8601String(),
        'requests': [
          for (final r in inbox.requests)
            if (r.status == OnlineOrderStatus.pending && !r.expiredAt(now))
              {'request_id': r.id, 'expires_at': r.expiresAt.toIso8601String()},
        ],
      }),
    );
  }

  void onPaused() => _pause(transientInactive: false);
  void onInactive() => _pause(transientInactive: true);

  void _pause({required bool transientInactive}) {
    _foreground = false;
    if (_dutyWriting &&
        !(transientInactive &&
            _permissionOverlay != null &&
            identical(_permissionOverlay, _dutyAttempt))) {
      unawaited(cancelShiftPreview());
    }
    _authorityRenewal?.cancel();
    _authorityRenewal = null;
  }

  void onResume() {
    _foreground = true;
    _wake();
    if (_expireIfDue()) return;
    if (_bridge is BackgroundAlertDutyBridge) {
      unawaited(_readDuty(verifyDevice: true));
      return;
    }
    if (_bridge != null) _kick(force: _tokenRefreshPending);
    _armAuthorityRenewal();
  }

  bool get needsDutyStop => _dutyBlocked && !state.enabled && !state.busy;

  bool get supportsShiftAlerts => _bridge is BackgroundAlertDutyBridge;

  bool get canPreviewShift =>
      _dutyAvailable &&
      _canStartConsent &&
      !_dutyWriting &&
      _foreground &&
      _identity != null &&
      _authorized(_generation) &&
      !state.enabled &&
      (!_dutyBlocked ||
          state.shiftPhase == ShiftAlertPhase.expired ||
          state.shiftPhase == ShiftAlertPhase.revoking) &&
      _active == null &&
      BackgroundOrderAlerts._nativeOwner == null &&
      BackgroundOrderAlerts._revocation == null &&
      !BackgroundOrderAlerts._cleanupFailed;
  // A lost legacy RPC response still quarantines that write. An explicit duty
  // reservation is a different lane: the server serializes the two and rejects
  // legacy registration while its immutable shift consent is pending/active.

  bool _dutyCurrent(int epoch, int gen) =>
      _dutyEpoch == epoch && _current(gen) && _foreground && _authorized(gen);

  // A failed menu/PIN read cannot revoke an independent notification grant.
  // Silence existing effects first. Only the dedicated status route revalidates it.
  BackgroundOrderAlertState _checkingDuty([ShiftAlertStatus? view]) {
    final device = view?.deviceMode ?? state.deviceMode;
    return BackgroundOrderAlertState(
      available: true,
      checking: true,
      deviceMode: device,
      lastVerifiedAt: device
          ? view?.lastVerifiedAt ?? state.lastVerifiedAt
          : null,
      shiftPhase: ShiftAlertPhase.pending,
    );
  }

  Future<void> _unverifiedDuty({
    bool staffRefused = false,
    ShiftAlertStatus? view,
  }) async {
    if (_dutyWriting) {
      await cancelShiftPreview();
      return;
    }
    final bridge = _bridge, identity = _identity, gen = _generation;
    if (bridge == null ||
        bridge is! BackgroundAlertDutyBridge ||
        identity == null ||
        state.shiftPhase == ShiftAlertPhase.expired ||
        state.shiftPhase == ShiftAlertPhase.revoking)
      return;
    if (staffRefused && state.deviceMode) {
      // Inbox stops polling when its PIN is refused. Detach that UI so
      // Android can still verify the independent device grant on a wake.
      // A revoked pairing is handled separately by the device-session gate.
      _dutyNeedsValidation = true;
      _dutyEpoch++;
      state = _checkingDuty();
      await _revoke(
        bridge,
        reason: BackgroundAlertRevocationReason.staffSessionChanged,
      );
      return;
    }
    if (!_dutyNeedsValidation) {
      _dutyNeedsValidation = true;
      _dutyEpoch++;
      state = _checkingDuty(view);
      _dutySuspension = (bridge as BackgroundAlertDutyBridge)
          .suspendDutyEffects(identity)
          .catchError((_) => false);
    }
    await _dutySuspension;
    if (staffRefused && _current(gen) && _foreground && _online)
      await _readDuty();
  }

  Future<void> _readDuty({
    ShiftAlertPreview? expected,
    String? expectedGeneration,
    bool verifyDevice = false,
  }) async {
    final barrier = Completer<void>();
    _dutyReadBarrier = barrier;
    try {
      await _applyDutyState(expected, expectedGeneration, verifyDevice);
    } finally {
      if (identical(_dutyReadBarrier, barrier)) _dutyReadBarrier = null;
      barrier.complete();
    }
  }

  Future<void> _applyDutyState(
    ShiftAlertPreview? expected,
    String? expectedGeneration,
    bool verifyDevice,
  ) async {
    final bridge = _bridge;
    if (bridge is! BackgroundAlertDutyBridge ||
        _identity == null ||
        !_foreground ||
        _dutyWriting)
      return;
    final gen = _generation, epoch = ++_dutyEpoch;
    final start = _proofClock();
    _dutyBlocked = true;
    final native = bridge as BackgroundAlertDutyBridge;
    final identity = _identity!;
    bool current() => _current(gen) && _foreground && _dutyEpoch == epoch;
    Future<Map?> read() async {
      try {
        return await native
            .dutyState(identity)
            .timeout(const Duration(seconds: 2), onTimeout: () => null);
      } catch (_) {
        return null;
      }
    }

    await _revocation;
    if (!current()) return;
    await _dutySuspension;
    if (!current()) return;
    var raw = await read();
    if (!current()) return;
    var view = ShiftAlertStatus.parse(raw);
    if (view != null &&
        (view.phase == ShiftAlertPhase.active ||
            view.phase == ShiftAlertPhase.pending)) {
      if (!_online || (view.deviceMode && !_authorized(gen))) {
        await _unverifiedDuty(view: view);
        return;
      }
      if (_dutyNeedsValidation ||
          (view.deviceMode && verifyDevice) ||
          (view.phase == ShiftAlertPhase.pending && raw?['opt_in'] == true)) {
        if (view.deviceMode) state = _checkingDuty(view);
        bool accepted;
        try {
          accepted = await native
              .revalidateDuty(identity)
              .timeout(const Duration(seconds: 15), onTimeout: () => false);
        } catch (_) {
          accepted = false;
        }
        if (!current()) return;
        raw = await read();
        if (!current()) return;
        view = ShiftAlertStatus.parse(raw);
        if (!accepted &&
            (view == null ||
                view.phase == ShiftAlertPhase.active ||
                view.phase == ShiftAlertPhase.pending)) {
          _dutyNeedsValidation = true;
          state = _checkingDuty(view);
          return;
        }
      }
    }
    if (view == null && expected == null && state.deviceMode && !_off) {
      // A timed out platform read is not evidence that the user opted out.
      // Keep the preference visible without claiming the till is ready.
      _dutyNeedsValidation = true;
      state = _checkingDuty();
      return;
    }
    _dutyNeedsValidation = false;
    _dutySuspension = null;
    _dutyAvailable = view?.available ?? false;
    _canStartConsent = view?.canStartConsent ?? false;
    final matchesIssue =
        expected == null ||
        (view?.phase == ShiftAlertPhase.active &&
            raw?['consent_id'] == expected.consentId &&
            raw?['registration_generation'] == expectedGeneration &&
            view?.end == expected.end &&
            view?.deviceMode == expected.deviceMode);
    if (view == null || !matchesIssue) {
      _clearDeadline();
      ref.read(boundShiftAlertProvider.notifier).state = null;
      state = const BackgroundOrderAlertState(
        available: true,
        failed: true,
        failureReason: BackgroundOrderAlertFailure.unavailable,
      );
      return;
    }
    final phase = view.phase;
    if (phase == ShiftAlertPhase.active &&
        expected == null &&
        (_off || BackgroundOrderAlerts._cleanupFailed)) {
      _dutyBlocked = true;
      _clearDeadline();
      state = const BackgroundOrderAlertState(
        available: true,
        failed: true,
        failureReason: BackgroundOrderAlertFailure.cleanupFailed,
      );
      return;
    }
    _dutyBlocked = phase != ShiftAlertPhase.none;
    if (phase == ShiftAlertPhase.none) {
      if (state.shiftPhase != null || state.checking) {
        _clearDeadline();
        state = const BackgroundOrderAlertState(available: true);
      }
      ref.read(boundShiftAlertProvider.notifier).state = null;
      _kick(force: _tokenRefreshPending);
      _armAuthorityRenewal();
      return;
    }
    _authorityRenewal?.cancel();
    _clearDeadline();
    if (phase == ShiftAlertPhase.active &&
        start.add(view.remaining!).isAfter(_proofClock())) {
      if (expected != null)
        _off = false; // New, explicit consent may follow A's durable OFF.
      _boundDutyIdentity = _identity;
      final effective = start.add(view.remaining!);
      _authorityExpiresAt = effective;
      if (view.deviceMode) {
        // This grant never extends a shift or a PIN. Android verifies the
        // pairing on its own clock. Don't schedule a multi-decade Dart timer.
        ref.read(boundShiftAlertProvider.notifier).state = null;
        final restored = !state.enabled || !state.deviceMode;
        state = BackgroundOrderAlertState(
          available: true,
          enabled: true,
          deviceMode: true,
          lastVerifiedAt:
              view.lastVerifiedAt ??
              expected?.serverTime ??
              state.lastVerifiedAt,
          shiftPhase: phase,
        );
        if (restored) _publish(ref.read(onlineOrderInboxControllerProvider));
        return;
      }
      _authorityExpiry = Timer(effective.difference(_proofClock()), () {
        if (_current(gen)) _expireAuthority();
      });
      ref.read(boundShiftAlertProvider.notifier).state = (
        identity: _identity!,
        end: effective,
      );
      state = BackgroundOrderAlertState(
        available: true,
        enabled: true,
        authorizedUntil: view.end,
        shiftPhase: phase,
      );
      return;
    }
    ref.read(boundShiftAlertProvider.notifier).state = null;
    state = BackgroundOrderAlertState(
      available: true,
      shiftPhase: phase,
      deviceMode: view.deviceMode,
      checking: phase == ShiftAlertPhase.pending,
      lastVerifiedAt: view.lastVerifiedAt,
      authorizationExpired:
          phase == ShiftAlertPhase.expired || phase == ShiftAlertPhase.active,
    );
  }

  Future<ShiftAlertPreview?> previewShift({
    void Function()? onNoApprovedShift,
  }) async {
    final genAtTap = _generation;
    final initialRead = _dutyReadBarrier?.future;
    if (initialRead != null) await initialRead;
    final initialRegistration = _active?.done.future;
    if (initialRegistration != null) await initialRegistration;
    if (!_current(genAtTap)) return null;
    if (!canPreviewShift &&
        !_dutyWriting &&
        _foreground &&
        _online &&
        !state.enabled) {
      await _readDuty();
    }
    if (!_current(genAtTap)) return null;
    final endpoint = ref.read(backgroundOrderAlertEndpointProvider);
    final bridge = _bridge;
    if (!canPreviewShift ||
        bridge is! BackgroundAlertDutyBridge ||
        endpoint == null) {
      if (!_dutyWriting && !state.enabled && _foreground) {
        ref.read(dutyActivationIssueProvider.notifier).state =
            DutyActivationIssue.unavailable;
      }
      return null;
    }
    ref.read(dutyActivationIssueProvider.notifier).state = null;
    final native = bridge as BackgroundAlertDutyBridge;
    final gen = _generation, epoch = ++_dutyEpoch, identity = _identity!;
    bool current() => _dutyCurrent(epoch, gen);
    _dutyWriting = true;
    _canStartConsent = false;
    _dutyBlocked = true;
    state = const BackgroundOrderAlertState(
      available: true,
      busy: true,
      shiftPhase: ShiftAlertPhase.pending,
    );
    _DutyAttempt? staged;
    var issue = DutyActivationIssue.unavailable;
    try {
      final prep = await native.prepareDutyPreview({
        'identity': identity,
        'endpoint': endpoint,
      });
      if (!dutyFields(prep, {
            'installation_id',
            'consent_id',
            'generation',
            'revoke_hash',
          }) ||
          !dutyId(prep!['installation_id']) ||
          !dutyId(prep['consent_id']) ||
          prep['generation'] is! int ||
          (prep['generation'] as int) < 0 ||
          !dutyHash(prep['revoke_hash'])) {
        throw const FormatException();
      }
      staged = _DutyAttempt(
        identity,
        prep['installation_id'],
        prep['consent_id'],
        prep['generation'],
        native,
        endpoint,
      );
      if (!current()) {
        await native.cancelDuty(staged.fence);
        return null;
      }
      _dutyAttempt = staged;
      final sentAt = _proofClock();
      final raw =
          await ref.read(shiftAlertRpcProvider)(ShiftAlertCall.preview, {
            'p_installation_id': staged.installation,
            'p_consent_id': staged.consent,
            'p_revoke_hash': prep['revoke_hash'],
          }, current);
      if (!current()) return null;
      if (raw is Map &&
          raw['ok'] == false &&
          raw['error'] == 'no_approved_duty') {
        onNoApprovedShift?.call();
        await cancelShiftPreview();
        return null;
      }
      issue = DutyActivationIssue.fromReply(raw, enrolling: false);
      final preview = ShiftAlertPreview.parse(
        raw,
        consent: staged.consent,
        issued: false,
        currentDeviceId: _lastDeviceContext?.deviceId,
      );
      if (preview == null) throw const FormatException();
      final remaining = preview.end.difference(preview.serverTime);
      const ttl = Duration(minutes: 5);
      staged.previewStarted = sentAt;
      staged.confirmBy = sentAt.add(remaining < ttl ? remaining : ttl);
      if (!_proofClock().isBefore(staged.confirmBy!))
        throw const FormatException();
      staged.preview = preview;
      return preview;
    } catch (_) {
      if (current()) {
        ref.read(dutyActivationIssueProvider.notifier).state = issue;
        await cancelShiftPreview();
      }
      return null;
    }
  }

  /// Only the affirmative response to the dialog may call this entry point.
  /// Neither token refresh nor resume can replay an issued enrollment.
  Future<bool> confirmShift(ShiftAlertPreview preview) async {
    final staged = _dutyAttempt;
    if (staged == null || !identical(staged.preview, preview) || !_dutyWriting)
      return false;
    staged.preview = null; // consume once, including ambiguous replies
    final gen = _generation, epoch = _dutyEpoch;
    bool current() =>
        _dutyCurrent(epoch, gen) && identical(staged, _dutyAttempt);
    bool withinConfirmation() =>
        !_proofClock().isBefore(staged.previewStarted!) &&
        _proofClock().isBefore(staged.confirmBy!);
    if (!current() || !withinConfirmation()) {
      if (current()) {
        ref.read(dutyActivationIssueProvider.notifier).state =
            DutyActivationIssue.stale;
      }
      await cancelShiftPreview();
      return false;
    }
    var issue = DutyActivationIssue.unavailable;
    try {
      // Android's permission overlay may report inactive and deliver its result
      // before resumed. Keep only this exact unarmed consent, bounded by its own
      // preview window; hidden/paused, OFF and identity change invalidate it.
      _permissionOverlay = staged;
      try {
        final permission = await staged.bridge
            .requestDutyPermission({
              ...staged.fence,
              'endpoint': staged.endpoint,
            })
            .timeout(
              staged.confirmBy!.difference(_proofClock()),
              onTimeout: () => false,
            );
        if (!permission ||
            !identical(_dutyAttempt, staged) ||
            _dutyEpoch != epoch ||
            !_current(gen)) {
          if (!permission &&
              identical(_dutyAttempt, staged) &&
              _dutyEpoch == epoch &&
              _current(gen)) {
            ref
                .read(dutyActivationIssueProvider.notifier)
                .state = withinConfirmation()
                ? DutyActivationIssue.permission
                : DutyActivationIssue.stale;
          }
          if (identical(_dutyAttempt, staged)) await cancelShiftPreview();
          return false;
        }
        if (!_foreground && withinConfirmation()) {
          _resume ??= Completer<void>();
          await _resume!.future.timeout(
            staged.confirmBy!.difference(_proofClock()),
          );
        }
      } finally {
        if (identical(_permissionOverlay, staged)) _permissionOverlay = null;
      }
      if (!current() || !withinConfirmation()) {
        if (current()) {
          ref.read(dutyActivationIssueProvider.notifier).state =
              DutyActivationIssue.stale;
        }
        if (identical(_dutyAttempt, staged)) await cancelShiftPreview();
        return false;
      }
      // Renewing a previous pairing can require two Firebase operations. Bound
      // the wait before enrollment and ignore a late result after cancellation.
      final remaining = staged.confirmBy!.difference(_proofClock());
      const limit = Duration(seconds: 60);
      final prep = await staged.bridge
          .prepareDuty({...staged.fence, 'endpoint': staged.endpoint})
          .timeout(
            remaining < limit ? remaining : limit,
            onTimeout: () => const {'failure_reason': 'token_unavailable'},
          );
      if (!current()) return false;
      if (dutyFields(prep, {'failure_reason'})) {
        issue = switch (prep!['failure_reason']) {
          'channel_blocked' => DutyActivationIssue.channel,
          'firebase_unavailable' => DutyActivationIssue.firebase,
          'token_unavailable' => DutyActivationIssue.token,
          _ => DutyActivationIssue.unavailable,
        };
        throw const FormatException();
      }
      if (!dutyFields(prep, {
            'installation_id',
            'consent_id',
            'generation',
            'status_secret',
            'fcm_token',
          }) ||
          prep!['installation_id'] != staged.installation ||
          prep['consent_id'] != staged.consent ||
          prep['generation'] is! int ||
          prep['generation'] != staged.generation ||
          !dutyHash(prep['status_secret']) ||
          prep['fcm_token'] is! String ||
          !RegExp(r'^[^\s\x00-\x1f\x7f]{20,4096}$').hasMatch(prep['fcm_token']))
        throw const FormatException();
      if (!withinConfirmation()) {
        issue = DutyActivationIssue.stale;
        throw const FormatException();
      }
      issue = DutyActivationIssue.unconfirmed;
      final raw = await ref.read(shiftAlertRpcProvider)(
        preview.deviceMode
            ? ShiftAlertCall.enrollDevice
            : ShiftAlertCall.enroll,
        {
          'p_installation_id': staged.installation,
          'p_consent_id': staged.consent,
          'p_consent': true,
          if (!preview.deviceMode) 'p_shift_id': preview.scopeId,
          'p_policy_revision': preview.revision,
          'p_expected_deadline': preview.endWire,
          'p_status_secret': prep['status_secret'],
          'p_fcm_token': prep['fcm_token'],
        },
        current,
      );
      if (!current()) return false;
      issue = DutyActivationIssue.fromReply(raw, enrolling: true);
      final issued = ShiftAlertPreview.parse(
        raw,
        consent: staged.consent,
        issued: true,
        currentDeviceId: _lastDeviceContext?.deviceId,
      );
      if (issued == null || !preview.matches(issued))
        throw const FormatException();
      issue = DutyActivationIssue.binding;
      final bound = await staged.bridge.bindDuty({
        ...staged.fence,
        'installation_id': staged.installation,
        'registration_id': raw!['registration_id'],
        'registration_generation': raw['generation'],
        'shift_id': issued.scopeId,
        if (issued.deviceMode) 'device_mode': true,
        'policy_revision': issued.revision,
        'authority_expires_at': raw['authority_expires_at'],
        'server_time': raw['server_time'],
        'endpoint': staged.endpoint,
      });
      if (!current()) return false;
      if (!bound) throw const FormatException();
      _dutyWriting = false;
      _dutyAttempt = null;
      await _readDuty(
        expected: issued,
        expectedGeneration: raw['generation'] as String,
      );
      if (state.shiftPhase != ShiftAlertPhase.active || !state.enabled) {
        if (_current(gen) && !_dutyWriting && !state.enabled) {
          ref.read(dutyActivationIssueProvider.notifier).state =
              DutyActivationIssue.binding;
        }
        await staged.bridge.cancelDuty(staged.fence);
        return false;
      }
      return state.shiftPhase == ShiftAlertPhase.active && state.enabled;
    } catch (_) {
      if (current())
        ref.read(dutyActivationIssueProvider.notifier).state = issue;
      if (identical(staged, _dutyAttempt)) await cancelShiftPreview();
      return false;
    }
  }

  Future<void> cancelShiftPreview([ShiftAlertPreview? expected]) async {
    if (expected != null && !identical(expected, _dutyAttempt?.preview)) return;
    if (!_dutyWriting) return;
    final gen = _generation, epoch = ++_dutyEpoch;
    final staged = _dutyAttempt;
    _dutyWriting = false;
    _dutyAttempt = null;
    _wake();
    if (staged != null) {
      try {
        await staged.bridge.cancelDuty(staged.fence);
      } catch (_) {
        /* Native owns durable revocation. */
      }
    }
    if (_disposed || gen != _generation || epoch != _dutyEpoch) return;
    state = const BackgroundOrderAlertState(
      available: true,
      shiftPhase: ShiftAlertPhase.revoking,
    );
    if (_foreground) await _readDuty();
  }

  Future<bool> consumeInboxTap() async {
    if (_identity == null || _bridge == null || !_foreground || !_online)
      return false;
    final gen = _generation;
    final tapped = await _bridge!.consumeInboxTap();
    return _current(gen) && tapped;
  }
}

final backgroundOrderAlertsProvider =
    NotifierProvider<BackgroundOrderAlerts, BackgroundOrderAlertState>(
      BackgroundOrderAlerts.new,
    );
