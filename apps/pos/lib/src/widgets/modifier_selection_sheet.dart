import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/demo_menu.dart';
import '../format/money_format.dart';
import '../format/pos_numbers.dart';
import '../format/quick_note_composition.dart';
import '../format/quick_note_insertion.dart';
import '../media/pos_media_image.dart';
import '../pos_palette.dart';
import '../state/cart_controller.dart';
import '../state/pos_menu_provider.dart';
import 'quantity_stepper.dart';
import 'quick_note_chip.dart';

/// Wraps a formatted money run in Unicode LTR ISOLATES (LRI...PDI) so bidi
/// reordering inside an RTL phrase can never split the sign, currency symbol
/// and digits (`+₪3.00` stays exactly that, never `₪3.00+`). Applied ONLY to
/// the money run embedded in a localized phrase - the surrounding Arabic or
/// Hebrew text keeps its natural direction, and MoneyFormatter output itself
/// is unchanged. Standalone money [Text]s force `textDirection: ltr` instead,
/// so their strings stay byte-identical.
String ltrIsolate(String money) => '\u2066$money\u2069';

/// The modifier/option picker shown when an item with modifier groups is added
/// (demo-readiness sprint): one section per group — radios for single-select,
/// checkboxes for multi-select with min/max enforcement — with live SIGNED
/// price deltas and a running total. The Add button stays disabled until every
/// required group meets its minimum; nothing is ever auto-selected for paid
/// options. Returns the selected modifiers via [onConfirm]; money is integer
/// minor units throughout (D-007).
///
/// Menu/media sprint (Part E, cashier flow polish): the header carries the item
/// image thumbnail (category-icon fallback) + the BASE price so base vs running
/// total is readable; every group header shows a Required/Optional pill AND a
/// live selected-count pill (danger while a required minimum is unmet, warning
/// when a multi group is at capacity); zero-delta options say "free" instead of
/// showing nothing.
///
/// Modifier-quantity sprint: options in a quantity-enabled group carry a
/// −/+ stepper (0 = unselected; up to the group's per-option max); the delta
/// counts × quantity in the running total. An optional per-item note field
/// ("بدون بصل") rides the bottom of the sheet and is returned alongside the
/// selections — min/max selection rules and single-select behaviour are
/// unchanged.
///
/// POS customization V2 carries the CONTENT redesign — a fixed header, the
/// responsive option grids (single-choice cards 3/2/1, additions 2/1,
/// full-width quantity-stepper rows), and a sticky footer over the one
/// scrolling body. The PRESENTATION is a modal bottom sheet at every width
/// (see [show]): the cashier's item customization always slides up from the
/// bottom edge, on a phone and on a wide cashier screen alike.
class ModifierSelectionSheet extends StatefulWidget {
  const ModifierSelectionSheet({
    required this.item,
    required this.groups,
    required this.currencyCode,
    required this.onConfirm,
    this.category,
    this.initialSelections = const <SelectedModifier>[],
    this.initialNote,
    this.isEdit = false,
    this.initialQuantity = 1,
    this.displayBasePriceMinor,
    this.quickNotes = const <PosQuickNotePreset>[],
    this.editMode = false,
    this.applyToCount = 1,
    this.onConfirmEdit,
    this.normalizeSelections,
    super.key,
  });

  /// The widest the sheet is allowed to grow. Past this the option cards would
  /// stretch into unusable line lengths on a large cashier screen; the sheet
  /// then stays centered on the bottom edge. Below it the sheet simply takes
  /// the width it is given (Material clamps it against the LIVE viewport).
  static const double _maxSheetWidth = 1200;

  /// The share of the viewport height the sheet CONTENT may take. The sheet is
  /// deliberately large (a cashier works inside it), but the scrim above it
  /// always stays visible — it must read as a bottom sheet, never a page. The
  /// Material drag handle adds its own 48dp band above this content, and an
  /// open keyboard shrinks it further (the body scrolls).
  static const double _maxHeightFactor = 0.85;

  /// Below this much usable content height the fixed header no longer earns its
  /// space: a short landscape tablet with the on-screen keyboard up can leave
  /// under 200dp, and a 72dp header plus the sticky footer would squeeze the
  /// body to a slit — or overflow it. There the header SCROLLS with the body
  /// (the drag handle stays as the stable top) so the note field the cashier is
  /// typing into remains reachable, and the footer's padding tightens. The
  /// total + confirm footer always stays sticky.
  static const double _compactHeightBelow = 360;

  final DemoMenuItem item;
  final List<PosModifierGroup> groups;
  final String currencyCode;

  /// Called with the selected modifier snapshots and the cashier's optional
  /// per-item note (null when left blank).
  final void Function(
    List<SelectedModifier> selections,
    String? note,
    int quantity,
  )
  onConfirm;

  /// The owning category of the ACTIVE menu — the header thumbnail's icon
  /// fallback (real categories carry their own palette entry); null falls back
  /// to the demo lookup, mirroring [MenuItemCard].
  final DemoCategory? category;

  /// TABLET-UX-001 (A): when EDITING an existing cart line, its current selected
  /// modifiers (matched back to [groups] by option id) prefill the sheet. Empty
  /// (the default) is the normal add flow — nothing preselected.
  final List<SelectedModifier> initialSelections;

  /// TABLET-UX-001 (A): the cart line's current per-item note to prefill (edit).
  final String? initialNote;

  /// POS-QUICK-NOTES-124 — the restaurant's reusable note phrases, shown as
  /// one-tap chips directly above the note field. Empty (the default) leaves
  /// this sheet EXACTLY as it was: no chips, no extra row, no layout change.
  ///
  /// POS-QUICK-NOTE-CHIPS-001: tapping one adds it as a removable box under
  /// the field instead of writing into it, so a phrase tapped by mistake goes
  /// away in one tap. The chips are still an input aid, not a second note
  /// channel: on confirm they are folded onto the typed text into the same
  /// single plain note (see `composeQuickNote`), and nothing else leaves the
  /// sheet.
  final List<PosQuickNotePreset> quickNotes;

  /// POS-MODIFIER-SHEET-QUANTITY-003: how many units the sheet opens on. 1 for
  /// the add flow; the edited cart line's quantity when reopened to edit.
  final int initialQuantity;

  /// TABLET-UX-001 (A): true when reopened to EDIT a cart line — the confirm
  /// button reads "Save changes" (saving REPLACES the line, never duplicates it).
  final bool isEdit;

  /// MONEY-EDIT-INTEGRITY-002C (Codex Blocker 5) — the EDITED cart line's
  /// FROZEN base price, in integer minor units. Null in the add flow.
  ///
  /// A cart line captures its base price at add time (D-008) and `Save` keeps
  /// that snapshot. The sheet, however, is populated from the LIVE menu, so it
  /// used to render today's `item.priceMinor` as both the header base price and
  /// the running total's base. Once the Dashboard changed the product price the
  /// cashier was shown one amount and Save produced another — with nothing on
  /// screen to say so.
  ///
  /// Passed EXPLICITLY rather than inferred, and never by handing the sheet a
  /// fabricated menu item with the historical price written over the live one:
  /// the option deltas, availability and group rules must all keep coming from
  /// the real catalogue, and only the BASE is historical.
  final int? displayBasePriceMinor;

  /// ORDER-EDIT-001E — the sheet edits a line of a SENT order (design §6,
  /// §7.1 point 3): modifiers and note only. The quantity stepper is hidden —
  /// a sent line's quantity moves only through its own cart stepper.
  final bool editMode;

  /// ORDER-EDIT-001E — how many units of the sent line the change can apply
  /// to. At 2 or more (and only in [editMode]) the sheet offers "Apply to: All
  /// N / Just 1" ("one of the three burgers without tomato").
  final int applyToCount;

  /// ORDER-EDIT-001E — the edit-mode confirm: the selections, the note and
  /// whether the cashier chose "Just 1". When set (with [editMode]) it is
  /// called INSTEAD of [onConfirm], whose type is unchanged.
  final void Function(
    List<SelectedModifier> selections,
    String? note,
    bool applyToOne,
  )?
  onConfirmEdit;

  /// ORDER-EDIT-001E — re-prices the selections the way the line will be
  /// charged: an option the sent line already had keeps its STORED price
  /// (`app.edit_order` charges kept options their old price), whatever the
  /// live menu says. The running total and the edit-mode confirm both use
  /// it, so the sheet never shows a figure the cart will not. Null: the
  /// selections as the sheet priced them.
  final List<SelectedModifier> Function(List<SelectedModifier> selections)?
  normalizeSelections;

