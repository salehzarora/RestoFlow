import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/data/order_detail_repository.dart';
import 'package:restoflow_pos/src/data/pos_contact.dart';
import 'package:restoflow_pos/src/state/pos_contact.dart';
import 'package:restoflow_pos/src/state/pos_customer_suggestions.dart';
import 'package:restoflow_pos/src/state/pos_printer_assignments.dart';
import 'package:restoflow_pos/src/widgets/pos_contact.dart';

const id = '11111111-2222-4333-8444-555555555555';

class _Details implements OrderDetailRepository {
  String status = 'preparing';
  String type = 'takeaway';
  int? deliveryFeeMinor;
  String? phone = '0500000000';
  String actual = id;
  @override
  Future<PosOrderDetail> fetch(String orderId) async => PosOrderDetail(
    orderId: actual,
    orderCode: '#123456',
    status: status,
    orderType: type,
    deliveryFeeMinor: deliveryFeeMinor,
    revision: 1,
    currencyCode: 'ILS',
    subtotalMinor: 700,
    discountTotalMinor: 0,
    taxTotalMinor: 0,
    grandTotalMinor: 700,
    items: const [],
    rounds: const [],
    customerName: 'عمر',
    customerPhone: phone,
  );
}

class _Web extends UnavailableOnlineOrderInboxRepository
    implements FulfillmentRepository {
  String phase = 'ready';
  bool delivery = false;
  String order = id;
  @override
  Future<void> advanceAccepted(FulfillmentOrder order) =>
      throw StateError('A draft cannot advance an order');
  @override
  Future<List<FulfillmentOrder>> acceptedOrders() async =>
      FulfillmentOrder.decodeQueue({
        'ok': true,
        'server_now': '2026-12-12T11:00:00Z',
        'orders': [
          {
            'order_id': order,
            'customer_name': 'test',
            'order_number': '#123456',
            'payment_status': 'paid',
            'grand_total_minor': 700,
            'accepted_at': '2026-12-12T10:48:00Z',
            'phase': phase,
            'fulfillment': delivery ? 'delivery' : 'pickup',
            if (phase == 'out_for_delivery')
              'reminder_until': '2026-12-12T11:04:00Z',
          },
        ],
      });
}

