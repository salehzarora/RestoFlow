import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:restoflow_domain/restoflow_domain.dart'
    show StudioPlan, StudioWall;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'studio_layout.dart';

const _frames = [
  (1330, 700),
  (1232, 770),
  (980, 980),
  (1612, 620),
  (828, 1150),
  (708, 1416),
];
const _limit = 20;
const _gap = SizedBox(height: 10);

String _metres(int cm) => (cm / 100).toStringAsFixed(2);

({int w, int h, int shape, int turn, int span, int depth, int offset})
_geometry(StudioPlan p) => (
  w: p.w,
  h: p.h,
  shape: p.shape,
  turn: p.turn,
  span: p.span,
  depth: p.depth,
  offset: p.offset,
);

/// Parse physical measurements as integers. Do not round a fractional cm,
/// strip a minus sign or silently accept a partial paste.
int? _measure(String raw, {bool thickness = false}) {
  final text = raw
      .trim()
      .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
        final n = m[0]!.codeUnitAt(0);
        return (n - (n >= 0x6f0 ? 0x6f0 : 0x660)).toString();
      })
      .replaceAll(RegExp('[,٫،]'), '.');
  if (thickness)
    return RegExp(r'^[0-9]{1,3}$').hasMatch(text) ? int.tryParse(text) : null;
  if (!RegExp(r'^(?:[0-9]{1,4}(?:\.[0-9]{0,2})?|\.[0-9]{1,2})$').hasMatch(text))
    return null;
  final parts = text.split('.');
  final cm = parts.length == 1 ? 0 : int.parse(parts.last.padRight(2, '0'));
  return (int.tryParse(parts.first) ?? 0) * 100 + cm;
}

/// Room and partition drafts stay local until the owner applies them. The
/// host owns reflow, history, persistence and selection on the live canvas.
class StudioDimensions extends StatefulWidget {
  const StudioDimensions({
    super.key,
    required this.plan,
    required this.onApply,
    required this.onSelectWall,
    required this.onDraw,
    required this.drawing,
    required this.selectedWall,
  });
  final StudioPlan plan;
  final ValueChanged<StudioPlan> onApply;
  final ValueChanged<int?> onSelectWall;
  final ValueChanged<bool> onDraw;
  final bool drawing;
  final int? selectedWall;

  @override
  State<StudioDimensions> createState() => StudioDimensionsState();
}

class StudioDimensionsState extends State<StudioDimensions> {
  final _fields = List.generate(9, (_) => TextEditingController());
  bool _walls = false, _adding = false, _invalid = false;
  int _axis = 0;
  bool _modified = false;
  bool get pending => _modified || _adding;
  bool submitPending() {
    if (!pending) return true;
    if (_walls) {
      _wall();
    } else {
      _room();
    }
    return !_invalid;
  }

  StudioPlan get _plan => widget.plan;
  AppLocalizations get _l => AppLocalizations.of(context);
  int? get _index {
    final i = widget.selectedWall;
    return i != null && i >= 0 && i < _plan.walls.length ? i : null;
  }

  @override
  void initState() {
    super.initState();
    _walls = widget.drawing || _index != null;
    _readRoom();
    _readWall();
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant StudioDimensions old) {
    super.didUpdateWidget(old);
    final p = old.plan;
    if (_geometry(p) != _geometry(_plan)) {
      _readRoom();
      _invalid = false;
    }
    if (widget.drawing) {
      _walls = true;
      _adding = false;
      _invalid = false;
    }
    final i = _index;
    if (old.selectedWall != widget.selectedWall ||
        i != null && p.walls.elementAtOrNull(i) != _plan.walls[i]) {
      if (i != null) _walls = true;
      _adding = false;
      _invalid = false;
      _readWall();
    }
  }

  void _readRoom() {
    final values = [_plan.w, _plan.h, _plan.span, _plan.depth, _plan.offset];
    for (final (i, value) in values.indexed) {
      _fields[i].text = _metres(value);
    }
  }

  void _readWall([StudioWall? seed]) {
    final i = _index;
    final wall = seed ?? (i == null ? null : _plan.walls[i]);
    if (wall == null) return;
    _modified = false;
    _axis = wall.v;
    _fields[5].text = _metres(wall.l);
    _fields[6].text = wall.t.toString();
    _fields[7].text = _metres(wall.x);
    _fields[8].text = _metres(wall.y);
  }

