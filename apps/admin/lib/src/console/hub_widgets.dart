import 'package:flutter/material.dart';
import 'package:restoflow_l10n/restoflow_l10n.dart';

import '../data/console_models.dart';

enum ConsoleSection {
  overview,
  restaurants,
  devices,
  alerts,
  subscribers,
  audit,
}

enum HubFilter {
  all,
  recent,
  stale,
  active,
  added,
  pending,
  ring,
  version,
  renewal,
  branches,
  orders,
}

typedef Navigate =
    void Function(
      ConsoleSection section, {
      HubFilter filter,
      SubscriberQuery? subscribers,
    });

const ink = Color(0xff133735);
const pine = Color(0xff0b745f);
const steel = Color(0xff526d6b);
const amber = Color(0xffa45106);
const danger = Color(0xffaf343b);
const divider = Color(0xffdce7e4);
const gap = SizedBox(height: 16);
const smallGap = SizedBox(height: 8);

extension HubCopy on BuildContext {
  String tr(String ar, String he, String en) =>
      switch (Localizations.localeOf(this).languageCode) {
        'ar' => ar,
        'he' => he,
        _ => en,
      };
  String get devicesTitle => tr('الأجهزة', 'מכשירים', 'Devices');
  String get alertsTitle => tr('مركز التنبيهات', 'מרכז התראות', 'Alert center');
  String get restaurantsTitle => AppLocalizations.of(this).adminNavRestaurants;
  String get recentTitle =>
      tr('نشاط خلال ساعتين', 'פעילות בשעתיים האחרונות', 'Active within 2h');
  String get staleTitle =>
      tr('دون نشاط منذ يوم', 'ללא פעילות מעל יום', 'Inactive for 24h');
  String get unknown => tr('غير متوفر', 'לא זמין', 'Unavailable');
  String get profileTitle =>
      tr('ملف المطعم', 'פרופיל מסעדה', 'Restaurant profile');
  String get all => AppLocalizations.of(this).adminFilterAll;
  String get branchTitle => tr('الفرع', 'סניף', 'Branch');
  String get versionTitle => tr('الإصدار', 'גרסה', 'Version');
  String get ringTitle =>
      tr('رنّة طلبات الموقع', 'צלצול הזמנות באתר', 'Web order alerts');
  String get activityTitle => tr('آخر نشاط', 'פעילות אחרונה', 'Last activity');
  String get pairedTitle => tr('مقترن', 'משויך', 'Paired');
  String get website => tr('الموقع', 'אתר', 'Website');
  String get orders => tr('الطلبات', 'הזמנות', 'Orders');
  String get review => tr('يحتاج متابعة', 'דורש טיפול', 'Needs attention');
  String get deviceHint => tr(
    'آخر نشاط مسجّل عند تحديث جلسة الجهاز. قد يتأخر ساعة أو أكثر.',
    'הפעילות מבוססת על רענון החיבור ועשויה להתעכב בשעה או יותר.',
    'Activity is recorded on session refresh and may lag by an hour or more.',
  );
}

String grouped(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (m) => '${m[1]},',
);

class HubPanel extends StatelessWidget {
  const HubPanel({
    required this.child,
    this.padding = 16,
    this.color = Colors.white,
    super.key,
  });
  final Widget child;
  final double padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: color == Colors.white ? divider : color),
      borderRadius: BorderRadius.circular(18),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class HubHeading extends StatelessWidget {
  const HubHeading(this.label, {this.trailing, this.icon, super.key});
  final String label;
  final Widget? trailing;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (icon != null) ...[
        Icon(icon, size: 21, color: pine),
        const SizedBox(width: 9),
      ],
      Expanded(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
      ),
      if (trailing != null)
        Flexible(
          fit: FlexFit.loose,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: trailing,
          ),
        ),
    ],
  );
}

class SignalPill extends StatelessWidget {
  const SignalPill(this.label, {this.tone = pine, this.icon, super.key});
  final String label;
  final Color tone;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: tone.withValues(alpha: .09),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon ?? Icons.circle, size: icon == null ? 7 : 15, color: tone),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: tone,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class HubTile extends StatelessWidget {
  const HubTile({
    required this.icon,
    required this.label,
    required this.detail,
    this.tone = pine,
    this.trailing,
    this.onTap,
    super.key,
  });
  final IconData icon;
  final String label, detail;
  final Color tone;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: LayoutBuilder(
        builder: (context, c) {
          final compact = c.maxWidth < 380;
          return Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(icon, color: tone, size: 21),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: const TextStyle(
                        color: steel,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    if (compact && trailing != null) ...[smallGap, trailing!],
                  ],
                ),
              ),
              if (!compact && trailing != null) ...[
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: c.maxWidth * .46),
                  child: trailing,
                ),
              ],
              if (onTap != null) ...[
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: steel, size: 19),
              ],
            ],
          );
        },
      ),
    ),
  );
}

class HubSplit extends StatelessWidget {
  const HubSplit(this.first, this.second, {super.key});
  final Widget first, second;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => c.maxWidth < 810
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, gap, second],
          )
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: first),
              const SizedBox(width: 16),
              Expanded(flex: 5, child: second),
            ],
          ),
  );
}
