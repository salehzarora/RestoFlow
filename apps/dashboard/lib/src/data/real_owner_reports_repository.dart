/// Real-mode owner-reports repository (RF-REPORT-001 Slice 1).
///
/// Reads the `public.owner_daily_report` RPC (financial-read gated, GUC-free,
/// RLS-safe, integer-minor money — D-007) over the SAME authenticated anon-key
/// transport the rest of the real dashboard uses (the GoTrue session rides the
/// client; identity is server-derived). Unlike the earlier `sales_summary`
/// headline it SPLITS billed sales (gross/discount/net, voids) from collected
/// payments (collected/cash/last-cash + a per-method tender breakdown), and
/// carries a prior-day block that lights up the Overview's "vs yesterday" KPI
/// deltas. It also maps sales-by-hour (RF-REPORT-002 -> `hourlyNetSales`) and the
/// shift/cash reconciliation (RF-REPORT-003 -> `shiftCash`, the source of the
/// dedicated "Shift & cash" card). The remaining fields not yet sourced
/// server-side — per-branch, top items, recent orders, and the legacy scalar
/// drawer fields (openingFloat/expected/counted, superseded by the shiftCash
/// card) — stay at honest zero/empty (the RF-140 banner tells the owner the live
/// report is limited); the data-gated cards simply do not render.
///
/// NO `sales_summary` FALLBACK (DASHBOARD-COLLECTED-LABEL-001): the earlier
/// compatibility path to `public.sales_summary` (LIVE-DASHBOARD-001) mapped that
/// RPC's completed-payment gross — every tender — into cash sales (today and "vs
/// yesterday"), so it is refused. When `owner_report_range` and
/// `owner_daily_report` are both missing (PGRST202/404) the today view throws
/// [OwnerReportsException] and the Overview shows its error state; every
/// database that carries main's migrations has both RPCs. A permission /
/// tenant-isolation / auth error (42501) stays FAIL-CLOSED as before.
///
/// FAIL-CLOSED: with no transport/scope (or any non-missing transport failure, or
/// a rejected `ok != true` body) it throws — never fabricated data, never a
/// silent demo fallback.
library;

import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_data_remote/restoflow_data_remote.dart';
import 'package:restoflow_feature_auth/restoflow_feature_auth.dart';

import '../analytics/dashboard_analytics_scope.dart';
import 'demo_report.dart';
import 'owner_reports_repository.dart';
import '../analytics/analytics_range.dart';
import '../analytics/analytics_window.dart';

/// Reads the owner [DashboardReport] from `public.owner_daily_report`.
class RealOwnerReportsRepository implements OwnerReportsRepository {
  const RealOwnerReportsRepository(this.config, {this.scope, this.transport});

  /// The validated client runtime config (anon key only). Null when real mode
  /// was selected but the Supabase config was missing/invalid (fail-closed
  /// upstream in `RuntimeConfig`).
  final SupabaseBootstrapConfig? config;

  /// The active membership (org/restaurant/branch) the report is scoped to.
  /// Null in demo mode or before a membership is selected.
  final MembershipContext? scope;

  /// The AUTHENTICATED transport (the session-carrying dashboard client). Null
  /// => not wired (fail-closed).
  final SyncRpcTransport? transport;

