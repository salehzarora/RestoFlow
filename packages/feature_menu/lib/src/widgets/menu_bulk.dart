import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/menu_catalog.dart';
import '../data/menu_batch.dart';
import '../data/minor_money.dart';
import '../models/menu_item.dart';
import '../state/menu_providers.dart';
import 'menu_l10n.dart';
import 'menu_rule_fields.dart';
import 'menu_workspace_labels.dart';

Future<void> showMenuBulk(
  BuildContext context,
  WidgetRef ref,
  MenuCatalog catalog, {
  String? branchName,
  MenuTemplate? source,
  int? option,
  MenuGroupRules? rules,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => UncontrolledProviderScope(
      container: container,
      child: _BatchDialog(
        catalog: catalog,
        branchName: branchName,
        source: source,
        option: option,
        rules: rules,
      ),
    ),
  );
}

class _BatchDialog extends ConsumerStatefulWidget {
  const _BatchDialog({
    required this.catalog,
    this.branchName,
    this.source,
    this.option,
    this.rules,
  });
  final MenuCatalog catalog;
  final MenuTemplate? source;
  final int? option;
  final MenuGroupRules? rules;
  final String? branchName;
  @override
  ConsumerState<_BatchDialog> createState() => _BatchState();
}

class _BatchState extends ConsumerState<_BatchDialog> {
  MenuCatalog get catalog => widget.catalog;
  late MenuBatchAction action = widget.rules != null
      ? MenuBatchAction.editRules
      : widget.option != null
      ? MenuBatchAction.editOption
      : widget.source == null
      ? MenuBatchAction.amount
      : MenuBatchAction.copy;
  late MenuTemplate? template = widget.source;
  final selected = <String>{};
  late final name = TextEditingController(
    text: widget.option == null ? '' : template!.options[widget.option!].name,
  );
  late final input = TextEditingController(
    text: widget.option == null
        ? ''
        : formatMinorUnits(
            template!.options[widget.option!].priceDeltaMinor,
            catalog.scope.currencyCode,
          ),
  );
  String term = '', value = '';
  bool review = false, busy = false;
  int progress = 0;
  MenuBatchResult? result;
  @override
  void dispose() {
    name.dispose();
    input.dispose();
    super.dispose();
  }

  MenuBatchPlan? get plan {
    int? amount = 0;
    switch (action) {
      case MenuBatchAction.amount:
      case MenuBatchAction.percent:
      case MenuBatchAction.editOption:
        final raw = input.text.trim();
        amount = raw.length > 13
            ? null
            : parseMajorToMinor(
                raw,
                action == MenuBatchAction.percent
                    ? 'ILS'
                    : catalog.scope.currencyCode,
              );
        if (amount == null ||
            amount.abs() > 2147483647 ||
            action == MenuBatchAction.percent &&
                (amount < -10000 || amount > 1000000) ||
            action != MenuBatchAction.editOption && amount == 0 ||
            action == MenuBatchAction.editOption &&
                (amount < 0 || name.text.trim().isEmpty))
          return null;
      case MenuBatchAction.move:
      case MenuBatchAction.addTag:
      case MenuBatchAction.removeTag:
        if (value.isEmpty) return null;
      case MenuBatchAction.copy:
        if (template == null) return null;
      default:
        break;
    }
    return MenuBatchPlan(
      action,
      amount: amount,
      value: value,
      source: template,
      option: widget.option ?? 0,
      optionName: name.text,
      rules: widget.rules,
    );
  }

  void reset() {
    selected.clear();
    term = '';
  }

  String money(int value) =>
      '${formatMenuPriceLabel(value, catalog.scope.currencyCode)} ${catalog.scope.currencyCode}';
  String label(MenuBatchAction a) {
    final l = AppLocalizations.of(context);
    final t = context.menuText;
    return switch (a) {
      MenuBatchAction.amount => t(
        'تعديل السعر بمبلغ',
        'שינוי מחיר בסכום',
        'Change price by amount',
      ),
      MenuBatchAction.percent => t(
        'تعديل السعر بنسبة',
        'שינוי מחיר באחוזים',
        'Change price by percent',
      ),
      MenuBatchAction.move => t(
        'نقل إلى قسم',
        'העברה לקטגוריה',
        'Move to category',
      ),
      MenuBatchAction.available => l.menuAvailabilityAvailable,
      MenuBatchAction.soldOut => l.menuAvailabilitySoldOut,
      MenuBatchAction.pause => l.menuAvailabilityPaused,
      MenuBatchAction.addTag => t('إضافة وسم', 'הוספת תג', 'Add tag'),
      MenuBatchAction.removeTag => t('إزالة وسم', 'הסרת תג', 'Remove tag'),
      MenuBatchAction.copy => t(
        'نسخ مجموعة إضافات',
        'העתקת קבוצת תוספות',
        'Copy an add-on group',
      ),
      MenuBatchAction.editRules => t(
        'تعديل قواعد الاختيار',
        'עריכת כללי בחירה',
        'Edit selection rules',
      ),
      MenuBatchAction.editOption => t(
        'تعديل خيار في النسخ المحددة',
        'עדכון אפשרות בעותקים שנבחרו',
        'Edit option in selected copies',
      ),
    };
  }

