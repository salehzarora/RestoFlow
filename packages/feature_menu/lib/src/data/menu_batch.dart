import 'package:flutter/foundation.dart';
import '../models/menu_entity_type.dart';
import '../models/menu_item.dart';
import '../models/menu_group_rules.dart';
import '../state/menu_providers.dart';
import 'menu_catalog.dart';
import 'menu_management_repository.dart';
import 'menu_writer.dart';

enum MenuBatchAction {
  amount,
  percent,
  move,
  available,
  soldOut,
  pause,
  addTag,
  removeTag,
  copy,
  editOption,
  editRules,
}

class MenuBatchPlan {
  const MenuBatchPlan(
    this.action, {
    this.amount = 0,
    this.value = '',
    this.source,
    this.option = 0,
    this.optionName = '',
    this.rules,
  });
  final MenuBatchAction action;
  final int amount;
  final String value;
  final MenuTemplate? source;
  final int option;
  final String optionName;
  final MenuGroupRules? rules;

  bool get availability => const [
    MenuBatchAction.available,
    MenuBatchAction.soldOut,
    MenuBatchAction.pause,
  ].contains(action);

  // Percent input is in hundredths of one percent. Round half up once,
  // on the final positive minor-unit price. Keep web arithmetic exact.
  int? price(MenuItem item) {
    final old = item.basePriceMinor;
    if (old < 0 || old > 2147483647 || amount.abs() > 2147483647) return null;
    if (action == MenuBatchAction.percent &&
        (amount < -10000 || amount > 1000000))
      return null;
    final next = switch (action) {
      MenuBatchAction.amount => old + amount,
      MenuBatchAction.percent => (old * (10000 + amount) + 5000) ~/ 10000,
      _ => old,
    };
    return next < 0 || next > 2147483647 ? null : next;
  }

  List<String> tags(MenuItem item) => switch (action) {
    MenuBatchAction.addTag => [
      ...item.tags,
      if (!item.tags.contains(value)) value,
    ],
    MenuBatchAction.removeTag => item.tags.where((t) => t != value).toList(),
    _ => item.tags,
  };
  MenuTemplate? match(MenuCatalog catalog, MenuItem item) => catalog
      .additions[item.id]
      ?.where((t) => t.signature == source?.signature)
      .singleOrNull;

  bool allowed(MenuCatalog catalog, MenuItem item) {
    final scope = catalog.scope;
    if (!identical(catalog.items[item.id], item)) return false;
    if (availability) return scope.branchId != null;
    if (item.branchId != scope.branchId ||
        item.currencyCode != scope.currencyCode)
      return false;
    switch (action) {
      case MenuBatchAction.move:
        final c = catalog.categories[value];
        return c != null &&
            (c.branchId == null || c.branchId == scope.branchId) &&
            c.id != item.menuCategoryId;
      case MenuBatchAction.addTag:
      case MenuBatchAction.removeTag:
        return kMenuItemTags.contains(value) &&
            !listEquals(tags(item), item.tags);
      case MenuBatchAction.copy:
        final t = source;
        return t != null &&
            t.portable &&
            t.item.organizationId == scope.organizationId &&
            t.item.restaurantId == scope.restaurantId &&
            catalog.additions[t.item.id]?.any(
                  (g) => g.revision == t.revision,
                ) ==
                true &&
            (!t.group.isActive ||
                t.minimum +
                        catalog.additions[item.id]!
                            .where((g) => g.group.isActive)
                            .fold<int>(0, (n, g) => n + g.minimum) <=
                    20) &&
            t.item.currencyCode == item.currencyCode &&
            catalog.additions[item.id]!.every(
              (g) => menuSearchKey(g.group.name) != menuSearchKey(t.group.name),
            );
      case MenuBatchAction.editRules:
        final t = match(catalog, item);
        final next = rules;
        if (t == null ||
            t.group.branchId != scope.branchId ||
            next == null ||
            t.group.rules == next)
          return false;
        final min =
            next.selectionType == 'single' ||
                (next.isRequired && next.minSelect == 0)
            ? 1
            : next.minSelect;
        return min >= 0 &&
            min <= t.available &&
            (next.maxSelect == null ||
                next.maxSelect! >= min && next.maxSelect! > 0) &&
            (next.maxQuantity == null || next.maxQuantity! > 0) &&
            (!t.group.isActive ||
                min +
                        catalog.additions[item.id]!
                            .where(
                              (g) =>
                                  g.group.id != t.group.id && g.group.isActive,
                            )
                            .fold<int>(0, (n, g) => n + g.minimum) <=
                    20);
      case MenuBatchAction.editOption:
        final t = match(catalog, item);
        return t != null &&
            t.group.branchId == scope.branchId &&
            option >= 0 &&
            option < t.options.length &&
            t.options[option].branchId == scope.branchId &&
            optionName.trim().isNotEmpty &&
            amount >= 0 &&
            amount <= 2147483647 &&
            !t.options.any(
              (o) =>
                  o.id != t.options[option].id &&
                  menuSearchKey(o.name) == menuSearchKey(optionName),
            );
      default:
        return price(item) != null && price(item) != item.basePriceMinor;
    }
  }

