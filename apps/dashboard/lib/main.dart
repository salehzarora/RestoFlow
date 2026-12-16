import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart'
    show MembershipContext;
import 'package:restoflow_data_remote/restoflow_data_remote.dart'
    show SyncRpcTransport;
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show AdminRepository, AdminScope;
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';
import 'package:restoflow_feature_menu/restoflow_feature_menu.dart'
    show MenuImageStorage, MenuReadSource, MenuWriter;
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'src/auth/auth_callback.dart';
import 'src/auth/auth_url.dart';
import 'src/auth/dashboard_auth_flow.dart';
import 'src/auth/dashboard_auth_repository.dart';
import 'src/branding/restaurant_logo_storage.dart';
import 'src/auth/onboarding_repository.dart';
import 'src/auth/supabase_dashboard_auth.dart';
import 'src/auth/web_session_isolation.dart';
import 'src/context/device_context.dart';
import 'src/context/selected_context_store.dart';
import 'src/context/tenant_context_resolver.dart';
import 'src/dashboard_shell.dart';
import 'src/online_orders/cashier_shift_ring_repository.dart';
import 'src/printers/printers_repository.dart';
import 'src/staff/staff_repository.dart';
import 'src/state/locale_controller.dart';
import 'src/storefront/storefront_dark_gate.dart';
import 'src/storefront/storefront_media_publisher.dart';
import 'src/storefront/product_cutout_gateway.dart';
import 'src/support/platform_support.dart';
import 'src/support/support_handoff.dart';
import 'src/support/support_mode_gate.dart';
import 'src/tables/tables_repository.dart';

