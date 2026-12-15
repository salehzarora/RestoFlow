import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_printing/restoflow_printing.dart' as pp;
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/data/order_detail_repository.dart';
import 'package:restoflow_pos/src/data/order_snapshot.dart';
import 'package:restoflow_pos/src/data/payment.dart';
import 'package:restoflow_pos/src/data/recent_order.dart';
import 'package:restoflow_pos/src/format/delivery_copy.dart';
import 'package:restoflow_pos/src/format/money_format.dart';
import 'package:restoflow_pos/src/print/print_bridge.dart';
import 'package:restoflow_pos/src/print/pos_kitchen_ticket_printer.dart';
import 'package:restoflow_pos/src/widgets/delivery_panel.dart';
import 'package:restoflow_pos/src/widgets/pos_contact.dart';
import 'package:restoflow_pos/src/widgets/receipt_print_preview.dart';

import 'online_order_inbox_fixtures.dart';

Map<String, Object?> _order(int fee) => {
  'order_id': canonicalId,
  'order_code': '#100',
  'order_type': 'takeaway',
  'status': 'accepted',
  'revision': 1,
  'currency_code': 'ILS',
  'fulfillment': 'delivery',
  'customer_name': 'Synthetic customer',
  'order_note': 'Sauce separately',
  'customer_phone': '00000000',
  'subtotal_minor': 10000,
  'discount_total_minor': 0,
  'tax_total_minor': 0,
  'delivery_fee_minor': fee,
  'grand_total_minor': 10000 + fee,
  'created_at': inboxNow.toIso8601String(),
  'updated_at': inboxNow.toIso8601String(),
  'sync_at': inboxNow.toIso8601String(),
};

Map<String, Object?> _detail(Map<String, Object?> order) => {
  'order': order,
  'items': [
    {
      'menu_item_name_snapshot': 'Test meal',
      'quantity': 1,
      'unit_price_minor_snapshot': 10000,
      'line_discount_minor': 0,
      'line_total_minor': 10000,
      'modifiers': [],
    },
  ],
  'rounds': [],
};

class _Repo extends FakeInboxRepository implements PosDeliveryRepository {
  String phase = 'preparing';
  String paymentStatus = 'unpaid';
  int transitions = 0;
  bool dispatchedAddress = false;
  @override
  Future<PosDeliveryDetail> getDelivery(String orderId) async =>
      PosDeliveryDetail.fromJson({
        'ok': true,
        ..._order(1000),
        'customer_phone': '+972520000001',
        'payment_status': paymentStatus,
        if (phase == 'out_for_delivery' && dispatchedAddress) ...{
          'server_now': '2026-12-12T10:00:00Z',
          'reminder_until': '2026-12-12T10:00:03Z',
        },
        'delivery': {
          'zone_name': 'Zone A',
          'address': 'Synthetic street 23',
          'instructions': 'Side gate',
          'transit_minutes': 15,
          'phase': phase,
        },
      }, orderId);
  @override
  Future<PosDeliveryDetail> advanceDelivery(
    PosDeliveryDetail current,
    String next,
  ) async {
    expect(current.delivery.phase, phase);
    transitions++;
    phase = next;
    return getDelivery(current.orderId);
  }
}

