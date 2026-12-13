import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/widgets/online_order_inbox_sheet.dart';
import 'package:restoflow_pos/src/state/background_alert_duty.dart';
import 'package:restoflow_pos/src/widgets/background_alert_activation_panel.dart';
import 'package:flutter/services.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/media/background_order_alert_bridge.dart';
import 'package:restoflow_pos/src/state/background_order_alerts.dart';
import 'package:restoflow_pos/src/state/background_alert_attempt_report.dart';
import 'package:restoflow_pos/src/state/background_alert_delegation.dart';
import 'package:restoflow_pos/src/state/online_order_inbox_controller.dart';
import 'package:restoflow_pos/src/state/pos_offline_state.dart';
import 'package:restoflow_pos/src/state/pos_session.dart';
import 'package:restoflow_pos/src/state/pos_device_context.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'online_order_inbox_fixtures.dart';

final _identity = StateProvider<String?>(
  (ref) => 'synthetic-scope|device-session|pin',
);

class _Bridge implements BackgroundOrderAlertBridge {
  Future<Map<String, dynamic>> Function(bool)? prepareHandler;
  Future<bool> Function(Map<String, dynamic>)? bindHandler;
  bool available = true;
  bool enabled = true;
  bool bindsAllowed = true;
  bool cleanupThrows = false;
  final retainedOptIns = <bool>[];
  int prepares = 0;
  int permissionPrompts = 0;
  int suspends = 0;
  int disables = 0;
  int taps = 0;
  final bindings = <Map<String, dynamic>>[];
  final snapshots = <Map<String, dynamic>>[];
  void Function()? tokenChanged;
  void Function()? pendingHint;
  @override
  Future<Map<String, dynamic>> prepare({bool requestPermission = false}) async {
    prepares++;
    if (prepareHandler != null) {
      if (requestPermission) permissionPrompts++;
      final result = await prepareHandler!(requestPermission);
      enabled = result['enabled'] == true;
      return result;
    }
    if (requestPermission) {
      permissionPrompts++;
      enabled = true;
    }
    return {
      'available': available,
      'enabled': enabled,
      'installation_id': '11111111-1111-4111-8111-111111111111',
      'fcm_token': 'synthetic-token',
      'status_secret': '0' * 64,
      'generation': prepares,
    };
  }

  @override
  Future<bool> bind(Map<String, dynamic> binding) async {
    bindings.add(binding);
    final allowed =
        await (bindHandler?.call(binding) ?? Future.value(bindsAllowed));
    if (allowed) enabled = true;
    return allowed;
  }

  @override
  Future<void> pending(Map<String, dynamic> snapshot) async =>
      snapshots.add(snapshot);
  @override
  Future<void> suspend({bool retainOptIn = false}) async {
    suspends++;
    if (cleanupThrows) throw StateError("synthetic cleanup failure");
    retainedOptIns.add(retainOptIn);
  }

  @override
  Future<void> disable() async {
    disables++;
    if (cleanupThrows) throw StateError("synthetic cleanup failure");
    enabled = false;
  }

  @override
  Future<bool> consumeInboxTap() async {
    taps++;
    return true;
  }

  @override
  void setHints({
    required void Function() tokenChanged,
    required void Function() pendingHint,
  }) {
    this.tokenChanged = tokenChanged;
    this.pendingHint = pendingHint;
  }

  @override
  Future<void> dispose() async {}
}

const _sid = '11111111-1111-4111-8111-111111111111';
const _cid = '22222222-2222-4222-8222-222222222222';
const _rid = '33333333-3333-4333-8333-333333333333';
const _rev = '44444444-4444-4444-8444-444444444444';
const _shift = '55555555-5555-4555-8555-555555555555';
const _transportGen = '66666666-6666-4666-8666-666666666666';
const _none = {
  'can_start_consent': true,
  'available': true,
  'ready': false,
  'opt_in': false,
  'phase': 'none',
};
const _revoking = {
  'can_start_consent': false,
  'available': true,
  'ready': false,
  'opt_in': false,
  'phase': 'revoking',
};
final _start = DateTime.utc(2026, 11, 5, 6);
final _end = _start.add(const Duration(hours: 12));
Map<String, dynamic> _grant({bool issued = false, String consent = _cid}) => {
  'ok': true,
  'mode': 'shift',
  'consent_id': consent,
  'shift_id': _shift,
  'policy_revision': _rev,
  'authority_expires_at': _end.toIso8601String(),
  'server_time': _start.toIso8601String(),
  if (issued) ...{'registration_id': _rid, 'generation': _transportGen},
};
Map<String, dynamic> _activeDuty(Duration remaining, {String consent = _cid}) =>
    {
      ..._none,
      'phase': 'active',
      'can_start_consent': false,
      'opt_in': true,
      'ready': true,
      'remaining_ms': remaining.inMilliseconds,
      'authority_expires_at': _end.toIso8601String(),
      'consent_id': consent,
      'registration_generation': _transportGen,
    };

class _DutyBridge extends _Bridge implements BackgroundAlertDutyBridge {
  @override
  Future<bool> consumeInboxTap() async => false;
  Map? nativeState = _none;
  int prepPreviews = 0, grantsPrepared = 0, bindingsDuty = 0, cancelled = 0;
  bool armed = false;
  String consent = _cid;
  int effectsSuspensions = 0, statusValidations = 0;
  @override
  Future<bool> suspendDutyEffects(String identity) async {
    effectsSuspensions++;
    nativeState = {
      ..._none,
      'phase': 'pending',
      'opt_in': true,
      'can_start_consent': false,
    };
    return true;
  }

  @override
  Future<bool> revalidateDuty(String identity) async {
    statusValidations++;
    nativeState = _activeDuty(const Duration(hours: 10));
    return true;
  }

  @override
  Future<Map?> dutyState(String identity) async => nativeState;
  @override
  Future<Map?> prepareDutyPreview(Map<String, dynamic> args) async {
    assert(
      args.length == 2 &&
          args.containsKey('identity') &&
          args.containsKey('endpoint'),
    );
    prepPreviews++;
    return {
      'installation_id': _sid,
      'consent_id': consent,
      'generation': 3,
      'revoke_hash': 'a' * 64,
    };
  }

  Completer<bool>? permission;
  Completer<Map?>? delayedToken;
  String? dutyPreparationFailure;
  int dutyPermissionRequests = 0;
  @override
  Future<bool> requestDutyPermission(Map<String, dynamic> args) async {
    assert(args['consent_id'] == consent);
    dutyPermissionRequests++;
    return permission?.future ?? true;
  }

  @override
  Future<Map?> prepareDuty(Map<String, dynamic> args) async {
    assert(args['consent_id'] == consent);
    assert(args['generation'] == 3);
    if (delayedToken != null) return delayedToken!.future;
    if (dutyPreparationFailure != null) {
      return {'failure_reason': dutyPreparationFailure};
    }
    armed = true;
    grantsPrepared++;
    return {
      'installation_id': _sid,
      'consent_id': consent,
      'generation': 3,
      'status_secret': 'b' * 64,
      'fcm_token': 'synthetic-transport-token',
    };
  }

  @override
  Future<bool> bindDuty(Map<String, dynamic> args) async {
    assert(args['registration_generation'] == _transportGen);
    assert(args['generation'] == 3);
    assert(args['authority_expires_at'] == _end.toIso8601String());
    assert(!args.containsKey('status_secret'));
    bindingsDuty++;
    nativeState = _activeDuty(const Duration(hours: 12), consent: consent);
    return true;
  }

  @override
  Future<bool> cancelDuty(Map<String, dynamic> args) async {
    assert(args['consent_id'] == consent);
    assert(args['generation'] == 3);
    cancelled++;
    nativeState = armed ? _revoking : _none;
    return true;
  }

  @override
  Future<void> disable() async {
    await super.disable();
    nativeState = armed ? _revoking : _none;
  }
}

final _deviceEnd = DateTime.utc(2099);
const _paired = DeviceContext(
  organizationId: 'org-a',
  restaurantId: 'restaurant-a',
  branchId: 'branch-a',
  deviceId: deviceId,
  deviceType: 'pos',
  deviceSessionId: 'device-session',
);

Map<String, dynamic> _deviceGrant({bool issued = false}) => {
  ...(_grant(issued: issued)..remove('shift_id')),
  'mode': 'device',
  'device_id': deviceId,
  'authority_expires_at': _deviceEnd.toIso8601String(),
};

Map<String, dynamic> _deviceActive(DateTime serverTime) => {
  ..._activeDuty(_deviceEnd.difference(serverTime)),
  'device_mode': true,
  'last_verified_at': serverTime.toIso8601String(),
  'authority_expires_at': _deviceEnd.toIso8601String(),
};

class _DeviceDutyBridge extends _DutyBridge
    implements BackgroundOrderAlertReasonedRevocation {
  final reasons = <BackgroundAlertRevocationReason>[];
  DateTime serverTime = _start;
  bool reachable = true;
  Map<String, dynamic> get checking => {
    ..._none,
    'phase': 'pending',
    'device_mode': true,
    'last_verified_at': serverTime.toIso8601String(),
    'opt_in': true,
    'can_start_consent': false,
  };

  @override
  Future<bool> revokeForReason(
    BackgroundAlertRevocationReason reason, {
    bool suspend = false,
    bool retainOptIn = false,
  }) async {
    reasons.add(reason);
    if (reason == BackgroundAlertRevocationReason.staffSessionChanged) {
      if (nativeState?['device_mode'] == true) nativeState = checking;
    } else {
      await disable();
    }
    return true;
  }

  @override
  Future<bool> bindDuty(Map<String, dynamic> args) async {
    expect(args['device_mode'], true);
    expect(args['shift_id'], deviceId);
    expect(args['authority_expires_at'], _deviceEnd.toIso8601String());
    expect(args.containsKey('status_secret'), false);
    bindingsDuty++;
    nativeState = _deviceActive(serverTime);
    return true;
  }

  @override
  Future<bool> suspendDutyEffects(String identity) async {
    effectsSuspensions++;
    nativeState = checking;
    return true;
  }

  @override
  Future<bool> revalidateDuty(String identity) async {
    statusValidations++;
    nativeState = reachable ? _deviceActive(serverTime) : checking;
    return reachable;
  }
}

class _Transport extends SyncRpcTransport {
  _Transport(this.handler);
  final Future<Object?> Function() handler;
  final calls = <String>[];
  final parameters = <Map<String, dynamic>>[];
  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) {
    calls.add(function);
    parameters.add(Map<String, dynamic>.from(params));
    return handler();
  }
}

class _GatedStore extends InMemoryDeviceSessionSecretStore {
  final gate = Completer<DeviceSessionCredential?>();
  @override
  Future<DeviceSessionCredential?> read() => gate.future;
}

Map<String, dynamic> _registered() => {
  'ok': true,
  'registration_id': '22222222-2222-4222-8222-222222222222',
  'generation': '33333333-3333-4333-8333-333333333333',
  'authority_expires_at': DateTime.now()
      .toUtc()
      .add(const Duration(minutes: 15))
      .toIso8601String(),
};

