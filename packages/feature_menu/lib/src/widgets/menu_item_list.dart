import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/minor_money.dart';
import '../data/menu_catalog.dart';
import 'menu_workspace_labels.dart';
import '../models/menu_entity_type.dart';
import '../models/menu_item.dart';
import '../models/menu_scope.dart';
import '../models/menu_snapshot.dart';
import '../screens/item_editor_screen.dart';
import '../state/menu_providers.dart';
import 'menu_badges.dart';
import 'menu_components.dart';
import 'menu_entity_forms.dart';
import 'menu_item_thumbnail.dart';
import 'menu_panel_header.dart';
import 'menu_reorder.dart';

/// The items detail panel for the selected category (RF-111 + menu/media
/// sprint Part F — a product-catalog read): rows carry a real image thumbnail
/// (signed-URL via the surface's storage seam, placeholder fallback), the
/// name, a prominent price, active/scope badges, localized tag tone pills,
/// and a compact modifier-group count. Opening an item raises [onOpenEditor]
/// (the in-place editor), never a route.
class MenuItemList extends ConsumerWidget {
  const MenuItemList({
    required this.snapshot,
    required this.categoryId,
    required this.scope,
    required this.onOpenEditor,
    required this.query,
    required this.filter,
    this.catalog,
    this.onDuplicate,
    this.review = false,
    this.across = false,
    super.key,
  });

  final MenuSnapshot snapshot;
  final String categoryId;
  final MenuScope scope;
  final ValueChanged<MenuEditorTarget> onOpenEditor;
  final String query;
  final MenuActiveFilter filter;
  final MenuCatalog? catalog;
  final ValueChanged<MenuItem>? onDuplicate;
  final bool review, across;

