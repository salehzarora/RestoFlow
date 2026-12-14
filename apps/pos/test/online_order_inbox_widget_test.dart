import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import 'package:restoflow_pos/src/data/online_order_inbox.dart';
import 'package:restoflow_pos/src/media/background_order_alert_bridge.dart';
import 'package:restoflow_pos/src/data/demo_menu.dart';
import 'package:restoflow_pos/src/data/order_submission.dart';
import 'package:restoflow_pos/src/design/pos_visual_tokens.dart';
import 'package:restoflow_pos/src/media/pos_media_image.dart';
import 'package:restoflow_pos/src/pos_menu_screen.dart';
import 'package:restoflow_pos/src/state/online_order_inbox_controller.dart';
import 'package:restoflow_pos/src/state/background_order_alerts.dart';
import 'package:restoflow_pos/src/state/outbox_controller.dart';
import 'package:restoflow_pos/src/state/pos_menu_provider.dart';
import 'package:restoflow_pos/src/state/ready_notifications_controller.dart';
import 'package:restoflow_pos/src/widgets/device_settings_menu.dart';
import 'package:restoflow_pos/src/widgets/language_selector.dart';
import 'package:restoflow_pos/src/widgets/online_order_inbox_sheet.dart';
import 'package:restoflow_pos/src/widgets/online_order_tabs.dart';
import 'package:restoflow_pos/src/state/pos_offline_state.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_pos/src/widgets/outbox_status_indicator.dart';
import 'package:restoflow_pos/src/widgets/ready_notification_bell.dart';
import 'package:restoflow_pos/src/widgets/recent_orders_sheet.dart';
import 'package:restoflow_pos/src/spool/online_order_print_hooks.dart';
import 'package:restoflow_pos/src/data/print_notice_review_store.dart';
import 'package:restoflow_pos/src/data/sync_cursor_store.dart';
import 'package:restoflow_pos/src/state/pos_sync_scope_provider.dart';
import 'package:restoflow_pos/src/state/print_notice_review.dart';
import 'support/print_notice_preferences.dart';

import 'online_order_inbox_fixtures.dart';

class _Controller extends OnlineOrderInboxController {
  _Controller(this.fixed);
  final OnlineOrderInboxState fixed;
  final decisions = <OnlineOrderDecision>[];
  String? reason;
  int? preparationMinutes;
  bool get hasIntent => state.intent != null;
  int refreshes = 0;
  void replace(OnlineOrderInboxState next) => state = next;
  @override
  OnlineOrderInboxState build() => fixed;
  @override
  DateTime now() => inboxNow;
  @override
  Future<void> refresh({bool loadMore = false}) async {
    refreshes++;
  }

  @override
  void onResume() {}
  @override
  void onPaused() {}
  @override
  Future<void> decide(
    String requestId,
    OnlineOrderDecision decision, {
    String? reason,
    int? preparationMinutes,
  }) async {
    if (state.intent != null) return;
    decisions.add(decision);
    this.reason = reason;
    this.preparationMinutes = preparationMinutes;
    state = state.copyWith(
      deciding: true,
      intent: OnlineInboxIntent(
        requestId: requestId,
        decisionId: decisionId,
        decision: decision,
        reason: reason,
        preparationMinutes: preparationMinutes,
      ),
    );
  }
}

class _QuietReady extends PosReadyNotificationsController {
  @override
  PosReadyNotificationsState build() => const PosReadyNotificationsState();
}

class _QuietOutbox extends OutboxController {
  @override
  List<OutboxEntry> build() => const [];
}

class _BackgroundAlerts extends BackgroundOrderAlerts {
  _BackgroundAlerts({this.authorizationExpired = false});
  final bool authorizationExpired;
  final choices = <bool>[];
  @override
  BackgroundOrderAlertState build() => BackgroundOrderAlertState(
    available: true,
    failed: authorizationExpired,
    authorizationExpired: authorizationExpired,
  );
  @override
  Future<void> setEnabled(bool value) async {
    choices.add(value);
    state = BackgroundOrderAlertState(available: true, enabled: value);
  }
}

class _AlertBridge
    implements BackgroundOrderAlertBridge, BackgroundOrderAlertRingReadiness {
  Future<bool> Function(String identity)? checkReadiness;
  @override
  Future<bool> ringReady(String identity) async =>
      await checkReadiness?.call(identity) ?? false;

  int permissionRequests = 0;
  int bindings = 0;
  int disables = 0;
  bool refuse = false;
  Completer<void>? permission;
  Completer<bool>? binding;
  @override
  Future<Map<String, dynamic>> prepare({bool requestPermission = false}) async {
    if (requestPermission) {
      permissionRequests++;
      await permission?.future;
    }
    return {
      'available': true,
      'enabled': requestPermission && !refuse,
      'installation_id': '11111111-1111-4111-8111-111111111111',
      'fcm_token': 'synthetic-token',
      'status_secret': '0' * 64,
      'generation': 1,
    };
  }

  @override
  Future<bool> bind(Map<String, dynamic> _) async {
    bindings++;
    return binding?.future ?? true;
  }

  @override
  Future<void> pending(Map<String, dynamic> _) async {}
  @override
  Future<void> suspend({bool retainOptIn = false}) async {}
  @override
  Future<void> disable() async {
    disables++;
  }

  @override
  Future<bool> consumeInboxTap() async => false;
  @override
  void setHints({
    required void Function() tokenChanged,
    required void Function() pendingHint,
  }) {}
  @override
  Future<void> dispose() async {}
}