/// Composition root (RF-151 + RF-152). In DEMO mode (`RESTOFLOW_DEMO_MODE`
/// default true) the app renders the existing in-memory demo shell. In REAL mode
/// it initializes the OFFICIAL Supabase/Flutter session persistence (survives
/// browser refresh / app restart; anon key only — DECISION D-011, no service-role
/// key) and wires the real auth + onboarding + selected-context flow; a
/// missing/invalid config fails closed to an honest "unconfigured" state.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = RuntimeConfig.fromEnvironment();
  // Language before first frame: the persisted per-device choice wins; the
  // FIRST-LAUNCH default is ARABIC (the official language — sprint).
  final localeOverride = initialLocaleProvider.overrideWithValue(
    await readPersistedLocale() ?? const Locale('ar'),
  );

  // RF-LIVE-002: a hosted RELEASE build left in demo mode while valid real
  // credentials are present is an accidental production demo — fail closed with
  // an honest help page instead of serving demo data as if it were live. Local
  // demo (no real config present) is unaffected.
  if (config.isDemoModeMisconfigured) {
    runApp(
      ProviderScope(
        overrides: [localeOverride],
        child: const DashboardApp(demoMode: true, demoModeMisconfigured: true),
      ),
    );
    return;
  }

  if (config.isDemoMode) {
    runApp(
      ProviderScope(
        overrides: [localeOverride],
        child: const DashboardApp(demoMode: true),
      ),
    );
    return;
  }

  final supabase = config.supabase;
  if (supabase == null) {
    // Real mode but the anon-key config is missing/invalid/service-role: an honest
    // unconfigured state. Real* repos never contact a backend without valid config.
    runApp(
      ProviderScope(
        overrides: [localeOverride],
        child: const DashboardApp(demoMode: false, realModeUnconfigured: true),
      ),
    );
    return;
  }

  // Official session persistence: Supabase.initialize restores any saved session
  // at startup and auto-refreshes it, so a signed-in owner stays signed in across
  // a refresh/restart. The SAME anon-key client carries the session into the
  // public.* RPC calls (identity server-derived from auth.uid()).
  // `publishableKey` is the current name for the PUBLIC anon key (the config
  // already rejects any service-role/secret key — DECISION D-011).
  // WEB-AUTH-SESSION-ISOLATION-001: the Dashboard persists into its OWN slot
  // rather than the SDK default (`sb-<project-ref>-auth-token`), which every
  // surface on this origin would otherwise share. Anything a browser already
  // has under the old key is classified before it is trusted — a real staff
  // session carries over, an anonymous (device) one is dropped — so an
  // already-poisoned browser recovers without the operator clearing site data.
  await migrateLegacySharedSession(supabaseUrl: supabase.url);
  try {
    await Supabase.initialize(
      url: supabase.url,
      publishableKey: supabase.anonKey,
      authOptions: FlutterAuthClientOptions(
        localStorage: SharedPreferencesLocalStorage(
          persistSessionKey: kDashboardPersistSessionKey,
        ),
      ),
    );
  } catch (_) {
    // Fail-closed: a backend bootstrap failure (malformed URL, storage error)
    // must never crash or blank the dashboard — show the honest config help
    // page instead. Never echo the offending value.
    runApp(
      ProviderScope(
        overrides: [localeOverride],
        child: const DashboardApp(demoMode: false, realModeUnconfigured: true),
      ),
    );
    return;
  }
  // WEB-AUTH-SESSION-ISOLATION-001: a restored session that turns out to be a
  // device (anonymous) principal is discarded here, so the operator lands on
  // sign-in instead of a shell whose every request is refused.
  await discardUnusableSession(Supabase.instance.client.auth);
  // AUTH-256: finish an email-confirmation / password-recovery callback the SDK
  // cannot finish alone (the cross-browser `token_hash` shape), and scrub the
  // token out of the address bar either way. Runs BEFORE the first frame so no
  // screen ever renders with a live recovery token in the URL.
  var bootCallbackKind = AuthCallbackKind.none;
  if (kIsWeb) {
    final callback = await completeAuthCallback(
      client: Supabase.instance.client,
      uri: Uri.base,
      replaceUrl: replaceBrowserUrl,
    );
    bootCallbackKind = callback.kind == AuthCallbackKind.failure
        ? AuthCallbackKind.failure
        : resolveCallbackKind(Uri.base);
  }
  final real = buildDashboardRealAuth(
    Supabase.instance.client,
    // AUTH-257: carry the recovery intent across initialization. The
    // passwordRecovery event fires while the callback is being verified above,
    // before this repository exists to hear it.
    initialPasswordRecovery: bootCallbackKind == AuthCallbackKind.recovery,
  );
  runApp(
    ProviderScope(
      overrides: [localeOverride],
      child: DashboardApp(
        demoMode: false,
        authRepository: real.auth,
        onboardingRepository: real.onboarding,
        fetchContext: real.fetchContext,
        deviceRepositoryFor: real.deviceRepositoryFor,
        usersRepositoryFor: real.usersRepositoryFor,
        menuReadSource: real.menuReadSource,
        menuWriter: real.menuWriter,
        menuImageStorage: real.menuImageStorage,
        productCutoutGateway: real.productCutoutGateway,
        // PRINT-BRANDING-LOGO-001: the restaurant-logo blob store over the same
        // authenticated anon-key client (D-011); the branding REPO is built in
        // the shell from the transport + concrete restaurant scope.
        // EGRESS-REMEDIATION-001.1: now built inside buildDashboardRealAuth so
        // its signed-URL cache is wiped at the sign-out boundary.
        brandingLogoStorage: real.brandingLogoStorage,
        printersRepositoryFor: real.printersRepositoryFor,
        staffRepositoryFor: real.staffRepositoryFor,
        tablesRepositoryFor: real.tablesRepositoryFor,
        // STOREFRONT-PUBLISH-001: the Edge Function seam for the Settings
        // Storefront editor (built once in buildDashboardRealAuth; the
        // storefront repos are built in the shell from the transport + scope).
        // STOREFRONT-INTEGRATE-001: handed over only when the build enables
        // the editor (STOREFRONT-PRODUCTION-ENABLE-001: the production web
        // build does so only in a Vercel Production build whose
        // RESTOFLOW_STOREFRONT_EDITOR is exactly `true`).
        storefrontFunctionInvoker: kStorefrontEditorEnabled
            ? real.storefrontFunctionInvoker
            : null,
        reportsTransport: real.transport,
        ringOwnerAuthentication: SupabaseRingOwnerAuthentication(
          Supabase.instance.client,
        ),
        selectedContextStore: SharedPreferencesSelectedContextStore(),
      ),
    ),
  );
}

