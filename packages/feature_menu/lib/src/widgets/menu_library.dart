import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';
import '../data/menu_catalog.dart';
import '../data/minor_money.dart';
import '../screens/item_editor_screen.dart';
import 'menu_bulk.dart';
import 'menu_rule_fields.dart';
import 'menu_workspace_labels.dart';

class MenuLibrary extends ConsumerStatefulWidget {
  const MenuLibrary({
    super.key,
    required this.catalog,
    required this.onOpen,
    this.branchName,
  });
  final MenuCatalog catalog;
  final ValueChanged<MenuEditorTarget> onOpen;
  final String? branchName;
  @override
  ConsumerState<MenuLibrary> createState() => _LibraryState();
}

class _LibraryState extends ConsumerState<MenuLibrary> {
  Future<void> _editRules(MenuTemplate template) async {
    final t = context.menuText;
    final key = GlobalKey<MenuRuleFieldsState>();
    final updated = await showDialog<MenuGroupRules>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(template.group.name),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 460,
            child: MenuRuleFields(
              key: key,
              initial: template.group.rules,
              existing: true,
              active: template.group.isActive,
              initiallyActive: template.group.isActive,
              activeOptionCount: template.available,
              prefix: 'menu-library',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () {
              final value = key.currentState!.validate();
              if (value != null) Navigator.pop(context, value);
            },
            child: Text(t('اختيار الأصناف', 'בחירת מנות', 'Choose items')),
          ),
        ],
      ),
    );
    if (updated != null && mounted) {
      if (template.group.rules == updated) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t('لم تتغير القواعد', 'הכללים לא השתנו', 'Rules unchanged'),
            ),
          ),
        );
        return;
      }
      await showMenuBulk(
        context,
        ref,
        widget.catalog,
        source: template,
        rules: updated,
        branchName: widget.branchName,
      );
    }
  }

  String term = '';
  @override
  Widget build(BuildContext context) {
    final t = context.menuText;
    final l = AppLocalizations.of(context);
    final entries = widget.catalog.library.values
        .where(
          (list) => list.any(
            (e) => [
              e.group.name,
              e.item.name,
              ...e.options.map((o) => o.name),
            ].any((s) => menuSearchKey(s).contains(term)),
          ),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: context.searchMenu,
              isDense: true,
            ),
            onChanged: (s) => setState(() => term = menuSearchKey(s)),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            itemCount: entries.length + 1,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              if (index == 0)
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    entries.isEmpty
                        ? (term.isNotEmpty
                              ? l.menuNoResults
                              : t(
                                  'أضف مجموعة من شاشة تعديل الصنف لتظهر هنا',
                                  'הוסיפו קבוצה מתוך עריכת מנה',
                                  'Create a group in the item editor to see it here',
                                ))
                        : t(
                            'جمعنا النسخ المتطابقة لتسهيل البحث. التعديل يطال الأصناف التي تحددها فقط.',
                            'עותקים זהים מוצגים יחד. רק המנות שתסמנו יעודכנו.',
                            'Identical copies are listed together. Only the items you select will change.',
                          ),
                  ),
                );
              final uses = entries[index - 1];
              final g = uses.first;
              final m = g.group;
              return ExpansionTile(
                key: PageStorageKey('library-${m.id}'),
                tilePadding: EdgeInsets.zero,
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                title: Text('${m.name} · ${uses.length} ${l.menuItemsHeading}'),
                subtitle: Text(
                  [
                    if (!m.isActive) l.menuInactiveBadge,
                    if (g.minimum == 0)
                      t('اختياري', 'רשות', 'Optional')
                    else
                      '${t("مطلوب", "חובה", "Required")} ${g.minimum}',
                    if (m.allowQuantity)
                      '${t("تكرار", "כמות", "Repeat")} ×${m.maxQuantity ?? '∞'}',
                    g.options.map((o) => o.name).join('، '),
                  ].join(' · '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                children: [
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      for (final use in uses)
                        ActionChip(
                          label: Text(use.item.name),
                          avatar: const Icon(Icons.restaurant_menu, size: 16),
                          onPressed: () =>
                              widget.onOpen(MenuEditorTarget(item: use.item)),
                        ),
                    ],
                  ),
                  for (final (n, o) in g.options.indexed)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${o.name}${o.isActive ? '' : ' · ${l.menuInactiveBadge}'}',
                      ),
                      subtitle: Text(
                        '${formatMenuPriceLabel(o.priceDeltaMinor, g.item.currencyCode)} ${g.item.currencyCode}',
                      ),
                      trailing: IconButton(
                        tooltip: t(
                          'تعديل النسخ المحددة',
                          'עדכון עותקים נבחרים',
                          'Edit selected copies',
                        ),
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => showMenuBulk(
                          context,
                          ref,
                          widget.catalog,
                          source: g,
                          option: n,
                          branchName: widget.branchName,
                        ),
                      ),
                    ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton.icon(
                      onPressed: () => _editRules(g),
                      icon: const Icon(Icons.tune),
                      label: Text(
                        t(
                          'تعديل قواعد الاختيار',
                          'עריכת כללי בחירה',
                          'Edit selection rules',
                        ),
                      ),
                    ),
                  ),
                  if (g.portable)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.copy_all_outlined),
                        onPressed: () => showMenuBulk(
                          context,
                          ref,
                          widget.catalog,
                          source: g,
                          branchName: widget.branchName,
                        ),
                        label: Text(
                          t(
                            'نسخ لأصناف أخرى',
                            'העתקה למנות נוספות',
                            'Copy to other items',
                          ),
                        ),
                      ),
                    )
                  else
                    Text(
                      t(
                        'راجع الخيارات أو روابط تحضير المطبخ قبل نسخ هذه المجموعة وحدها.',
                        'בדקו אפשרויות וקישורי הכנה לפני העתקה.',
                        'Check choices and kitchen links before copying this group alone.',
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
