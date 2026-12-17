/// Dashboard entry for an already verified, restaurant-scoped support session.
/// The host owns authentication, handoff, revalidation and session termination.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart';
import 'package:supabase/supabase.dart';

import 'src/admin/supabase_admin_device_repository.dart';
import 'src/analytics/dashboard_destination.dart';
import 'src/data/audit_log_models.dart';
import 'src/state/dashboard_providers.dart';
import 'src/dashboard_shell.dart';
import 'src/printers/printers_repository.dart';
import 'src/staff/staff_repository.dart';
import 'src/state/locale_controller.dart';
import 'src/support/owner_settings_media.dart';
import 'src/support/owner_settings_transport.dart';
import 'src/support/platform_support.dart';
import 'src/support/restaurant_support_transport.dart';
import 'src/support/support_mode_gate.dart';
import 'src/tables/tables_repository.dart';

export 'src/support/platform_support.dart'
    show PlatformSupportRepository, PlatformSupportSession;

class PlatformSupportDashboard extends StatelessWidget {
  const PlatformSupportDashboard({
    required this.session,
    required this.branches,
    required this.currency,
    required this.transport,
    required this.onEnd,
    required this.endLabel,
    this.platformOwner = false,
    this.ownerClient,
    super.key,
  });

  final PlatformSupportSession session;
  final Map<String, String> branches;
  final String currency;
  final SyncRpcTransport transport;
  final Future<void> Function() onEnd;
  final String endLabel;
  final bool platformOwner;
  final SupabaseClient? ownerClient;

  @override
  Widget build(BuildContext context) {
    // A replacement session must dispose the previous navigator, provider
    // caches and repositories, even when the operator stays in the same tab.
    return SupportModeScaffold(
      key: ValueKey((
        session.id,
        session.organizationId,
        session.restaurantId,
        platformOwner,
        ownerClient,
        // Renewals update the deadline in place. Never reset a draft just
        // because foreground activity renewed the same owner's visit.
        platformOwner ? null : session.expiresAt,
        currency,
        transport,
        jsonEncode(branches),
      )),
      session: session,
      platformOwner: platformOwner,
      onEnd: onEnd,
      endLabel: endLabel,
      child: _SupportBody(this, Localizations.localeOf(context)),
    );
  }
}

class _SupportBody extends StatefulWidget {
  const _SupportBody(this.host, this.locale);

  final PlatformSupportDashboard host;
  final Locale locale;

  @override
  State<_SupportBody> createState() => _SupportBodyState();
}

class _SupportBodyState extends State<_SupportBody> {
  // A fresh root avoids inheriting the host's caches or default demo mode.
  late final _container = ProviderContainer(
    overrides: [
      initialLocaleProvider.overrideWithValue(widget.locale),
      runtimeConfigProvider.overrideWithValue(
        RuntimeConfig.fromEnvironment(demoModeOverride: false),
      ),
    ],
  );
  late final _reads = RestaurantSupportTransport(
    session: widget.host.session,
    branches: widget.host.branches,
    currency: widget.host.currency,
    transport: widget.host.transport,
    currentExpiry: () => widget.host.session.expiresAt,
  );

  late final _owner = ValueNotifier<OwnerSettingsTransport?>(
    widget.host.platformOwner && _reads.branches.isNotEmpty
        ? _ownerFor(_reads.branches.keys.first)
        : null,
  );
  OwnerSettingsTransport _ownerFor(
    String branchId, {
    DashboardDestination destination = DashboardDestination.overview,
  }) => OwnerSettingsTransport(
    scope: _reads,
    branchId: branchId,
    initialDestination: destination,
    transport: widget.host.transport,
  );

