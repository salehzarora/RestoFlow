import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_core/restoflow_core.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../models/admin_failure.dart';
import '../models/device_models.dart';
import '../models/role_rank.dart';
import '../state/admin_providers.dart';
import '../state/device_pairing_panel.dart';
import '../widgets/admin_common.dart';
import '../widgets/one_time_secret_dialog.dart';

/// The owner Devices surface (RF-113 / RF-112 §4.27–§4.29). Lists devices with a
/// lifecycle status chip and the single next provisioning action; issue + start-
/// session reveal a server one-time secret exactly once. approve = pending→paired,
/// activate = paired→active, start-session requires active; pending→active is
/// impossible (the lifecycle note + the per-status action make this explicit).
class AdminDevicesScreen extends ConsumerStatefulWidget {
  const AdminDevicesScreen({super.key, this.revokedActionBuilder});

  /// Opt-in action for the platform owner's editor only. Restaurant roles
  /// never opt in just by having permission to manage active devices.
  final Widget Function(BuildContext, AdminDevice)? revokedActionBuilder;

  @override
  ConsumerState<AdminDevicesScreen> createState() => _AdminDevicesScreenState();
}

class _AdminDevicesScreenState extends ConsumerState<AdminDevicesScreen>
    with WidgetsBindingObserver {
  bool _refreshOnMount = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A provider can outlive the screen when another listener retains it.
    // Never restart a server-relative expiry countdown from that cached row.
    _refreshOnMount = ref.exists(adminDevicesProvider);
    if (_refreshOnMount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.invalidate(adminDevicesProvider);
        setState(() => _refreshOnMount = false);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(adminDevicesProvider);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final snapshot = ref.watch(adminDevicesProvider);
    final refreshing = _refreshOnMount || snapshot.isLoading;
    final retainOnError =
        snapshot.hasValue &&
        snapshot.hasError &&
        adminFailureOf(snapshot.error!) is AdminTransient;
    final scope = ref.watch(adminScopeProvider);
    final manage = canManage(scope.actingRole);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          title: l10n.adminDevicesTitle,
          subtitle: l10n.adminDevicesSubtitle,
          icon: Icons.devices_outlined,
          actions: [
            FilledButton.icon(
              onPressed: manage
                  ? () => _showCreateDeviceDialog(context, ref)
                  : null,
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.adminCreateDevice),
            ),
          ],
        ),
        SizedBox(
          height: 2,
          child: refreshing && snapshot.hasValue
              ? const LinearProgressIndicator()
              : null,
        ),
        if (retainOnError)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              RestoflowSpacing.lg,
              RestoflowSpacing.sm,
              RestoflowSpacing.lg,
              RestoflowSpacing.sm,
            ),
            child: RestoflowNoticeBanner(
              tone: RestoflowTone.warning,
              body: l10n.adminStateErrorBody,
              action: TextButton.icon(
                onPressed: () => ref.invalidate(adminDevicesProvider),
                icon: const Icon(Icons.refresh),
                label: Text(l10n.adminRetry),
              ),
            ),
          ),
        Expanded(
          key: const ValueKey('devices-list'),
          child: snapshot.when(
            skipError: retainOnError,
            loading: AdminStateView.loading,
            error: (e, _) => AdminStateView.fromFailure(
              context,
              adminFailureOf(e),
              onRetry: () => ref.invalidate(adminDevicesProvider),
            ),
            data: (list) {
              if (list.isEmpty) {
                return AdminStateView(
                  icon: Icons.devices_other_outlined,
                  title: l10n.adminDevicesEmptyTitle,
                  body: l10n.adminDevicesEmptyBody,
                );
              }
              // LIVE-UX-001: keep the ACTIVE list clean — a revoked device is
              // terminal (is_active=false: it cannot pair or re-issue a code), so
              // it does not belong in the main list. Active/pending/paired stay
              // up top; revoked history stays collapsed by default.
              final active = [
                for (final d in list)
                  if (d.status != DeviceLifecycleStatus.revoked) d,
              ];
              final revoked = [
                for (final d in list)
                  if (d.status == DeviceLifecycleStatus.revoked) d,
              ];
              return ListView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  RestoflowSpacing.lg,
                  0,
                  RestoflowSpacing.lg,
                  RestoflowSpacing.xxl,
                ),
                children: [
                  const _LifecycleNote(),
                  const SizedBox(height: RestoflowSpacing.sm),
                  _DeviceCounts(
                    activeCount: active.length,
                    revokedCount: revoked.length,
                  ),
                  const SizedBox(height: RestoflowSpacing.md),
                  for (final d in active)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        bottom: RestoflowSpacing.sm,
                      ),
                      child: _DeviceTile(
                        key: ValueKey(d.id),
                        device: d,
                        canManage: manage,
                        sessionMetadataFresh: !refreshing && !snapshot.hasError,
                      ),
                    ),
                  if (revoked.isNotEmpty) ...[
                    const SizedBox(height: RestoflowSpacing.sm),
                    _RevokedDevicesSection(
                      devices: revoked,
                      revokedActionBuilder: refreshing || snapshot.hasError
                          ? null
                          : widget.revokedActionBuilder,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _LifecycleNote extends StatelessWidget {
  const _LifecycleNote();
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(RestoflowSpacing.md),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(RestoflowRadii.md),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.route_outlined,
            size: RestoflowIconSizes.sm,
            color: scheme.primary,
          ),
          const SizedBox(width: RestoflowSpacing.sm),
          Expanded(
            child: Text(
              l10n.adminLifecycleNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}

/// A small, honest count line above the device list (LIVE-UX-001): how many
/// devices are live vs how many have been revoked (the revoked total only shows
/// when there are any).
class _DeviceCounts extends StatelessWidget {
  const _DeviceCounts({required this.activeCount, required this.revokedCount});

  final int activeCount;
  final int revokedCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Row(
      key: const Key('device-counts'),
      children: [
        Icon(
          Icons.devices_outlined,
          size: RestoflowIconSizes.xs,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: RestoflowSpacing.xs),
        Text(
          dashboardCountsLabel(l10n.adminDevicesShownCount(activeCount)),
          style: style,
        ),
        if (revokedCount > 0) ...[
          Text('  ·  ', style: style),
          Text(
            dashboardCountsLabel(l10n.adminDevicesRevokedCount(revokedCount)),
            style: style,
          ),
        ],
      ],
    );
  }
}

/// Revoked devices never offer pairing or revocation again. The optional
/// history action is independent of ordinary provisioning permissions.
class _RevokedDevicesSection extends StatelessWidget {
  const _RevokedDevicesSection({
    required this.devices,
    required this.revokedActionBuilder,
  });

  final List<AdminDevice> devices;
  final Widget Function(BuildContext, AdminDevice)? revokedActionBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RestoflowRadii.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: ExpansionTile(
        key: const Key('revoked-devices-section'),
        leading: Icon(Icons.block, color: theme.colorScheme.onSurfaceVariant),
        title: Text(l10n.adminDevicesRevokedSection),
        subtitle: Text(
          dashboardCountsLabel(l10n.adminDevicesRevokedCount(devices.length)),
        ),
        childrenPadding: const EdgeInsetsDirectional.fromSTEB(
          RestoflowSpacing.md,
          0,
          RestoflowSpacing.md,
          RestoflowSpacing.md,
        ),
        children: [
          for (final d in devices)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: RestoflowSpacing.sm,
              ),
              child: _DeviceTile(
                key: ValueKey(d.id),
                device: d,
                canManage: false,
                revokedActionBuilder: revokedActionBuilder,
              ),
            ),
        ],
      ),
    );
  }
}