class _Demo {
  final _Details details = _Details();
  final _Web web = _Web();
  final scope = StateProvider<String?>((ref) => 'first');
  final calls = <(ContactAction, String, String)>[];
  bool enabled = true, manual = true, appAvailable = true;
  String language = 'ar';
  String custom = '';
  String courier = '';
  bool fail = false;
  Completer<void>? pending;
  Widget app({
    ContactNotice notice = ContactNotice.general,
    String locale = 'ar',
    bool direct = false,
  }) => ProviderScope(
    overrides: [
      posCustomerSuggestionsScopeProvider.overrideWith(
        (ref) => ref.watch(scope),
      ),
      posRestaurantNameProvider.overrideWithValue('Maps Burger'),
      onlineOrderInboxRepositoryProvider.overrideWithValue(web),
      orderDetailRepositoryProvider.overrideWithValue(details),
      contactSettingsReaderProvider.overrideWithValue((orderId) async {
        if (fail) throw StateError('offline');
        await pending?.future;
        return PosContactSettings(
          enabled: enabled,
          language: language,
          general: '',
          ready: custom,
          dispatched: courier,
          manualPickup: manual,
        );
      }),
      posContactLauncherProvider.overrideWithValue((action, phone, text) async {
        calls.add((action, phone, text));
        return appAvailable;
      }),
    ],
    child: MaterialApp(
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      locale: Locale(locale),
      home: Scaffold(
        body: Consumer(
          builder: (context, ref, _) => TextButton(
            onPressed: () => showPosContact(
              context,
              ref,
              phone: '0520000000',
              customer: 'Other',
              orderId: direct ? null : id,
              orderCode: '#WRONG',
              manualPickup: !direct && notice == ContactNotice.general,
              notice: notice,
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _open(
  WidgetTester t,
  _Demo demo, {
  ContactNotice notice = ContactNotice.general,
  String locale = 'ar',
  bool direct = false,
}) async {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await t.pumpWidget(demo.app(notice: notice, locale: locale, direct: direct));
  await t.tap(find.text('Open'));
  await t.pumpAndSettle();
  expect(find.byKey(const Key('pos-contact-sheet')), findsOneWidget);
  expect(demo.calls, isEmpty);
}

Future<void> _tap(WidgetTester t, String key) async {
  final item = find.byKey(Key(key));
  await t.ensureVisible(item);
  await t.pumpAndSettle();
  await t.tap(item);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('platform requests target only the app chosen by the cashier', (
    t,
  ) async {
    const channel = MethodChannel('restoflow.pos/customer_contact');
    final messenger = t.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return false;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final launch = container.read(posContactLauncherProvider);
    const phone = '+972500000000';
    const text = '🍔 #123 & عمر';
    for (final (action, method) in [
      (ContactAction.whatsApp, 'whatsApp'),
      (ContactAction.whatsAppBusiness, 'whatsAppBusiness'),
      (ContactAction.dial, 'dial'),
    ]) {
      calls.clear();
      expect(await launch(action, phone, text), isFalse);
      expect(calls.single.method, method);
      expect(calls.single.arguments, {
        'phone': phone,
        if (action != ContactAction.dial) 'message': text,
      });
    }
    calls.clear();
    expect(await launch(ContactAction.whatsAppBusiness, '123', text), isFalse);
    expect(calls, isEmpty);
  });
  test('local and international phones retain their subscriber digits', () {
    for (final input in [
      '٠٥٠ ٠٠٠-٠٠٠٠',
      '۰۵۰۰۰۰۰۰۰۰',
      '+972 (50) 000-0000',
      '00972500000000',
      '972500000000',
    ]) {
      expect(posContactPhone(input), '+972500000000');
    }
    expect(posContactPhone('+970 59-000-0000'), '+970590000000');
    expect(posContactPhone('+1 202 555 0101'), '+12025550101');
    for (final raw in [
      null,
      '',
      '12345',
      '050-000-000',
      '05+00000000',
      '+9720500000000',
      '+1123456789012345',
      '0500000000?text=a',
      '0500000000#',
      '++123456789',
    ]) {
      expect(posContactPhone(raw), isNull);
    }
  });
  test(
    'settings never cross branches; no trial defaults on disable, bad data or permission error',
    () {
      const raw = {
        'branch_id': 'a',
        'manual_pickup': false,
        'enabled': false,
        'language': 'he',
        'contact_template': '',
        'ready_template': '',
        'dispatched_template': '',
      };
      expect(PosContactSettings.decode(raw, 'b'), isNull);
      expect(PosContactSettings.decode(raw, 'a')!.enabled, isFalse);
      expect(
        PosContactSettings.decode({...raw, 'ready_template': '{address}'}, 'a'),
        isNull,
      );
      const missing = SyncTransportException(
        SyncTransportErrorKind.unknown,
        code: 'PGRST202',
      );
      expect(contactPreviewDefaults(missing, trial: false), isNull);
      expect(
        contactPreviewDefaults(missing, trial: true)!.preMigration,
        isTrue,
      );
      expect(
        contactPreviewDefaults(
          const SyncTransportException(
            SyncTransportErrorKind.unknown,
            code: '42501',
          ),
          trial: true,
        ),
        isNull,
      );
      expect(
        contactPreviewDefaults(TimeoutException('offline'), trial: true),
        isNull,
      );
    },
  );
  test('render one pass with no variables or injected lines from a name', () {
    expect(validPosContactTemplate('{order} {customer} {restaurant}'), isTrue);
    expect(validPosContactTemplate('{address}'), isFalse);
    expect(validPosContactTemplate('x' * 501), isFalse);
    expect(validPosContactTemplate('📦' * 500), isTrue);
    expect(
      renderPosContactTemplate(
        '{customer} {order}',
        customer: '{restaurant}\nX',
        restaurant: 'R',
        order: '#5',
      ),
      'restaurant X #5',
    );
  });
  for (final lang in ['ar', 'he', 'en']) {
    testWidgets(
      'Business receives the reviewed draft only after a tap - $lang',
      (t) async {
        final d = _Demo()
          ..manual = false
          ..language = lang
          ..custom = '🍔 {restaurant} & {customer} {order}';
        await _open(t, d, locale: lang, notice: ContactNotice.ready);
        final business = find.byKey(const Key('pos-contact-whatsapp-business'));
        final regular = find.byKey(const Key('pos-contact-whatsapp'));
        expect(t.getTopLeft(business).dy, t.getTopLeft(regular).dy);
        expect(
          find.text(lang == 'ar' ? 'واتساب الأعمال' : 'WhatsApp Business'),
          findsOneWidget,
        );
        await _tap(t, 'pos-contact-whatsapp-business');
        expect(d.calls.single, (
          ContactAction.whatsAppBusiness,
          '+972500000000',
          '🍔 Maps Burger & عمر #123456',
        ));
        expect(t.takeException(), isNull);
      },
    );
    testWidgets(
      'explicit manual ready draft reads scoped order not stale popup fields - $lang',
      (t) async {
        t.view.physicalSize = const Size(360, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final d = _Demo()..language = lang;
        await _open(t, d, locale: lang);
        await _tap(t, 'pos-contact-ready');
        expect(d.calls, isEmpty);
        await _tap(t, 'pos-contact-whatsapp');
        expect(d.calls.single, (
          ContactAction.whatsApp,
          '+972500000000',
          renderPosContactTemplate(
            defaultPosContactTemplate(PosContactMessage.ready, lang),
            customer: 'عمر',
            restaurant: 'Maps Burger',
            order: '#123456',
          ),
        ));
        expect(t.takeException(), isNull);
      },
    );
  }
  for (final action in [
    ContactAction.whatsApp,
    ContactAction.whatsAppBusiness,
  ]) {
    testWidgets('manual courier uses reviewed branch template on $action', (
      t,
    ) async {
      final d = _Demo()
        ..courier = 'من {restaurant} إلى {customer}، طلب {order} بالطريق 🛵';
      const expected = 'من Maps Burger إلى عمر، طلب #123456 بالطريق 🛵';
      await _open(t, d);
      expect(find.text('خرج مع الموصّل'), findsOneWidget);
      expect(find.text(expected), findsNothing);
      await _tap(t, 'pos-contact-dispatched');
      expect(find.text(expected), findsOneWidget);
      expect(find.textContaining('حالة الطلب والدفع'), findsOneWidget);
      await _tap(t, 'pos-contact-ready');
      expect(find.text(expected), findsNothing);
      await _tap(t, 'pos-contact-general');
      expect(find.textContaining('بنتواصل معك'), findsOneWidget);
      await _tap(t, 'pos-contact-dispatched');
      expect(d.calls, isEmpty);
      await _tap(
        t,
        action == ContactAction.whatsApp
            ? 'pos-contact-whatsapp'
            : 'pos-contact-whatsapp-business',
      );
      expect(d.calls.single, (action, '+972500000000', expected));
      expect(d.details.status, 'preparing');
      expect(d.web.phase, 'ready');
    });
  }
  testWidgets(
    'changed dispatch template requires fresh review and explicit choice',
    (t) async {
      final d = _Demo()..courier = 'قديم {order}';
      await _open(t, d);
      await _tap(t, 'pos-contact-dispatched');
      expect(find.text('قديم #123456'), findsOneWidget);
      d.courier = 'جديد {order}';
      await _tap(t, 'pos-contact-whatsapp');
      expect(d.calls, isEmpty);
      expect(find.text('قديم #123456'), findsNothing);
      expect(find.textContaining('تغيّرت التفاصيل'), findsOneWidget);
      await _tap(t, 'pos-contact-dispatched');
      expect(find.text('جديد #123456'), findsOneWidget);
      await _tap(t, 'pos-contact-whatsapp');
      expect(d.calls.single.$3, 'جديد #123456');
    },
  );
  for (final reason in [
    'web',
    'free delivery',
    'closed',
    'dine in',
    'disabled',
    'directory',
  ]) {
    testWidgets('no manual courier choice for $reason', (t) async {
      final d = _Demo();
      if (reason == 'web') d.manual = false;
      if (reason == 'free delivery') d.details.deliveryFeeMinor = 0;
      if (reason == 'closed') d.details.status = 'closed';
      if (reason == 'dine in') d.details.type = 'dine_in';
      if (reason == 'disabled') d.enabled = false;
      await _open(t, d, direct: reason == 'directory');
      expect(find.byKey(const Key('pos-contact-dispatched')), findsNothing);
      expect(d.calls, isEmpty);
    });
  }
  testWidgets(
    'lost manual eligibility cannot turn a draft into a web handoff',
    (t) async {
      final d = _Demo();
      await _open(t, d);
      await _tap(t, 'pos-contact-dispatched');
      d.manual = false;
      await _tap(t, 'pos-contact-whatsapp-business');
      expect(d.calls, isEmpty);
      expect(find.byKey(const Key('pos-contact-dispatched')), findsNothing);
    },
  );
  testWidgets('custom owner template, changed phone forces second review', (
    t,
  ) async {
    final d = _Demo()
      ..manual = false
      ..custom = '🍔 {restaurant} & {customer} {order}';
    await _open(t, d, notice: ContactNotice.ready);
    d.details.phone = '0520000000';
    await _tap(t, 'pos-contact-whatsapp');
    expect(d.calls, isEmpty);
    expect(find.text('0520000000'), findsOneWidget);
    await _tap(t, 'pos-contact-whatsapp');
    expect(d.calls.single.$3, '🍔 Maps Burger & عمر #123456');
  });
  testWidgets(
    'queue entry must still be ready; no chat on other order or stale state',
    (t) async {
      final d = _Demo()..manual = false;
      await _open(t, d, notice: ContactNotice.ready);
      d.web.phase = 'preparing';
      await _tap(t, 'pos-contact-whatsapp');
      expect(d.calls, isEmpty);
      expect(find.byKey(const Key('pos-contact-whatsapp')), findsNothing);
    },
  );
  testWidgets('dispatched draft only from an actual delivery reminder', (
    t,
  ) async {
    final d = _Demo()..manual = false;
    d.web
      ..delivery = true
      ..phase = 'out_for_delivery';
    await _open(t, d, notice: ContactNotice.dispatched);
    await _tap(t, 'pos-contact-whatsapp');
    expect(d.calls.single.$3, contains('الموصّل'));
  });
  testWidgets('cashier can dial a contact without passing message data', (
    t,
  ) async {
    final d = _Demo()..enabled = false;
    await _open(t, d, direct: true);
    expect(find.byKey(const Key('pos-contact-whatsapp')), findsNothing);
    expect(
      find.byKey(const Key('pos-contact-whatsapp-business')),
      findsNothing,
    );
    await _tap(t, 'pos-contact-dial');
    expect(d.calls.single, (ContactAction.dial, '+972520000000', ''));
  });
  testWidgets(
    'directory opens a blank chat and an unavailable app keeps the sheet visible',
    (t) async {
      final d = _Demo()..appAvailable = false;
      await _open(t, d, direct: true);
      await _tap(t, 'pos-contact-whatsapp');
      expect(d.calls.single, (ContactAction.whatsApp, '+972520000000', ''));
      expect(find.byKey(const Key('pos-contact-sheet')), findsOneWidget);
      expect(find.textContaining('تعذّر فتح واتساب'), findsOneWidget);
    },
  );
  testWidgets(
    'unavailable Business keeps draft for explicit retry in regular WhatsApp',
    (t) async {
      final d = _Demo()..appAvailable = false;
      await _open(t, d);
      await _tap(t, 'pos-contact-ready');
      await _tap(t, 'pos-contact-whatsapp-business');
      final attempt = d.calls.single;
      expect(attempt.$1, ContactAction.whatsAppBusiness);
      expect(attempt.$3, contains('جاهز للاستلام'));
      expect(find.textContaining('تعذّر فتح واتساب الأعمال'), findsOneWidget);
      expect(find.text(attempt.$3), findsOneWidget);
      d.appAvailable = true;
      await _tap(t, 'pos-contact-whatsapp');
      expect(d.calls.last, (ContactAction.whatsApp, attempt.$2, attempt.$3));
      expect(d.calls, hasLength(2));
    },
  );
  testWidgets(
    'business rechecks changed details and accepts no stale ready draft',
    (t) async {
      final d = _Demo()..manual = false;
      await _open(t, d, notice: ContactNotice.ready);
      d.details.phone = '0520000000';
      await _tap(t, 'pos-contact-whatsapp-business');
      expect(d.calls, isEmpty);
      expect(find.text('0520000000'), findsOneWidget);
      d.web.phase = 'preparing';
      await _tap(t, 'pos-contact-whatsapp-business');
      expect(d.calls, isEmpty);
      expect(
        find.byKey(const Key('pos-contact-whatsapp-business')),
        findsNothing,
      );
    },
  );
  for (final condition in [
    'cancelled',
    'offline',
    'branch',
    'order',
    'disabled',
    'phone',
  ]) {
    testWidgets('no handoff on $condition', (t) async {
      final d = _Demo();
      await _open(t, d);
      if (condition == 'cancelled') d.details.status = 'cancelled';
      if (condition == 'offline') d.fail = true;
      if (condition == 'order') d.details.actual = 'other';
      if (condition == 'phone') d.details.phone = null;
      if (condition == 'disabled') d.enabled = false;
      if (condition == 'branch') {
        final c = ProviderScope.containerOf(
          t.element(find.text('Open')),
          listen: false,
        );
        d.pending = Completer<void>();
        await t.tap(find.byKey(const Key('pos-contact-whatsapp')));
        await t.pump();
        c.read(d.scope.notifier).state = 'second';
        await t.pump();
        d.pending!.complete();
        await t.pumpAndSettle();
      } else {
        await _tap(t, 'pos-contact-whatsapp');
      }
      expect(d.calls, isEmpty);
      expect(find.byKey(const Key('pos-contact-whatsapp')), findsNothing);
      expect(
        find.byKey(const Key('pos-contact-whatsapp-business')),
        findsNothing,
      );
    });
  }
}
