import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_dashboard/src/admin/settings_directory.dart';
import 'package:restoflow_dashboard/src/admin/settings_topic.dart';
import 'package:restoflow_dashboard/src/dashboard_shell.dart';
import 'package:restoflow_dashboard/src/support/owner_settings_transport.dart';
import 'package:restoflow_dashboard/src/support/restaurant_support_transport.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tenant = {'p_organization_id': 'org', 'p_restaurant_id': 'restaurant'};
const _branches = {'branch-a': 'Main', 'branch-b': 'East'};

PlatformSupportSession _visit({String id = 'visit', DateTime? expiry}) =>
    PlatformSupportSession(
      id: id,
      organizationId: 'org',
      organizationName: 'Fixture',
      restaurantId: 'restaurant',
      restaurantName: 'Sample',
      reason: 'Audit',
      expiresAt: expiry ?? DateTime.now().add(const Duration(minutes: 15)),
    );

class _Api implements SyncRpcTransport {
  final calls = <(String, Map<String, dynamic>)>[];
  Object? response;
  @override
  Future<Object?> invoke(String name, Map<String, dynamic> args) async {
    calls.add((name, args));
    if (response != null) return response;
    if (name == 'platform_owner_set_edit') {
      return {
        'ok': true,
        'support_session_id': args['p_support_session_id'],
        'editing': args['p_enabled'],
      };
    }
    if (name == 'owner_report_range') {
      return {
        'ok': true,
        'entity': 'owner_report_range',
        'currency_code': 'ILS',
        'range': 'today',
        'current': {'order_count': 1, 'net_minor': 1000},
        'comparison': {'order_count': 1, 'net_minor': 900},
        'hourly': [],
      };
    }
    if (name == 'platform_owner_settings' &&
        args['p_operation'] == 'list_org_structure') {
      return {
        'ok': true,
        'organization': {
          'id': 'org',
          'name': 'Fixture',
          'default_currency': 'ILS',
        },
        'restaurants': [
          {
            'id': 'restaurant',
            'name': 'Sample',
            'status': 'active',
            'branches': [
              for (final e in _branches.entries)
                {
                  'id': e.key,
                  'name': e.value,
                  'status': 'active',
                  'timezone': 'Asia/Jerusalem',
                },
            ],
          },
        ],
      };
    }
    return {'ok': true, 'zones': [], 'items': [], 'buckets': []};
  }
}

OwnerSettingsTransport _owner(
  _Api api, {
  String branch = 'branch-a',
  DateTime Function()? now,
  DateTime Function()? expiry,
}) => OwnerSettingsTransport(
  scope: RestaurantSupportTransport(
    session: _visit(),
    branches: _branches,
    currency: 'ILS',
    transport: api,
    clock: now ?? DateTime.now,
    currentExpiry: expiry,
  ),
  transport: api,
  branchId: branch,
);

