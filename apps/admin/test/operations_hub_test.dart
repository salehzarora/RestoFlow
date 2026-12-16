import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_admin/src/console/operations_page.dart';
import 'package:restoflow_admin/src/data/operations.dart';
import 'package:restoflow_admin/src/data/demo_operations.dart';
import 'package:restoflow_admin/src/data/platform_admin_source.dart';
import 'package:restoflow_admin/src/data/real_platform_admin_repository.dart';
import 'package:restoflow_admin/src/data/platform_admin_repository.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import 'console_test_harness.dart';

Map<String, dynamic> _page(int offset, {int total = 1, String hash = 'abc'}) =>
    {
      'as_of': '2026-06-28T12:00:00Z',
      'roster_hash': hash,
      'days': 1,
      'total': total,
      'restaurants': [
        {
          'restaurant_id': 'r$offset',
          'restaurant_name': 'Cafe',
          'restaurant_status': 'active',
          'organization_id': 'o',
          'organization_name': 'Corp',
          'organization_status': 'active',
          'created_at': '2026-06-01T12:00:00Z',
          'currency_code': 'ILS',
          'orders_count': 2,
          'daily_orders': [2],
          'revenue_minor': 16000,
          'branches': [
            {
              'branch_id': 'b',
              'branch_name': 'Central',
              'branch_status': 'active',
              'slug': 'safe-slug',
              'published': true,
              'ordering_enabled': true,
              'open_now': true,
              'delivery_enabled': false,
              'alerts_enabled': true,
              'pending_count': 0,
              'stalled_count': 0,
              'devices': [
                {
                  'device_id': '1',
                  'device_type': 'pos',
                  'is_active': true,
                  'label': 'Counter',
                  'paired': true,
                  'alerts_ready': true,
                  'version': null,
                  'last_seen_at': null,
                },
              ],
            },
          ],
        },
      ],
    };

class _Transport implements SyncRpcTransport {
  final calls = <String>[];
  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add(function);
    expect(params['p_reason'], contains('read-only'));
    expect(params['p_days'], 1);
    expect(params['p_limit'], 100);
    return _page(params['p_offset'] as int, total: 2);
  }
}

