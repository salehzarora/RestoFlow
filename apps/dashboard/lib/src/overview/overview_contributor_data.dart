import 'package:restoflow_data_remote/restoflow_data_remote.dart';

import '../analytics/analytics_window.dart';
import '../analytics/dashboard_analytics_scope.dart';
import '../data/order_history_models.dart';
import '../data/owner_report_source.dart';
import '../data/owner_reports_repository.dart';

/// A single contribution to a metric, which can be smaller than the order
/// total (a split payment, a discount, or the lines of a particular product).
class OverviewContributor {
  const OverviewContributor({
    required this.orderId,
    required this.orderCode,
    required this.occurredAt,
    required this.branchName,
    required this.amountMinor,
    required this.currencyCode,
    this.method,
    this.quantity,
    this.demoOrder,
    this.paymentId,
    this.editNumber,
  });

  factory OverviewContributor.fromMap(Map<dynamic, dynamic> map) {
    final id = map['order_id'] as String;
    final receipt = map['receipt_number'] as String?;
    return OverviewContributor(
      orderId: id,
      orderCode:
          map['order_code'] as String? ??
          (receipt == null || receipt.isEmpty ? id : receipt),
      occurredAt: map['occurred_at'] as String,
      branchName: map['branch_name'] as String,
      amountMinor: map['amount_minor'] as int,
      currencyCode: map['currency_code'] as String,
      method: map['method'] as String?,
      paymentId: map['payment_id'] as String?,
      editNumber: map['edit_number'] as int?,
      quantity: map['quantity'] as int?,
    );
  }

  final String orderId;
  final String orderCode;
  final String occurredAt;
  final String branchName;
  final int amountMinor;
  final String currencyCode;
  final String? method;
  final String? paymentId;
  final int? editNumber;
  final int? quantity;
  final ReportOrder? demoOrder;
}

typedef ContributorPage = ({
  List<OverviewContributor> rows,
  String? nextCursor,
});

bool isPaymentContribution(String metric) =>
    const {'cash', 'collected', 'last_cash', 'tender'}.contains(metric);

Future<ContributorPage> readOverviewContributors({
  required SyncRpcTransport transport,
  required DashboardAnalyticsScope scope,
  required AnalyticsWindow window,
  required String metric,
  String? filter,
  String? cursor,
  String? currencyCode,
}) async {
  final raw = await transport.invoke('owner_overview_contributors', {
    'p_organization_id': scope.organizationId,
    'p_restaurant_id': scope.restaurantId,
    'p_branch_id': scope.branchId,
    ...analyticsWindowParams(window),
    'p_metric': metric,
    'p_filter': filter,
    'p_limit': 25,
    'p_cursor': cursor,
    if (currencyCode != null) 'p_currency_code': currencyCode,
  });
  if (raw is! Map || raw['ok'] != true || raw['rows'] is! List) {
    throw const FormatException('Invalid contributor page');
  }
  return (
    rows: [
      for (final row in raw['rows'] as List)
        OverviewContributor.fromMap(row as Map),
    ],
    nextCursor: raw['next_cursor'] as String?,
  );
}

