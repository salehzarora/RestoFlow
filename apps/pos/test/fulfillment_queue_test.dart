import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/widgets/fulfillment_queue.dart';

const _id = '11111111-2222-4333-8444-555555555555';
Map<String, Object?> _row(
  String phase, {
  bool delivery = false,
  String name = 'Test buyer',
}) => {
  'order_id': _id,
  'customer_name': name,
  'order_number': '#287',
  'payment_status': 'paid',
  'grand_total_minor': 11000,
  'accepted_at': '2026-12-12T10:58:31Z',
  'phase': phase,
  'fulfillment': delivery ? 'delivery' : 'pickup',
  if (phase == 'out_for_delivery') 'reminder_until': '2026-12-12T11:05:00Z',
};
List<FulfillmentOrder> _decode(
  List<Object> rows, [
  Duration elapsed = Duration.zero,
]) => FulfillmentOrder.decodeQueue({
  'ok': true,
  'server_now': DateTime.utc(2026, 12, 12, 11).add(elapsed).toIso8601String(),
  'orders': rows,
});

class _Repo implements FulfillmentRepository {
  _Repo(this.phase, {this.delivery = false, this.name = 'Test buyer'});
  String phase, name;
  final bool delivery;
  bool lostReply = false;
  int writes = 0;
  Duration Function()? elapsed;
  Completer<List<FulfillmentOrder>>? read;

  @override
  Future<List<FulfillmentOrder>> acceptedOrders() async =>
      read?.future ??
      Future.value(
        _decode([
          if (phase != 'picked_up') _row(phase, delivery: delivery, name: name),
        ], elapsed?.call() ?? Duration.zero),
      );

  @override
  Future<void> advanceAccepted(FulfillmentOrder order) async {
    expect(order.phase, phase);
    writes++;
    phase = order.next!;
    if (lostReply) throw TimeoutException('lost reply');
  }
}

Widget _app(_Repo repo, [String language = 'en']) => ProviderScope(
  child: MaterialApp(
    locale: Locale(language),
    localizationsDelegates: restoflowLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    home: Scaffold(body: FulfillmentQueue(repository: repo)),
  ),
);

void main() {
  final action = find.byKey(const ValueKey('advance-$_id'));
  test(
    'only compatible phases, unique IDs and a bounded server reminder are accepted',
    () {
      final row = _row('out_for_delivery', delivery: true);
      expect(
        _decode([row]).single.reminderRemaining,
        const Duration(minutes: 5),
      );
      expect(_decode([row]).single.next, isNull);
      expect(
        _decode([
          {...row, 'reminder_until': '2026-12-12T10:59:59Z'},
        ]),
        isEmpty,
      );
      for (final invalid in [
        [row, row],
        [_row('out_for_delivery')],
        [_row('delivered', delivery: true)],
        [
          {...row, 'reminder_until': '2026-12-12T11:05:01Z'},
        ],
        [
          {...row, 'reminder_until': null},
        ],
        [
          {...row, 'payment_status': 'not_chargeable'},
        ],
      ]) {
        expect(() => _decode(invalid), throwsA(isA<OnlineInboxException>()));
      }
    },
  );

  testWidgets(
    'paid pickup remains actionable until confirmed collection, no retry after lost reply',
    (t) async {
      final r = _Repo('preparing')..lostReply = true;
      await t.pumpWidget(_app(r, 'ar'));
      await t.pumpAndSettle();
      expect(find.text('جاهز للاستلام'), findsOneWidget);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(r.writes, 0);
      await t.tap(action);
      await t.pumpAndSettle();
      expect(r.writes, 1);
      expect(find.text('استلمه الزبون'), findsOneWidget);
      await t.pump(const Duration(seconds: 13));
      await t.pumpAndSettle();
      expect(r.writes, 1);
      r.lostReply = false;
      await t.tap(action);
      await t.pumpAndSettle();
      await t.tap(action);
      await t.pumpAndSettle();
      expect(r.writes, 2);
      expect(find.text(r.name), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'paid delivery leaves an orange reminder for five minutes with no delivered action',
    (t) async {
      final r = _Repo('ready', delivery: true);
      final started = t.binding.clock.now();
      r.elapsed = () => t.binding.clock.now().difference(started);
      await t.pumpWidget(_app(r));
      await t.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await t.tap(action);
        await t.pumpAndSettle();
      }
      expect(r.phase, 'out_for_delivery');
      expect(r.writes, 1);
      expect(action, findsNothing);
      expect(find.text('Delivered'), findsNothing);
      final card = t.widget<Card>(find.byKey(const ValueKey('accepted-$_id')));
      expect((card.shape! as RoundedRectangleBorder).side.color, Colors.orange);
      for (var i = 0; i < 24; i++) {
        await t.pump(const Duration(seconds: 12));
        await t.pump();
      }
      r.read = Completer();
      await t.pump(const Duration(seconds: 10));
      expect(find.text(r.name), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      expect(find.text(r.name), findsNothing);
      r.read!.complete([]);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'a delayed previous-session response cannot restore customer information',
    (t) async {
      final first = _Repo('ready')..read = Completer();
      final second = _Repo('preparing', name: 'New branch');
      await t.pumpWidget(_app(first));
      await t.pump();
      await t.pumpWidget(_app(second));
      await t.pumpAndSettle();
      first.read!.complete(_decode([_row('ready')]));
      await t.pumpAndSettle();
      expect(find.text(first.name), findsNothing);
      expect(find.text(second.name), findsOneWidget);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await t.pump();
      expect(find.text(second.name), findsNothing);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
    },
  );
}
