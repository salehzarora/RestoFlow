import 'package:flutter/foundation.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import '../analytics/dashboard_destination.dart';
import '../online_orders/cashier_shift_ring_repository.dart';
import 'restaurant_support_transport.dart';

/// Restaurant settings and operations. Reports stay read-only on
/// [RestaurantSupportTransport]. The server authenticates the owner and
/// rechecks session, tenant, operation, branch and edit state on every request.
class OwnerSettingsTransport extends ChangeNotifier
    implements SyncRpcTransport, RingOwnerAuthentication {
  OwnerSettingsTransport({
    required this.scope,
    required this.branchId,
    this.initialDestination = DashboardDestination.overview,
    required SyncRpcTransport transport,
  }) : _transport = transport;

  final RestaurantSupportTransport scope;
  final String branchId;
  final DashboardDestination initialDestination;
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

  static const _managementReads = {
    'list_menu',
    'list_devices',
    'list_staff',
    'list_printers',
    'list_tables',
  };

  // Only native branch-scoped operations belong here. No tenant memberships,
  // customer lists, payments, sale actions or platform administration.
  static const _managementWrites = {
    'menu_upsert_category',
    'menu_upsert_item',
    'menu_upsert_size',
    'menu_upsert_variant',
    'menu_upsert_modifier',
    'menu_upsert_modifier_option',
    'menu_set_item_availability',
    'menu_reorder',
    'create_device',
    'create_staff_member',
    'remove_staff_member',
    'set_staff_suspended',
    'upsert_printer_device',
    'set_printer_route',
    'soft_delete_printer_device',
    'upsert_table',
    'upsert_table_section',
    'reorder_table_sections',
    'upsert_floor_element',
  };

  // These RPCs take the entity ID rather than an explicit restaurant+branch.
  // The server resolves and verifies each object in the selected branch.
  static const _managementById = {
    'menu_soft_delete': 'p_id',
    'issue_device_enrollment_code': 'p_device_id',
    'revoke_device_management': 'p_device_id',
    'remove_revoked_device': 'p_device_id',
    'set_employee_pin': 'p_employee_profile_id',
    'set_staff_capabilities': 'p_employee_profile_id',
    'set_table_status': 'p_table_id',
    'soft_delete_table': 'p_table_id',
    'set_table_visual_preset': 'p_table_id',
    'set_table_visual_material': 'p_table_id',
    'set_table_layout_position': 'p_table_id',
    'set_table_section': 'p_table_id',
    'soft_delete_table_section': 'p_section_id',
    'set_table_section_floor_preset': 'p_section_id',
    'set_table_section_room_frame_preset': 'p_section_id',
    'set_table_section_plan': 'p_section_id',
    'set_floor_element_style': 'p_element_id',
    'delete_floor_element': 'p_element_id',
  };

  Future<Object?> _manage(String function, Map<String, dynamic> params) async {
    final read = _managementReads.contains(function);
    if (!read && !editing) throw _denied;
    final entity = _managementById[function];
    // The Storefront settings catalog reads the saved web branch. A menu
    // write always targets the active branch selected in the management bar.
    final branch = function == 'list_menu' ? params['p_branch_id'] : branchId;
    if (branch is! String || !scope.branches.containsKey(branch)) throw _denied;
    if (entity == null) {
      if (params['p_organization_id'] != organizationId ||
          params['p_restaurant_id'] != restaurantId ||
          params['p_branch_id'] != branch)
        throw _denied;
    } else {
      final id = params[entity];
      final hasOrg =
          entity != 'p_device_id' && entity != 'p_employee_profile_id';
      if (id is! String ||
          id.trim().isEmpty ||
          ((hasOrg || params.containsKey('p_organization_id')) &&
              params['p_organization_id'] != organizationId) ||
          params.containsKey('p_branch_id') ||
          params.containsKey('p_restaurant_id'))
        throw _denied;
    }
    if (function == 'create_staff_member') {
      final role = params['p_role'];
      if (!const {'cashier', 'kitchen_staff', 'manager'}.contains(role)) {
        throw _denied;
      }
      // Creation accepts only explicit overrides of the restaurant defaults.
      if (params.containsKey('p_capabilities')) {
        final overrides = params['p_capabilities'];
        const allowed = {
          'apply_discount': 'false',
          'void_order': 'false',
          'close_shift': 'false',
          'manage_menu_availability': 'false',
          'manage_table_operations': 'false',
          'apply_full_comp': 'true',
          'open_cash_drawer': 'true',
        };
        if (role != 'cashier' ||
            overrides is! Map ||
            overrides.entries.any(
              (e) => !allowed.containsKey(e.key) || allowed[e.key] != e.value,
            )) {
          throw _denied;
        }
      }
    }
    if (function == 'set_staff_capabilities') {
      const fields = {
        'p_apply_discount',
        'p_void_order',
        'p_close_shift',
        'p_manage_menu_availability',
        'p_manage_table_operations',
        'p_apply_full_comp',
        'p_open_cash_drawer',
      };
      if (fields.any((field) => params[field] is! bool) ||
          params.keys.any(
            (key) =>
                !fields.contains(key) &&
                key != 'p_employee_profile_id' &&
                key != 'p_client_request_id',
          )) {
        throw _denied;
      }
    }
    if (function == 'create_device' &&
        !const {'pos', 'kds', 'kiosk'}.contains(params['p_device_type']))
      throw _denied;
    // Scope was checked above. Forward only the operator ID and, for a
    // reversible change, the precise target state. Never forward a force flag.
    final suspension = function == 'set_staff_suspended';
    final staffAccess = suspension || function == 'remove_staff_member';
    if (staffAccess) {
      final id = params['p_employee_profile_id'];
      if (params.length != (suspension ? 5 : 4) ||
          id is! String ||
          id.trim().isEmpty ||
          (suspension && params['p_suspended'] is! bool)) {
        throw _denied;
      }
    }
    if (function == 'remove_revoked_device' && params.length != 1)
      throw _denied;
    final reply = await _transport.invoke('platform_owner_manage', {
      'p_support_session_id': sessionId,
      'p_branch_id': branch,
      'p_operation': function,
      'p_arguments': staffAccess
          ? {
              'p_employee_profile_id': params['p_employee_profile_id'],
              if (suspension) 'p_suspended': params['p_suspended'],
            }
          : Map<String, dynamic>.unmodifiable(params),
    });
    if (!active || (!read && !editing)) throw _denied;
    return reply;
  }

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    if (!active) throw _denied;
    if (_managementReads.contains(function) ||
        _managementWrites.contains(function) ||
        _managementById.containsKey(function)) {
      return _manage(function, params);
    }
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
