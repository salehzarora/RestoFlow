part of '../dashboard_home_screen.dart';

/// A named "yesterday" is resolved independently in every branch's timezone.
/// Other presets provide the earliest start and latest end in the report.
/// Only an envelope of the expected length proves that *all* branch calendars
/// agree. A union one day wider cannot safely be sent as a single custom range.
AnalyticsWindow? previousOverviewWindow(
  AnalyticsWindow window,
  DashboardReport report,
) {
  if (window.presetRange == AnalyticsRange.today) {
    return const AnalyticsWindow.preset(AnalyticsRange.yesterday);
  }
  final start =
      window.startDay ?? DateTime.tryParse(report.rangeStartLabel ?? '');
  final end = window.endDay ?? DateTime.tryParse(report.rangeEndLabel ?? '');
  if (start == null || end == null) return null;
  final first = CustomAnalyticsWindow.normalizeDay(start);
  final last = CustomAnalyticsWindow.normalizeDay(end);
  if (CustomAnalyticsWindow.inclusiveDaysBetween(first, last) !=
      window.inclusiveDayCount) {
    return null;
  }
  final days = Duration(days: window.inclusiveDayCount);
  return CustomAnalyticsWindow.tryCreate(
    first.subtract(days),
    last.subtract(days),
  );
}

class _SalesGaugeCard extends StatelessWidget {
  const _SalesGaugeCard({
    required this.currentMinor,
    required this.priorMinor,
    required this.currencyCode,
    required this.window,
    this.noPreviousSales = false,
    this.onCurrent,
    this.onPrevious,
  });
  final int currentMinor;
  final int? priorMinor;
  final bool noPreviousSales;
  final String currencyCode;
  final AnalyticsWindow window;
  final VoidCallback? onCurrent;
  final VoidCallback? onPrevious;