Future<void> _run(
  WidgetTester tester,
  Future<void> Function(
    ProviderContainer,
    _Bridge,
    FakeInboxRepository,
    List<Map<String, dynamic>>,
  )
  body, {
  _Bridge? suppliedBridge,
  ShiftAlertRpc? dutyRpc,
  bool enabledBuild = true,
  bool nativeEnabled = true,
  bool nativeAvailable = true,
  bool bindsAllowed = true,
  Future<Map> Function(Map<String, dynamic>)? register,
  Future<Map<String, dynamic>> Function(bool)? prepare,
  Future<bool> Function(Map<String, dynamic>)? bind,
  _Transport? transport,
  DeviceSessionSecretStore? store,
  DateTime Function()? clock,
  DeviceContext? deviceContext,
}) async {
  final bridge = (suppliedBridge ?? _Bridge())
    ..prepareHandler = prepare
    ..bindHandler = bind
    ..enabled = nativeEnabled
    ..available = nativeAvailable
    ..bindsAllowed = bindsAllowed;
  final repo = FakeInboxRepository();
  final registrations = <Map<String, dynamic>>[];
  final container = ProviderContainer(
    overrides: [
      if (dutyRpc != null) shiftAlertRpcProvider.overrideWithValue(dutyRpc),
      backgroundOrderAlertsBuildEnabledProvider.overrideWithValue(enabledBuild),
      backgroundOrderAlertBridgeProvider.overrideWithValue(bridge),
      if (clock != null)
        backgroundOrderAlertClockProvider.overrideWithValue(clock),
      backgroundOrderAlertEndpointProvider.overrideWithValue(
        'https://synthetic.invalid/functions/v1/pos-order-alert-status',
      ),
      if (transport != null) ...[
        posAuthTransportProvider.overrideWithValue(transport),
        posSyncSessionProvider.overrideWithValue(
          const SyncSession(deviceId: deviceId, pinSessionId: pinId),
        ),
        onlineOrderInboxSecretStoreProvider.overrideWithValue(store),
      ],
      if (transport == null)
        backgroundOrderAlertRegisterProvider.overrideWithValue((
          params, {
          authorize,
          isCurrent,
        }) async {
          registrations.add(params);
          return register?.call(params) ??
              {
                'ok': true,
                'registration_id': '22222222-2222-4222-8222-222222222222',
                'generation': '33333333-3333-4333-8333-333333333333',
                'authority_expires_at': DateTime.now()
                    .toUtc()
                    .add(const Duration(minutes: 15))
                    .toIso8601String(),
              };
        }),
      onlineOrderInboxIdentityProvider.overrideWith(
        (ref) => ref.watch(_identity),
      ),
      onlineOrderInboxRepositoryProvider.overrideWithValue(repo),
      onlineOrderInboxPollIntervalProvider.overrideWithValue(null),
      onlineOrderInboxAlertIntervalProvider.overrideWithValue(null),
      onlineInboxCancelPrintProvider.overrideWithValue(() {}),
      onlineInboxAcceptedPrintProvider.overrideWithValue(
        (_, __) async => throw StateError('printing must not be called'),
      ),
    ],
  );
  if (deviceContext != null) {
    container.read(posDeviceContextProvider.notifier).set(deviceContext);
  }
  final subscription = container.listen(
    backgroundOrderAlertsProvider,
    (_, __) {},
    fireImmediately: true,
  );
  try {
    await tester.pump();
    await body(container, bridge, repo, registrations);
  } finally {
    subscription.close();
    container.dispose();
    // Flush Riverpod's zero-duration refresh task; pump() without a duration
    // flushes microtasks only in this standalone ProviderContainer harness.
    await tester.pump(Duration.zero);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    latestBackgroundAlertAttempt.value = null;
  });

  test(
    'only the matching device may use a continuous preview and 64-bit status',
    () {
      ShiftAlertPreview? parse(Map grant) => ShiftAlertPreview.parse(
        grant,
        consent: _cid,
        issued: false,
        currentDeviceId: deviceId,
      );
      final device = parse(_deviceGrant())!;
      expect(device.deviceMode, true);
      expect(device.scopeId, deviceId);
      expect(device.matches(parse(_grant())!), false);
      expect(parse({..._deviceGrant(), 'device_id': _shift}), isNull);
      expect(parse({..._deviceGrant(), 'shift_id': _shift}), isNull);
      expect(
        parse({
          ..._deviceGrant(),
          'authority_expires_at': _end.toIso8601String(),
        }),
        isNull,
      );
      final active = _deviceActive(_start);
      expect(
        ShiftAlertStatus.parse(active)!.remaining!.inDays,
        greaterThan(365),
      );
      for (final bad in [
        {...active, 'device_mode': 'true'},
        {...active, 'last_verified_at': 'invalid'},
        {...active, 'remaining_ms': -1},
        {...active, 'remaining_ms': 1 << 60},
        {...active, 'authority_expires_at': _end.toIso8601String()},
        {...active}..remove('device_mode'),
        {..._none, 'device_mode': true},
      ]) {
        expect(ShiftAlertStatus.parse(bad), isNull);
      }
    },
  );

  for (final language in ['ar', 'he', 'en']) {
    testWidgets(
      'denial stays visible in the Inbox until a fresh explicit attempt, $language',
      (tester) async {
        final bridge = _DeviceDutyBridge();
        final calls = <ShiftAlertCall>[];
        await _run(
          tester,
          (c, b, repo, registrations) async {
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: c,
                child: MaterialApp(
                  locale: Locale(language),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const Scaffold(body: OnlineOrderInboxSheet()),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final toggle = find.byKey(
              const Key('background-order-alert-switch'),
            );
            final error = find.byKey(
              const Key('background-alert-activation-error'),
            );
            await tester.tap(toggle);
            await tester.pumpAndSettle();
            await tester.pump(const Duration(seconds: 10));
            expect(error, findsOneWidget);
            expect(
              tester.widget<Text>(error).data,
              contains(switch (language) {
                'ar' => 'لا تفكّ الاقتران',
                'he' => 'אין לבטל את הצימוד',
                _ => 'Keep the till paired',
              }),
            );
            expect(find.textContaining('sensitive-debug'), findsNothing);
            expect(find.byType(AlertDialog), findsNothing);
            expect(calls, [ShiftAlertCall.preview]);
            expect(bridge.dutyPermissionRequests, 0);
            expect(bridge.cancelled, 1);
            await tester.tap(toggle);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(error, findsNothing);
            await tester.tap(find.byKey(const Key('device-alert-confirm')));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(calls, [
              ShiftAlertCall.preview,
              ShiftAlertCall.preview,
              ShiftAlertCall.enrollDevice,
            ]);
            expect(c.read(dutyActivationIssueProvider), isNull);
            expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
            expect(registrations, isEmpty);
            expect(repo.decisions, isEmpty);
            await tester.pumpWidget(const SizedBox.shrink());
          },
          suppliedBridge: bridge,
          nativeEnabled: false,
          clock: () => _start,
          deviceContext: _paired,
          dutyRpc: (call, input, current) async {
            calls.add(call);
            if (calls.length == 1) {
              return {
                'ok': false,
                'error': 'unauthorized',
                'detail': 'sensitive-debug',
              };
            }
            return _deviceGrant(issued: call == ShiftAlertCall.enrollDevice);
          },
        );
      },
    );
    testWidgets(
      'explicit continuous opt-in and status with no shift or wire date, $language',
      (tester) async {
        final bridge = _DeviceDutyBridge();
        final calls = <ShiftAlertCall>[];
        await _run(
          tester,
          (c, b, repo, registrations) async {
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: c,
                child: MaterialApp(
                  locale: Locale(language),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const Scaffold(body: OnlineOrderInboxSheet()),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.byKey(const Key('background-order-alert-switch')),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(calls, [ShiftAlertCall.preview]);
            expect(bridge.grantsPrepared, 0);
            expect(find.textContaining('2099'), findsNothing);
            expect(find.textContaining('PIN'), findsOneWidget);
            await tester.tap(find.byKey(const Key('device-alert-confirm')));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 350));
            expect(calls, [
              ShiftAlertCall.preview,
              ShiftAlertCall.enrollDevice,
            ]);
            expect(bridge.bindingsDuty, 1);
            expect(
              find.byKey(const Key('device-alert-active')),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key('device-alert-verified')),
              findsOneWidget,
            );
            expect(
              find.byKey(const Key('background-alert-authorized-until')),
              findsNothing,
            );
            expect(find.textContaining('2099'), findsNothing);
            final alerts = c.read(backgroundOrderAlertsProvider);
            expect(alerts.enabled, true);
            expect(alerts.deviceMode, true);
            expect(alerts.authorizedUntil, isNull);
            expect(alerts.lastVerifiedAt, _start);
            expect(c.read(boundShiftAlertProvider), isNull);
            expect(registrations, isEmpty);
            expect(repo.decisions, isEmpty);
            await tester.tap(
              find.byKey(const Key('background-order-alert-switch')),
            );
            await tester.pumpAndSettle();
            expect(
              bridge.reasons,
              contains(BackgroundAlertRevocationReason.userNotificationOff),
            );
            expect(c.read(backgroundOrderAlertsProvider).enabled, false);
          },
          suppliedBridge: bridge,
          nativeEnabled: false,
          clock: () => _start,
          deviceContext: _paired,
          dutyRpc: (call, input, current) async {
            calls.add(call);
            expect(input.containsKey('p_shift_id'), false);
            return _deviceGrant(issued: call == ShiftAlertCall.enrollDevice);
          },
        );
      },
    );
  }

  testWidgets(
    'device receipt survives a locked night, revalidates after login, and acknowledges only active requests',
    (tester) async {
      final bridge = _DeviceDutyBridge()..nativeState = _deviceActive(_start);
      await _run(
        tester,
        (c, b, repo, legacy) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          BackgroundOrderAlertState alerts() =>
              c.read(backgroundOrderAlertsProvider);
          expect(alerts().enabled, true);
          expect(bridge.snapshots, isNotEmpty);
          final sent = bridge.snapshots.last;
          expect(sent['device_mode'], true);
          expect(
            sent.keys,
            unorderedEquals([
              'device_mode',
              'identity',
              'server_time',
              'requests',
            ]),
          );
          expect(
            (sent['requests'] as List).single.keys,
            unorderedEquals(['request_id', 'expires_at']),
          );
          owner.onPaused();
          bridge.serverTime = _start.add(const Duration(hours: 14));
          c.read(_identity.notifier).state = null;
          await tester.pump(Duration.zero);
          expect(
            bridge.reasons,
            contains(BackgroundAlertRevocationReason.staffSessionChanged),
          );
          expect(alerts().enabled, false);
          final sentBefore = bridge.snapshots.length;
          bridge.reachable = false;
          c.read(_identity.notifier).state =
              'synthetic-scope|device-session|pin-2';
          await tester.pump(Duration.zero);
          owner.onResume();
          await tester.pump();
          expect(alerts().checking, true);
          expect(alerts().deviceMode, true);
          expect(alerts().enabled, false);
          expect(bridge.snapshots, hasLength(sentBefore));
          bridge.reachable = true;
          owner.onResume();
          await tester.pump();
          expect(alerts().enabled, true);
          expect(alerts().lastVerifiedAt, bridge.serverTime);
          expect(bridge.statusValidations, greaterThanOrEqualTo(3));
          bridge.nativeState = null;
          owner.onResume();
          await tester.pump();
          expect(alerts().checking, true);
          expect(alerts().enabled, false);
          expect(alerts().deviceMode, true);
          bridge.nativeState = bridge.checking;
          owner.onResume();
          await tester.pump();
          expect(alerts().enabled, true);
          expect(
            bridge.prepPreviews + bridge.grantsPrepared + bridge.prepares,
            0,
          );
          expect(legacy, isEmpty);
          expect(repo.decisions, isEmpty);
          c.read(posDeviceContextProvider.notifier).set(null);
          await tester.pump(Duration.zero);
          expect(
            bridge.reasons,
            contains(BackgroundAlertRevocationReason.identityOrPairingChanged),
          );
          expect(alerts().enabled, false);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => bridge.serverTime,
        deviceContext: _paired,
      );
    },
  );

  testWidgets(
    'PIN refusal hands alerts back to the paired device and clears the Inbox',
    (tester) async {
      final bridge = _DeviceDutyBridge()..nativeState = _deviceActive(_start);
      await _run(
        tester,
        (c, b, repo, legacy) async {
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          repo.onFetch = (_, __) async => throw const OnlineInboxException(
            OnlineInboxFailure.invalidSession,
          );
          await c.read(onlineOrderInboxControllerProvider.notifier).refresh();
          await tester.pump();
          expect(c.read(onlineOrderInboxControllerProvider).requests, isEmpty);
          expect(c.read(backgroundOrderAlertsProvider).checking, true);
          expect(bridge.reasons, [
            BackgroundAlertRevocationReason.staffSessionChanged,
          ]);
          expect(bridge.nativeState?['device_mode'], true);
          expect(legacy, isEmpty);
          expect(repo.decisions, isEmpty);
          expect(bridge.disables, 0);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => _start,
        deviceContext: _paired,
      );
    },
  );

  for (final code in ['PGRST202', '42501', '503']) {
    testWidgets(
      'only a missing preview RPC uses the earlier shift protocol, $code',
      (tester) async {
        final store = _GatedStore();
        store.gate.complete(
          const DeviceSessionCredential(
            deviceId: deviceId,
            sessionToken: 'synthetic-device-token',
          ),
        );
        var hits = 0;
        final transport = _Transport(() async {
          hits++;
          if (hits == 1)
            throw SyncTransportException(
              SyncTransportErrorKind.server,
              code: code,
            );
          return _grant();
        });
        await _run(
          tester,
          (c, b, r, legacy) async {
            final rpc = c.read(shiftAlertRpcProvider);
            final response = rpc(ShiftAlertCall.preview, {
              'p_consent_id': _cid,
            }, () => true);
            if (code == 'PGRST202') {
              expect((await response)?['mode'], 'shift');
            } else {
              await expectLater(
                response,
                throwsA(isA<SyncTransportException>()),
              );
            }
            expect(transport.calls, [
              'pos_preview_cashier_order_alert',
              if (code == 'PGRST202') 'pos_preview_shift_order_alert',
            ]);
          },
          suppliedBridge: _DutyBridge(),
          nativeEnabled: false,
          transport: transport,
          store: store,
        );
      },
    );
  }

  testWidgets(
    'only completed explicit enable publishes a safe attempt result',
    (tester) async {
      await _run(tester, (c, b, r, registrations) async {
        expect(latestBackgroundAlertAttempt.value, isNull);
        final controller = c.read(backgroundOrderAlertsProvider.notifier);
        await controller.setEnabled(true);
        final report = latestBackgroundAlertAttempt.value!;
        expect(report.values['result'], 'confirmed');
        expect(report.values['registration'], 'confirmed');
        expect(report.values['bound'], true);
        expect(report.encode(), isNot(contains('synthetic-token')));
        expect(report.encode(), isNot(contains('installation_id')));
        await tester.pump();
        expect(
          (await BackgroundAlertAttemptReport.load())?.values,
          report.values,
        );
        await controller.setEnabled(false);
        controller.onResume();
        await tester.pump();
        expect(latestBackgroundAlertAttempt.value, same(report));
        expect(registrations, hasLength(1));
        expect(r.decisions, isEmpty);
      }, nativeEnabled: false);
    },
  );

  testWidgets(
    'main inbox switch offers a shift with its server deadline; Cancel acquires no transport credential; one explicit issue',
    (tester) async {
      final bridge = _DutyBridge();
      final calls = <ShiftAlertCall>[];
      await _run(
        tester,
        (c, b, repo, registrations) async {
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: c,
              child: MaterialApp(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(body: OnlineOrderInboxSheet()),
              ),
            ),
          );
          await tester.tap(
            find.byKey(const Key('background-order-alert-switch')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(find.textContaining('November 5, 2026'), findsOneWidget);
          expect(calls, [ShiftAlertCall.preview]);
          expect(bridge.grantsPrepared, 0);
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text('Cancel'),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(bridge.cancelled, 1);
          expect(bridge.grantsPrepared, 0);
          await tester.tap(
            find.byKey(const Key('background-order-alert-switch')),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          await tester.tap(find.byKey(const Key('shift-alert-confirm')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));
          expect(calls, [
            ShiftAlertCall.preview,
            ShiftAlertCall.preview,
            ShiftAlertCall.enroll,
          ]);
          expect(bridge.grantsPrepared, 1);
          expect(bridge.bindingsDuty, 1);
          expect(c.read(backgroundOrderAlertsProvider).authorizedUntil, _end);
          expect(c.read(boundShiftAlertProvider)?.end, _end);
          expect(find.byKey(const Key('shift-alert-active')), findsOneWidget);
          expect(registrations, isEmpty);
          expect(repo.decisions, isEmpty);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => _start,
        dutyRpc: (call, input, current) async {
          expect(current(), true);
          calls.add(call);
          if (call == ShiftAlertCall.preview) {
            expect(
              input.keys,
              unorderedEquals([
                'p_installation_id',
                'p_consent_id',
                'p_revoke_hash',
              ]),
            );
          } else {
            expect(input['p_consent'], true);
            expect(input['p_expected_deadline'], _end.toIso8601String());
            expect(input['p_shift_id'], _shift);
            expect(input['p_policy_revision'], _rev);
          }
          return _grant(issued: call == ShiftAlertCall.enroll);
        },
      );
    },
  );
  for (final failure in {
    'permission': DutyActivationIssue.permission,
    'channel_blocked': DutyActivationIssue.channel,
    'firebase_unavailable': DutyActivationIssue.firebase,
    'token_unavailable': DutyActivationIssue.token,
    'unknown_private_reason': DutyActivationIssue.unavailable,
  }.entries) {
    testWidgets(
      'failed Android activation is scoped and redacted, ${failure.key}',
      (tester) async {
        final bridge = _DeviceDutyBridge()
          ..dutyPreparationFailure = failure.key;
        if (failure.key == 'permission')
          bridge.permission = Completer<bool>()..complete(false);
        final calls = <ShiftAlertCall>[];
        await _run(
          tester,
          (c, b, repo, legacy) async {
            final owner = c.read(backgroundOrderAlertsProvider.notifier);
            final preview = await owner.previewShift();
            expect(await owner.confirmShift(preview!), isFalse);
            expect(c.read(dutyActivationIssueProvider), failure.value);
            expect(bridge.cancelled, 1);
            expect(calls, [ShiftAlertCall.preview]);
            expect(legacy, isEmpty);
            c.read(_identity.notifier).state = 'other';
            await tester.pump();
            expect(c.read(dutyActivationIssueProvider), isNull);
          },
          suppliedBridge: bridge,
          nativeEnabled: false,
          clock: () => _start,
          deviceContext: _paired,
          dutyRpc: (call, input, current) async {
            calls.add(call);
            return _deviceGrant();
          },
        );
      },
    );
  }
  testWidgets('a stalled token replacement cannot enroll after timeout', (
    tester,
  ) async {
    final delayed = Completer<Map?>();
    final bridge = _DeviceDutyBridge()..delayedToken = delayed;
    final calls = <ShiftAlertCall>[];
    await _run(
      tester,
      (c, b, repo, legacy) async {
        final owner = c.read(backgroundOrderAlertsProvider.notifier);
        final preview = await owner.previewShift();
        final attempt = owner.confirmShift(preview!);
        await tester.pump();
        await tester.pump(const Duration(seconds: 61));
        expect(await attempt, isFalse);
        expect(c.read(dutyActivationIssueProvider), DutyActivationIssue.token);
        expect(bridge.cancelled, 1);
        delayed.complete(_prepared());
        await tester.pump();
        expect(calls, [ShiftAlertCall.preview]);
        expect(bridge.bindingsDuty, 0);
        expect(legacy, isEmpty);
      },
      suppliedBridge: bridge,
      nativeEnabled: false,
      clock: () => _start,
      deviceContext: _paired,
      dutyRpc: (call, input, current) async {
        calls.add(call);
        return _deviceGrant();
      },
    );
  });
  test('server errors stay in the closed notification vocabulary', () {
    for (final error in {
      'busy': DutyActivationIssue.busy,
      'disabled': DutyActivationIssue.disabled,
      'stale_consent': DutyActivationIssue.stale,
      'unauthorized': DutyActivationIssue.unauthorized,
      'unavailable': DutyActivationIssue.unavailable,
    }.entries) {
      expect(
        DutyActivationIssue.fromReply({
          'ok': false,
          'error': error.key,
        }, enrolling: true),
        error.value,
      );
    }
    expect(
      DutyActivationIssue.fromReply(null, enrolling: true),
      DutyActivationIssue.unconfirmed,
    );
  });
  for (final unavailable in [true, false]) {
    testWidgets(
      'ineligible or old server preserves explicit legacy path; missing RPC=$unavailable',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final bridge = _DutyBridge();
        await _run(
          tester,
          (c, b, repo, registrations) async {
            final owner = c.read(backgroundOrderAlertsProvider.notifier);
            expect(await owner.previewShift(), isNull);
            if (!unavailable)
              expect(c.read(dutyActivationIssueProvider), isNull);
            expect(bridge.grantsPrepared, 0);
            expect(bridge.cancelled, 1);
            expect(registrations, isEmpty);
            await owner.setEnabled(true);
            expect(registrations, hasLength(1));
            expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
            await tester.pump();
          },
          suppliedBridge: bridge,
          nativeEnabled: false,
          dutyRpc: (call, _, __) async {
            expect(call, ShiftAlertCall.preview);
            if (unavailable) throw StateError('synthetic missing function');
            return {'ok': false, 'error': 'no_approved_duty'};
          },
        );
      },
    );
  }
  testWidgets(
    'OFF while enrollment reply is outstanding cannot bind or register a replacement',
    (tester) async {
      final bridge = _DutyBridge(), reply = Completer<Map>();
      var calls = 0;
      await _run(
        tester,
        (c, b, repo, registrations) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          final preview = await owner.previewShift();
          expect(preview, isNotNull);
          final pending = owner.confirmShift(preview!);
          await tester.pump();
          expect(calls, 1);
          expect(await owner.confirmShift(preview), false);
          await owner.setEnabled(false);
          expect(bridge.disables, 1);
          reply.complete(_grant(issued: true));
          await tester.pump();
          expect(await pending, false);
          expect(c.read(dutyActivationIssueProvider), isNull);
          expect(bridge.bindingsDuty, 0);
          owner.onResume();
          bridge.tokenChanged!();
          await tester.pump();
          expect(calls, 1);
          expect(bridge.grantsPrepared, 1);
          expect(registrations, isEmpty);
          expect(c.read(backgroundOrderAlertsProvider).enabled, isFalse);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => _start,
        dutyRpc: (call, _, __) async {
          if (call == ShiftAlertCall.preview) return _grant();
          calls++;
          return reply.future;
        },
      );
    },
  );
  testWidgets(
    'server approval drift or uncertain issue is fenced and never automatically retried',
    (tester) async {
      final bridge = _DutyBridge();
      var calls = 0;
      await _run(
        tester,
        (c, b, repo, legacy) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          final p = await owner.previewShift();
          expect(p, isNotNull);
          expect(await owner.confirmShift(p!), false);
          expect(
            c.read(dutyActivationIssueProvider),
            DutyActivationIssue.unconfirmed,
          );
          expect(bridge.cancelled, 1);
          expect(bridge.bindingsDuty, 0);
          owner.onResume();
          bridge.tokenChanged!();
          await tester.pump();
          expect(calls, 1);
          expect(legacy, isEmpty);
          expect(owner.canPreviewShift, false);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => _start,
        dutyRpc: (call, _, __) async {
          if (call == ShiftAlertCall.preview) return _grant();
          calls++;
          return {..._grant(issued: true), 'shift_id': _sid};
        },
      );
    },
  );
  testWidgets(
    'expired preview requires a fresh choice before any native permission request',
    (tester) async {
      final bridge = _DutyBridge();
      var now = _start;
      await _run(
        tester,
        (c, b, repo, legacy) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          final p = await owner.previewShift();
          now = now.add(const Duration(minutes: 5));
          expect(await owner.confirmShift(p!), false);
          expect(
            c.read(dutyActivationIssueProvider),
            DutyActivationIssue.stale,
          );
          expect(bridge.grantsPrepared, 0);
          expect(bridge.cancelled, 1);
          expect(legacy, isEmpty);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => now,
        dutyRpc: (call, _, __) async {
          expect(call, ShiftAlertCall.preview);
          return _grant();
        },
      );
    },
  );
  for (final interruption in ['overlay', 'background', 'off', 'identity']) {
    testWidgets(
      'first notification permission through actual lifecycle: $interruption',
      (tester) async {
        final bridge = _DutyBridge()..permission = Completer<bool>();
        final calls = <ShiftAlertCall>[];
        await _run(
          tester,
          (c, b, repo, legacy) async {
            await tester.pumpWidget(
              UncontrolledProviderScope(
                container: c,
                child: MaterialApp(
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const Scaffold(body: OnlineOrderInboxButton()),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final owner = c.read(backgroundOrderAlertsProvider.notifier);
            final p = await owner.previewShift();
            expect(bridge.dutyPermissionRequests, 0);
            final done = owner.confirmShift(p!);
            await tester.pump();
            expect(bridge.dutyPermissionRequests, 1);
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.inactive,
            );
            await tester.pump();
            if (interruption == 'background') {
              tester.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.paused,
              );
            }
            if (interruption == 'off') await owner.setEnabled(false);
            if (interruption == 'identity')
              c.read(_identity.notifier).state = 'other';
            bridge.permission!.complete(true);
            await tester.pump();
            expect(calls, [ShiftAlertCall.preview]);
            expect(bridge.grantsPrepared, 0);
            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.resumed,
            );
            await tester.pump();
            expect(
              await done,
              interruption == 'overlay',
              reason:
                  'previews=${bridge.prepPreviews} prepares=${bridge.grantsPrepared} issued=${calls.length} binds=${bridge.bindingsDuty} cancels=${bridge.cancelled} phase=${c.read(backgroundOrderAlertsProvider).shiftPhase}',
            );
            expect(
              calls.where((x) => x == ShiftAlertCall.enroll),
              hasLength(interruption == 'overlay' ? 1 : 0),
            );
            expect(bridge.bindingsDuty, interruption == 'overlay' ? 1 : 0);
            expect(legacy, isEmpty);
            await tester.pumpWidget(const SizedBox.shrink());
          },
          suppliedBridge: bridge,
          nativeEnabled: false,
          clock: () => _start,
          dutyRpc: (call, _, __) async {
            calls.add(call);
            return _grant(issued: call == ShiftAlertCall.enroll);
          },
        );
      },
    );
  }
  testWidgets(
    'verified native shift grant survives ordinary container teardown without re-enrollment',
    (tester) async {
      final bridge = _DutyBridge()
        ..nativeState = _activeDuty(const Duration(hours: 12));
      await _run(
        tester,
        (c, b, repo, legacy) async {
          expect(c.read(backgroundOrderAlertsProvider).enabled, true);
          expect(legacy, isEmpty);
        },
        suppliedBridge: bridge,
        clock: () => _start,
      );
      expect(bridge.disables + bridge.suspends, 0);
      expect(bridge.grantsPrepared, 0);
    },
  );
  testWidgets(
    'production shift transport uses current PIN and paired device only, and fences a delayed credential read',
    (tester) async {
      final gate = _GatedStore();
      final transport = _Transport(() async => _grant());
      await _run(
        tester,
        (c, b, repo, legacy) async {
          final rpc = c.read(shiftAlertRpcProvider);
          var valid = true;
          final pending = rpc(ShiftAlertCall.preview, {
            'p_consent_id': _cid,
          }, () => valid);
          valid = false;
          gate.gate.complete(
            const DeviceSessionCredential(
              deviceId: deviceId,
              sessionToken: 'synthetic-device-token',
            ),
          );
          expect(await pending, isNull);
          expect(transport.calls, isEmpty);
          for (final call in ShiftAlertCall.values) {
            await rpc(call, {'p_consent_id': _cid}, () => true);
          }
          expect(transport.calls, [
            'pos_preview_cashier_order_alert',
            'pos_register_shift_order_alert',
            'pos_register_device_order_alert',
          ]);
          for (final args in transport.parameters) {
            expect(args['p_pin_session_id'], pinId);
            expect(args['p_device_id'], deviceId);
            expect(args['p_device_session_token'], 'synthetic-device-token');
          }
        },
        suppliedBridge: _DutyBridge(),
        nativeEnabled: false,
        transport: transport,
        store: gate,
      );
    },
  );
  testWidgets(
    'durable stop pending ACK allows only an explicitly confirmed replacement grant',
    (tester) async {
      const bId = '77777777-7777-4777-8777-777777777777';
      final bridge = _DutyBridge()
        ..armed = true
        ..nativeState = _activeDuty(const Duration(hours: 12));
      final calls = <ShiftAlertCall>[];
      await _run(
        tester,
        (c, b, repo, legacy) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          await owner.setEnabled(false);
          expect(owner.canPreviewShift, false);
          bridge.consent = bId;
          bridge.nativeState = {..._revoking, 'can_start_consent': true};
          owner.onResume();
          await tester.pump();
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: c,
              child: MaterialApp(home: Scaffold(body: ShiftAlertControl())),
            ),
          );
          expect(find.byKey(const Key('shift-alert-revoking')), findsOneWidget);
          expect(find.byKey(const Key('shift-alert-preview')), findsOneWidget);
          expect(calls, isEmpty);
          expect(legacy, isEmpty);
          await tester.tap(find.byKey(const Key('shift-alert-preview')));
          await tester.pumpAndSettle();
          expect(calls, [ShiftAlertCall.preview]);
          await tester.tap(find.byKey(const Key('shift-alert-confirm')));
          await tester.pumpAndSettle();
          expect(calls, [ShiftAlertCall.preview, ShiftAlertCall.enroll]);
          // The older ACK changes only A's native outbox row; its callback rereads B.
          bridge.tokenChanged!();
          await tester.pump();
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(bridge.bindingsDuty, 1);
          expect(legacy, isEmpty);
          expect(repo.decisions, isEmpty);
          await tester.pumpWidget(const SizedBox.shrink());
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => _start,
        dutyRpc: (call, input, valid) async {
          expect(input['p_consent_id'], bId);
          expect(valid(), true);
          calls.add(call);
          return _grant(issued: call == ShiftAlertCall.enroll, consent: bId);
        },
      );
    },
  );
  testWidgets(
    'a cached-menu network outage silences duty effects without revoking; online revalidates only status',
    (tester) async {
      final bridge = _DutyBridge()
        ..nativeState = _activeDuty(const Duration(hours: 12));
      await _run(
        tester,
        (c, b, repo, legacy) async {
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          c.read(posOfflineModeProvider.notifier).recordSetupRequired();
          await tester.pump();
          expect(c.read(backgroundOrderAlertsProvider).enabled, isFalse);
          expect(bridge.effectsSuspensions, 1);
          expect(bridge.suspends + bridge.disables, 0);
          expect(bridge.statusValidations, 0);
          c.read(posOfflineModeProvider.notifier).recordOnlineFetch();
          await tester.pump();
          expect(bridge.statusValidations, 1);
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(legacy, isEmpty);
          expect(bridge.grantsPrepared + bridge.prepPreviews, 0);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => _start,
      );
    },
  );
  testWidgets(
    'active native duty survives eight hours; at negotiated deadline no passive enrollment',
    (tester) async {
      final bridge = _DutyBridge()
        ..nativeState = _activeDuty(const Duration(hours: 12));
      var now = _start;
      await _run(
        tester,
        (c, b, repo, legacy) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          expect(c.read(backgroundOrderAlertsProvider).authorizedUntil, _end);
          owner.onPaused();
          now = now.add(const Duration(hours: 8));
          await tester.pump(const Duration(hours: 8));
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          bridge.nativeState = {..._none, 'phase': 'expired'};
          now = _end;
          await tester.pump(const Duration(hours: 4));
          expect(c.read(backgroundOrderAlertsProvider).enabled, isFalse);
          owner.onResume();
          await tester.pump();
          expect(
            c.read(backgroundOrderAlertsProvider).authorizationExpired,
            true,
          );
          expect(legacy, isEmpty);
          expect(bridge.prepares, 0);
          expect(bridge.grantsPrepared, 0);
        },
        suppliedBridge: bridge,
        nativeEnabled: false,
        clock: () => now,
      );
    },
  );
  test(
    'duty wire proof rejects missing, type-confused and drifting approval fields',
    () {
      for (final broken in [
        {..._grant(), 'unexpected': 'x'},
        {..._grant(), 'ok': 1},
        {..._grant(), 'mode': 'legacy'},
        {..._grant(), 'policy_revision': 42},
        {..._grant(), 'authority_expires_at': '2026-02-31T09:00:00Z'},
        {..._grant(), 'server_time': '2026-11-05T01:00:00'},
        {..._grant(), 'authority_expires_at': _start.toIso8601String()},
      ]) {
        expect(
          ShiftAlertPreview.parse(broken, consent: _cid, issued: false),
          isNull,
        );
      }
      expect(
        ShiftAlertStatus.parse({
          ..._activeDuty(const Duration(hours: 12)),
          'remaining_ms': '43200000',
        }),
        isNull,
      );
      expect(ShiftAlertStatus.parse({..._none, 'phase': 'new-type'}), isNull);
    },
  );
  testWidgets(
    'shift revoke fence blocks legacy passive registration after restart',
    (tester) async {
      await _run(tester, (c, b, repo, registrations) async {
        expect(b.prepares, 0);
        expect(registrations, isEmpty);
        expect(c.read(backgroundOrderAlertsProvider).enabled, isFalse);
      }, suppliedBridge: _DutyBridge()..nativeState = _revoking);
    },
  );

  testWidgets('passive registration cannot replace a saved explicit result', (
    tester,
  ) async {
    unawaited(
      saveBackgroundAlertAttempt(
        const BackgroundOrderAlertState(
          available: true,
          failed: true,
          failureReason: BackgroundOrderAlertFailure.registrationRejected,
        ),
      ),
    );
    await tester.pump();
    final previous = latestBackgroundAlertAttempt.value;
    await _run(tester, (c, b, r, registrations) async {
      expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      expect(registrations, hasLength(1));
      expect(latestBackgroundAlertAttempt.value, same(previous));
      expect(r.decisions, isEmpty);
    });
  });

  testWidgets(
    'explicit attempt retains cleanup refusal after intent completion',
    (tester) async {
      await _run(
        tester,
        (c, b, r, registrations) async {
          b.cleanupThrows = true;
          await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
          final report = latestBackgroundAlertAttempt.value!;
          expect(report.values['result'], 'cleanupFailed');
          expect(report.values['registration'], 'confirmed');
          expect(report.values['bound'], false);
          expect(report.values['cleanup_quarantined'], true);
          expect(c.read(backgroundOrderAlertsProvider).enabled, false);
          expect(registrations, hasLength(1));
          expect(r.decisions, isEmpty);
          b.cleanupThrows = false;
        },
        nativeEnabled: false,
        bindsAllowed: false,
      );
    },
  );

  testWidgets(
    'missing authority reports refusal without preparing or registering',
    (tester) async {
      await _run(tester, (c, b, r, registrations) async {
        c.read(_identity.notifier).state = null;
        await tester.pump();
        final prepares = b.prepares;
        await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
        expect(
          latestBackgroundAlertAttempt.value?.values['result'],
          'unavailable',
        );
        expect(
          latestBackgroundAlertAttempt.value?.values['registration'],
          'notAttempted',
        );
        expect(b.prepares, prepares);
        expect(registrations, isEmpty);
        expect(r.decisions, isEmpty);
      }, nativeEnabled: false);
    },
  );

  testWidgets(
    'inactivity handshake timeout is fail closed and cannot become a late success',
    (tester) async {
      const channel = MethodChannel('restoflow.pos/idle-timeout-test');
      final completion = Completer<bool>();
      final methods = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        methods.add(call.method);
        expect(call.method, 'retainInactivity');
        expect((call.arguments as Map)['reason'], 'INACTIVITY_UI_LOCK');
        return completion.future;
      });
      final bridge = MethodChannelBackgroundOrderAlertBridge(channel: channel);
      var result = true;
      final pending = bridge
          .retainForInactivity('synthetic-confirmed-identity')
          .then((value) {
            result = value;
          });
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await pending;
      expect(result, false);
      completion.complete(true);
      await tester.pump();
      expect(result, false);
      expect(methods, ['retainInactivity']);
      await bridge.dispose();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      );
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
  const lockedDevice = DeviceContext(
    organizationId: 'idle-org',
    restaurantId: 'idle-restaurant',
    branchId: 'idle-branch',
    deviceId: deviceId,
    deviceType: 'pos',
    deviceSessionId: 'idle-device-session',
  );
  void retainProof(ProviderContainer c, {bool matchingScope = true}) {
    final proofOwner = c.read(backgroundAlertInactivityLockProvider.notifier);
    final proof = proofOwner.begin(
      identity: c.read(onlineOrderInboxIdentityProvider)!,
      organizationId: matchingScope ? lockedDevice.organizationId : 'other-org',
      restaurantId: lockedDevice.restaurantId,
      branchId: lockedDevice.branchId,
      deviceId: deviceId,
      deviceSessionId: lockedDevice.deviceSessionId!,
      pinSessionId: pinId,
      employeeProfileId: 'idle-employee',
      validUntil: DateTime.now().add(const Duration(hours: 1)),
    );
    proofOwner.confirm(proof);
  }

  testWidgets(
    'trusted inactivity null identity survives rebuild and disposal without prepare or renewal',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        expect(c.read(backgroundOrderAlertsProvider).enabled, true);
        final prepares = b.prepares;
        final registrations = reg.length;
        expect(b.suspends, 0, reason: 'no cleanup before the inactivity proof');
        retainProof(c);
        c.read(_identity.notifier).state = null;
        await tester.pump(Duration.zero);
        expect(b.disables, 0);
        expect(b.suspends, 0);
        c.invalidate(backgroundOrderAlertsProvider);
        c.read(backgroundOrderAlertsProvider);
        await tester.pump(Duration.zero);
        expect(b.disables, 0);
        expect(b.suspends, 0);
        expect(b.prepares, prepares);
        expect(reg.length, registrations);
        expect(r.decisions, isEmpty);
        c.read(backgroundOrderAlertsProvider.notifier).onResume();
        await tester.pump();
        expect(b.prepares, prepares);
        expect(reg.length, registrations);
      }, deviceContext: lockedDevice);
    },
  );
  testWidgets('arbitrary null identity without trusted proof still revokes', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      c.read(_identity.notifier).state = null;
      await tester.pump(Duration.zero);
      expect(b.disables + b.suspends, greaterThan(0));
      expect(r.decisions, isEmpty);
    }, deviceContext: lockedDevice);
  });
  testWidgets('foreign scope proof cannot preserve native delegation', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      retainProof(c, matchingScope: false);
      c.read(_identity.notifier).state = null;
      await tester.pump(Duration.zero);
      expect(b.disables + b.suspends, greaterThan(0));
      expect(r.decisions, isEmpty);
    }, deviceContext: lockedDevice);
  });
  testWidgets('explicit OFF clears idle proof and cannot re-enable on resume', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      retainProof(c);
      c.read(_identity.notifier).state = null;
      await tester.pump(Duration.zero);
      final registrations = reg.length;
      await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(false);
      await tester.pump(Duration.zero);
      expect(c.read(backgroundAlertInactivityLockProvider), isNull);
      expect(b.disables, greaterThan(0));
      c.read(backgroundOrderAlertsProvider.notifier).onResume();
      await tester.pump();
      expect(reg.length, registrations);
      expect(r.decisions, isEmpty);
    }, deviceContext: lockedDevice);
  });
  testWidgets(
    'unavailable Firebase keeps activation failure visible without prompting',
    (tester) async {
      await _run(
        tester,
        (c, b, r, registrations) async {
          final state = c.read(backgroundOrderAlertsProvider);
          expect(
            state.available,
            true,
            reason: 'supported build must retain recovery UI',
          );
          expect(state.enabled, false);
          expect(state.failed, true);
          expect(
            state.failureReason,
            BackgroundOrderAlertFailure.firebaseUnavailable,
          );
          expect(state.diagnostics.firebaseInitialized, false);
          expect(state.diagnostics.tokenAcquired, isNull);
          expect(
            state.diagnostics.registration,
            BackgroundOrderAlertRegistrationResult.notAttempted,
          );
          expect(b.permissionPrompts, 0);
          expect(registrations, isEmpty);
          expect(b.bindings, isEmpty);
          expect(r.decisions, isEmpty);
        },
        prepare: (_) async => {
          'available': false,
          'enabled': false,
          'failure_reason': 'firebase_unavailable',
          'diagnostics': {'firebase_initialized': false},
        },
      );
    },
  );
  for (final (nativeReason, expected) in [
    ('permission_denied', BackgroundOrderAlertFailure.permissionDenied),
    (
      'notifications_disabled',
      BackgroundOrderAlertFailure.notificationsDisabled,
    ),
    ('channel_missing', BackgroundOrderAlertFailure.channelUnavailable),
    (
      'channel_importance_low',
      BackgroundOrderAlertFailure.channelImportanceTooLow,
    ),
    ('channel_sound_missing', BackgroundOrderAlertFailure.channelSoundMissing),
    ('firebase_unavailable', BackgroundOrderAlertFailure.firebaseUnavailable),
    ('token_unavailable', BackgroundOrderAlertFailure.tokenUnavailable),
    ('untrusted native detail', BackgroundOrderAlertFailure.unavailable),
  ]) {
    testWidgets('native refusal $nativeReason exposes only its safe reason', (
      tester,
    ) async {
      await _run(
        tester,
        (c, b, r, registrations) async {
          await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
          final state = c.read(backgroundOrderAlertsProvider);
          expect(state.enabled, false);
          expect(state.failed, true);
          expect(state.failureReason, expected);
          expect(state.diagnostics.permissionAllowed, true);
          expect(state.diagnostics.channelSoundPresent, false);
          expect(state.diagnostics.tokenAcquired, false);
          expect(
            state.diagnostics.registration,
            BackgroundOrderAlertRegistrationResult.notAttempted,
          );
          expect(registrations, isEmpty);
          expect(b.bindings, isEmpty);
          expect(r.decisions, isEmpty);
        },
        prepare: (_) async => {
          'available': true,
          'enabled': false,
          'failure_reason': nativeReason,
          'diagnostics': {
            'permission_allowed': true,
            'channel_sound_present': false,
            'token_acquired': false,
            'fcm_token': 'must-not-be-retained',
          },
        },
      );
    });
  }
  test('native diagnostics accept only booleans from named safe fields', () {
    final diagnostics = BackgroundOrderAlertDiagnostics.fromPreparation({
      'diagnostics': {
        'permission_allowed': 'true',
        'notifications_enabled': 1,
        'channel_present': true,
        'channel_importance_allowed': false,
        'firebase_initialized': true,
        'token_acquired': 'sensitive-untrusted-value',
      },
    });
    expect(diagnostics.permissionAllowed, isNull);
    expect(diagnostics.notificationsEnabled, isNull);
    expect(diagnostics.channelPresent, true);
    expect(diagnostics.channelImportanceAllowed, false);
    expect(diagnostics.firebaseInitialized, true);
    expect(diagnostics.tokenAcquired, isNull);
  });
  for (final (businessError, expected, registration) in [
    (
      'disabled',
      BackgroundOrderAlertFailure.registrationDisabled,
      BackgroundOrderAlertRegistrationResult.disabled,
    ),
    (
      'invalid_session',
      BackgroundOrderAlertFailure.registrationInvalidSession,
      BackgroundOrderAlertRegistrationResult.invalidSession,
    ),
    (
      'invalid_request',
      BackgroundOrderAlertFailure.registrationRejected,
      BackgroundOrderAlertRegistrationResult.rejected,
    ),
    (
      'untrusted response detail',
      BackgroundOrderAlertFailure.unavailable,
      BackgroundOrderAlertRegistrationResult.unavailable,
    ),
  ]) {
    testWidgets(
      'HTTP-success business $businessError stays OFF and classified',
      (tester) async {
        final transport = _Transport(
          () async => {'ok': false, 'error': businessError},
        );
        final store = InMemoryDeviceSessionSecretStore();
        await store.write(
          const DeviceSessionCredential(
            deviceId: deviceId,
            sessionToken: 'synthetic-device-token',
          ),
        );
        await _run(
          tester,
          (c, b, r, _) async {
            await c
                .read(backgroundOrderAlertsProvider.notifier)
                .setEnabled(true);
            final state = c.read(backgroundOrderAlertsProvider);
            expect(state.enabled, false);
            expect(state.failed, true);
            expect(state.failureReason, expected);
            expect(state.diagnostics.registration, registration);
            expect(state.diagnostics.registrationQuarantined, false);
            expect(
              latestBackgroundAlertAttempt.value?.values['result'],
              expected.name,
            );
            expect(
              latestBackgroundAlertAttempt.value?.values['registration'],
              registration.name,
            );
            expect(transport.calls, ['pos_register_order_alert']);
            expect(b.bindings, isEmpty);
            expect(r.decisions, isEmpty);
          },
          nativeEnabled: false,
          transport: transport,
          store: store,
        );
      },
    );
  }
  testWidgets('native bind refusal is distinct from registration success', (
    tester,
  ) async {
    await _run(
      tester,
      (c, b, r, registrations) async {
        await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
        final state = c.read(backgroundOrderAlertsProvider);
        expect(state.failureReason, BackgroundOrderAlertFailure.bindingFailed);
        expect(state.enabled, false);
        expect(
          state.diagnostics.registration,
          BackgroundOrderAlertRegistrationResult.confirmed,
        );
        expect(state.diagnostics.bound, false);
        expect(registrations, hasLength(1));
        expect(b.bindings, hasLength(1));
        expect(r.decisions, isEmpty);
      },
      nativeEnabled: false,
      bindsAllowed: false,
    );
  });
  testWidgets(
    'token change during prepare re-reads latest token before one registration',
    (tester) async {
      final oldLookup = Completer<Map<String, dynamic>>();
      var lookups = 0;
      await _run(
        tester,
        (container, bridge, repository, registrations) async {
          bridge.tokenChanged!();
          oldLookup.complete({
            ..._prepared(),
            'fcm_token': 'synthetic-old-token',
          });
          await tester.pump();
          expect(lookups, 2);
          expect(registrations, hasLength(1));
          expect(
            registrations.single['p_fcm_token'],
            'synthetic-current-token',
          );
          expect(bridge.permissionPrompts, 0);
          expect(bridge.bindings, hasLength(1));
          expect(container.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(repository.decisions, isEmpty);
        },
        prepare: (_) => ++lookups == 1
            ? oldLookup.future
            : Future.value({
                ..._prepared(),
                'fcm_token': 'synthetic-current-token',
              }),
      );
    },
  );
  testWidgets(
    'token hints during an issued registration reconcile once after its native lane',
    (tester) async {
      final first = Completer<Map>();
      var issued = 0;
      await _run(
        tester,
        (container, bridge, repository, registrations) async {
          expect(registrations, hasLength(1));
          for (var i = 0; i < 5; i++) {
            bridge.tokenChanged!();
          }
          expect(registrations, hasLength(1));
          first.complete(_registered());
          await tester.pump();
          expect(registrations, hasLength(2));
          expect(bridge.bindings, hasLength(2));
          expect(bridge.permissionPrompts, 0);
          expect(container.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(repository.decisions, isEmpty);
        },
        register: (_) =>
            ++issued == 1 ? first.future : Future.value(_registered()),
      );
    },
  );
  testWidgets(
    'paused registration retains token hints and binds the latest server generation after resume',
    (tester) async {
      final firstRegistration = Completer<Map>();
      var calls = 0;
      const latestGeneration = '44444444-4444-4444-8444-444444444444';
      await _run(
        tester,
        (container, bridge, repository, registrations) async {
          final controller = container.read(
            backgroundOrderAlertsProvider.notifier,
          );
          expect(registrations, hasLength(1));
          controller.onPaused();
          bridge.tokenChanged!();
          firstRegistration.complete(_registered());
          await tester.pump();
          expect(bridge.bindings, isEmpty);
          expect(registrations, hasLength(1));
          controller.onResume();
          await tester.pump();
          expect(registrations, hasLength(2));
          expect(bridge.bindings, hasLength(2));
          expect(
            bridge.bindings.last['registration_generation'],
            latestGeneration,
          );
          expect(container.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(bridge.permissionPrompts, 0);
          expect(repository.decisions, isEmpty);
        },
        register: (_) => ++calls == 1
            ? firstRegistration.future
            : Future.value({..._registered(), 'generation': latestGeneration}),
      );
    },
  );
  testWidgets(
    'foreground renewal never extends an unchanged server authorization deadline',
    (tester) async {
      var clock = DateTime.utc(2026, 10, 20, 12);
      final expiry = clock.add(const Duration(minutes: 5));
      await _run(
        tester,
        (container, bridge, repository, registrations) async {
          for (final minutes in [3, 1, 1]) {
            clock = clock.add(Duration(minutes: minutes));
            await tester.pump(Duration(minutes: minutes));
          }
          expect(registrations, hasLength(3));
          expect(
            container.read(backgroundOrderAlertsProvider).enabled,
            isFalse,
          );
          expect(
            container.read(backgroundOrderAlertsProvider).authorizationExpired,
            isTrue,
          );
          expect(bridge.permissionPrompts, 0);
          expect(repository.decisions, isEmpty);
        },
        clock: () => clock,
        register: (_) async => {
          'ok': true,
          'registration_id': '22222222-2222-4222-8222-222222222222',
          'generation': '33333333-3333-4333-8333-333333333333',
          'authority_expires_at': expiry.toIso8601String(),
        },
      );
    },
  );
  testWidgets(
    'foreground opt-in renews before expiry without another permission prompt',
    (tester) async {
      var clock = DateTime.utc(2026, 10, 20, 12);
      await _run(
        tester,
        (container, bridge, repository, registrations) async {
          expect(registrations, hasLength(1));
          expect(container.read(backgroundOrderAlertsProvider).enabled, isTrue);
          clock = clock.add(const Duration(minutes: 2, seconds: 59));
          await tester.pump(const Duration(minutes: 2, seconds: 59));
          expect(registrations, hasLength(1));
          clock = clock.add(const Duration(seconds: 1));
          await tester.pump(const Duration(seconds: 1));
          expect(registrations, hasLength(2));
          expect(bridge.bindings, hasLength(2));
          expect(bridge.permissionPrompts, 0);
          expect(repository.decisions, isEmpty);
          expect(container.read(backgroundOrderAlertsProvider).enabled, isTrue);
        },
        clock: () => clock,
        register: (_) async => {
          'ok': true,
          'registration_id': '22222222-2222-4222-8222-222222222222',
          'generation': '33333333-3333-4333-8333-333333333333',
          'authority_expires_at': clock
              .add(const Duration(minutes: 5))
              .toIso8601String(),
        },
      );
    },
  );
  testWidgets(
    'a slow device clock and delayed bind cannot extend the native eight-hour cap',
    (tester) async {
      final start = DateTime.utc(2026, 10, 20, 12);
      var now = start;
      final localEnd = start.add(const Duration(hours: 8));
      final serverEnd = localEnd.add(const Duration(minutes: 5));
      final bound = Completer<bool>();
      await _run(
        tester,
        (c, b, repo, registrations) async {
          expect(
            b.bindings.single['authority_expires_at'],
            serverEnd.toIso8601String(),
          );
          now = start.add(const Duration(minutes: 1));
          await tester.pump(const Duration(minutes: 1));
          bound.complete(true);
          await tester.pump();
          expect(
            c.read(backgroundOrderAlertsProvider).authorizedUntil,
            localEnd,
          );
          c.read(backgroundOrderAlertsProvider.notifier).onPaused();
          now = localEnd;
          await tester.pump(const Duration(hours: 7, minutes: 59));
          expect(c.read(backgroundOrderAlertsProvider).enabled, isFalse);
          expect(
            c.read(backgroundOrderAlertsProvider).authorizationExpired,
            isTrue,
          );
          expect(registrations, hasLength(1));
          expect(repo.decisions, isEmpty);
        },
        clock: () => now,
        bind: (_) => bound.future,
        register: (_) async => {
          ..._registered(),
          'authority_expires_at': serverEnd.toIso8601String(),
        },
      );
    },
  );
  testWidgets(
    'saved opt-in stops reporting ready at the paused grant deadline',
    (tester) async {
      var now = DateTime.utc(2026, 10, 20, 12);
      final deadline = now.add(const Duration(hours: 8));
      await _run(
        tester,
        (c, b, repo, registrations) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(
            c.read(backgroundOrderAlertsProvider).authorizedUntil,
            deadline,
          );
          owner.onPaused();
          now = deadline.subtract(const Duration(milliseconds: 1));
          await tester.pump(
            const Duration(hours: 8) - const Duration(milliseconds: 1),
          );
          expect(c.read(backgroundOrderAlertsProvider).enabled, isTrue);
          now = deadline;
          await tester.pump(const Duration(milliseconds: 1));
          expect(c.read(backgroundOrderAlertsProvider).enabled, isFalse);
          expect(
            c.read(backgroundOrderAlertsProvider).authorizationExpired,
            isTrue,
          );
          expect(c.read(backgroundOrderAlertsProvider).authorizedUntil, isNull);
          expect(registrations, hasLength(1));
          expect(b.permissionPrompts, 0);
          expect(repo.decisions, isEmpty);
          await owner.setEnabled(false);
          owner.onResume();
          await tester.pump();
          expect(b.disables, 1);
          expect(registrations, hasLength(1));
        },
        clock: () => now,
        register: (_) async => {
          ..._registered(),
          'authority_expires_at': deadline.toIso8601String(),
        },
      );
    },
  );
  testWidgets(
    'resume expires a frozen grant even while a passive preparation is pending',
    (tester) async {
      var now = DateTime.utc(2026, 10, 20, 12);
      final deadline = now.add(const Duration(hours: 8));
      final preparation = Completer<Map<String, dynamic>>();
      var prepares = 0;
      await _run(
        tester,
        (c, b, repo, registrations) async {
          final owner = c.read(backgroundOrderAlertsProvider.notifier);
          b.tokenChanged!();
          await tester.pump();
          expect(prepares, 2);
          owner.onPaused();
          // Android may freeze Dart timers until the Activity resumes.
          now = deadline;
          owner.onResume();
          final onReturn = c.read(backgroundOrderAlertsProvider);
          preparation.complete(_prepared());
          await tester.pump();
          expect(onReturn.enabled, isFalse);
          expect(onReturn.authorizationExpired, isTrue);
          expect(registrations, hasLength(1));
          expect(b.bindings, hasLength(1));
          expect(b.permissionPrompts, 0);
          expect(repo.decisions, isEmpty);
        },
        clock: () => now,
        prepare: (_) async =>
            ++prepares == 2 ? preparation.future : _prepared(),
        register: (_) async => {
          ..._registered(),
          'authority_expires_at': deadline.toIso8601String(),
        },
      );
    },
  );
  testWidgets(
    'expired background delegation needs a fresh authenticated identity',
    (tester) async {
      var clock = DateTime.utc(2026, 10, 20, 12);
      await _run(
        tester,
        (container, bridge, repository, registrations) async {
          final controller = container.read(
            backgroundOrderAlertsProvider.notifier,
          );
          controller.onPaused();
          clock = clock.add(const Duration(hours: 9));
          await tester.pump(const Duration(hours: 9));
          expect(registrations, hasLength(1));
          controller.onResume();
          await tester.pump();
          expect(registrations, hasLength(1));
          expect(
            container.read(backgroundOrderAlertsProvider).enabled,
            isFalse,
          );
          expect(
            container.read(backgroundOrderAlertsProvider).authorizationExpired,
            isTrue,
          );
          expect(bridge.permissionPrompts, 0);
          // Existing PIN authentication publishes a new identity. Re-enabling
          // under that real identity uses the existing consent flow; this
          // notification controller never manufactures a PIN session.
          container.read(_identity.notifier).state =
              'synthetic-scope|device-session|new-real-pin';
          await tester.pump();
          await container
              .read(backgroundOrderAlertsProvider.notifier)
              .setEnabled(true);
          expect(registrations, hasLength(2));
          expect(container.read(backgroundOrderAlertsProvider).enabled, isTrue);
          expect(repository.decisions, isEmpty);
        },
        clock: () => clock,
        register: (_) async => {
          'ok': true,
          'registration_id': '22222222-2222-4222-8222-222222222222',
          'generation': '33333333-3333-4333-8333-333333333333',
          'authority_expires_at': clock
              .add(const Duration(hours: 8))
              .toIso8601String(),
        },
      );
    },
  );
  for (final missingPlugin in [false, true]) {
    testWidgets(
      'real MethodChannel ${missingPlugin ? 'missing plugin' : 'platform error'} cleanup fails closed without throwing legacy writers',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        const channel = MethodChannel('restoflow.pos/background_order_alert');
        var failing = true;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            if (failing) {
              if (missingPlugin) throw MissingPluginException();
              throw PlatformException(code: 'synthetic-error');
            }
            return null;
          },
        );
        final bridge = MethodChannelBackgroundOrderAlertBridge(
          channel: channel,
        );
        var registrations = 0;
        final container = ProviderContainer(
          overrides: [
            backgroundOrderAlertsBuildEnabledProvider.overrideWithValue(true),
            backgroundOrderAlertBridgeProvider.overrideWithValue(bridge),
            backgroundOrderAlertRegisterProvider.overrideWithValue((
              params, {
              authorize,
              isCurrent,
            }) async {
              registrations++;
              return _registered();
            }),
            onlineOrderInboxIdentityProvider.overrideWithValue(
              'synthetic-identity',
            ),
            onlineOrderInboxRepositoryProvider.overrideWithValue(
              FakeInboxRepository(),
            ),
            onlineOrderInboxPollIntervalProvider.overrideWithValue(null),
            onlineOrderInboxAlertIntervalProvider.overrideWithValue(null),
          ],
        );
        container.listen(backgroundOrderAlertsProvider, (_, __) {});
        try {
          await tester.pump();
          await bridge.disable(); // existing logout/unpair writers never throw
          await bridge.suspend();
          expect(await bridge.revoke(), false);
          final controller = container.read(
            backgroundOrderAlertsProvider.notifier,
          );
          await controller.setEnabled(false);
          expect(container.read(backgroundOrderAlertsProvider).failed, true);
          await controller.setEnabled(true);
          expect(container.read(backgroundOrderAlertsProvider).enabled, false);
          expect(registrations, 0);
          await bridge.dispose();
          expect(await bridge.revoke(), false);
          failing = false;
          await controller.setEnabled(false); // successful observed revocation
          expect(await bridge.revoke(), true); // native void success is null
          expect(await bridge.bind({}), false); // still disposed: cannot enable
        } finally {
          failing = false;
          container.dispose();
          await tester.pump(Duration.zero);
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          );
          debugDefaultTargetPlatformOverride = null;
        }
      },
    );
  }
  testWidgets(
    'repeated consent, resume and token hints share one native lane',
    (tester) async {
      final automatic = Completer<Map<String, dynamic>>();
      final permission = Completer<Map<String, dynamic>>();
      final registration = Completer<Map>();
      final binding = Completer<bool>();
      await _run(
        tester,
        (c, b, r, reg) async {
          final controller = c.read(backgroundOrderAlertsProvider.notifier);
          final first = controller.setEnabled(true);
          final second = controller.setEnabled(true);
          for (var i = 0; i < 5; i++) {
            controller.onResume();
            b.tokenChanged!();
          }
          expect(identical(first, second), true);
          expect(b.prepares, 1);
          automatic.complete(_prepared(enabled: false));
          await tester.pump();
          expect(b.prepares, 2);
          expect(b.permissionPrompts, 1);
          permission.complete(_prepared());
          await tester.pump();
          expect(reg, hasLength(1));
          expect(c.read(backgroundOrderAlertsProvider).enabled, false);
          registration.complete(_registered());
          await tester.pump();
          expect(b.bindings, hasLength(1));
          expect(c.read(backgroundOrderAlertsProvider).enabled, false);
          binding.complete(true);
          await tester.pump();
          await first;
          await second;
          expect(c.read(backgroundOrderAlertsProvider).enabled, true);
          expect(c.read(backgroundOrderAlertsProvider).busy, false);
          expect(r.decisions, isEmpty);
        },
        prepare: (explicit) => explicit ? permission.future : automatic.future,
        register: (_) => registration.future,
        bind: (_) => binding.future,
      );
    },
  );
  for (final result in ['denied', 'unavailable', 'error', 'bind-refused']) {
    testWidgets(
      'explicit $result stays visibly failed through passive refresh',
      (tester) async {
        await _run(
          tester,
          (c, b, r, reg) async {
            await c
                .read(backgroundOrderAlertsProvider.notifier)
                .setEnabled(true);
            expect(c.read(backgroundOrderAlertsProvider).failed, true);
            expect(c.read(backgroundOrderAlertsProvider).available, true);
            expect(c.read(backgroundOrderAlertsProvider).busy, false);
            final prepares = b.prepares;
            b.tokenChanged!();
            c.read(backgroundOrderAlertsProvider.notifier).onResume();
            await c.read(onlineOrderInboxControllerProvider.notifier).refresh();
            await tester.pump();
            expect(c.read(backgroundOrderAlertsProvider).failed, true);
            expect(b.prepares, prepares);
            expect(r.decisions, isEmpty);
          },
          nativeEnabled: false,
          bindsAllowed: result != 'bind-refused',
          prepare: (explicit) async {
            if (!explicit) return _prepared(enabled: false);
            if (result == 'error') throw StateError('synthetic bridge error');
            return {
              ..._prepared(enabled: result == 'bind-refused'),
              'available': result != 'unavailable',
            };
          },
        );
      },
    );
  }
  testWidgets('permission completion after resume continues exactly once', (
    tester,
  ) async {
    final permission = Completer<Map<String, dynamic>>();
    await _run(
      tester,
      (c, b, r, reg) async {
        final controller = c.read(backgroundOrderAlertsProvider.notifier);
        final enabling = controller.setEnabled(true);
        await tester.pump();
        controller.onPaused();
        controller.onResume();
        permission.complete(_prepared());
        await tester.pump();
        await enabling;
        expect(reg, hasLength(1));
        expect(b.permissionPrompts, 1);
        expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      },
      prepare: (explicit) async =>
          explicit ? permission.future : _prepared(enabled: false),
    );
  });
  testWidgets('completed RPC is parked across pause instead of replayed', (
    tester,
  ) async {
    final registration = Completer<Map>();
    await _run(
      tester,
      (c, b, r, reg) async {
        final controller = c.read(backgroundOrderAlertsProvider.notifier);
        final enabling = controller.setEnabled(true);
        await tester.pump();
        expect(reg, hasLength(1));
        controller.onPaused();
        registration.complete(_registered());
        await tester.pump();
        expect(b.bindings, isEmpty);
        controller.onResume();
        await tester.pump();
        await enabling;
        expect(reg, hasLength(1));
        expect(b.bindings, hasLength(1));
        expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      },
      nativeEnabled: false,
      register: (_) => registration.future,
    );
  });
  for (final stage in ['prepare', 'rpc', 'bind']) {
    for (final cancellation in [
      'off',
      'logout',
      'replacement',
      'dispose',
      'invalid-PIN',
    ]) {
      testWidgets(
        '$cancellation during $stage rejects late obsolete completion',
        (tester) async {
          final gate = Completer<void>();
          await _run(
            tester,
            (c, b, r, reg) async {
              final controller = c.read(backgroundOrderAlertsProvider.notifier);
              final enabling = controller.setEnabled(true);
              await tester.pump();
              if (cancellation == 'off') {
                await controller.setEnabled(false);
              } else if (cancellation == 'logout' ||
                  cancellation == 'replacement') {
                c.read(_identity.notifier).state = cancellation == 'logout'
                    ? null
                    : 'replacement-PIN';
                await tester.pump(Duration.zero);
              } else if (cancellation == 'invalid-PIN') {
                r.onFetch = (_, __) async => throw const OnlineInboxException(
                  OnlineInboxFailure.invalidSession,
                );
                await c
                    .read(onlineOrderInboxControllerProvider.notifier)
                    .refresh();
                await tester.pump();
              } else {
                c.dispose();
              }
              await enabling;
              gate.complete();
              await tester.pump();
              expect(
                b.enabled,
                false,
                reason: 'late native completion must be revoked',
              );
              if (stage == 'prepare') expect(reg, isEmpty);
              if (stage != 'bind') expect(b.bindings, isEmpty);
              if (cancellation == 'off' || cancellation == 'invalid-PIN') {
                expect(c.read(backgroundOrderAlertsProvider).enabled, false);
                expect(c.read(backgroundOrderAlertsProvider).busy, false);
              }
              expect(r.decisions, isEmpty);
            },
            nativeEnabled: false,
            prepare: (explicit) async {
              if (!explicit) return _prepared(enabled: false);
              if (stage == 'prepare') await gate.future;
              return _prepared();
            },
            register: (_) async {
              if (stage == 'rpc') await gate.future;
              return _registered();
            },
            bind: (_) async {
              if (stage == 'bind') await gate.future;
              return true;
            },
          );
        },
      );
    }
  }
  for (final stage in ['prepare', 'rpc', 'bind']) {
    testWidgets('OFF then new intent waits for old $stage cleanup', (
      tester,
    ) async {
      final gate = Completer<void>();
      var held = false;
      await _run(
        tester,
        (c, b, r, reg) async {
          final controller = c.read(backgroundOrderAlertsProvider.notifier);
          final old = controller.setEnabled(true);
          await tester.pump();
          final before = b.prepares;
          await controller.setEnabled(false);
          await old;
          final current = controller.setEnabled(true);
          await tester.pump();
          expect(c.read(backgroundOrderAlertsProvider).busy, true);
          expect(b.prepares, before);
          gate.complete();
          await tester.pump();
          await current;
          expect(c.read(backgroundOrderAlertsProvider).enabled, true);
          expect(c.read(backgroundOrderAlertsProvider).failed, false);
          expect(b.permissionPrompts, 2);
          expect(b.bindings.length, stage == 'bind' ? 2 : 1);
          expect(r.decisions, isEmpty);
        },
        nativeEnabled: false,
        prepare: (explicit) async {
          if (!explicit) return _prepared(enabled: false);
          if (stage == 'prepare' && !held) {
            held = true;
            await gate.future;
          }
          return _prepared();
        },
        register: (_) async {
          if (stage == 'rpc' && !held) {
            held = true;
            await gate.future;
          }
          return _registered();
        },
        bind: (_) async {
          if (stage == 'bind' && !held) {
            held = true;
            await gate.future;
          }
          return true;
        },
      );
    });
  }
  testWidgets(
    'confirmed intent expires without releasing unfinished native work',
    (tester) async {
      final permission = Completer<Map<String, dynamic>>();
      await _run(
        tester,
        (c, b, r, reg) async {
          final controller = c.read(backgroundOrderAlertsProvider.notifier);
          final enabling = controller.setEnabled(true);
          await tester.pump();
          await tester.pump(const Duration(minutes: 2));
          await enabling;
          expect(c.read(backgroundOrderAlertsProvider).failed, true);
          expect(c.read(backgroundOrderAlertsProvider).busy, false);
          permission.complete(_prepared());
          await tester.pump();
          expect(reg, isEmpty);
          expect(b.bindings, isEmpty);
          expect(b.enabled, false);
        },
        prepare: (explicit) async =>
            explicit ? permission.future : _prepared(enabled: false),
      );
    },
  );
  testWidgets('ordinary pause preserves valid native background delegation', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      final suspends = b.suspends;
      final disables = b.disables;
      final controller = c.read(backgroundOrderAlertsProvider.notifier);
      controller.onPaused();
      await tester.pump();
      expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      expect(b.suspends, suspends);
      expect(b.disables, disables);
      controller.onResume();
      await tester.pump();
      expect(reg, hasLength(1));
      controller.onPaused(); // paused disposal also retains the bounded binding
    });
  });
  testWidgets(
    'offline during passive renewal retains opt-in for later online renewal',
    (tester) async {
      final renewal = Completer<Map<String, dynamic>>();
      var passiveCalls = 0;
      await _run(
        tester,
        (c, b, r, reg) async {
          b.tokenChanged!();
          await tester.pump();
          c.read(posOfflineModeProvider.notifier).recordSetupRequired();
          await tester.pump();
          renewal.complete(_prepared());
          await tester.pump();
          expect(b.disables, 0);
          expect(b.retainedOptIns, everyElement(true));
          c.read(posOfflineModeProvider.notifier).recordOnlineFetch();
          b.tokenChanged!();
          await tester.pump();
          expect(c.read(backgroundOrderAlertsProvider).enabled, true);
          expect(reg, hasLength(2));
        },
        prepare: (_) async =>
            ++passiveCalls == 2 ? renewal.future : _prepared(),
      );
    },
  );
  for (final malformed in [
    'refusal',
    'missing-id',
    'bad-id',
    'missing-generation',
    'bad-generation',
    'expired',
    'missing-expiry',
    'non-map',
  ]) {
    testWidgets('actual registration adapter rejects HTTP-success $malformed', (
      tester,
    ) async {
      final transport = _Transport(
        () async => switch (malformed) {
          'refusal' => {'ok': false, 'error': 'disabled'},
          'missing-id' => {..._registered(), 'registration_id': null},
          'bad-id' => {..._registered(), 'registration_id': 'not-an-id'},
          'missing-generation' => {..._registered(), 'generation': null},
          'bad-generation' => {..._registered(), 'generation': 1},
          'expired' => {
            ..._registered(),
            'authority_expires_at': DateTime.utc(2000).toIso8601String(),
          },
          'missing-expiry' => {..._registered(), 'authority_expires_at': null},
          _ => 'not-a-map',
        },
      );
      final store = InMemoryDeviceSessionSecretStore();
      await store.write(
        const DeviceSessionCredential(
          deviceId: deviceId,
          sessionToken: 'synthetic-device-token',
        ),
      );
      await _run(
        tester,
        (c, b, r, reg) async {
          await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
          expect(transport.calls, ['pos_register_order_alert']);
          expect(c.read(backgroundOrderAlertsProvider).failed, true);
          expect(c.read(backgroundOrderAlertsProvider).enabled, false);
          expect(b.bindings, isEmpty);
          expect(r.decisions, isEmpty);
        },
        nativeEnabled: false,
        transport: transport,
        store: store,
      );
    });
  }
  testWidgets('actual adapter binds only valid authenticated registration', (
    tester,
  ) async {
    final transport = _Transport(() async => _registered());
    final store = InMemoryDeviceSessionSecretStore();
    await store.write(
      const DeviceSessionCredential(
        deviceId: deviceId,
        sessionToken: 'synthetic-device-token',
      ),
    );
    await _run(
      tester,
      (c, b, r, reg) async {
        await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
        expect(transport.calls, ['pos_register_order_alert']);
        expect(b.bindings, hasLength(1));
        expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      },
      nativeEnabled: false,
      transport: transport,
      store: store,
    );
  });
  for (final credential in [
    null,
    const DeviceSessionCredential(
      deviceId: 'other-device',
      sessionToken: 'synthetic-device-token',
    ),
    const DeviceSessionCredential(deviceId: deviceId, sessionToken: ''),
  ]) {
    testWidgets(
      'actual adapter refuses absent or mismatched pairing ${credential?.deviceId}',
      (tester) async {
        final transport = _Transport(() async => _registered());
        final store = InMemoryDeviceSessionSecretStore();
        if (credential != null) await store.write(credential);
        await _run(
          tester,
          (c, b, r, reg) async {
            await c
                .read(backgroundOrderAlertsProvider.notifier)
                .setEnabled(true);
            expect(transport.calls, isEmpty);
            expect(c.read(backgroundOrderAlertsProvider).failed, true);
            expect(b.bindings, isEmpty);
          },
          nativeEnabled: false,
          transport: transport,
          store: store,
        );
      },
    );
  }
  for (final cancelled in [true, false]) {
    testWidgets(
      'actual adapter credential wait respects ${cancelled ? 'OFF' : 'pause/resume'} before HTTP',
      (tester) async {
        final transport = _Transport(() async => _registered());
        final store = _GatedStore();
        await _run(
          tester,
          (c, b, r, reg) async {
            final controller = c.read(backgroundOrderAlertsProvider.notifier);
            final enabling = controller.setEnabled(true);
            await tester.pump();
            if (cancelled) {
              await controller.setEnabled(false);
            } else {
              controller.onPaused();
            }
            store.gate.complete(
              const DeviceSessionCredential(
                deviceId: deviceId,
                sessionToken: 'synthetic-device-token',
              ),
            );
            await tester.pump();
            expect(transport.calls, isEmpty);
            if (!cancelled) {
              controller.onResume();
              await tester.pump();
            }
            await enabling;
            expect(transport.calls.length, cancelled ? 0 : 1);
            expect(
              b.bindings.length,
              cancelled ? 0 : 1,
              reason:
                  'failed=${c.read(backgroundOrderAlertsProvider).failed}; suspends=${b.suspends}',
            );
            expect(c.read(backgroundOrderAlertsProvider).enabled, !cancelled);
          },
          nativeEnabled: false,
          transport: transport,
          store: store,
        );
      },
    );
  }
  testWidgets('cleanup error is sanitized and quarantines newer native work', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      b.cleanupThrows = true;
      final controller = c.read(backgroundOrderAlertsProvider.notifier);
      await controller.setEnabled(false);
      expect(c.read(backgroundOrderAlertsProvider).failed, true);
      expect(
        c.read(backgroundOrderAlertsProvider).failureReason,
        BackgroundOrderAlertFailure.cleanupFailed,
      );
      expect(
        c.read(backgroundOrderAlertsProvider).diagnostics.cleanupQuarantined,
        true,
      );
      final before = b.prepares;
      await controller.setEnabled(true);
      expect(b.prepares, before);
      expect(
        latestBackgroundAlertAttempt.value?.values['result'],
        'cleanupFailed',
      );
      expect(
        latestBackgroundAlertAttempt.value?.values['cleanup_quarantined'],
        true,
      );
      expect(
        latestBackgroundAlertAttempt.value?.values['registration'],
        'notAttempted',
      );
      b.cleanupThrows = false;
      await controller.setEnabled(
        false,
      ); // explicit successful cleanup recovers
      expect(tester.takeException(), isNull);
    });
  });
  testWidgets(
    'real disposed MethodChannel bridge revokes late permission before replacement',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const channel = MethodChannel('restoflow.pos/background_order_alert');
      final gate = Completer<Map<String, dynamic>>();
      var prepares = 0;
      var disables = 0;
      var nativeOptIn = false;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        if (call.method == 'dutyState') return _none;
        if (call.method == 'prepare') {
          prepares++;
          if (prepares == 1) {
            final result = await gate.future;
            nativeOptIn = true; // late Android permission grants after disposal
            return result;
          }
          return _prepared(enabled: false);
        }
        if (call.method == 'disable' || call.method == 'suspend') {
          disables++;
          nativeOptIn = false;
        }
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      ProviderContainer make() => ProviderContainer(
        overrides: [
          backgroundOrderAlertsBuildEnabledProvider.overrideWithValue(true),
          onlineOrderInboxIdentityProvider.overrideWithValue(
            'synthetic-identity',
          ),
          onlineOrderInboxRepositoryProvider.overrideWithValue(
            FakeInboxRepository(),
          ),
          onlineOrderInboxPollIntervalProvider.overrideWithValue(null),
          onlineOrderInboxAlertIntervalProvider.overrideWithValue(null),
        ],
      );
      final old = make();
      old.listen(backgroundOrderAlertsProvider, (_, __) {});
      await tester.pump();
      old.dispose();
      await tester.pump();
      final replacement = make();
      replacement.listen(backgroundOrderAlertsProvider, (_, __) {});
      await tester.pump();
      expect(prepares, 1);
      gate.complete(_prepared());
      await tester.pump();
      expect(prepares, 2);
      expect(disables, greaterThanOrEqualTo(2));
      expect(nativeOptIn, false);
      expect(replacement.read(backgroundOrderAlertsProvider).enabled, false);
      replacement.dispose();
      await tester.pump(Duration.zero);
      debugDefaultTargetPlatformOverride = null;
    },
  );

  testWidgets('confirmed Enable survives unfinished automatic preparation', (
    tester,
  ) async {
    final automatic = Completer<Map<String, dynamic>>();
    await _run(
      tester,
      (c, b, r, reg) async {
        final enabling = c
            .read(backgroundOrderAlertsProvider.notifier)
            .setEnabled(true);
        await tester.pump();
        expect(c.read(backgroundOrderAlertsProvider).busy, true);
        expect(b.prepares, 1);
        automatic.complete(_prepared(enabled: false));
        await tester.pump();
        await enabling;
        expect(b.permissionPrompts, 1);
        expect(reg, hasLength(1));
        expect(c.read(backgroundOrderAlertsProvider).enabled, true);
        expect(c.read(backgroundOrderAlertsProvider).busy, false);
        expect(r.decisions, isEmpty);
      },
      prepare: (permission) async =>
          permission ? _prepared() : automatic.future,
    );
  });
  testWidgets(
    'permission completion while paused continues on resume without replay',
    (tester) async {
      final permission = Completer<Map<String, dynamic>>();
      await _run(
        tester,
        (c, b, r, reg) async {
          final controller = c.read(backgroundOrderAlertsProvider.notifier);
          final enabling = controller.setEnabled(true);
          await tester.pump();
          controller.onPaused();
          permission.complete(_prepared());
          await tester.pump();
          expect(reg, isEmpty);
          controller.onResume();
          await tester.pump();
          await enabling;
          expect(c.read(backgroundOrderAlertsProvider).busy, false);
          expect(c.read(backgroundOrderAlertsProvider).enabled, true);
          expect(b.permissionPrompts, 1);
          expect(reg, hasLength(1));
          expect(r.decisions, isEmpty);
        },
        prepare: (explicit) async =>
            explicit ? permission.future : _prepared(enabled: false),
      );
    },
  );
  testWidgets('explicit native refusal is visible OFF and recoverable', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
      expect(c.read(backgroundOrderAlertsProvider).failed, true);
      expect(c.read(backgroundOrderAlertsProvider).available, true);
      expect(c.read(backgroundOrderAlertsProvider).enabled, false);
      expect(c.read(backgroundOrderAlertsProvider).busy, false);
      expect(reg, isEmpty);
      expect(r.decisions, isEmpty);
    }, prepare: (_) async => _prepared(enabled: false));
  });
  test(
    'real local logout and unpair writers revoke only notification delegation',
    () async {
      final bridge = _Bridge();
      final c = ProviderContainer(
        overrides: [
          backgroundOrderAlertBridgeProvider.overrideWithValue(bridge),
        ],
      );
      c.read(backgroundOrderAlertBridgeProvider);
      c.read(posSessionControllerProvider.notifier).endSession();
      expect(bridge.disables, 1);
      c
          .read(posDeviceContextProvider.notifier)
          .set(
            const DeviceContext(
              organizationId: 'org',
              restaurantId: 'restaurant',
              branchId: 'branch',
              deviceId: deviceId,
              deviceType: 'pos',
              deviceSessionId: 'session',
            ),
          );
      expect(bridge.disables, 1);
      c.read(posDeviceContextProvider.notifier).set(null);
      expect(bridge.disables, 2);
      c.dispose();
    },
  );
  testWidgets('default OFF adds no native work or registration', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      expect(c.read(backgroundOrderAlertsProvider).available, false);
      expect(b.prepares, 0);
      expect(reg, isEmpty);
      await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
      await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(false);
      expect(c.read(backgroundOrderAlertsProvider).available, false);
      expect(b.prepares, 0);
    }, enabledBuild: false);
  });
  testWidgets('opt-in registration delegates no pairing PIN or customer data', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      expect(reg.single.keys.toSet(), {
        'p_installation_id',
        'p_fcm_token',
        'p_status_secret',
      });
      expect(b.permissionPrompts, 0);
      expect(b.bindings.single.keys.toSet(), {
        'identity',
        'generation',
        'registration_id',
        'registration_generation',
        'endpoint',
        'authority_expires_at',
      });
      expect(b.snapshots, isNotEmpty);
      expect(b.snapshots.last.keys.toSet(), {
        'identity',
        'server_time',
        'requests',
      });
      for (final row in b.snapshots.last['requests'] as List) {
        expect((row as Map).keys.toSet(), {'request_id', 'expires_at'});
      }
      expect(r.decisions, isEmpty);
    });
  });
  testWidgets(
    'explicit enable requests permission; disabled install never registers automatically',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        expect(reg, isEmpty);
        await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(true);
        expect(b.permissionPrompts, 1);
        expect(reg, hasLength(1));
        expect(c.read(backgroundOrderAlertsProvider).enabled, true);
      }, nativeEnabled: false);
    },
  );
  testWidgets(
    'missing Firebase/config and refused native binding fail silent',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        expect(reg, isEmpty);
        expect(c.read(backgroundOrderAlertsProvider).enabled, false);
        await c.read(onlineOrderInboxControllerProvider.notifier).refresh();
        expect(r.fetches, isNotEmpty);
        expect(r.decisions, isEmpty);
      }, nativeAvailable: false);
      await _run(tester, (c, b, r, reg) async {
        expect(c.read(backgroundOrderAlertsProvider).failed, true);
        expect(c.read(backgroundOrderAlertsProvider).enabled, false);
        expect(b.suspends, greaterThan(0));
      }, bindsAllowed: false);
    },
  );
  testWidgets('permission denied does not suppress existing Inbox discovery', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      await c.read(onlineOrderInboxControllerProvider.notifier).refresh();
      expect(r.fetches, isNotEmpty);
      expect(reg, isEmpty);
      expect(r.decisions, isEmpty);
    }, nativeEnabled: false);
  });
  testWidgets(
    'token rotation reuses real registration; push hint uses existing refresh only',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        b.tokenChanged!();
        await tester.pump();
        expect(reg, hasLength(2));
        expect(b.permissionPrompts, 0);
        final before = r.fetches.length;
        b.pendingHint!();
        await tester.pump();
        expect(r.fetches.length, before + 1);
        expect(r.decisions, isEmpty);
        expect(reg, hasLength(2));
      });
    },
  );
  testWidgets(
    'pause defers token rotation until authenticated resume without adding polling',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        final controller = c.read(backgroundOrderAlertsProvider.notifier);
        controller.onPaused();
        final fetches = r.fetches.length;
        b.pendingHint!();
        b.tokenChanged!();
        await tester.pump();
        expect(r.fetches.length, fetches);
        expect(reg, hasLength(1));
        controller.onResume();
        await tester.pump();
        expect(reg, hasLength(2));
        b.pendingHint!();
        await tester.pump();
        expect(r.fetches.length, fetches + 1);
      });
    },
  );
  testWidgets('offline clears native authority without touching orders', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      c.read(posOfflineModeProvider.notifier).recordSetupRequired();
      await tester.pump();
      expect(b.suspends, greaterThan(0));
      expect(r.decisions, isEmpty);
    });
  });
  testWidgets(
    'logout clears native authority and blocks notification tap until PIN auth',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        c.read(_identity.notifier).state = null;
        await tester.pump(Duration.zero);
        expect(b.disables, greaterThan(0));
        expect(
          await c
              .read(backgroundOrderAlertsProvider.notifier)
              .consumeInboxTap(),
          false,
        );
        expect(b.taps, 0);
        expect(r.decisions, isEmpty);
      });
    },
  );
  testWidgets('late registration after identity loss cannot bind', (
    tester,
  ) async {
    final pending = Completer<Map>();
    await _run(tester, (c, b, r, reg) async {
      c.read(_identity.notifier).state = null;
      await tester.pump(Duration.zero);
      pending.complete({
        'ok': true,
        'registration_id': '22222222-2222-4222-8222-222222222222',
        'generation': '33333333-3333-4333-8333-333333333333',
        'authority_expires_at': DateTime.now()
            .toUtc()
            .add(const Duration(minutes: 15))
            .toIso8601String(),
      });
      await tester.pump();
      expect(b.bindings, isEmpty);
      expect(b.disables, greaterThan(0));
    }, register: (_) => pending.future);
  });
  testWidgets('registration errors do not alter Inbox/pending decisions', (
    tester,
  ) async {
    await _run(tester, (c, b, r, reg) async {
      expect(c.read(backgroundOrderAlertsProvider).failed, true);
      await c.read(onlineOrderInboxControllerProvider.notifier).refresh();
      expect(r.fetches, isNotEmpty);
      expect(r.decisions, isEmpty);
    }, register: (_) async => throw StateError('synthetic_failure'));
  });
  testWidgets(
    'off cancels immediately and token hints cannot silently reenable',
    (tester) async {
      await _run(tester, (c, b, r, reg) async {
        await c.read(backgroundOrderAlertsProvider.notifier).setEnabled(false);
        b.tokenChanged!();
        await tester.pump();
        expect(reg, hasLength(1));
        expect(c.read(backgroundOrderAlertsProvider).enabled, false);
      });
    },
  );
}

Map<String, dynamic> _prepared({bool enabled = true}) => {
  'available': true,
  'enabled': enabled,
  'installation_id': '11111111-1111-4111-8111-111111111111',
  'fcm_token': 'synthetic-token',
  'status_secret': '0' * 64,
  'generation': 1,
};
