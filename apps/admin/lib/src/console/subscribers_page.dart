/// The Platform Console SUBSCRIBERS page (ADMIN-125C.2).
///
/// Consumes `public.platform_admin_list_subscribers`. "Subscriber" is the
/// owner-facing name for the existing ORGANIZATION tenant — not a new entity.
///
/// Search, filters, sort and paging all happen ON THE SERVER. That is not a
/// performance nicety: the console is cross-tenant, so pulling every
/// organization down to filter in the browser would mean shipping the whole
/// tenant list to the client on every visit, and the audit log would record one
/// undifferentiated "read everything" instead of the narrow read the operator
/// actually made.
///
/// Row taps open the detail BY `organization_id`. The pre-125C.2 client mapped
/// organizations without their id at all, which is precisely why no detail view
/// could exist.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/console_models.dart';
import '../state/platform_admin_providers.dart';
import 'console_widgets.dart';
import 'hub_widgets.dart';

/// The plan codes offered in the plan filter. `plans` is a tiny, stable seed
/// table (`free`, `basic`); the console does not read it separately just to
/// populate a two-item dropdown, and an unknown code simply matches nothing.
const List<String> kKnownPlanCodes = <String>['free', 'basic'];

class ConsoleSubscribersPage extends ConsumerWidget {
  const ConsoleSubscribersPage({required this.onOpenSubscriber, super.key});

  /// Opens the read-only detail for an organization id.
  final void Function(String organizationId) onOpenSubscriber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(subscriberQueryProvider);
    final async = ref.watch(subscriberPageProvider(query));

    void setQuery(SubscriberQuery next) =>
        ref.read(subscriberQueryProvider.notifier).state = next;

    final filters = ConsoleFilterBar(
      isFiltered:
          query.search != null ||
          query.organizationStatus != null ||
          query.planCode != null ||
          query.subscriptionStatus != null ||
          query.sort != SubscriberSort.nameAsc,
      onClear: () => setQuery(const SubscriberQuery()),
      children: [
        ConsoleSearchField(
          fieldKey: const Key('subscribers-search'),
          value: query.search,
          // Every filter change rewinds to page 1: keeping the old offset after
          // narrowing the results is how a console shows a blank page over data
          // that is definitely there.
          onSubmitted: (value) =>
              setQuery(query.copyWith(search: value).resetToFirstPage()),
        ),
        ConsoleFilterDropdown<String>(
          key: const Key('subscribers-org-status-filter'),
          label: l10n.adminFilterOrganizationStatus,
          value: query.organizationStatus,
          options: kOrganizationStatuses,
          labelOf: (status) => localizedStatus(l10n, status),
          onChanged: (value) => setQuery(
            query.copyWith(organizationStatus: value).resetToFirstPage(),
          ),
        ),
        ConsoleFilterDropdown<String>(
          key: const Key('subscribers-plan-filter'),
          label: l10n.adminPlanLabel,
          value: query.planCode,
          options: kKnownPlanCodes,
          labelOf: (code) => code,
          onChanged: (value) =>
              setQuery(query.copyWith(planCode: value).resetToFirstPage()),
        ),
        ConsoleFilterDropdown<String>(
          key: const Key('subscribers-subscription-status-filter'),
          label: l10n.adminFilterSubscriptionStatus,
          value: query.subscriptionStatus,
          options: kSubscriptionStatuses,
          labelOf: (status) => subscriptionStatusLabel(l10n, status),
          onChanged: (value) => setQuery(
            query.copyWith(subscriptionStatus: value).resetToFirstPage(),
          ),
        ),
        ConsoleFilterDropdown<SubscriberSort>(
          key: const Key('subscribers-sort'),
          label: l10n.adminSortLabel,
          value: query.sort == SubscriberSort.nameAsc ? null : query.sort,
          options: SubscriberSort.values
              .where((sort) => sort != SubscriberSort.nameAsc)
              .toList(growable: false),
          allLabel: l10n.adminSortNameAsc,
          labelOf: (sort) => _sortLabel(l10n, sort),
          onChanged: (value) => setQuery(
            query
                .copyWith(sort: value ?? SubscriberSort.nameAsc)
                .resetToFirstPage(),
          ),
        ),
      ],
    );

