import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_dashboard/src/dashboard_shell.dart';
import 'package:restoflow_dashboard/src/support/restaurant_support_transport.dart';
import 'package:restoflow_dashboard/src/support/support_mode_scope.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

const _branches = {'branch-a': 'Main', 'branch-b': 'Second'};
const _scope = {'p_organization_id': 'org', 'p_restaurant_id': 'louza'};

PlatformSupportSession _session({
  String? restaurant = 'louza',
  DateTime? expiry,
}) => PlatformSupportSession(
  id: 'session-$restaurant',
  organizationId: 'org',
  organizationName: 'Test group',
  restaurantId: restaurant,
  restaurantName: restaurant,
  reason: 'Verify the menu',
  expiresAt: expiry ?? DateTime.now().add(const Duration(minutes: 5)),
);

class _Fake implements SyncRpcTransport {
  final calls = <(String, Map<String, dynamic>)>[];
  Object? response;

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add((function, params));
    return response ??
        switch (function) {
          'owner_report_range' => {
            'ok': true,
            'entity': 'owner_report_range',
            'currency_code': 'ILS',
            'range': 'today',
            'current': {'order_count': 1, 'net_minor': 1000},
            'comparison': {'order_count': 1, 'net_minor': 900},
            'hourly': [],
          },
          'owner_sales_series' => {
            'ok': true,
            'currency_code': 'ILS',
            'range': 'last7',
            'buckets': [],
          },
          _ => {'ok': true, 'devices': [], 'tables': [], 'items': []},
        };
  }
}

