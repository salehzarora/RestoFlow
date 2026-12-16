import 'operations.dart';
import 'platform_admin_source.dart';

/// Synthetic activity matches the same demo tenants and today's trading as
/// the other console pages. No real identifiers or clickable tenant URLs.
Operations demoOperations(PlatformDataset data, int days) {
  final now = DateTime.parse('${data.serverDateLabel}T12:00:00Z');
  int index = 0;
  HubBranch branch(int n, int slot) {
    final key = 'demo-$n-$slot';
    HubDevice device(
      String type,
      int build,
      int? minutes, {
      bool ready = false,
      bool paired = true,
    }) => HubDevice(
      '$key-$type',
      type,
      '${type.toUpperCase()} · ${slot + 1}',
      true,
      paired,
      minutes == null ? null : now.subtract(Duration(minutes: minutes)),
      minutes == null ? null : '$build',
      ready,
    );
    final published = n <= 3 || n == 5;
    return HubBranch(
      id: key,
      name: slot == 0 ? 'Central' : 'North',
      status: 'active',
      slug: null,
      published: published,
      ordering: published,
      open: published && n != 2,
      delivery: n == 1,
      alerts: n != 5,
      pending: n == 3 && slot == 1 ? 3 : 0,
      stalled: n == 3 && slot == 1 ? 2 : 0,
      devices: [
        device(
          'pos',
          n == 2 ? 98 : 101,
          n == 5
              ? 1800
              : n == 4
              ? null
              : n * 12,
          ready: n == 1 || n == 3,
        ),
        if (n < 4) device('kds', 94, n == 2 ? 1980 : n * 35),
        if (slot == 0 && n < 3)
          device('kiosk', 32, n == 1 ? 7 : null, paired: n == 1),
      ],
    );
  }

  final restaurants = <HubRestaurant>[];
  for (final org in data.organizations) {
    for (final r in org.restaurants) {
      final n = ++index;
      final sub = org.subscription;
      final daily = List.generate(days, (i) {
        if (i == days - 1 || r.todayOrdersCount == 0) return r.todayOrdersCount;
        return r.todayOrdersCount *
            (31 + ((days - i) * 37 + n * 4) % 95) ~/
            100;
      });
      restaurants.add(
        HubRestaurant(
          id: r.id,
          lastOrder: r.todayOrdersCount > 0
              ? now.subtract(Duration(minutes: n * 6))
              : null,
          name: r.name,
          status: r.status,
          orgId: org.id,
          org: org.name,
          orgStatus: org.status,
          created: DateTime.parse('${r.createdAtLabel}T00:00:00Z'),
          plan: sub?.planCode,
          subscription: sub?.status,
          expires: sub?.currentPeriodEndLabel == null
              ? null
              : DateTime.parse('${sub!.currentPeriodEndLabel}T00:00:00Z'),
          currency: r.currencyOverride ?? org.defaultCurrency,
          daily: daily,
          revenue: r.todayOrdersCount == 0
              ? 0
              : daily.fold<int>(0, (a, b) => a + b) *
                    r.todayRevenueMinor ~/
                    r.todayOrdersCount,
          branches: [
            for (var slot = 0; slot < r.branchCount; slot++) branch(n, slot),
          ],
        ),
      );
    }
  }
  return Operations(
    now,
    days,
    restaurants,
    targets: const {'pos': 101, 'kds': 94, 'kiosk': 32},
  );
}
