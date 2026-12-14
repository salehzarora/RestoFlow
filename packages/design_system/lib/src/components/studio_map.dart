import 'package:flutter/material.dart';
import 'package:restoflow_domain/restoflow_domain.dart'
    show StudioPlan, StudioRect, StudioTable;

import 'studio_art.dart';

/// Physical centimetres always run from the upper left, including in RTL.
/// Only the caller can supply an interactive table. Everything else is paint.
class StudioMap extends StatelessWidget {
  const StudioMap({super.key, required this.plan, required this.tableBuilder});

  final StudioPlan plan;
  final Widget Function(BuildContext, String, StudioTable) tableBuilder;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: plan.w / plan.h,
    child: LayoutBuilder(
      builder: (context, box) {
        final scale = box.maxWidth / plan.w;
        Widget at(StudioRect b, Widget child) => Positioned.fromRect(
          rect: Rect.fromLTRB(
            b.left * scale,
            b.top * scale,
            b.right * scale,
            b.bottom * scale,
          ),
          child: child,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              child: ExcludeSemantics(
                child: RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StudioGround(plan: plan),
                      for (final rug in const [true, false])
                        for (final obj in plan.objects)
                          if (!obj.parked && obj.rug == rug)
                            at(
                              obj.bounds,
                              StudioObjectArt(
                                object: obj,
                                depth3d: plan.depth3d,
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ),
            for (final entry in plan.tables.entries)
              if (!entry.value.parked)
                at(
                  entry.value.bounds,
                  tableBuilder(context, entry.key, entry.value),
                ),
          ],
        );
      },
    ),
  );
}

/// A scrollable projection for operational screens. Preserve the aspect
/// ratio, keep a usable target on wide floors and cap zoom on narrow ones.
/// [tables] contains only the live, visible rows of this section.
class StudioDeviceMap<T extends Object> extends StatelessWidget {
  const StudioDeviceMap({
    super.key,
    required this.plan,
    required this.tables,
    required this.tableBuilder,
  });

  final StudioPlan plan;
  final Map<String, T> tables;
  final Widget Function(T, StudioTable) tableBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // One table occupies 166 cm, so the smallest target is 91 logical px.
      final width = box.maxWidth.clamp(plan.w * .55, plan.w * 1.25);
      final map = SizedBox(
        width: width,
        child: StudioMap(
          plan: plan,
          tableBuilder: (_, id, style) {
            final table = tables[id];
            return table == null
                ? const SizedBox.shrink()
                : tableBuilder(table, style);
          },
        ),
      );
      if (width <= box.maxWidth) return Center(child: map);
      return _WideFloor(child: map);
    },
  );
}

/// Keep the cue to swipe visible even before the first drag. Multiple
/// sections on the same screen must never share a scrollbar controller.
class _WideFloor extends StatefulWidget {
  const _WideFloor({required this.child});

  final Widget child;

  @override
  State<_WideFloor> createState() => _WideFloorState();
}

class _WideFloorState extends State<_WideFloor> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _controller,
    thumbVisibility: true,
    trackVisibility: true,
    child: SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(bottom: 12),
      child: widget.child,
    ),
  );
}

/// Operational overlay for POS and kiosk. The surrounding app supplies its
/// own semantics, status, gesture handling and localized copy.
class StudioTableFace extends StatelessWidget {
  const StudioTableFace({
    super.key,
    required this.style,
    required this.depth3d,
    required this.label,
    required this.seats,
    required this.status,
    required this.fill,
    required this.ink,
    this.icon,
    this.selection,
  });

  final StudioTable style;
  final bool depth3d;
  final String label;
  final int? seats;
  final String status;
  final Color fill;
  final Color ink;
  final Widget? icon;
  final Color? selection;

  @override
  Widget build(BuildContext context) {
    final textColor = studioLabelColor(style);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: selection == null
            ? null
            : Border.all(color: selection!, width: 3),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FractionallySizedBox(
            alignment: Alignment.topCenter,
            widthFactor: .84,
            heightFactor: .84,
            child: Stack(
              fit: StackFit.expand,
              children: [
                StudioTableArt(
                  style: style,
                  seats: seats ?? 0,
                  depth3d: depth3d,
                  defaultChairColor: Theme.of(context).colorScheme.primary,
                ),
                FractionallySizedBox(
                  widthFactor: .61,
                  heightFactor: .34,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                        shadows: [
                          Shadow(
                            color: textColor.computeLuminance() < .5
                                ? Colors.white70
                                : Colors.black54,
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          FractionallySizedBox(
            alignment: Alignment.bottomCenter,
            heightFactor: .21,
            widthFactor: .96,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 4),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: DefaultTextStyle(
                    style: Theme.of(context).textTheme.labelMedium!.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w800,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[icon!, const SizedBox(width: 3)],
                        Text(status, maxLines: 1),
                        if ((seats ?? 0) > 0) ...[
                          const SizedBox(width: 6),
                          Icon(Icons.chair_outlined, size: 14, color: ink),
                          const SizedBox(width: 2),
                          Text('$seats'),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