/// Today is the only built-in demo window with an actual order ledger.
/// Illustrative charts and historical aggregate fixtures cannot be itemised.
ContributorPage? demoContributors(
  OwnerReportDataset data,
  AnalyticsWindow window,
  String metric,
  String? filter,
) {
  if (window.wire != 'today' ||
      metric == 'hour' ||
      metric == 'channel' ||
      metric.startsWith('prior_') ||
      metric.endsWith('_so_far') ||
      metric == 'edit_activity') {
    return null;
  }
  final payments = isPaymentContribution(metric);
  final rows = <OverviewContributor>[];
  for (final order in data.orders) {
    final sale = order.status.isSale;
    final lines = order.lines.where((line) => line.itemName == filter);
    final matches = switch (metric) {
      'orders' || 'gross' || 'net' || 'average' => sale,
      'completed' => order.status.isCompleted,
      'open' => sale && !order.status.isCompleted,
      'unpaid' => sale && !order.isPaid,
      'discounts' => sale && order.discountMinor != 0,
      'voids' => order.status == ReportOrderStatus.voided,
      'cash' || 'collected' || 'last_cash' => sale && order.isPaid,
      'tender' => sale && order.isPaid && filter == 'cash',
      'order_type' =>
        sale && filter == (order.isDineIn ? 'dine_in' : 'takeaway'),
      'branch' => sale && order.branchName == filter,
      'item' => sale && lines.isNotEmpty,
      _ => false,
    };
    if (!matches) continue;
    final amount = switch (metric) {
      'gross' => order.grossMinor,
      'discounts' => order.discountMinor,
      'item' => lines.fold<int>(0, (sum, line) => sum + line.netMinor),
      _ when payments => order.payment!.amountMinor,
      _ => order.netMinor,
    };
    final time = payments ? order.payment!.paidAtLabel : order.placedAtLabel;
    rows.add(
      OverviewContributor(
        orderId: order.orderNumber,
        orderCode: order.orderNumber,
        branchName: order.branchName,
        occurredAt: '${data.businessDateLabel}T$time',
        amountMinor: amount,
        currencyCode: data.currencyCode,
        method: payments ? 'cash' : null,
        quantity: metric == 'item'
            ? lines.fold<int>(0, (sum, line) => sum + line.quantity)
            : null,
        demoOrder: order,
      ),
    );
  }
  rows.sort((a, b) {
    final byTime = b.occurredAt.compareTo(a.occurredAt);
    return byTime == 0 ? b.orderId.compareTo(a.orderId) : byTime;
  });
  return (
    rows: metric == 'last_cash' ? rows.take(1).toList() : rows,
    nextCursor: null,
  );
}

OrderDetail demoContributorDetail(OverviewContributor row) {
  final order = row.demoOrder!;
  return OrderDetail(
    orderId: order.orderNumber,
    orderCode: order.orderNumber,
    status: order.status.wireName,
    orderType: order.isDineIn ? 'dine_in' : 'takeaway',
    currencyCode: row.currencyCode,
    subtotalMinor: order.grossMinor,
    discountTotalMinor: order.discountMinor,
    grandTotalMinor: order.netMinor,
    taxTotalMinor: 0,
    tableLabel: order.tableLabel,
    branchName: order.branchName,
    createdAtLabel: '${row.occurredAt.split('T').first} ${order.placedAtLabel}',
    items: [
      for (final line in order.lines)
        OrderDetailItem(
          name: line.itemName,
          quantity: line.quantity,
          unitPriceMinor: line.unitPriceMinor,
          lineDiscountMinor: line.lineDiscountMinor,
          lineTotalMinor: line.netMinor,
        ),
    ],
    payments: [
      if (order.payment case final payment?)
        OrderPayment(
          method: 'cash',
          status: 'completed',
          amountMinor: payment.amountMinor,
          tenderedMinor: payment.tenderedMinor,
          changeMinor: payment.changeMinor,
          createdAtLabel: payment.paidAtLabel,
        ),
    ],
  );
}

Future<ContributorPage?> loadOverviewPage({
  required bool isDemo,
  required OwnerReportsRepository? demoRepository,
  required SyncRpcTransport? transport,
  required DashboardAnalyticsScope? scope,
  required String? membershipOrganizationId,
  required AnalyticsWindow window,
  required String metric,
  String? filter,
  String? cursor,
  String? currencyCode,
}) async {
  if (isDemo) {
    final repo = demoRepository;
    if (repo is! DemoOwnerReportsRepository) return null;
    final data = repo.dataset ?? demoOwnerReportDataset();
    if (currencyCode != null && currencyCode != data.currencyCode) {
      return (rows: <OverviewContributor>[], nextCursor: null);
    }
    return demoContributors(data, window, metric, filter);
  }

  if (scope == null ||
      membershipOrganizationId != scope.organizationId ||
      transport == null) {
    throw StateError('Missing contributor read scope');
  }
  try {
    return await readOverviewContributors(
      transport: transport,
      scope: scope,
      window: window,
      metric: metric,
      filter: filter,
      cursor: cursor,
      currencyCode: currencyCode,
    );
  } on SyncTransportException catch (error) {
    if (error.kind != SyncTransportErrorKind.auth &&
        const {'PGRST202', '404'}.contains(error.code)) {
      return null;
    }
    rethrow;
  }
}
