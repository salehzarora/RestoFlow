import 'package:flutter/material.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show
        AdminPageHeader,
        AdminPill,
        AdminResult,
        AdminStateView,
        adminFailureMessage,
        adminRoleLabel;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../admin/roster_removal.dart';
import '../admin/settings_topic.dart';
import 'staff_models.dart';
import 'staff_repository.dart';
import 'staff_suspension.dart';

/// The dashboard Staff surface: create PIN-operated staff (cashier / kitchen
/// staff / manager) and set/reset their POS/KDS sign-in PIN.
///
/// SECURITY: the PIN is typed here once, sent over the authenticated TLS
/// transport, and bcrypt-hashed server-side. It is never displayed back,
/// never stored client-side, and the list shows only a has-PIN flag.
class StaffScreen extends StatefulWidget {
  const StaffScreen({
    required this.repository,
    this.platformOwner = false,
    this.platformEditing = false,
    super.key,
  });

  /// The platform visit operates on PIN staff in the selected branch.
  final bool platformOwner;
  final bool platformEditing;

  final StaffRepository repository;

  @override
  State<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends State<StaffScreen> {
  bool _showSuspended = false;
  late Future<AdminResult<List<StaffMember>>> _future = widget.repository
      .load();

  void _reload() {
    // Braces, not an arrow: the setState callback must not RETURN the future.
    setState(() {
      _future = widget.repository.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          title: l10n.staffTitle,
          subtitle: l10n.staffSubtitle,
          icon: Icons.badge_outlined,
          actions: [
            FilledButton.icon(
              key: const Key('staff-add'),
              onPressed: () => _showCreateDialog(context),
              icon: const Icon(
                Icons.person_add_alt,
                size: RestoflowIconSizes.sm,
              ),
              label: Text(l10n.staffAdd),
            ),
          ],
        ),
        Expanded(
          child: FutureBuilder<AdminResult<List<StaffMember>>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done || !snap.hasData)
                return AdminStateView.loading();
              return snap.data!.fold(
                (staff) => _list(context, staff),
                (failure) => AdminStateView.fromFailure(
                  context,
                  failure,
                  onRetry: _reload,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  bool _canManage(StaffMember member) =>
      (!widget.platformOwner || widget.platformEditing) &&
      kProvisionableStaffRoles.contains(member.role) &&
      (member.isActive || member.isSuspended) &&
      member.employeeProfileId.trim().isNotEmpty;

  Widget? _suspensionAction(StaffMember member) {
    final repository = widget.repository;
    if (!_canManage(member) ||
        repository is! StaffSuspension ||
        !(repository as StaffSuspension).canSuspendStaff) {
      return null;
    }
    return StaffSuspensionButton(
      key: Key(
        'staff-${member.isActive ? 'suspend' : 'reactivate'}-${member.employeeProfileId}',
      ),
      member: member,
      platformOwner: widget.platformOwner,
      repository: repository as StaffSuspension,
      onChanged: () {
        _showSuspended = true;
        _reload();
      },
    );
  }

  Widget? _removeAction(StaffMember member) {
    final repository = widget.repository;
    if (!_canManage(member) ||
        repository is! StaffRemoval ||
        !(repository as StaffRemoval).canRemoveStaff)
      return null;
    return RosterRemovalButton(
      key: Key('remove-staff-${member.employeeProfileId}'),
      name: member.displayName,
      platformOwner: widget.platformOwner,
      remove: () =>
          (repository as StaffRemoval).removeStaff(member.employeeProfileId),
      onRemoved: _reload,
    );
  }

  Widget _list(BuildContext context, List<StaffMember> staff) {
    final l10n = AppLocalizations.of(context);
    if (staff.isEmpty) {
      return AdminStateView(
        icon: Icons.badge_outlined,
        title: l10n.staffEmptyTitle,
        body: l10n.staffEmptyBody,
      );
    }
    final missingPins = staff.where((s) => s.isActive && !s.hasPin).isNotEmpty;
    final suspended = staff.where((s) => s.isSuspended).toList();
    final copy = SettingsCopy(context);
    return ListView(
      padding: const EdgeInsetsDirectional.fromSTEB(
        RestoflowSpacing.lg,
        0,
        RestoflowSpacing.lg,
        RestoflowSpacing.xxl,
      ),
      children: [
        if (widget.platformOwner) ...[
          RestoflowNoticeBanner(
            icon: Icons.lock_outline,
            body: SettingsCopy(context).staffProtection,
          ),
          const SizedBox(height: RestoflowSpacing.md),
        ],
        if (missingPins) ...[
          RestoflowNoticeBanner(
            tone: RestoflowTone.warning,
            icon: Icons.pin_outlined,
            body: l10n.staffNoPinWarning,
          ),
          const SizedBox(height: RestoflowSpacing.md),
        ],
        if (suspended.isNotEmpty) ...[
          ExpansionTile(
            key: const Key('staff-suspended-section'),
            initiallyExpanded:
                _showSuspended || suspended.length == staff.length,
            onExpansionChanged: (visible) => _showSuspended = visible,
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.visibility_off_outlined),
            title: Text(
              copy.label((
                'المستبعدون مؤقتًا (${suspended.length})',
                'עובדים בהשעיה זמנית (${suspended.length})',
                'Temporarily suspended (${suspended.length})',
              )),
            ),
            subtitle: Text(
              copy.label((
                'مخفيون من شاشات تسجيل الدخول في الفرع.',
                'מוסתרים ממסכי הכניסה בסניף.',
                'Hidden from branch sign-in screens.',
              )),
            ),
            children: [for (final member in suspended) _card(context, member)],
          ),
          const SizedBox(height: RestoflowSpacing.md),
        ],
        for (final member in staff)
          if (!member.isSuspended) _card(context, member),
      ],
    );
  }

  Widget _card(BuildContext context, StaffMember member) => Padding(
    key: ValueKey(member.employeeProfileId),
    padding: const EdgeInsetsDirectional.only(bottom: RestoflowSpacing.sm),
    child: _StaffCard(
      member: member,
      suspensionAction: _suspensionAction(member),
      removeAction: _removeAction(member),
      onSetPin:
          !widget.platformOwner ||
              kProvisionableStaffRoles.contains(member.role)
          ? () => _showPinDialog(context, member)
          : null,
      onEditCapabilities:
          member.isCashier &&
              (!widget.platformOwner || member.capabilities != null)
          ? () => _showCapabilitiesDialog(context, member)
          : null,
    ),
  );

  Future<void> _showCreateDialog(BuildContext context) => showDialog<void>(
    context: context,
    useRootNavigator: !widget.platformOwner,
    builder: (_) => _CreateStaffDialog(
      onCreate: (name, role, capabilities, clientRequestId) async {
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.of(context);
        // STAFF-CASHIER-PERMISSIONS-001: a SINGLE atomic backend call creates the
        // cashier AND persists any initial deny overrides in one transaction, keyed
        // by the UI-owned stable clientRequestId (an ambiguous retry replays rather
        // than creating a second employee). On success -> null (the dialog pops);
        // on failure -> a localized message (the dialog stays open, values kept).
        final result = await widget.repository.create(
          displayName: name,
          role: role,
          capabilities: capabilities,
          clientRequestId: clientRequestId,
        );
        if (!mounted) return l10n.staffTitle;
        return result.fold((_) {
          messenger.showSnackBar(SnackBar(content: Text(l10n.staffCreated)));
          _reload();
          return null;
        }, (failure) => adminFailureMessage(l10n, failure));
      },
    ),
  );

  Future<void> _showCapabilitiesDialog(
    BuildContext context,
    StaffMember member,
  ) => showDialog<void>(
    context: context,
    useRootNavigator: !widget.platformOwner,
    builder: (_) => _CapabilitiesDialog(
      member: member,
      onSave: (capabilities) async {
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.of(context);
        final result = await widget.repository.setCapabilities(
          employeeProfileId: member.employeeProfileId,
          capabilities: capabilities,
        );
        if (!mounted) return;
        result.fold(
          (_) {
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.staffCapabilitiesSaved)),
            );
            _reload();
          },
          (failure) => messenger.showSnackBar(
            SnackBar(content: Text(adminFailureMessage(l10n, failure))),
          ),
        );
      },
    ),
  );

  Future<void> _showPinDialog(BuildContext context, StaffMember member) =>
      showDialog<void>(
        context: context,
        useRootNavigator: !widget.platformOwner,
        builder: (_) => _SetPinDialog(
          member: member,
          platformOwner: widget.platformOwner,
          onSave: (pin) async {
            final l10n = AppLocalizations.of(context);
            final messenger = ScaffoldMessenger.of(context);
            final result = await widget.repository.setPin(
              employeeProfileId: member.employeeProfileId,
              pin: pin,
            );
            if (!mounted) return;
            result.fold(
              (_) {
                messenger.showSnackBar(
                  SnackBar(content: Text(l10n.staffPinSaved)),
                );
                _reload();
              },
              (failure) => messenger.showSnackBar(
                SnackBar(content: Text(adminFailureMessage(l10n, failure))),
              ),
            );
          },
        ),
      );
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.onSetPin,
    this.onEditCapabilities,
    this.removeAction,
    this.suspensionAction,
  });

  final StaffMember member;
  final VoidCallback? onSetPin;
  final Widget? removeAction;
  final Widget? suspensionAction;

  /// STAFF-CASHIER-PERMISSIONS-001: opens the cashier capability switches. Null
  /// for non-cashier roles (the toggles apply only to cashiers).
  final VoidCallback? onEditCapabilities;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final identity = Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(RestoflowRadii.md),
          ),
          child: Icon(
            Icons.badge_outlined,
            size: RestoflowIconSizes.lg,
            color: scheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(width: RestoflowSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.displayName,
                style: theme.textTheme.titleMedium,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: RestoflowSpacing.xxs),
              Text(
                adminRoleLabel(l10n, member.role),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    final actions = Wrap(
      spacing: RestoflowSpacing.xs,
      runSpacing: RestoflowSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!member.isActive) ...[
          AdminPill.tone(
            label: l10n.staffInactive,
            tone: member.isSuspended
                ? RestoflowTone.warning
                : RestoflowTone.danger,
            icon: Icons.pause_circle_outline,
          ),
        ],
        AdminPill.tone(
          label: member.hasPin ? l10n.staffPinSet : l10n.staffNoPin,
          tone: member.hasPin ? RestoflowTone.success : RestoflowTone.danger,
          icon: member.hasPin ? Icons.pin_outlined : Icons.priority_high,
        ),
        if (member.isActive && onEditCapabilities != null) ...[
          OutlinedButton.icon(
            key: Key('staff-capabilities-${member.employeeProfileId}'),
            onPressed: onEditCapabilities,
            icon: const Icon(Icons.tune, size: RestoflowIconSizes.sm),
            label: Text(l10n.staffCapabilitiesAction),
          ),
        ],
        if (member.isActive)
          FilledButton.tonalIcon(
            key: Key('staff-pin-${member.employeeProfileId}'),
            onPressed: onSetPin,
            icon: const Icon(Icons.password, size: RestoflowIconSizes.sm),
            label: Text(member.hasPin ? l10n.staffResetPin : l10n.staffSetPin),
          ),

        if (suspensionAction != null) suspensionAction!,
        if (removeAction != null) removeAction!,
      ],
    );
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RestoflowRadii.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RestoflowSpacing.md),
        child: LayoutBuilder(
          builder: (_, constraints) {
            if (constraints.maxWidth < 760) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  identity,
                  const SizedBox(height: RestoflowSpacing.sm),
                  actions,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: identity),
                const SizedBox(width: RestoflowSpacing.md),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * .73,
                  ),
                  child: actions,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Create dialog.