  /// RESTAURANT-OPERATIONS-V1-001: flips the item's availability in the ACTIVE
  /// branch. Distinct from delete/archive/edit — a day-to-day operational
  /// state the manager toggles without touching the item definition.
  Future<void> _setAvailability(
    BuildContext context,
    WidgetRef ref,
    MenuItem item, {
    required String availability,
    String? reason,
  }) async {
    final l10n = AppLocalizations.of(context);
    final outcome = await ref
        .read(menuWriteControllerProvider)
        .setItemAvailability(
          menuItemId: item.id,
          // The item's sibling owner is this category — refuse the flip while
          // this category's items are mid-reorder.
          menuCategoryId: item.menuCategoryId,
          availability: availability,
          reason: reason,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome.fold(
            (_) => l10n.menuAvailabilityUpdated,
            (_) => l10n.menuAvailabilityUpdateFailed,
          ),
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    MenuItem item,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (!await showMenuDeleteConfirm(context)) return;
    final outcome = await ref
        .read(menuWriteControllerProvider)
        .softDelete(
          entity: MenuEntityType.item,
          id: item.id,
          // Items' sibling owner is their category — the same scope this list's
          // reorder guards, so the delete is refused mid-reorder.
          parentId: item.menuCategoryId,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome.fold(
            (_) => l10n.menuDeletedSnack,
            (_) => l10n.menuWriteProblem,
          ),
        ),
      ),
    );
  }

  /// MENU-ORDER-001 (Codex): the exact sibling scope this list reorders — the
  /// items of THIS category. Distinct per category, so reordering one category's
  /// items never blocks another's.
  MenuReorderScope get _reorderScope => MenuReorderScope(
    organizationId: scope.organizationId,
    restaurantId: scope.restaurantId,
    branchId: scope.branchId,
    entity: MenuEntityType.item,
    parentId: categoryId, // the items' sibling owner is their category
  );

  void _reorder(
    BuildContext context,
    WidgetRef ref,
    List<MenuItem> items,
    int oldIndex,
    int newIndex,
  ) {
    final l10n = AppLocalizations.of(context);
    final ids = menuReorderedIds(
      [for (final i in items) i.id],
      oldIndex,
      newIndex,
    );
    // MENU-ORDER-001 (Codex #4): controller-owned lifecycle on the provider Ref
    // — no WidgetRef-after-await, no latch leak on disposal (see category list).
    ref
        .read(menuWriteControllerProvider)
        .reorderScoped(scope: _reorderScope, orderedIds: ids)
        .then((outcome) {
          if (outcome != null && !outcome.isSuccess && context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(l10n.menuWriteProblem)));
          }
        });
  }

  Widget _tile(
    BuildContext context,
    WidgetRef ref,
    MenuItem item, {
    int? reorderIndex,
  }) {
    final index = catalog;
    final hit = menuSearchKey(query);
    final groups = index?.additions[item.id] ?? [];
    final match = groups
        .expand((m) => [m.group.name, ...m.options.map((o) => o.name)])
        .where((n) => hit.isNotEmpty && menuSearchKey(n).contains(hit))
        .toSet();
    final summary = <String>[
      if (across && index != null) index.categories[item.menuCategoryId]!.name,
      if (match.isNotEmpty)
        ...match
      else if (groups.isNotEmpty)
        ...groups.map((t) => t.group.name).take(3),
    ];
    return _ItemTile(
      summary: summary.join(' · '),
      warnings: review
          ? index?.findings[item.id]?.map(context.findingLabel).join(' · ')
          : null,
      onDuplicate: onDuplicate == null ? null : () => onDuplicate!(item),
      item: item,
      // Live (non-deleted) modifier groups from the snapshot the screen
      // already holds — no extra read.
      modifierGroupCount: snapshot.modifiersForItem(item.id).length,
      // Availability is PER-BRANCH: with no branch in scope there is no single
      // truthful state, so the control is withheld (an honest hint replaces it).
      branchScoped: scope.branchId != null,
      onTap: () => onOpenEditor(MenuEditorTarget(item: item)),
      onEdit: () => onOpenEditor(MenuEditorTarget(item: item)),
      onDelete: () => _delete(context, ref, item),
      onSetAvailability: (availability, reason) => _setAvailability(
        context,
        ref,
        item,
        availability: availability,
        reason: reason,
      ),
      reorderIndex: reorderIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final needle = query.trim();
    final all = across
        ? (catalog ?? MenuCatalog(snapshot, scope)).results(
            query,
            review: review,
          )
        : snapshot.itemsForCategory(categoryId);
    final items = all
        .where(
          (i) =>
              menuFilterAllows(filter, i.isActive) &&
              (across ||
                  needle.isEmpty ||
                  i.name.toLowerCase().contains(needle.toLowerCase())),
        )
        .toList();
    // MENU-ORDER-001: drag-reorder only when the COMPLETE set of the category's
    // items is shown (no active search/filter) — reorder rewrites the whole set.
    final canReorder =
        !across &&
        needle.isEmpty &&
        filter == MenuActiveFilter.all &&
        items.length == all.length &&
        items.every((i) => i.branchId == scope.branchId);

    final Widget body;
    if (all.isEmpty && !across) {
      body = MenuStateView(
        icon: Icons.restaurant_menu_outlined,
        title: l10n.menuEmptyItems,
        body: l10n.menuEmptyItemsBody,
      );
    } else if (items.isEmpty) {
      body = MenuStateView(
        icon: Icons.search_off,
        title: review && needle.isEmpty && filter == MenuActiveFilter.all
            ? context.menuText("لا توجد ملاحظات", "אין הערות", "No findings")
            : l10n.menuNoResults,
        body: l10n.menuNoResultsBody,
      );
    } else if (canReorder) {
      body = ReorderableListView.builder(
        padding: const EdgeInsets.all(RestoflowSpacing.sm),
        buildDefaultDragHandles: false,
        itemCount: items.length,
        // onReorder is the stable callback (see menu_category_list.dart);
        // onReorderItem is too new to depend on across the toolchain.
        // ignore: deprecated_member_use
        onReorder: (oldIndex, newIndex) =>
            _reorder(context, ref, items, oldIndex, newIndex),
        itemBuilder: (context, index) => Padding(
          key: ValueKey(items[index].id),
          padding: const EdgeInsets.only(bottom: RestoflowSpacing.xs),
          child: _tile(context, ref, items[index], reorderIndex: index),
        ),
      );
    } else {
      body = ListView.separated(
        padding: const EdgeInsets.all(RestoflowSpacing.sm),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: RestoflowSpacing.xs),
        itemBuilder: (context, index) => _tile(context, ref, items[index]),
      );
    }

    // MENU-ORDER-001 (Codex #5/#7): disable THIS category's item controls while
    // its reorder persists (no second drag, no stale edit before reconcile).
    final reordering = ref.watch(menuReorderInFlightProvider(_reorderScope));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MenuPanelHeader(
          title: across
              ? "${review ? context.reviewTitle : context.allSections} · ${dashboardCount(items.length)}"
              : l10n.menuItemsHeading,
          actionLabel: l10n.menuAddItem,
          // MENU-ORDER-001 (Codex #5): the ADD control lives in the header, OUTSIDE
          // the list IgnorePointer — disable it too while THIS category's item
          // reorder persists (a null onAction hides the button; zero write calls).
          onAction: reordering || across
              ? null
              : () => onOpenEditor(MenuEditorTarget(categoryId: categoryId)),
        ),
        const Divider(height: 1),
        Expanded(
          child: IgnorePointer(
            ignoring: reordering,
            child: Opacity(opacity: reordering ? 0.6 : 1.0, child: body),
          ),
        ),
      ],
    );
  }
}

