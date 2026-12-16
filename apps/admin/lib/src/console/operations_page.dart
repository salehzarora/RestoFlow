import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_currency/restoflow_currency.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/operations.dart';
import '../state/platform_admin_providers.dart';
import 'console_widgets.dart';
import 'hub_widgets.dart';
import 'support_action.dart';
import 'subscribers_page.dart' show subscriptionStatusLabel;

String shortDate(DateTime date) => date.toIso8601String().substring(0, 10);
String stamp(DateTime date) =>
    '${shortDate(date)} · ${date.toIso8601String().substring(11, 16)} UTC';

String filterName(BuildContext c, HubFilter f) => switch (f) {
  HubFilter.all => c.all,
  HubFilter.active => c.tr(
    'المطاعم الفعّالة',
    'מסעדות פעילות',
    'Active restaurants',
  ),
  HubFilter.added => c.tr('جديدة هذا الشهر', 'חדשות החודש', 'New this month'),
  HubFilter.branches => c.tr('حسب الفروع', 'לפי סניף', 'By branch'),
  HubFilter.orders => c.tr(
    'حسب عدد الطلبات',
    'לפי מספר הזמנות',
    'By order volume',
  ),
  HubFilter.recent => c.recentTitle,
  HubFilter.stale => c.staleTitle,
  HubFilter.pending => c.tr('طلبات متأخرة', 'הזמנות בהמתנה', 'Delayed orders'),
  HubFilter.ring => c.ringTitle,
  HubFilter.version => c.tr('تحديث متاح', 'עדכון זמין', 'Update available'),
  HubFilter.renewal => c.tr('الاشتراكات', 'מינויים', 'Subscriptions'),
};

class HubSnapshot extends ConsumerWidget {
  const HubSnapshot(this.builder, {super.key});
  final Widget Function(Operations data) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(hubProvider);
    return state.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,
      loading: () => const LinearProgressIndicator(),
      error: (error, stack) => HubPanel(
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined, color: amber),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr(
                  'تعذّر تحميل بيانات التشغيل. تأكّد من الصلاحية واتصال الخادم.',
                  'טעינת נתוני התפעול נכשלה. בדקו הרשאה וחיבור לשרת.',
                  'Operations unavailable. Check access and server connectivity.',
                ),
              ),
            ),
            IconButton(
              onPressed: () => ref.invalidate(hubProvider),
              icon: const Icon(Icons.refresh),
              tooltip: AppLocalizations.of(context).adminRefresh,
            ),
          ],
        ),
      ),
      data: (data) => Stack(
        children: [
          AbsorbPointer(
            absorbing: state.isLoading,
            child: Opacity(
              opacity: state.isLoading ? .6 : 1,
              child: builder(data),
            ),
          ),
          if (state.isLoading) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

class PeriodSelector extends ConsumerWidget {
  const PeriodSelector({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = ref.watch(hubDaysProvider);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final n in [1, 7, 30])
          ChoiceChip(
            key: Key('period-$n'),
            showCheckmark: false,
            label: Text(
              n == 1
                  ? context.tr('اليوم', 'היום', 'Today')
                  : context.tr(
                      n == 30 ? '30 يومًا' : '7 أيام',
                      '$n ימים',
                      '$n days',
                    ),
            ),
            selected: n == days,
            onSelected: (_) => ref.read(hubDaysProvider.notifier).state = n,
          ),
      ],
    );
  }
}

class OperationsPage extends StatelessWidget {
  const OperationsPage({
    required this.section,
    required this.initial,
    super.key,
  });
  final ConsoleSection section;
  final HubFilter initial;
  @override
  Widget build(BuildContext context) {
    final devices = section == ConsoleSection.devices;
    return ConsolePage(
      title: devices ? context.devicesTitle : context.alertsTitle,
      subtitle: devices
          ? context.deviceHint
          : context.tr(
              'تنبيهات محسوبة عند التحديث. اختر تنبيهًا لمراجعة المطعم وخطوات المعالجة.',
              'ההתראות מחושבות ברענון. בחרו התראה לפרטים ולטיפול.',
              'Alerts are evaluated on refresh. Choose one to investigate.',
            ),
      icon: devices ? Icons.devices_outlined : Icons.notifications_outlined,
      children: [
        HubSnapshot(
          (data) =>
              HubDirectory(data: data, section: section, initial: initial),
        ),
      ],
    );
  }
}

