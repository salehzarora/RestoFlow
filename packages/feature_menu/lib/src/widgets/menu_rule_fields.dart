import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/menu_validation.dart';
import '../models/menu_group_rules.dart';
export '../models/menu_group_rules.dart';
import '../models/menu_field_error.dart';
import 'menu_l10n.dart';

enum _Choice { one, optional, multiple }

_Choice _mode(MenuGroupRules rules) {
  if (rules.selectionType == 'single') return _Choice.one;
  if (rules.minSelect == 0 &&
      !rules.isRequired &&
      rules.maxSelect == 1 &&
      !rules.allowQuantity) {
    return _Choice.optional;
  }
  return _Choice.multiple;
}

extension _RuleCopy on AppLocalizations {
  String _text(String ar, String he, String en) => switch (localeName) {
    'ar' => ar,
    'he' => he,
    _ => en,
  };
  String _label(_Choice choice) => switch (choice) {
    _Choice.one => _text(
      'اختيار واحد إلزامي',
      'בחירה אחת חובה',
      'Exactly one · required',
    ),
    _Choice.optional => _text(
      'اختيار واحد كحد أقصى (اختياري)',
      'עד בחירה אחת (רשות)',
      'Up to one · optional',
    ),
    _Choice.multiple => _text(
      'عدة خيارات',
      'מספר אפשרויות',
      'Multiple choices',
    ),
  };
}

String menuRuleSummary(AppLocalizations l10n, MenuGroupRules rules) {
  final mode = _mode(rules);
  if (mode != _Choice.multiple) return l10n._label(mode);
  final min = rules.isRequired && rules.minSelect == 0 ? 1 : rules.minSelect;
  return [
    l10n._label(mode),
    '${l10n.menuMinSelectLabel} ${dashboardCount(min)}',
    if (rules.maxSelect != null)
      '${l10n.menuMaxSelectLabel} ${dashboardCount(rules.maxSelect!)}',
    if (rules.allowQuantity)
      rules.maxQuantity == null
          ? l10n.menuAllowQuantityLabel
          : '${l10n.menuMaxQuantityLabel} ${dashboardCount(rules.maxQuantity!)}',
  ].join(' · ');
}

/// Both the local copy and server-backed dialogs use these same rules.
/// The parent reads [MenuRuleFieldsState.validate] only on Save.
class MenuRuleFields extends StatefulWidget {
  const MenuRuleFields({
    required this.initial,
    required this.existing,
    required this.active,
    required this.initiallyActive,
    required this.activeOptionCount,
    required this.prefix,
    super.key,
  });

  final MenuGroupRules initial;
  final bool existing;
  final bool active;
  final bool initiallyActive;
  final int? activeOptionCount;
  final String prefix;

  @override
  State<MenuRuleFields> createState() => MenuRuleFieldsState();
}

class MenuRuleFieldsState extends State<MenuRuleFields> {
  late final _initialMode = _mode(widget.initial);
  late _Choice _choice = _initialMode;
  late final _min = TextEditingController(
    text: _initialMode == _Choice.multiple ? '${_initialMin}' : '0',
  );
  late final _max = TextEditingController(
    text: _initialMode == _Choice.multiple
        ? widget.initial.maxSelect?.toString() ?? ''
        : '',
  );
  late bool _repeat = widget.initial.allowQuantity;
  late final _units = TextEditingController(
    // An empty cap on an existing group means unlimited. Only a new group
    // gets the suggested five when repeats are first enabled.
    text:
        widget.initial.maxQuantity?.toString() ?? (widget.existing ? '' : '5'),
  );
  bool _submitted = false;