  bool _same(MenuCatalog before, MenuCatalog after, MenuItem old) {
    final now = after.items[old.id];
    if (now == null ||
        !allowed(after, now) ||
        now.name != old.name ||
        now.branchId != old.branchId ||
        now.menuCategoryId != old.menuCategoryId ||
        now.currencyCode != old.currencyCode ||
        now.basePriceMinor != old.basePriceMinor ||
        now.isActive != old.isActive ||
        !listEquals(now.tags, old.tags))
      return false;
    if (availability)
      return now.availability == old.availability &&
          now.availabilityReason == old.availabilityReason;
    if (action == MenuBatchAction.move)
      return before.categories[value]?.name == after.categories[value]?.name &&
          before.categories[value]?.isActive ==
              after.categories[value]?.isActive;
    if (action == MenuBatchAction.editOption ||
        action == MenuBatchAction.editRules)
      return match(before, old)?.revision == match(after, now)?.revision;
    if (action == MenuBatchAction.copy)
      return after.additions[source!.item.id]?.any(
            (t) => t.revision == source!.revision,
          ) ==
          true;
    return true;
  }

  /// Sequential, explicitly reviewed existing RPCs. Stop on the first
  /// unconfirmed write. Never retry a percentage or an insert automatically.
  Future<MenuBatchResult> apply(
    MenuCatalog before,
    List<MenuItem> selected,
    MenuManagementRepository repository,
    MenuWriteController writer, {
    required bool Function() active,
    required void Function(int count) progress,
  }) async {
    var count = 0;
    try {
      if (selected.isEmpty ||
          selected.map((i) => i.id).toSet().length != selected.length ||
          selected.any((i) => !allowed(before, i)))
        return const MenuBatchResult(0, false);
      final fresh = MenuCatalog(
        await repository.load(before.scope),
        before.scope,
      );
      if (!active() || selected.any((i) => !_same(before, fresh, i)))
        return const MenuBatchResult(0, false);
      for (final row in selected) {
        if (!active()) break;
        if ((availability || source != null) && count > 0) {
          final latest = MenuCatalog(
            await repository.load(before.scope),
            before.scope,
          );
          if (!active() || !_same(before, latest, row)) break;
        }
        final guard = MenuReorderScope(
          organizationId: row.organizationId,
          restaurantId: row.restaurantId,
          branchId: before.scope.branchId,
          entity: MenuEntityType.item,
          parentId: row.menuCategoryId,
        );
        if (!writer.canWriteMenuScope(guard) ||
            !await _write(writer, before, row, active))
          break;
        count++;
        progress(count);
      }
    } catch (_) {
      return MenuBatchResult(count, false);
    }
    return MenuBatchResult(count, count == selected.length);
  }