class HubDirectory extends StatefulWidget {
  const HubDirectory({
    required this.data,
    required this.section,
    this.initial = HubFilter.all,
    super.key,
  });
  final Operations data;
  final ConsoleSection section;
  final HubFilter initial;
  @override
  State<HubDirectory> createState() => _HubDirectoryState();
}

class _HubDirectoryState extends State<HubDirectory> {
  late HubFilter filter = widget.initial;
  String query = '';
  String? deviceType;
  int page = 0;
  static const limit = 20;
  bool matches(HubRestaurant r, {HubBranch? b, HubDevice? d}) => [
    r.name,
    r.org,
    if (b != null) b.name,
    if (d != null) ...[d.label, d.type, d.version ?? ''],
  ].join(' ').toLowerCase().contains(query);
  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final devices = widget.section == ConsoleSection.devices;
    final alerts = widget.section == ConsoleSection.alerts;
    final filters = devices
        ? [HubFilter.all, HubFilter.recent, HubFilter.stale, HubFilter.version]
        : alerts
        ? [
            HubFilter.all,
            HubFilter.pending,
            HubFilter.ring,
            HubFilter.stale,
            HubFilter.version,
            HubFilter.renewal,
          ]
        : [
            HubFilter.all,
            HubFilter.active,
            HubFilter.added,
            HubFilter.orders,
            HubFilter.branches,
          ];
    final records = <Widget Function()>[];
    if (devices) {
      for (final entry in data.devices) {
        final d = entry.device;
        if (deviceType != null && d.type != deviceType) continue;
        if (!matches(entry.restaurant, b: entry.branch, d: d)) continue;
        if (filter == HubFilter.recent &&
            d.activity(data.asOf) != DeviceActivity.recent)
          continue;
        if (filter == HubFilter.stale &&
            d.activity(data.asOf) != DeviceActivity.stale)
          continue;
        if (filter == HubFilter.version && !d.behind(data.targets)) continue;
        records.add(() => DeviceTile(data, entry));
      }
    } else if (alerts) {
      for (final a in data.alerts) {
        if (!matches(a.restaurant, b: a.branch, d: a.device)) continue;
        if (filter != HubFilter.all && issueGroup(a.issue) != filter) continue;
        records.add(() => AlertTile(data, a));
      }
    } else {
      final rows = data.restaurants.toList();
      if (filter == HubFilter.orders)
        rows.sort((a, b) => b.orders.compareTo(a.orders));
      for (final r in rows) {
        if (filter == HubFilter.active && !r.active) continue;
        if (filter == HubFilter.added && !r.newThisMonth(data.asOf)) continue;
        if (filter == HubFilter.branches) {
          for (final b in r.branches) {
            if (matches(r, b: b))
              records.add(
                () => HubTile(
                  icon: Icons.storefront,
                  label: b.name,
                  detail: r.name,
                  trailing: SignalPill(
                    serviceText(context, b, r.active),
                    tone: b.accepting && r.active ? pine : steel,
                  ),
                  onTap: () => showRestaurant(context, data, r, branchId: b.id),
                ),
              );
          }
        } else if (matches(r) || r.branches.any((b) => matches(r, b: b))) {
          records.add(
            () => HubTile(
              icon: Icons.storefront_outlined,
              label: r.name,
              detail: '${r.org}  ·  ${shortDate(r.created)}',
              onTap: () => showRestaurant(context, data, r),
              trailing: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SignalPill(
                    '${context.orders}  ${grouped(r.orders)}',
                    tone: steel,
                  ),
                  SignalPill(formatCurrencyMinor(r.revenue, r.currency)),
                  ConsoleStatusPill(status: r.active ? 'active' : 'suspended'),
                ],
              ),
            ),
          );
        }
      }
    }
    final current = records.isEmpty
        ? 0
        : page.clamp(0, (records.length - 1) ~/ limit);
    final entries = records.skip(current * limit).take(limit);
    void reset() {
      page = 0;
    }

    final hint = devices
        ? context.tr(
            'جهاز، مطعم، فرع أو إصدار',
            'מכשיר, מסעדה, סניף או גרסה',
            'Device, restaurant, branch or build',
          )
        : context.tr(
            'ابحث بالمطعم أو الفرع',
            'חיפוש מסעדה או סניף',
            'Search restaurant or branch',
          );
    return HubPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: 10,
            spacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 330,
                child: TextField(
                  key: const Key('hub-search'),
                  decoration: InputDecoration(
                    hintText: hint,
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() {
                    query = v.trim().toLowerCase();
                    reset();
                  }),
                ),
              ),
              if (devices)
                ConsoleFilterDropdown<String>(
                  label: context.tr('نوع الجهاز', 'סוג המכשיר', 'Device type'),
                  value: deviceType,
                  options: const ['pos', 'kds', 'kiosk'],
                  labelOf: (v) => v.toUpperCase(),
                  onChanged: (v) => setState(() {
                    deviceType = v;
                    reset();
                  }),
                ),
              if (!devices && !alerts) const PeriodSelector(),
              Text(
                stamp(data.asOf),
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 12, color: steel),
              ),
            ],
          ),
          gap,
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final f in filters)
                ChoiceChip(
                  key: Key('hub-filter-${f.name}'),
                  selected: f == filter,
                  showCheckmark: false,
                  label: Text(filterName(context, f)),
                  onSelected: (_) => setState(() {
                    filter = f;
                    reset();
                  }),
                ),
            ],
          ),
          gap,
          HubHeading(
            '${filterName(context, filter)}  ·  ${grouped(records.length)}',
          ),
          if (devices) ...[
            smallGap,
            Text(
              context.tr(
                'حالة الرن تعني وجود تسجيل صالح لاستقبال التنبيه. يظهر الإصدار بعد إبلاغ الجهاز عنه.',
                'מצב ההתראות מציין רישום תקף. הגרסה מוצגת לאחר דיווח המכשיר.',
                'Ringing indicates an eligible registration. Versions appear after a device reports its build.',
              ),
              style: const TextStyle(color: steel, fontSize: 13),
            ),
          ],
          if (records.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                alerts && query.isEmpty && filter == HubFilter.all
                    ? context.tr(
                        'لا توجد تنبيهات حاليًا',
                        'אין התראות כרגע',
                        'No current alerts',
                      )
                    : context.tr(
                        'لا توجد نتائج مطابقة',
                        'אין תוצאות תואמות',
                        'No matching results',
                      ),
              ),
            ),
          for (final build in entries) ...[
            const Divider(color: divider, height: 1),
            build(),
          ],
          if (records.length > limit)
            ConsolePaginationBar(
              firstRowNumber: current * limit + 1,
              lastRowNumber: current * limit + entries.length,
              totalCount: records.length,
              onPrevious: current == 0
                  ? null
                  : () => setState(() => page = current - 1),
              onNext: (current + 1) * limit >= records.length
                  ? null
                  : () => setState(() => page = current + 1),
            ),
        ],
      ),
    );
  }
}

