import 'package:flutter/material.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_currency/restoflow_currency.dart'
    show currencySelectorLabelIsolated;
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show AdminPageHeader, AdminSectionCard, AdminStateView, adminRoleLabel;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../branding/restaurant_logo_repository.dart';
import '../branding/restaurant_logo_section.dart';
import '../branding/restaurant_logo_storage.dart';
import '../online_orders/online_order_settings_repository.dart';
import '../online_orders/online_order_settings_section.dart';
import '../online_orders/pos_contact_settings.dart';
import '../online_orders/pos_contact_settings_repository.dart';
import '../online_orders/web_delivery_settings.dart';
import '../online_orders/cashier_shift_ring_repository.dart';
import '../online_orders/cashier_shift_ring_section.dart';
import '../quick_notes/quick_notes_repository.dart';
import '../quick_notes/quick_notes_section.dart';
import '../storefront/storefront_section.dart';
import 'settings_directory.dart';
import 'settings_topic.dart';
import '../storefront/seo_consent_repository.dart';
import '../storefront/seo_consent_section.dart';
import '../storefront/seo_consent_operations.dart';
import 'branch_kitchen_workflow_repository.dart';
import 'branch_order_edit_settings_repository.dart';
import 'branch_shift_close_policy_repository.dart';
import 'currency_change_guard.dart';
import 'currency_picker.dart';
import 'order_edit_settings_section.dart';
import 'supabase_settings_repository.dart';
import 'timezone_catalog.dart';
import 'timezone_picker.dart';

/// Honest REAL-mode replacements for the demo-backed Users/Settings tabs
/// (sprint). The demo store must never render fabricated people or values as
/// if they were the signed-in tenant's data — real mode shows what actually
/// exists (the resolved workspace) and says plainly what is not connected yet.

/// Users tab, real mode: there is NO member read API yet (grant/update-role
/// write RPCs exist, but nothing a JWT can list members with), so instead of
/// sample people this states exactly that.
class RealUsersUnavailableView extends StatelessWidget {
  const RealUsersUnavailableView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          title: l10n.adminUsersTitle,
          subtitle: l10n.adminUsersSubtitle,
          icon: Icons.group_outlined,
        ),
        Expanded(
          child: AdminStateView(
            icon: Icons.group_off_outlined,
            title: l10n.dashboardUsersNotConnectedTitle,
            body: l10n.dashboardUsersNotConnectedBody,
          ),
        ),
      ],
    );
  }
}

/// Settings for the signed-in workspace. No demo values or fake controls.
class RealSettingsView extends StatefulWidget {
  const RealSettingsView({
    required this.membership,
    this.currencyCode,
    this.policyRepository,
    this.orderEditSettingsRepository,
    this.onlineOrderSettingsRepository,
    this.cashierShiftRingRepository,
    this.contactSettingsRepository,
    this.settingsRepository,
    this.currencyChangeGuard,
    this.brandingRepository,
    this.brandingStorage,
    this.kitchenWorkflowRepository,
    this.quickNotesRepository,
    this.storefrontSeams,
    this.seoConsentRepository,
    super.key,
  });

  final MembershipContext membership;
  final String? currencyCode;

  /// PRINT-BRANDING-LOGO-001: the receipt-branding read/write seam + blob store.
  /// Null when there is no authenticated transport or no concrete restaurant in
  /// scope — the branding section then shows an honest "unavailable" note.
  final RestaurantLogoRepository? brandingRepository;
  final RestaurantLogoStorage? brandingStorage;

  /// RF-113: the per-branch shift-close policy read/write seam. Null when there
  /// is no authenticated transport or no concrete branch in scope — the toggle
  /// section is then omitted (never a fake control).
  final BranchShiftClosePolicyRepository? policyRepository;

  /// DASHBOARD-PRINTER-ONLY-MODE-TOGGLE-010: the per-branch kitchen-workflow
  /// read/write seam. Null when there is no authenticated transport or no
  /// concrete branch in scope — the section is then omitted entirely rather than
  /// rendered as a control that cannot work.
  final BranchKitchenWorkflowRepository? kitchenWorkflowRepository;

  /// ORDER-EDIT-001G: the per-branch order-editing switches seam. Null when
  /// there is no authenticated transport or no concrete branch in scope — the
  /// section is then omitted entirely.
  final BranchOrderEditSettingsRepository? orderEditSettingsRepository;

  /// The versioned, CAS-protected Online Orders contract for this exact branch.
  /// Omitted without an authenticated concrete branch, and in support mode.
  final OnlineOrderSettingsRepository? onlineOrderSettingsRepository;
  final CashierShiftRingRepository? cashierShiftRingRepository;
  final PosContactSettingsRepository? contactSettingsRepository;

  /// Owner consent for future indexing; separate from publication and orders.
  final SeoConsentRepository? seoConsentRepository;

  /// RF-116: the settings read/write seam for the owner-only editable branch/
  /// restaurant fields. Null when there is no authenticated transport or no
  /// concrete branch in scope — the editable section is then omitted (the honest
  /// read-only workspace view remains). The server enforces the owner gate.
  final SettingsRepository? settingsRepository;

