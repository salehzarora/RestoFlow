import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

Widget _tabs(String labels, int selected, ValueChanged<int> onTap) =>
    RestoflowSegmentedControl<int>(
      expand: true,
      selected: selected,
      onSelected: onTap,
      minSegmentHeight: 42,
      segments: [
        for (final (i, label) in labels.split('|').indexed)
          RestoflowSegment(value: i, label: label),
      ],
    );

/// The thumbnails use the same painter, colour and geometry as the room.
/// Let translated labels wrap rather than fixing the grid's aspect ratio.
class _Gallery extends StatelessWidget {
  const _Gallery(
    this.labels,
    this.preview,
    this.onTap, {
    this.options,
    this.selected,
    this.columns = 3,
    this.add = false,
  });
  final List<String> labels;
  final Widget Function(int) preview;
  final ValueChanged<int> onTap;
  final List<int>? options;
  final int? selected;
  final int columns;
  final bool add;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context), scheme = theme.colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final count = (box.maxWidth / 80).floor().clamp(1, columns);
        final width = (box.maxWidth - (count - 1) * 6) / count;
        Widget item(int i) {
          final active = i == selected;
          return SizedBox(
            key: add ? ValueKey('studio-fixture-$i') : null,
            width: width,
            child: Semantics(
              button: true,
              selected: add ? null : active,
              child: Material(
                color: active
                    ? scheme.primary.withValues(alpha: .10)
                    : scheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: active ? scheme.primary : scheme.outlineVariant,
                    width: active ? 1.8 : 1,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 7),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ExcludeSemantics(child: preview(i)),
                            ),
                            if (add || active)
                              Align(
                                alignment: AlignmentDirectional.topEnd,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: scheme.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    add ? Icons.add : Icons.check_circle,
                                    size: 16,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          labels[i],
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: active ? scheme.primary : scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final i in options ?? List.generate(labels.length, (i) => i))
              item(i),
          ],
        );
      },
    );
  }
}

class StudioFloors extends StatelessWidget {
  const StudioFloors({super.key, required this.plan, required this.onChange});
  final StudioPlan plan;
  final ValueChanged<int> onChange;
  @override
  Widget build(BuildContext context) => _Gallery(
    AppLocalizations.of(context).studioFloors.split('|'),
    (i) => ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: StudioGround(plan: StudioPlan(w: 485, h: 285, floor: i)),
    ),
    onChange,
    selected: plan.floor,
  );
}

class StudioFinish extends StatefulWidget {
  const StudioFinish({
    super.key,
    required this.style,
    required this.seats,
    required this.onChange,
  });
  final StudioTable style;
  final int seats;
  final ValueChanged<StudioTable> onChange;
  @override
  State<StudioFinish> createState() => _FinishState();
}

const _upholstery = [
  0x16836e,
  0x718045,
  0x2f4e7b,
  0x498ac2,
  0x259ea5,
  0x962f52,
  0xd47993,
  0xbd5a38,
  0xcb8630,
  0xc9ad83,
  0x805039,
  0x434644,
];
const _surfaces = [
  0xffedc8,
  0x89583d,
  0xe9d8c1,
  0xb4733d,
  0xf2f6f9,
  0xcfdbd9,
  0xe9eaed,
  0x23242d,
  0xbabbb6,
  0xeec174,
  0xb8c3cc,
  0x23473b,
];

class _FinishState extends State<StudioFinish> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), style = widget.style;
    final chair = tab == 1;
    Widget preview(StudioTable item, int seats) => StudioTableArt(
      style: item,
      seats: seats,
      depth3d: true,
      defaultChairColor: const Color(0xff16836e),
    );
    final gallery = switch (tab) {
      0 => _Gallery(
        l.studioShapes.split('|'),
        (i) => preview(
          style.copyWith(a: i, rot: 0),
          i == style.a ? widget.seats : const [4, 4, 4, 2, 4, 6, 8, 4, 5][i],
        ),
        (i) => widget.onChange(style.copyWith(a: i)),
        selected: style.a,
      ),
      1 => _Gallery(
        l.studioChairs.split('|'),
        (i) => preview(style.copyWith(a: 0, rot: 0, chair: i), 4),
        (i) => widget.onChange(style.copyWith(chair: i)),
        selected: style.chair,
        columns: 2,
      ),
      _ => _Gallery(
        l.studioMaterials.split('|'),
        (i) => preview(style.copyWith(a: 2, rot: 0, m: i, tint: 0), 4),
        (i) => widget.onChange(style.copyWith(m: i, tint: 0)),
        selected: style.tint == 0 ? style.m : null,
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tabs(l.studioTools, tab, (i) => setState(() => tab = i)),
        const SizedBox(height: 10),
        gallery,
        if (tab != 0)
          _Swatches(
            palette: chair ? _upholstery : _surfaces,
            value: chair ? style.leather : style.tint,
            onChange: (value) => widget.onChange(
              chair
                  ? style.copyWith(leather: value)
                  : style.copyWith(tint: value),
            ),
          ),
      ],
    );
  }
}

