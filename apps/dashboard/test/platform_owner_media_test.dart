import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_dashboard/src/storefront/product_cutout_gateway.dart';
import 'package:restoflow_dashboard/src/support/owner_settings_media.dart';
import 'package:restoflow_dashboard/src/support/owner_settings_transport.dart';
import 'package:restoflow_dashboard/src/support/restaurant_support_transport.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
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
    'owner menu upload and product publication stay in the scoped visit',
    () async {
      const itemId = '77777777-7777-4777-8777-777777777777';
      const derivative = '88888888-8888-4888-8888-888888888888';
      const originalKey =
          '$_org/$_restaurant/$_selected/menu_item/$itemId/$_image.png';
      const item = MenuItem(
        id: itemId,
        organizationId: _org,
        restaurantId: _restaurant,
        branchId: _selected,
        menuCategoryId: 'c',
        name: 'Test',
        description: null,
        basePriceMinor: 1000,
        currencyCode: 'ILS',
        defaultStationId: null,
        displayOrder: 0,
        isActive: true,
        imagePath: originalKey,
      );
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final calls = <String>[];
      final operations = <String>[];
      final envelopes = <Map>[];
      final uploads = <String>[];
      final upserts = <String?>[];
      final tickets = <Map>[];
      final posts = <Map>[];
      final signatures = <Map>[];
      String? selected;
      server.listen((request) async {
        final path = request.uri.path;
        calls.add(request.method + ' ' + path);
        request.response.headers.contentType = ContentType.json;
        if (path == '/rest/v1/rpc/platform_owner_manage') {
          final envelope =
              jsonDecode(await utf8.decoder.bind(request).join()) as Map;
          envelopes.add(envelope);
          final op = envelope['p_operation'] as String;
          final args = envelope['p_arguments'] as Map;
          operations.add(op);
          final result = switch (op) {
            'prepare_menu_image_upload' => {
              'ok': true,
              'object_key': args['p_object_key'],
            },
            'get_storefront_product_original_v1' => {
              'ok': true,
              'source_key': originalKey,
              'source_snapshot': {'storage_version': '1'},
              'selection_version': selected == null ? 0 : 1,
              'selected_derivative_id': selected,
            },
            'register_storefront_product_derivative_v1' => {
              'ok': true,
              'candidate_key': args['p_candidate_key'],
              'derivative_id': derivative,
            },
            'select_storefront_product_derivative_v1' => {
              'ok': true,
              'derivative_id': derivative,
              'selection_version': 1,
            },
            _ => {'ok': false},
          };
          if (op == 'prepare_menu_image_upload') tickets.add(args);
          if (op == 'select_storefront_product_derivative_v1')
            selected = derivative;
          request.response.write(jsonEncode(result));
        } else if (path == '/functions/v1/storefront-media-publish') {
          final body =
              jsonDecode(await utf8.decoder.bind(request).join()) as Map;
          posts.add(body);
          request.response.write(
            jsonEncode({
              'ok': true,
              'status': 'published',
              'recipe': 'storefront-media-c4',
              'media': {
                'state': 'published',
                'source_key': body['source_key'],
                'source_bucket': 'menu-images',
                'variant': body['variant'],
                'content_hash': 'a' * 64,
              },
            }),
          );
        } else if (path.startsWith('/storage/v1/object/sign/')) {
          signatures.add(
            jsonDecode(await utf8.decoder.bind(request).join()) as Map,
          );
          request.response.write('{"signedURL":"/test-only"}');
        } else if (path.startsWith('/storage/v1/object/menu-images/') &&
            request.method == 'POST') {
          await request.drain<void>();
          uploads.add(path.substring('/storage/v1/object/menu-images/'.length));
          upserts.add(request.headers.value('x-upsert'));
          request.response.write('{"Key":"test"}');
        } else if (path.endsWith(originalKey) && request.method == 'GET') {
          await request.drain<void>();
          request.response.headers.contentType = ContentType.binary;
          request.response.add([1, 2, 3]);
        } else {
          request.response.statusCode = 403;
          request.response.write('{"message":"unexpected endpoint"}');
        }
        await request.response.close();
      });

      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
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
            organizationName: 'Test',
            restaurantId: _restaurant,
            reason: 'Test',
            expiresAt: DateTime.now().add(const Duration(minutes: 15)),
          ),
          branches: const {_selected: 'Main', _websiteBranch: 'Other'},
          currency: 'ILS',
          transport: api,
        ),
        branchId: _selected,
        transport: api,
      );
      addTearDown(access.dispose);
      final images = OwnerMenuImageStorage(client, access);
      final gateway = ownerProductCutoutGateway(client, access);
      Future<MenuImageUpload> upload(String value) => images.upload(
        objectKey: value,
        bytes: [1, 2, 3],
        mimeType: 'image/png',
      );
      await expectLater(upload(originalKey), throwsStateError);
      await expectLater(images.createSignedUrl(originalKey), throwsStateError);
      await expectLater(
        gateway.loadOriginal(item),
        throwsA(isA<PostgrestException>()),
      );
      expect(await access.setEditing(true), isTrue);
      for (final bad in [
        originalKey.replaceFirst(_selected, _websiteBranch),
        originalKey.replaceFirst(_restaurant, _image),
        originalKey.replaceFirst('menu_item', 'logo'),
        originalKey + '.exe',
        originalKey + '/../' + _image + '.png',
      ]) {
        await expectLater(upload(bad), throwsStateError);
        await expectLater(images.createSignedUrl(bad), throwsStateError);
      }
      await expectLater(images.remove(originalKey), throwsUnsupportedError);
      expect(calls, isEmpty);
      expect((await upload(originalKey)).objectKey, originalKey);
      await images.createSignedUrl(originalKey);
      expect(signatures.single['expiresIn'], inInclusiveRange(1, 60));
      final original = await gateway.loadOriginal(item);
      final result = await gateway.publish(
        item: item,
        original: original,
        requestId: _image,
        candidateBytes: Uint8List.fromList([1, 2, 3, 4]),
        candidateMimeType: 'image/png',
      );
      expect(result.status, ProductCutoutPublishStatus.published);
      expect(uploads, hasLength(2));
      expect(uploads.first, originalKey);
      expect(uploads.last, isNot(originalKey));
      expect(
        uploads.last,
        startsWith('$_org/$_restaurant/$_selected/menu_item/$itemId/'),
      );
      expect(upserts, everyElement(isNot('true')));
      expect(tickets.map((e) => e['p_purpose']), ['original', 'cutout']);
      expect(tickets.map((e) => e['p_object_key']), uploads);
      expect(posts.map((e) => e['variant']), ['w480', 'w960']);
      for (final e in posts) {
        expect(e['platform_owner_session_id'], _session);
        expect(e['platform_owner_branch_id'], _selected);
        expect(e['slot'], 'product');
        expect(e['source_key'], uploads.last);
      }
      for (final e in envelopes) {
        expect(e['p_support_session_id'], _session);
        expect(e['p_branch_id'], _selected);
        expect(e['p_arguments']['p_organization_id'], _org);
        expect(e['p_arguments']['p_restaurant_id'], _restaurant);
      }
      expect(operations, [
        'prepare_menu_image_upload',
        'get_storefront_product_original_v1',
        'get_storefront_product_original_v1',
        'prepare_menu_image_upload',
        'register_storefront_product_derivative_v1',
        'select_storefront_product_derivative_v1',
        'get_storefront_product_original_v1',
      ]);
      final count = calls.length;
      expect(await access.setEditing(false), isTrue);
      await expectLater(images.createSignedUrl(originalKey), throwsStateError);
      expect(calls, hasLength(count));
    },
  );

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
