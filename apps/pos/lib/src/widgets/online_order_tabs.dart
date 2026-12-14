import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../design/pos_visual_tokens.dart';
import '../format/fulfillment_copy.dart';
import '../format/pos_numbers.dart';

/// The green number means work for the cashier. Dispatched orders are
/// deliberately separate, since another tap cannot complete a delivery.
class OnlineOrderTabs extends StatelessWidget {
  const OnlineOrderTabs({
    super.key,
    required this.accepted,
    required this.pendingCount,
    required this.acceptedCount,
    required this.reminderCount,
    required this.failed,
    required this.onSelect,
  });

  final bool accepted, failed;
  final int pendingCount, reminderCount;
  final int? acceptedCount;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final green = dark ? const Color(0xff7ee2bd) : const Color(0xff05684f);
    final orange = dark ? const Color(0xffffbf78) : const Color(0xff984407);
    final scale = MediaQuery.textScalerOf(context);

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stacked =
                constraints.maxWidth <
                scale.scale(reminderCount > 0 ? 390 : 320);
            final showIcon =
                constraints.maxWidth >= scale.scale(stacked ? 220 : 440);

            Widget tab(bool track) {
              final selected = accepted == track;
              final count = track ? acceptedCount : pendingCount;
              final highlighted = count != null && count > 0;
              final accent = track ? green : orange;
              final ink = selected
                  ? Colors.white
                  : highlighted
                  ? accent
                  : colors.onSurface;
              final background = selected
                  ? (track ? const Color(0xff075743) : kPosMidnightNavy)
                  : highlighted
                  ? Color.alphaBlend(
                      accent.withValues(alpha: .09),
                      colors.surface,
                    )
                  : colors.surfaceContainerLow;
              final title = track ? l.siteAccepted : l.sitePending;
              final countLabel = count == null
                  ? (failed ? l.acceptedError : l.posOnlineInboxLoading)
                  : posCount(count);
              final courier = track && reminderCount > 0;
              return Semantics(
                key: Key(track ? 'site-accepted-tab' : 'site-pending-tab'),
                button: true,
                selected: selected,
                label:
                    '$title, $countLabel${courier ? ', ${l.dispatched} ${posCount(reminderCount)}' : ''}',
                onTap: () => onSelect(track),
                excludeSemantics: true,
                child: Material(
                  color: background,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(
                      color: selected
                          ? background
                          : highlighted
                          ? accent
                          : colors.outlineVariant,
                      width: highlighted || selected ? 1.5 : 1,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onSelect(track),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (showIcon) ...[
                            Icon(
                              track
                                  ? Icons.takeout_dining_outlined
                                  : Icons.schedule_rounded,
                              color: ink,
                              size: 21,
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              title,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (count != null)
                            Container(
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 30,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: highlighted
                                    ? (track
                                          ? const Color(0xff087456)
                                          : const Color(0xff984407))
                                    : ink.withValues(alpha: .11),
                                border: Border.all(
                                  color: selected && highlighted
                                      ? Colors.white70
                                      : Colors.transparent,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                              ),
                              child: Text(
                                posCount(count),
                                key: Key(
                                  track
                                      ? 'accepted-active-count'
                                      : 'pending-order-count',
                                ),
                                textDirection: TextDirection.ltr,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: highlighted ? Colors.white : ink,
                                ),
                              ),
                            )
                          else if (failed)
                            Tooltip(
                              message: l.acceptedError,
                              child: Icon(
                                Icons.cloud_off_outlined,
                                color: ink,
                                size: 20,
                              ),
                            )
                          else
                            SizedBox.square(
                              dimension: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: ink,
                              ),
                            ),
                          if (courier) ...[
                            const SizedBox(width: 6),
                            Tooltip(
                              message: l.dispatched,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: const Color(0xffffead2),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.delivery_dining,
                                        size: 18,
                                        color: Color(0xff8b3d00),
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        posCount(reminderCount),
                                        key: const Key(
                                          'accepted-reminder-count',
                                        ),
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              color: const Color(0xff8b3d00),
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }

            if (stacked)
              return Column(
                children: [tab(false), const SizedBox(height: 6), tab(true)],
              );
            return Row(
              children: [
                Expanded(child: tab(false)),
                const SizedBox(width: 10),
                Expanded(child: tab(true)),
              ],
            );
          },
        ),
      ),
    );
  }
}
