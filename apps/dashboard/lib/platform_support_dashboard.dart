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

import 'src/admin/supabase_admin_device_repository.dart';
import 'src/dashboard_shell.dart';
import 'src/printers/printers_repository.dart';
import 'src/staff/staff_repository.dart';
import 'src/state/locale_controller.dart';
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
    super.key,
  });

  final PlatformSupportSession session;
  final Map<String, String> branches;
  final String currency;
  final SyncRpcTransport transport;
  final Future<void> Function() onEnd;
  final String endLabel;

  @override
  Widget build(BuildContext context) {
    // A replacement session must dispose the previous navigator, provider
    // caches and repositories, even when the operator stays in the same tab.
    return SupportModeScaffold(
      key: ValueKey((
        session.id,
        session.organizationId,
        session.restaurantId,
        session.expiresAt,
        currency,
        transport,
        jsonEncode(branches),
      )),
      session: session,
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
  );

  @override
  void dispose() {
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
              onGenerateRoute: (_) =>
                  MaterialPageRoute<void>(builder: (_) => _dashboard()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dashboard() {
    final session = _reads.session;
    final branch = _reads.branches.entries.firstOrNull;
    // The role describes report coverage only. An orgOwner would drop the
    // restaurant ID for "all branches", widening the query to the entire org.
    final membership = MembershipContext(
      id: 'support:${session.id}',
      organizationId: session.organizationId,
      organizationName: session.organizationName,
      restaurantId: session.restaurantId,
      restaurantName: session.restaurantName,
      branchId: branch?.key,
      branchName: branch?.value,
      role: MembershipRole.restaurantOwner,
      status: 'active',
    );
    final scope = dashboardAdminScopeFor(
      membership,
      currencyCode: _reads.currency,
    );
    return DashboardShell(
      membership: membership,
      currencyCode: _reads.currency,
      reportsTransport: _reads,
      menuBranches: _reads.branches,
      menuReadSource: RpcMenuReadSource(_reads),
      // The menu needs both seams to render the live source. Every write
      // is refused locally by the read transport, with no storage attached.
      menuWriter: RpcMenuWriter(_reads),
      deviceRepositoryFor: (scope) => SupabaseAdminDeviceRepository(
        transport: _reads,
        scope: scope,
        currentUserId: () => null,
      ),
      printersRepository: SupabasePrintersRepository(
        transport: _reads,
        scope: scope,
        currentUserId: () => null,
      ),
      tablesRepository: SupabaseTablesRepository(
        transport: _reads,
        scope: scope,
        currentUserId: () => null,
      ),
      staffRepository: SupabaseStaffRepository(
        transport: _reads,
        scope: scope,
        currentUserId: () => null,
      ),
    );
  }
}