HubFilter issueGroup(Issue i) => switch (i) {
  Issue.orders => HubFilter.pending,
  Issue.ring => HubFilter.ring,
  Issue.stale => HubFilter.stale,
  Issue.update => HubFilter.version,
  Issue.renewal || Issue.overdue => HubFilter.renewal,
};

String serviceText(BuildContext c, HubBranch b, bool active) =>
    !active || b.status != 'active'
    ? c.tr('موقوف', 'מושהה', 'Suspended')
    : !b.published
    ? c.tr('غير منشور', 'לא פורסם', 'Unpublished')
    : !b.ordering
    ? c.tr('الطلبات متوقفة', 'ההזמנות כבויות', 'Ordering off')
    : b.open
    ? c.tr('يستقبل الطلبات', 'מקבל הזמנות', 'Accepting orders')
    : c.tr('مغلق الآن', 'סגור כעת', 'Closed now');

class DeviceTile extends StatelessWidget {
  const DeviceTile(this.data, this.entry, {this.inProfile = false, super.key});
  final Operations data;
  final DeviceRecord entry;
  final bool inProfile;
  @override
  Widget build(BuildContext context) {
    final d = entry.device;
    final b = entry.branch;
    final activity = d.activity(data.asOf);
    final (label, tone) = switch (activity) {
      DeviceActivity.recent => (context.recentTitle, pine),
      DeviceActivity.stale => (context.staleTitle, amber),
      DeviceActivity.quiet => (
        context.tr(
          'نشاط خلال 24 ساعة',
          'פעילות ב־24 שעות',
          'Active within 24h',
        ),
        steel,
      ),
      DeviceActivity.unknown => (
        context.tr('نشاط غير معروف', 'פעילות לא ידועה', 'Activity unknown'),
        steel,
      ),
      DeviceActivity.unpaired => (
        d.active
            ? context.tr('غير مقترن', 'לא משויך', 'Not paired')
            : context.tr('غير فعّال', 'לא פעיל', 'Inactive'),
        steel,
      ),
    };
    final name = d.label.isEmpty ? d.type.toUpperCase() : d.label;
    final details = [
      if (!inProfile) '${entry.restaurant.name}  /  ${b.name}',
      d.type.toUpperCase(),
      if (d.linked) context.pairedTitle,
      '${context.versionTitle} ${d.version == null ? context.unknown : 'v${d.version}'}',
      if (d.lastSeen != null)
        '${context.activityTitle}  \u2066${stamp(d.lastSeen!)}\u2069',
    ];
    final ring = d.linked && d.ready && b.alerts;
    return HubTile(
      key: Key('hub-device-${d.id}'),
      label: name,
      detail: details.join('  ·  '),
      icon: switch (d.type) {
        'pos' => Icons.point_of_sale,
        'kds' => Icons.soup_kitchen_outlined,
        _ => Icons.tablet_android,
      },
      tone: tone,
      onTap: inProfile
          ? null
          : () =>
                showRestaurant(context, data, entry.restaurant, branchId: b.id),
      trailing: Wrap(
        spacing: 6,
        runSpacing: 5,
        children: [
          SignalPill(label, tone: tone),
          if (d.behind(data.targets))
            SignalPill(
              filterName(context, HubFilter.version),
              tone: amber,
              icon: Icons.system_update,
            ),
          if (d.type == 'pos')
            SignalPill(
              ring
                  ? context.tr('الرن مسجّل', 'התראות רשומות', 'Registered')
                  : context.tr(
                      'الرن غير مفعّل',
                      'התראות כבויות',
                      'No registration',
                    ),
              tone: ring ? pine : steel,
              icon: ring
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
            ),
        ],
      ),
    );
  }
}

