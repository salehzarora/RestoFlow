import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_core/restoflow_core.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show
        AdminConflict,
        AdminFailure,
        AdminPermissionDenied,
        AdminResult,
        AdminScope,
        AdminTransient,
        AdminValidation;

import 'staff_models.dart';

/// The dashboard Staff/PIN repository seam (sprint staff-provisioning backend:
/// `list_staff` / `create_staff_member` / `set_employee_pin`).
///
/// SECURITY: the raw PIN passes through [setPin] transiently over the
/// authenticated TLS transport and is hashed server-side (bcrypt); it is never
/// stored, logged, or echoed client-side.
abstract class StaffRepository {
  Future<AdminResult<List<StaffMember>>> load();

  /// Creates a PIN-only staff member (no login account): server-side app_user
  /// (synthetic identifier) + membership (role, this branch) + employee profile.
  ///
  /// STAFF-CASHIER-PERMISSIONS-001: for a cashier, [capabilities] deny overrides
  /// are persisted in the SAME backend transaction as the membership (atomic —
  /// there is never a restricted cashier created with broader default
  /// permissions than requested). Ignored for non-cashier roles.
  /// [clientRequestId] is the STABLE idempotency key owned by one create intent
  /// (the UI reuses it on an ambiguous retry so a lost response replays instead
  /// of creating a second employee, and mints a new one when inputs change).
  Future<AdminResult<StaffMember>> create({
    required String displayName,
    required MembershipRole role,
    StaffCapabilities? capabilities,
    String? clientRequestId,
  });

  /// Sets/resets the 4–8 digit PIN; the backend stores a bcrypt hash only.
  Future<AdminResult<void>> setPin({
    required String employeeProfileId,
    required String pin,
  });

  /// STAFF-CASHIER-PERMISSIONS-001: sets a CASHIER's capability deny overrides
  /// (owner/manager only — enforced server-side). An enabled switch clears the
  /// override (role default ON); a disabled switch persists an explicit deny.
  Future<AdminResult<void>> setCapabilities({
    required String employeeProfileId,
    required StaffCapabilities capabilities,
  });
}

/// Removal is available only to the two owner surfaces. Read-only repositories
/// and legacy clients do not acquire an action by implementing StaffRepository.
abstract interface class StaffRemoval {
  bool get canRemoveStaff;
  Future<AdminResult<void>> removeStaff(String employeeProfileId);
}

/// Explicit owner-only opt-in. Repeating a request sets the same state and
/// never restores a previous PIN session.
abstract interface class StaffSuspension {
  bool get canSuspendStaff;
  Future<AdminResult<void>> setSuspended(
    String employeeProfileId, {
    required bool suspended,
  });
}

