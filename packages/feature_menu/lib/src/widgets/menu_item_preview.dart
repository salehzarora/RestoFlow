import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/menu_config_copy.dart';
import '../data/minor_money.dart';
import '../models/menu_item.dart';
import '../models/modifier.dart';
import '../models/modifier_option.dart';
import 'menu_editor_labels.dart';
import 'menu_item_thumbnail.dart';

typedef _Choice = ({String id, String name, int delta});

/// A view of an active modifier and its active choices, never a write payload.
/// The website caps units per option at twenty. Distinct choices have their
/// own min/max, and a single choice is mandatory regardless of the flag.
class MenuPreviewGroup {
  MenuPreviewGroup._(
    this.name,
    this.single,
    bool required,
    int min,
    int? max,
    bool repeats,
    int? cap,
    this.options,
  ) : minimum = single ? 1 : math.max(required ? 1 : 0, min),
      maximum = single ? 1 : max,
      repeatLimit = !single && repeats ? math.min(cap ?? 20, 20) : 1;

  factory MenuPreviewGroup.saved(
    Modifier group,
    List<ModifierOption> options,
  ) => MenuPreviewGroup._(
    group.name,
    group.selectionType == 'single',
    group.isRequired,
    group.minSelect,
    group.maxSelect,
    group.allowQuantity,
    group.maxQuantity,
    [
      for (final o in options)
        if (o.isActive && !o.isDeleted && o.priceDeltaMinor >= 0)
          (id: o.id, name: o.name, delta: o.priceDeltaMinor),
    ],
  );

  factory MenuPreviewGroup.draft(CopiedGroupDraft group) => MenuPreviewGroup._(
    group.name,
    group.selectionType == 'single',
    group.isRequired,
    group.minSelect,
    group.maxSelect,
    group.allowQuantity,
    group.maxQuantity,
    [
      for (final o in group.options)
        if (o.isActive && o.priceDeltaMinor >= 0)
          (id: o.sourceOptionId, name: o.name, delta: o.priceDeltaMinor),
    ],
  );

  final String name;
  final bool single;
  final int minimum;
  final int? maximum;
  final int repeatLimit;
  final List<_Choice> options;

  int get capacity => math.min(maximum ?? options.length, options.length);
  bool get impossible => minimum > capacity;

  String rules(MenuEditorLabels labels) => [
    if (single)
      labels.requiredOne
    else ...[
      minimum == 0 ? labels.optional : labels.minimum(minimum),
      if (maximum case final max?) labels.maximum(max),
      if (repeatLimit > 1) labels.perChoice(repeatLimit),
    ],
  ].join(' · ');
}

/// Interactive, local-only estimate for one unit. Like the public menu, it
/// omits negative deltas. All prices are calculated in integer minor units.
class MenuItemPreview extends StatefulWidget {
  const MenuItemPreview({
    required this.item,
    required this.name,
    required this.description,
    required this.baseMinor,
    required this.currencyCode,
    required this.available,
    required this.groups,
    super.key,
  });

  final MenuItem? item;
  final String name;
  final String description;
  final int? baseMinor;
  final String currencyCode;
  final bool available;
  final List<MenuPreviewGroup> groups;

  @override
  State<MenuItemPreview> createState() => _MenuItemPreviewState();
}

class _MenuItemPreviewState extends State<MenuItemPreview> {
  final _counts = <String, int>{};

  @override
  void didUpdateWidget(MenuItemPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A later edit can remove choices or lower a limit while previewing.
    final previous = Map.of(_counts);
    _counts.clear();
    for (final group in widget.groups) {
      var remaining = group.capacity;
      for (final option in group.options) {
        final count = previous[option.id] ?? 0;
        if (count > 0 && remaining > 0) {
          _counts[option.id] = math.min(count, group.repeatLimit);
          remaining--;
        }
      }
    }
  }

  int _distinct(MenuPreviewGroup group) =>
      group.options.where((o) => _counts.containsKey(o.id)).length;

