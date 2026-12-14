import 'dart:math' as math;

import 'package:restoflow_domain/restoflow_domain.dart';

/// Dashboard placement in physical centimetres. Never changes table identity,
/// seats, item order or style. The origin is reserved for unplaced items.
abstract final class StudioLayout {
  static bool wall(StudioPlan p, StudioWall target) =>
      p.validOutline &&
      target.l >= 30 &&
      target.t >= 6 &&
      target.t <= 40 &&
      (target.v == 0 || target.v == 1) &&
      p.contains(target.bounds, checkWalls: false);

  /// Same validation for pointer gestures and exact numeric edits.
  static bool canPartition(StudioPlan p, StudioWall w, {int? replacing}) =>
      wall(p, w) &&
      !p.objects.any(
        (o) => !o.parked && o.opening && w.bounds.intersects(o.occupied),
      ) &&
      !p.walls.indexed.any(
        (e) =>
            e.$1 != replacing &&
            e.$2.v == w.v &&
            w.bounds.intersects(e.$2.bounds),
      );

  static StudioTable? table(StudioPlan p, String id, StudioTable target) =>
      _placeTable(p, target, _obstacles(p, exceptId: id));

  static StudioObject? object(StudioPlan p, int index, StudioObject target) =>
      _placeObject(
        p,
        target,
        _obstacles(p, exceptIndex: index, roomOnly: target.rug),
      );

  static List<StudioRect> _obstacles(
    StudioPlan p, {
    String? exceptId,
    int? exceptIndex,
    bool roomOnly = false,
  }) => [
    ...p.cuts,
    for (final w in p.walls) w.bounds,
    if (!roomOnly) ...[
      for (final entry in p.tables.entries)
        if (entry.key != exceptId && !entry.value.parked) entry.value.bounds,
      for (final (i, e) in p.objects.indexed)
        if (i != exceptIndex && !e.parked && !e.rug) e.occupied,
    ],
  ];

  /// First reserve every valid position. Only then re-place items affected by
  /// resizing, new partitions or overlaps, so a displaced item cannot evict
  /// an otherwise valid neighbour. Existing parked items stay parked.
  static StudioPlan fit(StudioPlan p) {
    if (!p.validOutline) return p;
    final walls = [for (final w in p.walls) _fitWall(p, w) ?? w];
    if (walls.any((w) => !wall(p, w))) return p;
    final room = p.copyWith(walls: walls);
    final fixed = _obstacles(room, roomOnly: true);
    final taken = [...fixed];
    final tables = {...room.tables}, objects = [...room.objects];
    final moveTables = <String>[],
        moveOpenings = <int>[],
        moveObjects = <int>[];
    bool reserve(StudioRect b) {
      if (!room.contains(b) || taken.any(b.intersects)) return false;
      taken.add(b);
      return true;
    }

    for (final (i, e) in objects.indexed) {
      if (e.parked || !e.opening) continue;
      final anchored = _placeObject(room, e, taken);
      if (anchored != null &&
          anchored.x == e.x &&
          anchored.y == e.y &&
          anchored.rot == e.rot) {
        taken.add(e.occupied);
      } else {
        moveOpenings.add(i);
      }
    }
    for (final entry in tables.entries) {
      final t = entry.value;
      if (!t.parked && !reserve(t.bounds)) moveTables.add(entry.key);
    }
    for (final (i, e) in objects.indexed) {
      if (e.parked || e.opening) continue;
      if (!(e.rug ? room.contains(e.occupied) : reserve(e.occupied)))
        moveObjects.add(i);
    }

    void moveObject(int i) {
      final e = objects[i], next = _placeObject(room, e, e.rug ? fixed : taken);
      objects[i] = next ?? e.copyWith(x: 0, y: 0);
      if (next != null && !next.rug) taken.add(next.occupied);
    }

    moveOpenings.forEach(moveObject);
    for (final id in moveTables) {
      final t = tables[id]!, next = _placeTable(room, t, taken);
      tables[id] = next ?? t.copyWith(x: 0, y: 0);
      if (next != null) taken.add(next.bounds);
    }
    moveObjects.forEach(moveObject);
    return room.copyWith(objects: objects, tables: tables);
  }

  static StudioWall? _fitWall(StudioPlan p, StudioWall w) {
    if (wall(p, w)) return w;
    final cuts = p.cuts;
    StudioWall? place(int length) {
      final target = w.copyWith(l: length);
      final point = _nearest(
        p,
        cuts,
        target.copyWith(x: 0, y: 0).bounds,
        w.x,
        w.y,
      );
      return point == null ? null : target.copyWith(x: point.x, y: point.y);
    }

    // A shorter wall always fits if a longer one did. Preserve the longest
    // possible length and never turn, remove or merge partitions.
    var lo = 30, hi = w.l;
    StudioWall? best;
    while (lo <= hi) {
      final length = (lo + hi) ~/ 2;
      final match = place(length);
      if (match == null) {
        hi = length - 1;
      } else {
        best = match;
        lo = length + 1;
      }
    }
    return best;
  }

  static StudioTable? _placeTable(
    StudioPlan p,
    StudioTable t,
    List<StudioRect> taken,
  ) {
    final point = _nearest(p, taken, t.copyWith(x: 0, y: 0).bounds, t.x, t.y);
    return point == null ? null : t.copyWith(x: point.x, y: point.y);
  }