/// RestoFlow owner/manager dashboard app (RF-104 / RF-108 / RF-151 / RF-152).
///
/// DEMO mode renders the existing in-memory [DashboardShell]. REAL mode routes
/// through [DashboardAuthFlow]: sign in / sign up -> restaurant onboarding ->
/// (validated) org/branch selection -> the role-gated real dashboard. Money is
/// integer minor units (DECISION D-007).
class DashboardApp extends ConsumerWidget {
  const DashboardApp({
    this.demoMode,
    this.fetchContext,
    this.authRepository,
    this.onboardingRepository,
    this.selectedContextStore,
    this.deviceContext,
    this.deviceRepositoryFor,
    this.usersRepositoryFor,
    this.menuReadSource,
    this.menuWriter,
    this.menuImageStorage,
    this.productCutoutGateway,
    this.brandingLogoStorage,
    this.printersRepositoryFor,
    this.staffRepositoryFor,
    this.tablesRepositoryFor,
    this.storefrontFunctionInvoker,
    this.reportsTransport,
    this.ringOwnerAuthentication,
    this.realModeUnconfigured = false,
    this.demoModeMisconfigured = false,
    super.key,
  });

  /// Test-only override of the demo/real mode (null => `RESTOFLOW_DEMO_MODE`).
  final bool? demoMode;

  /// The `get_my_context` fetcher (real impl in production; a fake in tests).
  final AuthContextFetcher? fetchContext;

  /// The real-auth seam (null => legacy role-gate path assumes a session).
  final DashboardAuthRepository? authRepository;

  /// The onboarding seam.
  final OnboardingRepository? onboardingRepository;

  /// Persists/restores the selected membership (RF-152). Null => in-memory.
  final SelectedContextStore? selectedContextStore;

  /// The device/station context holder (RF-152 foundation). Null => internal.
  final DeviceContextController? deviceContext;

  /// Builds the REAL device repository for a given admin scope (RF-160). Non-null
  /// only in authenticated real mode; the dashboard Devices tab uses it there and
  /// falls back to the demo store otherwise (demo default preserved).
  final AdminRepository Function(AdminScope scope)? deviceRepositoryFor;

  /// Builds the REAL users repository for a given admin scope (RF-116). Non-null
  /// only in authenticated real mode; the dashboard Users tab uses it there and
  /// falls back to the demo store (demo) / honest not-connected state otherwise.
  final AdminRepository Function(AdminScope scope)? usersRepositoryFor;

  /// The REAL menu seams (sprint): `list_menu` read + `menu_upsert_*` writer.
  /// Null in demo mode / tests => the Menu tab keeps its labelled demo store.
  final MenuReadSource? menuReadSource;
  final MenuWriter? menuWriter;

  /// The REAL item image storage (menu/media sprint — RF-110 bucket over the
  /// authenticated client). Null in demo mode / tests => the image panel shows
  /// its honest demo/unavailable state.
  final MenuImageStorage? menuImageStorage;
  final ProductCutoutGateway? productCutoutGateway;

  /// PRINT-BRANDING-LOGO-001: the restaurant-logo blob store (real mode only).
  final RestaurantLogoStorage? brandingLogoStorage;

  /// Builds the REAL printers repository (RF-150 backend) per admin scope.
  final PrintersRepository Function(AdminScope scope)? printersRepositoryFor;

  /// Builds the REAL staff/PIN repository per admin scope.
  final StaffRepository Function(AdminScope scope)? staffRepositoryFor;

  /// Builds the REAL dining-tables repository per admin scope.
  final TablesAdminRepository Function(AdminScope scope)? tablesRepositoryFor;

  /// STOREFRONT-PUBLISH-001: the `storefront-media-publish` Edge Function seam
  /// (real mode only). Null in demo mode / tests => the Storefront editor's
  /// media slots show an honest "not available" note.
  final StorefrontFunctionInvoker? storefrontFunctionInvoker;

  /// The authenticated dashboard transport for the Overview's real
  /// sales-summary read (sprint). Null in demo mode / tests.
  final SyncRpcTransport? reportsTransport;
  final RingOwnerAuthentication? ringOwnerAuthentication;

  /// True in real mode when the Supabase anon-key config was missing/invalid.
  final bool realModeUnconfigured;

