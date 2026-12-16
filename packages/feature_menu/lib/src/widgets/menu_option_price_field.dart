import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/minor_money.dart';

/// One amount field, two ways to enter it. Only the signed delta is written.
class MenuOptionPriceField extends StatefulWidget {
  const MenuOptionPriceField({
    required this.currencyCode,
    required this.initialDeltaMinor,
    required this.basePriceMinor,
    required this.prefix,
    this.draft = false,
    super.key,
  });

  final String currencyCode;
  final int initialDeltaMinor;
  final int? basePriceMinor;
  final String prefix;
  final bool draft;

  @override
  State<MenuOptionPriceField> createState() => MenuOptionPriceFieldState();
}

class MenuOptionPriceFieldState extends State<MenuOptionPriceField> {
  late final _amount = TextEditingController(
    text: formatMinorUnits(widget.initialDeltaMinor, widget.currencyCode),
  );
  bool _totalMode = false;
  bool _submitted = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int? get _delta {
    final input = _amount.text.trim();
    // Reject oversized input before parsing, including in web builds where
    // intermediate integer amounts must fit in JavaScript's safe range.
    final whole = input.split('.').first;
    final digits = whole.replaceFirst(RegExp(r'^[+-]?0*'), '');
    if (digits.length + currencyExponent(widget.currencyCode) > 15) return null;
    final amount = parseMajorToMinor(input, widget.currencyCode);
    if (amount == null) return null;
    return _totalMode ? amount - widget.basePriceMinor! : amount;
  }

  int? validate() {
    setState(() => _submitted = true);
    final delta = _delta;
    if (delta == null) return null;
    if (widget.basePriceMinor case final base?) {
      if (base + delta < 0 && delta != widget.initialDeltaMinor) return null;
    }
    return delta;
  }

  void _switch(bool totalMode) {
    if (_totalMode == totalMode) return;
    final delta = _delta;
    if (delta == null) {
      setState(() => _submitted = true);
      return;
    }
    setState(() {
      _totalMode = totalMode;
      _submitted = false;
      final value = totalMode ? widget.basePriceMinor! + delta : delta;
      _amount.text = formatMinorUnits(value, widget.currencyCode);
      _amount.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _amount.text.length,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final base = widget.basePriceMinor;
    final delta = _delta;
    final total = base != null && delta != null ? base + delta : null;
    String copy(String ar, String he, String en) => switch (l.localeName) {
      'ar' => ar,
      'he' => he,
      _ => en,
    };
    String money(int minor) => formatMenuPriceLabel(minor, widget.currencyCode);
    final totalLabel = copy(
      'السعر مع الخيار',
      'מחיר עם האפשרות',
      'Price with option',
    );
    final deltaLabel = copy('فرق السعر', 'הפרש מחיר', 'Price difference');
    return Column(
      spacing: RestoflowSpacing.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (base != null)
          Wrap(
            spacing: RestoflowSpacing.sm,
            children: [
              ChoiceChip(
                key: ValueKey('${widget.prefix}-delta-mode'),
                label: Text(deltaLabel),
                selected: !_totalMode,
                onSelected: (_) => _switch(false),
              ),
              ChoiceChip(
                key: ValueKey('${widget.prefix}-total-mode'),
                label: Text(totalLabel),
                selected: _totalMode,
                onSelected: (_) => _switch(true),
              ),
            ],
          ),
        TextField(
          key: ValueKey('${widget.prefix}-${_totalMode ? 'total' : 'delta'}'),
          controller: _amount,
          textDirection: TextDirection.ltr,
          keyboardType: TextInputType.numberWithOptions(
            decimal: true,
            signed: !_totalMode,
          ),
          decoration: InputDecoration(
            labelText: _totalMode ? totalLabel : deltaLabel,
            border: const OutlineInputBorder(),
            suffixText: widget.currencyCode,
            errorMaxLines: 2,
            errorText: _submitted && delta == null
                ? l.menuErrorAmount
                : total != null && total < 0
                ? l.menuErrorNegativePrice
                : null,
          ),
          onChanged: (_) => setState(() {}),
        ),
        if (total != null && base != null && delta != null) ...[
          Text(
            '${widget.draft ? l.menuPriceLabel : copy('السعر الأساسي المحفوظ', 'מחיר בסיס שמור', 'Saved base price')} '
            '\u2066${money(base)} ${delta < 0 ? '−' : '+'} ${money(delta.abs())} = ${money(total)} ${widget.currencyCode}\u2069',
            key: ValueKey('${widget.prefix}-preview'),
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            copy(
              'السعر لخيار واحد فقط. يُحفظ الفرق ويتغيّر المجموع عند تغيير السعر الأساسي.',
              'המחיר כולל אפשרות אחת. הפרש המחיר נשמר והסכום משתנה עם מחיר הבסיס.',
              'Includes this option once. The difference is saved, so changing the base price changes the total.',
            ),
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (delta != null && delta < 0)
          Text(
            copy(
              'لن يظهر هذا الخيار على الموقع لأن فرق السعر سالب. اجعل أرخص حجم هو السعر الأساسي.',
              'אפשרות עם הפרש שלילי לא תופיע באתר. קבעו את המחיר הנמוך ביותר כמחיר הבסיס.',
              'This option will be hidden on the website because the difference is negative. Use the lowest price as the base.',
            ),
            key: ValueKey('${widget.prefix}-negative'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
      ],
    );
  }
}