  String change(MenuItem item, MenuBatchPlan p) {
    final l = AppLocalizations.of(context);
    final arrow = Directionality.of(context) == TextDirection.rtl
        ? ' ← '
        : ' → ';
    switch (action) {
      case MenuBatchAction.amount:
      case MenuBatchAction.percent:
        return money(item.basePriceMinor) + arrow + money(p.price(item)!);
      case MenuBatchAction.addTag:
      case MenuBatchAction.removeTag:
        String tags(List<String> ts) =>
            ts.isEmpty ? '—' : ts.map(l.menuTagText).join(' · ');
        return tags(item.tags) + arrow + tags(p.tags(item));
      case MenuBatchAction.move:
        return catalog.categories[item.menuCategoryId]!.name +
            arrow +
            catalog.categories[value]!.name;
      case MenuBatchAction.editRules:
        return menuRuleSummary(l, template!.group.rules) +
            arrow +
            menuRuleSummary(l, widget.rules!);
      case MenuBatchAction.editOption:
        final original = template!.options[p.option];
        return '${original.name} · ${money(original.priceDeltaMinor)}$arrow${name.text.trim()} · ${money(p.amount)}';
      case MenuBatchAction.copy:
        return '+ ${template!.group.name} · ${template!.options.length}';
      default:
        final state = item.isUnavailableInBranch
            ? (item.availabilityReason == 'paused'
                  ? l.menuAvailabilityPaused
                  : l.menuAvailabilitySoldOut)
            : l.menuAvailabilityAvailable;
        return state + arrow + label(action);
    }
  }