  /// RF-LIVE-002: true when a RELEASE build is in DEMO mode while VALID real
  /// credentials are present (an accidental production demo). The app fails
  /// closed with the honest "demo mode with real credentials" help page instead
  /// of serving demo data as if it were live.
  final bool demoModeMisconfigured;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (context) =>
          AppLocalizations.of(context).dashboardAppTitle,
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      // Sprint (I): the persisted user-selected language drives the app.
      locale: ref.watch(localeControllerProvider),
      localeResolutionCallback: restoflowResolveLocale,
      debugShowCheckedModeBanner: false,
      theme: restoflowLightBrandTheme(),
      home: _home(),
    );
  }

  Widget _home() {
    // RF-LIVE-002: an accidental production demo (release + demo-mode + valid
    // real credentials) fails closed BEFORE the demo UI ever renders.
    if (demoModeMisconfigured) {
      return const RealModeUnconfiguredView(
        issue: RealModeConfigIssue.demoModeInProduction,
      );
    }
    final demo = demoMode ?? authDemoModeEnabled();
    if (demo) return const DashboardShell();
    if (realModeUnconfigured || fetchContext == null) {
      // Real mode without a usable backend: an honest help page that explains
      // exactly which --dart-define values real mode needs (never a crash, never
      // a silent demo fallback).
      return const RealModeUnconfiguredView();
    }
    return DashboardAuthFlow(
      authRepository: authRepository,
      onboardingRepository: onboardingRepository,
      fetchContext: fetchContext!,
      selectedContextStore: selectedContextStore,
      deviceContext: deviceContext,
      // ADMIN-126B: a RestoFlow operator arriving with a one-time handoff sees
      // the SAME dashboard below, built from the SAME builder, scoped to the
      // tenant they are supporting — and wrapped in a banner saying so. What
      // they may actually read is decided by the server, not here.
      supportGate: (context, tenantGate) => SupportModeGate(
        repository: PlatformSupportRepository(reportsTransport),
        handoffToken: takeSupportHandoff(),
        onSupport: (context, session) =>
            _tenantDashboard(context, supportMembershipFor(session)),
        child: tenantGate,
      ),
      onReady: _tenantDashboard,
    );
  }

  /// The real dashboard for a resolved scope — the one and only builder, shared
  /// by the ordinary tenant path and by support mode so the two cannot drift.
  Widget _tenantDashboard(BuildContext context, MembershipContext membership) {
    // Resolve the EFFECTIVE tenant context first (sprint): an org-wide
    // owner membership gets a concrete restaurant/branch + the real
    // currency from `list_org_structure`, so the menu/printers/staff
    // surfaces work instead of showing scope-blocked states.
    return TenantContextLoader(
      membership: membership,
      transport: reportsTransport,
      builder: (context, resolved) {
        final scope = dashboardAdminScopeFor(
          resolved.membership,
          currencyCode: resolved.currencyCode,
        );
        return DashboardShell(
          // V2.1 — a membership change must DISPOSE this shell, not reuse it.
          // The shell's admin scope and real repositories are `late final`,
          // so without a changing key they would stay bound to the previous
          // membership even though the provider keys had already moved on.
          key: ValueKey(
            dashboardShellIdentity(
              resolved.membership,
              currencyCode: resolved.currencyCode,
            ),
          ),
          membership: resolved.membership,
          currencyCode: resolved.currencyCode,
          deviceRepositoryFor: deviceRepositoryFor,
          usersRepositoryFor: usersRepositoryFor,
          menuBranches: resolved.menuBranches,
          menuReadSource: menuReadSource,
          menuWriter: menuWriter,
          menuImageStorage: menuImageStorage,
          productCutoutGateway: productCutoutGateway,
          brandingLogoStorage: brandingLogoStorage,
          printersRepository: printersRepositoryFor?.call(scope),
          staffRepository: staffRepositoryFor?.call(scope),
          tablesRepository: tablesRepositoryFor?.call(scope),
          storefrontFunctionInvoker: storefrontFunctionInvoker,
          reportsTransport: reportsTransport,
          ringOwnerAuthentication: ringOwnerAuthentication,
          // Sign-out from the shell header; the auth flow's session stream
          // drives the transition + context clearing.
          onSignOut: authRepository == null ? null : authRepository!.signOut,
        );
      },
    );
  }
}