  /// OPS-043 D3: the open-orders / open-shift check run BEFORE an operating
  /// currency change. Null is treated exactly like a failed check — the change
  /// is refused, never silently allowed.
  final CurrencyChangeGuard? currencyChangeGuard;

  /// POS-QUICK-NOTES-124: the restaurant-wide quick-note seam. Null when there
  /// is no authenticated transport or no concrete RESTAURANT in scope — the
  /// section is then omitted entirely rather than rendered as a control that
  /// cannot reach a server. (No branch is required: v1 is restaurant-wide.)
  final QuickNotesRepository? quickNotesRepository;

  /// STOREFRONT-PUBLISH-001: the Storefront editor's seams (profile + media
  /// repositories, branch list, source catalog, Edge Function publisher).
  /// Null when the build does not enable the editor, in platform support
  /// mode, or when there is no authenticated transport or no concrete
  /// restaurant in scope — the Storefront card is then not shown at all
  /// (STOREFRONT-PRODUCTION-ENABLE-001; it used to show a "not connected" note).
  final StorefrontEditorSeams? storefrontSeams;

  @override
  State<RealSettingsView> createState() => RealSettingsViewState();
}

/// Reset every controller, draft, and async callback together on scope change.
class RealSettingsViewState extends State<RealSettingsView> {
  var _key = GlobalKey<_ScopedSettingsState>();

  Object _scope(RealSettingsView view) {
    final m = view.membership;
    return (
      m.id,
      m.organizationId,
      m.restaurantId,
      m.branchId,
      m.role,
      m.status,
      view.storefrontSeams?.scopeIdentity,
    );
  }

  @override
  void didUpdateWidget(RealSettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_scope(oldWidget) != _scope(widget))
      _key = GlobalKey<_ScopedSettingsState>();
  }

  Future<bool> confirmLeave() =>
      _key.currentState?.confirmLeave() ?? Future.value(true);

  @override
  Widget build(BuildContext context) =>
      _ScopedSettings(key: _key, config: widget);
}

class _ScopedSettings extends StatefulWidget {
  const _ScopedSettings({required this.config, super.key});
  final RealSettingsView config;
  @override
  State<_ScopedSettings> createState() => _ScopedSettingsState();
}

class _ScopedSettingsState extends State<_ScopedSettings> {
  RealSettingsView get config => widget.config;
  final _storefrontGuard = StorefrontSettingsGuard();
  final _logoKey = GlobalKey();
  final _seoKey = GlobalKey();
  final _contactKey = GlobalKey();
  final _ringKey = GlobalKey();
  final _deliveryKey = GlobalKey();
  final _editingKey = GlobalKey();
  final _notesKey = GlobalKey();
  var _onlineKey = GlobalKey();
  Key _siteKey = UniqueKey();
  bool _reading = false;
  bool _asking = false;
  late String _savedRestaurant;
  late String _savedBranch;

  bool get _busy =>
      _savingBranch ||
      _savingRestaurant ||
      _savingCurrency ||
      _savingWorkflow ||
      _savingPolicy ||
      _storefrontGuard.busy ||
      OnlineOrderSettingsSection.isSaving(_onlineKey) ||
      PosContactSettingsPanel.isBusy(_contactKey) ||
      CashierShiftRingSection.isBusy(_ringKey) ||
      WebDeliverySettings.isBusy(_deliveryKey) ||
      RestaurantLogoSection.isBusy(_logoKey) ||
      OrderEditSettingsSection.isBusy(_editingKey) ||
      QuickNotesSection.isBusy(_notesKey) ||
      SeoConsentSection.isBusy(_seoKey);

  bool get _dirty =>
      _storefrontGuard.hasPendingChanges ||
      _branchName.text != _savedBranch ||
      _restaurantName.text != _savedRestaurant ||
      _receiptPrefix.text.isNotEmpty ||
      _branchTimezone != null ||
      RestaurantLogoSection.hasPendingChanges(_logoKey) ||
      SeoConsentSection.hasPendingChanges(_seoKey) ||
      OnlineOrderSettingsSection.hasPendingChanges(_onlineKey) ||
      PosContactSettingsPanel.hasPendingChanges(_contactKey) ||
      CashierShiftRingSection.hasPendingChanges(_ringKey) ||
      WebDeliverySettings.hasPendingChanges(_deliveryKey);

