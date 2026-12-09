import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';

import 'overview_visuals.dart';

class FlatOverviewDelta extends RestoflowMetricDelta {
  const FlatOverviewDelta(String label) : super(label: label, positive: true);
}

/// Local rendering of the established presentation-only metric contract.
/// Values, deltas and callbacks remain supplied by the existing callers.
class OverviewMetricCard extends RestoflowMetricCard {
  const OverviewMetricCard({
    required super.label,
    required super.value,
    super.caption,
    super.icon,
    super.tone,
    super.delta,
    super.onTap,
    super.style = RestoflowMetricCardStyle.kpi,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final compact = OverviewVisuals.compactPhone(context);
    final palette = _metricPalette(icon, tone, theme);
    final change = delta;
    final changeColor = change == null
        ? null
        : (change is FlatOverviewDelta
                  ? RestoflowTone.neutral
                  : change.positive
                  ? RestoflowTone.success
                  : RestoflowTone.danger)
              .styleOf(theme)
              .accent;
    return _MetricSurface(
      onTap: onTap,
      palette: palette,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: style == RestoflowMetricCardStyle.kpi
              ? (compact ? 104 : 120)
              : 0,
        ),
        child: Padding(
          padding: EdgeInsets.all(
            OverviewVisuals.metricContentPadding(context),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: const Color(0xFF3E554D),
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: compact ? 28 : 36,
                      height: compact ? 28 : 36,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.topStart,
                          end: AlignmentDirectional.bottomEnd,
                          colors: [
                            palette.iconBackground,
                            Color.alphaBlend(
                              palette.accent.withValues(alpha: 0.08),
                              palette.iconBackground,
                            ),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: palette.accent.withValues(alpha: 0.12),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: palette.accent.withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Icon(
                        icon,
                        size: compact ? 20 : 21,
                        color: palette.accent,
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: compact ? 2 : 3),
              // The full formatted value may grow; never shrink or ellipsise it.
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontSize: 26,
                  height: 1.12,
                  fontWeight: FontWeight.w800,
                  color: OverviewVisuals.ink,
                ),
              ),
              if (change != null || caption != null)
                Container(
                  margin: EdgeInsets.only(top: compact ? 4 : 6),
                  padding: EdgeInsets.only(top: compact ? 3 : 5),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: palette.accent.withValues(alpha: 0.13),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (change != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              change is FlatOverviewDelta
                                  ? Icons.remove
                                  : change.positive
                                  ? Icons.arrow_upward
                                  : Icons.arrow_downward,
                              size: 14,
                              color: changeColor,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                change.label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: changeColor,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (caption != null) ...[
                        if (change != null) const SizedBox(height: 4),
                        Text(
                          caption!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.2,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _MetricPalette = ({Color accent, Color surface, Color iconBackground});

/// Existing metric icons identify the visual families; semantic deltas keep
/// their supplied success/danger meaning independently of these accents.
_MetricPalette _metricPalette(
  IconData? icon,
  RestoflowTone? tone,
  ThemeData theme,
) {
  if (icon == Icons.trending_up) {
    return (
      accent: const Color(0xFF7C3AED),
      surface: const Color(0xFFF8F3FF),
      iconBackground: const Color(0xFFEBDDFF),
    );
  }
  if (icon == Icons.receipt_long_outlined) {
    return (
      accent: const Color(0xFF2563EB),
      surface: const Color(0xFFF0F6FF),
      iconBackground: const Color(0xFFD9E9FF),
    );
  }
  if (icon == Icons.task_alt) {
    return (
      accent: const Color(0xFF15803D),
      surface: const Color(0xFFF0FAF2),
      iconBackground: const Color(0xFFD7F3DC),
    );
  }
  if (icon == Icons.point_of_sale_outlined ||
      icon == Icons.payments_outlined ||
      icon == Icons.account_balance_wallet_outlined) {
    return (
      accent: const Color(0xFF00815E),
      surface: icon == Icons.payments_outlined
          ? const Color(0xFFE7F8EF)
          : const Color(0xFFF0FCF6),
      iconBackground: const Color(0xFFC6F2DE),
    );
  }
  final semantic = tone?.styleOf(theme);
  return (
    accent: semantic?.accent ?? OverviewVisuals.deep,
    surface: OverviewVisuals.paleMint,
    iconBackground: semantic?.container ?? OverviewVisuals.softMint,
  );
}

class _MetricSurface extends StatefulWidget {
  const _MetricSurface({
    required this.child,
    required this.palette,
    this.onTap,
  });
  final Widget child;
  final _MetricPalette palette;
  final VoidCallback? onTap;

  @override
  State<_MetricSurface> createState() => _MetricSurfaceState();
}

class _MetricSurfaceState extends State<_MetricSurface> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1.5,
    shadowColor: widget.palette.accent.withValues(alpha: 0.16),
    shape: RoundedRectangleBorder(
      borderRadius: OverviewVisuals.radius,
      side: BorderSide(color: widget.palette.accent.withValues(alpha: 0.15)),
    ),
    child: Ink(
      decoration: BoxDecoration(
        borderRadius: OverviewVisuals.radius,
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Colors.white,
            Color.alphaBlend(
              widget.palette.surface.withValues(alpha: 0.45),
              Colors.white,
            ),
            widget.palette.surface,
          ],
          stops: const [0, 0.5, 1],
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 18,
            bottom: 18,
            width: 3,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.palette.accent.withValues(alpha: 0.68),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          widget.onTap == null
              ? widget.child
              : Container(
                  foregroundDecoration: BoxDecoration(
                    borderRadius: OverviewVisuals.radius,
                    border: _focused
                        ? Border.all(color: OverviewVisuals.deep, width: 2)
                        : null,
                  ),
                  child: InkWell(
                    borderRadius: OverviewVisuals.radius,
                    onTap: widget.onTap,
                    onFocusChange: (value) => setState(() => _focused = value),
                    child: widget.child,
                  ),
                ),
        ],
      ),
    ),
  );
}

/// One of the four summary figures above the report. A related figure (gross
/// sales or average ticket) has its own tap and accessibility action.
class OverviewHeadlineCard extends OverviewMetricCard {
  const OverviewHeadlineCard({
    required super.label,
    required super.value,
    required super.icon,
    this.featured = false,
    this.related,
    super.caption,
    super.delta,
    super.onTap,
    super.key,
  });

  final bool featured;
  final OverviewRelatedMetric? related;

  static double inset(BuildContext context) =>
      OverviewVisuals.isPhone(context) ? 12 : 17;

  static TextStyle valueStyle(BuildContext context) =>
      Theme.of(context).textTheme.headlineMedium!.copyWith(
        fontSize: OverviewVisuals.isPhone(context) ? 33 : 40,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.7,
        height: 1.09,
      );

  @override
  Widget build(BuildContext context) {
    const evergreen = Color(0xff0c513f);
    const ink = Color(0xff152f30);
    final theme = Theme.of(context);
    final foreground = featured ? Colors.white : ink;
    final muted = featured ? const Color(0xffd6ecdd) : const Color(0xff435f56);
    final compact = OverviewVisuals.isPhone(context);
    final gap = inset(context);
    final smallStyle = theme.textTheme.bodySmall!.copyWith(
      fontSize: 12,
      color: muted,
      height: 1.3,
    );
    final trend = delta;
    final lineColor = featured
        ? const Color(0xffdceddd)
        : trend is FlatOverviewDelta
        ? muted
        : trend?.positive == true
        ? const Color(0xff216b50)
        : const Color(0xff854b36);

    return Material(
      color: featured ? evergreen : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(compact ? 12 : 16),
        side: BorderSide(color: featured ? evergreen : const Color(0xffd9e2dc)),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: featured ? _HeadlineRings(Directionality.of(context)) : null,
        // The surrounding surface also handles taps on the card padding. The
        // primary and related figures have sibling keyboard/semantics targets.
        child: GestureDetector(
          onTap: onTap,
          excludeFromSemantics: true,
          behavior: HitTestBehavior.opaque,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 122 : 150),
            child: Padding(
              padding: EdgeInsets.fromLTRB(gap, compact ? 11 : 15, gap, 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    container: true,
                    button: onTap == null ? null : true,
                    child: InkWell(
                      onTap: onTap,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (!compact && icon != null) ...[
                                Icon(icon, size: 17, color: muted),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  label,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: foreground,
                                    fontSize: compact ? 13 : 14,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              if (onTap != null) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.chevron_right,
                                  size: 17,
                                  color: muted,
                                ),
                              ],
                            ],
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: compact ? 5 : 9,
                            ),
                            child: Text(
                              value,
                              style: valueStyle(
                                context,
                              ).copyWith(color: foreground),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  DefaultTextStyle(
                    style: smallStyle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ?related,
                        if (caption case final text?) Text(text),
                        if (trend != null)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                trend is FlatOverviewDelta
                                    ? Icons.remove
                                    : trend.positive
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                size: 14,
                                color: lineColor,
                              ),
                              const SizedBox(width: 3),
                              Flexible(
                                child: Text(
                                  trend.label,
                                  style: smallStyle.copyWith(color: lineColor),
                                ),
                              ),
                            ],
                          ),
                      ],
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
}

/// A named, independently selectable secondary value inside a headline card.
class OverviewRelatedMetric extends OverviewMetricCard {
  const OverviewRelatedMetric({
    required super.label,
    required super.value,
    super.onTap,
    super.delta,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style;
    final change = delta;
    final content = Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(label, style: style),
        Text(
          value,
          style: style.copyWith(
            fontWeight: FontWeight.w700,
            decoration: onTap == null ? null : TextDecoration.underline,
            decorationColor: style.color,
          ),
        ),
        if (change != null)
          Icon(
            change is FlatOverviewDelta
                ? Icons.remove
                : change.positive
                ? Icons.arrow_upward
                : Icons.arrow_downward,
            size: 13,
            color: style.color,
          ),
      ],
    );
    final button = Semantics(
      container: true,
      button: onTap == null ? null : true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: OverviewVisuals.isPhone(context) ? 44 : 32,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: content,
          ),
        ),
      ),
    );
    return change == null
        ? button
        : Tooltip(message: change.label, child: button);
  }
}

class _HeadlineRings extends CustomPainter {
  const _HeadlineRings(this.direction);

  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      direction == TextDirection.ltr ? size.width + 10 : -10,
      -49,
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = const Color(0x1622b37d);
    for (final radius in [63.0, 81.0, 99.0]) {
      canvas.drawCircle(center, radius, ring);
    }
  }

  @override
  bool shouldRepaint(_HeadlineRings oldDelegate) =>
      oldDelegate.direction != direction;
}