  void _choose(MenuPreviewGroup group, _Choice option, int count) {
    setState(() {
      if (group.single) {
        for (final o in group.options) {
          _counts.remove(o.id);
        }
      }
      if (count == 0) {
        _counts.remove(option.id);
      } else {
        _counts[option.id] = count;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final labels = MenuEditorLabels(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final base = widget.baseMinor;
    final total =
        (base ?? 0) +
        widget.groups.fold<int>(0, (sum, group) {
          for (final opt in group.options) {
            sum += opt.delta * (_counts[opt.id] ?? 0);
          }
          return sum;
        });
    final valid = base != null && base >= 0 && total >= 0;
    final exceedsLimit =
        widget.groups.fold<int>(0, (total, g) => total + g.minimum) > 20;
    final ready =
        !exceedsLimit &&
        widget.available &&
        valid &&
        widget.groups.every((group) => _distinct(group) >= group.minimum);
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              primary: false,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.visibility_outlined, color: colors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          labels.preview,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton(
                        key: const Key('menu-preview-reset'),
                        tooltip: labels.reset,
                        onPressed: _counts.isEmpty
                            ? null
                            : () => setState(_counts.clear),
                        icon: const Icon(Icons.restart_alt),
                      ),
                    ],
                  ),
                  Text(labels.previewNote, style: theme.textTheme.bodySmall),
                  if (exceedsLimit || _counts.length >= 20)
                    Text(
                      labels.websiteLimit,
                      style: TextStyle(color: colors.error),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (widget.item case final item?
                          when item.imagePath != null) ...[
                        MenuItemThumbnail(item: item, size: 76),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.name.isEmpty
                                  ? labels.newName
                                  : widget.name,
                              style: theme.textTheme.titleLarge,
                            ),
                            if (widget.description.isNotEmpty)
                              Text(
                                widget.description,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            if (!widget.available)
                              Text(
                                labels.unavailable,
                                style: TextStyle(color: colors.error),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  for (final group in widget.groups)
                    if (group.options.isNotEmpty || group.minimum > 0)
                      _buildGroup(group, labels, theme),
                ],
              ),
            ),
          ),
          ColoredBox(
            color: ready
                ? colors.primaryContainer
                : colors.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    ready
                        ? Icons.check_circle_outline
                        : Icons.receipt_long_outlined,
                    size: 20,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(labels.amount)),
                  Flexible(
                    child: Text(
                      valid
                          ? '${formatMenuPriceLabel(total, widget.currencyCode)} ${widget.currencyCode}'
                          : labels.invalidPrice,
                      key: const Key('menu-preview-total'),
                      textDirection: valid ? TextDirection.ltr : null,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: valid ? colors.primary : colors.error,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroup(
    MenuPreviewGroup group,
    MenuEditorLabels labels,
    ThemeData theme,
  ) {
    final selected = _distinct(group);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 30),
        Text(
          '${group.name}  ·  $selected/${group.capacity}',
          style: theme.textTheme.titleMedium,
        ),
        Text(
          group.impossible
              ? labels.cannotOrder(group.minimum, group.capacity)
              : group.rules(labels),
          style: theme.textTheme.bodySmall?.copyWith(
            color: group.impossible
                ? colors.error
                : selected < group.minimum
                ? colors.tertiary
                : colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        for (final option in group.options)
          _optionRow(group, option, selected, theme),
      ],
    );
  }

  Widget _optionRow(
    MenuPreviewGroup group,
    _Choice option,
    int selected,
    ThemeData theme,
  ) {
    final count = _counts[option.id] ?? 0;
    final canSelect =
        count > 0 ||
        (group.single && selected > 0) ||
        (_counts.length < 20 && selected < group.capacity);
    final icon = group.single
        ? count > 0
              ? Icons.radio_button_checked
              : Icons.radio_button_off
        : count > 0
        ? Icons.check_box
        : Icons.check_box_outline_blank;
    final delta = formatMenuPriceLabel(option.delta, widget.currencyCode);
    return Material(
      color: count > 0
          ? theme.colorScheme.primaryContainer
          : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              selected: count > 0,
              button: true,
              child: InkWell(
                key: ValueKey('menu-preview-choice-${option.id}'),
                onTap: canSelect
                    ? () => _choose(
                        group,
                        option,
                        count > 0 && !group.single ? 0 : 1,
                      )
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: !canSelect
                            ? theme.disabledColor
                            : count > 0
                            ? theme.colorScheme.primary
                            : null,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(text: option.name),
                              TextSpan(
                                text:
                                    '  \u2066${option.delta > 0 ? '+' : ''}$delta\u2069',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (group.repeatLimit > 1 && count > 0) ...[
            IconButton(
              key: ValueKey('menu-preview-minus-${option.id}'),
              tooltip: '− ${option.name}',
              onPressed: () => _choose(group, option, count - 1),
              icon: const Icon(Icons.remove, size: 18),
            ),
            Text('$count'),
            IconButton(
              key: ValueKey('menu-preview-plus-${option.id}'),
              tooltip: '+ ${option.name}',
              onPressed: count < group.repeatLimit
                  ? () => _choose(group, option, count + 1)
                  : null,
              icon: const Icon(Icons.add, size: 18),
            ),
          ],
        ],
      ),
    );
  }
}