// ---------------------------------------------------------------------------
class _CreateStaffDialog extends StatefulWidget {
  const _CreateStaffDialog({required this.onCreate});

  /// Returns null on success (the dialog pops); a localized error message on
  /// failure (the dialog stays open with inputs preserved). [clientRequestId] is
  /// the stable per-intent idempotency key.
  final Future<String?> Function(
    String displayName,
    MembershipRole role,
    StaffCapabilities capabilities,
    String clientRequestId,
  )
  onCreate;

  @override
  State<_CreateStaffDialog> createState() => _CreateStaffDialogState();
}

class _CreateStaffDialogState extends State<_CreateStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  MembershipRole _role = MembershipRole.cashier;
  // Use the same cashier defaults in both dashboards.
  StaffCapabilities _caps = const StaffCapabilities();
  bool _busy = false;

  // One stable client_request_id per create INTENT: reused across an ambiguous
  // retry of the SAME inputs (idempotent replay -> no duplicate employee); a NEW
  // id is minted when the inputs change so an old id is never reused with
  // different input.
  String? _requestId;
  String? _signature;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  // Every toggle the server fingerprints is part of the retry signature, so
  // changing any of them after a lost response mints a fresh request id rather
  // than reusing one with different input (POS-CASH-DRAWER-MANUAL-OPEN-001).
  String _sig() =>
      '${_name.text.trim()}|${_role.name}|${_caps.applyDiscount},'
      '${_caps.voidOrder},${_caps.closeShift},${_caps.applyFullComp},'
      '${_caps.manageMenuAvailability},${_caps.manageTableOperations},'
      '${_caps.openCashDrawer}';

  Future<void> _submit() async {
    if (_busy) return; // synchronous double-tap guard
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final sig = _sig();
    if (_requestId == null || sig != _signature) {
      _requestId = SupabaseStaffRepository.newClientRequestId();
      _signature = sig;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onCreate(_name.text, _role, _caps, _requestId!);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(); // success
    } else {
      // Failure: keep the dialog OPEN, preserve inputs + switch states, show the
      // localized error, and KEEP _requestId so an unchanged retry replays.
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.staffAdd),
      // POS-CASH-DRAWER-MANUAL-OPEN-001: the permission switches no longer fit
      // a laptop-height viewport, so the dialog scrolls instead of overflowing.
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.staffFieldName,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.adminErrName : null,
            ),
            const SizedBox(height: RestoflowSpacing.md),
            DropdownButtonFormField<MembershipRole>(
              initialValue: _role,
              decoration: InputDecoration(
                labelText: l10n.staffFieldRole,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                for (final role in kProvisionableStaffRoles)
                  DropdownMenuItem(
                    value: role,
                    child: Text(adminRoleLabel(l10n, role)),
                  ),
              ],
              onChanged: (v) => setState(() => _role = v ?? _role),
            ),
            if (_role == MembershipRole.cashier) ...[
              const SizedBox(height: RestoflowSpacing.md),
              _CapabilitiesSwitches(
                value: _caps,
                enabled: !_busy,
                onChanged: (c) => setState(() => _caps = c),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: RestoflowSpacing.md),
              RestoflowNoticeBanner(
                key: const Key('create-staff-error'),
                tone: RestoflowTone.danger,
                icon: Icons.error_outline,
                body: _error!,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.adminCancel),
        ),
        FilledButton(
          key: const Key('staff-add-submit'),
          onPressed: _busy ? null : _submit,
          child: Text(l10n.adminCreate),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Shared cashier-capabilities switches (STAFF-CASHIER-PERMISSIONS-001).
// Switches reflect the effective rights for this cashier. Presentation
// only; the backend is the authoritative gate.
// ---------------------------------------------------------------------------
class _CapabilitiesSwitches extends StatelessWidget {
  const _CapabilitiesSwitches({
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final StaffCapabilities value;
  final ValueChanged<StaffCapabilities> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.staffCapabilitiesTitle, style: theme.textTheme.titleSmall),
        const SizedBox(height: RestoflowSpacing.xxs),
        Text(
          l10n.staffCapabilitiesHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: RestoflowSpacing.xs),
        SwitchListTile(
          key: const Key('cap-apply-discount'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.staffCapApplyDiscount),
          value: value.applyDiscount,
          onChanged: enabled
              ? (v) => onChanged(value.copyWith(applyDiscount: v))
              : null,
        ),
        // FULL-COMP-PERMISSION-001 — deliberately placed DIRECTLY BENEATH the
        // ordinary discount switch and indented under it, because it is not a
        // sibling capability: it is a STRICTLY NARROWER right that only has meaning
        // while ordinary discounts are allowed. The server enforces that ordering
        // (it checks apply_discount first and refuses there), so when discounts are
        // off this switch is disabled and says why, rather than pretending a stored
        // grant still does something.
        Padding(
          padding: const EdgeInsetsDirectional.only(start: RestoflowSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                key: const Key('cap-apply-full-comp'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(l10n.staffCapApplyFullComp),
                subtitle: Text(
                  value.applyDiscount
                      ? l10n.staffCapApplyFullCompHint
                      : l10n.staffCapApplyFullCompNeedsDiscount,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                value: value.applyFullComp,
                // Ineffective without the ordinary discount right — so it is not
                // merely styled as off, it is genuinely not editable.
                onChanged: enabled && value.applyDiscount
                    ? (v) => onChanged(value.copyWith(applyFullComp: v))
                    : null,
              ),
            ],
          ),
        ),
        // ORDER-EDIT-001G (ORDER_EDIT_DESIGN §9.2): the same `void_order`
        // capability also gates removing, reducing or changing items already
        // sent to the kitchen when a cashier edits an order, so the label says
        // so. The key and the payload (`p_void_order`) are unchanged.
        SwitchListTile(
          key: const Key('cap-void-order'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.staffCapVoidOrderAndEdits),
          subtitle: Text(
            l10n.staffCapVoidOrderAndEditsHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          value: value.voidOrder,
          onChanged: enabled
              ? (v) => onChanged(value.copyWith(voidOrder: v))
              : null,
        ),
        SwitchListTile(
          key: const Key('cap-close-shift'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.staffCapCloseShift),
          value: value.closeShift,
          onChanged: enabled
              ? (v) => onChanged(value.copyWith(closeShift: v))
              : null,
        ),
        // PILOT-OPERATIONS-CORRECTIONS-001: two default-ON operational capabilities.
        SwitchListTile(
          key: const Key('cap-manage-menu-availability'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.staffCapManageMenuAvailability),
          value: value.manageMenuAvailability,
          onChanged: enabled
              ? (v) => onChanged(value.copyWith(manageMenuAvailability: v))
              : null,
        ),
        SwitchListTile(
          key: const Key('cap-manage-table-operations'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.staffCapManageTableOperations),
          value: value.manageTableOperations,
          onChanged: enabled
              ? (v) => onChanged(value.copyWith(manageTableOperations: v))
              : null,
        ),
        // POS-CASH-DRAWER-MANUAL-OPEN-001: GRANT-ONLY (default OFF). Opening the
        // drawer outside a sale is a sensitive cash action: every open is logged
        // and the cashier proves their PIN once per session on the POS.
        SwitchListTile(
          key: const Key('cap-open-cash-drawer'),
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.staffCapOpenCashDrawer),
          subtitle: Text(
            l10n.staffCapOpenCashDrawerHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          value: value.openCashDrawer,
          onChanged: enabled
              ? (v) => onChanged(value.copyWith(openCashDrawer: v))
              : null,
        ),
        const SizedBox(height: RestoflowSpacing.xxs),
        // Honest: these switches are cashier-only. A manager/owner already holds
        // every one of these rights BY ROLE and is unaffected by them.
        Text(
          key: const Key('cap-role-note'),
          l10n.staffCapabilitiesRoleNote,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Edit-capabilities dialog for an existing cashier (shows effective values).
// ---------------------------------------------------------------------------
class _CapabilitiesDialog extends StatefulWidget {
  const _CapabilitiesDialog({required this.member, required this.onSave});

  final StaffMember member;
  final Future<void> Function(StaffCapabilities capabilities) onSave;

  @override
  State<_CapabilitiesDialog> createState() => _CapabilitiesDialogState();
}

class _CapabilitiesDialogState extends State<_CapabilitiesDialog> {
  late StaffCapabilities _caps =
      widget.member.capabilities ?? const StaffCapabilities();
  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onSave(_caps);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.staffCapabilitiesTitle),
      // POS-CASH-DRAWER-MANUAL-OPEN-001: scrolls on short viewports (see the
      // create dialog).
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.member.displayName,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: RestoflowSpacing.sm),
          _CapabilitiesSwitches(
            value: _caps,
            enabled: !_busy,
            onChanged: (c) => setState(() => _caps = c),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.adminCancel),
        ),
        FilledButton(
          key: const Key('capabilities-save-button'),
          onPressed: _busy ? null : _submit,
          child: Text(l10n.adminSave),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Set-PIN dialog (obscured input + confirm; never echoes the PIN back).
// ---------------------------------------------------------------------------
class _SetPinDialog extends StatefulWidget {
  const _SetPinDialog({
    required this.member,
    required this.onSave,
    required this.platformOwner,
  });
  final bool platformOwner;

  final StaffMember member;
  final Future<void> Function(String pin) onSave;

  @override
  State<_SetPinDialog> createState() => _SetPinDialogState();
}

class _SetPinDialogState extends State<_SetPinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    await widget.onSave(_pin.text);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(l10n.staffPinDialogTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.member.displayName,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: RestoflowSpacing.xs),
            Text(
              widget.platformOwner
                  ? SettingsCopy(context).label((
                      'الرمز الجديد يتيح الدخول بصلاحيات هذا الموظف الحالية. شاركه مع الموظف فقط.',
                      'הקוד החדש מאפשר כניסה עם הרשאות העובד הקיימות. יש למסור אותו לעובד בלבד.',
                      'This PIN signs in with the employee’s existing permissions. Share it only with this employee.',
                    ))
                  : l10n.staffPinDialogBody,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: RestoflowSpacing.md),
            TextFormField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: l10n.staffFieldPin,
                border: const OutlineInputBorder(),
                isDense: true,
                counterText: '',
              ),
              validator: (v) => RegExp(r'^[0-9]{4,8}$').hasMatch(v ?? '')
                  ? null
                  : l10n.staffPinInvalid,
            ),
            const SizedBox(height: RestoflowSpacing.md),
            TextFormField(
              controller: _confirm,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 8,
              decoration: InputDecoration(
                labelText: l10n.staffFieldPinConfirm,
                border: const OutlineInputBorder(),
                isDense: true,
                counterText: '',
              ),
              validator: (v) => v == _pin.text ? null : l10n.staffPinMismatch,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.adminCancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(l10n.staffSetPin),
        ),
      ],
    );
  }
}