  Future<bool> _write(
    MenuWriteController writer,
    MenuCatalog catalog,
    MenuItem item,
    bool Function() active,
  ) async {
    if (availability) {
      return (await writer.setItemAvailability(
        menuItemId: item.id,
        menuCategoryId: item.menuCategoryId,
        availability: action == MenuBatchAction.available
            ? 'available'
            : 'unavailable',
        reason: switch (action) {
          MenuBatchAction.soldOut => 'sold_out',
          MenuBatchAction.pause => 'paused',
          _ => null,
        },
      )).isSuccess;
    }
    if (action == MenuBatchAction.copy) return _install(writer, item, active);
    if (action == MenuBatchAction.editRules) {
      final g = match(catalog, item)!.group;
      final next = rules!;
      return (await writer.upsertModifier(
        id: g.id,
        menuItemId: item.id,
        name: g.name,
        selectionType: next.selectionType,
        minSelect: next.minSelect,
        maxSelect: next.maxSelect,
        isRequired: next.isRequired,
        isActive: g.isActive,
        allowQuantity: next.allowQuantity,
        maxQuantity: next.maxQuantity,
      )).isSuccess;
    }
    if (action == MenuBatchAction.editOption) {
      final t = match(catalog, item)!;
      final o = t.options[option];
      return (await writer.upsertModifierOption(
        id: o.id,
        modifierId: t.group.id,
        name: optionName.trim(),
        priceDeltaMinor: amount,
        isActive: o.isActive,
        kitchenMeat: o.kitchenMeat,
      )).isSuccess;
    }
    return (await writer.upsertItem(
      expectedItem: item,
      id: item.id,
      menuCategoryId: action == MenuBatchAction.move
          ? value
          : item.menuCategoryId,
      name: item.name,
      description: item.description,
      basePriceMinor: price(item)!,
      currencyCode: item.currencyCode,
      isActive: item.isActive,
      imagePath: item.imagePath,
      itemType: item.itemType,
      tags: tags(item),
      prepMinutes: item.prepMinutes,
      sku: item.sku,
      kitchenNote: item.kitchenNote,
      attributes: item.attributes,
    )).isSuccess;
  }

  // Stage the new group as inactive. Never expose an empty required group
  // to a live customer. Resolve classifier references only inside this copy.
  Future<bool> _install(
    MenuWriteController writer,
    MenuItem item,
    bool Function() active,
  ) async {
    final t = source!;
    final g = t.group;
    Future<MenuWriteOutcome> save(String? id, bool enabled) =>
        writer.upsertModifier(
          id: id,
          menuItemId: item.id,
          name: g.name,
          selectionType: g.selectionType,
          isActive: enabled,
          isRequired: g.isRequired,
          minSelect: g.minSelect,
          maxSelect: g.maxSelect,
          allowQuantity: g.allowQuantity,
          maxQuantity: g.maxQuantity,
        );
    final id = (await save(null, false)).fold((v) => v.id, (_) => '');
    if (id.isEmpty) return false;
    final remap = <String, String>{};
    for (final o in t.options) {
      if (!active()) return false;
      final meat = o.kitchenMeat == null
          ? null
          : ({...?o.kitchenMeat}
              ..remove('classifier_option_id')
              ..remove('classifier_option_name'));
      final outcome = await writer.upsertModifierOption(
        modifierId: id,
        name: o.name,
        priceDeltaMinor: o.priceDeltaMinor,
        isActive: o.isActive,
        displayOrder: o.displayOrder,
        kitchenMeat: meat,
      );
      final next = outcome.fold((v) => v.id, (_) => '');
      if (next.isEmpty) return false;
      remap[o.id] = next;
    }
    for (final o in t.options.where(
      (o) => o.kitchenMeatClassifierOptionId.isNotEmpty,
    )) {
      if (!active()) return false;
      final target = remap[o.kitchenMeatClassifierOptionId];
      if (target == null) return false;
      final outcome = await writer.upsertModifierOption(
        id: remap[o.id],
        modifierId: id,
        name: o.name,
        priceDeltaMinor: o.priceDeltaMinor,
        isActive: o.isActive,
        kitchenMeat: {
          ...?o.kitchenMeat,
          'classifier_option_id': target,
          if (o.kitchenMeat!.containsKey('classifier_option_name'))
            'classifier_option_name': t.options
                .firstWhere((c) => c.id == o.kitchenMeatClassifierOptionId)
                .name,
        },
      );
      if (!outcome.isSuccess) return false;
    }
    return !g.isActive || (active() && (await save(id, true)).isSuccess);
  }
}

class MenuBatchResult {
  const MenuBatchResult(this.count, this.complete);
  final int count;
  final bool complete;
}