  int _value(int i) => _measure(_fields[i].text, thickness: i == 6) ?? -1;
  void _fail() => setState(() => _invalid = true);

  void _room({int? shape, int? preset, bool rotate = false}) {
    final (w, h) = preset == null ? (_value(0), _value(1)) : _frames[preset];
    if (w < 200 || h < 200 || w > 5000 || h > 5000) return _fail();
    var next = _plan.copyWith(w: w, h: h);
    if (shape != null && shape != _plan.shape) {
      final span = (w * .4).round();
      next = next.copyWith(
        shape: shape,
        turn: 0,
        span: shape == 0 ? 0 : span,
        depth: shape == 0 ? 0 : (h * .42).round(),
        offset: shape < 2 ? 0 : (w - span) ~/ 2,
      );
    } else if (next.shape != 0) {
      if (preset == null) {
        next = next.copyWith(
          span: _value(2),
          depth: _value(3),
          offset: next.shape == 1 ? 0 : _value(4),
        );
        if (!next.validOutline) return _fail();
      }
      if (rotate || preset != null) {
        // Preserve proportions when the base side swaps, with at least
        // 30 cm on both sides of a U or T opening.
        final before = rotate ? next : _plan;
        if (rotate) next = next.copyWith(turn: (next.turn + 1) % 4);
        final side = next.baseW;
        final span = (before.span * side / before.baseW).round().clamp(
          30,
          side - (next.shape == 1 ? 30 : 60),
        );
        next = next.copyWith(
          span: span,
          depth: (before.depth * next.baseH / before.baseH).round().clamp(
            30,
            next.baseH - 30,
          ),
          offset: next.shape == 1
              ? 0
              : (before.offset * side / before.baseW).round().clamp(
                  30,
                  side - span - 30,
                ),
        );
      }
    }
    if (!next.validOutline) return _fail();
    setState(() => _invalid = false);
    _modified = false;
    // Re-selecting the current preset can clear an invalid draft without
    // creating an undo entry or making the host reflow the entire room.
    if (_geometry(next) == _geometry(_plan)) {
      _readRoom();
      return;
    }
    widget.onApply(next);
  }

  void _tab(bool walls) {
    if (!walls && _adding) {
      _modified = false;
    } else if (_modified && !submitPending())
      return;
    if (widget.drawing) widget.onDraw(false);
    setState(() {
      _walls = walls;
      _invalid = false;
      _adding = false;
      _readWall();
    });
    if (!walls) {
      widget.onSelectWall(null);
    } else if (_index == null && _plan.walls.isNotEmpty) {
      widget.onSelectWall(0);
    }
  }

  void _draw() {
    if (_modified && !submitPending()) return;
    setState(() {
      _walls = true;
      _invalid = false;
      _adding = false;
      _readWall();
    });
    widget.onDraw(!widget.drawing);
  }

  void _newWall([StudioWall? from]) {
    if (_modified && !submitPending()) return;
    if (_plan.walls.length >= _limit) return;
    if (widget.drawing) widget.onDraw(false);
    final length = math.min(300, _plan.w ~/ 2);
    var seed = StudioWall(
      x: (_plan.w - length) ~/ 2,
      y: (_plan.h * .44).round(),
      l: length,
    );
    if (from != null) {
      final horizontal = from.v == 0;
      final l = math.min(175, (horizontal ? _plan.h : _plan.w) ~/ 2);
      final half = (from.t + 1) ~/ 2;
      final x = horizontal
          ? (from.x + from.l).clamp(half, _plan.w - half)
          : from.x - (from.x > _plan.w ~/ 2 ? l : 0);
      final y = horizontal
          ? from.y - (from.y > _plan.h ~/ 2 ? l : 0)
          : (from.y + from.l).clamp(half, _plan.h - half);
      seed = StudioWall(x: x, y: y, l: l, t: from.t, v: 1 - from.v);
    }
    setState(() {
      _adding = true;
      _walls = true;
      _invalid = false;
      _readWall(seed);
    });
  }

