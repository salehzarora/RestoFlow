import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/online_orders/cashier_shift_ring_repository.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:supabase/supabase.dart';

void main() {
  test(
    'an AAL1 owner with an enrolled factor reads and saves only through the branch RPCs',
    () async {
      const owner = 'synthetic-owner';
      const createdAt = '2026-01-01T00:00:00Z';
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final requests = <String>[];
      final payloads = <Map<String, dynamic>>[];
      server.listen((request) async {
        requests.add('${request.method} ${request.uri.path}');
        request.response.headers.contentType = ContentType.json;
        final read = request.uri.path == '/rest/v1/rpc/get_pos_branch_ring';
        final save = request.uri.path == '/rest/v1/rpc/set_pos_branch_ring';
        if (request.method == 'POST' && (read || save)) {
          final args =
              jsonDecode(await utf8.decoder.bind(request).join())
                  as Map<String, dynamic>;
          payloads.add(args);
          request.response.write(
            jsonEncode({
              'ok': true,
              'mode': save ? args['p_mode'] : 'temporary',
              'configured': save,
              'revision': save ? 'synthetic-revision' : null,
              'enabled': false,
              'policy_enabled': false,
              'cap_minutes': null,
            }),
          );
        } else {
          request.response.statusCode = HttpStatus.badRequest;
          request.response.write(
            jsonEncode({'message': 'Unexpected test request'}),
          );
        }
        await request.response.close();
      });

      final client = SupabaseClient(
        'http://${server.address.address}:${server.port}',
        'test-anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(client.dispose);
      final claims = base64Url
          .encode(
            utf8.encode(
              jsonEncode({
                'sub': owner,
                'aal': 'aal1',
                'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600,
              }),
            ),
          )
          .replaceAll('=', '');
      await client.auth.recoverSession(
        jsonEncode({
          'access_token': 'test.$claims.test',
          'refresh_token': 'test-refresh',
          'token_type': 'bearer',
          'user': {
            'id': owner,
            'factors': [
              {
                'id': 'owner-app',
                'factor_type': 'totp',
                'status': 'verified',
                'created_at': createdAt,
                'updated_at': createdAt,
              },
            ],
          },
        }),
      );
      final events = <AuthChangeEvent>[];
      final subscription = client.auth.onAuthStateChange.listen(
        (state) => events.add(state.event),
      );
      addTearDown(subscription.cancel);
      await Future<void>.delayed(Duration.zero);
      // Ignore the initial event replayed for the restored session.
      events.clear();

      final auth = SupabaseRingOwnerAuthentication(client);
      final repo = CashierShiftRingRepository(
        SupabaseSyncRpcTransport(client),
        'synthetic-branch',
        auth,
      );
      final seen = await repo.read();
      expect(seen.mode, BranchRingMode.temporary);
      await repo.save(seen, BranchRingMode.device, null);
      expect(payloads.map((p) => p['p_branch_id']), [
        'synthetic-branch',
        'synthetic-branch',
      ]);
      expect(payloads.last['p_mode'], 'device');
      await Future<void>.delayed(Duration.zero);
      expect(requests, [
        'POST /rest/v1/rpc/get_pos_branch_ring',
        'POST /rest/v1/rpc/set_pos_branch_ring',
      ]);
      expect(events, isEmpty);
      expect(auth.subject, owner);
    },
  );
}
