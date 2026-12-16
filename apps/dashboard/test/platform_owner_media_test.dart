import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_dashboard/src/support/owner_settings_media.dart';
import 'package:restoflow_dashboard/src/support/owner_settings_transport.dart';
import 'package:restoflow_dashboard/src/support/restaurant_support_transport.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:supabase/supabase.dart';

const _org = '11111111-1111-4111-8111-111111111111';
const _restaurant = '22222222-2222-4222-8222-222222222222';
const _selected = '33333333-3333-4333-8333-333333333333';
const _websiteBranch = '44444444-4444-4444-8444-444444444444';
const _session = '55555555-5555-4555-8555-555555555555';
const _image = '66666666-6666-4666-8666-666666666666';
const _key = '$_org/$_restaurant/logo/$_image.png';
const _video = '$_org/$_restaurant/$_image.mp4';

class _FakeApi implements SyncRpcTransport {
  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    if (function != 'platform_owner_set_edit' ||
        params['p_support_session_id'] != _session)
      return null;
    return {
      'ok': true,
      'support_session_id': _session,
      'editing': params['p_enabled'],
    };
  }
}

void main() {
  test(
    'media uses exact visit and authorized branch, uploads immutable objects only during edit',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final requests = <String>[];
      final posts = <Map>[];
      final upserts = <String?>[];
      server.listen((request) async {
        final path = request.uri.path;
        requests.add('${request.method} $path');
        request.response.headers.contentType = ContentType.json;
        if (path.startsWith('/functions/v1/')) {
          posts.add(jsonDecode(await utf8.decoder.bind(request).join()) as Map);
          request.response.write('{"ok":true}');
        } else if (path.startsWith('/storage/v1/object/sign/')) {
          posts.add(jsonDecode(await utf8.decoder.bind(request).join()) as Map);
          request.response.write('{"signedURL":"/test-only"}');
        } else {
          upserts.add(request.headers.value('x-upsert'));
          await request.drain<void>();
          request.response.write('{"Key":"test"}');
        }
        await request.response.close();
      });
      final client = SupabaseClient(
        'http://${server.address.address}:${server.port}',
        'test-anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(client.dispose);
      final api = _FakeApi();
      final access = OwnerSettingsTransport(
        scope: RestaurantSupportTransport(
          session: PlatformSupportSession(
            id: _session,
            organizationId: _org,
            organizationName: 'Fixture',
            restaurantId: _restaurant,
            reason: 'Test',
            expiresAt: DateTime.now().add(const Duration(minutes: 12)),
          ),
          branches: const {_selected: 'Selected', _websiteBranch: 'Website'},
          currency: 'ILS',
          transport: api,
        ),
        branchId: _selected,
        transport: api,
      );
      addTearDown(access.dispose);
      final edge = OwnerStorefrontInvoker(client, access);
      final logos = OwnerLogoStorage(client, access);
      final data = Uint8List.fromList([1, 2, 3]);
      const body = {
        'organization_id': _org,
        'restaurant_id': _restaurant,
        'slot': 'hero',
      };
      expect((await edge.invoke(body)).httpStatus, 403);
      await expectLater(
        logos.upload(objectKey: _key, bytes: data, mimeType: 'image/png'),
        throwsStateError,
      );
      await expectLater(
        edge.uploadWelcomeVideo(objectKey: _video, bytes: data),
        throwsStateError,
      );
      expect(requests, isEmpty);
      await logos.createSignedUrl(_key);
      expect(posts.single['expiresIn'], inInclusiveRange(1, 60));
      expect(await access.setEditing(true), isTrue);
      await expectLater(
        logos.upload(
          objectKey: '$_org/other/logo/$_image.png',
          bytes: data,
          mimeType: 'image/png',
        ),
        throwsStateError,
      );
      await expectLater(
        edge.uploadWelcomeVideo(
          objectKey: '$_org/other/$_image.mp4',
          bytes: data,
        ),
        throwsStateError,
      );
      await expectLater(logos.remove(_key), throwsUnsupportedError);
      expect(
        (await edge.invoke({...body, 'branch_id': 'foreign'})).httpStatus,
        403,
      );
      expect(
        (await edge.invoke({...body, 'restaurant_id': 'foreign'})).httpStatus,
        403,
      );
      expect(requests, hasLength(1));
      await logos.upload(objectKey: _key, bytes: data, mimeType: 'image/png');
      await edge.uploadWelcomeVideo(objectKey: _video, bytes: data);
      expect(upserts, hasLength(2));
      expect(upserts, everyElement(isNot('true')));
      expect((await edge.invoke(body)).httpStatus, 200);
      expect(posts.last['platform_owner_session_id'], _session);
      expect(posts.last['platform_owner_branch_id'], _selected);
      expect(
        (await edge.invoke({
          ...body,
          'slot': 'background',
          'branch_id': _websiteBranch,
        })).httpStatus,
        200,
      );
      expect(posts.last['platform_owner_branch_id'], _websiteBranch);
      expect(await access.setEditing(false), isTrue);
      expect((await edge.invoke(body)).httpStatus, 403);
      expect(requests, [
        'POST /storage/v1/object/sign/restaurant-logos/$_key',
        'POST /storage/v1/object/restaurant-logos/$_key',
        'POST /storage/v1/object/storefront-welcome-video-originals/$_video',
        'POST /functions/v1/storefront-media-publish',
        'POST /functions/v1/storefront-media-publish',
      ]);
    },
  );
}