  void _wall() {
    final i = _adding ? _plan.walls.length : _index;
    if (i == null || i >= _limit) return _fail();
    final wall = StudioWall(
      x: _value(7),
      y: _value(8),
      l: _value(5),
      t: _value(6),
      v: _axis,
    );
    if (!StudioLayout.canPartition(_plan, wall, replacing: i)) {
      return _fail();
    }
    _modified = false;
    final walls = [..._plan.walls];
    if (_adding) {
      walls.add(wall);
    } else {
      walls[i] = wall;
    }
    setState(() {
      _adding = false;
      _invalid = false;
    });
    widget.onApply(_plan.copyWith(walls: walls));
    widget.onSelectWall(i);
  }

  void _delete(int i) {
    final walls = [..._plan.walls]..removeAt(i);
    setState(() => _invalid = false);
    widget.onApply(_plan.copyWith(walls: walls));
    widget.onSelectWall(null);
  }

  Widget _field(int i) {
    final text = _l.studioMeasures.split('|')[i];
    return TextField(
      key: Key('studio-measure-$i'),
      controller: _fields[i],
      onChanged: (_) => _modified = true,
      textDirection: TextDirection.ltr,
      textInputAction: TextInputAction.done,
      onSubmitted: (_) => i < 5 ? _room() : _wall(),
      keyboardType: TextInputType.numberWithOptions(decimal: i != 6),
      decoration: InputDecoration(
        isDense: true,
        labelText: text,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        suffixText: i == 6 ? _l.studioCm : _l.studioM,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 14,
        ),
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _row(Widget a, Widget b) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 8),
      Expanded(child: b),
    ],
  );

  Widget _switcher(
    String names,
    int choice,
    List<IconData> icons,
    ValueChanged<int> change,
  ) {
    final labels = names.split('|');
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: [
            for (final (i, label) in labels.indexed)
              Expanded(
                child: Semantics(
                  selected: i == choice,
                  child: TextButton.icon(
                    onPressed: () => change(i),
                    style: TextButton.styleFrom(
                      backgroundColor: i == choice
                          ? theme.colorScheme.surface
                          : null,
                      foregroundColor: i == choice
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(0, 42),
                    ),
                    icon: Icon(icons[i], size: 16),
                    label: Text(label, textAlign: TextAlign.center),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _error(String text) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    ),
  );

  Widget _outline(int i) {
    final theme = Theme.of(context);
    final selected = _plan.shape == i;
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Semantics(
          selected: selected,
          child: OutlinedButton(
            key: Key('studio-outline-$i'),
            onPressed: () => _room(shape: i),
            style: OutlinedButton.styleFrom(
              backgroundColor: selected
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surface,
              foregroundColor: color,
              side: BorderSide(
                color: selected ? color : theme.colorScheme.outlineVariant,
                width: selected ? 2 : 1,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomPaint(
                  size: const Size.square(26),
                  painter: _OutlineSketch(i, selected ? _plan.turn : 0, color),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(_l.studioOutline.split('|')[i]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _dimensions() {
    final theme = Theme.of(context);
    final area =
        _plan.w * _plan.h -
        _plan.cuts.fold<double>(
          0,
          (sum, b) => sum + (b.right - b.left) * (b.bottom - b.top),
        );
    return [
      Row(
        children: [
          Expanded(
            child: Text(_l.studioManual, style: theme.textTheme.titleSmall),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              child: Text(
                '${dashboardDecimal((area / 10000).toStringAsFixed(2))} ${_l.studioM}²',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer,
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      _row(_field(0), _field(1)),
      _gap,
      Row(children: [for (var i = 0; i < 4; i++) _outline(i)]),
      if (_plan.shape != 0) ...[
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: () => _room(rotate: true),
            icon: const Icon(Icons.rotate_right),
            label: Text(_l.studioRotate),
          ),
        ),
        _row(_field(2), _field(3)),
        if (_plan.shape >= 2) ...[const SizedBox(height: 14), _field(4)],
      ],
      _gap,
      if (_invalid) _error(_l.studioWrong),
      FilledButton.icon(
        onPressed: () => _room(),
        icon: const Icon(Icons.check, size: 18),
        label: Text(_l.studioApply),
      ),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(_l.studioPresets, style: theme.textTheme.labelLarge),
        children: [
          for (final (i, frame) in _frames.indexed)
            ListTile(
              key: Key('studio-frame-$i'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(_l.studioFrames.split('|')[i]),
              trailing: Text(
                '${_metres(frame.$1)} × ${_metres(frame.$2)}',
                textDirection: TextDirection.ltr,
              ),
              selected: frame == (_plan.w, _plan.h),
              onTap: () => _room(preset: i),
            ),
        ],
      ),
      const Divider(),
    ];
  }

  String _wallName(int i) =>
      '${_l.studioWall} ${i + 1} · ${_metres(_plan.walls[i].l)} ${_l.studioM}';

  List<Widget> _partitionEditor() {
    final i = _index;
    final full = _plan.walls.length >= _limit;
    final theme = Theme.of(context);
    final outline = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 5),
    );
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              _l.studioTabs.split('|').last,
              style: theme.textTheme.titleSmall,
            ),
          ),
          Text(
            '${_plan.walls.length} / $_limit',
            textDirection: TextDirection.ltr,
          ),
        ],
      ),
      _gap,
      _row(
        FilledButton.icon(
          onPressed: full && !widget.drawing ? null : _draw,
          icon: Icon(
            widget.drawing ? Icons.close : Icons.draw_outlined,
            size: 17,
          ),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 5),
          ),
          label: Text(
            widget.drawing ? _l.studioCancel : _l.studioDraw,
            textAlign: TextAlign.center,
          ),
        ),
        OutlinedButton.icon(
          onPressed: full ? null : () => _newWall(),
          icon: const Icon(Icons.add, size: 17),
          style: outline,
          label: Text(_l.studioBySize, textAlign: TextAlign.center),
        ),
      ),
      _gap,
      if (full) Text(_l.studioPlanLimit),
      if (widget.drawing)
        Text(_l.studioDrawTip)
      else if (!_walls) ...[
        if (_plan.walls.isNotEmpty)
          TextButton.icon(
            onPressed: () => _tab(true),
            icon: const Icon(Icons.edit_outlined, size: 17),
            label: Text(_wallName(i ?? 0)),
          ),
      ] else ...[
        if (_plan.walls.isNotEmpty && !_adding) ...[
          DropdownButton<int>(
            isExpanded: true,
            value: i,
            hint: Text(_l.studioWall),
            items: [
              for (var j = 0; j < _plan.walls.length; j++)
                DropdownMenuItem(value: j, child: Text(_wallName(j))),
            ],
            onChanged: widget.onSelectWall,
          ),
          _gap,
        ],
        if (_adding || i != null) ...[
          _switcher(
            _l.studioAxis,
            _axis,
            [Icons.swap_horiz, Icons.swap_vert],
            (v) => setState(() {
              _modified = true;
              _axis = v;
            }),
          ),
          const SizedBox(height: 18),
          _row(_field(5), _field(6)),
          const SizedBox(height: 16),
          _row(_field(7), _field(8)),
          _gap,
          if (_invalid) _error(_l.studioInvalidWall),
          FilledButton.icon(
            onPressed: _wall,
            icon: const Icon(Icons.check, size: 17),
            label: Text(_adding ? _l.studioAdd : _l.studioChange),
          ),
          if (_adding)
            TextButton(
              onPressed: () => _tab(true),
              child: Text(_l.studioCancel),
            )
          else if (i != null)
            _row(
              OutlinedButton.icon(
                onPressed: full ? null : () => _newWall(_plan.walls[i]),
                style: outline,
                icon: const Icon(Icons.turn_left, size: 17),
                label: Text(_l.studioJoin, textAlign: TextAlign.center),
              ),
              OutlinedButton.icon(
                onPressed: () => _delete(i),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                ),
                icon: const Icon(Icons.delete_outline, size: 17),
                label: Text(_l.studioRemove, textAlign: TextAlign.center),
              ),
            ),
        ],
      ],
    ];
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _switcher(_l.studioTabs, _walls ? 1 : 0, [
        Icons.straighten,
        Icons.grid_view_outlined,
      ], (v) => _tab(v == 1)),
      _gap,
      if (!_walls) ..._dimensions(),
      ..._partitionEditor(),
    ],
  );
}

class _OutlineSketch extends CustomPainter {
  const _OutlineSketch(this.shape, this.turn, this.color);
  final int shape;
  final int turn;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final plan = StudioPlan(
      w: 100,
      h: 100,
      shape: shape,
      turn: turn,
      span: 40,
      depth: 48,
      offset: 30,
    );
    canvas.drawPath(
      Path()..addPolygon([
        for (final p in plan.points)
          Offset(p.x * size.width / 100, p.y * size.height / 100),
      ], true),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_OutlineSketch old) =>
      shape != old.shape || turn != old.turn || color != old.color;
}
