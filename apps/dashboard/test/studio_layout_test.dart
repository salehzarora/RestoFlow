import 'package:flutter_test/flutter_test.dart';
import 'package:restoflow_dashboard/src/tables/studio_layout.dart';
import 'package:restoflow_domain/restoflow_domain.dart';

void main() {
  test(
    'Dragging a table ignores itself and parked rows, but keeps neighbours in place',
    () {
      const p = StudioPlan(
        w: 500,
        h: 300,
        tables: {
          'a': StudioTable(x: 100, y: 110),
          'b': StudioTable(x: 310, y: 110),
          'parked': StudioTable(),
        },
      );
      const target = StudioTable(x: 180, y: 115, a: 4, m: 2, rot: 3);
      final t = StudioLayout.table(p, 'a', target)!;
      expect(t.toJson(), target.copyWith(x: 144).toJson());
      expect(t.bounds.intersects(p.tables['b']!.bounds), isFalse);
      expect(StudioLayout.table(p, 'new', target), isNull);
      final corner = StudioLayout.table(
        p,
        'a',
        target.copyWith(x: -800, y: -800),
      )!;
      expect((corner.x, corner.y), (83, 83));
      expect(p.tables['a']!.x, 100);
    },
  );

  test(
    'A valid table remains fixed while invalid and overlapping tables reflow or park',
    () {
      const p = StudioPlan(
        w: 332,
        h: 200,
        tables: {
          'outside': StudioTable(x: 40, y: 100, a: 2, m: 1),
          'stay': StudioTable(x: 83, y: 100),
          'overlap': StudioTable(x: 90, y: 100),
          'parked': StudioTable(chair: 2),
        },
      );
      final result = StudioLayout.fit(p);
      expect(result.tables['stay'], same(p.tables['stay']));
      expect(
        result.tables['outside']!.toJson(),
        p.tables['outside']!.copyWith(x: 249).toJson(),
      );
      expect(result.tables['overlap']!.parked, isTrue);
      expect(result.tables['parked'], same(p.tables['parked']));
      expect(StudioLayout.fit(result).toJson(), result.toJson());
      expect(StudioPlan.tryParse(result.toJson()), isNotNull);
      final larger = StudioLayout.fit(result.copyWith(w: 1000));
      expect(larger.tables['overlap']!.parked, isTrue);
    },
  );

  test(
    'Rugs can overlap furniture and rugs, not a wall. Fractional contact stays valid',
    () {
      const p = StudioPlan(
        w: 620,
        h: 440,
        walls: [StudioWall(x: 440, y: 0, v: 1, l: 440, t: 13)],
        objects: [
          StudioObject(k: 23, x: 190, y: 160),
          StudioObject(k: 24, x: 190, y: 160),
          StudioObject(k: 15, x: 190, y: 160, z: 85, rot: 1),
          StudioObject(k: 19),
        ],
      );
      final exact = StudioLayout.fit(p);
      expect(exact.toJson(), p.toJson());
      final moved = StudioLayout.object(p, 2, p.objects[2].copyWith(x: 445))!;
      expect(moved.x, 486);
      expect(p.contains(moved.occupied), isTrue);
      final rug = StudioLayout.object(p, 0, p.objects[0].copyWith(x: 420))!;
      expect(rug.x, 310);
      final table = StudioLayout.table(
        p,
        'new',
        const StudioTable(x: 190, y: 160),
      )!;
      expect(table.bounds.intersects(p.objects[0].occupied), isTrue);
      expect(table.bounds.intersects(p.objects[2].occupied), isFalse);
    },
  );

  test(
    'Door and window snap to inward perimeter, even in recesses after rotation',
    () {
      for (var turn = 0; turn < 4; turn++) {
        final p = StudioPlan(
          w: 900,
          h: 900,
          shape: 2,
          span: 400,
          offset: 200,
          depth: 360,
          turn: turn,
        );
        final a = p.points[4], b = p.points[5];
        for (final kind in [10, 11]) {
          final o = StudioLayout.object(
            p,
            -1,
            StudioObject(k: kind, x: (a.x + b.x) ~/ 2, y: (a.y + b.y) ~/ 2),
          )!;
          expect(o.rot, (turn + 2) % 4);
          expect(p.contains(o.occupied), isTrue);
          final along =
              (o.x - (a.x + b.x) ~/ 2).abs() + (o.y - (a.y + b.y) ~/ 2).abs();
          expect(along, kind == 10 ? 9 : 12);
          final anchored = p.copyWith(objects: [o]);
          expect(StudioLayout.fit(anchored).toJson(), anchored.toJson());
        }
      }
    },
  );

  test(
    'A swing blocks furniture and partitions displace openings without deleting them',
    () {
      const p = StudioPlan(
        w: 500,
        h: 500,
        objects: [StudioObject(k: 11, x: 250, y: 12), StudioObject(k: 7)],
      );
      final t = StudioLayout.table(
        p,
        'new',
        const StudioTable(x: 250, y: 115),
      )!;
      expect(t.y, 183);
      expect(t.bounds.intersects(p.objects[0].occupied), isFalse);
      final moved = StudioLayout.fit(
        p.copyWith(walls: [const StudioWall(x: 110, y: 70, l: 280)]),
      );
      expect(moved.objects.length, 2);
      expect(moved.objects.first.parked, isFalse);
      expect(moved.objects.first.rot, 1);
      expect(moved.objects.last.parked, isTrue);
      expect(StudioPlan.tryParse(moved.toJson()), isNotNull);
      const tiny = StudioPlan(
        w: 200,
        h: 200,
        objects: [StudioObject(k: 10, x: 420, y: 9)],
      );
      expect(StudioLayout.fit(tiny).objects.single.parked, isTrue);
    },
  );

  test(
    'Partitions may cross. Resizing keeps the longest possible legal wall, even in a thin notch',
    () {
      const p = StudioPlan(
        w: 560,
        h: 330,
        shape: 2,
        depth: 300,
        span: 280,
        offset: 180,
        walls: [
          StudioWall(x: 180, y: 150, l: 600, t: 40),
          StudioWall(x: 150, y: 80, l: 400, t: 19, v: 1),
        ],
      );
      expect(StudioLayout.wall(p, p.walls.first), isFalse);
      final result = StudioLayout.fit(p);
      expect(result.walls.length, 2);
      expect(result.walls[0].l, 180);
      expect(result.walls[1].l, 330);
      expect(result.walls[0].bounds.intersects(result.walls[1].bounds), isTrue);
      expect(result.walls.every((w) => StudioLayout.wall(result, w)), isTrue);
      expect(StudioPlan.tryParse(result.toJson()), isNotNull);
      final invalid = p.copyWith(walls: [const StudioWall(l: 25)]);
      expect(StudioLayout.fit(invalid).walls.single.l, 25);
      expect(StudioLayout.wall(invalid, invalid.walls.single), isFalse);
    },
  );

  test(
    'Nearest centimetre matches exhaustive search across rotated rooms and fractional fixtures',
    () {
      int distance(int x, int y, int a, int b) =>
          (x - a) * (x - a) + (y - b) * (y - b);
      for (var turn = 0; turn < 4; turn++) {
        final p = StudioPlan(
          w: 260,
          h: 240,
          shape: 1,
          turn: turn,
          depth: 60,
          span: 80,
          objects: const [
            StudioObject(k: 15, x: 124, y: 117, z: 57),
            StudioObject(k: 7, x: 75, y: 64, z: 59),
          ],
        );
        final target = StudioObject(
          k: 16,
          rot: turn,
          z: 71,
          x: 105 + turn * 40,
          y: 48 + turn * 41,
        );
        final placed = StudioLayout.object(p, -1, target)!;
        final actual = distance(target.x, target.y, placed.x, placed.y);
        final cuts = p.cuts;
        int? best;
        for (var x = 0; x <= p.w; x++) {
          for (var y = 0; y <= p.h; y++) {
            final d = distance(target.x, target.y, x, y);
            if (best != null && d >= best) continue;
            final b = target.copyWith(x: x, y: y).occupied;
            if (b.left < 0 ||
                b.top < 0 ||
                b.right > p.w ||
                b.bottom > p.h ||
                cuts.any(b.intersects) ||
                p.objects.any((e) => b.intersects(e.occupied)))
              continue;
            best = d;
          }
        }
        expect(actual, best);
        expect(p.contains(placed.occupied), isTrue);
        expect(
          p.objects.any((e) => placed.occupied.intersects(e.occupied)),
          isFalse,
        );
      }
    },
  );
}