  @override
  Future<DashboardReport> loadReport({
    ReportRange range = ReportRange.today,
    DashboardAnalyticsScope? analyticsScope,
    CustomAnalyticsWindow? customWindow,
  }) async {
    final t = transport;
    final m = scope;
    if (t == null || m == null) {
      throw const RealRepoNotWiredError(
        'owner-reports: no authenticated transport/scope - real read not wired',
      );
    }
    // CODEX F-1A — the scope on the wire is the scope in the KEY.
    //
    // These params used to come off the resolved membership, whose restaurant
    // and branch `resolveTenantContext` has already pinned to the FIRST of
    // each. The family key carried the owner's real selection while the
    // request carried the pin, so a broad owner's analytics stayed narrowed and
    // branch A's data could be cached under a branch B key.
    //
    // The ORGANIZATION remains the authenticated membership's — it is the
    // authorization anchor, never a filter. A key claiming a different
    // organization is a client bug, and fails closed HERE rather than becoming
    // a cross-org tuple on the wire.
    final selected = analyticsScope ?? DashboardAnalyticsScope.coveredBy(m);
    if (selected.organizationId != m.organizationId) {
      throw const OwnerReportsException(
        'owner_report_range: analytics scope organization does not match the membership',
      );
    }
    // RF-REPORT-004: prefer `owner_report_range` (ranges + prior-period
    // comparison + deeper shift_cash). If it is NOT deployed yet, the `today`
    // view degrades to the deployed `owner_daily_report` (and no further:
    // DASHBOARD-COLLECTED-LABEL-001 refuses the `sales_summary` fallback);
    // any OTHER range shows an honest "not available yet" state rather than
    // fabricating data or silently showing today. An auth denial (42501) is
    // NEVER treated as missing — it stays fail-closed and throws below.
    final Object? rangeRaw;
    try {
      rangeRaw = await t.invoke('owner_report_range', <String, dynamic>{
        'p_organization_id': m.organizationId,
        'p_restaurant_id': selected.restaurantId,
        'p_branch_id': selected.branchId,
        ...analyticsWindowParams(
          customWindow ??
              AnalyticsWindow.preset(AnalyticsRange.fromReportRange(range)),
        ),
      });
    } on SyncTransportException catch (e) {
      if (_isMissingRpc(e)) {
        if (customWindow == null && range == ReportRange.today) {
          return _loadDailyReport(t, m, selected);
        }
        return DashboardReport.rangeUnavailable(range: range, currencyCode: '');
      }
      throw const OwnerReportsException('owner_report_range transport failure');
    }
    if (rangeRaw is! Map || rangeRaw['ok'] != true) {
      // A deployed RPC that REJECTED the caller (permission_denied) is not a
      // missing-RPC case — fail closed, never fall back, never fabricate.
      throw const OwnerReportsException('owner_report_range rejected');
    }
    return _mapRange(rangeRaw);
  }