  /// Presents the picker as a MODAL BOTTOM SHEET at EVERY width — the cashier
  /// workflow the POS is built around: it slides up from the bottom edge over
  /// the dimmed POS, with rounded top corners and a Material drag handle, and
  /// it stays attached to that edge (never a floating centered dialog).
  ///
  /// The sheet takes the full width it is given, up to [_maxSheetWidth]; past
  /// that it stays centered on the bottom edge (a 2560px cashier screen must
  /// not stretch an option row into an unreadable line). The cap is a CONSTANT,
  /// never a snapshot of the viewport: [BottomSheet] clamps it against the live
  /// viewport on every layout, so the sheet re-flows when the browser window is
  /// resized or the tablet is rotated WHILE it is open. Deriving the width from
  /// `MediaQuery` here instead would freeze it at its open-time value.
  ///
  /// Same widget, same behavior, same keys at every width. Dismissal: drag
  /// down, tap the scrim, press Escape, or use the explicit close button —
  /// none of which confirms.
  static Future<void> show(
    BuildContext context, {
    required DemoMenuItem item,
    required List<PosModifierGroup> groups,
    required String currencyCode,
    required void Function(
      List<SelectedModifier> selections,
      String? note,
      int quantity,
    )
    onConfirm,
    DemoCategory? category,
    List<SelectedModifier> initialSelections = const <SelectedModifier>[],
    String? initialNote,
    bool isEdit = false,
    int initialQuantity = 1,
    int? displayBasePriceMinor,
    List<PosQuickNotePreset> quickNotes = const <PosQuickNotePreset>[],
    bool editMode = false,
    int applyToCount = 1,
    void Function(
      List<SelectedModifier> selections,
      String? note,
      bool applyToOne,
    )?
    onConfirmEdit,
    List<SelectedModifier> Function(List<SelectedModifier> selections)?
    normalizeSelections,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      // The sheet sizes itself to its content (up to the height cap) and the
      // body is the only scrolling region.
      isScrollControlled: true,
      showDragHandle: true,
      // Keep the sheet clear of the status bar / notch (SafeArea(bottom:false)
      // around the sheet — it stays attached to the bottom edge).
      useSafeArea: true,
      // Most of the available width on a cashier screen — well past Material's
      // 640dp default — while a wide desktop keeps it centered and capped.
      constraints: const BoxConstraints(maxWidth: _maxSheetWidth),
      // Rounded TOP corners, square bottom: the sheet is attached to the
      // bottom edge. Mirrors the design system's bottomSheetTheme, stated at
      // the call site so the presentation does not depend on the host theme.
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(RestoflowRadii.xl),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (_) => ModifierSelectionSheet(
        item: item,
        groups: groups,
        currencyCode: currencyCode,
        onConfirm: onConfirm,
        category: category,
        initialSelections: initialSelections,
        initialNote: initialNote,
        isEdit: isEdit,
        initialQuantity: initialQuantity,
        displayBasePriceMinor: displayBasePriceMinor,
        quickNotes: quickNotes,
        editMode: editMode,
        applyToCount: applyToCount,
        onConfirmEdit: onConfirmEdit,
        normalizeSelections: normalizeSelections,
      ),
    );
  }

  @override
  State<ModifierSelectionSheet> createState() => _ModifierSelectionSheetState();
}

/// MONEY-EDIT-INTEGRITY-002C — how a stored selection matched the LIVE groups.
enum _Resolution {
  /// Matched a live group + option this sheet is entitled to re-price against.
  resolved,

  /// The option is not on the menu at all any more.
  missing,

  /// The option still exists, but NOT as the stored selection describes it: it
  /// was moved into a different group, or a legacy record without a group id
  /// cannot be attributed to exactly one group without guessing. Distinct from
  /// [missing] because "no longer on the menu" would be untrue here, and the
  /// cashier is entitled to an honest reason.
  changed,
}

class _ModifierSelectionSheetState extends State<ModifierSelectionSheet> {
  /// Selected quantity per option id, per group id (>= 1; an absent option is
  /// unselected). Non-quantity selections are simply quantity 1.
  final Map<String, Map<String, int>> _selected = {};

  /// MONEY-EDIT-INTEGRITY-002C — the stored ORDER-TIME snapshots of the
  /// selections this edit opened with, keyed `'<groupId>|<optionId>'`, kept
  /// only while the cashier has NOT touched that option.
  ///
  /// `_selected` holds ids and integer quantities alone, so it cannot tell an
  /// untouched selection from one that was deselected and re-picked — every
  /// re-selection path leaves the map byte-identical. Without that distinction
  /// the sheet must either reprice everything from the live catalogue (silently
  /// changing a line the cashier only LOOKED at) or freeze everything (ignoring
  /// a deliberate re-pick). An entry is dropped the moment its option is
  /// touched, which makes "touched" explicit rather than inferred.
  final Map<String, SelectedModifier> _pristine = {};

  /// The optional per-item cashier note ("بدون بصل"). Since
  /// POS-QUICK-NOTE-CHIPS-001 it holds only what the cashier typed; added
  /// quick notes live in [_appliedQuickNotes].
  final TextEditingController _noteController = TextEditingController();

  /// POS-QUICK-NOTE-CHIPS-001 — the quick notes added to this item, in the
  /// order they will print, at most once each (by preset id). Shown as
  /// removable boxes under the field and folded onto the typed text only when
  /// the sheet confirms ([_note]). Reset with the rest of the sheet state.
  final List<PosQuickNotePreset> _appliedQuickNotes = <PosQuickNotePreset>[];

  /// POS-QUICK-NOTE-CHIPS-001 — the box row, so a box just added below the
  /// visible part of the body (the keyboard is up) can be scrolled into view.
  final GlobalKey _quickNoteTokensKey = GlobalKey(
    debugLabel: 'quick-note-tokens',
  );

  /// POS-QUICK-NOTES-124 — how many chips are shown before the "more" control.
  /// Eight fits two comfortable rows on the narrowest supported sheet and still
  /// covers the phrases a service actually reaches for; past that the chips
  /// would start competing with the field they exist to fill.
  static const int _quickNotesCollapsedCount = 8;

  /// True once the cashier asked to see every preset. Reset with the rest of
  /// the sheet state, so a reused widget position never inherits it.
  bool _quickNotesExpanded = false;

  /// True when the LAST chip tap was refused by the 140-character contract
  /// (`canAddQuickNote`, which keeps two characters in reserve for the
  /// separator). Shown inline, non-blocking, and cleared as soon as the note
  /// changes — by typing, or by adding or removing a chip. Nothing was added
  /// and nothing was truncated.
  bool _quickNoteRefused = false;

  /// POS-MODIFIER-SHEET-QUANTITY-003 — how many units of THIS configuration the
  /// cashier is adding. Always >= 1. Reset through [_applyInitialState] with the
  /// selections and the note, so a reused widget position can never inherit
  /// another line's in-progress quantity.
  int _quantity = 1;

  /// ORDER-EDIT-001E — "Apply to: Just 1" was chosen ([ModifierSelectionSheet.
  /// applyToCount] >= 2 in edit mode). Reset with the rest of the state.
  bool _applyToOne = false;

  @override
  void initState() {
    super.initState();
    _applyInitialState();
    _noteController.addListener(_clearQuickNoteRefusal);
  }

  /// Drops the length warning the moment the typed text changes. Guarded so
  /// the ordinary keystroke path costs nothing: without the check every
  /// character would rebuild this whole sheet.
  void _clearQuickNoteRefusal() {
    if (!_quickNoteRefused) return;
    setState(() => _quickNoteRefused = false);
  }

  /// The labels of [_appliedQuickNotes], in print order.
  List<String> get _appliedQuickNoteLabels => <String>[
    for (final preset in _appliedQuickNotes) preset.label,
  ];

  bool _isQuickNoteApplied(PosQuickNotePreset preset) =>
      _appliedQuickNotes.any((applied) => applied.id == preset.id);

  /// The note field's own length limit. With no chips it is the full
  /// 140-character contract, exactly as before; with chips it is what is left
  /// for typing, enforced by Flutter's own limiter, which already handles
  /// every keyboard's composing text. That limiter counts characters as the
  /// cashier sees them, so — exactly as without chips — an emoji or a combining
  /// mark typed into the field can still take the stored note past 140 code
  /// units; the chips themselves are always measured in code units.
  int get _noteMaxLength => _appliedQuickNotes.isEmpty
      ? kPosItemNoteMaxLength
      : quickNoteFreeTextBudget(_appliedQuickNoteLabels);

  /// POS-QUICK-NOTE-CHIPS-001 — the chip tap. Adds the preset as a removable
  /// box at the end; the typed text, caret and keyboard are left alone. An
  /// already-added preset adds nothing (its band chip is disabled anyway; this
  /// also covers a fast double tap). A tap that would break the 140-character
  /// contract is refused whole, as before: nothing is added, nothing is cut.
  void _applyQuickNote(PosQuickNotePreset preset) {
    if (_isQuickNoteApplied(preset) || preset.label.trim().isEmpty) return;
    final fits = canAddQuickNote(
      freeText: _noteController.text,
      labels: _appliedQuickNoteLabels,
      newLabel: preset.label,
    );
    setState(() {
      if (fits) _appliedQuickNotes.add(preset);
      _quickNoteRefused = !fits;
    });
    if (fits) _revealQuickNoteTokens();
  }