void main() {
  test('both live checks require explicit read-only confirmation', () async {
    final fake = _Fake();
    final repo = PlatformSupportRepository(fake);
    for (final flag in [null, false, 'true', true]) {
      fake.response = {
        'ok': true,
        'active': true,
        if (flag != null) 'read_only': flag,
        'organization': {'id': 'org', 'name': 'Test group'},
        'restaurant': {'id': 'louza', 'name': 'Louza'},
        'support_session_id': 's',
        'expires_at': '2030-01-01T00:00:00Z',
      };
      final exchanged = await repo.exchange('test', requireReadOnly: true);
      final current = await repo.current(requireReadOnly: true);
      expect(exchanged?.id, flag == true ? 's' : null);
      expect(current?.id, flag == true ? 's' : null);
    }
  });

  test(
    'reads are restricted to the restaurant and supplied branches',
    () async {
      final fake = _Fake();
      final branches = Map.of(_branches);
      final scoped = RestaurantSupportTransport(
        session: _session(),
        branches: branches,
        currency: 'ILS',
        transport: fake,
      );
      branches['foreign'] = 'Not authorized';
      final structure =
          await scoped.invoke('list_org_structure', {
                'p_organization_id': 'org',
              })
              as Map;
      final restaurant = (structure['restaurants'] as List).single as Map;
      expect(restaurant['id'], 'louza');
      expect(
        (restaurant['branches'] as List).map((b) => b['id']),
        _branches.keys,
      );
      for (final (name, params) in [
        ('owner_report_range', {..._scope, 'p_organization_id': 'other'}),
        ('list_org_structure', {'p_organization_id': 'other'}),
        ('list_menu', {..._scope, 'p_restaurant_id': 'other'}),
        ('list_devices', {..._scope, 'p_branch_id': 'foreign'}),
        ('list_devices', {..._scope, 'p_branch_ids': 'foreign'}),
        ('owner_daily_report', {'p_organization_id': 'org'}),
        ('owner_order_history', _scope),
        ('owner_overview_contributors', _scope),
        ('owner_overview_recent_orders', _scope),
        ('list_staff', _scope),
        ('menu_upsert_item', _scope),
        ('platform_support_start', _scope),
      ]) {
        await expectLater(
          scoped.invoke(name, params),
          throwsA(isA<SyncTransportException>()),
        );
      }
      expect(fake.calls, isEmpty);
      await scoped.invoke('owner_report_range', _scope);
      await scoped.invoke('owner_overview_breakdown', _scope);
      await scoped.invoke('owner_top_items_by_quantity', _scope);
      await scoped.invoke('list_menu', {..._scope, 'p_branch_id': 'branch-b'});
      expect(fake.calls.map((call) => call.$1), [
        'owner_report_range',
        'owner_overview_breakdown',
        'owner_top_items_by_quantity',
        'list_menu',
      ]);
    },
  );

  test(
    'late and subsequent reads are rejected after expiry or close',
    () async {
      for (final close in [false, true]) {
        final pending = Completer<Object?>();
        final fake = _Fake()..response = pending.future;
        final session = _session();
        var now = DateTime.now();
        final scoped = RestaurantSupportTransport(
          session: session,
          branches: _branches,
          currency: 'ILS',
          transport: fake,
          clock: () => now,
        );
        final inflight = scoped.invoke('list_devices', _scope);
        if (close) {
          scoped.close();
        } else {
          now = session.expiresAt;
        }
        pending.complete({'ok': true});
        await expectLater(inflight, throwsA(isA<SyncTransportException>()));
        await expectLater(
          scoped.invoke('list_tables', _scope),
          throwsA(isA<SyncTransportException>()),
        );
        expect(fake.calls, hasLength(1));
      }
    },
  );

  testWidgets(
    'live restaurant, nested navigation and a persistent return action',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fake = _Fake();
      var ends = 0;
      Future<void> show(PlatformSupportSession session) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('ar'),
              localizationsDelegates: restoflowLocalizationsDelegates,
              supportedLocales: kSupportedLocales,
              home: PlatformSupportDashboard(
                session: session,
                branches: _branches,
                currency: 'ILS',
                transport: fake,
                endLabel: 'العودة للإدارة',
                onEnd: () async {
                  ends++;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(_session());
      final finder = find.byType(DashboardShell);
      final shell = tester.widget<DashboardShell>(finder);
      final context = tester.element(finder);
      final providers = ProviderScope.containerOf(context, listen: false);
      expect(providers.read(runtimeConfigProvider).isDemoMode, isFalse);
      expect(SupportModeScope.of(context), isTrue);
      final strings = AppLocalizations.of(context);
      expect(find.text(strings.authRoleRestaurantOwner), findsNothing);
      expect(find.text(strings.supportModeReadOnly), findsOneWidget);
      expect(shell.membership!.role, MembershipRole.restaurantOwner);
      expect(shell.membership!.restaurantId, 'louza');
      expect(shell.membership!.branchId, 'branch-a');
      expect(shell.menuBranches, _branches);
      expect(fake.calls.map((call) => call.$1), contains('owner_report_range'));
      for (final (name, params) in fake.calls) {
        expect(name, isNot('list_org_structure'));
        expect(params['p_restaurant_id'], 'louza');
        expect(params['p_organization_id'], 'org');
      }
      unawaited(
        Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const Text('Nested page')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nested page'), findsOneWidget);
      expect(find.text('العودة للإدارة'), findsOneWidget);
      await tester.tap(find.byKey(const Key('support-mode-end')));
      expect(ends, 1);
      await show(_session(restaurant: 'next'));
      expect(find.text('Nested page'), findsNothing);
      expect(
        tester.widget<DashboardShell>(finder).membership!.restaurantId,
        'next',
      );
      await expectLater(
        shell.reportsTransport!.invoke('list_tables', _scope),
        throwsA(isA<SyncTransportException>()),
      );
      final readCount = fake.calls.length;
      for (final invalid in [
        _session(expiry: DateTime(2000)),
        _session(restaurant: null),
      ]) {
        await show(invalid);
        expect(finder, findsNothing);
        expect(find.byKey(const Key('support-session-closed')), findsOneWidget);
        expect(fake.calls, hasLength(readCount));
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