void main() {
  test(
    'reads the audited public RPC, keeps currencies and unknown versions honest',
    () async {
      final transport = _Transport();
      final data = await RealPlatformAdminRepository(transport).readHub(1);
      expect(transport.calls, [
        'platform_admin_operations',
        'platform_admin_operations',
      ]);
      expect(data.daily, [4]);
      expect(data.restaurants.first.newThisMonth(data.asOf), isTrue);
      expect(
        data.devices.first.device.activity(data.asOf),
        DeviceActivity.unknown,
      );
      expect(data.devices.first.device.behind({'pos': 100}), isFalse);
      expect(
        data.devices.first.branch.menu.toString(),
        'https://menu.bizbot.systems/s/safe-slug/menu',
      );
      expect(data.alerts, isEmpty);
      await expectLater(
        const RealPlatformAdminRepository(null).readHub(1),
        throwsA(isA<PlatformAdminException>()),
      );
    },
  );
  test(
    'refuses partial, duplicate, inconsistent or moved restaurant pages',
    () async {
      for (final response in [
        _page(1, total: 2, hash: 'def'),
        _page(0, total: 2),
        _page(1, total: 3),
        _page(1, total: 2)..['restaurants'] = [],
        _page(1, total: 2)..['restaurants'][0]['daily_orders'] = [3],
      ]) {
        await expectLater(
          loadOperations(
            1,
            (d, offset, n) async => offset == 0 ? _page(0, total: 2) : response,
          ),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'strictly validates menu links and scopes ring to the accepting branch',
    () async {
      final page = _page(0);
      final branch = page['restaurants'][0]['branches'][0];
      branch['slug'] = '../other';
      branch['devices'][0]['paired'] = false;
      final data = await loadOperations(1, (a, b, c) async => page);
      expect(data.devices.single.branch.menu, isNull);
      expect(data.alerts.single.issue, Issue.ring);
      branch['open_now'] = false;
      expect(
        (await loadOperations(1, (a, b, c) async => page)).alerts,
        isEmpty,
      );
    },
  );
  test('recent, silent and unknown are distinct from an unpaired device', () {
    final t = DateTime.utc(2026, 12, 10);
    DeviceActivity classify(int minutes, {bool paired = true}) => HubDevice(
      'pos',
      'pos',
      't',
      true,
      paired,
      t.subtract(Duration(minutes: minutes)),
      null,
      false,
    ).activity(t);
    expect(classify(120), DeviceActivity.recent);
    expect(classify(121), DeviceActivity.quiet);
    expect(classify(1440), DeviceActivity.stale);
    expect(classify(-1), DeviceActivity.unknown);
    expect(classify(1500, paired: false), DeviceActivity.unpaired);
  });
  test(
    'demo alerts are derived from the paired devices and renewals count once per organization',
    () {
      final data = demoOperations(demoPlatformDataset(), 7);
      expect(data.alerts.where((a) => a.issue == Issue.renewal), hasLength(1));
      expect(data.alerts.map((a) => a.issue), containsAll(Issue.values));
      expect(data.daily.last, 98);
      expect(data.devices, hasLength(15));
    },
  );
  testWidgets('device filters and deep link to the right branch', (
    tester,
  ) async {
    useSize(tester, kDesktop);
    await tester.pumpWidget(consoleApp());
    await tester.pumpAndSettle();
    await goToSection(tester, 'Devices');
    await tester.tap(find.byKey(const Key('hub-filter-version')));
    await tester.pumpAndSettle();
    expect(find.byType(DeviceTile), findsOneWidget);
    await tester.tap(find.byType(DeviceTile));
    await tester.pumpAndSettle();
    expect(find.text('Bistro Seaside'), findsOneWidget);
    expect(find.byKey(const Key('restaurant-profile')), findsOneWidget);
  });
  testWidgets(
    'search and branch selection survive a period change and refresh',
    (tester) async {
      useSize(tester, kDesktop);
      await tester.pumpWidget(consoleApp());
      await tester.pumpAndSettle();
      await goToSection(tester, 'Restaurants');
      await tester.tap(find.byKey(const Key('show-directory')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hub-filter-branches')));
      await tester.enterText(find.byKey(const Key('hub-search')), 'noor');
      await tester.pumpAndSettle();
      for (final key in ['period-30', 'platform-refresh-button']) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        expect(find.text('noor'), findsOneWidget);
        expect(find.text('North'), findsOneWidget);
        expect(find.text('Bistro Downtown'), findsNothing);
      }
      await tester.tap(find.text('North'));
      await tester.pumpAndSettle();
      expect(find.text('All branches · Last 30 days'), findsOneWidget);
      expect(find.byKey(const Key('hub-device-demo-3-1-pos')), findsOneWidget);
      expect(find.byKey(const Key('hub-device-demo-3-0-pos')), findsNothing);
    },
  );
  for (final lang in ['ar', 'he', 'en']) {
    testWidgets('phone alerts and profile are readable in $lang', (
      tester,
    ) async {
      useSize(tester, const Size(360, 820));
      await tester.pumpWidget(consoleApp(locale: Locale(lang)));
      await tester.pumpAndSettle();
      await goToSection(
        tester,
        {
          'ar': 'مركز التنبيهات',
          'he': 'מרכז התראות',
          'en': 'Alert center',
        }[lang]!,
      );
      await tester.tap(find.byKey(const Key('hub-filter-pending')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertTile), findsOneWidget);
      await tester.ensureVisible(find.byType(AlertTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(AlertTile));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('restaurant-profile')), findsOneWidget);
      expect(find.byKey(const Key('hub-device-demo-3-1-pos')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
