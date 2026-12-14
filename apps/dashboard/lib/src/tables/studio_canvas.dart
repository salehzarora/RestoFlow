import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart'
    show StudioObject, StudioPlan, StudioPoint, StudioRect, StudioWall;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'studio_layout.dart';
import 'studio_section.dart';
import 'table_models.dart';

/// Selection uses the operational ID for a table. A wall index is distinct
/// from a decorative fixture index, even if both have the same number.
typedef StudioSelection = ({String? table, int? fixture, int? wall});
StudioSelection selectStudio({String? table, int? fixture, int? wall}) =>
    (table: table, fixture: fixture, wall: wall);

class StudioCanvas extends StatefulWidget {
  const StudioCanvas({
    super.key,
    required this.plan,
    required this.rows,
    required this.drawing,
    required this.selection,
    required this.onSelect,
    required this.onApply,
  });
  final StudioPlan plan;
  final Map<String, DashboardTable> rows;
  final bool drawing;
  final StudioSelection selection;
  final ValueChanged<StudioSelection> onSelect;
  final ValueChanged<StudioPlan> onApply;
  @override
  State<StudioCanvas> createState() => _StudioCanvasState();
}

class _StudioCanvasState extends State<StudioCanvas> {
  StudioPoint? _start, _first;
  StudioSelection? _moving;
  int _handle = 0;
  StudioPlan? _preview;
  double _scale = 1;
  StudioPlan get plan => widget.plan;

  @override
  void didUpdateWidget(StudioCanvas old) {
    super.didUpdateWidget(old);
    if (plan != old.plan || widget.drawing != old.drawing) {
      _start = _first = null;
      _preview = null;
      _moving = null;
    }
  }

