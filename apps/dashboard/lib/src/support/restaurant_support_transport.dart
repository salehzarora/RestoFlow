import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import 'platform_support.dart';

/// Defense in depth over the authenticated operator transport. The server
/// still checks the live support session on each read. Even when the operator
/// also holds a membership, this view cannot submit member writes.
class RestaurantSupportTransport implements SyncRpcTransport {
  RestaurantSupportTransport({
    required this.session,
    required Map<String, String> branches,
    required this.currency,
    required SyncRpcTransport transport,
    this.clock = DateTime.now,
    this.currentExpiry,
  }) : branches = Map.unmodifiable(branches),
       _transport = transport;

  final PlatformSupportSession session;
  final Map<String, String> branches;
  final String currency;
  final SyncRpcTransport _transport;
  final DateTime Function() clock;
  // A verified owner visit can receive a newer server deadline without
  // disposing editors. The enclosing key still pins the session and tenant.
  final DateTime Function()? currentExpiry;
  DateTime get expiresAt => currentExpiry?.call() ?? session.expiresAt;
  bool _closed = false;

  void close() => _closed = true;

  // The ADMIN-126 reads and the two aggregate reads explicitly opened to
  // support in 20261209120330. Never forward individual order/payment reads.
  static const _reads = {
    'list_menu',
    'sales_summary',
    'list_printers',
    'list_tables',
    'list_quick_note_presets',
    'get_branch_kitchen_workflow_mode',
    'get_branch_pos_shift_close_enabled',
    'list_devices',
    'owner_daily_report',
    'owner_sales_series',
    'owner_top_items',
    'owner_top_items_by_quantity',
    'owner_overview_breakdown',
    'owner_report_currency_breakdown',
    'owner_report_range',
    'get_restaurant_receipt_logo',
  };

  static const _arguments = {
    'p_organization_id',
    'p_restaurant_id',
    'p_branch_id',
    'p_range',
    'p_start',
    'p_end',
    'p_limit',
  };

  static const _denied = SyncTransportException(
    SyncTransportErrorKind.server,
    code: '42501',
  );

  bool get active =>
      !_closed &&
      session.id.trim().isNotEmpty &&
      session.organizationId.trim().isNotEmpty &&
      (session.restaurantId?.trim().isNotEmpty ?? false) &&
      currency.trim().isNotEmpty &&
      expiresAt.isAfter(clock());

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    if (!active || params['p_organization_id'] != session.organizationId) {
      throw _denied;
    }
    // list_org_structure is an organization-wide read denied by 126C. The
    // console already verified this restaurant and its active branch list.
    // Use just that snapshot for the Dashboard's branch selector.
    if (function == 'list_org_structure' && params.length == 1) {
      return {
        'ok': true,
        'organization': {
          'id': session.organizationId,
          'name': session.organizationName,
          'default_currency': currency,
        },
        'restaurants': [
          {
            'id': session.restaurantId,
            'name': session.restaurantName,
            'status': 'active',
            'currency_override': currency,
            'branches': [
              for (final branch in branches.entries)
                {
                  'id': branch.key,
                  'name': branch.value,
                  'status': 'active',
                  'restaurant_id': session.restaurantId,
                  'organization_id': session.organizationId,
                },
            ],
          },
        ],
      };
    }
    final branch = params['p_branch_id'];
    if (!_reads.contains(function) ||
        !params.keys.every(_arguments.contains) ||
        params['p_restaurant_id'] != session.restaurantId ||
        (branch != null && !branches.containsKey(branch))) {
      throw _denied;
    }
    final result = await _transport.invoke(function, Map.unmodifiable(params));
    if (!active) throw _denied;
    return result;
  }
}