  @override
  Widget build(BuildContext context) {
    final labels = AppLocalizations.of(context);
    final prior = priorMinor;
    // Derive both labels and scale bounds from integer minor-unit inputs. Only
    // dimensionless percentages enter the painter's floating-point geometry.
    final tenths = prior != null && prior > 0 && currentMinor >= 0
        ? (currentMinor * 1000 + prior ~/ 2) ~/ prior
        : null;
    final ceiling = tenths == null
        ? 200
        : math.max(200, ((tenths + 999) ~/ 1000) * 100);
    final unavailable = prior == 0 || noPreviousSales
        ? labels.overviewNoPreviousNet
        : labels.overviewComparisonUnavailable;
    final ratio = tenths == null ? null : _formatTenthsPercent(tenths);
    final caption = analyticsComparisonTitle(labels, window);
    Widget metric(String key, String label, int? value, VoidCallback? open) {
      final formatted = value == null
          ? '—'
          : MoneyFormatter.formatMinor(value, currencyCode);
      return InkWell(
        key: ValueKey(key),
        borderRadius: BorderRadius.circular(6),
        onTap: open,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                formatted,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      );
    }

    return OverviewSectionCard(
      key: const Key('overview-sales-gauge'),
      title: labels.overviewNetComparisonTitle,
      subtitle: caption,
      children: [
        Semantics(
          label: ratio == null
              ? unavailable
              : labels.overviewLabelValue(
                  labels.overviewPreviousNetShare,
                  ratio,
                ),
          button: onCurrent != null,
          excludeSemantics: true,
          onTap: onCurrent,
          child: InkWell(
            key: const Key('overview-gauge-dial'),
            onTap: onCurrent,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: _SalesGaugeDial(
                  tenths: tenths,
                  ceiling: ceiling,
                  value: ratio ?? '—',
                  caption: ratio == null
                      ? unavailable
                      : labels.overviewPreviousNetShare,
                ),
              ),
            ),
          ),
        ),
        const Divider(height: 9),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: metric(
                'overview-gauge-current',
                overviewWindowLabel(context, window),
                currentMinor,
                onCurrent,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: metric(
                'overview-gauge-previous',
                labels.overviewPreviousPeriod,
                prior,
                onPrevious,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _formatTenthsPercent(int tenths) {
  final whole = dashboardCount(tenths ~/ 10);
  final digit = tenths % 10;
  return digit == 0 ? '$whole%' : '$whole.$digit%';
}

class _SalesGaugeDial extends StatelessWidget {
  const _SalesGaugeDial({
    required this.tenths,
    required this.ceiling,
    required this.value,
    required this.caption,
  });
  final int? tenths;
  final int ceiling;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10,
      color: theme.colorScheme.onSurfaceVariant,
    );
    final refAngle = math.pi * (1 - 100 / ceiling);
    return SizedBox(
      width: 232,
      height: 134,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _GaugePainter(tenths, ceiling)),
          ),
          if (tenths != null) ...[
            Positioned(
              left: 116 + 99 * math.cos(refAngle) - 20,
              top: 100 - 99 * math.sin(refAngle) - 3,
              width: 40,
              height: 16,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _formatTenthsPercent(1000),
                  textDirection: TextDirection.ltr,
                  style: labelStyle,
                ),
              ),
            ),
            Positioned(
              left: 13,
              top: 107,
              width: 45,
              height: 17,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _formatTenthsPercent(0),
                  textDirection: TextDirection.ltr,
                  style: labelStyle,
                ),
              ),
            ),
            Positioned(
              right: 13,
              top: 107,
              width: 45,
              height: 17,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _formatTenthsPercent(ceiling * 10),
                  textDirection: TextDirection.ltr,
                  style: labelStyle,
                ),
              ),
            ),
          ],
          Positioned(
            top: 44,
            left: 45,
            right: 45,
            height: 39,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                key: const Key('overview-gauge-value'),
                textDirection: TextDirection.ltr,
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: const Color(0xff173e32),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Positioned(
            top: 83,
            left: 45,
            right: 45,
            height: 22,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(caption, style: theme.textTheme.labelSmall),
            ),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const _GaugePainter(this.tenths, this.ceiling);
  final int? tenths;
  final int ceiling;
  @override
  void paint(Canvas canvas, Size size) {
    const center = Offset(116, 100);
    const radius = 80.0;
    final arc = Rect.fromCircle(center: center, radius: radius);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..color = const Color(0xffe4ece6);
    canvas.drawArc(arc, math.pi, math.pi, false, pen);
    final value = tenths;
    if (value == null) return;
    final sweep = math.pi * value / (ceiling * 10);
    canvas.drawArc(
      arc,
      math.pi,
      sweep,
      false,
      pen..color = const Color(0xff167957),
    );
    final mark = math.pi * (1 + 100 / ceiling);
    final unit = Offset(math.cos(mark), math.sin(mark));
    canvas.drawLine(
      center + unit * 72,
      center + unit * 88,
      pen
        ..strokeWidth = 1.5
        ..color = const Color(0xff334e46),
    );
    final tip =
        center +
        Offset(math.cos(math.pi + sweep), math.sin(math.pi + sweep)) * radius;
    canvas.drawCircle(
      tip,
      4,
      pen
        ..style = PaintingStyle.fill
        ..color = Colors.white,
    );
    canvas.drawCircle(
      tip,
      4,
      pen
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xff146748),
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.tenths != tenths || old.ceiling != ceiling;
}

class _OverviewInsights extends StatelessWidget {
  const _OverviewInsights({
    required this.gauge,
    required this.payments,
    required this.branches,
    required this.time,
    required this.preferTime,
  });
  final Widget gauge;
  final Widget payments;
  final Widget? branches;
  final Widget? time;
  final bool preferTime;

  @override
  Widget build(BuildContext context) {
    final dist = branches == null && time == null
        ? null
        : _SalesDistribution(
            branches: branches,
            time: time,
            preferTime: preferTime,
          );
    final cards = <Widget>[gauge, payments, if (dist != null) dist];
    Widget equalColumns(List<Widget> children) => _AnalyticsColumns(
      direction: Directionality.of(context),
      flexes: List.filled(children.length, 1),
      children: children,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth >= 915 * scale && cards.length == 3) {
          return equalColumns(cards);
        }
        if (constraints.maxWidth >= 640 * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              equalColumns([gauge, payments]),
              if (dist != null) ...[const SizedBox(height: 12), dist],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, card) in cards.indexed) ...[
              if (i > 0) const SizedBox(height: 10),
              card,
            ],
          ],
        );
      },
    );
  }
}