  /// With the keyboard up the body is only a few rows tall, and a box added
  /// under the field can land below its visible part — out of reach of its
  /// own X. Scroll just far enough to show the row's end, and only when it is
  /// actually hidden: on a normal screen the row is already visible and
  /// nothing moves. The scroll is a jump, not an animation: a scrolling body
  /// ignores taps, and the cashier's next tap must never be swallowed.
  void _revealQuickNoteTokens() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tokens = _quickNoteTokensKey.currentContext;
      if (!mounted || tokens == null) return;
      Scrollable.ensureVisible(
        tokens,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  /// POS-QUICK-NOTE-CHIPS-001 — the X on one box: that whole phrase goes, the
  /// others keep their order, and the preset can be tapped again.
  void _removeQuickNote(PosQuickNotePreset preset) {
    setState(() {
      _appliedQuickNotes.removeWhere((applied) => applied.id == preset.id);
      _quickNoteRefused = false;
    });
  }

  @override
  void didUpdateWidget(ModifierSelectionSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    // POS customization V2 (Codex review): when the SAME widget position is
    // reused for a genuinely different product / modifier configuration, the
    // previous selections and note are stale - rebuild from the NEW widget's
    // initial payload. Ordinary rebuilds of the same product (locale, theme,
    // MediaQuery, parent setState) keep the cashier's in-progress input: the
    // item id and the group identities are unchanged there.
    if (_configSignature(oldWidget) != _configSignature(widget)) {
      _applyInitialState();
    }
  }

  /// A deterministic signature of everything that makes a customization
  /// CONFIGURATION distinct — i.e. every field that can change which
  /// selections are valid, what they cost, or how the cashier interacts:
  ///
  ///  * the item id;
  ///  * per group, IN ORDER: id, owning item, single-vs-multi, min/max
  ///    selections, required-ness, quantity support and the per-option cap;
  ///  * per option, IN ORDER: id and its SIGNED price delta.
  ///
  /// Deliberately EXCLUDED (they cannot make an in-progress selection stale,
  /// so a change there must not throw the cashier's work away): the item's
  /// price, the group/option display NAMES and the option's kitchen-meat
  /// data. Those are read from the LIVE `widget.groups` at render time and
  /// snapshotted at confirm time, so they can never go stale in [_selected].
  ///
  /// Equivalent-but-newly-allocated model objects (a parent rebuild handing
  /// down fresh instances with the same configuration) produce the SAME
  /// signature, so ordinary locale / theme / MediaQuery / parent rebuilds
  /// preserve the in-progress selections and note.
  ///
  /// MONEY-EDIT-INTEGRITY-002C adds the EDITED LINE's identity — its frozen
  /// display base and its stored selections. Those were safely excluded while
  /// state held ids and quantities alone, but `_pristine` now caches the
  /// stored ORDER-TIME SNAPSHOTS of one specific line. Reusing this widget
  /// position for a DIFFERENT line of the SAME product with the same groups
  /// would otherwise carry another line's prices into this one's save. Each
  /// edit opens its own modal route today, so this is a guard rather than an
  /// observed bug — but it is money, and it costs one string.
  static String _configSignature(ModifierSelectionSheet w) {
    final buffer = StringBuffer(w.item.id)
      ..write('|b:')
      ..write(w.displayBasePriceMinor)
      // POS-MODIFIER-SHEET-QUANTITY-003: the edited line's quantity is part of
      // its identity, so reusing this widget position for a DIFFERENT line of
      // the same product cannot carry the previous line's quantity into it.
      ..write('|q:')
      ..write(w.initialQuantity);
    for (final selection in w.initialSelections) {
      buffer
        ..write('|s:')
        ..write(selection.modifierGroupId)
        ..write(':')
        ..write(selection.optionId)
        ..write(':')
        ..write(selection.priceDeltaMinor)
        ..write(':')
        ..write(selection.quantity);
    }
    for (final group in w.groups) {
      buffer
        ..write('|g:')
        ..write(group.id)
        ..write(':')
        ..write(group.menuItemId)
        ..write(':')
        ..write(group.singleSelect)
        ..write(':')
        ..write(group.minSelect)
        ..write(':')
        ..write(group.maxSelect)
        ..write(':')
        ..write(group.isRequired)
        ..write(':')
        ..write(group.allowQuantity)
        ..write(':')
        ..write(group.maxQuantity);
      for (final option in group.options) {
        buffer
          ..write('|o:')
          ..write(option.id)
          ..write(':')
          ..write(option.priceDeltaMinor);
      }
    }
    return buffer.toString();
  }

  /// TABLET-UX-001 (A): prefill from the cart line being edited.
  ///
  /// MONEY-EDIT-INTEGRITY-002C: only selections that resolve to a live group we
  /// are ENTITLED to re-price against are seeded. An unresolved one is left out
  /// deliberately — and Save is blocked while any exists, so nothing is lost by
  /// omitting it. This is also the reset path when the represented product
  /// genuinely changes.
  ///
  /// POS-QUICK-NOTE-CHIPS-001: phrases at the end of the saved note that are
  /// exactly a current preset come back as removable boxes; the rest of the
  /// note goes into the field verbatim. The split is accepted only when it
  /// recomposes to the saved bytes, so saving untouched never changes the
  /// note, and anything it cannot prove is restored verbatim as before.
  void _applyInitialState() {
    _selected.clear();
    _pristine.clear();
    for (final selection in widget.initialSelections) {
      final match = _resolve(selection);
      final group = match.group;
      if (group == null) continue;
      (_selected[group.id] ??= <String, int>{})[selection.optionId] =
          selection.quantity;
      // The stored ORDER-TIME snapshot, kept aside so an untouched selection
      // can be saved back exactly as it was priced (see [_snapshotFor]).
      _pristine['${group.id}|${selection.optionId}'] = selection;
    }
    final presets = widget.quickNotes;
    final split = splitTrailingQuickNotes(widget.initialNote ?? '', <String>[
      for (final preset in presets) preset.label,
    ]);
    _appliedQuickNotes
      ..clear()
      ..addAll([for (final i in split.labelIndexes) presets[i]]);
    _noteController.text = split.freeText;
    _quantity = widget.initialQuantity < 1 ? 1 : widget.initialQuantity;
    _applyToOne = false;
    _quickNotesExpanded = false;
    _quickNoteRefused = false;
  }

  /// MONEY-EDIT-INTEGRITY-002C — how one stored selection matches the LIVE
  /// groups. [group]/[option] are non-null only when [outcome] is
  /// [_Resolution.resolved].
  ({_Resolution outcome, PosModifierGroup? group, PosModifierOption? option})
  _resolve(SelectedModifier selection) {
    final unresolved = (
      outcome: _Resolution.missing,
      group: null as PosModifierGroup?,
      option: null as PosModifierOption?,
    );
    final changed = (
      outcome: _Resolution.changed,
      group: null as PosModifierGroup?,
      option: null as PosModifierOption?,
    );

    final candidates = <PosModifierGroup>[
      for (final g in widget.groups)
        if (g.options.any((o) => o.id == selection.optionId)) g,
    ];
    if (candidates.isEmpty) return unresolved;

    ({_Resolution outcome, PosModifierGroup? group, PosModifierOption? option})
    accept(PosModifierGroup g) => (
      outcome: _Resolution.resolved,
      group: g,
      option: g.options.firstWhere((o) => o.id == selection.optionId),
    );

    final storedGroupId = selection.modifierGroupId;
    if (storedGroupId != null) {
      // A CURRENT record names the group it was configured against, and that
      // id is authoritative. Finding the option id in some OTHER group is NOT
      // sufficient: an option moved between groups keeps its id while its
      // price, name and selection semantics all become someone else's.
      for (final g in candidates) {
        if (_stableGroupId(g) == storedGroupId) return accept(g);
      }
      return changed;
    }

    // LEGACY record (written before group ids existed). Rejecting these
    // outright would destroy proven-valid history, so attribute one ONLY when
    // there is a single possibility and the group NAME still agrees.
    if (candidates.length > 1) return changed; // ambiguous: never guess
    final only = candidates.single;
    if (!_sameGroupName(only.name, selection.groupName)) return changed;
    // ...and never infer identity from a display name that several live groups
    // share, even when the option happens to narrow it down.
    final sharingName = widget.groups
        .where((g) => _sameGroupName(g.name, only.name))
        .length;
    if (sharingName > 1) return changed;
    return accept(only);
  }

  /// Group-name comparison for LEGACY attribution only. No shared normalizer
  /// exists in the repository; this follows the prevailing `trim().toLowerCase()`
  /// shape used elsewhere for name-identity comparisons. A blank stored name
  /// can never match a real group, which is the fail-closed outcome we want.
  static bool _sameGroupName(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase() && a.trim().isNotEmpty;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Map<String, int> _groupSelection(String groupId) =>
      _selected[groupId] ?? const {};

  /// MONEY-EDIT-INTEGRITY-002C: [group]'s stable id, or null when the live menu
  /// did not supply one. `PosModifierGroup.id` is non-nullable but the payload
  /// parse is tolerant, so a row without an `id` arrives as the empty string.
  /// Treating that as an identity would either persist a record the strict
  /// decoder rejects, or let two id-less groups look like the same group.
  static String? _stableGroupId(PosModifierGroup group) =>
      group.id.trim().isEmpty ? null : group.id;

  /// MONEY-MODIFIER-PRICING-INTEGRITY-001 — the stored selections this sheet
  /// CANNOT represent against the live groups (option removed, moved to another
  /// group, or the groups could not be loaded at all).
  ///
  /// [_applyInitialState] silently skips these, so without this they would be
  /// dropped by a Save the cashier believed was harmless — deleting a paid
  /// modifier and re-pricing the line downward.
  /// MONEY-EDIT-INTEGRITY-002C: resolution is now GROUP-AWARE. The old test
  /// asked only whether the option id appeared in SOME group, so an option
  /// moved between groups looked perfectly resolved and was silently re-priced
  /// and re-named under its new owner.
  List<SelectedModifier> get _unresolvedInitialSelections => [
    for (final selection in widget.initialSelections)
      if (_resolve(selection).outcome != _Resolution.resolved) selection,
  ];

  /// True when at least one unresolved selection is unresolved because the
  /// option is genuinely GONE, rather than merely changed. Chooses which of the
  /// two honest explanations the cashier is given.
  bool get _hasMissingSelections => widget.initialSelections.any(
    (s) => _resolve(s).outcome == _Resolution.missing,
  );

  /// True when this edit cannot offer options at all (menu unavailable/loading,
  /// item not found, or no authoritative groups) while the line DOES carry
  /// stored modifiers. The sheet then edits the NOTE only and the caller routes
  /// confirmation to a note-only mutation, so the snapshots survive untouched.
  bool get _noteOnlyEdit =>
      widget.isEdit &&
      widget.groups.isEmpty &&
      widget.initialSelections.isNotEmpty;

  /// True when groups DID resolve but one or more stored selections did not.
  /// Saving would silently keep the survivors and drop the rest, so Save is
  /// blocked until the cashier refreshes the menu or cancels.
  bool get _hasUnrepresentableSelections =>
      widget.isEdit &&
      widget.groups.isNotEmpty &&
      _unresolvedInitialSelections.isNotEmpty;

  /// Min/max selection rules keep counting DISTINCT options — a quantity on
  /// one option never changes how many options are considered chosen.
  ///
  /// NOTE the empty-group trap this now closes: `Iterable.every` on an EMPTY
  /// group list is vacuously TRUE, so an edit opened with no resolvable groups
  /// used to report "satisfied" and enable Save over an empty selection.
  bool get _satisfied =>
      !_hasUnrepresentableSelections &&
      widget.groups.every(
        (g) => _groupSelection(g.id).length >= g.effectiveMin,
      );

  /// MONEY-EDIT-INTEGRITY-002C: derived from [_selections] — the very list Save
  /// persists — rather than recomputed from the live catalogue. That makes
  /// "what the sheet shows" and "what Save writes" the SAME arithmetic over the
  /// SAME snapshots by construction, so the two cannot drift apart again.
  int get _deltaTotal {
    var total = 0;
    for (final selection in _pricedSelections()) {
      total += selection.totalDeltaMinor;
    }
    return total;
  }

  /// ORDER-EDIT-001E — [_selections] priced the way the edited line will be
  /// charged ([ModifierSelectionSheet.normalizeSelections]); identical to
  /// [_selections] everywhere else.
  List<SelectedModifier> _pricedSelections() {
    final normalize = widget.normalizeSelections;
    return normalize == null ? _selections() : normalize(_selections());
  }

  /// ORDER-EDIT-001E — the sheet edits a sent line ([ModifierSelectionSheet.
  /// editMode]) and may offer "Apply to".
  bool get _offersApplyTo => widget.editMode && widget.applyToCount >= 2;

  /// Whether an option in [group] can be activated right now. A selected
  /// option always can (deselecting is never blocked); a single-select choice
  /// always can (it swaps); an unselected option in a multi-select group at
  /// its distinct-option capacity cannot — the existing behaviour makes that
  /// tap a no-op, and the semantics/affordance now say so truthfully.
  bool _canActivate(PosModifierGroup group, bool selected) {
    if (selected || group.singleSelect) return true;
    final max = group.effectiveMax;
    return max == null || _groupSelection(group.id).length < max;
  }

  /// MONEY-EDIT-INTEGRITY-002C: the cashier TOUCHED this option, so it is no
  /// longer the stored snapshot — it is a deliberate choice, priced at what the
  /// menu charges for it today. Deselect-and-reselect counts: the sheet cannot
  /// distinguish it from a fresh pick, and pretending otherwise would show one
  /// price and save another.
  void _touch(PosModifierGroup group, PosModifierOption option) =>
      _pristine.remove('${group.id}|${option.id}');

  /// A single-select tap clears the whole group, so every stored snapshot in it
  /// is superseded at once.
  void _touchGroup(PosModifierGroup group) =>
      _pristine.removeWhere((key, _) => key.startsWith('${group.id}|'));

  void _toggle(PosModifierGroup group, PosModifierOption option) {
    setState(() {
      final picked = _selected.putIfAbsent(group.id, () => <String, int>{});
      if (group.singleSelect) {
        _touchGroup(group);
        picked
          ..clear()
          ..[option.id] = 1;
        return;
      }
      _touch(group, option);
      if (picked.containsKey(option.id)) {
        picked.remove(option.id);
        return;
      }
      final max = group.effectiveMax;
      if (max != null && picked.length >= max) return; // at capacity
      picked[option.id] = 1;
    });
  }

  /// + on a quantity-enabled option: selects it at 1, then counts up to the
  /// group's per-option [PosModifierGroup.maxQuantity] (null = no cap).
  /// Selecting a NEW option still respects the distinct-options capacity.
  void _increment(PosModifierGroup group, PosModifierOption option) {
    setState(() {
      _touch(group, option);
      final picked = _selected.putIfAbsent(group.id, () => <String, int>{});
      final current = picked[option.id] ?? 0;
      if (current == 0) {
        final max = group.effectiveMax;
        if (max != null && picked.length >= max) return; // at capacity
        picked[option.id] = 1;
        return;
      }
      final maxQuantity = group.maxQuantity;
      if (maxQuantity != null && current >= maxQuantity) return; // at cap
      picked[option.id] = current + 1;
    });
  }

  /// − on a quantity-enabled option: counts down; 0 unselects it.
  void _decrement(PosModifierGroup group, PosModifierOption option) {
    setState(() {
      _touch(group, option);
      final picked = _selected.putIfAbsent(group.id, () => <String, int>{});
      final current = picked[option.id] ?? 0;
      if (current <= 1) {
        picked.remove(option.id);
      } else {
        picked[option.id] = current - 1;
      }
    });
  }

  /// The exact snapshot this sheet will SAVE for one picked option.
  ///
  /// MONEY-EDIT-INTEGRITY-002C. An UNTOUCHED stored selection keeps its
  /// order-time snapshot verbatim — price, names and kitchen metadata (D-008).
  /// Merely opening a line must never re-price it against a catalogue that has
  /// moved on since; the cashier did not choose that.
  ///
  /// The one thing an untouched selection DOES gain is the group id we just
  /// PROVED it belongs to. That is how a legacy record earns a stable identity:
  /// only through a healthy, intentional save where the current group→option
  /// relationship actually resolved.
  ///
  /// A TOUCHED option is a deliberate choice and takes the live catalogue's
  /// price and names, so what the cashier picked is what the cashier is billed.
  SelectedModifier _snapshotFor(
    PosModifierGroup group,
    PosModifierOption option,
    int quantity,
  ) {
    final stored = _pristine['${group.id}|${option.id}'];
    if (stored != null && stored.quantity == quantity) {
      return SelectedModifier(
        optionId: stored.optionId,
        modifierGroupId: _stableGroupId(group),
        groupName: stored.groupName,
        optionName: stored.optionName,
        priceDeltaMinor: stored.priceDeltaMinor,
        quantity: stored.quantity,
        kitchenMeat: stored.kitchenMeat,
      );
    }
    return SelectedModifier(
      optionId: option.id,
      // MONEY-EDIT-INTEGRITY-002C: capture the STABLE group id this option was
      // actually chosen from, so a later edit can tell a genuine re-selection
      // from an option that has since been moved into a different group with
      // different semantics and price.
      //
      // BLANK is written as NULL, never as ''. The menu parse is tolerant — a
      // payload row with no `id` yields the empty string rather than skipping
      // the group (pos_menu_provider.dart) — and persisting '' would produce a
      // record the strict decoder rejects, quarantining the cashier's own cart
      // on the next restart. A blank id is simply "unknown", which resolves
      // fail-closed by name.
      modifierGroupId: _stableGroupId(group),
      groupName: group.name,
      optionName: option.name,
      priceDeltaMinor: option.priceDeltaMinor,
      quantity: quantity,
      // KITCHEN-MEAT-001: carry the option's meat contribution into the
      // order-time snapshot (money-free; null when unconfigured).
      kitchenMeat: option.kitchenMeat,
    );
  }

  /// Everything this sheet will save, in live group/option order.
  List<SelectedModifier> _selections() => [
    for (final group in widget.groups)
      for (final option in group.options)
        if (_groupSelection(group.id).containsKey(option.id))
          _snapshotFor(
            group,
            option,
            _groupSelection(group.id)[option.id] ?? 1,
          ),
  ];

  /// The trimmed note, or null when it is blank.
  ///
  /// POS-QUICK-NOTE-CHIPS-001: the typed text with the added quick notes
  /// folded on in order — the same single plain string the field would have
  /// held had the cashier typed first and then tapped the same chips. With no
  /// chips this is exactly the field, as before.
  String? get _note {
    final text = composeQuickNote(
      _noteController.text,
      _appliedQuickNoteLabels,
    ).trim();
    return text.isEmpty ? null : text;
  }

  /// The live "n/m" (or open-ended "n") selected-count label for a group.
  String _countLabel(AppLocalizations l10n, PosModifierGroup group, int count) {
    final max = group.effectiveMax;
    return max == null
        ? posCountsLabel(l10n.posModifierSelectedCountOpen(count))
        : posCountsLabel(l10n.posModifierSelectedCount(count, max));
  }

  /// The count pill's tone: DANGER while a required minimum is unmet (the
  /// blocked-Add culprit is marked before the cashier hunts for it), WARNING
  /// when a multi-select group is at capacity (further taps are no-ops), and
  /// quiet neutral otherwise. A satisfied single-select stays neutral — taps
  /// there swap the choice rather than being blocked.
  RestoflowTone _countTone(PosModifierGroup group, int count) {
    if (count < group.effectiveMin) return RestoflowTone.danger;
    final max = group.effectiveMax;
    if (!group.singleSelect && max != null && count >= max) {
      return RestoflowTone.warning;
    }
    return RestoflowTone.neutral;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final category = widget.category ?? categoryById(widget.item.categoryId);
    // MONEY-EDIT-INTEGRITY-002C (Blocker 5): in EDIT mode the base is the cart
    // line's FROZEN snapshot, not today's catalogue price. In the add flow
    // there is no line yet, so the current price is the right one and the
    // behaviour is unchanged.
    final baseMinor = widget.displayBasePriceMinor ?? widget.item.priceMinor;
    final basePriceText = MoneyFormatter.formatMinor(
      baseMinor,
      widget.currencyCode,
    );
    // MONEY-PRICING-FORMULA-002A: the surcharge belongs to each UNIT, so the
    // per-unit amount is formed FIRST and multiplied by the quantity exactly
    // once. `totalDeltaMinor` already folds in each option's own modifier
    // quantity, so multiplying here cannot double-count it. Integer minor units
    // throughout (D-007).
    final unitTotalMinor = baseMinor + _deltaTotal;
    // ORDER-EDIT-001E: "Just 1" changes ONE unit, so the total is that unit's.
    final totalMinor =
        unitTotalMinor * (_offersApplyTo && _applyToOne ? 1 : _quantity);
    final totalText = MoneyFormatter.formatMinor(
      totalMinor,
      widget.currencyCode,
    );

    // POS customization V2 composition: the item header, the modifier body as
    // the ONLY scrolling region, and a sticky hairline-topped footer (total +
    // confirm) that never scrolls away. The header is fixed above the body at
    // any normal height, and joins the scrolling body when the sheet is squeezed
    // (see [_compactHeightBelow]).
    //
    // Part E header: thumbnail + name + BASE price, so the cashier reads base
    // vs the running total at the bottom. NOTE: the base price is a DIFFERENT
    // money string than the running total once any paid option is picked —
    // tests pin the total's render count. (No description line: since
    // POS-PRODUCT-DESCRIPTIONS-001 the menu item DOES carry a description, but
    // it is deliberately not repeated here — the cashier already read it on the
    // card they just tapped, and this sheet is for configuring the item, not
    // re-describing it.)
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _ItemThumbnail(item: widget.item, category: category),
        const SizedBox(width: RestoflowSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: RestoflowSpacing.xxs),
              Text(
                // The money run rides inside the localized phrase as an
                // LTR isolate: stable under Arabic/Hebrew bidi.
                l10n.posModifierBasePrice(ltrIsolate(basePriceText)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: RestoflowSpacing.sm),
        // An explicit close, alongside the sheet's drag handle, scrim and
        // Escape: keyboard-reachable, a 48dp target, and localized for
        // screen readers through the Material tooltip. Closing never
        // confirms — the cart is untouched.
        IconButton(
          key: const Key('modifier-close-button'),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ],
    );

    // The one scrolling region: every modifier group, then the item note.
    final bodyChildren = <Widget>[
      // POS-PHASE1-FOLLOWUP-FIXES-008: HOW MANY units of this configuration to
      // add, in a CENTRAL band directly under the product header.
      //
      // It used to ride the sticky footer beside the total, where a cashier
      // configuring a product had to look to the very bottom of the sheet to
      // find it — it read as part of the checkout row rather than part of the
      // configuration. Sitting under the header it is seen before the modifier
      // groups are worked through, which is when the quantity is actually
      // decided. Hidden in the note-only degraded edit, where the sheet is
      // deliberately not entitled to re-price the line; the cart-line stepper
      // still changes that line's quantity.
      // ORDER-EDIT-001E: a SENT line's sheet edits modifiers and note only
      // (design §6) — no stepper; when the line has several units it asks
      // which of them the change applies to instead.
      if (_offersApplyTo)
        Padding(
          padding: const EdgeInsets.only(top: RestoflowSpacing.md),
          child: Container(
            key: const Key('modifier-apply-to-row'),
            padding: const EdgeInsets.symmetric(
              horizontal: RestoflowSpacing.md,
              vertical: RestoflowSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: kPosInnerSurface,
              borderRadius: BorderRadius.circular(RestoflowRadii.md),
              border: Border.all(color: kRestoflowHairline),
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: RestoflowSpacing.md,
              runSpacing: RestoflowSpacing.xs,
              children: [
                Text(
                  l10n.posOrderEditApplyToLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment<bool>(
                      value: false,
                      label: Text(
                        posCountsLabel(
                          l10n.posOrderEditApplyToAll(widget.applyToCount),
                        ),
                        key: const Key('modifier-apply-to-all'),
                      ),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      label: Text(
                        l10n.posOrderEditApplyToOne,
                        key: const Key('modifier-apply-to-one'),
                      ),
                    ),
                  ],
                  selected: {_applyToOne},
                  onSelectionChanged: (choice) =>
                      setState(() => _applyToOne = choice.first),
                ),
              ],
            ),
          ),
        ),
      if (!_noteOnlyEdit && !widget.editMode)
        Padding(
          padding: const EdgeInsets.only(top: RestoflowSpacing.md),
          child: Container(
            key: const Key('modifier-item-quantity-row'),
            padding: const EdgeInsets.symmetric(
              horizontal: RestoflowSpacing.md,
              vertical: RestoflowSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: kPosInnerSurface,
              borderRadius: BorderRadius.circular(RestoflowRadii.md),
              border: Border.all(color: kRestoflowHairline),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    l10n.posModifierQuantityLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: RestoflowSpacing.md),
                PosQuantityStepper(
                  quantity: _quantity,
                  l10n: l10n,
                  onTrack: true,
                  decreaseKey: const Key('modifier-item-quantity-decrease'),
                  valueKey: const Key('modifier-item-quantity-value'),
                  increaseKey: const Key('modifier-item-quantity-increase'),
                  // At one, minus is DISABLED — it must never remove anything
                  // from here (that is the cart line's rule, not the sheet's).
                  onDecrease: _quantity > 1
                      ? () => setState(() => _quantity -= 1)
                      : null,
                  onIncrease: () => setState(() => _quantity += 1),
                ),
              ],
            ),
          ),
        ),
      for (final group in widget.groups) ...[
        Padding(
          key: ValueKey('modifier-group-header-${group.id}'),
          padding: const EdgeInsets.only(
            top: RestoflowSpacing.md,
            bottom: RestoflowSpacing.xs,
          ),
          child: _GroupHeader(
            title: Text(
              group.name,
              // Long group names may take a second line before
              // ellipsizing (large text scales / long strings).
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            pills: [
              // Live selected-count pill: n/m (or open-ended n).
              RestoflowStatusPill(
                label: _countLabel(
                  l10n,
                  group,
                  _groupSelection(group.id).length,
                ),
                tone: _countTone(group, _groupSelection(group.id).length),
              ),
              if (group.effectiveMin > 0)
                RestoflowStatusPill(
                  label: l10n.posModifierRequired,
                  tone: RestoflowTone.warning,
                  icon: Icons.priority_high,
                )
              else
                // Quiet counterpart so "no pill" never has to be
                // interpreted: this group may be skipped.
                RestoflowStatusPill(label: l10n.posModifierOptional),
            ],
          ),
        ),
        // V2 helper line: required single-choice groups say what to do
        // ("Choose one option") — derived from the group's real rules.
        if (group.singleSelect && group.effectiveMin > 0)
          Padding(
            key: ValueKey('modifier-group-hint-${group.id}'),
            padding: const EdgeInsetsDirectional.only(
              bottom: RestoflowSpacing.xs,
            ),
            child: Text(
              l10n.posModifierChooseOne,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        KeyedSubtree(
          key: ValueKey('modifier-group-options-${group.id}'),
          child: _groupOptions(group),
        ),
      ],
      // POS-QUICK-NOTES-124: the owner's reusable phrases, sitting directly
      // above the field they fill. Absent entirely when the restaurant has
      // defined none, so the note row keeps its previous position exactly.
      if (widget.quickNotes.isNotEmpty)
        Padding(
          key: const Key('modifier-quick-notes-row'),
          padding: const EdgeInsets.only(top: RestoflowSpacing.md),
          // POS-QUICK-NOTE-CHIPS-001: a tap here counts as part of the note
          // field, so on the hosted web POS (where a touch outside a field
          // unfocuses it) adding a phrase does not drop the keyboard.
          child: TextFieldTapRegion(child: _quickNotesBand(theme, l10n)),
        ),
      // Part F: the optional per-item note ("بدون بصل") — sent
      // with the order, shown under the cart line, on the KDS
      // ticket, and on the receipt/print. Data, never money.
      Padding(
        // POS-PRODUCT-NOTE-LANDSCAPE-KEYBOARD-002: the DIRECT scroll child
        // carries the identity. Keying only the nested TextField cannot help —
        // reconciliation happens at this level.
        key: const Key('modifier-note-row'),
        padding: const EdgeInsets.only(top: RestoflowSpacing.md),
        child: TextField(
          key: const Key('modifier-item-note'),
          controller: _noteController,
          // POS-QUICK-NOTE-CHIPS-001: 140 with no chips (unchanged); with
          // chips, the room left for typing (see [_noteMaxLength]).
          maxLength: _noteMaxLength,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: l10n.posModifierItemNoteLabel,
            // The example would read like part of the note once real phrases
            // sit right under the field.
            hintText: _appliedQuickNotes.isEmpty
                ? l10n.posModifierItemNoteHint
                : null,
            counterText: '',
            prefixIcon: const Icon(Icons.sticky_note_2_outlined),
          ),
        ),
      ),
      // POS-QUICK-NOTE-CHIPS-001: the added quick notes, one removable box
      // each, directly UNDER the field — so reading the field and then the
      // boxes, top to bottom, is reading the note as it prints. A keyed DIRECT
      // scroll child that exists for the sheet's whole life whenever the
      // restaurant has presets (KEYBOARD-002 identity), with one row of height
      // reserved even while empty: the sheet sizes to its content from the
      // bottom edge, so a row appearing on the first tap would push the band
      // up under the cashier's finger. Also kept while any box exists, so a
      // phrase that will print can never be on the note without being shown.
      if (widget.quickNotes.isNotEmpty || _appliedQuickNotes.isNotEmpty)
        Padding(
          key: const Key('modifier-quick-note-tokens-row'),
          padding: const EdgeInsets.only(top: RestoflowSpacing.sm),
          child: TextFieldTapRegion(
            child: ConstrainedBox(
              key: _quickNoteTokensKey,
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: Wrap(
                key: const Key('modifier-quick-note-tokens'),
                spacing: RestoflowSpacing.sm,
                runSpacing: RestoflowSpacing.sm,
                children: [
                  for (final preset in _appliedQuickNotes)
                    QuickNoteChip(
                      key: Key('quick-note-token-${preset.id}'),
                      removeKey: Key('quick-note-token-remove-${preset.id}'),
                      label: preset.label,
                      onRemove: () => _removeQuickNote(preset),
                    ),
                ],
              ),
            ),
          ),
        ),
    ];

    // Sticky footer: a hairline-topped strip holding the running total and the
    // confirm action — visible however long the modifier body grows. Its
    // padding tightens when the sheet is squeezed (keyboard on a short
    // landscape tablet); the total and the confirm button themselves never
    // shrink — a cashier must still read the price and hit a full-size target.
    Widget footer({required bool compact}) {
      final gap = compact ? RestoflowSpacing.sm : RestoflowSpacing.md;
      return Container(
        margin: EdgeInsetsDirectional.only(top: gap),
        padding: EdgeInsetsDirectional.only(top: gap),
        decoration: const BoxDecoration(
          border: BorderDirectional(top: BorderSide(color: kRestoflowHairline)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Design-polish: a visible running total ABOVE the confirm
            // button, so the price consequence of each pick is readable
            // without parsing the button label. The quantity control moved to
            // the body's upper band (008), so this row is the total alone
            // again — which also gives the compact layout back the ~48dp it
            // used to reclaim by merging the two.
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    l10n.posReceiptTotal,
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: RestoflowSpacing.sm),
                Flexible(
                  child: Text(
                    totalText,
                    // Standalone money run: forced LTR so RTL locales never
                    // reorder currency/digits (the string is unchanged).
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            // MONEY-MODIFIER-PRICING-INTEGRITY-001: never let an edit look like
            // "this item simply has no options". Say WHY, so the cashier
            // refreshes or cancels instead of saving money away.
            if (_noteOnlyEdit) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              RestoflowNoticeBanner(
                key: const Key('modifier-options-unavailable'),
                body: l10n.posModifierOptionsUnavailable,
              ),
            ] else if (_hasUnrepresentableSelections) ...[
              const SizedBox(height: RestoflowSpacing.sm),
              // MONEY-EDIT-INTEGRITY-002C: say which it is. An option that was
              // MOVED to another group — or a legacy record we cannot attribute
              // to exactly one group — is still very much on the menu, so
              // "no longer on the menu" would be a false explanation and would
              // send the cashier looking for something that is right there.
              if (_hasMissingSelections)
                RestoflowNoticeBanner(
                  key: const Key('modifier-saved-options-unavailable'),
                  body: l10n.posModifierSavedOptionsUnavailable,
                  tone: RestoflowTone.warning,
                )
              else
                RestoflowNoticeBanner(
                  key: const Key('modifier-saved-options-changed'),
                  body: l10n.posModifierSavedOptionsChanged,
                  tone: RestoflowTone.warning,
                ),
            ],
            const SizedBox(height: RestoflowSpacing.sm),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('modifier-add-button'),
                // Disabled until every required group meets its minimum, and
                // while any stored selection cannot be represented.
                onPressed: _satisfied
                    ? () {
                        final confirmEdit = widget.onConfirmEdit;
                        if (widget.editMode && confirmEdit != null) {
                          // ORDER-EDIT-001E: modifiers, note and the
                          // Apply-to choice — never a quantity.
                          confirmEdit(
                            _pricedSelections(),
                            _note,
                            _offersApplyTo && _applyToOne,
                          );
                        } else {
                          widget.onConfirm(_selections(), _note, _quantity);
                        }
                        Navigator.of(context).pop();
                      }
                    : null,
                // TABLET-UX-001 (A): "Save changes" when editing an existing
                // cart line (it replaces the line); the add flow is unchanged.
                icon: Icon(
                  widget.isEdit ? Icons.check : Icons.add_shopping_cart,
                ),
                label: Text(
                  widget.isEdit
                      ? l10n.posEditSaveChanges
                      // LTR-isolated money inside the localized phrase.
                      : l10n.posAddToCartWithTotal(ltrIsolate(totalText)),
                ),
                style: RestoflowButtonStyles.big(context),
              ),
            ),
          ],
        ),
      );
    }

