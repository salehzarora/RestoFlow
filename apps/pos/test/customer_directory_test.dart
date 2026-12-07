import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/pos_customer_directory.dart';
import 'package:restoflow_pos/src/state/pos_customer_directory_provider.dart';
import 'package:restoflow_pos/src/state/pos_customer_suggestions.dart';
import 'package:restoflow_pos/src/widgets/customer_directory_sheet.dart';

typedef _Params = Map<String, dynamic>;

class _Rpc implements SyncRpcTransport {
  _Rpc(this.handle);
  final FutureOr<Object?> Function(String, _Params) handle;
  @override
  Future<Object?> invoke(String function, _Params params) async =>
      await handle(function, params);
}

_Params _customer(
  String id,
  String name, {
  String? phone,
  int count = 2,
  int revision = 0,
}) => {
  'id': id,
  'name': name,
  'phone': phone,
  'order_count': count,
  'last_order_at': '2026-12-05T14:00:00Z',
  'revision': revision,
};
_Params _page(List<_Params> rows, {Object? cursor}) => {
  'rows': rows,
  'next_cursor': cursor,
};

final _scopeProvider = StateProvider<String?>((_) => 'test-register-a');
Future<ProviderContainer> _pump(
  WidgetTester tester,
  _Rpc rpc, {
  Locale locale = const Locale('en'),
}) async {
  final c = ProviderContainer(
    overrides: [
      posCustomerSuggestionsScopeProvider.overrideWith(
        (ref) => ref.watch(_scopeProvider),
      ),
      posCustomerDirectoryRepositoryProvider.overrideWithValue(
        PosCustomerDirectoryRepository(rpc, 'synthetic-pin'),
      ),
    ],
  );
  addTearDown(c.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: c,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: const CustomerDirectorySheet(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

void main() {
  testWidgets(
    'server rejection clears customer identity and history after a stale PIN',
    (tester) async {
      await _pump(
        tester,
        _Rpc((fn, p) {
          if (fn == 'pos_customer_directory')
            return _page([_customer('a', 'Test A')]);
          throw const SyncTransportException(
            SyncTransportErrorKind.server,
            code: '42501',
          );
        }),
      );
      await tester.tap(find.text('Test A'));
      await tester.pumpAndSettle();
      expect(find.text('Test A'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.textContaining('paired register'), findsOneWidget);
    },
  );
  testWidgets(
    'paginates customers without duplicates; history shows order-time quantities, modifiers and note',
    (tester) async {
      final calls = <String>[];
      final a = _customer('a', 'Guest A', count: 3);
      final b = _customer('b', 'Guest B', phone: '0500000000');
      await _pump(
        tester,
        _Rpc((fn, p) {
          expect(p['p_pin_session_id'], 'synthetic-pin');
          calls.add(fn);
          if (fn == 'pos_customer_directory') {
            return p['p_cursor'] == null
                ? _page([a], cursor: {'sort': 'a'})
                : _page([a, b]);
          }
          expect(fn, 'pos_customer_history');
          expect(p['p_customer_id'], 'b');
          if (p['p_cursor'] != null) return _page([]);
          return _page(
            [
              {
                'order_id': 'order-b',
                'order_code': 'TEST-101',
                'created_at': '2026-12-05T13:30:00Z',
                'status': 'completed',
                'order_type': 'takeaway',
                'grand_total_minor': 4500,
                'currency_code': 'ILS',
                'items': [
                  {
                    'name': 'Test dish',
                    'quantity': 2,
                    'note': 'Test note',
                    'modifiers': [
                      {'name': 'Test sauce', 'quantity': 3},
                    ],
                  },
                  {
                    'name': '',
                    'quantity': 1,
                    'modifiers': [
                      {'name': '', 'quantity': 1},
                    ],
                  },
                ],
              },
            ],
            cursor: {'sort': 'order-b'},
          );
        }),
      );
      expect(find.text('Orders: 3'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(find.text('Guest A'), findsOneWidget);
      await tester.tap(find.text('Guest B'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TEST-101'));
      await tester.pumpAndSettle();
      expect(find.text('Test dish'), findsOneWidget);
      expect(find.text('Unnamed item'), findsOneWidget);
      expect(find.text('Unnamed option ×1'), findsOneWidget);
      expect(find.text('×2'), findsOneWidget);
      expect(find.textContaining('Test sauce ×3'), findsOneWidget);
      expect(find.textContaining('Test note'), findsOneWidget);
      expect(find.textContaining('₪45.00'), findsOneWidget);
      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(calls.where((c) => c == 'pos_customer_history'), hasLength(2));
    },
  );

  testWidgets(
    'edits name without a phone by revision, and refreshes canonical records',
    (tester) async {
      String name = 'Test original';
      int revision = 0;
      int writes = 0;
      await _pump(
        tester,
        _Rpc((fn, p) {
          if (fn == 'pos_customer_directory')
            return _page([_customer('a', name, revision: revision)]);
          if (fn == 'pos_customer_history') return _page([]);
          expect(fn, 'pos_customer_update');
          expect(p['p_customer_id'], 'a');
          expect(p['p_expected_revision'], revision);
          expect(p['p_phone'], isNull);
          name = p['p_name'] as String;
          writes++;
          return {'ok': true, 'revision': ++revision};
        }),
      );
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit customer details'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        ' Updated test ',
      );
      await tester.enterText(find.byType(TextFormField).last, 'abc');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(writes, 0);
      expect(find.text('Enter a valid phone number'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).last, '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(writes, 1);
      expect(find.text('Updated test'), findsOneWidget);
      expect(find.text('Test original'), findsNothing);
    },
  );

  testWidgets(
    'debounced, stale searches and scope changes never expose old results',
    (tester) async {
      final pending = Completer<Object?>();
      final queries = <String>[];
      final c = await _pump(
        tester,
        _Rpc((fn, p) {
          if (fn == 'pos_customer_history') return _page([]);
          final q = p['p_query'] as String;
          queries.add(q);
          return q == 'م'
              ? pending.future
              : _page(q.isEmpty ? [] : [_customer('second', 'مطعم تجريبي')]);
        }),
        locale: const Locale('ar'),
      );
      final search = find.byType(TextField);
      await tester.enterText(search, 'م');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      await tester.enterText(search, 'مط');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 260));
      await tester.pumpAndSettle();
      expect(queries, ['', 'م', 'مط']);
      expect(find.text('مطعم تجريبي'), findsOneWidget);
      pending.complete(_page([_customer('old', 'Old data')]));
      await tester.pumpAndSettle();
      expect(find.text('Old data'), findsNothing);
      await tester.tap(find.text('مطعم تجريبي'));
      await tester.pump();
      c.read(_scopeProvider.notifier).state = null;
      await tester.pumpAndSettle();
      expect(find.text('مطعم تجريبي'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    },
  );

  testWidgets('concurrent edit retains typed values and shows conflict', (
    tester,
  ) async {
    await _pump(
      tester,
      _Rpc((fn, p) {
        if (fn == 'pos_customer_directory')
          return _page([_customer('a', 'Test A')]);
        if (fn == 'pos_customer_history') return _page([]);
        throw const SyncTransportException(
          SyncTransportErrorKind.server,
          code: '40001',
        );
      }),
    );
    await tester.tap(find.text('Test A'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit customer details'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Pending edit');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.textContaining('already belong'), findsOneWidget);
    expect(find.text('Pending edit'), findsOneWidget);
  });

  test(
    'malformed contacts or history cannot masquerade as empty records',
    () async {
      final api = PosCustomerDirectoryRepository(
        _Rpc((fn, p) {
          if (fn == 'pos_customer_directory')
            return _page([
              _customer('valid', 'Valid'),
              _customer('bad', 'Bad', phone: '123'),
            ]);
          return _page([
            {
              'order_id': 'id',
              'order_code': 'code',
              'created_at': '2026-12-05T13:30:00Z',
              'status': 'completed',
              'order_type': 'takeaway',
              'grand_total_minor': 99.3,
              'currency_code': 'ILS',
              'items': [],
            },
          ]);
        }),
        'test-pin',
      );
      await expectLater(api.search(''), throwsFormatException);
      await expectLater(api.history('valid'), throwsFormatException);
    },
  );

  test(
    'a PIN/scope switch rejects a read in flight and rejects a stale edit before dispatch',
    () async {
      final pending = Completer<Object?>();
      bool current = true;
      int calls = 0;
      final api = PosCustomerDirectoryRepository(
        _Rpc((fn, p) {
          calls++;
          return pending.future;
        }),
        'test-pin',
        isCurrent: () => current,
      );
      final read = api.search('');
      current = false;
      pending.complete(_page([_customer('a', 'Test A')]));
      await expectLater(read, throwsA(isA<SyncTransportException>()));
      await expectLater(
        api.update(
          PosDirectoryCustomer.decode(_customer('a', 'Test A')),
          'B',
          null,
        ),
        throwsA(isA<SyncTransportException>()),
      );
      expect(calls, 1);
    },
  );
}
