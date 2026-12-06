/// BIZBOT-PAYMENTS-ZCREDIT-PILOT-001F-LIVE-FLOWS-001 — the manager's free of a
/// LIVE card attempt: the dialog that collects the provider's documented
/// confirmation that no charge exists (API_CONTRACT §4.55.6).
///
/// It asks for the confirmation's source (the provider's report or its back
/// office), the provider's reference and a reason, and returns them only when
/// both values pass their first checks. It sends nothing itself and keeps
/// nothing: the controller proves the manager, checks the provider's latest
/// word and sends the free.
library;

import 'package:flutter/material.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/provider_card_free.dart';

/// Shows the dialog; the evidence, or null when it was cancelled.
Future<ProviderCardFreeEvidence?> showProviderCardFreeOrderDialog(
  BuildContext context,
) => showDialog<ProviderCardFreeEvidence>(
  context: context,
  builder: (_) => const ProviderCardFreeOrderDialog(),
);

class ProviderCardFreeOrderDialog extends StatefulWidget {
  const ProviderCardFreeOrderDialog({super.key});

  @override
  State<ProviderCardFreeOrderDialog> createState() =>
      _ProviderCardFreeOrderDialogState();
}

class _ProviderCardFreeOrderDialogState
    extends State<ProviderCardFreeOrderDialog> {
  final TextEditingController _reference = TextEditingController();
  final TextEditingController _reason = TextEditingController();
  ProviderCardFreeSource? _source;

  @override
  void dispose() {
    _reference.dispose();
    _reason.dispose();
    super.dispose();
  }

  ProviderCardFreeEvidence? get _evidence {
    final source = _source;
    if (source == null) return null;
    return ProviderCardFreeEvidence.tryCreate(
      source: source,
      reference: _reference.text,
      reason: _reason.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final evidence = _evidence;
    String? error(String text, bool Function(String) ok) =>
        text.trim().isEmpty || ok(text) ? null : l10n.posCardFreeInvalid;

    Widget sourceChip(ProviderCardFreeSource value, String label) => ChoiceChip(
      key: Key('card-free-source-${value.wire}'),
      label: Text(label),
      selected: _source == value,
      onSelected: (on) => setState(() => _source = on ? value : null),
    );

    return AlertDialog(
      key: const Key('card-free-dialog'),
      title: Text(l10n.posCardFreeTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.posCardFreeBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: RestoflowSpacing.md),
            Text(
              l10n.posCardFreeSourceLabel,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: RestoflowSpacing.xs),
            Wrap(
              spacing: RestoflowSpacing.sm,
              runSpacing: RestoflowSpacing.xs,
              children: [
                sourceChip(
                  ProviderCardFreeSource.providerReport,
                  l10n.posCardFreeSourceReport,
                ),
                sourceChip(
                  ProviderCardFreeSource.providerBackOffice,
                  l10n.posCardFreeSourceBackOffice,
                ),
              ],
            ),
            const SizedBox(height: RestoflowSpacing.sm),
            TextField(
              key: const Key('card-free-reference'),
              controller: _reference,
              onChanged: (_) => setState(() {}),
              maxLength: kProviderCardFreeReferenceMax,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                labelText: l10n.posCardFreeReferenceLabel,
                helperText: l10n.posCardFreeReferenceHelp,
                helperMaxLines: 3,
                errorText: error(_reference.text, providerCardFreeReferenceOk),
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: RestoflowSpacing.sm),
            TextField(
              key: const Key('card-free-reason'),
              controller: _reason,
              onChanged: (_) => setState(() {}),
              maxLength: kProviderCardFreeReasonMax,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.posCardFreeReasonLabel,
                helperText: l10n.posCardFreeReasonHelp,
                helperMaxLines: 3,
                errorText: error(_reason.text, providerCardFreeReasonOk),
                errorMaxLines: 3,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('card-free-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.posCardFreeCancel),
        ),
        FilledButton(
          key: const Key('card-free-confirm'),
          onPressed: evidence == null
              ? null
              : () => Navigator.of(context).pop(evidence),
          child: Text(l10n.posCardFreeConfirm),
        ),
      ],
    );
  }
}