    // ONE presentation at every width — the bottom sheet. The Material drag
    // handle supplies the top band, so the content adds no top padding of its
    // own; the height cap keeps the scrim visible above the sheet.
    return SafeArea(
      // The on-screen keyboard (note field) pushes the sheet content up
      // instead of covering it (isScrollControlled sheets don't auto-inset),
      // and the body — the only scrolling region — shrinks to fit.
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          RestoflowSpacing.lg,
          0,
          RestoflowSpacing.lg,
          RestoflowSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight:
                MediaQuery.sizeOf(context).height *
                ModifierSelectionSheet._maxHeightFactor,
          ),
          // The REAL height the sheet gets (the cap, clamped by the route and
          // by an open keyboard) decides whether the header can stay fixed.
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxHeight <
                  ModifierSelectionSheet._compactHeightBelow;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!compact) ...[
                    header,
                    const SizedBox(height: RestoflowSpacing.sm),
                  ],
                  // POS-PRODUCT-NOTE-LANDSCAPE-KEYBOARD-002: a NON-LAZY scroll
                  // body. A lazy ListView only builds what is near the
                  // viewport, so when the keyboard collapsed this viewport
                  // (487dp -> 171dp on an 11" landscape tablet) the note — the
                  // LAST child — fell outside the built range and its element
                  // was destroyed, closing the input connection and dismissing
                  // the keyboard the instant it appeared. Keeping every child
                  // built means the focused field survives the resize; the
                  // body is a bounded sheet section, never a long list, so
                  // there is nothing to gain from laziness here. The explicit
                  // keys below carry identity across the compact reorder, which
                  // prepends two children and shifts every index by two.
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Squeezed: the header scrolls WITH the body rather
                          // than eating the little height that is left.
                          if (compact) ...[
                            KeyedSubtree(
                              key: const Key('modifier-sheet-scrolled-header'),
                              child: header,
                            ),
                            const SizedBox(
                              key: Key('modifier-sheet-scrolled-header-gap'),
                              height: RestoflowSpacing.sm,
                            ),
                          ],
                          ...bodyChildren,
                        ],
                      ),
                    ),
                  ),
                  footer(compact: compact),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// POS-QUICK-NOTES-124 — the chip band above the note field.
  ///
  /// A responsive [Wrap] so it reflows at any sheet width instead of scrolling
  /// sideways or overflowing; no `textDirection` is forced, so the chips lay
  /// out right-to-left under an Arabic or Hebrew locale exactly like the rest
  /// of the sheet. It scrolls with the body, which keeps it reachable when the
  /// keyboard is up.
  ///
  /// Past [_quickNotesCollapsedCount] the extras hide behind a "more" chip
  /// rather than a scroller or a dialog: the cashier is mid-order, and the note
  /// FIELD must stay the visually primary thing here.
  ///
  /// POS-QUICK-NOTE-CHIPS-001: a preset already added below the field shows
  /// disabled until its box is removed — same size, so the band never reflows,
  /// and a nervous double tap can neither duplicate an instruction nor silently
  /// take it away. Removal is only ever the box's own X.
  Widget _quickNotesBand(ThemeData theme, AppLocalizations l10n) {
    final presets = widget.quickNotes;
    final overflows =
        !_quickNotesExpanded && presets.length > _quickNotesCollapsedCount;
    final shown = overflows ? presets.take(_quickNotesCollapsedCount) : presets;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.posQuickNotesLabel,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: RestoflowSpacing.sm),
        Wrap(
          key: const Key('modifier-quick-notes'),
          spacing: RestoflowSpacing.sm,
          runSpacing: RestoflowSpacing.sm,
          children: [
            for (final preset in shown)
              ActionChip(
                key: Key('quick-note-chip-${preset.id}'),
                // The label is tenant text: shown verbatim, never truncated to
                // an ellipsis by a fixed width, and allowed to wrap the row.
                label: Text(preset.label),
                onPressed: _isQuickNoteApplied(preset)
                    ? null
                    : () => _applyQuickNote(preset),
                // A cashier taps these with a thumb, mid-service. The visual
                // pill stays compact; `padded` keeps the HIT target at 48dp.
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(
                  horizontal: RestoflowSpacing.md,
                  vertical: RestoflowSpacing.sm,
                ),
                visualDensity: VisualDensity.standard,
              ),
            if (overflows)
              ActionChip(
                key: const Key('quick-note-more'),
                avatar: const Icon(Icons.more_horiz, size: 18),
                label: Text(
                  l10n.posQuickNoteShowMore(
                    presets.length - _quickNotesCollapsedCount,
                  ),
                ),
                onPressed: () => setState(() => _quickNotesExpanded = true),
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(
                  horizontal: RestoflowSpacing.md,
                  vertical: RestoflowSpacing.sm,
                ),
                visualDensity: VisualDensity.standard,
              ),
          ],
        ),
        if (_quickNoteRefused)
          Padding(
            padding: const EdgeInsets.only(top: RestoflowSpacing.sm),
            child: Text(
              key: const Key('quick-note-limit-warning'),
              l10n.posQuickNoteTooLong(kPosItemNoteMaxLength),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }

  /// The options of one group in their V2 responsive layout (real ordering,
  /// selection rules, and keys unchanged):
  ///  * single-choice groups: equal-width selectable CARDS — up to three per
  ///    row on a wide modal, two on medium widths, a single column when
  ///    narrow (never a horizontal scroller, never overflow);
  ///  * multi-choice checkbox groups: compact tiles, two columns when the
  ///    modal is wide enough, one otherwise;
  ///  * quantity-stepper groups keep the full-width row so the −/+ pill and
  ///    label never cramp.
  Widget _groupOptions(PosModifierGroup group) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final int columns;
        if (group.singleSelect) {
          columns = width >= 520 ? 3 : (width >= 340 ? 2 : 1);
        } else if (group.hasQuantitySteppers) {
          columns = 1;
        } else {
          columns = width >= 560 ? 2 : 1;
        }

        Widget tile(PosModifierOption option, {required bool compactCard}) {
          final picked = _groupSelection(group.id);
          final selected = picked.containsKey(option.id);
          // The ONLY real reason an option cannot be activated right now (the
          // models carry no disabled/unavailable flag): a multi-select group
          // already at its distinct-option capacity — tapping an unselected
          // option there is, and stays, a no-op. A single-select group always
          // activates (the tap SWAPS the choice), and an ALREADY-selected
          // option always stays deselectable.
          final canActivate = _canActivate(group, selected);
          return _OptionTile(
            key: ValueKey('modifier-option-${option.id}'),
            group: group,
            option: option,
            currencyCode: widget.currencyCode,
            selected: selected,
            quantity: picked[option.id] ?? 0,
            compactCard: compactCard,
            canActivate: canActivate,
            onToggle: canActivate ? () => _toggle(group, option) : null,
            onIncrement: group.hasQuantitySteppers
                ? () => _increment(group, option)
                : null,
            onDecrement: group.hasQuantitySteppers
                ? () => _decrement(group, option)
                : null,
          );
        }

        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final option in group.options)
                tile(option, compactCard: false),
            ],
          );
        }
        const gap = RestoflowSpacing.sm;
        final itemWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: RestoflowSpacing.xs,
          children: [
            for (final option in group.options)
              SizedBox(
                width: itemWidth,
                child: tile(option, compactCard: group.singleSelect),
              ),
          ],
        );
      },
    );
  }
}

