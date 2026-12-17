import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:restoflow_core/restoflow_core.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../support/owner_settings_transport.dart';
import 'settings_topic.dart';

/// Only the platform owner's unlocked revoked list has this action.
class RemoveRevokedDevice extends ConsumerWidget {
  const RemoveRevokedDevice({
    required this.device,
    required this.owner,
    super.key,
  });
  final AdminDevice device;
  final OwnerSettingsTransport owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!owner.editing || device.status != DeviceLifecycleStatus.revoked) {
      return const SizedBox.shrink();
    }
    return RosterRemovalButton(
      key: Key('remove-device-${device.id}'),
      name: device.label,
      isDevice: true,
      platformOwner: true,
      onRemoved: () => ref.invalidate(adminDevicesProvider),
      remove: () async {
        final reply = await owner.invoke('remove_revoked_device', {
          'p_device_id': device.id,
        });
        if (reply is Map &&
            reply['ok'] == true &&
            reply['device_id'] == device.id) {
          return const Success(null);
        }
        if (reply is Map && reply['error'] == 'open_shift') {
          return const Failure(AdminConflict('open_shift'));
        }
        return const Failure(AdminTransient());
      },
    );
  }
}

class RosterRemovalButton extends StatefulWidget {
  const RosterRemovalButton({
    required this.name,
    required this.platformOwner,
    required this.remove,
    required this.onRemoved,
    this.isDevice = false,
    super.key,
  });

  final String name;
  final bool platformOwner;
  final bool isDevice;
  final Future<AdminResult<void>> Function() remove;
  final VoidCallback onRemoved;

  @override
  State<RosterRemovalButton> createState() => _RosterRemovalButtonState();
}

class _RosterRemovalButtonState extends State<RosterRemovalButton> {
  bool _busy = false;
  bool _confirming = false;

  String _label(SettingsCopy copy) => widget.isDevice
      ? copy.label((
          'إزالة من المطعم',
          'הסרה מהמסעדה',
          'Remove from restaurant',
        ))
      : copy.label(('إزالة الموظف', 'הסרת עובד', 'Remove employee'));

  Future<void> _confirm() async {
    if (_busy || _confirming) return;
    _confirming = true;
    final copy = SettingsCopy(context);
    final l10n = AppLocalizations.of(context);
    final remove = widget.remove;
    final name = widget.name;
    final title = _label(copy);
    final success = widget.isDevice
        ? copy.label((
            'تمت إزالة الجهاز من المطعم.',
            'המכשיר הוסר מהמסעדה.',
            'Device removed from the restaurant.',
          ))
        : copy.label((
            'تمت إزالة الموظف من الفرع.',
            'העובד הוסר מהסניף.',
            'Employee removed from this branch.',
          ));
    final message = widget.isDevice
        ? copy.label((
            'سيختفي هذا الجهاز من قائمة الأجهزة الملغاة عندك وعند المطعم. يبقى سجل الطلبات والمناوبات محفوظًا.',
            'המכשיר יוסר מרשימת המכשירים שבוטלו אצלך ובמסעדה. היסטוריית ההזמנות והמשמרות תישמר.',
            'This device will disappear from both revoked lists. Past orders and shifts will be preserved.',
          ))
        : copy.label((
            'سيختفي الموظف من هذا الفرع ويتوقف دخوله برمز PIN. يبقى سجل الطلبات والمناوبات محفوظًا. الأجهزة غير المتصلة تتحدّث عند عودة الاتصال.',
            'העובד יוסר מהסניף והכניסה בקוד PIN תיחסם. היסטוריית ההזמנות והמשמרות תישמר. מכשירים לא מקוונים יתעדכנו בחיבור הבא.',
            'This removes the employee from this branch and disables PIN sign-in. Past orders and shifts are kept. Offline devices update when reconnected.',
          ));
    final colors = Theme.of(context).colorScheme;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        useRootNavigator: !widget.platformOwner,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name, style: Theme.of(dialog).textTheme.titleMedium),
              const SizedBox(height: 10),
              Text(message),
            ],
          ),
          actions: [
            TextButton(
              key: const Key('roster-cancel'),
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(l10n.adminCancel),
            ),
            FilledButton(
              key: const Key('roster-confirm'),
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(
                copy.label(('تأكيد الإزالة', 'אישור הסרה', 'Confirm removal')),
              ),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      setState(() => _busy = true);
      final result = await remove();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      result.fold(
        (_) {
          messenger.showSnackBar(SnackBar(content: Text(success)));
          widget.onRemoved();
        },
        (failure) {
          final text =
              failure is AdminConflict && failure.message == 'open_shift'
              ? copy.label((
                  'أغلق المناوبة المرتبطة أولًا ثم أعد المحاولة.',
                  'יש לסגור קודם את המשמרת הקשורה ולנסות שוב.',
                  'Close the associated shift first, then try again.',
                ))
              : adminFailureMessage(l10n, failure);
          messenger.showSnackBar(SnackBar(content: Text(text)));
        },
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.adminStateErrorBody)));
      }
    } finally {
      _confirming = false;
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: _busy ? null : _confirm,
    style: TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.error,
    ),
    icon: _busy
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            widget.isDevice
                ? Icons.delete_outline
                : Icons.person_remove_outlined,
            size: 18,
          ),
    label: Text(_label(SettingsCopy(context))),
  );
}