Future<void> _tap(WidgetTester tester, String name) async {
  final button = find.byKey(Key(name));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _show(
  WidgetTester tester,
  _Api api, {
  bool owner = true,
  String id = 'visit',
  DateTime? expiry,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: PlatformSupportDashboard(
          platformOwner: owner,
          session: _visit(id: id, expiry: expiry),
          branches: _branches,
          currency: 'ILS',
          transport: api,
          endLabel: 'رجوع للأدمن',
          onEnd: () async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _layout(WidgetTester tester) {
  tester.view.physicalSize = const Size(1440, 1050);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({});
}

void main() {
  final denied = throwsA(isA<SyncTransportException>());
  test('settings never delegate raw writes, even after unlocking', () async {
    final api = _Api();
    final access = _owner(api);
    const name = 'update_restaurant_settings';
    const patch = {..._tenant, 'p_name': 'Example'};
    expect(access.editing, isFalse);
    await expectLater(access.invoke(name, patch), denied);
    await expectLater(
      access.invoke('set_pos_branch_ring', {'p_branch_id': 'branch-a'}),
      denied,
    );
    expect(api.calls, isEmpty);
    await access.invoke('get_pos_branch_ring', {'p_branch_id': 'branch-a'});
    expect(await access.setEditing(true), isTrue);
    await access.invoke(name, patch);
    expect(api.calls.last.$1, 'platform_owner_settings');
    expect(api.calls.last.$2, {
      'p_support_session_id': 'visit',
      'p_branch_id': 'branch-a',
      'p_operation': name,
      'p_arguments': patch,
    });
    for (final (op, params) in [
      ('set_pos_branch_ring', {'p_branch_id': 'branch-b'}),
      ('update_branch_settings', _tenant),
      (
        'set_branch_order_edit_settings',
        {..._tenant, 'p_branch_id': 'branch-b'},
      ),
      ('set_online_order_settings_v2', _tenant),
      (
        'set_web_delivery_settings',
        {'p_org': 'org', 'p_restaurant': 'restaurant', 'p_branch': 'other'},
      ),
      (
        'get_pos_contact_settings',
        {
          'p_org': 'other',
          'p_restaurant': 'restaurant',
          'p_branch': 'branch-a',
        },
      ),
      ('set_online_order_settings_v2', {..._tenant, 'p_branch_id': 'branch-b'}),
      ('update_restaurant_settings', {..._tenant, 'p_restaurant_id': 'other'}),
      (
        'set_restaurant_receipt_logo',
        {..._tenant, 'p_organization_id': 'other'},
      ),
      ('list_org_structure', {'p_organization_id': 'other'}),
      ('list_timezones', {'p_organization_id': 'org'}),
      ('menu_upsert_item', _tenant),
      ('owner_order_history', _tenant),
      ('record_payment', _tenant),
      ('platform_support_end', _tenant),
    ]) {
      await expectLater(access.invoke(op, params), denied);
    }
    expect(api.calls, hasLength(3));
    await expectLater(access.scope.invoke(name, patch), denied);
    expect(await access.lockBeforeLeaving(), isTrue);
    await expectLater(access.invoke(name, patch), denied);
    access.dispose();
    await expectLater(access.invoke('list_timezones', {}), denied);
  });

  test('bad unlock and late reply cannot enable editing', () async {
    final api = _Api()
      ..response = {'ok': true, 'support_session_id': 'other', 'editing': true};
    final access = _owner(api);
    expect(await access.setEditing(true), isFalse);
    expect(access.editing, isFalse);
    expect(access.uncertain, isTrue);
    final pending = Completer<Object?>();
    api.response = pending.future;
    final attempt = access.setEditing(true);
    expect(await access.setEditing(true), isFalse);
    access.dispose();
    pending.complete({
      'ok': true,
      'support_session_id': 'visit',
      'editing': true,
    });
    expect(await attempt, isFalse);
  });

  test(
    'renewed server deadline applies to both transports, then closes',
    () async {
      var now = DateTime.utc(2050);
      var expiry = now.add(const Duration(minutes: 2));
      final api = _Api();
      final access = _owner(api, now: () => now, expiry: () => expiry);
      expect(await access.setEditing(true), isTrue);
      expiry = now.add(const Duration(minutes: 8));
      now = now.add(const Duration(minutes: 4));
      await access.invoke('list_timezones', {});
      await access.scope.invoke('list_menu', _tenant);
      final pending = Completer<Object?>();
      api.response = pending.future;
      final inflight = access.invoke('get_restaurant_receipt_logo', _tenant);
      now = expiry;
      pending.complete({'ok': true});
      await expectLater(inflight, denied);
      expect(access.editing, isFalse);
      await expectLater(access.scope.invoke('list_menu', _tenant), denied);
      await expectLater(
        access.invoke('update_restaurant_settings', _tenant),
        denied,
      );
      access.dispose();
    },
  );

  testWidgets(
    'all owner settings, explicit unlock, draft survives renewal, audited save and re-lock',
    (tester) async {
      _layout(tester);
      final api = _Api();
      await _show(tester, api);
      expect(find.text('مالك المنصة'), findsWidgets);
      await _tap(tester, 'dashboard-nav-9');
      final directory = tester.widget<SettingsDirectory>(
        find.byType(SettingsDirectory),
      );
      expect(directory.pages.keys, unorderedEquals(SettingsTopic.values));
      expect(directory.lockEditors, isTrue);
      expect(find.text('عرض الإعدادات فقط'), findsOneWidget);
      expect(find.byKey(const Key('dashboard-nav-6')), findsNothing);
      expect(find.byKey(const Key('dashboard-nav-7')), findsNothing);
      await _tap(tester, 'settings-group-business');
      await _tap(tester, 'settings-topic-restaurant');
      const lock = Key('settings-editor-lock');
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isTrue);
      await _tap(tester, 'owner-settings-toggle');
      expect(find.text('تعديل الإعدادات مفعّل'), findsOneWidget);
      expect(find.text('عرض الإعدادات فقط'), findsNothing);
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isFalse);
      final name = find.byKey(const Key('settings-restaurant-name'));
      await tester.enterText(name, 'New name');
      await tester.pumpAndSettle();
      await _show(
        tester,
        api,
        expiry: DateTime.now().add(const Duration(minutes: 26)),
      );
      expect(find.text('New name'), findsOneWidget);
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isFalse);
      await _tap(tester, 'settings-save-restaurant');
      final saved = api.calls.singleWhere(
        (c) => c.$2['p_operation'] == 'update_restaurant_settings',
      );
      expect(saved.$1, 'platform_owner_settings');
      expect(saved.$2['p_branch_id'], 'branch-a');
      expect(saved.$2['p_arguments']['p_name'], 'New name');
      await _tap(tester, 'dashboard-nav-0');
      expect(
        api.calls
            .where((c) => c.$1 == 'platform_owner_set_edit')
            .map((c) => c.$2['p_enabled']),
        [true, false],
      );
      await _tap(tester, 'dashboard-nav-9');
      expect(
        tester
            .widget<SettingsDirectory>(find.byType(SettingsDirectory))
            .lockEditors,
        isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'branch switch locks previous grant, ordinary support stays restricted',
    (tester) async {
      _layout(tester);
      final api = _Api();
      await _show(tester, api);
      await _tap(tester, 'dashboard-nav-9');
      await _tap(tester, 'owner-settings-toggle');
      final old = tester
          .widget<DashboardShell>(find.byType(DashboardShell))
          .ownerSettings!;
      expect(old.editing, isTrue);
      await _tap(tester, 'owner-settings-branch');
      await tester.tap(find.text('East').last);
      await tester.pumpAndSettle();
      expect(old.active, isFalse);
      final updated = tester.widget<DashboardShell>(
        find.byType(DashboardShell),
      );
      expect(updated.membership?.branchId, 'branch-b');
      expect(updated.ownerSettings!.editing, isFalse);
      expect(
        api.calls
            .where((c) => c.$2['p_operation'] == 'list_org_structure')
            .last
            .$2['p_branch_id'],
        'branch-b',
      );
      expect(find.byKey(const Key('settings-search')), findsOneWidget);
      await _show(tester, api, owner: false, id: 'support');
      expect(updated.ownerSettings!.active, isFalse);
      await _tap(tester, 'dashboard-nav-9');
      final support = tester.widget<SettingsDirectory>(
        find.byType(SettingsDirectory),
      );
      expect(support.pages.keys, isNot(contains(SettingsTopic.whatsapp)));
      expect(support.pages.keys, isNot(contains(SettingsTopic.delivery)));
      expect(find.byKey(const Key('owner-settings-toggle')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
