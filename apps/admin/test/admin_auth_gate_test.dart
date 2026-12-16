import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_admin/main.dart';
import 'package:restoflow_admin/src/admin_platform_gate.dart';
import 'package:restoflow_admin/src/auth/admin_auth.dart';
import 'package:restoflow_admin/src/auth/admin_mfa_screen.dart';
import 'package:restoflow_admin/src/auth/admin_sign_in_screen.dart';
import 'package:restoflow_admin/src/console/support_action.dart';
import 'package:restoflow_admin/src/data/support_access.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_core/restoflow_core.dart';
import 'package:restoflow_dashboard/platform_support_dashboard.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart'
    show AuthContextFetcher, RealModeUnconfiguredView;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'fake_admin_auth_service.dart';
import 'package:restoflow_admin/src/state/platform_admin_providers.dart';
import 'package:restoflow_admin/src/data/console_models.dart';

MembershipContext mem(MembershipRole role) => MembershipContext(
  id: 'a',
  organizationId: 'org-a',
  organizationName: 'Org A',
  restaurantId: null,
  restaurantName: null,
  branchId: null,
  branchName: null,
  role: role,
  status: 'active',
);

MyContext ctx({
  bool admin = false,
  bool mfa = false,
  List<MembershipContext> memberships = const [],
}) => MyContext(
  appUser: const AppUserContext(
    id: 'u',
    email: 'op@example.test',
    displayName: null,
    isActive: true,
  ),
  isPlatformAdmin: admin,
  hasMfaAal2: mfa,
  memberships: memberships,
);

/// A context fetcher that reflects the fake's evolving server assurance: the
/// platform admin gains aal2 only after a successful TOTP verify.
AuthContextFetcher fetcherFor(
  FakeAdminAuthService auth, {
  bool admin = true,
  List<MembershipContext> memberships = const [],
}) =>
    () async => Success<MyContext, AuthFailure>(
      ctx(admin: admin, mfa: auth.serverAal2, memberships: memberships),
    );

Future<AppLocalizations> en() =>
    AppLocalizations.delegate.load(const Locale('en'));

Future<void> _pump(WidgetTester tester, Widget app) async {
  tester.view.physicalSize = const Size(1200, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(child: app));
  await tester.pumpAndSettle();
}

Future<FakeAdminAuthService> _pumpApp(
  WidgetTester tester, {
  required FakeAdminAuthService auth,
  AuthContextFetcher? fetchContext,
}) async {
  addTearDown(auth.dispose);
  await _pump(
    tester,
    AdminApp(
      demoMode: false,
      authService: auth,
      fetchContext: fetchContext ?? fetcherFor(auth),
    ),
  );
  return auth;
}

class _OwnerVisitRpc implements SyncRpcTransport {
  final ended = <Object?>[];
  late Map<String, dynamic> visit;

  @override
  Future<Object?> invoke(String function, Map<String, dynamic> params) async {
    switch (function) {
      case 'platform_owner_capability':
        return {'ok': true, 'platform_owner': true};
      case 'platform_owner_open':
        final now = DateTime.now().toUtc();
        return visit = {
          'ok': true,
          'active': true,
          'platform_owner': true,
          'read_only': true,
          'editing': false,
          'support_session_id': 'owner-visit',
          'reason': 'Owner settings review',
          'organization': {'id': params['p_organization_id'], 'name': 'Demo'},
          'restaurant': {'id': params['p_restaurant_id'], 'name': 'Test'},
          'server_ts': now.toIso8601String(),
          'expires_at': now.add(const Duration(minutes: 15)).toIso8601String(),
        };
      case 'platform_owner_check':
        return visit;
      case 'platform_support_end':
        ended.add(params['p_support_session_id']);
        return {'ok': true, 'ended': true};
      default:
        return {'ok': false};
    }
  }
}

