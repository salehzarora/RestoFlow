/// Each visit is scoped to a single restaurant and audited as the operator.
/// Support agents type a reason. The server records the reason automatically
/// for the designated platform owner and checks the grant again on entry.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/support_access.dart';
import '../state/platform_admin_providers.dart';
import 'hub_widgets.dart';
import 'support_visit_page.dart';

/// Opens a visit with settings locked until explicitly enabled in Dashboard.
class OpenDashboardButton extends ConsumerStatefulWidget {
  const OpenDashboardButton({
    required this.organizationId,
    required this.organizationName,
    required this.restaurantId,
    this.restaurantName,
    this.compact = true,
    this.asChoice = false,
    super.key,
  });

  final String organizationId;
  final String organizationName;

  final String restaurantId;
  final String? restaurantName;

  /// Icon-only in a dense list row; a full labelled button on a detail page.
  final bool compact;
  final bool asChoice;

  @override
  ConsumerState<OpenDashboardButton> createState() =>
      _OpenDashboardButtonState();
}

class _OpenDashboardButtonState extends ConsumerState<OpenDashboardButton> {
  bool _busy = false;

  Future<bool> _ownerCapability(SyncRpcTransport? transport) async {
    if (transport == null) return false;
    try {
      final raw = await transport
          .invoke('platform_owner_capability', const {})
          .timeout(const Duration(seconds: 8));
      return raw is Map && raw['ok'] == true && raw['platform_owner'] == true;
    } catch (_) {
      // Older installations and unavailable checks retain ordinary support.
      return false;
    }
  }

  Future<void> _start() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    final organizationId = widget.organizationId;
    final restaurantId = widget.restaurantId;
    setState(() => _busy = true);
    final launcher = ref.read(platformSupportLauncherProvider);
    final transport = ref.read(platformAdminTransportProvider);
    bool stillSelected() =>
        mounted &&
        organizationId == widget.organizationId &&
        restaurantId == widget.restaurantId &&
        identical(transport, ref.read(platformAdminTransportProvider)) &&
        ModalRoute.of(context)?.isCurrent == true;
    try {
      // Never infer authority from an email or cache a prior account's result.
      final platformOwner =
          launcher is RealPlatformSupportLauncher &&
          await _ownerCapability(transport);
      if (!stillSelected()) return;
      String? reason;
      if (!platformOwner) {
        reason = await showDialog<String>(
          context: context,
          builder: (context) => SupportReasonDialog(
            organizationName: widget.organizationName,
            restaurantName: widget.restaurantName,
          ),
        );
        if (reason == null || !stillSelected()) return;
      }
      final error = await Navigator.of(context, rootNavigator: true)
          .push<VisitFailure>(
            MaterialPageRoute(
              builder: (_) => SupportVisitPage(
                organizationId: organizationId,
                restaurantId: restaurantId,
                platformOwner: platformOwner,
                reason: reason,
                launcher: launcher,
                transport: transport,
              ),
            ),
          );
      // An owner may have removed a revoked device in the embedded dashboard.
      // Refresh the active console snapshot without reusing an old login.
      if (platformOwner && stillSelected()) ref.invalidate(hubProvider);
      if (!mounted || error == null) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          key: const Key('support-failed-snack'),
          content: Text(switch (error) {
            VisitFailure.unavailable => l10n.adminSupportUnavailable,
            VisitFailure.refused => l10n.adminSupportFailed,
            VisitFailure.expired => l10n.supportModeExpired,
            VisitFailure.interrupted => context.tr(
              'تعذّر تأكيد جلسة الدعم. افتح لوحة المطعم من جديد.',
              'לא ניתן לאמת את הפעלת התמיכה. יש לפתוח את לוח הבקרה מחדש.',
              'Could not confirm the support session. Reopen the restaurant dashboard.',
            ),
          }),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onPressed = _busy ? null : _start;
    if (widget.asChoice) {
      return SimpleDialogOption(
        key: Key('choose-dashboard-${widget.restaurantId}'),
        onPressed: onPressed,
        child: Text(widget.restaurantName ?? widget.restaurantId),
      );
    }
    if (!widget.compact) {
      return FilledButton.tonalIcon(
        key: Key('open-dashboard-${widget.organizationId}'),
        onPressed: onPressed,
        icon: const Icon(Icons.dashboard_outlined, size: RestoflowIconSizes.sm),
        label: Text(l10n.adminOpenDashboard),
      );
    }
    return IconButton(
      key: Key('open-dashboard-${widget.restaurantId}'),
      onPressed: onPressed,
      tooltip: l10n.adminOpenDashboard,
      icon: const Icon(Icons.dashboard_outlined, size: RestoflowIconSizes.md),
    );
  }
}

/// Asks for the mandatory reason and states plainly what is about to happen.
class SupportReasonDialog extends StatefulWidget {
  const SupportReasonDialog({
    required this.organizationName,
    this.restaurantName,
    super.key,
  });

  final String organizationName;
  final String? restaurantName;

  @override
  State<SupportReasonDialog> createState() => _SupportReasonDialogState();
}

class _SupportReasonDialogState extends State<SupportReasonDialog> {
  final TextEditingController _reason = TextEditingController();
  bool _showEmptyError = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _reason.text.trim();
    if (value.isEmpty) {
      setState(() => _showEmptyError = true);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final target =
        (widget.restaurantName?.isNotEmpty ?? false) &&
            widget.restaurantName != widget.organizationName
        ? '${widget.organizationName} · ${widget.restaurantName}'
        : widget.organizationName;
    return AlertDialog(
      key: const Key('support-reason-dialog'),
      title: Text(l10n.adminSupportDialogTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: RestoflowPanelWidths.helpPanel,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              target,
              key: const Key('support-dialog-target'),
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: RestoflowSpacing.sm),
            Text(l10n.adminSupportDialogBody),
            const SizedBox(height: RestoflowSpacing.lg),
            TextField(
              key: const Key('support-reason-field'),
              controller: _reason,
              autofocus: true,
              maxLines: 2,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.adminSupportReasonLabel,
                hintText: l10n.adminSupportReasonHint,
                errorText: _showEmptyError
                    ? l10n.adminSupportReasonRequired
                    : null,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('support-reason-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.adminCancel),
        ),
        FilledButton(
          key: const Key('support-reason-confirm'),
          onPressed: _submit,
          child: Text(l10n.adminSupportDialogTitle),
        ),
      ],
    );
  }
}
