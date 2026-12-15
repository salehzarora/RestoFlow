import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/online_orders/online_order_settings_repository.dart';
import 'package:restoflow_dashboard/src/online_orders/web_delivery_settings.dart';
import 'package:restoflow_dashboard/src/data/owner_overview_breakdown.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _Transport implements SyncRpcTransport {
  final calls = <(String, Map<String, dynamic>)>[];
  final data = <String, dynamic>{
    'ok': true,
    'branch_id': 'b',
    'owner': true,
    'selected': true,
    'published': true,
    'pickup_enabled': true,
    'enabled': false,
    'open_now': false,
    'paused': false,
    'revision': null,
    'zones': <Map<String, dynamic>>[],
  };
  bool unavailable = false;
  bool stale = false;
  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    calls.add((function, params));
    if (unavailable)
      throw const SyncTransportException(
        SyncTransportErrorKind.server,
        code: 'PGRST202',
        message:
            'Could not find the function public.get_web_delivery_settings(p_branch, p_org, p_restaurant) in the schema cache',
      );
    if (function == 'set_web_delivery_settings') {
      if (stale) return {'ok': false, 'error': 'stale'};
      if (params['p_config'] case final Map<String, dynamic> config)
        data.addAll(config);
      data['paused'] = params['p_pause'] == '60';
      data['revision'] = 'new';
    }
    return {...data};
  }

  SupabaseOnlineOrderSettingsRepository get repo =>
      SupabaseOnlineOrderSettingsRepository(
        transport: this,
        organizationId: 'o',
        restaurantId: 'r',
        branchId: 'b',
      );
}

