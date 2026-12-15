import 'package:flutter/material.dart';
import 'package:restoflow_dashboard/src/dashboard_shell.dart';
import 'package:restoflow_dashboard/src/support/support_mode_scope.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_dashboard/src/online_orders/cashier_shift_ring_repository.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_dashboard/src/admin/real_admin_views.dart';
import 'package:restoflow_dashboard/src/online_orders/online_order_settings_repository.dart';
import 'package:restoflow_dashboard/src/online_orders/pos_contact_settings_repository.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _Repo implements OnlineOrderSettingsRepository {
  int reads = 0;
  @override
  Future<OnlineOrderResult> read() async {
    reads++;
    return const OnlineOrderResult(
      OnlineOrderOutcome.ok,
      settings: OnlineOrderSettings(
        revision: '12',
        values: OnlineOrderValues(
          ordering: true,
          alerts: false,
          printing: false,
        ),
      ),
    );
  }

  @override
  Future<OnlineOrderResult> save(OnlineOrderMutation intent) =>
      throw StateError('no writes in integration render');
  @override
  Future<OnlineOrderReconciliation> reconcile(OnlineOrderMutation intent) =>
      throw StateError('no receipt query in integration render');
}

class _LostResponse extends _Repo {
  final writes = <OnlineOrderMutation>[];

  @override
  Future<OnlineOrderResult> save(OnlineOrderMutation intent) async {
    writes.add(intent);
    return const OnlineOrderResult(OnlineOrderOutcome.unavailable);
  }
}

class _RingAuth implements RingOwnerAuthentication {
  @override
  String? subject = 'synthetic-owner';
}

class _RingRpc implements SyncRpcTransport {
  final calls = <(String, Map<String, dynamic>)>[];
  final states = <String, Map<String, dynamic>>{};
  bool conflict = false;
  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add((function, params));
    if (function == 'get_pos_contact_settings') {
      return {
        'branch_id': params['p_branch'],
        'revision': null,
        'enabled': true,
        'language': 'en',
        'contact_template': '',
        'ready_template': '',
        'dispatched_template': '',
      };
    }
    final branch = params['p_branch_id'] as String;
    final state = states.putIfAbsent(
      branch,
      () => {
        'ok': true,
        'configured': false,
        'mode': 'temporary',
        'policy_enabled': false,
        'enabled': false,
        'cap_minutes': null,
        'revision': null,
        'policy_revision': null,
      },
    );
    if (function == 'set_pos_branch_ring') {
      if (conflict || params['p_expected_revision'] != state['revision'])
        return {'ok': false, 'error': 'stale_policy'};
      state.addAll({
        'configured': true,
        'mode': params['p_mode'],
        'policy_enabled':
            params['p_initial_cap_minutes'] != null ||
            state['policy_enabled'] == true,
        'enabled': params['p_mode'] == 'shift',
        'cap_minutes': params['p_initial_cap_minutes'] ?? state['cap_minutes'],
        'revision': 'synthetic-rev',
        'policy_revision': 'synthetic-policy-rev',
      });
    } else if (function != 'get_pos_branch_ring') {
      return {'ok': false, 'error': 'not_found'};
    }
    return Map.of(state);
  }
}