void main() {
  testWidgets(
    'direct user swap removes owner visit and filters, same-user refresh does not',
    (tester) async {
      final auth = FakeAdminAuthService(signedIn: true);
      addTearDown(auth.dispose);
      final rpc = _OwnerVisitRpc();
      final next = Completer<Result<MyContext, AuthFailure>>();
      var fetches = 0;
      await _pump(
        tester,
        ProviderScope(
          overrides: [
            platformSupportLauncherProvider.overrideWithValue(
              RealPlatformSupportLauncher(rpc),
            ),
            platformAdminTransportProvider.overrideWithValue(rpc),
          ],
          child: AdminApp(
            demoMode: false,
            authService: auth,
            fetchContext: () async {
              fetches++;
              if (fetches > 1) return next.future;
              return Success<MyContext, AuthFailure>(
                ctx(admin: true, mfa: true),
              );
            },
          ),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AdminApp)),
        listen: false,
      );
      container.read(subscriberQueryProvider.notifier).state =
          const SubscriberQuery(search: 'confidential');
      await tester.tap(find.text('Orders waiting 10+ minutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(OpenDashboardButton));
      await tester.pumpAndSettle();
      final dashboard = find.byType(PlatformSupportDashboard);
      expect(
        tester.widget<PlatformSupportDashboard>(dashboard).platformOwner,
        isTrue,
      );

      auth.emitSession(auth.currentUserId);
      await tester.pumpAndSettle();
      expect(fetches, 1);
      expect(rpc.ended, isEmpty);
      expect(dashboard, findsOneWidget);
      expect(container.read(subscriberQueryProvider).search, 'confidential');

      // The fake uses the same display email across both identities.
      auth.emitSession('different-auth-user');
      await tester.pump();
      expect(rpc.ended, ['owner-visit']);
      expect(container.read(subscriberQueryProvider).search, isNull);
      // Finish route animations while the new user's context is still pending.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(fetches, 2);
      expect(dashboard, findsNothing);
      expect(find.byKey(const Key('restaurant-profile')), findsNothing);
      expect(auth.signOutCalls, 0);
      next.complete(Success<MyContext, AuthFailure>(ctx()));
      await tester.pumpAndSettle();
      expect(find.byType(AdminGateExplainer), findsOneWidget);
    },
  );
  testWidgets(
    'session loss closes the restaurant profile and clears tenant filters',
    (tester) async {
      final auth = FakeAdminAuthService(signedIn: true)..serverAal2 = true;
      await _pumpApp(tester, auth: auth);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AdminApp)),
        listen: false,
      );
      container.read(subscriberQueryProvider.notifier).state =
          const SubscriberQuery(search: 'confidential');
      await tester.tap(find.text('Orders waiting 10+ minutes'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('restaurant-profile')), findsOneWidget);
      await auth.signOut();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('restaurant-profile')), findsNothing);
      expect(find.byType(AdminSignInScreen), findsOneWidget);
      expect(container.read(subscriberQueryProvider).search, isNull);
    },
  );
  testWidgets('demo mode renders the platform overview (no session)', (
    tester,
  ) async {
    await _pump(tester, const AdminApp(demoMode: true));
    final l10n = await en();
    expect(find.text(l10n.adminOverviewTitle), findsOneWidget);
  });

  testWidgets('RF-LIVE-002: an accidental production demo (misconfigured) '
      'fails closed to the blocked page, never the overview', (tester) async {
    await _pump(
      tester,
      const AdminApp(demoMode: true, demoModeMisconfigured: true),
    );
    final l10n = await en();
    expect(find.byKey(const Key('production-demo-blocked')), findsOneWidget);
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
  });

  testWidgets('real mode with no wired auth fails closed to the unconfigured '
      'help page (never a bypass)', (tester) async {
    await _pump(tester, const AdminApp(demoMode: false));
    expect(find.byType(RealModeUnconfiguredView), findsOneWidget);
    expect(find.byType(AdminSignInScreen), findsNothing);
  });

  testWidgets('RF-119-b no session -> the platform-operator sign-in screen '
      '(not the explainer, not the overview)', (tester) async {
    await _pumpApp(tester, auth: FakeAdminAuthService());
    expect(find.byType(AdminSignInScreen), findsOneWidget);
    expect(find.byKey(const Key('admin-signin-email')), findsOneWidget);
    expect(find.byKey(const Key('admin-signin-password')), findsOneWidget);
    final l10n = await en();
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
  });

  testWidgets('RF-119-b sign-in with wrong credentials -> safe error, no '
      'session', (tester) async {
    final l10n = await en();
    await _pumpApp(
      tester,
      auth: FakeAdminAuthService(
        signInError: AdminSignInError.invalidCredentials,
      ),
    );
    await tester.enterText(
      find.byKey(const Key('admin-signin-email')),
      'op@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('admin-signin-password')),
      'wrong',
    );
    await tester.tap(find.byKey(const Key('admin-signin-submit')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.adminSignInInvalid), findsOneWidget);
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
    expect(find.byType(AdminSignInScreen), findsOneWidget);
  });

  testWidgets('a platform admin WITH an aal2 session reaches the overview '
      '(with a sign-out action)', (tester) async {
    final auth = FakeAdminAuthService(signedIn: true)..serverAal2 = true;
    await _pumpApp(tester, auth: auth);
    final l10n = await en();
    expect(find.text(l10n.adminOverviewTitle), findsOneWidget);
    expect(find.byKey(const Key('platform-signout-button')), findsOneWidget);
  });

  testWidgets('a signed-in restaurant owner gets the platform-panel explainer, '
      'never the overview', (tester) async {
    final auth = FakeAdminAuthService(signedIn: true);
    await _pumpApp(
      tester,
      auth: auth,
      fetchContext: fetcherFor(
        auth,
        admin: false,
        memberships: [mem(MembershipRole.orgOwner)],
      ),
    );
    final l10n = await en();
    expect(find.byType(AdminGateExplainer), findsOneWidget);
    expect(find.text(l10n.adminGateNotOwner), findsOneWidget);
    expect(find.text(l10n.adminGateNotAdminAccount), findsOneWidget);
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
  });

  testWidgets('RF-119-b platform admin WITHOUT aal2 and NO factor -> TOTP '
      'ENROL screen (setup key shown), never platform data', (tester) async {
    final l10n = await en();
    final auth = FakeAdminAuthService(signedIn: true); // assurance: no factor
    await _pumpApp(tester, auth: auth);
    expect(find.byType(AdminMfaScreen), findsOneWidget);
    expect(auth.enrollCalls, 1, reason: 'no verified factor -> enrol');
    expect(find.text(l10n.adminMfaEnrollTitle), findsOneWidget);
    // The one-time setup key (secret) is shown for enrolment (exact match, so it
    // is the code block — not the same secret embedded in the longer otpauth URI).
    expect(find.text('JBSWY3DPEHPK3PXP'), findsOneWidget);
    expect(find.byKey(const Key('admin-mfa-code')), findsOneWidget);
    // No platform data before aal2.
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
  });

  testWidgets(
    'RF-119-b enrol + verify success -> context refetch -> overview',
    (tester) async {
      final l10n = await en();
      final auth = FakeAdminAuthService(signedIn: true);
      await _pumpApp(tester, auth: auth);
      expect(find.byType(AdminMfaScreen), findsOneWidget);

      await tester.enterText(find.byKey(const Key('admin-mfa-code')), '123456');
      await tester.tap(find.byKey(const Key('admin-mfa-verify')));
      await tester.pumpAndSettle();

      expect(auth.verifyCalls, 1);
      expect(auth.lastVerifiedCode, '123456');
      // Entry is gated on the SERVER-derived assurance (the refetched context).
      expect(find.text(l10n.adminOverviewTitle), findsOneWidget);
      expect(find.byType(AdminMfaScreen), findsNothing);
    },
  );

  testWidgets('RF-119-b platform admin WITHOUT aal2 WITH a verified factor -> '
      'CHALLENGE screen (no enrol, no setup key)', (tester) async {
    final l10n = await en();
    final auth = FakeAdminAuthService(
      signedIn: true,
      assurance: const AdminMfaAssurance(
        isAal2: false,
        hasVerifiedFactor: true,
        verifiedFactorId: 'factor-existing',
      ),
    );
    await _pumpApp(tester, auth: auth);
    expect(find.byType(AdminMfaScreen), findsOneWidget);
    expect(
      auth.enrollCalls,
      0,
      reason: 'a verified factor -> challenge, no enrol',
    );
    expect(find.text(l10n.adminMfaChallengeTitle), findsOneWidget);
    // The setup key is NOT shown in challenge mode.
    expect(find.textContaining('JBSWY3DPEHPK3PXP'), findsNothing);
  });

  testWidgets('RF-119-b a wrong TOTP code shows a safe error and NO platform '
      'data', (tester) async {
    final l10n = await en();
    final auth = FakeAdminAuthService(
      signedIn: true,
      verifyError: AdminMfaVerifyError.invalidCode,
    );
    await _pumpApp(tester, auth: auth);
    await tester.enterText(find.byKey(const Key('admin-mfa-code')), '000000');
    await tester.tap(find.byKey(const Key('admin-mfa-verify')));
    await tester.pumpAndSettle();
    expect(find.text(l10n.adminMfaVerifyFailed), findsOneWidget);
    expect(auth.serverAal2, isFalse);
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
    expect(find.byType(AdminMfaScreen), findsOneWidget);
  });

  testWidgets('RF-119-b sign out from the MFA screen -> back to sign-in', (
    tester,
  ) async {
    final auth = FakeAdminAuthService(signedIn: true);
    await _pumpApp(tester, auth: auth);
    expect(find.byType(AdminMfaScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('admin-mfa-signout')));
    await tester.pumpAndSettle();
    expect(auth.signOutCalls, 1);
    expect(find.byType(AdminSignInScreen), findsOneWidget);
    expect(find.byType(AdminMfaScreen), findsNothing);
  });

  testWidgets('RF-119-b SERVER-GATED: a client verify that the server does NOT '
      'confirm as aal2 stays on MFA, never reaches the overview', (
    tester,
  ) async {
    final l10n = await en();
    // The client verify succeeds, but the server session stays non-aal2 (a
    // client-trust bypass would wrongly enter the overview here).
    final auth = FakeAdminAuthService(
      signedIn: true,
      serverAal2AfterVerify: false,
    );
    await _pumpApp(tester, auth: auth);
    await tester.enterText(find.byKey(const Key('admin-mfa-code')), '123456');
    await tester.tap(find.byKey(const Key('admin-mfa-verify')));
    await tester.pumpAndSettle();
    expect(auth.verifyCalls, 1);
    // Entry is gated on the SERVER-derived get_my_context.is_mfa_aal2 (still
    // false) — NOT the client's verify result.
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
    expect(find.byType(AdminMfaScreen), findsOneWidget);
  });

  testWidgets('RF-119-b sign-in SUCCESS drives the session stream and advances '
      'off the sign-in screen', (tester) async {
    // Signed out, valid credentials, a platform admin with no factor.
    final auth = FakeAdminAuthService();
    await _pumpApp(tester, auth: auth);
    expect(find.byType(AdminSignInScreen), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('admin-signin-email')),
      'op@example.test',
    );
    await tester.enterText(
      find.byKey(const Key('admin-signin-password')),
      'correct-horse',
    );
    await tester.tap(find.byKey(const Key('admin-signin-submit')));
    await tester.pumpAndSettle();
    // The session stream transition drives the flow to resolve context -> MFA.
    expect(find.byType(AdminSignInScreen), findsNothing);
    expect(find.byType(AdminMfaScreen), findsOneWidget);
  });

  testWidgets(
    'RF-119-b a denied get_my_context (signed in, not a linked admin) '
    '-> the explainer, never the overview',
    (tester) async {
      final l10n = await en();
      final auth = FakeAdminAuthService(signedIn: true);
      addTearDown(auth.dispose);
      await _pump(
        tester,
        AdminApp(
          demoMode: false,
          authService: auth,
          fetchContext: () async =>
              const Failure<MyContext, AuthFailure>(AuthDeniedFailure()),
        ),
      );
      expect(find.byType(AdminGateExplainer), findsOneWidget);
      expect(find.text(l10n.adminOverviewTitle), findsNothing);
    },
  );

  testWidgets('RF-119-b a transport error on get_my_context -> the retryable '
      'error state, never the overview', (tester) async {
    final l10n = await en();
    final auth = FakeAdminAuthService(signedIn: true);
    addTearDown(auth.dispose);
    await _pump(
      tester,
      AdminApp(
        demoMode: false,
        authService: auth,
        fetchContext: () async =>
            const Failure<MyContext, AuthFailure>(AuthNetworkFailure()),
      ),
    );
    expect(find.text(l10n.authError), findsOneWidget);
    expect(find.text(l10n.authTryAgain), findsOneWidget);
    expect(find.text(l10n.adminOverviewTitle), findsNothing);
  });

  testWidgets('RF-119-b the MFA screen renders in Arabic (RTL) safely', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final auth = FakeAdminAuthService(signedIn: true);
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: restoflowLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          home: AdminMfaScreen(
            authService: auth,
            onVerified: () {},
            onSignOut: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.byType(AdminMfaScreen))),
      TextDirection.rtl,
    );
    expect(find.text('مطلوب مصادقة متعددة العوامل'), findsOneWidget);
  });
}
