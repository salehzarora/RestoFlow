import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart'
    show RuntimeConfig, runtimeConfigProvider;
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/demo_order_snapshots.dart';
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/data/order_actions.dart';
import 'package:restoflow_pos/src/data/order_detail_repository.dart';
import 'package:restoflow_pos/src/data/order_snapshot.dart';
import 'package:restoflow_pos/src/data/recent_order.dart';
import 'package:restoflow_pos/src/data/recent_orders_store.dart';
import 'package:restoflow_pos/src/state/online_order_inbox_controller.dart';
import 'package:restoflow_pos/src/state/order_sync_controller.dart';
import 'package:restoflow_pos/src/state/pos_sync_scope_provider.dart';
import 'package:restoflow_pos/src/state/recent_orders_controller.dart';
import 'package:restoflow_pos/src/widgets/open_orders_strip.dart';
import 'package:restoflow_pos/src/widgets/order_detail_preview.dart';
import 'package:restoflow_pos/src/widgets/pos_contact.dart';

const _orderId = '11111111-1111-4111-8111-111111111111';
const _otherId = '22222222-2222-4222-8222-222222222222';
const _code = '#111111';

class _Details implements OrderDetailRepository {
  const _Details(this.status);
  final String status;
  @override
  Future<PosOrderDetail> fetch(String orderId) async => PosOrderDetail(
    orderId: orderId,
    orderCode: _code,
    orderType: 'takeaway',
    status: status,
    revision: 1,
    currencyCode: 'ILS',
    subtotalMinor: 3200,
    discountTotalMinor: 0,
    taxTotalMinor: 0,
    grandTotalMinor: 3200,
    items: const [],
    rounds: const [],
    customerName: 'Test pickup',
  );
}

class _Orders extends UnavailableOnlineOrderInboxRepository
    implements FulfillmentRepository {
  String id = _orderId;
  String phase = 'preparing';
  bool delivery = false;
  int reads = 0;
  final writes = <String>[];
  Completer<void>? gate;

  @override
  Future<List<FulfillmentOrder>> acceptedOrders() async {
    reads++;
    return FulfillmentOrder.decodeQueue({
      'ok': true,
      'server_now': '2026-12-13T11:00:00Z',
      'orders': [
        if (phase != 'picked_up')
          {
            'order_id': id,
            'order_number': _code,
            'customer_name': 'Test pickup',
            'accepted_at': '2026-12-13T10:55:00Z',
            'grand_total_minor': 3200,
            'phase': phase,
            'payment_status': 'paid',
            'fulfillment': delivery ? 'delivery' : 'pickup',
          },
      ],
    });
  }

  @override
  Future<void> advanceAccepted(FulfillmentOrder row) async {
    expect(row.orderId, _orderId);
    expect(row.delivery, isFalse);
    expect(row.phase, phase);
    writes.add(row.next!);
    await gate?.future;
    phase = row.next!;
  }
}