Future<void> pumpNavbar(
  WidgetTester tester, {
  required String locale,
  required double width,
  required double scale,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        onlineOrderInboxControllerProvider.overrideWith(
          () => _Controller(
            OnlineOrderInboxState(
              requests: [inboxRequest()],
              serverTime: inboxNow,
            ),
          ),
        ),
        onlineOrderInboxIdentityProvider.overrideWithValue('test-authority'),
        posReadyNotificationsControllerProvider.overrideWith(_QuietReady.new),
        outboxControllerProvider.overrideWith(_QuietOutbox.new),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        // Use the real POS appbar; keep this regression focused on its geometry
        // instead of unrelated cart/menu text scaling.
        home: Builder(
          builder: (context) {
            final screen = const PosMenuScreen().build(context) as Scaffold;
            return Scaffold(appBar: screen.appBar);
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<_Controller> pumpInbox(
  WidgetTester tester, {
  String locale = 'en',
  Size size = const Size(390, 844),
  double scale = 1,
  OnlineOrderInboxState? state,
  OnlineOrderInboxRepository? orders,
  bool button = false,
  bool compact = false,
  PosMenuData? menu,
  bool menuUnavailable = false,
  WebOrderPrintOutcome? recovery,
  Future<WebOrderPrintOutcome?> Function()? readRecovery,
  Future<WebOrderPrintHistory?> Function()? readHistory,
  PrintNoticeReviewStore? reviewStore,
  StateProvider<String?>? authority,
  BackgroundOrderAlerts? backgroundAlerts,
  _AlertBridge? backgroundBridge,
  BackgroundOrderAlertRegistration? register,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final controller = _Controller(
    state ??
        OnlineOrderInboxState(requests: [inboxRequest()], serverTime: inboxNow),
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        if (orders != null)
          onlineOrderInboxRepositoryProvider.overrideWithValue(orders),
        if (backgroundBridge != null) ...[
          backgroundOrderAlertsBuildEnabledProvider.overrideWithValue(true),
          backgroundOrderAlertBridgeProvider.overrideWithValue(
            backgroundBridge,
          ),
          backgroundOrderAlertEndpointProvider.overrideWithValue(
            'https://synthetic.invalid/functions/v1/pos-order-alert-status',
          ),
          backgroundOrderAlertRegisterProvider.overrideWithValue(
            register ??
                (params, {authorize, isCurrent}) async => {
                  'ok': true,
                  'registration_id': '22222222-2222-4222-8222-222222222222',
                  'generation': '33333333-3333-4333-8333-333333333333',
                  'authority_expires_at': DateTime.now()
                      .toUtc()
                      .add(const Duration(minutes: 15))
                      .toIso8601String(),
                },
          ),
        ],
        if (backgroundAlerts != null)
          backgroundOrderAlertsProvider.overrideWith(() => backgroundAlerts),
        onlineInboxPrintRecoveryProvider.overrideWith((ref) async {
          if (readHistory != null) return readHistory();
          final outcome = readRecovery == null
              ? recovery
              : await readRecovery();
          return outcome == null
              ? null
              : WebOrderPrintHistory(unidentifiedOutcome: outcome);
        }),
        if (readHistory != null)
          posSyncScopeProvider.overrideWithValue(
            const PosSyncScope(
              organizationId: 'org',
              restaurantId: 'restaurant',
              branchId: 'branch',
              deviceId: 'device',
            ),
          ),
        if (reviewStore != null)
          printNoticeReviewStoreProvider.overrideWithValue(reviewStore),
        onlineOrderInboxControllerProvider.overrideWith(() => controller),
        onlineOrderInboxIdentityProvider.overrideWith(
          (ref) => authority == null ? 'test-authority' : ref.watch(authority),
        ),
        posMenuProvider.overrideWith((_) async {
          if (menuUnavailable) throw const PosMenuUnavailable();
          return menu ??
              const PosMenuData(categories: [], items: [], currencyCode: 'ILS');
        }),
      ],
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: button
              ? OnlineOrderInboxButton(compact: compact)
              : const OnlineOrderInboxSheet(),
        ),
      ),
    ),
  );
  await tester.pump();
  return controller;
}

class _AcceptedOrders extends UnavailableOnlineOrderInboxRepository
    implements FulfillmentRepository {
  bool pickup = true, delivery = false, courier = false, offline = false;
  int reads = 0;
  Completer<void>? delay;

  @override
  Future<List<FulfillmentOrder>> acceptedOrders() async {
    reads++;
    if (offline) throw TimeoutException('offline');
    Map<String, Object?> row(String id, String name, String phase, bool sent) =>
        {
          'order_id': id,
          'order_number': '#123456',
          'customer_name': name,
          'phase': phase,
          'fulfillment': id == canonicalId ? 'pickup' : 'delivery',
          'payment_status': id == canonicalId ? 'paid' : 'unpaid',
          'grand_total_minor': 4000,
          'accepted_at': '2026-12-12T12:55:00Z',
          if (sent) 'reminder_until': '2026-12-12T13:00:04Z',
        };
    final result = FulfillmentOrder.decodeQueue({
      'ok': true,
      'server_now': '2026-12-12T13:00:00Z',
      'orders': [
        if (pickup) row(canonicalId, 'Synthetic pickup', 'ready', false),
        if (delivery)
          row(
            'aaaaaaab-1234-4123-8123-000000000013',
            'Synthetic delivery',
            'preparing',
            false,
          ),
        if (courier)
          row(
            'aaaaaaac-1234-4123-8123-000000000014',
            'Courier',
            'out_for_delivery',
            true,
          ),
      ],
    });
    await delay?.future;
    return result;
  }

  @override
  Future<void> advanceAccepted(FulfillmentOrder order) async =>
      fail('navigation never changes an order');
}

void main() {
  final count = find.byKey(const Key('accepted-active-count'));
  final pending = find.byKey(const Key('pending-order-count'));
  final courier = find.byKey(const Key('accepted-reminder-count'));

  for (final language in ['ar', 'he', 'en']) {
    testWidgets('narrow $language tabs keep large counts visible at 150%', (
      t,
    ) async {
      bool? selected;
      await t.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: kSupportedLocales,
          localizationsDelegates: restoflowLocalizationsDelegates,
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
              child: SizedBox(
                width: 300,
                child: OnlineOrderTabs(
                  accepted: false,
                  pendingCount: 12,
                  acceptedCount: 123,
                  reminderCount: 10,
                  failed: false,
                  onSelect: (value) => selected = value,
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(t.widget<Text>(count).data, '123');
      expect(t.getTopLeft(count).dy, greaterThan(t.getBottomLeft(pending).dy));
      expect(t.getRect(count).overlaps(t.getRect(courier)), isFalse);
      await t.tap(count);
      expect(selected, isTrue);
    });
  }

  testWidgets(
    'live count on pending distinguishes work, dispatched reminders and unavailable reads',
    (t) async {
      final repo = _AcceptedOrders()
        ..delivery = true
        ..courier = true;
      await pumpInbox(
        t,
        locale: 'ar',
        size: const Size(1024, 600),
        orders: repo,
      );
      await t.pumpAndSettle();
      expect(t.widget<Text>(pending).data, '1');
      expect(t.widget<Text>(count).data, '2');
      expect(t.widget<Text>(courier).data, '1');
      expect(find.text('Synthetic pickup'), findsNothing);
      expect(repo.reads, 1);
      await t.pump(const Duration(seconds: 5));
      expect(courier, findsNothing);
      expect(t.widget<Text>(count).data, '2');
      repo
        ..pickup = false
        ..courier = false;
      await t.pump(const Duration(seconds: 8));
      await t.pumpAndSettle();
      expect(t.widget<Text>(count).data, '1');
      expect(repo.reads, 2);
      repo.offline = true;
      await t.pump(const Duration(seconds: 13));
      await t.pumpAndSettle();
      expect(count, findsNothing);
      expect(find.byIcon(Icons.cloud_off_outlined), findsWidgets);
      repo
        ..delivery = false
        ..offline = false;
      await t.tap(find.byKey(const Key('online-inbox-refresh')));
      await t.pumpAndSettle();
      expect(t.widget<Text>(count).data, '0');
      expect(t.widget<Text>(pending).data, '1');
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'acceptance racing an older read refreshes the badge without opening the tab',
    (t) async {
      final gate = Completer<void>();
      final repo = _AcceptedOrders()
        ..pickup = false
        ..delay = gate;
      final controller = await pumpInbox(t, orders: repo);
      expect(repo.reads, 1);
      expect(count, findsNothing);
      await controller.decide(
        requestId,
        OnlineOrderDecision.accept,
        preparationMinutes: 20,
      );
      repo
        ..pickup = true
        ..delay = null;
      controller.replace(OnlineOrderInboxState(serverTime: inboxNow));
      gate.complete();
      await t.pumpAndSettle();
      expect(repo.reads, 2);
      expect(t.widget<Text>(count).data, '1');
      expect(t.widget<Text>(pending).data, '0');
      expect(find.text('Synthetic pickup'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );

  for (final locale in ['ar', 'he', 'en']) {
    testWidgets(
      'accepted tab in $locale keeps pending independent and clears on cashier change',
      (t) async {
        final scope = StateProvider<String?>((_) => 'scope-one');
        await pumpInbox(
          t,
          locale: locale,
          size: const Size(800, 540),
          orders: _AcceptedOrders(),
          authority: scope,
        );
        final accepted = find.byKey(const Key('site-accepted-tab'));
        await t.pumpAndSettle();
        expect(t.widget<Text>(count).data, '1');
        expect(t.widget<Text>(pending).data, '1');
        expect(find.text('Synthetic pickup'), findsNothing);
        await t.tap(accepted);
        await t.pumpAndSettle();
        expect(find.text('Synthetic pickup'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('advance-$canonicalId')),
          findsOneWidget,
        );
        await t.tap(find.byKey(const Key('site-pending-tab')));
        await t.pumpAndSettle();
        expect(find.text('Synthetic pickup'), findsNothing);
        await t.tap(accepted);
        await t.pumpAndSettle();
        final container = ProviderScope.containerOf(
          t.element(accepted),
          listen: false,
        );
        container.read(scope.notifier).state = null;
        await t.pumpAndSettle();
        expect(find.text('Synthetic pickup'), findsNothing);
        expect(accepted, findsNothing);
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  for (final compact in [false, true]) {
    testWidgets(
      'home pickup icon tracks intake and the current device grant, compact=$compact',
      (tester) async {
        final alerts = _BackgroundAlerts();
        final native = _AlertBridge();
        final scope = StateProvider<String?>((_) => 'scope-a');
        var audible = true;
        final lateOldRead = Completer<bool>();
        var holdOldRead = false;
        native.checkReadiness = (identity) async =>
            identity == 'scope-a' &&
            (holdOldRead ? await lateOldRead.future : audible);
        final base = OnlineOrderInboxState(
          requests: [inboxRequest()],
          branchStatus: OnlineInboxBranchStatus.open,
          branchStatusReadAt: inboxNow,
        );
        final inbox = await pumpInbox(
          tester,
          state: base,
          button: true,
          compact: compact,
          backgroundAlerts: alerts,
          backgroundBridge: native,
          authority: scope,
        );
        final button = find.byKey(const Key('online-inbox-button'));
        final container = ProviderScope.containerOf(tester.element(button));
        final icon = find.descendant(
          of: button,
          matching: find.byIcon(Icons.shopping_bag_outlined),
        );
        Color? color() => tester.widget<Icon>(icon).color;
        final red = anyOf(
          RestoflowSemanticColors.dark.danger,
          RestoflowSemanticColors.light.danger,
        );
        final green = anyOf(
          RestoflowSemanticColors.dark.success,
          RestoflowSemanticColors.light.success,
        );
        final amber = anyOf(
          RestoflowSemanticColors.dark.warning,
          RestoflowSemanticColors.light.warning,
        );
        expect(color(), red);
        await alerts.setEnabled(true);
        await tester.pumpAndSettle();
        expect(color(), green);
        expect(
          find.descendant(of: button, matching: find.text('1')),
          findsOneWidget,
        );
        inbox.replace(
          base.copyWith(branchStatus: OnlineInboxBranchStatus.closed),
        );
        await tester.pumpAndSettle();
        expect(color(), red);
        inbox.replace(
          base.copyWith(branchStatus: OnlineInboxBranchStatus.alertsDisabled),
        );
        await tester.pumpAndSettle();
        expect(color(), red);
        inbox.replace(
          base.copyWith(branchStatus: OnlineInboxBranchStatus.unknown),
        );
        await tester.pumpAndSettle();
        expect(color(), amber);
        inbox.replace(
          base.copyWith(
            branchStatusReadAt: inboxNow.subtract(const Duration(minutes: 1)),
          ),
        );
        await tester.pumpAndSettle();
        expect(color(), amber);
        audible = false;
        inbox.replace(base);
        await tester.pumpAndSettle();
        expect(color(), red);
        audible = true;
        inbox.replace(
          base.copyWith(
            branchStatusReadAt: inboxNow.subtract(const Duration(seconds: 1)),
          ),
        );
        await tester.pumpAndSettle();
        expect(color(), green);
        container.read(posOfflineModeProvider.notifier).recordSetupRequired();
        await tester.pumpAndSettle();
        expect(color(), amber);
        container.read(posOfflineModeProvider.notifier).recordOnlineFetch();
        await tester.pumpAndSettle();
        expect(color(), green);
        holdOldRead = true;
        inbox.replace(base);
        await tester.pump();
        await tester.pump(const Duration(seconds: 2));
        await tester.pump();
        expect(color(), amber, reason: 'an unconfirmed native read is not OFF');
        inbox.replace(
          base.copyWith(
            branchStatusReadAt: inboxNow.subtract(const Duration(seconds: 1)),
          ),
        );
        await tester.pump();
        container.read(scope.notifier).state = 'scope-b';
        await tester.pump();
        lateOldRead.complete(true);
        await tester.pumpAndSettle();
        expect(
          color(),
          red,
          reason: 'an old till/identity cannot turn the new icon green',
        );
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(OnlineOrderInboxSheet), findsOneWidget);
      },
    );
  }
  WebOrderPrintHistoryIssue historyIssue({String job = 'one'}) =>
      WebOrderPrintHistoryIssue(
        scope: const PosSyncScope(
          organizationId: 'org',
          restaurantId: 'restaurant',
          branchId: 'branch',
          deviceId: 'device',
        ),
        localJobId: 'web-initial:$job',
        dispatchId: 'dispatch-$job',
        createdAt: DateTime.utc(2026, 10, 1),
        localStatus: 'blocked_configuration',
        attemptCount: 1,
        lastAttemptAt: DateTime.utc(2026, 10, 1),
        errorCode: 'transport_unavailable',
        terminalCode: null,
        supersededByDispatchId: null,
        outcome: WebOrderPrintOutcome.failed,
      );

  for (final language in ['ar', 'he', 'en']) {
    for (final width in [390.0, 1440.0]) {
      testWidgets(
        '$language $width historical review retains history and new failure',
        (tester) async {
          SharedPreferences.setMockInitialValues({});
          installPrintNoticePreferences();
          var history = WebOrderPrintHistory(issues: [historyIssue()]);
          final inbox = await pumpInbox(
            tester,
            locale: language,
            size: Size(width, 1000),
            state: const OnlineOrderInboxState(),
            readHistory: () async => history,
          );
          await tester.pumpAndSettle();
          final title = find.byKey(
            const Key('online-inbox-earlier-print-issue'),
          );
          expect(title, findsOneWidget);
          final l10n = AppLocalizations.of(tester.element(title));
          await tester.tap(find.byKey(const Key('online-inbox-print-history')));
          await tester.pumpAndSettle();
          final reviewButton = find.byKey(
            ValueKey('review-print-${historyIssue().fingerprint}'),
          );
          await tester.ensureVisible(reviewButton);
          await tester.tap(reviewButton);
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.posOnlineInboxPrintHistoryConfirm),
            findsOneWidget,
          );
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.widgetWithText(
                TextButton,
                l10n.posOnlineInboxPrintHistoryReview,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(title, findsNothing);
          expect(
            find.text(l10n.posOnlineInboxPrintHistoryReviewed),
            findsOneWidget,
          );
          expect(
            find.text(l10n.posOnlineInboxPrintHistoryUnresolved),
            findsOneWidget,
          );
          expect(
            find.byKey(ValueKey('print-history-${historyIssue().fingerprint}')),
            findsOneWidget,
          );
          expect(find.byType(SnackBar), findsNothing);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(OnlineOrderInboxSheet)),
          );
          container.invalidate(onlineInboxPrintRecoveryProvider);
          await tester.pumpAndSettle();
          expect(title, findsNothing);
          history = WebOrderPrintHistory(
            issues: [
              historyIssue(),
              historyIssue(job: 'new'),
            ],
          );
          container.invalidate(onlineInboxPrintRecoveryProvider);
          await tester.pumpAndSettle();
          expect(title, findsOneWidget);
          // A refresh revalidates the snapshot and closes its expansion. The
          // new failure is prominent; reopen history to inspect its own action.
          await tester.tap(find.byKey(const Key('online-inbox-print-history')));
          await tester.pumpAndSettle();
          expect(
            find.byKey(
              ValueKey('review-print-${historyIssue(job: 'new').fingerprint}'),
            ),
            findsOneWidget,
          );
          expect(inbox.decisions, isEmpty);
          expect(find.text(l10n.kioskKitchenRetry), findsNothing);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets(
    'cancel or authority change while review dialog is open writes nothing',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final presentation = installPrintNoticePreferences();
      final authority = StateProvider<String?>((_) => 'device-session|pin-a');
      final inbox = await pumpInbox(
        tester,
        state: const OnlineOrderInboxState(),
        authority: authority,
        readHistory: () async => WebOrderPrintHistory(issues: [historyIssue()]),
      );
      await tester.pumpAndSettle();
      final title = find.byKey(const Key('online-inbox-earlier-print-issue'));
      final l10n = AppLocalizations.of(tester.element(title));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OnlineOrderInboxSheet)),
      );
      await tester.tap(find.byKey(const Key('online-inbox-print-history')));
      await tester.pumpAndSettle();
      final button = find.byKey(
        ValueKey('review-print-${historyIssue().fingerprint}'),
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final dialog = find.byType(AlertDialog);
      final cancel = MaterialLocalizations.of(
        tester.element(dialog),
      ).cancelButtonLabel;
      await tester.tap(
        find.descendant(
          of: dialog,
          matching: find.widgetWithText(TextButton, cancel),
        ),
      );
      await tester.pumpAndSettle();
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      expect(presentation.values, isEmpty);
      await tester.tap(button);
      await tester.pumpAndSettle();
      container.read(authority.notifier).state = 'device-session|pin-b';
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: dialog,
          matching: find.widgetWithText(
            TextButton,
            l10n.posOnlineInboxPrintHistoryReview,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
      expect(presentation.values, isEmpty);
      expect(title, findsOneWidget);
      expect(inbox.decisions, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'review persistence failure leaves notice and unresolved history visible',
    (tester) async {
      final inbox = await pumpInbox(
        tester,
        state: const OnlineOrderInboxState(),
        readHistory: () async => WebOrderPrintHistory(issues: [historyIssue()]),
        reviewStore: PrintNoticeReviewStore(
          preferences: () => throw StateError('synthetic_unavailable'),
        ),
      );
      await tester.pumpAndSettle();
      final title = find.byKey(const Key('online-inbox-earlier-print-issue'));
      final l10n = AppLocalizations.of(tester.element(title));
      await tester.tap(find.byKey(const Key('online-inbox-print-history')));
      await tester.pumpAndSettle();
      final button = find.byKey(
        ValueKey('review-print-${historyIssue().fingerprint}'),
      );
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(
            TextButton,
            l10n.posOnlineInboxPrintHistoryReview,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      expect(
        find.byKey(const Key('online-inbox-print-review-failed')),
        findsOneWidget,
      );
      expect(find.text(l10n.posOnlineInboxPrintHistoryReviewed), findsNothing);
      expect(inbox.decisions, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  Future<void> openAcceptance(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('online-inbox-accept')));
    await tester.tap(find.byKey(const Key('online-inbox-accept')));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'pending customer phone opens contact without deciding the order',
    (t) async {
      final inbox = await pumpInbox(t);
      await t.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await t.pump();
      final phone = find.byKey(const Key('online-inbox-contact-phone'));
      await t.ensureVisible(phone);
      await t.tap(phone);
      await t.pumpAndSettle();
      expect(find.byKey(const Key('pos-contact-sheet')), findsOneWidget);
      expect(inbox.decisions, isEmpty);
      await t.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'delivery shows address and includes transit in arrival, only prep is committed',
    (tester) async {
      final raw = requestJson();
      raw['fulfillment'] = 'delivery';
      raw['delivery'] = {
        'zone_name': 'Zone A',
        'address': 'Street 23',
        'instructions': 'Side gate',
        'transit_minutes': 15,
        'phase': 'pending',
      };
      raw['totals']['tax_total_minor'] = 0;
      raw['totals']['delivery_fee_minor'] = 1000;
      raw['totals']['grand_total_minor'] = 3800;
      final controller = await pumpInbox(
        tester,
        state: OnlineOrderInboxState(
          requests: [OnlineOrderRequest.fromJson(raw)],
          serverTime: inboxNow,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pump();
      expect(find.text('Street 23'), findsOneWidget);
      expect(find.text('Side gate'), findsOneWidget);
      final accept = find.byKey(const Key('online-inbox-accept'));
      await tester.ensureVisible(accept);
      await tester.tap(accept);
      await tester.pumpAndSettle();
      final prep = find.byKey(const Key('online-inbox-preparation-20'));
      await tester.ensureVisible(prep);
      await tester.tap(prep);
      await tester.pump();
      expect(find.textContaining('Arrival in 35 min'), findsOneWidget);
      final confirm = find.byKey(const Key('online-inbox-accept-confirm'));
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.preparationMinutes, 20);
      expect(controller.decisions, [OnlineOrderDecision.accept]);
    },
  );
  for (final minutes in [10, 15, 20, 30, 45, 60]) {
    testWidgets('explicit quick choice $minutes accepts once, never defaults', (
      tester,
    ) async {
      final controller = await pumpInbox(tester);
      await openAcceptance(tester);
      final confirm = find.byKey(const Key('online-inbox-accept-confirm'));
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      expect(controller.decisions, isEmpty);
      for (final chip in tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      )) {
        expect(chip.selected, false);
      }
      final quick = find.byKey(Key('online-inbox-preparation-$minutes'));
      await tester.ensureVisible(quick);
      expect(tester.getSize(quick).height, greaterThanOrEqualTo(44));
      await tester.tap(quick);
      await tester.pump();
      await tester.ensureVisible(confirm);
      final callback = tester.widget<FilledButton>(confirm).onPressed!;
      await tester.tap(confirm);
      callback(); // a retained callback must still be single-flight
      await tester.pump(const Duration(milliseconds: 300));
      expect(controller.decisions, [OnlineOrderDecision.accept]);
      expect(controller.preparationMinutes, minutes);
    });
  }

  for (final cancel in ['cancel', 'dismiss', 'escape']) {
    testWidgets(
      'accept chooser $cancel creates no intent even after selection',
      (tester) async {
        final controller = await pumpInbox(tester);
        await openAcceptance(tester);
        await tester.tap(find.byKey(const Key('online-inbox-preparation-20')));
        await tester.pump();
        if (cancel == 'cancel') {
          await tester.ensureVisible(
            find.byKey(const Key('online-inbox-accept-cancel')),
          );
          await tester.tap(find.byKey(const Key('online-inbox-accept-cancel')));
        } else if (cancel == 'escape') {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('online-inbox-accept-dialog')),
          findsNothing,
        );
        expect(controller.decisions, isEmpty);
        expect(controller.hasIntent, false);
      },
    );
  }

  testWidgets('custom preparation time requires a strict integer in 1..240', (
    tester,
  ) async {
    final controller = await pumpInbox(tester);
    await openAcceptance(tester);
    final field = find.byKey(const Key('online-inbox-preparation-custom'));
    final confirm = find.byKey(const Key('online-inbox-accept-confirm'));
    for (final invalid in ['0', '241', '-1', '1.5', ' 1', 'abc']) {
      await tester.enterText(field, invalid);
      await tester.pump();
      expect(
        tester.widget<FilledButton>(confirm).onPressed,
        isNull,
        reason: invalid,
      );
    }
    await tester.enterText(field, '1');
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    expect(controller.decisions, isEmpty);
  });

  testWidgets('another device resolves while chooser is open: no acceptance', (
    tester,
  ) async {
    final controller = await pumpInbox(tester);
    await openAcceptance(tester);
    await tester.tap(find.byKey(const Key('online-inbox-preparation-15')));
    controller.replace(
      OnlineOrderInboxState(
        requests: [inboxRequest(status: 'accepted')],
        serverTime: inboxNow,
      ),
    );
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const Key('online-inbox-accept-confirm')),
          )
          .onPressed,
      isNull,
    );
    expect(controller.decisions, isEmpty);
  });

  for (final locale in ['ar', 'he', 'en']) {
    for (final size in [const Size(390, 844), const Size(1024, 768)]) {
      testWidgets(
        '$locale ${size.width}px preparation chooser stays keyboard-safe at 2x',
        (tester) async {
          final controller = await pumpInbox(
            tester,
            locale: locale,
            size: size,
            scale: 2,
          );
          await openAcceptance(tester);
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          addTearDown(tester.view.resetViewInsets);
          await tester.pump();
          final field = find.byKey(
            const Key('online-inbox-preparation-custom'),
          );
          await tester.ensureVisible(field);
          await tester.enterText(field, '240');
          await tester.pump();
          final dialog = find.byKey(const Key('online-inbox-accept-dialog'));
          expect(
            Directionality.of(tester.element(dialog)),
            locale == 'en' ? TextDirection.ltr : TextDirection.rtl,
          );
          final confirm = find.byKey(const Key('online-inbox-accept-confirm'));
          await tester.ensureVisible(confirm);
          expect(confirm.hitTestable(), findsOneWidget);
          expect(tester.getSize(confirm).height, greaterThanOrEqualTo(44));
          await tester.tap(confirm);
          await tester.pump(const Duration(milliseconds: 300));
          expect(controller.preparationMinutes, 240);
          expect(controller.decisions, [OnlineOrderDecision.accept]);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  for (final language in ['ar', 'he', 'en']) {
    for (final size in [const Size(800, 1100), const Size(1100, 700)]) {
      testWidgets(
        '$language rejection keyboard, rotation and large text $size',
        (tester) async {
          final controller = await pumpInbox(
            tester,
            locale: language,
            size: size,
            scale: 1.8,
          );
          await tester.tap(
            find.byKey(const ValueKey('online-request-$requestId')),
          );
          await tester.pump();
          await tester.ensureVisible(
            find.byKey(const Key('online-inbox-reject')),
          );
          await tester.tap(find.byKey(const Key('online-inbox-reject')));
          await tester.pumpAndSettle();
          final field = find.byKey(const Key('online-inbox-rejection-reason'));
          final confirm = find.byKey(const Key('online-inbox-reject-confirm'));
          final cancel = find.byKey(const Key('online-inbox-reject-cancel'));
          final l10n = AppLocalizations.of(tester.element(field));
          expect(
            tester.widget<TextField>(field).decoration!.labelText,
            l10n.posOnlineInboxReason,
          );
          expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
          await tester.enterText(field, '  نفد المخزون / אזל / sold out  ');
          tester.view.viewInsets = const FakeViewPadding(bottom: 300);
          addTearDown(tester.view.resetViewInsets);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(confirm);
          expect(
            tester.getRect(confirm).bottom,
            lessThanOrEqualTo(size.height - 300),
          );
          await tester.ensureVisible(cancel);
          expect(
            tester.getRect(cancel).bottom,
            lessThanOrEqualTo(size.height - 300),
          );
          tester.view.physicalSize = Size(size.height, size.width);
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(field).controller!.text,
            '  نفد المخزون / אזל / sold out  ',
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(confirm);
          await tester.tap(confirm);
          await tester.pump(const Duration(milliseconds: 300));
          expect(controller.decisions, [OnlineOrderDecision.reject]);
          expect(controller.reason, 'نفد المخزون / אזל / sold out');
        },
      );
    }
  }
  for (final action in ['cancel', 'dismiss', 'resolved', 'auth']) {
    testWidgets('rejection $action cannot submit a stale decision', (
      tester,
    ) async {
      final controller = await pumpInbox(tester);
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const Key('online-inbox-reject')));
      await tester.tap(find.byKey(const Key('online-inbox-reject')));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('online-inbox-rejection-reason'));
      await tester.enterText(field, 'Sold out');
      await tester.pump();
      if (action == 'cancel') {
        await tester.tap(find.byKey(const Key('online-inbox-reject-cancel')));
      } else if (action == 'dismiss') {
        await tester.tapAt(const Offset(2, 2));
      } else {
        controller.replace(
          OnlineOrderInboxState(
            requests: action == 'resolved' ? [] : [inboxRequest()],
            failure: action == 'auth'
                ? OnlineInboxFailure.invalidSession
                : null,
            serverTime: inboxNow,
          ),
        );
        await tester.pump();
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const Key('online-inbox-reject-confirm')),
              )
              .onPressed,
          isNull,
        );
      }
      await tester.pumpAndSettle();
      expect(controller.decisions, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('reason enforces trimmed Unicode length and controls', (
    tester,
  ) async {
    final controller = await pumpInbox(tester);
    await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('online-inbox-reject')));
    await tester.tap(find.byKey(const Key('online-inbox-reject')));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('online-inbox-rejection-reason'));
    final confirm = find.byKey(const Key('online-inbox-reject-confirm'));
    for (final invalid in ['   ', '🙂' * 241, 'reason\nprivate']) {
      await tester.enterText(field, invalid);
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    }
    await tester.enterText(field, '🙂' * 240);
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    expect(controller.decisions, isEmpty);
  });
  for (final language in ['ar', 'he', 'en']) {
    for (final cancel in ['cancel', 'dismiss']) {
      testWidgets(
        '$language real callback $cancel never prompts or registers',
        (tester) async {
          final bridge = _AlertBridge();
          var registrations = 0;
          final inbox = await pumpInbox(
            tester,
            locale: language,
            backgroundBridge: bridge,
            register: (params, {authorize, isCurrent}) async {
              registrations++;
              return {};
            },
          );
          final toggle = find.byKey(const Key('background-order-alert-switch'));
          final callback = tester.widget<SwitchListTile>(toggle).onChanged!;
          callback(true);
          callback(
            true,
          ); // one confirmation, even using the original callback twice
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          if (cancel == 'cancel') {
            final label = MaterialLocalizations.of(
              tester.element(find.byType(AlertDialog)),
            ).cancelButtonLabel;
            await tester.tap(find.text(label));
          } else {
            await tester.binding.handlePopRoute();
          }
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);
          expect(bridge.permissionRequests, 0);
          expect(registrations, 0);
          expect(inbox.decisions, isEmpty);
        },
      );
    }
    testWidgets(
      '$language real confirmation shows pending then ON only after bind',
      (tester) async {
        final bridge = _AlertBridge()
          ..permission = Completer<void>()
          ..binding = Completer<bool>();
        final inbox = await pumpInbox(
          tester,
          locale: language,
          backgroundBridge: bridge,
        );
        final toggle = find.byKey(const Key('background-order-alert-switch'));
        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        final l10n = AppLocalizations.of(
          tester.element(find.byType(AlertDialog)),
        );
        await tester.tap(find.text(l10n.posBackgroundOrderAlertsEnable));
        await tester.pump();
        await tester.pump(
          const Duration(milliseconds: 250),
        ); // dialog animation only
        expect(bridge.permissionRequests, 1);
        expect(
          find.byKey(const Key('background-order-alert-pending')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('background-order-alert-cancel')),
          findsOneWidget,
        );
        expect(tester.widget<SwitchListTile>(toggle).value, false);
        bridge.permission!.complete();
        await tester.pump();
        expect(bridge.bindings, 1);
        expect(tester.widget<SwitchListTile>(toggle).value, false);
        bridge.binding!.complete(true);
        await tester.pumpAndSettle();
        expect(tester.widget<SwitchListTile>(toggle).value, true);
        expect(
          find.byKey(const Key('background-alert-authorized-until')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('background-alert-clear-preference')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('background-order-alert-pending')),
          findsNothing,
        );
        expect(inbox.decisions, isEmpty);
      },
    );
    testWidgets('$language real refusal is visible with usable OFF control', (
      tester,
    ) async {
      final bridge = _AlertBridge()..refuse = true;
      await pumpInbox(tester, locale: language, backgroundBridge: bridge);
      final toggle = find.byKey(const Key('background-order-alert-switch'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(AlertDialog)),
      );
      await tester.tap(find.text(l10n.posBackgroundOrderAlertsEnable));
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.posBackgroundOrderAlertsUnavailable),
        findsOneWidget,
      );
      expect(tester.widget<SwitchListTile>(toggle).value, false);
      expect(tester.widget<SwitchListTile>(toggle).onChanged, isNotNull);
      expect(bridge.bindings, 0);
    });
  }
  testWidgets(
    'Cancel pending permission rejects late result and restores usable OFF',
    (tester) async {
      final bridge = _AlertBridge()..permission = Completer<void>();
      var registrations = 0;
      await pumpInbox(
        tester,
        backgroundBridge: bridge,
        register: (params, {authorize, isCurrent}) async {
          registrations++;
          return {};
        },
      );
      final toggle = find.byKey(const Key('background-order-alert-switch'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(AlertDialog)),
      );
      await tester.tap(find.text(l10n.posBackgroundOrderAlertsEnable));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.byKey(const Key('background-order-alert-cancel')));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(toggle).value, false);
      expect(tester.widget<SwitchListTile>(toggle).onChanged, isNotNull);
      bridge.permission!.complete();
      await tester.pumpAndSettle();
      expect(registrations, 0);
      expect(bridge.bindings, 0);
      expect(bridge.disables, greaterThan(0));
    },
  );
  testWidgets('OFF invalidates already displayed confirmation', (tester) async {
    final bridge = _AlertBridge();
    await pumpInbox(tester, backgroundBridge: bridge);
    final toggle = find.byKey(const Key('background-order-alert-switch'));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(OnlineOrderInboxSheet)),
    );
    await container
        .read(backgroundOrderAlertsProvider.notifier)
        .setEnabled(false);
    final l10n = AppLocalizations.of(tester.element(find.byType(AlertDialog)));
    await tester.tap(find.text(l10n.posBackgroundOrderAlertsEnable));
    await tester.pumpAndSettle();
    expect(bridge.permissionRequests, 0);
    expect(bridge.bindings, 0);
    expect(tester.widget<SwitchListTile>(toggle).value, false);
  });
  testWidgets(
    'real notification lifecycle resumes permission from inactive once',
    (tester) async {
      final bridge = _AlertBridge()..permission = Completer<void>();
      await pumpInbox(tester, button: true, backgroundBridge: bridge);
      await tester.tap(find.byKey(const Key('online-inbox-button')));
      await tester.pumpAndSettle();
      final toggle = find.byKey(const Key('background-order-alert-switch'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(AlertDialog)),
      );
      await tester.tap(find.text(l10n.posBackgroundOrderAlertsEnable));
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      bridge.permission!.complete();
      await tester.pump();
      expect(bridge.bindings, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(bridge.permissionRequests, 1);
      expect(bridge.bindings, 1);
      expect(tester.widget<SwitchListTile>(toggle).value, true);
    },
  );
  for (final language in ['ar', 'he', 'en']) {
    testWidgets(
      '$language expired alert authority asks for sign-in without authorizing orders',
      (tester) async {
        final alerts = _BackgroundAlerts(authorizationExpired: true);
        final inbox = await pumpInbox(
          tester,
          locale: language,
          backgroundAlerts: alerts,
        );
        final toggle = find.byKey(const Key('background-order-alert-switch'));
        final l10n = AppLocalizations.of(tester.element(toggle));
        expect(find.text(l10n.posBackgroundOrderAlertsSignIn), findsOneWidget);
        expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
        expect(alerts.choices, isEmpty);
        expect(
          find.byKey(const Key('background-alert-authorized-until')),
          findsNothing,
        );
        final clear = find.byKey(
          const Key('background-alert-clear-preference'),
        );
        await tester.ensureVisible(clear);
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(alerts.choices, [false]);
        expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
        expect(clear, findsNothing);
        expect(inbox.decisions, isEmpty);
      },
    );
    for (final width in [390.0, 1024.0]) {
      testWidgets(
        '$language $width background opt-in explanation precedes enabling',
        (tester) async {
          final alerts = _BackgroundAlerts();
          final inbox = await pumpInbox(
            tester,
            locale: language,
            size: Size(width, 844),
            scale: 2,
            backgroundAlerts: alerts,
          );
          final toggle = find.descendant(
            of: find.byKey(const Key('background-order-alert-switch')),
            matching: find.byType(Switch),
          );
          await tester.ensureVisible(toggle);
          await tester.tap(toggle);
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(alerts.choices, isEmpty);
          final context = tester.element(find.byType(AlertDialog));
          final l10n = AppLocalizations.of(context);
          expect(
            find.text(l10n.posBackgroundOrderAlertsExplanation),
            findsOneWidget,
          );
          await tester.tap(find.text(l10n.posBackgroundOrderAlertsEnable));
          await tester.pumpAndSettle();
          expect(alerts.choices, [true]);
          expect(inbox.decisions, isEmpty);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets(
    'new equal print failures surface once each and dismissal changes no outcome',
    (tester) async {
      final controller = await pumpInbox(
        tester,
        button: true,
        state: const OnlineOrderInboxState(),
        recovery: WebOrderPrintOutcome.failed,
      );
      final button = find.byKey(const Key('online-inbox-button'));
      final container = ProviderScope.containerOf(tester.element(button));
      await tester.pumpAndSettle();
      final first = const OnlineOrderInboxState(
        printOutcome: WebOrderPrintOutcome.failed,
        printResultSequence: 1,
      );
      controller.replace(first);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      final messenger = ScaffoldMessenger.of(tester.element(button));
      messenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      expect(controller.decisions, isEmpty);
      expect(
        container.read(onlineOrderInboxControllerProvider).printOutcome,
        WebOrderPrintOutcome.failed,
      );

      // Refreshing either projection is not a new attempt, including after a
      // staff member dismisses the transient message.
      controller.replace(first.copyWith(loading: true));
      container.invalidate(onlineInboxPrintRecoveryProvider);
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      controller.replace(first.copyWith(printResultSequence: 2));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsOneWidget);
      messenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(controller.decisions, isEmpty);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('online-inbox-earlier-print-issue')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('online-inbox-earlier-print-status')),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'unchanged durable print recovery stays quiet across refresh and reopen',
    (tester) async {
      var reads = 0;
      final controller = await pumpInbox(
        tester,
        button: true,
        state: const OnlineOrderInboxState(),
        readRecovery: () async {
          reads++;
          return WebOrderPrintOutcome.failed;
        },
      );
      final button = find.byKey(const Key('online-inbox-button'));
      final container = ProviderScope.containerOf(tester.element(button));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      for (var refresh = 0; refresh < 3; refresh++) {
        container.invalidate(onlineInboxPrintRecoveryProvider);
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
      }
      for (var opening = 0; opening < 2; opening++) {
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('online-inbox-print-status')),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(reads, greaterThan(1));
      expect(controller.decisions, isEmpty);
    },
  );
  testWidgets(
    'restart recovery projects durable hold without a retry control',
    (tester) async {
      await pumpInbox(
        tester,
        state: const OnlineOrderInboxState(),
        recovery: WebOrderPrintOutcome.reconciliationRequired,
      );
      final status = find.byKey(const Key('online-inbox-print-status'));
      final l10n = AppLocalizations.of(tester.element(status));
      expect(tester.widget<Text>(status).data, l10n.kioskKitchenLastPossibly);
      expect(find.text(l10n.kioskKitchenRetry), findsNothing);
    },
  );
  for (final locale in ['ar', 'he', 'en']) {
    testWidgets(
      '$locale a new success does not conceal an earlier unresolved ticket',
      (tester) async {
        await pumpInbox(
          tester,
          locale: locale,
          state: const OnlineOrderInboxState(
            printOutcome: WebOrderPrintOutcome.sent,
            printResultSequence: 1,
          ),
          recovery: WebOrderPrintOutcome.reconciliationRequired,
        );
        await tester.pumpAndSettle();
        final status = find.byKey(const Key('online-inbox-print-status'));
        final earlier = find.byKey(
          const Key('online-inbox-earlier-print-status'),
        );
        final heading = find.byKey(
          const Key('online-inbox-earlier-print-issue'),
        );
        final l10n = AppLocalizations.of(tester.element(status));
        expect(
          tester.widget<Text>(status).data,
          l10n.posKitchenTicketPrintedSnack,
        );
        expect(
          tester.widget<Text>(earlier).data,
          l10n.kioskKitchenLastPossibly,
        );
        expect(
          tester.widget<Text>(heading).data,
          l10n.posOnlineInboxEarlierPrintIssue,
        );
        expect(find.text(l10n.kioskKitchenRetry), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      '$locale targeted print status is honest and has no automatic retry action',
      (tester) async {
        await pumpInbox(
          tester,
          locale: locale,
          state: const OnlineOrderInboxState(
            printOutcome: WebOrderPrintOutcome.reconciliationRequired,
          ),
        );
        final status = find.byKey(const Key('online-inbox-print-status'));
        final l10n = AppLocalizations.of(tester.element(status));
        expect(tester.widget<Text>(status).data, l10n.kioskKitchenLastPossibly);
        expect(find.text(l10n.kioskKitchenRetry), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      '$locale known no-write failure does not claim possible printing',
      (tester) async {
        await pumpInbox(
          tester,
          locale: locale,
          state: const OnlineOrderInboxState(
            printOutcome: WebOrderPrintOutcome.failed,
          ),
        );
        final status = find.byKey(const Key('online-inbox-print-status'));
        final l10n = AppLocalizations.of(tester.element(status));
        expect(tester.widget<Text>(status).data, l10n.kioskKitchenLastFailed);
        expect(find.text(l10n.kioskKitchenLastPossibly), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
  const menuId = '60000000-0000-4000-8000-000000000001';
  const correctUrl = 'https://example.invalid/exact-id.png';
  const wrongUrl = 'https://example.invalid/same-name-wrong-id.png';
  const menu = PosMenuData(
    categories: [],
    currencyCode: 'ILS',
    items: [
      DemoMenuItem(
        id: '60000000-0000-4000-8000-000000000002',
        name: 'وجبة / ארוחה',
        priceMinor: 5,
        categoryId: 'category',
        categoryName: 'Food',
        imageUrl: wrongUrl,
      ),
      DemoMenuItem(
        id: menuId,
        name: 'Current renamed menu item',
        priceMinor: 999999,
        categoryId: 'category',
        categoryName: 'Food',
        imageUrl: correctUrl,
      ),
    ],
  );
  testWidgets(
    'list shows pending arrival summary quantity total and exact-ID photos',
    (tester) async {
      final requested = <String>[];
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4AWMAAQAABQABDQottAAAAABJRU5ErkJggg==',
      );
      debugPosMediaImageProviderOverride = (url) {
        requested.add(url);
        return MemoryImage(png);
      };
      addTearDown(() => debugPosMediaImageProviderOverride = NetworkImage.new);
      final json = requestJson();
      json['items'][0]['notes'] = 'Item snapshot note';
      await pumpInbox(
        tester,
        menu: menu,
        state: OnlineOrderInboxState(
          requests: [OnlineOrderRequest.fromJson(json)],
          serverTime: inboxNow,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Order pending'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('online-inbox-arrival-$requestId')),
        findsOneWidget,
      );
      expect(find.text('2 items'), findsOneWidget);
      expect(find.text('2 × وجبة / ארוחה'), findsOneWidget);
      expect(find.text('₪29.40'), findsOneWidget);
      expect(requested, isNotEmpty);
      expect(requested.every((url) => url == correctUrl), isTrue);
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pumpAndSettle();
      expect(find.text('Current renamed menu item'), findsNothing);
      expect(find.text('2 × وجبة / ארוחה'), findsOneWidget);
      expect(find.text('2 × جبنة / גבינה · ₪2.00'), findsOneWidget);
      expect(find.text('Item snapshot note'), findsOneWidget);
      expect(find.text('بدون بصل / בלי בצל'), findsOneWidget);
      expect(find.text('Item note'), findsOneWidget);
      expect(find.text('Customer notes'), findsOneWidget);
      expect(find.text('₪28.00'), findsWidgets);
      expect(
        find.byKey(const ValueKey('online-inbox-image-$menuId')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('missing ID and unavailable menu never use name-based photos', (
    tester,
  ) async {
    final requested = <String>[];
    debugPosMediaImageProviderOverride = (url) {
      requested.add(url);
      return MemoryImage(Uint8List(0));
    };
    addTearDown(() => debugPosMediaImageProviderOverride = NetworkImage.new);
    for (final unavailable in [false, true]) {
      await tester.pumpWidget(const SizedBox());
      await pumpInbox(
        tester,
        menu: PosMenuData(
          categories: [],
          items: [menu.items.first],
          currencyCode: 'ILS',
        ),
        menuUnavailable: unavailable,
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('online-inbox-image-fallback-$menuId')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pumpAndSettle();
      expect(find.text('2 × وجبة / ארוחה'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('online-inbox-image-fallback-$menuId')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }
    expect(requested, isEmpty);
  });
  testWidgets(
    'broken authenticated photo falls back without blocking actions',
    (tester) async {
      debugPosMediaImageProviderOverride = (_) => MemoryImage(Uint8List(0));
      addTearDown(() => debugPosMediaImageProviderOverride = NetworkImage.new);
      await pumpInbox(tester, menu: menu);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('online-inbox-image-fallback-$menuId')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('online-inbox-image-fallback-$menuId')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('online-inbox-accept')))
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
  for (final locale in ['en', 'ar', 'he']) {
    testWidgets('$locale displays each item note beside its own line', (
      tester,
    ) async {
      final json = requestJson();
      json['items'][0]['notes'] = 'بدون بصل\nבלי בצל 🍽';
      json['items'] = [
        json['items'][0],
        {...json['items'][0], 'notes': 'Extra onion'},
      ];
      json['totals']['subtotal_minor'] = 5600;
      json['totals']['tax_total_minor'] = 280;
      json['totals']['grand_total_minor'] = 5880;
      await pumpInbox(
        tester,
        locale: locale,
        state: OnlineOrderInboxState(
          requests: [OnlineOrderRequest.fromJson(json)],
          serverTime: inboxNow,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pump();
      expect(find.text('بدون بصل\nבלי בצל 🍽'), findsOneWidget);
      expect(find.text('Extra onion'), findsOneWidget);
      expect(find.text('بدون بصل / בלי בצל'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final locale in ['en', 'ar', 'he']) {
    for (final width in [
      320.0,
      360.0,
      390.0,
      430.0,
      480.0,
      520.0,
      900.0,
      1280.0,
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          '$locale ${width}px ${scale}x inbox shares approved navbar height',
          (tester) async {
            await pumpNavbar(
              tester,
              locale: locale,
              width: width,
              scale: scale,
            );
            expect(tester.takeException(), isNull);
            expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNull);
            expect(
              tester.getSize(find.byType(AppBar)).height,
              posTopBarMetricsFor(width).height,
            );
            expect(
              tester.getSize(find.byKey(const Key('pos-brand-tile'))).width,
              width == 520 ? greaterThanOrEqualTo(40) : greaterThan(0),
            );
            final inbox = find.byKey(const Key('online-inbox-button'));
            expect(inbox.hitTestable(), findsOneWidget);
            expect(tester.getSize(inbox).width, greaterThanOrEqualTo(44));
            expect(tester.getSize(inbox).height, greaterThanOrEqualTo(44));
            final inboxWidget = tester.widget<IconButton>(inbox);
            expect(inboxWidget.tooltip, isNotEmpty);
            final badge = tester.widget<Badge>(
              find.descendant(of: inbox, matching: find.byType(Badge)),
            );
            expect(badge.isLabelVisible, isTrue);
            final existingActions = [
              find.byType(ReadyNotificationBell),
              find.byType(RecentOrdersButton),
              find.byType(OutboxStatusIndicator),
              find.byType(LanguageSelector),
              find.byType(DeviceSettingsMenu),
            ];
            for (final action in existingActions) {
              expect(action.hitTestable(), findsOneWidget);
            }
            final coordinates = [
              tester.getCenter(existingActions.first).dx,
              tester.getCenter(inbox).dx,
              ...existingActions.skip(1).map((f) => tester.getCenter(f).dx),
            ];
            for (var i = 1; i < coordinates.length; i++) {
              expect(
                coordinates[i],
                locale == 'en'
                    ? greaterThan(coordinates[i - 1])
                    : lessThan(coordinates[i - 1]),
              );
            }
            await tester.tap(inbox);
            await tester.pumpAndSettle();
            expect(find.byKey(const Key('online-inbox-sheet')), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
  for (final locale in ['en', 'ar', 'he']) {
    for (final size in [
      const Size(390, 844),
      const Size(1024, 768),
      const Size(1440, 900),
    ]) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          '$locale ${size.width}px ${scale}x details and actions fit',
          (tester) async {
            await pumpInbox(tester, locale: locale, size: size, scale: scale);
            await tester.tap(
              find.byKey(const ValueKey('online-request-$requestId')),
            );
            await tester.pump();
            final detail = find.byKey(const Key('online-inbox-details'));
            expect(find.text('+972501234567'), findsOneWidget);
            expect(
              find.descendant(
                of: detail,
                matching: find.text('2 × وجبة / ארוחה'),
              ),
              findsOneWidget,
            );
            expect(find.text('2 × جبنة / גבינה · ₪2.00'), findsOneWidget);
            expect(find.text('بدون بصل / בלי בצל'), findsOneWidget);
            expect(
              Directionality.of(tester.element(detail)),
              locale == 'en' ? TextDirection.ltr : TextDirection.rtl,
            );
            await tester.ensureVisible(
              find.byKey(const Key('online-inbox-accept')),
            );
            await tester.pump();
            expect(
              tester
                  .getSize(find.byKey(const Key('online-inbox-accept')))
                  .height,
              greaterThanOrEqualTo(56),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
  testWidgets('badge opens one sheet on double tap', (tester) async {
    await pumpInbox(tester, button: true);
    expect(find.byType(Badge), findsOneWidget);
    await tester.tap(find.byKey(const Key('online-inbox-button')));
    await tester.tap(
      find.byKey(const Key('online-inbox-button')),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('online-inbox-sheet')), findsOneWidget);
  });
  testWidgets('accept is single flight and rejection requires a reason', (
    tester,
  ) async {
    final controller = await pumpInbox(tester);
    await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('online-inbox-reject')));
    await tester.tap(find.byKey(const Key('online-inbox-reject')));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const Key('online-inbox-reject-confirm')),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const Key('online-inbox-rejection-reason')),
      'Sold out',
    );
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const Key('online-inbox-reject-confirm')),
    );
    await tester.tap(find.byKey(const Key('online-inbox-reject-confirm')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.decisions, [OnlineOrderDecision.reject]);
    expect(controller.reason, 'Sold out');
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('online-inbox-accept')))
          .onPressed,
      isNull,
    );
  });
  testWidgets('loading empty expired unavailable and error are honest', (
    tester,
  ) async {
    for (final state in [
      const OnlineOrderInboxState(loading: true),
      const OnlineOrderInboxState(),
      const OnlineOrderInboxState(failure: OnlineInboxFailure.unavailable),
      const OnlineOrderInboxState(failure: OnlineInboxFailure.malformed),
      const OnlineOrderInboxState(failure: OnlineInboxFailure.requestExpired),
    ]) {
      await tester.pumpWidget(const SizedBox());
      await pumpInbox(tester, state: state);
      expect(find.byKey(const Key('online-inbox-empty')), findsOneWidget);
      if (state.loading)
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
  testWidgets('uncertain decisions disable both actions and expose recovery', (
    tester,
  ) async {
    await pumpInbox(
      tester,
      state: OnlineOrderInboxState(
        requests: [inboxRequest()],
        uncertain: true,
        intent: const OnlineInboxIntent(
          requestId: requestId,
          decisionId: decisionId,
          decision: OnlineOrderDecision.accept,
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
    await tester.pump();
    expect(find.byKey(const Key('online-inbox-recover')), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('online-inbox-accept')))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<OutlinedButton>(find.byKey(const Key('online-inbox-reject')))
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
  testWidgets('expired and unauthorized requests retain disabled actions', (
    tester,
  ) async {
    final expired = requestJson();
    expired['expires_at'] = inboxNow
        .subtract(const Duration(minutes: 1))
        .toIso8601String();
    for (final state in [
      OnlineOrderInboxState(requests: [OnlineOrderRequest.fromJson(expired)]),
      OnlineOrderInboxState(
        requests: [inboxRequest()],
        failure: OnlineInboxFailure.invalidSession,
      ),
      OnlineOrderInboxState(
        requests: [inboxRequest()],
        failure: OnlineInboxFailure.permissionDenied,
      ),
    ]) {
      await tester.pumpWidget(const SizedBox());
      final controller = await pumpInbox(tester, state: state);
      await tester.tap(find.byKey(const ValueKey('online-request-$requestId')));
      await tester.pump();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('online-inbox-accept')))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('online-inbox-reject')),
            )
            .onPressed,
        isNull,
      );
      expect(controller.decisions, isEmpty);
      expect(tester.takeException(), isNull);
    }
  });
}
