import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart'
    show
        StudioObject,
        StudioWall,
        StudioPlan,
        StudioTable,
        floorElementRoomRect;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'studio_layout.dart';
import 'table_models.dart';
import 'table_status_visuals.dart';

/// Only import legacy coordinates on the first edit. Reopening a plan never
/// moves an existing table. A reassigned table waits in the placement list.
StudioPlan openStudioPlan(
  DashboardTableSection room,
  List<DashboardTable> rows,
  List<DashboardFloorElement> elements,
) {
  final saved = room.plan;
  const sizes = [
    (1330, 700),
    (1232, 770),
    (980, 980),
    (1612, 620),
    (828, 1150),
    (708, 1416),
  ];
  final (w, h) = sizes[(room.roomFramePreset?.index ?? -1) + 1];
  final styles = <String, StudioTable>{};
  for (final row in rows) {
    if (row.branchId != room.branchId || row.sectionId != room.id) continue;
    final placed = saved == null && row.isPlaced;
    styles[row.id] =
        saved?.tables[row.id] ??
        StudioTable(
          x: placed ? 83 + ((w - 166) * row.layoutX! / 10000).round() : 0,
          y: placed ? 83 + ((h - 166) * row.layoutY! / 10000).round() : 0,
          a: const [0, 1, 3, 2][row.visualPreset.index],
          m: row.visualMaterial?.index ?? 0,
        );
  }
  if (saved != null) return saved.copyWith(tables: styles);
  final props = <StudioObject>[];
  final walls = <StudioWall>[];
  for (final e in elements.where((e) => e.sectionId == room.id)) {
    final r = floorElementRoomRect(
      e.layoutX,
      e.layoutY,
      width: e.widthNorm,
      height: e.heightNorm,
      quarterTurns: e.orientationQuarterTurns,
    );
    final x = ((r.left + r.width / 2) * w / 10000).round().clamp(1, w);
    final y = ((r.top + r.height / 2) * h / 10000).round().clamp(1, h);
    final width = (r.width * w / 10000).round(),
        height = (r.height * h / 10000).round();
    if (e.kind == 'wall') {
      final v = height > width;
      walls.add(
        StudioWall(
          x: v ? x : x - width ~/ 2,
          y: v ? y - height ~/ 2 : y,
          v: v ? 1 : 0,
          l: (v ? height : width).clamp(30, 5000),
          t: (v ? width : height).clamp(6, 40),
        ),
      );
      continue;
    }
    final k = switch (e.kind) {
      'plant' => 9,
      'cashier' => 8,
      'door' => 11,
      'window' => 10,
      _ => 12,
    };
    props.add(
      StudioObject(
        k: k,
        x: x,
        y: y,
        z:
            (((e.orientationQuarterTurns.isEven ? width : height) * 100) /
                    StudioObject.sizes[k].$1)
                .round()
                .clamp(50, 160),
        rot: e.orientationQuarterTurns,
      ),
    );
  }
  return StudioLayout.fit(
    StudioPlan(
      w: w,
      h: h,
      floor: const [0, 4, 0, 5][room.floorPreset.index],
      objects: props,
      walls: walls,
      tables: styles,
    ),
  );
}

Widget dashboardStudioFace(
  BuildContext context,
  DashboardTable? table,
  StudioTable style,
  bool depth3d, {
  bool selected = false,
}) {
  if (table == null) return const SizedBox.shrink();
  final status = tableFloorVisual(context, table);
  final colors = status.tone.styleOf(Theme.of(context));
  return Tooltip(
    message: table.label + ' · ' + status.label,
    child: StudioTableFace(
      style: style,
      depth3d: depth3d,
      label: table.label,
      seats: table.seats,
      status: status.label,
      fill: colors.container,
      ink: colors.onContainer,
      icon: Icon(
        table.groupId != null ? Icons.link : status.icon,
        size: 14,
        color: colors.onContainer,
      ),
      selection: selected ? Theme.of(context).colorScheme.primary : null,
    ),
  );
}

class StudioSection extends StatelessWidget {
  const StudioSection({super.key, required this.room, required this.rows});
  final DashboardTableSection room;
  final List<DashboardTable> rows;
  @override
  Widget build(BuildContext context) {
    final plan = room.plan!;
    final waiting = rows.where((t) => plan.tables[t.id]?.parked ?? true);
    return Column(
      children: [
        StudioDeviceMap<DashboardTable>(
          plan: plan,
          tables: {
            for (final t in rows)
              if (t.branchId == room.branchId && t.sectionId == room.id)
                t.id: t,
          },
          tableBuilder: (table, style) =>
              dashboardStudioFace(context, table, style, plan.depth3d),
        ),
        if (waiting.isNotEmpty)
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(AppLocalizations.of(context).studioWaiting),
              for (final row in waiting) Chip(label: Text(row.label)),
            ],
          ),
      ],
    );
  }
}
