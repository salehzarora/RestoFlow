import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_domain/restoflow_domain.dart' show StudioTable;

import '../data/demo_tables.dart';

/// Keep availability, links and active-order counts visible on the owner's
/// chosen material. The picker and move sheet still decide what can be tapped.
class PosStudioTableFace extends StatelessWidget {
  const PosStudioTableFace({
    super.key,
    required this.table,
    required this.style,
    required this.status,
    required this.selected,
    this.current = false,
  });

  final DemoTable table;
  final StudioTable style;
  final String status;
  final bool selected;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (tone, glyph) = switch (table.status) {
      TableStatusKind.available => (
        RestoflowTone.success,
        Icons.check_circle_outline,
      ),
      TableStatusKind.reserved => (
        RestoflowTone.info,
        Icons.event_seat_outlined,
      ),
      TableStatusKind.occupied => (
        RestoflowTone.warning,
        Icons.groups_outlined,
      ),
      TableStatusKind.blocked => (RestoflowTone.danger, Icons.block),
    };
    final colors = (current ? RestoflowTone.neutral : tone).styleOf(theme);
    final ink = selected ? theme.colorScheme.onPrimary : colors.onContainer;
    return StudioTableFace(
      style: style,
      depth3d: table.sectionPlan?.depth3d ?? true,
      label: table.label,
      seats: table.seats,
      status: status,
      fill: selected ? theme.colorScheme.primary : colors.container,
      ink: ink,
      selection: selected ? theme.colorScheme.primary : null,
      icon: Icon(
        selected || current
            ? Icons.check_circle
            : table.groupId != null
            ? Icons.link
            : glyph,
        size: 14,
        color: ink,
      ),
    );
  }
}