class AlertTile extends StatelessWidget {
  const AlertTile(this.data, this.alert, {this.inProfile = false, super.key});
  final Operations data;
  final HubAlert alert;
  final bool inProfile;
  @override
  Widget build(BuildContext c) {
    final r = alert.restaurant;
    final b = alert.branch;
    final d = alert.device;
    final (title, action, icon) = switch (alert.issue) {
      Issue.orders => (
        c.tr(
          'طلبات بانتظار الرد منذ 10 دقائق أو أكثر',
          'הזמנות ממתינות לפחות 10 דקות',
          'Orders waiting 10+ minutes',
        ),
        c.tr(
          'راجع طلبات الموقع على الكاشير',
          'בדקו הזמנות אתר בקופה',
          'Review web orders at the POS',
        ),
        Icons.timer_outlined,
      ),
      Issue.ring => (
        c.tr(
          'الطلبات مفتوحة دون كاشير مسجّل للرن',
          'הזמנות פתוחות ללא קופה רשומה להתראות',
          'Ordering open without a registered POS',
        ),
        b!.alerts
            ? c.tr(
                'فعّل الرن على كاشير هذا الفرع',
                'הפעילו התראות בקופת הסניף',
                'Enable alerts on a POS in this branch',
              )
            : c.tr(
                'راجع إعداد التنبيهات في الفرع',
                'בדקו הגדרות התראות בסניף',
                'Check branch alert settings',
              ),
        Icons.notifications_off_outlined,
      ),
      Issue.stale => (
        c.staleTitle,
        c.tr(
          'افحص الاتصال وافتح التطبيق',
          'בדקו חיבור ופתחו את היישום',
          'Check connectivity and open the app',
        ),
        Icons.wifi_off_rounded,
      ),
      Issue.update => (
        filterName(c, HubFilter.version),
        c.tr(
          'راجع نسخة الجهاز',
          'בדקו את גרסת המכשיר',
          'Review the device build',
        ),
        Icons.system_update,
      ),
      Issue.renewal => (
        c.tr(
          'تنتهي فترة الاشتراك خلال أسبوع',
          'תקופת המינוי מסתיימת השבוע',
          'Subscription period ends within a week',
        ),
        c.tr('راجع موعد التجديد', 'בדקו מועד חידוש', 'Review renewal date'),
        Icons.event_outlined,
      ),
      Issue.overdue => (
        c.tr('اشتراك متأخر', 'מינוי בפיגור', 'Subscription past due'),
        c.tr('راجع حالة الاشتراك', 'בדקו את המינוי', 'Review the subscription'),
        Icons.event_busy,
      ),
    };
    final critical = alert.issue == Issue.orders || alert.issue == Issue.ring;
    final details = [
      if (!inProfile) (b == null ? r.org : r.name),
      if (b != null) b.name,
      if (d != null) d.label.isEmpty ? d.type.toUpperCase() : d.label,
      if (alert.issue == Issue.orders)
        c.tr(
          'عدد الطلبات ${b!.stalled}',
          'הזמנות ${b.stalled}',
          '${b.stalled} orders',
        ),
      if (b == null && r.expires != null) shortDate(r.expires!),
      if (d != null && alert.issue == Issue.update)
        '\u2066v${d.version} / v${data.targets[d.type]}\u2069',
      if (inProfile) action,
    ];
    return HubTile(
      icon: icon,
      label: title,
      detail: details.join('  ·  '),
      tone: critical ? danger : amber,
      onTap: inProfile
          ? null
          : () => showRestaurant(c, data, r, branchId: b?.id),
      trailing: inProfile
          ? null
          : SignalPill(
              critical ? c.tr('عاجل', 'דחוף', 'Urgent') : c.review,
              tone: critical ? danger : amber,
            ),
    );
  }
}

