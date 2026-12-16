import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/menu_catalog.dart';
import '../models/menu_item.dart';
import '../widgets/menu_workspace_labels.dart';
import '../widgets/menu_bulk.dart';
import '../widgets/menu_library.dart';
import '../models/menu_entity_type.dart';
import '../models/menu_scope.dart';
import '../models/menu_snapshot.dart';
import '../state/menu_providers.dart';
import '../widgets/menu_badges.dart';
import '../widgets/menu_category_list.dart';
import '../widgets/menu_components.dart';
import '../widgets/menu_entity_forms.dart';
import '../widgets/menu_item_list.dart';
import '../widgets/menu_state_views.dart';
import 'item_editor_screen.dart';

/// The owner menu management surface (RF-111): a polished page header + a
/// search/filter toolbar over a responsive master/detail (categories + items),
/// with an in-place item editor. All navigation is internal state (no GoRouter /
/// pushed routes) so the whole tree stays under the feature ProviderScope
/// overrides. Read/write run against the injected seam (demo store today).
class MenuManagementScreen extends ConsumerStatefulWidget {
  const MenuManagementScreen({
    super.key,
    this.branchName,
    this.branches = const {},
    this.onBranchChanged,
  });
  final Map<String, String> branches;
  final ValueChanged<String>? onBranchChanged;
  final String? branchName;

  static const double _wideBreakpoint = RestoflowBreakpoints.wide;

  @override
  ConsumerState<MenuManagementScreen> createState() =>
      MenuManagementScreenState();
}

enum _Page { items, library, review }

class MenuManagementScreenState extends ConsumerState<MenuManagementScreen> {
  final _editor = GlobalKey<ItemEditorViewState>();
  MenuEditorTarget? _editing;
  MenuItem? _duplicate;
  _Page _page = _Page.items;
  MenuCatalog? _catalog;
  MenuSnapshot? _previous;
  Future<bool> confirmLeave() async =>
      await _editor.currentState?.requestLeave() ?? true;
  void _copy(MenuItem source) => setState(() {
    _duplicate = source;
    _editing = MenuEditorTarget(categoryId: source.menuCategoryId);
  });
  void _switch(_Page p) => setState(() {
    _page = p;
    _query = '';
    _filter = MenuActiveFilter.all;
  });
  String? _selectedCategoryId;
  bool _narrowShowItems = false;
  String _query = '';
  MenuActiveFilter _filter = MenuActiveFilter.all;

  void _openEditor(MenuEditorTarget target) =>
      setState(() => _editing = target);

  void _closeEditor() => setState(() {
    _editing = null;
    _duplicate = null;
  });

  void _selectCategory(String id) => setState(() {
    _selectedCategoryId = id;
    _narrowShowItems = true;
  });

