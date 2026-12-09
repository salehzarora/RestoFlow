import 'package:flutter/material.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

/// A branch selected for reporting can differ from the branch open for management.
/// Show the underlying records without sending the user to another branch's editor.
Future<void> showSetupReadList<T>(
  BuildContext context, {
  required String title,
  required String emptyMessage,
  required List<T> rows,
  required Widget Function(T) item,
}) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: 460,
      child: rows.isEmpty
          ? Text(emptyMessage)
          : ListView.builder(
              shrinkWrap: true,
              itemCount: rows.length,
              itemBuilder: (_, i) => item(rows[i]),
            ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: Text(MaterialLocalizations.of(dialogContext).closeButtonLabel),
      ),
    ],
  ),
);

Future<void> showSetupDevices(BuildContext context, List<AdminDevice> devices) {
  final l10n = AppLocalizations.of(context);
  return showSetupReadList(
    context,
    title: l10n.dashboardNavDevices,
    emptyMessage: l10n.adminDevicesEmptyTitle,
    rows: devices,
    item: (d) => ListTile(
      title: Text(d.label),
      subtitle: Text(
        [
          d.branchLabel,
          d.deviceType.toUpperCase(),
        ].where((v) => v.isNotEmpty).join(' \u00b7 '),
      ),
      trailing: d.status == DeviceLifecycleStatus.active
          ? Tooltip(
              message: l10n.adminStatusActive,
              child: const Icon(Icons.check_circle_outline),
            )
          : null,
    ),
  );
}
