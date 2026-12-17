import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:supabase/supabase.dart';

import '../branding/restaurant_logo_path.dart';
import '../branding/restaurant_logo_storage.dart';
import '../storefront/product_cutout_gateway.dart';
import '../storefront/product_cutout_repository.dart';
import '../storefront/storefront_media_publisher.dart';
import '../storefront/storefront_welcome_video_models.dart';
import 'owner_settings_transport.dart';

/// Storage and Edge use the signed-in operator's existing client and apply
/// their own policy checks. No elevated credential ever enters the dashboard.
class OwnerLogoStorage implements RestaurantLogoStorage {
  OwnerLogoStorage(this._client, this._access);

  final SupabaseClient _client;
  final OwnerSettingsTransport _access;

  bool _matches(String key) =>
      _access.active &&
      key.startsWith(
        '${_access.organizationId}/${_access.restaurantId}/logo/',
      ) &&
      key.split('/').length == 4 &&
      RegExp(
        r'^[a-fA-F0-9-]+\.(png|jpe?g|webp)$',
      ).hasMatch(key.split('/').last);

  @override
  Future<void> upload({
    required String objectKey,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (!_access.editing ||
        !_matches(objectKey) ||
        !isWithinRestaurantLogoSizeLimit(bytes.length) ||
        !isAllowedRestaurantLogoMime(mimeType)) {
      throw StateError('Upload outside editable scope');
    }
    await _client.storage
        .from(kRestaurantLogosBucketId)
        .uploadBinary(
          objectKey,
          bytes,
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );
    if (!_access.editing) throw StateError('Visit changed');
  }

  @override
  Future<Uri> createSignedUrl(
    String objectKey, {
    Duration expiresIn = const Duration(minutes: 1),
  }) async {
    if (!_matches(objectKey) || expiresIn.inSeconds < 1) {
      throw StateError('Logo outside current visit');
    }
    final seconds = _access.scope.expiresAt
        .difference(_access.scope.clock())
        .inSeconds;
    if (seconds < 1) {
      throw StateError('Logo outside current visit');
    }
    final signed = await _client.storage
        .from(kRestaurantLogosBucketId)
        .createSignedUrl(
          objectKey,
          expiresIn.inSeconds.clamp(1, 60).clamp(1, seconds),
        );
    // This short-lived URL cannot use the tenant's 30-minute preview cache.
    signedUrlCacheFor(this).clear();
    if (!_access.active) throw StateError('Visit changed');
    return Uri.parse(signed);
  }

  @override
  Future<void> remove(String objectKey) async {
    // Clearing the configured pointer uses the audited settings RPC. The
    // platform owner never receives a private Storage delete grant.
    throw UnsupportedError('No direct deletion in platform visits');
  }
}

class OwnerStorefrontInvoker extends SupabaseStorefrontFunctionInvoker {
  OwnerStorefrontInvoker(SupabaseClient client, this._access) : super(client);

  final OwnerSettingsTransport _access;

  @override
  Future<void> uploadWelcomeVideo({
    required String objectKey,
    required Uint8List bytes,
  }) async {
    if (!_access.editing ||
        !welcomeVideoSourceBelongsTo(
          objectKey,
          _access.organizationId,
          _access.restaurantId,
        ))
      throw StateError('Video outside editable scope');
    await super.uploadWelcomeVideo(objectKey: objectKey, bytes: bytes);
    if (!_access.editing) throw StateError('Visit changed');
  }

  @override
  Future<StorefrontFunctionReply> invoke(Map<String, Object?> body) async {
    final branch = body['branch_id'] ?? _access.branchId;
    if (!_access.editing ||
        body['organization_id'] != _access.organizationId ||
        body['restaurant_id'] != _access.restaurantId ||
        !_access.scope.branches.containsKey(branch) ||
        (body['slot'] == 'product' && branch != _access.branchId)) {
      return const StorefrontFunctionReply(httpStatus: 403);
    }
    final reply = await super.invoke({
      ...body,
      'platform_owner_session_id': _access.sessionId,
      'platform_owner_branch_id': branch,
    });
    return _access.editing
        ? reply
        : const StorefrontFunctionReply.transportFailure();
  }
}

// Menu uploads use a server-approved immutable path. The separate menu writer
// commits (or clears) the pointer only after the upload succeeds. Old originals
// are not deleted by this operator, including when the reply is ambiguous.
class OwnerMenuImageStorage implements MenuImageStorage {
  OwnerMenuImageStorage(this._client, this._access);

  final SupabaseClient _client;
  final OwnerSettingsTransport _access;

  static const _timeout = Duration(seconds: 30);
  static final _uuid = RegExp(
    r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
    caseSensitive: false,
  );
  static const _productCalls = {
    'prepare_menu_image_upload',
    'get_storefront_product_original_v1',
    'get_storefront_product_source_v1',
    'register_storefront_product_derivative_v1',
    'select_storefront_product_derivative_v1',
  };

  StorageFileApi get _bucket => _client.storage.from(kMenuImagesBucketId);