  Future<void> _addCategory() async {
    final l10n = AppLocalizations.of(context);
    if (await showCategoryFormDialog(context) && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.menuSavedSnack)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final snapshotAsync = ref.watch(menuSnapshotProvider);
    final scope = ref.watch(menuScopeProvider);

    return snapshotAsync.when(
      skipError: _editing != null,
      loading: () => const MenuLoadingView(),
      error: (error, _) => MenuStateView(
        icon: Icons.error_outline,
        title: l10n.menuLoadError,
        body: l10n.menuLoadErrorBody,
        action: FilledButton.icon(
          onPressed: () => ref.invalidate(menuSnapshotProvider),
          icon: const Icon(Icons.refresh),
          label: Text(l10n.menuRetry),
        ),
      ),
      data: (snapshot) {
        final editing = _editing;
        if (editing != null) {
          return ItemEditorView(
            key: _editor,
            duplicateSource: _duplicate,
            snapshot: snapshot,
            scope: scope,
            target: editing,
            onClose: _closeEditor,
          );
        }
        // MENU-ORDER-001 (Codex): pin the AUTO-selected first category into
        // explicit state on first load, so a later category reorder cannot drift
        // the items panel. Once pinned, _resolveSelected keys on the id (stable
        // across a reorder+reload — only display_order changes, not ids).
        if (_selectedCategoryId == null) {
          final resolved = _resolveSelected(snapshot);
          if (resolved != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _selectedCategoryId == null) {
                setState(() => _selectedCategoryId = resolved);
              }
            });
          }
        }
        if (!identical(snapshot, _previous) || _catalog?.scope != scope) {
          _catalog = MenuCatalog(snapshot, scope);
          _previous = snapshot;
        }
        return _surface(context, l10n, snapshot, scope);
      },
    );
  }

  Widget _surface(
    BuildContext context,
    AppLocalizations l10n,
    MenuSnapshot snapshot,
    MenuScope scope,
  ) {
    // MENU-ORDER-001 (Codex #5): the "Add category" control lives in the toolbar
    // (outside MenuCategoryList's IgnorePointer) — disable it while the CATEGORY
    // sibling reorder persists, so a new category cannot race the 1..N rewrite.
    final categoryReordering = ref.watch(
      menuReorderInFlightProvider(
        MenuReorderScope(
          organizationId: scope.organizationId,
          restaurantId: scope.restaurantId,
          branchId: scope.branchId,
          entity: MenuEntityType.category,
          parentId: scope.restaurantId,
        ),
      ),
    );
    final catalog = _catalog!;
    final branchName = widget.branchName;
    final selector =
        widget.branches.containsKey(scope.branchId) &&
            widget.branches.length > 1
        ? DropdownButton<String>(
            key: const Key('menu-branch'),
            value: scope.branchId,
            items: [
              for (final e in widget.branches.entries)
                DropdownMenuItem(
                  value: e.key,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(e.value, overflow: TextOverflow.ellipsis),
                  ),
                ),
            ],
            onChanged: (id) {
              if (id != null) widget.onBranchChanged?.call(id);
            },
          )
        : null;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final across =
        _page == _Page.review ||
        _query.trim().isNotEmpty ||
        _filter != MenuActiveFilter.all;
    final category = _resolveSelected(snapshot);
    final compact = MediaQuery.sizeOf(context).height < 580;
    final controls = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 3,
          children: [
            for (final entry in {
              _Page.items: l10n.menuItemsHeading,
              _Page.library: context.libraryTitle,
              _Page.review:
                  '${context.reviewTitle} · ${catalog.findings.length}',
            }.entries)
              ChoiceChip(
                key: Key('menu-tab-${entry.key.name}'),
                label: Text(entry.value),
                showCheckmark: false,
                selected: _page == entry.key,
                onSelected: (_) => _switch(entry.key),
              ),
          ],
        ),
        if (catalog.items.isNotEmpty && _page != _Page.library)
          OutlinedButton.icon(
            key: const Key('menu-bulk'),
            onPressed: () =>
                showMenuBulk(context, ref, catalog, branchName: branchName),
            icon: const Icon(Icons.checklist, size: 18),
            label: Text(context.bulkTitle),
          ),
      ],
    );
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.sizeOf(context).height * (compact ? .36 : .47),
            ),
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.fromSTEB(
                narrow ? 10 : 20,
                narrow ? 6 : 14,
                narrow ? 10 : 20,
                10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!compact && !narrow) ...[
                    MenuPageHeader(
                      title: l10n.menuManagementTitle,
                      trailing:
                          selector ??
                          (branchName == null
                              ? MenuScopeChip(branchId: scope.branchId)
                              : Chip(
                                  avatar: const Icon(
                                    Icons.storefront_outlined,
                                    size: 17,
                                  ),
                                  label: Text(branchName),
                                )),
                    ),
                    const SizedBox(height: 6),
                  ],
                  if ((compact || narrow) && selector != null)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: selector,
                    ),
                  controls,
                  if (_page != _Page.library) ...[
                    const SizedBox(height: 8),
                    MenuToolbar(
                      query: _query,
                      onQueryChanged: (value) => setState(() => _query = value),
                      filter: _filter,
                      onFilterChanged: (value) =>
                          setState(() => _filter = value),
                      trailing: _page == _Page.review
                          ? null
                          : FilledButton.icon(
                              onPressed: categoryReordering
                                  ? null
                                  : _addCategory,
                              icon: const Icon(Icons.add),
                              label: Text(l10n.menuAddCategory),
                            ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                RestoflowSpacing.lg,
                0,
                RestoflowSpacing.lg,
                RestoflowSpacing.lg,
              ),
              child: MenuSurfacePanel(
                child: _page == _Page.library
                    ? MenuLibrary(
                        catalog: catalog,
                        onOpen: _openEditor,
                        branchName: branchName,
                      )
                    : across && category != null
                    ? MenuItemList(
                        snapshot: snapshot,
                        categoryId: category,
                        scope: scope,
                        onOpenEditor: _openEditor,
                        query: _query,
                        filter: _filter,
                        review: _page == _Page.review,
                        across: true,
                        onDuplicate: _copy,
                        catalog: catalog,
                      )
                    : _MasterDetail(
                        catalog: catalog,
                        onDuplicate: _copy,
                        snapshot: snapshot,
                        scope: scope,
                        query: _query,
                        filter: _filter,
                        selectedCategoryId: _resolveSelected(snapshot),
                        narrowShowItems: _narrowShowItems,
                        onSelectCategory: _selectCategory,
                        onBackToCategories: () =>
                            setState(() => _narrowShowItems = false),
                        onOpenEditor: _openEditor,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String? _resolveSelected(MenuSnapshot snapshot) {
    final categories = snapshot.visibleCategories();
    if (categories.any((c) => c.id == _selectedCategoryId)) {
      return _selectedCategoryId;
    }
    return categories.isEmpty ? null : categories.first.id;
  }
}

class _MasterDetail extends StatelessWidget {
  const _MasterDetail({
    required this.catalog,
    required this.onDuplicate,
    required this.snapshot,
    required this.scope,
    required this.query,
    required this.filter,
    required this.selectedCategoryId,
    required this.narrowShowItems,
    required this.onSelectCategory,
    required this.onBackToCategories,
    required this.onOpenEditor,
  });

  final MenuCatalog catalog;
  final ValueChanged<MenuItem> onDuplicate;
  final MenuSnapshot snapshot;
  final MenuScope scope;
  final String query;
  final MenuActiveFilter filter;
  final String? selectedCategoryId;
  final bool narrowShowItems;
  final ValueChanged<String> onSelectCategory;
  final VoidCallback onBackToCategories;
  final ValueChanged<MenuEditorTarget> onOpenEditor;

  Widget _itemsPanel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categoryId = selectedCategoryId;
    if (categoryId == null) {
      return MenuStateView(
        icon: Icons.touch_app_outlined,
        title: l10n.menuSelectCategoryHint,
      );
    }
    return MenuItemList(
      catalog: catalog,
      onDuplicate: onDuplicate,
      snapshot: snapshot,
      categoryId: categoryId,
      scope: scope,
      query: query,
      filter: filter,
      onOpenEditor: onOpenEditor,
    );
  }

  Widget _categoryList() {
    return MenuCategoryList(
      snapshot: snapshot,
      selectedCategoryId: selectedCategoryId,
      query: query,
      filter: filter,
      onSelect: onSelectCategory,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide =
            constraints.maxWidth >= MenuManagementScreen._wideBreakpoint;
        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: RestoflowPanelWidths.masterPane,
                child: _categoryList(),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: _itemsPanel(context)),
            ],
          );
        }
        if (narrowShowItems && selectedCategoryId != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onBackToCategories,
                  icon: const BackButtonIcon(),
                  label: Text(
                    AppLocalizations.of(context).menuCategoriesHeading,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(child: _itemsPanel(context)),
            ],
          );
        }
        return _categoryList();
      },
    );
  }
}
