import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_admin/src/data/platform_admin_repository.dart';
import 'package:restoflow_admin/src/data/platform_admin_source.dart';
import 'package:restoflow_admin/src/data/support_access.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'console_test_harness.dart';

const _louza = DemoPlatformAdminRepository(
  dataset: PlatformDataset(
    serverDateLabel: '2026-12-16',
    auditEvents: [],
    organizations: [
      PlatformOrganization(
        id: 'org1',
        name: 'Louza',
        status: 'active',
        defaultCurrency: 'ILS',
        createdAtLabel: '2026-12-13',
        activeMembershipCount: 2,
        restaurants: [
          PlatformRestaurant(
            id: 'r1',
            name: 'لوزة',
            status: 'active',
            branchCount: 1,
            createdAtLabel: '2026-12-13',
          ),
        ],
      ),
    ],
  ),
);

class _SupportRpc implements SyncRpcTransport {
  _SupportRpc({this.owner = false});

  final bool owner;
  Object? capability;
  final ownerOpen = <String, dynamic>{};
  final checks = <Map<String, dynamic>>[];
  bool denyCapability = false;
  bool failCheck = false;
  final calls = <String>[];
  final ended = <Object?>[];
  final starts = <Map<String, dynamic>>[];
  final exchange = <String, dynamic>{};
  final current = <String, dynamic>{};
  DateTime expires = DateTime.now().toUtc().add(const Duration(minutes: 15));
  Completer<void>? waitStart;
  Completer<void>? waitExchange;
  Completer<void>? waitCurrent;

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add(function);
    final session = {
      'ok': true,
      'support_session_id': 'visit-1',
      'organization': {'id': 'org1', 'name': 'Louza'},
      'restaurant': {'id': 'r1', 'name': 'لوزة'},
      'reason': 'Support smoke test',
      'expires_at': expires.toIso8601String(),
      'read_only': true,
    };
    final ownerSession = {
      ...session,
      'active': true,
      'platform_owner': true,
      'editing': false,
      'reason': 'Automatic owner review',
      'server_ts': DateTime.now().toUtc().toIso8601String(),
    };
    switch (function) {
      case 'platform_owner_capability':
        if (denyCapability) throw StateError('Unavailable');
        return capability ?? {'ok': true, 'platform_owner': owner};
      case 'platform_owner_open':
        starts.add(params);
        if (waitStart != null) await waitStart!.future;
        return {...ownerSession, ...ownerOpen};
      case 'platform_owner_check':
        checks.add(params);
        if (failCheck) throw StateError('Connection lost');
        final response = {...ownerSession, ...current};
        if (waitCurrent != null) await waitCurrent!.future;
        return response;
      case 'platform_admin_start_support_session':
        starts.add(params);
        if (waitStart != null) await waitStart!.future;
        return {...session, 'handoff_token': 'single-use-test'};
      case 'platform_support_exchange':
        if (waitExchange != null) await waitExchange!.future;
        if (params['p_token'] != 'single-use-test') return null;
        return {...session, ...exchange};
      case 'platform_support_current':
        if (waitCurrent != null) await waitCurrent!.future;
        return {...session, 'active': true, ...current};
      case 'platform_support_end':
        ended.add(params['p_support_session_id']);
        return {'ok': true, 'ended': true};
      default:
        // No matching read data in this lifecycle test.
        return {'ok': false, 'error': 'permission_denied'};
    }
  }
}

