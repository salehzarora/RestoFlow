import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:supabase/supabase.dart';

typedef RingFactor = ({String id, String? name});

abstract interface class RingOwnerAuthentication {
  String? get subject;
  bool get elevated;
  Future<List<RingFactor>> verifiedTotpFactors();
  Future<void> verify(String owner, String factor, String code);
}

/// Uses the same dashboard session as the RPC transport. No token or TOTP is
/// stored by the feature. Enrollment and factor removal are separate flows.
class SupabaseRingOwnerAuthentication implements RingOwnerAuthentication {
  const SupabaseRingOwnerAuthentication(this.client);
  final SupabaseClient client;
  @override
  String? get subject => client.auth.currentUser?.id;
  @override
  bool get elevated =>
      client.auth.mfa.getAuthenticatorAssuranceLevel().currentLevel ==
      AuthenticatorAssuranceLevels.aal2;
  @override
  Future<List<RingFactor>> verifiedTotpFactors() async {
    // listFactors refreshes the session and reopens the Dashboard auth gate
    // while the owner is scrolling through Settings.
    final owner = subject;
    if (owner == null) throw RingPolicyFailure.unauthorized;
    final user = (await client.auth.getUser()).user;
    if (user == null || user.id != owner || subject != owner) {
      throw RingPolicyFailure.unauthorized;
    }
    return [
      for (final factor in user.factors ?? <Factor>[])
        if (factor.factorType == FactorType.totp &&
            factor.status == FactorStatus.verified)
          (id: factor.id, name: factor.friendlyName),
    ];
  }

  @override
  Future<void> verify(String owner, String factor, String code) async {
    if (subject != owner) throw RingPolicyFailure.unauthorized;
    await client.auth.mfa.challengeAndVerify(factorId: factor, code: code);
    if (subject != owner || !elevated) throw RingPolicyFailure.unauthorized;
  }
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
    if (!currentOwner || !auth.elevated) throw RingPolicyFailure.unauthorized;
    final raw = await transport.invoke(name, {
      'p_branch_id': branchId,
      ...extra,
    });
    if (!currentOwner || !auth.elevated) throw RingPolicyFailure.unauthorized;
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
