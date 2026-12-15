import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/admin/settings_topic.dart';
import 'package:restoflow_dashboard/src/online_orders/online_order_settings_copy.dart';
import 'package:restoflow_dashboard/src/online_orders/online_order_settings_repository.dart';
import 'package:restoflow_dashboard/src/online_orders/online_order_settings_section.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

const _initial = OnlineOrderSettings(
  revision: '40',
  values: OnlineOrderValues(ordering: true, alerts: true, printing: false),
);

const _ownerLabels = {
  'ar': [
    'السماح للزبائن بالطلب من الموقع',
    'إشعارات الطلبات على أجهزة الكاشير',
    'السماح بطباعة طلبات الموقع الجديدة',
  ],
  'he': [
    'לאפשר ללקוחות להזמין מהאתר',
    'התראות הזמנות במכשירי הקופה',
    'לאפשר הדפסת הזמנות חדשות מהאתר',
  ],
  'en': [
    'Allow customers to order from the website',
    'Order alerts on cash register devices',
    'Allow printing of new website orders',
  ],
};

const _ownerActions = {
  'ar': [
    'حفظ الإعدادات',
    'تحديث الإعدادات',
    'تجاهل التغييرات غير المحفوظة وتحديث الإعدادات',
  ],
  'he': [
    'שמירת ההגדרות',
    'רענון ההגדרות',
    'ביטול השינויים שלא נשמרו ורענון ההגדרות',
  ],
  'en': [
    'Save settings',
    'Refresh settings',
    'Discard unsaved changes and refresh settings',
  ],
};

class _Repo implements OnlineOrderSettingsRepository {
  OnlineOrderSettings state = _initial;
  OnlineOrderOutcome readOutcome = OnlineOrderOutcome.ok;
  OnlineOrderOutcome saveOutcome = OnlineOrderOutcome.ok;
  OnlineOrderReconciliation? reconciliation;
  Completer<void>? readGate;
  Completer<void>? saveGate;
  bool failReadAfterSave = false;
  int reads = 0;
  int reconciles = 0;
  final writes = <OnlineOrderMutation>[];

  @override
  Future<OnlineOrderResult> read() async {
    reads++;
    await readGate?.future;
    if (failReadAfterSave && writes.isNotEmpty) {
      return const OnlineOrderResult(OnlineOrderOutcome.unavailable);
    }
    return OnlineOrderResult(
      readOutcome,
      settings: readOutcome == OnlineOrderOutcome.ok ? state : null,
    );
  }

  @override
  Future<OnlineOrderResult> save(OnlineOrderMutation intent) async {
    writes.add(intent);
    await saveGate?.future;
    if (saveOutcome == OnlineOrderOutcome.ok) {
      state = OnlineOrderSettings(revision: '41', values: intent.values);
      return OnlineOrderResult(OnlineOrderOutcome.ok, settings: state);
    }
    return OnlineOrderResult(saveOutcome, settings: state);
  }

  @override
  Future<OnlineOrderReconciliation> reconcile(
    OnlineOrderMutation intent,
  ) async {
    reconciles++;
    return reconciliation ??
        const OnlineOrderReconciliation(OnlineOrderOutcome.unavailable);
  }
}

ThemeData _captureFontTheme(ThemeData theme) {
  // Brand button styles retain their own text styles. Use the real capture
  // font there too, preserving every other production style property.
  ButtonStyle? buttonFont(ButtonStyle? style) => style?.copyWith(
    textStyle: WidgetStateProperty.resolveWith(
      (states) =>
          style.textStyle?.resolve(states)?.copyWith(fontFamily: 'QAArial'),
    ),
  );
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamily: 'QAArial'),
    filledButtonTheme: FilledButtonThemeData(
      style: buttonFont(theme.filledButtonTheme.style),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: buttonFont(theme.outlinedButtonTheme.style),
    ),
    textButtonTheme: TextButtonThemeData(
      style: buttonFont(theme.textButtonTheme.style),
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  _Repo repo, {
  String language = 'en',
  bool canManage = true,
  double width = 1200,
  double textScale = 1,
  bool settle = true,
  GlobalKey? key,
  SettingsTopic? topic,
}) async {
  final theme = restoflowLightBrandTheme();
  tester.view.physicalSize = Size(width, 1500);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: Platform.environment['BIZBOT_ONLINE_CONTROLS_CAPTURE_DIR'] != null
          ? _captureFontTheme(theme)
          : theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      locale: Locale(language),
      localizationsDelegates: restoflowLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: RepaintBoundary(
              key: const Key('capture'),
              child: OnlineOrderSettingsSection(
                key: key,
                topic: topic,
                repository: repo,
                canManage: canManage,
                branchName: 'QA — Synthetic branch',
                mutationId: () => '157bc841-5b3d-4e42-b551-7ad00c6a8a19',
              ),
            ),
          ),
        ),
      ),
    ),
  );
  if (settle)
    await tester.pumpAndSettle();
  else
    await tester.pump();
}

