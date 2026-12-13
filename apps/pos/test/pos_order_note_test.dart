import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/demo_menu.dart';
import 'package:restoflow_pos/src/data/order_detail_repository.dart';
import 'package:restoflow_pos/src/data/order_note.dart';
import 'package:restoflow_pos/src/data/outbox_repository.dart';
import 'package:restoflow_pos/src/data/recent_order.dart';
import 'package:restoflow_pos/src/state/cart_controller.dart';
import 'package:restoflow_pos/src/state/outbox_controller.dart';
import 'package:restoflow_pos/src/widgets/order_setup_section.dart';

const _burger = DemoMenuItem(
  id: 'burger',
  name: 'Burger',
  priceMinor: 4200,
  categoryId: 'mains',
  categoryName: 'Mains',
);

const _instructions = 'تغليف الطلب في كيسين';

void main() {
  late ProviderContainer c;
  late CartController cart;
  CartViewState state() => c.read(cartControllerProvider);
  setUp(() {
    c = ProviderContainer(
      overrides: [
        outboxRepositoryProvider.overrideWithValue(
          DemoOutboxStore(delay: (_) async {}),
        ),
      ],
    );
    cart = c.read(cartControllerProvider.notifier);
    cart.addItem(_burger);
  });
  tearDown(() => c.dispose());

  test(
    'whole-order instructions survive offline submission and receipt recovery',
    () async {
      cart.updateLineNote(state().lines.single.lineId, 'No onion');
      cart.updateOrderNote('  $_instructions  ');
      final draft = CartDraftSnapshot.fromJson(cart.captureDraft().toJson());
      cart.clear();
      expect(state().orderNote, isNull);
      expect(cart.restoreDraft(draft), CartMutationResult.applied);
      expect(state().orderNote, _instructions);
      expect(state().subtotalMinor, 4200);
      final submission = await c
          .read(outboxControllerProvider.notifier)
          .submit(
            lines: state().lines,
            subtotalMinor: state().subtotalMinor,
            orderType: OrderType.takeaway,
            currencyCode: 'ILS',
            orderNote: draft.orderNote,
          );
      final payload = jsonDecode(submission.entry.payloadJson) as Map;
      expect(payload['notes'], _instructions);
      expect((payload['order_items'] as List).single['notes'], 'No onion');
      expect(payload['grand_total_minor'], 4200);

      // Both confirmation and PIN-handover paths use the captured value.
      cart.updateOrderNote('Changed during send');
      cart.submitOrder(submittedDraft: draft);
      expect(state().orderNote, isNull);
      final sent = state().submittedOrder!;
      expect(sent.orderNote, _instructions);
      expect(sent.lines.single.note, 'No onion');
      expect(cart.viewFromDraft(draft: draft).orderNote, _instructions);
      final row = PosRecentOrder(order: sent, submittedAt: DateTime.utc(2026));
      final recovered = PosRecentOrder.fromJson(row.toJson()).order!;
      expect(recovered.orderNote, _instructions);
      expect(
        recovered.copyWith(discountTotalMinor: 10).orderNote,
        _instructions,
      );
      cart.startNewOrder();
      cart.addItem(_burger);
      expect(state().orderNote, isNull);
    },
  );

  test('notes are bounded, printable, and never leak into the next cart', () {
    cart.updateOrderNote(' a\u001b\nb\u202e ');
    expect(state().orderNote, 'a b');
    expect(
      cart.updateOrderNote('x' * (posOrderNoteLimit + 1)),
      CartMutationResult.invalidDraft,
    );
    expect(state().orderNote, 'a b');
    expect(
      () => CartDraftSnapshot.fromJson({
        ...cart.captureDraft().toJson(),
        'order_note': 1,
      }),
      throwsFormatException,
    );
    cart.removeLine(state().lines.single.lineId);
    expect(state().orderNote, isNull);
    cart.addItem(_burger);
    cart.updateOrderNote('  ');
    final oldDraft = cart.captureDraft().toJson();
    expect(oldDraft, isNot(contains('order_note')));
    expect(CartDraftSnapshot.fromJson(oldDraft).orderNote, isNull);
    cart.updateOrderNote('after submit');
    cart.submitOrder(submittedDraft: CartDraftSnapshot.fromJson(oldDraft));
    expect(state().submittedOrder!.orderNote, isNull);
  });

  test('a second cashier recovers the order note from scoped order detail', () {
    PosOrderDetail? read(Map<String, Object?> extra) =>
        PosOrderDetail.fromJson({
          'order': {
            'order_id': 'test-order',
            'order_code': '#123',
            'order_type': 'takeaway',
            'status': 'served',
            'currency_code': 'ILS',
            'revision': 1,
            'subtotal_minor': 4200,
            'discount_total_minor': 0,
            'tax_total_minor': 0,
            'grand_total_minor': 4200,
            ...extra,
          },
          'items': [],
          'rounds': [],
        });
    final detail = read({'order_note': _instructions})!;
    expect(submittedOrderViewFromDetail(detail).orderNote, _instructions);
    expect(read({})!.orderNote, isNull);
    expect(read({'order_note': 42}), isNull);
  });

  for (final locale in ['ar', 'he', 'en']) {
    testWidgets(
      'cashier can enter, cancel and clear an order note in $locale',
      (tester) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: c,
            child: MaterialApp(
              locale: Locale(locale),
              theme: restoflowBaseTheme(),
              localizationsDelegates: restoflowLocalizationsDelegates,
              supportedLocales: kSupportedLocales,
              home: const Scaffold(
                body: SizedBox(
                  width: 320,
                  child: SingleChildScrollView(child: OrderSetupSection()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(String name) async {
          await tester.tap(find.byKey(Key(name)));
          await tester.pumpAndSettle();
        }

        final field = find.byKey(const Key('pos-order-note-field'));
        await tap('pos-order-note');
        await tester.enterText(field, _instructions);
        await tap('pos-order-note-save');
        expect(state().orderNote, _instructions);
        await tap('pos-order-note-preview');
        await tester.enterText(field, 'discard');
        await tap('pos-order-note-cancel');
        expect(state().orderNote, _instructions);
        await tap('pos-order-note');
        await tester.enterText(field, '');
        await tap('pos-order-note-save');
        expect(state().orderNote, isNull);
        expect(find.byKey(const Key('pos-order-note-preview')), findsNothing);
      },
    );
  }
}
