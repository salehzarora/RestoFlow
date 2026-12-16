/// Audited, read-only operational snapshot. No customer, session or push
/// payloads are accepted. Incomplete responses fail as a unit, never as zeros.
library;

enum DeviceActivity { recent, quiet, stale, unknown, unpaired }

enum Issue { orders, ring, stale, update, renewal, overdue }

class HubDevice {
  const HubDevice(
    this.id,
    this.type,
    this.label,
    this.active,
    this.paired,
    this.lastSeen,
    this.version,
    this.ready,
  );
  final String id, type, label;
  final bool active, paired, ready;
  final DateTime? lastSeen;
  final String? version;

  bool get linked => paired && active;
  DeviceActivity activity(DateTime now) {
    if (!linked) return DeviceActivity.unpaired;
    final seen = lastSeen;
    if (seen == null || seen.isAfter(now)) return DeviceActivity.unknown;
    final age = now.difference(seen);
    if (age <= const Duration(hours: 2)) return DeviceActivity.recent;
    if (age >= const Duration(days: 1)) return DeviceActivity.stale;
    return DeviceActivity.quiet;
  }

  // Only compare numeric build codes against an explicitly supplied release
  // target. Another device's version may be a pilot or a different product.
  bool behind(Map<String, int> targets) {
    final target = targets[type];
    final build = int.tryParse(version?.split('+').last ?? '');
    return linked &&
        target != null &&
        build != null &&
        build > 0 &&
        build < target;
  }

  factory HubDevice.fromJson(Map data) => HubDevice(
    data['device_id'] as String,
    data['device_type'] as String,
    (data['label'] as String?)?.trim() ?? '',
    data['is_active'] as bool,
    data['paired'] as bool,
    _date(data['last_seen_at']),
    data['version'] as String?,
    data['alerts_ready'] as bool,
  );
}

DateTime? _date(Object? raw) =>
    raw == null ? null : DateTime.parse(raw as String).toUtc();

class HubBranch {
  const HubBranch({
    required this.id,
    required this.name,
    required this.status,
    required this.slug,
    required this.published,
    required this.ordering,
    required this.open,
    required this.delivery,
    required this.alerts,
    required this.pending,
    required this.stalled,
    required this.devices,
  });
  final String id, name, status;
  final String? slug;
  final bool published, ordering, open, delivery, alerts;
  final int pending, stalled;
  final List<HubDevice> devices;
  bool get hasReceiver =>
      alerts && devices.any((d) => d.linked && d.type == 'pos' && d.ready);
  bool get accepting => status == 'active' && published && ordering && open;
  Uri? get menu {
    final key = slug;
    if (!published || key == null || !RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(key))
      return null;
    return Uri.https('menu.bizbot.systems', '/s/$key/menu');
  }

  factory HubBranch.fromJson(Map data) => HubBranch(
    id: data['branch_id'] as String,
    name: data['branch_name'] as String,
    status: data['branch_status'] as String,
    slug: data['slug'] as String?,
    published: data['published'] as bool,
    ordering: data['ordering_enabled'] as bool,
    open: data['open_now'] as bool,
    delivery: data['delivery_enabled'] as bool,
    alerts: data['alerts_enabled'] as bool,
    pending: data['pending_count'] as int,
    stalled: data['stalled_count'] as int,
    devices: (data['devices'] as List)
        .cast<Map>()
        .map(HubDevice.fromJson)
        .toList(),
  );
}

