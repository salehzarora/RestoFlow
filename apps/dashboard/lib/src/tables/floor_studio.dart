import 'package:flutter/material.dart';
import 'package:restoflow_domain/restoflow_domain.dart'
    show StudioPlan, StudioTable, StudioObject;
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show AdminConflict, adminFailureMessage;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'studio_canvas.dart';
import 'studio_dimensions.dart';
import 'studio_layout.dart';
import 'studio_palette.dart';
import 'studio_section.dart';
import 'table_models.dart';
import 'tables_repository.dart';

class FloorStudio extends StatefulWidget {
  const FloorStudio({
    super.key,
    required this.room,
    required this.snapshot,
    required this.repository,
  });
  final DashboardTableSection room;
  final TablesFloorSnapshot snapshot;
  final TablesAdminRepository repository;
  @override
  State<FloorStudio> createState() => _FloorStudioState();
}

class _FloorStudioState extends State<FloorStudio> {
  AppLocalizations get l => AppLocalizations.of(context);
  late final _rows = {
    for (final t in widget.snapshot.tables)
      if (t.sectionId == widget.room.id && t.branchId == widget.room.branchId)
        t.id: t,
  };
  late StudioPlan _plan = openStudioPlan(
    widget.room,
    _rows.values.toList(),
    widget.snapshot.floorElements,
  );
  final _past = <StudioPlan>[], _future = <StudioPlan>[];
  StudioSelection _selected = selectStudio();
  int _tab = 0;
  bool _drawing = false, _busy = false;
  final _clock = Stopwatch()..start();
  String? _lastKey;
  int _lastAt = 0;
  final _panel = ScrollController();
  final _dimensions = GlobalKey<StudioDimensionsState>();
  bool get _wide =>
      MediaQuery.sizeOf(context).width >= 882 &&
      MediaQuery.sizeOf(context).height >= 605;
  final _transform = TransformationController();
  bool _pan = false;

