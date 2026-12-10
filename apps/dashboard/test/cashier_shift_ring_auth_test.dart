import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/online_orders/cashier_shift_ring_repository.dart';
import 'package:supabase/supabase.dart';

void main() {
  test(
    'reading verified TOTP factors at AAL1 preserves the owner session',
    () async {
      const owner = 'synthetic-owner';
      const createdAt = '2026-01-01T00:00:00Z';
      Map<String, String> factor(String id, String type, String status) => {
        'id': id,
        'friendly_name': id,
        'factor_type': type,
        'status': status,
        'created_at': createdAt,
        'updated_at': createdAt,
      };

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final requests = <String>[];
      server.listen((request) async {
        requests.add('${request.method} ${request.uri.path}');
        request.response.headers.contentType = ContentType.json;
        if (request.method == 'GET' && request.uri.path == '/auth/v1/user') {
          request.response.write(
            jsonEncode({
              'id': owner,
              'factors': [
                factor('owner-app', 'totp', 'verified'),
                factor('pending-app', 'totp', 'unverified'),
                factor('owner-phone', 'phone', 'verified'),
              ],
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
          'user': {'id': owner},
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
      expect(auth.elevated, isFalse);
      expect(await auth.verifiedTotpFactors(), [
        (id: 'owner-app', name: 'owner-app'),
      ]);
      await Future<void>.delayed(Duration.zero);
      expect(requests, ['GET /auth/v1/user']);
      expect(events, isEmpty);
      expect(auth.subject, owner);
    },
  );
}
