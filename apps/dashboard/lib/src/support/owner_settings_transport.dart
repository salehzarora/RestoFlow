import 'package:flutter/foundation.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import '../online_orders/cashier_shift_ring_repository.dart';
import 'restaurant_support_transport.dart';

/// Settings only. The dashboard's menu, devices, tables and reports continue to
/// use [RestaurantSupportTransport]. The server authenticates the owner and
/// rechecks session, tenant, operation, branch and edit state on every request.
class OwnerSettingsTransport extends ChangeNotifier
    implements SyncRpcTransport, RingOwnerAuthentication {
  OwnerSettingsTransport({
    required this.scope,
    required this.branchId,
    this.openSettings = false,
    required SyncRpcTransport transport,
  }) : _transport = transport;

  final RestaurantSupportTransport scope;
  final String branchId;
  final bool openSettings;
  final SyncRpcTransport _transport;
  bool _disposed = false;
  bool _editing = false;
  bool _busy = false;
  bool _uncertain = false;

  String get sessionId => scope.session.id;
  String get organizationId => scope.session.organizationId;
  String get restaurantId => scope.session.restaurantId ?? '';
  bool get active =>
      !_disposed &&
      scope.active &&
      branchId.isNotEmpty &&
      scope.branches.containsKey(branchId);

  // Ring and WhatsApp bind a draft to this session, not a fabricated user.
  @override
  String? get subject => active ? sessionId : null;

  bool get editing => active && _editing && !_busy;
  bool get busy => _busy;
  bool get uncertain => _uncertain;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<bool> setEditing(bool enabled) async {
    if (!active || _busy) return false;
    _editing = false;
    _busy = true;
    _uncertain = true;
    notifyListeners();
    try {
      final raw = await _transport
          .invoke('platform_owner_set_edit', {
            'p_support_session_id': sessionId,
            'p_enabled': enabled,
          })
          .timeout(const Duration(seconds: 15));
      if (!active ||
          raw is! Map ||
          raw['ok'] != true ||
          raw['support_session_id'] != sessionId ||
          raw['editing'] != enabled) {
        return false;
      }
      _editing = enabled;
      _uncertain = false;
      return true;
    } catch (_) {
      return false;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  /// Never transfer the edit grant to the next branch or another page.
  Future<bool> lockBeforeLeaving() async {
    if (!active || _busy) return false;
    return (!_editing && !_uncertain) || await setEditing(false);
  }

  static const _settingsReads = {
    'list_org_structure',
    'list_timezones',
    'get_restaurant_receipt_logo',
    'get_branch_kitchen_workflow_mode',
    'get_branch_order_edit_settings',
    'get_branch_pos_shift_close_enabled',
    'list_quick_note_presets',
    'get_pos_branch_ring',
    'get_pos_contact_settings',
    'get_web_delivery_settings',
    'get_online_order_settings_v2',
    'get_storefront_seo_consent_v1',
    'get_restaurant_storefront_profile',
    'get_restaurant_storefront_content_v7',
    'list_storefront_content_media_v2',
    'list_storefront_welcome_videos_v1',
    'list_storefront_media',
  };
  static const _settingsWrites = {
    'update_branch_settings',
    'update_restaurant_settings',
    'set_restaurant_receipt_logo',
    'set_kitchen_workflow_mode',
    'set_branch_order_edit_settings',
    'set_branch_pos_shift_close_enabled',
    'upsert_quick_note_preset',
    'soft_delete_quick_note_preset',
    'reorder_quick_note_presets',
    'set_pos_branch_ring',
    'set_pos_contact_settings',
    'set_web_delivery_settings',
    'set_online_order_settings_v2',
    'reconcile_online_order_settings_v2',
    'set_storefront_seo_consent_v1',
    'reconcile_storefront_seo_consent_v1',
    'set_restaurant_storefront_profile',
    'set_restaurant_storefront_home_content',
    'set_restaurant_storefront_featured_items',
    'set_restaurant_storefront_content_v1',
    'retract_storefront_media',
    'cancel_storefront_media',
  };

  static const _denied = SyncTransportException(
    SyncTransportErrorKind.server,
    code: '42501',
  );

  bool _matches(String name, Map<String, dynamic> params) {
    if (name == 'list_timezones') return params.isEmpty;
    if (name == 'get_pos_branch_ring' || name == 'set_pos_branch_ring') {
      return params['p_branch_id'] == branchId;
    }
    if (name == 'get_pos_contact_settings' ||
        name == 'set_pos_contact_settings' ||
        name == 'get_web_delivery_settings' ||
        name == 'set_web_delivery_settings') {
      return params['p_org'] == organizationId &&
          params['p_restaurant'] == restaurantId &&
          params['p_branch'] == branchId;
    }
    if (params['p_organization_id'] != organizationId) return false;
    if (name == 'list_org_structure') return params.length == 1;
    // The server resolves and verifies the preset's restaurant itself.
    if (name == 'soft_delete_quick_note_preset') {
      return params['p_preset_id'] is String;
    }
    if (params['p_restaurant_id'] != restaurantId) return false;
    if (name == 'owner_active_orders') {
      return params['p_branch_id'] == null &&
          params['p_cursor'] == null &&
          params['p_limit'] == 1;
    }
    const branchOperations = {
      'update_branch_settings',
      'get_branch_kitchen_workflow_mode',
      'set_kitchen_workflow_mode',
      'get_branch_order_edit_settings',
      'set_branch_order_edit_settings',
      'get_branch_pos_shift_close_enabled',
      'set_branch_pos_shift_close_enabled',
      'get_online_order_settings_v2',
      'set_online_order_settings_v2',
      'reconcile_online_order_settings_v2',
    };
    if (branchOperations.contains(name) || params.containsKey('p_branch_id')) {
      return params['p_branch_id'] == branchId;
    }
    return true;
  }

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    if (!active) throw _denied;
    if (function == 'owner_report_range' || function == 'owner_daily_report') {
      // Existing restaurant-wide currency preflight, aggregate reads only.
      return scope.invoke(function, params);
    }
    if (function == 'storefront_menu_v9' &&
        params.length == 1 &&
        params['p_slug'] is String) {
      // The banner preview uses the existing public menu, no owner authority.
      final reply = await _transport.invoke(function, Map.unmodifiable(params));
      if (!active) throw _denied;
      return reply;
    }
    final write = _settingsWrites.contains(function);
    final countsOnly = function == 'owner_active_orders';
    if ((!write && !countsOnly && !_settingsReads.contains(function)) ||
        ((write || countsOnly) && !editing) ||
        !_matches(function, params)) {
      throw _denied;
    }
    final result = await _transport.invoke('platform_owner_settings', {
      'p_support_session_id': sessionId,
      'p_branch_id': branchId,
      'p_operation': function,
      'p_arguments': Map<String, dynamic>.unmodifiable(params),
    });
    if (!active || ((write || countsOnly) && !editing)) throw _denied;
    if (countsOnly) {
      if (result is! Map || result['ok'] != true) throw _denied;
      final summary = result['summary'];
      if (summary is! Map || summary['total'] is! int) throw _denied;
      return {
        'ok': true,
        'summary': {'total': summary['total']},
      };
    }
    return result;
  }
}
