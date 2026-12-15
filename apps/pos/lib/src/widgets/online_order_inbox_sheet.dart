import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';

import '../format/delivery_copy.dart';
import '../format/pos_numbers.dart';
import '../state/fulfillment_feed.dart';
import 'online_order_tabs.dart';
import 'fulfillment_queue.dart';
import 'pos_contact.dart';
import '../data/online_order_inbox.dart';
import '../design/pos_visual_tokens.dart';
import '../media/background_order_alert_bridge.dart';
import '../format/money_format.dart';
import '../media/pos_media_image.dart';
import 'background_alert_activation_panel.dart';
import '../state/online_order_inbox_controller.dart';
import '../state/background_order_alerts.dart';
import '../state/pos_menu_provider.dart';
import '../state/pos_offline_state.dart';
import '../state/print_notice_review.dart';
import '../spool/online_order_print_hooks.dart'
    show
        WebOrderPrintOutcome,
        WebOrderPrintHistory,
        onlineInboxPrintRecoveryProvider;

// Existing localized kitchen-printer vocabulary; sent is transport evidence,
// never a claim that paper physically printed. No automatic-retry control.
String? _printOutcomeText(
  AppLocalizations l10n,
  WebOrderPrintOutcome outcome,
) => switch (outcome) {
  WebOrderPrintOutcome.sent => l10n.posKitchenTicketPrintedSnack,
  WebOrderPrintOutcome.reconciliationRequired ||
  WebOrderPrintOutcome.busy => l10n.kioskKitchenLastPossibly,
  WebOrderPrintOutcome.blocked => l10n.posKitchenPrinterNotConfiguredSnack,
  WebOrderPrintOutcome.failed => l10n.kioskKitchenLastFailed,
  WebOrderPrintOutcome.attention => l10n.posKitchenTicketPrintFailedSnack,
  WebOrderPrintOutcome.unavailable => l10n.posKitchenTicketPrintFailedSnack,
  WebOrderPrintOutcome.kds => null,
};

// Refresh the read-only Android projection on each successful discovery poll,
// including resume. A former pairing's result can never mark a new till ready.
final inboxDeviceRingReadyProvider = FutureProvider.autoDispose
    .family<bool?, String>((ref, identity) async {
      ref.watch(
        onlineOrderInboxControllerProvider.select((s) => s.branchStatusReadAt),
      );
      ref.watch(
        backgroundOrderAlertsProvider.select(
          (s) => (s.enabled, s.checking, s.deviceMode, s.lastVerifiedAt),
        ),
      );
      final bridge = ref.watch(backgroundOrderAlertBridgeProvider);
      if (bridge is! BackgroundOrderAlertRingReadiness) return false;
      try {
        return await (bridge as BackgroundOrderAlertRingReadiness)
            .ringReady(identity)
            .timeout(const Duration(seconds: 2));
      } catch (_) {
        return null;
      }
    });

/// One visible entry owns lifecycle signals; polling itself lives only in the
/// singleton controller. The compact variant shares the existing navbar row.
class OnlineOrderInboxButton extends ConsumerStatefulWidget {
  const OnlineOrderInboxButton({super.key, this.compact = false});
  final bool compact;
  @override
  ConsumerState<OnlineOrderInboxButton> createState() => _InboxButtonState();
}