/// The sheet header's item thumbnail (Part E): the product photo when the menu
/// resolved a signed [DemoMenuItem.imageUrl] (real menus only), otherwise —
/// and on ANY load failure — the category-tinted icon, mirroring the menu
/// card's fallback. Images are never load-bearing.
class _ItemThumbnail extends StatelessWidget {
  const _ItemThumbnail({required this.item, required this.category});

  /// Thumbnail edge (56–72dp band; square, rounded). V2: top of the band so
  /// the product reads instantly.
  static const double _size = 72;

  final DemoMenuItem item;
  final DemoCategory category;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: category.color.withValues(alpha: 0.08),
      child: Center(
        child: Icon(
          category.icon,
          size: RestoflowIconSizes.lg,
          color: category.color.withValues(alpha: 0.85),
        ),
      ),
    );
    final url = item.imageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(RestoflowRadii.md),
      child: SizedBox(
        width: _size,
        height: _size,
        child: url == null
            ? fallback
            // EGRESS-REMEDIATION-001: stable-path provider — the sheet
            // header reuses the SAME downloaded bytes as the grid tile
            // instead of a third full fetch of the object.
            : Image(
                image: posMediaImageProvider(url),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => fallback,
              ),
      ),
    );
  }
}

/// A modifier-group header: the group title with its live count + required or
/// optional pills at the reading end. When the modal is narrow or the OS text
/// scale is large, the pills drop to their own wrapped line instead of being
/// squeezed until they overflow.
class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.title, required this.pills});

  final Widget title;
  final List<Widget> pills;

  @override
  Widget build(BuildContext context) {
    final pillCluster = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: RestoflowSpacing.xs,
      runSpacing: RestoflowSpacing.xs,
      children: pills,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure the pills: when they need more than half of the header they
        // get their own line (the title keeps the full width above them).
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final roomy = constraints.maxWidth >= 360 * scale;
        if (roomy) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: title),
              const SizedBox(width: RestoflowSpacing.sm),
              Flexible(child: pillCluster),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            title,
            const SizedBox(height: RestoflowSpacing.xs),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: pillCluster,
            ),
          ],
        );
      },
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.group,
    required this.option,
    required this.currencyCode,
    required this.selected,
    required this.onToggle,
    this.quantity = 0,
    this.onIncrement,
    this.onDecrement,
    this.compactCard = false,
    this.canActivate = true,
    super.key,
  });

  final PosModifierGroup group;
  final PosModifierOption option;
  final String currencyCode;
  final bool selected;

  /// Toggles this option; NULL when it cannot be activated right now (a
  /// multi-select group at capacity), which keeps the existing no-op
  /// behaviour while removing the ink/keyboard affordance.
  final VoidCallback? onToggle;

  /// Selected units of this option (0 = unselected; only ever > 1 on a
  /// quantity-enabled group).
  final int quantity;

  /// Non-null only on quantity-enabled groups — renders the −/+ stepper.
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  /// V2: true renders the single-choice CARD layout (radio + name over the
  /// price delta, centred) used by the responsive card grid; false keeps the
  /// full-width row layout. Same tap target, key, and states either way.
  final bool compactCard;

  /// Whether this option can be activated right now (see
  /// `_ModifierSelectionSheetState._canActivate`). False only for an
  /// unselected option in a multi-select group at its capacity: the tile is
  /// then inert (as it already was) and announces itself as disabled.
  final bool canActivate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // A SIGNED delta renders as +/− money; a zero delta says "free" (Part E)
    // instead of showing nothing, so included-at-no-charge is explicit.
    final delta = option.priceDeltaMinor;
    final deltaText = delta == 0
        ? null
        : MoneyFormatter.formatSignedDeltaMinor(delta, currencyCode);

    final control = group.singleSelect
        ? Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          )
        : Icon(
            selected ? Icons.check_box : Icons.check_box_outline_blank,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          );

    final nameStyle = theme.textTheme.titleSmall?.copyWith(
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
    );
    final deltaStyle = theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
    );
    final freeStyle = theme.textTheme.bodySmall?.copyWith(
      color: selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
    );
    // "free" stays the single localized zero-delta label (included at no
    // charge) in BOTH layouts — one Text per zero-delta option, as pinned.
    // A signed delta is a standalone money run: forced LTR so RTL locales
    // never reorder it (the string itself is unchanged). A zero delta keeps
    // the single localized 'free' label.
    final priceLabel = deltaText != null
        ? Text(deltaText, textDirection: TextDirection.ltr, style: deltaStyle)
        : Text(l10n.posModifierFree, style: freeStyle);
    final hasStepper = onIncrement != null && onDecrement != null;
    // ONE useful semantic node per option (Codex review): the FULL option
    // name + its real price/free label, whatever the visual text does.
    final semanticLabel =
        '${option.name}, ${deltaText ?? l10n.posModifierFree}';

    // V2 card layout for single-choice grids: radio + name over the price
    // delta, centred, taller touch target. The row layout below is unchanged.
    final Widget body = compactCard
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RestoflowSpacing.md,
                vertical: RestoflowSpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      control,
                      const SizedBox(width: RestoflowSpacing.xs),
                      Flexible(
                        child: Text(
                          option.name,
                          // Long real option names WRAP (up to three lines)
                          // instead of ellipsizing; the price sits on its own
                          // line below, so they can never collide.
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: nameStyle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: RestoflowSpacing.xxs),
                  priceLabel,
                ],
              ),
            ),
          )
        : ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: RestoflowSpacing.md,
                vertical: RestoflowSpacing.sm,
              ),
              child: Row(
                children: [
                  // The decorative parts are excluded from semantics: the
                  // tile's single node already carries name + price via its
                  // label, so nothing announces twice. A live stepper keeps
                  // its own actionable buttons (below).
                  ExcludeSemantics(child: control),
                  const SizedBox(width: RestoflowSpacing.md),
                  Expanded(
                    child: ExcludeSemantics(
                      child: Text(option.name, style: nameStyle),
                    ),
                  ),
                  const SizedBox(width: RestoflowSpacing.sm),
                  ExcludeSemantics(child: priceLabel),
                  if (hasStepper) ...[
                    const SizedBox(width: RestoflowSpacing.sm),
                    _OptionQuantityStepper(
                      l10n: l10n,
                      optionId: option.id,
                      quantity: quantity,
                      // + is disabled (an honest no-op) at the per-option cap
                      // AND when adding this option at all is blocked by the
                      // group's distinct-option capacity; − is disabled at 0.
                      canIncrement: quantity == 0
                          ? canActivate
                          : (group.maxQuantity == null ||
                                quantity < group.maxQuantity!),
                      onIncrement: onIncrement!,
                      onDecrement: onDecrement!,
                    ),
                  ],
                ],
              ),
            ),
          );

    // Design-polish: options are >=48dp bordered tiles with an unmistakable
    // selected state (primary tint + accent border) instead of dense,
    // zero-padding ListTiles. The ValueKey stays on the tappable InkWell.
    final tile = AnimatedContainer(
      duration: RestoflowDurations.fast,
      decoration: BoxDecoration(
        // DESIGN-004: selected = warm mint tint + a 1.5px brand-green border.
        color: selected ? kPosSelectedTint : scheme.surface,
        borderRadius: BorderRadius.circular(RestoflowRadii.md),
        border: Border.all(
          color: selected ? scheme.primary : kRestoflowHairline,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // Null when the option cannot be activated: no ripple, no keyboard
          // activation - matching the (already) inert behaviour.
          onTap: onToggle,
          // The ink/hover/keyboard-focus behaviour stays; its semantics do
          // NOT, so the option's single annotated node below owns the tap
          // action instead of a second, unlabelled node duplicating it.
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(RestoflowRadii.md),
          // The whole card/tile stays the tap target in both layouts. Compact
          // cards exclude their whole visual subtree (the annotation's label
          // carries it); stepper rows exclude per part, above, so the -/+
          // buttons remain separately actionable semantic children.
          child: compactCard ? ExcludeSemantics(child: body) : body,
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: RestoflowSpacing.xxs),
      // The option's semantics: full name + real price/free label, a
      // checked state, and radio-group behaviour for single-choice groups.
      // The InkWell's tap/focus folds into the SAME node (MergeSemantics),
      // except where a live stepper must keep its own child buttons.
      child: Semantics(
        container: true,
        // The REAL interactive state: an option that cannot be activated right
        // now (multi-select group at capacity) announces itself disabled and
        // exposes NO tap action. The checked state stays truthful either way,
        // so an existing edit payload still reads as selected.
        enabled: onToggle != null,
        checked: selected,
        inMutuallyExclusiveGroup: group.singleSelect,
        label: semanticLabel,
        // The option itself is the tap target (mirrors the full-tile InkWell).
        // A quantity stepper's -/+ stay separate actionable children below.
        onTap: onToggle,
        child: tile,
      ),
    );
  }
}

