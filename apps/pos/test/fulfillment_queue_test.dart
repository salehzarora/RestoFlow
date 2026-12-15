import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/data/pos_contact.dart' show ContactPreview;
import 'package:restoflow_pos/src/state/pos_contact.dart'
    show ContactRequest, posContactLauncherProvider, posContactLoaderProvider;
import 'package:restoflow_pos/src/widgets/fulfillment_queue.dart';
import 'package:restoflow_pos/src/widgets/pos_contact.dart';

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
  final drafts = <ContactRequest>[];
  int launches = 0;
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

Widget _app(_Repo repo, [String language = 'en', bool whatsApp = false]) =>
    ProviderScope(
      overrides: [
        posWhatsAppEnabledProvider.overrideWithValue(whatsApp),
        posContactLoaderProvider.overrideWithValue((request) async {
          repo.drafts.add(request);
          return ContactPreview(
            phone: '+972520000001',
            customer: repo.name,
            enabled: true,
            message: 'Preview: ${request.notice.name}',
          );
        }),
        posContactLauncherProvider.overrideWithValue((_, _, _) async {
          repo.launches++;
          return true;
        }),
      ],
      child: MaterialApp(
        locale: Locale(language),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: Scaffold(body: FulfillmentQueue(repository: repo)),
      ),
    );

void main() {
  final action = find.byKey(const ValueKey('advance-$_id'));
  final combined = find.byKey(const ValueKey('confirm-whatsapp-$_id'));
  final contact = find.byKey(const ValueKey('whatsapp-$_id'));
  final sheet = find.byKey(const Key('pos-contact-sheet'));

  for (final delivery in [false, true]) {
    testWidgets(
      'one confirmed ${delivery ? 'dispatch' : 'pickup'} opens a draft, reopening never rewrites',
      (t) async {
        final r = _Repo(delivery ? 'ready' : 'preparing', delivery: delivery);
        await t.pumpWidget(_app(r, delivery ? 'he' : 'ar', true));
        await t.pumpAndSettle();
        expect(contact, findsNothing);
        expect(combined, findsNothing);
        await t.tap(action);
        await t.pumpAndSettle();
        expect(r.writes, 0);
        r.read = Completer();
        await t.tap(combined);
        await t.tap(combined);
        await t.pump();
        expect(sheet, findsNothing);
        r.read!.complete(_decode([_row(r.phase, delivery: delivery)]));
        r.read = null;
        await t.pumpAndSettle();
        expect(r.writes, 1);
        expect(r.phase, delivery ? 'out_for_delivery' : 'ready');
        expect(sheet, findsOneWidget);
        final draft = r.drafts.single;
        expect(draft.orderId, _id);
        expect(draft.phone, isNull);
        expect(draft.customer, isNull);
        expect(
          draft.notice,
          delivery ? ContactNotice.dispatched : ContactNotice.ready,
        );
        expect(r.launches, 0);
        Navigator.of(t.element(sheet)).pop();
        await t.pumpAndSettle();
        await t.pump(const Duration(seconds: 13));
        await t.pumpAndSettle();
        expect(sheet, findsNothing);
        await t.tap(contact);
        await t.pumpAndSettle();
        expect(sheet, findsOneWidget);
        expect(r.drafts, [draft, draft]);
        expect(r.launches, 0);
        expect(r.writes, 1);
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets('a lost reply or later poll cannot open a draft', (t) async {
    final r = _Repo('preparing')..lostReply = true;
    await t.pumpWidget(_app(r, 'en', true));
    await t.pumpAndSettle();
    await t.tap(action);
    await t.pumpAndSettle();
    await t.tap(combined);
    await t.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(contact, findsNothing);
    await t.pump(const Duration(seconds: 13));
    await t.pumpAndSettle();
    expect(contact, findsOneWidget);
    expect(sheet, findsNothing);
    expect(r.writes, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a draft never opens over a different active dialog', (t) async {
    final r = _Repo('preparing');
    await t.pumpWidget(_app(r, 'en', true));
    await t.pumpAndSettle();
    await t.tap(action);
    await t.pumpAndSettle();
    r.read = Completer();
    await t.tap(combined);
    await t.pump();
    unawaited(
      showDialog<void>(
        context: t.element(action),
        builder: (_) => const AlertDialog(title: Text('Other task')),
      ),
    );
    await t.pump();
    r.read!.complete(_decode([_row('ready')]));
    await t.pumpAndSettle();
    expect(find.text('Other task'), findsOneWidget);
    expect(sheet, findsNothing);
    expect(r.writes, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a changed cashier discards a delayed draft request', (t) async {
    final r = _Repo('preparing');
    await t.pumpWidget(_app(r, 'en', true));
    await t.pumpAndSettle();
    await t.tap(action);
    await t.pumpAndSettle();
    r.read = Completer();
    await t.tap(combined);
    await t.pump();
    expect(sheet, findsNothing);
    await t.pumpWidget(_app(_Repo('ready', name: 'New cashier'), 'en', true));
    await t.pump();
    r.read!.complete(_decode([_row('ready')]));
    await t.pumpAndSettle();
    expect(find.text('New cashier'), findsOneWidget);
    expect(sheet, findsNothing);
    expect(r.writes, 1);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('preparing a delivery cannot send a pickup notice', (t) async {
    final r = _Repo('preparing', delivery: true);
    await t.pumpWidget(_app(r, 'en', true));
    await t.pumpAndSettle();
    await t.tap(action);
    await t.pumpAndSettle();
    expect(combined, findsNothing);
    await t.tap(action);
    await t.pumpAndSettle();
    expect(r.phase, 'ready');
    expect(contact, findsNothing);
    expect(sheet, findsNothing);
    await t.pumpWidget(const SizedBox());
  });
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
      expect(combined, findsNothing);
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
