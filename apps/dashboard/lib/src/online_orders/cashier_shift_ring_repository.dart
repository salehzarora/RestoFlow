import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:supabase/supabase.dart';

/// The RPC checks the caller's owner membership for the selected branch.
/// Bind requests and results to the Dashboard identity that opened this card.
abstract interface class RingOwnerAuthentication {
  String? get subject;
}

class SupabaseRingOwnerAuthentication implements RingOwnerAuthentication {
  const SupabaseRingOwnerAuthentication(this.client);
  final SupabaseClient client;

  @override
  String? get subject => client.auth.currentUser?.id;
}

enum RingPolicyFailure { unauthorized, stale, unavailable, invalid }

enum BranchRingMode { temporary, shift, device }

class ShiftRingPolicy {
  const ShiftRingPolicy({
    required this.configured,
    required this.mode,
    required this.policyEnabled,
    required this.capMinutes,
    required this.revision,
  });
  final bool configured, policyEnabled;
  final BranchRingMode mode;
  final int? capMinutes;
  final String? revision;
}

class CashierShiftRingRepository {
  CashierShiftRingRepository(this.transport, this.branchId, this.auth)
    : owner = auth.subject;
  final SyncRpcTransport transport;
  final String branchId;
  final RingOwnerAuthentication auth;
  final String? owner;

  bool get currentOwner => owner != null && auth.subject == owner;

  Future<Map> _invoke(String name, Map<String, dynamic> extra) async {
    if (!currentOwner) throw RingPolicyFailure.unauthorized;
    final raw = await transport.invoke(name, {
      'p_branch_id': branchId,
      ...extra,
    });
    if (!currentOwner) throw RingPolicyFailure.unauthorized;
    if (raw is! Map) throw RingPolicyFailure.unavailable;
    if (raw['ok'] != true) {
      throw switch (raw['error']) {
        'unauthorized' => RingPolicyFailure.unauthorized,
        'stale_policy' => RingPolicyFailure.stale,
        'invalid_request' => RingPolicyFailure.invalid,
        _ => RingPolicyFailure.unavailable,
      };
    }
    return raw;
  }

  Future<ShiftRingPolicy> read() async {
    final raw = await _invoke('get_pos_branch_ring', {});
    final mode = BranchRingMode.values
        .where((item) => item.name == raw['mode'])
        .firstOrNull;
    final configured = raw['configured'],
        enabled = raw['enabled'],
        policyEnabled = raw['policy_enabled'];
    final cap = raw['cap_minutes'], revision = raw['revision'];
    if (mode == null ||
        configured is! bool ||
        enabled is! bool ||
        policyEnabled is! bool ||
        (configured
            ? (revision is! String || revision.isEmpty)
            : revision != null) ||
        (cap != null && (cap is! int || cap <= 0)) ||
        (enabled != (mode == BranchRingMode.shift)) ||
        (!configured && (mode != BranchRingMode.temporary || policyEnabled)) ||
        (enabled && !policyEnabled) ||
        (policyEnabled && cap == null)) {
      throw RingPolicyFailure.unavailable;
    }
    return ShiftRingPolicy(
      configured: configured,
      mode: mode,
      policyEnabled: policyEnabled,
      capMinutes: cap as int?,
      revision: revision as String?,
    );
  }

  Future<void> save(
    ShiftRingPolicy seen,
    BranchRingMode mode,
    int? initialMinutes,
  ) async {
    final needsCap = mode == BranchRingMode.shift && seen.capMinutes == null;
    if (needsCap &&
        (initialMinutes == null ||
            initialMinutes <= 0 ||
            initialMinutes > 2147483647)) {
      throw RingPolicyFailure.invalid;
    }
    await _invoke('set_pos_branch_ring', {
      'p_expected_revision': seen.revision,
      'p_mode': mode.name,
      'p_initial_cap_minutes': needsCap ? initialMinutes : null,
    });
  }
}