  Future<bool> confirmLeave() async {
    if (_asking) return false;
    final copy = SettingsCopy(context);
    if (_busy) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(copy.busy)));
      return false;
    }
    final uncertain =
        _storefrontGuard.hasUncertainResult ||
        OnlineOrderSettingsSection.isBusy(_onlineKey);
    if (!_dirty && !uncertain) return true;
    _asking = true;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('settings-unsaved'),
        title: Text(uncertain ? copy.uncertain : copy.leave),
        actions: [
          TextButton(
            key: const Key('settings-stay'),
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(copy.stay),
          ),
          FilledButton(
            key: const Key('settings-discard'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(copy.discard),
          ),
        ],
      ),
    );
    _asking = false;
    if (!mounted || leave != true || _busy) return false;
    _branchName.text = _savedBranch;
    _restaurantName.text = _savedRestaurant;
    _receiptPrefix.clear();
    _branchTimezone = null;
    _siteKey = UniqueKey();
    _onlineKey = GlobalKey();
    setState(() {});
    return true;
  }

  /// The current policy value; null while loading or after a read failure.
  bool? _shiftCloseEnabled;
  bool _loadingPolicy = false;
  bool _policyReadFailed = false;
  bool _savingPolicy = false;

  /// 010: the branch's CURRENT stored kitchen workflow, read authoritatively
  /// from the server. Null while loading or after a read failure — NEVER
  /// defaulted, because guessing would misdescribe the branch.
  KitchenWorkflowMode? _workflowMode;
  bool _loadingWorkflow = false;
  bool _workflowReadFailed = false;
  bool _savingWorkflow = false;

  /// RF-116: the editable branch/restaurant fields (owner-only).
  final _branchName = TextEditingController();
  final _receiptPrefix = TextEditingController();
  final _restaurantName = TextEditingController();
  SettingsPrefill? _prefill;
  bool _savingBranch = false;
  bool _savingRestaurant = false;

  /// TIMEZONE-GLOBAL-001: the branch timezone to APPLY on the next save, or null
  /// to leave it unchanged. The picker now SHOWS the current zone (from prefill)
  /// so an unset/UTC pilot branch is visible; the owner explicitly picks the
  /// correct IANA zone (e.g. Asia/Jerusalem) to fix branch-local timestamps.
  String? _branchTimezone;
  String? _savedTimezone;

  /// The global IANA catalog for the picker (loaded from `list_timezones`).
  List<TimezoneOption> _timezones = const [];

  /// OPS-043 D1: the restaurant's operating currency AS THE SERVER HAS IT.
  /// Only ever assigned from a prefill read or from a confirmed successful
  /// write — never optimistically, so the row cannot claim a change the
  /// server refused.
  String? _currencyCode;
  bool _currencyIsInherited = true;
  bool _savingCurrency = false;

  /// Only a full owner (org/restaurant) may change branch settings — this
  /// mirrors the server gate (`set_branch_pos_shift_close_enabled` requires
  /// rank >= restaurant_owner). Managers/cashiers see the current value
  /// read-only.
  bool get _canEdit =>
      config.membership.status == 'active' &&
      (config.membership.role == MembershipRole.orgOwner ||
          config.membership.role == MembershipRole.restaurantOwner);

  /// The owner-only editable section is shown only with a settings seam AND a
  /// concrete branch in scope — exactly like the RF-113 toggle. Otherwise the
  /// honest read-only workspace view remains (never a fake form).
  bool get _showEditable =>
      config.settingsRepository != null &&
      _canEdit &&
      config.membership.branchId != null;

  /// A concrete restaurant is in scope, so its name is editable too.
  bool get _hasRestaurant => config.membership.restaurantId != null;

  @override
  void initState() {
    super.initState();
    final repo = config.policyRepository;
    if (repo != null) {
      _loadingPolicy = true;
      _loadPolicy(repo);
    }
    final workflow = config.kitchenWorkflowRepository;
    if (workflow != null) {
      _loadingWorkflow = true;
      _loadWorkflow(workflow);
    }
    // Seed the editable fields with the resolved membership names, then refine
    // them from list_org_structure (the source of truth for the current name).
    _savedBranch = _branchName.text = config.membership.branchName ?? '';
    _savedRestaurant = _restaurantName.text =
        config.membership.restaurantName ?? '';
    final settings = config.settingsRepository;
    if (_showEditable && settings != null) {
      _loadPrefill(settings);
      _loadTimezones(settings);
    }
  }

  @override
  void dispose() {
    _branchName.dispose();
    _receiptPrefix.dispose();
    _restaurantName.dispose();
    super.dispose();
  }

  Future<void> _loadPolicy(BranchShiftClosePolicyRepository repo) async {
    final value = await repo.read();
    if (!mounted) return;
    setState(() {
      _shiftCloseEnabled = value;
      _policyReadFailed = value == null;
      _loadingPolicy = false;
    });
  }

  Future<void> _loadWorkflow(BranchKitchenWorkflowRepository repo) async {
    final value = await repo.read();
    if (!mounted) return;
    setState(() {
      _workflowMode = value;
      _workflowReadFailed = value == null;
      _loadingWorkflow = false;
    });
  }

  /// 010: the owner picked the OTHER workflow. Confirm first (naming the branch,
  /// the old mode and the new one), then write through the guarded RPC.
  ///
  /// Deliberately NOT optimistic: the displayed value is only ever the server's
  /// answer. A denial, a refusal or a transport failure leaves the previously
  /// stored mode on screen, so the control can never imply a change that did not
  /// happen. Re-entrancy is blocked by [_savingWorkflow], so a double press
  /// cannot produce a second write.
  Future<void> _onWorkflowSelected(KitchenWorkflowMode next) async {
    final repo = config.kitchenWorkflowRepository;
    final current = _workflowMode;
    if (repo == null || _savingWorkflow || !_canEdit) return;
    if (current == null || current == next) return;

    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.dashboardKitchenWorkflowConfirmTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.dashboardKitchenWorkflowConfirmBranch(_savedBranch)),
            const SizedBox(height: RestoflowSpacing.xs),
            Text(
              l10n.dashboardKitchenWorkflowConfirmChange(
                _workflowLabel(l10n, current),
                _workflowLabel(l10n, next),
              ),
            ),
            if (next == KitchenWorkflowMode.printerOnly) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              RestoflowNoticeBanner(
                tone: RestoflowTone.warning,
                icon: Icons.print_outlined,
                body: l10n.dashboardKitchenWorkflowPrinterWarning,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            key: const Key('kitchen-workflow-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.dashboardKitchenWorkflowConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _savingWorkflow = true);
    final result = await repo.setMode(next);
    if (!mounted) return;
    setState(() {
      _savingWorkflow = false;
      // Adopt the SERVER's stored value, never the requested one.
      if (result.status == KitchenWorkflowWrite.ok && result.mode != null) {
        _workflowMode = result.mode;
      }
    });
    final message = switch (result.status) {
      KitchenWorkflowWrite.ok => l10n.dashboardKitchenWorkflowSaved,
      KitchenWorkflowWrite.denied => l10n.dashboardKitchenWorkflowDenied,
      KitchenWorkflowWrite.notFound => l10n.dashboardKitchenWorkflowNotFound,
      KitchenWorkflowWrite.invalidMode || KitchenWorkflowWrite.unavailable =>
        l10n.dashboardKitchenWorkflowSaveFailed,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
    // Re-read authoritatively so the screen matches the branch, not the reply.
    if (result.status == KitchenWorkflowWrite.ok) await _loadWorkflow(repo);
  }

  String _workflowLabel(AppLocalizations l10n, KitchenWorkflowMode mode) =>
      switch (mode) {
        KitchenWorkflowMode.kds => l10n.dashboardKitchenWorkflowKdsLabel,
        KitchenWorkflowMode.printerOnly =>
          l10n.dashboardKitchenWorkflowPrinterLabel,
      };

  Future<void> _loadPrefill(SettingsRepository repo) async {
    if (_reading) return;
    setState(() => _reading = true);
    final prefill = await repo.readPrefill();
    if (!mounted) return;
    setState(() {
      _reading = false;
      if (prefill == null) return;
      _prefill = prefill;
      // Overwrite the seeded fallback with the readable current value.
      if (prefill.branchName != null)
        _savedBranch = _branchName.text = prefill.branchName!;
      if (prefill.restaurantName != null) {
        _savedRestaurant = _restaurantName.text = prefill.restaurantName!;
      }
      // OPS-043: the authoritative pair. `config.currencyCode` is already
      // coalesced (and falls back to the demo currency), so it cannot say
      // whether the value is inherited — only this read can.
      _currencyCode = prefill.effectiveCurrency ?? _currencyCode;
      _currencyIsInherited = prefill.currencyIsInherited;
    });
  }

  Future<void> _loadTimezones(SettingsRepository repo) async {
    final zones = await repo.loadTimezones();
    if (!mounted || zones.isEmpty) return;
    setState(() => _timezones = zones);
  }

  // ===========================================================================
  // OPS-043 D1/D2/D3 — Operating currency
  // ===========================================================================

  /// The restaurant's operating currency: the server-read value when we have
  /// one, else the coalesced value the shell resolved. Null only when neither
  /// is known, in which case the row shows an em dash rather than a guess.
  String? get _operatingCurrency => _currencyCode ?? config.currencyCode;

  /// The Operating currency row: what it is now, where it came from, and — for
  /// an owner — a picker that opens the confirmed change flow.
  ///
  /// D2's ordering rule is enforced by the shared module, not here:
  /// [selectableCurrencies] returns only what the app can currently display and
  /// take money in (exponent-2 in Phase 1), and Phase 2 widens it by flipping
  /// one constant.
  /// The Operating currency row: what it is now, where it came from, and — for
  /// an owner — a searchable picker that opens the confirmed change flow.
  ///
  /// D2's ordering rule is enforced by the shared module, not here:
  /// `selectableCurrencies()` returns only what the app can currently display
  /// and take money in (exponent-2 in Phase 1), and Phase 2 widens it by
  /// flipping one constant.
  Widget _operatingCurrencyField(BuildContext context, AppLocalizations l10n) {
    return CurrencyPickerField(
      l10n: l10n,
      currentCode: _operatingCurrency,
      isInherited: _currencyIsInherited,
      busy: _savingCurrency,
      onPicked: (picked) => _onCurrencyPicked(context, l10n, picked),
    );
  }

  /// The full change flow: SAFETY GATE first (D3), then the no-conversion
  /// confirmation, then the write. Picking the value already in force does
  /// nothing at all.
  Future<void> _onCurrencyPicked(
    BuildContext context,
    AppLocalizations l10n,
    String code,
  ) async {
    final repo = config.settingsRepository;
    if (repo == null || _savingCurrency) return;
    final current = _operatingCurrency;
    if (code == current) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _savingCurrency = true);
    try {
      // 1. D3 SAFETY GATE — open orders / open cash shift, fail closed.
      final gate =
          await (config.currencyChangeGuard?.check() ??
              Future.value(const CurrencyChangeGate.unknown()));
      if (!mounted) return;
      if (gate.blocksChange) {
        await _showCurrencyBlocked(context, l10n, gate);
        return;
      }

      // 2. D3 CONFIRMATION — amounts are not converted.
      if (!mounted) return;
      final confirmed = await _confirmCurrencyChange(
        context,
        l10n,
        current,
        code,
      );
      if (!mounted || !confirmed) return;

      // 3. The write. `restaurants.currency_override` for THIS restaurant.
      final result = await repo.saveOperatingCurrency(currencyCode: code);
      if (!mounted) return;
      if (result == SettingsWrite.ok) {
        setState(() {
          _currencyCode = code;
          _currencyIsInherited = false;
        });
      }
      messenger.showSnackBar(
        SnackBar(content: Text(_writeMessage(l10n, result))),
      );
    } finally {
      if (mounted) setState(() => _savingCurrency = false);
    }
  }

  /// D3: the blocked-change message, naming what has to be resolved first.
  /// "Unknown" is reported as its own honest message — never as "all clear".
  Future<void> _showCurrencyBlocked(
    BuildContext context,
    AppLocalizations l10n,
    CurrencyChangeGate gate,
  ) {
    final reasons = <String>[
      if (gate.openOrders > 0)
        dashboardCountsLabel(
          l10n.dashboardSettingsCurrencyBlockedOrders(gate.openOrders),
        ),
      if (gate.openShifts > 0)
        dashboardCountsLabel(
          l10n.dashboardSettingsCurrencyBlockedShifts(gate.openShifts),
        ),
    ];
    if (reasons.isEmpty) {
      reasons.add(l10n.dashboardSettingsCurrencyBlockedUnknown);
    }
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('settings-currency-blocked'),
        title: Text(l10n.dashboardSettingsCurrencyBlockedTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final reason in reasons) Text(reason)],
        ),
        actions: [
          TextButton(
            key: const Key('settings-currency-blocked-close'),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.activityLogClose),
          ),
        ],
      ),
    );
  }

  /// D3: the no-conversion confirmation with an EXPLICIT acknowledgment. The
  /// confirm button stays disabled until the owner ticks it.
  Future<bool> _confirmCurrencyChange(
    BuildContext context,
    AppLocalizations l10n,
    String? from,
    String to,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        var acknowledged = false;
        return StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            key: const Key('settings-currency-confirm'),
            title: Text(l10n.dashboardSettingsCurrencyChangeTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  // Bidi-isolated: in Arabic/Hebrew the two Latin
                  // labels would otherwise swap their brackets and
                  // the owner could not tell which currency is
                  // replacing which.
                  l10n.dashboardSettingsCurrencyChangeFromTo(
                    currencySelectorLabelIsolated(from),
                    currencySelectorLabelIsolated(to),
                  ),
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: RestoflowSpacing.sm),
                Text(l10n.dashboardSettingsCurrencyChangeBody),
                const SizedBox(height: RestoflowSpacing.sm),
                CheckboxListTile(
                  key: const Key('settings-currency-ack'),
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: acknowledged,
                  onChanged: (v) => setLocal(() => acknowledged = v ?? false),
                  title: Text(l10n.dashboardSettingsCurrencyChangeAck),
                ),
              ],
            ),
            actions: [
              TextButton(
                key: const Key('settings-currency-cancel'),
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(l10n.adminCancel),
              ),
              FilledButton(
                key: const Key('settings-currency-apply'),
                onPressed: acknowledged
                    ? () => Navigator.of(ctx).pop(true)
                    : null,
                child: Text(l10n.dashboardSettingsCurrencyChangeConfirm),
              ),
            ],
          ),
        );
      },
    );
    return confirmed ?? false;
  }

  String _writeMessage(
    AppLocalizations l10n,
    SettingsWrite result,
  ) => switch (result) {
    // Reuses the RF-113 save-result strings (applied / role-denied / failed).
    SettingsWrite.ok => l10n.dashboardShiftCloseSaved,
    SettingsWrite.denied => l10n.dashboardShiftCloseDenied,
    SettingsWrite.unavailable => l10n.dashboardShiftCloseSaveFailed,
  };

  Future<void> _saveBranch() async {
    final repo = config.settingsRepository;
    if (repo == null ||
        _savingBranch ||
        _reading ||
        _prefill?.branchStatus == null)
      return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = _branchName.text.trim();
    if (name.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminErrName)));
      return;
    }
    setState(() => _savingBranch = true);
    final prefix = _receiptPrefix.text.trim();
    final result = await repo.saveBranch(
      name: name == _savedBranch.trim() ? null : name,
      // A blank receipt prefix leaves the current value unchanged (null param).
      receiptPrefix: prefix.isEmpty ? null : prefix,
      // Null leaves the timezone unchanged; a picked zone corrects reporting's
      // branch-local bucketing (RF-REPORT-004).
      timezone: _branchTimezone,
    );
    if (!mounted) return;
    setState(() {
      _savingBranch = false;
      if (result == SettingsWrite.ok) {
        _savedBranch = _branchName.text = name;
        _receiptPrefix.clear();
        _savedTimezone = _branchTimezone ?? _savedTimezone;
        _branchTimezone = null;
      }
    });
    messenger.showSnackBar(
      SnackBar(content: Text(_writeMessage(l10n, result))),
    );
  }

  Future<void> _saveRestaurant() async {
    final repo = config.settingsRepository;
    if (repo == null ||
        _savingRestaurant ||
        _reading ||
        _prefill?.restaurantStatus == null)
      return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = _restaurantName.text.trim();
    if (name.isEmpty) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.adminErrName)));
      return;
    }
    setState(() => _savingRestaurant = true);
    final result = await repo.saveRestaurant(name: name);
    if (!mounted) return;
    setState(() {
      _savingRestaurant = false;
      if (result == SettingsWrite.ok)
        _savedRestaurant = _restaurantName.text = name;
    });
    messenger.showSnackBar(
      SnackBar(content: Text(_writeMessage(l10n, result))),
    );
  }

  Future<void> _onToggle(bool next) async {
    final repo = config.policyRepository;
    if (repo == null || _savingPolicy) return;
    final previous = _shiftCloseEnabled;
    setState(() {
      _shiftCloseEnabled = next;
      _savingPolicy = true;
    });
    final result = await repo.setEnabled(next);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _savingPolicy = false;
      if (result != BranchPolicyWrite.ok) _shiftCloseEnabled = previous;
    });
    final message = switch (result) {
      BranchPolicyWrite.ok => l10n.dashboardShiftCloseSaved,
      BranchPolicyWrite.denied => l10n.dashboardShiftCloseDenied,
      BranchPolicyWrite.unavailable => l10n.dashboardShiftCloseSaveFailed,
    };
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final membership = config.membership;
    final online = config.onlineOrderSettingsRepository;
    final contact = config.contactSettingsRepository;
    final restaurant = membership.restaurantId;
    final branch = membership.branchId;
    final active = membership.status == 'active';
    final manage =
        active && (_canEdit || membership.role == MembershipRole.manager);
    final site = config.storefrontSeams;
    final pages = <SettingsTopic, WidgetBuilder>{
      SettingsTopic.workspace: (_) => _workspace(l10n),
      if (_showEditable)
        for (final t in [
          SettingsTopic.branch,
          if (_hasRestaurant) ...[
            SettingsTopic.restaurant,
            SettingsTopic.currency,
          ],
        ])
          t: (_) => _adminEditor(t, l10n),
      if (restaurant != null)
        SettingsTopic.logo: (_) => RestaurantLogoSection(
          key: _logoKey,
          restaurantName: _savedRestaurant,
          repository: config.brandingRepository,
          storage: config.brandingStorage,
          organizationId: membership.organizationId,
          restaurantId: restaurant,
        ),
      if (restaurant != null && site != null)
        for (final t in SettingsTopic.values.where(
          (t) => t.scope == SettingsScope.site,
        ))
          t: (_) => StorefrontSection(
            key: _siteKey,
            guard: _storefrontGuard,
            topic: t,
            embedded: true,
            seams: site,
            defaultDisplayName: _savedRestaurant,
          ),
      if (restaurant != null && config.seoConsentRepository != null)
        SettingsTopic.privacy: (_) => SeoConsentSection(
          key: _seoKey,
          scopeIdentity:
              '${membership.id}|${membership.organizationId}|${membership.restaurantId}|${membership.role.name}|${membership.status}',
          operationScope: SeoConsentOperationScope(
            membershipId: membership.id,
            organizationId: membership.organizationId,
            restaurantId: restaurant,
          ),
          repository: config.seoConsentRepository!,
          restaurantName: _savedRestaurant,
          canManage: active && _canEdit,
        ),
      if (restaurant != null && branch != null && online != null)
        for (final t in [
          SettingsTopic.orders,
          SettingsTopic.alerts,
          SettingsTopic.printing,
        ])
          t: (_) => OnlineOrderSettingsSection(
            key: _onlineKey,
            topic: t,
            repository: online,
            branchName: _savedBranch,
            canManage: manage,
          ),
      if (online is SupabaseOnlineOrderSettingsRepository &&
          manage &&
          (online.organizationId, online.restaurantId, online.branchId) ==
              (membership.organizationId, restaurant, branch))
        SettingsTopic.delivery: (_) => WebDeliverySettings(
          key: _deliveryKey,
          initiallyExpanded: true,
          repository: online,
          branch: _savedBranch,
        ),
      if (_canEdit &&
          active &&
          branch != null &&
          restaurant != null &&
          config.cashierShiftRingRepository?.branchId == branch)
        SettingsTopic.ring: (_) => CashierShiftRingSection(
          key: _ringKey,
          repository: config.cashierShiftRingRepository!,
          branchName: _savedBranch,
        ),
      if (_canEdit &&
          active &&
          contact != null &&
          contact.currentOwner &&
          (contact.organizationId, contact.restaurantId, contact.branchId) ==
              (membership.organizationId, restaurant, branch))
        SettingsTopic.whatsapp: (_) => PosContactSettingsPanel(
          key: _contactKey,
          initiallyExpanded: true,
          repository: contact,
          branchName: _savedBranch,
          restaurantName: _savedRestaurant,
        ),
      if (config.kitchenWorkflowRepository != null)
        SettingsTopic.workflow: (_) => AdminSectionCard(
          title: l10n.dashboardKitchenWorkflowSectionTitle,
          icon: Icons.soup_kitchen_outlined,
          child: _kitchenWorkflow(context, l10n),
        ),
      if (config.orderEditSettingsRepository != null)
        SettingsTopic.editing: (_) => OrderEditSettingsSection(
          key: _editingKey,
          repository: config.orderEditSettingsRepository!,
          kitchenMode: _workflowMode,
          canEdit: _canEdit,
        ),
      if (config.policyRepository != null)
        SettingsTopic.shift: (_) => AdminSectionCard(
          title: l10n.dashboardShiftCloseSectionTitle,
          icon: Icons.point_of_sale_outlined,
          child: _shiftClosePolicy(context, l10n),
        ),
      if (config.quickNotesRepository != null)
        SettingsTopic.notes: (_) => QuickNotesSection(
          key: _notesKey,
          repository: config.quickNotesRepository!,
        ),
    };
    return SettingsDirectory(
      pages: pages,
      beforeLeave: confirmLeave,
      orderSummary:
          site != null &&
              online is SupabaseOnlineOrderSettingsRepository &&
              pages.containsKey(SettingsTopic.delivery)
          ? BranchServiceSummary(
              key: ObjectKey(online),
              repository: online,
              branch: _savedBranch,
            )
          : null,
      branchName: _savedBranch,
    );
  }

  Widget _workspace(AppLocalizations l10n) {
    final membership = config.membership;
    return AdminSectionCard(
      title: l10n.dashboardSettingsWorkspace,
      icon: Icons.storefront_outlined,
      child: Wrap(
        spacing: RestoflowSpacing.xl,
        runSpacing: RestoflowSpacing.md,
        children: [
          _ValueField(
            label: l10n.authOrganization,
            value: membership.organizationName,
          ),
          _ValueField(label: l10n.authRestaurant, value: _savedRestaurant),
          _ValueField(label: l10n.authBranch, value: _savedBranch),
          _ValueField(label: l10n.menuCurrencyLabel, value: _operatingCurrency),
          _ValueField(
            label: l10n.authRole,
            value: adminRoleLabel(l10n, membership.role),
          ),
        ],
      ),
    );
  }

  Widget _adminEditor(SettingsTopic t, AppLocalizations l10n) {
    final ready = switch (t) {
      SettingsTopic.branch =>
        _prefill?.branchStatus != null && _prefill?.branchName != null,
      SettingsTopic.restaurant =>
        _prefill?.restaurantStatus != null && _prefill?.restaurantName != null,
      _ => _prefill != null,
    };
    return AdminSectionCard(
      title: l10n.dashboardSettingsEditableTitle,
      icon: t.icon,
      child: _reading
          ? const LinearProgressIndicator()
          : !ready
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(SettingsCopy(context).failed),
                OutlinedButton.icon(
                  key: const Key('settings-retry-read'),
                  onPressed: () => _loadPrefill(config.settingsRepository!),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.storefrontRetry),
                ),
              ],
            )
          : AbsorbPointer(
              absorbing: _savingBranch || _savingRestaurant,
              child: _editableFields(context, l10n, t),
            ),
    );
  }

  /// The owner-only editable fields (RF-116): branch display name + receipt
  /// prefix (one Save), and — when a concrete restaurant is in scope — the
  /// restaurant name (its own Save).
  ///
  /// OPS-043 D1 replaced the "currency is fixed to ₪" note with a real
  /// Operating currency selector for THIS restaurant. Every Save calls the real
  /// backend RPC and reflects the true result.
  Widget _editableFields(
    BuildContext context,
    AppLocalizations l10n,
    SettingsTopic topic,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (topic == SettingsTopic.currency)
          _operatingCurrencyField(context, l10n),
        if (topic == SettingsTopic.branch) ...[
          TextField(
            key: const Key('settings-branch-name'),
            enabled: !_savingBranch,
            controller: _branchName,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.dashboardSettingsBranchNameLabel,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: RestoflowSpacing.md),
          TextField(
            key: const Key('settings-receipt-prefix'),
            enabled: !_savingBranch,
            controller: _receiptPrefix,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.adminFieldReceiptPrefix,
              helperText: l10n.dashboardSettingsReceiptPrefixHint,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: RestoflowSpacing.md),
          // TIMEZONE-GLOBAL-001: searchable GLOBAL IANA timezone picker. Shows the
          // branch's CURRENT zone (so an unset/UTC pilot branch is visible), lets
          // the owner search the full catalog by country/city/IANA id, and stores
          // the canonical IANA id. Null pick = leave unchanged. Correcting it fixes
          // branch-local timestamps (Activity log + reporting).
          TimezonePickerField(
            l10n: l10n,
            options: _timezones,
            currentTimezone: _savedTimezone ?? _prefill?.branchTimezone,
            selected: _branchTimezone,
            onChanged: (value) => setState(() => _branchTimezone = value),
          ),
          const SizedBox(height: RestoflowSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              key: const Key('settings-save-branch'),
              onPressed:
                  _savingBranch ||
                      (_branchName.text.trim() == _savedBranch.trim() &&
                          _receiptPrefix.text.trim().isEmpty &&
                          _branchTimezone == null)
                  ? null
                  : _saveBranch,
              child: _savingBranch
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.adminSave),
            ),
          ),
        ],
        if (topic == SettingsTopic.restaurant) ...[
          TextField(
            key: const Key('settings-restaurant-name'),
            enabled: !_savingRestaurant,
            controller: _restaurantName,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l10n.dashboardSettingsRestaurantNameLabel,
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
          const SizedBox(height: RestoflowSpacing.md),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton(
              key: const Key('settings-save-restaurant'),
              onPressed:
                  _savingRestaurant ||
                      _restaurantName.text.trim() == _savedRestaurant.trim()
                  ? null
                  : _saveRestaurant,
              child: _savingRestaurant
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.adminSave),
            ),
          ),
        ],
      ],
    );
  }

  /// 010: the branch's kitchen workflow. Two mutually exclusive options, the
  /// current one selected from the SERVER's answer. Owner-only: every other role
  /// sees the real value, locked, and cannot reach the RPC from here (the server
  /// re-checks regardless).
  Widget _kitchenWorkflow(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    if (_loadingWorkflow) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: RestoflowSpacing.sm),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_workflowReadFailed || _workflowMode == null) {
      return RestoflowNoticeBanner(
        key: const Key('kitchen-workflow-unavailable'),
        tone: RestoflowTone.warning,
        icon: Icons.cloud_off_outlined,
        body: l10n.dashboardKitchenWorkflowUnavailable,
      );
    }
    final editable = _canEdit && !_savingWorkflow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The handler itself refuses a non-owner and a mid-save press, so the
        // RPC is unreachable from here regardless of the widget state; the
        // tiles are ALSO disabled so a non-owner sees the real value, locked.
        RadioGroup<KitchenWorkflowMode>(
          groupValue: _workflowMode,
          onChanged: (v) {
            if (v != null) _onWorkflowSelected(v);
          },
          child: Column(
            children: [
              _WorkflowOption(
                optionKey: const Key('kitchen-workflow-kds'),
                mode: KitchenWorkflowMode.kds,
                enabled: editable,
              ),
              _WorkflowOption(
                optionKey: const Key('kitchen-workflow-printer-only'),
                mode: KitchenWorkflowMode.printerOnly,
                enabled: editable,
              ),
            ],
          ),
        ),
        if (!_canEdit)
          Padding(
            padding: const EdgeInsets.only(top: RestoflowSpacing.xs),
            child: Text(
              l10n.dashboardKitchenWorkflowOwnerOnly,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }

  Widget _shiftClosePolicy(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    if (_loadingPolicy) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: RestoflowSpacing.sm),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_policyReadFailed || _shiftCloseEnabled == null) {
      return RestoflowNoticeBanner(
        tone: RestoflowTone.warning,
        icon: Icons.cloud_off_outlined,
        body: l10n.dashboardShiftCloseUnavailable,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          key: const Key('shift-close-policy-toggle'),
          contentPadding: EdgeInsets.zero,
          value: _shiftCloseEnabled!,
          // Owner-only + not mid-save. A non-owner sees the real value, locked.
          onChanged: (_canEdit && !_savingPolicy) ? _onToggle : null,
          title: Text(l10n.dashboardShiftCloseToggleLabel),
          subtitle: Text(l10n.dashboardShiftCloseToggleHelp),
        ),
        if (!_canEdit)
          Padding(
            padding: const EdgeInsets.only(top: RestoflowSpacing.xs),
            child: Text(
              l10n.dashboardShiftCloseOwnerOnly,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    );
  }
}