/// The −/+ per-option quantity stepper (modifier-quantity sprint): a compact
/// bordered pill mirroring the cart's line stepper. 0 = unselected; + selects
/// at 1 and counts up to the group's per-option cap; − counts down to 0.
class _OptionQuantityStepper extends StatelessWidget {
  const _OptionQuantityStepper({
    required this.l10n,
    required this.optionId,
    required this.quantity,
    required this.canIncrement,
    required this.onIncrement,
    required this.onDecrement,
  });

  final AppLocalizations l10n;
  final String optionId;
  final int quantity;
  final bool canIncrement;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final quantityText = posCount(quantity);
    final qtyAccent = RestoflowBrandPalette.of(theme.brightness).accentOrange;

    // The pill swallows every tap it receives (including on a DISABLED −/+
    // at a bound): otherwise the tap falls through to the tile's InkWell and
    // silently toggles the whole option off — losing the counted quantity.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      // The swallow-guard is a HIT-TEST device, not an action: keep it out of
      // the semantics tree so it cannot leak a phantom tap action (or merge
      // the quantity text) into the OPTION's node — which would otherwise
      // announce an available action on a blocked/disabled option.
      excludeFromSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border.all(color: theme.colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(RestoflowRadii.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: ValueKey('modifier-qty-dec-$optionId'),
              onPressed: quantity > 0 ? onDecrement : null,
              icon: const Icon(Icons.remove, size: RestoflowIconSizes.sm),
              tooltip: l10n.posDecreaseQuantity,
              padding: EdgeInsets.zero,
              // UI-ORANGE-BALANCE-POLISH-001: the stepper gains an orange
              // interaction wash and focus ring. Fill, size, padding and the
              // 44dp floor are untouched, and disabled keeps Material's own
              // disabled treatment — a decrement that is off must still look
              // off. Nothing is animated beyond the 120ms token, because a
              // cashier taps + repeatedly and a lagging control is worse than
              // a plain one.
              style: ButtonStyle(
                animationDuration: RestoflowDurations.fast,
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.pressed)) {
                    return qtyAccent.withValues(alpha: 0.28);
                  }
                  if (states.contains(WidgetState.hovered)) {
                    return qtyAccent.withValues(alpha: 0.16);
                  }
                  return null;
                }),
                side: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.focused)) {
                    return BorderSide(color: qtyAccent, width: 2);
                  }
                  return null;
                }),
              ),
              // DESIGN-001: raised to the product's 44dp touch floor (was 40).
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
            SizedBox(
              width: quantityText.length > 3 ? 42 : 24,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  quantityText,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            IconButton(
              key: ValueKey('modifier-qty-inc-$optionId'),
              onPressed: canIncrement ? onIncrement : null,
              icon: const Icon(Icons.add, size: RestoflowIconSizes.sm),
              tooltip: l10n.posIncreaseQuantity,
              padding: EdgeInsets.zero,
              // UI-ORANGE-BALANCE-POLISH-001: the stepper gains an orange
              // interaction wash and focus ring. Fill, size, padding and the
              // 44dp floor are untouched, and disabled keeps Material's own
              // disabled treatment — a decrement that is off must still look
              // off. Nothing is animated beyond the 120ms token, because a
              // cashier taps + repeatedly and a lagging control is worse than
              // a plain one.
              style: ButtonStyle(
                animationDuration: RestoflowDurations.fast,
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.pressed)) {
                    return qtyAccent.withValues(alpha: 0.28);
                  }
                  if (states.contains(WidgetState.hovered)) {
                    return qtyAccent.withValues(alpha: 0.16);
                  }
                  return null;
                }),
                side: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.focused)) {
                    return BorderSide(color: qtyAccent, width: 2);
                  }
                  return null;
                }),
              ),
              // DESIGN-001: raised to the product's 44dp touch floor (was 40).
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            ),
          ],
        ),
      ),
    );
  }
}