  void _warn(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  StudioPoint _cm(Offset o) => (
    x: (o.dx / _scale).round().clamp(0, plan.w),
    y: (o.dy / _scale).round().clamp(0, plan.h),
  );
  Offset _px(StudioPoint a) => Offset(a.x * _scale, a.y * _scale);
  Rect _rect(StudioRect b) => Rect.fromLTRB(
    b.left * _scale,
    b.top * _scale,
    b.right * _scale,
    b.bottom * _scale,
  );
  StudioPoint _tip(StudioWall w, bool first) => (
    x: w.x + (!first && w.v == 0 ? w.l : 0),
    y: w.y + (!first && w.v == 1 ? w.l : 0),
  );

  StudioSelection _pick(Offset p) {
    _handle = 0;
    final selected = widget.selection.wall;
    if (selected != null) {
      final w = plan.walls[selected];
      for (final end in [-1, 1]) {
        if ((_px(_tip(w, end < 0)) - p).distance <= 13) {
          _handle = end;
          return widget.selection;
        }
      }
    }
    for (final entry in plan.tables.entries) {
      if (!entry.value.parked && _rect(entry.value.bounds).contains(p))
        return selectStudio(table: entry.key);
    }
    StudioSelection? prop(bool rug) {
      for (int i = plan.objects.length - 1; i >= 0; i--) {
        final o = plan.objects[i];
        if (o.rug == rug &&
            !o.parked &&
            _rect(o.bounds).inflate(o.opening ? 5 : 0).contains(p))
          return selectStudio(fixture: i);
      }
      return null;
    }

    final item = prop(false);
    if (item != null) return item;
    for (int i = plan.walls.length - 1; i >= 0; i--) {
      if (_rect(plan.walls[i].bounds).inflate(7).contains(p))
        return selectStudio(wall: i);
    }
    return prop(true) ?? selectStudio();
  }

  StudioWall _draw(StudioPoint a, StudioPoint b) {
    final dx = (a.x - b.x).abs(), dy = (a.y - b.y).abs();
    return dx >= dy
        ? StudioWall(x: math.min(a.x, b.x), y: a.y, l: dx)
        : StudioWall(x: a.x, y: math.min(a.y, b.y), v: 1, l: dy);
  }

  StudioPlan? _partition(StudioPoint a, StudioPoint b) {
    final wall = _draw(a, b);
    if (!StudioLayout.canPartition(plan, wall) || plan.walls.length >= 20)
      return null;
    return plan.copyWith(walls: [...plan.walls, wall]);
  }

  void _complete(StudioPlan? next) {
    if (next == null) {
      final l = AppLocalizations.of(context);
      _warn(
        widget.drawing && plan.walls.length >= 20
            ? l.studioPlanLimit
            : widget.drawing || widget.selection.wall != null
            ? l.studioInvalidWall
            : l.studioOutside,
      );
      return;
    }
    final draw = widget.drawing;
    widget.onApply(next);
    if (draw) widget.onSelect(selectStudio(wall: next.walls.length - 1));
  }

  void _tap(TapUpDetails details) {
    if (!widget.drawing) {
      widget.onSelect(_pick(details.localPosition));
      return;
    }
    final b = _cm(details.localPosition);
    if (_first == null) {
      setState(() => _first = b);
      return;
    }
    _complete(_partition(_first!, b));
    setState(() => _first = null);
  }

  void _begin(DragStartDetails d) {
    _start = _first ?? _cm(d.localPosition);
    if (widget.drawing) return;
    _moving = _pick(d.localPosition);
    widget.onSelect(_moving!);
  }

  StudioPlan? _drag(StudioPoint a, StudioPoint b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    if (widget.drawing) return _partition(a, b);
    if (_moving?.table case final id?) {
      final t = plan.tables[id]!;
      final next = StudioLayout.table(
        plan,
        id,
        t.copyWith(x: t.x + dx, y: t.y + dy),
      );
      if (next != null)
        return plan.copyWith(tables: {...plan.tables, id: next});
    }
    if (_moving?.fixture case final i?) {
      final o = plan.objects[i];
      final next = StudioLayout.object(
        plan,
        i,
        o.copyWith(x: o.x + dx, y: o.y + dy),
      );
      if (next != null)
        return plan.copyWith(
          objects: List<StudioObject>.of(plan.objects)..[i] = next,
        );
    }
    if (_moving?.wall case final i?) {
      final w = plan.walls[i];
      final delta = w.v == 1 ? dy : dx;
      final next = switch (_handle) {
        -1 => w.copyWith(
          x: w.x + (w.v == 0 ? delta : 0),
          y: w.y + (w.v == 1 ? delta : 0),
          l: w.l - delta,
        ),
        1 => w.copyWith(l: w.l + delta),
        _ => w.copyWith(x: w.x + dx, y: w.y + dy),
      };
      if (StudioLayout.canPartition(plan, next, replacing: i))
        return plan.copyWith(
          walls: List<StudioWall>.of(plan.walls)..[i] = next,
        );
    }
    return null;
  }

  void _reset() {
    setState(() {
      _preview = null;
      _first = _start = null;
      _moving = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scene = _preview ?? plan;
    final sel = widget.selection;
    final color = Theme.of(context).colorScheme.primary;
    final wall = widget.drawing && _preview != null
        ? scene.walls.last
        : sel.wall == null
        ? null
        : scene.walls[sel.wall!];
    final prop = sel.fixture == null ? null : scene.objects[sel.fixture!];
    Widget handle(StudioPoint pt) {
      final o = _px(pt);
      return Positioned(
        left: o.dx - 7,
        top: o.dy - 7,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: Colors.white, width: 2),
            shape: BoxShape.circle,
            boxShadow: kElevationToShadow[2],
          ),
          child: const SizedBox.square(dimension: 14),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: plan.w / plan.h,
      child: LayoutBuilder(
        builder: (context, box) {
          _scale = box.maxWidth / plan.w;
          return MouseRegion(
            cursor: widget.drawing
                ? SystemMouseCursors.precise
                : SystemMouseCursors.grab,
            child: GestureDetector(
              key: const Key('studio-canvas'),
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapUp: _tap,
              onPanStart: _begin,
              onPanUpdate: (d) {
                if (_start != null)
                  setState(
                    () => _preview = _drag(_start!, _cm(d.localPosition)),
                  );
              },
              onPanCancel: () {
                if (_start != null) _reset();
              },
              onPanEnd: (_) {
                if (widget.drawing ||
                    (_moving != null && _moving != selectStudio()))
                  _complete(_preview);
                _reset();
              },
              child: Stack(
                fit: StackFit.expand,
                clipBehavior: Clip.none,
                children: [
                  StudioMap(
                    plan: scene,
                    tableBuilder: (context, id, style) => dashboardStudioFace(
                      context,
                      widget.rows[id],
                      style,
                      scene.depth3d,
                      selected: sel.table == id,
                    ),
                  ),
                  if (box.maxWidth > 165)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -21,
                      height: 18,
                      child: _Ruler(scene.w),
                    ),
                  if (box.maxHeight > 165)
                    Positioned(
                      left: -21,
                      width: 18,
                      top: 0,
                      bottom: 0,
                      child: RotatedBox(
                        quarterTurns: 3,
                        child: _Ruler(scene.h),
                      ),
                    ),
                  if (prop != null && !prop.parked)
                    Positioned.fromRect(
                      rect: _rect(prop.bounds).inflate(4),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: color, width: 2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  if (_first != null) handle(_first!),
                  if (wall != null) ...[
                    Positioned.fromRect(
                      rect: _rect(wall.bounds).inflate(2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: color, width: 2),
                        ),
                      ),
                    ),
                    handle(_tip(wall, true)),
                    handle(_tip(wall, false)),
                    Positioned.fromRect(
                      rect: Rect.fromCenter(
                        center: _rect(wall.bounds).center,
                        width: 60,
                        height: 22,
                      ),
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: color,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Center(
                            child: FittedBox(
                              child: Text(
                                (wall.l / 100).toStringAsFixed(2) +
                                    ' ' +
                                    AppLocalizations.of(context).studioM,
                                style: TextStyle(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Ruler extends StatelessWidget {
  const _Ruler(this.cm);
  final int cm;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Container(width: 1, height: 10, color: c),
        Expanded(child: Divider(color: c.withValues(alpha: .55))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: FittedBox(
            child: Text(
              (cm / 100).toStringAsFixed(2) +
                  ' ' +
                  AppLocalizations.of(context).studioM,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: c,
              ),
            ),
          ),
        ),
        Expanded(child: Divider(color: c.withValues(alpha: .55))),
        Container(width: 1, height: 10, color: c),
      ],
    );
  }
}