    return ConsolePage(
      title: l10n.adminNavSubscribers,
      subtitle: context.tr(
        'كل المؤسسات المسجّلة، بما فيها المؤسسات التي لم تختر باقة بعد. افتح المؤسسة للاطّلاع على مطاعمها وبيانات المالك.',
        'כל הארגונים, כולל ארגונים ללא תוכנית. יש לבחור ארגון לצפייה במסעדות ובפרטי הבעלים.',
        'All organizations, including those without a plan. Open an organization to see its restaurants and owner contacts.',
      ),
      icon: Icons.domain_outlined,
      children: [
        HubPanel(child: filters),
        const SizedBox(height: RestoflowSpacing.lg),
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.only(top: RestoflowSpacing.xl),
            child: ConsoleLoading(),
          ),
          error: (error, _) => Padding(
            padding: const EdgeInsets.only(top: RestoflowSpacing.xl),
            child: ConsoleErrorView(
              error: error,
              onRetry: () => ref.invalidate(subscriberPageProvider(query)),
            ),
          ),
          data: (page) => page.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(top: RestoflowSpacing.xl),
                  child: ConsoleEmpty(
                    stateKey: const Key('subscribers-empty'),
                    message: l10n.adminNoSubscribers,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HubPanel(
                      key: const Key('subscribers-card'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          HubHeading(
                            context.tr('المؤسسات', 'ארגונים', 'Organizations'),
                            icon: Icons.domain_outlined,
                            trailing: SignalPill(grouped(page.totalCount)),
                          ),
                          smallGap,
                          for (final row in page.rows) ...[
                            const Divider(color: divider, height: 1),
                            _SubscriberTile(
                              row: row,
                              l10n: l10n,
                              onTap: () => onOpenSubscriber(row.organizationId),
                            ),
                          ],
                        ],
                      ),
                    ),
                    ConsolePaginationBar(
                      firstRowNumber: page.firstRowNumber,
                      lastRowNumber: page.lastRowNumber,
                      totalCount: page.totalCount,
                      onPrevious: page.hasPrevious
                          ? () => setQuery(
                              query.copyWith(
                                offset: (query.offset - query.limit).clamp(
                                  0,
                                  1 << 30,
                                ),
                              ),
                            )
                          : null,
                      onNext: page.hasNext
                          ? () => setQuery(
                              query.copyWith(
                                offset: query.offset + query.limit,
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _SubscriberTile extends StatelessWidget {
  const _SubscriberTile({
    required this.row,
    required this.l10n,
    required this.onTap,
  });

  final SubscriberRow row;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final meta = <String>[
      '${l10n.adminKpiRestaurants}: ${grouped(row.restaurantsCount)}',
      '${l10n.adminBranchesLabel}: ${grouped(row.branchesCount)}',
      '${l10n.adminMembersLabel}: ${grouped(row.activeMembershipsCount)}',
      '${l10n.adminCreatedLabel} ${row.createdAtLabel}',
      '${l10n.adminDefaultCurrency}: ${row.defaultCurrency}',
      if (row.currentPeriodEndLabel case final end?)
        '${l10n.adminPeriodEnd}: $end',
    ];
    final facts = <Widget>[
      _LabeledValue(
        label: l10n.adminOrganizationHeading,
        child: ConsoleStatusPill(status: row.organizationStatus),
      ),
      if (row.hasSubscription)
        _LabeledValue(
          label: l10n.adminPlanLabel,
          child: Text(
            row.planDisplayName ?? row.planCode ?? context.unknown,
            style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
          ),
        ),
      _LabeledValue(
        label: l10n.adminSubscriptionHeading,
        child: row.subscriptionStatus == null
            ? RestoflowStatusPill(
                key: Key('subscriber-no-subscription-${row.organizationId}'),
                label: l10n.adminNoSubscription,
              )
            : RestoflowStatusPill(
                label: subscriptionStatusLabel(l10n, row.subscriptionStatus!),
                tone: statusTone(row.subscriptionStatus!),
              ),
      ),
    ];
    return LayoutBuilder(
      key: Key('subscriber-row-${row.organizationId}'),
      builder: (context, constraints) {
        if (constraints.maxWidth >= 740 &&
            MediaQuery.textScalerOf(context).scale(12) <= 16) {
          return ConsoleListRow(
            title: row.organizationName,
            meta: meta,
            onTap: onTap,
            // Cap each fact separately so long plan names can wrap without
            // taking half the available width from the organization title.
            trailing: [
              for (final fact in facts)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: fact,
                ),
            ],
          );
        }
        // The statuses get a full-width second line on compact screens.
        return InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConsoleListRow(
                  title: row.organizationName,
                  meta: meta,
                  trailing: const [Icon(Icons.chevron_right, color: pine)],
                ),
                Wrap(spacing: 12, runSpacing: 8, children: facts),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LabeledValue extends StatelessWidget {
  const _LabeledValue({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: steel),
        ),
        const SizedBox(height: 4),
        child,
      ],
    ),
  );
}

/// Arabic uses a different form of "active" for subscriptions and organizations.
String subscriptionStatusLabel(AppLocalizations l10n, String status) =>
    status == 'active'
    ? l10n.adminSubStatusActive
    : localizedStatus(l10n, status);

String _sortLabel(AppLocalizations l10n, SubscriberSort sort) => switch (sort) {
  SubscriberSort.nameAsc => l10n.adminSortNameAsc,
  SubscriberSort.nameDesc => l10n.adminSortNameDesc,
  SubscriberSort.createdAsc => l10n.adminSortOldestFirst,
  SubscriberSort.createdDesc => l10n.adminSortNewestFirst,
  SubscriberSort.periodEndAsc => l10n.adminSortPeriodEndAsc,
  SubscriberSort.periodEndDesc => l10n.adminSortPeriodEndDesc,
};
