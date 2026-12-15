import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import 'pos_contact_copy.dart';
import 'pos_contact_settings_repository.dart';

enum _Notice { loadFailed, denied, stale, uncertain, notSaved, saved }

/// Owner-only panel. The preview never opens WhatsApp or fetches real orders.
class PosContactSettingsPanel extends StatefulWidget {
  const PosContactSettingsPanel({
    required this.repository,
    required this.branchName,
    required this.restaurantName,
    this.initiallyExpanded = false,
    super.key,
  });
  final PosContactSettingsRepository repository;
  final String branchName, restaurantName;
  final bool initiallyExpanded;

  static bool hasPendingChanges(GlobalKey key) {
    final state = key.currentState;
    return state is _PosContactSettingsPanelState && state._dirty;
  }

  static bool isBusy(GlobalKey key) {
    final state = key.currentState;
    return state is _PosContactSettingsPanelState &&
        state._busy &&
        state._baseline != null;
  }

  @override
  State<PosContactSettingsPanel> createState() =>
      _PosContactSettingsPanelState();
}

class _PosContactSettingsPanelState extends State<PosContactSettingsPanel>
    with AutomaticKeepAliveClientMixin {
  final _fields = {
    for (final kind in PosContactMessage.values) kind: TextEditingController(),
  };
  PosContactSettings? _baseline;
  PosContactMessage _kind = PosContactMessage.contact;
  String _language = 'ar';
  bool _enabled = false;
  bool _expanded = false;
  bool _busy = false;
  int _epoch = 0;
  _Notice? _notice;

  @override
  bool get wantKeepAlive => true;

  bool get _locked =>
      _busy || _notice == _Notice.stale || _notice == _Notice.uncertain;
  TextDirection get _direction =>
      _language == 'en' ? TextDirection.ltr : TextDirection.rtl;

  String _custom(PosContactMessage kind) {
    final text = _fields[kind]!.text;
    if (text.trim().isEmpty ||
        text == defaultPosContactTemplate(kind, _language))
      return '';
    return text;
  }

  PosContactValues get _values => (
    enabled: _enabled,
    language: _language,
    contact: _custom(PosContactMessage.contact),
    ready: _custom(PosContactMessage.ready),
    dispatched: _custom(PosContactMessage.dispatched),
  );

  bool get _dirty => _baseline != null && _values != _baseline!.values;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
    if (_expanded && widget.repository.currentOwner) _request();
  }

  @override
  void didUpdateWidget(PosContactSettingsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _epoch++;
      _busy = false;
      _clear();
      if (_expanded && widget.repository.currentOwner) _request();
    }
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _clear() {
    _baseline = null;
    _notice = null;
    _kind = PosContactMessage.contact;
    for (final field in _fields.values) {
      field.clear();
    }
  }

  void _apply(PosContactSettings settings) {
    _baseline = settings;
    _language = settings.values.language;
    _enabled = settings.values.enabled;
    _fields.forEach((kind, field) {
      final text = settings.values.template(kind);
      field.text = text.isEmpty
          ? defaultPosContactTemplate(kind, _language)
          : text;
    });
  }

  Future<void> _request({bool save = false}) async {
    if (_busy || (save && (_locked || !_dirty || !_values.valid))) return;
    final epoch = ++_epoch;
    final checking = _notice == _Notice.uncertain;
    final draft = _values;
    setState(() => _busy = true);
    try {
      final result = save
          ? await widget.repository.save((
              revision: _baseline!.revision,
              values: draft,
            ))
          : await widget.repository.read();
      if (!mounted || epoch != _epoch) return;
      if (!widget.repository.currentOwner)
        throw ContactSettingsFailure.unauthorized;
      setState(() {
        _busy = false;
        if (checking && draft != result.values) {
          // Keep the draft and its original revision. Never replay a write
          // after a lost response or silently overwrite a concurrent edit.
          _notice = result.revision == _baseline!.revision
              ? _Notice.notSaved
              : _Notice.stale;
          return;
        }
        _apply(result);
        _notice = (checking || save) ? _Notice.saved : null;
      });
    } on ContactSettingsFailure catch (failure) {
      if (!mounted || epoch != _epoch) return;
      setState(() {
        _busy = false;
        if (failure == ContactSettingsFailure.unauthorized ||
            (!save && !checking && !_dirty)) {
          _clear();
        }
        _notice = switch (failure) {
          ContactSettingsFailure.unauthorized => _Notice.denied,
          ContactSettingsFailure.stale => _Notice.stale,
          ContactSettingsFailure.invalid => _Notice.notSaved,
          ContactSettingsFailure.unavailable =>
            save || checking
                ? _Notice.uncertain
                : _baseline == null
                ? _Notice.loadFailed
                : _Notice.stale,
        };
      });
    }
  }

  void _edit(VoidCallback edit) {
    if (_locked) return;
    setState(() {
      _notice = null;
      edit();
    });
  }

  void _changeLanguage(String? language) {
    if (language == null || language == _language) return;
    _edit(() {
      _fields.forEach((kind, field) {
        if (_custom(kind).isEmpty)
          field.text = defaultPosContactTemplate(kind, language);
      });
      _language = language;
    });
  }

  void _insert(String token) => _edit(() {
    final field = _fields[_kind]!;
    final selection = field.selection;
    final from = selection.isValid ? selection.start : field.text.length;
    final to = selection.isValid ? selection.end : field.text.length;
    field.value = TextEditingValue(
      text: field.text.replaceRange(from, to, token),
      selection: TextSelection.collapsed(offset: from + token.length),
    );
  });

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final copy = PosContactCopy(context);
    final colors = Theme.of(context).colorScheme;
    if (!widget.repository.currentOwner) return const SizedBox.shrink();
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: const Key('pos-contact-settings'),
        initiallyExpanded: widget.initiallyExpanded,
        maintainState: true,
        leading: Icon(Icons.chat_outlined, color: colors.primary),
        title: Text(copy.title),
        subtitle: Text(widget.branchName),
        onExpansionChanged: (expanded) {
          _expanded = expanded;
          if (expanded && !_dirty && !_locked) _request();
        },
        childrenPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_baseline != null) ...[
            SwitchListTile(
              key: const Key('pos-contact-enabled'),
              contentPadding: EdgeInsets.zero,
              value: _enabled,
              title: Text(copy.enable),
              onChanged: _locked ? null : (v) => _edit(() => _enabled = v),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, box) {
                final editor = _editor(copy);
                final preview = _preview(copy);
                if (box.maxWidth < 760) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [editor, const SizedBox(height: 16), preview],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: editor),
                    const SizedBox(width: 24),
                    Expanded(flex: 2, child: preview),
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_baseline != null)
                FilledButton.icon(
                  key: const Key('pos-contact-save'),
                  onPressed: !_locked && _dirty && _values.valid
                      ? () => _request(save: true)
                      : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(copy.save),
                ),
              if (_notice case final notice?) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    switch (notice) {
                      _Notice.saved => copy.saved,
                      _Notice.denied => copy.access,
                      _Notice.uncertain => copy.uncertain,
                      _Notice.loadFailed => copy.loadFailed,
                      _Notice.notSaved => copy.notSaved,
                      _Notice.stale => copy.stale,
                    },
                    style: TextStyle(
                      color: notice == _Notice.saved
                          ? colors.primary
                          : colors.error,
                    ),
                  ),
                ),
                if (notice == _Notice.stale ||
                    notice == _Notice.uncertain ||
                    notice == _Notice.loadFailed)
                  TextButton.icon(
                    key: const Key('pos-contact-reload'),
                    icon: const Icon(Icons.refresh),
                    onPressed: _busy ? null : () => _request(),
                    label: Text(switch (notice) {
                      _Notice.stale => copy.reload,
                      _Notice.uncertain => copy.checkSave,
                      _ => copy.retry,
                    }),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _editor(PosContactCopy copy) {
    final field = _fields[_kind]!;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final text = field.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('pos-contact-language-$_language'),
          initialValue: _language,
          isExpanded: true,
          decoration: InputDecoration(labelText: copy.language),
          items: [
            DropdownMenuItem(value: 'ar', child: Text(l10n.languageArabic)),
            DropdownMenuItem(value: 'he', child: Text(l10n.languageHebrew)),
            DropdownMenuItem(value: 'en', child: Text(l10n.languageEnglish)),
          ],
          onChanged: _locked ? null : _changeLanguage,
        ),
        const SizedBox(height: 6),
        Text(copy.languageHelp, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final kind in PosContactMessage.values)
              ChoiceChip(
                key: ValueKey('pos-contact-${kind.name}'),
                label: Text(copy.kind(kind)),
                avatar: !validPosContactTemplate(_custom(kind))
                    ? Icon(Icons.error_outline, color: theme.colorScheme.error)
                    : null,
                selected: _kind == kind,
                onSelected: (_) => setState(() => _kind = kind),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          key: ValueKey('pos-contact-field-${_kind.name}'),
          controller: field,
          textDirection: _direction,
          minLines: 3,
          maxLines: 6,
          readOnly: _locked,
          decoration: InputDecoration(
            labelText: copy.message,
            alignLabelWithHint: true,
            hintText: defaultPosContactTemplate(_kind, _language),
            hintTextDirection: _direction,
            hintMaxLines: 4,
            counterText: copy.count(text.runes.length),
            errorText: validPosContactTemplate(_custom(_kind))
                ? null
                : copy.invalid,
            errorMaxLines: 4,
          ),
          onChanged: (_) => _edit(() {}),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(copy.insert, style: theme.textTheme.bodySmall),
            for (final (token, label) in [
              ('{customer}', copy.customer),
              ('{order}', copy.order),
              ('{restaurant}', copy.restaurant),
            ])
              ActionChip(
                key: ValueKey('pos-contact-insert-$token'),
                avatar: const Icon(Icons.add, size: 16),
                label: Text(label),
                onPressed: _locked ? null : () => _insert(token),
              ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const Key('pos-contact-reset'),
            icon: const Icon(Icons.restore, size: 18),
            onPressed:
                _locked || text == defaultPosContactTemplate(_kind, _language)
                ? null
                : () => _edit(
                    () => field.text = defaultPosContactTemplate(
                      _kind,
                      _language,
                    ),
                  ),
            label: Text(copy.reset),
          ),
        ),
      ],
    );
  }

  Widget _preview(PosContactCopy copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final custom = _custom(_kind);
    final sample = renderPosContactTemplate(
      custom.isEmpty ? defaultPosContactTemplate(_kind, _language) : custom,
      customer: switch (_language) {
        'ar' => 'نور',
        'he' => 'נור',
        _ => 'Noor',
      },
      restaurant: widget.restaurantName.isNotEmpty
          ? widget.restaurantName
          : copy.restaurant,
      order: '#123',
    );
    Widget explanation(IconData icon, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(copy.example, style: theme.textTheme.labelLarge),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: const BorderRadiusDirectional.only(
                      topEnd: Radius.circular(16),
                      bottomStart: Radius.circular(16),
                      bottomEnd: Radius.circular(16),
                    ),
                  ),
                  child: Text(
                    sample.isEmpty ? '—' : sample,
                    key: const Key('pos-contact-preview'),
                    textDirection: _direction,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      height: 1.55,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        explanation(Icons.tablet_android_outlined, copy.setup),
        const SizedBox(height: 12),
        explanation(Icons.verified_user_outlined, copy.consent),
      ],
    );
  }
}
