import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_dashboard/src/admin/settings_directory.dart';
import 'package:restoflow_dashboard/src/admin/settings_topic.dart';
import 'package:restoflow_dashboard/src/dashboard_shell.dart';
import 'package:restoflow_dashboard/src/support/owner_settings_transport.dart';
import 'package:restoflow_dashboard/src/support/restaurant_support_transport.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show adminRoleLabel;
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase/supabase.dart';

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

// Exercise the owner-only media provider lifecycle without any network calls.
class _NoNetworkClient extends Fake implements SupabaseClient {}

class _Api implements SyncRpcTransport {
  final calls = <(String, Map<String, dynamic>)>[];
  Object? response;
  int price = 2250;
  bool removedDevice = false;
  String staffRole = 'cashier';
  bool removedEmployee = false;
  bool suspended = false;
  bool showRevoked = false;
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
    if (name == 'platform_owner_manage') {
      final scope = {
        'organization_id': 'org',
        'restaurant_id': 'restaurant',
        'branch_id': args['p_branch_id'],
      };
      switch (args['p_operation']) {
        case 'list_menu':
          return {
            'ok': true,
            'categories': [
              {...scope, 'id': 'category', 'name': 'Sweets'},
            ],
            'items': [
              {
                ...scope,
                'id': 'dessert',
                'menu_category_id': 'category',
                'name': 'Chocolate Tart',
                'base_price_minor': price,
                'currency_code': 'ILS',
              },
            ],
          };
        case 'menu_upsert_item':
          price = args['p_arguments']['p_base_price_minor'] as int;
          return {
            'ok': true,
            'id': 'dessert',
            'entity': 'menu_item',
            'action': 'updated',
          };
        case 'list_devices':
          return {
            'ok': true,
            'devices': [
              if (showRevoked && !removedDevice)
                {
                  'device_id': 'pos-old',
                  'label': 'Old POS',
                  'status': 'revoked',
                  'device_type': 'pos',
                },
            ],
          };
        case 'remove_revoked_device':
          removedDevice = true;
          return {'ok': true, 'device_id': 'pos-old'};
        case 'remove_staff_member':
          removedEmployee = true;
          return {'ok': true, 'employee_profile_id': 'employee'};
        case 'set_staff_suspended':
          suspended = args['p_arguments']['p_suspended'] as bool;
          return {
            'ok': true,
            'employee_profile_id': 'employee',
            'employment_status': suspended ? 'suspended' : 'active',
          };
        case 'list_staff':
          if (removedEmployee) return {'ok': true, 'staff': []};
          return {
            'ok': true,
            'staff': [
              {
                'employee_profile_id': 'employee',
                'display_name': 'Fixture employee',
                'role': staffRole,
                'employment_status': suspended ? 'suspended' : 'active',
                'has_pin': true,
                if (staffRole == 'cashier')
                  'capabilities': {
                    'apply_discount': false,
                    'apply_full_comp': false,
                    'void_order': true,
                    'close_shift': true,
                    'open_cash_drawer': true,
                  },
              },
            ],
          };
        default:
          return {'ok': true, 'devices': [], 'tables': [], 'printers': []};
      }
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
  SupabaseClient? client,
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
          ownerClient: client,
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

  test(
    'management wraps native arguments, with separate read and edit checks',
    () async {
      final api = _Api();
      final access = _owner(api);
      const branch = {..._tenant, 'p_branch_id': 'branch-a'};
      const foreign = {..._tenant, 'p_branch_id': 'branch-b'};
      const writes = {
        'menu_upsert_item': {...branch, 'p_base_price_minor': 3200},
        'menu_upsert_category': branch,
        'menu_upsert_size': branch,
        'menu_upsert_variant': branch,
        'menu_upsert_modifier': branch,
        'menu_upsert_modifier_option': branch,
        'menu_set_item_availability': branch,
        'menu_reorder': branch,
        'menu_soft_delete': {
          'p_organization_id': 'org',
          'p_entity': 'menu_item',
          'p_id': 'id',
        },
        'set_table_layout_position': {
          'p_organization_id': 'org',
          'p_table_id': 'table',
        },
        'set_table_section_plan': {
          'p_organization_id': 'org',
          'p_section_id': 'section',
        },
        'set_floor_element_style': {
          'p_organization_id': 'org',
          'p_element_id': 'fixture',
        },
        'set_printer_route': branch,
        'create_device': {...branch, 'p_device_type': 'kds'},
        'issue_device_enrollment_code': {'p_device_id': 'device'},
        'create_staff_member': {...branch, 'p_role': 'kitchen_staff'},
        'set_employee_pin': {'p_employee_profile_id': 'staff'},
      };
      for (final e in writes.entries) {
        await expectLater(access.invoke(e.key, e.value), denied);
      }
      expect(api.calls, isEmpty);
      expect(await access.setEditing(true), isTrue);
      for (final e in writes.entries) {
        await access.invoke(e.key, e.value);
        expect(api.calls.last.$1, 'platform_owner_manage');
        expect(api.calls.last.$2, {
          'p_operation': e.key,
          'p_arguments': e.value,
          'p_branch_id': 'branch-a',
          'p_support_session_id': 'visit',
        });
      }
      for (final (name, patch) in [
        ('create_staff_member', {...branch, 'p_role': 'org_owner'}),
        ('create_staff_member', {...branch, 'p_role': 'restaurant_owner'}),
        ('create_staff_member', {...branch, 'p_role': 'platform_admin'}),
        ('create_staff_member', {...foreign, 'p_role': 'manager'}),
        (
          'set_staff_capabilities',
          {'p_employee_profile_id': 'employee', 'p_apply_discount': true},
        ),
        (
          'create_staff_member',
          {
            ...branch,
            'p_role': 'cashier',
            'p_capabilities': {'open_cash_drawer': 'false'},
          },
        ),
        ('menu_upsert_item', foreign),
        ('menu_upsert_item', {...branch, 'p_restaurant_id': 'other'}),
        ('list_menu', {...branch, 'p_branch_id': 'unknown'}),
        ('list_staff', foreign),
        (
          'remove_staff_member',
          {...foreign, 'p_employee_profile_id': 'employee'},
        ),
        ('remove_revoked_device', {'p_device_id': 'old', 'p_force': true}),
        ('issue_device_enrollment_code', foreign),
        (
          'set_employee_pin',
          {'p_employee_profile_id': '', 'p_branch_id': 'branch-a'},
        ),
        ('upsert_table', foreign),
        ('list_members', branch),
        ('set_member_role', branch),
        ('record_payment', branch),
        ('platform_owner_manage', branch),
      ]) {
        await expectLater(access.invoke(name, patch), denied);
      }
      expect(api.calls, hasLength(writes.length + 1));
      access.dispose();
    },
  );

  testWidgets(
    'price change from the real menu keeps a draft on renewal and relocks on branch change',
    (tester) async {
      _layout(tester);
      final api = _Api();
      final client = _NoNetworkClient();
      await _show(tester, api, client: client);
      for (final index in [1, 2, 3, 4, 5, 9]) {
        expect(find.byKey(Key('dashboard-nav-$index')), findsOneWidget);
      }
      for (final index in [6, 7, 8]) {
        expect(find.byKey(Key('dashboard-nav-$index')), findsNothing);
      }
      await _tap(tester, 'dashboard-nav-1');
      const lock = Key('owner-management-lock');
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isTrue);
      await _tap(tester, 'owner-settings-toggle');
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isFalse);
      await tester.tap(find.text('Chocolate Tart').first);
      await tester.pumpAndSettle();
      final price = find.byKey(const Key('menu-item-price'));
      await tester.ensureVisible(price);
      await tester.enterText(price, '32.75');
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(price).controller?.text, '32.75');
      await _show(
        tester,
        api,
        client: client,
        expiry: DateTime.now().add(const Duration(minutes: 28)),
      );
      expect(tester.widget<TextField>(price).controller?.text, '32.75');
      await _tap(tester, 'dashboard-nav-2');
      await _tap(tester, 'menu-item-stay');
      expect(api.price, 2250);
      await _tap(tester, 'menu-item-save');
      expect(api.price, 3275);
      final saved = api.calls.singleWhere(
        (c) => c.$2['p_operation'] == 'menu_upsert_item',
      );
      expect(saved.$1, 'platform_owner_manage');
      expect(saved.$2['p_support_session_id'], 'visit');
      expect(saved.$2['p_branch_id'], 'branch-a');
      expect(saved.$2['p_arguments'], containsPair('p_id', 'dessert'));
      expect(saved.$2['p_arguments'], containsPair('p_branch_id', 'branch-a'));
      expect(saved.$2['p_arguments'], containsPair('p_base_price_minor', 3275));
      expect(saved.$2['p_arguments'], containsPair('p_currency_code', 'ILS'));
      await _tap(tester, 'owner-settings-branch');
      await tester.tap(find.text('East').last);
      await tester.pumpAndSettle();
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isTrue);
      expect(find.text('Chocolate Tart'), findsWidgets);
      expect(
        api.calls
            .lastWhere((c) => c.$2['p_operation'] == 'list_menu')
            .$2['p_branch_id'],
        'branch-b',
      );
      await _tap(tester, 'dashboard-nav-0');
      expect(
        api.calls
            .lastWhere((c) => c.$1 == 'owner_report_range')
            .$2['p_branch_id'],
        'branch-b',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('all management tabs use the same branch, session and relock', (
    tester,
  ) async {
    _layout(tester);
    final api = _Api();
    await _show(tester, api);
    await _tap(tester, 'dashboard-nav-2');
    await _tap(tester, 'owner-settings-branch');
    await tester.tap(find.text('East').last);
    await tester.pumpAndSettle();
    for (final (index, operation) in [
      (2, 'list_devices'),
      (3, 'list_printers'),
      (5, 'list_tables'),
      (4, 'list_staff'),
      (1, 'list_menu'),
    ]) {
      await _tap(tester, 'dashboard-nav-$index');
      final call = api.calls.lastWhere((c) => c.$2['p_operation'] == operation);
      expect(call.$1, 'platform_owner_manage');
      expect(call.$2['p_support_session_id'], 'visit');
      expect(call.$2['p_branch_id'], 'branch-b');
      expect(call.$2['p_arguments'], {..._tenant, 'p_branch_id': 'branch-b'});
      expect(
        tester
            .widget<IgnorePointer>(
              find.byKey(const Key('owner-management-lock')),
            )
            .ignoring,
        isTrue,
      );
      await _tap(tester, 'owner-settings-toggle');
      expect(
        tester
            .widget<IgnorePointer>(
              find.byKey(const Key('owner-management-lock')),
            )
            .ignoring,
        isFalse,
      );
    }
    await _tap(tester, 'dashboard-nav-9');
    expect(
      tester
          .widget<SettingsDirectory>(find.byType(SettingsDirectory))
          .lockEditors,
      isTrue,
    );
    expect(
      api.calls
          .where((c) => c.$1 == 'platform_owner_set_edit')
          .map((c) => c.$2['p_enabled']),
      [
        for (var i = 0; i < 5; i++) ...[true, false],
      ],
    );
    await _show(tester, api, id: 'ordinary', owner: false);
    for (final index in [3, 4, 6, 7, 8]) {
      expect(find.byKey(Key('dashboard-nav-$index')), findsNothing);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'owner removes one revoked device after confirmation and list refreshes',
    (tester) async {
      _layout(tester);
      final api = _Api()..showRevoked = true;
      await _show(tester, api);
      await _tap(tester, 'dashboard-nav-2');
      await _tap(tester, 'owner-settings-toggle');
      await _tap(tester, 'revoked-devices-section');
      await _tap(tester, 'remove-device-pos-old');
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Old POS'),
        ),
        findsOneWidget,
      );
      await _tap(tester, 'roster-cancel');
      expect(api.removedDevice, isFalse);
      await _tap(tester, 'remove-device-pos-old');
      await _tap(tester, 'roster-confirm');
      final call = api.calls.singleWhere(
        (c) => c.$2['p_operation'] == 'remove_revoked_device',
      );
      expect(call.$1, 'platform_owner_manage');
      expect(call.$2['p_branch_id'], 'branch-a');
      expect(call.$2['p_arguments'], {'p_device_id': 'pos-old'});
      expect(find.byKey(const Key('revoked-devices-section')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'suspension requires edit, exact branch, employee and boolean',
    () async {
      final api = _Api();
      final access = _owner(api);
      const call = 'set_staff_suspended';
      const args = {
        ..._tenant,
        'p_branch_id': 'branch-a',
        'p_employee_profile_id': 'employee',
        'p_suspended': true,
      };
      await expectLater(access.invoke(call, args), denied);
      expect(api.calls, isEmpty);
      expect(await access.setEditing(true), isTrue);
      for (final patch in [
        {'p_branch_id': 'branch-b'},
        {'p_organization_id': 'other'},
        {'p_restaurant_id': 'other'},
        {'p_employee_profile_id': ' '},
        {'p_suspended': 'true'},
        {'p_suspended': null},
        {'p_suspended': 1},
        {'p_force': true},
      ]) {
        await expectLater(access.invoke(call, {...args, ...patch}), denied);
      }
      expect(api.calls, hasLength(1));
      access.dispose();
    },
  );

  testWidgets('owner can suspend and restore in the active visit only', (
    tester,
  ) async {
    _layout(tester);
    final api = _Api();
    await _show(tester, api);
    await _tap(tester, 'dashboard-nav-4');
    expect(find.byKey(const Key('staff-suspend-employee')), findsNothing);
    await _tap(tester, 'owner-settings-toggle');
    await _tap(tester, 'staff-suspend-employee');
    expect(find.textContaining('رنّة طلبات الموقع'), findsOneWidget);
    await _tap(tester, 'staff-access-cancel');
    expect(api.suspended, isFalse);
    await _tap(tester, 'staff-suspend-employee');
    await _tap(tester, 'staff-access-confirm');
    expect(api.suspended, isTrue);
    expect(find.text('المستبعدون مؤقتًا (1)'), findsOneWidget);
    expect(find.byKey(const Key('staff-pin-employee')), findsNothing);
    expect(find.byKey(const Key('staff-capabilities-employee')), findsNothing);
    await _tap(tester, 'owner-settings-toggle');
    expect(find.byKey(const Key('staff-reactivate-employee')), findsNothing);
    await _tap(tester, 'owner-settings-toggle');
    await _tap(tester, 'staff-reactivate-employee');
    await _tap(tester, 'staff-access-confirm');
    expect(api.suspended, isFalse);
    expect(api.removedEmployee, isFalse);
    expect(find.byKey(const Key('staff-suspended-section')), findsNothing);
    expect(
      find.byKey(const Key('staff-capabilities-employee')),
      findsOneWidget,
    );
    final writes = api.calls.where(
      (c) => c.$2['p_operation'] == 'set_staff_suspended',
    );
    expect(writes, hasLength(2));
    for (final (index, call) in writes.indexed) {
      expect(call.$1, 'platform_owner_manage');
      expect(call.$2, {
        'p_operation': 'set_staff_suspended',
        'p_support_session_id': 'visit',
        'p_branch_id': 'branch-a',
        'p_arguments': {
          'p_employee_profile_id': 'employee',
          'p_suspended': index == 0,
        },
      });
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('owner can remove a cashier without editing grants', (
    tester,
  ) async {
    _layout(tester);
    final api = _Api();
    await _show(tester, api);
    await _tap(tester, 'dashboard-nav-4');
    await _tap(tester, 'owner-settings-toggle');
    await _tap(tester, 'remove-staff-employee');
    await _tap(tester, 'roster-confirm');
    final call = api.calls.singleWhere(
      (c) => c.$2['p_operation'] == 'remove_staff_member',
    );
    expect(call.$1, 'platform_owner_manage');
    expect(call.$2['p_arguments'], {'p_employee_profile_id': 'employee'});
    expect(call.$2['p_branch_id'], 'branch-a');
    expect(find.text('Fixture employee'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('owner edits financial and operational cashier rights', (
    tester,
  ) async {
    _layout(tester);
    final api = _Api();
    await _show(tester, api);
    await _tap(tester, 'dashboard-nav-4');
    await _tap(tester, 'owner-settings-toggle');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('staff-pin-employee')))
          .onPressed,
      isNotNull,
    );
    await _tap(tester, 'staff-capabilities-employee');
    expect(
      tester
          .widget<SwitchListTile>(find.byKey(const Key('cap-apply-full-comp')))
          .onChanged,
      isNull,
    );
    await _tap(tester, 'cap-apply-discount');
    for (final field in [
      'apply-discount',
      'void-order',
      'close-shift',
      'apply-full-comp',
      'open-cash-drawer',
    ]) {
      final tile = tester.widget<SwitchListTile>(find.byKey(Key('cap-$field')));
      expect(tile.onChanged, isNotNull);
    }
    await _tap(tester, 'cap-apply-full-comp');
    await _tap(tester, 'cap-open-cash-drawer');
    await _tap(tester, 'cap-manage-table-operations');
    await _tap(tester, 'capabilities-save-button');
    final args = api.calls
        .singleWhere((c) => c.$2['p_operation'] == 'set_staff_capabilities')
        .$2['p_arguments'];
    expect(args['p_manage_table_operations'], false);
    expect(args['p_open_cash_drawer'], false);
    expect(args['p_apply_discount'], true);
    expect(args['p_apply_full_comp'], true);
    expect(args['p_void_order'], true);
    expect(args['p_close_shift'], true);
    await _tap(tester, 'staff-add');
    await tester.enterText(
      find.byType(TextFormField).first,
      'Fixture operator',
    );
    await tester.pumpAndSettle();
    await _tap(tester, 'cap-open-cash-drawer');
    await _tap(tester, 'cap-void-order');
    await _tap(tester, 'staff-add-submit');
    final create = api.calls
        .singleWhere((c) => c.$2['p_operation'] == 'create_staff_member')
        .$2['p_arguments'];
    expect(create['p_role'], 'cashier');
    expect(create['p_capabilities'], {
      'open_cash_drawer': 'true',
      'void_order': 'false',
    });
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'owner creates a manager and resets a manager PIN through the unlocked visit',
    (tester) async {
      _layout(tester);
      final api = _Api()..staffRole = 'manager';
      await _show(tester, api);
      await _tap(tester, 'dashboard-nav-4');
      await _tap(tester, 'owner-settings-toggle');
      expect(
        find.byKey(const Key('staff-capabilities-employee')),
        findsNothing,
      );
      await _tap(tester, 'staff-pin-employee');
      final inputs = find.byType(TextFormField);
      await tester.enterText(inputs.first, '3821');
      await tester.enterText(inputs.last, '3821');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      final reset = api.calls.singleWhere(
        (c) => c.$2['p_operation'] == 'set_employee_pin',
      );
      expect(reset.$1, 'platform_owner_manage');
      expect(reset.$2['p_branch_id'], 'branch-a');
      expect(reset.$2['p_arguments']['p_employee_profile_id'], 'employee');
      await _tap(tester, 'staff-add');
      await tester.enterText(
        find.byType(TextFormField).first,
        'Fixture manager',
      );
      final roles = find.byType(DropdownButtonFormField<MembershipRole>);
      final label = adminRoleLabel(
        AppLocalizations.of(tester.element(roles)),
        MembershipRole.manager,
      );
      await tester.tap(roles);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cap-apply-discount')), findsNothing);
      await _tap(tester, 'staff-add-submit');
      final create = api.calls
          .singleWhere((c) => c.$2['p_operation'] == 'create_staff_member')
          .$2['p_arguments'];
      expect(create['p_role'], 'manager');
      expect(create.containsKey('p_capabilities'), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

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
      expect(find.text('للعرض فقط'), findsOneWidget);
      expect(find.byKey(const Key('dashboard-nav-6')), findsNothing);
      expect(find.byKey(const Key('dashboard-nav-7')), findsNothing);
      await _tap(tester, 'settings-group-business');
      await _tap(tester, 'settings-topic-restaurant');
      const lock = Key('settings-editor-lock');
      expect(tester.widget<IgnorePointer>(find.byKey(lock)).ignoring, isTrue);
      await _tap(tester, 'owner-settings-toggle');
      expect(find.text('التعديل مفعّل'), findsOneWidget);
      expect(find.text('للعرض فقط'), findsNothing);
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