String _hex(int rgb) =>
    '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.palette,
    required this.value,
    required this.onChange,
  });
  final List<int> palette;
  final int value;
  final ValueChanged<int> onChange;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context),
        scheme = Theme.of(context).colorScheme;
    Widget swatch(int rgb) {
      final fill = Color(0xff000000 | rgb);
      return Semantics(
        selected: value == rgb,
        child: IconButton(
          tooltip: _hex(rgb),
          constraints: const BoxConstraints.tightFor(width: 40, height: 40),
          padding: const EdgeInsets.all(4),
          icon: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: SizedBox.square(
              dimension: 30,
              child: value == rgb
                  ? Icon(
                      Icons.check,
                      size: 18,
                      color: fill.computeLuminance() > .179
                          ? Colors.black
                          : Colors.white,
                    )
                  : null,
            ),
          ),
          onPressed: () => onChange(rgb),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                l.posColorPickerQuickColors,
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ),
            Flexible(
              child: TextButton.icon(
                onPressed: () => onChange(0),
                icon: value == 0 ? const Icon(Icons.check, size: 16) : null,
                label: Text(l.studioAuto),
              ),
            ),
          ],
        ),
        Wrap(
          alignment: WrapAlignment.spaceEvenly,
          children: [for (final rgb in palette) swatch(rgb)],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final result = await showDialog<int>(
              context: context,
              builder: (_) => _ColourDialog(value == 0 ? palette.first : value),
            );
            if (context.mounted && result != null) onChange(result);
          },
          icon: value == 0
              ? const Icon(Icons.colorize_outlined)
              : CircleAvatar(
                  radius: 11,
                  backgroundColor: Color(0xff000000 | value),
                ),
          label: Text(l.studioCustom),
        ),
      ],
    );
  }
}

class _ColourDialog extends StatefulWidget {
  const _ColourDialog(this.initial);
  final int initial;
  @override
  State<_ColourDialog> createState() => _ColourState();
}

class _ColourState extends State<_ColourDialog> {
  late HSVColor color = HSVColor.fromColor(Color(0xff000000 | widget.initial));
  late final field = TextEditingController(text: _hex(widget.initial));
  bool valid = true;
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  void paint(HSVColor next) => setState(() {
    color = next;
    valid = true;
    field.text = _hex(color.toColor().toARGB32() & 0xffffff);
  });
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final hue = color.withSaturation(1).withValue(1).toColor();
    return AlertDialog(
      scrollable: true,
      title: Text(l.studioCustom),
      content: SizedBox(
        width: 290,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              label: l.posColorPickerField,
              child: SizedBox(
                height: 145,
                child: LayoutBuilder(
                  builder: (context, box) {
                    void choose(Offset p) => paint(
                      color
                          .withSaturation((p.dx / box.maxWidth).clamp(0, 1))
                          .withValue(1 - (p.dy / box.maxHeight).clamp(0, 1)),
                    );
                    return GestureDetector(
                      onTapDown: (d) => choose(d.localPosition),
                      onPanUpdate: (d) => choose(d.localPosition),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Colors.white, hue]),
                        ),
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, Colors.black],
                            ),
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: color.saturation * box.maxWidth - 7,
                                top: (1 - color.value) * box.maxHeight - 7,
                                child: Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Colors.black54,
                                        blurRadius: 3,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 6),
            Semantics(
              label: l.posColorPickerHue,
              child: Slider(
                value: color.hue,
                max: 360,
                activeColor: hue,
                onChanged: (v) => paint(color.withHue(v)),
              ),
            ),
            TextField(
              textDirection: TextDirection.ltr,
              controller: field,
              decoration: InputDecoration(
                hintText: l.posDeviceThemeCustomHexHint,
                errorText: valid ? null : l.posDeviceThemeCustomInvalidHex,
                prefixIcon: Icon(Icons.circle, color: color.toColor()),
              ),
              onChanged: (text) => setState(() {
                valid = RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(text);
                if (valid)
                  color = HSVColor.fromColor(
                    Color(
                      0xff000000 |
                          int.parse(text.replaceFirst('#', ''), radix: 16),
                    ),
                  );
              }),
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
          // RGB zero is reserved by the wire format for automatic colour.
          onPressed: valid
              ? () => Navigator.pop(
                  context,
                  math.max(1, color.toColor().toARGB32() & 0xffffff),
                )
              : null,
          child: Text(l.studioChange),
        ),
      ],
    );
  }
}

