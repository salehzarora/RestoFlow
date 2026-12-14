import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/tables/studio_dimensions.dart';
import 'package:restoflow_domain/restoflow_domain.dart'
    show StudioObject, StudioPlan, StudioWall;
import 'package:restoflow_l10n/restoflow_l10n.dart';

class _Host {
  _Host(this.plan);
  StudioPlan plan;
  int? index;
  bool drawing = false;
  late AppLocalizations l;
  late StateSetter update;
  int applied = 0;

  Future<void> pump(WidgetTester tester, {String locale = 'en'}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: restoflowLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 308,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: StatefulBuilder(
                    builder: (context, setState) {
                      l = AppLocalizations.of(context);
                      update = setState;
                      return StudioDimensions(
                        plan: plan,
                        selectedWall: index,
                        drawing: drawing,
                        onApply: (p) => setState(() {
                          plan = p;
                          applied++;
                        }),
                        onSelectWall: (i) => setState(() => index = i),
                        onDraw: (v) => setState(() => drawing = v),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Finder _field(int n) => find.byKey(Key('studio-measure-$n'));

Future<void> _fill(WidgetTester tester, Map<int, String> fields) async {
  for (final e in fields.entries) {
    await tester.ensureVisible(_field(e.key));
    await tester.enterText(_field(e.key), e.value);
  }
}

Future<void> _tap(WidgetTester tester, String name) async {
  final hit = find.text(name).first;
  await tester.ensureVisible(hit);
  await tester.pumpAndSettle();
  await tester.tap(hit);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('current preset restores input without an extra change', (
    tester,
  ) async {
    final host = _Host(const StudioPlan());
    await host.pump(tester);
    await _fill(tester, {0: '7.222'});
    await _tap(tester, host.l.studioApply);
    await _tap(tester, host.l.studioPresets);
    await _tap(tester, host.l.studioFrames.split('|')[1]);
    expect(host.applied, 0);
    expect(tester.widget<TextField>(_field(0)).controller!.text, '12.32');
    expect(find.text(host.l.studioWrong), findsNothing);
  });

  testWidgets('reaching 20 walls disables both entry modes but permits edits', (
    tester,
  ) async {
    final host = _Host(
      StudioPlan(
        walls: [for (var i = 0; i < 20; i++) StudioWall(x: 20, y: 20 + 30 * i)],
      ),
    );
    await host.pump(tester, locale: 'ar');
    await _tap(tester, host.l.studioBySize);
    await _tap(tester, host.l.studioDraw);
    expect(host.drawing, isFalse);
    expect(find.text(host.l.studioPlanLimit), findsOneWidget);
    await _tap(tester, host.l.studioTabs.split('|').last);
    await _tap(tester, host.l.studioRemove);
    expect(host.plan.walls, hasLength(19));
    await _tap(tester, host.l.studioDraw);
    expect(host.drawing, isTrue);
  });

  testWidgets(
    'Arabic and Persian decimal input is exact in centimetres, area follows the U cut',
    (tester) async {
      final host = _Host(const StudioPlan());
      await host.pump(tester, locale: 'ar');
      final l = host.l;
      await _fill(tester, {0: '١٥٫٧٥', 1: '۸,۵۰'});
      await _tap(tester, l.studioOutline.split('|')[2]);
      expect((host.plan.w, host.plan.h, host.plan.shape), (1575, 850, 2));
      await _fill(tester, {2: '3.21', 3: '2.24', 4: '2.15'});
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        (host.plan.span, host.plan.depth, host.plan.offset),
        (321, 224, 215),
      );
      expect(find.textContaining('126.68'), findsOneWidget);
      await _tap(tester, l.studioRotate);
      expect(host.plan.turn, 1);
      expect(host.plan.validOutline, isTrue);
      await _tap(tester, l.studioOutline.split('|')[3]);
      expect(host.plan.shape, 3);
      expect(host.plan.turn, 0);
      await _tap(tester, l.studioOutline.split('|')[1]);
      expect(host.plan.shape, 1);
      expect(_field(4), findsNothing);
    },
  );

  testWidgets(
    'invalid exact dimensions and offset are never submitted, presets recover',
    (tester) async {
      final host = _Host(
        const StudioPlan(shape: 3, span: 180, depth: 220, offset: 80),
      );
      await host.pump(tester, locale: 'he');
      final l = host.l;
      for (final size in ['1.99', '50.01', '2.333', '-5', '']) {
        await _fill(tester, {0: size});
        await _tap(tester, l.studioApply);
        expect(find.text(l.studioWrong), findsOneWidget);
      }
      await _fill(tester, {0: '12.32', 4: '.29'});
      await _tap(tester, l.studioApply);
      expect(host.applied, 0);
      await _tap(tester, l.studioPresets);
      await _tap(tester, l.studioFrames.split('|').last);
      expect((host.plan.w, host.plan.h), (708, 1416));
      expect(host.plan.validOutline, isTrue);
      expect(find.text(l.studioWrong), findsNothing);
    },
  );

  testWidgets(
    'draw mode, exact wall, corner, rotate and remove are controlled by host',
    (tester) async {
      final host = _Host(const StudioPlan());
      await host.pump(tester);
      final l = host.l;
      await _tap(tester, l.studioDraw);
      expect(host.drawing, isTrue);
      expect(find.text(l.studioDrawTip), findsOneWidget);
      await _tap(tester, l.studioBySize);
      expect(host.drawing, isFalse);
      await _fill(tester, {5: '2.25', 6: '٢٠', 7: '1.5', 8: '3.40'});
      await _tap(tester, l.studioAdd);
      expect(host.index, 0);
      expect(
        host.plan.walls.single.toJson(),
        const StudioWall(l: 225, t: 20, x: 150, y: 340).toJson(),
      );
      await _tap(tester, l.studioJoin);
      expect(host.plan.walls, hasLength(1));
      await _tap(tester, l.studioAdd);
      expect(host.index, 1);
      final corner = host.plan.walls.last;
      expect((corner.x, corner.y, corner.v, corner.t), (375, 340, 1, 20));
      await _tap(tester, l.studioAxis.split('|').first);
      await _tap(tester, l.studioChange);
      expect(host.plan.walls.last.v, 0);
      await _tap(tester, l.studioRemove);
      expect(host.plan.walls, hasLength(1));
      expect(host.index, isNull);
      host.update(() => host.index = 0);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(_field(5)).controller!.text, '2.25');
      await _tap(tester, l.studioRemove);
      expect(host.plan.walls, isEmpty);
    },
  );

  testWidgets('reject invalid wall sizes, overlap, window and room cut', (
    tester,
  ) async {
    final host = _Host(
      const StudioPlan(
        w: 800,
        h: 500,
        shape: 1,
        span: 260,
        depth: 200,
        walls: [StudioWall(x: 20, y: 200)],
        objects: [StudioObject(k: 10, x: 240, y: 20)],
      ),
    );
    await host.pump(tester);
    final l = host.l;
    await _tap(tester, l.studioBySize);
    for (final input in [
      {5: '2.25', 6: '5', 7: '0', 8: '3.40'},
      {5: '.29', 6: '16'},
      {5: '3.5', 6: '41'},
      {5: '1.0', 6: '16', 7: '1', 8: '2.01'},
      {7: '2', 8: '0.20'},
      {7: '6', 8: '4'},
    ]) {
      await _fill(tester, input);
      await _tap(tester, l.studioAdd);
      expect(find.text(l.studioInvalidWall), findsOneWidget);
      expect(host.applied, 0);
    }
    await _fill(tester, {5: '4.15', 7: '0', 8: '4'});
    await _tap(tester, l.studioAdd);
    expect(host.plan.walls.last.x, 0);
    expect(host.applied, 1);
  });
}