PopupMenuItem<String> _availabilityEntry({
  required String value,
  required String label,
  required bool selected,
}) => PopupMenuItem<String>(
  value: value,
  child: Row(
    children: [
      Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
        size: 18,
      ),
      const SizedBox(width: RestoflowSpacing.sm),
      Text(label),
    ],
  ),
);

class _ItemTile extends StatelessWidget {
  const _ItemTile({
    required this.item,
    required this.summary,
    required this.warnings,
    required this.onDuplicate,
    required this.modifierGroupCount,
    required this.branchScoped,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
    required this.onSetAvailability,
    this.reorderIndex,
  });

  final MenuItem item;
  final String summary;
  final String? warnings;
  final VoidCallback? onDuplicate;

  /// Live modifier groups on this item (0 = no indicator).
  final int modifierGroupCount;

  /// Whether the active scope names a branch (availability is per-branch).
  final bool branchScoped;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String availability, String? reason) onSetAvailability;

  /// MENU-ORDER-001: when non-null this tile is inside a reorderable list and
  /// shows a leading drag handle bound to this index.
  final int? reorderIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final compact = MediaQuery.sizeOf(context).width < 560;
    final priceAndStock = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 108),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatMenuPriceLabel(item.basePriceMinor, item.currencyCode),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (branchScoped && onDuplicate != null && item.isActive)
            PopupMenuButton<String>(
              key: Key(
                item.isUnavailableInBranch
                    ? 'menu-availability-pill-${item.id}'
                    : 'menu-quick-stock-${item.id}',
              ),
              tooltip: context.menuText(
                'توفّر هذا الفرع',
                'זמינות בסניף',
                'Branch availability',
              ),
              onSelected: (v) => onSetAvailability(
                v == 'available' ? 'available' : 'unavailable',
                v == 'available' ? null : v,
              ),
              itemBuilder: (_) => [
                _availabilityEntry(
                  value: 'available',
                  label: l10n.menuAvailabilityAvailable,
                  selected: !item.isUnavailableInBranch,
                ),
                _availabilityEntry(
                  value: 'sold_out',
                  label: l10n.menuAvailabilitySoldOut,
                  selected: item.availabilityReason == 'sold_out',
                ),
                _availabilityEntry(
                  value: 'paused',
                  label: l10n.menuAvailabilityPaused,
                  selected: item.availabilityReason == 'paused',
                ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        item.isUnavailableInBranch
                            ? (item.availabilityReason == 'paused'
                                  ? l10n.menuAvailabilityPaused
                                  : l10n.menuAvailabilitySoldOut)
                            : context.menuText(
                                'متاح بالفرع',
                                'זמין בסניף',
                                'Available here',
                              ),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: item.isUnavailableInBranch
                              ? scheme.error
                              : scheme.primary,
                        ),
                      ),
                    ),
                    const Icon(Icons.expand_more, size: 16),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    return Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(RestoflowRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(RestoflowRadii.md),
        child: Padding(
          padding: const EdgeInsets.all(RestoflowSpacing.sm),
          child: Row(
            children: [
              if (reorderIndex != null) ...[
                ReorderableDragStartListener(
                  index: reorderIndex!,
                  child: Icon(
                    Icons.drag_indicator,
                    size: RestoflowIconSizes.md,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: RestoflowSpacing.sm),
              ],
              // Real thumbnail when this surface has image storage wired and
              // the item carries an image; the familiar placeholder otherwise.
              MenuItemThumbnail(item: item, size: compact ? 44 : 60),
              const SizedBox(width: RestoflowSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (summary.isNotEmpty)
                      Text(
                        summary,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (warnings != null && warnings!.isNotEmpty)
                      Text(
                        warnings!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    if (compact) priceAndStock,
                    if (item.description != null &&
                        item.description!.trim().isNotEmpty) ...[
                      const SizedBox(height: RestoflowSpacing.xxs),
                      Text(
                        item.description!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: RestoflowSpacing.xs),
                    // One wrapping strip: status/scope badges, tag tone pills,
                    // and the compact modifier-group count — pills WRAP so the
                    // row never overflows at narrow detail-pane widths.
                    Wrap(
                      spacing: RestoflowSpacing.xs,
                      runSpacing: RestoflowSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        MenuEntityBadges(
                          isActive: item.isActive,
                          branchId: item.branchId,
                        ),
                        // RESTAURANT-OPERATIONS-V1-001: the branch availability
                        // state, when the load was branch-scoped. Reason-first
                        // wording — "Sold out" tells the floor more than a bare
                        // "Unavailable".
                        if (item.isUnavailableInBranch &&
                            (onDuplicate == null || !item.isActive))
                          MenuPill(
                            key: Key('menu-availability-pill-' + item.id),
                            label: item.availabilityReason == 'paused'
                                ? l10n.menuAvailabilityPaused
                                : l10n.menuAvailabilitySoldOut,
                            icon: Icons.do_not_disturb_on_outlined,
                            background: RestoflowTone.danger
                                .styleOf(theme)
                                .container,
                            foreground: RestoflowTone.danger
                                .styleOf(theme)
                                .onContainer,
                          ),
                        ...buildMenuTagPills(context, item.tags),
                        if (modifierGroupCount > 0)
                          Tooltip(
                            message: dashboardCountsLabel(
                              l10n.menuModifierGroupCount(modifierGroupCount),
                            ),
                            child: MenuPill(
                              label: dashboardCount(modifierGroupCount),
                              icon: Icons.tune,
                              background: scheme.surfaceContainerHighest,
                              foreground: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: RestoflowSpacing.sm),
              if (!compact) priceAndStock,
              PopupMenuButton<String>(
                key: Key('menu-item-menu-' + item.id),
                onSelected: (value) {
                  if (value == 'duplicate') onDuplicate?.call();
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                  if (value == 'availability_available') {
                    onSetAvailability('available', null);
                  }
                  if (value == 'availability_sold_out') {
                    onSetAvailability('unavailable', 'sold_out');
                  }
                  if (value == 'availability_paused') {
                    onSetAvailability('unavailable', 'paused');
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(l10n.menuEditAction),
                  ),
                  if (onDuplicate != null)
                    PopupMenuItem(
                      value: 'duplicate',
                      child: Text(context.duplicateTitle),
                    ),
                  // RESTAURANT-OPERATIONS-V1-001: the three availability states
                  // as one-tap operational actions; the current state carries a
                  // check. Per-branch only — an unscoped surface shows the
                  // honest disabled hint instead of a control that cannot work.
                  if (branchScoped) ...[
                    const PopupMenuDivider(),
                    _availabilityEntry(
                      value: 'availability_available',
                      label: l10n.menuAvailabilityAvailable,
                      selected: !item.isUnavailableInBranch,
                    ),
                    _availabilityEntry(
                      value: 'availability_sold_out',
                      label: l10n.menuAvailabilitySoldOut,
                      selected:
                          item.isUnavailableInBranch &&
                          item.availabilityReason == 'sold_out',
                    ),
                    _availabilityEntry(
                      value: 'availability_paused',
                      label: l10n.menuAvailabilityPaused,
                      selected:
                          item.isUnavailableInBranch &&
                          item.availabilityReason == 'paused',
                    ),
                  ] else ...[
                    const PopupMenuDivider(),
                    PopupMenuItem<String>(
                      enabled: false,
                      child: Text(l10n.menuAvailabilityNeedsBranch),
                    ),
                  ],
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(l10n.menuDeleteAction),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