void showRestaurant(
  BuildContext context,
  Operations data,
  HubRestaurant restaurant, {
  String? branchId,
}) {
  showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: const Color(0xfff6faf9),
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800, maxHeight: 880),
        child: _RestaurantProfile(data, restaurant, branchId),
      ),
    ),
  );
}

class _RestaurantProfile extends ConsumerStatefulWidget {
  const _RestaurantProfile(this.data, this.restaurant, this.branchId);
  final Operations data;
  final HubRestaurant restaurant;
  final String? branchId;
  @override
  ConsumerState<_RestaurantProfile> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<_RestaurantProfile> {
  late String? selected = widget.branchId;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final r = widget.restaurant;
    final data = widget.data;
    final issues = data.alerts.where(
      (a) =>
          (a.branch == null
              ? a.restaurant.orgId == r.orgId
              : a.restaurant.id == r.id) &&
          (selected == null || a.branch == null || a.branch?.id == selected),
    );
    final branches = r.branches.where(
      (b) => selected == null || b.id == selected,
    );
    final period = data.days == 1
        ? context.tr('اليوم', 'היום', 'Today')
        : context.tr(
            data.days == 30 ? 'آخر 30 يومًا' : 'آخر 7 أيام',
            '${data.days} ימים אחרונים',
            'Last ${data.days} days',
          );
    final facts = [
      r.org,
      if (r.plan != null) r.plan!,
      if (r.subscription != null)
        subscriptionStatusLabel(l, r.subscription!)
      else
        context.tr('بلا اشتراك', 'ללא מינוי', 'No subscription'),
      if (r.expires != null) shortDate(r.expires!),
      if (r.lastOrder != null)
        '${context.tr('آخر طلب', 'הזמנה אחרונה', 'Last order')}  \u2066${stamp(r.lastOrder!)}\u2069',
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: Row(
            children: [
              const Icon(Icons.storefront, color: pine, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.profileTitle,
                      key: const Key('restaurant-profile'),
                      style: const TextStyle(color: steel, fontSize: 12),
                    ),
                    Text(
                      r.name,
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 20,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('profile-close'),
                onPressed: () => Navigator.pop(context),
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: divider),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                HubPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConsoleStatusPill(
                            status: r.active ? 'active' : 'suspended',
                          ),
                          Text(
                            facts.join('  ·  '),
                            style: const TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 26, color: divider),
                      Text(
                        context.tr(
                          'كل الفروع · $period',
                          'כל הסניפים · $period',
                          'All branches · $period',
                        ),
                        style: const TextStyle(color: steel),
                      ),
                      smallGap,
                      Wrap(
                        spacing: 14,
                        runSpacing: 8,
                        children: [
                          SignalPill(
                            '${context.orders}  ${grouped(r.orders)}',
                            icon: Icons.receipt_long_outlined,
                          ),
                          SignalPill(
                            '${context.tr('صافي المبيعات', 'מכירות נטו', 'Net sales')}  ${formatCurrencyMinor(r.revenue, r.currency)}',
                            icon: Icons.insights,
                          ),
                        ],
                      ),
                      smallGap,
                      OpenDashboardButton(
                        organizationId: r.orgId,
                        organizationName: r.org,
                        restaurantId: r.id,
                        restaurantName: r.name,
                        compact: false,
                      ),
                    ],
                  ),
                ),
                gap,
                if (r.branches.length > 1) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        label: Text(context.all),
                        selected: selected == null,
                        onSelected: (_) => setState(() => selected = null),
                      ),
                      for (final b in r.branches)
                        ChoiceChip(
                          key: Key('select-${b.id}'),
                          label: Text(b.name),
                          selected: selected == b.id,
                          onSelected: (_) => setState(() => selected = b.id),
                        ),
                    ],
                  ),
                  gap,
                ],
                if (issues.isNotEmpty) ...[
                  HubPanel(
                    color: const Color(0xfffff5e9),
                    child: Column(
                      children: [
                        HubHeading(context.review, icon: Icons.priority_high),
                        for (final a in issues)
                          AlertTile(data, a, inProfile: true),
                      ],
                    ),
                  ),
                  gap,
                ],
                for (final b in branches) ...[
                  HubPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        HubHeading(b.name, icon: Icons.store_outlined),
                        smallGap,
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            SignalPill(
                              serviceText(context, b, r.active),
                              tone: r.active && b.accepting ? pine : steel,
                              icon: Icons.language,
                            ),
                            SignalPill(
                              b.delivery
                                  ? context.tr(
                                      'التوصيل مفعّل',
                                      'משלוחים מופעלים',
                                      'Delivery enabled',
                                    )
                                  : context.tr(
                                      'التوصيل متوقف',
                                      'משלוחים כבויים',
                                      'Delivery disabled',
                                    ),
                              tone: b.delivery ? pine : steel,
                              icon: Icons.delivery_dining,
                            ),
                            SignalPill(
                              '${context.tr('بانتظار الرد', 'בהמתנה', 'Pending')}  ${b.pending}',
                              tone: b.pending > 0 ? amber : steel,
                              icon: Icons.schedule,
                            ),
                            SignalPill(
                              b.hasReceiver
                                  ? context.tr(
                                      'الرن مسجّل',
                                      'התראות רשומות',
                                      'Registered POS',
                                    )
                                  : context.tr(
                                      'لا يوجد كاشير مسجّل للرن',
                                      'אין קופה רשומה להתראות',
                                      'No registered POS',
                                    ),
                              tone: b.hasReceiver
                                  ? pine
                                  : b.accepting
                                  ? amber
                                  : steel,
                            ),
                          ],
                        ),
                        if (b.menu case final uri?)
                          TextButton.icon(
                            onPressed: () => ref.read(supportUrlOpenerProvider)(
                              uri.toString(),
                            ),
                            icon: const Icon(Icons.open_in_new),
                            label: Text(
                              context.tr(
                                'فتح المنيو',
                                'פתיחת התפריט',
                                'Open menu',
                              ),
                            ),
                          ),
                        const Divider(height: 28, color: divider),
                        HubHeading(
                          '${context.devicesTitle}  ·  ${b.devices.length}',
                        ),
                        for (final d in b.devices)
                          DeviceTile(data, (
                            restaurant: r,
                            branch: b,
                            device: d,
                          ), inProfile: true),
                      ],
                    ),
                  ),
                  gap,
                ],
                Text(
                  context.deviceHint,
                  style: const TextStyle(fontSize: 12, color: steel),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
