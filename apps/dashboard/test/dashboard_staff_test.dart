import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/src/staff/staff_repository.dart';
import 'package:restoflow_dashboard/src/staff/staff_screen.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show AdminPermissionDenied, AdminScope, AdminValidation;
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _FakeTransport implements SyncRpcTransport {
  _FakeTransport(this._handler);
  final Object? Function(String fn, Map<String, dynamic> params) _handler;
  final List<(String, Map<String, dynamic>)> calls = [];

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add((function, params));
    return _handler(function, params);
  }
}

void main() {
  group('SupabaseStaffRepository', () {
    test('load parses staff rows (has_pin flag only, never a ref)', () async {
      final t = _FakeTransport(
        (fn, p) => {
          'ok': true,
          'staff': [
            {
              'employee_profile_id': 'emp-1',
              'display_name': 'Amira K.',
              'role': 'cashier',
              'employment_status': 'active',
              'has_pin': true,
            },
            {
              'employee_profile_id': 'emp-2',
              'display_name': 'Yosef L.',
              'role': 'kitchen_staff',
              'employment_status': 'active',
              'has_pin': false,
            },
          ],
        },
      );
      final repo = SupabaseStaffRepository(
        transport: t,
        scope: AdminScope.demo,
        currentUserId: () => 'u',
      );
      final staff = (await repo.load()).fold(
        (s) => s,
        (f) => fail('expected success'),
      );
      expect(t.calls.single.$1, 'list_staff');
      expect(staff, hasLength(2));
      expect(staff.first.hasPin, isTrue);
      expect(staff.last.role, MembershipRole.kitchenStaff);
    });

    test('create sends the wire role + branch scope', () async {
      final t = _FakeTransport(
        (fn, p) => {'ok': true, 'employee_profile_id': 'emp-3'},
      );
      final repo = SupabaseStaffRepository(
        transport: t,
        scope: AdminScope.demo,
        currentUserId: () => 'u',
      );
      final created = (await repo.create(
        displayName: 'New Cashier',
        role: MembershipRole.cashier,
      )).fold((s) => s, (f) => fail('expected success'));
      expect(created.employeeProfileId, 'emp-3');
      final params = t.calls.single.$2;
      expect(t.calls.single.$1, 'create_staff_member');
      expect(params['p_role'], 'cashier');
      expect(params['p_branch_id'], AdminScope.demo.branchId);
    });

    test('owner roles cannot be provisioned from this surface', () async {
      final t = _FakeTransport((fn, p) => fail('no backend call'));
      final repo = SupabaseStaffRepository(
        transport: t,
        scope: AdminScope.demo,
        currentUserId: () => 'u',
      );
      final result = await repo.create(
        displayName: 'X',
        role: MembershipRole.orgOwner,
      );
      result.fold(
        (_) => fail('expected failure'),
        (f) => expect(f, isA<AdminValidation>()),
      );
      expect(t.calls, isEmpty);
    });

    test(
      'setPin sends the PIN over the transport, never in the request id',
      () async {
        final t = _FakeTransport(
          (fn, p) => {'ok': true, 'employee_profile_id': 'emp-1'},
        );
        final repo = SupabaseStaffRepository(
          transport: t,
          scope: AdminScope.demo,
          currentUserId: () => 'u',
        );
        final result = await repo.setPin(
          employeeProfileId: 'emp-1',
          pin: '4321',
        );
        expect(result.isSuccess, isTrue);
        final params = t.calls.single.$2;
        expect(t.calls.single.$1, 'set_employee_pin');
        expect(params['p_pin'], '4321');
        // The idempotency key never embeds the raw PIN.
        expect('${params['p_client_request_id']}'.contains('4321'), isFalse);
      },
    );

    test('a malformed PIN fails closed without a backend call', () async {
      final t = _FakeTransport((fn, p) => fail('no backend call'));
      final repo = SupabaseStaffRepository(
        transport: t,
        scope: AdminScope.demo,
        currentUserId: () => 'u',
      );
      final result = await repo.setPin(employeeProfileId: 'emp-1', pin: '12');
      result.fold(
        (_) => fail('expected failure'),
        (f) => expect(f, isA<AdminValidation>()),
      );
      expect(t.calls, isEmpty);
    });

    test(
      'only accepts suspension receipts for the exact employee and state',
      () async {
        final receipt = {
          'ok': true,
          'employee_profile_id': 'other',
          'employment_status': 'suspended',
        };
        final transport = _FakeTransport((_, _) => receipt);
        final repo = SupabaseStaffRepository(
          transport: transport,
          scope: AdminScope.demo,
          currentUserId: () => 'owner',
        );
        expect(
          (await repo.setSuspended('employee', suspended: true)).isSuccess,
          isFalse,
        );
        receipt['employee_profile_id'] = 'employee';
        expect(
          (await repo.setSuspended('employee', suspended: false)).isSuccess,
          isFalse,
        );
        receipt['employment_status'] = 'active';
        expect(
          (await repo.setSuspended('employee', suspended: false)).isSuccess,
          isTrue,
        );
      },
    );

    test('permission_denied maps to a typed failure', () async {
      final t = _FakeTransport(
        (fn, p) => {'ok': false, 'error': 'permission_denied'},
      );
      final repo = SupabaseStaffRepository(
        transport: t,
        scope: AdminScope.demo,
        currentUserId: () => 'u',
      );
      final result = await repo.load();
      result.fold(
        (_) => fail('expected failure'),
        (f) => expect(f, isA<AdminPermissionDenied>()),
      );
    });
  });

  group('StaffScreen', () {
    Future<void> pump(
      WidgetTester tester,
      StaffRepository repo, {
      Locale? locale,
    }) async {
      tester.view.physicalSize = const Size(1400, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: restoflowLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          home: Scaffold(body: StaffScreen(repository: repo)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'restaurant owner confirms branch removal and blocked shift leaves employee visible',
      (tester) async {
        var blocked = true;
        var removed = false;
        final transport = _FakeTransport((name, args) {
          if (name == 'remove_staff_member') {
            if (blocked) return {'ok': false, 'error': 'open_shift'};
            removed = true;
            return {'ok': true, 'employee_profile_id': 'shift-lead'};
          }
          return {
            'ok': true,
            'staff': [
              if (!removed)
                {
                  'employee_profile_id': 'shift-lead',
                  'role': 'manager',
                  'display_name': 'Shift lead',
                  'has_pin': true,
                },
            ],
          };
        });
        await pump(
          tester,
          SupabaseStaffRepository(
            transport: transport,
            scope: AdminScope.demo.copyWith(
              actingRole: MembershipRole.restaurantOwner,
            ),
            currentUserId: () => 'owner',
          ),
        );
        tester.view.physicalSize = const Size(390, 860);
        await tester.pumpAndSettle();
        Future<void> tap(String key) async {
          await tester.tap(find.byKey(Key(key)));
          await tester.pumpAndSettle();
        }

        await tap('remove-staff-shift-lead');
        await tap('roster-cancel');
        expect(transport.calls, hasLength(1));
        await tap('remove-staff-shift-lead');
        await tap('roster-confirm');
        expect(
          find.textContaining('Close the associated shift'),
          findsOneWidget,
        );
        expect(find.text('Shift lead'), findsOneWidget);
        expect(transport.calls.last.$2, {
          'p_organization_id': 'demo-org',
          'p_restaurant_id': 'demo-restaurant',
          'p_branch_id': 'demo-branch',
          'p_employee_profile_id': 'shift-lead',
        });
        blocked = false;
        await tap('remove-staff-shift-lead');
        await tap('roster-confirm');
        expect(find.text('Shift lead'), findsNothing);
        expect(transport.calls.last.$1, 'list_staff');
      },
    );

    testWidgets(
      'restaurant suspension is branch-scoped and submits once on a narrow RTL screen',
      (tester) async {
        final pending = Completer<Object?>();
        final transport = _FakeTransport((name, args) {
          if (name == 'set_staff_suspended') return pending.future;
          return {
            'ok': true,
            'staff': [
              {
                'employee_profile_id': 'lead',
                'role': 'manager',
                'display_name': 'Lead',
                'employment_status': pending.isCompleted
                    ? 'suspended'
                    : 'active',
                'has_pin': true,
              },
            ],
          };
        });
        await pump(
          tester,
          SupabaseStaffRepository(
            transport: transport,
            scope: AdminScope.demo.copyWith(
              actingRole: MembershipRole.restaurantOwner,
            ),
            currentUserId: () => 'owner',
          ),
          locale: const Locale('he'),
        );
        tester.view.physicalSize = const Size(390, 860);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('staff-suspend-lead')));
        await tester.pumpAndSettle();
        final confirm = find.byKey(const Key('staff-access-confirm'));
        await tester.tap(confirm);
        await tester.pump();
        await tester.tap(confirm);
        expect(transport.calls, hasLength(2));
        expect(transport.calls.last.$1, 'set_staff_suspended');
        expect(transport.calls.last.$2, {
          'p_organization_id': 'demo-org',
          'p_restaurant_id': 'demo-restaurant',
          'p_branch_id': 'demo-branch',
          'p_employee_profile_id': 'lead',
          'p_suspended': true,
        });
        pending.complete({
          'ok': true,
          'employee_profile_id': 'lead',
          'employment_status': 'suspended',
        });
        await tester.pumpAndSettle();
        expect(transport.calls.last.$1, 'list_staff');
        expect(find.text('עובדים בהשעיה זמנית (1)'), findsOneWidget);
        expect(find.text('הפעלה מחדש'), findsOneWidget);
        expect(find.byKey(const Key('staff-pin-lead')), findsNothing);
      },
    );

    testWidgets(
      'suspended staff stay separate and restore with PIN and permissions intact',
      (tester) async {
        final store = InMemoryStaffStore();
        final original = (await store.load()).fold(
          (s) => s.first,
          (f) => fail('load failed'),
        );
        await store.setSuspended(original.employeeProfileId, suspended: true);
        await pump(tester, store);
        expect(find.text('Amira K.'), findsNothing);
        expect(find.text('Yosef L.'), findsOneWidget);
        await tester.tap(find.text('Temporarily suspended (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Amira K.'), findsOneWidget);
        expect(
          find.byKey(const Key('staff-capabilities-demo-staff-1')),
          findsNothing,
        );
        await tester.tap(find.text('Reactivate'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('staff-access-confirm')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('staff-suspended-section')), findsNothing);
        expect(
          find.byKey(const Key('staff-capabilities-demo-staff-1')),
          findsOneWidget,
        );
        final restored = (await store.load()).fold(
          (s) => s.first,
          (f) => fail('load failed'),
        );
        expect(restored.isActive, isTrue);
        expect(restored.employeeProfileId, original.employeeProfileId);
        expect(restored.hasPin, isTrue);
        expect(restored.capabilities, same(original.capabilities));
      },
    );

    test(
      'manager cannot remove, suspend or reactivate another employee',
      () async {
        final transport = _FakeTransport((_, _) => {'ok': true});
        final repo = SupabaseStaffRepository(
          transport: transport,
          scope: AdminScope.demo.copyWith(actingRole: MembershipRole.manager),
          currentUserId: () => 'manager',
        );
        expect(repo.canRemoveStaff, isFalse);
        await repo.removeStaff('employee');
        expect(repo.canSuspendStaff, isFalse);
        for (final suspended in [true, false]) {
          expect(
            (await repo.setSuspended(
              'employee',
              suspended: suspended,
            )).isSuccess,
            isFalse,
          );
        }
        expect(transport.calls, isEmpty);
      },
    );

    testWidgets('renders staff with PIN pills + the no-PIN warning', (
      tester,
    ) async {
      await pump(tester, InMemoryStaffStore());
      expect(find.text('Amira K.'), findsOneWidget);
      expect(find.text('PIN set'), findsOneWidget);
      expect(find.text('No PIN'), findsOneWidget);
      // Yosef has no PIN -> the order-loop warning shows.
      expect(
        find.text("Staff without a PIN can't sign in on POS/KDS."),
        findsOneWidget,
      );
    });

    testWidgets('adds a staff member through the dialog', (tester) async {
      final store = InMemoryStaffStore();
      await pump(tester, store);
      await tester.tap(find.text('Add staff member'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Display name'),
        'Nadia B.',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      expect(find.text('Nadia B.'), findsOneWidget);
    });

    testWidgets('sets a PIN through the obscured dialog (never echoed)', (
      tester,
    ) async {
      final store = InMemoryStaffStore();
      await pump(tester, store);
      // Yosef (demo-staff-2) has no PIN.
      await tester.tap(find.text('Set PIN').first);
      await tester.pumpAndSettle();
      expect(find.text('Set sign-in PIN'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'PIN (4–8 digits)'),
        '2468',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm PIN'),
        '2468',
      );
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();

      // The PIN itself never appears in the UI; the flag flips to set.
      expect(find.text('2468'), findsNothing);
      expect(find.text('PIN set'), findsNWidgets(2));
      final staff = (await store.load()).fold(
        (s) => s,
        (f) => fail('expected success'),
      );
      expect(staff.every((s) => s.hasPin), isTrue);
    });

    testWidgets('mismatched PIN confirmation blocks the save', (tester) async {
      await pump(tester, InMemoryStaffStore());
      await tester.tap(find.text('Set PIN').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'PIN (4–8 digits)'),
        '2468',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm PIN'),
        '8642',
      );
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
      expect(find.text("PINs don't match"), findsOneWidget);
    });
  });
}