class _DeviceTile extends ConsumerStatefulWidget {
  const _DeviceTile({
    super.key,
    required this.device,
    required this.canManage,
    this.revokedActionBuilder,
    this.sessionMetadataFresh = true,
  });
  final AdminDevice device;
  final bool canManage;
  final Widget Function(BuildContext, AdminDevice)? revokedActionBuilder;
  final bool sessionMetadataFresh;
  @override
  ConsumerState<_DeviceTile> createState() => _DeviceTileState();
}

class _DeviceTileState extends ConsumerState<_DeviceTile> {
  bool _busy = false;
  bool _confirmingCode = false;
  bool _sessionExpiryReached = false;
  bool _codeExpiryReached = false;
  Timer? _sessionExpiryTimer;

  @override
  void initState() {
    super.initState();
    _watchSessionExpiry();
  }

  @override
  void didUpdateWidget(covariant _DeviceTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device != widget.device) _watchSessionExpiry();
  }

  void _watchSessionExpiry() {
    _sessionExpiryTimer?.cancel();
    _sessionExpiryReached = false;
    _codeExpiryReached = false;
    final device = widget.device;
    final serverNow = device.estimatedServerNow;
    if (serverNow == null) return;
    final deadlines = [
      if (device.isSessionActive && device.sessionExpiresAt != null)
        device.sessionExpiresAt!,
      if (device.status == DeviceLifecycleStatus.codeIssued &&
          !device.isCodeExpired &&
          device.codeExpiresAt != null)
        device.codeExpiresAt!,
    ]..sort();
    if (deadlines.isEmpty) return;
    final expiresAt = deadlines.first;
    final remaining = expiresAt.difference(serverNow);
    const maxDelay = Duration(days: 1);
    // Re-read when expiry is reached: activity may have renewed it meanwhile.
    // Cap long delays to stay within web timer limits, using server-relative
    // durations rather than trusting the browser's wall clock.
    _sessionExpiryTimer = Timer(
      remaining > maxDelay ? maxDelay : remaining,
      () {
        if (!mounted) return;
        setState(() {
          _sessionExpiryReached =
              remaining <= maxDelay && expiresAt == device.sessionExpiresAt;
          _codeExpiryReached =
              remaining <= maxDelay && expiresAt == device.codeExpiresAt;
        });
        ref.invalidate(adminDevicesProvider);
      },
    );
  }

  @override
  void dispose() {
    _sessionExpiryTimer?.cancel();
    super.dispose();
  }

  AdminController get _ctrl => ref.read(adminControllerProvider);

  void _onFailure(AdminFailure f) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(adminFailureMessage(l10n, f))));
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<AdminResult<T>> _confirmedAction<T>(
    Future<AdminResult<T>> Function() action,
  ) async {
    try {
      return await action();
    } on StateError {
      // A confirmed dialog can outlive its provider scope/container. Report a
      // safe failure through the captured root messenger rather than throwing.
      return Failure(const AdminTransient());
    }
  }

  Future<void> _replaceCode() => _issueCode(confirmReplacement: true);

  Future<void> _issueCode({bool confirmReplacement = false}) async {
    if (_busy || _confirmingCode) return;
    final l10n = AppLocalizations.of(context);
    final device = widget.device;
    final controller = _ctrl;
    final present = ref.read(devicePairingPanelProvider);
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(rootNavigator.context);
    if (confirmReplacement) {
      setState(() => _confirmingCode = true);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.adminNewCodeForDevice),
          content: Text(l10n.adminNewCodeForDeviceConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.adminCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.adminIssueCode),
            ),
          ],
        ),
      );
      if (mounted) setState(() => _confirmingCode = false);
      if (confirmed != true) return;
    }
    // Confirmation belongs to the selected device, even if a refresh removes
    // its tile. Authorization remains server-side; feedback belongs to the root.
    if (mounted) setState(() => _busy = true);
    final r = await _confirmedAction(
      () => controller.issueEnrollmentCode(device.id),
    );
    if (mounted) setState(() => _busy = false);
    final issued = r.fold<EnrollmentCodeIssued?>((v) => v, (f) {
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(adminFailureMessage(l10n, f))),
        );
      }
      return null;
    });
    if (issued == null || !rootNavigator.mounted) return;
    if (present != null) {
      await present(
        rootNavigator.context,
        PairingPanelRequest(
          deviceLabel: device.label,
          deviceType: device.deviceType,
          code: issued.code,
        ),
      );
      return;
    }
    await OneTimeSecretDialog.show(
      rootNavigator.context,
      title: l10n.adminCodeIssuedTitle,
      subtitle: l10n.adminCodeIssuedSubtitle,
      secret: issued.code,
      icon: Icons.qr_code_2,
      footnote: l10n.adminCodeExpiresNote,
    );
  }

  Future<void> _startSession() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final r = await _ctrl.startDeviceSession(widget.device.id);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold(
      (started) => OneTimeSecretDialog.show(
        context,
        title: l10n.adminTokenStartedTitle,
        subtitle: l10n.adminTokenStartedSubtitle,
        secret: started.token,
        icon: Icons.vpn_key_outlined,
      ),
      _onFailure,
    );
  }

  Future<void> _transition(
    Future<AdminResult<AdminDevice>> Function() op,
  ) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    final r = await op();
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((_) => _snack(l10n.adminDeviceUpdated), _onFailure);
  }

  Future<void> _revoke() async {
    if (_busy || _confirmingCode) return;
    final l10n = AppLocalizations.of(context);
    final controller = _ctrl;
    final deviceId = widget.device.id;
    final rootNavigator = Navigator.of(context, rootNavigator: true);
    final messenger = ScaffoldMessenger.of(rootNavigator.context);
    setState(() => _confirmingCode = true);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.adminRevoke),
        content: Text(l10n.adminRevokeConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.adminCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.adminRevoke),
          ),
        ],
      ),
    );
    if (mounted) setState(() => _confirmingCode = false);
    if (confirmed != true) return;
    if (mounted) setState(() => _busy = true);
    final result = await _confirmedAction(
      () => controller.revokeDevice(deviceId),
    );
    if (mounted) setState(() => _busy = false);
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.fold(
            (_) => l10n.adminDeviceUpdated,
            (failure) => adminFailureMessage(l10n, failure),
          ),
        ),
      ),
    );
  }

  /// Whether the device currently has a revocable pairing/session.
  bool get _revocable => switch (widget.device.status) {
    DeviceLifecycleStatus.codeIssued ||
    DeviceLifecycleStatus.pending ||
    DeviceLifecycleStatus.paired ||
    DeviceLifecycleStatus.active ||
    DeviceLifecycleStatus.suspended => true,
    _ => false,
  };

  /// The single next provisioning action for the current lifecycle status.
  ///
  /// With a REAL backend ([AdminController.supportsManualLifecycle] false) the
  /// device pairs ITSELF by redeeming the code on its own pairing screen
  /// (RF-161), so the manual redeem/approve/activate/start-session simulation is
  /// hidden — only issue-code (and revoke, rendered separately) remain.
  Widget? _action({bool actionInFlight = false}) {
    final l10n = AppLocalizations.of(context);
    if (!widget.canManage) return null;
    final manual = _ctrl.supportsManualLifecycle;
    final id = widget.device.id;
    ({String label, IconData icon, Future<void> Function() run})? spec =
        switch (widget.device.status) {
          // LIVE-UX-001: a REVOKED device is is_active=false, so
          // issue_device_enrollment_code fails closed with 42501 ("device not
          // found, inactive") which the client can only surface as a misleading
          // "you don't have permission" toast. So it is NOT offered here (a
          // revoked device is terminal). none/codeExpired/rejected are still
          // active devices where re-issuing a fresh code is valid.
          DeviceLifecycleStatus.codeExpired when manual => (
            label: l10n.adminIssueCode,
            icon: Icons.qr_code_2,
            run: _issueCode,
          ),
          DeviceLifecycleStatus.none || DeviceLifecycleStatus.rejected => (
            label: l10n.adminIssueCode,
            icon: Icons.qr_code_2,
            run: _issueCode,
          ),
          DeviceLifecycleStatus.codeIssued when manual => (
            label: l10n.adminRedeem,
            icon: Icons.smartphone,
            run: () => _transition(() => _ctrl.redeemEnrollmentCode(id)),
          ),
          DeviceLifecycleStatus.pending when manual => (
            label: l10n.adminApprove,
            icon: Icons.verified_user_outlined,
            run: () => _transition(() => _ctrl.approveDevice(id)),
          ),
          DeviceLifecycleStatus.paired when manual => (
            label: l10n.adminActivate,
            icon: Icons.power_settings_new,
            run: () => _transition(() => _ctrl.activateDevice(id)),
          ),
          DeviceLifecycleStatus.active when manual => (
            label: l10n.adminStartSession,
            icon: Icons.vpn_key_outlined,
            run: _startSession,
          ),
          DeviceLifecycleStatus.active ||
          DeviceLifecycleStatus.codeIssued ||
          DeviceLifecycleStatus.codeExpired => (
            label: l10n.adminNewCodeForDevice,
            icon: Icons.qr_code_2,
            run: _replaceCode,
          ),
          _ => null,
        };
    if (spec == null) return null;
    return FilledButton.tonalIcon(
      onPressed: _busy || _confirmingCode || actionInFlight ? null : spec.run,
      icon: _busy
          ? const RestoflowInlineSpinner(size: 16)
          : Icon(spec.icon, size: RestoflowIconSizes.sm),
      label: Text(spec.label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final actionInFlight = ref.watch(
      adminDeviceActionsInFlightProvider.select(
        (ids) => ids.contains(widget.device.id),
      ),
    );
    final semantic =
        theme.extension<RestoflowSemanticColors>() ??
        RestoflowSemanticColors.of(theme.brightness);
    final visual = deviceStatusVisual(
      context,
      widget.device.isCodeExpired || _codeExpiryReached
          ? DeviceLifecycleStatus.codeExpired
          : widget.device.status,
    );
    final warningStyle = RestoflowTone.warning.styleOf(theme);
    final sessionActive =
        widget.sessionMetadataFresh &&
        widget.device.isSessionActive &&
        !_sessionExpiryReached;
    final sessionExpired =
        widget.sessionMetadataFresh &&
        (widget.device.isSessionExpired ||
            (_sessionExpiryReached &&
                widget.device.status == DeviceLifecycleStatus.active));
    final lastSeen = widget.device.lastSeenAt?.toLocal();
    final material = MaterialLocalizations.of(context);
    final lastActivity = lastSeen == null
        ? '—'
        : '${material.formatShortDate(lastSeen)} '
              '${material.formatTimeOfDay(TimeOfDay.fromDateTime(lastSeen))}';
    // KIOSK-001-DEVICE-088: explicit THREE-way presentation — POS, KDS and
    // KIOSK each get a distinct icon + tinted badge, and an UNKNOWN future
    // type renders a neutral raw-type fallback instead of masquerading as POS.
    final deviceType = widget.device.deviceType.trim().toLowerCase();
    final (
      typeIcon,
      typeBackground,
      typeForeground,
      typeLabel,
    ) = switch (deviceType) {
      'pos' => (
        Icons.point_of_sale,
        semantic.accentContainer,
        semantic.onAccentContainer,
        l10n.adminDeviceTypePos,
      ),
      'kds' => (
        Icons.countertops_outlined,
        semantic.infoContainer,
        semantic.onInfoContainer,
        l10n.adminDeviceTypeKds,
      ),
      'kiosk' => (
        Icons.storefront_outlined,
        semantic.successContainer,
        semantic.onSuccessContainer,
        l10n.adminDeviceTypeKiosk,
      ),
      _ => (
        Icons.devices_other_outlined,
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        widget.device.deviceType,
      ),
    };
    return Card(
      elevation: 0,
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RestoflowRadii.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(RestoflowSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: typeBackground,
                    borderRadius: BorderRadius.circular(RestoflowRadii.md),
                  ),
                  child: Icon(
                    typeIcon,
                    size: RestoflowIconSizes.lg,
                    color: typeForeground,
                  ),
                ),
                const SizedBox(width: RestoflowSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.device.label,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: RestoflowSpacing.xxs),
                      Wrap(
                        spacing: RestoflowSpacing.sm,
                        runSpacing: RestoflowSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AdminPill(
                            label: typeLabel,
                            color: typeForeground,
                            icon: typeIcon,
                          ),
                          Text(
                            widget.device.branchLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: RestoflowSpacing.sm),
                // Flexible, because a Row lays a NON-flex child out with an
                // unbounded main axis: the status pill took its full intrinsic
                // width and the header row ran past the card whenever the name
                // beside it needed room too (most visibly at a doubled text
                // scale). Loose fit — a pill that fits keeps its natural width;
                // one that would not now gets a bounded constraint it can
                // ellipsize inside instead of an overflow.
                Flexible(
                  child: AdminPill.tone(
                    label: visual.label,
                    tone: visual.tone,
                    icon: visual.icon,
                  ),
                ),
              ],
            ),
            if (sessionActive || sessionExpired) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              Row(
                children: [
                  Icon(
                    sessionActive ? Icons.bolt : Icons.timer_off_outlined,
                    size: RestoflowIconSizes.xs,
                    color: sessionActive
                        ? semantic.success
                        : warningStyle.accent,
                  ),
                  const SizedBox(width: RestoflowSpacing.xs),
                  Expanded(
                    child: Text(
                      sessionActive
                          ? l10n.adminSessionOpen
                          : l10n.adminSessionExpired,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: sessionActive
                            ? semantic.success
                            : warningStyle.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: RestoflowSpacing.sm),
            Text(
              '${l10n.adminLastActivityLabel}: $lastActivity',
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            // Real backend: the device redeems its code itself (RF-161) — say so
            // instead of showing a manual redeem button.
            if (!_ctrl.supportsManualLifecycle &&
                widget.device.status == DeviceLifecycleStatus.codeIssued &&
                !widget.device.isCodeExpired &&
                !_codeExpiryReached) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              Row(
                children: [
                  Icon(
                    Icons.smartphone,
                    size: RestoflowIconSizes.xs,
                    color: warningStyle.accent,
                  ),
                  const SizedBox(width: RestoflowSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.adminPairOnDevice,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: warningStyle.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (widget.revokedActionBuilder case final buildAction?) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: buildAction(context, widget.device),
              ),
            ],
            if (widget.canManage && (_revocable || _action() != null)) ...[
              const SizedBox(height: RestoflowSpacing.md),
              // The action row REFLOWS instead of clipping.
              //
              // It used to be `Row(mainAxisAlignment: end)` holding two
              // intrinsically-sized buttons — the danger-ghost Revoke and
              // whichever single lifecycle action the status offers.
              // `mainAxisAlignment` decides where SPARE space goes and does
              // nothing when there is none, and neither child was flexible, so
              // below roughly 540px the pair simply ran past the card: 52/66/29
              // px at 390 in English, 78/74/50 at 390 in Arabic, and still 12
              // and 26 at 430. What that painted over is the point — the
              // striped bar landed on a control that revokes a paired device.
              //
              // A Wrap keeps the identical children, in the identical order,
              // aligned to the identical reading end, and lets the second
              // button drop to its own line when the first no longer leaves
              // room. Deliberately NOT a FittedBox and not an icon-only
              // fallback: both keep the layout "working" by making a
              // destructive control smaller or less legible, which is a worse
              // outcome than a second line.
              Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: RestoflowSpacing.sm,
                runSpacing: RestoflowSpacing.sm,
                children: [
                  if (_revocable)
                    TextButton.icon(
                      style: RestoflowButtonStyles.dangerGhost(context),
                      onPressed: _busy || _confirmingCode || actionInFlight
                          ? null
                          : _revoke,
                      icon: const Icon(
                        Icons.block,
                        size: RestoflowIconSizes.sm,
                      ),
                      label: Text(l10n.adminRevoke),
                    ),
                  if (_action(actionInFlight: actionInFlight)
                      case final action?)
                    action,
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Create-device dialog.
// ---------------------------------------------------------------------------
Future<void> _showCreateDeviceDialog(BuildContext context, WidgetRef ref) =>
    showDialog<void>(
      context: context,
      builder: (_) => _CreateDeviceDialog(ref: ref),
    );

class _CreateDeviceDialog extends StatefulWidget {
  const _CreateDeviceDialog({required this.ref});
  final WidgetRef ref;
  @override
  State<_CreateDeviceDialog> createState() => _CreateDeviceDialogState();
}

class _CreateDeviceDialogState extends State<_CreateDeviceDialog> {
  final _formKey = GlobalKey<FormState>();
  final _label = TextEditingController();
  String _type = 'pos';
  bool _busy = false;

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    final r = await widget.ref
        .read(adminControllerProvider)
        .createDevice(label: _label.text, deviceType: _type);
    if (!mounted) return;
    setState(() => _busy = false);
    final messenger = ScaffoldMessenger.of(context);
    r.fold(
      (_) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.adminDeviceCreated)),
        );
      },
      (f) => messenger.showSnackBar(
        SnackBar(content: Text(adminFailureMessage(l10n, f))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.adminCreateDeviceTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _label,
              decoration: InputDecoration(
                labelText: l10n.adminFieldDeviceLabel,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? l10n.adminErrName : null,
            ),
            const SizedBox(height: RestoflowSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: InputDecoration(
                labelText: l10n.adminFieldDeviceType,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                DropdownMenuItem(
                  value: 'pos',
                  child: Text(l10n.adminDeviceTypePos),
                ),
                DropdownMenuItem(
                  value: 'kds',
                  child: Text(l10n.adminDeviceTypeKds),
                ),
                DropdownMenuItem(
                  value: 'kiosk',
                  child: Text(l10n.adminDeviceTypeKiosk),
                ),
              ],
              onChanged: (v) => setState(() => _type = v ?? _type),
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
          child: Text(l10n.adminCreate),
        ),
      ],
    );
  }
}