class HubRestaurant {
  const HubRestaurant({
    required this.id,
    required this.name,
    required this.status,
    required this.orgId,
    required this.org,
    required this.orgStatus,
    required this.created,
    required this.plan,
    required this.subscription,
    required this.expires,
    this.lastOrder,
    required this.currency,
    required this.daily,
    required this.revenue,
    required this.branches,
  });
  final String id, name, status, orgId, org, orgStatus, currency;
  final DateTime created;
  final String? plan, subscription;
  final DateTime? expires, lastOrder;
  final List<int> daily;
  final int revenue;
  final List<HubBranch> branches;
  bool get active => status == 'active' && orgStatus == 'active';
  int get orders => daily.fold(0, (a, b) => a + b);
  bool newThisMonth(DateTime now) =>
      created.year == now.year && created.month == now.month;
  factory HubRestaurant.fromJson(Map data) {
    final r = HubRestaurant(
      id: data['restaurant_id'] as String,
      name: data['restaurant_name'] as String,
      status: data['restaurant_status'] as String,
      orgId: data['organization_id'] as String,
      org: data['organization_name'] as String,
      orgStatus: data['organization_status'] as String,
      created: _date(data['created_at'])!,
      plan: data['plan_code'] as String?,
      subscription: data['subscription_status'] as String?,
      expires: _date(data['current_period_end']),
      lastOrder: _date(data['last_order_at']),
      currency: data['currency_code'] as String,
      daily: (data['daily_orders'] as List).cast<int>().toList(),
      revenue: data['revenue_minor'] as int,
      branches: (data['branches'] as List)
          .cast<Map>()
          .map(HubBranch.fromJson)
          .toList(),
    );
    if (r.orders != data['orders_count'] || r.daily.any((v) => v < 0))
      throw const FormatException();
    return r;
  }
}

typedef DeviceRecord = ({
  HubRestaurant restaurant,
  HubBranch branch,
  HubDevice device,
});
typedef HubAlert = ({
  Issue issue,
  HubRestaurant restaurant,
  HubBranch? branch,
  HubDevice? device,
});

class Operations {
  Operations(this.asOf, this.days, this.restaurants, {this.targets = const {}});
  final DateTime asOf;
  final int days;
  final List<HubRestaurant> restaurants;
  final Map<String, int> targets;

  late final devices = <DeviceRecord>[
    for (final r in restaurants)
      for (final b in r.branches)
        for (final d in b.devices) (restaurant: r, branch: b, device: d),
  ];
  late final daily = List.generate(
    days,
    (i) => restaurants.fold<int>(0, (n, r) => n + r.daily[i]),
  );
  late final alerts = _issues()
    ..sort((a, b) => a.issue.index.compareTo(b.issue.index));

  List<HubAlert> _issues() {
    final result = <HubAlert>[];
    final billed = <String>{};
    for (final r in restaurants) {
      void add(Issue issue, [HubBranch? branch, HubDevice? device]) => result
          .add((issue: issue, restaurant: r, branch: branch, device: device));
      if (r.orgStatus == 'active' && billed.add(r.orgId)) {
        final end = r.expires;
        if (r.subscription == 'past_due') {
          add(Issue.overdue);
        } else if ((r.subscription == 'trialing' ||
                r.subscription == 'active') &&
            end != null &&
            end.isAfter(asOf) &&
            !end.isAfter(asOf.add(const Duration(days: 7)))) {
          add(Issue.renewal);
        }
      }
      if (!r.active) continue;
      for (final b in r.branches) {
        if (b.status != 'active') continue;
        if (b.stalled > 0) add(Issue.orders, b);
        if (b.accepting && !b.hasReceiver) add(Issue.ring, b);
        for (final d in b.devices) {
          if (d.activity(asOf) == DeviceActivity.stale) add(Issue.stale, b, d);
          if (d.behind(targets)) add(Issue.update, b, d);
        }
      }
    }
    return result;
  }
}

typedef ReadOperations =
    Future<Map<String, dynamic>> Function(int days, int offset, int limit);

Future<Operations> loadOperations(
  int days,
  ReadOperations read, {
  Map<String, int> targets = const {},
}) async {
  if (!const [1, 7, 30].contains(days)) throw ArgumentError.value(days);
  final rows = <HubRestaurant>[];
  final ids = <String>{};
  int? total;
  String? roster;
  DateTime? at;
  const size = 100;
  do {
    final data = await read(days, rows.length, size);
    total ??= data['total'] as int;
    roster ??= data['roster_hash'] as String;
    final time = _date(data['as_of'])!;
    if (at == null || time.isAfter(at)) at = time;
    final page = (data['restaurants'] as List)
        .cast<Map>()
        .map(HubRestaurant.fromJson)
        .toList();
    if (roster.isEmpty ||
        roster != data['roster_hash'] ||
        total != data['total'] ||
        data['days'] != days ||
        page.length > size ||
        (page.isEmpty && total > rows.length) ||
        rows.length + page.length > total ||
        page.any((r) => !ids.add(r.id) || r.daily.length != days)) {
      throw const FormatException();
    }
    rows.addAll(page);
  } while (rows.length < total);
  return Operations(at, days, rows, targets: targets);
}