Future<void> _pump(
  WidgetTester t,
  _Orders repo, {
  String locale = 'en',
  bool paid = false,
  bool demo = false,
  String? status,
  StateProvider<String?>? identity,
  bool cancelling = false,
  bool strip = false,
  bool whatsApp = false,
}) async {
  final at = DateTime.now().toUtc();
  final state = status ?? (paid ? 'completed' : 'served');
  final order = PosRecentOrder.discovered(
    PosOrderSnapshot(
      orderId: _orderId,
      orderCode: _code,
      revision: 1,
      status: state,
      orderType: 'takeaway',
      currencyCode: 'ILS',
      settlement: paid ? PosSettlement.paid : PosSettlement.unpaid,
      subtotalMinor: 3200,
      discountTotalMinor: 0,
      taxTotalMinor: 0,
      grandTotalMinor: 3200,
      createdAt: at,
      updatedAt: at,
      syncAt: at,
    ),
  );
  final store = InMemoryRecentOrdersStore();
  if (strip) await store.persist(kDemoSyncScope.key, [order]);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        posWhatsAppEnabledProvider.overrideWithValue(whatsApp),
        if (strip) ...[
          posRecentOrdersStoreProvider.overrideWithValue(store),
          orderSnapshotRepositoryProvider.overrideWithValue(
            DemoOrderSnapshotRepository(),
          ),
          posSyncPollIntervalProvider.overrideWithValue(null),
        ],
        runtimeConfigProvider.overrideWithValue(
          RuntimeConfig.test(isDemoMode: demo),
        ),
        orderDetailRepositoryProvider.overrideWithValue(_Details(state)),
        onlineOrderInboxRepositoryProvider.overrideWithValue(repo),
        onlineOrderInboxIdentityProvider.overrideWith(
          (ref) => identity == null ? 'cashier' : ref.watch(identity),
        ),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        supportedLocales: kSupportedLocales,
        localizationsDelegates: restoflowLocalizationsDelegates,
        home: Scaffold(
          body: strip
              ? const OpenOrdersStrip()
              : SizedBox(
                  width: 360,
                  child: OrderDetailPreview(
                    order: order,
                    actions: PosOrderActions(
                      canPay: !paid,
                      canDiscount: false,
                      canFullComp: false,
                      canVoid: false,
                      canMoveTable: false,
                      canOpenReceipt: false,
                      pendingKind: cancelling
                          ? PosPendingKind.cancellation
                          : null,
                    ),
                  ),
                ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  final panel = find.byKey(const Key('preview-web-pickup'));
  final advance = find.byKey(const Key('preview-pickup-advance'));
  final confirm = find.byKey(const Key('preview-pickup-confirm'));

  testWidgets('pickup draft waits for the acknowledged ready status', (
    t,
  ) async {
    final r = _Orders()..gate = Completer();
    await _pump(t, r, whatsApp: true);
    final sheet = find.byKey(const Key('pos-contact-sheet'));
    final combined = find.byKey(const Key('preview-pickup-confirm-whatsapp'));
    final contact = find.byKey(const Key('preview-pickup-whatsapp'));
    expect(contact, findsNothing);
    await t.tap(advance);
    await t.pumpAndSettle();
    await t.ensureVisible(combined);
    await t.tap(combined);
    await t.pump();
    expect(sheet, findsNothing);
    r.gate!.complete();
    await t.pumpAndSettle();
    expect(r.writes, ['ready']);
    expect(sheet, findsOneWidget);
    Navigator.of(t.element(sheet)).pop();
    await t.pumpAndSettle();
    expect(contact, findsOneWidget);
    await t.ensureVisible(advance);
    await t.tap(advance);
    await t.pumpAndSettle();
    expect(confirm, findsOneWidget);
    expect(combined, findsNothing);
    expect(contact, findsNothing);
    expect(r.writes, ['ready']);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets(
    'the home strip shows web preparation until handoff, without closing an unpaid order',
    (t) async {
      final r = _Orders();
      await _pump(t, r, locale: 'ar', demo: true, strip: true);
      final card = find.byKey(const Key('open-strip-order-$_code'));
      final l = AppLocalizations.of(t.element(card));
      expect(find.text(l.posOrdersStatusPreparing), findsOneWidget);
      expect(find.text(l.posOrdersStatusPickedUp), findsNothing);
      r.phase = 'ready';
      await t.pump(const Duration(seconds: 13));
      await t.pumpAndSettle();
      expect(find.text(l.posOrdersStatusReady), findsOneWidget);
      r.phase = 'picked_up';
      await t.pump(const Duration(seconds: 13));
      await t.pumpAndSettle();
      expect(card, findsOneWidget);
      expect(find.text(l.posOrdersStatusPickedUp), findsOneWidget);
      expect(r.writes, isEmpty);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'open website pickup requires confirmation, preserves payment, and notices kitchen readiness',
    (t) async {
      final r = _Orders();
      await _pump(t, r, locale: 'ar');
      expect(find.text('جاهز للاستلام'), findsOneWidget);
      final l = AppLocalizations.of(t.element(panel));
      expect(find.text(l.posOrdersStatusPickedUp), findsNothing);
      expect(find.text(l.posOrdersStatusPreparing), findsOneWidget);
      expect(find.textContaining('Test pickup'), findsOneWidget);
      expect(find.byKey(const Key('preview-pay-$_code')), findsOneWidget);
      await t.tap(advance);
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('preview-pickup-cancel')));
      await t.pumpAndSettle();
      expect(r.writes, isEmpty);
      await t.tap(advance);
      await t.pumpAndSettle();
      r.phase = 'ready';
      await t.pump(const Duration(seconds: 13));
      await t.pumpAndSettle();
      expect(confirm, findsNothing);
      expect(find.text('استلمه الزبون'), findsOneWidget);
      expect(find.text(l.posOrdersStatusReady), findsOneWidget);
      expect(find.byKey(const Key('preview-pay-$_code')), findsOneWidget);
      expect(r.writes, isEmpty);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a paid pickup is actionable once per explicit step and disappears after collection',
    (t) async {
      final r = _Orders()..gate = Completer();
      await _pump(t, r, paid: true);
      expect(panel, findsOneWidget);
      await t.tap(advance);
      await t.pumpAndSettle();
      expect(r.writes, isEmpty);
      await t.tap(confirm);
      await t.tap(confirm);
      await t.pump();
      expect(r.writes, ['ready']);
      r.gate!.complete();
      await t.pumpAndSettle();
      expect(find.text('Collected by customer'), findsOneWidget);
      await t.tap(advance);
      await t.pumpAndSettle();
      await t.tap(confirm);
      await t.pumpAndSettle();
      expect(panel, findsNothing);
      expect(r.writes, ['ready', 'picked_up']);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a manual takeaway sharing a short number with a web order has no pickup action',
    (t) async {
      final r = _Orders()..id = _otherId;
      await _pump(t, r);
      expect(r.reads, 1);
      expect(panel, findsNothing);
      expect(r.writes, isEmpty);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets('a delivery in the queue cannot become a pickup', (t) async {
    final r = _Orders()..delivery = true;
    await _pump(t, r);
    expect(panel, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  for (final testCase in ['local', 'cancelled', 'voided', 'cancelling']) {
    testWidgets('skip pickup reads for $testCase rows', (t) async {
      final r = _Orders();
      await _pump(
        t,
        r,
        demo: testCase == 'local',
        status: testCase == 'voided' || testCase == 'cancelled'
            ? testCase
            : null,
        cancelling: testCase == 'cancelling',
      );
      expect(panel, findsNothing);
      expect(r.reads, 0);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('leaving the PIN session discards an unconfirmed pickup', (
    t,
  ) async {
    final identity = StateProvider<String?>((_) => 'first');
    final r = _Orders();
    await _pump(t, r, locale: 'he', identity: identity);
    final c = ProviderScope.containerOf(t.element(panel), listen: false);
    await t.tap(advance);
    await t.pumpAndSettle();
    expect(confirm, findsOneWidget);
    c.read(identity.notifier).state = null;
    await t.pumpAndSettle();
    expect(panel, findsNothing);
    c.read(identity.notifier).state = 'second';
    await t.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(confirm, findsNothing);
    expect(r.writes, isEmpty);
    await t.pumpWidget(const SizedBox());
  });
}
