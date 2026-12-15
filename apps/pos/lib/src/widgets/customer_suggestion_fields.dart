import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/customer_phone.dart';
import '../data/order_submission.dart'
    show kCustomerNameMaxLength, normalizeCustomerName;
import '../pos_palette.dart';
import '../state/order_setup_controller.dart';
import '../state/pos_customer_suggestions.dart';
import '../format/pos_contact_copy.dart';
import 'pos_contact.dart';

/// Optional order fields. Typing is local; only an explicit tap applies a match.
class CustomerSuggestionFields extends ConsumerStatefulWidget {
  const CustomerSuggestionFields({super.key});

  @override
  ConsumerState<CustomerSuggestionFields> createState() =>
      _CustomerSuggestionFieldsState();
}

class _CustomerSuggestionFieldsState
    extends ConsumerState<CustomerSuggestionFields> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  final _popup = OverlayPortalController();
  Timer? _timer;
  int _generation = 0;
  String? _resultScope;
  List<PosCustomerSuggestion> _matches = const [];

  @override
  void initState() {
    super.initState();
    final setup = ref.read(orderSetupControllerProvider);
    _name = TextEditingController(text: setup.customerName ?? '');
    _phone = TextEditingController(text: setup.customerPhoneInput);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _dismiss() {
    _timer?.cancel();
    _generation++;
    _resultScope = null;
    if (_popup.isShowing) _popup.hide();
    _matches = const [];
  }

  void _typed(String input, {required bool byPhone}) {
    final controller = ref.read(orderSetupControllerProvider.notifier);
    if (byPhone) {
      controller.setCustomerPhone(input);
    } else {
      controller.setCustomerName(input);
    }
    _dismiss();
    final prefix = posCustomerSuggestionPrefix(input, byPhone: byPhone);
    final scope = ref.read(posCustomerSuggestionsScopeProvider);
    if (prefix == null || scope == null) return;
    final generation = _generation;
    _timer = Timer(const Duration(milliseconds: 300), () async {
      if (!_stillCurrent(generation, scope)) return;
      try {
        final lookup = ref.read(posCustomerSuggestionsLookupProvider);
        final matches = await lookup(prefix, byPhone: byPhone);
        if (_stillCurrent(generation, scope) && matches.isNotEmpty) {
          _resultScope = scope;
          _matches = matches.take(5).toList(growable: false);
          _popup.show();
        }
      } on Exception {
        // Suggestions are optional. The cashier can keep entering the order.
      }
    });
  }

  bool _stillCurrent(int generation, String scope) =>
      mounted &&
      generation == _generation &&
      scope == ref.read(posCustomerSuggestionsScopeProvider);

  void _select(PosCustomerSuggestion match, int generation) {
    final scope = _resultScope;
    if (scope == null || !_stillCurrent(generation, scope)) {
      return;
    }
    _dismiss();
    ref
        .read(orderSetupControllerProvider.notifier)
        .selectCustomer(name: match.name, phone: match.phone);
    final selected = ref.read(orderSetupControllerProvider);
    _setText(_name, selected.customerName ?? '');
    _setText(_phone, selected.customerPhoneInput);
  }

  void _setText(TextEditingController field, String value) {
    if (field.text == value) return;
    field.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  InputDecoration _decoration({
    required IconData icon,
    required String label,
    required String hint,
    Widget? contact,
    String? error,
  }) => InputDecoration(
    isDense: true,
    counterText: '',
    prefixIcon: Icon(icon),
    suffixIcon: contact,
    labelText: label,
    hintText: hint,
    errorText: error,
    filled: true,
    fillColor: kPosInnerSurface,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(RestoflowRadii.md),
      borderSide: const BorderSide(color: kPosInputBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(RestoflowRadii.md),
      borderSide: const BorderSide(color: kPosInputBorder),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(orderSetupControllerProvider);
    final l10n = AppLocalizations.of(context);
    ref.listen(posCustomerSuggestionsScopeProvider, (_, _) => _dismiss());
    ref.listen(orderSetupControllerProvider, (previous, next) {
      // Submit/reset or a parked-cart restore can happen during a lookup.
      if (previous?.customerName != next.customerName ||
          previous?.customerPhoneInput != next.customerPhoneInput) {
        _dismiss();
      }
      // The draft trims the name during typing. Preserve the cashier's raw
      // spelling, caret and IME composition when they already represent it.
      if (normalizeCustomerName(_name.text) != next.customerName) {
        _setText(_name, next.customerName ?? '');
      }
      _setText(_phone, next.customerPhoneInput);
    });

    final name = TextField(
      key: const Key('customer-name-field'),
      controller: _name,
      maxLength: kCustomerNameMaxLength,
      textInputAction: TextInputAction.done,
      onTap: _dismiss,
      onChanged: (value) => _typed(value, byPhone: false),
      decoration: _decoration(
        icon: Icons.person_outline,
        label: l10n.customerNameLabel,
        hint: l10n.customerNamePlaceholder,
      ),
    );
    final phone = TextField(
      key: const Key('customer-phone-field'),
      controller: _phone,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.done,
      maxLength: kCustomerPhoneMaxLength,
      onTap: _dismiss,
      onChanged: (value) => _typed(value, byPhone: true),
      decoration: _decoration(
        icon: Icons.phone_outlined,
        label: l10n.customerPhoneLabel,
        hint: l10n.customerPhonePlaceholder,
        contact: setup.customerPhone == null
            ? null
            : IconButton(
                key: const Key('draft-customer-contact'),
                icon: const Icon(Icons.chat_outlined),
                tooltip: l10n.contactTitle,
                onPressed: () {
                  _dismiss();
                  showPosContact(
                    context,
                    ref,
                    phone: setup.customerPhone,
                    customer: setup.customerName,
                  );
                },
              ),
        error: switch (setup.customerPhoneError) {
          CustomerPhoneError.unsupportedCharacters =>
            l10n.customerPhoneErrorChars,
          CustomerPhoneError.tooFewDigits => l10n.customerPhoneErrorDigits,
          CustomerPhoneError.tooLong => l10n.customerPhoneErrorInvalid,
          null => null,
        },
      ),
    );
    return Focus(
      canRequestFocus: false,
      onFocusChange: (focused) {
        if (!focused && mounted) _dismiss();
      },
      child: TextFieldTapRegion(
        onTapOutside: (_) => _dismiss(),
        child: OverlayPortal.overlayChildLayoutBuilder(
          controller: _popup,
          overlayChildBuilder: (context, layout) {
            final generation = _generation;
            // The cart Scaffold can consume the IME inset. Read the Android
            // view's metrics so an already open list also moves with the IME.
            return MediaQuery.fromView(
              view: View.of(context),
              child: _SuggestionPopup(
                layout: layout,
                matches: _matches,
                onSelected: (match) => _select(match, generation),
              ),
            );
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth + 2 * RestoflowSpacing.lg;
              if (width < kPosCartPairedFieldsMinWidth) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [name, phone],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: name),
                  const SizedBox(width: RestoflowSpacing.sm),
                  Expanded(child: phone),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SuggestionPopup extends StatelessWidget {
  const _SuggestionPopup({
    required this.layout,
    required this.matches,
    required this.onSelected,
  });

  final OverlayChildLayoutInfo layout;
  final List<PosCustomerSuggestion> matches;
  final ValueChanged<PosCustomerSuggestion> onSelected;

  @override
  Widget build(BuildContext context) {
    final bounds = Offset.zero & layout.overlaySize;
    final safe = MediaQuery.paddingOf(context)
        .deflateRect(MediaQuery.viewInsetsOf(context).deflateRect(bounds))
        .deflate(4);
    final fields = MatrixUtils.transformRect(
      layout.childPaintTransform,
      Offset.zero & layout.childSize,
    );
    if (safe.isEmpty || fields.isEmpty || !fields.isFinite || matches.isEmpty) {
      return const SizedBox.shrink();
    }
    final aboveEdge = (fields.top - 4).clamp(safe.top, safe.bottom);
    final belowEdge = (fields.bottom + 4).clamp(safe.top, safe.bottom);
    final above = aboveEdge - safe.top;
    final below = safe.bottom - belowEdge;
    final openAbove = above > below;
    // In short landscape windows the two fields can fill nearly all free
    // space. Let one option overlap the fields instead of clipping its tap area.
    final firstRowSpace = math.min(80.0, safe.height);
    final maxHeight = math.max(firstRowSpace, math.max(above, below));
    final width = math.min(fields.width, safe.width);
    final colors = Theme.of(context).colorScheme;
    return Stack(
      children: [
        Positioned(
          left: fields.left.clamp(safe.left, safe.right - width),
          width: width,
          top: openAbove
              ? null
              : math.min(belowEdge, safe.bottom - firstRowSpace),
          bottom: openAbove
              ? bounds.bottom - math.max(aboveEdge, safe.top + firstRowSpace)
              : null,
          child: TextFieldTapRegion(
            child: Material(
              key: const Key('pos-customer-suggestion-popup'),
              color: colors.surface,
              elevation: 6,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(RestoflowRadii.md),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.min(256, maxHeight),
                ),
                child: ListView.separated(
                  primary: false,
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: matches.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final match = matches[index];
                    return ListTile(
                      minTileHeight: 52,
                      title: Text(
                        match.name,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: colors.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: match.phone == null
                          ? null
                          : Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                _maskedPhone(match.phone!),
                                textDirection: TextDirection.ltr,
                              ),
                            ),
                      onTap: () => onSelected(match),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String _maskedPhone(String phone) {
  final digits = posCustomerPhoneAsciiDigits(
    phone,
  ).replaceAll(RegExp(r'[^0-9]'), '');
  final suffix = digits.substring(digits.length - 4);
  return '•••• $suffix';
}