  /// Maps the `owner_report_range` (RF-REPORT-004) payload — current window +
  /// prior-period comparison + hourly (single-day only) + deeper shift_cash — to
  /// a [DashboardReport]. Money is integer minor throughout (D-007).
  DashboardReport _mapRange(Map raw) {
    final currency = (raw['currency_code'] ?? '').toString();
    final range = ReportRange.fromWire((raw['range'] ?? '').toString());
    final cur = raw['current'] is Map
        ? (raw['current'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final cmp = raw['comparison'] is Map
        ? (raw['comparison'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final start = (raw['range_start'] ?? '').toString();
    final end = (raw['range_end'] ?? '').toString();
    return DashboardReport(
      readAt: DateTime.now().toUtc(),
      currencyCode: currency,
      businessDateLabel: end,
      grossSalesMinor: _int(cur['gross_minor']),
      netSalesMinor: _int(cur['net_minor']),
      discountTotalMinor: _int(cur['discount_minor']),
      voidCount: _int(cur['void_count']),
      voidTotalMinor: _int(cur['void_total_minor']),
      collectedMinor: _int(cur['collected_minor']),
      cashSalesMinor: _int(cur['cash_minor']),
      lastCashPaymentMinor: _int(cur['last_cash_payment_minor']),
      orderCount: _int(cur['order_count']),
      completedOrderCount: _int(cur['completed_count']),
      openOrderCount: _int(cur['open_count']),
      unpaidOrderCount: _int(cur['unpaid_count']),
      paymentMethods: _tenders(cur['tenders'], currency),
      comparison: ReportComparison(
        grossSalesMinor: _int(cmp['gross_minor']),
        netSalesMinor: _int(cmp['net_minor']),
        orderCount: _int(cmp['order_count']),
        cashSalesMinor: _int(cmp['cash_minor']),
        // SERVER-B additive keys, read with _intOrNull so an ABSENT key stays
        // absent. This is the deployment seam: the migration is merged but not
        // applied everywhere, and `_int` would turn "this server predates the
        // change" into a measured prior of 0 — a comparison the owner would
        // read as real. A present 0 still parses as 0.
        completedOrderCount: _intOrNull(cmp['completed_count']),
        discountTotalMinor: _intOrNull(cmp['discount_minor']),
      ),
      // Legacy scalar drawer fields are superseded by the shiftCash card.
      openingFloatMinor: 0,
      expectedCashMinor: 0,
      countedCashMinor: 0,
      shiftStatus: 'none',
      branches: const [],
      topItems: const [],
      recentOrders: const [],
      hourlyNetSales: _hourly(raw['hourly']),
      shiftCash: _shiftCash(raw['shift_cash']),
      range: range,
      rangeSupported: true,
      rangeStartLabel: start.isEmpty ? null : start,
      rangeEndLabel: end.isEmpty ? null : end,
    );
  }

  /// Reads the today-only `owner_daily_report` (RF-REPORT-001/002/003) and maps
  /// it. This is the compatibility path while `owner_report_range` (RF-REPORT-004)
  /// is not yet deployed; it always yields the `today` range. A missing
  /// `owner_daily_report` fails closed: the `sales_summary` fallback is refused
  /// (DASHBOARD-COLLECTED-LABEL-001).
  Future<DashboardReport> _loadDailyReport(
    SyncRpcTransport t,
    MembershipContext m,
    DashboardAnalyticsScope selected,
  ) async {
    final Object? raw;
    try {
      raw = await t.invoke('owner_daily_report', <String, dynamic>{
        'p_organization_id': m.organizationId,
        'p_restaurant_id': selected.restaurantId,
        'p_branch_id': selected.branchId,
      });
    } on SyncTransportException catch (e) {
      // DASHBOARD-COLLECTED-LABEL-001: a missing `owner_daily_report` no longer
      // falls back to `sales_summary`, whose all-tender gross was reported as
      // cash sales; it fails closed like every other transport failure.
      if (_isMissingRpc(e)) {
        throw const OwnerReportsException(
          'owner_daily_report missing; the sales_summary fallback is refused',
        );
      }
      throw const OwnerReportsException('owner_daily_report transport failure');
    }
    if (raw is! Map || raw['ok'] != true) {
      // A deployed RPC that REJECTED the caller (e.g. {ok:false,
      // error:'permission_denied'}) is NOT a missing-RPC case — fail closed,
      // never fall back and never fabricate.
      throw const OwnerReportsException('owner_daily_report rejected');
    }

    final currency = (raw['currency_code'] ?? '').toString();
    final today = raw['today'] is Map
        ? (raw['today'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};
    final prior = raw['prior_day'] is Map
        ? (raw['prior_day'] as Map).cast<String, dynamic>()
        : const <String, dynamic>{};

    return DashboardReport(
      readAt: DateTime.now().toUtc(),
      currencyCode: currency,
      businessDateLabel: (raw['business_date'] ?? '').toString(),
      // BILLED sales (orders + order_items) — split from collected payments.
      grossSalesMinor: _int(today['gross_minor']),
      netSalesMinor: _int(today['net_minor']),
      discountTotalMinor: _int(today['discount_minor']),
      voidCount: _int(today['void_count']),
      voidTotalMinor: _int(today['void_total_minor']),
      // COLLECTED payments — the real cash/tender figures (never = billed sales).
      collectedMinor: _int(today['collected_minor']),
      cashSalesMinor: _int(today['cash_minor']),
      lastCashPaymentMinor: _int(today['last_cash_payment_minor']),
      // Counts (feed the KPI cards + client-side avg-ticket = net // orderCount).
      orderCount: _int(today['order_count']),
      completedOrderCount: _int(today['completed_count']),
      openOrderCount: _int(today['open_count']),
      unpaidOrderCount: _int(today['unpaid_count']),
      // Per-method tender breakdown (cash-only today, but real when card/bit land).
      paymentMethods: _tenders(today['tenders'], currency),
      // Prior-day block -> KPI "vs yesterday" deltas (ComparisonDelta guards a
      // zero prior). CLIENT-B: `owner_daily_report.prior_day` carries ONLY
      // order_count / gross / net / cash — it has no completed or discount
      // figure for the prior day — so the two additive comparison fields stay
      // ABSENT here rather than being derived from a differently-defined
      // number. The comparison strip that needs them simply does not render.
      comparison: ReportComparison(
        grossSalesMinor: _int(prior['gross_minor']),
        netSalesMinor: _int(prior['net_minor']),
        orderCount: _int(prior['order_count']),
        cashSalesMinor: _int(prior['cash_minor']),
      ),
      // NOT sourced in Slice 1 — honest zero/empty (never fabricated). The RF-140
      // banner flags the live report as limited; the data-gated chart/cards hide.
      openingFloatMinor: 0,
      expectedCashMinor: 0,
      countedCashMinor: 0,
      shiftStatus: 'none',
      branches: const [],
      topItems: const [],
      recentOrders: const [],
      // RF-REPORT-002: TODAY's REAL sales-by-hour (billed net, integer minor). A
      // day with no sales / a malformed payload maps to empty, so the chart stays
      // hidden — never a fabricated or flat-zero curve.
      hourlyNetSales: _hourly(raw['hourly']),
      // RF-REPORT-003: TODAY's REAL shift/cash reconciliation (stored close
      // values). Null/malformed -> null, so the card hides (never fabricated).
      shiftCash: _shiftCash(raw['shift_cash']),
    );
  }

  /// Maps the RPC's `shift_cash` object (RF-REPORT-003 — TODAY's shift/cash
  /// reconciliation, integer minor) to [ShiftCash]. Non-map input yields null so
  /// the Overview card hides (never fabricated); a malformed nested shift is
  /// dropped rather than crashing.
  static ShiftCash? _shiftCash(Object? raw) {
    if (raw is! Map) return null;
    final recent = raw['recent_closed_shifts'];
    return ShiftCash(
      closedShiftCount: _int(raw['closed_shift_count']),
      openShiftCount: _int(raw['open_shift_count']),
      expectedCashMinor: _int(raw['expected_cash_minor']),
      countedCashMinor: _int(raw['counted_cash_minor']),
      varianceMinor: _int(raw['cash_variance_minor']),
      lastClosedShift: _closedShift(raw['last_closed_shift']),
      recentClosedShifts: recent is List
          ? recent
                .map(_closedShift)
                .whereType<ClosedShiftSummary>()
                .toList(growable: false)
          : const [],
    );
  }

  /// One `{shift_id, branch_name, closed_at, closed_by_name, expected/counted/
  /// variance minor}` row -> [ClosedShiftSummary]; null for a non-map. Timestamps
  /// are surfaced as plain strings (formatted for display upstream).
  static ClosedShiftSummary? _closedShift(Object? raw) {
    if (raw is! Map) return null;
    final opened = raw['opened_at'];
    return ClosedShiftSummary(
      shiftId: (raw['shift_id'] ?? '').toString(),
      branchName: (raw['branch_name'] ?? '').toString(),
      closedAtLabel: (raw['closed_at'] ?? '').toString(),
      openedAtLabel: opened == null ? null : opened.toString(),
      closedByName: (raw['closed_by_name'] ?? '').toString(),
      expectedCashMinor: _int(raw['expected_cash_minor']),
      countedCashMinor: _int(raw['counted_cash_minor']),
      varianceMinor: _int(raw['cash_variance_minor']),
      // RF-REPORT-004 per-shift detail — present only from owner_report_range;
      // ABSENT keys map to null so the today-only fallback hides these rows
      // (never a fabricated zero).
      openedByName: _nonEmptyOrNull(raw['opened_by_name']),
      openingFloatMinor: _intOrNull(raw['opening_float_minor']),
      durationMinutes: _intOrNull(raw['duration_minutes']),
      orderCount: _intOrNull(raw['order_count']),
      collectedMinor: _intOrNull(raw['collected_minor']),
      cashSalesMinor: _intOrNull(raw['cash_sales_minor']),
    );
  }

  /// Maps the RPC's `hourly: [{hour, net_minor}]` (RF-REPORT-002 — TODAY's
  /// branch-local sales-by-hour, integer minor) to the chart's [HourlyNetSales]
  /// rows (label `HH:00`). Non-list / malformed input, or a day with NO net sales
  /// in ANY hour, yields an EMPTY list so the data-gated chart stays hidden — the
  /// live-limited report never shows a fabricated or flat-zero curve.
  static List<HourlyNetSales> _hourly(Object? raw) {
    if (raw is! List) return const [];
    final rows = <HourlyNetSales>[];
    var anyNonZero = false;
    for (final row in raw) {
      if (row is! Map) continue;
      final hour = _int(row['hour']);
      if (hour < 0 || hour > 23) continue;
      final net = _int(row['net_minor']);
      if (net != 0) anyNonZero = true;
      rows.add(
        HourlyNetSales(
          hourLabel: '${hour.toString().padLeft(2, '0')}:00',
          netSalesMinor: net,
        ),
      );
    }
    return anyNonZero ? rows : const [];
  }

  /// Whether [e] means the RPC FUNCTION does not exist yet (a missing
  /// `owner_report_range` degrades the today view to `owner_daily_report`), as
  /// opposed to a permission / tenant / auth denial (which must stay fail-closed).
  ///
  /// NEVER treats an auth denial (SQLSTATE 42501 -> [SyncTransportErrorKind.auth])
  /// as missing — a denied caller must never be handed fallback data. Otherwise a
  /// PostgREST "could not find the function ... in the schema cache" (PGRST202, or
  /// the 404 some SDK versions surface) or a Postgres undefined-function message
  /// counts as missing.
  static bool _isMissingRpc(SyncTransportException e) {
    if (e.kind == SyncTransportErrorKind.auth) return false;
    final code = (e.code ?? '').toUpperCase();
    if (code == 'PGRST202' || code == '404') return true;
    final message = (e.message ?? '').toLowerCase();
    return message.contains('could not find the function') ||
        (message.contains('function') && message.contains('does not exist'));
  }

  /// Maps the RPC's `tenders: [{method, count, total_minor}]` to the report's
  /// payment-method rows. Non-list / malformed input yields an empty breakdown
  /// (honest, never fabricated).
  static List<PaymentMethodLine> _tenders(Object? raw, String currency) {
    if (raw is! List) return const [];
    final rows = <PaymentMethodLine>[];
    for (final row in raw) {
      if (row is! Map) continue;
      rows.add(
        PaymentMethodLine(
          method: (row['method'] ?? '').toString(),
          count: _int(row['count']),
          totalMinor: _int(row['total_minor']),
          currencyCode: currency,
        ),
      );
    }
    return rows;
  }

  static int _int(Object? value) =>
      value is int ? value : int.tryParse('$value') ?? 0;

  /// Like [_int] but returns null for an ABSENT/null value (so an optional field
  /// the payload does not carry — e.g. the today-only fallback's shift rows —
  /// stays null and its UI row hides, rather than showing a fabricated 0).
  static int? _intOrNull(Object? value) {
    if (value == null) return null;
    return value is int ? value : int.tryParse('$value');
  }

  /// A trimmed non-empty string, or null (so an absent/blank name hides).
  static String? _nonEmptyOrNull(Object? value) {
    final s = (value ?? '').toString().trim();
    return s.isEmpty ? null : s;
  }
}