const _groups = [
  [18, 19, 20, 8, 21, 22, 29, 3],
  [15, 16, 17, 2],
  [0, 30, 23, 24, 1, 12],
  [4, 25, 26, 27],
  [9, 6, 28, 13, 5, 14],
];

class StudioFixtures extends StatefulWidget {
  const StudioFixtures({
    super.key,
    required this.plan,
    required this.lighting,
    required this.selected,
    required this.onAdd,
    required this.onChange,
  });
  final StudioPlan plan;
  final bool lighting;
  final StudioObject? selected;
  final ValueChanged<int> onAdd;
  final ValueChanged<StudioObject> onChange;
  @override
  State<StudioFixtures> createState() => _FixturesState();
}

class _FixturesState extends State<StudioFixtures> {
  int group = 0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final names = l.studioObjects.split('|'),
        categories = l.studioGroups.split('|'),
        tools = l.studioLighting.split('|');
    final e = widget.selected;
    final change = widget.onChange;
    final options = widget.lighting ? const [11, 10, 7] : _groups[group];
    Widget preview(int i) {
      final o = StudioObject(k: i, label: i == 14 ? names[i] : '');
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: FittedBox(
          child: SizedBox(
            width: o.width,
            height: o.height,
            child: StudioObjectArt(object: o, depth3d: true),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.lighting) ...[
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final (i, title) in categories.indexed)
                ChoiceChip(
                  label: Text(title),
                  selected: i == group,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => group = i),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        _Gallery(names, preview, widget.onAdd, options: options, add: true),
        if (e != null && widget.lighting == (e.opening || e.k == 7)) ...[
          const Divider(height: 24),
          Text(names[e.k], style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          _Tuning(tools[4], e.z, 50, 160, '%', (v) => change(e.copyWith(z: v))),
          if (e.k == 14)
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined),
              label: Text(e.label.isEmpty ? l.studioItem : e.label),
              onPressed: () async {
                final label = await showDialog<String>(
                  context: context,
                  builder: (_) => _SignDialog(e.label),
                );
                if (mounted && label != null) change(e.copyWith(label: label));
              },
            ),
          if (e.opening)
            _WallPicker(plan: widget.plan, object: e, onChange: change),
          if (e.k == 7 || e.k == 10) ...[
            const SizedBox(height: 4),
            _tabs(l.studioTones, e.tone, (i) => change(e.copyWith(tone: i))),
            const SizedBox(height: 8),
            _Tuning(
              tools[0],
              e.power,
              0,
              100,
              '%',
              (v) => change(e.copyWith(power: v)),
            ),
            _Tuning(
              tools[1],
              e.angle,
              -50,
              50,
              '°',
              (v) => change(e.copyWith(angle: v)),
            ),
            _Tuning(
              tools[2],
              e.reach,
              80,
              480,
              ' ${l.studioCm}',
              (v) => change(e.copyWith(reach: v)),
            ),
          ],
        ],
      ],
    );
  }
}

class _SignDialog extends StatefulWidget {
  const _SignDialog(this.initial);
  final String initial;
  @override
  State<_SignDialog> createState() => _SignState();
}