  Future<void> apply(MenuBatchPlan p, List<MenuItem> items) async {
    if (busy || items.isEmpty || !review || result != null) return;
    final repo = ref.read(menuRepositoryProvider);
    final writer = ref.read(menuWriteControllerProvider);
    setState(() => busy = true);
    final outcome = await p.apply(
      catalog,
      items,
      repo,
      writer,
      active: () =>
          mounted &&
          ref.read(menuScopeProvider) == catalog.scope &&
          ref.read(menuRepositoryProvider) == repo,
      progress: (n) {
        if (mounted) setState(() => progress = n);
      },
    );
    if (!mounted) return;
    ref.invalidate(menuSnapshotProvider);
    setState(() {
      busy = false;
      result = outcome;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final t = context.menuText;
    final p = plan;
    final currency = catalog.scope.currencyCode;
    final opts = MenuBatchAction.values
        .where(
          (a) =>
              a != MenuBatchAction.editOption &&
              a != MenuBatchAction.editRules &&
              (catalog.scope.branchId != null ||
                  !MenuBatchPlan(a).availability),
        )
        .toList();
    final templates = catalog.library.values
        .map((a) => a.first)
        .where((x) => x.portable)
        .toList();
    final allowed = p == null
        ? <MenuItem>[]
        : catalog.items.values.where((i) => p.allowed(catalog, i)).toList();
    final picked = allowed.where((i) => selected.contains(i.id)).toList();
    final rows = review
        ? picked
        : allowed.where((i) => catalog.matches(i, term)).toList();
    final outcome = result;
    final title = widget.source == null ? context.bulkTitle : label(action);
    final notReady =
        selected.isEmpty ||
        picked.isEmpty ||
        picked.length != selected.length ||
        p == null;
    final ready = t('مراجعة التعديلات', 'סקירת השינויים', 'Review changes');
    final buttons = <Widget>[
      if (outcome != null)
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        )
      else if (!busy) ...[
        TextButton(
          onPressed: review
              ? () => setState(() => review = false)
              : () => Navigator.pop(context),
          child: Text(
            review
                ? MaterialLocalizations.of(context).backButtonTooltip
                : MaterialLocalizations.of(context).cancelButtonLabel,
          ),
        ),
        FilledButton(
          key: const Key('menu-batch-continue'),
          onPressed: notReady
              ? null
              : () => review ? apply(p, picked) : setState(() => review = true),
          child: Text(
            '${review ? t("تأكيد الحفظ", "אישור ושמירה", "Confirm save") : ready} (${picked.length})',
          ),
        ),
      ],
    ];
    return PopScope(
      canPop: !busy,
      child: Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650, maxHeight: 740),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  review ? ready : title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  [
                    if (widget.branchName != null) widget.branchName!,
                    if (review) label(action),
                    if (template != null) template!.group.name,
                  ].join(' · '),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      if (outcome != null) ...[
                        Icon(
                          outcome.complete
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                          size: 36,
                        ),
                        Text(
                          outcome.complete
                              ? t('تم الحفظ', 'נשמר', 'Saved')
                              : t(
                                  'توقّف الحفظ. راجع القائمة قبل أي محاولة أخرى.',
                                  'השמירה נעצרה. בדקו את התפריט לפני ניסיון נוסף.',
                                  'Saving stopped. Check the menu before trying again.',
                                ),
                        ),
                        Text('${outcome.count} / ${picked.length}'),
                        if (!outcome.complete && action == MenuBatchAction.copy)
                          Text(
                            t(
                              'قد تبقى مجموعة غير نشطة على الصنف الأخير. راجع خياراتها قبل تفعيلها.',
                              'ייתכן שהקבוצה האחרונה נשמרה חלקית. בדקו אותה לפני הפעלה.',
                              'The last group may be incomplete. Review it before activation.',
                            ),
                          ),
                      ],
                      if (!review) ...[
                        if (widget.source == null)
                          DropdownButton<MenuBatchAction>(
                            value: action,
                            isExpanded: true,
                            onChanged: (next) {
                              if (next != null)
                                setState(() {
                                  action = next;
                                  value = '';
                                  template = null;
                                  input.clear();
                                  reset();
                                });
                            },
                            items: [
                              for (final a in opts)
                                DropdownMenuItem(
                                  value: a,
                                  child: Text(
                                    label(a),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        if (action == MenuBatchAction.editOption)
                          TextField(
                            controller: name,
                            decoration: InputDecoration(
                              labelText: t(
                                'اسم الخيار',
                                'שם האפשרות',
                                'Option name',
                              ),
                            ),
                            onChanged: (_) => setState(reset),
                          ),
                        if ([
                          MenuBatchAction.amount,
                          MenuBatchAction.percent,
                          MenuBatchAction.editOption,
                        ].contains(action))
                          TextField(
                            key: const Key('menu-batch-amount'),
                            controller: input,
                            keyboardType: const TextInputType.numberWithOptions(
                              signed: true,
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: action == MenuBatchAction.editOption
                                  ? t('فرق السعر', 'תוספת מחיר', 'Price delta')
                                  : t(
                                      'التغيير (+ أو −)',
                                      'שינוי (+ או −)',
                                      'Change (+ or −)',
                                    ),
                              suffixText: action == MenuBatchAction.percent
                                  ? '%'
                                  : currency,
                              errorText: input.text.isNotEmpty && p == null
                                  ? l.menuErrorAmount
                                  : null,
                            ),
                            onChanged: (_) => setState(reset),
                          ),
                        if (action == MenuBatchAction.move ||
                            action == MenuBatchAction.addTag ||
                            action == MenuBatchAction.removeTag)
                          DropdownButton<String>(
                            value: value.isEmpty ? null : value,
                            isExpanded: true,
                            hint: Text(t('اختر', 'בחירה', 'Choose')),
                            onChanged: (v) => setState(() {
                              value = v ?? '';
                              reset();
                            }),
                            items: action == MenuBatchAction.move
                                ? [
                                    for (final c in catalog.categories.values)
                                      if (c.branchId == null ||
                                          c.branchId == catalog.scope.branchId)
                                        DropdownMenuItem(
                                          value: c.id,
                                          child: Text(
                                            '${c.name}${c.isActive ? '' : ' · ${l.menuInactiveBadge}'}',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                  ]
                                : [
                                    for (final tag in kMenuItemTags)
                                      DropdownMenuItem(
                                        value: tag,
                                        child: Text(l.menuTagText(tag)),
                                      ),
                                  ],
                          ),
                        if (action == MenuBatchAction.copy &&
                            widget.source == null)
                          DropdownButton<MenuTemplate>(
                            value: template,
                            isExpanded: true,
                            hint: Text(context.libraryTitle),
                            onChanged: (v) => setState(() {
                              template = v;
                              reset();
                            }),
                            items: [
                              for (final g in templates)
                                DropdownMenuItem(
                                  value: g,
                                  child: Text(
                                    '${g.group.name} · ${g.item.name}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                          ),
                        if (action == MenuBatchAction.copy &&
                            template == null &&
                            templates.isEmpty)
                          Text(
                            t(
                              'لا توجد مجموعة صالحة للنسخ حاليًا',
                              'אין קבוצות מתאימות להעתקה',
                              'No eligible groups to copy yet',
                            ),
                          ),
                      ],
                      if (action == MenuBatchAction.copy &&
                          template != null) ...[
                        Text(
                          '${template!.group.name} · ${template!.item.name} · ${template!.group.isActive ? l.menuFilterActive : l.menuInactiveBadge}',
                        ),
                        Text(
                          template!.options
                              .map(
                                (o) =>
                                    '${o.name} (${money(o.priceDeltaMinor)})',
                              )
                              .join(' · '),
                        ),
                        Text(
                          t(
                            'نسخة مستقلة دون تغيير السعر الأساسي أو استبدال أي مجموعة موجودة.',
                            'עותק עצמאי ללא שינוי מחיר הבסיס או החלפת קבוצה קיימת.',
                            'Independent copy. Keeps the base price and existing groups.',
                          ),
                        ),
                      ],
                      if (review && outcome == null)
                        Text(
                          t(
                            'يُحفظ كل صنف على حدة ويتوقف التنفيذ عند أول مشكلة.',
                            'כל מנה נשמרת בנפרד. התהליך ייעצר בתקלה הראשונה.',
                            'Each item saves separately. Processing stops on the first problem.',
                          ),
                        ),
                      if (busy)
                        LinearProgressIndicator(
                          value: progress / picked.length,
                        ),
                      if (!review && p != null) ...[
                        const SizedBox(height: 10),
                        TextField(
                          key: ValueKey((
                            action,
                            value,
                            template?.group.id,
                            input.text,
                            name.text,
                          )),
                          decoration: InputDecoration(
                            isDense: true,
                            prefixIcon: const Icon(Icons.search),
                            hintText: context.searchMenu,
                          ),
                          onChanged: (s) => setState(() => term = s),
                        ),
                        Text(
                          t(
                            'تظهر فقط الأصناف المؤهّلة للتغيير',
                            'מוצגות רק מנות המתאימות לשינוי',
                            'Only eligible items are shown',
                          ),
                        ),
                        if (rows.isNotEmpty)
                          CheckboxListTile(
                            value: rows.every((i) => selected.contains(i.id)),
                            title: Text(
                              '${t("تحديد النتائج", "בחירת תוצאות", "Select results")} (${rows.length})',
                            ),
                            onChanged: (on) => setState(() {
                              if (on == true) {
                                selected.addAll(rows.map((i) => i.id));
                              } else {
                                selected.removeAll(rows.map((i) => i.id));
                              }
                            }),
                          ),
                        if (rows.isEmpty) Text(l.menuNoResults),
                      ],
                      for (final (index, item) in rows.indexed)
                        if (review)
                          ListTile(
                            title: Text(item.name),
                            subtitle: Text(change(item, p!)),
                            leading: outcome == null
                                ? null
                                : Icon(
                                    index < outcome.count
                                        ? Icons.check_circle_outline
                                        : Icons.help_outline,
                                  ),
                          )
                        else
                          CheckboxListTile(
                            key: Key('batch-${item.id}'),
                            value: selected.contains(item.id),
                            title: Text(item.name),
                            subtitle: Text(
                              '${catalog.categories[item.menuCategoryId]!.name} · ${change(item, p!)}',
                            ),
                            onChanged: (v) => setState(() {
                              if (v == true) {
                                selected.add(item.id);
                              } else {
                                selected.remove(item.id);
                              }
                            }),
                          ),
                    ],
                  ),
                ),
                if (buttons.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.end,
                      children: buttons,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