class _SalesDistribution extends StatefulWidget {
  const _SalesDistribution({
    required this.branches,
    required this.time,
    required this.preferTime,
  });
  final bool preferTime;
  final Widget? branches;
  final Widget? time;
  @override
  State<_SalesDistribution> createState() => _SalesDistributionState();
}

class _SalesDistributionState extends State<_SalesDistribution> {
  bool? _byTime;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final showTime =
        widget.time != null &&
        ((_byTime ?? widget.preferTime) || widget.branches == null);
    if (widget.branches == null) return widget.time!;
    return OverviewSectionCard(
      key: const Key('overview-sales-distribution'),
      title: l10n.overviewDistributionTitle,
      children: [
        if (widget.time != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final t in [false, true])
                  ChoiceChip(
                    key: ValueKey(
                      t ? 'overview-by-time' : 'overview-by-branch',
                    ),
                    label: Text(
                      t ? l10n.overviewByTime : l10n.overviewByBranch,
                    ),
                    selected: showTime == t,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _byTime = t),
                  ),
              ],
            ),
          ),
        if (showTime) widget.time! else widget.branches!,
      ],
    );
  }
}

/// Hit test the shared donut's clockwise layout (including its 0.06 radian
/// separation). Keyboard and screen-reader users can activate the same tender
/// through its adjacent named legend button.
class _InteractivePaymentRing extends StatelessWidget {
  const _InteractivePaymentRing({
    required this.methods,
    required this.segments,
    required this.totalLabel,
    required this.summaryLabel,
    required this.onMethod,
    required this.onTotal,
  });
  final List<PaymentMethodAnalytics> methods;
  final List<RestoflowDonutSegment> segments;
  final String totalLabel;
  final String summaryLabel;
  final void Function(String method)? onMethod;
  final VoidCallback? onTotal;

  @override
  Widget build(BuildContext context) {
    const size = 126.0;
    const width = 17.0;
    const centerDiameter = size - width * 2;
    void hitSlice(TapUpDetails tap) {
      final delta = tap.localPosition - const Offset(size / 2, size / 2);
      if (delta.distance > size / 2 || delta.distance < centerDiameter / 2)
        return;
      final visible = methods.where((m) => m.amountMinor > 0).toList();
      final total = visible.fold<int>(0, (sum, m) => sum + m.amountMinor);
      if (total == 0) return;
      final gap = visible.length > 1 ? 0.06 : 0.0;
      final usable = 2 * math.pi - gap * visible.length;
      final theta = (delta.direction + math.pi / 2) % (2 * math.pi);
      var start = 0.0;
      for (final m in visible) {
        final end = start + usable * (m.amountMinor / total);
        if (theta >= start && theta <= end) {
          if (m.method.isNotEmpty) onMethod?.call(m.method);
          return;
        }
        start = end + gap;
      }
    }

    return SizedBox.square(
      key: const Key('overview-payment-ring'),
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          GestureDetector(
            excludeFromSemantics: true,
            onTapUp: onMethod == null ? null : hitSlice,
            behavior: HitTestBehavior.opaque,
            child: ExcludeSemantics(
              child: RestoflowDonutChart(
                size: size,
                ringWidth: width,
                segments: segments,
                centerLabel: totalLabel,
                centerSub: summaryLabel,
              ),
            ),
          ),
          ClipOval(
            child: Semantics(
              label: AppLocalizations.of(
                context,
              ).overviewLabelValue(summaryLabel, totalLabel),
              button: onTotal != null,
              child: InkResponse(
                key: const Key('overview-payment-total'),
                onTap: onTotal,
                highlightShape: BoxShape.circle,
                child: const SizedBox.square(dimension: centerDiameter),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
