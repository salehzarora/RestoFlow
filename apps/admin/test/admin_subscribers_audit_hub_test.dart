import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_admin/src/console/subscriber_detail_page.dart';
import 'package:restoflow_admin/src/data/console_models.dart';
import 'package:restoflow_admin/src/state/platform_admin_providers.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'console_test_harness.dart';

void main() {
  group('audit request order', () {
    late List<Completer<AuditPage>> pending;
    late AuditFeedController feed;
    late AuditFeedState latest;
    setUp(() {
      pending = [];
      feed = AuditFeedController((query) {
        final request = Completer<AuditPage>();
        pending.add(request);
        return request.future;
      }, const AuditQuery());
      feed.addListener((state) => latest = state);
    });
    tearDown(() {
      if (feed.mounted) feed.dispose();
    });
    const refreshed = AuditPage(rows: [], hasMore: false, limit: 1);
    const older = AuditPage(
      rows: [
        AuditEvent(
          id: 'one',
          actorAppUserId: 'actor',
          action: 'platform.operations.read',
          reason: 'read',
          occurredAtRaw: '2026-06-28T09:30:00Z',
        ),
      ],
      hasMore: true,
      limit: 1,
      nextCursor: AuditCursor(id: 'one', occurredAt: '2026-06-28T09:30:00Z'),
    );
    test(
      'filter change disposes a controller while page one is pending',
      () async {
        feed.dispose();
        pending.single.complete(older);
        await Future<void>.delayed(Duration.zero);
      },
    );
    test('an outdated failure cannot replace a newer refresh', () async {
      final reload = feed.refresh();
      pending.last.complete(refreshed);
      await reload;
      pending.first.completeError(StateError('stale'));
      await Future<void>.delayed(Duration.zero);
      expect(latest.error, isNull);
      expect(latest.isLoading, isFalse);
    });
    test('a late keyset page cannot append itself after refresh', () async {
      pending.single.complete(older);
      await Future<void>.delayed(Duration.zero);
      final append = feed.loadMore();
      final reload = feed.refresh();
      pending[2].complete(refreshed);
      await reload;
      pending[1].complete(older);
      await append;
      expect(latest.events, isEmpty);
      expect(latest.nextCursor, isNull);
      expect(latest.isLoadingMore, isFalse);
    });
  });

  testWidgets(
    'detail refresh and the full activity log stay on the same organization',
    (tester) async {
      useSize(tester, kDesktop);
      final l10n = await englishStrings();
      final repo = RecordingConsoleRepository();
      await tester.pumpWidget(consoleApp(repo: repo));
      await tester.pumpAndSettle();
      await goToSection(tester, l10n.adminNavSubscribers);
      await tester.tap(find.text('Bistro Group'));
      await tester.pumpAndSettle();
      final id = repo.detailIds.single;
      expect(repo.auditQueries.single.targetOrganizationId, id);
      final before = repo.calls.length;
      await tester.tap(find.byKey(const Key('platform-refresh-button')));
      await tester.pumpAndSettle();
      expect(repo.calls.skip(before), unorderedEquals(['detail', 'audit']));
      expect(repo.auditQueries.last.targetOrganizationId, id);
      expect(repo.auditQueries.last.limit, kScopedActivityLimit);
      final open = find.byKey(const Key('subscriber-open-audit'));
      await tester.ensureVisible(open);
      await tester.pumpAndSettle();
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('audit-card')), findsOneWidget);
      expect(repo.auditQueries.last.targetOrganizationId, id);
      expect(repo.auditQueries.last.limit, greaterThan(kScopedActivityLimit));
      await tester.tap(find.byKey(const Key('console-clear-filters')));
      await tester.pumpAndSettle();
      expect(repo.auditQueries.last.targetOrganizationId, isNull);
    },
  );

  testWidgets(
    'Arabic separates organization and subscription labels and states',
    (tester) async {
      useSize(tester, kPhone);
      const locale = Locale('ar');
      final l10n = await AppLocalizations.delegate.load(locale);
      await tester.pumpWidget(consoleApp(locale: locale));
      await tester.pumpAndSettle();
      await goToSection(tester, l10n.adminNavSubscribers);
      final card = find.byKey(const Key('subscribers-card'));
      for (final text in [
        l10n.adminOrganizationHeading,
        l10n.adminSubscriptionHeading,
        l10n.adminPlanLabel,
        l10n.adminSubStatusActive,
        l10n.adminOrgStatusActive,
      ]) {
        expect(
          find.descendant(of: card, matching: find.text(text)),
          findsWidgets,
        );
      }
      expect(tester.takeException(), isNull);
    },
  );

  for (final (language, label, wire) in [
    ('en', 'Branch and device activity', 'platform.operations.read'),
    ('ar', 'بدء جلسة دعم', 'platform.support.start'),
    ('he', 'צפייה במכירות המסעדות', 'platform.restaurant.operations.read'),
  ]) {
    testWidgets(
      'the $language action filter sends the original wire identifier',
      (tester) async {
        useSize(tester, kDesktop);
        final locale = Locale(language);
        final l10n = await AppLocalizations.delegate.load(locale);
        final repo = RecordingConsoleRepository();
        await tester.pumpWidget(consoleApp(repo: repo, locale: locale));
        await tester.pumpAndSettle();
        await goToSection(tester, l10n.adminNavAuditLog);
        await tester.tap(find.byKey(const Key('audit-action-filter')));
        await tester.pumpAndSettle();
        final option = find.text(label).last;
        await tester.ensureVisible(option);
        await tester.pumpAndSettle();
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(repo.auditQueries.last.action, wire);
        expect(repo.auditQueries.last.cursor, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'calendar dates are UTC and invalid or reversed dates do not trigger reads',
    (tester) async {
      useSize(tester, kDesktop);
      final l10n = await englishStrings();
      final repo = RecordingConsoleRepository();
      await tester.pumpWidget(consoleApp(repo: repo));
      await tester.pumpAndSettle();
      await goToSection(tester, l10n.adminNavAuditLog);
      final from = find.byKey(const Key('audit-from'));
      final to = find.byKey(const Key('audit-to'));
      Future<void> setDay(Finder field, String date) async {
        await tester.enterText(field, date);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      final before = repo.auditQueries.length;
      await setDay(from, '2026-02-30');
      expect(repo.auditQueries.length, before);
      await setDay(from, '2026-06-27');
      expect(repo.auditQueries.last.from, '2026-06-27T00:00:00Z');
      await setDay(to, '2026-06-26');
      expect(repo.auditQueries.length, before + 1);
      await tester.tap(
        find.descendant(
          of: to,
          matching: find.byIcon(Icons.calendar_month_outlined),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(repo.auditQueries.last.to, endsWith('T23:59:59Z'));
      expect(tester.takeException(), isNull);
    },
  );
}
