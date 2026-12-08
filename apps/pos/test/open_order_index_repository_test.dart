import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_pos/src/data/order_snapshot_repository.dart';

class _Transport implements SyncRpcTransport {
  Object? response;
  final calls = <(String, Map<String, dynamic>)>[];

  @override
  Future<Object?> invoke(String name, Map<String, dynamic> params) async {
    calls.add((name, params));
    return response;
  }
}

void main() {
  const id = '00000000-0000-0000-0000-000000000002';
  const before = '00000000-0000-0000-0000-000000000001';
  const session = SyncSession(pinSessionId: 'pin', deviceId: 'device');
  late _Transport transport;
  late RealOrderSnapshotRepository repo;

  setUp(() {
    transport = _Transport();
    repo = RealOrderSnapshotRepository(transport, session);
  });

  test(
    'index authenticates with this device and pages by order UUID',
    () async {
      transport.response = {
        'ok': true,
        'order_ids': [id],
        'has_more': true,
        'next_after_id': id,
      };
      final page = await repo.fetchOpenOrderIds(afterId: before, limit: 1);
      expect(page.orderIds, [id]);
      expect(page.hasMore, isTrue);
      expect(transport.calls.single.$1, 'pos_open_order_ids');
      expect(transport.calls.single.$2, {
        'p_pin_session_id': 'pin',
        'p_device_id': 'device',
        'p_limit': 1,
        'p_after_id': before,
      });
    },
  );

  test(
    'malformed or refused responses cannot establish an empty board',
    () async {
      for (final envelope in <Object?>[
        null,
        {'ok': false, 'error': 'invalid_session'},
        {'ok': true, 'order_ids': [], 'next_after_id': null},
        {'ok': true, 'order_ids': [], 'has_more': true, 'next_after_id': null},
        {
          'ok': true,
          'order_ids': [id],
          'has_more': true,
          'next_after_id': before,
        },
        {
          'ok': true,
          'order_ids': ['invalid'],
          'has_more': false,
          'next_after_id': null,
        },
      ]) {
        transport.response = envelope;
        await expectLater(
          repo.fetchOpenOrderIds(),
          throwsA(isA<PosSnapshotException>()),
        );
      }
      transport.response = {'ok': true, 'orders': []};
      await expectLater(
        repo.fetchOrders([id]),
        throwsA(isA<PosSnapshotException>()),
      );
    },
  );

  test(
    '100 targeted snapshots request the full batch outside the window',
    () async {
      transport.response = {'ok': true, 'orders': [], 'has_more': false};
      final ids = List.generate(
        100,
        (i) => '00000000-0000-0000-0000-${i.toString().padLeft(12, '0')}',
      );
      await repo.fetchOrders(ids);
      expect(transport.calls.single.$1, 'pos_order_snapshots');
      expect(transport.calls.single.$2, {
        'p_pin_session_id': 'pin',
        'p_device_id': 'device',
        'p_order_ids': ids,
        'p_limit': 100,
      });
    },
  );
}