void main() {
  testWidgets(
    'phone and dispatch offer separate manual contact actions until expiry',
    (t) async {
      final repo = _Repo()
        ..phase = 'ready'
        ..dispatchedAddress = true;
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            onlineOrderInboxRepositoryProvider.overrideWithValue(repo),
            posWhatsAppEnabledProvider.overrideWithValue(true),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: restoflowLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            home: Scaffold(
              body: DeliveryPanel(
                repository: repo,
                orderId: canonicalId,
                orderCode: '#100',
                currency: 'ILS',
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final sheet = find.byKey(const Key('pos-contact-sheet'));
      final phone = find.byKey(const Key('delivery-contact-phone'));
      final contact = find.byKey(const Key('delivery-whatsapp'));
      expect(contact, findsNothing);
      await t.tap(phone);
      await t.pumpAndSettle();
      expect(sheet, findsOneWidget);
      Navigator.of(t.element(sheet)).pop();
      await t.pumpAndSettle();
      await t.tap(find.text('Out for delivery'));
      await t.pumpAndSettle();
      expect(repo.transitions, 0);
      expect(sheet, findsNothing);
      await t.tap(find.byKey(const Key('delivery-confirm-whatsapp')));
      await t.pumpAndSettle();
      expect(repo.transitions, 1);
      expect(sheet, findsOneWidget);
      Navigator.of(t.element(sheet)).pop();
      await t.pumpAndSettle();
      expect(contact, findsOneWidget);
      repo.dispatchedAddress = false;
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(contact, findsNothing);
      expect(t.widget<SelectableText>(phone).onTap, isNull);
      expect(repo.transitions, 1);
      await t.pumpWidget(const SizedBox());
    },
  );

  test(
    'driver slip groups the fee and amount to collect but keeps contact digits',
    () async {
      final labels = await AppLocalizations.delegate.load(const Locale('ar'));
      final detail = PosDeliveryDetail.fromJson({
        'ok': true,
        ..._order(110000),
        'customer_phone': '+972520000001',
        'payment_status': 'unpaid',
        'delivery': {
          'zone_name': 'Zone A',
          'address': 'Synthetic street 1234',
          'instructions': 'Side gate',
          'transit_minutes': 15,
          'phase': 'ready',
        },
      }, canonicalId);
      final slip = buildDriverHandoff(labels, detail, '#1234', 'ILS');
      expect(
        slip.lines.map((l) => l.left),
        containsAll(['0520000001', 'Synthetic street 1234']),
      );
      expect(
        slip.lines.singleWhere((l) => l.left == labels.deliveryFee).right,
        '₪1,100.00',
      );
      expect(
        slip.lines.singleWhere((l) => l.left == labels.deliveryCollect).right,
        '₪1,200.00',
      );
    },
  );

  testWidgets(
    'a dispatched driver slip expires while the order panel stays open',
    (tester) async {
      final repo = _Repo()
        ..phase = 'out_for_delivery'
        ..dispatchedAddress = true;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineOrderInboxRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: restoflowLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            home: Scaffold(
              body: DeliveryPanel(
                repository: repo,
                orderId: canonicalId,
                orderCode: '#100',
                currency: 'ILS',
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Synthetic street 23'), findsOneWidget);
      expect(find.text('Driver handoff'), findsOneWidget);
      expect(find.text('Delivered'), findsNothing);
      repo.dispatchedAddress = false;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Synthetic street 23'), findsNothing);
      expect(find.text('Driver handoff'), findsNothing);
      expect(repo.transitions, 0);
    },
  );
  test(
    '100 + 10 gives 110 on the closed bill, receipt, reprint and board; explicit zero stays visible',
    () async {
      for (final fee in [1000, 0]) {
        final raw = _order(fee);
        final detail = PosOrderDetail.fromJson(_detail(raw))!;
        final order = submittedOrderViewFromDetail(detail);
        final snapshot = PosOrderSnapshot.fromJson(raw)!;
        final row = PosRecentOrder(
          order: order,
          snapshot: snapshot,
          submittedAt: inboxNow,
        );
        final cached = PosRecentOrder.fromJson(row.toJson());
        expect(cached.order!.deliveryFeeMinor, fee);
        expect(cached.order!.grandTotalMinor, 10000 + fee);
        expect(cached.snapshot!.deliveryFeeMinor, fee);
        expect(cached.grandTotalMinor, 10000 + fee);
        final payment = CashPayment(
          paymentId: 'pay',
          orderNumber: '#100',
          deviceId: deviceId,
          localOperationId: 'operation',
          method: PaymentMethod.cash,
          status: PaymentStatus.completed,
          amountMinor: 10000 + fee,
          tenderedMinor: 10000 + fee,
          changeMinor: 0,
          currencyCode: 'ILS',
          receiptNumber: 'R-100',
          paidAt: inboxNow,
        );
        for (final code in ['ar', 'he', 'en']) {
          final l10n = await AppLocalizations.delegate.load(Locale(code));
          for (final document in [
            buildBillDocument(l10n, order, isDemo: false),
            buildReceiptDocument(l10n, order, payment, isDemo: false),
            buildReceiptDocument(l10n, cached.order!, payment, isDemo: false),
          ]) {
            final rows = receiptToEscPosDocument(
              document,
            ).lines.whereType<pp.PrintTextLine>().map((l) => l.text);
            expect(rows, contains(l10n.deliveryLabel));
            expect(rows, contains(l10n.deliveryTaxInclusive));
            expect(
              rows.where((s) => s.contains('Sauce separately')),
              hasLength(1),
            );
            expect(
              rows.where(
                (s) =>
                    s.contains(l10n.deliveryFee) &&
                    s.contains(MoneyFormatter.formatMinor(fee, 'ILS')),
              ),
              hasLength(1),
            );
            expect(
              rows.where(
                (s) =>
                    (s.contains(l10n.posReceiptOrderTotal) ||
                        s.contains(l10n.receiptAmountDueLabel)) &&
                    s.contains(MoneyFormatter.formatMinor(10000 + fee, 'ILS')),
              ),
              hasLength(1),
            );
          }
        }
        final ticket = kdsTicketViewFromSubmittedOrder(order);
        expect(ticket.orderType, 'delivery');
        expect(ticket.customerPhone, isNull);
        expect(ticket.customerName, 'Synthetic customer');
        expect(ticket.notes, 'Sauce separately');
      }
    },
  );

  test(
    'inbox rejects missing, doubled or additional tax and preserves pickup totals',
    () {
      final raw = requestJson();
      expect(OnlineOrderRequest.fromJson(raw).deliveryFeeMinor, isNull);
      raw['fulfillment'] = 'delivery';
      raw['delivery'] = {
        'zone_name': 'Zone',
        'instructions': '',
        'address': 'Street',
        'transit_minutes': 10,
        'phase': 'pending',
      };
      expect(
        () => OnlineOrderRequest.fromJson(raw),
        throwsA(isA<OnlineInboxException>()),
      );
      raw['totals']['delivery_fee_minor'] = 1000;
      raw['totals']['tax_total_minor'] = 0;
      raw['totals']['grand_total_minor'] = 3800;
      expect(OnlineOrderRequest.fromJson(raw).deliveryFeeMinor, 1000);
      expect(OnlineOrderRequest.fromJson(raw).delivery!.instructions, isNull);
      raw['totals']['grand_total_minor'] = 4800;
      expect(
        () => OnlineOrderRequest.fromJson(raw),
        throwsA(isA<OnlineInboxException>()),
      );
      raw['totals']['tax_total_minor'] = 1000;
      expect(
        () => OnlineOrderRequest.fromJson(raw),
        throwsA(isA<OnlineInboxException>()),
      );
      for (final fee in [null, -5, 1000.5, 500]) {
        final bad = {..._order(1000), 'delivery_fee_minor': fee};
        expect(PosOrderDetail.fromJson(_detail(bad)), isNull);
        expect(PosOrderSnapshot.fromJson(bad), isNull);
      }
    },
  );

  testWidgets(
    'delivery panel confirms each step, hides handoff on completion, wipes protected data on pause',
    (tester) async {
      final repo = _Repo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlineOrderInboxRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: restoflowLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            home: Scaffold(
              body: DeliveryPanel(
                repository: repo,
                orderId: canonicalId,
                orderCode: '#100',
                currency: 'ILS',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Synthetic street 23'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('Synthetic street 23'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      for (final next in ['Ready for delivery', 'Out for delivery']) {
        await tester.tap(find.text(next));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text(next), findsOneWidget);
        expect(
          find.text('Driver handoff'),
          next == 'Out for delivery' ? findsNothing : findsOneWidget,
        );
      }
      expect(repo.transitions, 2);
      expect(find.text('Delivered'), findsNothing);
      expect(find.text('Synthetic street 23'), findsNothing);
      expect(find.text('Side gate'), findsNothing);
      final l10n = await AppLocalizations.delegate.load(const Locale('en'));
      final completed = await repo.getDelivery(canonicalId);
      expect(completed.delivery.address, isEmpty);
      expect(completed.delivery.instructions, isNull);
      expect(
        () => buildDriverHandoff(l10n, completed, '#100', 'ILS'),
        throwsStateError,
      );
      repo.phase = 'ready';
      final detail = await repo.getDelivery(canonicalId);
      final driver = buildDriverHandoff(l10n, detail, '#100', 'ILS');
      expect(driver.lines.map((line) => line.left), contains('0520000001'));
      expect(detail.customerPhone, '+972520000001');
      expect(
        driver.lines.map((l) => l.left),
        contains(detail.delivery.address),
      );
      expect(
        driver.lines.singleWhere((l) => l.left == l10n.deliveryCollect).right,
        MoneyFormatter.formatMinor(11000, 'ILS'),
      );
      repo.paymentStatus = 'paid';
      final prepaid = buildDriverHandoff(
        l10n,
        await repo.getDelivery(canonicalId),
        '#100',
        'ILS',
      );
      expect(prepaid.lines.map((l) => l.left), contains(l10n.posPaidChip));
      expect(
        prepaid.lines.map((l) => l.left),
        isNot(contains(l10n.deliveryCollect)),
      );
      // A different register marks an active delivery as failed.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Synthetic street 23'), findsOneWidget);
      repo.phase = 'failed';
      await tester.pump(const Duration(seconds: 15));
      await tester.pumpAndSettle();
      expect(find.text('Synthetic street 23'), findsNothing);
      expect(find.text('Side gate'), findsNothing);
      expect(find.text('Delivery failed'), findsOneWidget);
      expect(find.text('Driver handoff'), findsNothing);
      expect(repo.transitions, 2);
    },
  );
}