void main() {
  test(
    'exact decimal delivery amounts, including local digits, no rounding',
    () {
      expect(deliveryMinor('١٠٫٢٥'), 1025);
      expect(deliveryMinor('۱٫۰'), 100);
      expect(deliveryMinor('10,1'), 1010);
      for (final v in ['-1', '1.231', '1e3', '100000.01', '', '12.3.4']) {
        expect(deliveryMinor(v), isNull);
      }
    },
  );
  test('read rejects a different branch', () async {
    final db = _Transport();
    db.data['branch_id'] = 'another';
    await expectLater(db.repo.deliverySettings(), throwsFormatException);
  });
  test('revenue and delivery fee are independent, including zero', () {
    final result = OwnerOverviewBreakdown.fromPayload({
      'branches': [],
      'channels': [],
      'current_currencies': ['ILS'],
      'prior_currencies': [],
      'order_types': [
        {
          'order_type': 'delivery',
          'order_count': 1,
          'currency_code': 'ILS',
          'net_minor': 10000,
          'delivery_fee_minor': 1000,
          'delivery_total_minor': 11000,
        },
      ],
    });
    final group = result.orderTypes.single;
    expect(
      [group.netMinor, group.deliveryFeeMinor, group.deliveryTotalMinor],
      [10000, 1000, 11000],
    );
  });
  Future<void> tap(WidgetTester t, String key) async {
    final f = find.byKey(Key(key));
    await t.ensureVisible(f);
    await t.pumpAndSettle();
    await t.tap(f);
    await t.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester t,
    _Transport db,
    String lang, {
    GlobalKey? key,
    bool initiallyExpanded = false,
  }) async {
    await t.binding.setSurfaceSize(const Size(375, 830));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: WebDeliverySettings(
              key: key,
              initiallyExpanded: initiallyExpanded,
              repository: db.repo,
              branch: 'Synthetic',
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    if (!initiallyExpanded) {
      expect(db.calls, isEmpty);
      await t.tap(find.text('Synthetic'));
      await t.pumpAndSettle();
    }
    expect(db.calls.single.$2, {
      'p_org': 'o',
      'p_restaurant': 'r',
      'p_branch': 'b',
    });
  }

  testWidgets('delivery detail opens directly without mutating the branch', (
    t,
  ) async {
    final db = _Transport(), key = GlobalKey();
    await open(t, db, 'ar', key: key, initiallyExpanded: true);
    expect(db.calls.single.$1, 'get_web_delivery_settings');
    expect(WebDeliverySettings.hasPendingChanges(key), isFalse);
    expect(WebDeliverySettings.isBusy(key), isFalse);
    await tap(t, 'delivery-enabled');
    expect(WebDeliverySettings.hasPendingChanges(key), isTrue);
    expect(db.calls, hasLength(1));
  });

  testWidgets('legacy server cannot enable delivery or affect pickup', (
    t,
  ) async {
    final db = _Transport()..unavailable = true;
    await open(t, db, 'en');
    expect(
      find.textContaining('Website pickup settings still apply.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('save-delivery')), findsNothing);
    expect(db.calls.single.$1, 'get_web_delivery_settings');
  });
  for (final lang in ['ar', 'he', 'en']) {
    testWidgets('delivery groups amounts only in summaries • $lang', (t) async {
      final db = _Transport();
      db.data['zones'] = [
        <String, dynamic>{
          'id': 'z',
          'name': 'Village',
          'enabled': true,
          'fee_minor': 100005,
          'minimum_minor': 1518700,
          'free_from_minor': 2055550,
          'transit_minutes': 20,
        },
      ];
      await open(t, db, lang);
      for (final amount in ['1,000.05', '15,187', '20,555.50']) {
        expect(find.textContaining(amount), findsOneWidget);
      }
      final row = find.text('Village');
      await t.ensureVisible(row);
      await t.pumpAndSettle();
      await t.tap(row);
      await t.pumpAndSettle();
      String input(String key) =>
          t.widget<TextFormField>(find.byKey(Key('zone-$key'))).initialValue!;
      expect(input('fee_minor'), '1000.05');
      expect(input('minimum_minor'), '15187');
      expect(input('free_from_minor'), '20555.50');
      await tap(t, 'apply-zone');
      expect(find.byKey(const Key('apply-zone')), findsNothing);
      await tap(t, 'save-delivery');
      final config = db.calls.last.$2['p_config'] as Map<String, dynamic>;
      final zone = (config['zones'] as List).single as Map<String, dynamic>;
      expect(
        [zone['fee_minor'], zone['minimum_minor'], zone['free_from_minor']],
        [100005, 1518700, 2055550],
      );
      expect(t.takeException(), isNull);
    });

    testWidgets(
      'scoped opt-in requires a zone and device confirmation • $lang',
      (t) async {
        final db = _Transport();
        await open(t, db, lang);
        bool canSave() =>
            t
                .widget<FilledButton>(find.byKey(const Key('save-delivery')))
                .onPressed !=
            null;
        await tap(t, 'delivery-enabled');
        expect(canSave(), isFalse);
        await tap(t, 'add-zone');
        await t.enterText(find.byKey(const Key('zone-name')), 'Village');
        await t.enterText(find.byKey(const Key('zone-fee_minor')), '١٠');
        await t.enterText(find.byKey(const Key('zone-minimum_minor')), '45');
        await t.enterText(find.byKey(const Key('zone-free_from_minor')), '35');
        await tap(t, 'apply-zone');
        expect(find.byKey(const Key('apply-zone')), findsOneWidget);
        await t.enterText(find.byKey(const Key('zone-free_from_minor')), '120');
        await tap(t, 'apply-zone');
        expect(canSave(), isFalse);
        await tap(t, 'devices-confirmed');
        expect(canSave(), isTrue);
        await tap(t, 'save-delivery');
        expect(db.calls.last.$1, 'set_web_delivery_settings');
        final p = db.calls.last.$2;
        expect(p['p_revision'], isNull);
        expect(p['p_pause'], 'keep');
        final z = (p['p_config']['zones'] as List).single;
        expect(
          [z['name'], z['fee_minor'], z['minimum_minor'], z['free_from_minor']],
          ['Village', 1000, 4500, 12000],
        );
        expect(t.takeException(), isNull);
        await tap(t, 'delivery-enabled');
        db.stale = true;
        await tap(t, 'save-delivery');
        expect(db.calls.last.$2['p_revision'], 'new');
        expect(canSave(), isFalse);
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets('manager can pause without writing configuration', (t) async {
    final db = _Transport();
    db.data.addAll({'owner': false, 'enabled': true, 'revision': 'r0'});
    await open(t, db, 'en');
    expect(find.byKey(const Key('add-zone')), findsNothing);
    await tap(t, 'pause-delivery');
    await t.tap(find.text('60 minutes'));
    await t.pumpAndSettle();
    expect(db.calls.last.$2['p_config'], isNull);
    expect(db.calls.last.$2['p_pause'], '60');
    expect(find.text('Resume delivery'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