  @override
  void dispose() {
    _transform.dispose();
    _panel.dispose();
    super.dispose();
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _select(StudioSelection next) {
    final i = next.fixture;
    if (i != null && i >= _plan.objects.length ||
        next.wall != null && next.wall! >= _plan.walls.length)
      return;
    final changed = next != _selected;
    setState(() {
      _selected = next;
      if (next.table != null) _tab = 0;
      if (i != null) _tab = _lit(_plan.objects[i]) ? 2 : 1;
      if (next.wall != null) _tab = 3;
      _drawing = false;
    });
    if (changed && _wide && _panel.hasClients) _panel.jumpTo(0);
  }

  void _apply(StudioPlan next, {String? key}) {
    if (_busy) return;
    if (next.tables.length > 150 ||
        next.objects.length > 80 ||
        next.walls.length > 20) {
      _notice(l.studioPlanLimit);
      return;
    }
    if (next.walls != _plan.walls ||
        next.w != _plan.w ||
        next.h != _plan.h ||
        next.turn != _plan.turn ||
        next.shape != _plan.shape ||
        next.span != _plan.span ||
        next.depth != _plan.depth ||
        next.offset != _plan.offset) {
      final adjusted = StudioLayout.fit(next);
      if (!adjusted.validOutline ||
          adjusted.walls.any((w) => !StudioLayout.wall(adjusted, w))) {
        _notice(l.studioInvalidWall);
        return;
      }
      if (adjusted.walls.indexed.any((e) => e.$2.l < next.walls[e.$1].l)) {
        _notice(l.studioShortened);
      } else if (adjusted.tables.entries.any(
            (e) => e.value != next.tables[e.key],
          ) ||
          adjusted.objects.indexed.any((e) => e.$2 != next.objects[e.$1]) ||
          adjusted.walls.indexed.any(
            (e) => e.$2.x != next.walls[e.$1].x || e.$2.y != next.walls[e.$1].y,
          )) {
        _notice(l.studioAdjusted);
      }
      next = adjusted;
    }
    final now = _clock.elapsedMilliseconds;
    setState(() {
      if (key == null || _lastKey != key || now - _lastAt > 480) {
        if (_past.length >= 80) _past.removeAt(0);
        _past.add(_plan);
      }
      _lastKey = key;
      _lastAt = now;
      _future.clear();
      _plan = next;
      if (_selected.fixture != null &&
              _selected.fixture! >= next.objects.length ||
          _selected.wall != null && _selected.wall! >= next.walls.length)
        _selected = selectStudio();
    });
  }

  void _history(List<StudioPlan> from, List<StudioPlan> to) {
    setState(() {
      to.add(_plan);
      final previous = from.removeLast();
      // Operational rows created since this revision are never deleted by undo.
      _plan = previous.copyWith(
        tables: {
          for (final id in _rows.keys)
            id: previous.tables[id] ?? const StudioTable(),
        },
      );
      _selected = selectStudio();
      _lastKey = null;
      _drawing = false;
    });
  }

  Future<bool> _confirm(String prompt, String label) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(prompt),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.studioCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(label),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _save({bool revert = false}) async {
    if (_busy) return;
    if (revert && !await _confirm(l.studioLegacyConfirm, l.studioLegacy))
      return;
    if (!mounted) return;
    if (!revert && _dimensions.currentState?.submitPending() == false) return;
    if (!revert &&
        (_plan.tables.length > 150 ||
            _plan.objects.length > 80 ||
            _plan.walls.length > 20)) {
      _notice(l.studioPlanLimit);
      return;
    }
    if (!revert && StudioPlan.tryParse(_plan.toJson()) == null) {
      _notice(l.studioWrong);
      return;
    }
    setState(() => _busy = true);
    try {
      final result = await (widget.repository as StudioRepository).savePlan(
        widget.room.id,
        widget.room.planRevision ?? 0,
        revert ? null : _plan,
      );
      if (!mounted) return;
      result.fold(
        (_) {
          Navigator.of(context).pop();
        },
        (error) =>
            _notice(error is AdminConflict ? l.studioConflict : l.studioReject),
      );
    } catch (_) {
      if (mounted) _notice(l.studioReject);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _table(String id, StudioTable style) {
    _apply(_plan.copyWith(tables: {..._plan.tables, id: style}));
  }

  void _place(String id, StudioTable style) {
    final next = StudioLayout.table(
      _plan,
      id,
      style.copyWith(x: _plan.w ~/ 2, y: _plan.h ~/ 2),
    );
    if (next == null) {
      _notice(l.studioOutside);
      return;
    }
    _table(id, next);
    _select(selectStudio(table: id));
  }

  Future<void> _newTable({String? source, bool edit = false}) async {
    if (_busy) return;
    if (!edit && _rows.length >= 150) {
      _notice(l.studioPlanLimit);
      return;
    }
    final existing = _rows[source];
    final known = widget.snapshot.tables.map((t) => t.label).toSet()
      ..addAll(_rows.values.map((r) => r.label));
    var n = 1;
    while (known.contains(n.toString())) {
      n++;
    }
    final input = await showDialog<(String, int?)>(
      context: context,
      builder: (_) => _TableInput(
        edit: edit,
        label: edit ? existing!.label : n.toString(),
        seats: existing == null ? 4 : existing.seats,
      ),
    );
    if (input == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final result = await widget.repository.upsertTable(
        id: edit ? source : null,
        label: input.$1,
        seats: input.$2,
        area: existing?.area,
        isActive: edit ? existing!.isActive : true,
      );
      if (!mounted) return;
      final id = result.fold((id) => id, (f) {
        _notice(adminFailureMessage(l, f));
        return null;
      });
      if (id == null) return;
      if (!edit) {
        final linked = await widget.repository.setTableSection(
          id,
          widget.room.id,
        );
        if (!mounted) return;
        if (!linked.fold((_) => true, (_) => false)) {
          _notice(l.studioPartial);
          return;
        }
      }
      final original = edit ? existing : null;
      setState(() {
        _rows[id] = DashboardTable(
          id: id,
          label: input.$1,
          seats: input.$2,
          area: existing?.area,
          branchId: widget.room.branchId,
          sectionId: widget.room.id,
          isActive: original?.isActive ?? true,
          status: original?.status ?? DiningTableStatus.available,
          effectiveState: original?.effectiveState,
          groupId: original?.groupId,
          activeOrderCount: original?.activeOrderCount ?? 0,
        );
        _busy = false;
      });
      if (!edit) {
        final style = (_plan.tables[source] ?? const StudioTable()).copyWith(
          x: 0,
          y: 0,
        );
        _plan = _plan.copyWith(tables: {..._plan.tables, id: style});
        _place(id, style);
      }
      _select(selectStudio(table: id));
    } catch (_) {
      if (mounted) _notice(l.studioReject);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  bool _lit(StudioObject o) => o.opening || o.k == 7;
  void _object(int i, StudioObject value, {bool continuous = false}) {
    if (i < 0 && _plan.objects.length >= 80) {
      _notice(l.studioPlanLimit);
      return;
    }
    final next = StudioLayout.object(_plan, i, value);
    if (next == null) {
      _notice(l.studioOutside);
      return;
    }
    final items = [..._plan.objects];
    if (i < 0) {
      i = items.length;
      items.add(next);
    } else {
      items[i] = next;
    }
    _apply(
      _plan.copyWith(objects: items),
      key: continuous ? 'fixture-$i' : null,
    );
    _select(selectStudio(fixture: i));
  }

  Widget _actions({
    required VoidCallback rotate,
    required VoidCallback copy,
    required VoidCallback remove,
    bool canRotate = true,
  }) => Wrap(
    spacing: 5,
    children: [
      if (canRotate)
        IconButton(
          tooltip: l.studioRotate,
          onPressed: rotate,
          icon: const Icon(Icons.rotate_right),
        ),
      IconButton(
        tooltip: l.studioCopy,
        onPressed: copy,
        icon: const Icon(Icons.copy_outlined),
      ),
      IconButton(
        tooltip: l.studioRemove,
        onPressed: remove,
        icon: const Icon(Icons.remove_circle_outline),
      ),
    ],
  );
  Widget _tables() {
    final id = _selected.table;
    final t = _plan.tables[id];
    final row = _rows[id];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => _newTable(),
          icon: const Icon(Icons.add),
          label: Text(l.tablesAdd),
        ),
        if (id != null && row != null && t != null) ...[
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.edit_outlined, size: 17),
                label: Text(row.label),
                onPressed: () => _newTable(source: id, edit: true),
              ),
              _actions(
                rotate: () => _table(id, t.copyWith(rot: (t.rot + 1) % 4)),
                copy: () => _newTable(source: id),
                remove: () => _table(id, t.copyWith(x: 0, y: 0)),
              ),
            ],
          ),
          if (t.parked)
            OutlinedButton(
              onPressed: () => _place(id, t),
              child: Text(l.studioPlace),
            ),
          StudioFinish(
            style: t,
            seats: row.seats ?? 0,
            onChange: (s) => _table(id, s),
          ),
        ],
        for (final parked in [true, false])
          if (_plan.tables.values.any((t) => t.parked == parked)) ...[
            const Divider(height: 24),
            Text(
              parked ? l.studioWaiting : l.studioAvailable,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final entry in _plan.tables.entries)
                  if (entry.value.parked == parked)
                    ChoiceChip(
                      label: Text(_rows[entry.key]!.label),
                      selected: entry.key == id,
                      avatar: Icon(
                        parked ? Icons.add : Icons.table_restaurant_outlined,
                        size: 16,
                      ),
                      onSelected: (_) => parked
                          ? _place(entry.key, entry.value)
                          : _select(selectStudio(table: entry.key)),
                    ),
              ],
            ),
          ],
      ],
    );
  }

  Widget _fixtures() {
    final i = _selected.fixture;
    final o = i == null ? null : _plan.objects[i];
    final names = l.studioObjects.split('|');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (i != null && o != null) ...[
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(names[o.k], style: Theme.of(context).textTheme.titleSmall),
              _actions(
                canRotate: !o.opening,
                rotate: () => _object(i, o.copyWith(rot: (o.rot + 1) % 4)),
                copy: () => _object(-1, o),
                remove: () {
                  _select(selectStudio());
                  _apply(
                    _plan.copyWith(objects: [..._plan.objects]..removeAt(i)),
                  );
                },
              ),
            ],
          ),
          if (o.parked)
            OutlinedButton(
              onPressed: () =>
                  _object(i, o.copyWith(x: _plan.w ~/ 2, y: _plan.h ~/ 2)),
              child: Text(l.studioPlace),
            ),
        ],
        StudioFixtures(
          key: ValueKey(_tab),
          plan: _plan,
          lighting: _tab == 2,
          selected: o,
          onAdd: (k) => _object(
            -1,
            StudioObject(
              k: k,
              x: _plan.w ~/ 2,
              y: k == 10
                  ? 0
                  : k == 11
                  ? _plan.h
                  : _plan.h ~/ 2,
            ),
          ),
          onChange: (v) {
            if (i != null) _object(i, v, continuous: true);
          },
        ),
        for (final parked in [true, false])
          if (_plan.objects.any(
            (o) => o.parked == parked && _lit(o) == (_tab == 2),
          )) ...[
            const Divider(height: 24),
            Text(parked ? l.studioWaiting : l.studioAvailable),
            Wrap(
              spacing: 5,
              children: [
                for (final (index, obj) in _plan.objects.indexed)
                  if (_lit(obj) == (_tab == 2) && parked == obj.parked)
                    ChoiceChip(
                      label: Text(
                        (obj.label.isEmpty ? names[obj.k] : obj.label) +
                            ' ' +
                            (index + 1).toString(),
                      ),
                      selected: i == index,
                      onSelected: (_) => _select(selectStudio(fixture: index)),
                    ),
              ],
            ),
          ],
      ],
    );
  }

  Widget _inspector() {
    final content = switch (_tab) {
      0 => _tables(),
      1 || 2 => _fixtures(),
      3 => StudioDimensions(
        key: _dimensions,
        plan: _plan,
        onApply: _apply,
        selectedWall: _selected.wall,
        drawing: _drawing,
        onDraw: (active) {
          _select(selectStudio());
          setState(() {
            _drawing = active;
            _pan = false;
          });
        },
        onSelectWall: (i) => _select(selectStudio(wall: i)),
      ),
      _ => StudioFloors(
        plan: _plan,
        onChange: (i) => _apply(_plan.copyWith(floor: i)),
      ),
    };
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            content,
            if (widget.room.plan != null) ...[
              const Divider(height: 28),
              TextButton.icon(
                onPressed: () => _save(revert: true),
                icon: const Icon(Icons.restore),
                label: Text(l.studioLegacy),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _toolbar() {
    final measures =
        (_plan.w / 100).toStringAsFixed(2) +
        ' × ' +
        (_plan.h / 100).toStringAsFixed(2);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 3,
      children: [
        IconButton(
          tooltip: l.studioUndo,
          onPressed: _past.isEmpty ? null : () => _history(_past, _future),
          icon: const Icon(Icons.undo),
        ),
        IconButton(
          tooltip: l.studioRedo,
          onPressed: _future.isEmpty ? null : () => _history(_future, _past),
          icon: const Icon(Icons.redo),
        ),
        FilterChip(
          label: Text(l.studioDepth),
          selected: _plan.depth3d,
          onSelected: (on) => _apply(_plan.copyWith(depth3d: on)),
        ),
        IconButton(
          tooltip: _pan ? l.studioReset : l.studioZoom,
          icon: Icon(_pan ? Icons.fit_screen : Icons.zoom_in),
          onPressed: () {
            setState(() {
              _pan = !_pan;
              if (!_pan) {
                _transform.value = Matrix4.identity();
              } else if (_transform.value.isIdentity()) {
                _transform.value = Matrix4.identity()
                  ..scaleByDouble(1.65, 1.65, 1.0, 1.0);
              }
            });
          },
        ),
        if (_pan)
          IconButton(
            tooltip: l.studioMoveTip,
            icon: const Icon(Icons.edit_location_alt_outlined),
            onPressed: () => setState(() => _pan = false),
          ),
        if (!_pan && !_transform.value.isIdentity())
          IconButton(
            tooltip: l.studioReset,
            icon: const Icon(Icons.fit_screen),
            onPressed: () =>
                setState(() => _transform.value = Matrix4.identity()),
          ),
        Text(
          measures + ' ' + l.studioM,
          textDirection: TextDirection.ltr,
          style: Theme.of(context).textTheme.labelLarge,
        ),
      ],
    );
  }

  Widget _board() {
    final scheme = Theme.of(context).colorScheme;
    final tip = _pan
        ? l.studioPan
        : _drawing
        ? l.studioDrawTip
        : _tab == 2
        ? l.studioLightTip
        : l.studioMoveTip;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _toolbar(),
        const SizedBox(height: 8),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
            ),
            child: InteractiveViewer(
              transformationController: _transform,
              panEnabled: _pan,
              scaleEnabled: _pan,
              maxScale: 8,
              child: IgnorePointer(
                ignoring: _pan,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(27, 27, 16, 16),
                  child: Center(
                    child: StudioCanvas(
                      plan: _plan,
                      rows: _rows,
                      drawing: _drawing,
                      selection: _selected,
                      onSelect: _select,
                      onApply: _apply,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(
              _drawing ? Icons.gesture : Icons.open_with,
              color: scheme.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(tip, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
      ],
    );
  }

  void _switchTab(int index) {
    if (_dimensions.currentState?.submitPending() == false) return;
    _select(selectStudio());
    setState(() {
      _tab = index;
      _pan = false;
      _transform.value = Matrix4.identity();
    });
    if (_panel.hasClients) _panel.jumpTo(0);
  }

  Widget _tabs(bool wide) {
    final labels = l.studioMode.split('|');
    final scheme = Theme.of(context).colorScheme;
    const icons = [
      Icons.table_restaurant_outlined,
      Icons.chair_outlined,
      Icons.sensor_door_outlined,
      Icons.crop_free,
      Icons.layers_outlined,
    ];
    Widget button(int i) => TextButton.icon(
      key: ValueKey('studio-tab-$i'),
      onPressed: () => _switchTab(i),
      style: TextButton.styleFrom(
        foregroundColor: _tab == i ? scheme.onPrimary : scheme.onSurfaceVariant,
        backgroundColor: _tab == i ? scheme.primary : null,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        minimumSize: const Size(0, 44),
      ),
      icon: Icon(icons[i], size: 18),
      label: Text(labels[i], textAlign: TextAlign.center),
    );
    final bar = Row(
      children: [
        for (var i = 0; i < labels.length; i++)
          if (wide) Expanded(child: button(i)) else button(i),
      ],
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: wide
            ? bar
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: bar,
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 620;
    return PopScope<void>(
      canPop: !_busy && _past.isEmpty && _tab != 3,
      onPopInvokedWithResult: (popped, _) async {
        if (!popped &&
            !_busy &&
            ((_past.isEmpty && _dimensions.currentState?.pending != true) ||
                await _confirm(l.studioDiscard, l.posOrderEditDiscard)) &&
            mounted)
          Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.room.name, overflow: TextOverflow.ellipsis),
          actions: [
            if (!compact && _tab != 0)
              TextButton.icon(
                onPressed: _busy ? null : () => _newTable(),
                icon: const Icon(Icons.add),
                label: Text(l.tablesAdd),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: FilledButton.icon(
                key: const Key('studio-save'),
                onPressed: _busy ? null : () => _save(),
                icon: const Icon(Icons.check),
                label: Text(l.studioSave),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: _busy,
            child: Padding(
              padding: EdgeInsets.all(compact ? 8 : 16),
              child: LayoutBuilder(
                builder: (context, b) {
                  final wide = b.maxWidth >= 850 && b.maxHeight >= 450;
                  return Column(
                    children: [
                      if (_busy) const LinearProgressIndicator(),
                      _tabs(wide),
                      const SizedBox(height: 12),
                      Expanded(
                        child: wide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(
                                    width: 330,
                                    child: Scrollbar(
                                      controller: _panel,
                                      child: SingleChildScrollView(
                                        controller: _panel,
                                        child: _inspector(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(child: _board()),
                                ],
                              )
                            : SingleChildScrollView(
                                controller: _panel,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      height:
                                          (b.maxWidth * _plan.h / _plan.w + 135)
                                              .clamp(330.0, 630.0),
                                      child: _board(),
                                    ),
                                    const SizedBox(height: 10),
                                    _inspector(),
                                  ],
                                ),
                              ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TableInput extends StatefulWidget {
  const _TableInput({
    required this.edit,
    required this.label,
    required this.seats,
  });
  final bool edit;
  final String label;
  final int? seats;
  @override
  State<_TableInput> createState() => _TableInputState();
}

class _TableInputState extends State<_TableInput> {
  final _form = GlobalKey<FormState>();
  late String _label = widget.label;
  late int? _seats = widget.seats;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.edit ? l.tablesEdit : l.tablesAdd),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: widget.label,
              decoration: InputDecoration(labelText: l.tablesFieldLabel),
              onSaved: (v) => _label = v!.trim(),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? l.tablesErrLabel : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: widget.seats?.toString() ?? '',
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l.tablesFieldSeats),
              validator: (v) {
                final text = v!.trim().replaceAllMapped(
                  RegExp('[٠-٩۰-۹]'),
                  (m) => (m[0]!.codeUnitAt(0) % 16).toString(),
                );
                _seats = int.tryParse(text);
                return text.isNotEmpty && (_seats ?? 0) < 1
                    ? l.tablesErrSeats
                    : null;
              },
            ),
            const SizedBox(height: 12),
            Text(
              l.studioTableNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.studioCancel),
        ),
        FilledButton(
          key: const Key('studio-create'),
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            _form.currentState!.save();
            Navigator.pop(context, (_label, _seats));
          },
          child: Text(widget.edit ? l.studioChange : l.studioAdd),
        ),
      ],
    );
  }
}
