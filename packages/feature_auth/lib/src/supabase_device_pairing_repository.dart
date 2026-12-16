import 'dart:async';

import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_core/restoflow_core.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';

/// BIZBOT's token-proven device pairing, restore and activity client.
/// Only an explicit invalid_session verdict destroys a credential. Unknown
/// replies block protected work but preserve the credential for recovery.
/// Credential mutations are serialized and generation-bound: an old request
/// cannot clear a newer pairing, even when its response arrives late.
class SupabaseDevicePairingRepository
    implements
        DevicePairingRepository,
        DeviceSessionOutcomeManager,
        DeviceSessionHeartbeatManager,
        DeviceSessionRecoveryManager,
        DeviceSessionLocalRepairManager {
  SupabaseDevicePairingRepository({
    required SyncRpcTransport transport,
    required DeviceSessionSecretStore secretStore,
    int buildNumber = const int.fromEnvironment('BIZBOT_DEVICE_BUILD'),
  }) : _transport = transport,
       _buildNumber = buildNumber,
       _store = secretStore;

  final SyncRpcTransport _transport;
  final int _buildNumber;
  _DeviceBuildReport? _buildReport;
  final DeviceSessionSecretStore _store;
  final _changes = StreamController<DeviceSessionChange>.broadcast();
  DeviceContext? _activeDevice;
  int _generation = 0;
  bool _protectedBlocked = false;
  final _blockChanges = StreamController<bool>.broadcast();
  @override
  bool get protectedCallsBlocked => _protectedBlocked;
  @override
  Stream<bool> get protectedCallBlockChanges => _blockChanges.stream;
  String? _expectedDeviceType;
  Future<void> _mutations = Future<void>.value();
  Future<void>? _unpairDone;
  int _malformedReplies = 0;
  bool _restorePending = false;
  // A local clear may remove the token before another key deletion throws.
  // Keep the pre-clear secret in memory until a serialized write repairs it.
  DeviceSessionCredential? _pendingCredentialRepair;
  @override
  int get consecutiveUnavailable => _malformedReplies;

  @override
  DeviceContext? get activeDevice => _activeDevice;
  @override
  Stream<DeviceSessionChange> get sessionChanges => _changes.stream;

  void _publish(
    DeviceContext? context, {
    bool invalidSession = false,
    bool unavailable = false,
  }) {
    _activeDevice = context;
    if (context == null) _buildReport = null;
    _changes.add(
      DeviceSessionChange(
        context,
        invalidSession: invalidSession,
        unavailable: unavailable,
        expectedDeviceType: _expectedDeviceType,
      ),
    );
  }

  void _block() {
    if (!_protectedBlocked) _blockChanges.add(true);
    _protectedBlocked = true;
    if (_transport case final DeviceSessionGuardedTransport guarded)
      guarded.block();
  }

  void _allow() {
    if (_protectedBlocked) _blockChanges.add(false);
    _restorePending = false;
    _malformedReplies = 0;
    _protectedBlocked = false;
    if (_transport case final DeviceSessionGuardedTransport guarded)
      guarded.allow();
  }

  Future<bool> _mutate(int generation, Future<void> Function() action) {
    final next = _mutations.then((_) async {
      if (generation != _generation) return false;
      await action();
      return generation == _generation;
    });
    _mutations = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  Future<bool> _repairCredential(int generation) async {
    final credential = _pendingCredentialRepair;
    if (credential == null) return generation == _generation;
    final context = _activeDevice;
    final written = await _mutate(generation, () async {
      await _store.write(credential);
      if (context != null) await _writeContextCache(context);
    });
    if (written && identical(_pendingCredentialRepair, credential)) {
      _pendingCredentialRepair = null;
    }
    return written;
  }

  @override
  Future<Result<DeviceContext, PairingFailure>> pairWithCode({
    required String code,
    required String deviceType,
  }) async {
    final generation = ++_generation;
    _pendingCredentialRepair = null;
    _restorePending = false;
    _unpairDone = null; // Only a new pairing supersedes explicit local unpair.
    _expectedDeviceType = deviceType;
    _block();
    _publish(null);
    final Object? raw;
    try {
      raw = await _transport.invoke('redeem_device_pairing', {
        'p_enrollment_code': code.trim(),
        'p_device_type': deviceType,
      });
    } on SyncTransportException catch (e) {
      return Failure(PairingFailure(_mapTransport(e)));
    } catch (_) {
      return const Failure(PairingFailure(PairingFailureKind.network));
    }
    if (generation != _generation) {
      return const Failure(PairingFailure(PairingFailureKind.unknown));
    }
    if (raw is! Map || raw['ok'] != true) {
      return Failure(
        PairingFailure(_mapError(raw is Map ? raw['error']?.toString() : null)),
      );
    }
    final deviceId = _string(raw['device_id']);
    final token = _string(raw['session_token']);
    final context = deviceId == null ? null : _contextFrom(raw, deviceId);
    if (token == null || context == null || context.deviceType != deviceType) {
      return const Failure(PairingFailure(PairingFailureKind.unknown));
    }
    final written = await _mutate(generation, () async {
      await _store.write(
        DeviceSessionCredential(deviceId: deviceId!, sessionToken: token),
      );
      await _writeContextCache(context);
    });
    if (!written)
      return const Failure(PairingFailure(PairingFailureKind.unknown));
    _allow();
    _publish(context);
    return Success(context);
  }

  @override
  Future<DeviceContext?> restore({String? expectedDeviceType}) async =>
      switch (await restoreOutcome(expectedDeviceType: expectedDeviceType)) {
        DeviceSessionRestored(:final context) => context,
        _ => null,
      };

  @override
  Future<DeviceRestoreOutcome> restoreOutcome({
    String? expectedDeviceType,
  }) async {
    final waitingGeneration = _generation;
    while (_unpairDone != null) {
      await _unpairDone;
      if (waitingGeneration != _generation) {
        return const DeviceSessionRestoreSuperseded();
      }
    }
    _expectedDeviceType = expectedDeviceType;
    _restorePending = true;
    final generation = ++_generation;
    final DeviceSessionCredential? cred;
    try {
      if (!await _repairCredential(generation))
        return const DeviceSessionRestoreSuperseded();
      cred = await _store.read();
    } catch (_) {
      if (generation != _generation)
        return const DeviceSessionRestoreSuperseded();
      _malformedReplies = 0;
      return DeviceSessionRestoreOffline(cachedContext: _activeDevice);
    }
    if (generation != _generation)
      return const DeviceSessionRestoreSuperseded();
    if (cred == null) {
      _restorePending = false;
      _block();
      _publish(null);
      if (!await _mutate(generation, _clearContextCache))
        return const DeviceSessionRestoreSuperseded();
      return const DeviceSessionRestoreRejected();
    }
    final Object? raw;
    try {
      raw = await _transport.invoke('restore_device_session', {
        'p_device_id': cred.deviceId,
        'p_session_token': cred.sessionToken,
      });
    } catch (_) {
      if (generation != _generation)
        return const DeviceSessionRestoreSuperseded();
      _malformedReplies = 0;
      final cached =
          _activeDevice ??
          await _readContextCache(
            expectedDeviceId: cred.deviceId,
            expectedDeviceType: expectedDeviceType,
          );
      if (generation != _generation)
        return const DeviceSessionRestoreSuperseded();
      if (cached != null && _activeDevice == null) _publish(cached);
      return DeviceSessionRestoreOffline(cachedContext: cached);
    }
    if (generation != _generation)
      return const DeviceSessionRestoreSuperseded();
    if (_invalidSession(raw)) {
      if (!await _reject(generation))
        return const DeviceSessionRestoreSuperseded();
      return DeviceSessionRestoreRejected(reason: _reason(raw));
    }
    final context = raw is Map && raw['ok'] == true
        ? _contextFrom(raw, cred.deviceId)
        : null;
    if (context == null ||
        (expectedDeviceType != null &&
            context.deviceType != expectedDeviceType)) {
      final cached =
          _activeDevice ??
          await _readContextCache(
            expectedDeviceId: cred.deviceId,
            expectedDeviceType: expectedDeviceType,
          );
      return _unavailable(generation, cached);
    }
    if (!await _mutate(generation, () => _writeContextCache(context))) {
      return const DeviceSessionRestoreSuperseded();
    }
    _allow();
    _publish(context);
    return DeviceSessionRestored(context);
  }

  DeviceRestoreOutcome _unavailable(int generation, DeviceContext? cached) {
    if (generation != _generation)
      return const DeviceSessionRestoreSuperseded();
    _recordMalformed();
    _publish(cached, unavailable: true);
    return DeviceSessionRestoreUnavailable(cachedContext: cached);
  }

  void _recordMalformed() {
    _malformedReplies++;
    if (_malformedReplies >= 2) _block();
  }

  DeviceHeartbeatResult _offline() {
    _malformedReplies = 0;
    return DeviceHeartbeatResult.offline;
  }

  @override
  Future<DeviceHeartbeatResult> heartbeat() async {
    final generation = _generation;
    final context = _activeDevice;
    if (context == null) {
      return _restorePending && _expectedDeviceType != null
          ? _restoreHeartbeat(_expectedDeviceType)
          : DeviceHeartbeatResult.superseded;
    }
    final DeviceSessionCredential? cred;
    try {
      if (!await _repairCredential(generation))
        return DeviceHeartbeatResult.superseded;
      cred = await _store.read();
    } catch (_) {
      if (generation != _generation) return DeviceHeartbeatResult.superseded;
      return _offline();
    }
    if (generation != _generation) return DeviceHeartbeatResult.superseded;
    if (cred == null || cred.deviceId != context.deviceId) {
      return _offline();
    }
    final Object? raw;
    try {
      raw = await _transport.invoke('heartbeat_device_session', {
        'p_device_id': cred.deviceId,
        'p_session_token': cred.sessionToken,
      });
    } on SyncTransportException catch (e) {
      if (generation != _generation) return DeviceHeartbeatResult.superseded;
      // PostgREST schema-cache miss and PostgreSQL undefined_function:
      // additive deployment, not a revoked device. Retry at the next cadence.
      if (e.code == 'PGRST202' || e.code == '42883' || e.code == '404') {
        if (_protectedBlocked || _restorePending) {
          return _restoreHeartbeat(_expectedDeviceType ?? context.deviceType);
        }
        _malformedReplies = 0;
        return DeviceHeartbeatResult.unsupported;
      }
      return _offline();
    } catch (_) {
      if (generation != _generation) return DeviceHeartbeatResult.superseded;
      return _offline();
    }
    if (generation != _generation) return DeviceHeartbeatResult.superseded;
    if (_invalidSession(raw)) {
      return await _reject(generation)
          ? DeviceHeartbeatResult.invalidSession
          : DeviceHeartbeatResult.superseded;
    }
    final returned = raw is Map && raw['ok'] == true
        ? _contextFrom(raw, cred.deviceId)
        : null;
    if (returned == null ||
        returned.deviceSessionId != context.deviceSessionId ||
        returned.organizationId != context.organizationId ||
        returned.restaurantId != context.restaurantId ||
        returned.branchId != context.branchId ||
        returned.deviceType != context.deviceType) {
      _recordMalformed();
      return DeviceHeartbeatResult.unavailable;
    }
    _allow();
    // Reporting is optional and never participates in the session verdict.
    final session = returned.deviceSessionId;
    if (_buildNumber > 0 && _buildNumber <= 2100000000 && session != null) {
      if (_buildReport?.sessionId != session) {
        _buildReport = _DeviceBuildReport(session);
      }
      unawaited(_buildReport!.send(_transport, cred, _buildNumber));
    }
    return DeviceHeartbeatResult.active;
  }

  Future<bool> _reject(int generation) async {
    if (generation != _generation) return false;
    _pendingCredentialRepair = null;
    _restorePending = false;
    _block();
    if (await _mutate(generation, () async {
      await _store.clear();
      await _clearContextCache();
    })) {
      _publish(null, invalidSession: true);
      return true;
    }
    return false;
  }

  Future<DeviceHeartbeatResult> _restoreHeartbeat(String? expectedType) async {
    final outcome = await restoreOutcome(expectedDeviceType: expectedType);
    return switch (outcome) {
      DeviceSessionRestored() => DeviceHeartbeatResult.active,
      DeviceSessionRestoreRejected() => DeviceHeartbeatResult.invalidSession,
      DeviceSessionRestoreOffline() => DeviceHeartbeatResult.offline,
      DeviceSessionRestoreUnavailable() => DeviceHeartbeatResult.unavailable,
      DeviceSessionRestoreSuperseded() => DeviceHeartbeatResult.superseded,
    };
  }

  @override
  Future<void> unpair() => _unpair(localOnly: false);

  @override
  Future<void> clearLocalPairing() => _unpair(localOnly: true);

  Future<void> _unpair({required bool localOnly}) async {
    final previousContext = _activeDevice;
    final previousBlocked = _protectedBlocked;
    final previousUnavailable = _malformedReplies;
    final previousRestorePending = _restorePending;
    DeviceSessionCredential? credential = _pendingCredentialRepair;
    _pendingCredentialRepair = null;
    _restorePending = false;
    _malformedReplies = 0;
    final done = Completer<void>();
    _unpairDone = done.future;
    final generation = ++_generation;
    _block();
    _publish(null);
    try {
      try {
        credential ??= await _store.read();
      } catch (_) {
        if (localOnly) rethrow;
      }
      if (generation != _generation) return;
      final cred = credential;
      if (!localOnly && cred != null) {
        try {
          await _transport.invoke('revoke_device_session', {
            'p_device_id': cred.deviceId,
            'p_session_token': cred.sessionToken,
          });
        } catch (_) {
          // Explicit local unpair remains available offline.
        }
      }
      await _mutate(generation, () async {
        await _store.clear();
        await _clearContextCache();
      });
    } catch (_) {
      if (generation == _generation) {
        if (localOnly) {
          _pendingCredentialRepair = credential;
          // Minimize the crash window after a partially completed deletion.
          // If storage is still unavailable, later verification retries this.
          try {
            await _repairCredential(generation);
          } catch (_) {}
        }
        if (generation != _generation) rethrow;
        if (localOnly && !previousBlocked) _allow();
        _malformedReplies = previousUnavailable;
        _restorePending = previousRestorePending || _protectedBlocked;
        _publish(
          previousContext,
          unavailable: _protectedBlocked || previousUnavailable > 0,
        );
      }
      rethrow;
    } finally {
      if (identical(_unpairDone, done.future)) _unpairDone = null;
      done.complete();
    }
  }

  Future<void> _writeContextCache(DeviceContext context) async {
    final Object store = _store;
    if (store is! DeviceContextCacheStore) return;
    try {
      await store.writeCachedContext(context);
    } catch (_) {}
  }

  Future<DeviceContext?> _readContextCache({
    required String expectedDeviceId,
    required String? expectedDeviceType,
  }) async {
    final Object store = _store;
    if (store is! DeviceContextCacheStore) return null;
    try {
      final cached = await store.readCachedContext(
        expectedDeviceId: expectedDeviceId,
      );
      if (cached == null ||
          !cached.isPaired ||
          (expectedDeviceType != null &&
              cached.deviceType != expectedDeviceType))
        return null;
      return cached;
    } catch (_) {
      return null;
    }
  }

  Future<void> _clearContextCache() async {
    final Object store = _store;
    if (store is! DeviceContextCacheStore) return;
    try {
      await store.clearCachedContext();
    } catch (_) {}
  }

  static String? _string(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  static DeviceContext? _contextFrom(Map raw, String deviceId) {
    final org = _string(raw['organization_id']);
    final restaurant = _string(raw['restaurant_id']);
    final branch = _string(raw['branch_id']);
    final session = _string(raw['device_session_id']);
    final type = _string(raw['device_type']);
    if (org == null ||
        restaurant == null ||
        branch == null ||
        session == null ||
        raw['device_id'] != deviceId ||
        !const {'pos', 'kds', 'kiosk'}.contains(type))
      return null;
    return DeviceContext(
      organizationId: org,
      branchId: branch,
      restaurantId: restaurant,
      deviceId: deviceId,
      deviceType: type,
      deviceSessionId: session,
    );
  }

  static bool _invalidSession(Object? raw) =>
      raw is Map && raw['ok'] == false && raw['error'] == 'invalid_session';

  static DeviceSessionRejectionReason _reason(Object? raw) =>
      switch (raw is Map ? raw['reason'] : null) {
        'expired' => DeviceSessionRejectionReason.expired,
        'revoked' => DeviceSessionRejectionReason.revoked,
        _ => DeviceSessionRejectionReason.invalid,
      };

  static PairingFailureKind _mapError(String? error) => switch (error) {
    'invalid_code' => PairingFailureKind.invalidCode,
    'expired' => PairingFailureKind.expired,
    'wrong_type' => PairingFailureKind.wrongScope,
    'invalid_type' => PairingFailureKind.invalidCode,
    'locked' => PairingFailureKind.lockedOut,
    'permission_denied' => PairingFailureKind.denied,
    _ => PairingFailureKind.unknown,
  };

  static PairingFailureKind _mapTransport(SyncTransportException e) =>
      switch (e.kind) {
        SyncTransportErrorKind.auth => PairingFailureKind.denied,
        SyncTransportErrorKind.transient => PairingFailureKind.network,
        SyncTransportErrorKind.server ||
        SyncTransportErrorKind.unknown => PairingFailureKind.unknown,
      };
}

/// Keep only an in-memory handle and retry budget per validated session.
/// A late response from an old pairing cannot affect the new report.
class _DeviceBuildReport {
  _DeviceBuildReport(this.sessionId);

  final String sessionId;
  int _attempts = 0;
  bool _pendingOrReported = false;

  Future<void> send(
    SyncRpcTransport transport,
    DeviceSessionCredential credential,
    int build,
  ) async {
    if (_pendingOrReported || _attempts >= 3) return;
    _pendingOrReported = true;
    _attempts++;
    try {
      final result = await transport.invoke('report_device_build', {
        'p_device_id': credential.deviceId,
        'p_device_session_id': sessionId,
        'p_session_token': credential.sessionToken,
        'p_build_number': build,
      });
      _pendingOrReported = result == true;
    } catch (_) {
      // An older server or network failure only postpones this diagnostic.
      _pendingOrReported = false;
    }
  }
}