  // Both the menu and the product editor can operate on global items and
  // items in the selected branch. No arbitrary private object downloads.
  String _mime(String key) {
    final parts = key.split('/');
    if (!_access.editing ||
        parts.length != 6 ||
        parts[0] != _access.organizationId ||
        parts[1] != _access.restaurantId ||
        (parts[2] != 'global' && parts[2] != _access.branchId) ||
        parts[3] != 'menu_item' ||
        !_uuid.hasMatch(parts[4])) {
      throw StateError('Menu image outside editable scope');
    }
    final file = parts.last.split('.');
    if (file.length != 2 || !_uuid.hasMatch(file.first)) {
      throw StateError('Invalid menu image path');
    }
    return switch (file.last.toLowerCase()) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'webp' => 'image/webp',
      _ => throw StateError('Invalid menu image type'),
    };
  }

  Future<Map<String, dynamic>> _call(
    String operation,
    Map<String, dynamic> args,
  ) async {
    if (!_access.editing ||
        !_productCalls.contains(operation) ||
        args['p_organization_id'] != _access.organizationId ||
        args['p_restaurant_id'] != _access.restaurantId) {
      throw const PostgrestException(
        message: 'Outside editable scope',
        code: '42501',
      );
    }
    final data = await _client
        .rpc(
          'platform_owner_manage',
          params: {
            'p_support_session_id': _access.sessionId,
            'p_branch_id': _access.branchId,
            'p_operation': operation,
            'p_arguments': args,
          },
        )
        .timeout(_timeout);
    if (!_access.editing) throw StateError('Visit changed');
    if (data is! Map) throw const FormatException('Invalid product reply');
    return Map<String, dynamic>.from(data);
  }

  Future<Uint8List> _download(String key) async {
    _mime(key);
    final bytes = await _bucket.download(key).timeout(_timeout);
    if (!_access.editing) throw StateError('Visit changed');
    return bytes;
  }

  Future<void> _write(
    String key,
    List<int> bytes,
    String mime, {
    required bool candidate,
  }) async {
    if (_mime(key) != mime || !isWithinMenuImageSizeLimit(bytes.length)) {
      throw StateError('Invalid menu image');
    }
    final ready = await _call('prepare_menu_image_upload', {
      'p_organization_id': _access.organizationId,
      'p_restaurant_id': _access.restaurantId,
      'p_object_key': key,
      'p_purpose': candidate ? 'cutout' : 'original',
    });
    if (ready['ok'] != true || ready['object_key'] != key) {
      throw StateError('Menu upload not authorized');
    }
    try {
      await _bucket
          .uploadBinary(
            key,
            bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
            fileOptions: FileOptions(contentType: mime, upsert: false),
          )
          .timeout(_timeout);
    } on StorageException catch (error) {
      // After a lost response the editor retries the same deterministic
      // candidate key. Reuse it only if every byte matches, never overwrite it.
      if (!candidate ||
          (error.statusCode != '409' && error.statusCode != '400'))
        rethrow;
      final existing = await _download(key);
      if (existing.length != bytes.length ||
          sha256.convert(existing) != sha256.convert(bytes)) {
        throw const FormatException('Candidate object conflict');
      }
    }
    if (!_access.editing) throw StateError('Visit changed');
  }

  @override
  Future<MenuImageUpload> upload({
    required String objectKey,
    required List<int> bytes,
    required String mimeType,
  }) async {
    await _write(objectKey, bytes, mimeType, candidate: false);
    return MenuImageUpload(objectKey: objectKey);
  }

  @override
  Future<Uri> createSignedUrl(
    String objectKey, {
    Duration expiresIn = const Duration(minutes: 1),
  }) async {
    _mime(objectKey);
    final seconds = _access.scope.expiresAt
        .difference(_access.scope.clock())
        .inSeconds;
    if (seconds < 1 || expiresIn.inSeconds < 1)
      throw StateError('Visit expired');
    final url = await _bucket
        .createSignedUrl(
          objectKey,
          expiresIn.inSeconds.clamp(1, 60).clamp(1, seconds),
        )
        .timeout(_timeout);
    signedUrlCacheFor(this).clear();
    if (!_access.editing) throw StateError('Visit changed');
    return Uri.parse(url);
  }

  @override
  Future<void> remove(String objectKey) async {
    throw UnsupportedError('No direct deletion in platform visits');
  }
}

/// Keep the existing generation checks, idempotent retry and two-variant
/// selection protocol, changing only its transport and storage authorization.
ProductCutoutGateway ownerProductCutoutGateway(
  SupabaseClient client,
  OwnerSettingsTransport access,
) {
  final images = OwnerMenuImageStorage(client, access);
  return StorefrontProductCutoutRepository(
    rpc: images._call,
    download: images._download,
    uploadCandidate: (key, bytes) =>
        images._write(key, bytes, 'image/png', candidate: true),
    publisher: OwnerStorefrontInvoker(client, access),
  );
}