SwitchListTile _toggle(WidgetTester tester, String key) =>
    tester.widget(find.byKey(Key('online-order-$key-toggle')));

Future<void> _tap(WidgetTester tester, String key, {bool settle = true}) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  if (settle)
    await tester.pumpAndSettle();
  else
    await tester.pump();
}

Future<void> _capture(WidgetTester tester, String name) async {
  final directory = Platform.environment['BIZBOT_ONLINE_CONTROLS_CAPTURE_DIR'];
  if (directory == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('capture')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(
      '$directory/$name.png',
    ).writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  test('shift duration uses the same thousands separator in every locale', () {
    for (final code in ['ar', 'he', 'en']) {
      final copy = OnlineOrderSettingsCopy(code);
      expect(copy.ringCapMinutes(1440), contains('1,440'));
      expect(copy.ringCapMinutes(480), contains('480'));
    }
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  const topics = {
    SettingsTopic.orders: 'ordering',
    SettingsTopic.alerts: 'alerts',
    SettingsTopic.printing: 'printing',
  };
  for (final entry in topics.entries) {
    testWidgets(
      'focus ${entry.value} while retaining the two other CAS values',
      (tester) async {
        final repo = _Repo(), key = GlobalKey();
        await _pump(
          tester,
          repo,
          key: key,
          topic: entry.key,
          width: 360,
          language: 'ar',
        );
        expect(find.byType(SwitchListTile), findsOneWidget);
        expect(OnlineOrderSettingsSection.hasPendingChanges(key), isFalse);
        await _tap(tester, 'online-order-${entry.value}-toggle');
        expect(OnlineOrderSettingsSection.hasPendingChanges(key), isTrue);
        repo.saveGate = Completer<void>();
        await _tap(tester, 'online-order-save', settle: false);
        expect(OnlineOrderSettingsSection.isBusy(key), isTrue);
        expect(OnlineOrderSettingsSection.isSaving(key), isTrue);
        final write = repo.writes.single;
        expect(write.expectedRevision, '40');
        expect(
          write.values,
          OnlineOrderValues(
            ordering: entry.key != SettingsTopic.orders,
            alerts: entry.key != SettingsTopic.alerts,
            printing: entry.key == SettingsTopic.printing,
          ),
        );
        repo.saveGate!.complete();
        await tester.pumpAndSettle();
        expect(repo.reads, 2);
        expect(OnlineOrderSettingsSection.hasPendingChanges(key), isFalse);
        expect(OnlineOrderSettingsSection.isBusy(key), isFalse);
      },
    );
  }

  testWidgets('discarded changes cannot leak into the next focused save', (
    tester,
  ) async {
    final repo = _Repo(), key = GlobalKey();
    await _pump(tester, repo, key: key, topic: SettingsTopic.orders);
    await _tap(tester, 'online-order-ordering-toggle');
    await _pump(tester, repo, key: key, topic: SettingsTopic.printing);
    expect(OnlineOrderSettingsSection.hasPendingChanges(key), isFalse);
    await _tap(tester, 'online-order-printing-toggle');
    repo.saveOutcome = OnlineOrderOutcome.unavailable;
    await _tap(tester, 'online-order-save');
    expect(repo.writes.single.values.ordering, isTrue);
    expect(find.byKey(const Key('online-order-check-save')), findsOneWidget);
    expect(OnlineOrderSettingsSection.isSaving(key), isFalse);
    expect(OnlineOrderSettingsSection.isBusy(key), isTrue);
  });
  setUpAll(() async {
    // Real glyphs for opt-in local captures; ordinary tests keep Flutter's
    // deterministic test font and need no OS fonts or filesystem access.
    if (Platform.environment['BIZBOT_ONLINE_CONTROLS_CAPTURE_DIR'] == null)
      return;
    for (final entry in {
      'QAArial': Platform.environment['BIZBOT_QA_TEXT_FONT'],
      'MaterialIcons': Platform.environment['BIZBOT_QA_ICON_FONT'],
    }.entries) {
      final file = entry.value;
      if (file == null) throw StateError('Capture font path required');
      final bytes = await File(file).readAsBytes();
      final loader = FontLoader(entry.key)
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });
  for (final language in ['ar', 'he', 'en']) {
    testWidgets(
      '$language renders three independent accessible controls and save/failure UX',
      (tester) async {
        final repo = _Repo();
        final copy = OnlineOrderSettingsCopy(language);
        await _pump(tester, repo, language: language);
        expect([
          copy.ordering,
          copy.alerts,
          copy.printing,
        ], _ownerLabels[language]);
        for (final label in _ownerLabels[language]!) {
          expect(find.text(label), findsOneWidget);
        }
        expect([copy.save, copy.read, copy.reload], _ownerActions[language]);
        expect(find.text(copy.save), findsOneWidget);
        expect(find.text(copy.read), findsOneWidget);
        expect(find.text(copy.title), findsOneWidget);
        expect(find.text(copy.orderingHelp), findsOneWidget);
        expect(find.text(copy.alertsHelp), findsOneWidget);
        expect(
          copy.alertsHelp,
          contains(switch (language) {
            'ar' => 'لا يعيد تفعيل الأجهزة تلقائيًا',
            'he' => 'אינה מפעילה מכשירים אוטומטית',
            _ => 'does not re-enable devices automatically',
          }),
        );
        expect(
          copy.alertsHelp,
          contains(switch (language) {
            'ar' => 'من داخل تطبيق الكاشير على كل جهاز',
            'he' => 'מתוך אפליקציית הקופה בכל מכשיר',
            _ => 'in the cash register app on each device',
          }),
        );
        expect(
          copy.alertsHelp,
          contains(switch (language) {
            'ar' => 'إيقافه لا يمنع وصول الطلبات',
            'he' => 'כיבוי אינו מונע קבלת הזמנות',
            _ => 'Turning this off does not block incoming orders',
          }),
        );
        expect(
          copy.orderingHelp,
          contains(switch (language) {
            'ar' => 'عندما يكون الموقع منشورًا والمطعم مفتوحًا',
            'he' => 'כשהאתר מפורסם והמסעדה פתוחה',
            _ => 'when the website is published and the restaurant is open',
          }),
        );
        expect(
          copy.scope,
          contains(switch (language) {
            'ar' => 'الاستلام من المطعم وساعات العمل والإيقاف المؤقت',
            'he' => 'איסוף עצמי, שעות הפתיחה והשהיה זמנית',
            _ => 'pickup, opening hours and temporary pauses',
          }),
        );
        expect(
          copy.printingHelp,
          contains(switch (language) {
            'ar' => 'إذا كانت الطابعة جاهزة والطباعة مسموحة',
            'he' => 'אם המדפסת מוכנה וההדפסה מותרת',
            _ => 'if the printer is ready and printing is permitted',
          }),
        );
        expect(
          copy.printingHelp,
          contains(switch (language) {
            'ar' => 'لا يطبع الطلبات القديمة أو يعيد طباعتها',
            'he' => 'אינו מדפיס הזמנות ישנות או מדפיס אותן מחדש',
            _ => 'Does not print or reprint old orders',
          }),
        );
        expect(find.text(copy.printingHelp), findsOneWidget);
        final context = tester.element(
          find.byKey(const Key('online-order-settings-section')),
        );
        expect(
          Directionality.of(context),
          language == 'en' ? TextDirection.ltr : TextDirection.rtl,
        );
        expect(_toggle(tester, 'ordering').value, true);
        expect(_toggle(tester, 'alerts').value, true);
        expect(_toggle(tester, 'printing').value, false);
        await _capture(tester, '$language-authoritative');
        await _tap(tester, 'online-order-alerts-toggle');
        expect(find.text(copy.dirty), findsOneWidget);
        expect(find.text(copy.reload), findsOneWidget);
        expect(find.text(copy.read), findsNothing);
        expect(repo.writes, isEmpty);
        expect(_toggle(tester, 'ordering').value, true);
        expect(_toggle(tester, 'printing').value, false);
        repo.saveOutcome = OnlineOrderOutcome.unavailable;
        await _tap(tester, 'online-order-save');
        expect(find.text(copy.uncertain), findsOneWidget);
        expect(repo.writes, hasLength(1));
        expect(_toggle(tester, 'alerts').onChanged, isNull);
        expect(find.byKey(const Key('online-order-resend')), findsNothing);
        await _capture(tester, '$language-uncertain');
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final field in ['ordering', 'alerts', 'printing']) {
    testWidgets('explicit Save changes only $field and rereads server state', (
      tester,
    ) async {
      final repo = _Repo();
      await _pump(tester, repo);
      await _tap(tester, 'online-order-$field-toggle');
      expect(repo.writes, isEmpty);
      await _tap(tester, 'online-order-save');
      final value = repo.writes.single.values;
      expect(value.ordering, field == 'ordering' ? false : true);
      expect(value.alerts, field == 'alerts' ? false : true);
      expect(value.printing, field == 'printing' ? true : false);
      expect(repo.writes.single.expectedRevision, '40');
      expect(repo.reads, 2);
      expect(find.byKey(const Key('online-order-unsaved')), findsNothing);
    });
  }

  testWidgets(
    'loading is authoritative and failed reads expose no fake toggles',
    (tester) async {
      final gate = Completer<void>();
      final repo = _Repo()
        ..readGate = gate
        ..readOutcome = OnlineOrderOutcome.unavailable;
      await _pump(tester, repo, settle: false);
      expect(
        find.byKey(const Key('online-order-settings-loading')),
        findsOneWidget,
      );
      expect(find.byType(SwitchListTile), findsNothing);
      gate.complete();
      await tester.pumpAndSettle();
      expect(
        find.text(OnlineOrderSettingsCopy('en').unavailable),
        findsOneWidget,
      );
      expect(find.byType(SwitchListTile), findsNothing);
      expect(repo.writes, isEmpty);
    },
  );

  testWidgets('cashier advisory gate disables all controls and save', (
    tester,
  ) async {
    final repo = _Repo();
    await _pump(tester, repo, canManage: false);
    for (final field in ['ordering', 'alerts', 'printing']) {
      expect(_toggle(tester, field).onChanged, isNull);
    }
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('online-order-save')))
          .onPressed,
      isNull,
    );
    expect(repo.writes, isEmpty);
  });

  testWidgets('server denial overrides manager-looking client gate', (
    tester,
  ) async {
    final repo = _Repo()..readOutcome = OnlineOrderOutcome.denied;
    await _pump(tester, repo);
    expect(find.text(OnlineOrderSettingsCopy('en').denied), findsOneWidget);
    expect(find.byType(SwitchListTile), findsNothing);
    expect(repo.writes, isEmpty);
  });

  testWidgets('one write at a time; no duplicate Save while pending', (
    tester,
  ) async {
    final gate = Completer<void>();
    final repo = _Repo()..saveGate = gate;
    await _pump(tester, repo);
    await _tap(tester, 'online-order-ordering-toggle');
    await _tap(tester, 'online-order-save', settle: false);
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('online-order-save')))
          .onPressed,
      isNull,
    );
    expect(_toggle(tester, 'printing').onChanged, isNull);
    expect(repo.writes, hasLength(1));
    gate.complete();
    await tester.pumpAndSettle();
    expect(repo.writes, hasLength(1));
  });

  testWidgets(
    'stale revision freezes draft until explicit discard and fresh read',
    (tester) async {
      final repo = _Repo()..saveOutcome = OnlineOrderOutcome.revisionConflict;
      await _pump(tester, repo);
      await _tap(tester, 'online-order-ordering-toggle');
      repo.state = OnlineOrderSettings(
        revision: '41',
        values: _initial.values.copyWith(alerts: false),
      );
      await _tap(tester, 'online-order-save');
      expect(find.text(OnlineOrderSettingsCopy('en').conflict), findsOneWidget);
      expect(_toggle(tester, 'alerts').onChanged, isNull);
      expect(repo.writes, hasLength(1));
      expect(repo.reads, 1);
      await _tap(tester, 'online-order-reload');
      expect(_toggle(tester, 'ordering').value, true);
      expect(_toggle(tester, 'alerts').value, false);
      expect(find.byKey(const Key('online-order-unsaved')), findsNothing);
      expect(repo.writes, hasLength(1));
    },
  );

  testWidgets('uncertain commit reconciles by receipt without resending', (
    tester,
  ) async {
    final repo = _Repo()..saveOutcome = OnlineOrderOutcome.unavailable;
    await _pump(tester, repo);
    await _tap(tester, 'online-order-alerts-toggle');
    await _tap(tester, 'online-order-save');
    await tester.pump(const Duration(seconds: 15));
    expect(repo.writes, hasLength(1));
    expect(repo.reconciles, 0);
    repo.reconciliation = OnlineOrderReconciliation(
      OnlineOrderOutcome.ok,
      state: OnlineOrderMutationState.committed,
      current: OnlineOrderSettings(
        revision: '42',
        values: _initial.values.copyWith(alerts: false, printing: true),
      ),
    );
    await _tap(tester, 'online-order-check-save');
    expect(repo.writes, hasLength(1));
    expect(repo.reconciles, 1);
    expect(_toggle(tester, 'printing').value, true);
    expect(find.byKey(const Key('online-order-check-save')), findsNothing);
  });

  testWidgets(
    'only verified not-recorded permits explicit SAME intent resend',
    (tester) async {
      final repo = _Repo()..saveOutcome = OnlineOrderOutcome.unavailable;
      await _pump(tester, repo);
      await _tap(tester, 'online-order-alerts-toggle');
      await _tap(tester, 'online-order-save');
      await _tap(tester, 'online-order-check-save');
      expect(find.byKey(const Key('online-order-resend')), findsNothing);
      repo.reconciliation = const OnlineOrderReconciliation(
        OnlineOrderOutcome.ok,
        state: OnlineOrderMutationState.notRecorded,
        current: _initial,
      );
      await _tap(tester, 'online-order-check-save');
      expect(repo.writes, hasLength(1));
      expect(find.byKey(const Key('online-order-resend')), findsOneWidget);
      expect(find.byKey(const Key('online-order-reload')), findsNothing);
      repo.saveOutcome = OnlineOrderOutcome.ok;
      await _tap(tester, 'online-order-resend');
      expect(repo.writes, hasLength(2));
      expect(identical(repo.writes.first, repo.writes.last), true);
    },
  );

  testWidgets(
    'not-recorded retains identity until late original commit is reconciled',
    (tester) async {
      final repo = _Repo()..saveOutcome = OnlineOrderOutcome.unavailable;
      await _pump(tester, repo);
      await _tap(tester, 'online-order-alerts-toggle');
      await _tap(tester, 'online-order-save');
      repo.reconciliation = const OnlineOrderReconciliation(
        OnlineOrderOutcome.ok,
        state: OnlineOrderMutationState.notRecorded,
        current: _initial,
      );
      await _tap(tester, 'online-order-check-save');
      expect(find.byKey(const Key('online-order-reload')), findsNothing);
      expect(find.byKey(const Key('online-order-save')), findsNothing);
      expect(_toggle(tester, 'ordering').onChanged, isNull);
      repo.reconciliation = OnlineOrderReconciliation(
        OnlineOrderOutcome.ok,
        state: OnlineOrderMutationState.committed,
        current: OnlineOrderSettings(
          revision: '41',
          values: repo.writes.single.values,
        ),
      );
      await _tap(tester, 'online-order-check-save');
      expect(repo.writes, hasLength(1));
      expect(find.byKey(const Key('online-order-resend')), findsNothing);
      expect(find.byKey(const Key('online-order-reload')), findsOneWidget);
      expect(_toggle(tester, 'alerts').value, false);
    },
  );

  testWidgets('confirmed write plus failed current read never resubmits', (
    tester,
  ) async {
    final repo = _Repo()..failReadAfterSave = true;
    await _pump(tester, repo);
    await _tap(tester, 'online-order-alerts-toggle');
    await _tap(tester, 'online-order-save');
    expect(
      find.text(OnlineOrderSettingsCopy('en').savedReadUnavailable),
      findsOneWidget,
    );
    expect(find.byType(SwitchListTile), findsNothing);
    expect(repo.writes, hasLength(1));
    repo.failReadAfterSave = false;
    await _tap(tester, 'online-order-reload');
    expect(_toggle(tester, 'alerts').value, false);
    expect(repo.writes, hasLength(1));
  });

  testWidgets('uncertain result resolves to a recorded refusal without retry', (
    tester,
  ) async {
    final repo = _Repo()..saveOutcome = OnlineOrderOutcome.unavailable;
    await _pump(tester, repo);
    await _tap(tester, 'online-order-alerts-toggle');
    await _tap(tester, 'online-order-save');
    repo.reconciliation = const OnlineOrderReconciliation(
      OnlineOrderOutcome.revisionConflict,
      state: OnlineOrderMutationState.refused,
      current: _initial,
    );
    await _tap(tester, 'online-order-check-save');
    expect(find.text(OnlineOrderSettingsCopy('en').conflict), findsOneWidget);
    expect(find.byKey(const Key('online-order-resend')), findsNothing);
    expect(find.byKey(const Key('online-order-check-save')), findsNothing);
    expect(repo.writes, hasLength(1));
    await _tap(tester, 'online-order-reload');
    expect(repo.writes, hasLength(1));
  });

  testWidgets(
    'reconciliation authority denial keeps uncertainty and never resends',
    (tester) async {
      final repo = _Repo()..saveOutcome = OnlineOrderOutcome.unavailable;
      await _pump(tester, repo);
      await _tap(tester, 'online-order-alerts-toggle');
      await _tap(tester, 'online-order-save');
      repo.reconciliation = const OnlineOrderReconciliation(
        OnlineOrderOutcome.denied,
      );
      await _tap(tester, 'online-order-check-save');
      expect(
        find.textContaining(OnlineOrderSettingsCopy('en').denied),
        findsOneWidget,
      );
      expect(
        find.textContaining(OnlineOrderSettingsCopy('en').uncertain),
        findsOneWidget,
      );
      expect(find.byKey(const Key('online-order-resend')), findsNothing);
      expect(find.byKey(const Key('online-order-reload')), findsNothing);
      expect(repo.writes, hasLength(1));
    },
  );

  testWidgets('late previous-branch response cannot replace selected branch', (
    tester,
  ) async {
    final gate = Completer<void>();
    final old = _Repo()..readGate = gate;
    await _pump(tester, old, settle: false);
    final next = _Repo()
      ..state = OnlineOrderSettings(
        revision: '80',
        values: _initial.values.copyWith(ordering: false),
      );
    await _pump(tester, next);
    gate.complete();
    await tester.pumpAndSettle();
    expect(_toggle(tester, 'ordering').value, false);
    expect(next.reads, 1);
  });

  for (final language in ['ar', 'he', 'en']) {
    for (final width in [390.0, 1440.0]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets(
          '$language at ${width.toInt()}px and ${textScale}x text keeps copy accessible without overflow or writes',
          (tester) async {
            final semantics = tester.ensureSemantics();
            try {
              final repo = _Repo();
              final copy = OnlineOrderSettingsCopy(language);
              await _pump(
                tester,
                repo,
                language: language,
                width: width,
                textScale: textScale,
              );
              final section = find.byKey(
                const Key('online-order-settings-section'),
              );
              expect(
                Directionality.of(tester.element(section)),
                language == 'en' ? TextDirection.ltr : TextDirection.rtl,
              );
              final help = [
                copy.orderingHelp,
                copy.alertsHelp,
                copy.printingHelp,
              ];
              for (var index = 0; index < 3; index++) {
                final key = ['ordering', 'alerts', 'printing'][index];
                final toggle = find.byKey(Key('online-order-$key-toggle'));
                await tester.ensureVisible(toggle);
                await tester.pumpAndSettle();
                final data = tester.getSemantics(toggle).getSemanticsData();
                expect(data.label, contains(_ownerLabels[language]![index]));
                expect(data.label, contains(help[index]));
                expect(
                  data.flagsCollection.isToggled,
                  index == 2 ? ui.Tristate.isFalse : ui.Tristate.isTrue,
                );
                expect(data.flagsCollection.isEnabled, ui.Tristate.isTrue);
                expect(data.hasAction(ui.SemanticsAction.tap), true);
                expect(
                  data.textDirection,
                  language == 'en' ? TextDirection.ltr : TextDirection.rtl,
                );
              }
              for (final text
                  in find
                      .descendant(of: section, matching: find.byType(RichText))
                      .evaluate()) {
                final paragraph = text.renderObject! as RenderParagraph;
                expect(paragraph.didExceedMaxLines, false);
              }
              await tester.ensureVisible(
                find.byKey(const Key('online-order-save')),
              );
              expect(repo.reads, 1);
              expect(repo.writes, isEmpty);
              expect(repo.reconciles, 0);
              expect(_toggle(tester, 'ordering').value, true);
              expect(_toggle(tester, 'alerts').value, true);
              expect(_toggle(tester, 'printing').value, false);
              expect(tester.takeException(), isNull);
              if (textScale == 1) {
                await _capture(tester, '$language-${width.toInt()}-card');
              }
            } finally {
              semantics.dispose();
            }
          },
        );
      }
    }
  }
}
