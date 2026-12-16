/// Reporting and branch signals load independently from the tenant counts.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/console_models.dart';
import '../state/platform_admin_providers.dart';
import 'console_widgets.dart';
import 'hub_widgets.dart';
import 'operations_page.dart';
import 'pulse.dart';
import 'restaurants_page.dart' show CurrencyTotalsStrip;

class ConsoleOverviewPage extends ConsumerWidget {
  const ConsoleOverviewPage({required this.navigate, super.key});
  final Navigate navigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(consoleOverviewProvider);
    void refresh() => ref.invalidate(consoleOverviewProvider);

    return async.when(
      loading: ConsoleLoading.new,
      error: (error, _) => ConsoleErrorView(error: error, onRetry: refresh),
      data: (overview) =>
          _Content(overview: overview, l10n: l10n, navigate: navigate),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.overview,
    required this.l10n,
    required this.navigate,
  });
  final Navigate navigate;

  final ConsoleOverview overview;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    // The server's own "as of" day, so the operator sees the BACKEND's clock
    // rather than this device's.
    final asOf = '${l10n.adminOverviewAsOf} ${overview.serverDateLabel}';

    if (overview.isEmpty) {
      return ConsolePage(
        title: l10n.adminOverviewTitle,
        subtitle: asOf,
        icon: Icons.insights_outlined,
        headerKey: const Key('platform-overview-title'),
        children: [ConsoleEmpty(message: l10n.adminEmpty)],
      );
    }

    VoidCallback subscribers({String? status, String? org}) =>
        () => navigate(
          ConsoleSection.subscribers,
          subscribers: SubscriberQuery(
            subscriptionStatus: status,
            organizationStatus: org,
          ),
        );
    final platformCards = <Widget>[
      RestoflowMetricCard(
        key: const Key('kpi-organizations'),
        label: context.tr('المؤسسات', 'ארגונים', 'Organizations'),
        onTap: subscribers(),
        value: grouped(overview.organizationsTotal),
        caption: '${l10n.adminActiveLabel}: ${overview.organizationsActive}',
        icon: Icons.domain_outlined,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-suspended-organizations'),
        label: l10n.adminKpiSuspendedOrganizations,
        onTap: subscribers(org: 'suspended'),
        value: grouped(overview.organizationsSuspended),
        icon: Icons.pause_circle_outline,
        // Toned only when there is actually something suspended: a permanently
        // red zero trains the operator to ignore the card.
        tone: overview.organizationsSuspended > 0
            ? RestoflowTone.danger
            : RestoflowTone.neutral,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-restaurants'),
        label: l10n.adminKpiRestaurants,
        onTap: () => navigate(ConsoleSection.restaurants),
        value: grouped(overview.restaurantsTotal),
        icon: Icons.restaurant_outlined,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-branches'),
        label: l10n.adminKpiBranches,
        onTap: () =>
            navigate(ConsoleSection.restaurants, filter: HubFilter.branches),
        value: grouped(overview.branchesTotal),
        icon: Icons.store_mall_directory_outlined,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-active-memberships'),
        label: l10n.adminKpiActiveMemberships,
        onTap: subscribers(),
        value: grouped(overview.activeMembershipsTotal),
        icon: Icons.badge_outlined,
      ),
    ];

    final subscriptionCards = <Widget>[
      RestoflowMetricCard(
        key: const Key('kpi-subscriptions-trialing'),
        label: l10n.adminSubStatusTrialing,
        onTap: subscribers(status: 'trialing'),
        value: grouped(overview.subscriptionsTrialing),
        icon: Icons.hourglass_bottom_outlined,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-subscriptions-active'),
        label: l10n.adminSubStatusActive,
        onTap: subscribers(status: 'active'),
        value: grouped(overview.subscriptionsActive),
        icon: Icons.verified_outlined,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-subscriptions-past-due'),
        label: l10n.adminSubStatusPastDue,
        onTap: subscribers(status: 'past_due'),
        value: grouped(overview.subscriptionsPastDue),
        icon: Icons.schedule_outlined,
        tone: overview.subscriptionsPastDue > 0
            ? RestoflowTone.warning
            : RestoflowTone.neutral,
      ),
      RestoflowMetricCard(
        key: const Key('kpi-subscriptions-canceled'),
        label: l10n.adminSubStatusCanceled,
        onTap: subscribers(status: 'canceled'),
        value: grouped(overview.subscriptionsCanceled),
        icon: Icons.cancel_outlined,
      ),
    ];

    return ConsolePage(
      title: l10n.adminOverviewTitle,
      subtitle: asOf,
      icon: Icons.insights_outlined,
      headerKey: const Key('platform-overview-title'),
      children: [
        HubSnapshot((data) => Pulse(data, navigate)),
        gap,
        // The original owner/contact summary rejects >200 matches. The
        // period chart above already groups the full paged set by currency.
        if (overview.restaurantsTotal <= 200)
          HubPanel(child: const _SalesTodayByCurrency()),
        gap,
        HubHeading(
          context.tr('حسابات المنصة', 'חשבונות בפלטפורמה', 'Platform accounts'),
          icon: Icons.domain_outlined,
        ),
        smallGap,
        ConsoleMetricGrid(cards: platformCards),
        const SizedBox(height: RestoflowSpacing.xl),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            l10n.adminSubscriptionsHeading,
            key: const Key('subscriptions-heading'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: RestoflowSpacing.md),
        // Four zeros with no explanation read like a billing outage. Production
        // has simply never had a plan assigned, so say that instead.
        if (overview.hasNoSubscriptions) ...[
          RestoflowNoticeBanner(
            key: const Key('no-subscriptions-notice'),
            title: l10n.adminNoSubscriptionsConfiguredTitle,
            body: l10n.adminNoSubscriptionsConfiguredBody,
          ),
          const SizedBox(height: RestoflowSpacing.md),
        ],
        ConsoleMetricGrid(cards: subscriptionCards),
        const SizedBox(height: RestoflowSpacing.xl),
      ],
    );
  }
}

/// Today's trading across the platform, grouped BY CURRENCY.
///
/// A SEPARATE read from the counts above, rendered independently: if it fails
/// or is slow it must not take the Overview's tenant counts down with it, and a
/// missing sales figure is far less serious than a missing tenant count.
///
/// There is deliberately no combined total. The platform trades in several
/// currencies and this system holds no exchange rate, so one number spanning
/// them would be wrong in every one of them.
class _SalesTodayByCurrency extends ConsumerWidget {
  const _SalesTodayByCurrency();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A page-size of 200 is the server's own cap; the totals it returns cover
    // the whole filtered set regardless of the page, so this is one read.
    const query = RestaurantOperationsQuery(limit: 200);
    final async = ref.watch(restaurantOperationsPageProvider(query));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (e, stack) => Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            context.tr(
              'تعذّر تحميل مبيعات اليوم.',
              'לא ניתן לטעון את מכירות היום.',
              'Today’s sales are unavailable.',
            ),
          ),
          TextButton(
            onPressed: () =>
                ref.invalidate(restaurantOperationsPageProvider(query)),
            child: Text(AppLocalizations.of(context).adminRetry),
          ),
        ],
      ),
      data: (page) => CurrencyTotalsStrip(
        totals: page.totalsByCurrency,
        keyPrefix: 'overview',
      ),
    );
  }
}
