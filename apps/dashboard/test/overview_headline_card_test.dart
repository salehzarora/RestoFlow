import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/overview/overview_metric_card.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';

void main() {
  testWidgets('net and gross expose distinct pointer and semantics actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final opened = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: restoflowBaseTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 175,
            child: OverviewHeadlineCard(
              label: 'Net sales',
              key: const Key('net'),
              value: '₪26.11',
              icon: Icons.show_chart,
              featured: true,
              onTap: () => opened.add('net'),
              related: OverviewRelatedMetric(
                label: 'Gross sales',
                key: const Key('gross'),
                value: '₪26.61',
                onTap: () => opened.add('gross'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const Key('gross'))).height,
      greaterThanOrEqualTo(44),
    );
    final edge =
        tester.getTopLeft(find.byKey(const Key('net'))) + const Offset(2, 12);
    await tester.tapAt(edge);
    await tester.tap(find.text('₪26.11'));
    await tester.tap(find.text('₪26.61'));
    expect(opened, ['net', 'net', 'gross']);
    final net = tester.getSemantics(find.text('Net sales'));
    final gross = tester.getSemantics(find.text('Gross sales'));
    expect(net.id, isNot(gross.id));
    for (final node in [net, gross]) {
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(node.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(
        node.childrenCount,
        0,
        reason: 'Web exposes leaf buttons as buttons',
      );
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(opened, ['net', 'net', 'gross', 'net', 'gross']);
    semantics.dispose();
    expect(tester.takeException(), isNull);
  });
}
