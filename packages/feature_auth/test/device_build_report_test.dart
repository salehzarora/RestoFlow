import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';

class _Transport implements SyncRpcTransport {
  _Transport({this.type = 'pos'});
  final String type;
  String session = 'first';
  final reports = <Map<String, dynamic>>[];
  FutureOr<Object?> Function() onReport = () => true;
  FutureOr<Object?> Function()? onHeartbeat;

  Map<String, Object?> get context => {
    'ok': true,
    'device_id': 'device',
    'device_session_id': session,
    'organization_id': 'org',
    'restaurant_id': 'restaurant',
    'branch_id': 'branch',
    'device_type': type,
  };

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    switch (function) {
      case 'restore_device_session':
        return context;
      case 'heartbeat_device_session':
        return onHeartbeat == null ? context : onHeartbeat!();
      case 'report_device_build':
        reports.add(params);
        return onReport();
      default:
        throw StateError('Unexpected function $function');
    }
  }
}

Future<SupabaseDevicePairingRepository> _restore(
  _Transport transport, {
  int? build,
}) async {
  final store = InMemoryDeviceSessionSecretStore();
  await store.write(
    const DeviceSessionCredential(deviceId: 'device', sessionToken: 'fixture'),
  );
  final guarded = DeviceSessionGuardedTransport(transport);
  final repo = build == null
      ? SupabaseDevicePairingRepository(transport: guarded, secretStore: store)
      : SupabaseDevicePairingRepository(
          transport: guarded,
          secretStore: store,
          buildNumber: build,
        );
  expect(await repo.restoreOutcome(), isA<DeviceSessionRestored>());
  expect(transport.reports, isEmpty);
  return repo;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'compile-time opt-in uses the configured Android version code',
    () async {
      const configured = int.fromEnvironment('BIZBOT_DEVICE_BUILD');
      final transport = _Transport();
      final repo = await _restore(transport);
      expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
      if (configured > 0 && configured <= 2100000000) {
        expect(transport.reports.single['p_build_number'], configured);
      } else {
        expect(transport.reports, isEmpty);
      }
    },
  );

  for (final type in ['pos', 'kds', 'kiosk']) {
    test('$type reports once after a matching heartbeat', () async {
      final transport = _Transport(type: type);
      final repo = await _restore(transport, build: 106);
      expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
      expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
      expect(transport.reports.single, {
        'p_device_id': 'device',
        'p_device_session_id': 'first',
        'p_session_token': 'fixture',
        'p_build_number': 106,
      });
    });
  }

  test('missing or invalid version codes do not generate telemetry', () async {
    for (final build in [0, -1, 2100000001]) {
      final transport = _Transport();
      final repo = await _restore(transport, build: build);
      expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
      expect(transport.reports, isEmpty);
    }
  });

  test('failed, rejected and mismatched heartbeats do not report', () async {
    final transport = _Transport();
    final repo = await _restore(transport, build: 101);
    transport.onHeartbeat = () => throw TimeoutException('test');
    expect(await repo.heartbeat(), DeviceHeartbeatResult.offline);
    transport.onHeartbeat = () => {...transport.context, 'branch_id': 'other'};
    expect(await repo.heartbeat(), DeviceHeartbeatResult.unavailable);
    transport.onHeartbeat = () => {'ok': false, 'error': 'invalid_session'};
    expect(await repo.heartbeat(), DeviceHeartbeatResult.invalidSession);
    expect(transport.reports, isEmpty);
  });

  test('unavailable reports never block and retries are bounded', () async {
    final transport = _Transport();
    final repo = await _restore(transport, build: 101);
    transport.onReport = () => throw const SyncTransportException(
      SyncTransportErrorKind.server,
      code: 'PGRST202',
    );
    expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
    transport.onReport = () => false;
    for (var i = 0; i < 6; i++) {
      expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
      expect(repo.protectedCallsBlocked, isFalse);
    }
    expect(transport.reports, hasLength(3));
    expect(repo.activeDevice?.deviceSessionId, 'first');
  });

  test('late old-session success cannot silence the current report', () async {
    final transport = _Transport();
    final repo = await _restore(transport, build: 101);
    final old = Completer<bool>();
    transport.onReport = () => old.future;
    expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
    expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
    expect(transport.reports, hasLength(1));
    transport.session = 'second';
    transport.onReport = () => false;
    expect(await repo.restoreOutcome(), isA<DeviceSessionRestored>());
    expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
    old.complete(true);
    transport.onReport = () => true;
    expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
    expect(await repo.heartbeat(), DeviceHeartbeatResult.active);
    expect(transport.reports.map((r) => r['p_device_session_id']), [
      'first',
      'second',
      'second',
    ]);
  });
}