  void _switchBranch(String branch, DashboardDestination destination) {
    if (!mounted) return;
    final previous = _owner.value;
    if (previous == null ||
        !previous.active ||
        previous.editing ||
        previous.busy ||
        previous.uncertain ||
        previous.branchId == branch ||
        !_reads.branches.containsKey(branch))
      return;
    _container
        .read(selectedAnalyticsBranchProvider.notifier)
        .state = AuditBranchOption(
      organizationId: previous.organizationId,
      restaurantId: previous.restaurantId,
      branchId: branch,
      label: _reads.branches[branch]!,
    );
    _owner.value = _ownerFor(branch, destination: destination);
    previous.dispose();
  }

  @override
  void dispose() {
    _owner.value?.dispose();
    _owner.dispose();
    _reads.close();
    _container.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_reads.active) return const SupportSessionClosedView();
    return UncontrolledProviderScope(
      container: _container,
      child: Consumer(
        builder: (context, ref, _) => Localizations.override(
          context: context,
          locale: ref.watch(localeControllerProvider),
          child: HeroControllerScope.none(
            child: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => ValueListenableBuilder(
                  valueListenable: _owner,
                  builder: (_, access, _) => _dashboard(access),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  DashboardShell? _cachedDashboard;

  DashboardShell _dashboard(OwnerSettingsTransport? owner) {
    // A renewed deadline is not a new tenant. Replacing the RPC source on
    // each renewal would make Riverpod emit a loading state and discard the
    // mounted menu editor, including any unsaved price or option changes.
    final cached = _cachedDashboard;
    if (cached != null && identical(cached.ownerSettings, owner)) return cached;
    final session = _reads.session;
    final branch = owner?.branchId ?? _reads.branches.keys.firstOrNull;
    final client = widget.host.ownerClient;
    // The role describes report coverage only. An orgOwner would drop the
    // restaurant ID for "all branches", widening the query to the entire org.
    final membership = MembershipContext(
      id: 'support:${session.id}',
      organizationId: session.organizationId,
      organizationName: session.organizationName,
      restaurantId: session.restaurantId,
      restaurantName: session.restaurantName,
      branchId: branch,
      branchName: _reads.branches[branch],
      role: MembershipRole.restaurantOwner,
      status: 'active',
    );
    final scope = dashboardAdminScopeFor(
      membership,
      currencyCode: _reads.currency,
    );
    final management = owner ?? _reads;
    return _cachedDashboard = DashboardShell(
      key: ObjectKey(owner),
      ownerSettings: owner,
      onOwnerBranchChanged: owner == null ? null : _switchBranch,
      ringOwnerAuthentication: owner,
      brandingLogoStorage: owner == null || client == null
          ? null
          : OwnerLogoStorage(client, owner),
      storefrontEditorEnabled: owner != null,
      storefrontFunctionInvoker: owner == null || client == null
          ? null
          : OwnerStorefrontInvoker(client, owner),
      membership: membership,
      currencyCode: _reads.currency,
      reportsTransport: _reads,
      menuBranches: _reads.branches,
      menuReadSource: RpcMenuReadSource(management),
      // Support retains only the read transport. Owner edits use scoped
      // server dispatch, with private media available only while unlocked.
      menuWriter: RpcMenuWriter(management),
      menuImageStorage: owner == null || client == null
          ? null
          : OwnerMenuImageStorage(client, owner),
      productCutoutGateway: owner == null || client == null
          ? null
          : ownerProductCutoutGateway(client, owner),
      deviceRepositoryFor: (scope) => SupabaseAdminDeviceRepository(
        transport: management,
        scope: scope,
        currentUserId: () => owner?.subject,
      ),
      printersRepository: SupabasePrintersRepository(
        transport: management,
        scope: scope,
        currentUserId: () => owner?.subject,
      ),
      tablesRepository: SupabaseTablesRepository(
        transport: management,
        scope: scope,
        currentUserId: () => owner?.subject,
      ),
      staffRepository: SupabaseStaffRepository(
        transport: management,
        scope: scope,
        currentUserId: () => owner?.subject,
      ),
    );
  }
}