  static StudioObject? _placeObject(
    StudioPlan p,
    StudioObject e,
    List<StudioRect> taken,
  ) {
    if (!e.opening) {
      final point = _nearest(
        p,
        taken,
        e.copyWith(x: 0, y: 0).occupied,
        e.x,
        e.y,
      );
      return point == null ? null : e.copyWith(x: point.x, y: point.y);
    }
    // Clockwise outline in screen coordinates: each edge's inward normal
    // points to its right, including both sides of an interior cut-out.
    final points = p.points;
    StudioObject? best;
    int? distance;
    for (var i = 0; i < points.length; i++) {
      final a = points[i], b = points[(i + 1) % points.length];
      final dx = (b.x - a.x).sign, dy = (b.y - a.y).sign;
      final rot = dx == 1
          ? 0
          : dy == 1
          ? 1
          : dx == -1
          ? 2
          : 3;
      final local = e.copyWith(x: 0, y: 0, rot: rot);
      final inset = ((dx == 0 ? local.width : local.height) / 2).ceil();
      final trim = ((dx == 0 ? local.height : local.width) / 2).ceil();
      final x = a.x - dy * inset, y = a.y + dx * inset;
      final segment = (
        left: dx == 0 ? x : math.min(a.x, b.x) + trim,
        right: dx == 0 ? x : math.max(a.x, b.x) - trim,
        top: dy == 0 ? y : math.min(a.y, b.y) + trim,
        bottom: dy == 0 ? y : math.max(a.y, b.y) - trim,
      );
      final q = _nearest(p, taken, local.occupied, e.x, e.y, limit: segment);
      if (q == null) continue;
      final d = _square(q.x - e.x) + _square(q.y - e.y);
      if (distance == null || d < distance || (d == distance && rot == e.rot)) {
        distance = d;
        best = local.copyWith(x: q.x, y: q.y);
      }
    }
    return best;
  }

  static int _square(int v) => v * v;

  /// Exact closest point on the integer grid. Expanding each obstacle by the
  /// moving footprint turns placement into point exclusion. Between successive
  /// obstacle edges the available y intervals are identical, so only their
  /// nearest column needs checking. Work depends on furniture count, not the
  /// room area. Touching a boundary is legal, crossing it is not.
  static StudioPoint? _nearest(
    StudioPlan p,
    List<StudioRect> taken,
    StudioRect footprint,
    int x,
    int y, {
    _Range? limit,
  }) {
    if (!p.validOutline) return null;
    final left = math.max((-footprint.left).ceil(), limit?.left ?? 0);
    final top = math.max((-footprint.top).ceil(), limit?.top ?? 0);
    final right = math.min(
      (p.w - footprint.right).floor(),
      limit?.right ?? p.w,
    );
    final bottom = math.min(
      (p.h - footprint.bottom).floor(),
      limit?.bottom ?? p.h,
    );
    if (left > right || top > bottom) return null;
    final nearX = x.clamp(left, right), nearY = y.clamp(top, bottom);
    final here = StudioRect(
      nearX + footprint.left,
      nearY + footprint.top,
      nearX + footprint.right,
      nearY + footprint.bottom,
    );
    if (!taken.any(here.intersects)) return (x: nearX, y: nearY);

    // Resolve fractional edges with the same additions/comparisons used by
    // StudioRect.intersects to avoid a rounding mismatch at exact contact.
    int first(double low, double span) {
      final at = (low - span).round();
      return at + span > low ? at : at + 1;
    }

    int last(double high, double span) {
      final at = (high - span).round();
      return at + span < high ? at : at - 1;
    }

    final blocked = <_Range>[], columns = {nearX};
    for (final b in taken) {
      final l = first(b.left, footprint.right),
          r = last(b.right, footprint.left);
      final t = first(b.top, footprint.bottom),
          d = last(b.bottom, footprint.top);
      if (r < left || l > right || t > bottom || d < top) continue;
      blocked.add((left: l, right: r, top: t, bottom: d));
      if (l > left) columns.add(l - 1);
      if (r < right) columns.add(r + 1);
    }
    blocked.sort((a, b) => a.top.compareTo(b.top));
    final candidates = columns.toList()
      ..sort((a, b) {
        final d = (a - x).abs().compareTo((b - x).abs());
        return d == 0 ? a.compareTo(b) : d;
      });
    StudioPoint? best;
    int? distance;
    for (final column in candidates) {
      final dx = _square(column - x);
      if (distance != null && dx + _square(nearY - y) >= distance!) break;
      var start = top;
      void gap(int end) {
        final row = y.clamp(start, end);
        final d = dx + _square(row - y);
        if (distance == null || d < distance!) {
          best = (x: column, y: row);
          distance = d;
        }
      }

      for (final b in blocked) {
        if (column < b.left || column > b.right || b.bottom < start) continue;
        if (start < b.top) gap(b.top - 1);
        start = b.bottom + 1;
        if (start > bottom) break;
      }
      if (start <= bottom) gap(bottom);
    }
    return best;
  }
}

typedef _Range = ({int left, int right, int top, int bottom});
