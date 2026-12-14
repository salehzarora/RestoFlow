import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart';

void main() {
  testWidgets(
    'Measured outline is physical in RTL, including rotated cut-outs',
    (tester) async {
      for (final dir in TextDirection.values) {
        for (var turn = 0; turn < 4; turn++) {
          final plan = StudioPlan(
            w: 600,
            h: 400,
            shape: 2,
            turn: turn,
            offset: 90,
            span: 120,
            depth: 150,
            depth3d: dir == TextDirection.rtl,
            walls: const [
              StudioWall(x: 80, y: 30),
              StudioWall(x: 200, y: 40, v: 1),
            ],
            objects: const [
              StudioObject(k: 7, x: 100, y: 120),
              StudioObject(k: 10, x: 150, y: 10, angle: -30),
              StudioObject(k: 11, x: 250, y: 380, rot: 2),
            ],
          );
          await tester.pumpWidget(
            DefaultAssetBundle(
              bundle: _DesignAssets(),
              child: Directionality(
                textDirection: dir,
                child: StudioGround(plan: plan),
              ),
            ),
          );
          final shape = tester
              .widget<ClipPath>(find.byType(ClipPath))
              .clipper!
              .getClip(const Size(600, 400));
          expect(shape.getBounds(), const Rect.fromLTWH(0, 0, 600, 400));
          final notch = plan.cuts.single;
          expect(
            shape.contains(
              Offset(
                (notch.left + notch.right) / 2,
                (notch.top + notch.bottom) / 2,
              ),
            ),
            isFalse,
          );
          expect(shape.contains(const Offset(300, 200)), isTrue);
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets(
    'Every table design renders with live capacity and caller-owned labels',
    (tester) async {
      for (final depth in [false, true]) {
        for (var turn = 0; turn < 4; turn++) {
          await tester.pumpWidget(
            Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(
                children: [
                  for (var m = 0; m < 12; m++)
                    SizedBox.square(
                      dimension: 110,
                      child: StudioTableArt(
                        style: StudioTable(
                          a: m % 9,
                          m: m,
                          chair: (turn + m) % 4,
                          rot: turn,
                        ),
                        seats: [1, 4, 12, 20][turn],
                        depth3d: depth,
                        defaultChairColor: const Color(0xff16836e),
                      ),
                    ),
                ],
              ),
            ),
          );
          expect(find.byType(Text), findsNothing);
          expect(find.byType(StudioTableArt), findsNWidgets(12));
          expect(tester.takeException(), isNull);
        }
      }
      expect(
        studioLabelColor(const StudioTable(m: 7)).computeLuminance(),
        greaterThan(.8),
      );
      expect(
        studioLabelColor(
          const StudioTable(m: 7, tint: 0xffffff),
        ).computeLuminance(),
        lessThan(.1),
      );
    },
  );

  testWidgets(
    'All object and floor art is available in the offline package bundle',
    (tester) async {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final bundled = manifest.listAssets();
      final prefix = _prefix(bundled);
      for (final name in [
        for (var k = 0; k < StudioObject.sizes.length; k++)
          if (k != 7 && k != 14) 'fixture_$k',
        for (var floor = 0; floor < 12; floor++) 'floor_$floor',
      ]) {
        expect(bundled, contains('${prefix}assets/floor_studio/$name.webp'));
      }
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _DesignAssets(),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Wrap(
              children: [
                for (var k = 0; k < StudioObject.sizes.length; k++)
                  SizedBox.square(
                    dimension: 60,
                    child: StudioObjectArt(
                      object: StudioObject(k: k, rot: k % 4, label: 'A3'),
                      depth3d: true,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      expect(find.text('A3'), findsOneWidget);
      expect(
        find.byType(StudioObjectArt),
        findsNWidgets(StudioObject.sizes.length),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

// Package-local tests treat design_system as the root. Workspace tests
// resolve the package prefix exactly like Dashboard, POS and Kiosk.
const _package = 'packages/restoflow_design_system/';
String _prefix(List<String> assets) =>
    assets.any((s) => s.startsWith(_package)) ? _package : '';

class _DesignAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    return rootBundle.load(
      key.replaceFirst(_package, _prefix(assets.listAssets())),
    );
  }
}
