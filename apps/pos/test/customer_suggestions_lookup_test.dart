import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_pos/src/data/customer_phone.dart';
import 'package:restoflow_pos/src/data/order_submission.dart';
import 'package:restoflow_pos/src/state/pos_customer_suggestions.dart';
import 'package:restoflow_pos/src/state/pos_session.dart';

class _Transport implements SyncRpcTransport {
  final calls = <Map<String, dynamic>>[];
  Object? response;

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    expect(function, 'pos_customer_directory');
    calls.add(params);
    return response;
  }
}

void main() {
  test(
    'prefixes support cashier languages and local or international numbers',
    () {
      for (final input in ['', '  ', '%_', '-']) {
        expect(posCustomerSuggestionPrefix(input, byPhone: false), isNull);
      }
      for (final input in ['س', 'א', 'M', 'مح', 'של', 'Mo']) {
        expect(posCustomerSuggestionPrefix(input, byPhone: false), input);
      }
      expect(
        posCustomerSuggestionPrefix('  محمد  مس ', byPhone: false),
        'محمد مس',
      );
      expect(posCustomerSuggestionPrefix('٠٥۰ ١', byPhone: true), '0501');
      expect(normalizeCustomerPhone('٠٥۰-١٢٣٤٥٦٧'), '050-1234567');
      final fullName = '${'س' * 79}𐐀';
      expect(posCustomerSuggestionPrefix(fullName, byPhone: false), fullName);
      expect(normalizeCustomerName('${fullName}A'), fullName);
      expect(posCustomerSuggestionPrefix('(+972) 50-', byPhone: true), '97250');
      for (final input in ['٠٥٠-', '05x03', '%1234']) {
        expect(posCustomerSuggestionPrefix(input, byPhone: true), isNull);
      }
    },
  );

  test(
    'bound read shares the directory and includes name-only matches',
    () async {
      final transport = _Transport()
        ..response = {
          'rows': [
            for (final phone in ['050-0000001', null])
              {
                'id': phone ?? 'name-only',
                'name': 'محمد مسعود',
                'phone': phone,
                'order_count': 1,
                'last_order_at': '2026-12-07T11:00:00Z',
                'revision': 1,
              },
          ],
          'next_cursor': null,
        };
      final container = ProviderContainer(
        overrides: [
          posSyncSessionProvider.overrideWithValue(
            const SyncSession(pinSessionId: 'pin', deviceId: 'device'),
          ),
          posCustomerSuggestionsScopeProvider.overrideWithValue(
            'authorized-scope',
          ),
          posAuthTransportProvider.overrideWithValue(transport),
        ],
      );
      addTearDown(container.dispose);
      final lookup = container.read(posCustomerSuggestionsLookupProvider);
      expect(await lookup('050', byPhone: true), isEmpty);
      final rows = await lookup('٠٥٠-٠', byPhone: true);
      expect(transport.calls.single['p_pin_session_id'], 'pin');
      expect(transport.calls.single['p_query'], '0500');
      expect(transport.calls.single['p_limit'], 5);
      expect(transport.calls.single.containsKey('p_restaurant_id'), isFalse);
      expect(rows.single.name, 'محمد مسعود');
      expect(rows.single.phone, '050-0000001');
      final named = await lookup('م', byPhone: false);
      expect(named.map((row) => row.phone), ['050-0000001', null]);
    },
  );

  test('unpaired or unavailable scope sends no search', () async {
    final transport = _Transport();
    final container = ProviderContainer(
      overrides: [
        posSyncSessionProvider.overrideWithValue(
          const SyncSession(pinSessionId: 'pin', deviceId: 'device'),
        ),
        posCustomerSuggestionsScopeProvider.overrideWithValue(null),
        posAuthTransportProvider.overrideWithValue(transport),
      ],
    );
    addTearDown(container.dispose);
    expect(
      await container.read(posCustomerSuggestionsLookupProvider)(
        'محمد',
        byPhone: false,
      ),
      isEmpty,
    );
    expect(transport.calls, isEmpty);
  });
}