  int get _initialMin =>
      widget.initial.isRequired && widget.initial.minSelect == 0
      ? 1
      : widget.initial.minSelect;

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _units.dispose();
    super.dispose();
  }

  int? _number(String input) {
    final text = input.trim();
    if (!RegExp(r'^-?[0-9]+$').hasMatch(text)) return null;
    final value = int.tryParse(text);
    return value != null && value.abs() <= 2147483647 ? value : null;
  }

  int? get _minimum => _min.text.trim().isEmpty ? 0 : _number(_min.text);
  int? get _maximum => _number(_max.text);
  int? get _quantity => _number(_units.text);

  bool get _unchanged =>
      widget.existing &&
      _choice == _initialMode &&
      (_choice != _Choice.multiple ||
          (_minimum == _initialMin &&
              _max.text.trim() ==
                  (widget.initial.maxSelect?.toString() ?? '') &&
              _repeat == widget.initial.allowQuantity &&
              (!_repeat ||
                  _units.text.trim() ==
                      (widget.initial.maxQuantity?.toString() ?? ''))));

  MenuFieldError? get _minError => _minimum == null
      ? MenuFieldError.notAnInteger
      : validateMinSelect(_minimum!);

  MenuFieldError? get _maxError {
    if (_max.text.trim().isNotEmpty && _maximum == null)
      return MenuFieldError.notAnInteger;
    return validateMaxSelect(_maximum, _minimum ?? 0);
  }

  MenuFieldError? get _quantityError {
    if (!_repeat || _units.text.trim().isEmpty) return null;
    return _quantity == null
        ? MenuFieldError.notAnInteger
        : validateMaxQuantity(_quantity);
  }

  String? _limitError(AppLocalizations l) {
    final multiple = _choice == _Choice.multiple;
    final min = multiple
        ? _minimum ?? 0
        : _choice == _Choice.one
        ? 1
        : 0;
    if (multiple && _maximum == 0) {
      return l._text(
        'اكتب 1 أو أكثر أو اترك الحد الأقصى فارغًا.',
        'יש להזין 1 ומעלה או להשאיר את המקסימום ריק.',
        'Set the maximum to at least 1 or leave it blank.',
      );
    }
    if (min > 20)
      return l._text(
        'الموقع يسمح بـ20 خيارًا مختلفًا للوجبة كلها. خفّض الحد الأدنى.',
        'באתר אפשר לבחור עד 20 אפשרויות שונות למנה. יש להקטין את המינימום.',
        'The website allows 20 different choices across the whole item. Lower the minimum.',
      );
    final available = widget.activeOptionCount;
    if (widget.active &&
        available != null &&
        (available == 0 || min > available)) {
      return l._text(
        'عدد الخيارات المتاحة للموقع $available. أضف خيارات كافية أو عطّل المجموعة مؤقتًا.',
        'מספר האפשרויות הזמינות באתר הוא $available. הוסיפו אפשרויות או השביתו את הקבוצה זמנית.',
        'Options available on the website · $available. Add enough choices or switch this group off for now.',
      );
    }
    return null;
  }

  MenuGroupRules? validate() {
    setState(() => _submitted = true);
    if (_unchanged && (!widget.active || widget.initiallyActive)) {
      // Single groups may have legacy min/max and required flags. A rename
      // must not rewrite them, nor a disabled group's stored quantity cap.
      return widget.initial;
    }
    if (_limitError(AppLocalizations.of(context)) != null) return null;
    if (_choice == _Choice.multiple &&
        (_minError != null || _maxError != null || _quantityError != null)) {
      return null;
    }
    if (_unchanged) return widget.initial;
    final multiple = _choice == _Choice.multiple;
    final min = multiple
        ? _minimum!
        : _choice == _Choice.one
        ? 1
        : 0;
    return (
      selectionType: _choice == _Choice.one ? 'single' : 'multiple',
      minSelect: min,
      maxSelect: multiple ? _maximum : 1,
      isRequired: min > 0,
      allowQuantity: multiple && _repeat,
      maxQuantity: multiple && _repeat ? _quantity : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final limitError = _limitError(l);
    Widget number(
      String suffix,
      TextEditingController input,
      String label,
      MenuFieldError? error,
    ) => TextField(
      key: ValueKey('${widget.prefix}-$suffix'),
      controller: input,
      keyboardType: TextInputType.number,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        errorMaxLines: 3,
        errorText: !_submitted || error == null
            ? null
            : l.menuFieldErrorText(error),
      ),
    );
    final min = number('min', _min, l.menuMinSelectLabel, _minError);
    final max = number('max', _max, l.menuMaxSelectLabel, _maxError);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RestoflowSpacing.sm,
      children: [
        DropdownButtonFormField<_Choice>(
          key: ValueKey('${widget.prefix}-selection'),
          initialValue: _choice,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l.menuSelectionTypeLabel,
            border: const OutlineInputBorder(),
          ),
          items: [
            for (final choice in _Choice.values)
              DropdownMenuItem(
                key: ValueKey('${widget.prefix}-choice-${choice.name}'),
                value: choice,
                child: Text(l._label(choice), overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (choice) {
            if (choice != null) setState(() => _choice = choice);
          },
        ),
        if (_choice == _Choice.multiple) ...[
          Text(
            l._text(
              'الحدّان لعدد الخيارات المختلفة. اكتب 0 في الحد الأدنى لجعل الاختيار اختياريًا.',
              'הגבולות מתייחסים לאפשרויות שונות. מינימום 0 מאפשר לדלג.',
              'Count different choices. A minimum of 0 makes the group optional.',
            ),
            style: theme.textTheme.bodySmall,
          ),
          LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth < 340
                ? Column(spacing: RestoflowSpacing.md, children: [min, max])
                : Row(
                    children: [
                      Expanded(child: min),
                      const SizedBox(width: RestoflowSpacing.sm),
                      Expanded(child: max),
                    ],
                  ),
          ),
          SwitchListTile(
            key: ValueKey('${widget.prefix}-allow-quantity'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.menuAllowQuantityLabel),
            subtitle: Text(
              l._text(
                'جبنة ×2 تُحسب خيارًا واحدًا وتتكرر تكلفتها مرتين.',
                'גבינה ×2 נספרת כאפשרות אחת, והמחיר מחושב פעמיים.',
                'Double cheese counts as one choice and is charged twice.',
              ),
            ),
            value: _repeat,
            onChanged: (value) => setState(() => _repeat = value),
          ),
          if (_repeat)
            number(
              'max-quantity',
              _units,
              l.menuMaxQuantityLabel,
              _quantityError,
            ),
          Text(
            l._text(
              'الحد الفارغ بلا سقف من المطعم. على الموقع حتى 20 خيارًا مختلفًا للوجبة و20 وحدة من كل خيار.',
              'שדה ריק משאיר את הגבול פתוח במסעדה. באתר עד 20 אפשרויות שונות למנה ועד 20 יחידות לכל אפשרות.',
              'Blank limits are uncapped by the restaurant. The website allows 20 distinct choices per item and 20 units per choice.',
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (limitError != null)
          Text(
            limitError,
            key: ValueKey('${widget.prefix}-limit-warning'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          )
        else if (!widget.existing)
          Text(
            l._text(
              'تُحفظ المجموعة غير نشطة. أضف الخيارات ثم عدّل المجموعة وفعّلها لتظهر للزبون.',
              'הקבוצה תישמר כלא פעילה. הוסיפו אפשרויות ואז ערכו והפעילו את הקבוצה כדי שתוצג ללקוח.',
              'The group starts inactive. Add choices, then edit the group and switch it on to show customers.',
            ),
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
  }
}