class _SignState extends State<_SignDialog> {
  late String label = widget.initial;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.studioItem),
      scrollable: true,
      content: TextFormField(
        autofocus: true,
        initialValue: label,
        // The shared decoder counts code points, not UTF-16 code units.
        inputFormatters: [
          FilteringTextInputFormatter.deny(RegExp(r'[\x00-\x1f\x7f]')),
          TextInputFormatter.withFunction(
            (oldText, newText) =>
                newText.text.runes.length <= 12 ? newText : oldText,
          ),
        ],
        decoration: InputDecoration(counterText: '${label.runes.length}/12'),
        onChanged: (v) => setState(() => label = v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.studioCancel),
        ),
        FilledButton(
          onPressed: label.trim().isEmpty
              ? null
              : () => Navigator.pop(context, label.trim()),
          child: Text(l.studioChange),
        ),
      ],
    );
  }
}

class _Tuning extends StatelessWidget {
  const _Tuning(
    this.name,
    this.value,
    this.min,
    this.max,
    this.unit,
    this.onChange,
  );
  final String name, unit;
  final int value, min, max;
  final ValueChanged<int> onChange;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(
            child: Text(name, style: Theme.of(context).textTheme.labelLarge),
          ),
          Text(
            '$value$unit',
            textDirection: TextDirection.ltr,
            style: TextStyle(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      Semantics(
        label: name,
        child: Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          semanticFormatterCallback: (v) => '${v.round()}$unit',
          onChanged: (v) {
            if (value != v.round()) onChange(v.round());
          },
        ),
      ),
    ],
  );
}

/// Clockwise edge numbering follows StudioPlan.points in every locale.
/// Position is expressed over the usable distance between the two corners.
class _WallPicker extends StatelessWidget {
  const _WallPicker({
    required this.plan,
    required this.object,
    required this.onChange,
  });
  final StudioPlan plan;
  final StudioObject object;
  final ValueChanged<StudioObject> onChange;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final points = plan.points;
    final edges = [
      for (var i = 0; i < points.length; i++)
        _Edge(points[i], points[(i + 1) % points.length], object),
    ];
    int? index;
    int? distance;
    for (final (i, edge) in edges.indexed) {
      if (!edge.fits) continue;
      final q = edge.at(edge.offset);
      final dx = q.x - object.x, dy = q.y - object.y, d = dx * dx + dy * dy;
      if (distance == null ||
          d < distance ||
          (d == distance && q.rot == object.rot)) {
        index = i;
        distance = d;
      }
    }
    if (index == null) return Text(l.studioOutside);
    final active = edges[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButton<int>(
          value: index,
          isExpanded: true,
          items: [
            for (final (i, edge) in edges.indexed)
              DropdownMenuItem(
                value: i,
                enabled: edge.fits,
                child: Text(
                  '${l.studioWall} ${i + 1} · ${dashboardCount(edge.length)} ${l.studioCm}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (i) {
            if (i != null) onChange(edges[i].at(edges[i].travel ~/ 2));
          },
        ),
        if (active.travel > 0)
          _Tuning(
            l.studioLighting.split('|')[3],
            (active.offset * 100 / active.travel).round(),
            0,
            100,
            '%',
            (percent) =>
                onChange(active.at((active.travel * percent / 100).round())),
          ),
      ],
    );
  }
}

class _Edge {
  _Edge(this.start, this.end, this.object);
  final StudioPoint start, end;
  final StudioObject object;
  late final dx = (end.x - start.x).sign, dy = (end.y - start.y).sign;
  late final length = (end.x - start.x).abs() + (end.y - start.y).abs();
  late final trim = ((object.rot.isEven ? object.width : object.height) / 2)
      .ceil();
  late final inset = ((object.rot.isEven ? object.height : object.width) / 2)
      .ceil();
  late final travel = length - 2 * trim;
  bool get fits => travel >= 0;
  int get offset =>
      ((object.x - start.x) * dx + (object.y - start.y) * dy - trim).clamp(
        0,
        travel,
      );
  StudioObject at(int value) => object.copyWith(
    x: start.x + dx * (trim + value) - dy * inset,
    y: start.y + dy * (trim + value) + dx * inset,
    rot: dx == 1
        ? 0
        : dy == 1
        ? 1
        : dx == -1
        ? 2
        : 3,
  );
}
