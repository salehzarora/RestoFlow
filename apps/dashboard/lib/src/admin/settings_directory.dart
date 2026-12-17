import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'settings_topic.dart';

/// Only real, in-scope editors are passed in. The displayed list and search
/// results use that exact set, including when a membership has no branch.
class SettingsDirectory extends StatefulWidget {
  const SettingsDirectory({
    required this.pages,
    required this.beforeLeave,
    required this.branchName,
    this.orderSummary,
    this.lockEditors = false,
    super.key,
  });

  final Map<SettingsTopic, WidgetBuilder> pages;
  final Future<bool> Function() beforeLeave;
  final String? branchName;
  final Widget? orderSummary;
  final bool lockEditors;

  @override
  State<SettingsDirectory> createState() => _SettingsDirectoryState();
}

class _SettingsDirectoryState extends State<SettingsDirectory> {
  final _search = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);
  final _headerKey = GlobalKey();
  final _contentKey = GlobalKey();
  SettingsGroup? _selected;
  SettingsTopic? _detail;
  bool _leaving = false;

  List<SettingsGroup> get _groups => [
    for (final g in SettingsGroup.values)
      if (widget.pages.keys.any((t) => t.group == g)) g,
  ];
  SettingsGroup get group =>
      _groups.contains(_selected) ? _selected! : _groups.first;
  SettingsTopic? get detail =>
      widget.pages.containsKey(_detail) ? _detail : null;
  String get query => _search.text.trim();

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _open(SettingsGroup next, [SettingsTopic? target]) async {
    if (_leaving) return;
    if (detail != null && target != detail) {
      _leaving = true;
      final allowed = await widget.beforeLeave();
      if (!mounted) return;
      _leaving = false;
      if (!allowed) {
        _clearSearch();
        return;
      }
    }
    if (!_groups.contains(next) ||
        (target != null && !widget.pages.containsKey(target)))
      return;
    FocusScope.of(context).unfocus();
    _search.clear();
    setState(() {
      _selected = next;
      _detail = target;
    });
    _top();
  }

  void _top() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _clearSearch() {
    setState(_search.clear);
    _top();
  }

  static const _green = Color(0xff00684e);
  static const _tint = Color(0xffe5f6ee);
  static const _line = Color(0xffdce6e1);
  static const _ink = Color(0xff132f2d);
  static const _muted = Color(0xff526961);
  static const _pins = [
    SettingsTopic.hours,
    SettingsTopic.media,
    SettingsTopic.colors,
    SettingsTopic.logo,
  ];

  Widget _box(Widget contents) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: _line),
      borderRadius: BorderRadius.circular(16),
    ),
    clipBehavior: Clip.antiAlias,
    child: contents,
  );

  Widget _header(SettingsCopy copy, double width) {
    final title = Text(
      AppLocalizations.of(context).adminSettingsTitle,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: _ink,
        fontWeight: FontWeight.bold,
      ),
    );
    final search = TextField(
      key: const Key('settings-search'),
      controller: _search,
      onChanged: (_) {
        setState(() {});
        _top();
      },
      onSubmitted: (_) {
        final hits = widget.pages.keys.where((t) => t.matches(query));
        if (hits.length == 1) _open(hits.first.group, hits.first);
      },
      decoration: InputDecoration(
        isDense: true,
        fillColor: Colors.white,
        filled: true,
        hintText: copy.search,
        prefixIcon: const Icon(Icons.search, size: 21),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                onPressed: _clearSearch,
                icon: const Icon(Icons.close, size: 19),
              ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _line),
        ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    final pins = _pins.where(widget.pages.containsKey).toList();
    final cols = width < 320
        ? 1
        : width < 680
        ? 2
        : pins.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (width >= 580)
          Row(
            children: [
              Expanded(child: title),
              SizedBox(width: 350, child: search),
            ],
          )
        else ...[
          title,
          const SizedBox(height: 10),
          search,
        ],
        if (pins.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in pins)
                SizedBox(
                  width: ((width - 8 * (cols - 1)) / cols).floorToDouble(),
                  child: _pin(t, copy),
                ),
            ],
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _pin(SettingsTopic t, SettingsCopy copy) {
    final active = detail == t && query.isEmpty;
    return Semantics(
      selected: active,
      child: OutlinedButton(
        key: Key('settings-quick-${t.name}'),
        onPressed: () => _open(t.group, t),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
          side: BorderSide(color: active ? _green : _line),
          backgroundColor: active ? _green : Colors.white,
          foregroundColor: active ? Colors.white : _green,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(t.icon, size: 19),
            const SizedBox(width: 7),
            Flexible(
              child: Text(copy.label(t.title), textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nav(SettingsCopy copy, bool compact) => _box(
    Padding(
      padding: const EdgeInsets.all(6),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = compact && constraints.maxWidth >= 300 ? 2 : 1;
          return Wrap(
            runSpacing: 3,
            spacing: 4,
            children: [
              for (final g in _groups)
                SizedBox(
                  width: ((constraints.maxWidth - 4 * (columns - 1)) / columns)
                      .floorToDouble(),
                  child: _groupButton(copy, g, compact),
                ),
            ],
          );
        },
      ),
    ),
  );

  Widget _groupButton(SettingsCopy copy, SettingsGroup g, bool compact) {
    final selected = g == group && query.isEmpty;
    return Semantics(
      selected: selected,
      button: true,
      child: Ink(
        decoration: BoxDecoration(
          color: selected ? _tint : Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: InkWell(
          key: Key('settings-group-${g.name}'),
          onTap: () => _open(g),
          borderRadius: BorderRadius.circular(10),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: compact ? 48 : 66),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 12,
                vertical: compact ? 8 : 12,
              ),
              child: Row(
                children: [
                  Icon(g.icon, size: 20, color: selected ? _green : _muted),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          copy.label(g.title),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: selected ? _green : _ink,
                          ),
                        ),
                        if (!compact) ...[
                          const SizedBox(height: 3),
                          Text(
                            copy.label(g.hint),
                            style: const TextStyle(color: _muted, fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tag(SettingsCopy copy, SettingsTopic topic) {
    final scope = topic.scope;
    final text =
        scope == SettingsScope.branch && widget.branchName?.isNotEmpty == true
        ? '${copy.scope(scope)} · ${widget.branchName}'
        : copy.scope(scope);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _tint,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        child: Text(
          text,
          style: const TextStyle(
            color: _green,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _index(SettingsCopy copy, bool compact) {
    final items = SettingsTopic.values
        .where(
          (t) =>
              widget.pages.containsKey(t) &&
              (query.isNotEmpty ? t.matches(query) : t.group == group),
        )
        .toList();
    return _box(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 8),
            child: Text(
              query.isEmpty ? copy.label(group.title) : copy.results,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: _ink,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (query.isEmpty &&
              group == SettingsGroup.orders &&
              widget.orderSummary != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              child: widget.orderSummary,
            ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(copy.noResults),
            ),
          for (final item in items) ...[
            if (item != items.first)
              const Divider(height: 1, color: _line, indent: 16, endIndent: 16),
            if (item == SettingsTopic.privacy && query.isEmpty)
              ExpansionTile(
                key: const Key('settings-site-advanced'),
                leading: const Icon(Icons.tune, color: _green),
                title: Text(AppLocalizations.of(context).menuAdvancedSection),
                shape: const Border(),
                collapsedShape: const Border(),
                children: [_topicRow(copy, item, compact)],
              )
            else
              _topicRow(copy, item, compact),
          ],
        ],
      ),
    );
  }

  Widget _topicRow(
    SettingsCopy copy,
    SettingsTopic item,
    bool compact,
  ) => Semantics(
    button: true,
    child: InkWell(
      key: Key('settings-topic-${item.name}'),
      onTap: () => _open(item.group, item),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 18,
          vertical: 15,
        ),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: const Color(0xfff0f6f3),
              ),
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Icon(item.icon, size: 20, color: _green),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy.label(item.title),
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    query.isEmpty
                        ? copy.label(item.hint)
                        : copy.label(item.group.title),
                    style: const TextStyle(color: _muted, fontSize: 13),
                  ),
                  if (compact) ...[const SizedBox(height: 5), _tag(copy, item)],
                ],
              ),
            ),
            if (!compact) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 155),
                child: _tag(copy, item),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios, size: 14, color: _muted),
          ],
        ),
      ),
    ),
  );

  Widget _content(SettingsCopy copy, bool wide) {
    final current = detail;
    return LayoutBuilder(
      builder: (context, c) {
        final compact = c.maxWidth < 480;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!wide && query.isEmpty && current == null) ...[
              _nav(copy, true),
              const SizedBox(height: 12),
            ],
            // Search must not unmount an editor with a dirty draft or pending save.
            if (current != null)
              Offstage(
                key: const ValueKey('active-settings-editor'),
                offstage: query.isNotEmpty,
                child: ExcludeFocus(
                  excluding: query.isNotEmpty,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 5,
                        children: [
                          TextButton.icon(
                            key: const Key('settings-back'),
                            onPressed: () => _open(group),
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: Text(copy.label(group.title)),
                          ),
                          _tag(copy, current),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (current.scope == SettingsScope.site) ...[
                        Wrap(
                          spacing: 16,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              copy.label(current.title),
                              key: const Key('settings-site-title'),
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: _ink,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            if (current.opensSiteMedia)
                              Text(
                                copy.mediaTabsHint,
                                key: const Key('settings-site-media-hint'),
                                style: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.copyWith(color: _muted),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      // Preserve search, page navigation and scrolling in
                      // inspect mode, but block input on the editor itself.
                      ExcludeFocus(
                        excluding: widget.lockEditors,
                        child: IgnorePointer(
                          key: const Key('settings-editor-lock'),
                          ignoring: widget.lockEditors,
                          child: widget.pages[current]!(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (query.isNotEmpty || current == null) _index(copy, compact),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = SettingsCopy(context);
    return Material(
      color: Colors.white,
      key: const Key('settings-page-white'),
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth >= 800;
          // Flutter's desktop dropdown route extends 24 px past the field.
          // Leave its outer edge inside the window in both reading directions.
          final pad = c.maxWidth >= 650 ? 26.0 : 12.0;
          // Keep the header within the scroll on short displays / open keyboard.
          final fixed =
              c.maxHeight >= 560 &&
              c.maxWidth >= 600 &&
              MediaQuery.textScalerOf(context).scale(14) <= 20;
          final header = KeyedSubtree(
            key: _headerKey,
            child: _header(copy, c.maxWidth - 2 * pad),
          );
          final page = SingleChildScrollView(
            // Give each editor its own viewport. A reused web semantics tree
            // can keep the previous form's scroll offset after a shortcut.
            key: ValueKey((group, detail)),
            controller: _scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!fixed) header,
                KeyedSubtree(
                  key: _contentKey,
                  child: _content(copy, wide && fixed),
                ),
                // Leave room to scroll the final Save row clear of the edge.
                SizedBox(height: detail == null ? 22 : 80),
              ],
            ),
          );
          return Padding(
            padding: EdgeInsetsDirectional.fromSTEB(pad, pad, pad, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (fixed) header,
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (wide && fixed) ...[
                        SizedBox(
                          width: c.maxWidth > 1050 ? 250 : 214,
                          child: SingleChildScrollView(
                            primary: false,
                            child: _nav(copy, false),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                      Expanded(child: page),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
