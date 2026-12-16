import 'dart:typed_data';

import 'package:restoflow_feature_menu/restoflow_feature_menu.dart'
    show signedUrlCacheFor;
import 'package:supabase/supabase.dart';

import '../branding/restaurant_logo_path.dart';
import '../branding/restaurant_logo_storage.dart';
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
        !_access.scope.branches.containsKey(branch)) {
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
