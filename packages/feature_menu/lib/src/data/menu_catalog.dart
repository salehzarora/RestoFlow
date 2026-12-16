import 'dart:convert';

import '../models/menu_category.dart';
import '../models/menu_item.dart';
import '../models/menu_scope.dart';
import '../models/menu_snapshot.dart';
import '../models/modifier.dart';
import '../models/modifier_option.dart';

String menuSearchKey(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll('ة', 'ه')
    .replaceAll(RegExp(r'\s+'), ' ');

enum MenuFinding {
  insufficient,
  empty,
  negative,
  contradictory,
  webLimit,
  hiddenCategory,
  duplicate,
  missingPhoto,
}

/// Keep IDs and scopes distinct. Templates describe equivalent configurations,
/// not persistent links. Only explicitly selected copies can ever be changed.
class MenuTemplate {
  MenuTemplate(this.item, this.group, this.options);
  final MenuItem item;
  final Modifier group;
  final List<ModifierOption> options;

  int get minimum => group.selectionType == 'single'
      ? 1
      : group.isRequired && group.minSelect == 0
      ? 1
      : group.minSelect;

  int get available =>
      options.where((o) => o.isActive && o.priceDeltaMinor >= 0).length;
  bool get invalid =>
      available < minimum ||
      (group.selectionType != 'single' &&
          group.maxSelect != null &&
          group.maxSelect! < minimum);
  bool get portable =>
      !invalid &&
      available > 0 &&
      minimum <= 20 &&
      group.maxSelect != 0 &&
      (group.selectionType != 'single' || group.minSelect <= 1) &&
      options.every(
        (o) =>
            o.priceDeltaMinor >= 0 &&
            (o.kitchenMeatClassifierOptionId.isEmpty ||
                options.any(
                  (p) =>
                      p.id != o.id && p.id == o.kitchenMeatClassifierOptionId,
                )),
      );
  String get signature => jsonEncode([
    item.currencyCode,
    group.name,
    group.selectionType,
    group.minSelect,
    group.maxSelect,
    group.isRequired,
    group.isActive,
    group.allowQuantity,
    group.maxQuantity,
    for (final o in options)
      [
        o.name,
        o.priceDeltaMinor,
        o.isActive,
        if (o.kitchenMeat != null)
          {
            ...?o.kitchenMeat,
            if (o.kitchenMeatClassifierOptionId.isNotEmpty &&
                options.any((p) => p.id == o.kitchenMeatClassifierOptionId))
              'classifier_option_id': options.indexWhere(
                (p) => p.id == o.kitchenMeatClassifierOptionId,
              ),
          },
      ],
  ]);
  String get revision =>
      jsonEncode([signature, item.id, group.id, for (final o in options) o.id]);
}

class MenuCatalog {
  MenuCatalog(MenuSnapshot snapshot, this.scope) {
    bool allowed(String org, String restaurant, String? branch) =>
        org == scope.organizationId &&
        restaurant == scope.restaurantId &&
        (branch == null || branch == scope.branchId);
    for (final c in snapshot.visibleCategories()) {
      if (allowed(c.organizationId, c.restaurantId, c.branchId))
        categories[c.id] = c;
    }
    final byCategory = <String, List<MenuItem>>{};
    final byItem = <String, List<Modifier>>{};
    final byGroup = <String, List<ModifierOption>>{};
    for (final i in snapshot.items) {
      if (!i.isDeleted &&
          allowed(i.organizationId, i.restaurantId, i.branchId)) {
        (byCategory[i.menuCategoryId] ??= []).add(i);
      }
    }
    for (final m in snapshot.modifiers) {
      if (!m.isDeleted &&
          allowed(m.organizationId, m.restaurantId, m.branchId)) {
        (byItem[m.menuItemId] ??= []).add(m);
      }
    }
    for (final o in snapshot.modifierOptions) {
      if (!o.isDeleted &&
          allowed(o.organizationId, o.restaurantId, o.branchId)) {
        (byGroup[o.modifierId] ??= []).add(o);
      }
    }
    final counts = <String, int>{};
    for (final c in categories.values) {
      final rows = byCategory[c.id] ?? <MenuItem>[];
      rows.sort(
        (a, b) => _order(a.displayOrder, b.displayOrder, a.name, b.name),
      );
      for (final item in rows) {
        items[item.id] = item;
        counts.update(
          menuSearchKey(item.name),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
        final groups = byItem[item.id] ?? <Modifier>[];
        groups.sort(
          (a, b) => _order(a.displayOrder, b.displayOrder, a.name, b.name),
        );
        final templates = <MenuTemplate>[];
        for (final group in groups) {
          final options = byGroup[group.id] ?? <ModifierOption>[];
          options.sort(
            (a, b) => _order(a.displayOrder, b.displayOrder, a.name, b.name),
          );
          final template = MenuTemplate(item, group, options);
          templates.add(template);
          (library[template.signature] ??= []).add(template);
        }
        additions[item.id] = templates;
        _search[item.id] = menuSearchKey(
          [
            item.name,
            c.name,
            item.sku ?? '',
            ...item.tags,
            for (final t in templates) ...[
              t.group.name,
              for (final o in t.options) o.name,
            ],
          ].join(' '),
        );
      }
    }
    for (final item in items.values) {
      final issues = <MenuFinding>{};
      int requiredTotal = 0;
      for (final t in additions[item.id]!) {
        final m = t.group;
        if (!m.isActive) continue;
        requiredTotal += t.minimum;
        if (t.invalid) issues.add(MenuFinding.insufficient);
        if (!t.options.any((o) => o.isActive)) issues.add(MenuFinding.empty);
        if (t.options.any((o) => o.isActive && o.priceDeltaMinor < 0))
          issues.add(MenuFinding.negative);
        if (m.selectionType == 'single' &&
                (!m.isRequired || m.minSelect > 1 || m.maxSelect == 0) ||
            m.selectionType == 'multiple' && m.maxSelect == 0)
          issues.add(MenuFinding.contradictory);
        if (m.allowQuantity && (m.maxQuantity ?? 20) > 20)
          issues.add(MenuFinding.webLimit);
      }
      if (requiredTotal > 20) issues.add(MenuFinding.webLimit);
      if (item.isActive && !categories[item.menuCategoryId]!.isActive)
        issues.add(MenuFinding.hiddenCategory);
      if (counts[menuSearchKey(item.name)]! > 1)
        issues.add(MenuFinding.duplicate);
      if (item.imagePath == null || item.imagePath!.isEmpty)
        issues.add(MenuFinding.missingPhoto);
      if (issues.isNotEmpty) findings[item.id] = issues;
    }
  }
  final MenuScope scope;
  final categories = <String, MenuCategory>{};
  final items = <String, MenuItem>{};
  final additions = <String, List<MenuTemplate>>{};
  final library = <String, List<MenuTemplate>>{};
  final findings = <String, Set<MenuFinding>>{};
  final _search = <String, String>{};

  static int _order(int x, int y, String a, String b) =>
      x != y ? x.compareTo(y) : a.toLowerCase().compareTo(b.toLowerCase());

  bool matches(MenuItem i, String query) {
    final key = _search[i.id];
    return key != null && menuSearchKey(query).split(' ').every(key.contains);
  }

  List<MenuItem> results(String query, {bool review = false}) {
    final rows = items.values
        .where(
          (x) => (!review || findings.containsKey(x.id)) && matches(x, query),
        )
        .toList();
    if (review)
      rows.sort(
        (a, b) =>
            findings[a.id]!.first.index.compareTo(findings[b.id]!.first.index),
      );
    return rows;
  }
}
