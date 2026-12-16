import 'dart:async';

import 'package:flutter/material.dart';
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
    switch (function) {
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
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('support-reason-field')),
    'Support smoke test',
  );
  await tester.tap(find.byKey(const Key('support-reason-confirm')));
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
        expect(rpc.calls.take(3), [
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
}
