import 'package:flutter/material.dart';
import 'package:restoflow_auth_identity/restoflow_auth_identity.dart';
import 'package:restoflow_design_system/restoflow_design_system.dart';
import 'package:restoflow_feature_admin/restoflow_feature_admin.dart'
    show AdminResult, adminFailureMessage;
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../admin/settings_topic.dart';
import 'staff_models.dart';
import 'staff_repository.dart';

class StaffSuspensionButton extends StatelessWidget {
  const StaffSuspensionButton({
    required this.member,
    required this.repository,
    required this.platformOwner,
    required this.onChanged,
    super.key,
  });

  final StaffMember member;
  final StaffSuspension repository;
  final bool platformOwner;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final copy = SettingsCopy(context);
    final label = member.isSuspended
        ? copy.label(('إعادة تفعيل', 'הפעלה מחדש', 'Reactivate'))
        : copy.label(('استبعاد مؤقت', 'השעיה זמנית', 'Suspend temporarily'));
    return OutlinedButton.icon(
      onPressed: () => _confirm(context, copy, label),
      icon: Icon(
        member.isSuspended
            ? Icons.play_circle_outline
            : Icons.pause_circle_outline,
        size: RestoflowIconSizes.sm,
      ),
      label: Text(label),
    );
  }

  Future<void> _confirm(
    BuildContext context,
    SettingsCopy copy,
    String label,
  ) async {
    final l10n = AppLocalizations.of(context);
    final suspend = member.isActive;
    final message = suspend
        ? copy.label((
            'سيختفي الموظف من شاشات الدخول في هذا الفرع وتنتهي جلساته. تتحدّث الأجهزة غير المتصلة عند عودة الاتصال. نحتفظ برمز PIN والصلاحيات وسجلّ الموظف.',
            'העובד יוסתר ממסכי הכניסה בסניף וחיבוריו יסתיימו. מכשירים לא מקוונים יתעדכנו בחיבור הבא. קוד ה־PIN, ההרשאות וההיסטוריה יישמרו.',
            'This hides the employee from this branch’s sign-in screens and ends their sessions. Offline devices update when they reconnect. The PIN, permissions and history are kept.',
          ))
        : copy.label((
            'سيظهر الموظف مجددًا على أجهزة الفرع بصلاحياته السابقة عند تحديث القائمة. يلزمه تسجيل الدخول برمز PIN.',
            'העובד יופיע שוב במכשירי הסניף עם הרשאותיו הקודמות כשהרשימה תתעדכן. יש להיכנס מחדש בקוד PIN.',
            'The employee will appear on branch devices with the same permissions when the list refreshes. They must sign in again with a PIN.',
          ));
    var busy = false;
    final result = await showDialog<AdminResult<void>>(
      context: context,
      useRootNavigator: !platformOwner,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (dialog, setState) => PopScope(
          canPop: !busy,
          child: AlertDialog(
            scrollable: true,
            title: Text(label),
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  member.displayName,
                  style: Theme.of(dialog).textTheme.titleMedium,
                ),
                const SizedBox(height: RestoflowSpacing.sm),
                Text(message),
                if (suspend && member.role != MembershipRole.kitchenStaff) ...[
                  const SizedBox(height: RestoflowSpacing.md),
                  RestoflowNoticeBanner(
                    tone: RestoflowTone.warning,
                    icon: Icons.notifications_outlined,
                    body: copy.label((
                      'إذا فعّل هذا الموظف رنّة طلبات الموقع، أعد تفعيلها من حساب موظف آخر.',
                      'אם העובד הפעיל התראות להזמנות מהאתר, יש להפעיל אותן מחדש מחשבון עובד אחר.',
                      'If this employee enabled website order alerts, enable them again using another employee’s account.',
                    )),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                key: const Key('staff-access-cancel'),
                onPressed: busy ? null : () => Navigator.pop(dialog),
                child: Text(l10n.adminCancel),
              ),
              FilledButton(
                key: const Key('staff-access-confirm'),
                onPressed: busy
                    ? null
                    : () async {
                        if (busy || !context.mounted) return;
                        setState(() => busy = true);
                        final result = await repository.setSuspended(
                          member.employeeProfileId,
                          suspended: suspend,
                        );
                        if (dialog.mounted) Navigator.pop(dialog, result);
                      },
                child: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(label),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted || result == null) return;
    final text = result.fold(
      (_) => suspend
          ? copy.label((
              'تم استبعاد الموظف مؤقتًا.',
              'העובד הושעה זמנית.',
              'Employee suspended.',
            ))
          : copy.label((
              'تمت إعادة تفعيل الموظف.',
              'העובד הופעל מחדש.',
              'Employee reactivated.',
            )),
      (failure) => adminFailureMessage(l10n, failure),
    );
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    // Refresh even on an ambiguous network failure. Never flip state locally.
    onChanged();
  }
}
