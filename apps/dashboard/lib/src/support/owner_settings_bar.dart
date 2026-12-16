import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../admin/settings_topic.dart';
import 'owner_settings_transport.dart';

/// Explicitly switches only the current restaurant's settings into edit mode.
/// All other surfaces stay on the standard read-only support transport.
class OwnerSettingsBar extends StatelessWidget {
  const OwnerSettingsBar({
    required this.access,
    required this.beforeLeave,
    required this.onBranchChanged,
    super.key,
  });

  final OwnerSettingsTransport access;
  final Future<bool> Function() beforeLeave;
  final ValueChanged<String> onBranchChanged;

  Future<void> _switchBranch(String? branch) async {
    if (branch == null ||
        branch == access.branchId ||
        !access.scope.branches.containsKey(branch) ||
        !await beforeLeave() ||
        !await access.lockBeforeLeaving()) {
      return;
    }
    onBranchChanged(branch);
  }

  Future<void> _toggle() async {
    if (access.editing && !await beforeLeave()) return;
    // When a previous reply was lost, restore a confirmed lock first.
    await access.setEditing(!access.editing && !access.uncertain);
  }

  @override
  Widget build(BuildContext context) {
    final copy = SettingsCopy(context);
    final theme = Theme.of(context);
    final branches = access.scope.branches;
    final locked = !access.editing;
    return Material(
      key: const Key('owner-settings-bar'),
      color: locked
          ? theme.colorScheme.surfaceContainerLow
          : theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: LayoutBuilder(
          builder: (context, size) => Wrap(
            spacing: 14,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (branches.length > 1)
                SizedBox(
                  width: size.maxWidth.clamp(0, 230),
                  child: DropdownButton<String>(
                    key: const Key('owner-settings-branch'),
                    isExpanded: true,
                    isDense: true,
                    underline: const SizedBox.shrink(),
                    value: access.branchId,
                    items: [
                      for (final e in branches.entries)
                        DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: access.busy ? null : _switchBranch,
                  ),
                ),
              if (access.busy)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Text(
                  access.uncertain
                      ? copy.checkEditFailed
                      : locked
                      ? AppLocalizations.of(context).supportModeReadOnly
                      : copy.editingSettings,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: access.uncertain ? theme.colorScheme.error : null,
                  ),
                ),
              FilledButton.icon(
                key: const Key('owner-settings-toggle'),
                onPressed: access.busy || !access.active ? null : _toggle,
                icon: Icon(
                  locked && !access.uncertain
                      ? Icons.edit_outlined
                      : Icons.lock_outline,
                  size: 18,
                ),
                label: Text(
                  locked && !access.uncertain
                      ? copy.editSettings
                      : copy.lockSettings,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