/// One read-only workspace field: a muted label stacked over its value.
class _ValueField extends StatelessWidget {
  const _ValueField({required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // An unresolved value renders as an em dash — never a fabricated default.
    final display = (value == null || value!.isEmpty) ? '—' : value!;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: RestoflowSpacing.xxs),
          Text(
            display,
            style: theme.textTheme.titleSmall,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// 010: one kitchen-workflow choice. Split out so the tiles sit under a
/// [RadioGroup] ancestor (the non-deprecated selection API) while keeping their
/// stable keys and localized copy.
class _WorkflowOption extends StatelessWidget {
  const _WorkflowOption({
    required this.optionKey,
    required this.mode,
    required this.enabled,
  });

  final Key optionKey;
  final KitchenWorkflowMode mode;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, help) = switch (mode) {
      KitchenWorkflowMode.kds => (
        l10n.dashboardKitchenWorkflowKdsLabel,
        l10n.dashboardKitchenWorkflowKdsHelp,
      ),
      KitchenWorkflowMode.printerOnly => (
        l10n.dashboardKitchenWorkflowPrinterLabel,
        l10n.dashboardKitchenWorkflowPrinterHelp,
      ),
    };
    return RadioListTile<KitchenWorkflowMode>(
      key: optionKey,
      contentPadding: EdgeInsets.zero,
      value: mode,
      enabled: enabled,
      title: Text(title),
      subtitle: Text(help),
    );
  }
}