Future<void> _visit(
  WidgetTester tester,
  _SupportRpc rpc, {
  String locale = 'en',
  bool subscriber = false,
  bool wait = true,
}) async {
  useSize(tester, kDesktop);
  final lang = Locale(locale);
  final copy = await AppLocalizations.delegate.load(lang);
  await tester.pumpWidget(
    consoleApp(
      repo: _louza,
      locale: lang,
      transport: rpc,
      supportLauncher: RealPlatformSupportLauncher(rpc),
    ),
  );
  if (rpc.owner) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }
  await tester.pumpAndSettle();
  if (subscriber) {
    await goToSection(tester, copy.adminNavSubscribers);
    await tester.tap(find.text('Louza').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-dashboard-org1')));
  } else {
    await goToSection(tester, copy.adminNavRestaurants);
    await tester.tap(find.byKey(const Key('open-dashboard-r1')));
  }
  if (!rpc.owner) {
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('support-reason-field')),
      'Support smoke test',
    );
    await tester.tap(find.byKey(const Key('support-reason-confirm')));
  }
  if (wait) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  for (final locale in ['ar', 'he', 'en']) {
    testWidgets(
      'Louza opens in-place and goes back to the previous page in $locale',
      (tester) async {
        final rpc = _SupportRpc();
        final subscriber = locale == 'ar';
        await _visit(tester, rpc, locale: locale, subscriber: subscriber);
        expect(rpc.starts.single['p_restaurant_id'], 'r1');
        expect(rpc.starts.single['p_organization_id'], 'org1');
        expect(rpc.calls.take(4), [
          'platform_owner_capability',
          'platform_admin_start_support_session',
          'platform_support_exchange',
          'platform_support_current',
        ]);
        expect(find.byType(PlatformSupportDashboard), findsOneWidget);
        expect(find.byKey(const Key('support-mode-banner')), findsOneWidget);
        expect(find.textContaining('single-use-test'), findsNothing);
        expect(find.textContaining('لوزة'), findsWidgets);
        if (locale == 'ar') expect(find.text('رجوع للأدمن'), findsOneWidget);
        if (locale == 'he') {
          await tester.binding.handlePopRoute();
        } else {
          await tester.tap(find.byKey(const Key('support-mode-end')));
        }
        await tester.pumpAndSettle();
        expect(rpc.ended, ['visit-1']);
        expect(find.byType(PlatformSupportDashboard), findsNothing);
        expect(
          find.byKey(
            Key(subscriber ? 'open-dashboard-org1' : 'open-dashboard-r1'),
          ),
          findsOneWidget,
        );
      },
    );
  }
  for (final (name, patch) in <(String, Map<String, dynamic>)>[
    ('other session', {'support_session_id': 'visit-2'}),
    (
      'other restaurant',
      {
        'restaurant': {'id': 'r2'},
      },
    ),
    (
      'other organization',
      {
        'organization': {'id': 'org2'},
      },
    ),
    ('unscoped', {'restaurant': null}),
    ('missing read-only flag', {'read_only': null}),
    ('expired', {'expires_at': '2001-01-01T12:00:00Z'}),
    ('inactive', {'active': false}),
    ('invalid', {'ok': false}),
  ]) {
    testWidgets('reject $name even if an earlier handoff succeeded', (
      tester,
    ) async {
      final rpc = _SupportRpc()..current.addAll(patch);
      await _visit(tester, rpc);
      expect(find.byType(PlatformSupportDashboard), findsNothing);
      expect(rpc.ended, ['visit-1']);
      expect(rpc.calls, isNot(contains('owner_report_range')));
      expect(find.byKey(const Key('support-failed-snack')), findsOneWidget);
    });
  }
  testWidgets('a bad exchange cannot resume a different live visit', (
    tester,
  ) async {
    final rpc = _SupportRpc()..exchange.addAll({'read_only': false});
    await _visit(tester, rpc);
    expect(rpc.calls, isNot(contains('platform_support_current')));
    expect(rpc.ended, ['visit-1']);
    expect(find.byType(PlatformSupportDashboard), findsNothing);
  });

  for (final phase in ['start', 'exchange']) {
    testWidgets('back during $phase releases only the late id', (tester) async {
      final rpc = _SupportRpc();
      final pending = Completer<void>();
      if (phase == 'start') {
        rpc.waitStart = pending;
      } else {
        rpc.waitExchange = pending;
      }
      await _visit(tester, rpc, wait: false);
      await tester.tap(find.byKey(const Key('support-cancel-opening')));
      await tester.pumpAndSettle();
      pending.complete();
      await tester.pumpAndSettle();
      expect(rpc.ended, ['visit-1']);
      expect(find.byType(PlatformSupportDashboard), findsNothing);
      expect(rpc.calls, isNot(contains('platform_support_current')));
    });
  }
  testWidgets(
    'the operator returns to admin on expiry without waiting for a refresh',
    (tester) async {
      final rpc = _SupportRpc()
        ..expires = DateTime.now().toUtc().add(const Duration(seconds: 20));
      await _visit(tester, rpc);
      expect(find.byType(PlatformSupportDashboard), findsOneWidget);
      await tester.pump(const Duration(seconds: 21));
      await tester.pumpAndSettle();
      expect(find.byType(PlatformSupportDashboard), findsNothing);
      expect(rpc.ended, ['visit-1']);
      expect(
        find.text((await englishStrings()).supportModeExpired),
        findsOneWidget,
      );
    },
  );
  testWidgets('recheck a hidden tab before displaying tenant data again', (
    tester,
  ) async {
    final rpc = _SupportRpc();
    await _visit(tester, rpc);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    // Hidden Flutter views stop pumping frames. Check the very first
    // resumed frame while the server status check is still in progress.
    rpc.waitCurrent = Completer<void>();
    rpc.current['active'] = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(PlatformSupportDashboard), findsNothing);
    expect(find.byKey(const Key('support-cancel-opening')), findsOneWidget);
    rpc.waitCurrent!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(PlatformSupportDashboard), findsNothing);
    expect(rpc.ended, ['visit-1']);
  });
  testWidgets(
    'a replaced session closes dialogs and never ends the replacement',
    (tester) async {
      final rpc = _SupportRpc();
      await _visit(tester, rpc);
      unawaited(
        showDialog<void>(
          context: tester.element(find.byType(PlatformSupportDashboard)),
          builder: (_) => const AlertDialog(content: Text('Test overlay')),
        ),
      );
      await tester.pumpAndSettle();
      rpc.current['support_session_id'] = 'visit-2';
      await tester.pump(const Duration(seconds: 61));
      await tester.pumpAndSettle();
      expect(find.text('Test overlay'), findsNothing);
      expect(find.byType(PlatformSupportDashboard), findsNothing);
      expect(rpc.ended, ['visit-1']);
    },
  );

  group('designated owner', () {
    final dashboard = find.byType(PlatformSupportDashboard);

    Future<void> leave(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('support-mode-end')));
      await tester.pumpAndSettle();
    }

    testWidgets('server owns the reason and the visit starts scoped', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true);
      await _visit(tester, rpc, locale: 'ar', subscriber: true);
      expect(find.byKey(const Key('support-reason-dialog')), findsNothing);
      expect(rpc.starts.single, {
        'p_organization_id': 'org1',
        'p_restaurant_id': 'r1',
      });
      expect(rpc.checks.single, {
        'p_support_session_id': 'visit-1',
        'p_renew': false,
      });
      expect(rpc.calls.take(3), [
        'platform_owner_capability',
        'platform_owner_open',
        'platform_owner_check',
      ]);
      final page = tester.widget<PlatformSupportDashboard>(dashboard);
      expect(page.platformOwner, isTrue);
      expect(page.session.reason, 'Automatic owner review');
      await leave(tester);
      expect(rpc.ended, ['visit-1']);
      // Back neither signs out the admin nor caches elevated access.
      rpc.capability = {'ok': true, 'platform_owner': false};
      await tester.tap(find.byKey(const Key('open-dashboard-org1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('support-reason-dialog')), findsOneWidget);
      expect(rpc.starts, hasLength(1));
    });

    for (final result in [
      {'ok': true, 'platform_owner': 'true'},
      {'ok': false, 'platform_owner': true},
      {'ok': true},
      null,
    ]) {
      testWidgets(
        'missing or invalid capability ($result) keeps typed support',
        (tester) async {
          final rpc = _SupportRpc()
            ..capability = result
            ..denyCapability = result == null;
          await _visit(tester, rpc);
          expect(rpc.starts.single['p_reason'], contains('Support smoke test'));
          expect(
            tester.widget<PlatformSupportDashboard>(dashboard).platformOwner,
            isFalse,
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
          await tester.pump(const Duration(seconds: 61));
          expect(rpc.checks, isEmpty);
          expect(rpc.calls, isNot(contains('platform_owner_open')));
          await leave(tester);
        },
      );
    }

    testWidgets('opening failure cannot revert to automatic ordinary support', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true)..ownerOpen['platform_owner'] = false;
      await _visit(tester, rpc);
      expect(dashboard, findsNothing);
      expect(rpc.checks, isEmpty);
      expect(
        rpc.calls,
        isNot(contains('platform_admin_start_support_session')),
      );
    });

    testWidgets('end an already unlocked visit before mounting settings', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true)..ownerOpen['editing'] = true;
      await _visit(tester, rpc);
      expect(dashboard, findsNothing);
      expect(rpc.ended, ['visit-1']);
    });

    for (final (name, patch) in <(String, Map<String, dynamic>)>[
      ('revoked', {'platform_owner': false}),
      ('inactive', {'active': false}),
      ('wrong mode', {'read_only': false}),
      ('unlocked check', {'editing': true}),
      ('unknown lock', {'editing': null}),
      ('missing audit reason', {'reason': ''}),
      ('wrong session', {'support_session_id': 'visit-2'}),
      (
        'wrong organization',
        {
          'organization': {'id': 'org2'},
        },
      ),
      (
        'wrong restaurant',
        {
          'restaurant': {'id': 'r2'},
        },
      ),
      ('expired on server', {'server_ts': '2101-01-01T00:00:00Z'}),
      ('invalid time', {'server_ts': 'invalid'}),
    ]) {
      testWidgets('deny $name before rendering owner dashboard', (
        tester,
      ) async {
        final rpc = _SupportRpc(owner: true)..current.addAll(patch);
        await _visit(tester, rpc);
        expect(dashboard, findsNothing);
        expect(rpc.calls, isNot(contains('owner_report_range')));
        expect(rpc.ended, ['visit-1']);
      });
    }

    testWidgets('owner visit can be cancelled before the server replies', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true)..waitStart = Completer<void>();
      await _visit(tester, rpc, wait: false);
      await tester.tap(find.byKey(const Key('support-cancel-opening')));
      await tester.pumpAndSettle();
      rpc.waitStart!.complete();
      await tester.pumpAndSettle();
      expect(rpc.ended, ['visit-1']);
      expect(rpc.checks, isEmpty);
    });

    testWidgets('active owner renews in place, idle checks never renew', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true);
      await _visit(tester, rpc);
      final initial = tester.element(dashboard);
      final innerNavigator = find
          .descendant(of: dashboard, matching: find.byType(Navigator))
          .first;
      final navigator = tester.state<NavigatorState>(innerNavigator);
      await tester.sendEventToBinding(
        const PointerHoverEvent(position: Offset(400, 400)),
      );
      await tester.pump(const Duration(seconds: 61));
      expect(rpc.checks.last['p_renew'], isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      final later = rpc.expires.add(const Duration(minutes: 2));
      rpc.expires = later;
      await tester.pump(const Duration(seconds: 60));
      await tester.pump();
      expect(rpc.checks.where((c) => c['p_renew'] == true), hasLength(1));
      expect(tester.element(dashboard), same(initial));
      expect(tester.state<NavigatorState>(innerNavigator), same(navigator));
      expect(
        tester.widget<PlatformSupportDashboard>(dashboard).session.expiresAt,
        later,
      );
      // The original idle timeout must no longer remove the renewed dashboard.
      await tester.pump(const Duration(minutes: 14));
      expect(dashboard, findsOneWidget);
      expect(rpc.checks.last['p_renew'], isFalse);
      await tester.pump(const Duration(minutes: 4));
      await tester.pumpAndSettle();
      expect(dashboard, findsNothing);
      expect(rpc.ended, ['visit-1']);
    });

    testWidgets(
      'pointer input inside root dialogs and scroll count as activity',
      (tester) async {
        final rpc = _SupportRpc(owner: true);
        await _visit(tester, rpc);
        unawaited(
          showDialog<void>(
            context: tester.element(dashboard),
            builder: (_) => const AlertDialog(content: Text('Dialog')),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dialog'));
        await tester.pump(const Duration(seconds: 61));
        expect(rpc.checks.last['p_renew'], isTrue);
        await tester.sendEventToBinding(
          const PointerScrollEvent(
            position: Offset(400, 400),
            scrollDelta: Offset(0, 50),
          ),
        );
        await tester.pump(const Duration(seconds: 60));
        expect(rpc.checks.last['p_renew'], isTrue);
        rpc.current['platform_owner'] = false;
        await tester.pump(const Duration(seconds: 60));
        await tester.pumpAndSettle();
        expect(find.text('Dialog'), findsNothing);
        expect(rpc.ended, ['visit-1']);
      },
    );

    testWidgets('renew near the idle deadline even during a pending check', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true)
        ..expires = DateTime.now().toUtc().add(const Duration(seconds: 80));
      await _visit(tester, rpc);
      rpc.waitCurrent = Completer<void>();
      await tester.pump(const Duration(seconds: 61));
      expect(rpc.checks.last['p_renew'], isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      rpc.expires = DateTime.now().toUtc().add(const Duration(minutes: 15));
      rpc.waitCurrent!.complete();
      await tester.pumpAndSettle();
      expect(rpc.checks.last['p_renew'], isTrue);
      await tester.pump(const Duration(seconds: 25));
      expect(dashboard, findsOneWidget);
      await leave(tester);
    });

    testWidgets('a late pre-hide response cannot replace the resumed session', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true);
      await _visit(tester, rpc);
      final old = Completer<void>();
      rpc.waitCurrent = old;
      await tester.pump(const Duration(seconds: 61));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      rpc.waitCurrent = null;
      rpc.expires = rpc.expires.add(const Duration(minutes: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      old.complete();
      await tester.pumpAndSettle();
      expect(
        tester.widget<PlatformSupportDashboard>(dashboard).session.expiresAt,
        rpc.expires,
      );
      await leave(tester);
    });

    testWidgets('hidden input is discarded and resume must reauthorize', (
      tester,
    ) async {
      final rpc = _SupportRpc(owner: true);
      await _visit(tester, rpc);
      final focus = Focus.of(
        tester.element(dashboard),
        createDependency: false,
      );
      expect(focus.descendantsAreFocusable, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      rpc.waitCurrent = Completer<void>();
      rpc.current['platform_owner'] = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(dashboard, findsNothing);
      expect(focus.descendantsAreFocusable, isFalse);
      expect(rpc.checks.last['p_renew'], isFalse);
      rpc.waitCurrent!.complete();
      await tester.pumpAndSettle();
      expect(dashboard, findsNothing);
      expect(rpc.ended, ['visit-1']);
    });

    for (final network in [true, false]) {
      testWidgets(
        'reject ${network ? "network failure" : "shortened expiry"} on renewal',
        (tester) async {
          final rpc = _SupportRpc(owner: true);
          await _visit(tester, rpc);
          rpc.failCheck = network;
          rpc.expires = rpc.expires.subtract(const Duration(minutes: 2));
          await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
          await tester.pump(const Duration(seconds: 61));
          await tester.pumpAndSettle();
          expect(rpc.checks.last['p_renew'], isTrue);
          expect(dashboard, findsNothing);
          expect(rpc.ended, ['visit-1']);
        },
      );
    }
  });
}