class _InboxButtonState extends ConsumerState<OnlineOrderInboxButton>
    with WidgetsBindingObserver {
  bool _opening = false;
  OnlineOrderInboxController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller = ref.read(onlineOrderInboxControllerProvider.notifier);
      if (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        _controller!.onResume();
        ref.read(backgroundOrderAlertsProvider.notifier).onResume();
        unawaited(_consumeNotificationTap());
      } else {
        _controller!.onPaused();
        ref.read(backgroundOrderAlertsProvider.notifier).onPaused();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller?.onResume();
      ref.read(backgroundOrderAlertsProvider.notifier).onResume();
      unawaited(_consumeNotificationTap());
    } else {
      _controller?.onPaused();
      final alerts = ref.read(backgroundOrderAlertsProvider.notifier);
      if (state == AppLifecycleState.inactive) {
        alerts.onInactive();
      } else {
        alerts.onPaused();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.onPaused();
    super.dispose();
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    try {
      unawaited(
        ref.read(onlineOrderInboxControllerProvider.notifier).refresh(),
      );
      await OnlineOrderInboxSheet.show(context);
    } finally {
      _opening = false;
    }
  }

  Future<void> _consumeNotificationTap() async {
    final tapped = await ref
        .read(backgroundOrderAlertsProvider.notifier)
        .consumeInboxTap();
    if (mounted &&
        tapped &&
        ref.read(onlineOrderInboxIdentityProvider) != null) {
      await _open();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(onlineOrderInboxControllerProvider);
    final alerts = ref.watch(backgroundOrderAlertsProvider);
    final identity = ref.watch(onlineOrderInboxIdentityProvider);
    final online =
        ref.watch(posOfflineModeProvider.select((s) => s.phase)) ==
        PosOfflinePhase.online;
    final now = ref.read(onlineOrderInboxControllerProvider.notifier).now();
    final sample = state.branchStatusReadAt;
    final fresh =
        sample != null &&
        !now.isBefore(sample) &&
        now.difference(sample) <=
            OnlineOrderInboxController.defaultPollInterval * 2;
    var status = identity != null && online && fresh
        ? state.branchStatus
        : OnlineInboxBranchStatus.unknown;
    if (status == OnlineInboxBranchStatus.open) {
      if (alerts.checking ||
          alerts.busy ||
          alerts.failureReason == BackgroundOrderAlertFailure.unavailable) {
        status = OnlineInboxBranchStatus.unknown;
      } else if (!alerts.enabled ||
          alerts.authorizationExpired ||
          identity == null) {
        status = OnlineInboxBranchStatus.alertsDisabled;
      } else {
        final ready = ref
            .watch(inboxDeviceRingReadyProvider(identity))
            .valueOrNull;
        status = switch (ready) {
          true => OnlineInboxBranchStatus.open,
          false => OnlineInboxBranchStatus.alertsDisabled,
          null => OnlineInboxBranchStatus.unknown,
        };
      }
    }
    final description = switch (status) {
      OnlineInboxBranchStatus.open => l10n.posInboxRingReady,
      OnlineInboxBranchStatus.alertsDisabled => l10n.posInboxRingUnavailable,
      OnlineInboxBranchStatus.closed => l10n.posInboxOrderingClosed,
      OnlineInboxBranchStatus.unknown => checkingAlertLabel(context),
    };
    ref.listen(
      onlineOrderInboxControllerProvider.select(
        (s) => (s.printOutcome, s.printResultSequence),
      ),
      (previous, next) {
        final (outcome, _) = next;
        if (outcome == null || next == previous) return;
        final message = _printOutcomeText(l10n, outcome);
        if (message != null)
          ScaffoldMessenger.maybeOf(
            context,
          )?.showSnackBar(SnackBar(content: Text(message)));
      },
    );
    // Keep the durable, read-only projection current, but never announce it as
    // a fresh print attempt on polling, resume, or reopening the Inbox. It stays
    // discoverable in the Inbox until genuine matching evidence resolves it.
    ref.watch(onlineInboxPrintRecoveryProvider);
    final count = state.pendingCountAt(now);
    final colors =
        ThemeData.estimateBrightnessForColor(
              PosThemePair.of(context).primary,
            ) ==
            Brightness.dark
        ? RestoflowSemanticColors.dark
        : RestoflowSemanticColors.light;
    final label =
        '${l10n.posOnlineInboxTitle}, $description, ${posCount(count)}';
    final icon = Badge(
      isLabelVisible: count > 0,
      label: Text(l10n.posOnlineInboxCount(count, state.hasMore ? '+' : '')),
      child: Icon(
        Icons.shopping_bag_outlined,
        color: switch (status) {
          OnlineInboxBranchStatus.open => colors.success,
          OnlineInboxBranchStatus.unknown => colors.warning,
          _ => colors.danger,
        },
      ),
    );
    if (widget.compact) {
      return IconButton(
        key: const Key('online-inbox-button'),
        tooltip: '${l10n.posOnlineInboxTitle} — $description',
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        style: const ButtonStyle(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: _open,
        icon: Semantics(label: label, child: icon),
      );
    }
    return Semantics(
      button: true,
      label: label,
      child: TextButton.icon(
        key: const Key('online-inbox-button'),
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.onPrimary,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        onPressed: _open,
        icon: icon,
        label: Text(
          l10n.posOnlineInboxTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _BackgroundOrderAlertControl extends ConsumerStatefulWidget {
  const _BackgroundOrderAlertControl();
  @override
  ConsumerState<_BackgroundOrderAlertControl> createState() =>
      _BackgroundOrderAlertControlState();
}

class _BackgroundOrderAlertControlState
    extends ConsumerState<_BackgroundOrderAlertControl> {
  bool _confirming = false;

  String _feedback(AppLocalizations l10n, BackgroundOrderAlertState alerts) {
    if (alerts.authorizationExpired ||
        alerts.failureReason ==
            BackgroundOrderAlertFailure.registrationInvalidSession) {
      return l10n.posBackgroundOrderAlertsSignIn;
    }
    if (!alerts.failed) return l10n.posBackgroundOrderAlertsHelp;
    return switch (alerts.failureReason) {
      BackgroundOrderAlertFailure.permissionDenied ||
      BackgroundOrderAlertFailure.notificationsDisabled =>
        l10n.posBackgroundOrderAlertsPermissionBlocked,
      BackgroundOrderAlertFailure.channelUnavailable ||
      BackgroundOrderAlertFailure.channelImportanceTooLow ||
      BackgroundOrderAlertFailure.channelSoundMissing =>
        l10n.posBackgroundOrderAlertsChannelBlocked,
      BackgroundOrderAlertFailure.firebaseUnavailable =>
        l10n.posBackgroundOrderAlertsFirebaseUnavailable,
      BackgroundOrderAlertFailure.tokenUnavailable =>
        l10n.posBackgroundOrderAlertsTokenUnavailable,
      BackgroundOrderAlertFailure.registrationDisabled =>
        l10n.posBackgroundOrderAlertsRegistrationDisabled,
      BackgroundOrderAlertFailure.registrationRejected =>
        l10n.posBackgroundOrderAlertsRegistrationRejected,
      BackgroundOrderAlertFailure.registrationUncertain =>
        l10n.posBackgroundOrderAlertsRegistrationUncertain,
      BackgroundOrderAlertFailure.bindingFailed =>
        l10n.posBackgroundOrderAlertsBindingFailed,
      BackgroundOrderAlertFailure.cleanupFailed =>
        l10n.posBackgroundOrderAlertsCleanupFailed,
      _ => l10n.posBackgroundOrderAlertsUnavailable,
    };
  }

  Future<void> _change(bool value, {bool replaceTemporary = false}) async {
    final controller = ref.read(backgroundOrderAlertsProvider.notifier);
    if (!value) {
      await controller.setEnabled(false);
      return;
    }
    if (_confirming || ref.read(backgroundOrderAlertsProvider).busy) return;
    final identity = ref.read(onlineOrderInboxIdentityProvider);
    var generation = controller.authorityGeneration;
    setState(() => _confirming = true);
    try {
      final shiftSupported = controller.supportsShiftAlerts;
      if (replaceTemporary) {
        // The employee explicitly chose to replace the older session grant.
        // Native keeps exactly one local sound owner throughout the transition.
        final current = ref.read(backgroundOrderAlertsProvider);
        if (!current.enabled || current.shiftPhase != null) return;
        await controller.setEnabled(false);
        if (!mounted || ref.read(onlineOrderInboxIdentityProvider) != identity)
          return;
        generation = controller.authorityGeneration;
      }
      if (shiftSupported) {
        final choice = await chooseShiftAlerts(context, controller);
        if (!mounted ||
            ref.read(onlineOrderInboxIdentityProvider) != identity ||
            controller.authorityGeneration != generation)
          return;
        if (choice == ShiftAlertChoice.failed) return;
        if (choice != ShiftAlertChoice.noApprovedShift &&
            (!replaceTemporary ||
                ref.read(backgroundOrderAlertsProvider).enabled))
          return;
      }
      final l10n = AppLocalizations.of(context);
      final allowed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.posBackgroundOrderAlerts),
          content: Text(
            shiftSupported
                ? sessionAlertFallbackExplanation(context)
                : l10n.posBackgroundOrderAlertsExplanation,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.posBackgroundOrderAlertsEnable),
            ),
          ],
        ),
      );
      if (!mounted ||
          allowed != true ||
          ref.read(onlineOrderInboxIdentityProvider) != identity ||
          controller.authorityGeneration != generation)
        return;
      // Do not hold the dialog guard over native/HTTP work; the controller owns
      // pending/cancellation, and never shows ON before binding succeeds.
      unawaited(controller.setEnabled(true));
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ref.watch(backgroundOrderAlertsProvider);
    if (!alerts.available) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final issue = ref.watch(dutyActivationIssueProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (alerts.checking && !alerts.deviceMode)
          ListTile(
            key: const Key('background-alert-checking'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.posBackgroundOrderAlerts),
            subtitle: Text(checkingAlertLabel(context)),
            trailing: const Icon(Icons.sync),
          )
        else
          SwitchListTile.adaptive(
            key: const Key('background-order-alert-switch'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.posBackgroundOrderAlerts),
            subtitle:
                issue != null &&
                    !alerts.enabled &&
                    !alerts.checking &&
                    !alerts.busy
                ? Semantics(
                    liveRegion: true,
                    child: Text(
                      dutyActivationMessage(context, issue),
                      key: const Key('background-alert-activation-error'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  )
                : Text(
                    alerts.checking
                        ? checkingAlertLabel(context)
                        : _feedback(l10n, alerts),
                  ),
            // A pending check isn't an opt-out. Keep the device preference
            // visible while the separate readiness indicator stays amber.
            value: alerts.enabled || alerts.deviceMode && alerts.checking,
            onChanged: alerts.busy || alerts.checking || _confirming
                ? null
                : _change,
          ),
        BackgroundAlertGrantStatus(
          authorizedUntil: alerts.authorizedUntil,
          expired: alerts.authorizationExpired,
          onDisable: () => _change(false),
        ),
        if (alerts.enabled &&
            alerts.shiftPhase == null &&
            ref
                .read(backgroundOrderAlertsProvider.notifier)
                .supportsShiftAlerts)
          TextButton(
            key: const Key('background-alert-upgrade-session'),
            onPressed: _confirming
                ? null
                : () => _change(true, replaceTemporary: true),
            child: Text(upgradeSessionAlertLabel(context)),
          ),
        const ShiftAlertControl(showPreviewButton: false),
        const BackgroundAlertActivationPanel(),
        if (alerts.busy)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  key: Key('background-order-alert-pending'),
                  strokeWidth: 2,
                ),
              ),
              TextButton(
                key: const Key('background-order-alert-cancel'),
                onPressed: () => _change(false),
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class OnlineOrderInboxSheet extends ConsumerWidget {
  const OnlineOrderInboxSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 1200),
    builder: (_) => const OnlineOrderInboxSheet(),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(onlineOrderInboxIdentityProvider);
    // Recreate local selection and text controllers on every authority change.
    return _InboxContent(key: ValueKey(identity));
  }
}

class _InboxContent extends ConsumerStatefulWidget {
  const _InboxContent({super.key});
  @override
  ConsumerState<_InboxContent> createState() => _InboxContentState();
}

class _InboxContentState extends ConsumerState<_InboxContent> {
  String? _selectedId;
  bool _accepted = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(onlineOrderInboxControllerProvider);
    final recoveryState = ref.watch(onlineInboxPrintRecoveryProvider);
    final recovery = recoveryState.isLoading ? null : recoveryState.valueOrNull;
    final repo = ref.watch(onlineOrderInboxRepositoryProvider);
    final canTrack =
        repo is FulfillmentRepository &&
        ref.watch(onlineOrderInboxIdentityProvider) != null;
    final feed = canTrack
        ? ref.watch(fulfillmentFeedProvider(repo as FulfillmentRepository))
        : null;
    if (feed != null) {
      // Also refresh after an acceptance recovered from a lost response.
      ref.listen(onlineOrderInboxControllerProvider, (previous, next) {
        if (previous?.intent?.decision == OnlineOrderDecision.accept &&
            next.intent == null &&
            !next.deciding) {
          unawaited(feed.refresh());
        }
      });
    }
    final accepted = feed != null && _accepted;
    final printOutcome = state.printOutcome;
    final controller = ref.read(onlineOrderInboxControllerProvider.notifier);
    final selected = state.requests
        .where((r) => r.id == _selectedId)
        .firstOrNull;
    // The rejection route owns keyboard avoidance. Do not shrink the underlying
    // Inbox a second time when that route's keyboard appears.
    final height = max(120.0, MediaQuery.sizeOf(context).height * .9);
    return SafeArea(
      child: SizedBox(
        key: const Key('online-inbox-sheet'),
        height: height,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: height * .5),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.posOnlineInboxTitle,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          IconButton(
                            key: const Key('online-inbox-refresh'),
                            tooltip: l10n.posOnlineInboxRefresh,
                            onPressed: accepted
                                ? feed.busy
                                      ? null
                                      : feed.refresh
                                : state.loading || state.deciding
                                ? null
                                : () {
                                    if (feed != null) unawaited(feed.refresh());
                                    if (state.intent != null) {
                                      unawaited(controller.recoverDecision());
                                    } else {
                                      unawaited(controller.refresh());
                                    }
                                  },
                            icon: const Icon(Icons.refresh),
                          ),
                          IconButton(
                            tooltip: MaterialLocalizations.of(
                              context,
                            ).closeButtonTooltip,
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      if (feed != null)
                        OnlineOrderTabs(
                          accepted: accepted,
                          pendingCount: state.pendingCountAt(controller.now()),
                          acceptedCount: feed.actionableCount,
                          reminderCount: feed.reminderCount,
                          failed: feed.readFailed,
                          onSelect: (track) {
                            if (track && !feed.busy) unawaited(feed.refresh());
                            if (track == accepted) return;
                            setState(() {
                              _accepted = track;
                              _selectedId = null;
                            });
                          },
                        ),
                      if (!accepted) const _BackgroundOrderAlertControl(),
                      if (state.loading || state.deciding)
                        LinearProgressIndicator(
                          semanticsLabel: state.deciding
                              ? l10n.posOnlineInboxChecking
                              : l10n.posOnlineInboxLoading,
                        ),
                      if (printOutcome != null &&
                          _printOutcomeText(l10n, printOutcome) != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            _printOutcomeText(l10n, printOutcome)!,
                            key: const Key('online-inbox-print-status'),
                          ),
                        ),
                      if (recovery != null && recovery.outcome != null)
                        _HistoricalPrintNotice(
                          history: recovery,
                          hasCurrentOutcome: printOutcome != null,
                        ),
                      if (state.uncertain)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            l10n.posOnlineInboxUncertain,
                            key: const Key('online-inbox-uncertain'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        )
                      else if (state.failure != null)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            _failureText(l10n, state.failure!),
                            key: const Key('online-inbox-error'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      if (state.intent != null && !state.deciding)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: OutlinedButton.icon(
                            key: const Key('online-inbox-recover'),
                            onPressed: controller.recoverDecision,
                            icon: const Icon(Icons.sync),
                            label: Text(l10n.posOnlineInboxRecover),
                          ),
                        ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: accepted
                    ? FulfillmentQueue(
                        repository: repo as FulfillmentRepository,
                      )
                    : LayoutBuilder(
                        builder: (context, bounds) {
                          final wide =
                              bounds.maxWidth >= 840 &&
                              MediaQuery.textScalerOf(context).scale(1) < 1.6;
                          final list = _requestList(context, state, controller);
                          final detail = selected == null
                              ? Center(child: Text(l10n.posOnlineInboxSelect))
                              : _RequestDetail(
                                  key: ValueKey(selected.id),
                                  request: selected,
                                  state: state,
                                  onBack: wide
                                      ? null
                                      : () =>
                                            setState(() => _selectedId = null),
                                );
                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(width: 320, child: list),
                                const VerticalDivider(width: 24),
                                Expanded(child: detail),
                              ],
                            );
                          }
                          return selected == null ? list : detail;
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _requestList(
    BuildContext context,
    OnlineOrderInboxState state,
    OnlineOrderInboxController controller,
  ) {
    final l10n = AppLocalizations.of(context);
    if (state.requests.isEmpty) {
      return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(
            state.loading
                ? l10n.posOnlineInboxLoading
                : state.failure != null
                ? _failureText(l10n, state.failure!)
                : l10n.posOnlineInboxEmpty,
            key: const Key('online-inbox-empty'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.separated(
      key: const Key('online-inbox-requests'),
      itemCount: state.requests.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == state.requests.length) {
          return TextButton(
            onPressed: state.loading || state.intent != null
                ? null
                : () => controller.refresh(loadMore: true),
            child: Text(l10n.posOnlineInboxMore),
          );
        }
        final request = state.requests[index];
        final theme = Theme.of(context);
        final selected = request.id == _selectedId;
        return Material(
          key: ValueKey('online-request-${request.id}'),
          color: selected
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: selected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _selectedId = request.id),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _RequestArrival(request: request, now: controller.now()),
                  if (request.delivery case final delivery?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          Icon(
                            Icons.delivery_dining,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.deliveryLabel + ' · ' + delivery.zoneName,
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),
                  Text(
                    request.customerName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    posCountsLabel(l10n.posMenuItemCount(_itemCount(request))),
                    style: theme.textTheme.labelLarge,
                  ),
                  Text(
                    request.items
                        .map(
                          (item) => '${posCount(item.quantity)} × ${item.name}',
                        )
                        .join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 8,
                    children: [
                      for (final item in request.items.take(3))
                        _OrderThumbnail(item: item, size: 46),
                      Text(
                        MoneyFormatter.formatMinor(
                          request.grandTotalMinor,
                          request.currencyCode,
                        ),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 20),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Review changes this notice's presentation only. The unresolved spool row,
/// permanent server fence and fresh print-result SnackBars remain untouched.
class _HistoricalPrintNotice extends ConsumerWidget {
  const _HistoricalPrintNotice({
    required this.history,
    required this.hasCurrentOutcome,
  });
  final WebOrderPrintHistory history;
  final bool hasCurrentOutcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final exact = history.issues.isNotEmpty;
    final reviewState = exact ? ref.watch(printNoticeReviewProvider) : null;
    final view = reviewState?.isLoading == false
        ? reviewState?.valueOrNull
        : null;
    final unreviewed = history.issues
        .where((i) => !(view?.isReviewed(i) ?? false))
        .toList();
    final showNotice =
        history.unidentifiedOutcome != null || unreviewed.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showNotice) ...[
            Text(
              l10n.posOnlineInboxEarlierPrintIssue,
              key: const Key('online-inbox-earlier-print-issue'),
            ),
            Text(
              exact
                  ? l10n.posOnlineInboxPrintHistoryUnresolved
                  : _printOutcomeText(l10n, history.outcome!)!,
              key: Key(
                hasCurrentOutcome
                    ? 'online-inbox-earlier-print-status'
                    : 'online-inbox-print-status',
              ),
            ),
          ],
          if (view?.storageFailed == true || reviewState?.hasError == true)
            Text(
              l10n.posOnlineInboxPrintHistoryReviewFailed,
              key: const Key('online-inbox-print-review-failed'),
            ),
          if (exact)
            ExpansionTile(
              key: const Key('online-inbox-print-history'),
              title: Text(l10n.posOnlineInboxPrintHistory),
              children: [
                for (final issue in history.issues)
                  ListTile(
                    key: ValueKey('print-history-${issue.fingerprint}'),
                    title: Text(
                      l10n.posOnlineInboxPrintHistoryEntry(
                        MaterialLocalizations.of(
                              context,
                            ).formatMediumDate(issue.createdAt.toLocal()) +
                            ' ' +
                            MaterialLocalizations.of(context).formatTimeOfDay(
                              TimeOfDay.fromDateTime(issue.createdAt.toLocal()),
                            ),
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.posOnlineInboxPrintHistoryUnresolved),
                        if (view?.isReviewed(issue) == true)
                          Text(l10n.posOnlineInboxPrintHistoryReviewed),
                        if (issue.reviewable && view?.isReviewed(issue) != true)
                          TextButton(
                            key: ValueKey('review-print-${issue.fingerprint}'),
                            onPressed: view == null || view.saving
                                ? null
                                : () async {
                                    final authority = ref.read(
                                      onlineOrderInboxIdentityProvider,
                                    );
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (dialogContext) => AlertDialog(
                                        title: Text(
                                          l10n.posOnlineInboxPrintHistoryReview,
                                        ),
                                        content: Text(
                                          l10n.posOnlineInboxPrintHistoryConfirm,
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(
                                              dialogContext,
                                            ).pop(false),
                                            child: Text(
                                              MaterialLocalizations.of(
                                                dialogContext,
                                              ).cancelButtonLabel,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.of(
                                              dialogContext,
                                            ).pop(true),
                                            child: Text(
                                              l10n.posOnlineInboxPrintHistoryReview,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true ||
                                        !context.mounted ||
                                        authority !=
                                            ref.read(
                                              onlineOrderInboxIdentityProvider,
                                            ))
                                      return;
                                    // Review ONLY the displayed snapshot, never newly
                                    // fetched/arriving issues or an entire scope.
                                    await ref
                                        .read(
                                          printNoticeReviewProvider.notifier,
                                        )
                                        .review(issue);
                                  },
                            child: Text(l10n.posOnlineInboxPrintHistoryReview),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _RequestDetail extends ConsumerStatefulWidget {
  const _RequestDetail({
    super.key,
    required this.request,
    required this.state,
    this.onBack,
  });
  final OnlineOrderRequest request;
  final OnlineOrderInboxState state;
  final VoidCallback? onBack;
  @override
  ConsumerState<_RequestDetail> createState() => _RequestDetailState();
}

class _RequestDetailState extends ConsumerState<_RequestDetail> {
  bool _rejecting = false;
  bool _accepting = false;

  Future<void> _confirmAcceptance() async {
    if (_accepting || _rejecting) return;
    setState(() => _accepting = true);
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => _AcceptOrderDialog(requestId: widget.request.id),
      );
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  Future<void> _confirmRejection() async {
    if (_rejecting || _accepting) return;
    setState(() => _rejecting = true);
    try {
      await showDialog<void>(
        context: context,
        builder: (_) => _RejectOrderDialog(requestId: widget.request.id),
      );
    } finally {
      if (mounted) setState(() => _rejecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final request = widget.request;
    final state = widget.state;
    final controller = ref.read(onlineOrderInboxControllerProvider.notifier);
    final offline =
        ref.watch(posOfflineModeProvider).phase != PosOfflinePhase.online;
    final expired =
        request.expiredAt(controller.now()) ||
        request.status == OnlineOrderStatus.expired;
    final enabled =
        !offline &&
        !expired &&
        state.intent == null &&
        request.status == OnlineOrderStatus.pending &&
        state.failure != OnlineInboxFailure.invalidSession &&
        state.failure != OnlineInboxFailure.permissionDenied;
    String money(int minor) =>
        MoneyFormatter.formatMinor(minor, request.currencyCode);
    return SingleChildScrollView(
      key: const Key('online-inbox-details'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.onBack != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
                label: Text(l10n.posOnlineInboxBack),
              ),
            ),
          _RequestArrival(request: request, now: controller.now()),
          const SizedBox(height: 12),
          Text(
            request.customerName,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText(
              request.customerPhone,
              key: const Key('online-inbox-contact-phone'),
              onTap: enabled && !_accepting && !_rejecting
                  ? () {
                      if (!identical(
                            state,
                            ref.read(onlineOrderInboxControllerProvider),
                          ) ||
                          request.expiredAt(controller.now()) ||
                          ModalRoute.of(context)?.isCurrent != true)
                        return;
                      unawaited(
                        showPosContact(
                          context,
                          ref,
                          phone: request.customerPhone,
                          customer: request.customerName,
                        ),
                      );
                    }
                  : null,
              style: enabled
                  ? TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      decoration: TextDecoration.underline,
                    )
                  : null,
            ),
          ),
          if (request.delivery case final delivery?
              when !expired && delivery.address.isNotEmpty) ...[
            const SizedBox(height: 12),
            _NotePanel(
              label: l10n.deliveryAddress + ' · ' + delivery.zoneName,
              notes: delivery.address,
            ),
            if (delivery.instructions case final instructions?) ...[
              const SizedBox(height: 8),
              _NotePanel(label: l10n.deliveryNotes, notes: instructions),
            ],
          ],
          const SizedBox(height: 8),
          Text(
            expired
                ? l10n.posOnlineInboxExpired
                : l10n.posOnlineInboxExpires(
                    max(
                      0,
                      request.expiresAt.difference(controller.now()).inMinutes,
                    ),
                  ),
          ),
          const Divider(height: 24),
          Text(
            posCountsLabel(l10n.posMenuItemCount(_itemCount(request))),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          for (final item in request.items) ...[
            _RequestItem(item: item, currencyCode: request.currencyCode),
            const SizedBox(height: 12),
          ],
          if (request.notes?.isNotEmpty == true) ...[
            _NotePanel(
              label: l10n.posOnlineInboxNotes,
              notes: request.notes!,
              key: const Key('online-inbox-order-notes'),
            ),
            const SizedBox(height: 16),
          ],
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _total(l10n.posCartSubtotal, money(request.subtotalMinor)),
                  if (request.deliveryFeeMinor case final fee?) ...[
                    _total(l10n.deliveryFee, money(fee)),
                    Text(
                      l10n.deliveryTaxInclusive,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ] else
                    _total(l10n.posTaxLabel, money(request.taxTotalMinor)),
                  const Divider(height: 20),
                  DefaultTextStyle.merge(
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    child: _total(
                      l10n.posGrandTotal,
                      money(request.grandTotalMinor),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (offline) Text(l10n.posOnlineInboxConnection),
          LayoutBuilder(
            builder: (context, bounds) {
              final actionWidth =
                  bounds.maxWidth < 360 ||
                      MediaQuery.textScalerOf(context).scale(1) >= 1.6
                  ? bounds.maxWidth
                  : (bounds.maxWidth - 12) / 2;
              final style = ButtonStyle(
                minimumSize: WidgetStatePropertyAll(Size(actionWidth, 56)),
                padding: const WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
              );
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: actionWidth,
                    child: FilledButton.icon(
                      key: const Key('online-inbox-accept'),
                      style: style,
                      onPressed: enabled && !_accepting && !_rejecting
                          ? _confirmAcceptance
                          : null,
                      icon: const Icon(Icons.check),
                      label: Text(l10n.posOnlineInboxAccept),
                    ),
                  ),
                  SizedBox(
                    width: actionWidth,
                    child: OutlinedButton.icon(
                      key: const Key('online-inbox-reject'),
                      style: style,
                      onPressed: enabled && !_rejecting && !_accepting
                          ? _confirmRejection
                          : null,
                      icon: const Icon(Icons.close),
                      label: Text(l10n.posOnlineInboxReject),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _total(String label, String amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 16,
      children: [Text(label), Text(amount)],
    ),
  );
}

/// No selection is inferred. Closing this route never creates an intent; only
/// explicit confirmation passes the selected integer to the guarded controller.
class _AcceptOrderDialog extends ConsumerStatefulWidget {
  const _AcceptOrderDialog({required this.requestId});
  final String requestId;

  @override
  ConsumerState<_AcceptOrderDialog> createState() => _AcceptOrderDialogState();
}

class _AcceptOrderDialogState extends ConsumerState<_AcceptOrderDialog> {
  final _custom = TextEditingController();
  int? _quickMinutes;
  bool _submitted = false;

  @override
  void dispose() {
    _custom.clear();
    _custom.dispose();
    super.dispose();
  }

  int? get _minutes {
    if (_quickMinutes != null) return _quickMinutes;
    final text = _custom.text;
    if (text.isEmpty || RegExp(r'[^0-9]').hasMatch(text)) return null;
    final minutes = int.tryParse(text);
    return minutes != null && minutes >= 1 && minutes <= 240 ? minutes : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(onlineOrderInboxControllerProvider);
    final controller = ref.read(onlineOrderInboxControllerProvider.notifier);
    final request = state.requests
        .where((r) => r.id == widget.requestId)
        .firstOrNull;
    final authorized =
        !_submitted &&
        ref.watch(posOfflineModeProvider).phase == PosOfflinePhase.online &&
        state.intent == null &&
        !state.deciding &&
        state.failure != OnlineInboxFailure.invalidSession &&
        state.failure != OnlineInboxFailure.permissionDenied &&
        request != null &&
        request.status == OnlineOrderStatus.pending &&
        !request.expiredAt(controller.now());
    final minutes = _minutes;
    return Dialog(
      key: const Key('online-inbox-accept-dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 600),
        child: SingleChildScrollView(
          key: const Key('online-inbox-accept-scroll'),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.posOnlineInboxPreparationTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Text(l10n.posOnlineInboxPreparationHint),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in const [10, 15, 20, 30, 45, 60])
                    ChoiceChip(
                      key: Key('online-inbox-preparation-$value'),
                      label: Text(l10n.posOnlineInboxPreparationMinutes(value)),
                      selected: _quickMinutes == value,
                      materialTapTargetSize: MaterialTapTargetSize.padded,
                      onSelected: authorized
                          ? (selected) => setState(() {
                              _quickMinutes = selected ? value : null;
                              _custom.clear();
                            })
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('online-inbox-preparation-custom'),
                controller: _custom,
                enabled: authorized,
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                maxLength: 3,
                onChanged: (_) => setState(() => _quickMinutes = null),
                decoration: InputDecoration(
                  labelText: l10n.posOnlineInboxPreparationCustom,
                  errorText: _custom.text.isNotEmpty && minutes == null
                      ? l10n.posOnlineInboxPreparationRange
                      : null,
                ),
              ),
              if (request?.delivery case final delivery? when minutes != null)
                Text(
                  l10n.deliveryEta(minutes, delivery.transitMinutes),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              if (!authorized) ...[
                const SizedBox(height: 12),
                Text(l10n.posOnlineInboxConflict),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  TextButton(
                    key: const Key('online-inbox-accept-cancel'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    key: const Key('online-inbox-accept-confirm'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: authorized && minutes != null
                        ? () {
                            if (_submitted || !mounted) return;
                            setState(() => _submitted = true);
                            unawaited(
                              controller.decide(
                                widget.requestId,
                                OnlineOrderDecision.accept,
                                preparationMinutes: minutes,
                              ),
                            );
                            Navigator.of(context).pop();
                          }
                        : null,
                    child: Text(l10n.posOnlineInboxPreparationConfirm),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A separate route keeps its draft alive across Inbox responsive-layout
/// changes. Dialog applies MediaQuery.viewInsets exactly once; its scrollable
/// content keeps the form and actions reachable with a tablet IME/large text.
class _RejectOrderDialog extends ConsumerStatefulWidget {
  const _RejectOrderDialog({required this.requestId});
  final String requestId;

  @override
  ConsumerState<_RejectOrderDialog> createState() => _RejectOrderDialogState();
}

class _RejectOrderDialogState extends ConsumerState<_RejectOrderDialog> {
  final _reason = TextEditingController();
  bool _submitted = false;

  @override
  void dispose() {
    _reason.clear();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(onlineOrderInboxControllerProvider);
    final controller = ref.read(onlineOrderInboxControllerProvider.notifier);
    final request = state.requests
        .where((r) => r.id == widget.requestId)
        .firstOrNull;
    final authorized =
        !_submitted &&
        ref.watch(posOfflineModeProvider).phase == PosOfflinePhase.online &&
        state.intent == null &&
        !state.deciding &&
        state.failure != OnlineInboxFailure.invalidSession &&
        state.failure != OnlineInboxFailure.permissionDenied &&
        request != null &&
        request.status == OnlineOrderStatus.pending &&
        !request.expiredAt(controller.now());
    final reason = _reason.text.trim();
    final valid =
        reason.isNotEmpty &&
        reason.runes.length <= 240 &&
        !RegExp(r'[\x00-\x1F\x7F]').hasMatch(_reason.text);
    return Dialog(
      key: const Key('online-inbox-reject-dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 520),
        child: SingleChildScrollView(
          key: const Key('online-inbox-reject-scroll'),
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.posOnlineInboxReject,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('online-inbox-rejection-reason'),
                controller: _reason,
                enabled: authorized,
                minLines: 1,
                maxLines: 4,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.posOnlineInboxReason,
                  hintText: l10n.posOnlineInboxReasonHint,
                  counterText: '${reason.runes.length}/240',
                ),
              ),
              if (!authorized) ...[
                const SizedBox(height: 12),
                Text(l10n.posOnlineInboxConflict),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 12,
                runSpacing: 12,
                children: [
                  TextButton(
                    key: const Key('online-inbox-reject-cancel'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      MaterialLocalizations.of(context).cancelButtonLabel,
                    ),
                  ),
                  FilledButton(
                    key: const Key('online-inbox-reject-confirm'),
                    onPressed: authorized && valid
                        ? () {
                            // The controller revalidates request/auth state at
                            // the instant of confirmation and retains one ID on
                            // uncertain responses. No dialog dismissal decides.
                            setState(() => _submitted = true);
                            unawaited(
                              controller.decide(
                                widget.requestId,
                                OnlineOrderDecision.reject,
                                reason: reason,
                              ),
                            );
                            Navigator.of(context).pop();
                          }
                        : null,
                    child: Text(l10n.posOnlineInboxReject),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

int _itemCount(OnlineOrderRequest request) =>
    request.items.fold(0, (count, item) => count + item.quantity);

class _RequestArrival extends StatelessWidget {
  const _RequestArrival({required this.request, required this.now});
  final OnlineOrderRequest request;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final expired =
        request.expiredAt(now) || request.status == OnlineOrderStatus.expired;
    final pending = !expired && request.status == OnlineOrderStatus.pending;
    final localCreated = request.createdAt.toLocal();
    final material = MaterialLocalizations.of(context);
    final arrival = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(localCreated),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          key: ValueKey('online-inbox-status-${request.id}'),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: pending
                ? theme.colorScheme.tertiaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            expired
                ? l10n.posOnlineInboxExpired
                : request.status == OnlineOrderStatus.accepted
                ? l10n.posOrderStatusSubmitted
                : request.status == OnlineOrderStatus.rejected
                ? l10n.posOrderRejectedTitle
                : l10n.posOrderPendingTitle,
            style: theme.textTheme.labelLarge?.copyWith(
              color: pending
                  ? theme.colorScheme.onTertiaryContainer
                  : theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          '$arrival · ${l10n.posOnlineInboxAge(_age(now, request.createdAt))}',
          key: ValueKey('online-inbox-arrival-${request.id}'),
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Images are decoration only. Every textual and monetary field below comes
/// from the submitted snapshot; the current menu contributes only its photo.
class _RequestItem extends StatelessWidget {
  const _RequestItem({required this.item, required this.currencyCode});
  final OnlineOrderItem item;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    String money(int minor) => MoneyFormatter.formatMinor(minor, currencyCode);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OrderThumbnail(item: item, size: 72),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${posCount(item.quantity)} × ${item.name}',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.posCartQtyUnit(
                          item.quantity,
                          money(item.unitPriceMinor),
                        ),
                        style: theme.textTheme.bodySmall,
                      ),
                      Text(
                        money(item.lineTotalMinor),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            for (final option in item.modifiers)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${posCount(option.quantity)} × ${option.name} · ${money(option.priceMinor)}',
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            if (item.notes?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              _NotePanel(
                label: l10n.posModifierItemNoteLabel,
                notes: item.notes!,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NotePanel extends StatelessWidget {
  const _NotePanel({super.key, required this.label, required this.notes});
  final String label;
  final String notes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
        border: BorderDirectional(
          start: BorderSide(color: theme.colorScheme.secondary, width: 3),
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            SelectableText(notes),
          ],
        ),
      ),
    );
  }
}

class _OrderThumbnail extends ConsumerWidget {
  const _OrderThumbnail({required this.item, required this.size});
  final OnlineOrderItem item;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reuse the authenticated, scope-bound POS menu and its already resolved
    // URLs. Never look up by name or accept an image URL from the request.
    final menu = ref.watch(posMenuProvider).asData?.value;
    final menuItem = menu?.items
        .where((m) => m.id == item.menuItemId)
        .firstOrNull;
    final category = menuItem == null
        ? null
        : menu?.categoryOf(menuItem.categoryId);
    final colors = Theme.of(context).colorScheme;
    Widget fallback() => ColoredBox(
      key: ValueKey('online-inbox-image-fallback-${item.menuItemId}'),
      color:
          category?.color.withValues(alpha: .12) ??
          colors.surfaceContainerHighest,
      child: Center(
        child: Icon(
          category?.icon ?? Icons.restaurant_menu,
          color: category?.color ?? colors.onSurfaceVariant,
        ),
      ),
    );
    final url = menuItem?.imageUrl;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: size,
          height: size,
          child: url == null || url.isEmpty
              ? fallback()
              : Image(
                  key: ValueKey('online-inbox-image-${item.menuItemId}'),
                  image: ResizeImage.resizeIfNeeded(
                    (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                    null,
                    posMediaImageProvider(url),
                  ),
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback(),
                ),
        ),
      ),
    );
  }
}

int _age(DateTime now, DateTime created) =>
    max(0, now.difference(created).inMinutes);

String _failureText(AppLocalizations l10n, OnlineInboxFailure failure) =>
    switch (failure) {
      OnlineInboxFailure.unavailable => l10n.posOnlineInboxUnavailable,
      OnlineInboxFailure.transport => l10n.posOnlineInboxConnection,
      OnlineInboxFailure.invalidSession ||
      OnlineInboxFailure.permissionDenied => l10n.posOnlineInboxSession,
      OnlineInboxFailure.requestExpired => l10n.posOnlineInboxExpired,
      OnlineInboxFailure.shiftRequired => l10n.posOnlineInboxShift,
      OnlineInboxFailure.quoteChanged => l10n.posOnlineInboxQuoteChanged,
      OnlineInboxFailure.itemUnavailable ||
      OnlineInboxFailure.modifierSelectionInvalid =>
        l10n.posOnlineInboxItemUnavailable,
      OnlineInboxFailure.decisionConflict ||
      OnlineInboxFailure.notFound => l10n.posOnlineInboxConflict,
      _ => l10n.posOnlineInboxError,
    };
