import 'package:flutter/material.dart';
import 'package:restoflow_currency/restoflow_currency.dart';

import '../data/operations.dart';
import 'hub_widgets.dart';
import 'operations_page.dart';

class Pulse extends StatelessWidget {
  const Pulse(this.data, this.navigate, {super.key});
  final Operations data;
  final Navigate navigate;

  @override
  Widget build(BuildContext c) {
    int activity(DeviceActivity state) =>
        data.devices.where((d) => d.device.activity(data.asOf) == state).length;
    final active = data.restaurants.where((r) => r.active).length;
    final joined = data.restaurants
        .where((r) => r.newThisMonth(data.asOf))
        .length;
    final recent = activity(DeviceActivity.recent);
    final stale = activity(DeviceActivity.stale);
    final attention = data.alerts.map((a) => a.restaurant.id).toSet().length;
    final items = [
      _Metric(
        c.restaurantsTitle,
        data.restaurants.length,
        c.tr('منها $active فعّالة', 'מהן $active פעילות', '$active active'),
        Icons.storefront,
        () => navigate(ConsoleSection.restaurants),
        featured: true,
      ),
      _Metric(
        filterName(c, HubFilter.added),
        joined,
        c.tr('حسب تاريخ التسجيل', 'לפי תאריך ההרשמה', 'By registration date'),
        Icons.add_business_outlined,
        () => navigate(ConsoleSection.restaurants, filter: HubFilter.added),
      ),
      _Metric(
        c.devicesTitle,
        data.devices.length,
        c.tr(
          '$recent حديثة النشاط · $stale غائبة منذ يوم',
          '$recent פעילות לאחרונה · $stale ללא פעילות יום',
          '$recent recent · $stale inactive for 24h',
        ),
        Icons.devices,
        () => navigate(ConsoleSection.devices),
      ),
      _Metric(
        c.alertsTitle,
        data.alerts.length,
        c.tr(
          'للمتابعة في $attention مطاعم',
          '$attention מסעדות למעקב',
          '$attention restaurants to check',
        ),
        Icons.notifications_active_outlined,
        () => navigate(ConsoleSection.alerts),
        tone: data.alerts.isEmpty ? pine : amber,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 870
                ? 4
                : box.maxWidth >= 310
                ? 2
                : 1;
            final width = (box.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final item in items) SizedBox(width: width, child: item),
              ],
            );
          },
        ),
        gap,
        HubSplit(
          _ActivityChart(data, navigate),
          HubPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HubHeading(
                  c.review,
                  icon: Icons.notifications_none_rounded,
                  trailing: TextButton(
                    onPressed: () => navigate(ConsoleSection.alerts),
                    child: Text(c.tr('عرض الكل', 'הצגת הכל', 'View all')),
                  ),
                ),
                if (data.alerts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      c.tr(
                        'لا توجد تنبيهات حاليًا',
                        'אין התראות כרגע',
                        'No current alerts',
                      ),
                    ),
                  ),
                for (final a in data.alerts.take(3)) ...[
                  const Divider(height: 1, color: divider),
                  AlertTile(data, a),
                ],
              ],
            ),
          ),
        ),
        smallGap,
        Wrap(
          spacing: 10,
          runSpacing: 6,
          children: [
            for (final (count, filter) in [
              (recent, HubFilter.recent),
              (stale, HubFilter.stale),
            ])
              ActionChip(
                label: Text(
                  [filterName(c, filter), grouped(count)].join('  ·  '),
                ),
                onPressed: () =>
                    navigate(ConsoleSection.devices, filter: filter),
              ),
          ],
        ),
        smallGap,
        Text(
          '${c.deviceHint}   ·   \u2066${stamp(data.asOf)}\u2069',
          style: const TextStyle(color: steel, fontSize: 12),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(
    this.label,
    this.value,
    this.hint,
    this.icon,
    this.action, {
    this.featured = false,
    this.tone = pine,
  });
  final String label, hint;
  final IconData icon;
  final int value;
  final bool featured;
  final Color tone;
  final VoidCallback action;
  @override
  Widget build(BuildContext context) {
    final text = featured ? Colors.white : ink;
    return HubPanel(
      color: featured ? const Color(0xff075744) : Colors.white,
      padding: 0,
      child: InkWell(
        onTap: action,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: featured ? const Color(0xff97f2c7) : tone,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        color: text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 17,
                    color: featured ? Colors.white70 : steel,
                  ),
                ],
              ),
              smallGap,
              Text(
                grouped(value),
                style: TextStyle(
                  fontSize: 34,
                  height: 1.23,
                  fontWeight: FontWeight.w800,
                  color: featured ? Colors.white : tone,
                ),
              ),
              smallGap,
              Text(
                hint,
                style: TextStyle(
                  fontSize: 12,
                  color: featured ? const Color(0xffceefdf) : steel,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityChart extends StatefulWidget {
  const _ActivityChart(this.data, this.navigate);
  final Operations data;
  final Navigate navigate;
  @override
  State<_ActivityChart> createState() => _ActivityChartState();
}

class _ActivityChartState extends State<_ActivityChart> {
  bool growth = false;
  int? selected;
  @override
  Widget build(BuildContext c) {
    final data = widget.data;
    final sales = <String, int>{};
    for (final r in data.restaurants) {
      sales.update(r.currency, (n) => n + r.revenue, ifAbsent: () => r.revenue);
    }
    final months = List.generate(
      6,
      (i) => DateTime.utc(data.asOf.year, data.asOf.month - 5 + i),
    );
    final values = growth
        ? [
            for (final m in months)
              data.restaurants
                  .where(
                    (r) =>
                        r.created.year == m.year && r.created.month == m.month,
                  )
                  .length,
          ]
        : data.daily;
    final peak = values.fold<int>(1, (a, b) => a > b ? a : b);
    final count = values.fold<int>(0, (a, b) => a + b);
    final index = selected != null && selected! < values.length
        ? selected
        : null;
    String name(int i) => growth
        ? shortDate(months[i]).substring(0, 7)
        : i == values.length - 1
        ? c.tr('اليوم', 'היום', 'Today')
        : c.tr(
            values.length == 7 && i == 0
                ? 'قبل 6 أيام'
                : 'قبل ${values.length - i - 1} يومًا',
            'לפני ${values.length - i - 1} ימים',
            '${values.length - i - 1}d ago',
          );
    final label = index == null
        ? c.tr('المجموع', 'סך הכל', 'Total')
        : name(index);
    final value = index == null ? count : values[index];
    return HubPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final mode in [false, true])
                ChoiceChip(
                  selected: mode == growth,
                  showCheckmark: false,
                  onSelected: (_) => setState(() {
                    growth = mode;
                    selected = null;
                  }),
                  label: Text(
                    mode
                        ? c.tr(
                            'تسجيل المطاعم',
                            'הרשמת מסעדות',
                            'New restaurants',
                          )
                        : c.orders,
                  ),
                ),
            ],
          ),
          smallGap,
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () => widget.navigate(
                  ConsoleSection.restaurants,
                  filter: growth ? HubFilter.all : HubFilter.orders,
                ),
                icon: const Icon(Icons.insights),
                label: Text(
                  '$label  ·  ${grouped(value)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                    fontSize: 17,
                  ),
                ),
              ),
              if (!growth) const PeriodSelector(),
            ],
          ),
          gap,
          Directionality(
            textDirection: TextDirection.ltr,
            child: SizedBox(
              height: 126,
              child: Stack(
                children: [
                  const Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Divider(height: 1, color: divider),
                      Divider(height: 1, color: divider),
                      Divider(height: 1, color: divider),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < values.length; i++)
                        Expanded(
                          child: Tooltip(
                            message: '${name(i)} · ${grouped(values[i])}',
                            child: InkWell(
                              onTap: () => setState(
                                () => selected = selected == i ? null : i,
                              ),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  widthFactor: .68,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: 56,
                                    ),
                                    height: values[i] == 0
                                        ? 2
                                        : 124 * values[i] / peak,
                                    decoration: BoxDecoration(
                                      color: values[i] == 0
                                          ? divider
                                          : (index ?? values.length - 1) == i
                                          ? pine
                                          : const Color(0xff81c8ae),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(6),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          smallGap,
          Wrap(
            textDirection: TextDirection.ltr,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(name(0), style: const TextStyle(color: steel, fontSize: 12)),
              if (values.length > 1)
                Text(
                  name(values.length - 1),
                  style: const TextStyle(color: steel, fontSize: 12),
                ),
            ],
          ),
          if (!growth && sales.isNotEmpty) ...[
            smallGap,
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  c.tr('صافي الفترة', 'נטו בתקופה', 'Period net'),
                  style: const TextStyle(color: steel, fontSize: 12),
                ),
                for (final e in sales.entries)
                  SignalPill(formatCurrencyMinor(e.value, e.key)),
              ],
            ),
          ],
          smallGap,
          Text(
            growth
                ? c.tr(
                    'آخر 6 أشهر حسب تاريخ التسجيل',
                    '6 חודשים לפי תאריך ההרשמה',
                    'Registrations over 6 months',
                  )
                : c.tr(
                    'حسب توقيت كل فرع، تشمل الطلبات المفتوحة.',
                    'לפי זמן הסניף, כולל הזמנות פתוחות.',
                    'Branch-local days, including open orders.',
                  ),
            style: const TextStyle(color: steel, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