/// A clearly-labelled in-memory demo store (demo mode only).
class InMemoryStaffStore
    implements StaffRepository, StaffRemoval, StaffSuspension {
  @override
  bool get canRemoveStaff => true;

  @override
  bool get canSuspendStaff => true;

  @override
  Future<AdminResult<void>> setSuspended(
    String employeeProfileId, {
    required bool suspended,
  }) async {
    final index = _staff.indexWhere(
      (s) => s.employeeProfileId == employeeProfileId,
    );
    if (index < 0) return const Failure(AdminTransient());
    final member = _staff[index];
    if (!kProvisionableStaffRoles.contains(member.role) ||
        !(member.isActive || member.isSuspended)) {
      return const Failure(AdminPermissionDenied());
    }
    _staff[index] = StaffMember(
      employeeProfileId: member.employeeProfileId,
      displayName: member.displayName,
      role: member.role,
      hasPin: member.hasPin,
      employmentStatus: suspended ? 'suspended' : 'active',
      employeeNumber: member.employeeNumber,
      capabilities: member.capabilities,
    );
    return const Success(null);
  }

  @override
  Future<AdminResult<void>> removeStaff(String employeeProfileId) async {
    _staff.removeWhere(
      (member) => member.employeeProfileId == employeeProfileId,
    );
    return const Success(null);
  }

  InMemoryStaffStore()
    : _staff = [
        const StaffMember(
          employeeProfileId: 'demo-staff-1',
          displayName: 'Amira K.',
          role: MembershipRole.cashier,
          hasPin: true,
          employmentStatus: 'active',
          capabilities: StaffCapabilities(),
        ),
        const StaffMember(
          employeeProfileId: 'demo-staff-2',
          displayName: 'Yosef L.',
          role: MembershipRole.kitchenStaff,
          hasPin: false,
          employmentStatus: 'active',
        ),
      ];

  final List<StaffMember> _staff;
  int _seq = 0;

  @override
  Future<AdminResult<List<StaffMember>>> load() async =>
      Success(List.unmodifiable(_staff));

  @override
  Future<AdminResult<StaffMember>> create({
    required String displayName,
    required MembershipRole role,
    StaffCapabilities? capabilities,
    String? clientRequestId,
  }) async {
    final name = displayName.trim();
    if (name.isEmpty) return const Failure(AdminValidation('name'));
    final member = StaffMember(
      employeeProfileId: 'demo-staff-new-${++_seq}',
      displayName: name,
      role: role,
      hasPin: false,
      employmentStatus: 'active',
      capabilities: role == MembershipRole.cashier
          ? (capabilities ?? const StaffCapabilities())
          : null,
    );
    _staff.add(member);
    return Success(member);
  }

  @override
  Future<AdminResult<void>> setPin({
    required String employeeProfileId,
    required String pin,
  }) async {
    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(pin)) {
      return const Failure(AdminValidation('pin'));
    }
    final index = _staff.indexWhere(
      (s) => s.employeeProfileId == employeeProfileId,
    );
    if (index < 0) return const Failure(AdminTransient());
    final s = _staff[index];
    _staff[index] = StaffMember(
      employeeProfileId: s.employeeProfileId,
      displayName: s.displayName,
      role: s.role,
      hasPin: true, // the demo stores NO pin value — only the flag.
      employmentStatus: s.employmentStatus,
      employeeNumber: s.employeeNumber,
      capabilities: s.capabilities,
    );
    return const Success(null);
  }

  @override
  Future<AdminResult<void>> setCapabilities({
    required String employeeProfileId,
    required StaffCapabilities capabilities,
  }) async {
    final index = _staff.indexWhere(
      (s) => s.employeeProfileId == employeeProfileId,
    );
    if (index < 0) return const Failure(AdminTransient());
    final s = _staff[index];
    if (s.role != MembershipRole.cashier) {
      return const Failure(AdminValidation('role'));
    }
    _staff[index] = StaffMember(
      employeeProfileId: s.employeeProfileId,
      displayName: s.displayName,
      role: s.role,
      hasPin: s.hasPin,
      employmentStatus: s.employmentStatus,
      employeeNumber: s.employeeNumber,
      capabilities: capabilities,
    );
    return const Success(null);
  }
}