Future<void> _open(WidgetTester tester, String key) async {
  final finder = find.byKey(Key('settings-$key'));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester, {
  OnlineOrderSettingsRepository? repository,
  CashierShiftRingRepository? ringRepository,
  PosContactSettingsRepository? contactRepository,
  MembershipRole role = MembershipRole.manager,
  String? branch = 'synthetic-branch',
  String status = 'active',
}) async {
  tester.view.physicalSize = const Size(1200, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: kSupportedLocales,
        localizationsDelegates: restoflowLocalizationsDelegates,
        home: Scaffold(
          body: RealSettingsView(
            membership: MembershipContext(
              id: 'synthetic-membership',
              organizationId: 'synthetic-org',
              organizationName: 'Synthetic org',
              restaurantId: 'synthetic-restaurant',
              restaurantName: 'Synthetic restaurant',
              branchId: branch,
              branchName: 'Selected QA branch',
              role: role,
              status: status,
            ),
            currencyCode: 'ILS',
            onlineOrderSettingsRepository: repository,
            cashierShiftRingRepository: ringRepository,
            contactSettingsRepository: contactRepository,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (repository != null && branch != null) {
    await _open(tester, 'topic-orders');
  } else if (ringRepository != null || contactRepository != null) {
    final topic = ringRepository != null ? 'ring' : 'whatsapp';
    if (find.byKey(const Key('settings-group-alerts')).evaluate().isNotEmpty) {
      await _open(tester, 'group-alerts');
    }
    if (find.byKey(Key('settings-topic-$topic')).evaluate().isNotEmpty) {
      await _open(tester, 'topic-$topic');
    }
  }
}

void main() {
  testWidgets(
    'the three branch permissions open separately and guard a draft',
    (tester) async {
      final repository = _Repo();
      await _pump(tester, repository: repository);
      final ordering = find.byKey(const Key('online-order-ordering-toggle'));
      final alerts = find.byKey(const Key('online-order-alerts-toggle'));
      final printing = find.byKey(const Key('online-order-printing-toggle'));
      expect(alerts, findsNothing);
      expect(printing, findsNothing);
      await tester.tap(ordering);
      await tester.pumpAndSettle();
      await _open(tester, 'back');
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(ordering).value, isFalse);
      await _open(tester, 'back');
      await tester.tap(find.text('Discard changes'));
      await tester.pumpAndSettle();
      await _open(tester, 'group-alerts');
      await _open(tester, 'topic-alerts');
      expect(alerts, findsOneWidget);
      expect(ordering, findsNothing);
      expect(printing, findsNothing);
      await _open(tester, 'group-printing');
      await _open(tester, 'topic-printing');
      expect(printing, findsOneWidget);
      expect(ordering, findsNothing);
      expect(alerts, findsNothing);
      expect(find.byKey(const Key('online-order-unsaved')), findsNothing);
    },
  );

  testWidgets(
    'a lost response is not retried when searching or leaving the topic',
    (tester) async {
      final repo = _LostResponse();
      await _pump(tester, repository: repo);
      await tester.tap(find.byKey(const Key('online-order-ordering-toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('online-order-save')));
      await tester.pumpAndSettle();
      final check = find.byKey(const Key('online-order-check-save'));
      expect(check, findsOneWidget);
      final search = find.byKey(const Key('settings-search'));
      for (final choice in ['Keep editing', 'Discard changes']) {
        await tester.enterText(search, 'POS notifications');
        await tester.pumpAndSettle();
        await _open(tester, 'topic-alerts');
        await tester.tap(find.text(choice));
        await tester.pumpAndSettle();
        if (choice == 'Keep editing') {
          expect(check, findsOneWidget);
          expect(repo.reads, 1);
        }
      }
      expect(repo.writes.single.values.ordering, isFalse);
      expect(repo.reads, 2);
      expect(check, findsNothing);
      expect(
        find.byKey(const Key('online-order-alerts-toggle')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('online-order-unsaved')), findsNothing);
    },
  );

  testWidgets(
    'real Dashboard rail reads only the selected branch and hides delegation in support mode',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final auth = _RingAuth();
      final rpc = _RingRpc();
      Future<void> open(String branch, bool support) async {
        final m = MembershipContext(
          id: 'membership',
          organizationId: 'org',
          organizationName: 'Org',
          restaurantName: 'Restaurant',
          restaurantId: 'restaurant',
          branchId: branch,
          branchName: branch,
          role: MembershipRole.restaurantOwner,
          status: 'active',
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              runtimeConfigProvider.overrideWithValue(
                RuntimeConfig.test(isDemoMode: false),
              ),
            ],
            child: SupportModeScope(
              active: support,
              child: MaterialApp(
                locale: const Locale('en'),
                supportedLocales: kSupportedLocales,
                localizationsDelegates: restoflowLocalizationsDelegates,
                home: DashboardShell(
                  key: ValueKey(
                    '${dashboardShellIdentity(m, currencyCode: "ILS")}/$support',
                  ),
                  membership: m,
                  currencyCode: 'ILS',
                  reportsTransport: rpc,
                  ringOwnerAuthentication: auth,
                  storefrontEditorEnabled: false,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l10n = await AppLocalizations.delegate.load(const Locale('en'));
        await tester.tap(
          find.descendant(
            of: find.byKey(const Key('dashboard-side-rail')),
            matching: find.text(l10n.dashboardNavSettings),
          ),
        );
        await tester.pumpAndSettle();
        if (support) {
          expect(find.byKey(const Key('settings-group-alerts')), findsNothing);
          return;
        }
        await _open(tester, 'group-alerts');
        expect(
          find.byKey(const Key('settings-topic-whatsapp')),
          findsOneWidget,
        );
        await _open(tester, 'topic-ring');
      }

      await open('branch-a', false);
      await open('branch-b', false);
      expect(find.byKey(const Key('pos-contact-settings')), findsNothing);
      expect(
        rpc.calls.where((call) => call.$1 == 'get_pos_contact_settings'),
        isEmpty,
      );
      expect(
        find.byKey(const Key('cashier-shift-ring-section')),
        findsOneWidget,
      );
      expect(
        rpc.calls
            .where((call) => call.$1 == 'get_pos_branch_ring')
            .map((call) => call.$2['p_branch_id']),
        ['branch-a', 'branch-b'],
      );
      await open('support-branch', true);
      expect(find.byKey(const Key('pos-contact-settings')), findsNothing);
      expect(find.byKey(const Key('cashier-shift-ring-section')), findsNothing);
      expect(
        rpc.calls.where((call) => call.$1 == 'get_pos_branch_ring'),
        hasLength(2),
      );
    },
  );

  testWidgets(
    'signed-in restaurant owner reads and saves shift mode without a second prompt',
    (tester) async {
      final rpc = _RingRpc(), auth = _RingAuth();
      final repo = CashierShiftRingRepository(rpc, 'synthetic-branch', auth);
      await _pump(
        tester,
        role: MembershipRole.restaurantOwner,
        ringRepository: repo,
      );
      expect(
        find.byKey(const Key('cashier-shift-ring-section')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('ring-owner-code')), findsNothing);
      expect(find.byKey(const Key('cashier-ring-device')), findsOneWidget);
      expect(find.byKey(const Key('cashier-ring-temporary')), findsOneWidget);
      expect(rpc.calls.single.$1, 'get_pos_branch_ring');
      expect(rpc.calls.single.$2, {'p_branch_id': 'synthetic-branch'});
      final toggle = find.byKey(const Key('cashier-ring-shift')),
          save = find.byKey(const Key('cashier-shift-ring-save'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('cashier-shift-ring-hours')),
        '10',
      );
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(rpc.calls[1].$1, 'set_pos_branch_ring');
      expect(rpc.calls[1].$2, {
        'p_branch_id': 'synthetic-branch',
        'p_expected_revision': null,
        'p_mode': 'shift',
        'p_initial_cap_minutes': 600,
      });
      expect(
        tester.widget<RadioListTile<BranchRingMode>>(toggle).selected,
        true,
      );

      rpc.conflict = true;
      await tester.tap(find.byKey(const Key('cashier-ring-temporary')));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(rpc.calls.last.$1, 'set_pos_branch_ring');
      expect(rpc.calls.last.$2, {
        'p_branch_id': 'synthetic-branch',
        'p_expected_revision': 'synthetic-rev',
        'p_mode': 'temporary',
        'p_initial_cap_minutes': null,
      });
      expect(
        toggle,
        findsNothing,
        reason: 'conflict requires reading again before another write',
      );
    },
  );

  testWidgets(
    'owner selects continuous alerts without a shift cap and switches back',
    (tester) async {
      final rpc = _RingRpc(), auth = _RingAuth();
      final repo = CashierShiftRingRepository(rpc, 'branch-pos', auth);
      await _pump(
        tester,
        role: MembershipRole.orgOwner,
        branch: 'branch-pos',
        ringRepository: repo,
      );
      final device = find.byKey(const Key('cashier-ring-device'));
      final save = find.byKey(const Key('cashier-shift-ring-save'));
      await tester.tap(device);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cashier-shift-ring-hours')), findsNothing);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(rpc.calls.map((c) => c.$1), [
        'get_pos_branch_ring',
        'set_pos_branch_ring',
        'get_pos_branch_ring',
      ]);
      expect(rpc.calls[1].$2, {
        'p_branch_id': 'branch-pos',
        'p_expected_revision': null,
        'p_mode': 'device',
        'p_initial_cap_minutes': null,
      });
      expect(
        tester.widget<RadioListTile<BranchRingMode>>(device).selected,
        true,
      );
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.tap(find.byKey(const Key('cashier-ring-shift')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cashier-shift-ring-hours')), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.tap(find.byKey(const Key('cashier-ring-temporary')));
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(rpc.calls[3].$2, {
        'p_branch_id': 'branch-pos',
        'p_expected_revision': 'synthetic-rev',
        'p_mode': 'temporary',
        'p_initial_cap_minutes': null,
      });
    },
  );

  test(
    'unknown mode, inconsistent enable and stale owner fail closed',
    () async {
      final rpc = _RingRpc(), auth = _RingAuth();
      final repo = CashierShiftRingRepository(rpc, 'branch-pos', auth);
      final seen = await repo.read();
      rpc.states['branch-pos']!['mode'] = 'other';
      await expectLater(repo.read(), throwsA(RingPolicyFailure.unavailable));
      rpc.states['branch-pos']!['mode'] = 'device';
      await expectLater(repo.read(), throwsA(RingPolicyFailure.unavailable));
      auth.subject = 'different-owner';
      await expectLater(
        repo.save(seen, BranchRingMode.device, null),
        throwsA(RingPolicyFailure.unauthorized),
      );
      expect(rpc.calls.where((c) => c.$1.startsWith('set_')), isEmpty);
    },
  );

  testWidgets(
    'only active owners of the selected branch see contact settings',
    (tester) async {
      final rpc = _RingRpc(), auth = _RingAuth();
      final contact = PosContactSettingsRepository(
        transport: rpc,
        auth: auth,
        organizationId: 'synthetic-org',
        restaurantId: 'synthetic-restaurant',
        branchId: 'synthetic-branch',
      );
      final panel = find.byKey(const Key('pos-contact-settings'));
      for (final role in [MembershipRole.manager, MembershipRole.cashier]) {
        await _pump(tester, role: role, contactRepository: contact);
        expect(panel, findsNothing);
      }
      for (final (branch, status) in [
        ('other-branch', 'active'),
        (null, 'active'),
        ('synthetic-branch', 'inactive'),
      ]) {
        await _pump(
          tester,
          role: MembershipRole.orgOwner,
          branch: branch,
          status: status,
          contactRepository: contact,
        );
        expect(panel, findsNothing);
      }
      await _pump(
        tester,
        role: MembershipRole.orgOwner,
        contactRepository: contact,
      );
      expect(panel, findsOneWidget);
      expect(rpc.calls.single.$1, 'get_pos_contact_settings');
      expect(rpc.calls.single.$2, {
        'p_org': 'synthetic-org',
        'p_restaurant': 'synthetic-restaurant',
        'p_branch': 'synthetic-branch',
      });
      expect(find.byKey(const Key('pos-contact-enabled')), findsOneWidget);
      auth.subject = null;
      await _pump(
        tester,
        role: MembershipRole.orgOwner,
        contactRepository: contact,
      );
      expect(panel, findsNothing);
      expect(rpc.calls, hasLength(1));
    },
  );

  testWidgets(
    'non-owners and wrong-branch or inactive owners cannot access alert settings',
    (tester) async {
      final rpc = _RingRpc(), auth = _RingAuth();
      final repo = CashierShiftRingRepository(rpc, 'synthetic-branch', auth);
      for (final role in [MembershipRole.manager, MembershipRole.cashier]) {
        await _pump(tester, role: role, ringRepository: repo);
        expect(
          find.byKey(const Key('cashier-shift-ring-section')),
          findsNothing,
        );
      }
      await _pump(
        tester,
        role: MembershipRole.orgOwner,
        ringRepository: repo,
        branch: 'other-branch',
      );
      expect(find.byKey(const Key('cashier-shift-ring-section')), findsNothing);
      await _pump(
        tester,
        role: MembershipRole.orgOwner,
        ringRepository: repo,
        status: 'inactive',
      );
      expect(find.byKey(const Key('cashier-shift-ring-section')), findsNothing);
      expect(rpc.calls, isEmpty);
    },
  );

  testWidgets(
    'owner access denied by the server hides controls without prompting for a code',
    (tester) async {
      final rpc = _RingRpc();
      rpc.states['synthetic-branch'] = {'ok': false, 'error': 'unauthorized'};
      await _pump(
        tester,
        role: MembershipRole.orgOwner,
        ringRepository: CashierShiftRingRepository(
          rpc,
          'synthetic-branch',
          _RingAuth(),
        ),
      );
      expect(rpc.calls.single.$1, 'get_pos_branch_ring');
      expect(find.textContaining('Only an owner'), findsOneWidget);
      expect(find.byKey(const Key('ring-owner-code')), findsNothing);
      expect(find.byKey(const Key('cashier-shift-ring-save')), findsNothing);
    },
  );

  test('sign-out blocks new requests and discards pending responses', () async {
    final rpc = _RingRpc(), auth = _RingAuth();
    final repo = CashierShiftRingRepository(rpc, 'branch-pos', auth);
    final pending = repo.read();
    auth.subject = null;
    await expectLater(pending, throwsA(RingPolicyFailure.unauthorized));
    await expectLater(repo.read(), throwsA(RingPolicyFailure.unauthorized));
    final signedOut = CashierShiftRingRepository(rpc, 'branch-pos', auth);
    await expectLater(
      signedOut.read(),
      throwsA(RingPolicyFailure.unauthorized),
    );
    expect(rpc.calls.single.$1, 'get_pos_branch_ring');
  });

  for (final role in [
    MembershipRole.orgOwner,
    MembershipRole.restaurantOwner,
    MembershipRole.manager,
  ]) {
    testWidgets(
      '${role.name} gets independent Online Orders card for selected branch',
      (tester) async {
        final repo = _Repo();
        await _pump(tester, repository: repo, role: role);
        expect(repo.reads, 1);
        expect(
          find.byKey(const Key('online-order-settings-section')),
          findsOneWidget,
        );
        final toggle = tester.widget<SwitchListTile>(
          find.byKey(const Key('online-order-ordering-toggle')),
        );
        expect(toggle.onChanged, isNotNull);
        expect(find.text('Selected QA branch'), findsWidgets);
      },
    );
  }
  for (final role in [
    MembershipRole.cashier,
    MembershipRole.kitchenStaff,
    MembershipRole.accountant,
  ]) {
    testWidgets(
      '${role.name} cannot edit even if injected repository returns state',
      (tester) async {
        await _pump(tester, repository: _Repo(), role: role);
        expect(
          tester
              .widget<SwitchListTile>(
                find.byKey(const Key('online-order-ordering-toggle')),
              )
              .onChanged,
          isNull,
        );
      },
    );
  }
  testWidgets('no versioned seam means no fake controls', (tester) async {
    await _pump(tester);
    expect(
      find.byKey(const Key('online-order-settings-section')),
      findsNothing,
    );
  });
  testWidgets('no concrete branch means no controls or read', (tester) async {
    final repo = _Repo();
    await _pump(tester, repository: repo, branch: null);
    expect(repo.reads, 0);
    expect(
      find.byKey(const Key('online-order-settings-section')),
      findsNothing,
    );
  });
  testWidgets('inactive membership cannot edit even if role is manager', (
    tester,
  ) async {
    await _pump(tester, repository: _Repo(), status: 'revoked');
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const Key('online-order-ordering-toggle')),
          )
          .onChanged,
      isNull,
    );
  });
}