/// The real, Supabase-backed [StaffRepository]. Authenticated anon-key
/// transport (D-011); identity server-derived; scope from the active
/// membership. Writes are idempotent via server-side client_request_id ledger.
class SupabaseStaffRepository
    implements StaffRepository, StaffRemoval, StaffSuspension {
  @override
  bool get canRemoveStaff =>
      _scope.restaurantId != null &&
      _scope.branchId != null &&
      (_scope.actingRole == MembershipRole.orgOwner ||
          _scope.actingRole == MembershipRole.restaurantOwner);

  @override
  bool get canSuspendStaff => canRemoveStaff;

  @override
  Future<AdminResult<void>> setSuspended(
    String employeeProfileId, {
    required bool suspended,
  }) async {
    if (!canSuspendStaff || employeeProfileId.trim().isEmpty) {
      return const Failure(AdminPermissionDenied());
    }
    try {
      final raw = await _t.invoke('set_staff_suspended', {
        'p_organization_id': _scope.organizationId,
        'p_restaurant_id': _scope.restaurantId,
        'p_branch_id': _scope.branchId,
        'p_employee_profile_id': employeeProfileId,
        'p_suspended': suspended,
      });
      if (raw is! Map || raw['ok'] != true) return Failure(_mapError(raw));
      if (raw['employee_profile_id'] != employeeProfileId ||
          raw['employment_status'] != (suspended ? 'suspended' : 'active')) {
        return const Failure(AdminTransient());
      }
      return const Success(null);
    } on SyncTransportException catch (e) {
      if (e.code == '42501') return const Failure(AdminPermissionDenied());
      return Failure(_mapTransport(e));
    } catch (_) {
      return const Failure(AdminTransient());
    }
  }

  @override
  Future<AdminResult<void>> removeStaff(String employeeProfileId) async {
    if (!canRemoveStaff || employeeProfileId.trim().isEmpty) {
      return const Failure(AdminPermissionDenied());
    }
    try {
      final raw = await _t.invoke('remove_staff_member', {
        'p_organization_id': _scope.organizationId,
        'p_restaurant_id': _scope.restaurantId,
        'p_branch_id': _scope.branchId,
        'p_employee_profile_id': employeeProfileId,
      });
      if (raw is! Map || raw['ok'] != true) return Failure(_mapError(raw));
      if (raw['employee_profile_id'] != employeeProfileId) {
        return const Failure(AdminTransient());
      }
      _loadedCapabilities.remove(employeeProfileId);
      return const Success(null);
    } on SyncTransportException catch (e) {
      return Failure(_mapTransport(e));
    } catch (_) {
      return const Failure(AdminTransient());
    }
  }

  SupabaseStaffRepository({
    required SyncRpcTransport transport,
    required AdminScope scope,
    required String? Function() currentUserId,
    int Function()? nonce,
  }) : _t = transport,
       _scope = scope,
       _uid = currentUserId,
       _nonce = nonce ?? _microNonce;

  final SyncRpcTransport _t;
  final AdminScope _scope;
  final String? Function() _uid;
  final int Function() _nonce;

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: the capabilities last loaded (or saved)
  /// per employee, so [setCapabilities] can tell whether the grant-only drawer
  /// toggle actually changed.
  final Map<String, StaffCapabilities> _loadedCapabilities = {};

  /// POS-CASH-DRAWER-MANUAL-OPEN-001: true once `list_staff` has returned the
  /// `open_cash_drawer` key, i.e. the server has the 9-arg
  /// `set_staff_capabilities`. From then on the drawer toggle is ALWAYS sent
  /// (exactly what the dialog shows, like every other toggle), so a stale
  /// [_loadedCapabilities] entry can never drop or invent a change.
  bool _serverHasDrawerArg = false;

  static int _microNonce() => DateTime.now().microsecondsSinceEpoch;

  @override
  Future<AdminResult<List<StaffMember>>> load() async {
    final Object? raw;
    try {
      raw = await _t.invoke('list_staff', <String, dynamic>{
        'p_organization_id': _scope.organizationId,
        'p_restaurant_id': _scope.restaurantId,
        'p_branch_id': _scope.branchId,
      });
    } on SyncTransportException catch (e) {
      return Failure(_mapTransport(e));
    } catch (_) {
      return const Failure(AdminTransient());
    }
    if (raw is! Map || raw['ok'] != true) return Failure(_mapError(raw));
    final staff = <StaffMember>[];
    for (final row in (raw['staff'] as List?) ?? const []) {
      if (row is! Map) continue;
      final role = _roleOf(row['role']?.toString());
      if (role == null) continue;
      final capsRaw = row['capabilities'];
      staff.add(
        StaffMember(
          employeeProfileId: (row['employee_profile_id'] ?? '').toString(),
          displayName: (row['display_name'] ?? '').toString(),
          role: role,
          hasPin: row['has_pin'] == true,
          employmentStatus: (row['employment_status'] ?? 'active').toString(),
          employeeNumber: row['employee_number']?.toString(),
          capabilities: capsRaw is Map
              ? StaffCapabilities.fromJson(capsRaw)
              : null,
        ),
      );
    }
    if ((raw['staff'] as List?)?.any(
          (r) =>
              r is Map &&
              r['capabilities'] is Map &&
              (r['capabilities'] as Map).containsKey('open_cash_drawer'),
        ) ??
        false) {
      _serverHasDrawerArg = true;
    }
    _loadedCapabilities
      ..clear()
      ..addAll({
        for (final s in staff)
          if (s.capabilities != null) s.employeeProfileId: s.capabilities!,
      });
    return Success(staff);
  }

  @override
  Future<AdminResult<StaffMember>> create({
    required String displayName,
    required MembershipRole role,
    StaffCapabilities? capabilities,
    String? clientRequestId,
  }) async {
    final name = displayName.trim();
    if (name.isEmpty) return const Failure(AdminValidation('name'));
    if (!kProvisionableStaffRoles.contains(role)) {
      return const Failure(AdminValidation('role'));
    }
    final restaurantId = _scope.restaurantId;
    final branchId = _scope.branchId;
    // Staff provisioning is branch-scoped from this surface (the PIN pad lists
    // branch staff): an org-wide membership must pick a branch scope first.
    if (restaurantId == null || branchId == null) {
      return const Failure(AdminValidation('scope'));
    }
    // STAFF-CASHIER-PERMISSIONS-001: for a cashier, send the initial DENY-ONLY
    // overrides (only the switches turned OFF) so create_staff_member persists
    // them ATOMICALLY with the membership. Absent keys = role default ON; never
    // sent for a non-cashier (the RPC would reject it).
    // FULL-COMP-PERMISSION-001: two polarities. The three default-ON keys are sent
    // ONLY to DENY them ('false'); apply_full_comp is default-OFF and is sent ONLY
    // to GRANT it ('true'). Sending the wrong polarity is rejected by the server's
    // validator, so the client cannot drift from the storage rule.
    final denies = <String, String>{
      if (role == MembershipRole.cashier && capabilities != null) ...{
        if (!capabilities.applyDiscount) 'apply_discount': 'false',
        if (!capabilities.voidOrder) 'void_order': 'false',
        if (!capabilities.closeShift) 'close_shift': 'false',
        if (capabilities.applyFullComp) 'apply_full_comp': 'true',
        // PILOT-OPERATIONS-CORRECTIONS-001: default-ON, so only a DENY is sent.
        if (!capabilities.manageMenuAvailability)
          'manage_menu_availability': 'false',
        if (!capabilities.manageTableOperations)
          'manage_table_operations': 'false',
        // POS-CASH-DRAWER-MANUAL-OPEN-001: default-OFF, so only a GRANT is sent.
        if (capabilities.openCashDrawer) 'open_cash_drawer': 'true',
      },
    };
    final params = <String, dynamic>{
      // A UI-owned STABLE key per create intent (idempotent retry); fall back to
      // a fresh per-call id only when the caller does not supply one.
      'p_client_request_id':
          clientRequestId ?? _requestId('create', [role.name, name]),
      'p_organization_id': _scope.organizationId,
      'p_restaurant_id': restaurantId,
      'p_branch_id': branchId,
      'p_display_name': name,
      'p_role': _wireRole(role),
      // OMIT p_capabilities entirely when there are no denies -> the RPC uses its
      // default null -> the exact LEGACY idempotency fingerprint (backward compat).
      if (denies.isNotEmpty) 'p_capabilities': denies,
    };
    final Object? raw;
    try {
      raw = await _t.invoke('create_staff_member', params);
    } on SyncTransportException catch (e) {
      return Failure(_mapTransport(e));
    } catch (_) {
      return const Failure(AdminTransient());
    }
    if (raw is! Map || raw['ok'] != true) return Failure(_mapError(raw));
    return Success(
      StaffMember(
        employeeProfileId: (raw['employee_profile_id'] ?? '').toString(),
        displayName: name,
        role: role,
        hasPin: false,
        employmentStatus: 'active',
        capabilities: role == MembershipRole.cashier
            ? (capabilities ?? const StaffCapabilities())
            : null,
      ),
    );
  }

  @override
  Future<AdminResult<void>> setPin({
    required String employeeProfileId,
    required String pin,
  }) async {
    if (!RegExp(r'^[0-9]{4,8}$').hasMatch(pin)) {
      return const Failure(AdminValidation('pin'));
    }
    final Object? raw;
    try {
      raw = await _t.invoke('set_employee_pin', <String, dynamic>{
        // A FRESH request id per submission (per-call nonce; review fix): the
        // id carries NO PIN-derived material — a fast digest of a 4-8 digit
        // PIN would be brute-forceable from the server's idempotency ledger —
        // and every press is a distinct rotation (no stale-replay no-op).
        'p_client_request_id': _requestId('set-pin', [employeeProfileId]),
        'p_employee_profile_id': employeeProfileId,
        'p_pin': pin,
      });
    } on SyncTransportException catch (e) {
      return Failure(_mapTransport(e));
    } catch (_) {
      return const Failure(AdminTransient());
    }
    if (raw is! Map || raw['ok'] != true) return Failure(_mapError(raw));
    return const Success(null);
  }

  @override
  Future<AdminResult<void>> setCapabilities({
    required String employeeProfileId,
    required StaffCapabilities capabilities,
  }) async {
    // POS-CASH-DRAWER-MANUAL-OPEN-001: on a server known to have the drawer
    // argument the toggle is always sent. Until then (the window between a
    // Dashboard deploy and the migration) it rides the call ONLY when it
    // differs from the last loaded state (or that state is unknown): the
    // server reads an omitted p_open_cash_drawer as "leave unchanged", so a
    // save that never touched the drawer switch still works on the old
    // 8-arg function, and a real change fails visibly instead of vanishing.
    final previous = _loadedCapabilities[employeeProfileId];
    final sendDrawer =
        _serverHasDrawerArg ||
        previous == null ||
        previous.openCashDrawer != capabilities.openCashDrawer;
    final Object? raw;
    try {
      raw = await _t.invoke('set_staff_capabilities', <String, dynamic>{
        // A FRESH request id per submission — states are the fingerprint, so
        // toggling back-and-forth is not a stale replay no-op. FULL-COMP-PERMISSION-001:
        // the 4th toggle is part of BOTH this id and the server-side fingerprint,
        // so flipping ONLY full-comp is a real write rather than a stale replay.
        'p_client_request_id': _requestId('set-caps', [
          employeeProfileId,
          '${capabilities.applyDiscount}',
          '${capabilities.voidOrder}',
          '${capabilities.closeShift}',
          '${capabilities.applyFullComp}',
          // PILOT-OPERATIONS-CORRECTIONS-001: the two new toggles are part of the
          // request id (and the server fingerprint), so flipping only one is a real
          // write, not a stale replay.
          '${capabilities.manageMenuAvailability}',
          '${capabilities.manageTableOperations}',
          if (sendDrawer) '${capabilities.openCashDrawer}',
        ]),
        'p_employee_profile_id': employeeProfileId,
        'p_apply_discount': capabilities.applyDiscount,
        'p_void_order': capabilities.voidOrder,
        'p_close_shift': capabilities.closeShift,
        'p_apply_full_comp': capabilities.applyFullComp,
        'p_manage_menu_availability': capabilities.manageMenuAvailability,
        'p_manage_table_operations': capabilities.manageTableOperations,
        if (sendDrawer) 'p_open_cash_drawer': capabilities.openCashDrawer,
      });
    } on SyncTransportException catch (e) {
      return Failure(_mapTransport(e));
    } catch (_) {
      return const Failure(AdminTransient());
    }
    if (raw is! Map || raw['ok'] != true) return Failure(_mapError(raw));
    _loadedCapabilities[employeeProfileId] = capabilities;
    return const Success(null);
  }

  static MembershipRole? _roleOf(String? wire) => switch (wire) {
    'cashier' => MembershipRole.cashier,
    'kitchen_staff' => MembershipRole.kitchenStaff,
    'manager' => MembershipRole.manager,
    'restaurant_owner' => MembershipRole.restaurantOwner,
    'org_owner' => MembershipRole.orgOwner,
    'accountant' => MembershipRole.accountant,
    _ => null,
  };

  static String _wireRole(MembershipRole role) => switch (role) {
    MembershipRole.cashier => 'cashier',
    MembershipRole.kitchenStaff => 'kitchen_staff',
    MembershipRole.manager => 'manager',
    MembershipRole.restaurantOwner => 'restaurant_owner',
    MembershipRole.orgOwner => 'org_owner',
    MembershipRole.accountant => 'accountant',
  };

  AdminFailure _mapError(Object? raw) {
    if (raw is Map && raw['error'] == 'permission_denied') {
      return const AdminPermissionDenied('role_rank');
    }
    if (raw is Map && raw['error'] == 'invalid_pin') {
      return const AdminValidation('pin');
    }
    if (raw is Map && raw['error'] != null) {
      return AdminConflict(raw['error'].toString());
    }
    return const AdminTransient();
  }

  static AdminFailure _mapTransport(SyncTransportException e) =>
      switch (e.kind) {
        SyncTransportErrorKind.auth => const AdminPermissionDenied('denied'),
        SyncTransportErrorKind.transient => const AdminTransient(),
        SyncTransportErrorKind.server => const AdminTransient(),
        SyncTransportErrorKind.unknown => const AdminTransient(),
      };

  /// RFC-4122-shaped UUID (v5-style) — same pattern as the RF-160 device repo,
  /// with a per-call nonce for EVERY op (two create presses = two staff; every
  /// set-pin press = a fresh rotation; no PIN-derived material anywhere).
  String _requestId(String op, List<String> parts) {
    final seed = [_uid() ?? '', op, ...parts, _nonce().toString()].join('|');
    final bytes = sha256
        .convert(utf8.encode('mvp:staff:$seed'))
        .bytes
        .sublist(0, 16);
    bytes[6] = (bytes[6] & 0x0f) | 0x50;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hx(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hx(0, 4)}-${hx(4, 6)}-${hx(6, 8)}-${hx(8, 10)}-${hx(10, 16)}';
  }

  static int _intentSeq = 0;

  /// A fresh, opaque, UUID-shaped `client_request_id` owned by ONE create intent.
  /// The UI mints one per intent and REUSES it across ambiguous retries (so a lost
  /// response replays rather than creating a second employee), minting a new one
  /// only when the form inputs change.
  static String newClientRequestId() {
    final seed = '${DateTime.now().microsecondsSinceEpoch}:${_intentSeq++}';
    final bytes = sha256
        .convert(utf8.encode('mvp:staff:intent:$seed'))
        .bytes
        .sublist(0, 16);
    bytes[6] = (bytes[6] & 0x0f) | 0x50;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hx(int s, int e) => bytes
        .sublist(s, e)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hx(0, 4)}-${hx(4, 6)}-${hx(6, 8)}-${hx(8, 10)}-${hx(10, 16)}';
  }
}
